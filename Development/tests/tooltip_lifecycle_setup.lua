
local _,A=...
UnitClass=function() return 'Death Knight','DEATHKNIGHT' end
GetLocale=function() return 'enUS' end
EMPTY_SOCKET_META='Meta Socket';EMPTY_SOCKET_RED='Red Socket';EMPTY_SOCKET_BLUE='Blue Socket'
local inv={[1]='INVTYPE_HEAD',[2]='INVTYPE_NECK',[3]='INVTYPE_SHOULDER',[5]='INVTYPE_CHEST',[6]='INVTYPE_WAIST',[7]='INVTYPE_LEGS',[8]='INVTYPE_FEET',[9]='INVTYPE_WRIST',[10]='INVTYPE_HAND',[11]='INVTYPE_FINGER',[12]='INVTYPE_FINGER',[13]='INVTYPE_TRINKET',[14]='INVTYPE_TRINKET',[15]='INVTYPE_CLOAK',[16]='INVTYPE_2HWEAPON',[18]='INVTYPE_RELIC'}
local function slot(link) return (tonumber((link or ''):match('item:(%d+)')) or 882000)-882000 end
GetItemInfo=function(link)
 local s=slot(link);if not inv[s] then return end
 return 'Native Bench '..s,link,4,264,80,s==16 and 'Weapon' or 'Armor',s==16 and 'Polearms' or s==18 and 'Sigils' or s==2 or s==11 or s==12 or s==13 or s==14 and 'Miscellaneous' or 'Plate',1,inv[s]
end
-- Avoid Lua and/or precedence in the native metadata's string return.
local info=GetItemInfo
GetItemInfo=function(link)
 local s=slot(link);if not inv[s] then return end
 local kind=(s==2 or s==11 or s==12 or s==13 or s==14) and 'Miscellaneous' or s==16 and 'Polearms' or s==18 and 'Sigils' or 'Plate'
 return 'Native Bench '..s,link,4,264,80,s==16 and 'Weapon' or 'Armor',kind,1,inv[s]
end
GetAuctionItemSubClasses=function(class)
 if class==1 then return 'Axes','Two-Handed Axes','Bows','Guns','Maces','Two-Handed Maces','Polearms' end
 return 'Miscellaneous','Cloth','Leather','Mail','Plate','Shields','Librams','Idols','Totems','Sigils'
end
GetItemStats=function(link)
 if slot(link)==18 then return {} end
 return {ITEM_MOD_STAMINA_SHORT=200,ITEM_MOD_STRENGTH_SHORT=100,ITEM_MOD_DODGE_RATING_SHORT=20,ITEM_MOD_PARRY_RATING_SHORT=20,ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=80,RESISTANCE0_NAME=1500}
end
local create=CreateFrame
CreateFrame=function(kind,name,...)
 local f=create(kind,name,...)
 if name=='ElvUI_GearLensItemReader' then
  local set=f.SetHyperlink
  function f:SetHyperlink(link)
   set(self,link);local s=slot(link);self:AddLine('Item Level 264')
   if s==18 then self:AddLine('Equip: Your Rune Strike ability has a chance to grant you 200 dodge rating for 20 sec.')
   elseif s==16 then self:AddLine('Speed 3.50')
   elseif s~=2 and s~=13 and s~=14 then
    if s==1 then self:AddLine('Meta Socket') else self:AddLine('Red Socket') end
    self:AddLine('Red Socket');self:AddLine('Blue Socket');self:AddLine('Socket Bonus: +9 Stamina')
   end
  end
 end
 return f
end
for s in pairs(inv) do MOCK_EQUIPPED[s]='item:'..(882000+s)..':'..(s==16 and 3847 or 0)..':0:0:0:0:0:0:80' end
A:Settings().advice.profile='BTANK';A:RefreshContext();GameTooltip:Hide()
