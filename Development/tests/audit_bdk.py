"""Read-only regression probe for emblem/BDK gear; no saved Lua is executed."""
from pathlib import Path
import json
import re
import sys

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT.parent/'ui_work/test_deps'))
from lupa.lua51 import LuaRuntime

def table_at(text,key):
    m=re.search(r'\["'+re.escape(key)+r'"\]\s*=\s*\{',text)
    if not m:return ''
    start=m.end();depth=1;i=start
    while i<len(text):
        ch=text[i]
        if ch=='"':
            i+=1
            while i<len(text):
                if text[i]=='\\':i+=2;continue
                if text[i]=='"':break
                i+=1
        elif ch=='{':depth+=1
        elif ch=='}':
            depth-=1
            if depth==0:return text[start:i]
        i+=1
    raise ValueError('unterminated saved data table')

L=LuaRuntime(unpack_returned_tuples=True);A=L.table()
load=L.eval('function(s,n,a) return assert(loadstring(s,n))(n,a) end')
load((ROOT/'tests/wow335_mock.lua').read_text(encoding='utf-8'),'mock',A)
for n in (ROOT/'ElvUI_GearLens.toc').read_text().splitlines():
    if n.endswith('.lua'):load((ROOT/n).read_text(encoding='utf-8'),n,A)
stat=L.eval('function(A,id,p) local i=A:Item("item:"..id..":0:0:0:0:0:0:0:80");if i then local v=A:Score(i,A.byID[p],{own=true,class="DEATHKNIGHT",level=80,faction=1,skills={},equipped={}});return v,i.meta.inv end end')
ref=ROOT.parent/'reference_data/item-tooltip-research'
models={x['id']:x for x in json.loads((ref/'bp-db.json').read_text(encoding='utf-8-sig'))['items']}
cache=json.loads((ref/'item-model-audit/itemcache-items.json').read_text(encoding='utf-8-sig'))
def name(i):return (cache.get(str(i)) or models.get(i,{})).get('name',str(i))
base=Path('E:/world of warcraft 3.3.5a hd/WTF/Account')
files=sorted(base.rglob('DataStore_Containers.lua'),key=lambda p:p.stat().st_mtime,reverse=True)
bags=set()
if files:
    char=table_at(files[0].read_text(encoding='utf-8-sig'),'Default.Icecrown.Mortoize')
    for b in range(5):
        body=table_at(table_at(char,'Bag'+str(b)),'ids')
        bags.update(map(int,re.findall(r'^\s*(?:\[\d+\]\s*=\s*)?(\d+)\s*,',body,re.M)))
print('Saved bag sample (not live inventory):')
for i in sorted(bags):
    result=stat(A,i,'BTANK')
    if result and result[0] is not None:
        print(i,name(i),round(result[0],2),'slot',result[1])
print('Frost-emblem regression pairs:')
for tank,dd in [(50466,50467),(50991,50987),(50968,50965),(50356,50355),(51305,51310),(51307,51311),(51308,51313)]:
    print(name(tank),stat(A,tank,'BTANK'),'vs',name(dd),stat(A,dd,'BTANK'))
