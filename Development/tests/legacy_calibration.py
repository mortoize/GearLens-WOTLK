"""Check all GLS calibration targets against the installed, original GS code.

The original source is read-only and is never copied into the release ZIP.
"""
from pathlib import Path
import re

def verify(ns, reference, LuaRuntime, runtime=None):
    path=Path('E:/world of warcraft 3.3.5a hd/Interface/AddOns/GearScoreLite')
    legacy=LuaRuntime(unpack_returned_tuples=True)
    legacy.execute('floor=math.floor;tinsert=table.insert;GS_Settings={Detail=-1};function UnitName() return "Fixture" end;function GetRealmName() return "Icecrown" end;function UnitIsPlayer() return true end')
    legacy.execute((path/'informationLite.lua').read_text(encoding='latin-1'))
    source=(path/'GearScoreLite.lua').read_text(encoding='latin-1')
    source=source[source.index('function GearScore_GetScore('):source.index('function GearScore_HookSetUnit(')]
    legacy.execute(source)
    current={}
    def info(link):
        match=re.search(r'item:(\d+)',link or '')
        if not match:return
        iid=int(match[1]);meta=ns['items'][iid]
        # The calibration audit carries the pinned native item level.
        level=current['levels'][iid]
        payload=re.search(r'item:([^|]+)',link)[0]
        full='|cffa335ee|H'+payload+'|h[Fixture item]|h|r'
        return 'Fixture item',full,meta.q,level,80,'Armor','Fixture',1,ns.invLocations[meta.inv],''
    legacy.globals().GetItemInfo=info
    previous_info=runtime.globals().GetItemInfo if runtime else None
    if runtime:runtime.globals().GetItemInfo=info
    legacy.globals().GetInventoryItemLink=lambda unit,slot:current['gear'].get(slot)
    legacy.globals().UnitClass=lambda unit:('Class',current['class'])
    count=0
    if runtime:
        for value in (1,1000,1001,2000,2001,3000,3001,4000,4001,5000,5001,5999,6500):
            expected=legacy.globals().GearScore_GetQuality(value)
            actual=ns.LegacyQuality(ns,value)
            assert all(abs(actual[i]-expected[i])<0.0000001 for i in range(3)),('GS color mismatch',value,actual,expected)
    for profile,outfit in reference['profiles'].items():
        current['class']=ns.byID[profile]['class']
        current['gear']={int(slot):'item:'+str(row['item'])+':'+str(row['enchant'])+':0:0:0:0:0:0:80' for slot,row in outfit['gear'].items()}
        current['levels']={row['item']:row['item_level'] for row in outfit['gear'].values()}
        actual,_=legacy.globals().GearScore_GetScore('Fixture','fixture')
        assert actual==outfit['legacy_gs']==ns.characterGSAnchors[profile],('GS calibration mismatch',profile,actual,outfit['legacy_gs'])
        if runtime:
            record=runtime.table_from({'class':current['class'],'equipment':runtime.table_from(current['gear'])})
            embedded,_=ns.LegacyOutfitScore(ns,record)
            assert embedded==actual,('embedded GS mismatch',profile,embedded,actual)
        count+=1
    if runtime:runtime.globals().GetItemInfo=previous_info
    return count
