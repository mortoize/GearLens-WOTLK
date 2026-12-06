local _,A=...
local n=0
local function check(v,m) n=n+1;assert(v,m) end
local function near(a,b,m) check(math.abs(a-b)<0.00001,m) end
GetLocale=function() return 'enUS' end
GetAuctionItemSubClasses=function() return 'Miscellaneous','Cloth','Leather','Mail','Plate','Shields','Librams','Idols','Totems','Sigils' end
GetItemInfo=function(link) return 'Sigil of Insolence',link,4,245,80,'Armor','Sigils',1,'INVTYPE_RELIC' end
GetItemStats=function() return {} end
local create=CreateFrame
CreateFrame=function(kind,name,...)
 local f=create(kind,name,...)
 if name=='ElvUI_GearLensItemReader' then
  local set=f.SetHyperlink
  function f:SetHyperlink(link)
   set(self,link);self:AddLine('Item Level 245')
   if link:find('988813',1,true) then self:AddLine('Equip: Your Rune Strike ability grants you 44 dodge rating for 15 sec. Stacks up to 5 times.')
   elseif link:find('988814',1,true) then self:AddLine('Equip: Your Rune Strike ability grants you 144 dodge rating for 5 sec.')
   else self:AddLine('Equip: Your Rune Strike ability has a chance to grant you 200 dodge rating for 20 sec.') end
  end
 end
 return f
end
local item=A:Item('item:988811:0:0:0:0:0:0:0:80')
check(item and item.meta.native and next(item.meta.s)==nil,'native sigil is proc-only, with no fabricated base stat')
check(#item.meta.effects==1 and item.meta.effects[1].s.dodge==200,'native proc enters the numeric effect pipeline')
check(item.meta.effects[1].chance==.8 and item.meta.effects[1].icd==10,'verified Rune Strike mechanic retains probability and ICD')
check(#item.meta.effectBounds==0,'known proc is not simultaneously counted as a separate unknown bound')
local c={own=true,modelEnabled=true,activeProfile='BTANK',class='DEATHKNIGHT',level=80,faction=1,skills={},talents={},colors={},gemCounts={},
 equipped={[18]=item.link},actualItems={[18]={item=item,gems={},s={}}},totals={sta=3000,armor=23000,def=700,dodge=400,parry=400,str=300,agi=200},runeStrikeRate=.2}
local p=A.byID.BTANK
local probability=(10+(1-math.exp(-.8*.2*(20-10)))/(.8*.2))/(10+1/(.8*.2))
near(A:RefreshingProcUptime(20,10,.8,.2),probability,'renewal uptime matches independent analytical expression')
check(probability>0 and probability<1,'refreshable proc is neither zero nor blindly forced to full uptime')
local active=A.CopyStats(c.totals);active.dodge=active.dodge+200
local empty=A:EmptyEffectContext(c)
local expected=(1-probability)*A:Utility(c.totals,p,empty)+probability*A:Utility(active,p,empty)-A:Utility(c.totals,p,empty)
local score=A:Score(item,p,c)
check(score and score>0,'BDK proc-only sigil receives a positive Stat score')
near(score,expected,'sigil score applies diminishing returns before averaging states')
local removed=A:EffectContext(c,nil,18)
near(A:Utility(c.totals,p,removed),A:Utility(c.totals,p,empty),'removing the sigil removes its effect')
near(A:EffectUptime(item.meta.effects[1],A.byID.UH,c),0,'a DPS reference does not pretend to be tanking Rune Strikes')
near(A:RefreshingProcUptime(20,10,.8,0),0,'no eligible casts means no proc value')
c.runeStrikeRate=nil
check(A:RuneStrikeRate(p,c)>0 and A:RuneStrikeRate(p,c)<=1/3.5,'reference opportunity rate is bounded by weapon swings')
local stacked=A:Item('item:988813:0:0:0:0:0:0:0:80')
check(stacked.meta.effects[1].maxStacks==5,'stacking Rune Strike sigil enters the numeric pipeline')
c.runeStrikeRate=.2
local distribution=A:EffectDistribution(stacked.meta.effects[1],p,c)
local sum,expectedValue=0,0
for _,outcome in ipairs(distribution) do
 sum=sum+outcome.probability
 local stats=A.CopyStats(c.totals);A:AddStats(stats,outcome.s)
 expectedValue=expectedValue+outcome.probability*A:Utility(stats,p,empty)
end
near(sum,1,'all six stack probabilities sum to one')
check(A:Score(stacked,p,c)>0,'Bone Gryphon-style stat-only stacking relic cannot remain zero')
near(A:Score(stacked,p,c),expectedValue-A:Utility(c.totals,p,empty),'stack relic applies avoidance DR in each stack state')
local short=A:Item('item:988814:0:0:0:0:0:0:0:80')
check(short.meta.effects[1].chance==1 and short.meta.effects[1].icd==0,'guaranteed short Rune Strike dodge has no invented cooldown')
near(A:EffectUptime(short.meta.effects[1],p,c),1-math.exp(-.2*5),'guaranteed short buff uses the refresh probability')
check(A:Score(short,p,c)>0,'Deflection-style Rune Strike relic has a numeric contribution')
SIGIL_MEASUREMENT={stat=score,uptime=probability,activeDodge=200,icd=10,duration=20,chance=.8}
-- Turn on the production cooperative branch with a deterministic clock. Use
-- the actual item-tooltip path; only the profiler clock is simulated.
A.context=c;A.advice={};A:PrepareSettings()
GetInventoryItemLink=function(_,slot) return c.equipped[slot] end
local clock=0
debugprofilestop=function() clock=clock+.05;return clock end
local originalScore=A.Score
function A:Score(...)
 for i=1,80 do self:TooltipWorkYield() end
 return originalScore(self,...)
end
GameTooltip:Hide();GameTooltip:SetInventoryItem('player',18)
local before=A.tooltipWorkStats.queued
GameTooltip:Show()
check(A:TooltipWorkPending()>0 and A.tooltipWorkStats.queued>before,'visible native tooltip queues enhancement work')
check(GameTooltip:NumLines()==1,'cold tooltip opens with native content before outfit optimization')
local frames=0
while A:TooltipWorkPending()>0 and frames<20000 do
 frames=frames+1;A.tooltipWorkFrame:Fire('OnUpdate',.016)
end
check(frames<20000 and not A.lastTooltipWorkError,'queued real tooltip work completes without an error: '..tostring(A.lastTooltipWorkError)..' frames '..frames)
check(TooltipText(GameTooltip):find('Blood (Tank)',1,true),'completed asynchronous tooltip publishes BDK rows')
check(A.tooltipWorkStats.yields>0,'outfit/gem search yields instead of blocking the mouseover event')
check(A.tooltipWorkStats.maxQueue<=16,'pending render work has a fixed capacity')
-- Canceled work must never append an old item's score to a different tip.
A:CancelTooltipWork();GameTooltip:ClearLines();GameTooltip.link=item.link;GameTooltip:AddLine('Old native')
A:DrawMain(GameTooltip)
GameTooltip:ClearLines();GameTooltip.link='item:988812:0:0:0:0:0:0:0:80';GameTooltip:AddLine('New native')
A:DrawMain(GameTooltip)
while A:TooltipWorkPending()>0 and frames<40000 do frames=frames+1;A.tooltipWorkFrame:Fire('OnUpdate',.016) end
check(not A.lastTooltipWorkError and GameTooltip.gearLensLink==GameTooltip.link,'recycled tooltip cannot publish an obsolete link')
A:DrawMain(GameTooltip);GameTooltip:Hide();A.tooltipWorkFrame:Fire('OnUpdate',.016)
check(not GameTooltip:IsShown(),'background result never reopens a hidden tooltip')
A:CancelTooltipWork();A.Score=originalScore;debugprofilestop=nil
return n
