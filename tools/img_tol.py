#!/usr/bin/env python3
"""AMEND-Q golden/consecutive capture comparison. Tolerance [GUESS, owner OK pending]: at least 99.5% of pixels
within 8/255 on every channel, and no pixel off by more than 64. Usage: img_tol.py A.png B.png [label]"""
import sys
from PIL import Image, ImageChops
a = Image.open(sys.argv[1]).convert("RGB"); b = Image.open(sys.argv[2]).convert("RGB")
lab = sys.argv[3] if len(sys.argv) > 3 else "cmp"
if a.size != b.size: print(f"[img-tol] {lab} size mismatch {a.size} vs {b.size} FAIL"); sys.exit(1)
d = ImageChops.difference(a, b)
px = list(d.getdata()); n = len(px)
over = sum(1 for p in px if max(p) > 8); mx = max(max(p) for p in px)
ok = over <= n * 0.005 and mx <= 64
print(f"[img-tol] {lab} pixels={n} over8={over} ({100.0*over/n:.3f}%) max_diff={mx} tol=99.5%@8,max64 {'PASS' if ok else 'FAIL'}")
sys.exit(0 if ok else 1)
