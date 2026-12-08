#!/usr/bin/env python3
"""Tree asset pipeline for ANOMALY RUSH mesh trees (persistent helper).

Subcommands
  upload      upload blender/out/Tree*.glb as Model assets, record ids
  load        InsertService:LoadAsset each model, record MeshId/TextureID/CFrame
  own         verify every model/mesh/texture asset is owned by the creator
  verify      parse a .rbxlx and prove the mesh trees are inside it
  live        verify the published place (counts, SA alpha, ground gap)

Usage: python3 tools/tree_pipeline.py <subcommand> [args]
"""
import json
import os
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from collections import Counter

# Fresh egress-proxy credentials live here; a long-lived shell can carry stale ones
# after the runtime restarts (symptom: "Tunnel connection failed: 407").
_EGRESS_ENV = "/etc/hatch-egress.env"
_LOCAL_EGRESS_ENV = os.path.expanduser("~/.egress-proxy.env")
for _envf in (_EGRESS_ENV, _LOCAL_EGRESS_ENV):
    if os.path.exists(_envf):
        for _line in open(_envf):
            _line = _line.strip()
            if _line and not _line.startswith("#") and "=" in _line:
                _k, _v = _line.split("=", 1)
                os.environ[_k] = _v

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
BIN = "/home/hatch/workspace/custom-connectors/custom.roblox-open-cloud/bin"
OUT = "/home/hatch/workspace/anomaly-rush-map/blender/out"
ACTORS = os.path.join(REPO, "assets", "tree_assets.json")
MESHES = os.path.join(REPO, "assets", "tree_meshes.json")
UNIVERSE = "9526313082"
PLACE = "106831911604720"
OWNER = "10309221053"
SPECIES = ["Oak", "Birch", "Pine", "Willow"]


def probe(method, url, body=None):
    args = ["python3", f"{BIN}/probe_oc.py", method, url]
    if body is not None:
        args.append(json.dumps(body))
    return json.loads(subprocess.run(args, capture_output=True, text=True).stdout)


def upload(path, name, asset_type="Model"):
    out = subprocess.run(["python3", f"{BIN}/upload_model.py", OWNER, name, path, asset_type],
                         capture_output=True, text=True)
    res = json.loads(out.stdout)
    if res["http_status"] not in (200, 201):
        raise RuntimeError(f"upload failed {res['http_status']}: {res['body'][:400]}")
    op = res["body"]["path"].split("/")[-1]
    print(f"  operation {op}", flush=True)
    for _ in range(150):
        b = probe("GET", f"https://apis.roblox.com/assets/v1/operations/{op}").get("body", {})
        if isinstance(b, str):
            raise RuntimeError(b[:300])
        if b.get("done"):
            r = b.get("response") or {}
            return {"assetId": r.get("assetId"), "assetType": r.get("assetType"),
                    "creator": (r.get("creationContext") or {}).get("creator", {}).get("userId"),
                    "moderation": (r.get("moderationResult") or {}).get("moderationState"),
                    "name": r.get("displayName")}
        time.sleep(4)
    raise RuntimeError("operation timeout")


def session(script, version):
    url = (f"https://apis.roblox.com/cloud/v2/universes/{UNIVERSE}/places/{PLACE}"
           f"/versions/{version}/luau-execution-session-tasks")
    body = json.loads(subprocess.run(
        ["python3", f"{BIN}/probe_oc.py", "POST", url, json.dumps({"script": script})],
        capture_output=True, text=True).stdout)["body"]
    full = "https://apis.roblox.com/cloud/v2/" + body["path"]
    for _ in range(160):
        bb = json.loads(subprocess.run(["python3", f"{BIN}/probe_oc.py", "GET", full],
                                       capture_output=True, text=True).stdout).get("body", {})
        if bb.get("state") != "PROCESSING":
            return bb.get("output") or {"error": str(bb.get("error"))}
        time.sleep(3)
    return {"error": "timeout"}


def cmd_upload(tag):
    data = json.load(open(ACTORS)) if os.path.exists(ACTORS) else {"models": {}}
    data.setdefault("models", {})
    for sp in SPECIES:
        info = upload(os.path.join(OUT, f"Tree{sp}.glb"), f"AnomalyRush Tree {sp} {tag}", "Model")
        data["models"][sp] = info
        json.dump(data, open(ACTORS, "w"), indent=1)
        print(sp, info, flush=True)


def cmd_load(version):
    assets = json.load(open(ACTORS))
    ids = {k: v["assetId"] for k, v in assets["models"].items()}
    listing = ",\n".join(f'["Tree{k}"]={v}' for k, v in ids.items())
    script = r'''
local InsertService = game:GetService("InsertService")
local ids = {''' + listing + r'''}
local out = {}
for key, id in pairs(ids) do
  local entry = { key = key, assetId = tostring(id), parts = {} }
  local ok, model = pcall(function() return InsertService:LoadAsset(id) end)
  entry.ok = ok
  if ok and typeof(model) == "Instance" then
    for _, d in ipairs(model:GetDescendants()) do
      if d:IsA("MeshPart") then
        table.insert(entry.parts, { node = d.Name, meshId = d.MeshId,
                                    textureId = d.TextureID, size = tostring(d.Size),
                                    cf = tostring(d.CFrame) })
      end
    end
    model:Destroy()
  else
    entry.err = tostring(model)
  end
  table.insert(out, entry)
end
return { { result = out } }
'''
    res = session(script, version)
    json.dump(res, open(MESHES, "w"), indent=1)
    print(json.dumps(res, indent=1)[:2600])


def cmd_own():
    assets = json.load(open(ACTORS))
    entries = json.load(open(MESHES))["results"][0][0]["result"]
    report, ok = {"models": {}, "assets": {}}, True
    for sp, info in assets["models"].items():
        rid = str(info["assetId"])
        b = probe("GET", f"https://apis.roblox.com/assets/v1/assets/{rid}").get("body") or {}
        if isinstance(b, str):
            b = json.loads(b)
        creator = ((b.get("creationContext") or {}).get("creator") or {}).get("userId")
        report["models"][sp] = {"assetId": rid, "creator": creator,
                                "type": b.get("assetType"), "state": b.get("state")}
        ok &= str(creator) == OWNER
    for entry in entries:
        sp = entry["key"].replace("Tree", "")
        for part in entry["parts"]:
            kind = "bark" if part["node"].endswith("_Bark") else "leaves"
            for what, rid in (("mesh", part["meshId"]), ("tex", part["textureId"])):
                rid = str(rid).split("//")[-1]
                b = probe("GET", f"https://apis.roblox.com/assets/v1/assets/{rid}").get("body") or {}
                if isinstance(b, str):
                    b = json.loads(b)
                creator = ((b.get("creationContext") or {}).get("creator") or {}).get("userId")
                report["assets"][f"{sp}_{kind}_{what}"] = {"assetId": rid, "creator": creator,
                                                           "type": b.get("assetType")}
                ok &= str(creator) == OWNER
    json.dump(report, open(os.path.join(REPO, "assets", "tree_ownership.json"), "w"), indent=1)
    print(json.dumps(report, indent=1)[:3000])
    print("OWNERSHIP OK" if ok else "OWNERSHIP FAILED")
    return 0 if ok else 1


def _items(node):
    return [c for c in node if c.tag == "Item"]


def _props(item):
    out = {}
    p = item.find("Properties")
    if p is None:
        return out
    for c in p:
        if c.tag == "Content":
            uri = c.find("uri")
            out[c.get("name")] = uri.text if uri is not None else None
        else:
            out[c.get("name")] = c.text
    return out


def _name(item):
    return (_props(item).get("Name") or "").strip()


def cmd_verify(path):
    root = ET.parse(path).getroot()

    def find(node, want):
        for c in _items(node):
            if _name(c) == want:
                return c
        return None

    ws = find(root, "Workspace")
    trees = find(ws, "Trees") if ws is not None else None
    assert trees is not None, "Workspace.Trees missing"
    models = _items(trees)
    classes, mesh_ids, tex_ids, sa_color, sa_alpha = Counter(), Counter(), Counter(), Counter(), Counter()
    ds = anchored = 0
    for m in models:
        for c in _items(m):
            classes[c.get("class")] += 1
            pr = _props(c)
            if pr.get("Anchored") == "true":
                anchored += 1
            if c.get("class") == "MeshPart":
                mesh_ids[pr.get("MeshContent")] += 1
                if pr.get("TextureContent"):
                    tex_ids[pr.get("TextureContent")] += 1
                if pr.get("DoubleSided") == "true":
                    ds += 1
                for sa in _items(c):
                    if sa.get("class") == "SurfaceAppearance":
                        sp = _props(sa)
                        sa_color[sp.get("ColorMapContent")] += 1
                        sa_alpha[sp.get("AlphaMode")] += 1
    print(f"models={len(models)} classes={dict(classes)} anchored={anchored}")
    print("MeshIds:", len(mesh_ids), dict(mesh_ids))
    print("Bark TextureIDs:", len(tex_ids), dict(tex_ids))
    print("Leaf ColorMaps:", len(sa_color), dict(sa_color))
    print("AlphaMode:", dict(sa_alpha), "DoubleSided:", ds)
    assert classes["MeshPart"] == 2 * len(models) and classes["Part"] == len(models)
    assert len(sa_color) == 4 and set(sa_alpha) == {"1"} and ds == len(models)
    print("OK")


def cmd_live(version):
    script = r'''
local out = { leafVariants = {}, barkVariants = {} }
local trees = workspace:FindFirstChild("Trees")
if not trees then return { out } end
out.modelCount = #trees:GetChildren()
local leafKey, barkKey, rows = {}, {}, {}
for _, model in ipairs(trees:GetChildren()) do
  for _, c in ipairs(model:GetChildren()) do
    if c:IsA("MeshPart") then
      out.meshParts = (out.meshParts or 0) + 1
      local sa = c:FindFirstChildOfClass("SurfaceAppearance")
      local key = tostring(c.MeshId)
      local bucket = sa and leafKey or barkKey
      if not bucket[key] then bucket[key] = { count = 0 } end
      bucket[key].count += 1
      bucket[key].sample = { doubleSided = c.DoubleSided, canCollide = c.CanCollide,
        anchored = c.Anchored, alphaMode = sa and tostring(sa.AlphaMode) or "-",
        texture = sa and "-" or tostring(c.TextureID), size = tostring(c.Size) }
      if sa then table.insert(rows, { c = c, model = model }) end
    elseif c:IsA("BasePart") then
      out.parts = (out.parts or 0) + 1
    end
  end
end
for k, v in pairs(leafKey) do table.insert(out.leafVariants, { key = k, count = v.count, info = v.sample }) end
for k, v in pairs(barkKey) do table.insert(out.barkVariants, { key = k, count = v.count, info = v.sample }) end
local okGen = pcall(function()
  require(game.ServerScriptService.Server.WorldGenerator).generate()
end)
out.generateOk = okGen
out.worldDescendants = (workspace:FindFirstChild("World") and #workspace.World:GetDescendants()) or -1
out.treesAfterGen = #trees:GetChildren()

-- canopy clearance: lowest leaf point above the terrain, and ground gap
out.clearance = {}
trees.Parent = nil
local gaps, cls = {}, {}
for _, r in ipairs(rows) do
  local col = r.model:FindFirstChild("TrunkCollider")
  if col then
    local base = col.Position.Y - col.Size.Y / 2
    local hit = workspace:Raycast(Vector3.new(col.Position.X, base + 80, col.Position.Z),
                                  Vector3.new(0, -260, 0))
    local ground = hit and hit.Position.Y or base
    table.insert(gaps, base - ground)
    table.insert(cls, (r.c.Position.Y - r.c.Size.Y / 2) - ground)
    out.width = math.max(out.width or 0, math.max(r.c.Size.X, r.c.Size.Z))
  end
end
trees.Parent = workspace
table.sort(gaps)
table.sort(cls)
local function q(t, f) return t[math.max(1, math.min(#t, math.floor(#t * f)))] end
out.gapMin, out.gapMax = gaps[1], gaps[#gaps]
out.canopyMin, out.canopyP10, out.canopyMedian = cls[1], q(cls, 0.1), q(cls, 0.5)
out.maxCrownWidth = out.width
return { out }
'''
    out = session(script, version)
    json.dump(out, open(os.path.join(REPO, "assets", f"tree_live_v{version}.json"), "w"), indent=1)
    o = out["results"][0][0]
    print(json.dumps(o, indent=1)[:4200])


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "upload":
        cmd_upload(sys.argv[2] if len(sys.argv) > 2 else "vC")
    elif cmd == "load":
        cmd_load(sys.argv[2] if len(sys.argv) > 2 else "74")
    elif cmd == "own":
        return cmd_own()
    elif cmd == "verify":
        cmd_verify(sys.argv[2])
    elif cmd == "live":
        cmd_live(sys.argv[2] if len(sys.argv) > 2 else "75")
    else:
        print(__doc__)
    return 0


if __name__ == "__main__":
    sys.exit(main())
