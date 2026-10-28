#!/usr/bin/env python3
"""AMEND-Q G1-AC39 on the 3D TOP-DOWN ORTHOGRAPHIC PROOF RENDER (same frames as AC38, written by --proof-topdown):
  c_tNNNN.png platform proof copy (unshaded, display values); s_tNNNN.png same camera + water/foam proof copy.
Checks (grey = PIL 'L', the 2D gray-shader weights):
  1 floor variation: mean grey per grass variant (world tile -> variant by the shader hash) within +-10% of base g0
  2 no ring lines/seams/holes: every platform pixel inward >= 9 WU is opaque AND equals a floor-sheet texel exactly
    (QA 0b18956: transparent pixels inside the radius are holes and count as failures)
  3 shoreline reads: rim (sand/earth, inward 1..7) and foam (0.5..2 WU outside) both differ from water
    (12..40 WU outside) by >= 40 grey levels
Usage: ac39_proof3d_log.py DIR TICK [R] [PNG_OUT_PREFIX]"""
import json, math, os, sys
from PIL import Image
d, tick = sys.argv[1], int(sys.argv[2]); R = float(sys.argv[3]) if len(sys.argv) > 3 else 288.0
pre = sys.argv[4] if len(sys.argv) > 4 else None
gr = json.load(open("data/game_rules.json")); spec = json.load(open("art/spec.json"))
cen = gr.get("arena", gr).get("center", [320, 180]) if isinstance(gr.get("arena", gr).get("center", None), list) else [320, 180]
c = Image.open(os.path.join(d, "c_t%04d.png" % tick)).convert("RGBA"); s = Image.open(os.path.join(d, "s_t%04d.png" % tick)).convert("RGB")
W, H = c.size; half = W / 2.0
ox, oy = math.floor(cen[0] - half), math.floor(cen[1] - half)
fl = Image.open("art/" + spec["floor"]["file"]).convert("RGB"); nv = len(spec["floor"]["cols_grass"])
texels = {fl.getpixel((x, y)) for x in range(fl.width) for y in range(16)}
def i32(v): v &= 0xFFFFFFFF; return v - (1 << 32) if v >= 1 << 31 else v
def variant(tx, ty):
    v = i32(i32(tx * 73856093) ^ i32(ty * 19349663)); k = int(math.fmod(v, nv)); return k + nv if k < 0 else k
g = c.convert("L"); sg = s.convert("L")
sums = [[0, 0] for _ in range(nv)]; seams = 0; inner = 0; holes = 0; rim = []; foam = []; water = []
for y in range(H):
    for x in range(W):
        wx, wy = ox + x + 0.5, oy + y + 0.5
        r = math.hypot(wx - cen[0], wy - cen[1])
        if r <= R - 9 and c.getpixel((x, y))[3] == 0:
            holes += 1; inner += 1
        elif r <= R - 9:
            k = variant(math.floor(wx / 16), math.floor(wy / 16)); sums[k][0] += g.getpixel((x, y)); sums[k][1] += 1
            inner += 1; seams += c.getpixel((x, y))[:3] not in texels
        elif R - 7 <= r <= R - 1: rim.append(sg.getpixel((x, y)))
        elif R + 0.5 <= r <= R + 2: foam.append(sg.getpixel((x, y)))
        elif R + 12 <= r <= R + 40: water.append(sg.getpixel((x, y)))
ok = True
base = sums[0][0] / sums[0][1]
print(f"[ac39-3d] render: top-down orthographic proof render tick {tick}, {W}x{H}, 1 WU = 1 px, unshaded, R={R}")
for k, (a, n) in enumerate(sums):
    m = a / n; dev = (m - base) / base * 100; good = abs(dev) <= 10.0; ok &= good
    print(f"[ac39-3d] variant={spec['floor']['cols_grass'][k]} pixels={n} mean_grey={m:.2f} base={base:.2f} dev={dev:+.2f}% {'PASS' if good else 'FAIL'}")
print(f"[ac39-3d] no ring lines/seams/holes: {seams} non-texel + {holes} transparent (hole) of {inner} interior platform pixels {'PASS' if seams == 0 and holes == 0 else 'FAIL'}"); ok &= seams == 0 and holes == 0
mr, mf, mw = (sum(v) / len(v) for v in (rim, foam, water))
sh = abs(mr - mw) >= 40 and abs(mf - mw) >= 40; ok &= sh
print(f"[ac39-3d] shoreline grey: rim={mr:.1f} (n={len(rim)}) foam={mf:.1f} (n={len(foam)}) water={mw:.1f} (n={len(water)}) |rim-water|={abs(mr-mw):.1f} |foam-water|={abs(mf-mw):.1f} (>= 40) {'PASS' if sh else 'FAIL'}")
if pre:
    s.save(pre + ".png"); sg.save(pre + "_gray.png")
print(f"[ac39-3d] RESULT {'PASS' if ok else 'FAIL'}"); sys.exit(0 if ok else 1)
