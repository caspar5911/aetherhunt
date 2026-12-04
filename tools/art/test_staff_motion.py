import hashlib,json,unittest
from pathlib import Path
from staff_motion_contract import contract
ROOT=Path(__file__).resolve().parents[2]
class StaffPreservation(unittest.TestCase):
 def test_original_skin_head_skeleton_timing_and_nonupper_motion(self):
  reference=json.loads((ROOT/'tools/art/data/staff_before_contract.json').read_text());self.assertEqual(reference['source_commit'],'2322114441a90ccfacf1d2bf5f5f5a21d7585a76')
  actual=contract(ROOT/'game/assets/models/aether/hunter_aether_staff.glb');expected=reference['staff']
  for field in ['channels','protected_curves','curve_timing','clip_timing','bones','source_geometry']:self.assertEqual(actual[field],expected[field],field)
  for name,transform in expected['mesh_transforms'].items():self.assertEqual(actual['mesh_transforms'][name],transform,name)
  self.assertEqual(actual['preserved_uvs'].keys(),expected['preserved_uvs'].keys())
  for node,triangles in expected['preserved_uvs'].items():
   current=actual['preserved_uvs'][node];self.assertEqual(current.keys(),triangles.keys(),node)
   for key,triangle in triangles.items():
    self.assertEqual(current[key]['material'],triangle['material'])
    for a,b in zip(current[key]['uv'],triangle['uv']):
     for x,y in zip(a,b):self.assertLessEqual(abs(x-y),1e-6,node+' protected UV')
  self.assertEqual(actual['contacts'].keys(),expected['contacts'].keys())
  for key,values in expected['contacts'].items():
   for a,b in zip(values,actual['contacts'][key]):self.assertLessEqual(abs(a-b),1e-6,key)
 def test_other_three_current_kits_are_exact(self):
  reference=json.loads((ROOT/'tools/art/data/staff_before_contract.json').read_text())
  for role,sha in reference['other_kit_sha256'].items():self.assertEqual(hashlib.sha256((ROOT/'game/assets/models/aether'/('hunter_'+role+'.glb')).read_bytes()).hexdigest(),sha,role)
 def test_legacy_vanguard_staff_baseline_links_to_this_authorized_redesign(self):
  older=json.loads((ROOT/'tools/art/data/vanguard_before_contract.json').read_text());reference=json.loads((ROOT/'tools/art/data/staff_before_contract.json').read_text())
  self.assertEqual(older['other_kit_sha256']['aether_staff'],reference['source_sha256'])
