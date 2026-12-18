-- Exercise LOOT_OPENED through the delayed pickup filter. The client's
-- print handler targets DEFAULT_CHAT_FRAME even on a different visible tab.
local host, originalPrint = BazLoot, print
local oldChat, oldDefault, oldSelected, oldSource = BazChat, DEFAULT_CHAT_FRAME, SELECTED_CHAT_FRAME, GetLootSourceInfo
local function Chat()
    local frame = { messages = {} }
    function frame:AddMessage(text) self.messages[#self.messages + 1] = text end
    return frame
end
local general, selected, other = Chat(), Chat(), Chat()
DEFAULT_CHAT_FRAME, SELECTED_CHAT_FRAME = general, general
function print(text) DEFAULT_CHAT_FRAME:AddMessage(text) end
local active = 2
local tabs = { { id = 1, frame = general }, { id = 2, frame = other } }
local window = CreateFrame("Frame")
BazChat = { Window = {
    Frame = function() return window end,
    Active = function() return active end,
    TabList = function() return tabs end,
} }

local source, argc, floats = nil, nil, 0
function GetLootSourceInfo(...)
    argc = select("#", ...)
    assert((...) == 1)
    return source, 1
end
local widget = getmetatable(UIParent)
local play = widget.Play
function widget:Play(...)
    local text = self.parent and self.parent.text
    if type(text) == "table" and text:GetText() == "Filtered" then floats = floats + 1 end
    return play(self, ...)
end

host:Set("swapEnabled", false)
host:Set("lootWindow", "hide")
host:Set("pickupFilter", true)
host:Set("pickupWhen", "always")
host:Set("pickupNever", "")
host:Set("pickupQuality", 2)
host:Set("pickupReport", true)
host:Set("pickupFloat", true)
local function Loot(guid)
    source = guid
    TestSlotInfo = { { name = "Ruined Pelt", count = 3, quality = 0, link = TestLink(4865, "Ruined Pelt") } }
    TestLootSlots, TestClosed = { true }, 0
    TestFire("LOOT_OPENED", false, false)
    TestAdvance(.75)
    TestFire("LOOT_CLOSED")
    assert(TestLootSlots[1] and TestClosed == 1, "report changed loot handling")
end

Loot("Creature-A")
assert(#other.messages == 1 and #general.messages == 0, "report missed the visible BazChat tab")
local line = other.messages[1]
for _, part in ipairs({ "BazLoot", "[Ruined Pelt]", "x3", "below your lowest quality" }) do
    assert(line:find(part, 1, true), "missing " .. part)
end
assert(argc == 1, "sent the filter reason as a second slot argument")
active = 1
Loot("Creature-A")
assert(floats == 2 and #other.messages == 1 and #general.messages == 0, "same corpse reported twice")
Loot("Creature-B")
assert(#general.messages == 1, "different corpse suppressed")
host:Set("pickupReport", false)
Loot("Creature-C")
assert(floats == 4 and #general.messages == 1, "float-only setting")
host:Set("pickupReport", true)
host:Set("pickupFloat", false)
Loot("Creature-C")
assert(floats == 4 and #general.messages == 2, "chat-only setting or premature deduplication")

-- Native tabs work independently. A loaded but inactive BazChat has no frame.
SELECTED_CHAT_FRAME = selected
window = nil
Loot("Creature-D")
assert(#selected.messages == 1 and #general.messages == 2, "missed selected Blizzard frame")
BazChat = nil
Loot("Creature-E")
assert(#selected.messages == 2, "native selected frame")
SELECTED_CHAT_FRAME = nil
Loot("Creature-F")
assert(#general.messages == 3, "default frame fallback")
GetLootSourceInfo = nil
Loot(nil); Loot(nil)
assert(#general.messages == 5, "unidentified corpses suppressed one another")
host:Set("pickupReport", false)
Loot("Creature-G")
assert(floats == 4 and #general.messages == 5, "both settings disabled")

print, widget.Play = originalPrint, play
BazChat, DEFAULT_CHAT_FRAME, SELECTED_CHAT_FRAME, GetLootSourceInfo = oldChat, oldDefault, oldSelected, oldSource
host:Set("pickupFilter", false)
host:Set("pickupFloat", true)
host:Set("pickupReport", true)
print("filtered loot notification test passed")
