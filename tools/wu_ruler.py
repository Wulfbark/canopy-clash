#!/usr/bin/env python3
"""Lightning K proof: draw the real-camera 1 WU ground grid (from the [wu-ruler] log lines of the
lightning_ground run) over the shots and measure crater / blue-white glow / smoke in WU from the PNG pixels.
Usage (repo root): python3 tools/wu_ruler.py   -> qa/vfx-shots/lightning_ground_<state>_wu.png + measurements."""
import re, numpy as np
from PIL import Image, ImageDraw
D = "qa/vfx-shots"
G = {}
imp = dirv = None
for l in open(f"{D}/lightning_ground.log"):
    m = re.match(r"\[wu-ruler\] (-?\d+) (-?\d+) ([\d.-]+) ([\d.-]+)", l)
    if m: G[(int(m[1]), int(m[2]))] = (float(m[3]), float(m[4])); continue
    m = re.match(r"\[wu-ruler\] tick=\d+ impact=([\d.-]+),([\d.-]+) dir=([\d.-]+),([\d.-]+) vp=(\d+)", l)
    if m: imp = (float(m[1]), float(m[2])); dirv = np.array([float(m[3]), float(m[4])]); VP = int(m[5])
assert G, "no [wu-ruler] lines (run tools/vfx_shots.sh)"
IW = Image.open(f"{D}/lightning_ground_impact.png").size[0]; K = IW / VP   # viewport px -> PNG px
G = {k: (v[0] * K, v[1] * K) for k, v in G.items()}
# affine ground->screen fit (top-down-ish camera, exact enough over +-12 WU); inverse maps px -> WU offsets
W = np.array([[k[0], k[1], 1.0] for k in G]); P = np.array(list(G.values()))
A, *_ = np.linalg.lstsq(W, P, rcond=None)
res = np.abs(W @ A - P).max()
Ainv = np.linalg.inv(np.vstack([A.T, [0, 0, 1]]))
c0 = A[2]
def to_wu(xs, ys):
    q = Ainv @ np.vstack([xs, ys, np.ones_like(xs)]); return q[0], q[1]
nrm = np.array([-dirv[1], dirv[0]])
print(f"[wu-ruler] impact WU {imp} dir {dirv.round(3)} centre px {c0.round(1)} px/WU x {np.linalg.norm(A[0]):.2f} y {np.linalg.norm(A[1]):.2f} fit max err {res:.2f}px")
def grid(src, dst, half=20, Z=4):
    """4x zoom of a 2*half WU window round the impact, 1 WU grid lines (faint) and 5 WU lines (magenta), real projection."""
    im = Image.open(src).convert("RGB")
    P = lambda u, v: tuple((A.T @ np.array([u, v, 1.0])))
    cs = [P(u, v) for u in (-half, half) for v in (-half, half)]
    x0, y0 = int(min(c[0] for c in cs)), int(min(c[1] for c in cs)); x1, y1 = int(max(c[0] for c in cs)) + 1, int(max(c[1] for c in cs)) + 1
    z = im.crop((x0, y0, x1, y1)).resize(((x1 - x0) * Z, (y1 - y0) * Z), Image.NEAREST)
    ov = Image.new("RGBA", z.size, (0, 0, 0, 0)); dr = ImageDraw.Draw(ov)
    S = lambda p: ((p[0] - x0) * Z, (p[1] - y0) * Z)
    for i in range(-half, half + 1):
        c = (255, 0, 255, 200) if i % 5 == 0 else (255, 255, 255, 60)
        dr.line([S(P(i, -half)), S(P(i, half))], fill=c, width=1); dr.line([S(P(-half, i)), S(P(half, i))], fill=c, width=1)
    cx, cy = S(P(0, 0)); dr.line([(cx - 6, cy), (cx + 6, cy)], fill=(255, 0, 0, 255)); dr.line([(cx, cy - 6), (cx, cy + 6)], fill=(255, 0, 0, 255))
    dr.text((4, 4), "1 WU grid (white), 5 WU (magenta), + = strike point, 4x zoom", fill=(255, 255, 255, 255))
    Image.alpha_composite(z.convert("RGBA"), ov).convert("RGB").save(dst)
def win(g, rwu=12):
    H, Wd = g.shape[:2]; ys, xs = np.mgrid[0:H, 0:Wd]
    u, v = to_wu(xs.ravel().astype(float), ys.ravel().astype(float))
    return u.reshape(H, Wd), v.reshape(H, Wd)
out = {}
for st in ["impact", "brighten", "crater", "smoke", "smoke_t50", "smoke_t60"]:
    src = f"{D}/lightning_ground_{st}.png"; print(f"[wu-ruler] overlay {D}/lightning_ground_{st}_wu.png")
    g = np.asarray(Image.open(src).convert("RGB")).astype(int)
    u, v = win(g)
    al = u * dirv[0] + v * dirv[1]; ac = u * nrm[0] + v * nrm[1]; rr = np.hypot(u, v)
    near = rr < 12
    dark = near & (g[..., 1] < 118) & (g[..., 0] < 115) & (rr < 4)        # earth-dark crater (grass is G>140)
    bw = near & (g[..., 2] > 200) & (g[..., 0] > 150)                     # blue-white glow / bolt
    grey = near & (abs(g[..., 0] - g[..., 1]) < 18) & (abs(g[..., 1] - g[..., 2]) < 18) & (g[..., 0] > 90) & (g[..., 0] < 225)
    r = {}
    if dark.sum() > 20:
        r["crater_along_wu"] = round(float(np.percentile(al[dark], 98) - np.percentile(al[dark], 2)), 2)
        r["crater_across_wu"] = round(float(np.percentile(ac[dark], 98) - np.percentile(ac[dark], 2)), 2)
        rim = 0.5 * (r["crater_along_wu"] + r["crater_across_wu"]) / 2
    else: rim = None
    # blue-white outer radius: per 10-degree sector, furthest bw pixel (ground side, excluding the bolt sector behind the impact)
    ang = np.degrees(np.arctan2(ac, al)); radii = []
    for s0 in range(-180, 180, 10):
        if 140 <= abs(s0 + 5): continue   # back-sector along the bolt (towards the caster) is the bolt itself
        m = bw & (ang >= s0) & (ang < s0 + 10)
        radii.append(float(rr[m].max()) if m.any() else 0.0)
    r["bw_outer_wu_median"] = round(float(np.median(radii)), 2); r["bw_outer_wu_min"] = round(float(min(radii)), 2)
    if rim is not None: r["glow_past_rim_wu_median"] = round(r["bw_outer_wu_median"] - rim, 2)
    fr = bw & (abs(ang) < 140)
    if fr.any():
        r["bw_along_fwd_wu"] = round(float(al[fr].max()), 2); r["bw_across_halfwidth_wu"] = round(float(np.percentile(abs(ac[fr]), 99)), 2)
    r["smoke_grey_px"] = int(grey.sum()); r["smoke_grey_area_wu2"] = round(float(grey.sum()) / (np.linalg.norm(A[0]) * np.linalg.norm(A[1])), 1)
    out[st] = r
    grid(src, f"{D}/lightning_ground_{st}_wu.png")
    print(f"[wu-ruler] {st}: {r}")
