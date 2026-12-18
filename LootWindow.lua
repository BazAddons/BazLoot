-- SPDX-License-Identifier: MIT
---------------------------------------------------------------------------
-- BazLoot: looting and Blizzard's loot window
--
-- Hiding the window outright would close the loot (its OnHide calls
-- CloseLoot), so instead it is simply never told to open. BazLoot watches
-- the loot events itself and hands LOOT_OPENED back to the window only
-- when it is needed: when you are looting by hand, or when something could
-- not be picked up - a full bag, an item waiting on a group roll, a locked
-- slot. You can never be left unable to reach your loot.
--
-- Instant loot takes everything the moment the game has the loot ready
-- (LOOT_READY), instead of waiting for the window and the game's own
-- auto-loot pace. The pickup filter (Loot/Pickup.lua) decides what is
-- taken when it is on.
---------------------------------------------------------------------------
local host = BazLoot

local LootWindow = {}
host.LootWindow = LootWindow

local function Setting(key) return host:Get(key) end
local function Blizzard() return _G.LootFrame end
local SLOT_ITEM = (Enum and Enum.LootSlotType and Enum.LootSlotType.Item) or 1

local lootOpen, session, handled = false, 0, false

local function OpenBlizzard(autoLoot, fromItem)
    local frame = Blizzard()
    local handler = frame and frame:GetScript("OnEvent")
    if handler and not frame:IsShown() then handler(frame, "LOOT_OPENED", autoLoot, fromItem) end
end

function LootWindow:Apply()
    local frame = Blizzard()
    if not frame then return end
    if Setting("lootWindow") == "show" then
        frame:RegisterEvent("LOOT_OPENED")
    else
        frame:UnregisterEvent("LOOT_OPENED")
    end
end

-- Take every slot that passes, last first so the indices hold still.
-- Returns the slots tried and the slots the filter left.
local function TakeAll(filter)
    local tried, skipped = {}, {}
    for slot = GetNumLootItems(), 1, -1 do
        if LootSlotHasItem(slot) then
            local take, why = true, nil
            if filter then take, why = host.Pickup:Decide(slot) end
            if take then
                tried[slot] = true
                LootSlot(slot)
            else
                skipped[slot] = why or true
            end
        end
    end
    return tried, skipped
end

-- Say what the pickup filter left behind, so a corpse that seems to
-- refuse to be looted explains itself. Each corpse is reported once.
-- "Filtered", drifting up from above your head and fading: enough to
-- show something happened, without a window or a sound.
local float
local function Float(count)
    if not float then
        float = CreateFrame("Frame", nil, UIParent)
        float:SetSize(200, 20)
        float:SetFrameStrata("HIGH")
        float.text = float:CreateFontString(nil, "OVERLAY")
        host.Media.SetBlizzardFont(float.text, 15, "OUTLINE")
        float.text:SetPoint("CENTER")
        float.text:SetTextColor(0.85, 0.8, 0.7)
        local anim = float:CreateAnimationGroup()
        local rise = anim:CreateAnimation("Translation")
        rise:SetOffset(0, 28)
        rise:SetDuration(1.4)
        rise:SetSmoothing("OUT")
        local fade = anim:CreateAnimation("Alpha")
        fade:SetFromAlpha(1)
        fade:SetToAlpha(0)
        fade:SetStartDelay(0.5)
        fade:SetDuration(0.9)
        anim:SetScript("OnFinished", function() float:Hide() end)
        float.anim = anim
    end
    float:ClearAllPoints()
    -- Your character stands just below the middle of the screen.
    float:SetPoint("CENTER", UIParent, "CENTER", 0, 110)
    float.text:SetText(count > 1 and ("Filtered (" .. count .. ")") or "Filtered")
    float.anim:Stop()
    float:SetAlpha(1)
    float:Show()
    float.anim:Play()
end
LootWindow.Float = Float

-- The game's print handler always uses the default chat frame. BazChat
-- selects its own tab, independently of Blizzard's SELECTED_CHAT_FRAME.
-- Send one local message through the tab's normal AddMessage hook.
local function ReportInChat(message)
    local frame = SELECTED_CHAT_FRAME
    local window = BazChat and BazChat.Window
    if window and window.Frame and window:Frame() and window.Active and window.TabList then
        local active = window.Active()
        for _, tab in ipairs(window.TabList()) do
            if tab.id == active then frame = tab.frame; break end
        end
    end
    if frame and frame ~= DEFAULT_CHAT_FRAME and frame.AddMessage then
        local text = "|cffffcc66" .. host.title .. "|r: " .. message
        if pcall(frame.AddMessage, frame, text) then return end
    end
    host:Print(message)
end

local reported = {}
function LootWindow:ReportLeft(skipped)
    local firstSlot = next(skipped)
    if not firstSlot then return end
    if Setting("pickupFloat") then
        local count = 0
        for _ in pairs(skipped) do count = count + 1 end
        Float(count)
    end
    if not Setting("pickupReport") then return end
    local guid = GetLootSourceInfo and GetLootSourceInfo(firstSlot)
    if guid and reported[guid] then return end
    local parts = {}
    for slot, why in pairs(skipped) do
        local link = GetLootSlotLink(slot)
        local _, name, quantity = GetLootSlotInfo(slot)
        local item = (link or name or "?") .. ((quantity or 1) > 1 and (" x" .. quantity) or "")
        parts[#parts + 1] = type(why) == "string" and (item .. " (" .. why .. ")") or item
    end
    ReportInChat("Left on the corpse: " .. table.concat(parts, ", ") .. ". Hold Shift as you loot to take everything.")
    if guid then reported[guid] = true end
end

-- Decide how this loot is handled. Runs once per loot, either the moment
-- the loot is ready (instant loot) or when the window would open.
function LootWindow:Handle(autoLoot, fromItem)
    if handled then return end
    handled = true
    session = session + 1
    local mine = session
    local mode = Setting("lootWindow")
    local filtering = host.Pickup:Enabled() and not autoLoot

    local tried, skipped
    if autoLoot then
        -- The game is auto-looting everything. Instant loot just beats it to it.
        if Setting("instantLoot") then tried = TakeAll(false) end
        if mode == "show" then return end
    elseif filtering then
        tried, skipped = TakeAll(true)
    else
        -- Looting by hand.
        if mode == "show" then return end
        if mode == "hideAuto" then return OpenBlizzard(autoLoot, fromItem) end
        tried = TakeAll(false)
    end

    -- A moment later: anything we tried to take that is still here needs
    -- the window (a full bag, a roll, a confirmation, a locked slot).
    -- Whatever the filter left either stays behind or is shown. With the
    -- bags-full filter, an item that did not fit waits for the swap prompt
    -- if it is worth more than your junk, and is filtered if it is not.
    C_Timer.After(Setting("instantLoot") and 0.3 or 0.5, function()
        if not lootOpen or session ~= mine then return end
        local stuck, leftover, waiting = false, false, false
        local full = filtering and host.Pickup:FullOnly() and host.Junk.FreeSlots() == 0
        for slot = 1, GetNumLootItems() do
            if LootSlotHasItem(slot) then
                if skipped and skipped[slot] then
                    leftover = true
                elseif full and not select(6, GetLootSlotInfo(slot)) and GetLootSlotType(slot) == SLOT_ITEM then
                    local worth, why = host.Swap:Worth(slot)
                    if worth then
                        waiting = true
                    else
                        skipped[slot], leftover = why, true
                    end
                else
                    stuck = true
                end
            end
        end
        if filtering then LootWindow:ReportLeft(skipped) end
        if stuck then
            if mode ~= "show" then OpenBlizzard(false, fromItem) end
        elseif waiting then
            LootWindow.waiting = mine
        else
            LootWindow:Finish(mode, leftover, filtering, fromItem)
        end
    end)
end

-- Close the loot, or show what the filter left if you asked to see it.
function LootWindow:Finish(mode, leftover, filtering, fromItem)
    if leftover and Setting("pickupLeftover") == "window" then
        if mode ~= "show" then OpenBlizzard(false, fromItem) end
    elseif mode ~= "show" or filtering then
        CloseLoot()
    end
end

-- The swap prompt has nothing more to offer for this loot.
function LootWindow:SwapsDone()
    if self.waiting ~= session or not lootOpen then return end
    self.waiting = nil
    local leftover = false
    for slot = 1, GetNumLootItems() do
        if LootSlotHasItem(slot) then leftover = true end
    end
    self:Finish(Setting("lootWindow"), leftover, true)
end

host:OnInitialize(function()
    LootWindow:Apply()
    local events = CreateFrame("Frame")
    events:RegisterEvent("LOOT_READY")
    events:RegisterEvent("LOOT_OPENED")
    events:RegisterEvent("LOOT_CLOSED")
    events:SetScript("OnEvent", function(_, event, autoLoot, fromItem)
        if event == "LOOT_CLOSED" then
            lootOpen, handled = false, false
            LootWindow.waiting = nil
            return
        end
        lootOpen = true
        if event == "LOOT_READY" and not Setting("instantLoot") then return end
        LootWindow:Handle(autoLoot, fromItem)
    end)
end)

host:OnSettingChanged(function(key)
    if key == "lootWindow" or key == "*" then LootWindow:Apply() end
end)
