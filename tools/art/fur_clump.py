"""Reviewed GLM offline clump proposal; parent adds root-row phase jitter after a stripe counterexample."""
import math

_MASK64 = (1 << 64) - 1

def _mix64(x: int) -> int:
    x = (x + 0x9E3779B97F4A7C15) & _MASK64
    x ^= x >> 30; x = (x * 0xBF58476D1CE4E5B9) & _MASK64
    x ^= x >> 27; x = (x * 0x94D049BB133111EB) & _MASK64
    x ^= x >> 31
    return x

def _root_hash(i: int, j: int, seed: int) -> int:
    return _mix64(_mix64((i & _MASK64) ^ 0xA5A5F00D) ^
                  _mix64((j & _MASK64) ^ 0x1B7EDEAD) ^
                  _mix64(seed & _MASK64))

def _smoothstep(x: float) -> float:
    x = 0.0 if x < 0.0 else (1.0 if x > 1.0 else x)
    return x * x * (3.0 - 2.0 * x)

def fur_clump(u, v, seed=0) -> float:
    """Deterministic [0,1] mask of tapered hair clumps flowing along +v.

    Coordinates are in hair cells (~1 wide, ~2 long). Continuous across
    integer u / v-cell boundaries; accepts any finite floats incl. negatives.
    """
    # --- validation ---
    for name, val in (("u", u), ("v", v)):
        if isinstance(val, bool) or not isinstance(val, (int, float)):
            raise TypeError(f"{name} must be a real number, got {type(val).__name__}")
        if not math.isfinite(val):
            raise ValueError(f"{name} must be finite, got {val!r}")
    if isinstance(seed, bool) or not isinstance(seed, int):
        raise TypeError("seed must be an int")

    ROW = 2.0          # row spacing along v (clump length ~ 2 cells)
    STAG = 0.5         # stagger of alternate rows in u
    bend_amp = 0.35    # max lateral bend, in cells
    root_w = 0.42      # half-width at root, in cells
    taper = 0.65       # width exponent: wide root -> thin tip

    iu = math.floor(u)
    jv = math.floor(v / ROW)

    best = 0.0
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            i, j = iu + di, jv + dj
            h = _root_hash(i, j, seed)
            # decode deterministic per-clump parameters from hash bits
            bend = ((h & 0xFFFF) / 65535.0 - 0.5) * 2.0 * bend_amp   # [-amp, +amp]
            skew = (((h >> 16) & 0xFF) / 255.0 - 0.5) * 0.4          # curve asymmetry
            wmul = 0.75 + ((h >> 24) & 0xFF) / 255.0 * 0.5           # width variety
            u0 = i + (STAG if (j & 1) else 0.0)                      # staggered root
            v0 = j * ROW + ((((h >> 32) & 0xFF) / 255.0) - 0.5) * 0.6

            t = (v - v0) / ROW                                       # 0 at root, 1 at tip
            if t < -0.15 or t > 1.15:                                # cheap reject
                continue
            # smooth quadratic centerline: gentle narrow curve, not a sine stripe
            uc = u0 + bend * t * t + skew * t * (1.0 - t)
            # envelope: soft fade-in at root, fade-out at tip
            env = _smoothstep(t / 0.15) * _smoothstep((1.0 - t) / 0.20)
            if env <= 0.0:
                continue
            # tapered width: wide root, thin tip
            w = root_w * wmul * max(1.0 - t, 1e-3) ** taper
            d = abs(u - uc) / w
            if d >= 1.0:
                continue
            val = env * (1.0 - _smoothstep(d))  # soft-edged cross-section
            if val > best:
                best = val
    return best
