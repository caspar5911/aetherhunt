from pathlib import Path
import unittest
from PIL import Image
ROOT=Path(__file__).resolve().parents[2]/'game/assets/textures/equipment'
class VanguardEnamel(unittest.TestCase):
 def test_ivory_enamel_changes_only_its_physical_tile(self):
  with Image.open(ROOT/'equipment_orm.png') as before,Image.open(ROOT/'vanguard_orm.png') as after:
   self.assertEqual(after.size,(512,256));self.assertEqual(after.mode,'RGB')
   for y in range(256):
    for x in range(512):
     a=before.getpixel((x,y));b=after.getpixel((x,y))
     if x in range(256,384) and y<128:
      self.assertEqual((b[0],b[2]),(a[0],31));self.assertEqual(b[1],a[1]+23)
     else:self.assertEqual(a,b)
if __name__=='__main__':unittest.main()
