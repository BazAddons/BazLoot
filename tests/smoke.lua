-- Loads BazLoot the way the client would and drives it through its paths.
-- Run with: python tests/run.py
local function check(cond, message) if not cond then error(message, 2) end end

local function LiveToasts()
    local n = 0
    for _, toast in ipairs(BazLoot.Stack.active) do if toast.state ~= "done" then n = n + 1 end end
    return n
end

-- The shared library's canvas needs the real Settings UI; page contents
-- are still built and checked below.
BazLoot.AddToSettings = function() end
TestFire("ADDON_LOADED", "BazLoot")
TestFire("PLAYER_LOGIN")
check(BazLoot:IsReady(), "initialized")
check(SlashCmdList.BAZLOOT, "slash command registered")
TestAdvance(0.1)

-- Every settings page builds.
for _, page in ipairs({ "General", "Appearance", "Animation", "Filters", "Sound" }) do
    local entry = BazLoot._optionsTables["BazLoot-" .. page]
    check(entry, "page " .. page .. " registered")
    local options = entry.func()
    local count = 0
    for _ in pairs(options.args) do count = count + 1 end
    check(count > 3, "page " .. page .. " has options")
end

-- Own loot.
TestFire("CHAT_MSG_LOOT", "You receive loot: " .. TestLink(2589, "Linen Cloth") .. "x3.", "Me")
check(LiveToasts() == 1, "linen toast shown")
local toast = BazLoot.Stack.active[1]
check(toast.entry.quantity == 3, "quantity parsed")
check(toast.entry.name == "Linen Cloth", "name filled")
TestAdvance(0.2)

-- Merge.
TestFire("CHAT_MSG_LOOT", "You receive loot: " .. TestLink(2589, "Linen Cloth") .. "x2.", "Me")
check(LiveToasts() == 1 and toast.entry.quantity == 5, "merged into existing toast")

-- Epic helm with item level and slot.
TestFire("CHAT_MSG_LOOT", "You receive loot: " .. TestLink(12345, "Lionheart Helm", "a335ee") .. ".", "Me")
check(LiveToasts() == 2, "helm toast shown")
local helm = BazLoot.Stack.active[1]
check(helm.entry.detail:find("63") and helm.entry.detail:find("Plate Head"), "helm detail: " .. tostring(helm.entry.detail))
check((TestSoundsPlayed or 0) >= 1, "epic sound played")

-- Party member loot.
TestFire("CHAT_MSG_LOOT", "Thalindra-Realm receives loot: " .. TestLink(12345, "Lionheart Helm", "a335ee") .. ".", "Thalindra", "", "", "", "", 0, 0, "", 0, 1, "Player-1-ABC")
check(LiveToasts() == 3, "party toast shown")
check(BazLoot.Stack.active[1].entry.owner == "Thalindra", "owner parsed")
check(BazLoot.Stack.active[1].entry.ownerClass == "MAGE", "owner class")

-- An item the client has not cached yet.
TestUncached[19019] = true
TestFire("CHAT_MSG_LOOT", "You receive loot: " .. TestLink(19019, "Thunderfury", "ff8000") .. ".", "Me")
check(LiveToasts() == 3, "uncached item waits")
TestUncached[19019] = nil
TestFire("GET_ITEM_INFO_RECEIVED", 19019, true)
check(LiveToasts() == 4, "uncached item shown once info arrives")
check(BazLoot.Stack.active[1].entry.quality == 5, "legendary quality")

-- Money from looting.
TestFire("LOOT_OPENED", false, false)
TestMoney = TestMoney + 12345
TestFire("PLAYER_MONEY")
TestFire("LOOT_CLOSED")
local money = BazLoot.Stack.active[1]
check(money.entry.kind == "money" and money.entry.money == 12345 and money.entry.tag == "Looted", "money toast")

-- Currency.
TestFire("CURRENCY_DISPLAY_UPDATE", 1792, 650, 150, 1)
check(BazLoot.Stack.active[1].entry.kind == "currency" and BazLoot.Stack.active[1].entry.quantity == 150, "currency toast")

-- Quality filter.
BazLoot:Set("minQuality", 2)
local before = LiveToasts()
TestFire("CHAT_MSG_LOOT", "You receive loot: " .. TestLink(2589, "Linen Cloth") .. ".", "Me")
check(LiveToasts() == before, "common item filtered")
BazLoot:Set("minQuality", 0)

-- Ignore list.
BazLoot:Set("ignoreList", "linen")
BazLoot:Set("merge", false)
TestFire("CHAT_MSG_LOOT", "You receive loot: " .. TestLink(2589, "Linen Cloth") .. ".", "Me")
check(LiveToasts() == before, "ignored by name")
BazLoot:Set("ignoreList", "")
BazLoot:Set("merge", true)

-- Both kinds of Forever frame.
BazLoot:Set("style", "forever")
for _, frame in ipairs({ "copper", "classic", "faction" }) do
    BazLoot:Set("foreverFrame", frame)
    BazLoot:Preview()
    TestAdvance(0.6)
end
BazLoot:Set("foreverFrame", "copper")

-- Every style, entrance and exit animates without error.
for _, style in ipairs({ "forever", "bazSkin", "glass", "baz", "ribbon", "minimal" }) do
    BazLoot:Set("style", style)
    for _, enter in ipairs({ "slide", "slideLeft", "slideRight", "rise", "drop", "pop", "zoom", "fade", "none" }) do
        BazLoot:Set("enterStyle", enter)
        BazLoot:Preview()
        TestAdvance(0.6)
    end
end
for _, exit in ipairs({ "fade", "slide", "shrink", "rise", "none" }) do
    BazLoot:Set("exitStyle", exit)
    BazLoot:Set("motion", ({ fade = "smooth", slide = "springy", shrink = "elastic", rise = "bounce", none = "smooth" })[exit])
    BazLoot:Preview("legendary")
    TestAdvance(12)
end
BazLoot:Set("countStyle", "icon")
BazLoot:Set("iconSide", "right")
BazLoot:Set("growth", "down")
BazLoot:Set("newestAt", "far")
BazLoot:Preview()
TestAdvance(1)

-- Capacity.
BazLoot:Set("maxToasts", 3)
BazLoot:Preview()
TestAdvance(5)
local live = 0
for _, t in ipairs(BazLoot.Stack.active) do if t.state == "show" or t.state == "enter" then live = live + 1 end end
check(live <= 3, "respects max popups, saw " .. live)

-- Everything leaves in the end.
TestAdvance(40)
check(#BazLoot.Stack.active == 0, "all toasts finished, left " .. #BazLoot.Stack.active)

-- Combat queue.
BazLoot:Set("combatMode", "queue")
TestCombat = true
TestFire("CHAT_MSG_LOOT", "You receive loot: " .. TestLink(12345, "Lionheart Helm", "a335ee") .. ".", "Me")
check(#BazLoot.Stack.active == 0 and #BazLoot.Stack.queue == 1, "held during combat")
TestCombat = false
TestFire("PLAYER_REGEN_ENABLED")
check(#BazLoot.Stack.active == 1, "shown after combat")

-- Reset.
BazLoot:ResetSettings()
check(BazLoot:Get("style") == "bazSkin", "reset to defaults")
SlashCmdList.BAZLOOT("test")
SlashCmdList.BAZLOOT("unlock")
SlashCmdList.BAZLOOT("lock")
SlashCmdList.BAZLOOT("help")
TestAdvance(30)

-- Pinned samples stay until released, and replay on entrance changes.
SlashCmdList.BAZLOOT("clear")
BazLoot:SetSamplesPinned(true)
TestAdvance(60)
local samples = 0
for _, t in ipairs(BazLoot.Stack.active) do if t.entry and t.entry.isPreview then samples = samples + 1 end end
check(samples >= 5, "pinned samples stay on screen, saw " .. samples)
BazLoot:Set("enterStyle", "drop")
TestAdvance(3)
for _, t in ipairs(BazLoot.Stack.active) do check(t.state == "show", "replayed toast settles, got " .. tostring(t.state)) end
BazLoot:SetSamplesPinned(false)
TestAdvance(10)
check(#BazLoot.Stack.active == 0, "released samples leave")
-- Loot window: hidden by default; "show" leaves it alone.
check(BazLoot:Get("lootWindow") == "hide", "hidden by default")
BazLoot:Set("lootWindow", "show")
local function Loot(auto, slots)
    LootFrame.shown, LootFrame.openedCount = false, 0
    TestLootSlots, TestLooted, TestClosed = slots, {}, 0
    TestFire("LOOT_OPENED", auto, false)
    TestAdvance(1)
    TestFire("LOOT_CLOSED")
end
Loot(false, { true, true })
check(LootFrame.openedCount == 1, "window opens normally")
BazLoot:Set("lootWindow", "hideAuto")
check(not LootFrame.events.LOOT_OPENED, "window unregistered")
Loot(true, { false, false })
check(LootFrame.openedCount == 0, "auto-loot hides the window")
Loot(false, { true })
check(LootFrame.openedCount == 1, "manual loot still opens the window")
Loot(true, { "stuck" })
check(LootFrame.openedCount == 1, "items left behind open the window")
BazLoot:Set("lootWindow", "hide")
Loot(false, { true, true, true })
check(#TestLooted == 3 and LootFrame.openedCount == 0 and TestClosed == 1, "hide mode loots everything without the window")
Loot(false, { true, "stuck" })
check(LootFrame.openedCount == 0 and TestClosed == 1, "hidden mode never opens for stuck loot")
BazLoot:Set("lootWindow", "show")
check(LootFrame.events.LOOT_OPENED, "window registered again")
-- Pickup filter: the game's auto loot set aside, rules decide each slot.
BazLoot:Set("lootWindow", "hide")
BazLoot:Set("pickupFilter", true)
check(TestCVars.autoLootDefault == "0" and BazLootDB.lootCVarBackup.autoLootDefault == "1", "game auto loot set aside")
check(BazLoot:Get("pickupWhen") == "full", "filters only when bags are full by default")
BazLoot:Set("pickupWhen", "always")
BazLoot:Set("pickupQuality", 2)
BazLoot:Set("pickupNever", "lionheart")
TestSlotInfo = {
    { name = "Linen Cloth", quality = 1, link = "|Hitem:2589|h[Linen Cloth]|h" },
    { name = "Ruined Pelt", quality = 0, count = 3, link = "|Hitem:4865|h[Ruined Pelt]|h" },
    { name = "Lionheart Helm", quality = 4, link = "|Hitem:12345|h[Lionheart Helm]|h" },
    { type = 2 },
}
Loot(false, { true, true, true, true })
check(#TestLooted == 2 and TestLootSlots[1] == false and TestLootSlots[4] == false, "takes crafting material and money only")
check(TestLootSlots[2] == true and TestLootSlots[3] == true and TestClosed == 1 and LootFrame.openedCount == 0, "leaves the rest on the corpse")
BazLoot:Set("pickupLeftover", "window")
Loot(false, { true, true, true, true })
check(LootFrame.openedCount == 0 and TestClosed == 1, "hidden mode overrides leftover window")
BazLoot:Set("lootWindow", "hideAuto")
Loot(false, { true, true, true, true })
check(LootFrame.openedCount == 1, "explicit leftover window when allowed")
BazLoot:Set("lootWindow", "hide")
Loot(true, { true, true, true, true })
check(#TestLooted == 4, "shift takes everything")
BazLoot:Set("pickupQuality", 0)
BazLoot:Set("pickupGray", "value")
BazLoot:Set("pickupGrayValue", 1)
Loot(false, { true, true, true, true })
check(TestLootSlots[2] == true, "gray stack under a silver left")
BazLoot:Set("pickupGrayValue", 0)
Loot(false, { true, true, true, true })
check(TestLootSlots[2] == false and TestLootSlots[3] == true, "cheap gray taken at 0, never list still wins")
TestLootSlots = { true, true, true, true }
SlashCmdList.BAZLOOT("pickup")
-- Bags-full mode: room means everything but the never list is taken.
BazLoot:Set("pickupWhen", "full")
BazLoot:Set("pickupLeftover", "close")
TestFree = 10
Loot(false, { true, true, true, true })
check(TestLootSlots[1] == false and TestLootSlots[2] == false and TestLootSlots[3] == true, "bags with room take everything but never list")
BazLoot:Set("pickupFilter", false)
check(TestCVars.autoLootDefault == "1", "game auto loot restored")
check(BazLoot._optionsTables["BazLoot-Looting"].func().args.pickupFilter, "looting page builds")
BazLoot:Set("lootWindow", "show")
TestSlotInfo = {}
-- World sparkles: settings applied, nodes classified, states followed.
TestFire("PLAYER_ENTERING_WORLD")
check(TestCVars.SoftTargetInteract == "3" and TestCVars.SoftTargetNameplateInteract == "1", "interact settings applied")
check(BazLootDB.cvarBackup.SoftTargetInteract == "1", "old value kept")
check(TestCVars.SoftTargetNameplateSize == "0", "icon hidden")
BazLoot:Set("sparkleHideIcon", false)
check(TestCVars.SoftTargetNameplateSize == "19" and TestCVars.SoftTargetInteract == "3", "icon back, rest kept")
BazLoot:Set("sparkleHideIcon", true)
TestSoft = { object = true, cursor = "Interface\\Cursor\\Mine", near = false }
TestAdvance(0.5)
local c = BazLoot.World.cluster
check(c:IsActive() and c.state == "far", "ore sparkles, dim when far")
TestSoft.near = true
TestAdvance(0.5)
check(c.state == "near", "brightens in reach")
TestSoft.cursor = "Interface\\Cursor\\UnableGatherHerbs"
TestAdvance(0.3)
check(c.state == "unable", "gray when unable")
TestSoft.cursor = "Interface\\Cursor\\Interact"
TestAdvance(2)
check(not c:IsActive(), "plain objects do not sparkle")
TestQuests = { { { text = "Duskweed Petal: 2/6", finished = false } } }
TestSoft = { object = true, cursor = "Interface\\Cursor\\Interact", name = "Overgrown Duskweed", near = true }
TestFire("QUEST_LOG_UPDATE")
TestAdvance(0.5)
check(c:IsActive(), "quest pickup with plain cursor sparkles")
SlashCmdList.BAZLOOT("sparkles debug")
TestQuests = {}
TestFire("QUEST_LOG_UPDATE")
TestAdvance(2)
check(not c:IsActive(), "stops once the objective is gone")
TestSoft = { dead = true, loot = true }
TestAdvance(1)
check(not c:IsActive(), "corpses off by default")
BazLoot:Set("sparkleCorpses", true)
TestAdvance(0.5)
check(c:IsActive(), "corpse sparkles when enabled")
TestSoft = nil
TestAdvance(2)
check(not c:IsActive(), "fades when nothing is targeted")
SlashCmdList.BAZLOOT("sparkles")
TestAdvance(12)
for _, page in ipairs({ "World" }) do check(BazLoot._optionsTables["BazLoot-" .. page].func().args.interactStatus, "world page builds") end
BazLoot:Set("worldSparkles", false)
check(TestCVars.SoftTargetInteract == "1" and TestCVars.SoftTargetInteractRange == "10" and TestCVars.SoftTargetNameplateSize == "19", "settings restored")
-- Cheapest junk: the stack that sells for least is marked everywhere.
TestBags[0][1] = { quality = 0, itemID = 4865, stackCount = 3, hyperlink = "|Hitem:4865|h[Ruined Pelt]|h" } -- 15
TestBags[0][2] = { quality = 0, itemID = 3300, stackCount = 1, hyperlink = "|Hitem:3300|h[Rabbit's Foot]|h" } -- 8
TestBags[0][3] = { quality = 1, itemID = 2589, stackCount = 1, hyperlink = "|Hitem:2589|h[Linen Cloth]|h" }
TestFire("BAG_UPDATE_DELAYED")
TestAdvance(0.5)
local best = BazLoot.Junk:Cheapest()
check(best and best.bag == 0 and best.slot == 2 and best.value == 8, "cheapest junk found")
local b1, b2 = TestBagButtons[1], TestBagButtons[2]
check(b2.bazJunkMark and b2.bazJunkMark:IsShown(), "blizzard bag marked")
check(not (b1.bazJunkMark and b1.bazJunkMark:IsShown()), "others unmarked")
check(TestCorner, "baganator widget registered")
local widget = TestCorner.onInit(b2)
check(TestCorner.onUpdate(widget, {}) == true, "baganator marks it")
check(TestCorner.onUpdate(TestCorner.onInit(b1), {}) == false, "baganator leaves others")
BazLoot:Set("junkWhenFree", 5)
TestAdvance(0.5)
check(not b2.bazJunkMark:IsShown(), "hidden while bags have room")
TestFree = 3
BazLoot:Set("junkStyle", "glow")
TestAdvance(0.5)
check(b2.bazJunkGlow:IsShown() and not b2.bazJunkMark:IsShown(), "glow only")
SlashCmdList.BAZLOOT("junk")
check(BazLoot._optionsTables["BazLoot-Bags"].func().args.junkMarker, "bags page builds")

-- Bags full: the prompt swaps the cheapest junk for better loot.
TestFree = 0
BazLoot:Set("lootWindow", "show")
TestSlotInfo = { { name = "Lionheart Helm", quality = 4, link = "|Hitem:12345|h[Lionheart Helm]|h" } }
TestLootSlots, TestLooted = { "stuck" }, {}
TestFire("LOOT_OPENED", false, false)
TestAdvance(1)
local swapPrompt = _G.BazLootSwapPrompt
check(swapPrompt and swapPrompt:IsShown(), "swap offered when bags are full")
swapPrompt:GetScript("OnClick")(swapPrompt, "LeftButton")
TestAdvance(1)
check(TestDeleted[1] and TestDeleted[1]:find("Rabbit"), "cheapest junk deleted")
check(TestLootSlots[1] == false, "loot taken after the swap")
check(not swapPrompt:IsShown(), "prompt gone")
TestFire("LOOT_CLOSED")
TestBags[0][1] = nil
TestSlotInfo = { { name = "Linen Cloth", quality = 1, count = 1, link = "|Hitem:2589|h[Linen Cloth]|h" } }
TestBags[0][2] = { quality = 0, itemID = 4865, stackCount = 3, hyperlink = "|Hitem:4865|h[Ruined Pelt]|h" } -- 15c, linen 13c
TestFire("BAG_UPDATE_DELAYED")
TestAdvance(0.5)
TestLootSlots = { "stuck" }
TestFire("LOOT_OPENED", false, false)
TestAdvance(1)
check(not swapPrompt:IsShown(), "no swap when the junk is worth more")
TestFire("LOOT_CLOSED")
check(BazLoot._optionsTables["BazLoot-Bags"].func().args.swapEnabled, "swap settings build")

-- The stuck-slot timer runs before the swap scan, even without a filter.
BazLoot:Set("lootWindow", "hide")
for _, auto in ipairs({ false, true }) do
    for _, instant in ipairs({ false, true }) do
        BazLoot:Set("instantLoot", instant)
        LootFrame.shown, LootFrame.openedCount, TestClosed = false, 0, 0
        TestSlotInfo = {
            { name = "Lionheart Helm", quality = 4, link = "|Hitem:12345|h[Lionheart Helm]|h" },
            { type = 2 },
        }
        TestLootSlots = { "stuck", "stuck" }
        TestFire("LOOT_READY", auto, false)
        TestFire("LOOT_OPENED", auto, false)
        TestAdvance(0.55)
        check(TestClosed == 0 and LootFrame.openedCount == 0, "keep loot open for pending swap")
        TestAdvance(0.2)
        check(swapPrompt:IsShown() and LootFrame.openedCount == 0, "only the swap card opens")
        swapPrompt:GetScript("OnClick")(swapPrompt, "RightButton")
        check(not swapPrompt:IsShown() and TestClosed == 1 and LootFrame.openedCount == 0, "skip without reopening")
        TestFire("LOOT_CLOSED")
    end
end

-- Bags-full filter: what fits a swap waits for the prompt, the rest is filtered.
BazLoot:Set("pickupFilter", true)
BazLoot:Set("pickupWhen", "full")
BazLoot:Set("pickupNever", "")
BazLoot:Set("lootWindow", "hide")
TestBags[0][2] = { quality = 0, itemID = 3300, stackCount = 1, hyperlink = "|Hitem:3300|h[Rabbit's Foot]|h" } -- 8c junk
TestFire("BAG_UPDATE_DELAYED")
TestAdvance(0.5)
TestSlotInfo = {
    { name = "Lionheart Helm", quality = 4, link = "|Hitem:12345|h[Lionheart Helm]|h" },   -- priceless: swap
    { name = "Ruined Pelt", quality = 0, count = 1, link = "|Hitem:4865|h[Ruined Pelt]|h" }, -- 5c: filtered
}
LootFrame.shown, LootFrame.openedCount = false, 0
TestLootSlots, TestLooted, TestClosed = { "stuck", "stuck" }, {}, 0
TestFire("LOOT_OPENED", false, false)
TestAdvance(1)
check(swapPrompt:IsShown() and TestClosed == 0 and LootFrame.openedCount == 0, "full bags: swap offered, loot kept open")
swapPrompt:GetScript("OnClick")(swapPrompt, "LeftButton")
TestAdvance(2)
check(TestLootSlots[1] == false, "helm taken after the swap")
check(TestLootSlots[2] ~= false and TestClosed == 1, "cheap pelt filtered, loot closed")
TestFire("LOOT_CLOSED")
BazLoot:Set("pickupFilter", false)
BazLoot:Set("lootWindow", "show")
TestFree = 10

-- Quest rewards: the choice that sells for the most gets the coin.
do
    local Rewards = BazLoot.QuestRewards
    local questLinks = { TestLink(2589, "Linen Cloth"), TestLink(4865, "Ruined Pelt"), TestLink(3300, "Rabbit's Foot") }
    local questCounts = { 1, 2, 1 }
    GetQuestItemLink = function(kind, id) return kind == "choice" and questLinks[id] or nil end
    GetQuestItemInfo = function(kind, id) return "Item", 1, questCounts[id], 1, true, 1 end
    local rewardFrame = CreateFrame("Frame")
    rewardFrame.RewardButtons = {}
    for i = 1, 3 do
        local b = CreateFrame("Button", nil, rewardFrame)
        b.type, b.objectType = "choice", "item"
        b.GetID = function() return i end
        rewardFrame.RewardButtons[i] = b
    end
    local function Marked(i) local m = rewardFrame.RewardButtons[i].bazWorthMark return m and m:IsShown() or false end
    -- Linen 13c, two pelts 2 x 5c = 10c, a rabbit's foot 8c.
    check(Rewards:Scan(rewardFrame, false) == 13, "quest rewards: best worth is 13c")
    check(Marked(1) and not Marked(2) and not Marked(3), "quest rewards: linen marked")
    questCounts[2] = 3 -- three pelts are 15c
    Rewards:Scan(rewardFrame, false)
    check(Marked(2) and not Marked(1), "quest rewards: the stack's whole worth counts")
    questLinks = { TestLink(2589, "Linen Cloth"), TestLink(2589, "Linen Cloth"), TestLink(2589, "Linen Cloth") }
    questCounts = { 1, 1, 1 }
    check(Rewards:Scan(rewardFrame, false) == nil and not Marked(1) and not Marked(2), "quest rewards: no mark when all sell the same")
    questLinks = { TestLink(19019, "Thunderfury"), TestLink(3300, "Rabbit's Foot") }
    rewardFrame.RewardButtons[3]:Hide()
    TestUncached[3300] = true
    check(Rewards:Scan(rewardFrame, false) == nil and Rewards.waiting, "quest rewards: waits for an uncached item")
    TestUncached[3300] = nil
    check(Rewards:Scan(rewardFrame, false) == 8 and Marked(2) and not Marked(1), "quest rewards: marked once loaded")
    BazLoot:Set("questRewardMarker", false)
    check(Rewards:Scan(rewardFrame, false) == nil and not Marked(2), "quest rewards: setting turns it off")
    BazLoot:Set("questRewardMarker", true)
end

-- The manual names only settings that exist.
check(#BazLoot:UserGuideProblems(BazLoot.name) == 0, "every setting the manual names exists")

print("smoke test passed")
