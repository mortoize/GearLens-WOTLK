"""Run the actual shipped Lua files under original Lua 5.1 semantics."""
from pathlib import Path
import json
import sys
import time
import hashlib
import re
from zipfile import ZipFile

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT.parent/'ui_work/test_deps'))
from lupa.lua51 import LuaRuntime

started=time.perf_counter()
lua=LuaRuntime(unpack_returned_tuples=True)
ns=lua.table()
load=lua.eval('function(code,name,ns) local f,e=loadstring(code,name);assert(f,e);return f(name,ns) end')
load((ROOT/'tests/wow335_mock.lua').read_text(encoding='utf-8'),'mock',ns)
service=ROOT.parent/'ElvUI_InspectData'
service_runtime=[n for n in (service/'ElvUI_InspectData.toc').read_text().splitlines() if n.endswith('.lua')]
service_base=lua.eval('function() collectgarbage("collect");return collectgarbage("count") end')()
for n in service_runtime:load((service/n).read_text(encoding='utf-8'),'ElvUI_InspectData/'+n,ns)
assert lua.globals().ElvUI[1].InspectData.apiVersion==3 and lua.globals().ElvUI[1].GearLens is None
service_alone_kib=round(lua.eval('function() collectgarbage("collect");return collectgarbage("count") end')()-service_base,2)
toc=(ROOT/'ElvUI_GearLens.toc').read_text(encoding='utf-8')
for name in (line for line in toc.splitlines() if line.endswith('.lua')):
    load((ROOT/name).read_text(encoding='utf-8'),name,ns)
result=load((ROOT/'tests/gearlens_tests.lua').read_text(encoding='utf-8'),'tests',ns)
model_result=load((ROOT/'tests/model_tests.lua').read_text(encoding='utf-8'),'model-tests',ns)
result+=model_result
revision_result=load((ROOT/'tests/revision_tests.lua').read_text(encoding='utf-8'),'revision-tests',ns)
result+=revision_result
group_result=load((ROOT/'tests/group_tests.lua').read_text(encoding='utf-8'),'group-tests',ns)
result+=group_result
profession_result=load((ROOT/'tests/profession_tests.lua').read_text(encoding='utf-8'),'profession-tests',ns)
result+=profession_result
score_result=load((ROOT/'tests/character_score_tests.lua').read_text(encoding='utf-8'),'character-score-tests',ns)
result+=score_result
live_result=load((ROOT/'tests/live_item_tests.lua').read_text(encoding='utf-8'),'live-item-tests',ns)
result+=live_result
# Independently compare every packed item with the original released data.
reference=lua.table()
with ZipFile(ROOT.parent/'ElvUI_GearLens_v0.1.0_beta.zip') as z:
    load(z.read('ElvUI_GearLens/Data.lua').decode('utf-8'),'reference',reference)
parity=lua.eval('''function(new,old)
    local function equal(a,b,path)
        if type(a)~="table" then assert(a==b,path);return end
        assert(type(b)=="table",path)
        for k,v in pairs(a) do equal(v,b[k],path.."."..tostring(k)) end
        for k in pairs(b) do assert(a[k]~=nil or k=="res",path.." extra "..tostring(k)) end
    end
    local count=0
    for id,m in pairs(old.items) do
        local current=new.items[id]
        local quality=current.q;current.q=nil
        local c,sub,inv=current.c,current.sub,current.inv
        -- Compare all original facts except corrected model-only identity enums.
        current.c=m.c;current.sub=m.sub;current.inv=m.inv
        equal(m,current,"item "..id)
        current.q=quality;current.c=c;current.sub=sub;current.inv=inv
        assert(type(quality)=="number" and quality>=0 and quality<=7,"quality "..id)
        count=count+1
    end
    equal(old.gems,new.gems,"gems")
    -- Synthetic enchant fixtures from the unit tests are outside the source data.
    for id,v in pairs(old.enchants) do equal(v,new.enchants[id],"enchant "..id) end
    for id,v in pairs(old.claims) do equal(v,new.claims[id],"claim "..id) end
    equal(old.limitMax,new.limitMax,"limits")
    return count
end''')
verified=parity(ns,reference)
ref=ROOT.parent/'reference_data/item-tooltip-research'
cache=json.loads((ref/'item-model-audit/itemcache-items.json').read_text(encoding='utf-8-sig'))
models={x['id']:x for x in json.loads((ref/'bp-db.json').read_text(encoding='utf-8-sig'))['items']}
qualities={}
resilience_count=0
identity_changes=[]
for iid in ns.itemRecords:
    expected=cache[str(iid)]['quality'] if str(iid) in cache else models[iid]['quality']
    actual=ns['items'][iid].q
    assert actual==expected,(iid,actual,expected)
    qualities[expected]=qualities.get(expected,0)+1
    expected_res=models[iid]['stats'][27] if iid in models else max([s['amount'] for s in cache[str(iid)]['stats'] if s['type']==35] or [0])
    assert (ns['items'][iid].s.res or 0)==expected_res,('resilience',iid)
    if expected_res:resilience_count+=1
    old=reference['items'][iid];cur=ns['items'][iid]
    if any(old[k]!=cur[k] for k in ['c','sub','inv']):
        assert str(iid) not in cache,('native identity changed',iid)
        m=models[iid]
        if m.get('rangedWeaponType'):
            rt=m['rangedWeaponType']
            expected_identity=(4,{4:8,5:7,7:9,9:10}[rt],28) if rt in (4,5,7,9) else (2,{1:2,2:18,3:3,6:16,8:19}[rt],25 if rt==6 else 26)
        else:
            expected_identity=(2,cur.sub,{1:21,2:13,3:22,4:17}[m['handType']])
        assert (cur.c,cur.sub,cur.inv)==expected_identity,('corrected model identity',iid)
        identity_changes.append(iid)
rank_source=json.loads((ROOT/'RANK-SOURCES.json').read_text(encoding='utf-8'))
with ZipFile('D:/Downloads/BiSGuide_4.0.0.zip') as z:
    original=z.read('BiSGuide/Data.lua').decode('utf-8-sig').replace('\r','')
progressions={int(a):set(map(int,re.findall(r'\d+',b))) for a,b in re.findall(r'^    \[(\d+)\] = \{([\d,\s]+)\}',original,re.M)}
for entry in rank_source['entries']:
    iid,p=entry['item'],entry['profile']
    actual=ns.rankings[iid][p]
    assert [actual[i] for i in range(1,4)]==[entry['kind'],entry['parent'],entry['origin']]
    if entry['kind'] in (3,4):
        assert iid in progressions[entry['parent']],('invented progression',entry)
        assert ns.rankings[entry['parent']][p][1]==(1 if entry['kind']==3 else 2)
eligibility=lua.eval('''function(A)
    local count=0
    for id,profiles in pairs(A.rankings) do for p in pairs(profiles) do
        local item=A:Item("item:"..id..":0:0:0:0:0:0:0:80")
        assert(item and A:Eligible(item,A.byID[p],{own=false}),"unusable classification "..id..":"..p)
        count=count+1
    end end
    return count
end''')
rank_count=eligibility(ns)
character_reference=json.loads((ROOT/'tests/CHARACTER-SCALES.json').read_text(encoding='utf-8'))
assert len(character_reference['profiles'])==len(ns.profiles)==33
for profile,outfit in character_reference['profiles'].items():
    assert abs(ns.characterAnchors[profile]-outfit['value'])<0.000001
    gear=lua.table()
    for slot,row in outfit['gear'].items():
        gear[int(slot)]=f"item:{row['item']}:{row['enchant']}:0:0:0:0:0:0:80"
    ids=[row['item'] for row in outfit['gear'].values()]
    assert len(ids)==len(set(ids)),('duplicate reference item',profile)
    for slot,link in gear.items():
        item=ns.Item(ns,link)
        assert ns.Eligible(ns,item,ns.byID[profile],lua.table_from({'own':False})),('reference unusable',profile,slot)
        assert not ns.SlotConflict(ns,item,int(slot),lua.table_from({'equipped':gear})),('reference unique conflict',profile,slot)
from legacy_calibration import verify
legacy_verified=verify(ns,character_reference,LuaRuntime,lua)
service_toc=(service/'ElvUI_InspectData.toc').read_text(encoding='utf-8')
service_version=re.search(r'^## Version: (.+)$',service_toc,re.M)[1]
with ZipFile(ROOT.parent/f'ElvUI_InspectData_v{service_version.replace("-", "_")}.zip') as packaged_service:
    for name in service_runtime:
        assert packaged_service.read(f'ElvUI_InspectData/{name}')==(service/name).read_bytes()
report={'version':ns.version,'runtime':lua.eval('_VERSION'),'assertions':result,'seconds':round(time.perf_counter()-started,3),
        'model_assertions':model_result,
        'revision_assertions':revision_result,
        'group_assertions':group_result,
        'profession_assertions':profession_result,
        'character_score_assertions':score_result,
        'native_item_and_legacy_gs_assertions':live_result,
        'whole_outfit_references_verified':len(character_reference['profiles']),
        'legacy_gs_calibrations_verified':legacy_verified,
        'resilience_records_verified':resilience_count,
        'original_item_records_verified':verified,
        'quality_records_verified':sum(qualities.values()),'quality_counts':qualities,
        'model_identity_corrections':identity_changes,
        'classification_pairs_verified':rank_count,'pre_bis_pairs':rank_source['counts']['3'],
        'alternative_pre_bis_pairs':rank_source['counts']['4'],
        'runtime_sha256':{n:hashlib.sha256((ROOT/n).read_bytes()).hexdigest() for n in toc.splitlines() if n.endswith('.lua')},
        'service_runtime_sha256':{n:hashlib.sha256((service/n).read_bytes()).hexdigest() for n in service_runtime},
        'service_loaded_without_gearlens':True,'service_alone_cold_kib':service_alone_kib,
        'service_package_verified':service_version,
        'live_client_tested':False}
print(json.dumps({k:v for k,v in report.items() if k not in ['runtime_sha256','model_identity_corrections']},indent=2))
print('Corrected model-only identities:',len(identity_changes))
(ROOT/'tests/RESULTS.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
