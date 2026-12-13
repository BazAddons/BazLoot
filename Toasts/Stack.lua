-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: the stack
--
-- Owns the anchor the toasts hang from, decides which entries become
-- toasts, and glides the toasts into their slots. A toast keeps its slot
-- while it leaves, so the ones behind it close the gap only once it has
-- gone, and they slide there rather than jump.
---------------------------------------------------------------------------
local host = BazLoot
local Media = host.Media
local Toast = host.Toast

local Stack = { active = {}, pool = {}, queue = {}, created = 0 }
host.Stack = Stack

local function Setting(key) return host:Get(key) end

---------------------------------------------------------------------------
-- Anchor
---------------------------------------------------------------------------

function Stack:CreateAnchor()
    local anchor = CreateFrame("Frame", "BazLootAnchor", UIParent)
    anchor:SetFrameStrata("HIGH")
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    anchor:RegisterForDrag("LeftButton")
    anchor:SetScript("OnDragStart", function(frame) frame:StartMoving() end)
    anchor:SetScript("OnDragStop", function(frame)
        frame:StopMovingOrSizing()
        local point, _, relativePoint, x, y = frame:GetPoint(1)
        host:Set("position", { point = point, relativePoint = relativePoint, x = x, y = y })
    end)
    anchor:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then host:Set("locked", true) end
    end)

    local box = CreateFrame("Frame", nil, anchor)
    box:SetAllPoints()
    host.Theme.ApplyFlatPanel(box, { 0.04, 0.035, 0.03, 0.85 }, { 1, 0.82, 0, 0.9 })
    box.title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    box.title:SetPoint("CENTER", 0, 7)
    box.title:SetText("BazLoot")
    box.hint = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box.hint:SetPoint("TOP", box.title, "BOTTOM", 0, -3)
    box.hint:SetText("Drag to move  ·  Right-click to lock")
    box.arrow = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    anchor.box = box

    self.anchor = anchor
    self.container = anchor
    anchor:SetScript("OnUpdate", function(_, elapsed) self:Glide(elapsed) end)
end

function Stack:ApplyAnchor()
    local anchor = self.anchor
    local pos = Setting("position")
    anchor:ClearAllPoints()
    anchor:SetPoint(pos.point or "LEFT", UIParent, pos.relativePoint or pos.point or "LEFT", pos.x or 0, pos.y or 0)
    -- 100% is the size BazLoot was tuned at: 85% of the frame's natural size.
    anchor:SetScale(Setting("scale") * 0.85)
    anchor:SetSize(Setting("width"), Setting("iconSize") + 12)

    local unlocked = not Setting("locked")
    anchor:EnableMouse(unlocked)
    anchor.box:SetShown(unlocked)
    anchor.box.arrow:ClearAllPoints()
    if Setting("growth") == "down" then
        anchor.box.arrow:SetPoint("TOP", anchor.box, "BOTTOM", 0, -2)
        anchor.box.arrow:SetText("toasts stack downward")
    else
        anchor.box.arrow:SetPoint("BOTTOM", anchor.box, "TOP", 0, 2)
        anchor.box.arrow:SetText("toasts stack upward")
    end
    self:Layout(true)
end

function Stack:ResetPosition()
    host:Set("position", host.Copy(host.defaults.position))
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------

-- Work out every toast's slot. Snap places them at once, which is what a
-- settings change wants; otherwise they glide there.
function Stack:Layout(snap)
    local spacing = Setting("spacing")
    local offset = 0
    for _, toast in ipairs(self.active) do
        toast.target = offset
        if snap or toast.current == nil then toast.current = offset end
        offset = offset + (toast.height or 0) + spacing
    end
    self:Place()
end

function Stack:Place()
    local down = Setting("growth") == "down"
    for _, toast in ipairs(self.active) do
        toast:ClearAllPoints()
        if down then
            toast:SetPoint("TOP", self.anchor, "TOP", 0, -toast.current)
        else
            toast:SetPoint("BOTTOM", self.anchor, "BOTTOM", 0, toast.current)
        end
    end
end

function Stack:Glide(elapsed)
    local moving = false
    local rate = math.min(1, elapsed * 10 * Setting("animSpeed"))
    for _, toast in ipairs(self.active) do
        local gap = (toast.target or 0) - (toast.current or 0)
        if math.abs(gap) > 0.3 then
            toast.current = toast.current + gap * rate
            moving = true
        elseif gap ~= 0 then
            toast.current = toast.target
            moving = true
        end
    end
    if moving then self:Place() end
end

---------------------------------------------------------------------------
-- Toasts in and out
---------------------------------------------------------------------------

function Stack:Acquire()
    local toast = table.remove(self.pool)
    if not toast then
        self.created = self.created + 1
        toast = Toast.Create(self, self.created)
    end
    return toast
end

function Stack:Release(toast)
    for index, item in ipairs(self.active) do
        if item == toast then table.remove(self.active, index) break end
    end
    toast.entry = nil
    self.pool[#self.pool + 1] = toast
    self:Layout()
    self:Drain()
end

local function Live(toast) return toast.state ~= "exit" and toast.state ~= "done" end

function Stack:LiveCount()
    local count = 0
    for _, toast in ipairs(self.active) do if Live(toast) then count = count + 1 end end
    return count
end

local function FindMerge(list, entry)
    if not entry.mergeKey or not Setting("merge") then return end
    for _, item in ipairs(list) do
        local other = item.entry or item
        if other and other.mergeKey == entry.mergeKey and (item.state == nil or item.state ~= "done") then
            return item
        end
    end
end

local function InCombat()
    return InCombatLockdown() or UnitAffectingCombat("player")
end

function Stack:Push(entry)
    local combat = Setting("combatMode")
    if InCombat() and combat ~= "show" and not entry.isPreview then
        if combat == "hide" then return end
        return self:Enqueue(entry)
    end

    local toast = FindMerge(self.active, entry)
    if toast then
        toast:Merge(entry)
        return
    end

    if self:LiveCount() >= Setting("maxToasts") then
        if Setting("overflow") == "queue" then return self:Enqueue(entry) end
        -- Make room by sending the oldest on its way.
        local oldest
        for _, item in ipairs(self.active) do
            if Live(item) and (not oldest or item.seq < oldest.seq) then oldest = item end
        end
        if oldest then oldest:Dismiss() end
    end
    self:Show(entry)
end

function Stack:Enqueue(entry)
    local queued = FindMerge(self.queue, entry)
    if queued then
        if entry.kind == "money" then
            queued.money = (queued.money or 0) + (entry.money or 0)
        else
            queued.quantity = (queued.quantity or 1) + (entry.quantity or 1)
        end
        return
    end
    self.queue[#self.queue + 1] = entry
end

function Stack:Drain()
    if #self.queue == 0 or (InCombat() and Setting("combatMode") == "queue") then return end
    while #self.queue > 0 and self:LiveCount() < Setting("maxToasts") do
        self:Show(table.remove(self.queue, 1))
    end
end

function Stack:Show(entry)
    local toast = self:Acquire()
    self.seq = (self.seq or 0) + 1
    toast.seq = self.seq
    if Setting("newestAt") == "far" then
        table.insert(self.active, toast)
    else
        table.insert(self.active, 1, toast)
    end
    toast:Begin(entry)
    self:Layout()
    -- A new toast appears in its slot; only the others glide aside.
    toast.current = toast.target
    self:Place()
    self:PlaySound(entry)
end

function Stack:PlaySound(entry)
    if not Setting("sound") or entry.silent then return end
    local now = GetTime()
    if self.lastSound and now - self.lastSound < 0.25 then return end
    local quality = entry.quality or 1
    local key
    if entry.kind == "item" and quality >= 5 then
        key = Setting("soundLegendary")
    elseif entry.kind == "item" and Setting("soundQuality") < 99 and quality >= Setting("soundQuality") then
        key = Setting("soundRare")
    elseif entry.kind == "money" then
        key = Setting("soundMoney")
    elseif entry.kind == "currency" then
        key = Setting("soundCurrency")
    end
    if key and key ~= "none" then
        self.lastSound = now
        Media.PlaySound(key)
    end
end

function Stack:Clear()
    wipe(self.queue)
    for index = #self.active, 1, -1 do self.active[index]:Dismiss(true) end
end

function Stack:Refresh()
    for _, toast in ipairs(self.active) do
        if toast.entry then toast:ApplyStyle(); toast:StartEffects() end
    end
    self:ApplyAnchor()
end

---------------------------------------------------------------------------
-- Wiring
---------------------------------------------------------------------------

host:OnInitialize(function()
    Stack:CreateAnchor()
    Stack:ApplyAnchor()
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function() Stack:Drain() end)
end)

local LAYOUT_KEYS = {
    position = true, scale = true, growth = true, spacing = true, locked = true, width = true, iconSize = true,
}
local quiet = { enabled = true, launcherMode = true, minimap = true }
host:OnSettingChanged(function(key)
    if not Stack.anchor or quiet[key] then return end
    if LAYOUT_KEYS[key] then
        Stack:ApplyAnchor()
        if key == "width" or key == "iconSize" then Stack:Refresh() end
    else
        Stack:Refresh()
    end
end)

host:AddCommand("unlock", "show the anchor so you can move the popups", function() host:Set("locked", false) end)
host:AddCommand("lock", "hide the anchor", function() host:Set("locked", true) end)
host:AddCommand("reset", "move the popups back to their default place", function() Stack:ResetPosition() end)
host:AddCommand("clear", "dismiss every popup", function() Stack:Clear() end)
