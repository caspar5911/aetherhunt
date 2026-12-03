import math,unittest
from value_noise3 import value_noise3
class ValueNoiseTests(unittest.TestCase):
 def test_bounded_seeded_negative_field(self):
  values=[value_noise3(i*.137-50,-i*.031,i*.007,123) for i in range(1000)]
  self.assertTrue(all(math.isfinite(v) and 0<=v<=1 for v in values))
  self.assertGreater(max(values)-min(values),.3)
  self.assertNotEqual(value_noise3(1.7,-2.3,5.1,1),value_noise3(1.7,-2.3,5.1,2))
 def test_negative_lattice_continuity(self):
  for axis in range(3):
   a=[.3,.5,.7];b=a.copy();a[axis]=-1-1e-8;b[axis]=-1+1e-8
   self.assertAlmostEqual(value_noise3(*a,7),value_noise3(*b,7),places=7)
 def test_invalid_coordinates(self):
  for v in [math.nan,math.inf,-math.inf]:
   with self.assertRaises(ValueError):value_noise3(v,0,0)
