-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: money
--
-- Watches the purse rather than parsing chat, so every language and every
-- way of getting paid is covered. What window is open says where the money
-- came from: a corpse, a vendor, the mailbox, a quest giver.
---------------------------------------------------------------------------
local host = BazLoot
local Media = host.Media

local function Setting(key) return host:Get(key) end

local open = {}
local CONTEXT_EVENTS = {
    LOOT_OPENED = { "loot", true },          LOOT_CLOSED = { "loot", false },
    MERCHANT_SHOW = { "merchant", true },    MERCHANT_CLOSED = { "merchant", false },
    MAIL_SHOW = { "mail", true },            MAIL_CLOSED = { "mail", false },
    QUEST_COMPLETE = { "quest", true },      QUEST_FINISHED = { "quest", false },
    TRADE_SHOW = { "trade", true },          TRADE_CLOSED = { "trade", false },
    AUCTION_HOUSE_SHOW = { "auction", true }, AUCTION_HOUSE_CLOSED = { "auction", false },
    TAXIMAP_OPENED = { "taxi", true },       TAXIMAP_CLOSED = { "taxi", false },
}

-- Quest rewards land just after the quest window closes, so it is
-- remembered for a moment.
local questClosedAt = 0

local function Context(gain)
    if open.loot then return "Looted", "loot" end
    if open.merchant then return gain and "Sold" or "Purchase", "merchant" end
    if open.mail then return "Mail", "mail" end
    if open.quest or GetTime() - questClosedAt < 1.5 then return "Quest reward", "quest" end
    if open.trade then return "Trade", "trade" end
    if open.auction then return "Auction house", "auction" end
    if open.taxi then return "Flight", "taxi" end
    return gain and "Received" or "Spent", "other"
end

local CONTEXT_SETTING = { merchant = "moneyFromVendor", mail = "moneyFromMail", quest = "moneyFromQuest", trade = "moneyFromTrade", auction = "moneyFromMail" }

local last
local function OnMoney()
    local now = GetMoney()
    if not last then last = now return end
    local delta = now - last
    last = now
    if delta == 0 or not Setting("showMoney") then return end
    local gain = delta > 0
    if not gain and not Setting("showMoneySpent") then return end
    if math.abs(delta) < Setting("moneyMin") then return end
    local tag, context = Context(gain)
    local gate = CONTEXT_SETTING[context]
    if gate and not Setting(gate) then return end

    local icon = Media.MONEY_ICON
    if math.abs(delta) < 100 then icon = Media.MONEY_ICON_COPPER
    elseif math.abs(delta) < 10000 then icon = Media.MONEY_ICON_SMALL end
    host:Push({
        kind = "money", money = delta, icon = icon, quality = 1, tag = tag,
        mergeKey = "money:" .. context .. (gain and "+" or "-"),
        desaturate = not gain,
    })
end

host:OnInitialize(function()
    last = GetMoney()
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_MONEY")
    for event in pairs(CONTEXT_EVENTS) do pcall(events.RegisterEvent, events, event) end
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_MONEY" then return OnMoney() end
        local context = CONTEXT_EVENTS[event]
        if context then
            open[context[1]] = context[2]
            if event == "QUEST_FINISHED" then questClosedAt = GetTime() end
        end
    end)
end)
