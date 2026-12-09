local _,A=...
local n=0
local function check(v,msg) n=n+1;assert(v,msg) end
local timer=0
function debugprofilestop() timer=timer+0.02;return timer end
local function drain()
 for i=1,12000 do
  if A:TooltipWorkPending()==0 then check(not A.lastTooltipWorkError,tostring(A.lastTooltipWorkError));return end
  A.tooltipWorkFrame:Fire("OnUpdate",.016)
 end
 error("worker did not finish")
end
local I=A.inspect
UnitGUID=function(u) return u=="player" and "Self" or u=="target" and "Foreign" end
UnitName=function(u) return u=="player" and "Self" or "Foreign" end
UnitIsUnit=function(a,b) return UnitGUID(a)==UnitGUID(b) end
local gear={[5]=MOCK_EQUIPPED[5],[13]=MOCK_EQUIPPED[13]}
GetInventoryItemLink=function(u,s) return (u=="target" and gear or MOCK_EQUIPPED)[s] end
local r={guid="Foreign",name="Foreign",class="DEATHKNIGHT",level=80,race="Orc",faction="Horde",
 specIndex=2,activeGroup=1,equipment=gear,gems={},ranks=";",gear="fixture",pointsText="0/71/0",stamp=1,state="U"}
I.last=r
InspectFrame=CreateFrame("Frame","InspectFrame");InspectFrame.unit="target";InspectFrame:Show()
local owner=CreateFrame("Button",nil,InspectFrame);owner:SetID(5)
GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:Show()
local nativeRead=A.ReadActualItem
local loading=true
function A:ReadActualItem(link,c)
 if c and c.inspected and link==gear[13] and loading then return end
 local actual=nativeRead(self,link,c)
 if actual and c and c.inspected and link==gear[13] then actual.item.meta.unknownEffects=true end
 return actual
end
A.inspectCache=nil
GameTooltip:SetInventoryItem("target",5);drain()
check(GameTooltip.gearLensContext.inspected,"foreign context missing")
check(GameTooltip.gearLensContext.activeProfile=="FDPS","foreign spec replaced by player's tank profile")
check(GameTooltip.gearLensContext.unknownEnhancements,"delayed other slot was not noticed")
check(GameTooltip.gearLensInspectRetry~=nil,"no delayed inspect data retry")
loading=false
A.events:Fire("OnUpdate",.21);drain()
local c=GameTooltip.gearLensContext
check(not c.unknownEnhancements,"same snapshot stayed stuck after native data arrived")
check(c.unknownEffects,"unknown trinket fixture missing")
check(A:ItemGLS(c.actualItems[5].item,A.byID.FDPS,c,5)~=nil,"unrelated proc hid the hovered item GLS")
check(TooltipText(GameTooltip):find("Gem 1",1,true),"foreign gem recommendation missing")
check(TooltipText(GameTooltip):find("Enchant",1,true),"foreign enchant recommendation missing")
local right={}
for i=1,GameTooltip:NumLines() do local f=_G[GameTooltip:GetName().."TextRight"..i];right[#right+1]=f and f:GetText() or "" end
check(table.concat(right):find("GLS ~",1,true),"partial item GLS not displayed as estimated")
local advice=c.advice
r.stamp=2;I:Emit("UPDATE",r.guid);drain()
check(A.inspectCache==c and c.advice==advice,"shared UPDATE discarded identical foreign advice")
-- Real changes must still replace the context.
r={guid=r.guid,name=r.name,class=r.class,level=r.level,race=r.race,faction=r.faction,
 specIndex=1,activeGroup=2,equipment=gear,gems={},ranks=";",gear="fixture",pointsText="71/0/0",stamp=3,state="U"}
I.last=r;I:Emit("UPDATE",r.guid);drain()
check(A.inspectCache~=c and A.inspectCache.activeProfile~="FDPS","changed foreign talents reused old context")
-- A profession-dependent unknown cannot silently become a complete numeric score.
c.unknownProfessions=true
check(A:ItemGLS(c.actualItems[5].item,A.byID.FDPS,c,5)==nil,"unknown profession treated as proven")
c.unknownProfessions=false
-- Native shopping tooltip layout remains exclusively owned by the client.
ShoppingTooltip1:SetPoint("TOPLEFT",UIParent,"TOPLEFT",90,-80)
local nativePoint=ShoppingTooltip1.point
local ownerCalls=0;local setOwner=A.card.SetOwner
function A.card:SetOwner(...) ownerCalls=ownerCalls+1;self:Hide();return setOwner(self,...) end
A.card.gearLensAnchorParent=nil
SetModifiers(true,true);A:ApplySettings();drain()
local side=A.card.gearLensAnchorSide
check(A.inspectComparisonTip and A.inspectComparisonTip~=ShoppingTooltip1,"inspect reuses native comparison frame")
check(ShoppingTooltip1.point==nativePoint,"inspect moved Blizzard comparison tooltip")
for i=1,20 do
 ShoppingTooltip1:GetRight() -- native tooltip can be rebuilt/moved independently
 A:ApplySettings();drain()
 check(A.card.gearLensAnchorSide==side,"Alt card flipped side during same hover")
 check(ShoppingTooltip1.point==nativePoint,"native anchor was overwritten")
end
check(ownerCalls<=1,"repeated SetOwner causes hide/reanchor flicker")
SetModifiers(false,false);A:ApplySettings();drain()
check(not A.card:IsShown() and not A.inspectComparisonTip:IsShown(),"released modifiers left detail tips open")
GameTooltip:Hide()
check(not A.inspectComparisonTip:IsShown(),"inspect detail outlived main tooltip")
-- The async tooltip must progress from pending to actionable on a guest
-- with a Dragon's Eye, without publishing the estimated profession.
local effect,gem
for enchant,id in pairs(A.gemEnchantIDs) do
 if A.gemInfo[id].prof==7 then effect,gem=enchant,id;break end
end
check(effect~=nil,"missing native profession gem fixture")
local updated={};for key,value in pairs(r) do updated[key]=value end
gear=A.CopyStats(gear);updated.equipment=gear;updated.gems={}
r=updated;I.last=r
gear[5]=gear[5]:gsub("(item:%d+:%d+):0","%1:"..effect,1)
r.gems[5]={gem};r.gear="changed chest gem";r.stamp=4
I:Emit("UPDATE",r.guid)
GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:SetInventoryItem("target",5);GameTooltip:Show();drain()
local wearer=GameTooltip.gearLensContext
local message=TooltipText(GameTooltip)
check(wearer.unknownProfessions and next(wearer.skills)==nil,"published ranks must remain unknown")
check(wearer.advice and wearer.advice[5] and message:find("Gem 1",1,true) and message:find("Enchant",1,true),"async personal gem context did not receive final rows")
check(not message:find("nem igazolt",1,true) and not message:find("Számítás",1,true),"foreign tooltip left a diagnostic or pending row")
local estimated=false
for i=1,GameTooltip:NumLines() do
 local right=_G[GameTooltip:GetName().."TextRight"..i]
 if right and (right:GetText() or ""):find("GLS ~",1,true) then estimated=true end
end
check(estimated,"missing estimated item GLS on unreported personal gem")
return n
