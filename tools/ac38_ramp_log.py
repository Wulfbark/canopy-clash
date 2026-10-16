#!/usr/bin/env python3
"""AMEND-N N-QC1 + N-QC2 (G1-AC38): measured in DISPLAY GREY (sRGB-encoded 8-bit grey of the grayscale capture, N-QC2); per-frame grayscale luminance of the doomed-ring grass across the 60 telegraph ticks.
Input: frames from  godot -- --fixture-picks=patch,cinder --pick-tick=2 --fixture-layout --no-dummy --grayscale
       --shot-range=130:200:DIR --quit-after-ticks=201   (2p, R 288, telegraph ticks 138..197, step 198).
Sample: the same pixels every frame = grass part of the doomed ring (r 276.5..279.5 from the arena centre at screen
(464,180), x<300, i.e. inward 8..12 WU, outside the 8 px shoreline rim). Masked: pixels that change between the two
pre-telegraph frames (monkeys/objects/animation), and crack-overlay pixels (exact ring_fx alpha at the shader's U/V for
that frame's crack row). Telegraph tick k = round tick - 137 (1..60); k=0 = tick 137 (base)."""
import sys, os, math, statistics as st
from PIL import Image
d = sys.argv[1]; start = 138
C = (464, 180)
def L(t): return Image.open(os.path.join(d, "t%04d.png" % t)).convert("L")
base = L(start - 1); pre = L(start - 8)
pix = []
for y in range(360):
    for x in range(300):
        r = math.hypot(x + 0.5 - C[0], y + 0.5 - C[1])
        if 276.5 <= r <= 279.5 and abs(base.getpixel((x, y)) - pre.getpixel((x, y))) <= 1 and base.getpixel((x, y)) > 0:
            pix.append((x, y))
frames = {t: L(t) for t in range(start, start + 60)}
# crack-overlay mask computed exactly like platform.gdshader: U = arc length mod 64, V = floor(inward),
# row = (telegraph_t / flash_half_period) % 2 of art ring_fx (opaque texel = crack)
import json
spec = json.load(open("art/spec.json")); fx = Image.open("art/" + spec["arena"]["ring_fx"]["file"]).convert("RGBA")
R = 288.0; HALF = 10
def is_crack(p, tt):
    rx, ry = p[0] + 0.5 - C[0], p[1] + 0.5 - C[1]; dd = math.hypot(rx, ry)
    u = int(math.floor((math.atan2(ry, rx) + math.pi) * dd)) % 64; v = int(math.floor(R - dd))
    row = (tt // HALF) % 2
    return fx.getpixel((u, row * 12 + v))[3] > 127
ratios = {t: [frames[t].getpixel(p) / base.getpixel(p) for p in pix] for t in frames}
b = sum(base.getpixel(p) for p in pix) / len(pix)
print("[n-qc1] measure: display grey = sRGB-encoded value (N-QC2), PNG L channel of the --grayscale frames")
print(f"[n-qc1] sample pixels={len(pix)} (fixed set; monkeys/objects masked) base_mean_grey={b:.3f}; per frame, crack-overlay texels are masked from the ring_fx alpha with the shader's own U/V/row mapping; lum_frac = mean per-pixel ratio to base")
vals = [1.0]
for t in range(start, start + 60):
    good = [ratios[t][i] for i, p in enumerate(pix) if not is_crack(p, t - start)]
    v = sum(good) / len(good)
    vals.append(v)
    print(f"[n-qc1] telegraph_tick={t - start + 1:2d} round_tick={t} lum_frac={v:.4f} pixels_used={len(good)} crack_masked={len(pix) - len(good)}")
end_ok = abs(vals[60] - 0.55) <= 0.03
mono_ok = all(vals[i + 1] <= vals[i] + 0.005 for i in range(60))
win = max(abs(vals[i + 10] - vals[i]) for i in range(51))
print(f"[n-qc1] end tick60={vals[60]:.4f} target 0.55+-0.03 {'PASS' if end_ok else 'FAIL'}")
print(f"[n-qc1] never brighter (tol 0.005) {'PASS' if mono_ok else 'FAIL'}")
print(f"[n-qc1] max 10-tick change={win:.4f} limit 0.12 {'PASS' if win <= 0.12 else 'FAIL'}")
print(f"[n-qc1] RESULT {'PASS' if end_ok and mono_ok and win <= 0.12 else 'FAIL'}")
