-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: items
--
-- Reads CHAT_MSG_LOOT. The game's own sentence templates ("You receive
-- loot: %s.") are turned into patterns at load, so every client language
-- is understood without a translation table, and the same lines that the
-- chat frame shows are the ones that become popups.
---------------------------------------------------------------------------
local host = BazLoot
local Media = host.Media

local Items = {}
host.Items = Items

local function Setting(key) return host:Get(key) end

---------------------------------------------------------------------------
-- Templates
---------------------------------------------------------------------------

-- Turn a printf template into a Lua pattern, remembering which argument
-- each capture holds so "%2$s" orderings in some languages still work.
local function ToPattern(format)
    local out, order, i, index = {}, {}, 1, 0
    while i <= #format do
        local c = format:sub(i, i)
        if c == "%" then
            local position, conversion = format:match("^%%(%d)%$([sd])", i)
            local length = 4
            if not position then
                conversion = format:match("^%%([sd])", i)
                length = 2
                if conversion then index = index + 1; position = index end
            end
            if conversion then
                out[#out + 1] = conversion == "d" and "(%d+)" or "(.-)"
                order[#order + 1] = tonumber(position)
                i = i + length
            else
                out[#out + 1] = "%%"
                i = i + (format:sub(i + 1, i + 1) == "%" and 2 or 1)
            end
        elseif c:find("[%^%$%(%)%.%[%]%*%+%-%?]") then
            out[#out + 1] = "%" .. c
            i = i + 1
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return "^" .. table.concat(out) .. "$", order
end

-- Most specific first: "x%d" versions before the plain ones they contain.
local TEMPLATES = {
    { "LOOT_ITEM_SELF_MULTIPLE",            link = 1, count = 2, tag = "Looted",     source = "loot" },
    { "LOOT_ITEM_SELF",                     link = 1,            tag = "Looted",     source = "loot" },
    { "LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE", link = 1, count = 2, tag = "Bonus roll", source = "loot" },
    { "LOOT_ITEM_BONUS_ROLL_SELF",          link = 1,            tag = "Bonus roll", source = "loot" },
    { "LOOT_ITEM_PUSHED_SELF_MULTIPLE",     link = 1, count = 2, tag = "Received",   source = "pushed" },
    { "LOOT_ITEM_PUSHED_SELF",              link = 1,            tag = "Received",   source = "pushed" },
    { "LOOT_ITEM_CREATED_SELF_MULTIPLE",    link = 1, count = 2, tag = "Created",    source = "created" },
    { "LOOT_ITEM_CREATED_SELF",             link = 1,            tag = "Created",    source = "created" },
    { "LOOT_ITEM_REFUND_MULTIPLE",          link = 1, count = 2, tag = "Refund",     source = "pushed" },
    { "LOOT_ITEM_REFUND",                   link = 1,            tag = "Refund",     source = "pushed" },
    { "LOOT_ITEM_MULTIPLE",                 who = 1, link = 2, count = 3, tag = "Looted",     source = "group" },
    { "LOOT_ITEM",                          who = 1, link = 2,            tag = "Looted",     source = "group" },
    { "LOOT_ITEM_BONUS_ROLL_MULTIPLE",      who = 1, link = 2, count = 3, tag = "Bonus roll", source = "group" },
    { "LOOT_ITEM_BONUS_ROLL",               who = 1, link = 2,            tag = "Bonus roll", source = "group" },
    { "LOOT_ITEM_PUSHED_MULTIPLE",          who = 1, link = 2, count = 3, tag = "Received",   source = "group" },
    { "LOOT_ITEM_PUSHED",                   who = 1, link = 2,            tag = "Received",   source = "group" },
}

local compiled
local function Compile()
    compiled = {}
    for _, template in ipairs(TEMPLATES) do
        local format = _G[template[1]]
        if type(format) == "string" and format ~= "" then
            local pattern, order = ToPattern(format)
            compiled[#compiled + 1] = { pattern = pattern, order = order, spec = template }
        end
    end
end

local function Parse(text)
    if not compiled then Compile() end
    for _, item in ipairs(compiled) do
        local captures = { text:match(item.pattern) }
        if captures[1] then
            local args = {}
            for k, position in ipairs(item.order) do args[position] = captures[k] end
            local spec = item.spec
            return args[spec.link], tonumber(spec.count and args[spec.count]) or 1, spec, spec.who and args[spec.who]
        end
    end
end

local function ExtractLink(text)
    if not text then return end
    return text:match("|c[^|]*|H[^|]+|h.-|h|r") or text:match("|H[^|]+|h.-|h")
end

---------------------------------------------------------------------------
-- Filters
---------------------------------------------------------------------------

-- "Hearthstone, 6948, linen" -> lookups by id and by lower-case name part.
local function ParseList(text)
    local ids, words = {}, {}
    for part in tostring(text or ""):gmatch("[^,;\n]+") do
        part = part:match("^%s*(.-)%s*$")
        if part ~= "" then
            local id = tonumber(part)
            if id then ids[id] = true else words[#words + 1] = part:lower() end
        end
    end
    return { ids = ids, words = words }
end

local function Listed(list, itemID, name)
    if itemID and list.ids[itemID] then return true end
    if name then
        local lower = name:lower()
        for _, word in ipairs(list.words) do
            if lower:find(word, 1, true) then return true end
        end
    end
end

local lists = {}
local function List(key)
    local text = Setting(key)
    local cached = lists[key]
    if not cached or cached.text ~= text then
        cached = { text = text, list = ParseList(text) }
        lists[key] = cached
    end
    return cached.list
end
-- Shared with the pickup filter, so both read lists the same way.
host.ItemLists = { List = List, Listed = Listed }

function Items:Wanted(entry, source)
    if Listed(List("ignoreList"), entry.itemID, entry.name) then return false end
    if Listed(List("alwaysList"), entry.itemID, entry.name) then return true end
    local quality = entry.quality or 1
    if source == "group" then
        return Setting("showGroup") and quality >= Setting("groupQuality")
    end
    if not Setting("showItems") then return false end
    if source == "created" and not Setting("showCreated") then return false end
    if source == "pushed" and not Setting("showReceived") then return false end
    if entry.classID == 12 and Setting("alwaysQuest") then return true end
    return quality >= Setting("minQuality")
end

---------------------------------------------------------------------------
-- Building an entry
---------------------------------------------------------------------------

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
local GetItemCount = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
local GetDetailedItemLevelInfo = (C_Item and C_Item.GetDetailedItemLevelInfo) or _G.GetDetailedItemLevelInfo

local EQUIPPABLE = { [2] = true, [4] = true } -- weapons, armour
local QUEST_CLASS = 12

local function DetailFor(entry, info)
    local parts = {}
    if Setting("showItemLevel") and EQUIPPABLE[info.classID] and info.equipLoc and info.equipLoc ~= ""
        and info.equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE" and info.equipLoc ~= "INVTYPE_BAG" then
        local level = GetDetailedItemLevelInfo and GetDetailedItemLevelInfo(entry.link) or info.itemLevel
        if level and level > 1 then parts[#parts + 1] = "|cffffd100" .. level .. "|r" end
    end
    if Setting("showItemType") then
        local slot = info.equipLoc and info.equipLoc ~= "" and _G[info.equipLoc]
        local kind
        if info.classID == QUEST_CLASS then
            kind = "Quest item"
        elseif slot and info.subType and info.subType ~= "" and info.subType ~= slot and info.classID == 4 and info.subclassID ~= 0 then
            kind = info.subType .. " " .. slot
        elseif slot then
            kind = (info.classID == 2 and info.subType and info.subType ~= "") and info.subType or slot
        else
            kind = (info.subType and info.subType ~= "" and info.subType ~= info.type) and info.subType or info.type
        end
        if kind and kind ~= "" then parts[#parts + 1] = kind end
    end
    if Setting("showSellValue") and info.sellPrice and info.sellPrice > 0 and not entry.owner then
        parts[#parts + 1] = Media.FormatMoney(info.sellPrice * (entry.quantity or 1))
    end
    if Setting("showBagCount") and not entry.owner and GetItemCount then
        local count = GetItemCount(entry.link, false)
        if count and count > 0 then parts[#parts + 1] = "|cffa8a8a8" .. Media.Thousands(count) .. " in bags|r" end
    end
    return table.concat(parts, "  ·  ")
end

local function Fill(entry, link)
    local name, _, quality, itemLevel, _, itemType, subType, _, equipLoc, texture, sellPrice, classID, subclassID = GetItemInfo(link)
    if not name then return false end
    entry.name, entry.quality, entry.icon = name, quality, texture
    entry.classID = classID
    entry.detail = DetailFor(entry, {
        itemLevel = itemLevel, type = itemType, subType = subType, equipLoc = equipLoc,
        sellPrice = sellPrice, classID = classID, subclassID = subclassID,
    })
    return true
end

-- Items the client has not seen yet arrive without their details. They
-- wait here until the server answers, or show with what is known.
local waiting = {}

local function Deliver(entry, source)
    if Items:Wanted(entry, source) then host:Push(entry) end
end

local function Resolve(itemID, success)
    local list = waiting[itemID]
    if not list then return end
    waiting[itemID] = nil
    for _, pending in ipairs(list) do
        if not (success ~= false and Fill(pending.entry, pending.entry.link)) then
            -- Show what we have rather than nothing.
            local entry = pending.entry
            entry.name = entry.name or entry.link:match("%[(.-)%]") or "Item"
        end
        Deliver(pending.entry, pending.source)
    end
end

local rolls = {}
local ROLL_NAMES = { [1] = "NEED", [2] = "GREED", [3] = "ROLL_DISENCHANT", [4] = "TRANSMOGRIFICATION" }
local ROLL_FALLBACK = { [0] = "Pass", "Need", "Greed", "Disenchant", "Transmog" }

function Items:Build(link, quantity, spec, who, guid)
    local itemID = GetItemInfoInstant and GetItemInfoInstant(link)
    local entry = {
        kind = "item", link = link, itemID = itemID, quantity = quantity, tag = spec.tag,
    }
    if who then
        entry.owner = Ambiguate and Ambiguate(who, "short") or who
        if guid and GetPlayerInfoByGUID then
            local _, classFile = GetPlayerInfoByGUID(guid)
            entry.ownerClass = classFile
        end
    end
    -- Won a roll for this a moment ago? Say how.
    local roll = itemID and rolls[itemID]
    if roll and not who and GetTime() - roll.time < 15 then
        local name = _G[ROLL_NAMES[roll.type] or ""] or ROLL_FALLBACK[roll.type] or "Roll"
        entry.tag = roll.roll and (name .. " · " .. roll.roll) or name
        entry.won = true
        rolls[itemID] = nil
    end
    entry.mergeKey = "item:" .. tostring(itemID or link) .. ":" .. (entry.owner or "")
    local _, _, _, _, icon, classID = GetItemInfoInstant(link)
    entry.icon, entry.classID = icon, classID
    return entry
end

function Items:Handle(link, quantity, spec, who, guid)
    if not link then return end
    if spec.source == "group" and not Setting("showGroup") then return end
    local entry = self:Build(link, quantity, spec, who, guid)
    if Fill(entry, link) then
        Deliver(entry, spec.source)
    elseif entry.itemID then
        local list = waiting[entry.itemID]
        if not list then
            list = {}
            waiting[entry.itemID] = list
            local itemID = entry.itemID
            C_Timer.After(2, function() Resolve(itemID, false) end)
        end
        list[#list + 1] = { entry = entry, source = spec.source }
    end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local function Secret(value) return issecretvalue and issecretvalue(value) end

function Items:OnLoot(text, _, _, _, playerName2, _, _, _, _, _, _, guid)
    if Secret(text) or type(text) ~= "string" then return end
    local linkText, quantity, spec, who = Parse(text)
    if not spec then return end
    local link = ExtractLink(linkText) or ExtractLink(text)
    if who and Secret(guid) then guid = nil end
    -- Some clients name the looter in the payload rather than the text.
    if who == "" and playerName2 and playerName2 ~= "" and not Secret(playerName2) then who = playerName2 end
    self:Handle(link, quantity, spec, who, guid)
end

host:OnInitialize(function()
    local events = CreateFrame("Frame")
    events:RegisterEvent("CHAT_MSG_LOOT")
    events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    if C_EventUtils == nil or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid("LOOT_ITEM_ROLL_WON") then
        pcall(events.RegisterEvent, events, "LOOT_ITEM_ROLL_WON")
    end
    events:SetScript("OnEvent", function(_, event, ...)
        if event == "CHAT_MSG_LOOT" then
            Items:OnLoot(...)
        elseif event == "GET_ITEM_INFO_RECEIVED" then
            local itemID, success = ...
            if waiting[itemID] then Resolve(itemID, success) end
        elseif event == "LOOT_ITEM_ROLL_WON" then
            local link, _, rollType, roll = ...
            local itemID = link and GetItemInfoInstant(link)
            if itemID then rolls[itemID] = { type = rollType, roll = roll, time = GetTime() } end
        end
    end)
end)

-- For the preview and for testing parsers by hand.
Items.Parse = Parse
Items.ToPattern = ToPattern
