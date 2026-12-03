import math,unittest
from garment_weights import garment_weights
class GarmentWeightTests(unittest.TestCase):
 def test_cloth_top_stays_on_body_and_hem_follows_leg(self):
  self.assertEqual(garment_weights(1.2,1.0,.4),(1.,0.))
  self.assertEqual(garment_weights(1.0,1.0,.4),(1.,0.))
  self.assertEqual(garment_weights(.4,1.0,.4),(.25,.75))
  self.assertEqual(garment_weights(.1,1.0,.4),(.25,.75))
  self.assertAlmostEqual(garment_weights(.7,1.0,.4)[1],.375)
 def test_partition_bounded_and_monotone(self):
  previous=0
  for i in range(101):
   a,b=garment_weights(1-i*.006,1,.4)
   self.assertAlmostEqual(a+b,1)
   self.assertTrue(0<=a<=1 and previous<=b<=.75)
   previous=b
  self.assertEqual(garment_weights(.4,1,.4,5),(0.,1.))
  self.assertEqual(garment_weights(.4,1,.4,-1),(1.,0.))
 def test_seam_has_no_velocity_step(self):
  h=1e-5
  self.assertLess(abs((garment_weights(1-h,1,.4)[1]-garment_weights(1,1,.4)[1])/h),.001)
  self.assertLess(abs((garment_weights(.4+h,1,.4)[1]-garment_weights(.4,1,.4)[1])/h),.001)
 def test_invalid_geometry_or_nonfinite_has_safe_root_binding(self):
  for value in [math.inf,math.nan,'1',True,None]:
   for i in range(4):
    args=[.7,1.,.4,.75];args[i]=value
    self.assertEqual(garment_weights(*args),(1.,0.))
  self.assertEqual(garment_weights(.4,.4,1),(1.,0.))
if __name__=='__main__':unittest.main()
