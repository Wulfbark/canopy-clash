#!/usr/bin/env python3
"""AMEND-Q G1-AC38 (N-QC1 numbers, N-QC2 display grey) on the 3D TOP-DOWN ORTHOGRAPHIC PROOF RENDER.
Input dir from:  godot -- --fixture-picks=patch,cinder --pick-tick=2 --fixture-layout --no-dummy
                  --proof-topdown=DIR --proof-from=130 --proof-to=200 --quit-after-ticks=201
  c_tNNNN.png  = unshaded platform proof copy (no shadows, fixed lighting baked into material = display values)
  id_tNNNN.png = render-layer ID pass of the same mesh: R = crack texel, G = doomed band, B = platform.
Monkeys and objects are on other render layers, so they are absent from both images (masked by layer, not colour).
Sample: the same pixels every frame = doomed-band grass inward 8..12 WU (outside the 8 px rim), not crack in that
frame's ID pass. Display grey = PIL 'L' of the sRGB PNG (0.299/0.587/0.114, same weights as the 2D gray shader).
Telegraph tick k = round tick - 137 (1..60); base = round tick 137."""
import sys, os, math
from PIL import Image
d = sys.argv[1]; start = 138
R = 288.0
img0 = Image.open(os.path.join(d, "c_t%04d.png" % (start - 1)))
W, H = img0.size
half = W / 2.0                       # viewport is 2*(R+8) wide, centred on the arena centre (pixel centres at +0.5)
def L(t): return Image.open(os.path.join(d, "c_t%04d.png" % t)).convert("L")
def ID(t): return Image.open(os.path.join(d, "id_t%04d.png" % t)).convert("RGB")
base = L(start - 1)
pix = []
for y in range(H):
    for x in range(W):
        r = math.hypot(x + 0.5 - half, y + 0.5 - half)
        if 276.5 <= r <= 279.5 and base.getpixel((x, y)) > 0: pix.append((x, y))
print("[n-qc1-3d] render: top-down orthographic proof render, 1 WU = 1 px, %dx%d, unshaded, shadows off, fixed sun irrelevant (lighting baked)" % (W, H))
print(f"[n-qc1-3d] sample pixels={len(pix)} (fixed set) base_mean_grey={sum(base.getpixel(p) for p in pix)/len(pix):.3f}; crack texels masked per frame by the ID pass (R channel)")
import json
spec = json.load(open("art/spec.json")); fl = Image.open("art/" + spec["floor"]["file"]).convert("RGB")
texels = {fl.getpixel((x, y)) for x in range(fl.width) for y in range(16)}
rgb0 = img0.convert("RGB"); exact = sum(rgb0.getpixel(p) in texels for p in pix)
print(f"[n-qc1-3d] base frame texel check: {exact}/{len(pix)} sample pixels equal a floor-sheet grass texel exactly (display values, no lighting)")
vals = [1.0]
for t in range(start, start + 60):
    f = L(t); idp = ID(t)
    good = [f.getpixel(p) / base.getpixel(p) for p in pix if idp.getpixel(p)[0] < 128 and idp.getpixel(p)[1] > 127]
    v = sum(good) / len(good); vals.append(v)
    print(f"[n-qc1-3d] telegraph_tick={t-start+1:2d} round_tick={t} lum_frac={v:.4f} pixels_used={len(good)} crack_masked={len(pix)-len(good)}")
end_ok = abs(vals[60] - 0.55) <= 0.03
mono_ok = all(vals[i + 1] <= vals[i] + 0.005 for i in range(60))
win = max(abs(vals[i + 10] - vals[i]) for i in range(51))
print(f"[n-qc1-3d] end tick60={vals[60]:.4f} target 0.55+-0.03 {'PASS' if end_ok else 'FAIL'}")
print(f"[n-qc1-3d] never brighter (tol 0.005) {'PASS' if mono_ok else 'FAIL'}")
print(f"[n-qc1-3d] max 10-tick change={win:.4f} limit 0.12 {'PASS' if win <= 0.12 else 'FAIL'}")
ok = end_ok and mono_ok and win <= 0.12 and exact == len(pix)
print(f"[n-qc1-3d] RESULT {'PASS' if ok else 'FAIL'}")
sys.exit(0 if ok else 1)
