"""Generate restrained low-poly experience crystal GLBs without Blender.

The meshes are intentionally simple and editable in Godot: one faceted material,
no baked lighting, no orbit rings, and a progressively evolving crystal cluster.
"""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "xp3d"

COLORS = [
    (0.92, 0.97, 1.00, 0.94),
    (0.24, 1.00, 0.58, 0.94),
    (0.18, 0.74, 1.00, 0.94),
    (0.78, 0.38, 1.00, 0.94),
    (1.00, 0.72, 0.12, 0.96),
]


def normalize(v):
    length = math.sqrt(sum(x * x for x in v)) or 1.0
    return tuple(x / length for x in v)


def rotate(point, rx, rz):
    x, y, z = point
    cx, sx = math.cos(rx), math.sin(rx)
    y, z = y * cx - z * sx, y * sx + z * cx
    cz, sz = math.cos(rz), math.sin(rz)
    return (x * cz - y * sz, x * sz + y * cz, z)


def shard(center, scale, rx=0.0, rz=0.0, sides=6, phase=0.0, irregular=0.08):
    """Return flat-shaded triangles for one asymmetric, elongated crystal."""
    cx, cy, cz = center
    sx, sy, sz = scale
    rings = [
        (-0.60, 0.62, 0.58),
        (0.06, 0.78, 0.70),
        (0.58, 0.48, 0.44),
    ]
    points = []
    for ring_index, (y, xr, zr) in enumerate(rings):
        ring = []
        for i in range(sides):
            angle = phase + math.tau * i / sides
            wobble = 1.0 + irregular * math.sin(i * 2.37 + ring_index * 1.71)
            p = (math.cos(angle) * xr * wobble * sx, y * sy, math.sin(angle) * zr * (2.0 - wobble) * sz)
            p = rotate(p, rx, rz)
            ring.append((p[0] + cx, p[1] + cy, p[2] + cz))
        points.append(ring)
    bottom = rotate((0.07 * sx, -1.00 * sy, -0.04 * sz), rx, rz)
    top = rotate((-0.05 * sx, 1.18 * sy, 0.03 * sz), rx, rz)
    bottom = (bottom[0] + cx, bottom[1] + cy, bottom[2] + cz)
    top = (top[0] + cx, top[1] + cy, top[2] + cz)
    triangles = []
    for i in range(sides):
        j = (i + 1) % sides
        triangles.append((bottom, points[0][j], points[0][i]))
        for a, b in ((0, 1), (1, 2)):
            triangles.append((points[a][i], points[a][j], points[b][j]))
            triangles.append((points[a][i], points[b][j], points[b][i]))
        triangles.append((points[2][i], points[2][j], top))
    return triangles


def diamond(center, scale, rx=0.0, rz=0.0, sides=6, phase=0.0, irregular=0.04):
    """A long double-ended crystal matching the original XP pickup silhouette."""
    cx, cy, cz = center
    sx, sy, sz = scale
    rings = []
    for ring_index, (y, radius) in enumerate(((-0.22, 0.82), (0.22, 0.82))):
        ring = []
        for i in range(sides):
            angle = phase + math.tau * i / sides
            wobble = 1.0 + irregular * math.sin(i * 2.11 + ring_index * 0.83)
            p = (math.cos(angle) * radius * wobble * sx, y * sy, math.sin(angle) * radius * (2.0 - wobble) * sz)
            p = rotate(p, rx, rz)
            ring.append((p[0] + cx, p[1] + cy, p[2] + cz))
        rings.append(ring)
    bottom = rotate((0.02 * sx, -1.42 * sy, -0.02 * sz), rx, rz)
    top = rotate((-0.02 * sx, 1.42 * sy, 0.01 * sz), rx, rz)
    bottom = (bottom[0] + cx, bottom[1] + cy, bottom[2] + cz)
    top = (top[0] + cx, top[1] + cy, top[2] + cz)
    triangles = []
    for i in range(sides):
        j = (i + 1) % sides
        triangles.append((bottom, rings[0][j], rings[0][i]))
        triangles.append((rings[0][i], rings[0][j], rings[1][j]))
        triangles.append((rings[0][i], rings[1][j], rings[1][i]))
        triangles.append((rings[1][i], rings[1][j], top))
    return triangles


def tier_geometry(tier):
    tris = []
    # Two square pyramids joined at their bases: the original icon, only a little taller.
    central = [
        ((0, 0, 0), (0.64, 1.07, 0.58)),
        ((0, 0, 0), (0.66, 1.09, 0.60)),
        ((0, 0, 0), (0.68, 1.11, 0.62)),
        ((0, 0, 0), (0.70, 1.13, 0.64)),
        ((0, 0, 0), (0.72, 1.15, 0.66)),
    ][tier]
    tris += diamond(central[0], central[1], sides=4, phase=math.pi * 0.25, irregular=0.0)

    # Only a few tiny floating diamonds distinguish higher grades.
    float_count = [0, 4, 4, 6, 8][tier]
    radius = 0.90 + 0.025 * tier
    for i in range(float_count):
        a = math.tau * i / max(1, float_count) + 0.25
        x, y = math.cos(a) * radius, math.sin(a) * radius * 0.82
        size = 0.075 + 0.008 * tier
        tris += diamond((x, y, 0.0), (size, size * 1.45, size * 0.75), rz=-a, sides=4, phase=0.0, irregular=0.0)
    return tris


def flat_mesh(triangles):
    positions, normals, indices = [], [], []
    for tri in triangles:
        a, b, c = tri
        ab = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
        ac = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
        normal = normalize((ab[1] * ac[2] - ab[2] * ac[1], ab[2] * ac[0] - ab[0] * ac[2], ab[0] * ac[1] - ab[1] * ac[0]))
        base = len(positions)
        positions.extend(tri)
        normals.extend((normal, normal, normal))
        indices.extend((base, base + 1, base + 2))
    return positions, normals, indices


def align4(blob):
    return blob + b"\0" * ((-len(blob)) % 4)


def pack_floats(rows):
    return b"".join(struct.pack("<3f", *row) for row in rows)


def write_glb(path, tier):
    positions, normals, indices = flat_mesh(tier_geometry(tier))
    pos_blob = pack_floats(positions)
    norm_blob = pack_floats(normals)
    idx_blob = b"".join(struct.pack("<H", i) for i in indices)
    offsets = [0, len(align4(pos_blob)), len(align4(pos_blob)) + len(align4(norm_blob))]
    binary = align4(pos_blob) + align4(norm_blob) + align4(idx_blob)
    mins = [min(p[i] for p in positions) for i in range(3)]
    maxs = [max(p[i] for p in positions) for i in range(3)]
    color = COLORS[tier]
    gltf = {
        "asset": {"version": "2.0", "generator": "Stellaria XP crystal generator"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": f"XP_Crystal_Tier_{tier}"}],
        "meshes": [{"name": f"XP_Crystal_Tier_{tier}", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1}, "indices": 2, "material": 0}]}],
        "materials": [{
            "name": f"XP_Tier_{tier}_Crystal",
            "doubleSided": True,
            "alphaMode": "BLEND",
            "pbrMetallicRoughness": {"baseColorFactor": list(color), "metallicFactor": 0.05, "roughnessFactor": 0.18},
            "emissiveFactor": [color[0] * 0.18, color[1] * 0.18, color[2] * 0.18],
        }],
        "buffers": [{"byteLength": len(binary)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": offsets[0], "byteLength": len(pos_blob), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[1], "byteLength": len(norm_blob), "target": 34962},
            {"buffer": 0, "byteOffset": offsets[2], "byteLength": len(idx_blob), "target": 34963},
        ],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(positions), "type": "VEC3", "min": mins, "max": maxs},
            {"bufferView": 1, "componentType": 5126, "count": len(normals), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5123, "count": len(indices), "type": "SCALAR", "min": [0], "max": [max(indices)]},
        ],
    }
    json_blob = json.dumps(gltf, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    json_blob += b" " * ((-len(json_blob)) % 4)
    total = 12 + 8 + len(json_blob) + 8 + len(binary)
    glb = struct.pack("<4sII", b"glTF", 2, total)
    glb += struct.pack("<I4s", len(json_blob), b"JSON") + json_blob
    glb += struct.pack("<I4s", len(binary), b"BIN\0") + binary
    path.write_bytes(glb)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for tier in range(5):
        write_glb(OUT / f"xp_crystal_{tier}.glb", tier)
    print(f"generated 5 GLB models in {OUT}")


if __name__ == "__main__":
    main()
