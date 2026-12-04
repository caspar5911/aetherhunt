import json,unittest
from pathlib import Path
from hunter_motion_contract import signatures
ROOT=Path(__file__).resolve().parents[2]
class HeadMotionContract(unittest.TestCase):
 def test_existing_bones_curves_and_non_head_geometry_are_unchanged(self):
  reference=json.loads((ROOT/'tools/art/data/hunter_head_motion_contract.json').read_text())['roles']
  for role,expected in reference.items():
   # Vanguard outfit/weapon/upper Ready redesign has its own explicitly scoped
   # pre-redesign preservation gate in test_vanguard_motion.py.
   if role in ["sword_and_shield","aether_staff"]:continue # Dedicated full-body scoped contracts protect both redesigns.
   actual=signatures(ROOT/'game/assets/models/aether'/('hunter_'+role+'.glb'))
   for field in ['channels','curves','bones','geometry','mesh_transforms']:self.assertEqual(actual[field],expected[field],role+' '+field)
   self.assertEqual(actual['uv'].keys(),expected['uv'].keys())
   for node,materials in expected['uv'].items():
    self.assertEqual(actual['uv'][node].keys(),materials.keys())
    for mat,triangles in materials.items():
     other=actual['uv'][node][mat];self.assertEqual(len(other),len(triangles))
     for a,b in zip(triangles,other):
      for aa,bb in zip(a,b):
       for x,y in zip(aa,bb):self.assertLessEqual(abs(x-y),1e-6,role+' '+node+' '+mat+' UV')
if __name__=='__main__':unittest.main()
