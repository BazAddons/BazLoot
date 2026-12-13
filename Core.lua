-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: host
--
-- Everything BazLoot shows starts as an "entry": one plain table that says
-- what was received, by whom, and how much. Sources (items, money,
-- currency) build entries from the game's events and hand them to
-- host:Push. The stack decides whether an entry is shown, merged into a
-- toast already on screen, or waits its turn. Nothing else talks to the
-- toasts directly, so a new kind of loot only needs a new source.
---------------------------------------------------------------------------
local addonName, private = ...
BazLoot = {}
local host = BazLoot
host.name = addonName

local function Metadata(field)
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
    return get and get(addonName, field)
end
host.version = Metadata("Version") or "dev"

local initialized = false
local loginCallbacks = {}
function host:QueueForLogin(callback)
    if initialized then callback() else loginCallbacks[#loginCallbacks + 1] = callback end
end

host.fontSettings = {}
private.BazSettings:Install(host, { addonName = addonName, fontSettings = host.fontSettings })
host.Theme = host.Skin.Theme

---------------------------------------------------------------------------
-- Saved settings
---------------------------------------------------------------------------

-- Filled by Settings.lua. Every key a setting reads has a default here, so
-- a getter never has to guard against nil.
host.defaults = {}

local function Copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[key] = Copy(item) end
    return result
end
host.Copy = Copy

function host:Get(key)
    local db = BazLootDB
    local value = db and db[key]
    if value == nil then return self.defaults[key] end
    return value
end

local listeners = {}
function host:OnSettingChanged(callback) listeners[#listeners + 1] = callback end

function host:Set(key, value)
    BazLootDB[key] = value
    if key == "fontFace" then self.fontSettings.fontFace = value; self.Theme.RefreshFontObjects() end
    for _, callback in ipairs(listeners) do callback(key, value) end
end

function host:ResetSettings()
    local keep = { lootWindowMigrated = true, foreverFrameMigrated = true, trimSizeMigrated = 3, scaleMigrated = true, bgOpacityMigrated = true, cvarBackup = BazLootDB.cvarBackup, lootCVarBackup = BazLootDB.lootCVarBackup, launcherMode = BazLootDB.launcherMode, minimap = BazLootDB.minimap, minimapAngle = BazLootDB.minimapAngle }
    wipe(BazLootDB)
    for key, value in pairs(keep) do BazLootDB[key] = value end
    for key, value in pairs(self.defaults) do BazLootDB[key] = Copy(value) end
    self.fontSettings.fontFace = BazLootDB.fontFace
    self.Theme.RefreshFontObjects()
    for _, callback in ipairs(listeners) do callback("*") end
end

---------------------------------------------------------------------------
-- Suite plumbing expected by the shared settings library
---------------------------------------------------------------------------

local moduleInfo = { config = { title = "BazLoot" } }
function host:GetModule(name)
    if name == addonName then return moduleInfo end
end

function host:Print(message)
    print("|cffffcc66BazLoot|r: " .. tostring(message))
end

---------------------------------------------------------------------------
-- Entries
---------------------------------------------------------------------------

-- Sources call this. The stack is attached by Toasts/Stack.lua.
function host:Push(entry)
    if not initialized or not self:Get("enabled") then return end
    if not entry or not entry.kind then return end
    self.Stack:Push(entry)
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

host.commands = {}
function host:AddCommand(name, desc, handler)
    self.commands[name] = { desc = desc, handler = handler }
end

function host:Command(message)
    local command, rest = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = (command or ""):lower()
    if command == "" or command == "settings" or command == "options" then return self:ShowOptions() end
    local entry = self.commands[command]
    if entry then return entry.handler(rest) end
    self:Print("Commands:")
    local names = {}
    for name in pairs(self.commands) do names[#names + 1] = name end
    table.sort(names)
    print("  |cffffd100/bl|r  open settings")
    for _, name in ipairs(names) do
        print(("  |cffffd100/bl %s|r  %s"):format(name, self.commands[name].desc))
    end
end

---------------------------------------------------------------------------
-- Start-up
---------------------------------------------------------------------------

local initializers = {}
-- Modules register what they need to do once the saved variables exist.
function host:OnInitialize(callback) initializers[#initializers + 1] = callback end

function host:Initialize()
    if initialized then return end
    BazLootDB = type(BazLootDB) == "table" and BazLootDB or {}
    -- Early previews saved "show" as the loot window default; move them
    -- to the new default once, leaving later choices alone.
    -- The Forever style's first frame was the loot alert art; copper trim
    -- replaced it as the default, so move anyone still on the old one.
    if not BazLootDB.foreverFrameMigrated then
        if BazLootDB.foreverFrame == "classic" then BazLootDB.foreverFrame = nil end
        BazLootDB.foreverFrameMigrated = true
    end
    -- Copper trim size: 100% now means the thickness of Forever's own
    -- windows (it used to read 60%), so saved values are rescaled.
    if (BazLootDB.trimSizeMigrated or 0) < 3 then
        local size = BazLootDB.trimSize
        if size == 1 or size == 0.85 then size = nil end -- earlier defaults
        if size then
            size = math.floor(size / 0.6 * 20 + 0.5) / 20
            if size == 1 then size = nil end
        end
        BazLootDB.trimSize = size
        BazLootDB.trimSizeMigrated = 3
    end
    -- Scale: 100% now means what used to read 85%.
    if not BazLootDB.scaleMigrated then
        local scale = BazLootDB.scale
        if scale == 1 then scale = nil end -- the old default
        if scale then
            scale = math.floor(scale / 0.85 * 20 + 0.5) / 20
            if scale == 1 then scale = nil end
        end
        BazLootDB.scale = scale
        BazLootDB.scaleMigrated = true
    end
    -- The background default went from 70% to 55%; 70% was the old default,
    -- not a choice, so it follows the new one.
    if not BazLootDB.bgOpacityMigrated then
        local opacity = tonumber(BazLootDB.bgOpacity)
        if opacity and math.abs(opacity - 0.7) < 0.001 then BazLootDB.bgOpacity = nil end
        BazLootDB.bgOpacityMigrated = true
    end
    -- "Forever thin" is now called BazSkin: the suite's own look, from BazLib.
    if BazLootDB.style == "foreverThin" then BazLootDB.style = "bazSkin" end
    if not BazLootDB.lootWindowMigrated then
        BazLootDB.lootWindow = nil
        BazLootDB.lootWindowMigrated = true
    end
    for key, value in pairs(self.defaults) do
        if BazLootDB[key] == nil or type(BazLootDB[key]) ~= type(value) then BazLootDB[key] = Copy(value) end
    end
    self.fontSettings.fontFace = BazLootDB.fontFace
    self.Theme.RefreshFontObjects()
    initialized = true

    SLASH_BAZLOOT1, SLASH_BAZLOOT2 = "/bazloot", "/bl"
    SlashCmdList.BAZLOOT = function(msg) self:Command(msg) end

    for _, callback in ipairs(initializers) do callback() end
    for _, callback in ipairs(loginCallbacks) do callback() end
    loginCallbacks = {}

    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("BazLootNotifier") then
        self:Print("BazLootNotifier is also enabled. BazLoot replaces it - disable it to avoid two sets of loot popups.")
    end
end

function host:IsReady() return initialized end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_LOGIN" or (event == "ADDON_LOADED" and name == addonName and IsLoggedIn()) then
        host:Initialize()
    end
end)
