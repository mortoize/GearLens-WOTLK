local _,A=...
local n=0
local function check(v,m) n=n+1;assert(v,m) end
check(A.itemRecords==nil and A.items==nil,'no equipment catalog loaded')
GetLocale=function() return 'enUS' end
EMPTY_SOCKET_RED='Red Socket';EMPTY_SOCKET_BLUE='Blue Socket'
GetAuctionItemSubClasses=function() return 'Miscellaneous','Cloth','Leather','Mail','Plate' end
GetItemInfo=function(link)
 local id=tonumber((link or ''):match('item:(%d+)'))
 return 'Native Advice '..tostring(id),link,4,264,80,'Armor',id==881900 and 'Plate' or 'Miscellaneous',1,id==881900 and 'INVTYPE_CHEST' or 'INVTYPE_TRINKET'
end
GetItemStats=function(link)
 if link:find('881900',1,true) then return {ITEM_MOD_STRENGTH_SHORT=100,ITEM_MOD_STAMINA_SHORT=100} end
 return {ITEM_MOD_ATTACK_POWER_SHORT=100}
end
local create=CreateFrame
CreateFrame=function(kind,name,...)
 local f=create(kind,name,...)
 if name=='ElvUI_GearLensItemReader' then
  local set=f.SetHyperlink
  function f:SetHyperlink(link)
   set(self,link)
   self:AddLine('Item Level 264')
   if link:find('881900',1,true) then self:AddLine('Red Socket');self:AddLine('Blue Socket');self:AddLine('Socket Bonus: +6 Strength')
   else self:AddLine('Equip: Your melee attacks have a chance to increase your armor penetration rating by 612 for 10 sec.') end
  end
 end
 return f
end
local chest='item:881900:0:0:0:0:0:0:0:80'
local trinket='item:881901:0:0:0:0:0:0:0:80'
local c={own=true,class='WARRIOR',activeProfile='FURY',level=80,skills={},equipped={[5]=chest,[13]=trinket},talents={}}
A:ReadGearContext(c);A.context=c;A.advice={}
check(not c.unknownEffects and c.estimatedEffects and not c.unknownEnhancements,'real native stat proc has bounded states, not fabricated average uptime')
check(not A:AdviceReady(c) and A:AdviceAvailable(c),'conditional availability does not declare complete effects')
local item=c.actualItems[5].item
local rows=A:ItemAdviceLines(item,5,c)
check(#rows==4 and rows[4].status=='cap','worn tooltip retains both gem rows/enchant and reports unmet cap separately')
check(rows[1].label=='Gem 1' and rows[1].status=='missing','first row is the actionable missing gem')
local result=A:EnsureSlotAdvice(5,c)
check(result and result.basis=="outfit-cap-first" and #result.gems==2 and result.enchant,'native missing enhancements receive names from the verified outfit')
for _,g in ipairs(result.gems) do check(A:GemAllowed(g.id,c,5,{}),'conditional suggestions obey profession rules') end
check(A:EnchantStats(result.enchant.id,item,A.byID.FURY,c)~=nil,'conditional enchant is eligible')
check(c.actualItems[5].item.enchant==0 and next(c.actualItems[5].gems)==nil,'projected plan never mutates worn links or gems')
check(OriginalItemAdviceLines and #OriginalItemAdviceLines(A,item,5,c)==0,'0.11.1 reproduces silent empty tooltip on same native input')
-- Real HookMain -> SetInventoryItem -> DrawMain path, not only advice helpers.
GetInventoryItemLink=function(unit,slot) return c.equipped[slot] end
GameTooltip:SetInventoryItem('player',5)
local text=TooltipText(GameTooltip)
check(text:find('Gem 1',1,true) and text:find('Gem 2',1,true) and text:find('Enchant',1,true),'actual inventory tooltip renders individual enhancement rows')
check(not text:find('igazolva',1,true) and not text:find('hatásmodell',1,true),'item tooltip contains no unrelated effect-model diagnostics')
local trinketItem=c.actualItems[13].item
check(#A:ItemAdviceLines(item,nil,c)==0,'bag/chat hyperlinks do not pretend to be worn-slot advice')
check(#A:ItemAdviceLines(trinketItem,5,c)==0,'wrong slot identity cannot inherit advice')
c.unknownEnhancements=true;A.advice={}
local blocked=A:ItemAdviceLines(item,5,c)
check(#blocked==1 and blocked[1].status=='unknown','missing raw data has visible blocked reason')
check(not A:EnsureSlotAdvice(5,c),'missing raw data never gets a replacement plan')
c.unknownEnhancements=false;c.talentsUnknown=true
check(#A:ItemAdviceLines(item,5,c)==1 and not A:AdviceAvailable(c),'missing talents are explicitly blocked')
c.talentsUnknown=false;c.actualItems[5].professionUnknown=true
blocked=A:ItemAdviceLines(item,5,c)
check(#blocked==1 and blocked[1].status=='unknown','unverified private profession stays blocked per slot')
local projected=A:NewAdvicePlan(c)
check(projected.actualItems[5].professionUnknown,'projection preserves profession uncertainty instead of dropping it')
check(not A:AdviseSlot(5,projected),'projection cannot bypass profession gate')
c.actualItems[5].professionUnknown=nil;c.unknownEffects=false;c.estimatedEffects=true
A.advice={};c.advicePlan=nil;c.adviceNext=nil
check(A:ItemAdviceLines(item,5,c)[1].label=='Gem 1','on-use does not replace a concrete enhancement row with a diagnostic')
local settings=A:Settings();settings.advice.enabled=false
check(#A:ItemAdviceLines(item,5,c)==0,'explicit user disable still hides advice')
settings.advice.enabled=true
check(not A:AdviceReady(c),'none of the UI changes promotes estimated effects to complete data')
c.actualItems[13]=nil;c.estimatedEffects=false;c.unknownEffects=false;c.advicePlan=nil;c.adviceNext=nil;A.advice={}
check(A:AdviceReady(c) and A:AdviceAvailable(c),'complete raw/stat context still has normal advice')
check(not A:EnsureSlotAdvice(5,c).conditional,'plain flat-stat replacements are not mislabeled uncertain')
local count=0
for _,row in ipairs(A:ItemAdviceLines(item,5,c)) do if row.label:find('Gem',1,true) or row.label=='Enchant' then count=count+1 end end
check(count==3,'ordinary complete tooltip retains exactly the two gems and enchant')
A:ScheduleAdvice();CharacterFrame:Show();A:StartAdvice()
check(A.adviceWorker.scripts.OnUpdate~=nil,'worker starts for available advice')
c.unknownEnhancements=true;A:ScheduleAdvice()
check(A.adviceWorker.scripts.OnUpdate==nil,'new blocked context cancels a stale advice worker')
return n
