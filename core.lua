local addonName, addonTable = ...

local DEFAULTS = {
    enabled = true,
    threshold = 30,
    screenFlash = true,
    minimap = { hide = false, minimapButtonAngle = 225 },
}

local THRESHOLD_MIN = 10
local THRESHOLD_MAX = 50
-- After the alarm fires, health must rise this many percent above the
-- threshold before it can fire again. This stops it repeating while health
-- hovers around the threshold.
local REARM_MARGIN = 5

local SOUND_FILE = "Interface\\AddOns\\" .. addonName .. "\\Media\\low-hp.mp3"
local ICON_FILE = "Interface\\AddOns\\" .. addonName .. "\\Media\\hp-alarm-icon.tga"

local FLASH_DURATION = 1.5
local FLASH_PEAK_ALPHA = 0.45
local FLASH_PULSES = 3

local db
local alerted = false
local healthTracking = false
local eventFrame
local flashFrame
local flashElapsed = 0
local minimapButton

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Bears HP Alarm:|r " .. msg)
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

local function PlayAlarm()
    PlaySoundFile(SOUND_FILE, "Master")
end

local function CreateFlashFrame()
    local frame = CreateFrame("Frame", "BearsHPAlarmFlashFrame", UIParent)
    frame:SetAllPoints(UIParent)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:EnableMouse(false)
    local tex = frame:CreateTexture(nil, "BACKGROUND")
    tex:SetAllPoints()
    tex:SetTexture("Interface\\Buttons\\WHITE8X8")
    tex:SetVertexColor(1, 0, 0)
    frame:SetAlpha(0)
    frame:Hide()
    frame:SetScript("OnUpdate", function(self, elapsed)
        flashElapsed = flashElapsed + elapsed
        if flashElapsed >= FLASH_DURATION then
            self:Hide()
            return
        end
        local t = flashElapsed / FLASH_DURATION
        self:SetAlpha(FLASH_PEAK_ALPHA * (1 - t) * math.abs(math.sin(t * math.pi * FLASH_PULSES)))
    end)
    return frame
end

local function FlashScreen()
    if not db.screenFlash then
        return
    end
    flashFrame = flashFrame or CreateFlashFrame()
    flashElapsed = 0
    flashFrame:Show()
end

local function TriggerAlarm()
    PlayAlarm()
    FlashScreen()
end

-- Forever returns plain health values in combat, so they are read directly.
-- Retail makes UnitHealth and UnitHealthMax secret in combat; in that case
-- UnitHealthPercent with ScaleTo100 still returns a readable 0-100 value.
local function GetHealthPercent()
    local current, maximum = UnitHealth("player"), UnitHealthMax("player")
    if issecretvalue and (issecretvalue(current) or issecretvalue(maximum)) then
        if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
            local ok, pct = pcall(UnitHealthPercent, "player", false, CurveConstants.ScaleTo100)
            if ok and type(pct) == "number" and not issecretvalue(pct) then
                return pct
            end
        end
        return nil
    end
    if type(current) ~= "number" or type(maximum) ~= "number" or maximum <= 0 then
        return nil
    end
    return current / maximum * 100
end

local function CheckHealth()
    if not db.enabled or not InCombat() then
        return
    end
    local pct = GetHealthPercent()
    if not pct then
        return
    end
    local threshold = GetThreshold()
    if pct <= threshold then
        if not alerted then
            alerted = true
            TriggerAlarm()
        end
    elseif pct > threshold + REARM_MARGIN then
        alerted = false
    end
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
    CheckHealth()
end

local function StopHealthTracking()
    alerted = false
    if not healthTracking then
        return
    end
    healthTracking = false
    eventFrame:UnregisterEvent("UNIT_HEALTH")
    eventFrame:UnregisterEvent("UNIT_MAXHEALTH")
end

local function SetEnabled(value)
    db.enabled = value and true or false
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

local function HandleSlash(input)
    input = ((input or ""):gsub("^%s+", ""):gsub("%s+$", "")):lower()
    if input == "" then
        addonTable.OpenOptions()
    elseif input == "test" then
        TriggerAlarm()
    elseif input == "toggle" then
        SetEnabled(not db.enabled)
        Print(db.enabled and "Low HP alarm enabled." or "Low HP alarm disabled.")
    else
        Print("Commands: /hpalarm, /hpalarm test, /hpalarm toggle")
    end
end

SLASH_BEARSHPALARM1 = "/hpalarm"
SLASH_BEARSHPALARM2 = "/hpa"
SlashCmdList["BEARSHPALARM"] = HandleSlash

addonTable.TestAlarm = TriggerAlarm
addonTable.SetEnabled = SetEnabled
addonTable.SetMinimapShown = function(shown)
    db.minimap.hide = not shown
    UpdateMinimapButton()
end
addonTable.THRESHOLD_MIN = THRESHOLD_MIN
addonTable.THRESHOLD_MAX = THRESHOLD_MAX
addonTable.GetThreshold = GetThreshold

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
        if InCombat() then
            StartHealthTracking()
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        StartHealthTracking()
    elseif event == "PLAYER_REGEN_ENABLED" then
        StopHealthTracking()
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        CheckHealth()
    end
end)
