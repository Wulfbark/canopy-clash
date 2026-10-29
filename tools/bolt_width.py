#!/usr/bin/env python3
"""Bolt thickness from the actual PNG: sample bright blue-white run lengths across the bolt around its midpoint
(screen direction + px/WU at bolt height from the [wu-ruler-h] line of the lightning run)."""
import re, sys, numpy as np
from PIL import Image
D = "qa/vfx-shots"; st = sys.argv[1] if len(sys.argv) > 1 else "flight"
L = [l for l in open(f"{D}/lightning.log") if l.startswith("[wu-ruler-h]")][0]
m = re.search(r"vp=(\d+) mid_px=([\d.-]+),([\d.-]+) across_px_per_wu=([\d.]+) dir_px=([\d.-]+),([\d.-]+)", L)
vp, mx, my, ppw, nx, ny = map(float, m.groups())
g = np.asarray(Image.open(f"{sys.argv[2] if len(sys.argv) > 2 else D + '/lightning_' + st + '.png'}").convert("RGB")).astype(int)
k = g.shape[1] / vp; mx, my, ppw = mx * k, my * k, ppw * k
bw = (g[..., 2] > 200) & (g[..., 0] > 140)
tx, ty = ny, -nx   # along-bolt screen direction
ws = []
for s in np.arange(-60, 61, 4):
    cx, cy = mx + tx * s, my + ty * s; run = []
    for k in np.arange(-30, 30.5, 0.5):
        x, y = int(round(cx + nx * k)), int(round(cy + ny * k))
        if 0 <= y < g.shape[0] and 0 <= x < g.shape[1] and bw[y, x]: run.append(k)
    if run: ws.append(max(run) - min(run) + 0.5)
ws = np.array(ws)
print(f"[bolt-width] {st}: samples {len(ws)} median {np.median(ws):.1f}px = {np.median(ws)/ppw:.2f} WU (p90 {np.percentile(ws,90)/ppw:.2f} WU) px/WU@bolt {ppw:.2f}")
