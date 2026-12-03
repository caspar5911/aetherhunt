"""Geometric tests for exported quadruped leg trajectories (standard library only)."""
import math
import unittest
from quadruped_motion import foot_target, knee_point

class MotionTests(unittest.TestCase):
 def test_plant_matches_translation_and_loop_closes(self):
  for stride in (.8, 1.7, 2.4):
   for phase in (0, .1, .3, .61):
    y,z=foot_target(phase,stride,.3)
    self.assertAlmostEqual(y+phase*stride/.62,stride/2,places=7)
    self.assertAlmostEqual(z,0)
   self.assertEqual(foot_target(0,stride,.3),foot_target(1,stride,.3))
   a,b=foot_target(1-1e-8,stride,.3),foot_target(0,stride,.3)
   self.assertLess(math.dist(a,b),1e-6)
 def test_swing_stays_in_envelope(self):
  for i in range(1001):
   y,z=foot_target(i/1000,1.8,.4)
   self.assertLessEqual(abs(y),.90000001)
   self.assertGreaterEqual(z,-1e-9)
   self.assertLessEqual(z,.40000001)
  self.assertAlmostEqual(foot_target(.81,1.8,.4)[1],.4,places=6)
 def test_swing_has_no_vertical_velocity_snap_at_contact(self):
  eps=1e-6
  for phase in (.62+eps,1-eps):
   self.assertLess(foot_target(phase,1.8,.4)[1]/eps,.001)
 def test_ik_lengths_and_bend(self):
  for target in [(.2,.12),(-.4,.12),(.7,.35),(-.6,.4)]:
   for bend in (-1,1):
    k=knee_point(0,1.4,*target,.85,.8,bend)
    self.assertAlmostEqual(math.dist(k,(0,1.4)),.85,places=7)
    self.assertAlmostEqual(math.dist(k,target),.8,places=7)
 def test_ik_rejects_unreachable_or_invalid_inputs(self):
  for args in [(0,1,0,1,1,1),(0,1,0,-3,1,1),(0,1,0,.9,2,.5),(0,1,0,0,-1,1),(0,math.nan,0,0,1,1)]:
   with self.assertRaises(ValueError):knee_point(*args)
  for args in [(0,-1,.2),(0,1,-.2),(math.nan,1,.2),(0,1,.2,0),(0,1,.2,1)]:
   with self.assertRaises(ValueError):foot_target(*args)

if __name__=='__main__':unittest.main()
