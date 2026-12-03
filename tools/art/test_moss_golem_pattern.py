import unittest
from build_moss_golem_surfaces import paint
class MossPatternTests(unittest.TestCase):
 def test_stone_and_moss_have_distinct_nonmetallic_palette(self):
  stone=[paint((x*.07,1.7,z*.09),0) for x in range(-10,11) for z in range(-5,6)]
  moss=[paint((x*.07,1.7,z*.09),2) for x in range(-10,11) for z in range(-5,6)]
  self.assertGreater(len(set(c for c,_ in stone)),40)
  self.assertTrue(all(c[1]>c[0] and c[1]>c[2] for c,_ in moss))
  for _,orm in stone+moss:self.assertEqual((orm[0],orm[2]),(255,0))
  self.assertGreater(min(o[1] for _,o in moss),200)
 def test_field_is_continuous(self):
  for material in [0,2]:
   for x in range(-20,21):
    a=paint((x*.1,1.3,-.2),material);b=paint((x*.1+1e-8,1.3,-.2),material)
    self.assertLessEqual(max(abs(u-v) for u,v in zip(a[0]+a[1],b[0]+b[1])),1)
