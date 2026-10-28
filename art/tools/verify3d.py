"""Checks for AMEND-Q 3D assets (art/ART_PLAN_Q_3D.md section 7). Run with system python3 (+Pillow, numpy) and node.
  python3 art/tools/verify3d.py [--validator /path/to/node_modules/gltf-validator]
Checks: tri counts from the glTF data vs the Blender manifest vs budget; Khronos glTF validator (0 errors);
palette lock (atlas texels == palette.json, every UV on a texel centre, factor 1, nearest sampler); footprint vs
collision radius; monkey rig (26 deform + root + 2 sockets) and clips; silhouette IoU from the gameplay camera (<= 0.75).
Writes art/preview3d/verify3d_report.json and prints PASS/FAIL lines."""
import json, os, struct, sys, glob, subprocess, io, itertools, math
import numpy as np
from PIL import Image, ImageDraw
ART = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); REPO = os.path.dirname(ART); SRC = os.path.join(ART, "src3d")
PAL = json.load(open(os.path.join(ART, "palette.json")))
HEX = {c["hex"][1:7].lower() for c in PAL["colors"] if c["id"] != "transparent"}
NPAL = len(HEX)
CT = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
fails = []; rep = {}

def load_glb(p):
    b = open(p, "rb").read(); jl = struct.unpack_from("<I", b, 12)[0]
    js = json.loads(b[20:20 + jl]); bin_ = b[20 + jl + 8:]
    def acc(i):
        a = js["accessors"][i]; bv = js["bufferViews"][a["bufferView"]]; n = NC[a["type"]]; f = CT[a["componentType"]]
        sz = struct.calcsize(f); st = bv.get("byteStride", sz * n); o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        return [struct.unpack_from("<" + f * n, bin_, o + k * st) for k in range(a["count"])]
    def img(i):
        bv = js["bufferViews"][js["images"][i]["bufferView"]]; o = bv.get("byteOffset", 0)
        return Image.open(io.BytesIO(bin_[o:o + bv["byteLength"]])).convert("RGB")
    return js, acc, img

def check(cond, msg):
    print(("PASS " if cond else "FAIL ") + msg)
    if not cond: fails.append(msg)

def run_validator(paths, vdir):
    js = "const v=require(process.argv[1]);const fs=require('fs');(async()=>{for(const p of process.argv.slice(2)){const r=await v.validateBytes(new Uint8Array(fs.readFileSync(p)));console.log(JSON.stringify([p,r.issues.numErrors,r.issues.numWarnings,r.validatorVersion]))}})()"
    out = subprocess.run(["node", "-e", js, vdir] + paths, capture_output=True, text=True, check=True).stdout
    return {os.path.relpath(p, REPO): (e, w, ver) for p, e, w, ver in (json.loads(l) for l in out.splitlines())}

def main():
    vdir = sys.argv[sys.argv.index("--validator") + 1] if "--validator" in sys.argv else "/tmp/gv/node_modules/gltf-validator"
    man = {}
    for mf in sorted(glob.glob(os.path.join(SRC, "manifest_*.json"))):
        for a in json.load(open(mf))["assets"]: man[a["id"]] = a
    glbs = sorted(g for kind in ("monkey", "obstacle", "terrain") for g in glob.glob(os.path.join(SRC, kind, "*.glb")))   # art/src3d/ph/ is the builder's
    val = run_validator(glbs, vdir)
    for p in glbs:
        rel = os.path.relpath(p, REPO); aid = os.path.basename(p)[:-4]; js, acc, img = load_glb(p); m = man.get(aid, {})
        tris = 0; uvs = []; pos = []
        for mesh in js["meshes"]:
            for pr in mesh["primitives"]:
                if pr.get("mode", 4) != 4: check(False, f"{aid} non-triangle primitive")
                tris += (len(acc(pr["indices"])) if "indices" in pr else len(acc(pr["attributes"]["POSITION"]))) // 3
                uvs += acc(pr["attributes"]["TEXCOORD_0"]); pos += acc(pr["attributes"]["POSITION"])
        r = {"tris_gltf": tris, "tris_blender": m.get("tris_blender"), "budget": m.get("budget")}
        check(tris == m.get("tris_blender"), f"{aid} tris glTF {tris} == Blender {m.get('tris_blender')}")
        check(tris <= m.get("budget", 0), f"{aid} tris {tris} <= budget {m.get('budget')}")
        e, w, ver = val[rel]; r["validator"] = {"errors": e, "warnings": w, "version": ver}
        check(e == 0, f"{aid} gltf-validator {ver}: {e} errors, {w} warnings")
        im = img(0); W, H = im.size; px = im.load()
        atlas_ok = all("%02x%02x%02x" % px[x, y] in HEX for x in range(W) for y in range(H) if (y * W + x) < NPAL)
        uv_ok = all(abs(u * W - math.floor(u * W) - 0.5) < 1e-3 and abs(v * H - math.floor(v * H) - 0.5) < 1e-3 for u, v in uvs)
        used = {"%02x%02x%02x" % px[min(W - 1, int(u * W)), min(H - 1, int(v * H))] for u, v in uvs}
        fac_ok = all(mt.get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1, 1]) == [1, 1, 1, 1] and "baseColorTexture" in mt.get("pbrMetallicRoughness", {}) for mt in js["materials"])
        samp_ok = all(s.get("magFilter") == 9728 for s in js.get("samplers", [{}]))
        check(atlas_ok and uv_ok and used <= HEX and fac_ok and samp_ok, f"{aid} palette lock ({len(used)} colours; atlas {atlas_ok}, uv {uv_ok}, factor {fac_ok}, nearest {samp_ok})")
        r["colours_used"] = len(used)
        rad = m.get("collision_radius_wu")
        if rad is not None:
            ground = [math.hypot(x, z) for x, y, z in pos if y < 1.5]
            allr = max(math.hypot(x, z) for x, y, z in pos); g = max(ground) if ground else 0.0
            if m.get("kind") == "monkey": ok = g <= rad; rule = "ground contact (y<1.5) <= r (arms/tail extent reported, not gated)"
            else: ok = 0.9 * rad <= g <= 1.1 * rad; rule = "ground ring (y<1.5) within r +/-10%"
            r["footprint"] = {"r": rad, "ground_max": round(g, 2), "extent_max": round(allr, 2), "rule": rule}
            check(ok, f"{aid} footprint r={rad}: ground {g:.2f}, extent {allr:.2f} ({rule})")
        hull, body = [], []
        for mesh in js["meshes"]:
            for pr in mesh["primitives"]:
                P = np.array(acc(pr["attributes"]["POSITION"])); I = np.array(acc(pr["indices"])).reshape(-1, 3)
                (hull if js["materials"][pr["material"]]["name"] == "outline" else body).append(P[I])
        if hull:   # inverted hull: every closed outline shell (faces joined by shared positions) must enclose negative volume
            T = np.concatenate(hull); key = {}; par = list(range(len(T)))
            def f(x):
                while par[x] != x: par[x] = par[par[x]]; x = par[x]
                return x
            for ti, t in enumerate(T):
                for v in map(tuple, np.round(t, 4)):
                    if v in key: par[f(ti)] = f(key[v])
                    else: key[v] = ti
            vol = {}
            for ti, t in enumerate(T): k = f(ti); vol[k] = vol.get(k, 0.0) + float(np.dot(t[0], np.cross(t[1], t[2]))) / 6
            neg = sum(1 for v in vol.values() if v < 0)
            r["hull_faces"] = len(T); r["hull_shells"] = len(vol); r["hull_shells_inward"] = neg; r["hull_faces_inward_gen3d"] = m.get("hull_faces_inward")
            check(neg == len(vol) and m.get("hull_faces_inward") == len(T) == m.get("outline_tris"),
                  f"{aid} outline hull winding: {neg}/{len(vol)} shells inward (glTF signed volume), {m.get('hull_faces_inward')}/{len(T)} faces opposite their body face (gen3d)")
        if m.get("kind") == "monkey":
            names = [js["nodes"][j]["name"] for j in js["skins"][0]["joints"]]
            clips = sorted(a["name"] for a in js.get("animations", []))
            r["joints"] = len(names); r["clips"] = clips
            check(len(names) == 29 and "socket_marker" in names and "socket_hand.R" in names, f"{aid} rig {len(names)} joints (26 deform + root + 2 sockets)")
            check(clips == sorted(["idle", "run", "splash", "crouch", "eliminate"]), f"{aid} clips {clips}")
        rep[aid] = r
    import tempfile; sp = os.path.join(tempfile.gettempdir(), "canopy3d_silhouettes_monkeys.json")   # written by gen3d.py --batch monkeys
    if os.path.exists(sp):
        sil = json.load(open(sp)); names = sorted(sil); keys = sorted(next(iter(sil.values())))
        arr = {}
        for n in names:
            for k in keys:
                im = Image.new("1", (1920, 1080), 0); d = ImageDraw.Draw(im); t = sil[n][k]
                for i in range(0, len(t), 3): d.polygon([tuple(t[i]), tuple(t[i + 1]), tuple(t[i + 2])], fill=1)
                arr[(n, k)] = np.array(im, dtype=bool)
        worst = {}; byview = {}
        for k in keys:
            for a, b in itertools.combinations(names, 2):
                A, B = arr[(a, k)], arr[(b, k)]; iou = float((A & B).sum() / max((A | B).sum(), 1)); pair = f"{a}-{b}"
                if iou > worst.get(pair, (0, ""))[0]: worst[pair] = (round(iou, 3), k)
                v = k.split("|")[2]; byview[v] = max(byview.get(v, 0), round(iou, 3))
        wl = sorted(worst.items(), key=lambda x: -x[1][0])
        rep["_silhouette_iou"] = {"camera": "perspective, 70 deg horizontal FOV, 56 deg pitch, yaw 0, 1920x1080 (logical 640x360 x3)",
                                  "views": len(keys), "pairs": len(worst), "worst_by_screen_position": byview,
                                  "worst_pairs": [[p, v, k] for p, (v, k) in wl[:10]], "max": wl[0][1][0],
                                  "mean_of_pair_worst": round(sum(v for _, (v, _k) in wl) / len(wl), 3)}
        check(wl[0][1][0] <= 0.75, f"silhouette IoU worst {wl[0][0]} {wl[0][1][0]} at {wl[0][1][1]} (<= 0.75; {len(keys)} views x {len(worst)} pairs)")
    os.makedirs(os.path.join(ART, "preview3d"), exist_ok=True)
    json.dump({"fails": fails, "assets": rep}, open(os.path.join(ART, "preview3d", "verify3d_report.json"), "w"), indent=1, sort_keys=True)
    print("VERIFY3D:", "OK" if not fails else f"{len(fails)} FAIL")
    sys.exit(1 if fails else 0)
main()
