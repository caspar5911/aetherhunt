import math,unittest
from crescent_outline import sample_crescent
class CrescentOutlineTests(unittest.TestCase):
 def test_actual_crown_profile(self):
  p=sample_crescent(15,1.5*math.pi,2.5*math.pi,.22,.085)
  self.assertEqual(len(p),30);self.assertEqual(len(set(p)),30)
  self.assertAlmostEqual(math.hypot(*p[0])-math.hypot(*p[-1]),.085)
  self.assertAlmostEqual(math.hypot(*p[14])-math.hypot(*p[15]),.085*.18)
  self.assertTrue(all(math.hypot(*v)>0 for v in p))
 def test_invalid_and_extreme(self):
  for args in [(True,0,1,1,.1),(2,0,1,1,.1),(5,0,0,1,.1),(5,0,7,1,.1),(5,0,1,0,.1),(5,0,1,1,1),(5,0,1,1,1e-20),(5,-1e308,1e308,1,.1),(5,0,math.nan,1,.1),(5,0,1,1,True)]:
   with self.assertRaises(ValueError):sample_crescent(*args)
 def test_large_finite_coordinates(self):
  self.assertTrue(all(math.isfinite(c) for p in sample_crescent(5,0,1,1e308,1e307) for c in p))
 def test_simple_polygon_and_consistent_winding(self):
  for count in [3,15,64]:
   for span in [.1,math.pi,math.pi*1.9]:
    p=sample_crescent(count,-8,-8+span,.22,.085)
    area=sum(a[0]*b[1]-a[1]*b[0] for a,b in zip(p,p[1:]+p[:1]))
    self.assertGreater(area,0)
    def cross(a,b,c):return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    for i,(a,b) in enumerate(zip(p,p[1:]+p[:1])):
     for j,(c,d) in enumerate(zip(p,p[1:]+p[:1])):
      if j<=i+1 or (i==0 and j==len(p)-1):continue
      self.assertFalse(cross(a,b,c)*cross(a,b,d)<0 and cross(c,d,a)*cross(c,d,b)<0)
