local _,A=...
local I=A.inspect
local n=0
local function check(v,message) n=n+1;assert(v,message or ("score "..n)) end
local keys={"GetTime","time","UnitGUID","UnitName","UnitClass","UnitLevel","UnitRace","UnitFactionGroup","UnitIsUnit","UnitIsPlayer",
 "UnitIsConnected","UnitIsVisible","CanInspect","GetNumRaidMembers","GetNumPartyMembers","GetInventoryItemLink","GetInventoryItemTexture",
 "GetActiveTalentGroup","GetTalentTabInfo","GetNumTalents","GetTalentInfo","GetGuildInfo","GetRealmName","NotifyInspect","InspectFrame",
 "InCombatLockdown","UnitHealthMax","UnitArmor","UnitStat","GetCombatRating","GetItemGem"}
local saved={};for _,k in ipairs(keys) do saved[k]=_G[k] end
local function link(id,enchant,a,b,c) return "item:"..id..":"..(enchant or 0)..":"..(a or 0)..":"..(b or 0)..":"..(c or 0)..":0:0:0:80" end
local function fixture(id,stats,inv,sockets,armor)
 A.items[id]={c=4,sub=armor or 3,inv=inv or 5,mask=4294967295,faction=0,level=0,limit=0,unique=false,set=0,special=false,
  s=stats,sockets=sockets or {},bonus={},q=4}
 return id
end
local chest=fixture(995001,{agi=100,ap=100})
local socket=fixture(995002,{agi=100,ap=100},5,{2,8})
local hitA=fixture(995003,{agi=100,hit=1000})
local hitB=fixture(995004,{agi=100,hit=1200})
local pvp=fixture(995005,{agi=100,ap=100,res=500})
local head=fixture(995006,{agi=100},1,{1})
local tank=fixture(995007,{sta=200,armor=3000,def=700,dodge=100,parry=100},5,{},4)
local damage=fixture(995008,{sta=150,armor=3000,str=300,crit=300,haste=200},5,{},4)
local blue,red,meta,tear
for effect,id in pairs(A.gemEnchantIDs) do
 if id==40119 then blue=effect elseif id==40112 then red=effect elseif id==41398 then meta=effect elseif id==49110 then tear=effect end
end
check(blue and red and meta,"native gem effects for real score tests")
local t,epoch=5000,3000000
local party,raid,combat,available=0,0,false,true
local units={player={id="ScoreSelf",name="Self",class="HUNTER",spec=2,gear={[5]=link(chest)},guild=true},
 target={id="ScoreGuild",name="GuildHunter",class="HUNTER",spec=2,gear={[5]=link(socket)},guild=true},
 stranger={id="ScoreGuest",name="GuestHunter",class="HUNTER",spec=2,gear={[5]=link(chest)}},
 other={id="ScoreOther",name="OtherPriest",class="PRIEST",spec=3,gear={[5]=link(chest)}}}
units.mouseover=units.stranger;units.party1=units.stranger
local current=units.stranger
local trees={HUNTER={"Beast Mastery","Marksmanship","Survival"},PRIEST={"Discipline","Holy","Shadow"},DEATHKNIGHT={"Blood","Frost","Unholy"}}
UnitGUID=function(unit) return units[unit] and units[unit].id end
UnitName=function(unit) return units[unit] and units[unit].name end
UnitClass=function(unit) local u=units[unit] or units.player;return u.class,u.class end
UnitLevel=function(unit) return units[unit] and (units[unit].level or 80) or 80 end
UnitRace=function() return "Orc","Orc" end;UnitFactionGroup=function() return "Horde" end
UnitIsUnit=function(a,b) return UnitGUID(a)~=nil and UnitGUID(a)==UnitGUID(b) end
UnitIsPlayer=function(unit) return units[unit]~=nil end
UnitIsConnected=function() return true end;UnitIsVisible=function() return true end
CanInspect=function() return available end;InCombatLockdown=function() return combat end
GetInventoryItemLink=function(unit,slot) return units[unit] and units[unit].gear[slot] end
GetInventoryItemTexture=function(unit,slot) return GetInventoryItemLink(unit,slot) and "Texture" end
GetGuildInfo=function(unit) return units[unit] and units[unit].guild and "ScoreGuild" end
GetRealmName=function() return "Icecrown" end
GetTime=function() return t end;time=function() return epoch end
GetNumPartyMembers=function() return party end;GetNumRaidMembers=function() return raid end
GetActiveTalentGroup=function() return 1 end
GetTalentTabInfo=function(tab,inspect) local u=inspect and current or units.player;return trees[u.class][tab],nil,tab==u.spec and 71 or 0 end
GetNumTalents=function() return 1 end
GetTalentInfo=function(tab,index,inspect) local u=inspect and current or units.player;return "Talent",nil,11,4,tab==u.spec and 71 or 0 end
GetItemGem=nil;UnitHealthMax=nil;UnitArmor=nil;UnitStat=nil;GetCombatRating=nil
InspectFrame=nil;I.hover=nil;I.player=nil;I.group=nil;I.last=nil;I.pending=nil;I.reply=nil;I.request=nil
I.foreground=nil;I.wanted={};I.metricTemp=nil;I.professionTemp=nil;I.lastRequestAt=nil;ElvUI_InspectDataDB=nil
A.group=nil;A.inspectCache=nil;A:Settings().advice.profile="AUTO";A:Settings().characterScore=true
local requests={}
NotifyInspect=function(unit) current=units[unit];requests[#requests+1]=unit;saved.NotifyInspect(unit) end
local function tick(dt) t=t+(dt or 4);epoch=epoch+(dt or 4);I:Tick() end
local function read(unit) current=units[unit];local r=I:Read(unit,unit~="player");check(r,"complete native fixture");I:Commit(unit,r);return r end
local function ready() I:Ready() end
local function score(unit) local r=A:CharacterScore(unit);check(r,"character score exists for "..unit);return r end
local function text(tip)
 local parts={};for i=1,tip:NumLines() do
  for _,side in ipairs({"Left","Right"}) do local r=_G[tip:GetName().."Text"..side..i];parts[#parts+1]=r and r:GetText() or "" end
 end
 return table.concat(parts,"\n")
end
A:RefreshContext();read("player");I:RefreshGroup()
local player=score("player")
check(player.profile=="MM" and player.value>0,"own active spec supplies score")
check(A:DeathKnightProfile(1,{talents={vampiricBlood=1},totals={def=0}},"DAMAGER")=="BTANK","Blood tank talents remain authoritative when DPS gear removes defense or the group role is DPS")
check(A:DeathKnightProfile(1,{talents={dancingRuneWeapon=1},totals={def=900}})=="BDPS","Blood DPS talent evidence is not changed to tank by worn defense gear")
check(A:DeathKnightProfile(2,{talents={frigidDreadplate=3},totals={def=0}})=="FTANK","Frost tank evidence survives an off-role gear swap")
for _,p in ipairs(A.profiles) do check(A.characterAnchors[p.id]>0,"fixed full-outfit anchor "..p.id) end
local target=read("target");local bare=score("target")
local oldScore=A.Score
A.Score=function() error("character scoring must not use optimized item scores") end
check(score("target").value==bare.value,"whole score does not sum item tooltips")
A.Score=oldScore
units.target.gear[5]=link(socket,3832,red,blue);epoch=epoch+1;target=read("target")
local enhanced=score("target")
check(enhanced.value>bare.value,"actual gems and actual enchant raise the character score")
check(type(ElvUI_InspectDataDB.metrics.GearLensScore.ScoreGuild)=="string","guild score is one compact provider string")
check(not target.totals and not target.score and not target.activeProfile,"raw shared snapshot stays independent of GearLens")
local stored=I:GetMetric("target","GearLensScore")
check(stored.profile=="MM" and stored.version==A.characterFormulaVersion and stored.stamp==target.stamp,"saved result includes spec, formula and snapshot age")
check(not I:SetMetric("target","Bad\nProvider",stored),"invalid provider cannot write")
stored.snapshot="stale";check(not I:SetMetric("target","GearLensScore",stored),"stale calculation cannot overwrite newer gear")
stored=I:GetMetric("target","GearLensScore");stored.value=0/0
check(not I:SetMetric("target","GearLensScore",stored),"non-finite score rejected")
local compute=A.CharacterValue
A.CharacterValue=function() error("valid persistent metric should be reused") end
check(score("target").value==enhanced.value,"repeated hover reads cached metric without recomputing")
I.last=nil;local cached,state=I:GetCharacter("target")
check(cached and state=="C" and score("target").value==enhanced.value,"packed guild score survives decoded record release")
A.CharacterValue=compute
local oldVersion=A.characterFormulaVersion;A.characterFormulaVersion=oldVersion+1
check(score("target").version==oldVersion+1,"changed model version recalculates a cached score")
A.characterFormulaVersion=oldVersion
units.target.gear[5]=link(hitA);epoch=epoch+1;read("target");local hitScore=score("target")
units.target.gear[5]=link(hitB);epoch=epoch+1;read("target")
check(score("target").value==hitScore.value,"hit over the target spec's cap is not counted repeatedly")
units.target.gear[5]=link(chest);epoch=epoch+1;read("target");local normal=score("target")
units.target.gear[5]=link(pvp);epoch=epoch+1;read("target")
check(score("target").value==normal.value,"PvP gear keeps useful PvE stats; DPS resilience adds no PvE score")
units.target.gear={[1]=link(head,0,meta),[5]=link(socket,0,red,red)};epoch=epoch+1;read("target");local inactive=score("target")
units.target.gear[5]=link(socket,0,tear,red);epoch=epoch+1;read("target")
check(score("target").value>inactive.value,"only an activated meta contributes its actual stats")
local headContext=A:ContextFromRecord(I:GetCharacter("target"))
check(A:ItemGLS(headContext.actualItems[1].item,A.byID.MM,headContext,1)>=0,"meta-socket item GLS does not pass the meta flag as a numeric stat multiplier")
units.target.class="DEATHKNIGHT";units.target.spec=1;units.target.gear={[5]=link(tank)};epoch=epoch+1;read("target")
local safe=score("target");check(safe.profile=="BTANK","Blood tank is evaluated as tank")
local c=A:ContextFromRecord(I:GetCharacter("target"));local p=A.byID.BTANK
c.equipped={[5]=link(damage)};A:ReadGearContext(c)
check(A:CharacterValue(c,p)<safe.value*A.characterAnchors.BTANK/A.characterGSAnchors.BTANK,"off-role DPS chest cannot defeat a crit-safe tank chest in the tank model")
units.target.class="HUNTER";units.target.spec=2;units.target.gear={[5]=link(socket,0,red,blue)};epoch=epoch+1;read("target")
local before=score("target")
check(I:SetProfessions("target",{[202]=450},"GRM"),"profession update accepted")
local after=score("target");check(after.snapshot~=before.snapshot,"profession report invalidates the derived score")
units.target.spec=1;epoch=epoch+1;read("target")
check(score("target").profile=="BM","same-class active talent change replaces the cached profile and score")
units.target.spec=0;epoch=epoch+1;read("target")
local noTalent,noTalentState=A:CharacterScore("target")
check(not noTalent and noTalentState=="U","known unallocated talents do not invent an active spec or zero score")
units.target.spec=2;epoch=epoch+1;read("target")
-- Player score must not inherit raid buffs, presence or native combat ratings.
local own=score("player")
A.context.liveHealth=999999;A.context.liveArmor=999999;A.context.totals.hit=999999
local m=ElvUI_InspectDataDB.metrics.GearLensScore;m.ScoreSelf=nil
check(score("player").value==own.value,"raw equipment gives the same score independent of live buffs and combat ratings")
-- An unrelated, non-guild mouseover is allowed but only while the tooltip needs it.
GameTooltip:Hide();GameTooltip:SetUnit("mouseover");GameTooltip:Show()
check(I.hover and I.hover.guid=="ScoreGuest","mouseover automatically leases an outsider without a group or manual inspect")
check(text(GameTooltip):find("Gear",1,true) and text(GameTooltip):find("betöltés",1,true),"tooltip shows one pending score while inspect is loading")
combat=true;local count=#requests;tick();check(#requests==count,"mouseover respects combat gating")
combat=false;tick();check(requests[#requests]=="mouseover","shared service requests the visible outsider")
ready();local guest=score("mouseover")
check(guest.profile=="MM" and text(GameTooltip):find(tostring(guest.value),1,true),"native reply refreshes the already visible character tooltip")
check(I.metricTemp.GearLensScore.ScoreGuest and not ElvUI_InspectDataDB.metrics.GearLensScore.ScoreGuest,"outsider score is temporary")
count=#requests;local rowCount=GameTooltip:NumLines()
for i=1,30 do A:DrawScoreUnit(GameTooltip) end
check(GameTooltip:NumLines()==rowCount,"repeated callbacks never append duplicate score rows")
tick();check(#requests==count and not I.worker.scripts.OnUpdate,"fresh mouseover does not repeatedly inspect or poll")
-- Keep other addons' content intact when updating our one score line.
GameTooltip:AddDoubleLine("Other addon","untouched");A:DrawScoreUnit(GameTooltip)
check(text(GameTooltip):find("Other addon",1,true) and text(GameTooltip):find("untouched",1,true),"foreign tooltip rows preserved")
GameTooltip:Hide()
check(not I.hover and not I.last and not I.metricTemp.GearLensScore.ScoreGuest,"closing outsider tooltip releases raw data and score")
GameTooltip:SetUnit("mouseover");GameTooltip:Show();tick(12)
units.mouseover=units.other;I.worker:Fire("OnEvent","UPDATE_MOUSEOVER_UNIT")
GameTooltip:SetUnit("mouseover");local priorText=text(GameTooltip);ready()
check(not I.last and not text(GameTooltip):find(tostring(guest.value),1,true),"late old-GUID reply cannot populate the new character tooltip")
tick(12);ready()
check(score("mouseover").profile=="SHADOW" and text(GameTooltip):find("Shadow",1,true),"new mouseover uses its own class and spec")
GameTooltip:Hide();units.mouseover=units.stranger
-- Guild cache appears immediately, then updates after a fresh inspect.
I.last=nil;I.wanted={};I.foreground=nil
GameTooltip:SetUnit("target");GameTooltip:Show()
check(text(GameTooltip):find("C",1,true) and not text(GameTooltip):find("betöltés",1,true),"guild score is visible from cache before an inspect reply")
units.target.gear[5]=link(chest);tick(12);ready()
check(text(GameTooltip):find("U",1,true),"successful refresh replaces cached status in the same tooltip")
GameTooltip:Hide()
local nativeGetUnit,mouseFocus=GameTooltip.GetUnit,GetMouseFocus
GameTooltip.GetUnit=function() return units.target.name end
GetMouseFocus=function() return {GetAttribute=function() return "target" end} end
GameTooltip:SetUnit("target");GameTooltip:Show()
check(GameTooltip.gearLensScoreGUID==units.target.id,"ElvUI unit-frame focus fallback works when native GetUnit lacks a unit token")
GameTooltip:Hide()
GameTooltip.GetUnit=function() return "Stale nameplate" end
GameTooltip:SetUnit("target");GameTooltip:Show()
check(not I.hover and not GameTooltip.gearLensScoreGUID,"mismatched mouse focus cannot acquire an inspect lease")
GameTooltip:Hide();GameTooltip.GetUnit=nativeGetUnit;GetMouseFocus=mouseFocus
GameTooltip:SetUnit("target");GameTooltip:Show()
local originalShow=GameTooltip.Show
local reflows=0
GameTooltip.Show=function(self)
 check(self:IsShown(),"score layout never reopens a hidden tooltip")
 check(A.scoreDrawing,"score reflow retains its recursion guard")
 reflows=reflows+1;return originalShow(self)
end
A:DrawScoreUnit(GameTooltip)
check(reflows==1,"visible multiline unit score receives exactly one native reflow")
GameTooltip:Hide();local before=reflows;A:DrawScoreUnit(GameTooltip)
check(reflows==before and not GameTooltip:IsShown(),"hidden tooltip stays hidden during score refresh")
GameTooltip.Show=originalShow;GameTooltip:Show()
local rows=GameTooltip.gearLensBlock.slots
check(#rows>=4 and _G["GameTooltipTextLeft"..rows[2]]:GetText():find("GS ",1,true) and _G["GameTooltipTextLeft"..rows[3]]:GetText():find("GLS ",1,true),
    "GS and GLS occupy separate bounded tooltip rows")
GameTooltip:Hide()
-- Manual inspect and character sheet expose the same scoring function.
InspectFrame=CreateFrame("Frame","ScoreInspectFrame");InspectFrame.unit="target";I:HookInspectFrame();A:HookScoreInspect();InspectFrame:Show()
check(InspectFrame.gearLensScoreText:GetText():find("LensScore",1,true),"inspect has a compact score label")
CharacterFrame:Show();check(A.characterScoreText:GetText():find(tostring(score("player").value),1,true),"character sheet shows its own score")
CharacterFrame:Hide();InspectFrame:Hide()
check(A.characterScoreText:GetText()=="" and InspectFrame.gearLensScoreText:GetText()=="","hidden sheets do not retain visible score text")
-- Completed group members are never re-scanned merely to display their score.
party=1;I:RefreshGroup();read("party1");local groupScore=score("party1")
GameTooltip:SetUnit("party1");GameTooltip:Show();count=#requests;tick(120)
check(#requests==count,"group scan-once policy survives tooltip scoring")
GameTooltip:Hide();party=0;I:RefreshGroup()
check(not I:GetMetric("party1","GearLensScore") and not I.metricTemp.GearLensScore.ScoreGuest,"leaving the group drops guest metrics")
check(I:GetMetric("target","GearLensScore")~=nil,"guild metric survives leaving the group")
-- An unavailable mouseover is retried through the same queue when it becomes
-- inspectable. No fixed distance/instance test or busy NotifyInspect loop.
available=false;I.foreground=nil;I.wanted={};GameTooltip:SetUnit("stranger");GameTooltip:Show()
count=#requests;tick(12);check(#requests==count,"CanInspect blocks unavailable players without sending requests")
available=true;tick(12);check(#requests==count+1,"visible player is retried when inspectable")
ready();GameTooltip:Hide()
-- Unknown equipment is explicitly partial and cannot become a complete stored score.
units.stranger.gear={[5]=link(chest),[7]=link(99999999)}
I:Request("stranger",true);read("stranger");local partial=score("stranger")
check(partial.partial and not I:GetMetric("stranger","GearLensScore"),"unknown item data is marked partial and not persisted as a full score")
GameTooltip:SetUnit("stranger");GameTooltip:Show();A:Settings().characterScore=false;A:ApplySettings()
check(not I.hover and not text(GameTooltip):find(tostring(partial.value),1,true),"disabled feature removes its tooltip row and lease")
A:Settings().characterScore=true;GameTooltip:Hide()
-- Regression: native inventory tooltips can expose BOTH an item and a unit.
-- Such a tooltip must retain the target class's spec scores and item GLS.
units.target.gear={[5]=link(socket,3832,red,blue)};epoch=epoch+1;read("target")
local unitGetter=GameTooltip.GetUnit
GameTooltip.GetUnit=function(self)
 if self.link then return units.target.name,"target" end
 return unitGetter(self)
end
GameTooltip:SetInventoryItem("target",5);GameTooltip:Show();A:UpdateCharacterScores()
local inventoryText=text(GameTooltip)
check(inventoryText:find("Marksmanship",1,true) and inventoryText:find("Beast Mastery",1,true) and inventoryText:find("Survival",1,true),
 "inspect item shows all usable specs of the target class after native OnShow")
check(inventoryText:find("GLS ",1,true) and not GameTooltip.gearLensScoreGUID,"item GLS survives a simultaneous GetUnit result")
check(not inventoryText:find("Priest /",1,true),"inspect does not use the logged-in class")
GameTooltip:Hide();GameTooltip.GetUnit=unitGetter
CharacterFrame:Show();CharacterFrame:StripTextures(true);A:UpdateCharacterScores()
check(A.characterScoreText:IsShown() and A.characterScoreText:GetText():gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):find("GearLensScore\nGS ",1,true),"ElvUI stripping parent textures cannot remove the child-frame score label")
check(A.characterScoreHolder:GetFrameLevel()>CharacterFrame:GetFrameLevel(),"score label is above the model frame")
check(A.characterScoreHolder.point[1]~="TOP" or A.characterScoreHolder.point[3]~="BOTTOM","score is anchored inside the visible sheet")
local E=ElvUI[1]
local getModule=E.GetModule
local function label()
 return {SetText=function(self,text) self.text=text end,SetTextColor=function() end,
 SetWidth=function(self,v) self.width=v end,SetHeight=function(self,v) self.height=v end,
 SetWordWrap=function(self,v) self.wrap=v end,SetJustifyH=function() end,SetJustifyV=function() end,
 SetFont=function(self,face,size,flags) self.fontSize=size end}
end
local enhanced={Initialized=true}
function enhanced:ItemLevel(stat) stat.Label:SetText("264.0") end
function enhanced:PaperDollFrame_UpdateStatCategory(category)
 category.NameText:SetText("Item Level")
 self:ItemLevel(category.Stats[1],"player")
end
function E:GetModule(name, optional)
 if name=="Enhanced_CharacterFrame" then return enhanced end
 if getModule then return getModule(self,name,optional) end
end
local category={Category="ITEM_LEVEL",NameText=label(),Stats={{Label=label(),SetHeight=function(self,v) self.height=v end}}}
CharacterStatsPane={Categories={category}}
A:UpdateCharacterScores()
check(category.NameText.text:find("LensScore",1,true),"Enhanced category shows GearLensScore")
check(category.Stats[1].Label.text==A:CharacterScoreText("player",false),"Enhanced category uses the actual score")
check(A.characterScoreText:GetText()=="","Enhanced category avoids duplicate overlay")
check(category.Stats[1].height==58 and category.Stats[1].Label.height==56,"Enhanced expands the actual row around multiline score")
check(category.Stats[1].Label.width==180 and category.Stats[1].Label.fontSize==12,"Enhanced score has bounded width and readable font")
check(category.Stats[1].Label.text:find("\nGLS ",1,true),"Enhanced GS and GLS are separate lines")
check(A.characterScoreHolder.width<=220 and A.characterScoreHolder.height==76,"standalone score holder reserves five compact lines")
check(A.characterScoreText.width<=A.characterScoreHolder.width-8,"score text stays inside its holder")
check(A.characterScoreText.font[2]==12,"standalone score font stays at twelve points")
A:Settings().characterScore=false;A:UpdateCharacterScores()
check(category.NameText.text=="Item Level" and category.Stats[1].Label.text=="264.0","disabled score restores Enhanced Item Level")
A:Settings().characterScore=true
CharacterStatsPane=nil;E.GetModule=getModule
CharacterFrame:Hide()
-- Public API tuples match GearScore Lite consumers, including average ilvl
-- and all nine item metadata fields. The numeric score is original GS.
local getInfo=GetItemInfo
GetItemInfo=function(link)
 local item=A:Item(link);if not item then return end
 return "Known item",link,item.meta.q,264,80,"Armor","Mail",1,A.invLocations[item.meta.inv]
end
local tuple={GearScore_GetScore(units.target.name,"target")}
check(#tuple==2 and tuple[1]==A:LegacyOutfitScore(I:GetCharacter("target")) and tuple[2]==264,"legacy character API returns original GS and real average item level")
check(select(1,GearScore_GetScore("No such character"))==0,"unavailable legacy score returns zero without inventing a character")
local item=A:Item(units.target.gear[5]);local value=A:LegacyItemScore(item.link)
GameTooltip:SetInventoryItem("target",5);GameTooltip:Show()
tuple={GearScore_GetItemScore(item.link)}
check(#tuple==9 and tuple[1]==value and tuple[2]==264 and tuple[3]==5,"legacy item API preserves score/ilvl/slot tuple positions")
check(tuple[7]==0 and tuple[8]=="INVTYPE_CHEST" and type(tuple[9])=="number","legacy item PvP/equip-location/enchant fields retained")
check(tuple[4]>=0 and tuple[4]<=1 and tuple[5]>=0 and tuple[5]<=1 and tuple[6]>=0 and tuple[6]<=1,"legacy item color fields remain RGB")
local firstRing=fixture(995020,{agi=10},11)
local secondRing=fixture(995021,{agi=100,hit=300},11)
units.target.gear={[11]=link(firstRing),[12]=link(secondRing)};epoch=epoch+1;read("target")
GameTooltip:SetInventoryItem("target",12);GameTooltip:Show()
local ringContext=A:InspectContext("target")
local ringValue=A:LegacyItemScore(ringContext.actualItems[12].item.link)
check(select(1,GearScore_GetItemScore(units.target.gear[12]))==ringValue,"legacy item API uses original GS independently of cap context")
check(select(1,GearScore_GetItemScore(nil))==0,"nil item link is safe")
tuple={GearScore_GetQuality(nil)};check(#tuple==4 and type(tuple[4])=="string","quality API preserves RGB and description")
check(GearScore_GetEnchantInfo(link(socket),"INVTYPE_CHEST")==1 and GearScore_GetEnchantInfo(item.link,"INVTYPE_CHEST")==1,"original GS does not apply missing-enchant penalties")
GameTooltip:Hide();GetItemInfo=getInfo
local originals={}
for name in pairs(A.gsBridge) do originals[name]=function() return 12345,777 end;_G[name]=originals[name] end
A.events:Fire("OnEvent","ADDON_LOADED","GearScoreLite")
check(GearScore_GetScore==A.gsBridge.GearScore_GetScore,"late-loaded GearScore Lite cannot replace the bridge")
A:Settings().gsCompatibility=false;A:InstallGSCompatibility()
for name,fn in pairs(originals) do check(_G[name]==fn,"disabling the bridge restores "..name) end
A:Settings().gsCompatibility=true;A:InstallGSCompatibility()
check(GearScore_GetScore~=originals.GearScore_GetScore,"bridge can be enabled again without reload")
-- Both packages register with the actual ElvUI plugin library. InspectData's
-- own panel controls shared automatic acquisition and storage.
check(MOCK_PLUGINS.ElvUI_InspectData and MOCK_PLUGINS.ElvUI_GearLens,"both are registered ElvUI plugins")
MOCK_PLUGINS.ElvUI_InspectData();MOCK_PLUGINS.ElvUI_GearLens()
local opts=ElvUI[1].Options.args.inspectData
check(opts.name:find("Mortoize's",1,true) and opts.name:find("76b8e7",1,true),"InspectData uses the requested branded color title")
check(ElvUI[1].Options.args.gearLens.name:find("Mortoize's",1,true),"GearLens uses the requested branded title")
local storage=opts.args.storage and opts.args.storage.args or opts.args
check(storage.statistics and storage.purge,"storage statistics and purge are available")
for _, source in ipairs({"group","target","mouseover"}) do
    local option = opts.args.capture.args[source]
    check(option.get(),"automatic capture is enabled by default: "..source)
    option.set(nil,false)
    check(not I:AutoCaptureEnabled(source),"toggle disables capture: "..source)
    option.set(nil,true)
end
local live=I:GetCharacter("target")
I.group={members={[live.guid]={guid=live.guid,data=live}},order={live.guid},revision=1};A.group=I.group
ElvUI_InspectDataDB={version=1,scope="Icecrown:ScoreGuild",members={a="raw-a",b="raw-b"},
 professions={a="prof-a"},metrics={GearLensScore={a="score-a",b="score-b"}}}
local stats=I:StorageStats()
check(stats.characters==2 and stats.professions==1 and stats.metrics==2 and stats.bytes>0,"storage counts reflect packed records without decoding them")
check(storage.statistics.name():find("Mentett guildkarakterek: 2",1,true),"configuration statistics query current storage")
storage.purge.func();stats=I:StorageStats()
check(stats.characters==0 and stats.professions==0 and stats.metrics==0 and stats.bytes==0,"purge clears gear, profession and score archives together")
check(I.group.members[live.guid].data==live,"purge leaves current group snapshots intact")
check(not I.panel,"InspectData creates no separate character-list window")
ElvUI_InspectDataDB=nil;I.metricTemp=nil;I.professionTemp=nil;I.hover=nil;I.group=nil;I.player=nil;I.last=nil
I.wanted={};I.pending=nil;I.reply=nil;I.foreground=nil;I.worker:SetScript("OnUpdate",nil)
A.group=nil;A.inspectCache=nil
for _,k in ipairs(keys) do _G[k]=saved[k] end
A:RefreshContext()
return n
