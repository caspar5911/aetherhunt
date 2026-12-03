import hashlib,unittest
from pathlib import Path
from PIL import Image
OUT=Path(__file__).resolve().parents[2]/'game/assets/textures/equipment'
class GearPalettes(unittest.TestCase):
 def test_six_opaque_distinct_palettes_retain_surface_variation(self):
  hashes=set()
  for species in ['bristleback','moss_golem','bogfrog','gloomling','emberwing','sporeling']:
   path=OUT/('gear_'+species+'.png');hashes.add(hashlib.sha256(path.read_bytes()).digest())
   with Image.open(path) as image:
    self.assertEqual(image.size,(512,256));self.assertEqual(image.mode,'RGB')
    for cell in range(8):
     extrema=image.crop((cell%4*128,cell//4*128,cell%4*128+128,cell//4*128+128)).getextrema()
     self.assertTrue(any(hi-lo>=2 for lo,hi in extrema),'surface variation survives dye')
     self.assertTrue(all(0<lo<=hi<255 for lo,hi in extrema))
  self.assertEqual(len(hashes),6)
if __name__=='__main__':unittest.main()
