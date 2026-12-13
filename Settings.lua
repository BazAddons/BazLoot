-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: every setting, in one spec
--
-- Each entry names its default here, beside the control that changes it,
-- so the two can never drift apart. Options.lua decides which sections
-- appear on which page.
---------------------------------------------------------------------------
local host = BazLoot
local Media = host.Media

local spec = { sections = {}, entries = {} }
host.settingsSpec = spec

local function Section(key, label, order) spec.sections[key] = { label = label, order = order } end

local order = 0
local function Add(section, key, label, kind, default, extra)
    order = order + 1
    local entry = extra or {}
    entry.key, entry.label, entry.type, entry.section, entry.order = key, label, kind, section, order
    if default ~= nil then
        host.defaults[key] = default
        entry.get = entry.get or function() return host:Get(key) end
        entry.set = entry.set or function(_, value) host:Set(key, value) end
    end
    spec.entries[#spec.entries + 1] = entry
    return entry
end

local function Button(section, key, label, func, extra)
    local entry = extra or {}
    entry.func = func
    return Add(section, key, label, "execute", nil, entry)
end

local function Off(key) return function() return not host:Get(key) end end

local function Choices(list)
    local values, sorting = {}, {}
    for _, pair in ipairs(list) do values[pair[1]] = pair[2]; sorting[#sorting + 1] = pair[1] end
    return values, sorting
end

local qualityValues, qualitySorting = Media.QualityChoices()
local effectValues, effectSorting = Media.QualityChoices(false)

---------------------------------------------------------------------------
-- General
---------------------------------------------------------------------------

Section("general", "BazLoot", 1)
Add("general", "enabled", "Enable loot popups", "toggle", true, {
    desc = "Turn every BazLoot popup on or off. Settings are kept either way.",
    set = function(_, value) host:Set("enabled", value); if not value then host.Stack:Clear() end end,
})
Button("general", "preview", "Show sample popups", function() host:Preview() end, {
    desc = "Plays a spread of example loot - every quality, money, currency and a party member's find - so you can see your settings. Also /bl test.",
})

-- Shown at the top of the pages where looks and motion are adjusted.
Section("preview", "Preview", 0)
Add("preview", "pinSamples", "Keep sample popups on screen", "toggle", nil, {
    desc = "Shows the samples and holds them there while you change settings. They leave when you untick this or close the settings window. Also /bl pin.",
    get = function() return host:AreSamplesPinned() end,
    set = function(_, value) host:SetSamplesPinned(value) end,
})
Button("preview", "replaySamples", "Replay entrance", function() host:ReplaySamples() end, {
    desc = "Plays the samples' arrival again. Changing an entrance or motion setting replays them for you while they are pinned.",
})

Section("position", "Position and stacking", 2)
Add("position", "locked", "Lock position", "toggle", true, {
    desc = "Unlock to show the anchor. Drag it where you want the popups, then right-click it or tick this again. Also /bl unlock.",
})
Button("position", "resetPosition", "Reset position", function() host.Stack:ResetPosition() end)
host.defaults.position = { point = "LEFT", relativePoint = "LEFT", x = 10, y = -145 }
Add("position", "growth", "Stack direction", "select", "up", {
    values = { up = "Upward", down = "Downward" }, sorting = { "up", "down" },
    desc = "Which way the column of popups grows from the anchor.",
})
Add("position", "newestAt", "Newest popup", "select", "near", {
    values = { near = "Nearest the anchor", far = "Furthest from the anchor" }, sorting = { "near", "far" },
    desc = "Nearest the anchor pushes older popups along. Furthest adds each new one to the end of the column.",
})
Add("position", "maxToasts", "Most popups at once", "slider", 6, { min = 1, max = 12, step = 1 })
Add("position", "overflow", "When the column is full", "select", "replace", {
    values = { replace = "Retire the oldest", queue = "Wait for space" }, sorting = { "replace", "queue" },
})
Add("position", "spacing", "Gap between popups", "slider", 6, { min = 0, max = 24, step = 1 })

Section("lootwindow", "Blizzard loot window", 2.5)
Add("lootwindow", "lootWindow", "Loot window", "select", "hide", {
    values = {
        show = "Show it as normal",
        hideAuto = "Hide it when auto-looting",
        hide = "Hide it and pick up everything",
    },
    sorting = { "show", "hideAuto", "hide" },
    desc = "Hide it when auto-looting stops the window flashing open while the game loots for you; looting by hand still opens it. "
        .. "Hide it and pick up everything loots every corpse, chest and node for you with no window at all. "
        .. "Either way, the window opens if anything is left behind - a full bag, a group roll or an item that needs confirming.",
})
Add("lootwindow", "instantLoot", "Instant loot", "toggle", true, {
    desc = "Takes the loot the moment the game has it ready, instead of waiting for the window and the game's own auto-loot pace. Corpses empty as soon as you click them.",
})

Section("pickup", "What gets picked up", 2.6)
local function NoPickup() return not host:Get("pickupFilter") end
-- The quality and type rules only apply to the "always" filter.
local function NoRules() return NoPickup() or host:Get("pickupWhen") ~= "always" end
Add("pickup", "pickupFilter", "Let BazLoot choose what to pick up", "toggle", false, {
    desc = "BazLoot does the auto-looting and takes only what passes the rules below; the rest stays on the corpse. Money and currency are always taken. "
        .. "While this is on, the game's own Auto Loot setting is switched off (it would take everything first) and comes back when you turn this off. "
        .. "Hold Shift as you loot to take everything anyway.",
})
Add("pickup", "pickupWhen", "When to filter", "select", "full", {
    values = { full = "Only when my bags are full", always = "Always, by the rules below" }, sorting = { "full", "always" },
    disabled = NoPickup,
    desc = "Only when my bags are full: everything is picked up while you have room, because leaving loot behind with empty bag space is leaving money on the ground. "
        .. "Once your bags are full, anything worth more than your cheapest junk gets the swap prompt, and only what is not worth a swap is left behind. "
        .. "Always: the quality, gray and type rules below decide every time. Your Never take list applies either way." })
Add("pickup", "pickupQuality", "Lowest quality to take", "select", 0, { values = qualityValues, sorting = qualitySorting,
    disabled = NoRules, desc = "Items below this are left, apart from the exceptions below. Gray items follow their own setting while this is Poor." })
Add("pickup", "pickupGray", "Gray items", "select", "all", {
    values = { all = "Take them all", value = "Take those worth enough", none = "Leave them" }, sorting = { "all", "value", "none" },
    disabled = function() return NoRules() or host:Get("pickupQuality") > 0 end })
Add("pickup", "pickupGrayValue", "Gray stack worth at least (silver)", "slider", 1, { min = 0, max = 100, step = 1,
    disabled = function() return NoRules() or host:Get("pickupQuality") > 0 or host:Get("pickupGray") ~= "value" end,
    desc = "Gray items whose stack sells for less than this many silver are left behind." })
Add("pickup", "pickupQuest", "Always take quest items", "toggle", true, { disabled = NoRules })
Add("pickup", "pickupTradeGoods", "Always take crafting materials", "toggle", true, { disabled = NoRules,
    desc = "Cloth, herbs, ore, leather, meat and other trade goods, whatever their quality." })
Add("pickup", "pickupAlways", "Always take", "input", "", { disabled = NoPickup,
    desc = "Item names or IDs, separated by commas. Part of a name is enough. With full bags, these always count as worth a swap." })
Add("pickup", "pickupNever", "Never take", "input", "", { disabled = NoPickup,
    desc = "Item names or IDs, separated by commas. Never beats every other rule." })
Add("pickup", "pickupFloat", "Show \"Filtered\" above your head", "toggle", true, { disabled = NoPickup,
    desc = "A small word drifts up and fades whenever the filter leaves something on a corpse, so you know it was the filter." })
Add("pickup", "pickupReport", "Say in chat what was left behind", "toggle", true, { disabled = NoPickup,
    desc = "Names each item the filter leaves on a corpse and why, once per corpse." })
Add("pickup", "pickupLeftover", "What the filter leaves", "select", "close", {
    values = { close = "Leave it on the corpse", window = "Show it in the loot window" }, sorting = { "close", "window" },
    disabled = NoPickup })
Button("pickup", "pickupExplain", "Explain the open loot", function() host:Command("pickup") end, {
    desc = "With a corpse open, prints what the filter takes and leaves, and why. Also /bl pickup." })

Section("timing", "Timing", 3)
Add("timing", "duration", "Seconds on screen", "slider", 5, { min = 2, max = 20, step = 0.5 })
Add("timing", "lingerRare", "Rare finds stay longer", "toggle", true, {
    desc = "Rare items stay one second longer, epics three and legendaries five.",
})
Add("timing", "pauseOnHover", "Pause while the mouse is over a popup", "toggle", true)
Add("timing", "merge", "Combine repeats into one popup", "toggle", true, {
    desc = "Looting more of something that is already showing adds to its count and restarts its timer instead of opening another popup.",
})
Add("timing", "combatMode", "During combat", "select", "show", {
    values = { show = "Show popups", queue = "Hold until combat ends", hide = "Skip them" },
    sorting = { "show", "queue", "hide" },
    desc = "Held popups are combined where they can be and appear when you leave combat.",
})

Section("interaction", "Mouse", 4)
Add("interaction", "showTooltip", "Show the item tooltip on hover", "toggle", true)
Add("interaction", "clickThrough", "Click-through popups", "toggle", false, {
    desc = "Popups ignore the mouse entirely, so you can click the world behind them. Tooltips and right-click to dismiss stop working.",
})
Add("interaction", "clickToDismiss", "Left-click dismisses a popup", "toggle", false, {
    desc = "Right-click always dismisses. Shift-click links the item in chat; Ctrl-click previews it in the dressing room.",
})

---------------------------------------------------------------------------
-- Appearance
---------------------------------------------------------------------------

Section("look", "Style", 10)
Add("look", "style", "Popup style", "select", "forever", {
    values = { glass = "Glass", baz = "Baz Suite panel", ribbon = "Quality ribbon", minimal = "Minimal (no background)", forever = "Forever", foreverThin = "Forever thin" },
    sorting = { "forever", "foreverThin", "glass", "baz", "ribbon", "minimal" },
    desc = "Forever: Forever's own copper window trim, action-button icon and type, as if the game shipped it. Forever thin: the same, with the slim copper border BazBars draws around its bars. Glass: a soft gradient with a light top edge. Baz Suite panel: the flat dark panel the rest of the suite wears. Quality ribbon: a wash of the item's color fading to clear. Minimal: icon and text only.",
})
do
    local values, sorting = {}, {}
    for _, f in ipairs(Media.FOREVER_FRAMES) do values[f[1]] = f[2]; sorting[#sorting + 1] = f[1] end
    Add("look", "foreverFrame", "Forever frame", "select", "copper", { values = values, sorting = sorting,
        disabled = function() return host:Get("style") ~= "forever" end,
        desc = "Copper trim is the border Forever's own windows wear and fits any size. The others are Blizzard's loot alert frames, whose height follows the width." })
    Add("look", "trimSize", "Copper trim size", "slider", 1, { min = 0.5, max = 2, step = 0.05, format = "percent",
        disabled = function() local st = host:Get("style") return not (st == "foreverThin" or (st == "forever" and host:Get("foreverFrame") == "copper")) end })
end
do
    local values, sorting = {}, {}
    for _, key in ipairs(Media.TINT_ORDER) do values[key] = Media.TINTS[key].label; sorting[#sorting + 1] = key end
    Add("look", "bgTint", "Background color", "select", "quality", { values = values, sorting = sorting,
        disabled = function() local st = host:Get("style") return st == "minimal" or st == "forever" or st == "foreverThin" end })
end
Add("look", "bgOpacity", "Background opacity", "slider", 0.55, { min = 0, max = 1, step = 0.05, format = "percent",
    disabled = function() return host:Get("style") == "minimal" end })
Add("look", "edgeColor", "Border", "select", "quality", {
    values = { quality = "Item quality color", gold = "Suite gold", none = "No border" }, sorting = { "quality", "gold", "none" },
    disabled = function() local s = host:Get("style") return s == "minimal" or s == "ribbon" or s == "forever" or s == "foreverThin" end,
    desc = "Used by the Glass and Baz Suite panel styles.",
})
local function NotForever() local s = host:Get("style") return s == "forever" or s == "foreverThin" end
Add("look", "accentBar", "Quality stripe on the edge", "toggle", true, { disabled = NotForever })
Add("look", "shadow", "Drop shadow", "toggle", true, { disabled = NotForever })
Add("look", "showTimer", "Countdown bar", "toggle", true, { disabled = NotForever, desc = "A thin bar along the bottom showing how long each popup has left." })

Section("size", "Size", 11)
Add("size", "scale", "Scale", "slider", 1, { min = 0.5, max = 2, step = 0.05, format = "percent" })
Add("size", "width", "Width", "slider", 300, { min = 180, max = 480, step = 5 })
Add("size", "iconSize", "Icon size", "slider", 38, { min = 24, max = 64, step = 1, desc = "The popup's height follows the icon." })

Section("icon", "Icon", 12)
Add("icon", "iconSide", "Icon side", "select", "left", { values = { left = "Left", right = "Right" }, sorting = { "left", "right" } })
Add("icon", "iconBorder", "Icon frame", "select", "line", {
    values = { blizzard = "Loot frame (quality)", line = "Thin quality line", none = "None" }, sorting = { "blizzard", "line", "none" },
})
Add("icon", "countStyle", "Show the count", "select", "right", {
    values = { right = "Large, beside the name", icon = "On the icon, like a bag slot" }, sorting = { "right", "icon" },
})

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------

Section("text", "Text", 20)
Add("text", "fontFace", "Font", "select", "baz", {
    values = function()
        local values = { game = "Game default" }
        for _, face in ipairs(host.Theme.FontFaces()) do values[face.key] = face.key == "baz" and "DorisPP (Baz Suite)" or face.label end
        return values
    end,
    desc = "Fonts are checked against this client's language; characters a face cannot draw fall back to one that can.",
})
Add("text", "nameSize", "Name size", "slider", 13, { min = 9, max = 20, step = 1 })
Add("text", "detailSize", "Detail size", "slider", 11, { min = 8, max = 16, step = 1 })
Add("text", "fontOutline", "Outline", "select", "", { values = Media.OUTLINES, sorting = { "", "OUTLINE", "THICKOUTLINE" } })
Add("text", "textShadow", "Text shadow", "toggle", true)

Section("details", "Details line", 21)
Add("details", "showDetail", "Show a details line under the name", "toggle", true)
Add("details", "showItemLevel", "Item level", "toggle", true, { disabled = Off("showDetail") })
Add("details", "showItemType", "Item type and slot", "toggle", true, { disabled = Off("showDetail") })
Add("details", "showBagCount", "How many you now carry", "toggle", false, { disabled = Off("showDetail") })
Add("details", "showSellValue", "Vendor value", "toggle", false, { disabled = Off("showDetail") })
Add("details", "showTag", "Where it came from (Looted, Sold, Need...)", "toggle", false, {
    desc = "A small label in the corner: Looted, Received, Created, Sold, Mail, Quest reward, or how you won a roll.",
})
Add("details", "colorCurrency", "Color currency names by quality", "toggle", true)
Add("details", "showOwner", "Name who looted it", "toggle", true, { desc = "For loot that went to someone else in your group." })
Add("details", "ownerPosition", "Their name goes", "select", "detail", {
    values = { detail = "On the details line", name = "Before the item name" }, sorting = { "detail", "name" },
    disabled = Off("showOwner"),
})

---------------------------------------------------------------------------
-- Animation
---------------------------------------------------------------------------

Section("motion", "Motion", 30)
Add("motion", "enterStyle", "Entrance", "select", "slide", {
    values = {
        slide = "Slide in from the nearer edge", slideLeft = "Slide in from the left", slideRight = "Slide in from the right",
        rise = "Rise into place", drop = "Drop and bounce", pop = "Pop", zoom = "Zoom in", fade = "Fade", none = "Appear instantly",
    },
    sorting = { "slide", "slideLeft", "slideRight", "rise", "drop", "pop", "zoom", "fade", "none" },
})
Add("motion", "motion", "Feel", "select", "springy", {
    values = { smooth = "Smooth", springy = "Springy", elastic = "Elastic", bounce = "Bouncy" },
    sorting = { "smooth", "springy", "elastic", "bounce" },
    desc = "How slides and rises settle into place.",
})
Add("motion", "exitStyle", "Exit", "select", "fade", {
    values = { fade = "Fade", slide = "Slide away", shrink = "Shrink", rise = "Float up", none = "Vanish" },
    sorting = { "fade", "slide", "shrink", "rise", "none" },
})
Add("motion", "animSpeed", "Animation speed", "slider", 1, { min = 0.5, max = 2, step = 0.1, format = "percent" })
Add("motion", "iconPop", "Icon pops in", "toggle", true)
Add("motion", "mergeBump", "Bump when the count goes up", "toggle", true)

Section("effects", "Effects by rarity", 31)
Add("effects", "glowQuality", "Glow behind the icon", "select", 3, { values = effectValues, sorting = effectSorting,
    desc = "A pulsing glow for items of this quality or better." })
Add("effects", "sheenQuality", "Shine sweeping across", "select", 3, { values = effectValues, sorting = effectSorting })
Add("effects", "sheenRepeat", "Repeat the shine", "toggle", true, {
    disabled = function() return host:Get("sheenQuality") == 99 end })
Add("effects", "sparkleQuality", "Sparkles", "select", 4, { values = effectValues, sorting = effectSorting })
Add("effects", "entranceFlash", "Flash on arrival", "toggle", true)
Add("effects", "flashQuality", "Flash for", "select", 3, { values = effectValues, sorting = effectSorting,
    disabled = Off("entranceFlash") })
Add("effects", "moneyEffects", "Effects on money popups", "toggle", false)

---------------------------------------------------------------------------
-- Filters
---------------------------------------------------------------------------

Section("items", "Your items", 40)
Add("items", "showItems", "Show items you receive", "toggle", true)
Add("items", "minQuality", "Lowest quality shown", "select", 0, { values = qualityValues, sorting = qualitySorting,
    disabled = Off("showItems") })
Add("items", "alwaysQuest", "Always show quest items", "toggle", true, { disabled = Off("showItems") })
Add("items", "showReceived", "Quest rewards, mail and purchases", "toggle", true, { disabled = Off("showItems"),
    desc = "Items handed to you rather than looted." })
Add("items", "showCreated", "Items you craft", "toggle", true, { disabled = Off("showItems") })
Add("items", "ignoreList", "Never show", "input", "", {
    desc = "Item names or IDs, separated by commas. Part of a name is enough: \"potion\" hides every potion.",
})
Add("items", "alwaysList", "Always show", "input", "", {
    desc = "Item names or IDs that bypass the quality filter, separated by commas.",
})

Section("group", "Group loot", 41)
Add("group", "showGroup", "Show what party and raid members loot", "toggle", true)
Add("group", "groupQuality", "Lowest quality shown", "select", 2, { values = qualityValues, sorting = qualitySorting,
    disabled = Off("showGroup") })

Section("money", "Money", 42)
Add("money", "showMoney", "Show money", "toggle", true)
Add("money", "moneyMin", "Smallest amount shown", "select", 0, {
    values = { [0] = "Any amount", [100] = "1 silver", [1000] = "10 silver", [10000] = "1 gold", [100000] = "10 gold" },
    sorting = { 0, 100, 1000, 10000, 100000 }, disabled = Off("showMoney"),
})
Add("money", "moneyFromVendor", "From selling to vendors", "toggle", true, { disabled = Off("showMoney") })
Add("money", "moneyFromMail", "From mail and the auction house", "toggle", true, { disabled = Off("showMoney") })
Add("money", "moneyFromQuest", "From quest rewards", "toggle", true, { disabled = Off("showMoney") })
Add("money", "moneyFromTrade", "From trades", "toggle", true, { disabled = Off("showMoney") })
Add("money", "showMoneySpent", "Also show money spent", "toggle", false, { disabled = Off("showMoney"),
    desc = "Purchases, repairs and flights, shown with a gray icon." })

Section("currency", "Currencies", 43)
Add("currency", "showCurrency", "Show currencies", "toggle", true)
Add("currency", "currencyQuality", "Lowest quality shown", "select", 0, { values = qualityValues, sorting = qualitySorting,
    disabled = Off("showCurrency") })
Add("currency", "showCurrencyTotal", "Show your new total", "toggle", true, { disabled = Off("showCurrency") })

---------------------------------------------------------------------------
-- Sound
---------------------------------------------------------------------------

Section("sound", "Sound", 50)
local soundValues = function() return (Media.SoundChoices()) end
local soundSorting = function() local _, sorting = Media.SoundChoices() return sorting end
Add("sound", "sound", "Play sounds", "toggle", true)
Add("sound", "soundQuality", "Play a sound for items of", "select", 4, { values = effectValues, sorting = effectSorting,
    disabled = Off("sound"), desc = "This quality or better. Legendaries have their own sound below." })
Add("sound", "soundRare", "Sound for those items", "select", "epic", { values = soundValues, sorting = soundSorting,
    disabled = Off("sound") })
Add("sound", "soundLegendary", "Sound for legendaries", "select", "legendary", { values = soundValues, sorting = soundSorting,
    disabled = Off("sound") })
Add("sound", "soundMoney", "Sound for money", "select", "none", { values = soundValues, sorting = soundSorting,
    disabled = Off("sound") })
Add("sound", "soundCurrency", "Sound for currencies", "select", "none", { values = soundValues, sorting = soundSorting,
    disabled = Off("sound") })
Add("sound", "soundChannel", "Volume channel", "select", "Master", {
    values = { Master = "Master", SFX = "Effects", Dialog = "Dialog", Ambience = "Ambience" },
    sorting = { "Master", "SFX", "Dialog", "Ambience" }, disabled = Off("sound"),
})
Button("sound", "testSound", "Play the epic sound", function() Media.PlaySound(host:Get("soundRare")) end, { disabled = Off("sound") })

---------------------------------------------------------------------------
-- Bags: the cheapest junk
---------------------------------------------------------------------------

local function NoJunk() return not host:Get("junkMarker") end
Section("quest", "Quest rewards", 57)
Add("quest", "questRewardMarker", "Mark the reward worth the most", "toggle", true, {
    desc = "When a quest lets you choose a reward, the one that sells to a vendor for the most gets a gold coin in its corner, and its tooltip says what it sells for. Shown when handing in the quest, in the quest log and on the map. Left off when every choice sells for the same.",
})
Section("swap", "Bags full: swap junk for loot", 56)
local function NoSwap() return not host:Get("swapEnabled") end
Add("swap", "swapEnabled", "Offer to swap junk for better loot", "toggle", true, {
    desc = "When your bags are full and a corpse holds something worth more than your cheapest junk, a prompt offers the trade. "
        .. "One click (or the key you bind under Key Bindings > AddOns > BazLoot) deletes the junk and takes the loot. "
        .. "The game only lets an item be deleted when you click or press a key, so this never happens on its own. Only gray items are ever deleted." })
Add("swap", "swapConfirm", "Ask again before deleting junk worth (silver)", "slider", 0, { min = 0, max = 100, step = 1, disabled = NoSwap,
    desc = "Junk worth at least this much gets a second yes/no before it goes. 0 never asks." })
Add("swap", "swapSound", "Play a sound when the prompt appears", "toggle", true, { disabled = NoSwap })
Add("swap", "swapReport", "Say in chat what was deleted", "toggle", true, { disabled = NoSwap })

Section("junk", "Cheapest junk", 55)
Add("junk", "junkMarker", "Mark the cheapest junk in your bags", "toggle", true, {
    desc = "The gray item whose whole stack sells for the least gets a mark, so you know what to throw away when your bags are full. Works in Blizzard's bags and in Baganator.",
})
Add("junk", "junkStyle", "Mark", "select", "both", {
    values = { both = "Icon and red glow", icon = "Icon only", glow = "Red glow only" }, sorting = { "both", "icon", "glow" },
    disabled = NoJunk,
})
do
    local values, sorting = {}, {}
    for _, icon in ipairs(host.Junk.ICONS) do values[icon[1]] = icon[2]; sorting[#sorting + 1] = icon[1] end
    Add("junk", "junkIcon", "Icon", "select", "redx", { values = values, sorting = sorting,
        disabled = function() return NoJunk() or host:Get("junkStyle") == "glow" end })
end
Add("junk", "junkIconSize", "Icon size", "slider", 1, { min = 0.5, max = 2, step = 0.05, format = "percent",
    disabled = function() return NoJunk() or host:Get("junkStyle") == "glow" end })
Add("junk", "junkPulse", "Pulse the glow", "toggle", true, {
    disabled = function() return NoJunk() or host:Get("junkStyle") == "icon" end })
Add("junk", "junkWhenFree", "Only when free slots are at most", "slider", 0, { min = 0, max = 20, step = 1,
    desc = "0 marks it all the time. Otherwise the mark appears only once your bags are down to this many free slots.",
    disabled = NoJunk })
Add("junk", "junkTooltip", "Say so in its tooltip", "toggle", true, { disabled = NoJunk })
Button("junk", "junkReport", "Which item is it?", function() host:Command("junk") end, {
    desc = "Prints the cheapest junk in chat. Also /bl junk." })

---------------------------------------------------------------------------
-- World sparkles
---------------------------------------------------------------------------

local World = host.World
local colorValues, colorSorting = World.ColorChoices()
local function NoWorld() return not host:Get("worldSparkles") end

Section("world", "Sparkles in the world", 60)
Add("world", "worldSparkles", "Sparkle herbs, ore and quest objects", "toggle", true, {
    desc = "The game picks the nearest thing you could interact with; BazLoot makes it sparkle. One object at a time, within about 15 yards, and not during combat.",
})
Button("world", "previewSparkles", "Preview sparkles", function() World:Preview() end, {
    desc = "Shows a sparkle for each kind of object in the middle of the screen, cycling through out of reach, in reach and can't gather. Also /bl sparkles.",
})
Add("world", "sparkleManageCVars", "Switch on the game settings sparkles need", "toggle", true, {
    desc = "Turns on the Interact key, lets it look all around you, and gives world objects the nameplate the sparkle hangs on. Your previous values are restored if you turn sparkles off.",
    disabled = NoWorld,
})
Add("world", "sparkleHideIcon", "Hide the game's interact icon", "toggle", true, {
    desc = "Removes the icon the game floats over the nearest object, so only the sparkle shows. This also hides the soft-target icon on enemy and friendly nameplates. Takes effect after /reload; untick to bring the icon back.",
    disabled = NoWorld,
})
Add("world", "interactStatus", nil, "note", nil, {
    text = "",
})

Section("worldKinds", "What sparkles", 61)
for _, row in ipairs({
    { "Ore", "sparkleOre", "sparkleOreColor", true, "copper" },
    { "Herbs", "sparkleHerbs", "sparkleHerbColor", true, "green" },
    { "Quest objects", "sparkleQuest", "sparkleQuestColor", true, "gold" },
    { "Chests, lockboxes and other loot", "sparkleChests", "sparkleChestColor", true, "teal" },
    { "Corpses with loot (the game already sparkles most)", "sparkleCorpses", "sparkleCorpseColor", false, "white" },
}) do
    local label, toggle, color, on, colorDefault = row[1], row[2], row[3], row[4], row[5]
    Add("worldKinds", toggle, label, "toggle", on, { disabled = NoWorld })
    Add("worldKinds", color, "Color", "select", colorDefault, { values = colorValues, sorting = colorSorting,
        disabled = function() return NoWorld() or not host:Get(toggle) end })
end

Section("worldLook", "Sparkle look", 62)
Add("worldLook", "sparkleSize", "Glint size", "slider", 1, { min = 0.4, max = 2.5, step = 0.05, format = "percent", disabled = NoWorld })
Add("worldLook", "sparkleCount", "Number of glints", "slider", 8, { min = 2, max = 16, step = 1, disabled = NoWorld })
Add("worldLook", "sparkleSpread", "Spread", "slider", 50, { min = 16, max = 140, step = 2, disabled = NoWorld,
    desc = "How wide the cluster of glints is, in pixels." })
Add("worldLook", "sparkleBrightness", "Brightness", "slider", 1, { min = 0.3, max = 1.5, step = 0.05, format = "percent", disabled = NoWorld })
Add("worldLook", "sparkleSpeed", "Twinkle speed", "slider", 1, { min = 0.4, max = 2.5, step = 0.1, format = "percent", disabled = NoWorld })
Add("worldLook", "sparkleOffset", "Height", "slider", -70, { min = -120, max = 60, step = 2, disabled = NoWorld,
    desc = "Moves the sparkle up or down from the object's nameplate. Lower sits closer to the ground." })
Add("worldLook", "sparkleHalo", "Soft glow behind the glints", "toggle", true, { disabled = NoWorld })

Section("worldState", "Sparkle states", 63)
Add("worldState", "sparkleDimFar", "Dim while out of reach", "toggle", true, { disabled = NoWorld })
Add("worldState", "sparkleBurst", "Flare when it comes into reach", "toggle", true, { disabled = NoWorld })
Add("worldState", "sparkleGreyUnable", "Grey when you can't gather it", "toggle", true, { disabled = NoWorld,
    desc = "For example a herb or vein above your skill." })

---------------------------------------------------------------------------
-- Reset
---------------------------------------------------------------------------

Section("reset", "Start over", 90)
Button("reset", "resetAll", "Reset all BazLoot settings", function() host:ResetSettings() end, {
    confirm = true, confirmText = "Reset every BazLoot setting to its default? Your launcher choice is kept.",
})

host.defaults.fontFace = host.defaults.fontFace or "baz"
host:RegisterSettingsSpec(host.name, spec)
