"""Score providers must not promote readable but unverified appearance gear."""
from pathlib import Path
import os
import unittest
import zipfile
from lupa.lua51 import LuaRuntime

ROOT=Path(__file__).resolve().parents[1]


def fixture(verified):
    v=LuaRuntime(unpack_returned_tuples=True)
    v.execute('''
      R={guid='G',class='HUNTER',captureVerified=true};Writes=0;ContextReads=0
      I={captureEvidenceVersion=1,GetCharacter=function()return R,'C'end,
        IsCaptureVerified=function(_,r)return r.captureVerified end,
        GetMetric=function(_,key,provider)return provider=='GearScore'and{value=3583,version=1,signature='GearScoreLite-3x04'}or
          {value=3024,profile='MM',version=6,signature='native6:effects2:123',partial=false}end,
        Fingerprint=function()return'123'end,SetMetric=function()Writes=Writes+1;return true end}
      A={inspect=I,characterFormulaVersion=6,byID={MM={}},L=function(s)return s end,invLocations={},context={},
        Settings=function()return {gsCompatibility=false}end,
        ContextFromRecord=function()ContextReads=ContextReads+1;error('unexpected raw appearance scoring')end}
      UnitGUID=function(u)return u=='player'and'P'or'G'end;UnitName=function()return'Owner'end
      ElvUI={{InspectData=I}};GetTime=function()return 100 end
    ''')
    v.globals().R.captureVerified=verified
    for name in ['LegacyScore.lua','CharacterScore.lua','Compatibility.lua','Group.lua']:
        archive=os.environ.get('GEARLENS_TEST_ARCHIVE')
        if archive:
            with zipfile.ZipFile(archive)as z:s=z.read('ElvUI_GearLens/'+name).decode('utf-8-sig')
        else:s=(ROOT/'Source/ElvUI_GearLens'/name).read_text('utf-8-sig')
        v.eval('function(s,a)assert(loadstring(s))("GearLens",a)end')(s,v.globals().A)
    return v


class CaptureQualityTests(unittest.TestCase):
    def test_compatibility_api_reuses_retained_foreign_score_without_inspect(self):
        v=fixture(True)
        v.execute('''
          I.recentForeignVersion=1;I.RecentRecord=function()return R end
          I.Request=function()error('Retained native score started another inspect')end
          A.LegacyOutfitScore=function()return 6447,274 end
        ''')
        self.assertEqual((6447,274),v.eval("A.gsBridge.GearScore_GetScore('Hunter','target')"))

    def test_unverified_appearance_does_not_return_cached_gs_or_gls(self):
        v=fixture(False)
        self.assertIsNone(v.eval("A:LegacyCharacterScore('target')"))
        value,state,reason=v.eval("A:CharacterScore('target')")
        self.assertIsNone(value)
        self.assertEqual('C',state)
        self.assertTrue(reason)
        self.assertEqual((0,0),v.eval('Writes,ContextReads'))

    def test_verified_input_retains_original_distinct_score_values(self):
        v=fixture(True)
        self.assertEqual(3583,v.eval("A:LegacyCharacterScore('target')"))
        score,state=v.eval("A:CharacterScore('target')")
        self.assertEqual((3024,'MM','C'),(score.value,score.profile,state))
        self.assertEqual((0,0),v.eval('Writes,ContextReads'))

    def test_provider_can_revoke_quality_without_mutating_snapshot(self):
        v=fixture(True)
        v.execute('I.IsCaptureVerified=function()return false end')
        self.assertIsNone(v.eval("A:LegacyCharacterScore('target')"))
        self.assertIsNone(v.eval("(A:CharacterScore('target'))"))
        self.assertEqual(True,v.globals().R.captureVerified)

    def test_compatibility_tuple_and_group_ranking_reject_unverified_capture(self):
        v=fixture(False)
        v.execute('I.Request=function()end;A.LegacyOutfitScore=function()error("appearance scored")end')
        self.assertEqual((0,0),v.eval("A.gsBridge.GearScore_GetScore('Hunter','target')"))
        self.assertEqual((None,'data'),v.eval('A:RankMember({}, {data=R})'))

    def test_compatibility_tuple_recovers_after_native_verification(self):
        v=fixture(True)
        v.execute('I.Request=function()end;A.LegacyOutfitScore=function()return 6447,274 end')
        self.assertEqual((6447,274),v.eval("A.gsBridge.GearScore_GetScore('Hunter','target')"))

    def test_malformed_advertised_capability_fails_closed_and_recovers(self):
        v=fixture(True)
        v.execute('Checker=I.IsCaptureVerified;I.IsCaptureVerified=nil;I.Request=function()end')
        self.assertIsNone(v.eval("A:LegacyCharacterScore('target')"))
        self.assertIsNone(v.eval("(A:CharacterScore('target'))"))
        self.assertEqual((0,0),v.eval("A.gsBridge.GearScore_GetScore('Hunter','target')"))
        self.assertEqual((None,'data'),v.eval('A:RankMember({}, {data=R})'))
        v.execute('I.IsCaptureVerified=Checker')
        self.assertEqual(3583,v.eval("A:LegacyCharacterScore('target')"))


if __name__=='__main__':unittest.main()
