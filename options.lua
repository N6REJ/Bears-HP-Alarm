local addonName, addonTable = ...

local PANEL_NAME = "BearsHPAlarmOptionsFrame"

local panel
local enabledCheck, flashCheck, minimapCheck
local thresholdSlider, thresholdText
local refreshing = false

-- Textures use the same file IDs as Bears Greeter's checkbox, which displays
-- correctly on Forever. The stock UICheckButtonTemplate does not show a check.
local function SetCheck(cb, value)
    cb.checked = value and true or false
    cb.check:SetShown(cb.checked)
end

local function SetThreshold(value)
    local db = addonTable.db
    value = math.min(addonTable.THRESHOLD_MAX, math.max(addonTable.THRESHOLD_MIN, math.floor(value + 0.5)))
    db.threshold = value
    thresholdText:SetText("Alarm at or below: " .. value .. "%")
end

local function Refresh()
    local db = addonTable.db
    refreshing = true
    SetCheck(enabledCheck, db.enabled)
    SetCheck(flashCheck, db.screenFlash)
    SetCheck(minimapCheck, not db.minimap.hide)
    thresholdSlider:SetValue(addonTable.GetThreshold())
    thresholdText:SetText("Alarm at or below: " .. addonTable.GetThreshold() .. "%")
    refreshing = false
end

local function CreateCheckbox(parent, label, x, y, onChange)
    local cb = CreateFrame("Button", nil, parent)
    cb:SetSize(24, 24)
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)

    local box = cb:CreateTexture(nil, "ARTWORK")
    box:SetAllPoints()
    box:SetTexture(130755) -- Interface\Buttons\UI-CheckBox-Up

    local check = cb:CreateTexture(nil, "OVERLAY")
    check:SetAllPoints()
    check:SetTexture(130751) -- Interface\Buttons\UI-CheckBox-Check
    cb.check = check

    local highlight = cb:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetTexture(130753) -- Interface\Buttons\UI-CheckBox-Highlight
    highlight:SetBlendMode("ADD")

    local text = cb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    text:SetText(label)

    cb:SetScript("OnClick", function(self)
        SetCheck(self, not self.checked)
        if not refreshing then
            onChange(self.checked)
        end
    end)
    SetCheck(cb, false)
    return cb
end

local function CreateThresholdSlider(parent)
    local slider = CreateFrame("Slider", "BearsHPAlarmThresholdSlider", parent, "BackdropTemplate")
    slider:SetOrientation("HORIZONTAL")
    slider:SetHeight(17)
    slider:SetWidth(284)
    slider:SetHitRectInsets(0, 0, -10, 0)
    slider:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:SetMinMaxValues(addonTable.THRESHOLD_MIN, addonTable.THRESHOLD_MAX)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    slider:SetValue(addonTable.GetThreshold())
    slider:SetScript("OnValueChanged", function(_, value)
        if not refreshing then
            SetThreshold(value)
        end
    end)

    local low = slider:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    low:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 2, 3)
    low:SetText(addonTable.THRESHOLD_MIN .. "%")

    local high = slider:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    high:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", -2, 3)
    high:SetText(addonTable.THRESHOLD_MAX .. "%")

    return slider
end

local function CreatePanel()
    panel = CreateFrame("Frame", PANEL_NAME, UIParent, "BackdropTemplate")
    panel:SetSize(340, 270)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 8, right = 8, top = 8, bottom = 8 },
    })
    table.insert(UISpecialFrames, PANEL_NAME)

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", panel, "TOP", 0, -16)
    title:SetText("Bears HP Alarm")

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -4, -4)

    enabledCheck = CreateCheckbox(panel, "Enable alarm", 24, -44, function(value)
        addonTable.SetEnabled(value)
    end)

    thresholdText = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    thresholdText:SetPoint("TOPLEFT", panel, "TOPLEFT", 28, -86)

    thresholdSlider = CreateThresholdSlider(panel)
    thresholdSlider:SetPoint("TOPLEFT", panel, "TOPLEFT", 28, -112)

    flashCheck = CreateCheckbox(panel, "Screen flash", 24, -150, function(value)
        addonTable.db.screenFlash = value
    end)

    minimapCheck = CreateCheckbox(panel, "Show minimap button", 24, -176, function(value)
        addonTable.SetMinimapShown(value)
    end)

    local test = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    test:SetSize(130, 24)
    test:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 24, 18)
    test:SetText("Test alarm")
    test:SetScript("OnClick", function()
        addonTable.TestAlarm()
    end)

    local done = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    done:SetSize(100, 24)
    done:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -24, 18)
    done:SetText("Close")
    done:SetScript("OnClick", function()
        panel:Hide()
    end)

end

function addonTable.OpenOptions()
    if not addonTable.db then
        return
    end
    if not panel then
        CreatePanel()
    end
    panel:Show()
    local ok, err = pcall(Refresh)
    if not ok then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Bears HP Alarm options error:|r " .. tostring(err))
        addonTable.DebugLog("options error: %s", tostring(err))
    end
end
