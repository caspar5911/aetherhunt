"""Exact triangle/rig preservation when splitting equipped material regions."""
import collections,copy,hashlib,tempfile,unittest
from pathlib import Path
from glb_surface_io import read,accessor,write
from split_gear_slots import split
ROOT=Path(__file__).resolve().parents[2]
class GearSlots(unittest.TestCase):
 def test_all_roles_preserve_corner_attributes_and_binary(self):
  for role in ['sword_and_shield','aether_staff','marksman','crusher']:
   source=ROOT/'game/assets/models/aether'/('hunter_'+role+'.glb')
   with tempfile.TemporaryDirectory() as temp:
    target=Path(temp)/source.name;target.write_bytes(source.read_bytes());split(target)
    d,b=read(target)
    n=next(n for n in d['nodes'] if n.get('name','').startswith('Craft_Equipment_'))
    mesh=d['meshes'][n['mesh']];meta=mesh['extras']['aether_equipment_slots'];original=meta['original_primitive']
    self.assertEqual(hashlib.sha256(b[:meta['original_binary_length']]).hexdigest(),meta['original_binary_sha256'])
    wanted=accessor(d,b,original['indices']);actual=[];names=[]
    for prim in mesh['primitives']:
     self.assertEqual(prim['attributes'],original['attributes'])
     actual.extend(accessor(d,b,prim['indices']));names.append(d['materials'][prim['material']]['name'])
    def triangles(rows):return collections.Counter(tuple(x[0] for x in rows[i:i+3]) for i in range(0,len(rows),3))
    self.assertEqual(triangles(actual),triangles(wanted));self.assertIn('Craft_EquipmentAtlas',names);self.assertIn('Craft_BootsAtlas',names)
    self.assertLessEqual(len(names),3)
    once=target.read_bytes();split(target);self.assertEqual(target.read_bytes(),once,'idempotent material splitting')
    # Replay from retained original primitive to exercise the mutating path even on shipped split files.
    before=copy.deepcopy(d);mesh['primitives']=[copy.deepcopy(original)];del mesh['extras']['aether_equipment_slots'];write(target,d,b);split(target)
    rebuilt,reblob=read(target)
    for key in ['nodes','skins','animations']:self.assertEqual(rebuilt[key],before[key])
    output=rebuilt['meshes'][n['mesh']];remeta=output['extras']['aether_equipment_slots']
    self.assertEqual(hashlib.sha256(reblob[:remeta['original_binary_length']]).hexdigest(),remeta['original_binary_sha256'])
    retri=[]
    for prim in output['primitives']:
     self.assertEqual(prim['attributes'],original['attributes']);retri.extend(accessor(rebuilt,reblob,prim['indices']))
    self.assertEqual(triangles(retri),triangles(wanted))
if __name__=='__main__':unittest.main()
