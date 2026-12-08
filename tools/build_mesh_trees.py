#!/usr/bin/env python3
"""Bake ANOMALY RUSH mesh trees into assets/trees.rbxmx.

Every tree = Model with
  * Bark    MeshPart  (MeshId + bark TextureID, collides off, invisible collider)
  * Leaves  MeshPart  (MeshId + SurfaceAppearance ColorMap/AlphaMode cutout,
                       double sided, anchored)
  * TrunkCollider Part (invisible, CanCollide)

Positions come from the v71 tree placements (extracted from the live place),
so the new meshes sit exactly where the old part trees were.

Usage: python3 tools/build_mesh_trees.py [out.rbxmx]
"""
import json
import math
import os
import sys

PLACEMENTS = os.environ.get("PLACEMENTS", "/tmp/opencode/placements_full.json")
MESHES = os.environ.get("MESHES", "/tmp/opencode/tree_meshes.json")
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "assets", "trees.rbxmx")

ALPHA_TRANSPARENCY = 1          # Enum.AlphaMode.Transparency (alpha cutout)
BASE_HEIGHT = {"Oak": 17.0, "Birch": 19.0, "Pine": 20.0, "Willow": 13.5}
TRUNK_RADIUS = {"Oak": 0.62, "Birch": 0.40, "Pine": 0.55, "Willow": 0.60}


def esc(text):
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def content(name, url):
    return f'<Content name="{name}"><url>{esc(url)}</url></Content>'


def vector(name, v):
    return (f'<Vector3 name="{name}"><X>{v[0]:.4f}</X><Y>{v[1]:.4f}</Y>'
            f'<Z>{v[2]:.4f}</Z></Vector3>')


def cframe(pos, yaw):
    c, s = math.cos(yaw), math.sin(yaw)
    return ('<CoordinateFrame name="CFrame">'
            f'<X>{pos[0]:.4f}</X><Y>{pos[1]:.4f}</Y><Z>{pos[2]:.4f}</Z>'
            f'<R00>{c:.6f}</R00><R01>0</R01><R02>{s:.6f}</R02>'
            '<R10>0</R10><R11>1</R11><R12>0</R12>'
            f'<R20>{-s:.6f}</R20><R21>0</R21><R22>{c:.6f}</R22>'
            '</CoordinateFrame>')


def surface_appearance(color_map, ref):
    return ('<Item class="SurfaceAppearance" referent="RBXSA' + str(ref) + '"><Properties>'
            '<string name="Name">SurfaceAppearance</string>'
            + content("ColorMap", color_map) +
            '<token name="AlphaMode">%d</token>' % ALPHA_TRANSPARENCY +
            '<token name="MaterialPattern">0</token>'
            '<float name="AlphaScale">1</float>'
            '</Properties></Item>')


def mesh_part(name, mesh_id, texture_id, size, pos, yaw, ref,
              double_sided=False, sa=None, collide=False):
    props = [
        f'<string name="Name">{esc(name)}</string>',
        '<bool name="Anchored">true</bool>',
        f'<bool name="CanCollide">{"true" if collide else "false"}</bool>',
        '<bool name="CanQuery">false</bool>',
        '<bool name="CanTouch">false</bool>',
        '<bool name="CastShadow">true</bool>',
        '<bool name="Locked">true</bool>',
    ]
    if double_sided:
        props.append('<bool name="DoubleSided">true</bool>')
    if texture_id:
        props.append(content("TextureID", texture_id))
    props.append(content("MeshId", mesh_id))
    props.append(vector("size", size))
    props.append(cframe(pos, yaw))
    inner = "".join(props)
    return (f'<Item class="MeshPart" referent="RBX{ref}"><Properties>{inner}'
            '</Properties>' + (sa or '') + '</Item>')


def collider(name, diameter, height, pos, ref):
    return ('<Item class="Part" referent="RBX' + str(ref) + '"><Properties>'
            f'<string name="Name">{esc(name)}</string>'
            '<bool name="Anchored">true</bool>'
            '<bool name="CanCollide">true</bool>'
            '<bool name="CanQuery">false</bool>'
            '<bool name="CanTouch">false</bool>'
            '<bool name="CastShadow">false</bool>'
            '<Color3uint8 name="Color3uint8">5987161</Color3uint8>'
            '<float name="Transparency">1</float>'
            f'{vector("size", (diameter, height, diameter))}'
            f'{cframe((pos[0], pos[1] + height / 2.0, pos[2]), 0.0)}'
            '<token name="shape">0</token>'
            '</Properties></Item>')


def main():
    payload = json.load(open(PLACEMENTS))
    items = payload["results"][0][0]["items"]
    raw = json.load(open(MESHES))
    if isinstance(raw.get("results"), list):
        entries = raw["results"][0][0]["result"]
    else:
        entries = raw["result"]
    models = {}
    for entry in entries:
        parts = {}
        for part in entry["parts"]:
            node = part["node"].lower()
            if node.endswith("_bark"):
                parts["bark"] = part
            elif node.endswith("_leaves"):
                parts["leaves"] = part
        models[entry["key"]] = parts

    ref = 10
    out = []
    stats = {}
    for t in items:
        name = t["name"]
        hero = name.startswith("Hero")
        sp = next(s for s in BASE_HEIGHT if s.lower() in name.lower())
        parts = models[f"Tree{sp}"]
        bark, leaves = parts["bark"], parts["leaves"]

        s = float(t["extY"]) / BASE_HEIGHT[sp]
        base = (float(t["x"]), float(t["y"]), float(t["z"]))
        yaw = math.atan2(-float(t["r02"]), float(t["r00"]))
        c, sn = math.cos(yaw), math.sin(yaw)
        label = ("Hero" if hero else "") + sp + "Tree"

        def place(part):
            """Model-space MeshPart CFrame/Size -> world, uniform scale s."""
            cf = [float(v) for v in part["cf"].split(",")]
            ox, oy, oz = cf[0] * s, cf[1] * s, cf[2] * s
            pos = (base[0] + c * ox + sn * oz, base[1] + oy, base[2] - sn * ox + c * oz)
            size = [float(v) * s for v in part["size"].split(",")]
            return pos, size

        bark_pos, bark_size = place(bark)
        leaf_pos, leaf_size = place(leaves)

        sa = surface_appearance(leaves["textureId"], ref + 1)
        children = [
            mesh_part(f"{sp}Bark", bark["meshId"], bark["textureId"], bark_size,
                      bark_pos, yaw, ref),
            mesh_part(f"{sp}Leaves", leaves["meshId"], None, leaf_size,
                      leaf_pos, yaw, ref + 1, double_sided=True, sa=sa),
            collider("TrunkCollider", TRUNK_RADIUS[sp] * 2.0 * s,
                     float(t["extY"]) * 0.8, base, ref + 2),
        ]
        ref += 3
        out.append(f'<Item class="Model" referent="RBX{ref}"><Properties>'
                   f'<string name="Name">{esc(label)}</string>'
                   f'</Properties>{"".join(children)}</Item>')
        ref += 1
        stats[sp] = stats.get(sp, 0) + 1

    xml = ('<roblox version="4"><Item class="Folder" referent="RBX1"><Properties>'
           '<string name="Name">Trees</string></Properties>' + "".join(out) +
           '</Item></roblox>')
    with open(OUT, "w") as fh:
        fh.write(xml)
    print(f"wrote {OUT}: {len(items)} trees {stats}")


if __name__ == "__main__":
    main()
