"""Amendments K/L art: character-select cards (G1-AC30/31), move-order marker + edge arrows (G1-AC36/37), targeting reticle (G2-AC49)."""
import os
from PIL import Image
from common import Grid, sheet, SPEC, ART, COL
from roster import anim_frame

import math
NDIR = 32   # pre-rasterised directions, col k points at k*360/32 deg (0 = +x, y down); pivot (6,6)
def arrow_shape(k=0):
    """13x13 arrow rasterised analytically at angle k*11.25 deg (no runtime rotation needed)."""
    a = -2 * math.pi * k / NDIR; ca, sa = math.cos(a), math.sin(a); m = set()
    for y in range(13):
        for x in range(13):
            px, py = x - 6, y - 6
            u, v = px * ca - py * sa, px * sa + py * ca      # rotate into arrow space
            if (-1 <= u <= 6 and abs(v) <= (6 - u) * 5.5 / 7 + 0.3) or (-6 <= u <= -1 and abs(v) <= 1.6): m.add((x, y))
    return m

def _edge(m, x, y): return any((x + dx, y + dy) not in m for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)))

def edge_arrow(fill, core, rim="foam", k=0):
    g = Grid(13, 13); m = arrow_shape(k)
    for (x, y) in m:
        g.p[y][x] = rim if _edge(m, x, y) else fill
    for (x, y) in m:
        if not _edge(m, x, y) and math.hypot(x - 6 - 1.2 * math.cos(2 * math.pi * k / NDIR), y - 6 - 1.2 * math.sin(2 * math.pi * k / NDIR)) <= 1.3: g.p[y][x] = core
    g.outline(); return g

def tint_layers(k=0):
    m = arrow_shape(k); a = Grid(13, 13); b = Grid(13, 13)
    for (x, y) in m:
        if _edge(m, x, y): b.p[y][x] = "foam"
        else: a.p[y][x] = "fx_white"          # engine multiplies this layer by the fur colour
    b.outline(); return a, b

def telegraph_arrow(f, k=0):
    """Telegraph arrow: red/pulse fill, white rim, plus a 2-px chevron notch in the tail (shape differs from monkey arrows)."""
    g = Grid(13, 13); m = arrow_shape(k)
    a = 2 * math.pi * k / NDIR
    for (x, y) in m: g.p[y][x] = "fx_white" if _edge(m, x, y) else ("hp_red" if f == 0 else "hp_pulse")
    for t in (-4.5, -3.0):   # dashed tail = ring-band cue
        x, y = 6 + t * math.cos(a), 6 + t * math.sin(a)
        g.set(x, y, "foam")
    g.outline(); return g

def move_marker(f):
    g = Grid(17, 11); rx = [7, 5.5, 4, 2.5][f]; ry = [4, 3, 2.2, 1.4][f]
    for y in range(11):
        for x in range(17):
            o = ((x - 8) / (rx + .5)) ** 2 + ((y - 5) / (ry + .5)) ** 2
            i = ((x - 8) / (rx - .7)) ** 2 + ((y - 5) / max(ry - .7, .3)) ** 2
            if o <= 1 and i > 1: g.p[y][x] = "hp_green"
    g.set(8, 5, "foam"); g.outline(); return g

def reticle(state, f):
    g = Grid(17, 17); c = 8; k = 7 - f if state == "point" else 5 - f
    col = "fx_white" if state == "point" else "hp_red"
    for sx in (-1, 1):
        for sy in (-1, 1):
            for t in range(3):
                g.set(c + sx * k, c + sy * (k - t), col); g.set(c + sx * (k - t), c + sy * k, col)
    if state == "point":
        g.set(c, c, "fx_white")
    else:
        for d in (-1, 0, 1): g.set(c + d, c, col); g.set(c, c + d, col)
    g.outline(); return g

def card(name, r, state):
    W_, H_ = 100, 150
    border = {"normal": "wood_dark", "highlight": "fx_bolt", "locked": "fx_shield", "taken": "rock_dark"}[state]
    g = Grid(W_, H_)
    g.rect(0, 0, W_ - 1, H_ - 1, border); g.rect(2, 2, W_ - 3, H_ - 3, "wood")
    g.rect(2, 2, W_ - 3, 14, f"{name}_dom"); g.rect(2, 15, W_ - 3, 16, f"{name}_fur")       # header band (name text drawn by engine)
    L = SPEC["ui"]["cards"]["layout"]                                                            # Fix C (PM-approved 2026-10-16)
    bx, by, bw, bh = L["portrait_box"]; g.rect(bx, by, bx + bw - 1, by + bh - 1, "leaf_dark")    # portrait box 84x45
    mon = anim_frame(name, "front", "idle", 0, r); mx, my = L["portrait_origin"]
    for y in range(44):
        for x in range(40):
            v = mon.p[y][x]
            if v and by <= my + y < by + bh: g.p[my + y][mx + x] = v                             # portrait at 1x
    tx, ty, tw, th = L["text_panel"]; g.rect(tx, ty, tx + tw - 1, ty + th - 1, "wood_dark")     # text panel 88x82 (engine text, 5x7 font)
    if state == "locked":
        for i, (x, y) in enumerate([(78, 26), (79, 27), (80, 28), (81, 27), (82, 26), (83, 25), (84, 24), (85, 23)]):   # inside the 84x45 box
            g.rect(x, y, x + 1, y + 1, "fx_white")
    if state == "taken":
        for y in range(H_):
            for x in range(W_):
                if (x + y) % 2 == 0: g.p[y][x] = "shadow"
    if state == "highlight":
        for x in range(0, W_, 6): g.set(x, 1, "fx_white"); g.set(x, H_ - 2, "fx_white")
    return g

def build_kl():
    u = SPEC["ui"]; j = lambda rel: os.path.join(ART, rel)
    names = list(SPEC["roster"]["characters"])
    ea = u["edge_arrows"]
    sheet([[edge_arrow(f"{n}_fur", f"{n}_dom", k=k) for k in range(NDIR)] for n in names], 13, 13).save(j(ea["file"]))
    sheet([[tint_layers(k)[0] for k in range(NDIR)], [tint_layers(k)[1] for k in range(NDIR)]], 13, 13).save(j(u["edge_arrow_tintable"]["file"]))
    sheet([[telegraph_arrow(f, k) for k in range(NDIR)] for f in range(2)], 13, 13).save(j(u["telegraph_arrow"]["file"]))
    sheet([[move_marker(f) for f in range(4)]], 17, 11).save(j(u["move_marker"]["file"]))
    sheet([[reticle(s, f) for s in ("point", "hover") for f in range(2)]], 17, 17).save(j(u["reticle"]["file"]))
    from pixfont import export_font_57
    f5 = u["font_5x7"]; export_font_57(j(f5["file"]), j(f5["metrics"]))
    cs = u["cards"]
    sheet([[card(n, r, s) for s in cs["cols"]] for n, r in SPEC["roster"]["characters"].items()], 100, 150).save(j(cs["file"]))
