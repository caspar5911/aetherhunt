import math,unittest
from tile_noise2 import tile_noise2
class TileNoiseTests(unittest.TestCase):
 def test_bounded_varied_seeded_field(self):
  values=[tile_noise2(i*.137,-i*.031,7,19) for i in range(300)]
  self.assertTrue(all(0<=v<=1 for v in values));self.assertGreater(max(values)-min(values),.5)
  self.assertNotEqual(tile_noise2(.23,.57,7,1),tile_noise2(.23,.57,7,2))
 def test_negative_and_far_repeats(self):
  for u,v in [(-3.2,-.001),(.37,.91),(0,0)]:
   for cells in [2,7,64]:
    self.assertAlmostEqual(tile_noise2(u,v,cells),tile_noise2(u+1,v-1,cells),places=12)
    self.assertAlmostEqual(tile_noise2(u,v,cells),tile_noise2(u+1000,v-250,cells),places=10)
 def test_seam_value_and_derivative(self):
  e=1e-6
  for axis in [0,1]:
   def sample(t):return tile_noise2(t,.37,7,11) if axis==0 else tile_noise2(.37,t,7,11)
   self.assertAlmostEqual(sample(-e),sample(e),places=8)
   self.assertAlmostEqual((sample(-e)-sample(-2*e))/e,(sample(2*e)-sample(e))/e,places=6)
 def test_invalid_arguments(self):
  for cells in [1,65,True,2.5]:
   with self.assertRaises((ValueError,TypeError)):tile_noise2(0,0,cells)
  for x in [True,math.nan,math.inf,None]:
   with self.assertRaises((ValueError,TypeError)):tile_noise2(x,0,7)
