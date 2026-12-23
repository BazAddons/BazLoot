-- Exercise BazLoot on both Blizzard bag layouts without BazBags.
assert(not BazBags)
local host=BazLoot
local check=assert
local equipped = {[16]="item:900", [5]="item:901"}
function GetInventoryItemLink(_,slot) return equipped[slot] end
TestGear = { ["item:200"] = { "INVTYPE_2HWEAPON", 20 }, ["item:201"] = { "INVTYPE_CHEST", 8 },
             ["item:900"] = { "INVTYPE_2HWEAPON", 15 }, ["item:901"] = { "INVTYPE_CHEST", 12 } }
C_Item.GetItemInfo = function(link)
    local g = TestGear[link]
    if not g then return nil end
    return "Gear", link, 2, g[2], 1, "", "", 1, g[1]
end
C_Item.GetDetailedItemLevelInfo = function(link) return TestGear[link] and TestGear[link][2] end

local canUse = true
C_PlayerInfo = {CanUseItem=function() return canUse end}
local function arrow(button) return button.bazUpgradeMark and button.bazUpgradeMark:IsShown() end
local sword,chest=TestBagButtons[1],TestBagButtons[2]
TestBags[0][1]={hyperlink="item:200",itemID=200,quality=2}
TestBags[0][2]={hyperlink="item:201",itemID=201,quality=2}
local function refresh(event) TestFire(event or "BAG_UPDATE_DELAYED"); TestAdvance(.5) end
host:Set("junkMarker",false)
host:Set("upgradeArrows",true)
refresh()
check(arrow(sword) and sword.bazUpgrade.current==15 and not arrow(chest), "standalone combined bag")
local individual=CreateFrame("Frame")
individual.UpdateItems=function() end
individual:Show()
local other=CreateFrame("Button")
other.GetBagID=function() return 0 end
other.GetID=function() return 1 end
individual.EnumerateValidItems=function() return ipairs({other}) end
ContainerFrameContainer={ContainerFrames={individual}}
refresh("PLAYER_EQUIPMENT_CHANGED")
check(arrow(other),"standalone separate bag")
equipped[16]="item:200"
refresh("PLAYER_EQUIPMENT_CHANGED")
check(not arrow(sword) and not arrow(other),"remove stale arrow when equipping")
equipped[16]="item:900"
TestGear["item:200"]={"INVTYPE_WEAPON",3}
TestGear["item:900"]={"INVTYPE_WEAPON",20}
CanDualWield=function() return false end
refresh()
check(not arrow(sword),"empty off-hand on mage")
CanDualWield=function() return true end
refresh()
check(arrow(sword) and sword.bazUpgrade.current==0,"dual wielder can fill empty slot")
canUse=false
refresh()
check(not arrow(sword),"unusable item")
canUse=true
TestGear["item:200"]=nil
refresh()
check(not arrow(sword),"uncached gear")
TestGear["item:200"]={"INVTYPE_WEAPON",25}
refresh("GET_ITEM_INFO_RECEIVED")
check(arrow(sword),"item data arrived")
local custom=CreateFrame("Button")
BazBags={Window={QueueRefresh=function() host.BagUpgrades:Update(custom,TestBags[0][1]) end}}
refresh("PLAYER_EQUIPMENT_CHANGED")
check(arrow(custom),"BazBags integration")
host:Set("upgradeArrows",false)
TestAdvance(.5)
check(not arrow(sword) and not arrow(other) and not arrow(custom),"toggle clears every layout")
host:Set("upgradeArrows",true)
TestAdvance(.5)
check(arrow(custom) and arrow(sword),"toggle restores marks")
TestBags[0][1]=nil
individual:GetScript("OnShow")(individual)
check(not arrow(other) and not other.bazUpgrade,"empty reused slot")
print("Bag upgrade checks passed")
