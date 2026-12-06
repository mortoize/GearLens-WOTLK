local _,A=...
local n=0
local function check(x,m) n=n+1;assert(x,m) end
local function near(a,b,m) check(math.abs(a-b)<0.00001,m) end
check(A.itemRecords==nil and A.items==nil,"runtime must not retain an equipment catalog")
local function metadata(lines,inv)
 local m={effects={},s={},sockets={},bonus={},special=false,unknownEffects=false,set=0,inv=inv or 12}
 A:ReadNativeEffects(m,lines);return m
end
GetLocale=function() return "enUS" end
local flat=metadata({"Equip: Increases attack power by 100."})
check(not flat.special and not flat.unknownEffects,"flat native equip stats are not unknown procs")
local proc=metadata({"Equip: Your melee and ranged attacks have a chance to increase your armor penetration rating by 612 for 10 sec."})
check(not proc.unknownEffects and #proc.effectBounds==1 and not proc.effectBounds[1].cooldown,"stat proc has a state domain without fabricating ICD/chance")
local relic=metadata({"Equip: Your Obliterate ability grants you 200 Strength for 20 sec."},28)
check(not relic.unknownEffects and #relic.effectBounds==1,"native stat relic has an explicit active/inactive domain")
check(metadata({},28).unknownEffects,"incomplete relic tooltip cannot become complete")
check(metadata({"(2) Set: Increases damage by 5%."}).unknownEffects,"unmodeled set effects are partial")
local active=metadata({"Use: Increases your attack power by 1200 for 20 sec. (2 Min Cooldown)"})
check(#active.effects==1 and not active.unknownEffects,"native amount, duration and cooldown define an on-use effect")
check(active.effects[1].s.ap==1200 and active.effects[1].cooldown==120,"on-use has no equipment ID lookup")
local noCD=metadata({"Use: Increases your attack power by 1200 for 20 sec."});check(#noCD.effectBounds==1 and not noCD.effectBounds[1].cooldown,"missing cooldown stays unknown while bounds remain evaluable")
check(metadata({"Use: Increases your attack power by up to 1200 for 20 sec. (2 Min Cooldown)"}).unknownEffects,"complex conditional buff is not a simple stat buff")
check(metadata({"Use: Increases your strength by 400 and armor by 2000 for 20 sec. (2 Min Cooldown)"}).unknownEffects,"multi-effect on-use cannot silently lose its second effect")
check(metadata({"Equip: Restores 12 mana per 5 sec."}).s.mp5==12,"native permanent mana regen is read without a proc assumption")
check(flat.s.ap==100,"native flat equip text supplements GetItemStats without doubling it")
local socket=metadata({"Socket Bonus: +5 Spell Power"});near(socket.bonus.sp,5,"socket bonus comes from native text")
local badsocket=metadata({"Socket Bonus: Movement speed"});check(badsocket.unknownEnhancements,"unknown socket effect is incomplete")
GetLocale=function() return "deDE" end
ITEM_SPELL_TRIGGER_ONEQUIP="Anlegen:"
check(metadata({"Anlegen: Komplexer Effekt"}).unknownEffects,"unsupported language fails explicitly")
ITEM_SPELL_TRIGGER_ONEQUIP=nil;GetLocale=function() return "enUS" end
local p=A.byID.FURY
local c={level=80,own=false,skills={},equipped={},actualItems={}}
local e={meta=active,id=999999,link="item:999999:0:0:0:0:0:0:0:80"}
c.actualItems[13]={item=e}
local empty=A:EmptyEffectContext(c)
local expected=A:Utility({},p,empty)*(5/6)+A:Utility({ap=1200},p,empty)/6
near(A:Utility({},p,c),expected,"on-use contribution is included rather than canceled")
near(A:Utility({},p,A:EffectContext(c,nil,13)),A:Utility({},p,empty),"removing the trinket also removes its proc")
near(A:Utility({},p,A:EffectContext(c,e,13)),expected,"candidate effect is included exactly once")
local arp=metadata({"Use: Increases your armor penetration rating by 600 for 20 sec. (2 Min Cooldown)"})
local ae={meta=arp};c.actualItems[13]={item=ae}
local raw={arp=1200}
expected=A:Utility(raw,p,empty)*5/6+A:Utility({arp=1800},p,empty)/6
near(A:Utility(raw,p,c),expected,"ArP cap is applied inside each active/inactive state")
near(A:Utility(raw,p,empty),A:Utility(raw,p,{level=80,arpProc=612}),"obsolete item-ID ArP soft cap cannot penalize raw stats")
c.actualItems[14]={item=e}
local baseline=A:Utility(raw,p,empty)
check(A:Utility(raw,p,c)>baseline,"two effect sources both contribute")
check(not A:AdviceReady({own=true,level=80,unknownEffects=true}),"unknown effects block definite gem recommendations")
check(not A:AdviceReady({own=true,level=80,estimatedEffects=true}),"timing estimates block definite gem recommendations")
check(A:AdviseSlot(11,{activeProfile="FURY",actualItems={[11]={professionUnknown=true}}})==nil,"unverified personal profession blocks that slot's recommendation")
check(A.characterFormulaVersion==5,"old numerical GLS model is invalidated")
-- Exercise real native API path using arbitrary IDs absent from every reference list.
GetAuctionItemSubClasses=function(class) return "Miscellaneous","Cloth","Leather","Mail","Plate","Shields","Librams","Idols","Totems","Sigils" end
GetItemInfo=function(link) return "Native Item",link,4,264,80,"Armor","Miscellaneous",1,"INVTYPE_TRINKET" end
GetItemStats=function() return {ITEM_MOD_ATTACK_POWER_SHORT=100,ITEM_MOD_STAMINA_SHORT=40} end
local originalCreate=CreateFrame
CreateFrame=function(kind,name,...)
 local f=originalCreate(kind,name,...)
 if name=="ElvUI_GearLensItemReader" then
  local set=f.SetHyperlink
  f.SetHyperlink=function(self,link) set(self,link);self:AddLine("Item Level 264");self:AddLine("Use: Increases your attack power by 1200 for 20 sec. (2 Min Cooldown)") end
 end
 return f
end
local item=A:Item("item:991234:0:0:0:0:0:0:0:80")
check(item and item.meta.native and item.meta.s.ap==100,"all items resolve through native APIs")
check(#item.meta.effects==1,"native reader passes actual tooltip effects to the model")
for i=1,70 do check(A:Item("item:"..(991234+i)..":0:0:0:0:0:0:0:80")~=nil,"native cache stress") end
local size,capacity=A:ItemCacheInfo();check(size==32 and capacity==32,"native cache remains bounded")
local equipped={own=false,level=80,class="WARRIOR",skills={},equipped={[13]=item.link}}
A:ReadGearContext(equipped)
check(not equipped.unknownEnhancements,"native origin alone does not mean incomplete stats")
check(equipped.estimatedEffects and not equipped.unknownEffects,"known on-use remains explicitly estimated")
check(A:CharacterValue(equipped,p)>A:Utility(equipped.totals,p,A:EmptyEffectContext(equipped)),"character score includes its on-use effects")
local withEnchant=item.link:gsub("item:991234:0:","item:991234:3789:")
equipped.equipped[13]=withEnchant;A:ReadGearContext(equipped)
check(equipped.unknownEffects,"unmodeled Berserking cannot be published as a complete native loadout")
local gemEffect
for effect,id in pairs(A.gemEnchantIDs) do if id==41398 then gemEffect=effect;break end end
check(gemEffect~=nil,"meta test uses real enhancement facts")
equipped.equipped[13]="item:991234:0:"..gemEffect..":0:0:0:0:0:80";A:ReadGearContext(equipped)
check(equipped.unknownEffects,"missing meta secondary effect cannot be declared complete")
-- Exercise the real service invalidator, including both storage tiers.
local I=A.inspect
local oldGet,oldStore,oldResolve,oldEmit=I.GetCharacter,I.GuildStore,I.Resolve,I.Emit
local oldDB=ElvUI_InspectDataDB
local r={guid="NativeAudit"};local store={NativeAudit=true};local events=0
I.GetCharacter=function() return r,"U" end
I.GuildStore=function() return store end
I.Resolve=function() return r.guid,nil end
I.Emit=function(_,event,id) check(event=="METRIC" and id==r.guid,"invalidation notification identity");events=events+1 end
ElvUI_InspectDataDB={metrics={GearLensScore={[r.guid]="obsolete"},GearScore={[r.guid]="preserve"}}}
I.metricTemp={GearLensScore={[r.guid]="temporary"}}
check(I:ClearMetric("target","GearLensScore"),"invalidates obsolete GLS")
check(not I.metricTemp.GearLensScore[r.guid] and not ElvUI_InspectDataDB.metrics.GearLensScore[r.guid],"both storage tiers are invalidated")
check(ElvUI_InspectDataDB.metrics.GearScore[r.guid]=="preserve","GLS invalidation preserves GS")
check(not I:ClearMetric("target","GearLensScore") and events==1,"identical invalidation does not churn callbacks")
check(not I:ClearMetric("target","invalid provider"),"invalid provider names cannot mutate metrics")
I.preparingMetrics=true;I.metricTemp.GearLensScore[r.guid]="temporary"
check(I:ClearMetric("target","GearLensScore") and events==1,"provider-phase invalidation defers to ordinary consumers")
I.preparingMetrics=nil
local oldFingerprint,oldContext=I.Fingerprint,A.ContextFromRecord
I.Fingerprint=function() return "native-fixture" end
r.stamp=1900000000;r.class="WARRIOR";r.level=80
local fake={activeProfile="FURY",level=80,own=false,skills={},actualItems={},totals={},unknownEffects=true}
local calculations=0
A.ContextFromRecord=function() calculations=calculations+1;return fake end
check(I:SetMetric("target","GearLensScore",{value=9999,version=3,profile="FURY",snapshot="native-fixture",signature="old",partial=false}),"old model test metric stored")
local result,_,why=A:CharacterScore("target")
check(not result and why,"pure unmodeled effects return unknown, never a complete zero")
check(not I:GetMetric("target","GearLensScore"),"old complete model metric cannot survive a failed new calculation")
check(ElvUI_InspectDataDB.metrics.GearScore[r.guid]=="preserve","failed GLS recalculation still preserves GS")
fake.unknownEffects=false;fake.estimatedEffects=true;fake.totals={}
result=A:CharacterScore("target")
check(not result,"pure bounded effects without an expected-value model cannot publish a zero GLS")
fake.totals={ap=100}
result=A:CharacterScore("target")
check(result and result.partial and result.version==A.characterFormulaVersion,"estimated character score is explicitly partial")
local before=calculations;A:CharacterScore("target")
check(calculations==before,"identical partial reads reuse bounded calculation work")
local originalClock=GetTime;local extraTime=3
GetTime=function()return (originalClock and originalClock()or 0)+extraTime end
A:CharacterScore("target")
check(calculations==before+1,"partial native data retries after the bounded interval")
local reentrant=0
I.Emit=function(_,event,id)
 reentrant=reentrant+1
 check(reentrant<4,"metric consumer cannot recurse through partial delete/publish loops")
 A:CharacterScore("target")
end
extraTime=6;fake.totals={ap=200};result=A:CharacterScore("target")
check(result and result.partial and reentrant==1,"partial metric changes converge after a consumer rereads them")
I.Fingerprint,A.ContextFromRecord=oldFingerprint,oldContext
I.GetCharacter,I.GuildStore,I.Resolve,I.Emit=oldGet,oldStore,oldResolve,oldEmit
ElvUI_InspectDataDB=oldDB;I.metricTemp=nil;GetTime=originalClock
return n
