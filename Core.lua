-- SPDX-License-Identifier: MIT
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
local _, private = ...

-- Settings, slash commands and start-up come from BazLib's BazHost.
BazLoot = private.BazHost:Create({
    title = "BazLoot",
    db = "BazLootDB",
    slash = { "/bazloot", "/bl" },
    -- A reset keeps the one-time moves below done, and the game settings
    -- BazLoot saved to put back later.
    keep = { "lootWindowMigrated", "foreverFrameMigrated", "trimSizeMigrated", "scaleMigrated",
        "bgOpacityMigrated", "cvarBackup", "lootCVarBackup" },
    migrate = function(db)
        if db.upgradeArrows == nil and BazBagsDB and type(BazBagsDB.upgradeArrows) == "boolean" then
            db.upgradeArrows = BazBagsDB.upgradeArrows
        end
        -- The Forever style's first frame was the loot alert art; copper trim
        -- replaced it as the default, so move anyone still on the old one.
        if not db.foreverFrameMigrated then
            if db.foreverFrame == "classic" then db.foreverFrame = nil end
            db.foreverFrameMigrated = true
        end
        -- Copper trim size: 100% now means the thickness of Forever's own
        -- windows (it used to read 60%), so saved values are rescaled.
        if (db.trimSizeMigrated or 0) < 3 then
            local size = db.trimSize
            if size == 1 or size == 0.85 then size = nil end -- earlier defaults
            if size then
                size = math.floor(size / 0.6 * 20 + 0.5) / 20
                if size == 1 then size = nil end
            end
            db.trimSize = size
            db.trimSizeMigrated = 3
        end
        -- Scale: 100% now means what used to read 85%.
        if not db.scaleMigrated then
            local scale = db.scale
            if scale == 1 then scale = nil end -- the old default
            if scale then
                scale = math.floor(scale / 0.85 * 20 + 0.5) / 20
                if scale == 1 then scale = nil end
            end
            db.scale = scale
            db.scaleMigrated = true
        end
        -- The background default went from 70% to 55%; 70% was the old default,
        -- not a choice, so it follows the new one.
        if not db.bgOpacityMigrated then
            local opacity = tonumber(db.bgOpacity)
            if opacity and math.abs(opacity - 0.7) < 0.001 then db.bgOpacity = nil end
            db.bgOpacityMigrated = true
        end
        -- "Forever thin" is now called BazSkin.
        if db.style == "foreverThin" then db.style = "bazSkin" end
        -- Early previews saved "show" as the loot window default; move them
        -- to the new default once, leaving later choices alone.
        if not db.lootWindowMigrated then
            db.lootWindow = nil
            db.lootWindowMigrated = true
        end
    end,
})
local host = BazLoot

---------------------------------------------------------------------------
-- Entries
---------------------------------------------------------------------------

-- Sources call this. The stack is attached by Toasts/Stack.lua.
function host:Push(entry)
    if not self:IsReady() or not self:Get("enabled") then return end
    if not entry or not entry.kind then return end
    self.Stack:Push(entry)
end
