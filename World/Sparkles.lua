-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: sparkles in the world
--
-- The game marks quest loot and lootable corpses with its own sparkle but
-- leaves herbs and ore veins bare, and gives addons no way to draw on
-- objects in the world. What it does give is soft targeting: with the
-- Interact key on, it always picks the nearest thing you could interact
-- with as the "softinteract" unit, and it can give that object a
-- nameplate. BazLoot hangs a cluster of glints where that nameplate is.
--
-- What the object is comes from the cursor the game would show over it -
-- a pickaxe, a herb, a quest cog, a loot bag - and the "unable" versions
-- of those cursors say when your skill is too low. Only one object can
-- sparkle at a time, and only within the game's soft-target range.
---------------------------------------------------------------------------
local host = BazLoot
local Media = host.Media

local World = {}
host.World = World

local SOFT = "softinteract"
local POLL = 0.1
local MAX_GLINTS = 16
local GLINT = "Interface\\Cooldown\\star4"
local HALO = "Interface\\Cooldown\\starburst"

local function Setting(key) return host:Get(key) end
local function Secret(value) return issecretvalue and issecretvalue(value) end
local function Safe(fn, ...)
    if not fn then return nil end
    local ok, result = pcall(fn, ...)
    if ok and not Secret(result) then return result end
end

---------------------------------------------------------------------------
-- Colors
---------------------------------------------------------------------------

World.PALETTE = {
    { "gold",   "Gold",   1.00, 0.84, 0.35 },
    { "white",  "White",  1.00, 1.00, 1.00 },
    { "silver", "Silver", 0.78, 0.84, 0.92 },
    { "copper", "Copper", 1.00, 0.58, 0.30 },
    { "green",  "Green",  0.40, 1.00, 0.45 },
    { "teal",   "Teal",   0.30, 0.95, 0.90 },
    { "blue",   "Blue",   0.40, 0.65, 1.00 },
    { "purple", "Purple", 0.78, 0.45, 1.00 },
    { "pink",   "Pink",   1.00, 0.50, 0.80 },
    { "red",    "Red",    1.00, 0.35, 0.30 },
}
local colorByKey = {}
for _, c in ipairs(World.PALETTE) do colorByKey[c[1]] = c end

function World.ColorChoices()
    local values, sorting = {}, {}
    for _, c in ipairs(World.PALETTE) do
        values[c[1]] = ("|cff%02x%02x%02x%s|r"):format(c[3] * 255, c[4] * 255, c[5] * 255, c[2])
        sorting[#sorting + 1] = c[1]
    end
    return values, sorting
end

local function Color(key)
    local c = colorByKey[key] or colorByKey.gold
    return c[3], c[4], c[5]
end

World.CATEGORIES = {
    ore    = { toggle = "sparkleOre",     color = "sparkleOreColor",    label = "Ore veins" },
    herb   = { toggle = "sparkleHerbs",   color = "sparkleHerbColor",   label = "Herbs" },
    quest  = { toggle = "sparkleQuest",   color = "sparkleQuestColor",  label = "Quest objects" },
    chest  = { toggle = "sparkleChests",  color = "sparkleChestColor",  label = "Chests and containers" },
    corpse = { toggle = "sparkleCorpses", color = "sparkleCorpseColor", label = "Corpses with loot" },
}

---------------------------------------------------------------------------
-- A cluster of glints
---------------------------------------------------------------------------

local Cluster = {}
Cluster.__index = Cluster

function World.NewCluster(parent)
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(1, 1)
    frame:SetFrameStrata("LOW")
    frame:Hide()
    local self = setmetatable({ frame = frame, glints = {}, alpha = 0, target = 0, r = 1, g = 1, b = 1, state = "far" }, Cluster)

    self.halo = frame:CreateTexture(nil, "BACKGROUND")
    self.halo:SetTexture(HALO)
    self.halo:SetBlendMode("ADD")
    self.halo:SetPoint("CENTER")

    self.burst = frame:CreateTexture(nil, "ARTWORK")
    self.burst:SetTexture(HALO)
    self.burst:SetBlendMode("ADD")
    self.burst:SetPoint("CENTER")
    self.burst:SetAlpha(0)

    for i = 1, MAX_GLINTS do
        local tex = frame:CreateTexture(nil, "OVERLAY")
        tex:SetTexture(GLINT)
        tex:SetBlendMode("ADD")
        tex:SetAlpha(0)
        self.glints[i] = { tex = tex, t = math.random(), life = 1 }
    end
    self.clock = 0
    return self
end

function Cluster:SetColor(r, g, b) self.r, self.g, self.b = r, g, b end

-- far: dim, out of reach. near: bright, gather now. unable: grey.
function Cluster:SetState(state)
    if state == "near" and self.state ~= "near" and Setting("sparkleBurst") then self.burstT = 0 end
    self.state = state
end

function Cluster:Show() self.target = 1; self.frame:Show() end
function Cluster:Hide(instant)
    self.target = 0
    if instant then self.alpha = 0; self.frame:Hide() end
end
function Cluster:IsActive() return self.frame:IsShown() end

local function Respawn(glint, spread, size, speed)
    local angle = math.random() * math.pi * 2
    -- More glints near the middle, like light catching the object.
    local radius = spread * math.sqrt(math.random()) * 0.5
    glint.x, glint.y = math.cos(angle) * radius, math.sin(angle) * radius * 0.7
    glint.size = size * (0.45 + math.random() * 0.75)
    glint.life = (0.8 + math.random() * 0.9) / speed
    glint.spin = (math.random() - 0.5) * 2.4
    glint.t = 0
end

function Cluster:Update(elapsed)
    -- Fade the whole cluster in and out.
    local rate = elapsed * 4
    if self.alpha < self.target then self.alpha = math.min(self.target, self.alpha + rate)
    elseif self.alpha > self.target then self.alpha = math.max(self.target, self.alpha - rate) end
    if self.alpha <= 0 and self.target <= 0 then self.frame:Hide() return end

    local size = 26 * Setting("sparkleSize")
    local spread = Setting("sparkleSpread")
    local speed = Setting("sparkleSpeed")
    local count = Setting("sparkleCount")
    local brightness = Setting("sparkleBrightness")
    local r, g, b = self.r, self.g, self.b
    local stateAlpha = 1
    if self.state == "unable" and Setting("sparkleGreyUnable") then
        r, g, b = 0.6, 0.6, 0.6
        stateAlpha = 0.6
    elseif self.state == "far" and Setting("sparkleDimFar") then
        stateAlpha = 0.55
    end
    local alpha = self.alpha * stateAlpha * brightness

    -- The soft halo under the glints.
    self.clock = self.clock + elapsed * speed
    if Setting("sparkleHalo") then
        local pulse = 0.75 + 0.25 * math.sin(self.clock * 2.2)
        self.halo:SetSize(spread * 1.3 * pulse + size, spread * 0.9 * pulse + size)
        self.halo:SetVertexColor(r, g, b)
        self.halo:SetAlpha(math.min(1, alpha * 0.32))
        self.halo:Show()
    else
        self.halo:Hide()
    end

    -- The flare when a node comes into reach.
    if self.burstT then
        self.burstT = self.burstT + elapsed
        local p = self.burstT / 0.55
        if p >= 1 then
            self.burstT = nil
            self.burst:SetAlpha(0)
        else
            local s = (0.6 + 1.6 * Media.Ease.outCubic(p)) * (spread + size)
            self.burst:SetSize(s, s)
            self.burst:SetVertexColor(r, g, b)
            self.burst:SetAlpha(math.min(1, self.alpha * brightness) * (1 - p))
        end
    end

    -- Each glint swells, turns and fades, then reappears somewhere new.
    for i, glint in ipairs(self.glints) do
        local tex = glint.tex
        if i > count then
            tex:Hide()
        else
            glint.t = glint.t + elapsed
            if not glint.x or glint.t >= glint.life then Respawn(glint, spread, size, speed) end
            local p = glint.t / glint.life
            local swell = math.sin(p * math.pi)
            local s = math.max(1, glint.size * (0.35 + 0.65 * swell))
            tex:SetSize(s, s)
            tex:ClearAllPoints()
            tex:SetPoint("CENTER", self.frame, "CENTER", glint.x, glint.y + p * 6)
            tex:SetRotation(glint.spin * p * math.pi)
            tex:SetVertexColor(math.min(1, r + 0.25), math.min(1, g + 0.25), math.min(1, b + 0.25))
            tex:SetAlpha(math.min(1, alpha * swell))
            tex:Show()
        end
    end
end

---------------------------------------------------------------------------
-- What is the soft target?
---------------------------------------------------------------------------

-- Cursor names, matched as keywords: the client may answer with a file
-- path, an atlas name or a file ID that is turned back into a path below.
local KEYWORDS = {
    { "herb", "herb" },
    { "mine", "ore" },
    { "quest", "quest" },
    { "lootall", "chest" },
    { "picklock", "chest" },
    { "pickup", "chest" },
}
local CURSOR_FILES = {
    "Mine", "UnableMine", "GatherHerbs", "UnableGatherHerbs", "Quest", "QuestRepeatable", "QuestTurnIn",
    "UnableQuest", "LootAll", "UnableLootAll", "PickLock", "UnablePickLock", "Pickup", "UnablePickup",
}

local probe
local idToName = {}
local function Probe()
    if probe then return probe end
    probe = UIParent:CreateTexture(nil, "BACKGROUND")
    probe:Hide()
    for _, name in ipairs(CURSOR_FILES) do
        probe:SetTexture("Interface\\Cursor\\" .. name)
        local id = probe.GetTextureFileID and probe:GetTextureFileID()
        if id then idToName[id] = name end
    end
    probe:SetTexture(nil)
    return probe
end

local function Classify(text)
    text = text:lower()
    local unable = text:find("unable", 1, true) ~= nil
    for _, pair in ipairs(KEYWORDS) do
        if text:find(pair[1], 1, true) then return pair[2], unable end
    end
end

local FindPlate -- defined below

-- Unfinished quest objectives, lower case without their counters, so a
-- quest pickup that wears a plain "interact" cursor is still recognized.
local questTexts, questsDirty = {}, true
local function RefreshQuests()
    questsDirty = false
    wipe(questTexts)
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then return end
    local count = Safe(C_QuestLog.GetNumQuestLogEntries) or 0
    for index = 1, count do
        local info = Safe(C_QuestLog.GetInfo, index)
        if info and not info.isHeader and info.questID then
            for _, objective in ipairs(Safe(C_QuestLog.GetQuestObjectives, info.questID) or {}) do
                local text = objective.text
                if not objective.finished and type(text) == "string" and text ~= "" then
                    text = text:lower():gsub("%s*:?%s*%d+%s*/%s*%d+%s*", " "):gsub("^%s+", ""):gsub("%s+$", "")
                    if text ~= "" then questTexts[#questTexts + 1] = text end
                end
            end
        end
    end
end

-- Words too common to tie an object to an objective.
local COMMON = { the = true, ["of"] = true, ["and"] = true, with = true, from = true, piece = true, pieces = true,
    sample = true, samples = true, bundle = true, small = true, large = true, old = true, some = true }

local function Words(text)
    local words = {}
    for word in text:gmatch("[%a']+") do
        if #word >= 4 and not COMMON[word] then words[word] = true end
    end
    return words
end

-- Is the soft target part of an active quest? The game answers for most
-- objects; otherwise the name is matched against objectives, word by word,
-- since "Overgrown Duskweed" gives the "Duskweed Petal" a quest asks for.
local function IsQuestObject(name, unit)
    if unit and C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest
        and Safe(C_QuestLog.UnitIsRelatedToActiveQuest, unit) then
        return true
    end
    if type(name) ~= "string" or name == "" then return false end
    if questsDirty then RefreshQuests() end
    name = name:lower()
    local nameWords = Words(name)
    for _, text in ipairs(questTexts) do
        if text:find(name, 1, true) or name:find(text, 1, true) then return true end
        for word in pairs(Words(text)) do
            if nameWords[word] then return true end
        end
    end
    return false
end
World.IsQuestObject = IsQuestObject
function World:QuestsChanged() questsDirty = true end

-- The cursor the game would show over the soft target, as text.
function World:CursorText()
    local tex = Probe()
    tex:SetTexture(nil)
    if not Safe(SetUnitCursorTexture, tex, SOFT, nil, true) then return end
    local atlas = tex.GetAtlas and Safe(tex.GetAtlas, tex)
    if type(atlas) == "string" and atlas ~= "" then return atlas end
    local file = tex:GetTexture()
    if type(file) == "number" then file = idToName[file] or (tex.GetTextureFilePath and tex:GetTextureFilePath()) or file end
    return file and tostring(file)
end

function World:Identify()
    local isObject = Safe(UnitIsGameObject, SOFT)
    local exists = isObject or Safe(UnitExists, SOFT)
    if not exists then return end

    -- A creature: only a dead one that still holds loot counts.
    if not isObject then
        if Safe(UnitIsDead, SOFT) and Safe(UnitHasLootInteraction, SOFT) then return "corpse", false end
        return
    end

    local category, unable
    local cursor = self:CursorText()
    if cursor then category, unable = Classify(cursor) end
    -- Anything named in an unfinished objective is a quest object, whatever
    -- cursor it wears; herbs and ore keep their own color.
    if category ~= "herb" and category ~= "ore" and IsQuestObject(Safe(UnitName, SOFT), SOFT) then
        return "quest", unable
    end
    return category, unable
end

function World:Debug()
    local name = Safe(UnitName, SOFT)
    if not (Safe(UnitExists, SOFT) or Safe(UnitIsGameObject, SOFT)) then
        host:Print("Nothing is soft-targeted. Walk up to the object and try again. Interact key: " .. (self:InteractKeyOn() and "on" or "off"))
        return
    end
    questsDirty = true
    local category, unable = self:Identify()
    host:Print(("Target: %s | object: %s | cursor: %s | kind: %s%s | quest objective: %s | in reach: %s | nameplate: %s"):format(
        tostring(name), tostring(Safe(UnitIsGameObject, SOFT)), tostring(self:CursorText()),
        tostring(category or "none"), unable and " (can't)" or "", tostring(IsQuestObject(name, SOFT)) .. " (game says " .. tostring(C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest and Safe(C_QuestLog.UnitIsRelatedToActiveQuest, SOFT)) .. ")",
        tostring(Safe(UnitIsInInteractRange, SOFT)), FindPlate() and "yes" or "no"))
end

FindPlate = function()
    if not C_NamePlate then return end
    local plate = Safe(C_NamePlate.GetNamePlateForUnit, SOFT)
    if plate then return plate end
    for _, candidate in ipairs(Safe(C_NamePlate.GetNamePlates) or {}) do
        local unit = candidate.namePlateUnitToken or (candidate.UnitFrame and candidate.UnitFrame.unit)
        if unit and Safe(UnitIsUnit, unit, SOFT) then return candidate end
    end
end

---------------------------------------------------------------------------
-- The game settings sparkles rely on
---------------------------------------------------------------------------

-- Interact key on, every direction, and a nameplate for world objects.
local NEEDED = {
    { "SoftTargetInteract", "3" },
    { "SoftTargetInteractArc", "2" },
    { "SoftTargetIconGameObject", "1" },
    { "SoftTargetNameplateInteract", "1" },
    { "SoftTargetInteractRange", "30" },
}

local function GetCVarValue(name)
    if C_CVar and C_CVar.GetCVar then return Safe(C_CVar.GetCVar, name) end
    return Safe(GetCVar, name)
end

local function SetCVarValue(name, value)
    local current = GetCVarValue(name)
    if current == nil or current == value then return true end
    local set = (C_CVar and C_CVar.SetCVar) or SetCVar
    local ok = pcall(set, name, value)
    return ok and GetCVarValue(name) == value
end

local pendingCVars
function World:ApplyCVars()
    if InCombatLockdown() then pendingCVars = true return end
    pendingCVars = nil
    local backup = BazLootDB.cvarBackup or {}
    BazLootDB.cvarBackup = backup
    local wanted = {}
    if Setting("worldSparkles") and Setting("sparkleManageCVars") then
        for _, pair in ipairs(NEEDED) do wanted[pair[1]] = pair[2] end
    end
    -- The game's icon over the target. Size 0 removes it but keeps the
    -- nameplate the sparkle hangs on.
    if Setting("worldSparkles") and Setting("sparkleHideIcon") then wanted.SoftTargetNameplateSize = "0" end
    for name, value in pairs(wanted) do
        local current = GetCVarValue(name)
        if current ~= nil and current ~= value then
            if backup[name] == nil then backup[name] = current end
            SetCVarValue(name, value)
        end
    end
    -- Put back anything we changed that is no longer wanted.
    for name, value in pairs(backup) do
        if wanted[name] == nil then
            SetCVarValue(name, value)
            backup[name] = nil
        end
    end
end

-- Whether the Interact key is on, for the settings page.
function World:InteractKeyOn()
    local value = GetCVarValue("SoftTargetInteract")
    return value ~= nil and value ~= "0"
end

---------------------------------------------------------------------------
-- Following the soft target
---------------------------------------------------------------------------

local cluster
local sinceCheck = 0
local warned

function World:Wanted(category)
    local info = category and World.CATEGORIES[category]
    return info and Setting(info.toggle)
end

function World:Check()
    if not Setting("worldSparkles") or InCombatLockdown() then
        cluster:Hide()
        return
    end
    local category, unable = self:Identify()
    local plate = category and self:Wanted(category) and FindPlate()
    if not plate then
        cluster:Hide()
        return
    end
    local frame = cluster.frame
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", plate, "CENTER", 0, Setting("sparkleOffset"))
    cluster:SetColor(Color(Setting(World.CATEGORIES[category].color)))
    local near = Safe(UnitIsInInteractRange, SOFT)
    cluster:SetState(unable and "unable" or (near and "near" or "far"))
    if not cluster:IsActive() or cluster.target == 0 then
        if cluster.plate ~= plate then cluster.alpha = 0 end
        cluster:Show()
    end
    cluster.plate = plate
end

host:OnInitialize(function()
    cluster = World.NewCluster(UIParent)
    World.cluster = cluster
    local driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function(_, elapsed)
        sinceCheck = sinceCheck + elapsed
        if sinceCheck >= POLL then sinceCheck = 0; World:Check() end
        if cluster:IsActive() then cluster:Update(elapsed) end
    end)
    driver:RegisterEvent("PLAYER_SOFT_INTERACT_CHANGED")
    driver:RegisterEvent("PLAYER_REGEN_ENABLED")
    driver:RegisterEvent("PLAYER_REGEN_DISABLED")
    driver:RegisterEvent("PLAYER_ENTERING_WORLD")
    driver:RegisterEvent("QUEST_LOG_UPDATE")
    driver:SetScript("OnEvent", function(_, event)
        if event == "QUEST_LOG_UPDATE" then World:QuestsChanged() return end
        if event == "PLAYER_REGEN_ENABLED" and pendingCVars then World:ApplyCVars() end
        if event == "PLAYER_ENTERING_WORLD" then
            World:ApplyCVars()
            if Setting("worldSparkles") and not warned and not World:InteractKeyOn() then
                warned = true
                host:Print("World sparkles need the game's Interact key. Turn on Enable Interact Key in Options > Controls, or turn on \"Switch on the game settings sparkles need\" in BazLoot's World tab.")
            end
        end
        World:Check()
    end)
end)

local CVAR_KEYS = { worldSparkles = true, sparkleManageCVars = true, sparkleHideIcon = true, ["*"] = true }
host:OnSettingChanged(function(key)
    if CVAR_KEYS[key] then World:ApplyCVars() end
end)

---------------------------------------------------------------------------
-- Preview: one cluster per category across the middle of the screen
---------------------------------------------------------------------------

local preview
function World:Preview()
    if not host:IsReady() then return end
    if not preview then
        preview = { clusters = {}, labels = {} }
        local order = { "ore", "herb", "quest", "chest", "corpse" }
        preview.order = order
        preview.frame = CreateFrame("Frame", nil, UIParent)
        preview.frame:SetAllPoints()
        preview.frame:SetFrameStrata("DIALOG")
        preview.frame:Hide()
        for index, category in ipairs(order) do
            local c = World.NewCluster(preview.frame)
            c.frame:SetFrameStrata("DIALOG")
            c.frame:SetPoint("CENTER", UIParent, "CENTER", (index - 3) * 150, 60)
            preview.clusters[category] = c
            local label = preview.frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            label:SetPoint("TOP", c.frame, "CENTER", 0, -50)
            preview.labels[category] = label
        end
        preview.frame:SetScript("OnUpdate", function(_, elapsed)
            preview.t = preview.t + elapsed
            local states = { "far", "near", "near", "unable" }
            local state = states[math.floor(preview.t / 2) % #states + 1]
            local any = false
            for _, category in ipairs(order) do
                local c = preview.clusters[category]
                local info = World.CATEGORIES[category]
                c:SetColor(Color(Setting(info.color)))
                if preview.t > 9 or not Setting(info.toggle) then c:Hide() else
                    if c.target == 0 then c:Show() end
                    c:SetState(category == "quest" and state == "unable" and "near" or state)
                end
                c:Update(elapsed)
                if c:IsActive() then any = true end
                local text = info.label
                if c.state == "far" then text = text .. "\n|cff999999out of reach|r"
                elseif c.state == "unable" then text = text .. "\n|cff999999can't gather|r"
                else text = text .. "\n|cffffffffin reach|r" end
                preview.labels[category]:SetText(Setting(info.toggle) and preview.t <= 9 and text or "")
            end
            if not any and preview.t > 9 then preview.frame:Hide() end
        end)
    end
    preview.t = 0
    for _, c in pairs(preview.clusters) do c.alpha = 0; c.state = "far" end
    preview.frame:Show()
end

host:AddCommand("sparkles", "preview world sparkles (/bl sparkles debug: what is targeted now)", function(rest)
    if rest == "debug" then World:Debug() else World:Preview() end
end)
