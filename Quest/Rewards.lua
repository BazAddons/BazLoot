-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: the quest reward worth the most
--
-- When a quest offers a choice of rewards, the one that sells to a vendor
-- for the most gets a gold coin in its corner, and its tooltip says what
-- it sells for. Works when handing in, in the quest log and on the map.
---------------------------------------------------------------------------
local host = BazLoot

local Rewards = {}
host.QuestRewards = Rewards

local COIN_ATLAS, COIN_FILE = "coin-gold-20x20", "Interface\\MoneyFrame\\UI-GoldIcon"

local function Readable(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

-- What one choice is worth: its sell price times how many you get. nil
-- while the game is still loading the item; it then sends
-- GET_ITEM_INFO_RECEIVED and the panel is checked again.
local function Worth(button, questLog)
    local id = button:GetID()
    local link, count
    if questLog then
        link = GetQuestLogItemLink and GetQuestLogItemLink("choice", id)
        count = GetQuestLogChoiceInfo and select(3, GetQuestLogChoiceInfo(id))
    else
        link = GetQuestItemLink and GetQuestItemLink("choice", id)
        count = GetQuestItemInfo and select(3, GetQuestItemInfo("choice", id))
    end
    link, count = Readable(link), Readable(count)
    if type(link) ~= "string" then return nil end
    local price = Readable(select(11, C_Item.GetItemInfo(link)))
    if type(price) ~= "number" then return nil end
    return price * math.max(1, tonumber(count) or 1)
end

local function Mark(button, worth)
    local mark = button.bazBestMark
    if worth then
        if not mark then
            local icon = button.Icon or button.icon or _G[(button:GetName() or "") .. "IconTexture"]
            mark = button:CreateTexture(nil, "OVERLAY", nil, 7)
            mark:SetSize(16, 16)
            mark:SetPoint("TOPLEFT", icon or button, "TOPLEFT", -3, 3)
            if host.Media.HasAtlas(COIN_ATLAS) then mark:SetAtlas(COIN_ATLAS) else mark:SetTexture(COIN_FILE) end
            button.bazBestMark = mark
            button:HookScript("OnEnter", function(self)
                if self.bazBestWorth and GameTooltip:IsOwned(self) then
                    GameTooltip:AddLine("|TInterface\\MoneyFrame\\UI-GoldIcon:0|t Worth the most - sells for "
                        .. host.Media.FormatMoney(self.bazBestWorth), 1, 0.82, 0)
                    GameTooltip:Show()
                end
            end)
        end
        mark:Show()
    elseif mark then
        mark:Hide()
    end
    button.bazBestWorth = worth
end

-- Look over one rewards panel and mark the best choice. A mark that would
-- not tell you anything - one choice, nothing sells, or every choice sells
-- for the same - is left off.
function Rewards:Scan(frame, questLog)
    if not (frame and frame.RewardButtons) then return end
    local choices, best, lowest, loading = {}, 0, math.huge, false
    for _, button in ipairs(frame.RewardButtons) do
        if button:IsShown() and button.type == "choice" and button.objectType == "item" then
            local worth = Worth(button, questLog)
            if worth == nil then loading = true end
            choices[#choices + 1] = { button = button, worth = worth or 0 }
            best = math.max(best, worth or 0)
            lowest = math.min(lowest, worth or 0)
        else
            Mark(button, nil)
        end
    end
    local useful = host:Get("questRewardMarker") and #choices > 1 and best > 0 and best > lowest
    for _, choice in ipairs(choices) do
        Mark(choice.button, useful and choice.worth == best and best or nil)
    end
    self.waiting = loading and { frame = frame, questLog = questLog } or nil
    return useful and best or nil
end

function Rewards:Refresh()
    local frame = QuestInfoFrame and QuestInfoFrame.rewardsFrame
    if frame then self:Scan(frame, QuestInfoFrame.questLog) end
end

host:OnInitialize(function()
    -- Blizzard keeps QuestInfo_ShowRewards in a table, so hooking it by
    -- name would never run; QuestInfo_Display is called by name.
    if type(QuestInfo_Display) == "function" then
        hooksecurefunc("QuestInfo_Display", function() Rewards:Refresh() end)
    end
    local driver = CreateFrame("Frame")
    driver:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    driver:SetScript("OnEvent", function()
        local waiting = Rewards.waiting
        if waiting and waiting.frame:IsVisible() then Rewards:Scan(waiting.frame, waiting.questLog) end
    end)
end)

host:OnSettingChanged(function(key)
    if key == "questRewardMarker" or key == "*" then Rewards:Refresh() end
end)
