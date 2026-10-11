"""Portable fallback shadowed by the optional compiled Cython extension."""
def tick_combo(combo, timer, dt):
    timer = max(0.0, timer-dt)
    return (0 if timer == 0.0 else combo), timer


def squared_distance_xy(ax, ay, bx, by):
    dx = ax-bx
    dy = ay-by
    return dx*dx+dy*dy

# Keep this wrapper importable even when an optional binary has a wrong ABI.
try:
    from _native_accel import tick_combo, squared_distance_xy
except (ImportError, OSError):
    pass
