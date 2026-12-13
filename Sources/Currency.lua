-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: currencies
--
-- The game reports each change with the amount gained, so no chat text
-- needs reading. Honor, reputation tokens, dungeon currencies - anything
-- with an entry in the currency tab.
---------------------------------------------------------------------------
local host = BazLoot
local Media = host.Media

local function Setting(key) return host:Get(key) end

local function Secret(value) return issecretvalue and issecretvalue(value) end

local function OnCurrency(currencyID, quantity, change)
    if not currencyID or not change or Secret(change) or Secret(currencyID) then return end
    if change <= 0 or not Setting("showCurrency") then return end
    local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(currencyID)
    if not info or not info.name or info.name == "" then return end
    if info.isHeader then return end
    local quality = info.quality or 1
    if quality < Setting("currencyQuality") then return end

    local detail
    if Setting("showCurrencyTotal") then
        local total = quantity or info.quantity
        if total and not Secret(total) then
            detail = "Total " .. Media.Thousands(total)
            if info.maxQuantity and info.maxQuantity > 0 then
                detail = detail .. " / " .. Media.Thousands(info.maxQuantity)
            end
        end
    end
    local link = C_CurrencyInfo.GetCurrencyLink and C_CurrencyInfo.GetCurrencyLink(currencyID, change)
    host:Push({
        kind = "currency", currencyID = currencyID, name = info.name, icon = info.iconFileID,
        quality = quality, quantity = change, detail = detail, tag = "Currency", link = link,
        mergeKey = "currency:" .. currencyID,
    })
end

host:OnInitialize(function()
    local events = CreateFrame("Frame")
    events:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
    events:SetScript("OnEvent", function(_, _, currencyID, quantity, change)
        OnCurrency(currencyID, quantity, change)
    end)
end)
