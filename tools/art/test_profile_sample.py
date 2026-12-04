from profile_sample import sample_profile
import math
import unittest


class TestSampleProfile(unittest.TestCase):
    RINGS = [(0.0, 1.0, 2.0, 0.0), (1.0, 2.0, 4.0, 1.0), (2.0, 3.0, 6.0, 2.0)]

    def test_midpoint_interpolation(self):
        rx, ry, cy = sample_profile(self.RINGS, 0.5)
        self.assertAlmostEqual(rx, 1.5)
        self.assertAlmostEqual(ry, 3.0)
        self.assertAlmostEqual(cy, 0.5)

    def test_clamp_and_endpoints(self):
        self.assertEqual(sample_profile(self.RINGS, -5.0), (1.0, 2.0, 0.0))
        self.assertEqual(sample_profile(self.RINGS, 5.0), (3.0, 6.0, 2.0))
        self.assertEqual(sample_profile(self.RINGS, 0.0), (1.0, 2.0, 0.0))
        self.assertEqual(sample_profile(self.RINGS, 2.0), (3.0, 6.0, 2.0))

    def test_malformed_and_unsorted(self):
        with self.assertRaises(ValueError):
            sample_profile([(0.0, 1.0, 1.0, 0.0)], 0.0)          # too few
        with self.assertRaises(ValueError):
            sample_profile([(0.0, 1.0, 1.0), (1.0, 2.0, 2.0)], 0.0)  # arity
        with self.assertRaises(ValueError):
            sample_profile([(1.0, 1.0, 1.0, 0.0), (0.0, 2.0, 2.0, 1.0)], 0.0)  # unsorted
        with self.assertRaises(ValueError):
            sample_profile([(0.0, 1.0, 1.0, 0.0), (0.0, 2.0, 2.0, 1.0)], 0.0)  # duplicate
        with self.assertRaises(ValueError):
            sample_profile([(0.0, 0.0, 1.0, 0.0), (1.0, 2.0, 2.0, 1.0)], 0.0)  # non-positive radius

    def test_nonfinite_and_bool(self):
        with self.assertRaises(ValueError):
            sample_profile([(0.0, 1.0, 1.0, float("nan")), (1.0, 2.0, 2.0, 0.0)], 0.0)
        with self.assertRaises(ValueError):
            sample_profile([(0.0, 1.0, 1.0, 0.0), (1.0, 2.0, 2.0, 0.0)], float("inf"))
        with self.assertRaises(TypeError):
            sample_profile([(True, 1.0, 1.0, 0.0), (1.0, 2.0, 2.0, 0.0)], 0.0)
        with self.assertRaises(TypeError):
            sample_profile(self.RINGS, True)

    def test_immutability(self):
        rings = [(0.0, 1.0, 2.0, 0.0), (1.0, 2.0, 4.0, 1.0)]
        snapshot = [tuple(r) for r in rings]
        sample_profile(rings, 0.5)
        self.assertEqual([tuple(r) for r in rings], snapshot)


    def test_extreme_finite_range_stays_linear(self):
        rings=[(-1e308,1,2,-1e308),(1e308,3,4,1e308)]
        self.assertEqual(sample_profile(rings,0),(2.0,3.0,0.0))

if __name__ == "__main__":unittest.main()
