local _,A=...
GetLocale=function() return "enUS" end
UnitClass=function() return "Priest","PRIEST" end
UnitGUID=function(unit) return unit=="player" and "Player-Repair" or "Player-Inspect-Repair" end
GetActiveTalentGroup=function() return 1 end
EMPTY_SOCKET_YELLOW="Yellow Socket";EMPTY_SOCKET_RED="Red Socket"
GetAuctionItemSubClasses=function() return "Miscellaneous","Cloth","Leather","Mail","Plate","Shields" end
RAW_REPAIR={ready=true,bad=false,reads=0}
local R=RAW_REPAIR
GetItemInfo=function(link)
    local id=tonumber((link or ""):match("item:(%d+)"));if not id then return end
    return "Repair Ring "..id,link,4,264,80,"Armor","Miscellaneous",1,"INVTYPE_FINGER"
end
GetItemStats=function() return {ITEM_MOD_INTELLECT_SHORT=80,ITEM_MOD_SPELL_POWER_SHORT=100,EMPTY_SOCKET_YELLOW=1} end
local create=CreateFrame
CreateFrame=function(kind,name,...)
    local frame=create(kind,name,...)
    if name=="ElvUI_GearLensItemReader" then
        frame.SetHyperlink=function(self,link)
            R.reads=R.reads+1;self:ClearLines();self:AddLine("Repair Ring");self:AddLine("Item Level 264")
            if R.ready then
                self:AddLine("Yellow Socket")
                self:AddLine(R.bad and "Socket Bonus: Unknown Effect" or "Socket Bonus: +2 mana every 5 sec.")
            end
        end
    end
    return frame
end
A:Settings().advice.profile="DISC";A:Settings().advice.hasteTargets=false
function RepairLink(id) return "item:"..id..":0:0:0:0:0:0:0:80" end
