local _,A=...
local n=0
local function check(v,m) n=n+1;assert(v,m) end
local function weapon(enchant,inv,sub)
 local item={id=887711,link='item:887711:'..enchant..':0:0:0:0:0:0:80',enchant=enchant,
  meta={c=2,sub=sub or 6,inv=inv or 17,mask=32,level=80,itemLevel=264,q=4,s={str=150,sta=150,dps=250},sockets={},bonus={},effects={},native=true}}
 local c={own=true,class='DEATHKNIGHT',level=80,activeProfile='BTANK',skills={},colors={},gemCounts={},actualItems={},
  totals={sta=3000,armor=23000,def=800,str=300,agi=200},talents={}}
 local actual={item=item,gems={},s=A:ModelItemStats(item,16)};c.actualItems[16]=actual
 A:AddStats(actual.s,A:EnhancementStats(enchant))
 return item,c
end
IsSpellKnown=function() return false end
local item,c=weapon(3847)
local currentAllowed=A.EnchantAllowed
A.EnchantAllowed=A.OriginalEnchantAllowed
local old=A:OriginalAdviseSlot(16,c)
check(old and old.enchant and old.enchant.id==2670,'0.11.2 exact reproduction: worn Stoneskin becomes Major Agility')
A.EnchantAllowed=currentAllowed
local stats=A:ActualEnchantStats(item,c)
check(stats.defskill==25 and stats.stamPct==0.02,'existing Stoneskin retains both effects when spell lookup is false')
local r=A:AdviseSlot(16,c)
check(r and not r.enchant,'BTANK never swaps valid Stoneskin for Major Agility')
for _,profile in ipairs({'BTANK','FTANK','UTANK'}) do
 if A.byID[profile] then
  c.activeProfile=profile;r=A:AdviseSlot(16,c)
  check(r and not r.enchant,'valid Stoneskin survives every DK tank profile')
 end
end
c.activeProfile='BTANK';item.enchant=0;item.link='item:887711:0:0:0:0:0:0:0:80'
r=A:AdviseSlot(16,c)
check(r and not r.enchant,'unknown application spell does not fall back to generic agility on an empty DK weapon')
IsSpellKnown=function() return true end
r=A:AdviseSlot(16,c)
check(r and r.enchant and r.enchant.id==3847,'known missing 2H tank runeforge offers Stoneskin with modeled effects')
local one,cc=weapon(3883,13,0)
check(A:ActualEnchantStats(one,cc).defskill==13,'one-handed Carapace preserves defense skill')
check(not A:AdviseSlot(16,cc).enchant,'one-handed tank rune is retained')
check(not A:EnchantStats(3847,one,A.byID.BTANK,cc),'two-handed rune cannot leak onto a one-handed weapon')
local domain=A.ParseStatEffectDomain('Equip: Your Rune Strike ability grants 44 dodge rating for 15 sec. Stacks up to 5 times.')
check(domain and #domain.states==6 and domain.states[6].dodge==220,'relic stack domain includes zero through maximum stacks')
check(not domain.cooldown and not domain.chance,'no guessed ICD or proc chance')
check(not A.ParseStatEffectDomain('Use: Increases your strength by 400 and armor by 2000 for 20 sec.'),'mixed effects cannot lose their unparsed armor part')
check(not A.ParseStatEffectDomain('Equip: Heals you for 500 and increases strength by 200 for 10 sec.'),'healing and stat mixture cannot become complete flat effect')
local p=A.byID.FURY
local meta={s={},sockets={},bonus={},effects={},effectBounds={{states={{},{arp=612}}}}}
local pc={level=80,own=false,skills={},totals={},actualItems={[13]={item={meta=meta,enchant=0}}}}
local positive=A:AnalyzeEffectChange({str=10,arp=1300},{str=20,arp=1300},p,pc)
check(positive.valid and positive.states==2,'strength improvement is validated in both ArP proc states')
local ambiguous=A:AnalyzeEffectChange({str=10,arp=1300},{str=0,arp=1320},p,pc)
check(not ambiguous.valid and ambiguous.minGain<0,'cap-crossing ArP trade cannot ignore loss during active proc')
local capped=A:AnalyzeEffectChange({arp=1400},{arp=1420},p,pc)
check(not capped.valid,'fully capped ArP is not an upgrade in any proc state')
local stackMeta={s={},sockets={},bonus={},effects={},effectBounds={domain}}
local sc={level=80,skills={},totals={},actualItems={[18]={item={meta=stackMeta,enchant=0}}}}
local stackResult=A:AnalyzeEffectChange({sta=2500,def=800},{sta=2530,def=800},A.byID.BTANK,sc)
check(stackResult.valid and stackResult.states==6,'tank stamina change checked across all six dodge-stack states')
local set={setName='test set',setRules={{pieces=4,text='(4) Set: Unknown cooldown effect.'}},effects={}}
local outfit={actualItems={[1]={item={meta=set,enchant=0}}}}
local domains,missing=A:EffectDomains(outfit)
check(#missing==0,'inactive four-piece effect does not make one set piece unknown')
for _,slot in ipairs({3,5,7}) do outfit.actualItems[slot]={item={meta=set,enchant=0}} end
domains,missing=A:EffectDomains(outfit)
check(#missing==1 and missing[1].kind=='set','active unknown set effect is reported once per set')
outfit.actualItems[7]=nil;domains,missing=A:EffectDomains(outfit)
check(#missing==0,'losing the threshold deactivates the set without cached-count leakage')
local many={level=80,actualItems={},totals={}}
for i=1,9 do many.actualItems[i]={item={enchant=0,meta={effects={},effectBounds={{states={{},{str=1}}}}}}} end
local limit=A:AnalyzeEffectChange({str=1},{str=2},p,many)
check(not limit.valid and limit.reason=='state-limit','analysis budget is bounded and fails closed')
pc.own=true;pc.liveRatings=true
local calibrated=A:AnalyzeEffectChange({str=10,arp=1300},{str=20,arp=1300},p,pc)
check(calibrated.valid and calibrated.states==3,'live calibration includes negative/zero/positive proc offsets')
check(#meta.effectBounds[1].states==2,'signed baseline analysis never mutates item metadata')
pc.liveRatings=nil;pc.own=false
local independent=A:AnalyzeEffectChange({str=10,arp=1300},{str=20,arp=1300},p,pc)
check(independent.states==2,'another snapshot retains its own uncalibrated state domain')
return n
