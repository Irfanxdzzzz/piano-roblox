#!/usr/bin/env python3
"""Bake ANOMALY RUSH trees into a .rbxmx model (Parts, no meshes).

Reads the placement list produced by the game's own Foliage.planTrees (dumped
from a Roblox Luau execution session) and writes `assets/trees.rbxmx`, which
Rojo embeds into Workspace.Trees so the geometry really lives inside the
published place file.

Usage: python3 tools/build_trees.py placements.json assets/trees.rbxmx
"""
import json
import math
import random
import sys
import xml.etree.ElementTree as ET


# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------
def rot_y(v, a):
    x, y, z = v
    c, s = math.cos(a), math.sin(a)
    return (x * c + z * s, y, -x * s + z * c)


def norm(v):
    l = math.sqrt(sum(c * c for c in v))
    return (v[0] / l, v[1] / l, v[2] / l)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1],
            a[2] * b[0] - a[0] * b[2],
            a[0] * b[1] - a[1] * b[0])


def basis_from_x(d):
    """Rotation matrix whose local X axis is `d` (for Roblox Cylinder parts)."""
    r = norm(d)
    up = (0.0, 1.0, 0.0)
    if abs(r[1]) > 0.95:
        up = (1.0, 0.0, 0.0)
    b = norm(cross(r, up))
    u = cross(b, r)
    return (r, u, b)


def cframe_xml(pos, mat):
    r, u, b = mat
    return ("<CoordinateFrame name=\"CFrame\">"
            f"<X>{pos[0]:.4f}</X><Y>{pos[1]:.4f}</Y><Z>{pos[2]:.4f}</Z>"
            f"<R00>{r[0]:.6f}</R00><R01>{u[0]:.6f}</R01><R02>{b[0]:.6f}</R02>"
            f"<R10>{r[1]:.6f}</R10><R11>{u[1]:.6f}</R11><R12>{b[1]:.6f}</R12>"
            f"<R20>{r[2]:.6f}</R20><R21>{u[2]:.6f}</R21><R22>{b[2]:.6f}</R22>"
            "</CoordinateFrame>")


IDENT = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))


# ---------------------------------------------------------------------------
# species look
# ---------------------------------------------------------------------------
SPECIES = {
    "Oak": dict(
        height=17.0, trunk=3.3, spread=1.0,
        bark=(86, 66, 48),
        leaves=[(70, 108, 44), (84, 122, 52), (60, 94, 38), (98, 136, 60)],
        blobs=(11, 13), blob=(2.5, 3.5), crown=(0.74, 0.42, 0.34),
    ),
    "Birch": dict(
        height=19.0, trunk=2.1, spread=0.85,
        bark=(224, 218, 202),
        leaves=[(196, 150, 56), (212, 168, 70), (180, 136, 50), (226, 186, 92)],
        blobs=(9, 11), blob=(2.1, 3.0), crown=(0.76, 0.34, 0.40),
    ),
    "Pine": dict(
        height=20.0, trunk=2.7, spread=0.9,
        bark=(92, 62, 44),
        leaves=[(38, 78, 50), (46, 90, 56), (32, 66, 44), (54, 98, 60)],
        blobs=(14, 17), blob=(1.5, 2.6), crown=(0.62, 0.34, 0.52),
    ),
    "Willow": dict(
        height=13.5, trunk=3.6, spread=1.05,
        bark=(96, 78, 54),
        leaves=[(116, 142, 62), (132, 156, 72), (102, 126, 56), (144, 166, 84)],
        blobs=(11, 14), blob=(2.6, 3.8), crown=(0.72, 0.52, 0.30),
    ),
}

TRUNK_MATERIAL = 512      # Enum.Material.Wood
LEAF_MATERIAL = 1288      # Enum.Material.LeafyGrass
SHAPE_BALL = 0
SHAPE_CYLINDER = 2


# ---------------------------------------------------------------------------
# tree building (local space, +Y up, base at origin)
# ---------------------------------------------------------------------------
def build_tree(species, seed):
    cfg = SPECIES[species]
    rng = random.Random(seed)
    parts = []   # (name, size(3), cframe_entry, color rgb, material, shape, collide)

    h = cfg["height"]
    d = cfg["trunk"]
    bark = cfg["bark"]

    # ---- trunk: three tapered cylinder segments, gently leaning ----
    lean = (rng.uniform(-0.5, 0.5), rng.uniform(-0.4, 0.4))
    segs = [(0.0, 0.40, 1.00), (0.40, 0.68, 0.74), (0.68, 0.92, 0.52)]
    prev_top = (0.0, 0.0, 0.0)
    for i, (t0, t1, dia) in enumerate(segs):
        p0 = (lean[0] * t0, h * t0, lean[1] * t0)
        p1 = (lean[0] * t1 * 1.4, h * t1, lean[1] * t1 * 1.4)
        direction = norm((p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]))
        length = math.dist(p0, p1)
        mid = ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2)
        diam = d * dia
        parts.append((f"Trunk_{i + 1}", (length, diam, diam),
                      (mid, basis_from_x(direction)), bark, TRUNK_MATERIAL,
                      SHAPE_CYLINDER, True))
        prev_top = p1

    # ---- branches ----
    branch_count = 0 if species == "Pine" else rng.randint(3, 5)
    tips = []
    for i in range(branch_count):
        t = 0.58 + 0.09 * i + rng.uniform(-0.02, 0.02)
        start = (lean[0] * t * 1.3, h * t, lean[1] * t * 1.3)
        ang = rng.uniform(0, math.tau)
        up = rng.uniform(0.35, 0.85)
        reach = rng.uniform(0.22, 0.34) * h * cfg["spread"]
        direction = norm((math.cos(ang), up, math.sin(ang)))
        end = (start[0] + direction[0] * reach,
               start[1] + direction[1] * reach,
               start[2] + direction[2] * reach)
        mid = ((start[0] + end[0]) / 2, (start[1] + end[1]) / 2, (start[2] + end[2]) / 2)
        parts.append((f"Branch_{i + 1}", (reach, d * 0.42, d * 0.42),
                      (mid, basis_from_x(direction)), bark, TRUNK_MATERIAL,
                      SHAPE_CYLINDER, False))
        tips.append(end)

    # ---- canopy ----
    count = rng.randint(*cfg["blobs"])
    cy, spread_xz, spread_y = cfg["crown"]
    center_y = h * cy
    size_range = cfg["blob"]
    leaves = cfg["leaves"]

    def add_blob(pos, radius, shade_index):
        base = leaves[shade_index % len(leaves)]
        jitter = rng.randint(-8, 8)
        col = tuple(max(0, min(255, c + jitter)) for c in base)
        sx = radius * 2 * rng.uniform(0.92, 1.12)
        sy = radius * 2 * rng.uniform(0.72, 0.9)
        sz = radius * 2 * rng.uniform(0.92, 1.12)
        yaw = rng.uniform(0, math.tau)
        c, s = math.cos(yaw), math.sin(yaw)
        mat = ((c, 0.0, s), (0.0, 1.0, 0.0), (-s, 0.0, c))
        parts.append((f"Leaf_{len(parts)}", (sx, sy, sz), (pos, mat), col,
                      LEAF_MATERIAL, SHAPE_BALL, False))

    # branch-tip clusters first so the canopy follows the limb structure
    for tip in tips:
        add_blob(tip, rng.uniform(*size_range) * 0.92, 0)
        add_blob((tip[0] + rng.uniform(-1.4, 1.4),
                  tip[1] + rng.uniform(-0.9, 0.9),
                  tip[2] + rng.uniform(-1.4, 1.4)),
                 rng.uniform(*size_range) * 0.8, 1)

    if species == "Pine":
        # conical rings, wide at the bottom, tight at the top
        rings = 7
        for r_i in range(rings):
            t = r_i / (rings - 1)
            y = h * (0.26 + 0.70 * t)
            radius = (1.0 - t) * h * 0.30 * cfg["spread"]
            blob_r = size_range[1] * (1.0 - 0.55 * t)
            n = max(2, int(round(4 * (1 - t) + 1)))
            for k in range(n):
                a = math.tau * k / n + r_i * 0.7 + rng.uniform(-0.2, 0.2)
                pos = (math.cos(a) * radius * rng.uniform(0.75, 1.05), y,
                       math.sin(a) * radius * rng.uniform(0.75, 1.05))
                add_blob(pos, blob_r * rng.uniform(0.9, 1.15), k + r_i)
        add_blob((0, h * 0.99, 0), size_range[0] * 1.15, 2)
    else:
        remaining = max(0, count - 2 * len(tips))
        for _ in range(remaining):
            a = rng.uniform(0, math.tau)
            rr = math.sqrt(rng.random())
            pos = (math.cos(a) * rr * h * spread_xz * cfg["spread"],
                   center_y + rng.uniform(-1.0, 1.0) * h * spread_y,
                   math.sin(a) * rr * h * spread_xz * cfg["spread"])
            add_blob(pos, rng.uniform(*size_range), rng.randint(0, 3))
        # a couple of darker inner blobs give the canopy depth
        for _ in range(2 if species != "Birch" else 1):
            pos = (rng.uniform(-1.0, 1.0) * h * spread_xz * 0.45,
                   center_y - h * spread_y * 0.35,
                   rng.uniform(-1.0, 1.0) * h * spread_xz * 0.45)
            add_blob(pos, rng.uniform(*size_range) * 0.85,
                     len(cfg["leaves"]) - 1)

    return parts


# ---------------------------------------------------------------------------
# rbxmx writing
# ---------------------------------------------------------------------------
def esc(text):
    return (text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;"))


def part_xml(part, ref, base, yaw):
    name, size, (pos, mat), col, material, shape, collide = part
    world = rot_y(pos, yaw)
    world_pos = (base[0] + world[0], base[1] + world[1], base[2] + world[2])
    if yaw:
        c, s = math.cos(yaw), math.sin(yaw)
        ry = ((c, 0.0, s), (0.0, 1.0, 0.0), (-s, 0.0, c))
        def mul(mm, v):
            return tuple(mm[i][0] * v[0] + mm[i][1] * v[1] + mm[i][2] * v[2]
                         for i in range(3))
        mat = tuple(mul(ry, mat[i]) for i in range(3))
    rot = cframe_xml(world_pos, mat)
    return (f'<Item class="Part" referent="RBX{ref}"><Properties>'
            f'<string name="Name">{esc(name)}</string>'
            f'<bool name="Anchored">true</bool>'
            f'<bool name="CanCollide">{"true" if collide else "false"}</bool>'
            f'<bool name="CanQuery">{"true" if collide else "false"}</bool>'
            f'<bool name="CanTouch">{"true" if collide else "false"}</bool>'
            f'<bool name="CastShadow">true</bool>'
            f'<Color3 name="Color"><R>{col[0] / 255:.4f}</R><G>{col[1] / 255:.4f}</G>'
            f'<B>{col[2] / 255:.4f}</B></Color3>'
            f'{rot}'
            f'<token name="Material">{material}</token>'
            f'<token name="shape">{shape}</token>'
            f'<Vector3 name="size"><X>{size[0]:.4f}</X><Y>{size[1]:.4f}</Y>'
            f'<Z>{size[2]:.4f}</Z></Vector3>'
            f'</Properties></Item>')


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else "placements.json"
    dst = sys.argv[2] if len(sys.argv) > 2 else "assets/trees.rbxmx"
    with open(src) as fh:
        data = json.load(fh)
    trees = data["trees"] if isinstance(data, dict) else data

    ref = 1
    items = []
    stats = {}
    total_parts = 0
    for idx, t in enumerate(trees):
        species = t["type"]
        base = (float(t["x"]), float(t["y"]), float(t["z"]))
        yaw = float(t.get("yaw", 0.0))
        scale = float(t.get("scale", 1.0))
        hero = bool(t.get("hero"))

        # scale is applied by baking it into the local geometry
        parts = build_tree(species, seed=1000 + idx)
        scaled = []
        for name, size, (pos, mat), col, material, shape, collide in parts:
            scaled.append((name,
                           (size[0] * scale, size[1] * scale, size[2] * scale),
                           ((pos[0] * scale, pos[1] * scale, pos[2] * scale), mat),
                           col, material, shape, collide))

        model_name = ("Hero" if hero else "") + species + "Tree"
        children = []
        for part in scaled:
            children.append(part_xml(part, ref, base, yaw))
            ref += 1
        items.append(f'<Item class="Model" referent="RBX{ref}"><Properties>'
                     f'<string name="Name">{model_name}</string>'
                     f'</Properties>{"".join(children)}</Item>')
        ref += 1
        stats[species] = stats.get(species, 0) + 1
        total_parts += len(scaled)

    xml = ('<roblox version="4"><Item class="Folder" referent="RBX0"><Properties>'
           '<string name="Name">Trees</string></Properties>'
           + "".join(items) + '</Item></roblox>')
    with open(dst, "w") as fh:
        fh.write(xml)

    print(f"wrote {dst}: {len(trees)} trees, {total_parts} parts, species={stats}")
    print(f"avg parts/tree = {total_parts / max(1, len(trees)):.1f}")


if __name__ == "__main__":
    main()
