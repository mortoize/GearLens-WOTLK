"""Equivalent reference scoring and bounded invalidation on both real engines."""
from pathlib import Path
import importlib,os,unittest,zipfile
ROOT=Path(__file__).resolve().parents[1]

def game(engine):
    vm=importlib.import_module('lupa.'+engine).LuaRuntime(unpack_returned_tuples=True)
    archive=os.environ.get('GEARLENS_REFERENCE_ARCHIVE')
    def raw(name):
        if archive:
            with zipfile.ZipFile(archive) as z:return z.read('ElvUI_GearLens/'+name).decode('utf-8-sig')
        return (ROOT/'Source/ElvUI_GearLens'/name).read_text(encoding='utf-8-sig')
    load=vm.eval('function(s,a) return assert(loadstring(s))("ElvUI_GearLens",a) end')
    a=vm.table();load(raw('ReferenceScales.lua'),a);load(raw('Evaluation.lua'),a)
    vm.globals().A=a;vm.globals().Current=a.Usefulness
    load((ROOT/'Development/tests/usefulness_before.lua').read_text(encoding='utf-8'),a)
    vm.globals().Before=a.Usefulness;a.Usefulness=vm.globals().Current
    return vm

class ReferenceKernelTests(unittest.TestCase):
    def test_all_shipped_profiles_slots_scores_and_extension_shapes(self):
        for engine in ('lua51','luajit21'):
            with self.subTest(engine=engine):
                game(engine).execute('''
                  local n=0
                  for id in pairs(A.referenceScales) do
                    n=n+1
                    for inv=0,30 do
                      for _,score in ipairs({-100,0,1,1.25,100,10000,math.huge}) do
                        local item,p={meta={inv=inv}},{id=id}
                        assert(Current(A,item,p,score)==Before(A,item,p,score))
                      end
                    end
                  end
                  assert(n==33,'Real compiled reference data was not exercised')
                  for _,wanted in ipairs({0,-1,.5,1,15,16,30,'1'})do
                    local c={referenceScales={x='1,,bad,0,-1,50,'..string.rep('2,',40)},RankSlot=function()return wanted end}
                    assert(Current(c,{}, {id='x'},10)==Before(c,{}, {id='x'},10))
                  end
                  local wrapper={gmatch=function()return string.gmatch('2,4,8','[^,]+')end}
                  local c={referenceScales={x=wrapper},RankSlot=function()return 2 end}
                  assert(Current(c,{}, {id='x'},3)==Before(c,{}, {id='x'},3))
                ''')

    def test_mutation_replacement_missing_and_eviction(self):
        for engine in ('lua51','luajit21'):
            with self.subTest(engine=engine):
                game(engine).execute('''
                  local c={referenceScales={x='2,4'},RankSlot=function()return 1 end};local p={id='x'}
                  assert(Current(c,{},p,1)==.5)
                  c.referenceScales.x='4,8';assert(Current(c,{},p,1)==.25)
                  c.referenceScales={x='8,16'};assert(Current(c,{},p,1)==.125)
                  c.referenceScales.x=nil;assert(Current(c,{},p,1)==0)
                  for i=1,1000 do c.referenceScales.x=i..',2';assert(Current(c,{},p,1)==Before(c,{},p,1))end
                  local function up(fn,key)
                    for i=1,20 do local n,v=debug.getupvalue(fn,i);if n==key then return v end end
                    error('Missing private test boundary '..key)
                  end
                  local cache=up(up(Current,'ceilingFor'),'scaleCache');local count=0
                  for _,v in pairs(cache)do count=count+1;assert(#v<=15)end
                  assert(count<=64)
                  c.referenceScales.x='2,4';assert(Current(c,{},p,1)==.5)
                  assert(MortoizeLuaLabDB==nil and ElvUI_GearLensDB==nil)
                ''')

if __name__=='__main__':unittest.main(verbosity=2)
