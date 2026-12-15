-- SPDX-License-Identifier: MIT
---------------------------------------------------------------------------
-- BazLoot: where its settings open from (BazLib's launcher): a minimap
-- button, the addon compartment menu, or off.
---------------------------------------------------------------------------
local _, private = ...
local host = BazLoot
host.launcher = private.BazLauncher:Create({
    name = "BazLoot", icon = "Interface\\Icons\\INV_Box_03",
    version = function() return host.version end,
    store = function() return BazLootDB end,
    settings = function() host:ShowOptions() end,
    rightClick = { "show sample popups", function() host:Preview() end },
})
host.launcher:AddToSettings(host.settingsSpec)
host:OnInitialize(function() host.launcher:Initialize() end)
