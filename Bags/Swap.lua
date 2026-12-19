-- SPDX-License-Identifier: MIT
---------------------------------------------------------------------------
-- BazLoot: swap junk for loot
--
-- Bags full, and the corpse holds something worth more than the cheapest
-- junk you carry? A prompt offers the trade: one click deletes the junk and
-- takes the loot. Blizzard only lets an item be destroyed during a real
-- click or key press, so this can never happen on its own - the click on
-- the prompt (or its key binding) is what makes it allowed.
--
-- Only gray items are ever deleted, and only when the loot is worth more.
-- Quest items, things on your Always take list, and anything better than
-- gray with no vendor price count as worth more than any junk.
---------------------------------------------------------------------------
local host = BazLoot
local Media = host.Media

local Swap = {}
host.Swap = Swap

local function Setting(key) return host:Get(key) end

local SLOT_ITEM = (Enum and Enum.LootSlotType and Enum.LootSlotType.Item) or 1
local PRICELESS = math.huge

local lootOpen, session = false, 0
local confirming  -- unique to one showing of the confirmation dialog
local skipped = {}   -- loot slots you said no to, this loot
local offer          -- { loot = {...}, junk = {...} } on show right now

BINDING_HEADER_BAZLOOT = "BazLoot"
BINDING_NAME_BAZLOOT_SWAP = "Swap junk for loot (bags full)"

---------------------------------------------------------------------------
-- What is it worth?
---------------------------------------------------------------------------

local function LootValue(slot, forSwap)
    local _, name, quantity, _, quality, locked, isQuestItem, questID = GetLootSlotInfo(slot)
    if forSwap and (locked or not quantity or quantity < 1 or not quality) then return end
    local link = GetLootSlotLink(slot)
    if not link or link == "" then return nil end
    quantity = quantity or 1
    local info = { slot = slot, link = link, name = name, count = quantity, quality = quality or 1 }
    local itemID = C_Item.GetItemInfoInstant(link)
    info.icon = select(5, C_Item.GetItemInfoInstant(link))
    local Lists = host.ItemLists
    if isQuestItem or questID then info.value, info.why = PRICELESS, "quest item"
    elseif Lists and Lists.Listed(Lists.List("pickupAlways"), itemID, name) then info.value, info.why = PRICELESS, "on your always list"
    else
        local price = select(11, C_Item.GetItemInfo(link))
        if forSwap and price == nil then return end
        if (price == nil or price == 0) and (quality or 0) >= 1 then
            info.value, info.why = PRICELESS, "no vendor price"
        else
            info.value = (price or 0) * quantity
        end
    end
    return info
end

-- Is this loot slot worth deleting the cheapest junk for? The second
-- value says why not, for the pickup filter's report.
function Swap:Worth(slot)
    if not Setting("swapEnabled") then return false, "bags full" end
    local junk = host.Junk:Scan()
    if not junk then return false, "bags full, no junk to delete" end
    local info = LootValue(slot)
    if info and info.value > junk.value then return true end
    return false, "bags full, worth less than your cheapest junk"
end

-- Resolve only slots that are safe to offer. The game may still be
-- filling in prices, item links and locks when the loot window opens.
local function ReadLoot(slot)
    if skipped[slot] or not LootSlotHasItem(slot) or GetLootSlotType(slot) ~= SLOT_ITEM then return end
    if host.Pickup:Enabled() and not host.Pickup:Wants(slot) then return end
    local info = LootValue(slot, true)
    if info and GetLootSourceInfo then info.source = GetLootSourceInfo(slot) end
    return info
end

local function ReadJunk()
    if host.Junk.FreeSlots() > 0 then return end
    local junk = host.Junk:Scan()
    if not junk or not junk.link or junk.link == "" then return end
    local info = C_Container.GetContainerItemInfo(junk.bag, junk.slot)
    if not info or info.isLocked or info.quality ~= 0 or info.hyperlink ~= junk.link
        or info.stackCount ~= junk.count or junk.count < 1 then return end
    if type(info.itemID) ~= "number" or info.itemID <= 0 then return end
    if C_Container.GetContainerItemQuestInfo then
        local quest = C_Container.GetContainerItemQuestInfo(junk.bag, junk.slot)
        if quest and (quest.isQuestItem or (quest.questID or 0) > 0) then return end
    end
    junk.itemID = info.itemID
    if C_Item.GetItemGUID and ItemLocation and ItemLocation.CreateFromBagAndSlot then
        junk.guid = C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(junk.bag, junk.slot))
        if not junk.guid then return end
    end
    return junk
end

local function SameItem(a, b)
    return b and a.slot == b.slot and a.itemID == b.itemID and a.link == b.link and a.count == b.count
        and a.quality == b.quality and a.value == b.value and a.why == b.why
        and a.bag == b.bag and a.guid == b.guid and a.source == b.source
end

-- Selection is for rendering only. A click cannot choose a replacement.
function Swap:Find()
    if not Setting("swapEnabled") or not lootOpen or self.busy then return end
    local junk = ReadJunk()
    if not junk then return end
    local best
    for slot = 1, GetNumLootItems() do
        local info = ReadLoot(slot)
        if info and info.value > junk.value and (not best or info.value > best.value) then best = info end
    end
    if best then return { loot = best, junk = junk, session = session } end
end

---------------------------------------------------------------------------
-- The prompt
---------------------------------------------------------------------------

local prompt, pressed
local function MouseDown() pressed = offer end

local W, H = 420, 196
local BUTTON_SIZE = 46
local COLUMN = 150  -- width of each side's name and value

local function Worth(value, why)
    if value == PRICELESS then return "|cffffd100" .. why .. "|r" end
    if value <= 0 then return "|cff9d9d9dworth nothing|r" end
    return Media.FormatMoney(value)
end

-- An item in a BazBars action-button frame: the slot behind it, the icon
-- masked to the button's shape, the frame over it, the quality border
-- and a stack count in the corner. Clicks go to the prompt.
local function ItemButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.slot = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    b.slot:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    if b.CreateMaskTexture and Media.HasAtlas("UI-HUD-ActionBar-IconFrame-Mask") then
        b.mask = b:CreateMaskTexture()
        b.mask:SetAtlas("UI-HUD-ActionBar-IconFrame-Mask")
        b.mask:SetPoint("CENTER")
        b.mask:SetSize(BUTTON_SIZE * 64 / 45, BUTTON_SIZE * 64 / 45)
        b.icon:AddMaskTexture(b.mask)
    else
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
    local function Over(key, layer, sub)
        local t = b:CreateTexture(nil, layer, nil, sub)
        t:SetPoint("TOPLEFT")
        t:SetSize(BUTTON_SIZE * 46 / 45, BUTTON_SIZE)
        return t
    end
    b.frame = Over("frame", "OVERLAY", 1)
    b.border = Over("border", "OVERLAY", 2)
    b.hover = Over("hover", "HIGHLIGHT")
    if Media.HasAtlas("UI-HUD-ActionBar-IconFrame") then
        b.slot:SetAtlas("UI-HUD-ActionBar-IconFrame-Background")
        b.frame:SetAtlas("UI-HUD-ActionBar-IconFrame")
        b.border:SetAtlas("UI-HUD-ActionBar-IconFrame-Border")
        b.hover:SetAtlas("UI-HUD-ActionBar-IconFrame-Mouseover")
    else
        b.slot:SetColorTexture(0, 0, 0, 0.6)
        b.frame:Hide()
        b.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        b.border:SetBlendMode("ADD")
        b.hover:SetColorTexture(1, 1, 1, 0.15)
    end
    b.count = b:CreateFontString(nil, "OVERLAY", nil, 3)
    Media.SetBlizzardFont(b.count, 13, "OUTLINE")
    b.count:SetPoint("BOTTOMRIGHT", -4, 4)

    function b:SetItem(link, icon, quality, count)
        self.link = link
        self.icon:SetTexture(icon or 134400)
        local r, g, bl = Media.QualityColor(quality or 1)
        self.border:SetShown((quality or 1) >= 2)
        self.border:SetVertexColor(r, g, bl, 0.9)
        self.count:SetText((count or 1) > 1 and count or "")
    end
    b:SetScript("OnMouseDown", MouseDown)
    b:SetScript("OnClick", function(_, button) parent:GetScript("OnClick")(parent, button) end)
    b:SetScript("OnEnter", function(self)
        if not self.link then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.link)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function Text(parent, size, r, g, b, flags)
    local text = parent:CreateFontString(nil, "OVERLAY")
    Media.SetBlizzardFont(text, size, flags)
    text:SetTextColor(r, g, b)
    return text
end

-- One side of the trade: a caption, the framed item, its name and worth.
local function Column(f, caption, r, g, b)
    local c = {}
    c.button = ItemButton(f)
    c.caption = Text(f, 11, r, g, b)
    c.caption:SetText(caption)
    c.caption:SetPoint("BOTTOM", c.button, "TOP", 0, 6)
    c.name = Text(f, 12, 1, 1, 1)
    c.name:SetWidth(COLUMN)
    c.name:SetJustifyH("CENTER")
    c.name:SetWordWrap(true)
    if c.name.SetMaxLines then c.name:SetMaxLines(2) end
    c.name:SetPoint("TOP", c.button, "BOTTOM", 0, -7)
    c.worth = Text(f, 11, 0.85, 0.78, 0.65)
    c.worth:SetPoint("TOP", c.name, "BOTTOM", 0, -3)
    return c
end

local function Build()
    local f = CreateFrame("Button", "BazLootSwapPrompt", UIParent)
    f:SetSize(W, H)
    f:SetPoint("TOP", UIParent, "TOP", 0, -140)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:Hide()

    f.stone = f:CreateTexture(nil, "BACKGROUND")
    f.stone:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
    f.stone:SetHorizTile(true)
    f.stone:SetVertTile(true)
    f.shade = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    f.shade:SetColorTexture(0, 0, 0, 0.35)
    f.trim = Media.CreateCopperTrim(f)
    f.trim:SetFrameLevel(f:GetFrameLevel() + 5)
    f.hover = f:CreateTexture(nil, "HIGHLIGHT")
    f.hover:SetColorTexture(1, 0.9, 0.6, 0.05)

    f.title = Text(f, 15, 1, 0.82, 0)
    f.title:SetText("Bags full")
    f.title:SetJustifyH("CENTER")
    f.rule = f:CreateTexture(nil, "ARTWORK")
    f.rule:SetHeight(1)
    f.rule:SetColorTexture(0.62, 0.48, 0.20, 0.55)

    f.drop = Column(f, "Delete", 1, 0.45, 0.35)
    f.take = Column(f, "Take", 0.45, 0.95, 0.45)
    f.mark = f.drop.button:CreateTexture(nil, "OVERLAY", nil, 4)
    f.mark:SetSize(22, 22)
    f.mark:SetPoint("TOPLEFT", -6, 6)
    if Media.HasAtlas("common-icon-redx") then f.mark:SetAtlas("common-icon-redx") else f.mark:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up") end

    f.arrow = f:CreateTexture(nil, "ARTWORK")
    if Media.HasAtlas("profession-button-arrow-right-c60") then
        f.arrow:SetAtlas("profession-button-arrow-right-c60")
        f.arrow:SetSize(24, 24)
    else
        f.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
        f.arrow:SetSize(20, 20)
    end

    f.hint = Text(f, 10, 0.62, 0.6, 0.55)
    f.hint:SetJustifyH("CENTER")

    f:SetScript("OnMouseDown", MouseDown)
    f:SetScript("OnClick", function(_, button)
        local start = pressed
        pressed = nil
        if start and start ~= offer then return end
        if button == "RightButton" then Swap:Skip() else Swap:Do() end
    end)

    local fade = f:CreateAnimationGroup()
    local alpha = fade:CreateAnimation("Alpha")
    alpha:SetFromAlpha(0)
    alpha:SetToAlpha(1)
    alpha:SetDuration(0.25)
    f.fade = fade
    return f
end

local function Layout(f)
    local band = f.trim:SetBand(Setting("trimSize"))
    local inner = band * 0.3
    for _, tex in ipairs({ f.stone, f.shade }) do
        tex:ClearAllPoints()
        tex:SetPoint("TOPLEFT", inner, -inner)
        tex:SetPoint("BOTTOMRIGHT", -inner, inner)
    end
    local lit = band * 0.45
    f.hover:ClearAllPoints()
    f.hover:SetPoint("TOPLEFT", lit, -lit)
    f.hover:SetPoint("BOTTOMRIGHT", -lit, lit)

    -- Everything is placed from the frame's center line, so it stays centered.
    local top = band * 0.5 + 12
    f.title:ClearAllPoints()
    f.title:SetPoint("TOP", f, "TOP", 0, -top)
    f.rule:ClearAllPoints()
    f.rule:SetPoint("TOP", f.title, "BOTTOM", 0, -6)
    f.rule:SetWidth(W - band * 2 - 40)

    local buttonTop = top + 16 + 6 + 1 + 26
    f.drop.button:ClearAllPoints()
    f.drop.button:SetPoint("TOP", f, "TOP", -COLUMN / 2 - 22, -buttonTop)
    f.take.button:ClearAllPoints()
    f.take.button:SetPoint("TOP", f, "TOP", COLUMN / 2 + 22, -buttonTop)
    f.arrow:ClearAllPoints()
    f.arrow:SetPoint("TOP", f, "TOP", 0, -(buttonTop + BUTTON_SIZE / 2 - f.arrow:GetHeight() / 2))

    f.hint:ClearAllPoints()
    f.hint:SetPoint("BOTTOM", f, "BOTTOM", 0, band * 0.5 + 10)
end

local function Fill(column, item, value, why)
    local icon = item.icon or select(5, C_Item.GetItemInfoInstant(item.link or ""))
    column.button:SetItem(item.link, icon, item.quality, item.count)
    local r, g, b = Media.QualityColor(item.quality or 1)
    local name = item.name or (item.link and item.link:match("%[(.-)%]")) or "?"
    column.name:SetText(name)
    column.name:SetTextColor(r, g, b)
    column.worth:SetText(Worth(value, why))
end

function Swap:Show(found)
    -- An unrelated bag update must not invalidate a pending confirmation.
    if offer and SameItem(offer.junk, found.junk) and SameItem(offer.loot, found.loot)
        and prompt:IsShown() then return end
    if offer then self:Hide() end
    prompt = prompt or Build()
    local fresh = not prompt:IsShown()
    offer = found
    Layout(prompt)
    Fill(prompt.take, found.loot, found.loot.value, found.loot.why)
    Fill(prompt.drop, found.junk, found.junk.value)
    local key = GetBindingKey and GetBindingKey("BAZLOOT_SWAP")
    prompt.hint:SetText(("Click%s to swap   ·   Right-click to keep the junk"):format(key and (" or press |cffffd100" .. key .. "|r") or ""))
    prompt:Show()
    if fresh then
        prompt.fade:Play()
        if Setting("swapSound") and SOUNDKIT then PlaySound(SOUNDKIT.IG_BACKPACK_OPEN or 862) end
    end
end

function Swap:Hide()
    offer = nil
    if confirming then
        confirming = nil
        if StaticPopup_Hide then StaticPopup_Hide("BAZLOOT_SWAP") end
    end
    if prompt then prompt:Hide() end
end

function Swap:Check()
    local found = self:Find()
    if found then
        self:Show(found)
    else
        self:Hide()
        -- Nothing left to trade: let the looting finish up.
        if not self.busy and lootOpen and host.LootWindow.SwapsDone then host.LootWindow:SwapsDone() end
    end
end

-- Keep the junk: this loot slot is not offered again until the next loot.
function Swap:Skip()
    if offer then skipped[offer.loot.slot] = true end
    self:Check()
end

---------------------------------------------------------------------------
-- The trade itself. Must run inside your click or key press.
---------------------------------------------------------------------------

-- Do not report a deletion or start looting until the original bag slot
-- is empty. Old timers must not clear a newer trade's busy flag.
local function TakeWhenRoom(trade)
    local tries, deleted = 0, false
    local function Done()
        if Swap.busy ~= trade then return end
        Swap.busy = nil
        Swap:Check()
    end
    local function Try()
        if Swap.busy ~= trade or trade.session ~= session then return end
        if not lootOpen or not Setting("swapEnabled") then return Done() end
        local junk, loot = trade.junk, trade.loot
        if not deleted and not GetCursorInfo() and not CursorHasItem()
            and not C_Container.GetContainerItemInfo(junk.bag, junk.slot) then
            deleted = true
            if Setting("swapReport") then
                host:Print(("Deleted %s to make room for %s."):format(junk.link, loot.link))
            end
        end
        if not SameItem(loot, ReadLoot(loot.slot)) then return Done() end
        if deleted then LootSlot(loot.slot) end
        tries = tries + 1
        if tries < 12 then
            C_Timer.After(0.15, Try)
        else
            if not deleted and SameItem(junk, ReadJunk()) then
                host:Print("Couldn't delete " .. junk.link .. ". Free a bag slot manually.")
            end
            Done()
        end
    end
    C_Timer.After(0.1, Try)
end

local function RefreshLater(trade)
    if offer ~= trade then return end
    Swap:Hide()
    C_Timer.After(0, function()
        if lootOpen and session == trade.session then Swap:Check() end
    end)
end

-- Keep the cursor work together in the click. The bag GUID identifies
-- the offered stack before pickup only. Deleting by GUID crashed Forever.
local function DiscardJunk(trade)
    local junk = trade.junk
    C_Container.PickupContainerItem(junk.bag, junk.slot)
    local kind, itemID = GetCursorInfo()
    if trade ~= offer or kind ~= "item" or itemID ~= junk.itemID then return end
    DeleteCursorItem()
    return GetCursorInfo() == nil
end

local function Accept(trade, confirmed)
    if not trade or trade ~= offer or trade.session ~= session or not lootOpen
        or not prompt:IsVisible() or Swap.busy or confirming then return end
    local junk, loot = trade.junk, trade.loot
    if not Setting("swapEnabled") or not SameItem(junk, ReadJunk())
        or not SameItem(loot, ReadLoot(loot.slot)) then return RefreshLater(trade) end
    if GetCursorInfo() or CursorHasItem() then return end
    if InCombatLockdown() then
        host:Print("Click again after combat to swap.")
        return
    end

    local ask = Setting("swapConfirm") * 100
    if not confirmed and ask > 0 and junk.value >= ask then
        if not StaticPopup_Show or not StaticPopupDialogs then return end
        StaticPopupDialogs.BAZLOOT_SWAP = StaticPopupDialogs.BAZLOOT_SWAP or {
            text = "Delete %s to take %s?",
            button1 = YES, button2 = NO,
            OnAccept = function(_, data)
                if not data or data ~= confirming then return end
                confirming = nil
                Accept(data.trade, true)
            end,
            OnCancel = function(_, data)
                if data == confirming then confirming = nil end
            end,
            timeout = 0, whileDead = true, hideOnEscape = true,
        }
        confirming = { trade = trade }
        if not StaticPopup_Show("BAZLOOT_SWAP", junk.link, loot.link, confirming) then confirming = nil end
        return
    end

    Swap.busy = trade
    -- Restore the initially empty cursor on a mismatch, refusal or Lua error.
    local ok, cleared = pcall(DiscardJunk, trade)
    if not ok or not cleared then
        ClearCursor()
        if Swap.busy ~= trade then return end
        Swap.busy = nil
        if ok and cleared == nil and trade == offer then return RefreshLater(trade) end
        host:Print("Couldn't delete " .. junk.link .. ". Free a bag slot manually.")
        return Swap:Check()
    end
    if Swap.busy ~= trade then return end
    Swap:Hide()
    TakeWhenRoom(trade)
end

function Swap:Do()
    Accept(offer, false)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

host:OnInitialize(function()
    local events = CreateFrame("Frame")
    for _, event in ipairs({ "LOOT_OPENED", "LOOT_CLOSED", "LOOT_SLOT_CLEARED", "BAG_UPDATE_DELAYED" }) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event, slot)
        if event == "LOOT_CLOSED" or event == "LOOT_OPENED" then
            session = session + 1
            lootOpen = event == "LOOT_OPENED"
            Swap.busy = nil
            wipe(skipped)
            Swap:Hide()
            if lootOpen then
                -- Give instant loot and the game a moment to take what fits.
                local mine = session
                C_Timer.After(0.6, function() if session == mine then Swap:Check() end end)
            end
        elseif lootOpen then
            if event == "LOOT_SLOT_CLEARED" then
                if offer and offer.loot.slot == slot then Swap:Hide() end
                if Swap.busy and Swap.busy.loot.slot == slot then Swap.busy = nil end
            end
            Swap:Check()
        end
    end)
end)

host:OnSettingChanged(function(key)
    if (key == "swapEnabled" or key == "*") and not Setting("swapEnabled") then
        Swap.busy = nil
        Swap:Check()
    end
end)
