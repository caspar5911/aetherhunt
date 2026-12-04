"""Reviewed local gx10-current offline profile interpolation."""
import math


def sample_profile(rings, z):
    """Linearly interpolate an armour/boot profile at height z.

    rings: sequence of (height, radius_x, radius_y, centre_y), >=2 items,
    heights strictly increasing and finite, radii finite and > 0,
    centre_y finite. z outside [min_height, max_height] is clamped.
    Returns (radius_x, radius_y, centre_y). Input is not mutated.
    """
    if not isinstance(rings, (list, tuple)):
        raise TypeError("rings must be a list or tuple")
    if len(rings) < 2:
        raise ValueError("need at least 2 rings")

    cleaned = []
    for ring in rings:
        if not isinstance(ring, (list, tuple)) or len(ring) != 4:
            raise ValueError("each ring must have exactly 4 values")
        vals = []
        for v in ring:
            if isinstance(v, bool) or not isinstance(v, (int, float)):
                raise TypeError("ring values must be real numbers")
            v = float(v)
            if not math.isfinite(v):
                raise ValueError("ring values must be finite")
            vals.append(v)
        h, rx, ry, cy = vals
        if rx <= 0 or ry <= 0:
            raise ValueError("radii must be positive")
        cleaned.append((h, rx, ry, cy))

    for i in range(1, len(cleaned)):
        if not cleaned[i][0] > cleaned[i - 1][0]:
            raise ValueError("heights must be strictly increasing")

    if isinstance(z, bool) or not isinstance(z, (int, float)):
        raise TypeError("z must be a real number")
    z = float(z)
    if not math.isfinite(z):
        raise ValueError("z must be finite")

    lo, hi = cleaned[0], cleaned[-1]
    if z <= lo[0]:
        return (lo[1], lo[2], lo[3])
    if z >= hi[0]:
        return (hi[1], hi[2], hi[3])

    for i in range(1, len(cleaned)):
        h0, rx0, ry0, cy0 = cleaned[i - 1]
        h1, rx1, ry1, cy1 = cleaned[i]
        if z <= h1:
            scale = max(abs(h0),abs(h1),abs(z),1.0)
            t = (z/scale - h0/scale) / (h1/scale - h0/scale)
            return (
                (1-t)*rx0 + t*rx1,
                (1-t)*ry0 + t*ry1,
                (1-t)*cy0 + t*cy1,
            )
    # unreachable
    raise RuntimeError("interpolation failed")
