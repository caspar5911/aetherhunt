"""Reviewed local GLM offline mesh audit; caller uses authored metre-space geometry."""
def audit(vertices, faces, epsilon=1e-12):
    """
    Pure-Python mesh audit for an offline authored mesh.

    Returns a dict with:
      vertex_count, triangle_count, invalid_index, non_finite,
      zero_area_triangles, boundary_edges, nonmanifold_edges

    - Faces are polygons of 3+ indices; fan-triangulation is used only
      for area checks. Boundary/nonmanifold edges use the ORIGINAL
      polygon perimeter.
    - Fails closed: any invalid index or non-finite vertex aborts
      further geometric checks (counts reported, geometry skipped).
    - Never mutates inputs. Never indexes with negative or bool values.
    """
    result = {
        "vertex_count": len(vertices),
        "triangle_count": 0,
        "invalid_index": 0,
        "non_finite": 0,
        "zero_area_triangles": 0,
        "boundary_edges": 0,
        "nonmanifold_edges": 0,
    }

    # --- Validate vertices (fail closed on non-finite) ---
    for v in vertices:
        if len(v) != 3:
            result["non_finite"] += 1
            continue
        for c in v:
            if not isinstance(c, (int, float)) or isinstance(c, bool):
                result["non_finite"] += 1
            elif c != c or c in (float("inf"), float("-inf")):
                result["non_finite"] += 1

    # --- Validate indices (fail closed) ---
    n_verts = len(vertices)
    valid_faces = []
    for f in faces:
        ok = True
        if len(f) < 3:
            ok = False
        else:
            for i in f:
                # bool is an int subclass; reject explicitly
                if isinstance(i, bool) or not isinstance(i, int):
                    ok = False
                    break
                if i < 0 or i >= n_verts:
                    ok = False
                    break
        if not ok:
            result["invalid_index"] += 1
        else:
            valid_faces.append(f)

    if result["non_finite"] > 0 or result["invalid_index"] > 0:
        # Fail closed: do not trust geometry downstream.
        return result

    # --- Triangle counting + zero-area detection (fan triangulation) ---
    def cross2(a, b, c):
        ux, uy, uz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
        vx, vy, vz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
        return (uy * vz - uz * vy,
                uz * vx - ux * vz,
                ux * vy - uy * vx)

    for f in valid_faces:
        result["triangle_count"] += len(f) - 2
        a = vertices[f[0]]
        for k in range(1, len(f) - 1):
            b = vertices[f[k]]
            c = vertices[f[k + 1]]
            cx, cy, cz = cross2(a, b, c)
            area_sq = cx * cx + cy * cy + cz * cz
            if area_sq <= epsilon:
                result["zero_area_triangles"] += 1

    # --- Edge topology on ORIGINAL polygon perimeter ---
    edge_count = {}
    for f in valid_faces:
        m = len(f)
        for k in range(m):
            i, j = f[k], f[(k + 1) % m]
            if i == j:
                continue  # degenerate perimeter edge; skip
            key = (i, j) if i < j else (j, i)
            edge_count[key] = edge_count.get(key, 0) + 1

    for count in edge_count.values():
        if count == 1:
            result["boundary_edges"] += 1
        elif count > 2:
            result["nonmanifold_edges"] += 1

    return result
