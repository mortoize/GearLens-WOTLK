"""Actual full own TOCs, native service callbacks and synthetic item metadata."""
from pathlib import Path
import os,zipfile
from lupa.lua51 import LuaRuntime
R=Path(__file__).resolve().parents[1];D=R/'Development';B=R.parent.parent;S=R/'Source/ElvUI_GearLens'
def game(legacy=False,group_reference=None):
 v=LuaRuntime(unpack_returned_tuples=True);ns=v.table();load=v.eval('function(s,n,a)return assert(loadstring(s,"@"..n))(n,a)end')
 load((R/'Development/tests/wow335_mock.lua').read_text('utf-8-sig'),'wow335_mock.lua',ns)
 def raw(name):
  if group_reference and name=='Group.lua':return(D/'tests'/group_reference).read_text('utf-8-sig')
  if legacy and name=='Group.lua':return(D/'tests/group_ranking_before.lua').read_text('utf-8-sig')
  archive=os.environ.get('GEARLENS_GROUP_TEST_ARCHIVE')
  if archive:
   with zipfile.ZipFile(archive)as z:return z.read('ElvUI_GearLens/'+name).decode('utf-8-sig')
  source=Path(os.environ.get('GEARLENS_GROUP_TEST_SOURCE',str(S)))
  return(source/name).read_text('utf-8-sig')
 for folder,addon in [(R.parent/'ElvUI_InspectData/Source/ElvUI_InspectData','ElvUI_InspectData'),(S,'ElvUI_GearLens')]:
  for row in(raw(addon+'.toc')if addon=='ElvUI_GearLens'else(folder/(addon+'.toc')).read_text('utf-8-sig')).splitlines():
   if row.endswith('.lua'):load(raw(row) if addon=='ElvUI_GearLens'else(folder/row).read_text('utf-8-sig'),row,ns)
 v.globals().A=ns
 v.execute('''
   -- Native OnHide fires on a visibility transition. The shared historical
   -- widget mock also fires it when already hidden; keep this fixture native.
   local hide=A.card.Hide
   A.card.Hide=function(self,...)if self:IsShown()then return hide(self,...)end end
   I=ElvUI[1].InspectData;Clock=100;Epoch=1000000
   GetTime=function()return Clock end;time=function()return Epoch end
   UnitGUID=function(unit)if unit=='player'or unit=='raid1'then return 'Self'end;local n=unit and unit:match('raid(%d+)');return n and 'Member'..n end
   UnitName=function(unit)return UnitGUID(unit)end
   UnitIsUnit=function(a,b)return UnitGUID(a)==UnitGUID(b)end
   GetNumRaidMembers=function()return GroupCount or 0 end
   GetNumPartyMembers=function()return 0 end
   local native=A.LiveItem;FixtureItems={}
   A.LiveItem=function(self,link)local id=tonumber(link:match('item:(%d+)'));return FixtureItems[id]or native(self,link)end
   for i,sp in ipairs({80,100,150})do FixtureItems[995000+i]={c=4,sub=0,inv=11,mask=4294967295,faction=0,level=80,itemLevel=264,
    limit=0,unique=false,set=0,special=false,s={sp=sp,int=20,sta=40},sockets={},bonus={},q=4,effects={},unknownEffects=false}end
   function Link(i)return 'item:'..(995000+i)..':0:0:0:0:0:0:0:80'end
   function Record(unit,stamp)
    local id=UnitGUID(unit)
    return {guid=id,name=id,class='PRIEST',level=80,race='Orc',faction='Horde',activeGroup=1,
     points={1,0,0},pointsText='1/0/0',ranks=';1:1:1:1;',specIndex=1,state='U',stamp=stamp or Epoch,
     gearComplete=true,talentsComplete=true,equipment={[11]=Link(1),[12]=Link(2)},gems={},
     gear='11='..Link(1):sub(6)..',0,0,0,0;12='..Link(2):sub(6)..',0,0,0,0'}
   end
   function Seed(n)
    A:ReleaseGroupRanking();MOCK_EQUIPPED[11]=Link(1);MOCK_EQUIPPED[12]=Link(2);A:RefreshContext()
    I.preparingMetrics=true;GroupCount=n;I:RefreshGroup()
    for i=1,n do local unit=i==1 and'player'or'raid'..i;I:Commit(unit,Record(unit))end
    I.preparingMetrics=nil;Item=A:Item(Link(3));assert(Item and I.group and #I.group.order==n)
   end
   function TickRank()if A.rankWorker then A.rankWorker:Fire('OnUpdate',.016)end end
   function SyncRecordGear(r)
    local parts={}
    for slot=1,18 do if slot~=4 and r.equipment[slot]then
     local ids=r.gems[slot]or{};parts[#parts+1]=slot..'='..r.equipment[slot]:sub(6)..','..(ids[1]or 0)..','..(ids[2]or 0)..','..(ids[3]or 0)..','..(ids[4]or 0)
    end end
    r.gear=table.concat(parts,';')
   end
   function FinishRank()
    local rank=A:GroupRanking(Item)
    for i=1,100 do if not rank.pending then break end;TickRank()end
    assert(not rank.pending,'Rank did not complete');return rank
   end
   function Canon(value)
    if type(value)=='number'then return string.format('%.17g',value)end
    if type(value)~='table'then return type(value)..':'..tostring(value)end
    local keys={};for k in pairs(value)do keys[#keys+1]=k end
    table.sort(keys,function(a,b)return type(a)..tostring(a)<type(b)..tostring(b)end)
    local rows={};for _,k in ipairs(keys)do rows[#rows+1]=Canon(k)..'='..Canon(value[k])end
    return '{'..table.concat(rows,';')..'}'
   end
   function RankBook(rank)return Canon({rows=rank.rows,pending=rank.pending,total=rank.total,missing=rank.missing,page=rank.page})end
 ''')
 return v
def socketed(v):
 v.execute('''
  local slots={[1]=1,[2]=2,[3]=3,[5]=5,[6]=6,[7]=7,[8]=8,[9]=9,[10]=10,[11]=11,[12]=11,[13]=12,[14]=12,[15]=16,[16]=21,[17]=23,[18]=28}
  for slot,inv in pairs(slots)do
   local id=996000+slot;FixtureItems[id]={c=inv==21 and 2 or 4,sub=inv==21 and 4 or 0,inv=inv,mask=4294967295,faction=0,level=80,itemLevel=264,
    limit=0,unique=false,set=0,special=false,s={sp=80,int=30,sta=40},sockets={2,4,8},bonus={sp=7},q=4,effects={},unknownEffects=false}
   MOCK_EQUIPPED[slot]='item:'..id..':0:0:0:0:0:0:0:80'
  end
  FixtureItems[995003].sockets={2,4,8};FixtureItems[995003].bonus={sp=7}
  A:RefreshContext();I.preparingMetrics=true
  for i=1,GroupCount do
   local unit=i==1 and'player'or'raid'..i;local r=Record(unit);r.equipment={};r.gear=''
   for slot,link in pairs(MOCK_EQUIPPED)do r.equipment[slot]=link;r.gear=r.gear..slot..'='..link:sub(6)..',0,0,0,0;'end
   I:Commit(unit,r)
  end
  I.preparingMetrics=nil;Item=A:Item(Link(3))
 ''')
