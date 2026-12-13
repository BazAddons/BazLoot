-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: one toast
--
-- A toast is two frames. The outer frame belongs to the stack, which moves
-- it into its slot. The body inside holds every visible piece and carries
-- the toast's own motion - the entrance, the exit and the bump when more
-- of the same item arrives - so the two kinds of movement never fight.
--
-- Effects that loop on their own (the glow, the sheen, the sparkles) are
-- AnimationGroups. Entrance and exit are driven by hand from OnUpdate so
-- they can use any easing curve and be interrupted cleanly.
---------------------------------------------------------------------------
local _, private = ...
local host = BazLoot
local Media = host.Media
local Skin = private.BazSkin
local Ease = Media.Ease

local Toast = {}
host.Toast = Toast

local PAD = 6
-- Blizzard's loot alert: 276 x 96, the item 22 in from the left.
local ART_W, ART_H, ART_ICON, ART_INSET = 276, 96, 48, 24
local COPPER_PAD = 16

local SPARKLES = 7

---------------------------------------------------------------------------
-- Construction
---------------------------------------------------------------------------

local function Line(parent, layer, sublevel)
    local t = parent:CreateTexture(nil, layer, nil, sublevel)
    t:SetTexture(Media.WHITE)
    return t
end

local function CreateEdges(parent, layer, sublevel)
    local edges = {}
    for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local edge = Line(parent, layer, sublevel)
        if side == "TOP" or side == "BOTTOM" then
            edge:SetPoint(side .. "LEFT"); edge:SetPoint(side .. "RIGHT"); edge:SetHeight(1)
        else
            edge:SetPoint("TOP" .. side, 0, -1); edge:SetPoint("BOTTOM" .. side, 0, 1); edge:SetWidth(1)
        end
        edges[#edges + 1] = edge
    end
    function edges:SetColor(r, g, b, a)
        for i = 1, 4 do self[i]:SetVertexColor(r, g, b, a) end
    end
    function edges:SetShown(shown)
        for i = 1, 4 do self[i]:SetShown(shown) end
    end
    return edges
end

local function LoopAlpha(region, from, to, duration)
    local group = region:CreateAnimationGroup()
    group:SetLooping("BOUNCE")
    local alpha = group:CreateAnimation("Alpha")
    alpha:SetFromAlpha(from)
    alpha:SetToAlpha(to)
    alpha:SetDuration(duration)
    alpha:SetSmoothing("IN_OUT")
    return group
end

function Toast.Create(stack, index)
    local toast = CreateFrame("Frame", nil, stack.container)
    toast:SetFrameStrata("HIGH")
    toast:Hide()
    toast.stack = stack
    toast.index = index

    local body = CreateFrame("Button", "BazLootToast" .. index, toast)
    body:SetPoint("CENTER")
    body:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    toast.body = body

    -- Under everything: a soft shadow a few pixels out.
    body.shadow = Line(body, "BACKGROUND", -8)
    body.shadow:SetPoint("TOPLEFT", -3, 3)
    body.shadow:SetPoint("BOTTOMRIGHT", 3, -3)

    body.bg = Line(body, "BACKGROUND", -7)
    body.bg:SetAllPoints()
    body.overlay = Line(body, "BACKGROUND", -6)
    body.overlay:SetAllPoints()
    body.topLight = Line(body, "BACKGROUND", -5)
    body.topLight:SetPoint("TOPLEFT", 1, -1)
    body.topLight:SetPoint("TOPRIGHT", -1, -1)
    body.topLight:SetHeight(1)
    body.edges = CreateEdges(body, "BORDER", 6)

    -- The Forever style's frame: Blizzard's own loot alert art.
    body.art = body:CreateTexture(nil, "BACKGROUND", nil, -4)
    body.art:SetAllPoints()
    body.art:Hide()
    -- Inside the copper trim: the stone Blizzard's windows are lined with.
    body.stone = body:CreateTexture(nil, "BACKGROUND", nil, -5)
    body.stone:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
    body.stone:SetHorizTile(true)
    body.stone:SetVertTile(true)
    body.stone:Hide()

    body.accent = Line(body, "BORDER", 7)
    body.accent:SetPoint("TOPLEFT", 1, -1)
    body.accent:SetPoint("BOTTOMLEFT", 1, 1)
    body.accent:SetWidth(3)

    -- Icon, with a glow behind it and a frame around it.
    body.glow = body:CreateTexture(nil, "BORDER", nil, 1)
    body.glow:SetBlendMode("ADD")
    body.glowPulse = LoopAlpha(body.glow, 0.35, 1, 0.9)

    body.icon = body:CreateTexture(nil, "ARTWORK", nil, 1)

    -- The Forever style's icon is an action button, built from the same
    -- Blizzard art BazBars uses: slot, rounded mask, frame, border, hover.
    local button = {}
    button.slot = body:CreateTexture(nil, "ARTWORK", nil, 0)
    if body.CreateMaskTexture then
        button.mask = body:CreateMaskTexture()
        button.mask:SetPoint("CENTER", body.icon)
    end
    button.frame = body:CreateTexture(nil, "ARTWORK", nil, 5)
    button.border = body:CreateTexture(nil, "ARTWORK", nil, 6)
    button.hover = body:CreateTexture(nil, "HIGHLIGHT", nil, 6)
    for _, key in ipairs({ "slot", "frame", "border", "hover" }) do button[key]:Hide() end
    body.button = button
    body.iconBorder = body:CreateTexture(nil, "ARTWORK", nil, 3)
    body.iconLines = CreateEdges(CreateFrame("Frame", nil, body), "ARTWORK", 4)
    body.iconLineFrame = body.iconLines[1]:GetParent()

    local iconPop = body.icon:CreateAnimationGroup()
    local scale = iconPop:CreateAnimation("Scale")
    if scale.SetScaleFrom then scale:SetScaleFrom(1.45, 1.45); scale:SetScaleTo(1, 1) else scale:SetScale(0.69, 0.69) end
    scale:SetDuration(0.35)
    scale:SetSmoothing("OUT")
    body.iconPop = iconPop

    -- Text.
    body.name = body:CreateFontString(nil, "OVERLAY")
    body.name:SetJustifyH("LEFT")
    body.name:SetWordWrap(false)
    body.detail = body:CreateFontString(nil, "OVERLAY")
    body.detail:SetJustifyH("LEFT")
    body.detail:SetWordWrap(false)
    body.label = body:CreateFontString(nil, "OVERLAY")
    body.label:SetJustifyH("LEFT")
    body.label:SetWordWrap(false)
    body.label:Hide()
    body.tag = body:CreateFontString(nil, "OVERLAY")
    body.tag:SetJustifyH("RIGHT")
    body.tag:SetWordWrap(false)
    body.count = body:CreateFontString(nil, "OVERLAY", nil, 2)
    body.count:SetJustifyH("RIGHT")
    local countPop = body.count:CreateAnimationGroup()
    local grow = countPop:CreateAnimation("Scale")
    if grow.SetScaleFrom then grow:SetScaleFrom(1.8, 1.8); grow:SetScaleTo(1, 1) else grow:SetScale(0.55, 0.55) end
    grow:SetDuration(0.4)
    grow:SetSmoothing("OUT")
    grow:SetOrigin("RIGHT", 0, 0)
    body.countPop = countPop

    -- Countdown along the bottom edge.
    body.timer = Line(body, "OVERLAY", 5)
    body.timer:SetPoint("BOTTOMLEFT", 1, 1)
    body.timer:SetHeight(2)

    -- A brief white wash when the toast lands.
    body.flash = Line(body, "OVERLAY", 6)
    body.flash:SetAllPoints()
    body.flash:SetBlendMode("ADD")
    body.flash:SetAlpha(0)

    body.highlight = Line(body, "HIGHLIGHT", 7)
    body.highlight:SetAllPoints()
    body.highlight:SetBlendMode("ADD")
    body.highlight:SetVertexColor(1, 1, 1, 0.06)

    -- The sheen sweeps across inside a clipping frame so it never spills.
    local clip = CreateFrame("Frame", nil, body)
    clip:SetAllPoints()
    clip:SetClipsChildren(true)
    body.clip = clip
    body.sheen = clip:CreateTexture(nil, "OVERLAY")
    body.sheen:SetBlendMode("ADD")
    local sweep = body.sheen:CreateAnimationGroup()
    sweep.move = sweep:CreateAnimation("Translation")
    sweep.move:SetOrder(1)
    sweep.move:SetSmoothing("IN_OUT")
    sweep.rest = sweep:CreateAnimation("Translation")
    sweep.rest:SetOrder(2)
    sweep.rest:SetOffset(0, 0)
    body.sweep = sweep

    -- Sparkles orbit the card for the rarest finds.
    body.sparkleFrame = CreateFrame("Frame", nil, body)
    body.sparkleFrame:SetAllPoints()
    body.sparkleFrame:SetFrameLevel(body:GetFrameLevel() + 5)
    body.sparkles = {}
    for i = 1, SPARKLES do
        local star = body.sparkleFrame:CreateTexture(nil, "OVERLAY")
        star:SetTexture(Media.STAR)
        star:SetBlendMode("ADD")
        star:SetAlpha(0)
        local group = star:CreateAnimationGroup()
        group:SetLooping("REPEAT")
        local fadeIn = group:CreateAnimation("Alpha")
        fadeIn:SetFromAlpha(0); fadeIn:SetToAlpha(1); fadeIn:SetDuration(0.35); fadeIn:SetOrder(1)
        local spin = group:CreateAnimation("Rotation")
        spin:SetDegrees(-90); spin:SetDuration(0.9); spin:SetOrder(1)
        local fadeOut = group:CreateAnimation("Alpha")
        fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0); fadeOut:SetDuration(0.55); fadeOut:SetOrder(2)
        local wait = group:CreateAnimation("Alpha")
        wait:SetFromAlpha(0); wait:SetToAlpha(0); wait:SetOrder(3)
        group.wait = wait
        star.group = group
        body.sparkles[i] = star
    end

    body:SetScript("OnEnter", function() toast:OnEnter() end)
    body:SetScript("OnLeave", function() toast:OnLeave() end)
    body:SetScript("OnClick", function(_, button) toast:OnClick(button) end)
    toast:SetScript("OnUpdate", function(_, elapsed) toast:OnUpdate(elapsed) end)

    for key, fn in pairs(Toast) do
        if type(fn) == "function" and key ~= "Create" then toast[key] = fn end
    end
    return toast
end

---------------------------------------------------------------------------
-- Appearance
---------------------------------------------------------------------------

local function Setting(key) return host:Get(key) end

-- How much of the entry's quality the effects respond to.
local function AtLeast(quality, key)
    local threshold = Setting(key)
    return threshold and threshold < 99 and (quality or 1) >= threshold
end

function Toast:ApplyStyle()
    local body, entry = self.body, self.entry
    local quality = entry.quality or 1
    local qr, qg, qb = Media.QualityColor(quality)
    if entry.kind == "money" then qr, qg, qb = 1, 0.82, 0.25 end
    self.qr, self.qg, self.qb = qr, qg, qb

    local style = Setting("style")
    -- BazSkin is Forever wearing the suite's thin copper border (BazLib).
    local forever = style == "forever" or style == "bazSkin"
    local frameKey = style == "bazSkin" and "thin" or Setting("foreverFrame")
    local width, iconSize = Setting("width"), Setting("iconSize")
    local height = iconSize + PAD * 2
    -- Forever keeps the proportions of Blizzard's art so its ornate edge
    -- never stretches; everything inside scales with the width.
    -- Copper trim is a nine-slice, so it fits any size; the loot alert
    -- art keeps its own proportions.
    local copper = forever and frameKey == "copper"
    local copperPad = COPPER_PAD
    local artScale = width / ART_W
    local thin = forever and frameKey == "thin"
    if thin then
        artScale = math.max(0.8, iconSize / 40)
        copperPad = math.floor(Skin.BorderThickness(Setting("trimSize")) + 6 + 0.5)
        height = iconSize + copperPad * 2
    elseif copper then
        artScale = math.max(0.8, iconSize / 40)
        copperPad = math.floor(Media.CopperBand(Setting("trimSize")) / 2 + 6 + 0.5)
        height = iconSize + copperPad * 2
    elseif forever then
        height = math.floor(ART_H * artScale + 0.5)
        iconSize = math.floor(ART_ICON * artScale + 0.5)
    end
    self:SetSize(width, height)
    body:SetSize(width, height)
    self.height = height

    local opacity = Setting("bgOpacity")
    local tr, tg, tb = Media.TintColor(Setting("bgTint"), quality)
    local edgeMode = Setting("edgeColor")

    body.overlay:Hide()
    body.topLight:Hide()
    body.bg:Show()
    body.art:SetShown(forever and not copper and not thin)
    body.stone:SetShown(copper)
    local band = self:ApplyTrim(copper)
    self:ApplyThin(thin, opacity)
    body.bg:ClearAllPoints()
    if thin then
        body.bg:Hide()
        local lit = Skin.BorderThickness(Setting("trimSize"))
        body.highlight:ClearAllPoints()
        body.highlight:SetPoint("TOPLEFT", lit, -lit)
        body.highlight:SetPoint("BOTTOMRIGHT", -lit, lit)
    elseif copper then
        -- A dark panel inside the copper, starting under the copper line.
        local inner = band * 0.3
        body.stone:ClearAllPoints()
        body.stone:SetPoint("TOPLEFT", inner, -inner)
        body.stone:SetPoint("BOTTOMRIGHT", -inner, inner)
        body.stone:SetAlpha(opacity)
        body.bg:Hide()
        -- Keep the hover wash inside the copper line; the art's outer
        -- margin is transparent, so a full-size wash ends in a hard edge.
        local lit = band * 0.45
        body.highlight:ClearAllPoints()
        body.highlight:SetPoint("TOPLEFT", lit, -lit)
        body.highlight:SetPoint("BOTTOMRIGHT", -lit, lit)
    else
        body.bg:SetAllPoints()
        body.highlight:ClearAllPoints()
        body.highlight:SetAllPoints()
    end
    if copper or thin then
        -- drawn above
    elseif forever then
        body.bg:Hide()
        Media.SetForeverArt(body.art, frameKey)
        body.art:SetAlpha(opacity)
    elseif style == "glass" then
        Media.SetGradient(body.bg, "VERTICAL", tr, tg, tb, opacity, tr + 0.06, tg + 0.06, tb + 0.06, opacity * 0.55)
        body.topLight:Show()
        body.topLight:SetVertexColor(1, 1, 1, 0.10)
    elseif style == "ribbon" then
        Media.SetGradient(body.bg, "HORIZONTAL", qr * 0.45, qg * 0.45, qb * 0.45, opacity, tr, tg, tb, 0)
        body.overlay:Show()
        Media.SetGradient(body.overlay, "HORIZONTAL", tr, tg, tb, opacity * 0.55, tr, tg, tb, 0)
    elseif style == "minimal" then
        body.bg:Hide()
    else -- baz
        Media.SetGradient(body.bg, "VERTICAL", tr, tg, tb, opacity, tr, tg, tb, opacity)
    end
    local framed = style == "baz" or style == "glass"
    if framed and edgeMode ~= "none" then
        body.edges:SetShown(true)
        if edgeMode == "quality" then
            body.edges:SetColor(qr, qg, qb, 0.85)
        elseif style == "glass" then
            body.edges:SetColor(1, 1, 1, 0.12)
        else
            body.edges:SetColor(0.62, 0.48, 0.20, 0.9)
        end
    else
        body.edges:SetShown(false)
    end
    body.shadow:SetShown(Setting("shadow") and style ~= "minimal" and not forever)
    body.shadow:SetVertexColor(0, 0, 0, 0.35 * math.min(1, opacity + 0.3))

    local plain = style == "minimal" or forever
    body.accent:SetShown(Setting("accentBar") and not plain)
    body.accent:SetVertexColor(qr, qg, qb, 1)

    -- Icon on the chosen side.
    local right = Setting("iconSide") == "right"
    local inset = PAD + ((Setting("accentBar") and not plain and not right) and 3 or 0)
    if copper or thin then inset = copperPad elseif forever then inset = math.floor(ART_INSET * artScale + 0.5) end
    body.icon:ClearAllPoints()
    body.icon:SetSize(iconSize, iconSize)
    if right then body.icon:SetPoint("RIGHT", forever and -inset or -PAD, 0) else body.icon:SetPoint("LEFT", inset, 0) end
    body.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

    local borderStyle = Setting("iconBorder")
    local atlas = (forever and borderStyle ~= "none" and Media.IconBorderAtlas(entry.kind == "money" and 5 or quality))
        or (borderStyle == "blizzard" and entry.kind == "item" and Media.IconBorderAtlas(quality))
    body.iconBorder:ClearAllPoints()
    if atlas then
        body.iconBorder:SetAtlas(atlas)
        body.iconBorder:SetPoint("TOPLEFT", body.icon, "TOPLEFT", -iconSize * 0.12, iconSize * 0.12)
        body.iconBorder:SetPoint("BOTTOMRIGHT", body.icon, "BOTTOMRIGHT", iconSize * 0.12, -iconSize * 0.12)
        body.iconBorder:Show()
    else
        body.iconBorder:Hide()
    end
    body.iconLineFrame:ClearAllPoints()
    body.iconLineFrame:SetPoint("TOPLEFT", body.icon, -1, 1)
    body.iconLineFrame:SetPoint("BOTTOMRIGHT", body.icon, 1, -1)
    body.iconLines:SetShown(borderStyle ~= "none" and not atlas)
    self:ApplyButton(forever, iconSize, qr, qg, qb, quality)
    body.iconLines:SetColor(qr, qg, qb, 1)

    -- Glow behind the icon.
    body.glow:ClearAllPoints()
    if Media.HasAtlas(Media.GLOW_ATLAS) then
        body.glow:SetAtlas(Media.GLOW_ATLAS)
        body.glow:SetPoint("TOPLEFT", body.icon, -iconSize * 0.35, iconSize * 0.35)
        body.glow:SetPoint("BOTTOMRIGHT", body.icon, iconSize * 0.35, -iconSize * 0.35)
    else
        body.glow:SetTexture(Media.GLOW_FALLBACK)
        body.glow:SetPoint("TOPLEFT", body.icon, -iconSize * 0.45, iconSize * 0.45)
        body.glow:SetPoint("BOTTOMRIGHT", body.icon, iconSize * 0.45, -iconSize * 0.45)
    end
    body.glow:SetVertexColor(qr, qg, qb, 1)

    -- Text block beside the icon.
    local nameSize, detailSize = Setting("nameSize"), Setting("detailSize")
    Media.SetFont(body.name, nameSize, entry.name)
    Media.SetFont(body.detail, detailSize, entry.detail)
    Media.SetFont(body.tag, math.max(8, detailSize - 1), entry.tag)
    local labelSize = 0
    if forever then
        -- Blizzard's own type at Blizzard's sizes, scaled with the frame.
        nameSize = math.floor(14 * artScale + 0.5)
        detailSize = math.floor(10 * artScale + 0.5)
        labelSize = math.floor(12 * artScale + 0.5)
        Media.SetBlizzardFont(body.name, nameSize)
        Media.SetBlizzardFont(body.detail, detailSize)
        Media.SetBlizzardFont(body.tag, detailSize)
        Media.SetBlizzardFont(body.label, labelSize)
    end
    body.label:SetShown(forever)
    local countOnIcon = Setting("countStyle") == "icon"
    Media.SetFont(body.count, countOnIcon and math.max(10, math.floor(iconSize * 0.36)) or nameSize + 3, "0")

    local gap = forever and math.floor(10 * artScale + 0.5) or 10
    local edge = forever and inset or PAD + 4
    local textLeft = right and edge or inset + iconSize + gap
    local textRight = right and (edge + iconSize + gap) or edge
    local countWidth = (not countOnIcon and self:CountText() ~= "") and (body.count:GetStringWidth() + 8) or 0

    body.name:ClearAllPoints()
    body.detail:ClearAllPoints()
    body.tag:ClearAllPoints()
    local hasDetail = entry.detail and entry.detail ~= "" and Setting("showDetail")
    local hasTag = entry.tag and entry.tag ~= "" and Setting("showTag")
    local nameHeight, detailHeight = nameSize + 1, detailSize + 1
    local labelHeight = forever and (labelSize + 3) or 0
    local block = labelHeight + nameHeight + (hasDetail and detailHeight + 3 or 0)
    local top = math.floor((height - block) / 2 + 0.5)
    body.label:ClearAllPoints()
    body.label:SetPoint("TOPLEFT", textLeft, -top)
    body.label:SetPoint("RIGHT", body, "RIGHT", -textRight, 0)
    body.name:SetPoint("TOPLEFT", textLeft, -(top + labelHeight))
    body.name:SetPoint("RIGHT", body, "RIGHT", -(textRight + countWidth), 0)
    if hasDetail then
        body.detail:SetPoint("TOPLEFT", body.name, "BOTTOMLEFT", 0, -3)
        body.detail:SetPoint("RIGHT", body, "RIGHT", -(textRight + countWidth), 0)
    end
    body.detail:SetShown(hasDetail)
    body.tag:SetShown(hasTag)
    if hasTag then
        body.tag:SetPoint("TOPRIGHT", body, "TOPRIGHT", -textRight, forever and -top or -3)
    end

    body.count:ClearAllPoints()
    if countOnIcon then
        body.count:SetPoint("BOTTOMRIGHT", body.icon, "BOTTOMRIGHT", -1, 2)
    else
        body.count:SetPoint("RIGHT", body, "RIGHT", -textRight, hasTag and -5 or 0)
    end

    -- Timer bar.
    body.timer:SetShown(Setting("showTimer") and not plain)
    body.timer:SetVertexColor(qr, qg, qb, 0.8)

    -- Sheen and sparkles.
    local sheenW = math.max(60, height * 1.6)
    body.sheen:ClearAllPoints()
    if Media.HasAtlas(Media.SHEEN_ATLAS) then
        body.sheen:SetAtlas(Media.SHEEN_ATLAS)
        body.sheen:SetVertexColor(1, 1, 1, 0.9)
    else
        Media.SetGradient(body.sheen, "HORIZONTAL", 1, 1, 1, 0, 1, 1, 1, 0.35)
    end
    body.sheen:SetSize(sheenW, height)
    body.sheen:SetPoint("RIGHT", body.clip, "LEFT", 0, 0)
    body.sweep.move:SetOffset(width + sheenW, 0)

    -- The landing flash: Blizzard's own glow around the frame for Forever.
    body.flash:ClearAllPoints()
    if forever and Media.HasAtlas("loottoast-glow") then
        body.flash:SetAtlas("loottoast-glow")
        body.flash:SetPoint("TOPLEFT", -5 * artScale, 6 * artScale)
        body.flash:SetPoint("BOTTOMRIGHT", 5 * artScale, -6 * artScale)
        body.flash:SetVertexColor(1, 1, 1, 1)
    else
        body.flash:SetTexture(Media.WHITE)
        body.flash:SetTexCoord(0, 1, 0, 1)
        body.flash:SetAllPoints()
        body.flash:SetVertexColor(qr, qg, qb, 1)
    end
    body.flash:SetAlpha(0)

    self:SetText()
    self:UpdateMouse()
end

-- The BazSkin style: BazLib's border (the one BazBars draws around its bars).
function Toast:ApplyThin(on, opacity)
    local body = self.body
    if on and not body.thin then
        body.thin = Skin.CreateBorder(body)
    end
    if not body.thin then return end
    body.thin:SetShown(on and true or false)
    if on then body.thin:SetLook(Setting("trimSize"), opacity) end
end

function Toast:ApplyTrim(on)
    local body = self.body
    if on and not body.trim then
        body.trim = Media.CreateCopperTrim(body)
        body.trim:SetFrameLevel(body:GetFrameLevel() + 1)
    end
    if not body.trim then return 0 end
    body.trim:SetShown(on and true or false)
    if not on then return 0 end
    return body.trim:SetBand(Setting("trimSize"))
end

-- Action button art around the icon for the Forever style.
local BUTTON = {
    slot = "UI-HUD-ActionBar-IconFrame-Background",
    mask = "UI-HUD-ActionBar-IconFrame-Mask",
    frame = "UI-HUD-ActionBar-IconFrame",
    border = "UI-HUD-ActionBar-IconFrame-Border",
    hover = "UI-HUD-ActionBar-IconFrame-Mouseover",
}

function Toast:ApplyButton(on, iconSize, qr, qg, qb, quality)
    local body, button = self.body, self.body.button
    on = on and Media.HasAtlas(BUTTON.frame)
    if button.mask then
        if on and not button.masked and Media.HasAtlas(BUTTON.mask) then
            button.mask:SetAtlas(BUTTON.mask)
            body.icon:AddMaskTexture(button.mask)
            button.masked = true
        elseif not on and button.masked then
            body.icon:RemoveMaskTexture(button.mask)
            button.masked = false
        end
    end
    for _, key in ipairs({ "slot", "frame", "border", "hover" }) do
        local tex = button[key]
        local show = on and Media.HasAtlas(BUTTON[key])
        if key == "border" then show = show and (self.entry.kind == "money" or (quality or 1) >= 2) and Setting("iconBorder") ~= "none" end
        tex:SetShown(show and true or false)
        if show then
            tex:SetAtlas(BUTTON[key])
            tex:ClearAllPoints()
            if key == "slot" then
                tex:SetAllPoints(body.icon)
            else
                -- Blizzard draws these 46 x 45 over a 45 button, from the top left.
                tex:SetPoint("TOPLEFT", body.icon, "TOPLEFT")
                tex:SetSize(iconSize * 46 / 45, iconSize)
            end
        end
    end
    if on then
        -- Blizzard draws the 64 pixel mask, mostly margin, over a 45 button.
        if button.mask then button.mask:SetSize(iconSize * 64 / 45, iconSize * 64 / 45) end
        body.icon:SetTexCoord(0, 1, 0, 1)
        body.iconBorder:Hide()
        body.iconLines:SetShown(false)
        button.border:SetVertexColor(qr, qg, qb, 0.9)
    end
end

-- The gold line above the name in the Forever style, worded like the game.
function Toast:LabelText()
    local entry = self.entry
    if entry.owner then return entry.owner end
    if entry.kind == "money" then return MONEY or "Money" end
    if entry.kind == "currency" then return CURRENCY or "Currency" end
    if entry.won then return YOU_WON_LABEL or "You Won!" end
    if entry.source == "created" then return entry.tag or "Created" end
    return YOU_RECEIVED_LABEL or "You received"
end

function Toast:CountText()
    local entry = self.entry
    if entry.kind == "money" then return "" end
    local q = entry.quantity or 1
    if q <= 1 and entry.kind ~= "currency" then return "" end
    if Setting("countStyle") == "icon" then return Media.Thousands(q) end
    return "×" .. Media.Thousands(q)
end

function Toast:SetText()
    local body, entry = self.body, self.entry
    local name = entry.name or ""
    if entry.kind == "money" then
        name = Media.FormatMoney(entry.money or 0)
        if (entry.money or 0) < 0 then name = "|cffff6060−|r " .. name end
    else
        local r, g, b = self.qr, self.qg, self.qb
        if entry.kind == "currency" and not Setting("colorCurrency") then r, g, b = 1, 0.95, 0.85 end
        name = ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, name)
    end
    if entry.owner and Setting("showOwner") then
        local cr, cg, cb = Media.ClassColor(entry.ownerClass)
        local who = ("|cff%02x%02x%02x%s|r"):format(cr * 255, cg * 255, cb * 255, entry.owner)
        if Setting("ownerPosition") == "name" then name = who .. "  " .. name end
    end
    body.name:SetText(name)
    body.label:SetText(self:LabelText())
    body.label:SetTextColor(1, 0.82, 0)

    local detail = entry.detail or ""
    if entry.owner and Setting("showOwner") and Setting("ownerPosition") ~= "name" then
        local cr, cg, cb = Media.ClassColor(entry.ownerClass)
        local who = ("|cff%02x%02x%02x%s|r"):format(cr * 255, cg * 255, cb * 255, entry.owner)
        detail = detail ~= "" and (who .. "  ·  " .. detail) or who
    end
    body.detail:SetText(detail)
    body.detail:SetTextColor(0.82, 0.76, 0.62)
    body.tag:SetText(entry.tag and entry.tag:upper() or "")
    body.tag:SetTextColor(0.62, 0.55, 0.42)
    body.count:SetText(self:CountText())
    body.count:SetTextColor(1, 0.96, 0.88)
    body.icon:SetTexture(entry.icon or 134400)
    if entry.desaturate then body.icon:SetDesaturated(true) else body.icon:SetDesaturated(false) end
end

function Toast:UpdateMouse()
    self.body:EnableMouse(not Setting("clickThrough"))
end

---------------------------------------------------------------------------
-- Effects
---------------------------------------------------------------------------

function Toast:StartEffects()
    local body, quality = self.body, self.entry.quality or 1
    local loud = self.entry.kind ~= "money" or Setting("moneyEffects")

    body.glowPulse:Stop()
    -- The Forever style's action-button border already carries the quality
    -- color, so rare and better look like uncommon in their own color.
    local buttonBorder = body.button.border:IsShown()
    body.glow:SetShown(loud and AtLeast(quality, "glowQuality") and not buttonBorder)
    if body.glow:IsShown() then body.glowPulse:Play() end

    body.sweep:Stop()
    if loud and AtLeast(quality, "sheenQuality") then
        local speed = Setting("animSpeed")
        body.sweep.move:SetDuration(0.9 / speed)
        body.sweep.move:SetStartDelay(0.25 / speed)
        local repeatSheen = Setting("sheenRepeat")
        body.sweep:SetLooping(repeatSheen and "REPEAT" or "NONE")
        body.sweep.rest:SetDuration(repeatSheen and 2.4 or 0.01)
        body.sweep:Play()
    end

    local sparkle = loud and AtLeast(quality, "sparkleQuality")
    local width, height = self:GetWidth(), self.height
    for i, star in ipairs(body.sparkles) do
        star.group:Stop()
        star:SetAlpha(0)
        if sparkle then
            local size = math.random(10, 18)
            star:SetSize(size, size)
            star:ClearAllPoints()
            star:SetPoint("CENTER", body, "BOTTOMLEFT", math.random(8, math.floor(width - 8)), math.random(2, math.floor(height - 2)))
            star:SetVertexColor(math.min(1, self.qr + 0.4), math.min(1, self.qg + 0.4), math.min(1, self.qb + 0.4))
            star.group.wait:SetDuration(0.4 + math.random() * 1.6)
            star.group:Play()
            -- Stagger the first cycle so they do not all twinkle together.
            star.group:Pause()
            C_Timer.After((i - 1) * 0.18, function() if star.group:IsPaused() then star.group:Play() end end)
        end
    end

    if Setting("iconPop") then body.iconPop:Stop(); body.iconPop:Play() end
    self.flashT = (Setting("entranceFlash") and loud and AtLeast(quality, "flashQuality")) and 0 or nil
end

function Toast:StopEffects()
    local body = self.body
    body.glowPulse:Stop()
    body.sweep:Stop()
    body.iconPop:Stop()
    body.countPop:Stop()
    for _, star in ipairs(body.sparkles) do star.group:Stop(); star:SetAlpha(0) end
end

---------------------------------------------------------------------------
-- Life cycle
---------------------------------------------------------------------------

local function Duration(entry)
    local seconds = Setting("duration")
    local quality = entry.quality or 1
    if entry.kind == "item" and Setting("lingerRare") then
        if quality >= 5 then seconds = seconds + 5
        elseif quality >= 4 then seconds = seconds + 3
        elseif quality >= 3 then seconds = seconds + 1 end
    end
    return seconds
end

function Toast:Begin(entry)
    self.entry = entry
    self.state = "enter"
    self.t = 0
    self.hovered = false
    self.bumpT = nil
    self.total = Duration(entry)
    self.remaining = self.total
    self:ApplyStyle()
    self:SetAlpha(1)
    self.body:SetAlpha(0)
    self:Show()
    self:StartEffects()
    self:Animate(0)
end

-- More of the same thing arrived while this toast was up.
function Toast:Merge(entry)
    local mine = self.entry
    if mine.kind == "money" then
        mine.money = (mine.money or 0) + (entry.money or 0)
    else
        mine.quantity = (mine.quantity or 1) + (entry.quantity or 1)
        if entry.total then mine.total = entry.total end
        if entry.detail then mine.detail = entry.detail end
    end
    if self.state == "exit" then self.state = "show"; self.t = 0 end
    self.remaining = math.max(self.remaining, self.total)
    self:ApplyStyle()
    if Setting("mergeBump") then
        self.bumpT = 0
        self.body.countPop:Stop()
        self.body.countPop:Play()
    end
end

function Toast:Dismiss(instant)
    if self.state == "exit" or self.state == "done" then return end
    if instant or Setting("exitStyle") == "none" then return self:Finish() end
    self.state = "exit"
    self.t = 0
end

function Toast:Finish()
    self.state = "done"
    self:StopEffects()
    self:Hide()
    if GameTooltip:IsOwned(self.body) then GameTooltip:Hide() end
    self.stack:Release(self)
end

-- Where the entrance comes from, worked out from which half of the screen
-- the stack sits in, so toasts always arrive from the nearer edge.
function Toast:SlideSign()
    local style = Setting("enterStyle")
    if style == "slideLeft" then return -1 elseif style == "slideRight" then return 1 end
    local x = self.stack.anchor:GetCenter()
    local mid = UIParent:GetWidth() / 2
    return (x or mid) < mid and -1 or 1
end

local MOTION = { smooth = Ease.outQuint, springy = Ease.outBack, elastic = Ease.outElastic, bounce = Ease.outBounce }

function Toast:Animate(elapsed)
    local body = self.body
    local speed = Setting("animSpeed")
    local x, y, alpha, scale = 0, 0, 1, 1

    if self.state == "enter" then
        local duration = (Setting("enterStyle") == "drop" and 0.7 or 0.5) / speed
        self.t = self.t + elapsed
        local p = math.min(1, self.t / duration)
        local ease = MOTION[Setting("motion")] or Ease.outQuint
        local style = Setting("enterStyle")
        alpha = math.min(1, p * 2.5)
        if style == "slide" or style == "slideLeft" or style == "slideRight" then
            x = self:SlideSign() * self:GetWidth() * 0.6 * (1 - ease(p))
        elseif style == "rise" then
            y = -28 * (1 - ease(p))
        elseif style == "drop" then
            y = 46 * (1 - Ease.outBounce(p))
            alpha = math.min(1, p * 4)
        elseif style == "pop" then
            scale = 0.55 + 0.45 * (Setting("motion") == "smooth" and Ease.outQuint(p) or Ease.outBack(p))
            alpha = math.min(1, p * 3)
        elseif style == "zoom" then
            scale = 1.35 - 0.35 * Ease.outCubic(p)
        elseif style == "none" then
            alpha, p = 1, 1
        end
        if p >= 1 then self.state = "show"; self.t = 0 end
    elseif self.state == "exit" then
        local duration = 0.4 / speed
        self.t = self.t + elapsed
        local p = math.min(1, self.t / duration)
        local style = Setting("exitStyle")
        alpha = 1 - Ease.inQuad(p)
        if style == "slide" then
            x = self:SlideSign() * self:GetWidth() * 0.5 * Ease.inCubic(p)
        elseif style == "shrink" then
            scale = 1 - 0.35 * Ease.inCubic(p)
        elseif style == "rise" then
            y = 24 * Ease.outQuad(p)
        end
        if p >= 1 then return self:Finish() end
    end

    -- The bump when a merge lands: a quick swell and settle.
    if self.bumpT then
        self.bumpT = self.bumpT + elapsed
        local p = self.bumpT / (0.35 / speed)
        if p >= 1 then self.bumpT = nil else scale = scale * (1 + 0.06 * math.sin(p * math.pi)) end
    end

    -- The landing flash.
    if self.flashT then
        self.flashT = self.flashT + elapsed
        local p = self.flashT / (0.6 / speed)
        if p >= 1 then self.flashT = nil; body.flash:SetAlpha(0) else body.flash:SetAlpha(0.45 * (1 - Ease.outQuad(p))) end
    end

    body:SetScale(scale)
    body:ClearAllPoints()
    body:SetPoint("CENTER", self, "CENTER", x / scale, y / scale)
    body:SetAlpha(alpha)
end

function Toast:OnUpdate(elapsed)
    if self.state == "done" then return end
    local paused = self.hovered and Setting("pauseOnHover")
    local held = self.stack.holding or (self.entry.isPreview and self.stack.pinned)
    if self.state ~= "exit" and not paused and not held then
        self.remaining = self.remaining - elapsed
        if self.remaining <= 0 then self:Dismiss() end
    end
    if self.body.timer:IsShown() then
        local fraction = math.max(0, math.min(1, self.remaining / self.total))
        self.body.timer:SetWidth(math.max(0.01, (self:GetWidth() - 2) * fraction))
    end
    self:Animate(elapsed)
end

---------------------------------------------------------------------------
-- Interaction
---------------------------------------------------------------------------

function Toast:OnEnter()
    self.hovered = true
    local entry = self.entry
    if not entry or not Setting("showTooltip") then return end
    GameTooltip:SetOwner(self.body, Setting("iconSide") == "right" and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    if entry.link and (entry.kind == "item" or entry.kind == "currency") then
        GameTooltip:SetHyperlink(entry.link)
    elseif entry.kind == "money" then
        GameTooltip:SetText(entry.tag or "Money")
        GameTooltip:AddLine(Media.FormatMoney(entry.money or 0), 1, 1, 1)
    else
        local r, g, b = Media.QualityColor(entry.quality)
        GameTooltip:SetText(entry.name or "", r, g, b)
        if entry.detail then GameTooltip:AddLine(entry.detail, 1, 1, 1, true) end
    end
    if entry.owner then GameTooltip:AddLine("Looted by " .. entry.owner, 0.7, 0.7, 0.7) end
    GameTooltip:AddLine("Right-click to dismiss", 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

function Toast:OnLeave()
    self.hovered = false
    if GameTooltip:IsOwned(self.body) then GameTooltip:Hide() end
end

local function InsertLink(link)
    if ChatEdit_InsertLink then return ChatEdit_InsertLink(link) end
    if ChatFrameUtil and ChatFrameUtil.InsertLink then return ChatFrameUtil.InsertLink(link) end
end

function Toast:OnClick(button)
    local entry = self.entry
    if button == "RightButton" then return self:Dismiss() end
    if entry and entry.link then
        if IsModifiedClick("CHATLINK") then return InsertLink(entry.link) end
        if IsModifiedClick("DRESSUP") and DressUpItemLink and entry.kind == "item" then return DressUpItemLink(entry.link) end
    end
    if Setting("clickToDismiss") then self:Dismiss() end
end
