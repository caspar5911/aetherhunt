# value_noise3.py — proposal, not executed
# Deterministic 3D value noise, pure Python, math + functools only.
# Cross-process/platform stable: pure integer arithmetic, no hash(), no random.

import math
from functools import lru_cache

_MASK64 = (1 << 64) - 1
_GOLDEN = 0x9E3779B97F4A7C15  # odd 64-bit constant


def _imul(a, b):
    """Emulate C-style wrapping 64-bit multiply (platform-independent)."""
    return (a * b) & _MASK64


def _mix(a, b, t):
    return a + (b - a) * t


def _quintic(t):
    """Perlin's fade: 6t^5 - 15t^4 + 10t^3, C2-continuous."""
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


@lru_cache(maxsize=1 << 16)
def _lattice_value(xi, yi, zi, seed):
    """
    Hash one integer lattice corner to a float in [0, 1).
    SplitMix64-style mixing; deterministic, order-sensitive, no hash().
    """
    h = (xi & 0xFFFFFFFFFFFFFFFF) ^ seed
    h = _imul(h ^ (h >> 30), 0xBF58476D1CE4E5B9)
    h = _imul(h ^ (h >> 27), 0x94D049BB133111EB)
    h ^= (yi & 0xFFFFFFFFFFFFFFFF)
    h = _imul(h ^ (h >> 31), 0xC2B2AE3D27D4EB4F)
    h ^= (zi & 0xFFFFFFFFFFFFFFFF)
    h = _imul(h ^ (h >> 32), _GOLDEN)
    h ^= h >> 29
    # 53-bit mantissa extraction -> [0,1)
    return ((h >> 11) & ((1 << 53) - 1)) * (2.0 ** -53)


def value_noise3(x, y, z, seed=0):
    """
    Smooth 3D value noise in [0, 1].

    - Deterministic across processes/platforms (pure int/float math,
      no hash(), no random, no environment dependence).
    - Correct for negative coordinates (floor-based lattice).
    - Quintic (C2) trilinear interpolation.
    """
    if not (math.isfinite(x) and math.isfinite(y) and math.isfinite(z)):
        raise ValueError("non-finite coordinate")

    fx = math.floor(x); fy = math.floor(y); fz = math.floor(z)
    xi = int(fx); yi = int(fy); zi = int(fz)

    # Fractional parts in [0,1) even for negative inputs
    tx = x - fx; ty = y - fy; tz = z - fz
    ux = _quintic(tx); uy = _quintic(ty); uz = _quintic(tz)

    v000 = _lattice_value(xi,     yi,     zi,     seed)
    v100 = _lattice_value(xi + 1, yi,     zi,     seed)
    v010 = _lattice_value(xi,     yi + 1, zi,     seed)
    v110 = _lattice_value(xi + 1, yi + 1, zi,     seed)
    v001 = _lattice_value(xi,     yi,     zi + 1, seed)
    v101 = _lattice_value(xi + 1, yi,     zi + 1, seed)
    v011 = _lattice_value(xi,     yi + 1, zi + 1, seed)
    v111 = _lattice_value(xi + 1, yi + 1, zi + 1, seed)

    return _mix(
        _mix(_mix(v000, v100, ux), _mix(v010, v110, ux), uy),
        _mix(_mix(v001, v101, ux), _mix(v011, v111, ux), uy),
        uz,
    )
