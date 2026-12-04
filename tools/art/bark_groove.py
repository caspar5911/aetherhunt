"""gx10-current offline proposal; parent finite-input and narrower groove corrections."""
import math


def bark_groove(u, v):
    """Smooth periodic bark groove field: narrow meandering vertical grooves.

    Period 1 in both u and v. Returns a continuous value in [0, 1].
    """
    # ---- validation -------------------------------------------------------
    for name, val in (("u", u), ("v", v)):
        if isinstance(val, bool) or not isinstance(val, (int, float)):
            raise ValueError("%s must be a real number" % name)
        if not math.isfinite(val):
            raise ValueError("%s must be finite" % name)

    # Parent correction: reduce before multiplying so all finite floats work.
    u %= 1.0
    v %= 1.0
    TAU = 2.0 * math.pi

    # ---- meander: groove centerline drifts with v (smooth, periodic) ------
    meander = (
        0.055 * math.sin(TAU * v)
        + 0.038 * math.sin(TAU * 2.0 * v + 1.3)
        + 0.024 * math.sin(TAU * 3.0 * v + 4.1)
        + 0.014 * math.sin(TAU * 5.0 * v + 2.2)
    )

    # ---- irregular ridge widths: warp the phase by its own harmonics ------
    # (function of (u + meander) only, so periodicity in u is preserved)
    x = u + meander
    phase = TAU * x + 0.38 * math.sin(TAU * x + 0.9) + 0.16 * math.sin(TAU * 2.0 * x + 2.7)

    # ---- groove profile: narrow valleys, broad rounded ridges -------------
    t = 0.5 + 0.5 * math.cos(phase)          # 0 at groove center, 1 at ridge
    groove = t ** 8            # smooth sharpening (t^2.5)

    # ---- slow depth / width variation along v -----------------------------
    depth = 0.86 + 0.14 * math.sin(TAU * v + 0.7) + 0.08 * math.sin(TAU * 2.0 * v + 2.1)

    # ---- faint longitudinal fiber detail (still u-periodic, smooth) -------
    fiber = 0.06 * math.sin(TAU * (2.0 * x) + TAU * v + 1.1)

    value = groove * depth + fiber * (0.4 + 0.6 * groove)

    # ---- clamp to [0, 1] ---------------------------------------------------
    if value < 0.0:
        return 0.0
    if value > 1.0:
        return 1.0
    return value
