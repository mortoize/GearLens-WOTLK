local _,A=...
local n=0
local function check(value,message) n=n+1;assert(value,message) end
local saved={}
for _,key in ipairs({"GetItemInfo","GetItemStats","GetAuctionItemSubClasses","EMPTY_SOCKET_RED",
    "ITEM_CLASSES_ALLOWED","ITEM_UNIQUE_EQUIPPABLE","UnitLevel","DPS_TEMPLATE"}) do saved[key]=_G[key] end
local fixtures={}
local function fixture(id,location,kind,stats,level,quality)
    fixtures[id]={location=location,kind=kind,stats=stats,level=level or 200,quality=quality or 4}
    return "item:"..id..":0:0:0:0:0:0:0:80"
end
GetAuctionItemSubClasses=function(class)
    if class==1 then return "Axes","Two-Handed Axes","Bows","Guns","Maces","Two-Handed Maces",
        "Polearms","Swords","Two-Handed Swords","Staves","Fist Weapons","Miscellaneous","Daggers",
        "Thrown","Crossbows","Wands","Fishing Poles" end
    return "Miscellaneous","Cloth","Leather","Mail","Plate","Shields","Librams","Idols","Totems","Sigils"
end
local ready=true
GetItemInfo=function(link)
    local id=tonumber((link or ""):match("item:(%d+)"));local row=fixtures[id]
    if not row then return saved.GetItemInfo(link) end
    if not ready then return end
    return "Live "..id,link,row.quality,row.level,10,"Equipment",row.kind,1,row.location
end
GetItemStats=function(link)
    local row=fixtures[tonumber(link:match("item:(%d+)"))]
    if not row then return end
    local stats={}
    for key,value in pairs(row.stats) do stats[key]=value end
    local suffix=tonumber(link:match("^item:%d+:0:0:0:0:0:([%-]?%d+)"))
    if suffix and suffix~=0 then stats.ITEM_MOD_INTELLECT_SHORT=suffix==12 and 30 or 60 end
    return stats
end
local chest=fixture(996001,"INVTYPE_CHEST","Cloth",{ITEM_MOD_INTELLECT_SHORT=40,
    ITEM_MOD_SPELL_POWER_SHORT=80,ITEM_MOD_CRIT_RATING_SHORT=25,RESISTANCE0_NAME=100})
ready=false;check(not A:Item(chest),"uncached native item waits for item information")
ready=true
local item=A:Item(chest)
local delayed=fixture(996014,"INVTYPE_CHEST","Cloth",{ITEM_MOD_SPELL_POWER_SHORT=30})
ready=false;GameTooltip:SetHyperlink(delayed);GameTooltip:Show()
check(GameTooltip.gearLensItemPending~=nil,"visible uncached item schedules bounded original-client retries")
ready=true;A.events:Fire("OnUpdate",.2)
check(GameTooltip.gearLensLink==delayed and not GameTooltip.gearLensItemPending,"late item data refreshes the visible tooltip")
check(not A.events.events.GET_ITEM_INFO_RECEIVED,"reader uses no item-cache event absent from original 3.3.5")
GameTooltip:Hide()
check(item and item.meta.native and item.meta.c==4 and item.meta.sub==1,"unknown item resolves native armor type")
check(item.meta.s.int==40 and item.meta.s.sp==80 and item.meta.s.crit==25,"base stats are mapped from native stat tokens")
check(A:Eligible(item,A.byID.SHADOW,{own=true,level=80,faction=1}),"unknown cloth item is eligible for a priest")
local context={own=false,level=80,skills={},equipped={},modelEnabled=true}
check(A:Score(item,A.byID.SHADOW,context)>0,"unknown item is evaluated by the regular level-80 model")
GameTooltip:SetHyperlink(chest);GameTooltip:Show()
local tooltipText=TooltipText(GameTooltip)
for index=1,GameTooltip:NumLines() do
    local right=_G["GameTooltipTextRight"..index]
    tooltipText=tooltipText..(right and right:GetText() or "")
end
check(tooltipText:find("Stat ",1,true) and tooltipText:find("GS ",1,true),
    "normal unknown-item tooltip displays stat evaluation and original GS")
GameTooltip:Hide()
local first=chest:gsub(":0:0:80$",":12:0:80")
local second=chest:gsub(":0:0:80$",":13:0:80")
check(A:Item(first).meta.s.int==30 and A:Item(second).meta.s.int==60,"random suffixes retain separate native stats")
check(A:Score(A:Item(first),A.byID.SHADOW,context)~=A:Score(A:Item(second),A.byID.SHADOW,context),
    "comparison cache separates variants of the same item ID")
local highPlate=fixture(996002,"INVTYPE_CHEST","Plate",{ITEM_MOD_STRENGTH_SHORT=60})
check(not A:Eligible(A:Item(highPlate),A.byID.SHADOW,{own=true,level=80}),"native armor type restricts unsuitable classes")
local weapon=fixture(996003,"INVTYPE_2HWEAPON","Two-Handed Swords",
    {ITEM_MOD_STRENGTH_SHORT=90,ITEM_MOD_DAMAGE_PER_SECOND_SHORT=200})
local sword=A:Item(weapon)
check(sword.meta.c==2 and sword.meta.sub==8 and sword.meta.s.dps==200,"unknown weapons retain subclass and weapon DPS")
local tooltipReader=ElvUI_GearLensItemReader
local readLink=tooltipReader.SetHyperlink
DPS_TEMPLATE="(%.1f damage per second)"
EMPTY_SOCKET_RED="Red Socket";ITEM_CLASSES_ALLOWED="Classes: %s"
local oldMage=LOCALIZED_CLASS_NAMES_MALE.MAGE
LOCALIZED_CLASS_NAMES_MALE.MAGE="Mage"
tooltipReader.SetHyperlink=function(self,link)
    readLink(self,link)
    if link:find("996012",1,true) then self:AddLine("(120.5 damage per second)") end
    if link:find("996013",1,true) then self:AddLine("Red Socket");self:AddLine("Classes: Mage") end
end
local nativeDPS=A:Item(fixture(996012,"INVTYPE_2HWEAPON","Two-Handed Swords",{ITEM_MOD_STRENGTH_SHORT=10}))
check(nativeDPS.meta.s.dps==120.5,"original-client DPS tooltip supplements APIs without a weapon-DPS token")
local restricted=A:Item(fixture(996013,"INVTYPE_CHEST","Cloth",{ITEM_MOD_INTELLECT_SHORT=30}))
check(restricted.meta.sockets[1]==2,"native socket order is read from the ungemmed tooltip")
check(not A:Eligible(restricted,A.byID.SHADOW,{own=true,level=80}) and
    A:Eligible(restricted,A.byID.FIRE,{own=true,level=80}),"native class-only restriction is preserved")
tooltipReader.SetHyperlink=readLink
LOCALIZED_CLASS_NAMES_MALE.MAGE=oldMage
check(not A:Eligible(sword,A.byID.ASSA,{own=true,level=80}),"unknown two-hander does not become an Assassination dagger")
local lowWeapon=fixture(996004,"INVTYPE_WEAPON","Swords",{ITEM_MOD_STRENGTH_SHORT=10},20,2)
local lowItem=A:Item(lowWeapon)
local c={own=true,level=20,class="WARRIOR",skills={},activeProfile="ARMS",equipped={},modelEnabled=false}
check(not A:EnchantStats(3789,lowItem,A.byID.ARMS,c),"Berserking cannot be applied below its target item-level requirement")
check(A:AdviceReady({own=true,level=20,modelEnabled=false,unknownEnhancements=false,talentsUnknown=false}),
    "complete leveling data can receive stat-based advice")
local cloak=A:Item(fixture(996005,"INVTYPE_CLOAK","Cloth",{},200))
local reported={own=true,inspected=true,level=80,class="PRIEST",skills={},professionsReported=true}
check(not A:EnchantStats(3722,cloak,A.byID.SHADOW,reported),"Lightweave requires the wearer's Tailoring")
reported.skills[11]=399
check(not A:EnchantStats(3722,cloak,A.byID.SHADOW,reported),"insufficient Tailoring skill is rejected")
reported.skills[11]=400
check(A:EnchantStats(3722,cloak,A.byID.SHADOW,reported)~=nil,"confirmed sufficient Tailoring permits Lightweave")
local ring=A:Item(fixture(996006,"INVTYPE_FINGER","Miscellaneous",{},200))
check(not A:EnchantStats(3840,ring,A.byID.SHADOW,reported),"Tailoring does not grant personal Enchanting rings")
reported.skills[3]=400
check(A:EnchantStats(3840,ring,A.byID.SHADOW,reported)~=nil,"confirmed Enchanting permits personal ring enchant")
local ordinary=A:Item(fixture(996011,"INVTYPE_CHEST","Cloth",{},200))
reported.skills={}
check(A:EnchantStats(3832,ordinary,A.byID.SHADOW,reported)~=nil,"a normal consumable enchant does not require the wearer's Enchanting")
check(not A:EnchantStats(3847,sword,A.byID.ARMS,c),"class-specific runeforging is unavailable to Warriors")
local oldGem=A.gemInfo[996100];local oldLowGem=A.gemInfo[996101]
A.gemInfo[996100]={name="High level",color=2,q=4,prof=0,skill=0,level=80,unique=false,limit=0,s={str=100},condition=0}
A.gemInfo[996101]={name="Low level",color=2,q=4,prof=0,skill=0,level=10,unique=false,limit=0,s={str=10},condition=0}
check(not A:GemAllowed(996100,c,5,{}) and A:GemAllowed(996101,c,5,{}),"gem eligibility uses the recipient's level")
check(A:Utility({str=10},A.byID.ARMS,c)==A:Weighted({str=10,dps=0},A.byID.ARMS),"leveling advice uses stat weights without level-80 caps")
local value,level=A:LegacyItemScore(chest)
check(value==310 and level==200,"original epic item GS formula is independent of spec stats")
local sameGS=A:LegacyItemScore(fixture(996007,"INVTYPE_CHEST","Cloth",{ITEM_MOD_STAMINA_SHORT=500},200))
check(sameGS==value,"same item level, quality and slot produce the same legacy GS")
check(A:LegacyItemScore(fixture(996008,"INVTYPE_CHEST","Cloth",{},200,5))>value,"legendary quality scaling matches original GS")
local heirloom=fixture(996009,"INVTYPE_CHEST","Cloth",{},200,7)
local heirloomGS,heirloomLevel=A:LegacyItemScore(heirloom)
check(heirloomGS>0 and heirloomLevel==0,"original heirloom convention returns zero average item-level contribution")
local normal=A:LegacyOutfitScore({class="WARRIOR",equipment={[5]=chest,[16]=weapon}})
local dual=A:LegacyOutfitScore({class="WARRIOR",equipment={[5]=chest,[16]=weapon,[17]=weapon}})
check(normal==dual,"Titan's Grip halves the two-handed weapon contribution in each hand")
local ranged=fixture(996010,"INVTYPE_RANGED","Bows",{},200)
local hunter=A:LegacyOutfitScore({class="HUNTER",equipment={[16]=weapon,[18]=ranged}})
local rangedGS=A:LegacyItemScore(ranged);local weaponGS=A:LegacyItemScore(weapon)
check(hunter==math.floor(weaponGS*.3164+rangedGS*5.3224),"original hunter ranged and melee modifiers are retained")
local native=A.LiveItem
check(native~=nil and A:LegacyQuality(6500)>0,"standalone GS engine needs no external GearScore globals")
A.gemInfo[996100]=oldGem;A.gemInfo[996101]=oldLowGem
for _,key in ipairs({"GetItemInfo","GetItemStats","GetAuctionItemSubClasses","EMPTY_SOCKET_RED",
    "ITEM_CLASSES_ALLOWED","ITEM_UNIQUE_EQUIPPABLE","UnitLevel","DPS_TEMPLATE"}) do _G[key]=saved[key] end
return n
