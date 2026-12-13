-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: what gets picked up
--
-- With the pickup filter on, BazLoot does the auto-looting itself and asks
-- these rules about every slot. Whatever passes goes into your bags;
-- whatever fails stays on the corpse. Money, currency and anything the
-- game would not let you leave are always taken.
--
-- The game's own auto loot would take everything before the rules could
-- run, so while the filter is on its "Auto Loot" setting is switched off
-- and BazLoot loots instead. Holding the auto-loot key (Shift) still makes
-- the game take everything, as a way past the filter. The setting goes back
-- the way it was when the filter is turned off.
---------------------------------------------------------------------------
local host = BazLoot

local Pickup = {}
host.Pickup = Pickup

local function Setting(key) return host:Get(key) end

local SLOT_ITEM = (Enum and Enum.LootSlotType and Enum.LootSlotType.Item) or 1
local TRADE_GOODS = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7

function Pickup:Enabled() return Setting("pickupFilter") end

-- "Only when my bags are full": everything is taken while there is room;
-- once the bags are full, only what is worth more than the cheapest junk
-- (which the swap prompt then offers to trade for) is wanted.
function Pickup:FullOnly() return Setting("pickupWhen") ~= "always" end

function Pickup:Never(slot)
    if GetLootSlotType and GetLootSlotType(slot) ~= SLOT_ITEM then return false end
    local _, name = GetLootSlotInfo(slot)
    local link = GetLootSlotLink(slot)
    local itemID = link and C_Item.GetItemInfoInstant(link)
    local Lists = host.ItemLists
    return Lists.Listed(Lists.List("pickupNever"), itemID, name) and true or false
end

-- What the swap prompt may offer: anything but your never list in the
-- bags-full mode, or what passes the rules otherwise.
function Pickup:Wants(slot)
    if self:FullOnly() then return not self:Never(slot) end
    return (self:Decide(slot))
end

-- The reason is shown by /bl pickup, so the rules can be checked.
function Pickup:Decide(slot)
    if self:FullOnly() then return self:DecideFull(slot) end
    return self:DecideRules(slot)
end

function Pickup:DecideFull(slot)
    if GetLootSlotType and GetLootSlotType(slot) ~= SLOT_ITEM then return true, "money or currency" end
    local locked = select(6, GetLootSlotInfo(slot))
    if locked then return true, "locked by the game" end
    if self:Never(slot) then return false, "on your never list" end
    if host.Junk.FreeSlots() > 0 then return true, "your bags have room" end
    local worth, why = host.Swap:Worth(slot)
    if worth then return true, "worth more than your cheapest junk - swap offered" end
    return false, why
end

function Pickup:DecideRules(slot)
    if GetLootSlotType and GetLootSlotType(slot) ~= SLOT_ITEM then return true, "money or currency" end
    local _, name, _, _, quality, locked, isQuestItem, questID = GetLootSlotInfo(slot)
    if locked then return true, "locked by the game" end
    local link = GetLootSlotLink(slot)
    local itemID = link and C_Item.GetItemInfoInstant(link)
    local Lists = host.ItemLists

    if Lists.Listed(Lists.List("pickupNever"), itemID, name) then return false, "on your never list" end
    if Lists.Listed(Lists.List("pickupAlways"), itemID, name) then return true, "on your always list" end
    if (isQuestItem or questID) and Setting("pickupQuest") then return true, "quest item" end
    if quality == nil or not itemID then return true, "not known yet" end

    local classID = select(6, C_Item.GetItemInfoInstant(link))
    if classID == TRADE_GOODS and Setting("pickupTradeGoods") then return true, "crafting material" end

    if quality == 0 then
        if Setting("pickupQuality") > 0 then return false, "below your lowest quality" end
        if Setting("pickupGray") == "none" then return false, "gray item" end
        if Setting("pickupGray") == "value" then
            local price = select(11, C_Item.GetItemInfo(link))
            if price == nil then return true, "price not known yet" end
            local _, _, quantity = GetLootSlotInfo(slot)
            local worth = price * (quantity or 1)
            local least = Setting("pickupGrayValue") * 100
            if worth < least then return false, "gray worth less than " .. host.Media.FormatMoney(least) end
        end
        return true, "gray item"
    end
    if quality < Setting("pickupQuality") then return false, "below your lowest quality" end
    return true, "good enough"
end

---------------------------------------------------------------------------
-- The game's auto loot, set aside while the filter is on
---------------------------------------------------------------------------

local function GetValue(name)
    local ok, value = pcall(C_CVar.GetCVar, name)
    if ok then return value end
end

function Pickup:ApplyCVars()
    if InCombatLockdown() then self.pending = true return end
    self.pending = nil
    local backup = BazLootDB.lootCVarBackup or {}
    BazLootDB.lootCVarBackup = backup
    if self:Enabled() then
        local current = GetValue("autoLootDefault")
        if current and current ~= "0" then
            if backup.autoLootDefault == nil then backup.autoLootDefault = current end
            pcall(C_CVar.SetCVar, "autoLootDefault", "0")
        end
    elseif backup.autoLootDefault ~= nil then
        pcall(C_CVar.SetCVar, "autoLootDefault", backup.autoLootDefault)
        backup.autoLootDefault = nil
    end
end

host:OnInitialize(function()
    Pickup:ApplyCVars()
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function() if Pickup.pending then Pickup:ApplyCVars() end end)
end)

host:OnSettingChanged(function(key)
    if key == "pickupFilter" or key == "*" then Pickup:ApplyCVars() end
end)

-- Say what the rules make of the loot window that is open right now.
host:AddCommand("pickup", "show what the pickup filter makes of the open loot", function()
    local count = GetNumLootItems and GetNumLootItems() or 0
    if count == 0 then host:Print("Open a corpse first, then type /bl pickup.") return end
    for slot = 1, count do
        if LootSlotHasItem(slot) then
            local take, why = Pickup:Decide(slot)
            local _, name = GetLootSlotInfo(slot)
            host:Print(("%s %s - %s"):format(take and "|cff66dd66take|r" or "|cffff6040leave|r", GetLootSlotLink(slot) or name or "?", why))
        end
    end
end)
