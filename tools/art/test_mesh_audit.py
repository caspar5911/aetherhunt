from mesh_audit import audit
import copy
import unittest


class TestAudit(unittest.TestCase):

    def test_counts_and_boundary(self):
        verts = [(0, 0, 0), (1, 0, 0), (0, 1, 0)]
        faces = [(0, 1, 2)]
        r = audit(verts, faces)
        self.assertEqual(r["vertex_count"], 3)
        self.assertEqual(r["triangle_count"], 1)
        self.assertEqual(r["boundary_edges"], 3)
        self.assertEqual(r["nonmanifold_edges"], 0)
        self.assertEqual(r["zero_area_triangles"], 0)

    def test_invalid_index_fails_closed(self):
        verts = [(0, 0, 0), (1, 0, 0), (0, 1, 0)]
        r = audit(verts, [(0, 1, 5)])
        self.assertEqual(r["invalid_index"], 1)
        self.assertEqual(r["triangle_count"], 0)  # no geometry trusted

    def test_non_finite_and_bool_rejected(self):
        verts = [(0, 0, 0), (float("nan"), 0, 0), (0, 1, 0)]
        r = audit(verts, [(0, 1, 2)])
        self.assertEqual(r["non_finite"], 1)
        # bool index must not be accepted as int 0/1
        r2 = audit(verts, [(True, 1, 2)])
        self.assertEqual(r2["invalid_index"], 1)

    def test_polygon_perimeter_not_fan_diagonals(self):
        # Quad: fan triangulation would add diagonal (0,2) twice;
        # perimeter edges must be the only ones counted.
        verts = [(0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0)]
        r = audit(verts, [(0, 1, 2, 3)])
        self.assertEqual(r["triangle_count"], 2)
        self.assertEqual(r["boundary_edges"], 4)
        self.assertEqual(r["nonmanifold_edges"], 0)


    def test_degenerate_nonmanifold_and_immutability(self):
        vertices=[(0,0,0),(1,0,0),(0,1,0),(0,-1,0),(0,0,1)]
        faces=[(0,1,2),(1,0,3),(0,1,4),(0,0,1)]
        before=copy.deepcopy((vertices,faces));r=audit(vertices,faces)
        self.assertEqual(r['nonmanifold_edges'],1)
        self.assertEqual(r['zero_area_triangles'],1)
        self.assertEqual((vertices,faces),before)

if __name__ == "__main__":unittest.main()
