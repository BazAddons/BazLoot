-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: the quest reward worth the most
--
-- When a quest offers a choice of rewards, the one that sells to a vendor
-- for the most gets a gold coin in its corner, and its tooltip says what
-- it sells for. Works when handing in, in the quest log and on the map.
--
-- The marking itself is BazLib's shared quest reward service, so with
-- BazQuest also installed the coin is drawn once, not twice. BazLoot asks
-- for the coin while its setting is on.
---------------------------------------------------------------------------
local _, private = ...
local host = BazLoot

local Rewards = private.BazShared.QuestRewards
host.QuestRewards = Rewards

host:OnInitialize(function()
    Rewards:Register("BazLoot", {
        worth = function() return host:Get("questRewardMarker") end,
    })
end)

host:OnSettingChanged(function(key)
    if key == "questRewardMarker" or key == "*" then Rewards:Refresh() end
end)
