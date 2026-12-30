local addonName, addonTable = ...

local PANEL_NAME = "BearsHPAlarmOptionsFrame"

local panel
local enabledCheck, flashCheck, minimapCheck
local thresholdText
local refreshing = false

local function SetThreshold(value)
    local db = addonTable.db
    value = math.min(addonTable.THRESHOLD_MAX, math.max(addonTable.THRESHOLD_MIN, value))
    db.threshold = value
    thresholdText:SetText(value .. "%")
end

local function Refresh()
    local db = addonTable.db
    refreshing = true
    enabledCheck:SetChecked(db.enabled)
    flashCheck:SetChecked(db.screenFlash)
    minimapCheck:SetChecked(not db.minimap.hide)
    thresholdText:SetText(addonTable.GetThreshold() .. "%")
    refreshing = false
end

local function CreateCheckbox(parent, label, x, y, onChange)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb:SetScript("OnClick", function(self)
        if not refreshing then
            onChange(self:GetChecked() and true or false)
        end
    end)
    local text = cb.Text or _G[cb:GetName() or ""]
    if not text then
        text = cb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        cb.Text = text
    end
    cb.Text:SetText(label)
    return cb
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

    enabledCheck = CreateCheckbox(panel, "Enable alarm", 24, -48, function(value)
        addonTable.SetEnabled(value)
    end)

    local thresholdLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    thresholdLabel:SetPoint("TOPLEFT", panel, "TOPLEFT", 28, -92)
    thresholdLabel:SetText("Alarm at or below:")

    local minus = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    minus:SetSize(28, 22)
    minus:SetPoint("TOPLEFT", panel, "TOPLEFT", 200, -88)
    minus:SetText("-")
    minus:SetScript("OnClick", function()
        SetThreshold(addonTable.GetThreshold() - 1)
    end)

    thresholdText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    thresholdText:SetPoint("LEFT", minus, "RIGHT", 10, 0)
    thresholdText:SetWidth(40)
    thresholdText:SetJustifyH("CENTER")

    local plus = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    plus:SetSize(28, 22)
    plus:SetPoint("LEFT", thresholdText, "RIGHT", 10, 0)
    plus:SetText("+")
    plus:SetScript("OnClick", function()
        SetThreshold(addonTable.GetThreshold() + 1)
    end)

    local range = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    range:SetPoint("TOPLEFT", panel, "TOPLEFT", 28, -118)
    range:SetText(addonTable.THRESHOLD_MIN .. "% to " .. addonTable.THRESHOLD_MAX .. "%, default 30%")

    flashCheck = CreateCheckbox(panel, "Screen flash", 24, -144, function(value)
        addonTable.db.screenFlash = value
    end)

    minimapCheck = CreateCheckbox(panel, "Show minimap button", 24, -170, function(value)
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

    panel:SetScript("OnShow", Refresh)
end

function addonTable.OpenOptions()
    if not addonTable.db then
        return
    end
    if not panel then
        CreatePanel()
    end
    panel:Show()
end
