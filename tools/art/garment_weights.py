import math


def _valid_number(x):
    return isinstance(x, (int, float)) and not isinstance(x, bool) and math.isfinite(x)


def _smoothstep(t):
    return t * t * (3.0 - 2.0 * t)


def garment_weights(z, top_z, bottom_z, max_leg=0.75):
    if not (_valid_number(z) and _valid_number(top_z)
            and _valid_number(bottom_z) and _valid_number(max_leg)):
        return (1.0, 0.0)
    if top_z <= bottom_z:
        return (1.0, 0.0)

    max_leg = min(1.0, max(0.0, max_leg))

    if z >= top_z:
        return (1.0, 0.0)
    if z <= bottom_z:
        return (1.0 - max_leg, max_leg)

    t = (top_z - z) / (top_z - bottom_z)
    t = min(1.0, max(0.0, t))

    leg = max_leg * _smoothstep(t)
    root = 1.0 - leg
    return (root, leg)
