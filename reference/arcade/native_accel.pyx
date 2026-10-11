# cython: language_level=3, boundscheck=False, wraparound=False, cdivision=True
cpdef tuple tick_combo(long combo, double timer, double dt):
    timer = timer-dt
    if timer <= 0.0:
        return 0, 0.0
    return combo, timer

cpdef double squared_distance_xy(double ax, double ay, double bx, double by):
    cdef double dx = ax-bx
    cdef double dy = ay-by
    return dx*dx+dy*dy

