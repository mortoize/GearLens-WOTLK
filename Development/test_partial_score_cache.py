"""Actual model: partial labels reuse work, never become shared metrics."""
import unittest
from group_ranking_fixture import game,socketed

def fixture():
    v=game();v.execute('Seed(2)');socketed(v)
    v.execute('''
      r=I.group.members.Member2.data
      local gem,effect
      for e,id in pairs(A.gemEnchantIDs)do local g=A.gemInfo[id];if g and g.prof>0 and g.color~=1 then effect=e;gem=id;break end end
      assert(gem)
      r.equipment[1]='item:996001:0:'..effect..':0:0:0:0:0:80';r.gems[1]={[1]=gem};SyncRecordGear(r)
      I.preparingMetrics=true;I.metricTemp=nil;A:ClearCharacterScoreCache()
      ModelCalls=0;local native=A.CharacterValue
      function A:CharacterValue(...)ModelCalls=ModelCalls+1;return native(self,...)end
    ''')
    return v

class PartialScoreCacheTests(unittest.TestCase):
    def test_repeated_partial_labels_run_model_once_without_shared_metric(self):
        v=fixture();v.execute('''
          first=A:CharacterScore('raid2');assert(first and first.partial)
          for n=1,100 do local s=A:CharacterScore('raid2');assert(s.value==first.value and s.partial)end
          assert(ModelCalls==1,'Repeated partial label recalculated the model')
          assert(not I:GetMetric('raid2','GearLensScore'))
        ''')

    def test_partial_display_retry_boundary_and_input_changes_recalculate(self):
        v=fixture();v.execute('''
          assert(A:CharacterScore('raid2'));Clock=101.99;assert(A:CharacterScore('raid2'));assert(ModelCalls==1)
          Clock=102;assert(A:CharacterScore('raid2'));assert(ModelCalls==2)
          r.pointsText='2/0/0';assert(A:CharacterScore('raid2'));assert(ModelCalls==3)
          assert(not I:GetMetric('raid2','GearLensScore'))
        ''')

    def test_native_quality_revocation_blocks_a_previously_cached_partial_label(self):
        v=fixture();v.execute('''
          assert(A:CharacterScore('raid2'));r.captureVerified=false
          assert(not A:CharacterScore('raid2')and ModelCalls==1)
          r.captureVerified=true;assert(A:CharacterScore('raid2'));assert(ModelCalls==1)
        ''')

    def test_profession_readiness_immediately_rekeys_and_restores_shared_metric(self):
        v=fixture();v.execute('''
          assert(A:CharacterScore('raid2'));assert(ModelCalls==1)
          assert(I:SetProfessions('raid2',{[755]=450,[202]=450,[164]=450,[333]=450,[197]=450,[165]=450},'native fixture',Epoch,false))
          local ready=A:CharacterScore('raid2');assert(ready and not ready.partial and ModelCalls==2)
          assert(I:GetMetric('raid2','GearLensScore').value==ready.value)
        ''')

if __name__=='__main__':unittest.main(verbosity=2)
