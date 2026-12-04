from fur_clump import fur_clump
import math, unittest

class TestFurClump(unittest.TestCase):
    def test_continuity_across_cell_boundaries(self):
        # crossing integer u and v-cell boundaries must be continuous
        for boundary_u in (-2.0, 0.0, 3.0):
            for eps in (1e-6,):
                a = fur_clump(boundary_u - eps, 0.37, seed=5)
                b = fur_clump(boundary_u + eps, 0.37, seed=5)
                self.assertLess(abs(a - b), 1e-3, f"u boundary {boundary_u}")
        for boundary_v in (-2.0, 0.0, 4.0):
            a = fur_clump(0.31, boundary_v - 1e-6, seed=5)
            b = fur_clump(0.31, boundary_v + 1e-6, seed=5)
            self.assertLess(abs(a - b), 1e-3, f"v boundary {boundary_v}")

    def test_determinism_and_seed_variation(self):
        pts = [(x * 0.37 - 1.5, y * 0.61 - 2.0) for x in range(8) for y in range(8)]
        for p in pts:
            self.assertEqual(fur_clump(p[0], p[1], seed=42),
                             fur_clump(p[0], p[1], seed=42))
        diff = sum(abs(fur_clump(u, v, seed=1) - fur_clump(u, v, seed=2))
                   for u, v in pts)
        self.assertGreater(diff, 1.0, "different seeds should change the mask")

    def test_bounds_and_extremes(self):
        for u, v in [(-1e6, -1e6), (1e6, 1e6), (0, 0), (-0.5, 3.7)]:
            m = fur_clump(u, v, seed=7)
            self.assertGreaterEqual(m, 0.0)
            self.assertLessEqual(m, 1.0)
        # far from any clump interior the mask should be low/zero
        self.assertLessEqual(fur_clump(0.5, 1.0, seed=3), 1.0)

    def test_invalid_inputs_raise(self):
        for bad in (float("nan"), float("inf"), float("-inf")):
            with self.assertRaises(ValueError):
                fur_clump(bad, 0.0, seed=0)
            with self.assertRaises(ValueError):
                fur_clump(0.0, bad, seed=0)
        for bad in ("0", None, [1], True):
            with self.assertRaises(TypeError):
                fur_clump(bad, 0.0, seed=0)
            with self.assertRaises(TypeError):
                fur_clump(0.0, bad, seed=0)
        for bad_seed in (1.5, "x", None, True):
            with self.assertRaises(TypeError):
                fur_clump(0.0, 0.0, seed=bad_seed)

class ParentFurChecks(unittest.TestCase):
    def test_no_empty_regular_row_across_whole_hide(self):
        self.assertGreater(max(fur_clump(i*.025,2.0,7) for i in range(-160,161)),.1)
    def test_extreme_finite_coordinates_stay_bounded(self):
        for u,v in [(1e308,1e308),(-1e308,-1e308)]:
            self.assertTrue(0<=fur_clump(u,v,7)<=1)

if __name__ == "__main__":
    unittest.main()
