#!/usr/bin/env python3
"""G1-AC22 (QA 0b18956): the canopy fade must show in pixels, not only in the log flag. Compares the canopy disc
(centre/radius from the [canopy] screen_px log, logical px x scale) between an UNFADED capture and FADED captures
with the same fixed camera. PASS when >= MIN_FRAC of disc pixels differ by > 8 in any channel for every faded shot.
Usage: ac22_fade_pixel_check.py UNFADED.png CX CY R FADED.png [FADED.png ...]"""
import sys
from PIL import Image
MIN_FRAC = 0.5
u = Image.open(sys.argv[1]).convert("RGB"); cx, cy, r = map(float, sys.argv[2:5]); sc = u.width / 640.0
ok = True
for f in sys.argv[5:]:
    a = Image.open(f).convert("RGB"); n = d = 0
    R = r * sc; X = cx * sc; Y = cy * sc
    for y in range(int(Y - R), int(Y + R) + 1):
        for x in range(int(X - R), int(X + R) + 1):
            if (x - X) ** 2 + (y - Y) ** 2 > R * R or not (0 <= x < u.width and 0 <= y < u.height): continue
            n += 1
            p, q = u.getpixel((x, y)), a.getpixel((x, y))
            if max(abs(p[i] - q[i]) for i in range(3)) > 8: d += 1
    frac = d / max(n, 1); good = n > 0 and frac >= MIN_FRAC; ok &= good
    print(f"[ac22-fade] {f.split('/')[-1]} disc_px={n} differ={d} ({frac:.1%}) min {MIN_FRAC:.0%} {'PASS' if good else 'FAIL'}")
print(f"[ac22-fade] RESULT {'PASS' if ok else 'FAIL'}"); sys.exit(0 if ok else 1)
