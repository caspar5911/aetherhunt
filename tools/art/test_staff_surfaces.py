import io,tempfile,unittest
from pathlib import Path
from PIL import Image
from glb_surface_io import read
from build_staff_surfaces import build
ROOT=Path(__file__).resolve().parents[2]
class StaffSurfaceTests(unittest.TestCase):
 def test_physical_and_linen_derivatives_preserve_other_source_cells(self):
  p=ROOT/'game/assets/textures/equipment';base=Image.open(p/'vanguard_orm.png');actual=Image.open(p/'staff_orm.png');albedo=Image.open(p/'equipment_albedo.png');paint=Image.open(p/'staff_albedo.png')
  self.assertEqual(actual.size,(512,256));self.assertEqual(paint.size,(512,256))
  for y in range(256):
   for x in range(512):
    a=base.getpixel((x,y));b=albedo.getpixel((x,y))
    self.assertEqual(actual.getpixel((x,y)),(a[0],230,0) if 128<=x<256 and y>=128 else a)
    expected=tuple(min(255,round(c*s)) for c,s in zip(b,[1.42,1.29,1.25])) if x>=384 and y>=128 else b
    self.assertEqual(paint.getpixel((x,y)),expected)
 def test_actual_glb_embeds_current_authored_maps(self):
  d,b=read(ROOT/'game/assets/models/aether/hunter_aether_staff.glb')
  for stem in ['staff_albedo','staff_orm']:
   image=next(i for i in d['images'] if i.get('name')==stem);v=d['bufferViews'][image['bufferView']]
   actual=Image.open(io.BytesIO(bytes(b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]))).convert('RGB')
   source=Image.open(ROOT/'game/assets/textures/equipment'/(stem+'.png')).convert('RGB')
   self.assertEqual(actual.tobytes(),source.tobytes())
