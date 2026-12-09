local _,A=...
local n=0
local function check(v,msg) n=n+1;assert(v,msg or ("revision check "..n)) end
local function near(a,b) check(math.abs(a-b)<0.0001,tostring(a).." ~= "..tostring(b)) end
local function link(id,e,a,b,c) return "item:"..id..":"..(e or 0)..":"..(a or 0)..":"..(b or 0)..":"..(c or 0)..":0:0:0:80" end
local function item(id) return assert(A:Item(link(id))) end
local function fixture(id,inv,s,extra)
    local m={c=4,sub=0,inv=inv,mask=4294967295,faction=0,level=80,limit=0,unique=false,set=0,special=false,s=s,sockets={},bonus={},q=4}
    for k,v in pairs(extra or {}) do m[k]=v end
    A.items[id]=m;return item(id)
end
local function context(id)
    return {own=true,modelEnabled=true,class=A.byID[id].class,activeProfile=id,level=80,faction=1,skills={},
        actualItems={},equipped={},colors={},gemCounts={},talents={},totals={},raidSpellHit=0,raidHaste=1}
end
local function text(t)
    local rows={}
    for i=1,t:NumLines() do for _,side in ipairs({"Left","Right"}) do
        local r=_G[t:GetName().."Text"..side..i]
        if r and r:IsShown() and r:GetText() then rows[#rows+1]=r:GetText() end
    end end
    return table.concat(rows,"\n")
end

-- Native/addon lines appended between the early item hook and inventory hook.
local t=CreateFrame("GameTooltip","GearLensLayoutRegression")
t:AddLine("Native item title")
A:SetBlock(t,{{left="Spec",right="123"},"Earlier single-column row"})
t:AddLine("Another addon's price")
local lines={{left="Spec",right="123"},"Gem 1: OK","Gem 2: OK","Gem 3: OK","Enchant: OK"}
_G[t:GetName().."TextRight2"]:Hide()
A:SetBlock(t,lines)
check(_G[t:GetName().."TextRight2"]:IsShown(),"reused hidden score column must be shown")
check(_G[t:GetName().."TextLeft4"]:GetText()=="Another addon's price","appended native/addon row preserved")
check(text(t):find("Gem 3: OK",1,true) and text(t):find("Enchant: OK",1,true),"three sockets and enchant all visible")
local count=t:NumLines()
for i=1,20 do A:SetBlock(t,lines) end
check(t:NumLines()==count,"one owned block; repeated redraw does not grow")
A:SetBlock(t,{lines[1]});check(not text(t):find("Gem 1",1,true),"shorter content removes old advice")
A:SetBlock(t,lines);check(t:NumLines()==count,"empty owned rows reused")
A:HideBlock(t);check(text(t):find("Another addon's price",1,true) and not text(t):find("Spec",1,true),"hide only our rows")

-- Meta policy: valid current alternatives are preserved; activation is global.
local druid=context("RESTODR")
local helm=fixture(992001,1,{sp=100},{sub=2,sockets={1,2}})
druid.actualItems[1]={item=helm,gems={41333,40113},s={}}
druid.colors={[2]=3,[3]=0,[4]=0}
check(A:MetaChoices(A.byID.RESTODR,druid,1)[1]==41333,"active Ember is valid for Restoration; do not force Insightful")
local resto=A:BestGemPlan(helm,A.byID.RESTODR,druid,1,{sp=2000})
check(resto.ids[1]==41333,"planner preserves the accepted active meta")
local empty=context("RESTODR")
check(A:MetaChoices(A.byID.RESTODR,empty,1)[1]==41401 and #A:MetaChoices(A.byID.RESTODR,empty,1)==1,"empty healer helm uses mana-proc guide default, not flat-SP competition")
local hp=context("HOLYPR");hp.actualItems[1]={item=helm,gems={41376},s={}};hp.colors={[2]=2}
check(A:MetaChoices(A.byID.HOLYPR,hp,1)[1]==41376,"Holy Priest Revitalizing alternative preserved")
check(A:MetaApproved(41396,A.byID.PROTWAR) and not A:MetaApproved(41396,A.byID.BTANK),"block meta is a shield-tank alternative")
local shadow=context("SHADOW")
local h=fixture(992002,1,{sp=100},{sub=1,sockets={1}})
local ring=fixture(992003,11,{sp=50},{sockets={8}})
shadow.actualItems[1]={item=h,gems={41285},s={}}
shadow.actualItems[11]={item=ring,gems={40133},s={}}
shadow.colors={[2]=2,[4]=2};shadow.gemCounts={[40133]=2}
local plan=A:BestGemPlan(ring,A.byID.SHADOW,shadow,11,{sp=2000})
check(plan.meta==1 and A.HasFlag(A.gemInfo[plan.ids[1]].color,8),"ordinary gem cannot turn off Chaotic for a small SP gain")
check(not A:MetaActive(41333,{[2]=2}) and A:MetaActive(41333,{[2]=3}),"Ember needs three reds")
check(not A:MetaActive(41376,{[2]=1}) and A:MetaActive(41376,{[2]=2}),"Revitalizing needs two reds")
local c=context("BTANK");c.colors={[2]=1,[4]=2}
local wrong=A:GemStats(helm,{40119,41380},c,1)
check(not wrong.armorPct,"meta effects cannot apply from an ordinary socket")

-- A meta needing two colours on different items must be planned as a group.
local function gearContext(id,pieces,base)
    local c=context(id);c.totals=A.CopyStats(base)
    for slot,piece in pairs(pieces) do
        c.actualItems[slot]={item=piece.item,gems=piece.gems,s={}}
        c.equipped[slot]=piece.item.link;A:GemColors(piece.gems,c.colors)
        for _,gem in pairs(piece.gems) do c.gemCounts[gem]=(c.gemCounts[gem] or 0)+1 end
    end
    c.readingGear=true
    for slot,actual in pairs(c.actualItems) do
        actual.s=A:ModelItemStats(actual.item,slot)
        local gems=A:GemStats(actual.item,actual.gems,c,slot)
        A:AddStats(actual.s,gems);A:AddStats(c.totals,actual.s)
    end
    c.readingGear=nil;return c
end
local blueZero=gearContext("SHADOW",{
    [1]={item=h,gems={41285}},[11]={item=ring,gems={40113}},[12]={item=ring,gems={40113}},
},{hit=600,sp=2000})
check(not A:MetaActive(41285,blueZero.colors),"Chaotic initially has no blue support")
A:EnsureSlotAdvice(12,blueZero)
check(A:MetaActive(41285,blueZero.capAdviceFinal.colors),"two separate recommended gem changes activate Chaotic together")
check(blueZero.advice[11] and #blueZero.advice[11].gems>0 and blueZero.advice[12] and #blueZero.advice[12].gems>0,"both supporting items get a named change")
check((blueZero.colors[4] or 0)==0 and blueZero.actualItems[11].gems[1]==40113,"advice plan does not modify actual equipment data")
near(blueZero.capAdviceFinal.totals.hit,600)
local bracer=fixture(992020,9,{sta=50},{sockets={8}})
local twoRings=fixture(992021,11,{sta=50},{sockets={8}})
local under=gearContext("BTANK",{
    [9]={item=bracer,gems={40119}},[11]={item=twoRings,gems={40119}},[12]={item=twoRings,gems={40119}},
},{sta=2500,def=650,armor=20000})
A:EnsureSlotAdvice(12,under)
check(A:TankMetrics(under.capAdviceFinal.totals,A.byID.BTANK,under.capAdviceFinal).crit<0.00001,"shared defense plan reaches crit immunity")
check(#under.advice[12].gems==0,"after defense is supplied elsewhere the last stamina gem remains OK")
near(under.totals.def,650)

-- Alt scale order must be monotone and must omit unusable classes.
local ref={own=false,modelEnabled=true,level=80,skills={},equipped={}}
local filters={mode="all",classes={},specs={}}
local cloth=fixture(992004,5,{sp=180,int=100,haste=80,crit=80,sta=100,armor=300},{sub=1})
local rows=A:ClassRows(cloth,ref,filters)
check(rows[1].p.role~="TANK","caster cloth should not lead with an arbitrary tank score scale")
for i=2,#rows do check(rows[i-1].fit>=rows[i].fit,"descending cross-spec usefulness") end
check(A.rankLabels[1]=="BiS" and A.rankLabels[2]=="Alternatív BiS" and A.rankLabels[3]=="Pre-BiS","readable separate rank labels")
local plate=fixture(992005,5,{sta=200,def=100,dodge=100,parry=100,armor=3000,str=50},{sub=4})
rows=A:ClassRows(plate,ref,filters)
check(rows[1].p.role=="TANK","defensive plate leads with a tank profile")
for _,r in ipairs(rows) do check(r.class=="WARRIOR" or r.class=="PALADIN" or r.class=="DEATHKNIGHT","cannot wear plate: omitted") end
local wand=fixture(992006,26,{sp=50,int=20},{c=2,sub=19})
for _,r in ipairs(A:ClassRows(wand,ref,filters)) do check(r.class=="MAGE" or r.class=="PRIEST" or r.class=="WARLOCK","cannot use wands: omitted") end

-- End-to-end three-socket item: all OK text stays in the same left region.
local three=fixture(992007,5,{sta=100,def=100,armor=2000},{sub=4,sockets={8,8,8}})
c=context("BTANK");c.totals={sta=2500,def=800,armor=20000}
local worn=A:Item(link(three.id,3297));c.equipped[5]=worn.link
c.actualItems[5]={item=worn,gems={40119,40119,40119},s=A:ModelItemStats(worn,5)}
c.colors={[4]=3};c.gemCounts={[40119]=3}
local gs=A:GemStats(worn,c.actualItems[5].gems,c,5)
A:AddStats(c.actualItems[5].s,gs);A:AddStats(c.actualItems[5].s,A:EnhancementStats(3297));A:AddStats(c.totals,c.actualItems[5].s)
A.context=c;A.advice={};MOCK_EQUIPPED={[5]=worn.link};SetModifiers(false,false)
GameTooltip:SetInventoryItem("player",5);GameTooltip:Show()
local visible=text(GameTooltip)
for i=1,3 do check(visible:find("Gem "..i..": OK",1,true),"all three gem statuses visible") end
check(visible:find("Enchant: OK",1,true),"correct enchant OK visible after three gems")
check(not visible:find("Shift:",1,true) and not visible:find("Alt:",1,true),"repeated helper removed")
for i=1,10 do A:DrawMain(GameTooltip) end
local _,occurrences=text(GameTooltip):gsub("Enchant: OK","")
check(occurrences==1,"one enchant status after repeated inventory/tooltip refresh")

-- Player DK vs inspected MM Hunter: all calculations must use the target.
local saved={}
for _,key in ipairs({"UnitClass","UnitGUID","UnitName","UnitLevel","UnitFactionGroup","UnitRace","GetInventoryItemLink",
    "GetTalentTabInfo","GetNumTalents","GetTalentInfo","GetActiveTalentGroup","GetCombatRating","GetItemGem","InspectFrame"}) do saved[key]=_G[key] end
local targetGUID="Hunter-GUID-1"
local hunterChest=fixture(992010,5,{agi=100,ap=160,hit=100,crit=80,armor=2000},{sub=3,mask=4,sockets={8,8,8}})
local hunterHead=fixture(992011,1,{agi=80,ap=80},{sub=3,mask=4,sockets={1,2}})
local hunterRing=fixture(992012,11,{agi=30},{mask=4})
local playerGear={[5]=link(51305),[16]=link(50730,3847)}
local targetGear={[5]=link(hunterChest.id,3832,500001,500002,500003),
    [1]=link(hunterHead.id,0,500004,500005),[11]=link(hunterRing.id,3791)}
local targetGems={[targetGear[5]]={40119,40119,40119},[targetGear[1]]={41398,49110}}
UnitClass=function(unit) if unit=="target" then return "Hunter","HUNTER" end;return "Death Knight","DEATHKNIGHT" end
UnitGUID=function(unit) return unit=="target" and targetGUID or unit=="other" and "Other-GUID" or unit=="player" and "Player-DK" end
UnitName=function(unit) return unit=="target" and "HunterInspect" or "PlayerDK" end
UnitLevel=function() return 80 end;UnitFactionGroup=function() return "Horde" end
UnitRace=function(unit) return unit=="target" and "Orc" or "Human",unit=="target" and "Orc" or "Human" end
GetInventoryItemLink=function(unit,slot) return (unit=="target" and targetGear or playerGear)[slot] end
GetItemGem=function(ln,index) local id=(targetGems[ln] or {})[index];return id and "Gem",id and link(id) end
local fa=A.talentLocations.HUNTER.focusedAim
GetActiveTalentGroup=function(inspect) return inspect and 2 or 1 end
GetNumTalents=function(tab,inspect) return inspect and (tab==fa[1] and 2 or 1) or 0 end
GetTalentInfo=function(tab,index,inspect,pet,group)
    check(inspect and group==2,"inspect talent API uses target active group")
    if tab==fa[1] and index==1 then return "Focused Aim",nil,fa[2],fa[3],3 end
    return "Other",nil,11,4,tab==2 and 54 or 7
end
GetTalentTabInfo=function(tab,inspect,pet,group)
    if inspect then check(group==2,"inspect tree points use target active group");return ({"Beast Mastery","Marksmanship","Survival"})[tab],nil,tab==2 and 57 or 7 end
    return "Blood",nil,tab==1 and 71 or 0
end
local playerRatingCalls=0
GetCombatRating=function() playerRatingCalls=playerRatingCalls+1;return 900 end
InspectFrame=CreateFrame("Frame","InspectFrame");InspectFrame.unit="target";InspectFrame:Show();A:HookInspectFrame()
A:Settings().advice.profile="BTANK";A:RefreshContext()
local playerContext=A.context;playerContext.skills[7]=450;playerContext.skills[4]=450
NotifyInspect("target")
GameTooltip:SetInventoryItem("target",5)
check(text(GameTooltip):find("talentadat betöltés",1,true) and not text(GameTooltip):find("Blood",1,true),"pending inspect never falls back to own spec")
check(text(GameTooltip):find("Hunter / Marksmanship",1,true) and text(GameTooltip):find("~",1,true),"pending talent data still shows the inspected class's stat score estimates")
check(GameTooltip.gearLensContext.totals.hit==100 and not GameTooltip.gearLensContext.activeProfile,"pending scores use target gear without inventing the active spec")
local before=playerRatingCalls
A.inspect.worker:Fire("OnEvent","INSPECT_TALENT_READY")
local inspected=A.inspectCache
check(inspected and inspected.activeProfile=="MM" and inspected.class=="HUNTER","actual inspected Hunter/MM selected")
check(inspected.totals.hit==100 and playerContext.totals.hit==900,"target gear totals, not player combat rating")
check(playerRatingCalls==before,"inspect never calls player-only combat rating API")
near(A:Caps(A.byID.MM,inspected).melee,5*A.rating.meleeHit)
check(next(inspected.skills)==nil and inspected.unknownProfessions,"worn personal enchant cannot confirm a profession or borrow the player's skills")
check(A.context==playerContext,"own context survives inspect")
visible=text(GameTooltip)
check(visible:find("Hunter / Marksmanship",1,true) and not visible:find("Blood",1,true),"inspect score display follows Hunter/MM")
check(visible:find("Gem 3",1,true) and visible:find("Enchant: OK",1,true),"target's three sockets and enchant evaluated")
GameTooltip:SetInventoryItem("target",11)
check(text(GameTooltip):find("Enchant:",1,true) and not text(GameTooltip):find("nem ellenőrizhető",1,true),"personal inspect enchant receives an ordinary actionable check")
GameTooltip:SetInventoryItem("target",5);SetModifiers(true,false)
GameTooltip_ShowCompareItem(GameTooltip,true)
local detail=A.inspectComparisonTip
check(detail.gearLensContext.equipped[detail.gearLensInventorySlot]==targetGear[5] and detail.gearLensCompare.link==targetGear[5],"owned comparison uses inspected equipment")
check(text(A.inspectComparisonTip):find("Marksmanship",1,true) and not text(A.inspectComparisonTip):find("Blood",1,true),"Shift also uses inspected MM profile")
check(text(A.inspectComparisonTip):find("=",1,true),"already worn inspected item compares to inspected baseline")
SetModifiers(false,false)
local button=CreateFrame("Button",nil,InspectFrame);button:SetID(5)
GameTooltip:SetOwner(button,"ANCHOR_RIGHT");GameTooltip:SetHyperlink(targetGear[5])
check(GameTooltip.gearLensContext==inspected and GameTooltip.gearLensWornSlot==5,"inspect hyperlink owner resolves the inspected context and slot")
local nativeInspect=InspectFrame;InspectFrame=nil;A.inspectCache=nil
NotifyInspect("target");A.inspect:Request("target",true);A.inspect:Ready()
check(A:InspectContext("target").activeProfile=="MM","custom inspect works without the Blizzard inspect frame or an instance")
local custom=CreateFrame("Frame");custom.unit="target"
local customSlot=CreateFrame("Button",nil,custom);customSlot:SetID(5)
GameTooltip:SetOwner(customSlot,"ANCHOR_RIGHT");GameTooltip:SetHyperlink(targetGear[5])
check(GameTooltip.gearLensContext.inspected and GameTooltip.gearLensContext.activeProfile=="MM","custom inspector unit property is respected")
InspectFrame=nativeInspect
targetGUID="Hunter-GUID-2"
local changed=A:InspectContext("target")
check(changed.guid==targetGUID and changed.talentsUnknown and not changed.activeProfile,"GUID switch cannot reuse previous talents")
NotifyInspect("other");A.inspect:Ready()
local unrelated,state=A.inspect:GetCharacter("target")
check(state=="M","unrelated inspect result cannot become target talent data")
InspectFrame:Hide();check(not A.inspectCache,"inspect cache cleared on close")
for _,key in ipairs({"UnitClass","UnitGUID","UnitName","UnitLevel","UnitFactionGroup","UnitRace","GetInventoryItemLink",
    "GetTalentTabInfo","GetNumTalents","GetTalentInfo","GetActiveTalentGroup","GetCombatRating","GetItemGem","InspectFrame"}) do _G[key]=saved[key] end
GameTooltip:SetOwner(UIParent,"ANCHOR_NONE");A:Settings().advice.profile="AUTO";MOCK_EQUIPPED={};A:RefreshContext()
return n
