import unittest
from pathlib import Path
from PIL import Image
OUT=Path(__file__).resolve().parents[2]/'game/assets/textures/equipment'
class EquipmentAtlasTests(unittest.TestCase):
 def test_shared_atlas_stays_small_and_opaque(self):
  for name in ['equipment_albedo.png','equipment_orm.png']:
   with Image.open(OUT/name) as image:
    self.assertEqual(image.size,(512,256))
    self.assertEqual(image.mode,'RGB')
 def test_material_families_retain_physical_properties(self):
  with Image.open(OUT/'equipment_orm.png') as image:
   for cell in range(8):
    tile=image.crop((cell%4*128,cell//4*128,cell%4*128+128,cell//4*128+128))
    rough=tile.getchannel('G').getextrema();metal=tile.getchannel('B').getextrema()
    self.assertGreater(rough[1]-rough[0],5,'Roughness must have broad surface variation')
    if cell in [0,6,7]:
     self.assertGreater(rough[0],210,'Cloth should stay matte');self.assertEqual(metal,(0,0))
    elif cell==1:
     self.assertTrue(140<rough[0]<rough[1]<180);self.assertEqual(metal,(0,0))
    else:
     self.assertTrue(70<rough[0]<rough[1]<130,'Metal should retain restrained highlights');self.assertGreater(metal[0],100)
 def test_albedo_avoids_clipped_black_and_white(self):
  with Image.open(OUT/'equipment_albedo.png') as image:
   for low,high in image.getextrema():self.assertGreater(low,0);self.assertLess(high,255)
if __name__=='__main__':unittest.main()
