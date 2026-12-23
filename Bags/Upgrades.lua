-- SPDX-License-Identifier: MIT
-- One pass over Blizzard's current slots for both bag indicators.
local _, private = ...
local host = BazLoot
local shared = private.BazShared
local arrows = shared.Upgrades
local upgrades = {}
host.BagUpgrades = upgrades

local function EachFrame(fn)
    if ContainerFrameCombinedBags then fn(ContainerFrameCombinedBags) end
    local frames = ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
    for _, frame in ipairs(frames or {}) do fn(frame) end
end

-- BazBags also calls this when its layout reuses a button for another slot.
local waiting
function upgrades:Update(button, info)
    local result
    if host:Get("upgradeArrows") and info then
        local link = shared.Readable(info.hyperlink)
        if link then
            result = arrows.Check(link)
            if result == false then waiting = true end
        elseif shared.Readable(info.itemID) then
            waiting = true
        end
    end
    arrows.Mark(button, result)
end

local function UpdateFrame(frame)
    if not frame.EnumerateValidItems or not frame:IsShown() then return end
    for _, button in frame:EnumerateValidItems() do
        if button.GetBagID then
            local bag, slot = button:GetBagID(), button:GetID()
            host.Junk:MarkButton(button, bag, slot)
            local info
            if host:Get("upgradeArrows") and bag and bag >= 0 and slot and slot > 0 then
                info = C_Container.GetContainerItemInfo(bag, slot)
            end
            upgrades:Update(button, info)
        end
    end
end

local hooked = {}
local function HookFrame(frame)
    if hooked[frame] or not frame.UpdateItems then return end
    hooked[frame] = true
    hooksecurefunc(frame, "UpdateItems", UpdateFrame)
    frame:HookScript("OnShow", UpdateFrame)
end

function host:RefreshBagButtons()
    EachFrame(HookFrame)
    EachFrame(UpdateFrame)
end

local queued
local function Refresh()
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        host:RefreshBagButtons()
        if BazBags and BazBags.Window then BazBags.Window:QueueRefresh() end
    end)
end

host:OnInitialize(function()
    EachFrame(HookFrame)
    local events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED",
        "GET_ITEM_INFO_RECEIVED", "ADDON_LOADED", "PLAYER_ENTERING_WORLD"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event)
        if event == "ADDON_LOADED" then EachFrame(HookFrame); return end
        if event == "GET_ITEM_INFO_RECEIVED" then
            if not waiting then return end
            waiting = nil
        end
        if host:Get("upgradeArrows") then Refresh() end
    end)
    Refresh()
end)

host:OnSettingChanged(function(key)
    if key == "upgradeArrows" or key == "*" then Refresh() end
end)
