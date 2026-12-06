local _,A=...
local I=A.inspect
local n=0
local function check(v,msg) n=n+1;assert(v,msg or ("profession check "..n)) end
local saved={}
for _,k in ipairs({"UnitGUID","UnitClass","UnitName","GetGuildInfo","GetRealmName","time","InspectFrame"}) do saved[k]=_G[k] end
UnitGUID=function(unit) return unit=="player" and "Self" or unit=="target" and "GuildProf" or unit=="party1" and "GuestProf" end
UnitClass=function(unit) return unit=="player" and "Priest" or "Hunter",unit=="player" and "PRIEST" or "HUNTER" end
UnitName=function(unit) return unit=="target" and "GuildProf" or unit=="party1" and "GuestProf" or "Self" end
GetGuildInfo=function(unit) if unit=="player" or unit=="target" then return "Guild" end end
GetRealmName=function() return "Icecrown" end
time=function() return 2000000 end
ElvUI_InspectDataDB=nil
I.last=nil;I.player=nil;I.professionTemp=nil
local function fixture(id,inv,sockets)
    A.items[id]={c=4,sub=inv==11 and 0 or 3,inv=inv,mask=4,faction=0,level=80,limit=0,unique=false,set=0,special=false,
        s={agi=80,sta=30,ap=100},sockets=sockets or {},bonus={},q=4}
    return id
end
local chest=fixture(994001,5,{2})
local gloves=fixture(994002,10)
local wrist=fixture(994003,9)
local ring=fixture(994004,11)
local effects={}
for effect,id in pairs(A.gemEnchantIDs) do effects[id]=effect end
local jc
for id,g in pairs(A.gemInfo) do if g.prof==7 and (g.s.agi or 0)>0 then jc=id;break end end
check(jc~=nil,"real JC-only agility gem fixture")
effects[jc]=effects[jc] or 799999
local function record(id,pieces)
    local r={guid=id,name=id,class="HUNTER",level=80,race="Orc",faction="Horde",activeGroup=1,specIndex=2,
        points={0,71,0},pointsText="0/71/0",ranks=";",state="U",stamp=1000000,equipment={},gems={}}
    local packed={}
    for slot,piece in pairs(pieces) do
        local gems=piece[3] or {};r.gems[slot]=gems
        local payload=piece[1]..":"..(piece[2] or 0)..":"..(effects[gems[1]] or 0)..":"..(effects[gems[2]] or 0)..":"..(effects[gems[3]] or 0)..":0:0:0:80"
        r.equipment[slot]="item:"..payload
        packed[#packed+1]=slot.."="..payload..","..(gems[1] or 0)..","..(gems[2] or 0)..","..(gems[3] or 0)..",0"
    end
    r.gear=table.concat(packed,";")
    return r
end
local function use(r)
    I.group={members={[r.guid]={guid=r.guid,name=r.name,unit=r.guid=="GuildProf" and "target" or "party1",data=r,state="U",done=true}},order={r.guid},revision=1}
    I:Emit("ROSTER")
    return A:ContextFromRecord(r)
end
local function noProfessionText(c,slot)
    local a=c.actualItems[slot];local advice=A:AdviseSlot(slot,c)
    local rows=A:AdviceRows(a.item,c,slot,advice)
    for _,row in ipairs(rows) do check(not row.left:find("nem ellenőrizhető",1,true),"no profession uncertainty noise") end
    return rows
end
local plain=record("GuildProf",{[5]={chest,3832,{40111}},[10]={gloves},[9]={wrist},[11]={ring}})
local c=use(plain)
check(not c.professionsReported and next(c.skills)==nil,"unknown professions default to ordinary gear rules")
check(#A:SocketColors(c.actualItems[10].item,c)==0 and #A:SocketColors(c.actualItems[9].item,c)==0,"no invented BS sockets")
check(not A:GemAllowed(jc,c,5,{}) and not A:EnchantStats(3604,c.actualItems[10].item,A.byID.MM,c),"no JC or Engi recommendations without evidence")
local ringAdvice=A:AdviseSlot(11,c)
check(ringAdvice and not ringAdvice.checkEnchant,"unknown non-Enchanter ring is not flagged missing enchant")
noProfessionText(c,5)

local personal=record("GuildProf",{[5]={chest,3832,{jc}},[11]={ring,3791},[10]={gloves,3604},[9]={wrist}})
c=use(personal)
check(next(c.skills)==nil and c.unknownProfessions,"private enhancements do not prove current professions")
local evidence=A:AdviceEquipment(c)
check(evidence.skills[3] and evidence.skills[4] and evidence.skills[7]==350 and not evidence.skills[2],"only professions identified by worn gear enter advice")
check(not I:GetProfessions(c.guid) and next(c.skills)==nil and c.unknownProfessions,"advice estimates do not become reported ranks")
check(A:AdviseSlot(10,c) and A:EnsureSlotAdvice(11,c),"profession-restricted slots receive actionable advice")
for _,row in ipairs(A:ItemAdviceLines(c.actualItems[11].item,11,c)) do
    check(row.status~="unknown" and not row.left:find("nem igazolt",1,true),"inspected item has a concrete enchant check")
end
for _,line in ipairs(A:PanelAdvice(c)) do check(not line:find("nem igazolt",1,true),"raid view omits profession warning") end
local otherRing=use(record("GuildProf",{[11]={ring,3791},[12]={ring}}))
A:EnsureSlotAdvice(12,otherRing);check(A:AdviceTargetState(otherRing).stale,"changed outfit keeps the old targets visibly stale")
A:NewAdviceTarget(otherRing)
local second=A:EnsureSlotAdvice(12,otherRing)
check(second and second.enchant and A:EnchantStats(second.enchant.id,otherRing.actualItems[12].item,A.byID.MM,A:AdviceEquipment(otherRing)),"one worn ring enchant unlocks an enchant recommendation on the other ring")
local ordinary=use(plain);A:NewAdviceTarget(ordinary)
check(not A:EnsureSlotAdvice(11,ordinary).checkEnchant,"explicit ordinary-gear replan removes the inferred ring enchant")
local ambiguous=994101
local variants={
    {type=11,prof=3,skill=400,mask=4294967295,level=0},
    {type=11,prof=4,skill=390,mask=4294967295,level=0}}
A.enchantInfo[ambiguous]=variants
local ambiguousGear=record("GuildProf",{[11]={ring,ambiguous},[5]={chest,3832,{jc}}})
local view=A:AdviceEquipment(use(ambiguousGear))
check(view.skills[7] and not view.skills[3] and not view.skills[4],"multiple possible professions do not identify a wearer profession")
variants[2].prof=0;view=A:AdviceEquipment(use(ambiguousGear))
check(not view.skills[3],"craftable ordinary source does not identify a wearer profession")
variants[2].prof=3;view=A:AdviceEquipment(use(ambiguousGear))
check(view.skills[3]==390,"ambiguous rank uses the lowest legal requirement")
A.enchantInfo[ambiguous]=nil
check(I:SetProfessions("target",{[755]=350,[333]=400,[202]=400},"GRM"),"confirmed profession report enables personal enhancements")
c=use(personal)
check(c.skills[7]==350 and c.skills[3]==400 and c.skills[4]==400,"confirmed skills use their reported ranks")
check(not c.skills[2] and not c.skills[8],"evidence does not imply unrelated professions")
check(A:GemAllowed(jc,c,5,{jc,jc}) and not A:GemAllowed(jc,c,5,{jc,jc,jc}),"confirmed JC obeys the three-gem limit")
c.gemCounts={[jc]=1,[42142]=1,[42150]=1}
check(not A:GemAllowed(jc,c,9,{}),"JC limit is shared across different Dragon's Eye types with missing native categories")
c.gemCounts={[jc]=1}
check(c.skills[7]==350 and A:GemAllowed(jc,c,5,{}),"native JC-use skill is sufficient; no invented rank 450 requirement")
local gemStats=A:GemStats(c.actualItems[5].item,c.actualItems[5].gems,c,5)
check((gemStats.agi or 0)==A.gemInfo[jc].s.agi,"actual personal gem contributes normally")
noProfessionText(c,5);noProfessionText(c,11);noProfessionText(c,10)

local bs=record("GuildProf",{[10]={gloves,0,{40119}},[9]={wrist}})
c=use(bs)
check(not c.skills[2] and #A:SocketColors(c.actualItems[9].item,c)==0,"filled extra socket does not prove Blacksmithing")
I:SetProfessions("target",{[164]=400},"GRM");c=use(bs)
check(c.skills[2]==400 and #A:SocketColors(c.actualItems[9].item,c)==1,"confirmed Blacksmithing permits the companion wrist socket")
local missing=A:AdviceRows(c.actualItems[9].item,c,9,A:AdviseSlot(9,c))
check(#missing>0 and missing[1].status=="missing" and missing[1].left:find("BS",1,true),"supported missing BS socket is actionable")
I:SetProfessions("target",{},"GRM")

-- An enchant effect can be shared by a private and an ordinary consumable.
local generic=994100
A.enchantInfo[generic]={
    {name="Personal",s={ap=40},type=11,kind=0,prof=3,skill=400,mask=4294967295,level=0},
    {name="Ordinary",s={ap=40},type=11,kind=0,prof=0,skill=0,mask=4294967295,level=0}}
c=use(record("GuildProf",{[11]={ring,generic}}))
check(not A:AdviceEquipment(c).skills[3],"a normal usable variant prevents inferring the crafter's profession")
c=use(record("GuildProf",{[11]={ring,3604}}))
check(not c.skills[4],"an enchant in the wrong slot cannot supply profession evidence")

use(plain)
local before=A:InspectContext("target")
check(I:SetProfessions("target",{[164]=450,[755]=450},"GRM"),"provider can publish native skill IDs and ranks")
local skills,source,stamp=I:GetProfessions("GuildProf")
check(skills[164]==450 and skills[755]==450 and source=="GRM" and stamp==2000000,"profession data query preserves source and observation time")
check(type(ElvUI_InspectDataDB.professions.GuildProf)=="string","guild profession reports are packed, not full record copies")
local after=A:InspectContext("target")
check(after~=before and after.professionsReported and after.skills[2]==450 and after.skills[7]==450,"provider update invalidates inspected score/advice context")
check(#A:SocketColors(after.actualItems[10].item,after)==1 and A:GemAllowed(jc,after,5,{}),"known professions permit their legitimate extra sockets and gems")
check(plain.stamp==1000000,"profession report never makes an old gear snapshot fresh")
local stored=ElvUI_InspectDataDB.professions.GuildProf
check(not I:SetProfessions("target",{[164]=451},"GRM") and ElvUI_InspectDataDB.professions.GuildProf==stored,"invalid rank cannot overwrite a good report")
check(not I:SetProfessions("target",{[999999]=450},"GRM"),"unknown native profession ID rejected")
check(I:SetProfessions("target",{},"GRM"),"an explicit empty report replaces former professions")
c=use(bs)
check(c.professionsReported and not c.skills[2],"confirmed absence overrides old gear hints")
local inactive=A:GemStats(c.actualItems[10].item,c.actualItems[10].gems,c,10)
check(not inactive.sta,"inactive BS socket does not inflate target stats")
local bsRows=A:AdviceRows(c.actualItems[10].item,c,10,A:AdviseSlot(10,c))
local inactiveRow
for _,row in ipairs(bsRows) do if row.status=="inactive" then inactiveRow=row end end
check(inactiveRow and inactiveRow.left:find("|cffffcf60",1,true),"confirmed inactive socket is a yellow warning")
c=use(personal)
check(A:AdviceEquipment(c)==c and next(c.skills)==nil,"confirmed empty report overrides worn JC/Engi/Enchanting in advice")
local unusable=A:ActualEnchantStats(c.actualItems[11].item,c)
check(next(unusable)==nil,"inactive private enchant contributes no stat bonus")
noProfessionText(c,5);noProfessionText(c,11)

local guest=record("GuestProf",{[5]={chest,3832,{40111}}});use(guest)
check(I:SetProfessions("party1",{[202]=450},"GRM"),"guest profession report usable temporarily")
check(I.professionTemp.GuestProf and not ElvUI_InspectDataDB.professions.GuestProf,"guest profession data is never persisted")
local guestSkills=I:GetProfessions("GuestProf");check(guestSkills[202]==450,"guest query sees its own report")
I.group=nil;I.professionTemp=nil
check(not I:GetProfessions("GuestProf"),"guest report forgotten with transient data")
I.last=guest
check(I:SetProfessions("party1",{[202]=450},"provider"),"explicit outsider profession report can be temporary")
InspectFrame=CreateFrame("Frame","InspectFrame");InspectFrame.unit="party1";InspectFrame:Show();I:HookInspectFrame();InspectFrame:Hide()
check(not I.professionTemp.GuestProf,"closing manual inspect drops the outsider's profession metadata too")
check(I:SetProfessions("Offline-GUID",{[333]=450},"GRM",true),"trusted guild provider can report a not-yet-inspected member")
check(I:GetProfessions("Offline-GUID")[333]==450,"profession-only guild record is queryable without a gear snapshot")

-- A worn item usable by another spec of the inspected class must not produce a blank block.
local savedContext=A.TooltipContext
local offspec=record("GuildProf",{})
offspec.class="PALADIN";offspec.specIndex=2
local offspecContext=A:ContextFromRecord(offspec)
A.TooltipContext=function() return offspecContext end
SetModifiers(false,false)
GameTooltip:SetHyperlink("item:50730:0:0:0:0:0:0:0:80");GameTooltip:Show()
local tooltip=""
for i=1,GameTooltip:NumLines() do local r=_G[GameTooltip:GetName().."TextLeft"..i];tooltip=tooltip..(r:GetText() or "") end
check(tooltip:find("Paladin / Retribution",1,true),"inspect item still gets a stat score when the active tank profile cannot use that weapon")
A.TooltipContext=savedContext;GameTooltip:Hide()

ElvUI_InspectDataDB=nil;I.group=nil;I.last=nil;I.professionTemp=nil
A.group=nil;A.inspectCache=nil
for k,v in pairs(saved) do _G[k]=v end
for _,k in ipairs({"UnitGUID","UnitClass","UnitName","GetGuildInfo","GetRealmName","time","InspectFrame"}) do _G[k]=saved[k] end
A:RefreshContext()
return n
