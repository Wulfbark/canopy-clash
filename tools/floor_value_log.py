#!/usr/bin/env python3
"""AMEND-N G1-AC39: mean luminance of every 16x16 grass floor variant tile vs the base tile (g0); pass = within +-10%."""
import json, sys
from PIL import Image
spec = json.load(open("art/spec.json"))["floor"]
im = Image.open("art/" + spec["file"]).convert("RGBA")
t = spec["tile"][0]
def lum(x0):
    px = [im.getpixel((x0 + x, y)) for y in range(t) for x in range(t)]
    return sum(0.2126 * r + 0.7152 * g + 0.0722 * b for r, g, b, a in px) / len(px)
base = lum(0)
ok = True
for i, name in enumerate(spec["cols_grass"]):
    v = lum(i * t); dev = (v - base) / base * 100
    ok &= abs(dev) <= 10.0
    print(f"[floor-value] tile={name} mean_luma={v:.2f} base={base:.2f} dev={dev:+.2f}% {'PASS' if abs(dev) <= 10 else 'FAIL'}")
print(f"[floor-value] all variants within +-10% of base: {'PASS' if ok else 'FAIL'}")
sys.exit(0 if ok else 1)
