-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLoot: minimap button
--
-- The suite's standard round button. Left-click opens settings, right-click
-- plays the sample popups, drag moves it around the minimap.
---------------------------------------------------------------------------
local host = BazLoot

local BUTTON_SIZE = 31
local RADIUS_OFFSET = 10
local DEFAULT_ANGLE = 215
local ICON = "Interface\\Icons\\INV_Misc_Bag_10"

local button

local function Place(angle)
    if not button then return end
    local radius = Minimap:GetWidth() / 2 + RADIUS_OFFSET
    local rad = math.rad(angle)
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

local function Create()
    if button or not Minimap then return end
    local btn = CreateFrame("Button", "BazLootMinimapButton", Minimap)
    btn:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetClampedToScreen(true)

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(24, 24)
    bg:SetPoint("CENTER")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetVertexColor(0.1, 0.1, 0.15, 0.8)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    icon:SetTexture(ICON)
    icon:SetMask("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(50, 50)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    highlight:SetPoint("CENTER")
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetBlendMode("ADD")

    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("OnClick", function(_, which)
        if which == "RightButton" then host:Preview() else host:ShowOptions() end
    end)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("BazLoot", 1, 0.82, 0)
        GameTooltip:AddLine("Version " .. host.version, 0.8, 0.8, 0.8)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Click for settings", 0.5, 0.5, 0.5)
        GameTooltip:AddLine("Right-click for sample popups", 0.5, 0.5, 0.5)
        GameTooltip:AddLine("Drag to move around the minimap", 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    btn:SetMovable(true)
    btn:RegisterForDrag("LeftButton")
    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            local angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
            Place(angle)
            BazLootDB.minimapAngle = angle
        end)
    end)
    btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

    button = btn
    Place(BazLootDB.minimapAngle or DEFAULT_ANGLE)
    if BazLootDB.minimap and BazLootDB.minimap.hide then btn:Hide() end
end

function host:RegisterMinimapEntry()
    if not button then host:QueueForLogin(Create) end
end

function host:ShowMinimapButton()
    if button then button:Show() end
end

function host:HideMinimapButton()
    if button then button:Hide() end
end
