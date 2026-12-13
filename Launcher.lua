-- SPDX-License-Identifier: GPL-2.0-or-later
local _, private = ...
local host = BazLoot
host.launcher = private.BazLauncher:Create({
    name = "BazLoot", icon = "Interface\\Icons\\INV_Misc_Bag_10",
    store = function() return BazLootDB end,
    show = function() host:RegisterMinimapEntry(); host:ShowMinimapButton() end,
    hide = function() host:HideMinimapButton() end,
    click = function() host:ShowOptions() end,
})
host.settingsSpec.sections.minimap = { label = "Launcher", order = 5 }
table.insert(host.settingsSpec.entries, { key = "launcherMode", label = "Settings launcher",
    section = "minimap", order = 0, type = "select", values = host.launcher.values,
    sorting = { "minimap", "compartment", "off" },
    desc = host.launcher.description,
    get = function() return host.launcher:GetMode() end,
    set = function(_, value) host.launcher:SetMode(value) end,
})
host:OnInitialize(function() host.launcher:Initialize() end)
