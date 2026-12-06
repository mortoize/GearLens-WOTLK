"""Compare Lua 5.1 heap use of the released beta with the working version.

The UI mock is subtracted; this is a repeatable Lua-heap measurement, not WoW RSS.
"""
from pathlib import Path
from statistics import median
from zipfile import ZipFile
import json
import hashlib
import re
import sys
import time

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT.parent/'ui_work/test_deps'))
from lupa.lua51 import LuaRuntime

MOCK=(ROOT/'tests/wow335_mock.lua').read_text(encoding='utf-8')
STRESS='''
local _,A=...
local ids={}
for id in pairs(A.itemRecords or A.items) do ids[#ids+1]=id end
table.sort(ids)
local mode,batch=MEMORY_MODE,MEMORY_BATCH
SetModifiers(false,mode=="alt")
for n=1,2000 do
    local id=ids[((batch-1)*2000+n-1)%#ids+1]
    GameTooltip:SetHyperlink("item:"..id..":0:0:0:0:0:0:0:80")
    GameTooltip:Show()
end
if A.InsertOptions then
    A:InsertOptions()
    for _,g in pairs(ElvUI[1].Options.args.gearLens.args.classes.args) do
        local args=g.args and g.args.sectionClass and g.args.sectionClass.args or g.args
        if g.type=="group" and args and args.specs and args.specs.values then args.specs.values() end
    end
end
'''
SHIFT_STRESS='''
local _,A=...
local function link(id,name)
    return "|cffa335ee|Hitem:"..id..":0:0:0:0:0:0:0:80|h["..name.."]|h|r"
end
MOCK_EQUIPPED[16]=link(50734,"Main hand")
MOCK_EQUIPPED[17]=link(50719,"Offhand")
A:RefreshContext()
ShoppingTooltip1.nativeTitle="Main hand"
SetModifiers(true,false)
for i=1,2000 do
    GameTooltip:SetHyperlink(link(50731,"Staff"));GameTooltip:Show()
    ShoppingTooltip1:SetHyperlinkCompareItem(link(50731,"Staff"),1,true,GameTooltip)
    ShoppingTooltip1:Show()
end
SetModifiers(false,false)
A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED")
GameTooltip:Hide();ShoppingTooltip1:Hide()
'''
ADVICE_STRESS='''
local _,A=...
if not A.StartAdvice then return end
UnitClass=function() return "Death Knight","DEATHKNIGHT" end
MOCK_EQUIPPED={}
local ids={[1]=51306,[2]=50682,[3]=51309,[5]=51305,[6]=50991,[7]=51308,[8]=54579,
    [9]=50611,[10]=51307,[11]=50622,[12]=50404,[13]=50364,[14]=50356,[15]=50466,[16]=50730,[18]=50462}
for slot,id in pairs(ids) do MOCK_EQUIPPED[slot]="item:"..id..":"..(slot==16 and 3847 or 0)..":0:0:0:0:0:0:80" end
local meta,blue
for effect,id in pairs(A.gemEnchantIDs) do if id==41380 then meta=effect elseif id==40119 then blue=effect end end
assert(meta and blue,"filled-meta memory fixture")
MOCK_EQUIPPED[1]="item:51306:0:"..meta..":"..blue..":0:0:0:0:80"
A:Settings().advice.profile="BTANK";A:RefreshContext()
A.context.skills[7]=450;A.context.skills[4]=450
CharacterFrame:Show();A:StartAdvice()
for i=1,18 do A.adviceWorker:Fire("OnUpdate",0.02) end
for i=1,100 do for slot in pairs(ids) do GameTooltip:SetInventoryItem("player",slot) end end
CharacterFrame:Hide();GameTooltip:Hide()
'''
INSPECT_STRESS='''
local _,A=...
if not A.InspectContext then return end
local ids={[1]=51286,[2]=50633,[3]=51284,[5]=51289,[6]=50688,[7]=51287,[8]=54577,
 [9]=50655,[10]=51285,[11]=50604,[12]=50402,[13]=50362,[14]=50363,[15]=50653,[16]=50735,[18]=50733}
local target={}
for slot,id in pairs(ids) do if A.items[id] then target[slot]="item:"..id..":0:0:0:0:0:0:0:80" end end
local playerClass=UnitClass;local playerLinks=GetInventoryItemLink
UnitClass=function(unit) if unit=="target" then return "Hunter","HUNTER" end;return "Death Knight","DEATHKNIGHT" end
UnitGUID=function(unit) return unit=="target" and "Inspect-Hunter" or "Player-DK" end
UnitName=function(unit) return unit=="target" and "Hunter" or "DK" end
GetInventoryItemLink=function(unit,slot) if unit=="target" then return target[slot] end;return playerLinks(unit,slot) end
GetActiveTalentGroup=function() return 1 end
GetTalentTabInfo=function(tab,inspect) return (inspect and {"Beast Mastery","Marksmanship","Survival"} or {"Blood","Frost","Unholy"})[tab],nil,tab==(inspect and 2 or 1) and 71 or 0 end
InspectFrame=CreateFrame("Frame","InspectFrame");InspectFrame.unit="target";InspectFrame:Show();A:HookInspectFrame()
GetNumTalents=function() return 1 end
GetTalentInfo=function(tab,index,inspect) return "Rank",nil,11,4,tab==(inspect and 2 or 1) and 71 or 0 end
NotifyInspect("target");A.inspect:Request("target",true);A.inspect:Ready()
for slot in pairs(target) do GameTooltip:SetInventoryItem("target",slot) end
local c=A:InspectContext("target")
A:EnsureSlotAdvice(18,c)
SetModifiers(true,false);GameTooltip_ShowCompareItem(GameTooltip,true);SetModifiers(false,false)
-- Keep both snapshots alive for this measurement; no SavedVariables are used.
GameTooltip:Hide()
'''
GROUP_STRESS='''
local _,A=...
if not A.InitializeGroup then return end
local I=A.inspect
local live=I:GetCharacter("target");assert(live)
local source={};for key,value in pairs(live) do source[key]=value end
-- Representative full active-build allocation: 35 nonzero talent positions,
-- 7/57/7 points. Do not measure a synthetic one-talent "71 points" archive.
local ranks={}
for tab=1,3 do
    local count=tab==2 and 27 or 4
    for index=1,count do
        local rank=tab==2 and (index<=3 and 3 or 2) or (index<=3 and 2 or 1)
        ranks[#ranks+1]=tab..":"..math.ceil(index/4)..":"..((index-1)%4+1)..":"..rank
    end
end
source.ranks=";"..table.concat(ranks,";;")..";";source.pointsText="7/57/7";source.points={7,57,7}
GameTooltip:Hide();A.card:Hide();InspectFrame:Hide()
GetTime=function() return 500 end;time=function() return 1000000 end
GetGuildInfo=function() return "MemoryGuild" end;GetRealmName=function() return "Icecrown" end
UnitGUID=function(unit) if unit=="player" or unit=="raid1" then return "Player-DK" end;return "Memory-"..(unit:match("%d+") or "target") end
UnitIsUnit=function(a,b) return UnitGUID(a)==UnitGUID(b) end
UnitName=function(unit) return "Member-"..unit end
GetNumRaidMembers=function() return 40 end;GetNumPartyMembers=function() return 0 end
local store=I:GuildStore()
for i=2,101 do
    local s={};for k,v in pairs(source) do s[k]=v end
    s.name="GuildMember-"..i;s.stamp=1000000+i
    s.gear=s.gear:gsub(":0:80,",":"..i..":80,")
    store["Memory-"..i]=I:Encode(s)
end
assert(I:ArchiveInfo()==100)
I:RefreshGroup()
for _,r in pairs(A.group.members) do r.done=true end
MEMORY_GROUP_MARK("with_40_raid_and_100_guild_snapshots_kib")
for i=102,1001 do
    local s={};for k,v in pairs(source) do s[k]=v end
    s.name="GuildMember-"..i;s.stamp=1000000+i
    s.gear=s.gear:gsub(":0:80,",":"..i..":80,")
    store["Memory-"..i]=I:Encode(s)
end
for i=2,1001 do assert(I:SetProfessions("Memory-"..i,{[755]=450,[333]=450},"GRM",true)) end
for i=2,1001 do assert(A:CharacterScore("Memory-"..i),"guild score fixture") end
MEMORY_ARCHIVE_COUNT,MEMORY_ARCHIVE_BYTES=I:ArchiveInfo()
assert(MEMORY_ARCHIVE_COUNT==1000)
MEMORY_GROUP_MARK("with_40_raid_and_1000_guild_snapshots_kib")
local candidate=A:Item("item:54581:0:0:0:0:0:0:0:80");assert(candidate)
SetModifiers(false,true)
GameTooltip:SetOwner(UIParent,"ANCHOR_NONE");GameTooltip:SetHyperlink(candidate.link);GameTooltip:Show()
A:RefreshAlt(GameTooltip)
for i=1,41 do A.rankWorker:Fire("OnUpdate",0.02) end
A:OpenPanel()
MEMORY_GROUP_MARK("with_raid_rank_and_panel_kib")
SetModifiers(false,false);A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED")
GameTooltip:Hide();A.card:Hide()
assert(not A.groupRank and not A.groupRankingJob)
MEMORY_GROUP_MARK("after_alt_release_kib")
A.panelMember="Memory-2";A:RefreshPanel()
MEMORY_GROUP_MARK("with_one_expanded_member_kib")
A.panel:Hide()
for cycle=1,5 do
    GetNumRaidMembers=function() return 0 end;I:RefreshGroup()
    GetNumRaidMembers=function() return 40 end;I:RefreshGroup()
    for _,r in pairs(A.group.members) do r.done=true end
end
GetNumRaidMembers=function() return 0 end;I:RefreshGroup()
MEMORY_GROUP_MARK("after_5_group_sessions_guild_retained_kib")
-- No history from looking at 2000 unrelated players, even though every one
-- has a complete gear snapshot and a computed score while visible.
local oldGUID,oldGuild=UnitGUID,GetGuildInfo
local hoverIndex=0
UnitGUID=function(unit) if unit=="mouseover" then return "Hover-"..hoverIndex end;return oldGUID(unit) end
GetGuildInfo=function(unit) if unit~="mouseover" then return oldGuild(unit) end end
for i=1,2000 do
    hoverIndex=i
    local r={};for k,v in pairs(source) do r[k]=v end
    r.guid=UnitGUID("mouseover");r.name="HoverPlayer-"..i;r.state="U";r.stamp=1000000+i
    GameTooltip:SetUnit("mouseover");GameTooltip:Show();I:Commit("mouseover",r);GameTooltip:Hide()
end
assert(not I.hover and not I.last)
for _,values in pairs(I.metricTemp or {}) do for id in pairs(values) do assert(not id:match("^Hover%-")) end end
UnitGUID=oldGUID;GetGuildInfo=oldGuild
MEMORY_GROUP_MARK("after_2000_stranger_scores_kib")
ElvUI_InspectDataDB=nil;store=nil
MEMORY_GROUP_MARK("after_guild_clear_kib")
if A.LiveItem then
    local oldInfo,oldStats,oldSubclasses=GetItemInfo,GetItemStats,GetAuctionItemSubClasses
    GetAuctionItemSubClasses=function() return "Miscellaneous","Cloth","Leather","Mail","Plate" end
    GetItemInfo=function(link)
        local id=tonumber((link or ""):match("item:(%d+)"))
        if id and id>=90000000 then return "Live item",link,4,200,80,"Armor","Cloth",1,"INVTYPE_CHEST" end
        return oldInfo(link)
    end
    GetItemStats=function() return {ITEM_MOD_INTELLECT_SHORT=40,ITEM_MOD_SPELL_POWER_SHORT=80} end
    MEMORY_GROUP_MARK("before_native_item_stress_kib")
    for index=1,2000 do
        assert(A:Item("item:"..(90000000+index)..":0:0:0:0:0:0:0:80"))
    end
    MEMORY_GROUP_MARK("after_2000_native_items_kib")
    GetItemInfo,GetItemStats,GetAuctionItemSubClasses=oldInfo,oldStats,oldSubclasses
end
'''

def measure(source):
    lua=LuaRuntime(unpack_returned_tuples=True)
    ns=lua.table()
    load=lua.eval('function(code,name,ns) local f,e=loadstring(code,name);assert(f,e);return f(name,ns) end')
    load(MOCK,'mock',ns)
    gc=lua.eval('function() collectgarbage("collect");collectgarbage("collect");return collectgarbage("count") end')
    base=gc()
    started=time.perf_counter()
    for name,code in source:load(code,name,ns)
    load_ms=(time.perf_counter()-started)*1000
    phases={'loaded_kib':round(gc()-base,2)}
    lua.globals().GameTooltip.Show(lua.globals().GameTooltip)
    for i in range(1,4):
        lua.globals().MEMORY_BATCH=i
        lua.globals().MEMORY_MODE='normal' if i==1 else 'alt'
        load(STRESS,'stress',ns)
        phases['after_%d_hovers_kib'%(i*2000)]=round(gc()-base,2)
    load(SHIFT_STRESS,'shift-stress',ns)
    phases['after_2000_shift_comparisons_kib']=round(gc()-base,2)
    for _ in range(100):lua.globals().GameTooltip.Fire(lua.globals().GameTooltip,'OnShow')
    phases['final_idle_kib']=round(gc()-base,2)
    load(ADVICE_STRESS,'advice-stress',ns)
    phases['after_full_tank_gear_advice_kib']=round(gc()-base,2)
    load(INSPECT_STRESS,'inspect-stress',ns)
    phases['with_player_and_inspect_snapshots_kib']=round(gc()-base,2)
    lua.globals().MEMORY_GROUP_MARK=lambda key:phases.update({key:round(gc()-base,2)})
    load(GROUP_STRESS,'group-stress',ns)
    if ns.ItemCacheInfo:
        count,limit=ns.ItemCacheInfo(ns)
        phases['decoded_items']=count;phases['cache_limit']=limit
    if ns.InitializeGroup:
        phases['guild_archive_records']=lua.globals().MEMORY_ARCHIVE_COUNT
        phases['guild_archive_payload_bytes']=lua.globals().MEMORY_ARCHIVE_BYTES
    phases['load_ms']=round(load_ms,2)
    return phases

baseline=ROOT.parent/'ElvUI_GearLens_v0.1.0_beta.zip'
with ZipFile(baseline) as z:
    toc=z.read('ElvUI_GearLens/ElvUI_GearLens.toc').decode('utf-8')
    before=[(n,z.read('ElvUI_GearLens/'+n).decode('utf-8')) for n in toc.splitlines() if n.endswith('.lua')]
toc=(ROOT/'ElvUI_GearLens.toc').read_text(encoding='utf-8')
service_runtime=[n for n in (ROOT.parent/'ElvUI_InspectData/ElvUI_InspectData.toc').read_text().splitlines() if n.endswith('.lua')]
after=[('ElvUI_InspectData/'+n,(ROOT.parent/'ElvUI_InspectData'/n).read_text(encoding='utf-8')) for n in service_runtime]+[(n,(ROOT/n).read_text(encoding='utf-8')) for n in toc.splitlines() if n.endswith('.lua')]
report={'method':'Original Lua 5.1, 64-bit process; incremental Lua heap after full GC; WoW UI mocked; median of 3 fresh runtimes.',
        'live_client_tested':False,'before_version':'0.1.0-beta','after_version':re.search(r'^## Version: (.+)$',toc,re.M)[1]}
report['runtime_sha256']={name:hashlib.sha256((ROOT/name).read_bytes()).hexdigest() for name,_ in after if '/' not in name}
report['service_runtime_sha256']={n:hashlib.sha256((ROOT.parent/'ElvUI_InspectData'/n).read_bytes()).hexdigest() for n in service_runtime}
for key,src in [('before',before),('after',after)]:
    runs=[measure(src) for _ in range(3)]
    report[key]={k:round(median(r[k] for r in runs),2) for k in runs[0]}
    report[key+'_runs']=runs
report['reduction_loaded_percent']=round(100*(1-report['after']['loaded_kib']/report['before']['loaded_kib']),1)
report['budgets_passed']=False
(ROOT/'tests/MEMORY-RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
assert report['after']['loaded_kib']<4096,'idle memory budget'
assert report['after']['after_6000_hovers_kib']<4096,'warm memory budget'
assert report['after']['final_idle_kib']<4096,'after-Shift memory budget'
assert report['after']['after_full_tank_gear_advice_kib']<4096,'full equipped tank and advice memory budget'
assert report['after']['with_player_and_inspect_snapshots_kib']<4224,'expanded own + all-inspect-spec scores, compatibility API and configuration: 4.125 MiB budget'
assert report['after']['after_6000_hovers_kib']-report['after']['after_4000_hovers_kib']<128,'post-warmup growth'
assert report['after']['decoded_items']<=report['after']['cache_limit']==24,'cache bound'
assert report['after']['with_40_raid_and_100_guild_snapshots_kib']-report['after']['with_player_and_inspect_snapshots_kib']<512,'100 compact guild records + raid snapshot budget'
assert report['after']['with_raid_rank_and_panel_kib']-report['after']['with_40_raid_and_1000_guild_snapshots_kib']<768,'active ranking and panel overhead budget'
assert report['after']['with_one_expanded_member_kib']-report['after']['with_40_raid_and_1000_guild_snapshots_kib']<768,'one expanded member does not decode the entire archive'
assert report['after']['with_40_raid_and_1000_guild_snapshots_kib']-report['after']['with_40_raid_and_100_guild_snapshots_kib']<1500,'compact archive growth for additional 900 members'
assert report['after']['guild_archive_records']==1000,'guild cache must support more than 100 members'
assert report['after']['after_2000_stranger_scores_kib']-report['after']['after_5_group_sessions_guild_retained_kib']<64,'stranger score history must not accumulate'
assert report['after']['after_guild_clear_kib']-report['after']['with_player_and_inspect_snapshots_kib']<256,'group-derived memory released; only fixed reusable panel widgets remain'
assert report['after']['after_2000_native_items_kib']-report['after']['before_native_item_stress_kib']<64,'unknown-item cache stays bounded across 2000 items'
report['budgets_passed']=True
path=ROOT/'tests/MEMORY-RESULTS.json'
path.write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
before,after=report['before'],report['after']
text=f'''ElvUI GearLens {report['after_version']} – memóriaellenőrzés

MÓDSZER
Eredeti Lua 5.1 futtató, 64 bites folyamat, helyettesített WoW UI.
A modul nélküli alaphoz képest mért Lua-memória, teljes szemétgyűjtés után.
Három külön futtatás mediánja. Ez nem élő WoW-kliensben mért RAM-foglalás.
A közösen használt ElvUI és Merfin könyvtárak memóriaigénye nincs benne.
Az új ElvUI InspectData saját Lua-kódja és adatai viszont benne vannak.
Az archívumpróba 35 nem nulla talentpozíciót / teljes aktív buildet és
valós item-link méretű gear-payloadot használ, GUID-onként eltérő rekordokkal.
A 1000 taghoz két szakma riportja és egy tömör GearLensScore is hozzá van adva.
További 2000 idegen karakter megtekintését is ellenőrzi, maradó előzmény nélkül.

EREDMÉNY                        0.1.0              0.9.3
Betöltés után                  {before['loaded_kib']/1024:.2f} MiB          {after['loaded_kib']/1024:.2f} MiB
6000 tooltip-megnyitás után     {before['after_6000_hovers_kib']/1024:.2f} MiB          {after['after_6000_hovers_kib']/1024:.2f} MiB
További 2000 Shift-csere után   {before['after_2000_shift_comparisons_kib']/1024:.2f} MiB          {after['after_2000_shift_comparisons_kib']/1024:.2f} MiB
Teljes tank gear + tanácsok    {before['after_full_tank_gear_advice_kib']/1024:.2f} MiB          {after['after_full_tank_gear_advice_kib']/1024:.2f} MiB
Saját + inspect pillanatkép    {before['with_player_and_inspect_snapshots_kib']/1024:.2f} MiB          {after['with_player_and_inspect_snapshots_kib']/1024:.2f} MiB

40 fős raid + 100 guildrekord                       {after['with_40_raid_and_100_guild_snapshots_kib']/1024:.2f} MiB
40 fős raid + 1000 guildrekord                      {after['with_40_raid_and_1000_guild_snapshots_kib']/1024:.2f} MiB
1000 guildrekord + rangsor és nyitott panel                {after['with_raid_rank_and_panel_kib']/1024:.2f} MiB
Alt elengedése után                                {after['after_alt_release_kib']/1024:.2f} MiB
Egy karakter lenyitott cserejavaslataival             {after['with_one_expanded_member_kib']/1024:.2f} MiB
5 csoportváltás után, csak guild-cache                {after['after_5_group_sessions_guild_retained_kib']/1024:.2f} MiB
2000 idegen karakter megtekintése után              {after['after_2000_stranger_scores_kib']/1024:.2f} MiB
Guild-cache törlése után (panel elemei megmaradnak)   {after['after_guild_clear_kib']/1024:.2f} MiB
Raid + guild pillanatképek többlete: {after['with_40_raid_and_100_guild_snapshots_kib']-after['with_player_and_inspect_snapshots_kib']:.2f} KiB.

Az induló Lua-memória csökkenése: {report['reduction_loaded_percent']:.1f}%.
A 4000. és 6000. tooltip közötti változás: {after['after_6000_hovers_kib']-after['after_4000_hovers_kib']:.2f} KiB.
A próbában a bemelegedés után folyamatos növekedést nem tapasztaltunk.

VÁLTOZTATÁSOK
- Mind a 12 118 tárgy megmaradt, tömör szöveges rekordokban.
- Legfeljebb 24 tárgy kibontott táblája marad a gyorsítótárban.
  A régi rekord kiszorítása nem törli a tárgy alapadatait.
- A hosszú forrásmegjegyzések a FORRASOK.txt fájlban maradnak;
  játék közben nincs rájuk szükség, ezért nem foglalnak Lua-memóriát.
- Nincs tárgyanként növekvő tooltip-előzmény. Legfeljebb 48 előkészített
  pontozási eredmény marad memóriában; felszerelés-/talentváltáskor ürül.
- A gemválasztás gyorsítótára legfeljebb 33 profil × 2 minőségkategória.
- Az ElvUI-beállítóoldal csak az ElvUI konfiguráció megnyitásakor épül fel.
- Elkészült csoportscan után nincs képkockánként futó gearfigyelés.
  Be nem olvasott tagokra egy korlátozott ütemű sor várakozik. A rangsor
  képkockánként egy tagot számol, majd leáll; az eredményt csak az Alt
  megnyitása idejére tartja meg. Elengedéskor törli, nincs Loot-előzmény.
- A panel legfeljebb 20 újrahasznált sort rajzol; a további sorok lapozhatók.
  Becsukáskor a részlet- és összesítőszövegek elengedődnek.
- A guild-archívum GUID-onként egy tömör szöveg. Nincs 100-as, 256 KiB-os
  vagy 30 napos kizárási korlát. Ténylegesen 1000 rekorddal is vizsgáltuk.
  A próba archívumának payloadja: {after['guild_archive_payload_bytes']/1024:.2f} KiB.
  A WoW SavedVariables betölti a mentést RAM-ba, és kilépéskor / reloadkor
  írja vissza. Tisztán lemezes, játék közben lapozott tár nem készíthető.
  Az archívum memóriaigénye a mentett tagok számával nő. Csak az aktuális
  party/raid és az éppen inspectelt tag adata bomlik ki; nincs teljes guild-UI.
- Guildtagonként egy tömör GearLensScore is mentett, spec/modellverzióval és
  bemeneti azonosítóval. Nem tárol külön gearmásolatot vagy számítási contextet.
- Kilépéskor a vendégek és csoporteredmények felszabadulnak. Nincsenek mentett
  statvektorok, gemtervek vagy tooltipelőzmények. A 2000 idegen megtekintése
  után sincs idegenarchívum. Nincs kényszerített GC a modulban.

ELLENŐRZÉSI KERET
Saját fejlesztői cél: alap / hover / tanktanácsok 4 MiB alatt; a 0.9.3-ban
bővített saját + összes inspect-spec, GLS API és konfiguráció 4.125 MiB alatt.
raid+100 guildrekord többlete 512 KiB alatt; további 900 tömör rekord
növekedése 1500 KiB alatt; aktív rangsor / panel többlete 768 KiB alatt. A fix panel-elemek a bezárás után is újrahasználhatók maradnak.
Legfeljebb 24 kibontott tárgy, bemelegedés után korlátozott növekedés.
Mindegyik teljesült ebben a próbában. Ez nem általános ElvUI-előírás.

A kliens mérete, memóriakezelése, a felület valódi elemei és a Lua
szemétgyűjtésének időzítése miatt a játékban más érték jelenhet meg.
A terhelés közbeni ideiglenes memória ennél magasabb lehet.
Élő 3.3.5a kliensben még kipróbálandó.
Részletes adatok: MEMORY-RESULTS.json.
'''
(ROOT/'MEMORIA.txt').write_text(text,encoding='utf-8-sig')
print(json.dumps({k:v for k,v in report.items() if not k.endswith('_runs') and k!='runtime_sha256'},indent=2))
