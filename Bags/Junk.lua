-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: the cheapest junk in your bags
--
-- When bags fill up, the question is always "what do I throw away?". The
-- answer is the gray item whose whole stack sells for the least, so that
-- item gets a mark - a red X in its corner and a soft red glow - in
-- Blizzard's own bags and in Baganator. Its tooltip says why.
---------------------------------------------------------------------------
local host = BazLoot

local Junk = {}
host.Junk = Junk

local function Setting(key) return host:Get(key) end

Junk.ICONS = {
    { "redx",  "Red X",  atlas = "common-icon-redx" },
    { "skull", "Skull",  file = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull" },
    { "coin",  "Copper coin", file = "Interface\\MoneyFrame\\UI-CopperIcon" },
    { "trash", "Bin", file = "Interface\\Buttons\\UI-GroupLoot-Pass-Up" },
}
local iconByKey = {}
for _, icon in ipairs(Junk.ICONS) do iconByKey[icon[1]] = icon end

local function SetIcon(texture)
    local icon = iconByKey[Setting("junkIcon")] or iconByKey.redx
    if icon.atlas and host.Media.HasAtlas(icon.atlas) then
        texture:SetAtlas(icon.atlas)
    else
        texture:SetTexture(icon.file or "Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    end
end

---------------------------------------------------------------------------
-- Finding it
---------------------------------------------------------------------------

local cheapest -- { bag, slot, link, value, count }

local function BagRange()
    local last = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
    return 0, last
end

local function FreeSlots()
    local free = 0
    local first, last = BagRange()
    for bag = first, last do
        local n, family = C_Container.GetContainerNumFreeSlots(bag)
        if (family or 0) == 0 then free = free + (n or 0) end
    end
    return free
end

Junk.FreeSlots = FreeSlots

local function SellPrice(itemID)
    local price = select(11, C_Item.GetItemInfo(itemID))
    return price
end

function Junk:Scan()
    local best
    local waiting = false
    local first, last = BagRange()
    for bag = first, last do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.quality == 0 and info.itemID then
                local price = info.hasNoValue and 0 or SellPrice(info.itemID)
                if price == nil then
                    waiting = true
                else
                    local count = info.stackCount or 1
                    local value = price * count
                    if not best or value < best.value or (value == best.value and count < best.count) then
                        best = { bag = bag, slot = slot, link = info.hyperlink, value = value, count = count, quality = 0, icon = info.iconFileID }
                    end
                end
            end
        end
    end
    self.waiting = waiting
    return best
end

-- Whether the mark should be on show at all right now.
function Junk:Active()
    if not Setting("junkMarker") or not cheapest then return false end
    local when = Setting("junkWhenFree")
    return when <= 0 or FreeSlots() <= when
end

function Junk:Is(bag, slot)
    return self:Active() and cheapest.bag == bag and cheapest.slot == slot
end

function Junk:Cheapest() return cheapest end

---------------------------------------------------------------------------
-- The mark on an item button
---------------------------------------------------------------------------

local function Glow(button)
    if button.bazJunkGlow then return button.bazJunkGlow end
    local glow = button:CreateTexture(nil, "OVERLAY", nil, 6)
    glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(1, 0.15, 0.1)
    glow:SetPoint("CENTER")
    local pulse = glow:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local alpha = pulse:CreateAnimation("Alpha")
    alpha:SetFromAlpha(0.35)
    alpha:SetToAlpha(1)
    alpha:SetDuration(0.8)
    alpha:SetSmoothing("IN_OUT")
    glow.pulse = pulse
    glow:Hide()
    button.bazJunkGlow = glow
    return glow
end

local function ShowGlow(button, on)
    local style = Setting("junkStyle")
    on = on and (style == "both" or style == "glow")
    if not on then
        if button.bazJunkGlow then button.bazJunkGlow.pulse:Stop(); button.bazJunkGlow:Hide() end
        return
    end
    local glow = Glow(button)
    local size = (button:GetWidth() or 37) * 1.75
    glow:SetSize(size, size)
    glow:Show()
    if Setting("junkPulse") then
        if not glow.pulse:IsPlaying() then glow.pulse:Play() end
    else
        glow.pulse:Stop()
        glow:SetAlpha(0.85)
    end
end

local function IconWanted()
    local style = Setting("junkStyle")
    return style == "both" or style == "icon"
end

-- Blizzard's bags: our own mark on each button.
local function MarkBlizzard(button, on)
    local mark = button.bazJunkMark
    if on and IconWanted() then
        if not mark then
            mark = button:CreateTexture(nil, "OVERLAY", nil, 7)
            mark:SetPoint("TOPLEFT", -2, 2)
            button.bazJunkMark = mark
        end
        local size = math.floor((button:GetWidth() or 37) * 0.45 * Setting("junkIconSize") + 0.5)
        mark:SetSize(size, size)
        SetIcon(mark)
        mark:Show()
    elseif mark then
        mark:Hide()
    end
    ShowGlow(button, on)
end

local function EachBlizzardFrame(fn)
    if ContainerFrameCombinedBags then fn(ContainerFrameCombinedBags) end
    local frames = ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
    for _, frame in ipairs(frames or {}) do fn(frame) end
end

local function UpdateBlizzardFrame(frame)
    if not frame.EnumerateValidItems or not frame:IsShown() then return end
    for _, button in frame:EnumerateValidItems() do
        if button.GetBagID then
            MarkBlizzard(button, Junk:Is(button:GetBagID(), button:GetID()))
        end
    end
end

local hooked = {}
local function HookBlizzard()
    EachBlizzardFrame(function(frame)
        if hooked[frame] or not frame.UpdateItems then return end
        hooked[frame] = true
        hooksecurefunc(frame, "UpdateItems", UpdateBlizzardFrame)
    end)
end

---------------------------------------------------------------------------
-- Baganator: a corner widget through its public API
---------------------------------------------------------------------------

local function BaganatorLocation(widget, details)
    local location = details and details.itemLocation
    if location and location.bagID then return location.bagID, location.slotIndex end
    local button = widget.button
    if button and button.GetBagID then
        local ok, bag = pcall(button.GetBagID, button)
        if ok and bag then return bag, button:GetID() end
    end
end

local function RegisterBaganator()
    if Junk.baganator or not (Baganator and Baganator.API and Baganator.API.RegisterCornerWidget) then return end
    Junk.baganator = true
    Baganator.API.RegisterCornerWidget("BazLoot: cheapest junk", "bazloot_cheapest_junk",
        function(widget, details)
            local bag, slot = BaganatorLocation(widget, details)
            local on = bag ~= nil and Junk:Is(bag, slot)
            if widget.button then ShowGlow(widget.button, on) end
            if on then
                SetIcon(widget.icon)
                local size = math.floor(16 * Setting("junkIconSize") + 0.5)
                widget:SetSize(size, size)
            end
            return on and IconWanted()
        end,
        function(itemButton)
            local widget = CreateFrame("Frame", nil, itemButton)
            widget:SetSize(16, 16)
            widget.icon = widget:CreateTexture(nil, "OVERLAY")
            widget.icon:SetAllPoints()
            widget.button = itemButton
            widget.padding = 0
            return widget
        end,
        { corner = "top_left", priority = 1 })
end

---------------------------------------------------------------------------
-- Keeping it current
---------------------------------------------------------------------------

function Junk:Refresh()
    cheapest = self:Scan()
    EachBlizzardFrame(UpdateBlizzardFrame)
    if Junk.baganator and Baganator.API.RequestItemButtonsRefresh then
        Baganator.API.RequestItemButtonsRefresh()
    end
end

local pending
local function Soon()
    if pending then return end
    pending = true
    C_Timer.After(0.2, function() pending = false; Junk:Refresh() end)
end

-- Tooltip line on the marked item.
local function OnTooltip(tooltip)
    if not Setting("junkMarker") or not Setting("junkTooltip") or not cheapest then return end
    local owner = tooltip.GetOwner and tooltip:GetOwner()
    if not owner then return end
    local bag, slot
    if owner.GetBagID then
        local ok, b = pcall(owner.GetBagID, owner)
        if ok then bag, slot = b, owner:GetID() end
    end
    if bag == cheapest.bag and slot == cheapest.slot then
        local worth = cheapest.value > 0 and host.Media.FormatMoney(cheapest.value) or "nothing"
        tooltip:AddLine(" ")
        tooltip:AddLine("|cffff5040Cheapest junk in your bags|r - sells for " .. worth, 1, 0.82, 0)
        tooltip:Show()
    end
end

host:OnInitialize(function()
    HookBlizzard()
    RegisterBaganator()
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnTooltip)
    end
    local driver = CreateFrame("Frame")
    for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED", "ADDON_LOADED" }) do
        driver:RegisterEvent(event)
    end
    driver:SetScript("OnEvent", function(_, event, arg)
        if event == "GET_ITEM_INFO_RECEIVED" and not Junk.waiting then return end
        if event == "ADDON_LOADED" then
            if arg == "Baganator" then RegisterBaganator() end
            HookBlizzard()
            return
        end
        Soon()
    end)
    Soon()
end)

local KEYS = { junkMarker = true, junkStyle = true, junkIcon = true, junkIconSize = true, junkPulse = true, junkWhenFree = true, ["*"] = true }
host:OnSettingChanged(function(key) if KEYS[key] then Soon() end end)

host:AddCommand("junk", "say which item is the cheapest junk in your bags", function()
    local best = Junk:Scan()
    if not best then host:Print("No junk in your bags.") return end
    local worth = best.value > 0 and host.Media.FormatMoney(best.value) or "nothing"
    host:Print(("Cheapest junk: %s%s - sells for %s."):format(best.link or "?", best.count > 1 and (" x" .. best.count) or "", worth))
end)
