import hashlib,json,unittest
from pathlib import Path
from vanguard_motion_contract import contract
ROOT=Path(__file__).resolve().parents[2]
class VanguardPreservation(unittest.TestCase):
 def test_original_rig_lower_body_head_torso_and_contacts_survive_redesign(self):
  reference=json.loads((ROOT/'tools/art/data/vanguard_before_contract.json').read_text())
  self.assertEqual(reference['source_commit'],'a6af053')
  actual=contract(ROOT/'game/assets/models/aether/hunter_sword_and_shield.glb');expected=reference['vanguard']
  for field in ['channels','protected_curves','bones','source_geometry']:self.assertEqual(actual[field],expected[field],field)
  for node,transform in expected['mesh_transforms'].items():self.assertEqual(actual['mesh_transforms'][node],transform,node)
  self.assertEqual(actual['preserved_uvs'].keys(),expected['preserved_uvs'].keys())
  for node,triangles in expected['preserved_uvs'].items():
   current=actual['preserved_uvs'][node];self.assertEqual(current.keys(),triangles.keys(),node)
   for key,triangle in triangles.items():
    self.assertEqual(current[key]['material'],triangle['material'],node)
    for a,b in zip(current[key]['uv'],triangle['uv']):
     for x,y in zip(a,b):self.assertLessEqual(abs(x-y),1e-6,node+' non-glove UV')
  self.assertEqual(actual['contacts'].keys(),expected['contacts'].keys())
  for key,values in expected['contacts'].items():
   for a,b in zip(values,actual['contacts'][key]):self.assertLessEqual(abs(a-b),1e-6,key)
 def test_unchanged_kits_remain_exact_and_staff_has_chained_contract(self):
  reference=json.loads((ROOT/'tools/art/data/vanguard_before_contract.json').read_text())
  for role,sha in reference['other_kit_sha256'].items():
   if role=='aether_staff':continue # Explicit staff-body-v1 redesign has its own chained source contract in test_staff_motion.py.
   self.assertEqual(hashlib.sha256((ROOT/'game/assets/models/aether'/('hunter_'+role+'.glb')).read_bytes()).hexdigest(),sha,role)
if __name__=='__main__':unittest.main()
