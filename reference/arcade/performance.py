"""Phase 6 data-oriented helpers for dense motion and broad-phase collision."""
from collections import defaultdict
import math

try:
    import numpy as np
except ImportError:
    np = None

NUMPY_ENABLED = np is not None
VECTOR_THRESHOLD = 48
# Object-to-array round trips cost more than scalar motion at the game's caps.
# Keep the experimental path explicit until the engine owns persistent arrays.
VECTOR_ENABLED = False


def integrate(objects, dt, age_scale=1.0):
    """Advance x/y/age, vectorising dense collections in C-contiguous float32 arrays."""
    count = len(objects)
    if not VECTOR_ENABLED or count < VECTOR_THRESHOLD or np is None:
        for obj in objects:
            obj.age += dt * age_scale
            obj.x += obj.vx * dt * age_scale
            obj.y += obj.vy * dt * age_scale
        return False
    positions = np.empty((count, 2), dtype=np.float32, order="C")
    velocities = np.empty((count, 2), dtype=np.float32, order="C")
    ages = np.empty(count, dtype=np.float32, order="C")
    for index, obj in enumerate(objects):
        positions[index] = obj.x, obj.y
        velocities[index] = obj.vx, obj.vy
        ages[index] = obj.age
    step = np.float32(dt * age_scale)
    positions += velocities * step
    ages += step
    for index, obj in enumerate(objects):
        obj.x, obj.y = float(positions[index, 0]), float(positions[index, 1])
        obj.age = float(ages[index])
    return True


class SpatialHash:
    """Reusable broad-phase grid; precise circle tests remain authoritative."""
    __slots__ = ("cell_size", "cells")

    def __init__(self, cell_size=128):
        self.cell_size = float(cell_size)
        self.cells = defaultdict(list)

    def rebuild(self, objects):
        self.cells.clear()
        size = self.cell_size
        for obj in objects:
            self.cells[(math.floor(obj.x/size), math.floor(obj.y/size))].append(obj)
        return self

    def query(self, x, y, radius):
        size = self.cell_size
        left, right = math.floor((x-radius)/size), math.floor((x+radius)/size)
        bottom, top = math.floor((y-radius)/size), math.floor((y+radius)/size)
        for gx in range(left, right+1):
            for gy in range(bottom, top+1):
                yield from self.cells.get((gx, gy), ())


def squared_distance(a, b):
    dx = a.x-b.x
    dy = a.y-b.y
    return dx*dx+dy*dy


def circles_overlap(a, b):
    radius = a.r+b.r
    return squared_distance(a, b) < radius*radius
