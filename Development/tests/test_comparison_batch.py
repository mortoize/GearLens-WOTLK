"""Production evaluator parity, cooperative yield and error cleanup, synthetic gear."""
from pathlib import Path
import argparse,json
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser();parser.add_argument('--source',type=Path);args=parser.parse_args()
SRC=args.source or ROOT/'Source/ElvUI_GearLens';T=ROOT/'Development/tests'
v=LuaRuntime(unpack_returned_tuples=True);ns=v.table()
load=v.eval('function(s,n,ns)assert(loadstring(s,"@"..n))(n,ns)end')
load((T/'wow335_mock.lua').read_text('utf-8-sig'),'mock',ns)
service=ROOT.parent/'ElvUI_InspectData/Source/ElvUI_InspectData'
for folder,name in [(service,'ElvUI_InspectData'),(SRC,'ElvUI_GearLens')]:
    for row in (folder/(name+'.toc')).read_text('utf-8-sig').splitlines():
        if row.endswith('.lua'):load((folder/row).read_text('utf-8-sig'),row,ns)
for name in ['Data.lua','ItemStore.lua']:
    load((ROOT/'Development/native-model-fixtures'/name).read_text('utf-8-sig'),name,ns)
checks=v.execute('''
local checks=0;local function check(x,msg)checks=checks+1;assert(x,msg)end
local A=ElvUI[1].GearLens;local native=A.LiveItem
function A:LiveItem(link)local id=tonumber(link:match("item:(%d+)"));local m=self.items[id];if m and m.q~=7 then return m end;return native(self,link)end
local p=A.byID.DISC;local c={own=true,modelEnabled=true,class="PRIEST",activeProfile="DISC",level=80,faction=1,skills={},equipped={},talents={},actualItems={},colors={},gemCounts={},raidSpellHit=3,raidHaste=1.05*1.03,revision=1}
local invs={[1]=1,[2]=2,[3]=3,[5]=5,[6]=6,[7]=7,[8]=8,[9]=9,[10]=10,[11]=11,[12]=11,[13]=12,[14]=12,[15]=16,[16]=21,[17]=23,[18]=28}
for slot,inv in pairs(invs)do
 local id=990000+slot;A.items[id]={c=inv==21 and 2 or 4,sub=inv==21 and 4 or 0,inv=inv,mask=4294967295,faction=0,level=80,limit=0,unique=false,set=0,special=false,s={sp=80,int=30,sta=40},sockets={2,4,8},bonus={sp=7},q=4}
 c.equipped[slot]="item:"..id..":0:0:0:0:0:0:0:80"
end
A:ReadGearContext(c);A.context=c
local cases={};local ids={};for id in pairs(A.itemRecords)do ids[#ids+1]=id end;table.sort(ids)
for _,id in ipairs(ids)do
 local item=A:Item("item:"..id..":0:0:0:0:0:0:0:80")
 local slot=item and ({[1]=1,[5]=5,[20]=5,[12]=13,[11]=11})[item.meta.inv]
 if slot and id>40000 and A:Eligible(item,p,c) then
  local old=A:Item(c.equipped[slot]);local result,reason=A:Compare(item,old,slot,p,c,true)
  cases[#cases+1]={item=item,old=old,slot=slot,result=result,reason=reason};if #cases>=60 then break end
 end
end
check(#cases==60,"broad candidate fixture")
local batch=A:CreateComparisonBatch(c,p);local clock=0
function debugprofilestop()clock=clock+.05;return clock end
local parent=coroutine.create(function()
 for _,x in ipairs(cases)do
  local result,reason=A:CompareInBatch(batch,x.item,x.old,x.slot)
  check((result==nil)==(x.result==nil),"same unavailable state")
  if result then for _,field in ipairs({"new","old","delta","pct","status","reason","uncertain","partial","clearsOffhand"})do
   local a,b=result[field],x.result[field]
   check(type(a)=="number" and type(b)=="number" and math.abs(a-b)<1e-8 or a==b,"same batch numerical/metadata field "..field)
  end else check(reason==x.reason,"same unavailable reason")end
 end
end)
local resumes=0
while coroutine.status(parent)~="dead"do local ok,err=coroutine.resume(parent);check(ok,err);resumes=resumes+1;check(A.comparisonBatch==nil,"no active batch escapes a yield");assert(resumes<100000)end
check(resumes>1,"real evaluator yields through nested coroutine boundary")
check((batch.baselineCount or 0)<=64,"bounded baseline cache")
local original=A.Compare;A.Compare=function()error("fixture evaluator failure")end
local co=coroutine.create(function()local result,reason=A:CompareInBatch(batch,cases[1].item,cases[1].old,cases[1].slot);check(not result and reason:find("fixture evaluator failure",1,true),"error is returned by coroutine boundary")end)
check(coroutine.resume(co),"error does not escape consumer");check(A.comparisonBatch==nil,"failure releases batch ownership");A.Compare=original
local nextJob=coroutine.create(function()check(A:CompareInBatch(batch,cases[1].item,cases[1].old,cases[1].slot)~=nil,"batch can run after prior evaluator failure")end)
while coroutine.status(nextJob)~="dead"do check(coroutine.resume(nextJob),"recovery resumes safely")end
return checks
''')
print(json.dumps({'passed':True,'checks':checks,'lua':'5.1','live_client_tested':False}))

# Run the actual tooltip scheduler on each VM, including a miss and yield.
from lupa import lua51,luajit21
for engine in [lua51,luajit21]:
    vm=engine.LuaRuntime(unpack_returned_tuples=True)
    vm.execute('''
      function CreateFrame()return {SetScript=function(self,k,f) self[k]=f end}end
      function debugprofilestop()return 1 end
      A={classBits={DK=32},HasFlag=function()return true end}
      reads=0
      function GetItemInfo(link)
          reads=reads+1
          if reads==1 then return end
          return link,link,4,link=='item:5:0' and 264 or 200
      end
      MortoizeLabMeter={version=1,gear=true,Count=function(self,tag,k,n)
          assert(tag=='GLS');self[k]=(self[k]or 0)+n end}
      function A:DrawMain()
          local r={type=5,itemlevel=250}
          local p={class="DK"}
          local i={link='item:5:0',meta={inv=5,level=80}}
          assert(not self:EnchantAllowed(r,i,p))
          for x=1,100 do assert(self:EnchantAllowed(r,i,p)) end
          assert(reads==2)
          coroutine.yield()
          assert(self:EnchantAllowed(r,i,p) and reads==3)
          i.link='item:5:1'
          assert(not self:EnchantAllowed(r,i,p) and reads==4)
      end
    ''')
    for part in ['Enhancements.lua','TooltipWork.lua']:
        vm.execute((SRC/part).read_text('utf-8-sig'),'ElvUI_GearLens',vm.globals().A)
    vm.execute('''
        A:DrawMain({})
        for i=1,2 do A.tooltipWorkFrame:OnUpdate() end
        local m=MortoizeLabMeter
        assert(not A.lastTooltipWorkError,A.lastTooltipWorkError)
        assert(A:TooltipWorkPending()==0 and m.hit==99 and m.read==4 and m.request==103 and m.queued==1)
        m.Count=error
        A:DrawMain({});A:CancelTooltipWork()
        assert(reads==4)
    ''')

    for part in ['LegacyScore.lua','CharacterScore.lua']:
        vm.execute((SRC/part).read_text('utf-8-sig'),'ElvUI_GearLens',vm.globals().A)
    vm.execute('''
        local ready,seen={},{}
        local rec={class='HUNTER',equipment={},guid='target'}
        for i=1,18 do if i~=4 then rec.equipment[i]='item:'..i..':0:0:0:0:0:-19:42:80' end end
        function GetItemInfo(link)
            seen[link]=(seen[link] or 0)+1
            if ready[link] then
                local slot=tonumber(link:match('item:(%d+)'))
                return 'x',link,2+slot%3,165,nil,nil,nil,nil,slot==16 and 'INVTYPE_2HWEAPON' or 'INVTYPE_HEAD'
            end
        end
        local gs,il,pending=A:LegacyOutfitScore(rec)
        assert(not gs and not il and pending)
        for i,link in pairs(rec.equipment)do assert(seen[link]==1);ready[link]=true end
        gs,il,pending=A:LegacyOutfitScore(rec)
        assert(gs>0 and il==165 and not pending)
        for i,link in pairs(rec.equipment)do assert(seen[link]==2) end
    ''')
