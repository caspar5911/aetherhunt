import math, unittest
from scale_groove import scale_groove
class GrooveTests(unittest.TestCase):
 def test_distinct_plate_and_boundary(self):
  self.assertLess(scale_groove(0,0),.01)
  self.assertGreater(scale_groove(.1,0),.95)
 def test_periodic_continuous_bounded(self):
  values=[]
  for i in range(-100,101):
   x=i*.0037;z=i*.0073
   a=scale_groove(x,z);values.append(a)
   self.assertTrue(0<=a<=1 and math.isfinite(a))
   self.assertAlmostEqual(a,scale_groove(x+.2,z),places=10)
   self.assertAlmostEqual(a,scale_groove(x,z+.2*math.sqrt(3)),places=10)
   self.assertLess(abs(a-scale_groove(x+.00001,z)),.003)
  self.assertGreater(max(values)-min(values),.9)
