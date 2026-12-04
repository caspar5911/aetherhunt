import tempfile,unittest,hashlib
from pathlib import Path
from glb_surface_io import read,accessor
from fit_bristleback_crest import ORIGINAL,fit,torso_triangles,top_at
class CrestFit(unittest.TestCase):
 def root_clearances(self,doc,blob):
  body=torso_triangles(doc,blob);result=[]
  for i in range(9):
   p=doc['meshes'][i]['primitives'][0]
   # Production source builder uses three7-vertex rings; first ring is the buried root.
   points=accessor(doc,blob,p['attributes']['POSITION'])[:7]
   for x,y,z in points:
    try:clearance=top_at(body,x,z)-y
    except ValueError:clearance=-1.0
    result.append(clearance)
  return result
 def test_root_rings_embed_in_actual_torso_and_reject_old_placement(self):
  old,blob=read(ORIGINAL);self.assertLess(min(self.root_clearances(old,blob)),0)
  with tempfile.TemporaryDirectory() as folder:
   path=Path(folder)/'fitted.glb';fit(out=path);new,data=read(path)
   self.assertGreater(min(self.root_clearances(new,data)),.015)
 def test_vertical_ray_uses_real_upper_surface_and_rejects_outside(self):
  triangles=[[(0,1,0),(1,3,0),(0,2,1)],[(0,0,0),(1,0,0),(0,0,1)]]
  self.assertAlmostEqual(top_at(triangles,.2,.3),1.7)
  with self.assertRaises(ValueError):top_at(triangles,-.1,.3)
 def test_only_crest_position_normals_are_intentional_edits(self):
  old,blob=read(ORIGINAL)
  with tempfile.TemporaryDirectory() as folder:
   path=Path(folder)/'fitted.glb';fit(out=path);new,data=read(path)
   self.assertEqual(data[:len(blob)],blob)
   for key in ['nodes','skins','animations','materials','scenes']:self.assertEqual(old.get(key),new.get(key),key)
   for i,(a,b) in enumerate(zip(old['meshes'],new['meshes'])):
    for p,q in zip(a['primitives'],b['primitives']):
     for key in ['indices','material']:self.assertEqual(p.get(key),q.get(key))
     for key,value in p['attributes'].items():
      if i<14 and key in ['POSITION','NORMAL']:continue
      self.assertEqual(value,q['attributes'][key])
     if i<14:
      normals=accessor(new,data,q['attributes']['NORMAL'])
      self.assertTrue(all(abs(sum(x*x for x in v)-1)<1e-6 for v in normals))
if __name__=='__main__':unittest.main()
