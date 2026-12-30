local addonName, addonTable = ...

function addonTable.RegisterOptions(addon)
    local function db()
        return addon.db.profile
    end

    local options = {
        type = "group",
        name = "Bears HP Alarm",
        args = {
            about = {
                type = "description",
                order = 0,
                width = "full",
                fontSize = "medium",
                name = "Plays an alarm during combat when your health drops to or below the threshold.",
            },
            enabled = {
                type = "toggle",
                order = 1,
                width = "full",
                name = "Enable alarm",
                desc = "Turn the low health alarm on or off.",
                get = function() return db().enabled end,
                set = function(_, value) db().enabled = value end,
            },
            threshold = {
                type = "range",
                order = 2,
                width = "full",
                name = "Alarm threshold (%)",
                desc = "Sound the alarm when your health is at or below this percentage during combat.",
                min = 10,
                max = 50,
                step = 1,
                get = function() return db().threshold end,
                set = function(_, value) db().threshold = value end,
            },
            screenFlash = {
                type = "toggle",
                order = 2.5,
                width = "full",
                name = "Screen flash",
                desc = "Flash the screen red when the alarm sounds.",
                get = function() return db().screenFlash end,
                set = function(_, value) db().screenFlash = value end,
            },
            minimap = {
                type = "toggle",
                order = 3,
                width = "full",
                name = "Show minimap button",
                desc = "Show or hide the minimap button. Drag it to move it around the minimap.",
                get = function() return not db().minimap.hide end,
                set = function(_, value)
                    db().minimap.hide = not value
                    addon:UpdateMinimapButton()
                end,
            },
            actionsHeader = {
                type = "header",
                order = 10,
                name = "Actions",
            },
            test = {
                type = "execute",
                order = 11,
                width = "relative",
                relWidth = 0.48,
                name = "Test alarm",
                desc = "Play the alarm sound and screen flash now, even if the alarm is off.",
                func = function()
                    addon:TestAlarm()
                end,
            },
        },
    }

    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, options)
    LibStub("AceConfigDialog-3.0"):AddToBlizOptions(addonName, "Bears HP Alarm")

    addon.OpenOptionsDialog = function()
        LibStub("AceConfigDialog-3.0"):Open(addonName)
    end
end
