"""GLM proposal reviewed by coordinator; see GLM_WORKER_LEDGER.md."""
import math


def foot_target(phase, stride, lift, stance=0.62):
    """Return (forward, up) for a foot at cyclic phase in [0,1).

    Stance (phase < stance): foot moves linearly from +stride/2 to
    -stride/2 in world-forward axis, up == 0.  Swing (phase >= stance):
    foot returns smoothly to +stride/2 with a raised arc, up >= 0,
    zero at both endpoints. Forward position is continuous; vertical
    contact velocity is zero after the coordinator correction.
    """
    phase = float(phase)
    stride = float(stride)
    lift = float(lift)
    stance = float(stance)
    for name, v in (("phase", phase), ("stride", stride), ("lift", lift), ("stance", stance)):
        if not math.isfinite(v):
            raise ValueError("%s must be finite" % name)
    if not (0.0 < stance < 1.0):
        raise ValueError("stance must be in (0, 1)")
    if stride < 0.0 or lift < 0.0:
        raise ValueError("stride and lift must be non-negative")

    phase = phase % 1.0
    if phase < stance:
        t = phase / stance
        forward = stride * (0.5 - t)
        up = 0.0
    else:
        t = (phase - stance) / (1.0 - stance)
        s = t * t * (3.0 - 2.0 * t)  # smoothstep: zero slope at endpoints
        forward = stride * (-0.5 + s)
        up = lift * math.sin(math.pi * t) ** 2  # zero at t=0 and t=1
    return (forward, up)


def knee_point(hip_y, hip_z, foot_y, foot_z, upper, lower, bend=1):
    """Analytic 2-link IK in the (y, z) sagittal plane.

    Returns (knee_y, knee_z).  bend=+1 bows the knee one way,
    bend=-1 the other.  Raises ValueError on nonfinite inputs,
    non-positive lengths, or unreachable targets (distance outside
    [|upper-lower|, upper+lower]).
    """
    vals = (hip_y, hip_z, foot_y, foot_z, upper, lower, bend)
    names = ("hip_y", "hip_z", "foot_y", "foot_z", "upper", "lower", "bend")
    for n, v in zip(names, vals):
        if not math.isfinite(float(v)):
            raise ValueError("%s must be finite" % n)
    upper = float(upper)
    lower = float(lower)
    bend = float(bend)
    if upper <= 0.0 or lower <= 0.0:
        raise ValueError("upper and lower must be positive")
    if abs(bend) < 1e-12:
        raise ValueError("bend must be nonzero")

    dy = float(foot_y) - float(hip_y)
    dz = float(foot_z) - float(hip_z)
    d2 = dy * dy + dz * dz
    d = math.sqrt(d2)
    if d < 1e-12:
        raise ValueError("degenerate target: foot coincides with hip")
    lo = abs(upper - lower)
    hi = upper + lower
    tol = 1e-9 * max(1.0, hi)
    if d > hi + tol or d < lo - tol:
        raise ValueError("unreachable target: distance %g outside [%g, %g]" % (d, lo, hi))
    d = min(max(d, lo), hi)  # clamp only within numerical tolerance band

    # Distance from hip along the hip->foot line to the knee projection.
    a = (d2 + upper * upper - lower * lower) / (2.0 * d)
    h2 = upper * upper - a * a
    h = math.sqrt(max(h2, 0.0))

    uy, uz = dy / d, dz / d          # unit hip->foot
    py, pz = -uz, uy                 # perpendicular
    s = 1.0 if bend > 0 else -1.0
    knee_y = hip_y + a * uy + s * h * py
    knee_z = hip_z + a * uz + s * h * pz

    # Numerical verification: both segments must match their lengths.
    for seg, L in (((knee_y - hip_y, knee_z - hip_z), upper),
                   ((foot_y - knee_y, foot_z - knee_z), lower)):
        err = abs(math.sqrt(seg[0] ** 2 + seg[1] ** 2) - L)
        if err > 1e-6 * max(1.0, L):
            raise ValueError("IK verification failed (segment error %g)" % err)
    return (knee_y, knee_z)
