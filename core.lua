local addonName, addonTable = ...

local AceAddon = LibStub("AceAddon-3.0")

local addon = AceAddon:NewAddon(addonName, "AceConsole-3.0", "AceEvent-3.0")

local db

local defaults = {
    profile = {
        enabled = true,
        threshold = 30,
        screenFlash = true,
        minimap = { hide = false, minimapButtonAngle = 225 },
    },
}

local THRESHOLD_MIN = 10
local THRESHOLD_MAX = 50
local SOUND_FILE = "Interface\\AddOns\\" .. addonName .. "\\Media\\low-hp.mp3"
local ICON_FILE = "Interface\\AddOns\\" .. addonName .. "\\Media\\hp-alarm-icon.tga"
-- After the alarm fires, health must rise this many percent above the
-- threshold before it can fire again. This stops it repeating while health
-- hovers around the threshold.
local REARM_MARGIN = 5

local FLASH_DURATION = 1.5
local FLASH_PEAK_ALPHA = 0.45
local FLASH_PULSES = 3

local alerted = false
local healthFrame
local flashFrame
local flashElapsed = 0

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
    if not db.profile.screenFlash then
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

local function InCombat()
    return InCombatLockdown() or UnitAffectingCombat("player")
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
    if not db or not db.profile.enabled or not InCombat() then
        return
    end
    local pct = GetHealthPercent()
    if not pct then
        return
    end
    local threshold = math.min(THRESHOLD_MAX, math.max(THRESHOLD_MIN, db.profile.threshold or 30))
    if pct <= threshold then
        if not alerted then
            alerted = true
            TriggerAlarm()
        end
    elseif pct > threshold + REARM_MARGIN then
        alerted = false
    end
end

function addon:PLAYER_REGEN_DISABLED()
    -- Entering combat while already low should alarm right away.
    CheckHealth()
end

function addon:PLAYER_REGEN_ENABLED()
    alerted = false
end

function addon:TestAlarm()
    TriggerAlarm()
end

function addon:ToggleEnabled()
    db.profile.enabled = not db.profile.enabled
    if db.profile.enabled then
        addon:Print("Low HP alarm enabled.")
    else
        addon:Print("Low HP alarm disabled.")
    end
end

function addon:UpdateMinimapButtonPosition(button)
    button = button or self.minimapButton
    if not button or not _G.Minimap then
        return
    end
    local radius = _G.Minimap:GetWidth() / 2 + 4
    local angle = math.rad(db.profile.minimap.minimapButtonAngle or 225)
    button:ClearAllPoints()
    button:SetPoint("CENTER", _G.Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function addon:CreateMinimapButton()
    if self.minimapButton or not _G.Minimap then
        return
    end

    local button = CreateFrame("Button", "BearsHPAlarmMinimapButton", _G.Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(_G.Minimap:GetFrameLevel() + 5)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:SetMovable(true)
    button:SetClampedToScreen(true)
    button:RegisterForDrag("LeftButton")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    self:UpdateMinimapButtonPosition(button)

    local function UpdateAngleFromCursor()
        local scale = _G.Minimap:GetEffectiveScale()
        local mapX, mapY = _G.Minimap:GetCenter()
        local cursorX, cursorY = GetCursorPosition()
        cursorX, cursorY = cursorX / scale, cursorY / scale
        db.profile.minimap.minimapButtonAngle = math.deg(math.atan2(cursorY - mapY, cursorX - mapX))
        addon:UpdateMinimapButtonPosition(button)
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
            if addon.OpenOptionsDialog then
                addon.OpenOptionsDialog()
            end
        elseif mouseButton == "RightButton" then
            addon:ToggleEnabled()
        end
    end)

    button:SetShown(not db.profile.minimap.hide)
    self.minimapButton = button
end

function addon:UpdateMinimapButton()
    if self.minimapButton then
        self.minimapButton:SetShown(not db.profile.minimap.hide)
    end
end

function addon:OnInitialize()
    db = LibStub("AceDB-3.0"):New("BearsHPAlarmDB", defaults, true)
    addon.db = db
    addonTable.RegisterOptions(addon)
end

function addon:OnEnable()
    self:CreateMinimapButton()
    healthFrame = healthFrame or CreateFrame("Frame")
    healthFrame:RegisterUnitEvent("UNIT_HEALTH", "player")
    healthFrame:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
    healthFrame:SetScript("OnEvent", CheckHealth)
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
end

function addon:OnDisable()
    if healthFrame then
        healthFrame:UnregisterAllEvents()
        healthFrame:SetScript("OnEvent", nil)
    end
end

local function handleSlash(input)
    input = (input or ""):trim():lower()
    if input == "" then
        if addon.OpenOptionsDialog then
            addon.OpenOptionsDialog()
        end
    elseif input == "test" then
        addon:TestAlarm()
    elseif input == "toggle" then
        addon:ToggleEnabled()
    else
        addon:Print("Commands: /hpalarm, /hpalarm test, /hpalarm toggle")
    end
end

addon:RegisterChatCommand("hpalarm", handleSlash)
addon:RegisterChatCommand("hpa", handleSlash)
