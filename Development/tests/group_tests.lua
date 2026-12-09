local _,A=...
local n=0
local function check(value,msg) n=n+1;assert(value,msg or ("group check "..n)) end
local function link(id,e,a) return "item:"..id..":"..(e or 0)..":"..(a or 0)..":0:0:0:0:0:80" end
local function fixture(id,stats,sockets)
    A.items[id]={c=4,sub=3,inv=5,mask=4,faction=0,level=80,limit=0,unique=false,set=0,special=false,
        s=stats,sockets=sockets or {},bonus={},q=4}
    return A:Item(link(id))
end
local weak=fixture(993001,{agi=30,ap=50})
local medium=fixture(993002,{agi=100,ap=100})
local candidate=fixture(993003,{agi=200,ap=300})
local strong=fixture(993004,{agi=250,ap=400})
local socketed=fixture(993005,{agi=150,ap=250},{8,8,8})
local saved={}
local keys={"GetTime","time","UnitGUID","UnitName","UnitClass","UnitLevel","UnitRace","UnitIsUnit","UnitIsPlayer",
    "UnitIsConnected","UnitIsVisible","CanInspect","GetNumRaidMembers","GetNumPartyMembers","GetInventoryItemLink",
    "GetInventoryItemTexture","GetActiveTalentGroup","GetTalentTabInfo","GetNumTalents","GetTalentInfo","GetGuildInfo",
    "GetRealmName","NotifyInspect","InspectFrame","GetItemGem","GetNumGuildMembers","GetGuildRosterInfo","InCombatLockdown"}
for _,k in ipairs(keys) do saved[k]=_G[k] end
local t,epoch=100,10000000
local units={player={guid="Self",class="PRIEST",name="Me",gear={}},party1={guid="Guild-A",class="HUNTER",name="A",gear={[5]=weak.link}},
    party2={guid="Guest-B",class="HUNTER",name="B",gear={[5]=medium.link}},
    party3={guid="Guild-C",class="HUNTER",name="C",gear={[5]=candidate.link}},
    outsider={guid="Outsider",class="HUNTER",name="Other",gear={[5]=strong.link}}}
local party,raid,range,zeroTalents,groupZero=0,0,true,false,false
GetTime=function() return t end;time=function() return epoch end
UnitGUID=function(unit) return units[unit] and units[unit].guid end
UnitName=function(unit) return units[unit] and units[unit].name end
UnitClass=function(unit) local u=units[unit] or units.player;return u.class,u.class end
UnitLevel=function() return 80 end;UnitRace=function() return "Orc","Orc" end
UnitIsUnit=function(a,b) return UnitGUID(a)==UnitGUID(b) end;UnitIsPlayer=function(unit) return units[unit]~=nil end
UnitIsConnected=function() return true end;UnitIsVisible=function() return true end
CanInspect=function(unit) return unit~="party2" or range end
GetNumPartyMembers=function() return party end;GetNumRaidMembers=function() return raid end
GetInventoryItemLink=function(unit,slot) return (units[unit] and units[unit].gear or {})[slot] end
GetInventoryItemTexture=function(unit,slot) return GetInventoryItemLink(unit,slot) and "Texture" end
GetActiveTalentGroup=function() return groupZero and 0 or 2 end
GetTalentTabInfo=function(tab,inspect,pet,group)
    if inspect and pet~=false then return end
    if inspect then return ({"Beast Mastery","Marksmanship","Survival"})[tab],nil,not zeroTalents and tab==2 and 71 or 0 end
    return ({"Discipline","Holy","Shadow"})[tab],nil,tab==1 and 71 or 0
end
GetNumTalents=function() return 1 end
GetTalentInfo=function(tab,index,inspect,pet,group) return "Rank",nil,11,4,(tab==(inspect and 2 or 1) and not zeroTalents) and 71 or 0 end
GetGuildInfo=function(unit) if unit=="player" or unit=="party1" or unit=="party3" then return "Guild" end end
GetRealmName=function() return "Icecrown" end
GetNumGuildMembers=function() return 3 end
GetGuildRosterInfo=function(i) return ({"A","C","NeverScanned"})[i] end
GetItemGem=nil;InspectFrame=nil
local requests={};local notify=saved.NotifyInspect
NotifyInspect=function(unit) requests[#requests+1]=unit;notify(unit) end
local I=A.inspect
local function tick(seconds) t=t+(seconds or 4);I.worker:Fire("OnUpdate",seconds or 4) end
local function ready(id) I.worker:Fire("OnEvent","INSPECT_TALENT_READY",id) end
local function finishRank(item)
    SetModifiers(false,true)
    local rank=A:GroupRanking(item)
    for i=1,45 do A.rankWorker:Fire("OnUpdate",0.02) end
    return rank
end
I.wanted={};I.pending=nil;I.foreground=nil;I.reply=nil;I.request=nil;I.last=nil;I.player=nil
ElvUI_InspectDataDB=nil
A:Settings().advice.profile="AUTO";A:RefreshContext()
GameTooltip:Hide();ItemRefTooltip:Hide();A.card:Hide();A.inspectCache=nil
I.lastRequestAt=nil;I:Commit("player",I:Read("player",false));I:RefreshGroup()
check(I.apiVersion==3 and not I.panel,"shared service is versioned and has no UI")
A:OpenPanel();check(A.panel:IsShown() and #A.panel.rows==17,"all equipment in one compact page outside groups")
check(A.panel.character.text:GetText():find("Discipline",1,true) and A.panel.character.text:GetText():find("Me",1,true),"own name and spec in the character selector")
check(#A.panelLines==17 and A.panelDetails and A.panelDetails.context==A.context,"own complete outfit is selected by default")
A.panel.character:Fire("OnClick");check(A.panel.roster:IsShown(),"character selector opens")
A.panel.character:Fire("OnClick");check(not A.panel.roster:IsShown() and #A.panelLines==17,"closing selector preserves the single-page plan")
A.panel:Hide();A.adviceFooter:Fire("OnClick");check(A.panel:IsShown(),"footer opens the same roster panel")
A.panel:Hide();SlashCmdList.GEARENS();check(A.panel:IsShown() and not A.panel.mode,"no separate self/group/guild/loot pages")
A.panel:Hide()
party=3;range=false;I:RefreshGroup()
check(A.group==I:GetGroup() and #I.group.order==4,"consumers share the exact current roster object")
check(I.group.members.Self.done,"own snapshot known without foreign inspect")
local consumer={count=0}
I:RegisterCallback(consumer,function(owner,event,id) if event=="UPDATE" then owner.count=owner.count+1;owner.last=I:GetCharacter(id) end end)
tick();check(requests[#requests]=="party1","automatic roster scan starts without UI")
zeroTalents=true;groupZero=true;ready();check(not I.group.members["Guild-A"].done,"empty / invalid active build reply remains Missing")
zeroTalents=false;tick(1);check(not I.group.members["Guild-A"].done,"never guess inactive build one")
groupZero=false;tick(1)
local raw,state=I:GetCharacter("party1")
check(state=="U" and raw.specIndex==2 and raw.activeGroup==2,"delayed correct active MM build resolves without second event")
check(raw==consumer.last and raw==I.group.members[raw.guid].data,"both consumers use one immutable snapshot")
check(not raw.totals and not raw.advice and not raw.activeProfile,"shared data has no GearLens stat model or plans")
check(type(I:GuildStore()[raw.guid])=="string","guild archive uses one packed string per character")
check(I:TalentRank(raw,2,11,4)==71 and I:TalentRank(raw,2,1,1)==0,"full native rank data available with zero ranks implicit")
check(consumer.count==1,"one committed snapshot emits one update to the second consumer")
local source=raw
tick(4);check(requests[#requests]=="party3","unavailable party member does not block queue")
ready();local count=#requests;tick(4);check(#requests==count,"unavailable member does not cause inspect spam")
range=true;tick(12);check(requests[#requests]=="party2","pending member retried once inspectable")
ready();check(I.group.members["Guest-B"].done,"temporary non-guild member captured")
check(not I:GuildStore()["Guest-B"],"non-guild member never written to archive")
count=#requests;for i=1,20 do tick(10) end
check(#requests==count and not I.worker.scripts.OnUpdate,"successful group snapshots scanned once; worker sleeps")
local bulk=I:GetCharacters({"party1","Guild-C","Unknown"})
check(bulk[1].data==source and bulk[2].state=="U" and bulk[3].state=="M","bulk API returns shared data / explicit Missing state")
local rank=finishRank(candidate)
check(not rank.pending and #rank.rows==2,"only positive upgrades, excluding already equipped / unusable characters")
check(rank.rows[1].name=="A" and rank.rows[1].pct>rank.rows[2].pct,"biggest upgrade first against each target's own gear")
check(rank.rows[1].p.id=="MM","active Hunter/MM used rather than logged-in Priest")
check(#finishRank(weak).rows==0,"equal items and downgrades excluded")
rank=finishRank(candidate)
GameTooltip:SetOwner(UIParent,"ANCHOR_NONE");GameTooltip:SetHyperlink(candidate.link);GameTooltip:Show();A:RefreshAlt(GameTooltip)
local text=TooltipText(A.card)
check(text:find("Party / Raid",1,true) and text:find("Class / Spec",1,true),"separate group and generic class/spec blocks in one Alt panel")
check(text:find("A / Hunter / Marksmanship",1,true),"member names / classes / specs shown")
SetModifiers(false,false);A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED")
check(not A.groupRank and not A.groupRankingJob and not A.rankWorker.scripts.OnUpdate,"loot result discarded when Alt released")
GameTooltip:Hide();A.card:Hide()
A:OpenPanel();A.panelMember="Guild-A";A:RefreshPanel()
check(A.panelDetails and A.panelDetails.key=="Guild-A","selector opens the member's own plan")
local pendingEnchant
for _,row in ipairs(A.panel.rows) do if row.enchant.data and row.enchant.data.status=="pending" then pendingEnchant=row.enchant.data.name end end
check(pendingEnchant and #pendingEnchant>0,"member table shows exact missing enchant replacement")
check(A.panel.state:GetText():find(A.L("Friss"),1,true),"freshness is separate from enhancement progress")
A.panel:Hide()
-- Coalesced requests and previous-class buffers: no event-count or pre-reply tree gate.
I:Request("party2",true);NotifyInspect("party2");NotifyInspect("party2");ready()
check(I.last and I.last.class=="HUNTER" and I.last.specIndex==2,"one response resolves duplicate requests")
local nativeTabs=GetTalentTabInfo
GetTalentTabInfo=function(tab,inspect,pet,group) if inspect then return ({"Arms","Fury","Protection"})[tab],nil,tab==1 and 71 or 0 end;return nativeTabs(tab,inspect,pet,group) end
I:Request("party2",true);NotifyInspect("party2");local rev=I.revision;ready()
check(I.revision==rev,"previous-class talent buffer rejected after reply event")
GetTalentTabInfo=nativeTabs;I:TryReply()
check(I.revision>rev and I.last.specIndex==2,"correct late data re-read without another event")
local nativeRanks=GetTalentInfo
GetTalentInfo=function(tab,index,inspect,pet,group) return "Incomplete",nil,11,4,0 end
I:Request("party2",true);NotifyInspect("party2");rev=I.revision;ready()
check(I.revision==rev,"rank sums must agree with native tree point totals, following GRM")
GetTalentInfo=nativeRanks;I:TryReply();check(I.revision>rev,"rank data can finish after tab totals")
I:Request("party2",true);NotifyInspect("party2");rev=I.revision;ready("Wrong-GUID")
check(I.revision==rev,"wrong event GUID never consumed")
ready("Guest-B")
-- A native/local NotifyInspect reference bypassing our hook still works for service-owned requests.
local hooked=NotifyInspect;NotifyInspect=function(unit) requests[#requests+1]=unit end
I:Request("party2",true);tick(12);check(I.request.guid=="Guest-B","service pins its request before calling NotifyInspect")
ready();NotifyInspect=hooked
-- Foreground request survives shared throttling and duplicate consumers do not create duplicate jobs.
I.lastRequestAt=t;I:Request("party2",true);I:Request("party2",true)
local jobs=0;for _ in pairs(I.wanted) do jobs=jobs+1 end;check(jobs==1,"multiple consumers request one GUID through one queue entry")
count=#requests;tick(4);check(#requests==count+1,"foreground request is not lost during inspect throttle")
ready()
party=0;I:RefreshGroup()
check(not A.group and not I.group and not I.last and not A.groupRank,"leave drops temporary group data and loot results")
local cached,cs=I:GetCharacter("party1")
check(cs=="C" and cached.specIndex==2,"guild survives as Cached after leave")
local guest,gs=I:GetCharacter("party2");check(not guest and gs=="M","guest data forgotten after leave")
party=1;I:RefreshGroup();check(I.group.members["Guild-A"].state=="C" and not I.group.members["Guild-A"].done,"new group starts fresh scan with cached data labelled C")
party=0;I:RefreshGroup();A:OpenPanel();check(#A.panelLines==17 and #A.panel.members==1 and A.panel.context==A.context,"no guild archive display outside a group")
A.panel:Hide()
-- Manual native inspector wins without consuming its unrelated result as a group member.
party=2;I:RefreshGroup();tick(20);local pending=I.pending;check(pending~=nil,"new session has pending automatic request")
NotifyInspect("outsider");ready()
check(not I.pending and not I.group.members[pending.guid].done,"another addon's unrelated request cannot complete a queued member")
InspectFrame=CreateFrame("Frame","InspectFrame");InspectFrame.unit="outsider";InspectFrame:Show();I:HookInspectFrame()
count=#requests;tick(20);check(#requests==count,"native inspector pauses background scanner")
InspectFrame:Hide();tick(20);check(#requests>count,"scanner resumes when native inspector closes")
party=0;I:RefreshGroup()
local pendingOutsider=A:InspectContext("outsider")
check(pendingOutsider.talentsUnknown and not I.group,"non-guild / non-group manual inspect queues without inventing a spec")
NotifyInspect("outsider");ready()
local outsiderContext=A:InspectContext("outsider")
check(outsiderContext.activeProfile=="MM" and outsiderContext.class=="HUNTER" and not outsiderContext.fromGuildCache,
    "manual inspection reads an outsider's actual talents without guild/party/raid membership")
check(not I:GuildStore().Outsider,"manual outsider inspection remains temporary, never archived")
local store=I:GuildStore()
for i=1,1000 do local r={};for k,v in pairs(source) do r[k]=v end;r.name="GuildMember"..i;store["Cache"..i]=I:Encode(r) end
local total,bytes=I:ArchiveInfo();check(total>=1000 and type(store.Cache1000)=="string" and type(store.Cache1)=="string","no 100-member or payload-count eviction")
local named,ns=I:GetCharacter("GuildMember1000");check(named and named.name=="GuildMember1000" and ns=="C","archive name query decodes only the requested record")
epoch=epoch+31*86400;check(I:GetCharacter("Cache1")~=nil,"old guild records remain explicitly Cached")
I:UnregisterCallback(consumer);check(not I.listeners[consumer],"consumer can unsubscribe without leaving callback state")
local broken,healthy={},{}
I:RegisterCallback(broken,function() error("consumer failure") end)
I:RegisterCallback(healthy,function(owner) owner.called=true end)
I:Emit("PROBE");check(healthy.called,"one failing consumer cannot block other subscribers")
I:UnregisterCallback(broken);I:UnregisterCallback(healthy)
ElvUI_InspectDataDB=nil
I.group=nil;I.last=nil;I.player=nil;I.pending=nil;I.reply=nil;I.foreground=nil;I.wanted={};I.worker:SetScript("OnUpdate",nil)
for _,k in ipairs(keys) do _G[k]=saved[k] end
A.inspectCache=nil;A.group=nil;A:RefreshContext()
return n
