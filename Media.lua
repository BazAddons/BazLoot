-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: shared look-ups
--
-- Colors, names, art, sounds and easing curves. Everything here checks the
-- client before trusting it, because Forever and Retail ship different art
-- and a texture path that does not exist fails silently in-game.
---------------------------------------------------------------------------
local host = BazLoot
local Media = {}
host.Media = Media

---------------------------------------------------------------------------
-- Item quality
---------------------------------------------------------------------------

local FALLBACK_QUALITY = {
    [0] = { 0.62, 0.62, 0.62 }, [1] = { 1.00, 1.00, 1.00 }, [2] = { 0.12, 1.00, 0.00 },
    [3] = { 0.00, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1.00, 0.50, 0.00 },
    [6] = { 0.90, 0.80, 0.50 }, [7] = { 0.00, 0.80, 1.00 }, [8] = { 0.00, 0.80, 1.00 },
}
local FALLBACK_NAMES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Artifact", "Heirloom", "WoW Token" }

Media.QUALITY_POOR, Media.QUALITY_COMMON, Media.QUALITY_UNCOMMON = 0, 1, 2
Media.QUALITY_RARE, Media.QUALITY_EPIC, Media.QUALITY_LEGENDARY = 3, 4, 5

function Media.QualityColor(quality)
    quality = tonumber(quality) or 1
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if c and c.r then return c.r, c.g, c.b end
    if C_Item and C_Item.GetItemQualityColor then
        local r, g, b = C_Item.GetItemQualityColor(quality)
        if r then return r, g, b end
    end
    local f = FALLBACK_QUALITY[quality] or FALLBACK_QUALITY[1]
    return f[1], f[2], f[3]
end

function Media.QualityName(quality)
    return _G["ITEM_QUALITY" .. tostring(quality) .. "_DESC"] or FALLBACK_NAMES[quality] or "Item"
end

-- Quality threshold choices, in the order a person reads them.
function Media.QualityChoices(includeAll)
    local values, sorting = {}, {}
    for q = 0, 5 do
        local r, g, b = Media.QualityColor(q)
        values[q] = ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, Media.QualityName(q))
        sorting[#sorting + 1] = q
    end
    if includeAll == false then values[99] = "Never"; sorting[#sorting + 1] = 99 end
    return values, sorting
end

---------------------------------------------------------------------------
-- Class colors, for other people's loot
---------------------------------------------------------------------------

function Media.ClassColor(classFile)
    local c = classFile and ((CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classFile]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]))
    if c then return c.r, c.g, c.b end
    return 0.85, 0.80, 0.70
end

---------------------------------------------------------------------------
-- Art
---------------------------------------------------------------------------

local atlasCache = {}
function Media.HasAtlas(name)
    if atlasCache[name] == nil then
        atlasCache[name] = (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)) and true or false
    end
    return atlasCache[name]
end

-- Blizzard's own loot-toast frame for an icon, per quality.
local ICON_BORDERS = {
    [0] = "loottoast-itemborder-gray", [1] = "loottoast-itemborder-white", [2] = "loottoast-itemborder-green",
    [3] = "loottoast-itemborder-blue", [4] = "loottoast-itemborder-purple", [5] = "loottoast-itemborder-orange",
    [6] = "loottoast-itemborder-artifact", [7] = "loottoast-itemborder-heirloom", [8] = "loottoast-itemborder-heirloom",
}
function Media.IconBorderAtlas(quality)
    local atlas = ICON_BORDERS[quality] or ICON_BORDERS[1]
    if Media.HasAtlas(atlas) then return atlas end
end

Media.WHITE = "Interface\\Buttons\\WHITE8X8"
Media.GLOW_ATLAS = "loottoast-itemborder-glow"
Media.SHEEN_ATLAS = "loottoast-sheen"
Media.GLOW_FALLBACK = "Interface\\Buttons\\UI-ActionButton-Border"
Media.STAR = "Interface\\Cooldown\\star4"
Media.MONEY_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
Media.MONEY_ICON_SMALL = "Interface\\Icons\\INV_Misc_Coin_05"
Media.MONEY_ICON_COPPER = "Interface\\Icons\\INV_Misc_Coin_19"

function Media.SetGradient(texture, orientation, r1, g1, b1, a1, r2, g2, b2, a2)
    texture:SetTexture(Media.WHITE)
    if CreateColor and texture.SetGradient then
        texture:SetGradient(orientation, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
    else
        texture:SetColorTexture(r1, g1, b1, (a1 + a2) / 2)
    end
end

---------------------------------------------------------------------------
-- Background tints
---------------------------------------------------------------------------

Media.TINTS = {
    baz      = { label = "Baz (warm dark)", color = { 0.04, 0.035, 0.03 } },
    black    = { label = "Black",           color = { 0.00, 0.00, 0.00 } },
    slate    = { label = "Slate",           color = { 0.07, 0.08, 0.10 } },
    midnight = { label = "Midnight blue",   color = { 0.03, 0.05, 0.12 } },
    forest   = { label = "Deep forest",     color = { 0.03, 0.08, 0.05 } },
    wine     = { label = "Wine",            color = { 0.10, 0.03, 0.05 } },
    quality  = { label = "Item quality",    color = nil },
}
Media.TINT_ORDER = { "baz", "black", "slate", "midnight", "forest", "wine", "quality" }

function Media.TintColor(key, quality)
    local tint = Media.TINTS[key] or Media.TINTS.baz
    if tint.color then return tint.color[1], tint.color[2], tint.color[3] end
    local r, g, b = Media.QualityColor(quality)
    return r * 0.16, g * 0.16, b * 0.16
end

---------------------------------------------------------------------------
-- Sounds
---------------------------------------------------------------------------

Media.SOUNDS = {
    { key = "none",      label = "None" },
    { key = "coin",      label = "Coins",            kit = "LOOT_WINDOW_COIN_SOUND" },
    { key = "lesser",    label = "Item won",         kit = "UI_RAID_LOOT_TOAST_LESSER_ITEM_WON" },
    { key = "epic",      label = "Epic loot",        kit = "UI_EPICLOOT_TOAST" },
    { key = "legendary", label = "Legendary loot",   kit = "UI_LEGENDARY_LOOT_TOAST" },
    { key = "bonus",     label = "Bonus roll",       kit = "UI_BONUS_LOOT_ROLL_END" },
    { key = "unwrap",    label = "Unwrap",           kit = "UI_STORE_UNWRAP" },
    { key = "delivered", label = "Delivered",        kit = "UI_IG_STORE_PURCHASE_DELIVERED_TOAST_01" },
    { key = "quest",     label = "Quest complete",   kit = "IG_QUEST_LIST_COMPLETE" },
    { key = "trait",     label = "Chime",            kit = "UI_GARRISON_FOLLOWER_LEARN_TRAIT" },
    { key = "raid",      label = "Raid warning",     kit = "RAID_WARNING" },
    { key = "ready",     label = "Ready check",      kit = "READY_CHECK" },
}

function Media.SoundChoices()
    local values, sorting = {}, {}
    for _, sound in ipairs(Media.SOUNDS) do
        if not sound.kit or (SOUNDKIT and SOUNDKIT[sound.kit]) then
            values[sound.key] = sound.label
            sorting[#sorting + 1] = sound.key
        end
    end
    -- Sounds registered by other addons through LibSharedMedia.
    local media = LibStub and LibStub("LibSharedMedia-3.0", true)
    if media then
        for _, name in ipairs(media:List("sound") or {}) do
            if name ~= "None" then
                values["lsm:" .. name] = name
                sorting[#sorting + 1] = "lsm:" .. name
            end
        end
    end
    return values, sorting
end

function Media.PlaySound(key)
    if not key or key == "none" then return end
    local channel = host:Get("soundChannel") or "Master"
    if key:sub(1, 4) == "lsm:" then
        local media = LibStub and LibStub("LibSharedMedia-3.0", true)
        local file = media and media:Fetch("sound", key:sub(5), true)
        if file then PlaySoundFile(file, channel) end
        return
    end
    for _, sound in ipairs(Media.SOUNDS) do
        if sound.key == key and sound.kit and SOUNDKIT and SOUNDKIT[sound.kit] then
            PlaySound(SOUNDKIT[sound.kit], channel)
            return
        end
    end
end

---------------------------------------------------------------------------
-- Fonts
---------------------------------------------------------------------------

Media.OUTLINES = { [""] = "None", OUTLINE = "Outline", THICKOUTLINE = "Thick outline" }

function Media.FontFile(text)
    local Theme = host.Theme
    local key = host:Get("fontFace")
    if key == "game" then return STANDARD_TEXT_FONT end
    for _, face in ipairs(Theme.FontFaces()) do
        if face.key == key then
            if text and not Theme.CanDraw(text) then return Theme.FaceFor(text) end
            return face.path
        end
    end
    return Theme.FaceFor(text or "")
end

function Media.SetFont(fontString, size, text)
    local flags = host:Get("fontOutline")
    if not Media.OUTLINES[flags] then flags = "" end
    local face = Media.FontFile(text)
    if not pcall(fontString.SetFont, fontString, face, size, flags) then
        fontString:SetFont(STANDARD_TEXT_FONT, size, flags)
    end
    if host:Get("textShadow") then
        fontString:SetShadowColor(0, 0, 0, 0.9)
        fontString:SetShadowOffset(1, -1)
    else
        fontString:SetShadowOffset(0, 0)
    end
end

---------------------------------------------------------------------------
-- Money
---------------------------------------------------------------------------

local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"

local function Thousands(n)
    local s = tostring(n)
    local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (formatted:gsub("^,", ""))
end

-- "12g 4s 75c" with coin icons, leaving out zero parts.
function Media.FormatMoney(copper, plain)
    copper = math.floor(math.abs(copper or 0))
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if plain then
        if g > 0 then parts[#parts + 1] = Thousands(g) .. "g" end
        if s > 0 then parts[#parts + 1] = s .. "s" end
        if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
    else
        if g > 0 then parts[#parts + 1] = "|cffffd700" .. Thousands(g) .. "|r" .. GOLD end
        if s > 0 then parts[#parts + 1] = "|cffc7c7cf" .. s .. "|r" .. SILVER end
        if c > 0 or #parts == 0 then parts[#parts + 1] = "|cffeda55f" .. c .. "|r" .. COPPER end
    end
    return table.concat(parts, " ")
end

function Media.Thousands(n) return Thousands(n) end

---------------------------------------------------------------------------
-- The Forever style's art: frames Blizzard ships for its own loot alerts.
---------------------------------------------------------------------------

Media.FOREVER_FRAMES = {
    { "copper", "Copper trim (Forever's panels)" },
    { "classic", "Loot alert", file = "Interface\\LootFrame\\LootToast", coords = { 0.28222656, 0.55175781, 0.578125, 0.953125 } },
    { "faction", "Your faction's banner" },
    { "alliance", "Alliance banner", atlas = "loottoast-bg-alliance" },
    { "horde", "Horde banner", atlas = "loottoast-bg-horde" },
    { "upgrade", "Quest reward upgrade", atlas = "loottoast-bg-questrewardupgrade" },
}
local foreverByKey = {}
for _, f in ipairs(Media.FOREVER_FRAMES) do foreverByKey[f[1]] = f end

function Media.SetForeverArt(texture, key)
    if key == "faction" then
        key = (UnitFactionGroup and UnitFactionGroup("player") == "Horde") and "horde" or "alliance"
    end
    local frame = foreverByKey[key] or foreverByKey.classic
    if frame.atlas and Media.HasAtlas(frame.atlas) then
        texture:SetAtlas(frame.atlas)
    else
        frame = foreverByKey.classic
        texture:SetTexture(frame.file)
        texture:SetTexCoord(unpack(frame.coords))
    end
    texture:SetVertexColor(1, 1, 1, 1)
end

-- Blizzard's interface font with its usual soft shadow.
function Media.SetBlizzardFont(fontString, size, flags)
    fontString:SetFont(STANDARD_TEXT_FONT, size, flags or "")
    fontString:SetShadowColor(0, 0, 0, 1)
    fontString:SetShadowOffset(1, -1)
end

---------------------------------------------------------------------------
-- Forever's copper window trim, shared by popups and prompts
---------------------------------------------------------------------------

-- Forever's copper window trim (the Spellbook's border). Its top pieces
-- carry the title bar and portrait, so the popup is built from the plain
-- bottom-left corner, bottom edge and left edge, cropped to the copper
-- line and flipped for the other sides. Pixel boxes are in each sheet.
local TRIM_BAND = 40 -- sheet pixels: the copper line, its bevel and shadow
local TRIM_SCALE = 0.6 -- sheet pixels to interface units, matched by eye to the bag window
local TRIM = {
    corner = { file = 8069116, w = 1024, h = 512, x = 17, y = 157 },
    hedge  = { file = 8069118, w = 256,  h = 512, x = 0,  y = 157, len = 256 },
    vedge  = { file = 8069114, w = 512,  h = 256, x = 17, y = 0,   len = 256 },
}
local function Crop(tex, piece, flipX, flipY)
    local w, h = TRIM_BAND, TRIM_BAND
    if piece == TRIM.hedge then w = piece.len elseif piece == TRIM.vedge then h = piece.len end
    local l, r = piece.x / piece.w, (piece.x + w) / piece.w
    local t, b = piece.y / piece.h, (piece.y + h) / piece.h
    if flipX then l, r = r, l end
    if flipY then t, b = b, t end
    tex:SetTexture(piece.file)
    tex:SetTexCoord(l, r, t, b)
end

-- 100% matches the border on Forever's own windows.
function Media.CopperBand(scale) return TRIM_BAND * TRIM_SCALE * (scale or 1) end

-- A frame wearing the copper trim around its edges. trim:SetBand(scale)
-- sizes the corners and returns the band's width.
function Media.CreateCopperTrim(parent)
    local trim = CreateFrame("Frame", nil, parent)
    trim:SetAllPoints()
    local p = {}
    for _, key in ipairs({ "TL", "TR", "BL", "BR", "T", "B", "L", "R" }) do
        p[key] = trim:CreateTexture(nil, "BORDER")
    end
    Crop(p.BL, TRIM.corner, false, false)
    Crop(p.BR, TRIM.corner, true, false)
    Crop(p.TL, TRIM.corner, false, true)
    Crop(p.TR, TRIM.corner, true, true)
    Crop(p.B, TRIM.hedge, false, false)
    Crop(p.T, TRIM.hedge, false, true)
    Crop(p.L, TRIM.vedge, false, false)
    Crop(p.R, TRIM.vedge, true, false)
    p.TL:SetPoint("TOPLEFT"); p.TR:SetPoint("TOPRIGHT")
    p.BL:SetPoint("BOTTOMLEFT"); p.BR:SetPoint("BOTTOMRIGHT")
    p.T:SetPoint("TOPLEFT", p.TL, "TOPRIGHT"); p.T:SetPoint("BOTTOMRIGHT", p.TR, "BOTTOMLEFT")
    p.B:SetPoint("TOPLEFT", p.BL, "TOPRIGHT"); p.B:SetPoint("BOTTOMRIGHT", p.BR, "BOTTOMLEFT")
    p.L:SetPoint("TOPLEFT", p.TL, "BOTTOMLEFT"); p.L:SetPoint("BOTTOMRIGHT", p.BL, "TOPRIGHT")
    p.R:SetPoint("TOPLEFT", p.TR, "BOTTOMLEFT"); p.R:SetPoint("BOTTOMRIGHT", p.BR, "TOPRIGHT")
    trim.pieces = p
    function trim:SetBand(scale)
        local size = Media.CopperBand(scale)
        for _, key in ipairs({ "TL", "TR", "BL", "BR" }) do self.pieces[key]:SetSize(size, size) end
        return size
    end
    return trim
end

---------------------------------------------------------------------------
-- Thin copper: the border BazBars draws around its bars. Not art but
-- nested bands of flat color, outermost first, each inset by the one
-- before, with the corners cut off at 45 degrees.
---------------------------------------------------------------------------

Media.THIN_BANDS = { -- outermost first
    { thickness = 2, color = { 0, 0, 0, 0.75 } },
    { thickness = 1, color = { 0.55, 0.43, 0.25, 1 } },
    { thickness = 1, color = { 0.035, 0.04, 0.055, 1 } },
}
Media.THIN_FILL = { 0.04, 0.035, 0.03 }
Media.THIN_CHAMFER = 6

function Media.ThinBand(scale)
    local total = 0
    for _, band in ipairs(Media.THIN_BANDS) do total = total + band.thickness end
    return total * (scale or 1)
end

-- Three textures per band: a trapezoid top, a rectangle middle and a
-- trapezoid bottom, which together make an octagon.
local function Octagon(frame, parts, first, inset, cut, r, g, b, a, sublevel)
    local w, h = frame:GetWidth() - inset * 2, frame:GetHeight() - inset * 2
    cut = math.max(0, math.min(cut, w / 2, h / 2))
    for index = 1, 3 do
        local tex = parts[first + index]
        if not tex then
            tex = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel)
            parts[first + index] = tex
        end
        local height = index == 2 and h - cut * 2 or cut
        if w <= 0 or height <= 0 then
            tex:Hide()
        else
            local y = index == 1 and 0 or (index == 2 and cut or h - cut)
            tex:ClearAllPoints()
            tex:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset - y)
            tex:SetSize(w, height)
            if tex.SetVertexOffset then
                tex:SetVertexOffset(1, index == 1 and cut or 0, 0)
                tex:SetVertexOffset(2, index == 3 and cut or 0, 0)
                tex:SetVertexOffset(3, index == 1 and -cut or 0, 0)
                tex:SetVertexOffset(4, index == 3 and -cut or 0, 0)
            end
            tex:SetColorTexture(r, g, b, a)
            tex:Show()
        end
    end
end

-- A frame wearing the thin copper border. trim:SetLook(scale, fillAlpha)
-- redraws it and returns the band's width; it redraws itself on resize.
-- The corners of an octagon inset d from a w x h frame, with corners cut
-- by c: clockwise from the top edge's left end, y measured downward.
local function OctagonPoints(w, h, d, c)
    return {
        { d + c, d }, { w - d - c, d }, { w - d, d + c }, { w - d, h - d - c },
        { w - d - c, h - d }, { d + c, h - d }, { d, h - d - c }, { d, d + c },
    }
end

-- A texture bent into any four-sided shape: placed over the points'
-- bounding box, then each corner nudged onto its point.
local function Quad(frame, tex, ul, ur, ll, lr, r, g, b, a)
    local minX = math.min(ul[1], ur[1], ll[1], lr[1])
    local maxX = math.max(ul[1], ur[1], ll[1], lr[1])
    local minY = math.min(ul[2], ur[2], ll[2], lr[2])
    local maxY = math.max(ul[2], ur[2], ll[2], lr[2])
    if maxX - minX < 0.01 or maxY - minY < 0.01 or not tex.SetVertexOffset then tex:Hide() return end
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", frame, "TOPLEFT", minX, -minY)
    tex:SetSize(maxX - minX, maxY - minY)
    -- Vertex 1 is the upper left, 2 lower left, 3 upper right, 4 lower right.
    tex:SetVertexOffset(1, ul[1] - minX, -(ul[2] - minY))
    tex:SetVertexOffset(2, ll[1] - minX, -(ll[2] - maxY))
    tex:SetVertexOffset(3, ur[1] - maxX, -(ur[2] - minY))
    tex:SetVertexOffset(4, lr[1] - maxX, -(lr[2] - maxY))
    tex:SetColorTexture(r, g, b, a)
    tex:Show()
end

-- A frame wearing the thin copper border. trim:SetLook(scale, fillAlpha)
-- redraws it and returns the band's width; it redraws itself on resize.
-- Each line is a ring of eight pieces around the edge, so nothing but the
-- fill lies behind the middle and the background opacity can reach it.
function Media.CreateThinTrim(parent)
    local trim = CreateFrame("Frame", nil, parent)
    trim:SetAllPoints()
    trim.rings, trim.fill = {}, {}
    trim.scale, trim.fillAlpha = 1, 0.97
    local function Texture(list, index, sublevel)
        local tex = list[index]
        if not tex then
            tex = trim:CreateTexture(nil, "BACKGROUND", nil, sublevel)
            list[index] = tex
        end
        return tex
    end
    function trim:Draw()
        local w, h = self:GetWidth(), self:GetHeight()
        local scale = self.scale
        local cut = Media.THIN_CHAMFER * scale
        local slant = 2 - math.sqrt(2) -- keeps each line's corner parallel to the last
        local inset, slot = 0, 0
        for i, band in ipairs(Media.THIN_BANDS) do
            local c = band.color
            local nextInset = inset + band.thickness * scale
            local outer = OctagonPoints(w, h, inset, math.max(0, cut - inset * slant))
            local inner = OctagonPoints(w, h, nextInset, math.max(0, cut - nextInset * slant))
            for k = 1, 8 do
                local k2 = k % 8 + 1
                slot = slot + 1
                Quad(self, Texture(self.rings, slot, -8 + i), outer[k], outer[k2], inner[k], inner[k2], c[1], c[2], c[3], c[4])
            end
            inset = nextInset
        end
        for index = slot + 1, #self.rings do self.rings[index]:Hide() end
        local f = Media.THIN_FILL
        Octagon(self, self.fill, 0, inset, math.max(0, cut - inset * slant), f[1], f[2], f[3], self.fillAlpha, -3)
        for index = 1, 3 do if self.fill[index] and self.fillAlpha <= 0 then self.fill[index]:Hide() end end
        return inset
    end
    function trim:SetLook(scale, fillAlpha)
        self.scale, self.fillAlpha = scale or 1, fillAlpha or 0.97
        return self:Draw()
    end
    trim:SetScript("OnSizeChanged", function(self) self:Draw() end)
    return trim
end

---------------------------------------------------------------------------
-- Easing
---------------------------------------------------------------------------

local Ease = {}
Media.Ease = Ease
function Ease.linear(t) return t end
function Ease.outQuad(t) return 1 - (1 - t) * (1 - t) end
function Ease.outCubic(t) local u = 1 - t; return 1 - u * u * u end
function Ease.outQuint(t) local u = 1 - t; return 1 - u * u * u * u * u end
function Ease.inCubic(t) return t * t * t end
function Ease.inQuad(t) return t * t end
function Ease.outBack(t)
    local c1 = 1.70158
    local c3 = c1 + 1
    local u = t - 1
    return 1 + c3 * u * u * u + c1 * u * u
end
function Ease.outElastic(t)
    if t <= 0 then return 0 elseif t >= 1 then return 1 end
    return 2 ^ (-10 * t) * math.sin((t * 10 - 0.75) * (2 * math.pi) / 3) + 1
end
function Ease.outBounce(t)
    local n1, d1 = 7.5625, 2.75
    if t < 1 / d1 then return n1 * t * t
    elseif t < 2 / d1 then t = t - 1.5 / d1; return n1 * t * t + 0.75
    elseif t < 2.5 / d1 then t = t - 2.25 / d1; return n1 * t * t + 0.9375
    else t = t - 2.625 / d1; return n1 * t * t + 0.984375 end
end
