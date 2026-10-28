#!/usr/bin/env python3
"""AMEND-Q G1-AC54: every art/src3d/**/*.glb: committed .blend beside it, tri budget (monkey <= 1500,
palm <= 1200, other obstacle <= 800; counted from the glTF accessors), every material colour in the locked
palette (material name = palette id, baseColorFactor -> sRGB hex must match), an ASSET_REGISTER row with the
same sha256 (12) and tris, and (with --rerun) byte-identical .glb after re-running the generator(s).
Usage: tools/ac54_check.py [--rerun]  -> logs/q3d_ac54_assets.log"""
import glob, hashlib, json, os, struct, subprocess, sys
os.chdir(os.path.join(os.path.dirname(__file__), ".."))
PAL = {c["id"]: c["hex"].lower()[:7] for c in json.load(open("art/palette.json"))["colors"]}
GENS = [g for g in ["art/tools/gen3d.py", "art/tools/gen3d_ph.py"] if os.path.exists(g)]
def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()
def budget(aid):
    if aid.startswith("mon_"): return 1500
    if aid.startswith("obs_palm"): return 1200
    if aid.startswith("obs_"): return 800
    return None
def gltf(p):
    b = open(p, "rb").read(); n = struct.unpack_from("<I", b, 12)[0]
    return json.loads(b[20:20 + n])
def tris(g):
    t = 0
    for m in g.get("meshes", []):
        for pr in m["primitives"]:
            if pr.get("mode", 4) != 4: continue
            acc = g["accessors"][pr["indices"]] if "indices" in pr else g["accessors"][pr["attributes"]["POSITION"]]
            t += acc["count"] // 3
    return t
def srgb(l): return round(255 * (12.92 * l if l <= 0.0031308 else 1.055 * l ** (1 / 2.4) - 0.055))
reg = {}
hdr = None
for line in open("ASSET_REGISTER.md"):
    if not line.startswith("|"): continue
    cells = [c.strip() for c in line.strip().strip("|").split("|")]
    if cells[0] == "asset id": hdr = cells; continue
    if hdr and len(cells) == len(hdr): reg[cells[hdr.index("path")].strip("`")] = dict(zip(hdr, cells))
out = []; ok = True
files = sorted(glob.glob("art/src3d/**/*.glb", recursive=True))
before = {f: sha(f) for f in files}
for f in files:
    aid = os.path.basename(f)[:-4]; g = gltf(f); t = tris(g); bud = budget(aid)
    blend = f[:-4] + ".blend"
    mats = []
    for m in g.get("materials", []):
        c = m.get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1, 1])
        hx = "#%02x%02x%02x" % tuple(srgb(x) for x in c[:3])
        mats.append((m["name"], hx, PAL.get(m["name"]) == hx))
    r = reg.get(f, {}); rb = reg.get(blend, {})
    checks = {"blend": os.path.exists(blend), "budget": bud is None or t <= bud, "palette": all(x[2] for x in mats) and bool(mats),
              "register": r.get("sha256 (12)", "") == before[f][:12] and r.get("tris", "") == str(t),
              "register_blend": rb.get("sha256 (12)", "") == (sha(blend)[:12] if os.path.exists(blend) else "x")}
    good = all(checks.values()); ok &= good
    out.append(f"[ac54] {f} tris={t} budget={bud} mats={[(a, b) for a, b, _ in mats]} sha={before[f][:12]} " + " ".join(f"{k}={'ok' if v else 'FAIL'}" for k, v in checks.items()) + (" PASS" if good else " FAIL"))
if "--rerun" in sys.argv:
    import tempfile
    tmp = tempfile.mkdtemp()
    for gen in GENS:
        subprocess.run(["blender", "-b", "--factory-startup", "--python", gen], env={**os.environ, "GEN3D_OUT": tmp}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    for f in files:
        t2 = os.path.join(tmp, os.path.basename(f))
        same = os.path.exists(t2) and sha(t2) == before[f]; ok &= same
        out.append(f"[ac54] rerun {' + '.join(GENS)}: {f} {'identical PASS' if same else 'CHANGED FAIL'}")
real = [f for f in files if not f.endswith("_ph.glb")]
out.append(f"[ac54] files={len(files)} art_assets={len(real)} placeholders={len(files) - len(real)} generators={GENS} {'PASS' if ok and files else 'FAIL'}")
if not real: out.append("[ac54] NOTE: no Art .glb committed yet (art/tools/gen3d.py absent); these are builder placeholders (_ph); the AC54 sign-off needs Art's assets")
open("logs/q3d_ac54_assets.log", "w").write("\n".join(out) + "\n"); print("\n".join(out))
sys.exit(0 if ok and files else 1)
