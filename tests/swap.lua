-- Exercise the displayed card, the binding from Bindings.xml and the popup.
-- Run after smoke.lua. Nothing here touches a real inventory.
local bind = assert(loadstring((...), "BAZLOOT_SWAP"))
local helm = TestLink(12345, "Lionheart Helm")
local foot = TestLink(3300, "Rabbit's Foot")
local pelt = TestLink(4865, "Ruined Pelt")
local popup, reports, attempts, source, locked, guid
ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag, slot } end }
function C_Item.GetItemGUID(location) return guid .. ":" .. location[1] .. ":" .. location[2] end
local loot, getInfo = LootSlot, GetLootSlotInfo
function LootSlot(slot) attempts = attempts + 1; loot(slot) end
function GetLootSlotInfo(slot)
    local icon, name, n, c, quality, _, quest, id = getInfo(slot)
    return icon, name, n, c, quality, locked, quest, id
end
function GetLootSourceInfo() return source, 1 end
function BazLoot:Print(text) if text:find("Deleted") then reports = reports + 1 end end
StaticPopupDialogs = {}
function StaticPopup_Show(which, _, _, data)
    popup = { which = which, data = data }
    return popup
end
function StaticPopup_Hide() popup = nil end
local function Accept(saved) StaticPopupDialogs[saved.which].OnAccept(nil, saved.data) end

local function Open(confirm)
    TestFire("LOOT_CLOSED")
    BazLoot:Set("lootWindow", "show")
    BazLoot:Set("pickupFilter", false)
    BazLoot:Set("swapEnabled", true)
    BazLoot:Set("swapConfirm", confirm and 1 or 0)
    BazLoot:Set("swapReport", true)
    popup, reports, attempts, source, locked = nil, 0, 0, "Corpse-A", false
    guid = "Stack-A"
    TestBags = { [0] = {
        { quality = 0, itemID = 4865, stackCount = 30, hyperlink = pelt },
        { quality = 0, itemID = 3300, stackCount = confirm and 13 or 1, hyperlink = foot },
    } }
    TestFree, TestCursor, TestDeleted, TestLooted = 0, nil, {}, {}
    TestSlotInfo = { { name = "Lionheart Helm", quality = 4, count = 1, link = helm } }
    TestLootSlots = { "stuck" }
    TestFire("LOOT_OPENED", false, false)
    TestAdvance(0.7)
    local prompt = BazLootSwapPrompt
    assert(prompt:IsShown() and prompt.drop.button.link == foot and prompt.take.button.link == helm)
    return prompt
end
local function Click(frame, button)
    local down = frame:GetScript("OnMouseDown")
    if down then down(frame, button or "LeftButton") end
    frame:GetScript("OnClick")(frame, button or "LeftButton")
end
local failures, count = {}, 0
local function Expect(ok, message)
    count = count + 1
    if not ok then failures[#failures + 1] = message end
end

for _, case in ipairs({
    { "removed item", function() TestBags[0][2] = nil end },
    { "changed stack", function() TestBags[0][2].stackCount = 2 end },
    { "changed price", function() TestBags[0][2].hasNoValue = true end },
    { "non-gray", function() TestBags[0][2].quality = 1 end },
    { "identical item replaced", function() guid = "Stack-B" end },
    { "locked bag item", function() TestBags[0][2].isLocked = true end },
    { "locked loot", function() locked = true end },
    { "different loot", function() TestSlotInfo[1].link = TestLink(19019, "Thunderfury") end },
    { "different loot count", function() TestSlotInfo[1].count = 2 end },
    { "different source", function() source = "Corpse-B" end },
    { "no loot", function() TestLootSlots[1] = false end },
    { "room in bags", function() TestFree = 1 end },
    { "disabled", function() BazLoot:Set("swapEnabled", false) end },
}) do
    local card = Open()
    case[2]()
    Click(card)
    TestAdvance(0.3)
    Expect(#TestDeleted == 0 and reports == 0 and attempts == 0, case[1])
end

local card = Open()
TestBags[0][2] = nil
bind()
Expect(#TestDeleted == 0, "key must not substitute another gray")
TestAdvance(0.2)
Expect(card:IsShown() and card.drop.button.link == pelt, "new offer needs a fresh input")
Click(card.take.button)
TestAdvance(0.5)
Expect(#TestDeleted == 1 and TestDeleted[1] == pelt and #TestLooted == 1, "fresh click after redraw")

card = Open()
local down = card.drop.button:GetScript("OnMouseDown")
if down then down(card.drop.button, "LeftButton") end
TestBags[0][2] = nil
TestFire("BAG_UPDATE_DELAYED")
card.drop.button:GetScript("OnClick")(card.drop.button, "LeftButton")
Expect(#TestDeleted == 0, "offer changed between mouse down and up")

card = Open()
local cursor = { 0, 1, pelt }
TestCursor = cursor
bind()
Expect(TestCursor == cursor and #TestDeleted == 0, "leave an occupied cursor untouched")

card = Open()
Click(card, "RightButton")
bind()
Expect(not card:IsShown() and #TestDeleted == 0, "skip and hidden binding")
card = Open()
card:Hide()
bind()
Expect(#TestDeleted == 0, "no swap without a visible card")

card = Open(true)
Click(card)
local stale = assert(popup)
TestFire("LOOT_CLOSED")
Accept(stale)
Expect(#TestDeleted == 0, "late accept after close")
card = Open(true)
bind()
stale = assert(popup)
TestBags[0][2].stackCount = 14
Accept(stale)
Expect(#TestDeleted == 0, "recheck stack on accept")
card = Open(true)
bind()
stale = assert(popup)
TestFire("LOOT_CLOSED")
TestFire("LOOT_OPENED", false, false)
TestAdvance(0.7)
Accept(stale)
Expect(#TestDeleted == 0, "old confirmation with identical items on a new corpse")

card = Open(true)
Click(card)
local valid = assert(popup)
TestFire("BAG_UPDATE_DELAYED")
Expect(#TestDeleted == 0, "require confirmation")
Accept(valid)
Accept(valid)
TestAdvance(0.5)
Expect(#TestDeleted == 1 and TestDeleted[1] == foot and #TestLooted == 1 and reports == 1,
    "unchanged confirmation succeeds only once")

card = Open()
bind()
bind()
TestFire("BAG_UPDATE_DELAYED")
TestAdvance(0.6)
Expect(#TestDeleted == 1 and TestDeleted[1] == foot and #TestLooted == 1 and reports == 1,
    "one binding action per offer")

card = Open()
Click(card)
TestFire("LOOT_CLOSED")
TestLootSlots = { true }
TestFire("LOOT_OPENED", false, false)
TestAdvance(0.4)
Expect(attempts == 0 and TestLootSlots[1] == true, "retry may not loot the next corpse")
card = Open()
Click(card)
TestSlotInfo[1].link = TestLink(19019, "Thunderfury")
TestAdvance(0.4)
Expect(attempts == 0, "stop retry on slot reuse")
card = Open()
Click(card)
BazLoot:Set("swapEnabled", false)
TestAdvance(0.4)
Expect(attempts == 0, "stop retry when disabled")

card = Open(true)
bind()
stale = assert(popup)
local cancel = StaticPopupDialogs[stale.which].OnCancel
if cancel then cancel(nil, stale.data) end
bind()
local renewed = assert(popup)
Accept(stale)
Expect(#TestDeleted == 0 and renewed ~= stale, "canceled confirmation cannot accept a newer offer")
Accept(renewed)
Expect(#TestDeleted == 1, "fresh confirmation still works after cancel")

card = Open(true)
local show = StaticPopup_Show
StaticPopup_Show = nil
bind()
StaticPopup_Show = show
Expect(#TestDeleted == 0, "never bypass a required confirmation")

card = Open()
local pickup = C_Container.PickupContainerItem
C_Container.PickupContainerItem = function() TestCursor = { 0, 1, pelt } end
Click(card)
C_Container.PickupContainerItem = pickup
Expect(#TestDeleted == 0 and not TestCursor, "reject unexpected pickup")

card = Open()
C_Container.PickupContainerItem = function(...)
    pickup(...)
    TestSlotInfo[1].count = 2
end
Click(card)
C_Container.PickupContainerItem = pickup
Expect(#TestDeleted == 0 and not TestCursor, "loot changed during pickup")

card = Open()
Click(card)
TestLootSlots[1] = "stuck"
TestAdvance(0.12)
Expect(attempts == 1, "retry an unchanged stuck slot")
source = "Corpse-B"
TestAdvance(0.5)
Expect(attempts == 1 and not BazLoot.Swap.busy, "revalidate every retry")

card = Open()
local delete = DeleteCursorItem
DeleteCursorItem = function() TestCursor = nil end
Click(card)
DeleteCursorItem = delete
TestAdvance(2.5)
Expect(attempts == 0 and reports == 0 and not BazLoot.Swap.busy, "failed deletion")
TestFire("LOOT_CLOSED")
assert(#failures == 0, "swap regressions: " .. table.concat(failures, ", "))
print("swap checks passed: " .. count)
