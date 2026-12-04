import tempfile,unittest,hashlib,math
from pathlib import Path
from PIL import Image
import build_landmark_surfaces as art
class LandmarkSurfaceTests(unittest.TestCase):
 def test_field_periodic_continuity(self):
  for kind in ['stone','bark']:
   for u,v in [(.13,.23),(-.39,1.47),(.7,.99)]:
    a=art.field(kind,u,v);b=art.field(kind,u+1,v-2)
    for x,y in zip((*a[0],a[1],a[2]),(*b[0],b[1],b[2])):self.assertAlmostEqual(x,y,places=10)
   for v in [.1,.37,.9]:
    a=art.field(kind,-1e-7,v);b=art.field(kind,1e-7,v)
    self.assertLess(max(abs(x-y) for x,y in zip(a[0],b[0])),.001)
 def test_actual_channels(self):
  for kind in ['stone','bark','water','endgrain','foliage']:
   p=art.ROOT/'game/assets/textures/landmarks'
   image=Image.open(p/(kind+'_surface.png'));normal=Image.open(p/(kind+'_normal.png'))
   self.assertEqual(image.mode,'RGBA');self.assertEqual(image.size,(512,512));self.assertEqual(normal.mode,'RGB')
   rough=list(image.getchannel('A').get_flattened_data());self.assertGreater(min(rough),50 if kind=='water' else 180);self.assertLess(max(rough),250)
   for x,y,z in normal.get_flattened_data():
    v=[c/255*2-1 for c in (x,y,z)]
    self.assertLess(abs(math.sqrt(sum(c*c for c in v))-1),.015);self.assertGreater(v[2],.5)
 def test_clean_bake(self):
  with tempfile.TemporaryDirectory() as t:
   art.build(t)
   for p in Path(t).glob('*.png'):
    source=art.ROOT/'game/assets/textures/landmarks'/p.name
    self.assertEqual(hashlib.sha256(p.read_bytes()).digest(),hashlib.sha256(source.read_bytes()).digest())
