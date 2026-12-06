"""Read-only snapshot roles and GuildDKP fallback never parse full outfits."""
from pathlib import Path
import os,unittest,zipfile
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[1]
def read(addon,name):
    archive=os.environ.get('GEARLENS_TEST_ARCHIVE' if addon=='ElvUI_GearLens' else 'GUILDDKP_TEST_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive) as z:return z.read(addon+'/'+name).decode('utf-8-sig')
    return (ROOT.parent/addon/'Source'/addon/name).read_text('utf-8-sig')
def env():
    l=LuaRuntime(unpack_returned_tuples=True)
    l.execute('''G={byID={},talentLocations={DEATHKNIGHT={vampiricBlood={1,1,1},willOfTheNecropolis={1,2,1},dancingRuneWeapon={1,3,1},frigidDreadplate={2,1,1}},DRUID={naturalReaction={2,1,1}}}}
      G.inspect={TalentRank=function(_,r,t,y,x)return tonumber(r.ranks:match('; '..t..':'..y..':'..x..':(%d+);'))or 0 end}
      function record(c,i,ranks)return {class=c,specIndex=i,ranks=ranks or '',state='U'}end
      ElvUI={{GearLens=G,InspectData=G.inspect}};A={Name=function(n)return n end}
      function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
      function UnitName()return 'Owner'end;function UnitGroupRolesAssigned()return NativeRole or 'NONE'end
      function G:ReadGearContext()error('role lookup must not parse items')end
      function G:ReadProfessionReport()end
      G.FinalizeRaidRewards=function()end
    ''')
    l.eval('function(s,n)assert(loadstring(s))("ElvUI_GearLens",n)end')(read('ElvUI_GearLens','Context.lua'),l.globals().G)
    # No addon init or finance call is made by loading this definitions-only file.
    l.eval('function(s,n)assert(loadstring(s))("ElvUI_GuildDKP",n)end')(read('ElvUI_GuildDKP','RaidBonuses.lua'),l.globals().A)
    return l
class RoleProjectionTests(unittest.TestCase):
    def test_talent_roles_include_dk_tanks_dps_and_feral_without_item_reads(self):
        l=env();l.execute('''assert(G:ObservedProfile(record('WARRIOR',3))=='PROTWAR')
          assert(G:ObservedProfile(record('PALADIN',1))=='HOLYPAL')
          assert(G:ObservedProfile(record('DEATHKNIGHT',1,'; 1:1:1:1;'))=='BTANK')
          assert(G:ObservedProfile(record('DEATHKNIGHT',1,'; 1:3:1:1;'))=='BDPS')
          assert(G:ObservedProfile(record('DEATHKNIGHT',2,'; 2:1:1:1;'))=='FTANK')
          assert(G:ObservedProfile(record('DEATHKNIGHT',3))=='UH')
          assert(G:ObservedProfile(record('DRUID',2,'; 2:1:1:3;'))=='BEAR')
          assert(G:ObservedProfile(record('DRUID',2))=='CAT')''')
    def test_ambiguous_hybrids_require_a_matching_metric_or_evaluated_snapshot(self):
        l=env();l.execute('''local r=record('DEATHKNIGHT',2)
          assert(G:ObservedProfile(r)==nil)
          G.byID.FDPS={id='FDPS',class='DEATHKNIGHT',role='DPS'}
          G.inspect.ReadMetric=function(_,v)if v==r then return {profile='FDPS'}end end
          assert(G:ObservedProfile(r)=='FDPS');assert(G:ObservedProfile(record('DEATHKNIGHT',2))==nil)
          G.observedProfiles=setmetatable({[r]='FTANK'},{__mode='k'});assert(G:ObservedProfile(r)=='FTANK')
          assert(G:ObservedProfile(record('WARRIOR',0))==nil)''')
    def test_guilddkp_25_remote_roles_use_projection_and_native_role_stays_authoritative(self):
        l=env();l.execute('''local n=0
          G.byID.PROTWAR={class='WARRIOR',id='PROTWAR',role='TANK'}
          G.inspect.GetCharacter=function()n=n+1;return record('WARRIOR',3)end
          G.ContextFromRecord=function()error('old expensive fallback')end
          for i=1,25 do local role,source=A.DetectRaidRole('Member'..i,'raid'..i);assert(role=='TANK' and source=='GearLens')end
          assert(n==25);NativeRole='HEALER';assert(A.DetectRaidRole('Member','raid1')=='HEALER' and n==25)
          NativeRole='NONE';G.inspect.GetCharacter=function()return record('DEATHKNIGHT',2)end
          assert(A.DetectRaidRole('Unknown','raid2')==nil)''')
if __name__=='__main__':unittest.main()
