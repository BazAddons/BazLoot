-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: settings pages
--
-- One spec, shown as five tabs. A page is just a view of the spec, so a
-- setting can never go missing between them.
---------------------------------------------------------------------------
local host = BazLoot

local PAGES = {
    { key = "General", sections = { preview = true, general = true, position = true, timing = true, interaction = true, minimap = true, reset = true },
      intro = "Animated popups for everything you loot. Tick Keep sample popups on screen to watch your changes as you make them, and unlock the position to drag the popups anywhere." },
    { key = "Appearance", sections = { preview = true, look = true, size = true, icon = true, text = true, details = true },
      intro = "How each popup looks. Changes apply to popups already on screen, so keep the samples running while you adjust." },
    { key = "Animation", sections = { preview = true, motion = true, effects = true },
      intro = "How popups arrive and leave, and which finds earn a glow, a shine or sparkles." },
    { key = "Filters", sections = { items = true, group = true, money = true, currency = true },
      intro = "Choose what deserves a popup. Filters never change what you loot - only what BazLoot announces." },
    { key = "Looting", sections = { lootwindow = true, pickup = true, quest = true },
      intro = "How loot is picked up. Instant loot empties a corpse the moment you click it, and the pickup filter takes only what you want, leaving the rest behind. Quest reward choices show which one sells for the most." },
    { key = "Bags", sections = { junk = true, swap = true },
      intro = "Help with full bags. The cheapest piece of junk - the gray item whose stack sells for the least - is marked so you know what to delete first, and when your bags are full a prompt can swap it for better loot in one click." },
    { key = "World", sections = { world = true, worldKinds = true, worldLook = true, worldState = true },
      intro = "Herbs, ore veins, quest objects and chests sparkle as you approach them. The game only lets one object sparkle at a time - the one your Interact key would use - so the nearest one lights up." },
    { key = "Sound", sections = { sound = true },
      intro = "Sounds for the finds worth hearing about. Sounds registered by other addons through LibSharedMedia appear in every list." },
}

-- The shared builder carries the common option fields. Ordering for
-- drop-downs lives on our entries, so copy it across.
local function WithSorting(options)
    local byKey = {}
    for _, entry in ipairs(host.settingsSpec.entries) do byKey[entry.key] = entry end
    for key, widget in pairs(options.args or {}) do
        local entry = byKey[key]
        if entry and entry.sorting then widget.sorting = entry.sorting end
    end
    local status = options.args and options.args.interactStatus
    if status then
        status.name = host.World:InteractKeyOn()
            and "|cff66dd66The game's Interact key is on.|r"
            or "|cffff8040The game's Interact key is off, so nothing can sparkle. Tick the setting above, or turn on Enable Interact Key in Options > Controls.|r"
    end
    return options
end

function host:RegisterBlizzardSettings()
    if self.settingsRegistered then return end
    self.settingsRegistered = true
    self:RegisterOptionsTable(self.name, { name = "BazLoot", type = "group", args = {} })
    self:AddToSettings(self.name, "BazLoot")
    for index, page in ipairs(PAGES) do
        local key = self.name .. "-" .. page.key
        self:RegisterOptionsTable(key, function()
            return WithSorting(self:BuildOptionsTableFromSpec(self.name, {
                name = page.key, only = page.sections, headers = true, intro = page.intro,
            }))
        end)
        self:AddToSettings(key, page.key, self.name, index)
    end
end

function host:ShowOptions()
    self:OpenOptionsPanel(self.name)
end

host:OnInitialize(function() host:RegisterBlizzardSettings() end)

-- Keep an open settings page in step with changes made elsewhere
-- (slash commands, dragging the anchor).
host:OnSettingChanged(function()
    if host.RefreshVisibleOptions then host:RefreshVisibleOptions() end
end)
