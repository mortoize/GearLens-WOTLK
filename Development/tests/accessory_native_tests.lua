local _,A=...
local checks=0
local function check(value,why) checks=checks+1;assert(value,why) end
local function link(id) return 'item:'..id..':0:0:0:0:0:0:0:80' end
GetLocale=function() return 'enUS' end
GetTime=function() return 100 end
time=function() return 1900000000 end
UnitGUID=function(unit) if unit=='player' then return 'AccessorySelf' end end
GetActiveTalentGroup=function() return 1 end
local locations={}
GetAuctionItemSubClasses=function(class)
 if class==1 then return 'Axes','Two-Handed Axes','Bows','Guns','Maces','Two-Handed Maces','Polearms','Swords','Two-Handed Swords','Staves','Fist Weapons','Miscellaneous','Daggers','Thrown','Crossbows','Wands','Fishing Poles' end
 return 'Miscellaneous','Cloth','Leather','Mail','Plate','Shields','Librams','Idols','Totems','Sigils'
end
GetItemInfo=function(value)
 local id=tonumber((value or ''):match('item:(%d+)'));if not locations[id] then return end
 return 'Native profession accessory',value,4,200,75,'Trade Goods','Other',1,locations[id]
end
GetItemStats=function() return {ITEM_MOD_STAMINA_SHORT=75,ITEM_MOD_AGILITY_SHORT=40,ITEM_MOD_INTELLECT_SHORT=40,ITEM_MOD_SPELL_POWER_SHORT=75} end
local create=CreateFrame
CreateFrame=function(kind,name,...)
 local f=create(kind,name,...)
 if name=='ElvUI_GearLensItemReader' then
  f.SetHyperlink=function(self,value)
   self:ClearLines();self:AddLine('Native profession accessory');self:AddLine('Item Level 200')
   self:AddLine('Equip: Increases the effect that healing and mana potions have on the wearer by 40%.')
  end
 end
 return f
end
locations[990801]='INVTYPE_TRINKET'
local c={guid='AccessorySelf',class='DRUID',level=80,own=true,skills={[1]=450},equipped={[13]=link(990801)},talents={},activeProfile='BEAR'}
A:ReadGearContext(c)
if ACCESSORY_REPRO_ONLY then
 check(c.unknownEnhancements and not A:AdviceAvailable(c),'Released rejection did not reproduce')
 return checks
end
local item=c.actualItems[13] and c.actualItems[13].item
check(item and item.meta.inv==12 and item.meta.sub==0,'Trade Goods trinket not classified by its equip location')
check(not c.unknownEnhancements and #c.enhancementIssues==0,'Readable accessory blocks raw gear')
check(c.unknownEffects,'Unmodeled potion effect lost its partial status')
check(A:AdviceAvailable(c),'Known raw accessory blocks enhancement advice')
local plan,status=A:BuildCapAdvice(c)
check(plan and plan.actualItems[13] and status.partial,'Full-set plan missing or claims complete effect modeling')
local I=A.inspect
I.GuildStore=function() return nil end
I.metricTemp={};I.professionTemp={}
I:SetProfessions('AccessorySelf',{[171]=450},'local-regression')
local count=0
-- Exercise real ContextFromRecord, GLS math and InspectData publication for
-- every approved class/profile. Missing effect timing remains partial.
for _,p in ipairs(A.profiles) do
 local points={0,0,0};local tab
 -- Profile identifiers are not a native talent tree; use the class map below.
 local tabs={ARMS=1,FURY=2,PROTWAR=3,HOLYPAL=1,PROTPAL=2,RET=3,BM=1,MM=2,SV=3,ASSA=1,COMBAT=2,SUB=3,DISC=1,HOLYPR=2,SHADOW=3,BTANK=1,BDPS=1,FTANK=2,FDPS=2,UH=3,ELE=1,ENH=2,RESTOSH=3,ARCANE=1,FIRE=2,FROSTM=3,AFF=1,DEMO=2,DESTRO=3,BALANCE=1,CAT=2,BEAR=2,RESTODR=3}
 tab=tabs[p.id];check(tab~=nil,'Missing native tree mapping');points[tab]=51
 local r={guid='AccessorySelf',name='AccessorySelf',class=p.class,level=80,race='Human',faction='Alliance',activeGroup=1,
  equipment={[13]=link(990801)},gems={},points=points,pointsText=table.concat(points,'/'),specIndex=tab,ranks=';',gear='13=990801:0:0:0:0:0:0:0:80,0,0,0,0',stamp=1900000000,gearComplete=true,talentsComplete=true}
 I.player=r;A.context={skills={[1]=450}};A:Settings().advice.profile=p.id;A:ClearCharacterScoreCache()
 local metric,state=A:CharacterScore('player');local shared=I:GetMetric('player','GearLensScore')
 check(metric and metric.value>=0 and metric.profile==p.id and metric.partial,'Missing/calculation-mismatched partial GLS: '..p.id)
 check(shared and shared.snapshot==I:Fingerprint(r) and shared.value==metric.value and shared.partial,'Shared GLS not published: '..p.id)
 count=count+1
end
check(count==33,'Approved profile count changed')
-- Location fallback must not manufacture a proficiency for unresolved body,
-- weapon, or relic subclasses, or turn a missing native item into a zero.
for n,location in ipairs({'INVTYPE_CHEST','INVTYPE_WEAPON','INVTYPE_RELIC'}) do
 locations[990810+n]=location
 check(A:Item(link(990810+n))==nil,'Unknown proficiency was guessed: '..location)
end
for n,location in ipairs({'INVTYPE_NECK','INVTYPE_FINGER','INVTYPE_HOLDABLE'}) do
 locations[990820+n]=location
 local x=A:Item(link(990820+n));check(x and x.meta.sub==0,'Accessory equip location failed: '..location)
end
check(A:Item(link(999999))==nil,'Missing native data became an item')
return checks
