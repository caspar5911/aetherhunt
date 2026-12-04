import math,unittest
from bark_groove import bark_groove
class BarkGrooveTests(unittest.TestCase):
 def test_periodic_and_seam(self):
  for u,v in [(-.3,.71),(.001,.999),(.28,-3.7),(14.16,.05)]:
   self.assertAlmostEqual(bark_groove(u,v),bark_groove(u+1,v-2),places=12)
  for v in [.1,.5,.9]:self.assertLess(abs(bark_groove(-1e-7,v)-bark_groove(1e-7,v)),1e-4)
 def test_extreme_finite(self):
  for u in [-1e308,1e308,0,1e-300]:
   for v in [-1e308,1e308,.5]:self.assertTrue(0<=bark_groove(u,v)<=1)
 def test_invalid(self):
  for value in [math.nan,math.inf,-math.inf,True,None,'1']:
   with self.assertRaises(ValueError):bark_groove(value,0)
 def test_detail_and_meander(self):
  rows=[[bark_groove(i/128,v) for i in range(128)] for v in [.1,.4,.7]]
  self.assertGreater(max(rows[0])-min(rows[0]),.7)
  self.assertTrue(all(sum(t>.5 for t in row)<45 for row in rows))
  self.assertNotEqual(rows[0].index(max(rows[0])),rows[1].index(max(rows[1])))
