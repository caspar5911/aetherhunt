import hashlib,math,tempfile,unittest
from pathlib import Path
from PIL import Image
import build_terrain_surfaces as baker
ROOT=Path(__file__).resolve().parents[2]
class TerrainSurfaceTests(unittest.TestCase):
 def maps(self):
  paths=[ROOT/f'game/assets/textures/terrain/ground_{name}.png' for name in ['detail','relief']]
  self.assertTrue(all(p.exists() for p in paths),'authored terrain data family must exist')
  images=[]
  for p in paths:
   with Image.open(p) as image:images.append(image.copy())
  return images
 def test_dimensions_channels_and_storage_budget(self):
  detail,relief=self.maps()
  self.assertEqual((detail.size,detail.mode),((512,512),'RGBA'));self.assertEqual((relief.size,relief.mode),((512,512),'RGB'))
  self.assertLess(sum((ROOT/f'game/assets/textures/terrain/ground_{n}.png').stat().st_size for n in ['detail','relief']),1_500_000)
  for low,high in detail.getextrema():self.assertGreater(high-low,30)
  leaf=list(detail.getchannel('B').get_flattened_data());self.assertGreater(sum(x>90 for x in leaf)/len(leaf),.01);self.assertLess(sum(x>90 for x in leaf)/len(leaf),.12)
 def test_shallow_unit_world_up_normals(self):
  _,relief=self.maps()
  for rgb in list(relief.get_flattened_data())[::17]:
   normal=[v/255*2-1 for v in rgb];self.assertGreater(normal[1],.9);self.assertLess(abs(math.sqrt(sum(v*v for v in normal))-1),.015)
 def test_periodic_seam_steps_match_interior(self):
  for image in self.maps():
   for channel in image.split():
    pixels=channel.load();n=image.width
    for axis in [0,1]:
     edge=sum(abs(pixels[0,k]-pixels[n-1,k]) if axis==0 else abs(pixels[k,0]-pixels[k,n-1]) for k in range(n))/n
     interior=sum(abs(pixels[x,y]-pixels[x-1,y]) if axis==0 else abs(pixels[y,x]-pixels[y,x-1]) for x in range(1,n) for y in range(n))/(n*(n-1))
     self.assertLess(edge/max(.05,interior),1.65)
 def test_clean_root_rebake_matches_shipped_pixels(self):
  with tempfile.TemporaryDirectory() as directory:
   folder=Path(directory);baker.build(folder)
   first=[hashlib.sha256((folder/f'ground_{n}.png').read_bytes()).hexdigest() for n in ['detail','relief']]
   baker.build(folder)
   self.assertEqual(first,[hashlib.sha256((folder/f'ground_{n}.png').read_bytes()).hexdigest() for n in ['detail','relief']])
   for n in ['detail','relief']:self.assertEqual(Image.open(folder/f'ground_{n}.png').tobytes(),Image.open(ROOT/f'game/assets/textures/terrain/ground_{n}.png').tobytes())
