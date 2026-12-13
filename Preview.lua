-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: preview
--
-- A spread of made-up loot so every setting can be seen without farming
-- for it. Preview entries ignore the filters and the combat rule.
---------------------------------------------------------------------------
local host = BazLoot
local Media = host.Media

local SAMPLES = {
    { kind = "item", name = "Linen Cloth", quality = 1, quantity = 4, icon = "Interface\\Icons\\INV_Fabric_Linen_01",
      detail = "Cloth  ·  |cffa8a8a820 in bags|r", tag = "Looted" },
    { kind = "money", money = 23475, icon = Media.MONEY_ICON_SMALL, quality = 1, tag = "Looted" },
    { kind = "item", name = "Wanderer's Bracers", quality = 2, quantity = 1, icon = "Interface\\Icons\\INV_Bracer_07",
      detail = "|cffffd10024|r  ·  Leather Wrist", tag = "Looted" },
    { kind = "item", name = "Gleaming Claymore", quality = 3, quantity = 1, icon = "Interface\\Icons\\INV_Sword_04",
      detail = "|cffffd10031|r  ·  Two-Handed Swords", tag = "Need · 87", won = true },
    { kind = "currency", name = "Honor Points", quality = 1, quantity = 150, icon = "Interface\\Icons\\INV_BannerPVP_02",
      detail = "Total 2,150 / 15,000", tag = "Currency" },
    { kind = "item", name = "Crown of the Fallen King", quality = 4, quantity = 1, icon = "Interface\\Icons\\INV_Crown_01",
      detail = "|cffffd10045|r  ·  Plate Head", tag = "Looted" },
    { kind = "item", name = "Runecloth", quality = 1, quantity = 12, icon = "Interface\\Icons\\INV_Fabric_Linen_01",
      owner = "Thalindra", ownerClass = "MAGE", detail = "Cloth", tag = "Looted" },
    { kind = "item", name = "Sulfuras, Hand of Ragnaros", quality = 5, quantity = 1, icon = "Interface\\Icons\\INV_Hammer_Unique_Sulfuras",
      detail = "|cffffd10080|r  ·  Two-Handed Maces", tag = "Looted" },
}

local timers = {}
local function Cancel()
    for _, timer in ipairs(timers) do timer:Cancel() end
    wipe(timers)
end

function host:Preview(which)
    if not self:IsReady() then return end
    Cancel()
    local list = SAMPLES
    if which == "legendary" then list = { SAMPLES[8] } elseif which == "epic" then list = { SAMPLES[6] } end
    for index, sample in ipairs(list) do
        timers[#timers + 1] = C_Timer.NewTimer((index - 1) * 0.45, function()
            local entry = host.Copy(sample)
            entry.isPreview = true
            entry.mergeKey = "preview:" .. index .. ":" .. GetTime()
            if host:Get("enabled") then host.Stack:Push(entry) end
        end)
    end
    -- Show that more of the same item stacks onto its toast.
    if which == nil and host:Get("merge") then
        timers[#timers + 1] = C_Timer.NewTimer(#list * 0.45 + 0.6, function()
            host.Stack:Push({ kind = "item", name = "Linen Cloth", quality = 1, quantity = 3, isPreview = true,
                icon = "Interface\\Icons\\INV_Fabric_Linen_01", mergeKey = "preview:merge" })
        end)
        timers[#timers + 1] = C_Timer.NewTimer(#list * 0.45 + 1.6, function()
            host.Stack:Push({ kind = "item", name = "Linen Cloth", quality = 1, quantity = 2, isPreview = true,
                icon = "Interface\\Icons\\INV_Fabric_Linen_01", mergeKey = "preview:merge" })
        end)
    end
end

---------------------------------------------------------------------------
-- Pinned samples
--
-- While pinned, sample popups never time out, so every setting can be
-- watched as it changes. Real loot still comes and goes as normal.
---------------------------------------------------------------------------

local function Samples()
    local list = {}
    for _, toast in ipairs(host.Stack.active) do
        if toast.entry and toast.entry.isPreview and toast.state ~= "exit" and toast.state ~= "done" then
            list[#list + 1] = toast
        end
    end
    return list
end

function host:AreSamplesPinned() return self.Stack.pinned == true end

function host:SetSamplesPinned(pinned)
    if not self:IsReady() then return end
    pinned = pinned and true or false
    if self.Stack.pinned == pinned then return end
    self.Stack.pinned = pinned
    if pinned then
        if #Samples() == 0 then self:Preview() end
    else
        Cancel()
        -- Let them leave one after another rather than all at once.
        local list = Samples()
        table.sort(list, function(a, b) return a.seq < b.seq end)
        for index, toast in ipairs(list) do
            toast.remaining = math.min(toast.remaining, 0.6 + index * 0.25)
        end
    end
    if self.RefreshVisibleOptions then self:RefreshVisibleOptions() end
end

-- Play the entrance again on every sample, newest last.
function host:ReplaySamples()
    if not self:IsReady() then return end
    local list = Samples()
    if #list == 0 then return self:Preview() end
    table.sort(list, function(a, b) return a.seq < b.seq end)
    for index, toast in ipairs(list) do
        local entry = toast.entry
        toast.body:SetAlpha(0)
        timers[#timers + 1] = C_Timer.NewTimer((index - 1) * 0.15, function()
            if toast.entry == entry then toast:Begin(entry) end
        end)
    end
end

-- Changing how popups arrive replays the pinned samples so it can be seen.
local ENTRANCE = { enterStyle = true, motion = true, animSpeed = true, iconPop = true, entranceFlash = true, flashQuality = true }
host:OnSettingChanged(function(key)
    if ENTRANCE[key] and host:AreSamplesPinned() then host:ReplaySamples() end
end)

-- Closing the settings window lets pinned samples go.
host:OnInitialize(function()
    local panel = _G.SettingsPanel
    if panel and panel.HookScript then
        panel:HookScript("OnHide", function() host:SetSamplesPinned(false) end)
    end
end)

host:AddCommand("test", "show sample popups (also: /bl test epic, /bl test legendary)", function(rest)
    host:Preview(rest ~= "" and rest:lower() or nil)
end)
host:AddCommand("pin", "keep sample popups on screen until you run it again", function()
    host:SetSamplesPinned(not host:AreSamplesPinned())
    host:Print(host:AreSamplesPinned() and "Sample popups will stay on screen. /bl pin again to release them." or "Sample popups released.")
end)
host:AddCommand("replay", "replay the sample popups' entrance", function() host:ReplaySamples() end)
