-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: where its settings open from (BazLib's launcher): a minimap
-- button, the addon compartment menu, or off.
---------------------------------------------------------------------------
local _, private = ...
local host = BazLoot
host.launcher = private.BazLauncher:Create({
    name = "BazLoot", icon = "Interface\\Icons\\INV_Misc_Bag_10",
    version = function() return host.version end,
    store = function() return BazLootDB end,
    click = function(button)
        if button == "RightButton" then host:Preview() else host:ShowOptions() end
    end,
    hints = { "Click for settings", "Right-click for sample popups" },
})
host.launcher:AddToSettings(host.settingsSpec)
host:OnInitialize(function() host.launcher:Initialize() end)
