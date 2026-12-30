local addonName, addonTable = ...

local DEFAULTS = {
    enabled = true,
    threshold = 30,
    screenFlash = true,
    minimap = { hide = false, minimapButtonAngle = 225 },
}

local THRESHOLD_MIN = 10
local THRESHOLD_MAX = 50

local ICON_FILE = "Interface\\AddOns\\" .. addonName .. "\\Media\\hp-alarm-icon.tga"

local FLASH_PEAK_ALPHA = 0.45
local FLASH_TEST_DURATION = 3
local VIGNETTE_STEPS = 6
local VIGNETTE_SIDE = 0.18
local VIGNETTE_TOP = 0.2

local DEBUG_MAX_LINES = 300

local db
local healthTracking = false
local eventFrame
local flashFrame
local minimapButton
local debugWindow
local debugLines = {}
-- Debug logging only runs while the debug window is open.
local debugEnabled = false
local curves = {}

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Bears HP Alarm:|r " .. msg)
end

local function IsSecret(value)
    return issecretvalue and issecretvalue(value) or false
end

local function Describe(value)
    if IsSecret(value) then
        return "SECRET"
    end
    return tostring(value)
end

local function DebugLog(fmt, ...)
    if not debugEnabled then
        return
    end
    debugLines[#debugLines + 1] = date("%H:%M:%S ") .. string.format(fmt, ...)
    if #debugLines > DEBUG_MAX_LINES then
        table.remove(debugLines, 1)
    end
    if debugWindow and debugWindow:IsShown() then
        debugWindow.edit:SetText(table.concat(debugLines, "\n"))
    end
end

local function ApplyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if target[key] == nil then
            if type(value) == "table" then
                target[key] = {}
                ApplyDefaults(target[key], value)
            else
                target[key] = value
            end
        elseif type(value) == "table" and type(target[key]) == "table" then
            ApplyDefaults(target[key], value)
        end
    end
end

local function GetThreshold()
    local value = tonumber(db.threshold) or DEFAULTS.threshold
    return math.min(THRESHOLD_MAX, math.max(THRESHOLD_MIN, value))
end

local function InCombat()
    return InCombatLockdown() or UnitAffectingCombat("player")
end

-- Step curve over health as a 0-1 fraction: the value applies below the
-- threshold and 0 at or above it. The game evaluates it, so the result can
-- stay secret and still be passed to SetAlpha.
local function GetStepCurve(key, value)
    local threshold = GetThreshold()
    local cached = curves[key]
    if cached and cached.threshold == threshold then
        return cached.curve
    end
    if not (C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step) then
        return nil
    end
    local ok, curve = pcall(function()
        local c = C_CurveUtil.CreateCurve()
        c:SetType(Enum.LuaCurveType.Step)
        c:AddPoint(0, value)
        c:AddPoint(threshold / 100, 0)
        return c
    end)
    if not ok then
        DebugLog("curve build failed: %s", tostring(curve))
        return nil
    end
    curves[key] = { threshold = threshold, curve = curve }
    return curve
end

-- Plain health reads work on some clients. Returns nil when health is secret,
-- which is always the case on Forever in combat.
local function ReadPlainPercent()
    local current, maximum = UnitHealth("player"), UnitHealthMax("player")
    if IsSecret(current) or IsSecret(maximum) then
        return nil
    end
    if type(current) ~= "number" or type(maximum) ~= "number" or maximum <= 0 then
        return nil
    end
    return current / maximum * 100
end

-- Full-screen red tint. The outer frame's alpha is set by the health check;
-- the inner texture pulses with an engine animation, so the pulse runs
-- without any Lua work per frame.
local function EnsureFlashFrame()
    if flashFrame then
        return flashFrame
    end
    flashFrame = CreateFrame("Frame", "BearsHPAlarmFlashFrame", UIParent)
    flashFrame:SetAllPoints(UIParent)
    flashFrame:SetFrameStrata("FULLSCREEN_DIALOG")
    flashFrame:EnableMouse(false)
    flashFrame:SetAlpha(0)
    flashFrame:Show()

    local pulse = CreateFrame("Frame", nil, flashFrame)
    pulse:SetAllPoints(flashFrame)

    -- Stepped vignette: concentric bands of solid red, outer bands strongest,
    -- inner bands fainter. Nothing is drawn in the middle, so it stays clear.
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    local function Strip(anchorA, ax, ay, anchorB, bx, by, w, h, alpha)
        local tex = pulse:CreateTexture(nil, "BACKGROUND")
        tex:SetTexture("Interface\\Buttons\\WHITE8X8")
        tex:SetVertexColor(1, 0, 0)
        tex:SetAlpha(alpha)
        tex:SetPoint(anchorA, pulse, anchorA, ax, ay)
        tex:SetPoint(anchorB, pulse, anchorB, bx, by)
        if w then
            tex:SetWidth(w)
        end
        if h then
            tex:SetHeight(h)
        end
    end
    for i = 1, VIGNETTE_STEPS do
        local outerX = width * VIGNETTE_SIDE * (i - 1) / VIGNETTE_STEPS
        local innerX = width * VIGNETTE_SIDE * i / VIGNETTE_STEPS
        local outerY = height * VIGNETTE_TOP * (i - 1) / VIGNETTE_STEPS
        local innerY = height * VIGNETTE_TOP * i / VIGNETTE_STEPS
        local alpha = (VIGNETTE_STEPS - i + 1) / VIGNETTE_STEPS
        Strip("TOPLEFT", 0, -outerY, "TOPRIGHT", 0, -outerY, nil, innerY - outerY, alpha)
        Strip("BOTTOMLEFT", 0, outerY, "BOTTOMRIGHT", 0, outerY, nil, innerY - outerY, alpha)
        Strip("TOPLEFT", outerX, 0, "BOTTOMLEFT", outerX, 0, innerX - outerX, nil, alpha)
        Strip("TOPRIGHT", -outerX, 0, "BOTTOMRIGHT", -outerX, 0, innerX - outerX, nil, alpha)
    end

    local group = pulse:CreateAnimationGroup()
    local fade = group:CreateAnimation("Alpha")
    fade:SetFromAlpha(0.35)
    fade:SetToAlpha(1)
    fade:SetDuration(0.8)
    fade:SetSmoothing("IN_OUT")
    group:SetLooping("BOUNCE")
    group:Play()
    return flashFrame
end

-- Sets the tint from the current health. Only runs in combat, and only when
-- the screen flash option is on.
local function RefreshFlash()
    if not db.screenFlash or not InCombat() then
        if flashFrame then
            flashFrame:SetAlpha(0)
        end
        return
    end
    local frame = EnsureFlashFrame()
    local pct = ReadPlainPercent()
    if pct then
        local threshold = GetThreshold()
        frame:SetAlpha(pct <= threshold and FLASH_PEAK_ALPHA or 0)
        DebugLog("check: pct=%.1f threshold=%s", pct, tostring(threshold))
        return
    end
    local curve = GetStepCurve("flash", FLASH_PEAK_ALPHA)
    if not curve or not UnitHealthPercent then
        return
    end
    local ok, err = pcall(function()
        frame:SetAlpha(UnitHealthPercent("player", false, curve))
    end)
    if not ok then
        DebugLog("curve flash error: %s", tostring(err))
    end
end

local function TestFlash()
    local frame = EnsureFlashFrame()
    frame:SetAlpha(FLASH_PEAK_ALPHA)
    DebugLog("test flash for %d seconds", FLASH_TEST_DURATION)
    C_Timer.After(FLASH_TEST_DURATION, RefreshFlash)
end

local function CheckHealth()
    if not db.enabled or not InCombat() then
        if debugEnabled then
            DebugLog("check skipped: enabled=%s inCombat=%s", tostring(db.enabled), tostring(InCombat()))
        end
        return
    end
    RefreshFlash()
end

-- Health events are only registered while in combat, so the addon does no
-- work outside combat.
local function StartHealthTracking()
    if healthTracking or not db.enabled then
        return
    end
    healthTracking = true
    eventFrame:RegisterUnitEvent("UNIT_HEALTH", "player")
    eventFrame:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
    DebugLog("health tracking started")
    CheckHealth()
end

local function StopHealthTracking()
    if flashFrame then
        flashFrame:SetAlpha(0)
    end
    if not healthTracking then
        return
    end
    healthTracking = false
    eventFrame:UnregisterEvent("UNIT_HEALTH")
    eventFrame:UnregisterEvent("UNIT_MAXHEALTH")
    DebugLog("health tracking stopped")
end

local function SetEnabled(value)
    db.enabled = value and true or false
    DebugLog("enabled set to %s", tostring(db.enabled))
    if db.enabled and InCombat() then
        StartHealthTracking()
    else
        StopHealthTracking()
    end
end

local function UpdateMinimapButtonPosition(button)
    button = button or minimapButton
    if not button or not Minimap then
        return
    end
    local radius = Minimap:GetWidth() / 2 + 4
    local angle = math.rad(db.minimap.minimapButtonAngle or 225)
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function UpdateMinimapButton()
    if minimapButton then
        minimapButton:SetShown(not db.minimap.hide)
    end
end

local function CreateMinimapButton()
    if minimapButton or not Minimap then
        return
    end

    local button = CreateFrame("Button", "BearsHPAlarmMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 5)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:SetMovable(true)
    button:SetClampedToScreen(true)
    button:RegisterForDrag("LeftButton")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    UpdateMinimapButtonPosition(button)

    local function UpdateAngleFromCursor()
        local scale = Minimap:GetEffectiveScale()
        local mapX, mapY = Minimap:GetCenter()
        local cursorX, cursorY = GetCursorPosition()
        cursorX, cursorY = cursorX / scale, cursorY / scale
        db.minimap.minimapButtonAngle = math.deg(math.atan2(cursorY - mapY, cursorX - mapX))
        UpdateMinimapButtonPosition(button)
    end

    button:SetScript("OnDragStart", function(buttonFrame)
        buttonFrame:SetScript("OnUpdate", UpdateAngleFromCursor)
        UpdateAngleFromCursor()
    end)
    button:SetScript("OnDragStop", function(buttonFrame)
        buttonFrame:SetScript("OnUpdate", nil)
        UpdateAngleFromCursor()
    end)

    local overlay = button:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(50, 50)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetVertexColor(1, 0.82, 0.2)
    overlay:SetPoint("TOPLEFT", button, "TOPLEFT")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetSize(24, 24)
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetPoint("CENTER", button, "CENTER")

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON_FILE)
    icon:SetSize(22, 22)
    icon:SetPoint("CENTER", button, "CENTER")
    button.icon = icon

    button:SetScript("OnEnter", function(buttonFrame)
        GameTooltip:SetOwner(buttonFrame, "ANCHOR_LEFT")
        GameTooltip:SetText("Bears HP Alarm")
        GameTooltip:AddLine("Left-click: open options", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Right-click: turn alarm on or off", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Drag: move button", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "LeftButton" then
            addonTable.OpenOptions()
        elseif mouseButton == "RightButton" then
            SetEnabled(not db.enabled)
            Print(db.enabled and "Low HP alarm enabled." or "Low HP alarm disabled.")
        end
    end)

    button:SetShown(not db.minimap.hide)
    minimapButton = button
end

local function CreateDebugWindow()
    local f = CreateFrame("Frame", "BearsHPAlarmDebugFrame", UIParent, "BackdropTemplate")
    f:SetSize(560, 360)
    local pos = db.debugWindowPos
    if pos then
        f:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        f:SetPoint("CENTER")
    end
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        db.debugWindowPos = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 8, right = 8, top = 8, bottom = 8 },
    })
    f:SetScript("OnHide", function()
        debugEnabled = false
    end)
    table.insert(UISpecialFrames, "BearsHPAlarmDebugFrame")

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", f, "TOP", 0, -14)
    title:SetText("Bears HP Alarm debug log")

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -40)
    hint:SetText("Click in the box, press Ctrl+A then Ctrl+C to copy. /hpa debug clear empties the log.")

    local scroll = CreateFrame("ScrollFrame", "BearsHPAlarmDebugScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -60)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -36, 18)

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetWidth(500)
    edit:SetMaxLetters(0)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    scroll:SetScrollChild(edit)
    f.edit = edit

    f:Hide()
    return f
end

local function ToggleDebugWindow()
    if not debugWindow then
        debugWindow = CreateDebugWindow()
    end
    if debugWindow:IsShown() then
        debugWindow:Hide()
        return
    end
    debugEnabled = true
    debugWindow:Show()
    local version, build, _, tocVersion = GetBuildInfo()
    DebugLog("window opened: client=%s build=%s toc=%s", tostring(version), tostring(build), tostring(tocVersion))
    DebugLog("state: enabled=%s threshold=%s flash=%s minimapHidden=%s inCombat=%s",
        tostring(db.enabled), tostring(GetThreshold()), tostring(db.screenFlash), tostring(db.minimap.hide), tostring(InCombat()))
    DebugLog("api: issecretvalue=%s UnitHealthPercent=%s CurveConstants=%s",
        tostring(issecretvalue ~= nil), tostring(UnitHealthPercent ~= nil), tostring(CurveConstants ~= nil))
    DebugLog("cvars: addonCombatRestrictionsForced=%s addonChatRestrictionsForced=%s addonEncounterRestrictionsForced=%s",
        tostring(GetCVar("addonCombatRestrictionsForced")), tostring(GetCVar("addonChatRestrictionsForced")), tostring(GetCVar("addonEncounterRestrictionsForced")))
    DebugLog("curve support: C_CurveUtil=%s Step=%s", tostring(C_CurveUtil ~= nil), tostring(Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step ~= nil))
end

local function ClearDebugLog()
    wipe(debugLines)
    if debugWindow and debugWindow:IsShown() then
        debugWindow.edit:SetText("")
    end
end

local function HandleSlash(input)
    input = ((input or ""):gsub("^%s+", ""):gsub("%s+$", "")):lower()
    if input == "" then
        addonTable.OpenOptions()
    elseif input == "test" then
        TestFlash()
    elseif input == "toggle" then
        SetEnabled(not db.enabled)
        Print(db.enabled and "Low HP alarm enabled." or "Low HP alarm disabled.")
    elseif input == "debug" then
        ToggleDebugWindow()
    elseif input == "debug clear" then
        ClearDebugLog()
    else
        Print("Commands: /hpalarm, /hpalarm test, /hpalarm toggle, /hpalarm debug, /hpalarm debug clear")
    end
end

SLASH_BEARSHPALARM1 = "/hpalarm"
SLASH_BEARSHPALARM2 = "/hpa"
SlashCmdList["BEARSHPALARM"] = HandleSlash

addonTable.TestFlash = TestFlash
addonTable.SetEnabled = SetEnabled
addonTable.SetMinimapShown = function(shown)
    db.minimap.hide = not shown
    UpdateMinimapButton()
end
addonTable.THRESHOLD_MIN = THRESHOLD_MIN
addonTable.THRESHOLD_MAX = THRESHOLD_MAX
addonTable.GetThreshold = GetThreshold
addonTable.DebugLog = DebugLog

eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == addonName then
            BearsHPAlarmDB = BearsHPAlarmDB or {}
            db = BearsHPAlarmDB
            ApplyDefaults(db, DEFAULTS)
            addonTable.db = db
        end
    elseif event == "PLAYER_LOGIN" then
        CreateMinimapButton()
        DebugLog("event PLAYER_LOGIN inCombat=%s", tostring(InCombat()))
        if InCombat() then
            StartHealthTracking()
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        DebugLog("event PLAYER_REGEN_DISABLED (combat start)")
        StartHealthTracking()
    elseif event == "PLAYER_REGEN_ENABLED" then
        DebugLog("event PLAYER_REGEN_ENABLED (combat end)")
        StopHealthTracking()
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        CheckHealth()
    end
end)
