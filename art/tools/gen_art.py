"""Generate all Canopy Clash placeholder PNGs from palette.json + spec.json. Deterministic; rerun to rebuild."""
import math, os
from common import *

OUT = ART

# ---------- identity markers (5x5 interior, outlined to 7x7) ----------
MARKERS = {
    "circle":   [".###.","#####","#####","#####",".###."],
    "square":   ["#####","#####","#####","#####","#####"],
    "triangle": ["..#..","..#..",".###.",".###.","#####"],
    "diamond":  ["..#..",".###.","#####",".###.","..#.."],
    "plus":     ["..#..","..#..","#####","..#..","..#.."],
    "x":        ["#...#",".#.#.","..#..",".#.#.","#...#"],
    "ring":     ["#####","#...#","#...#","#...#","#####"],
    "tee":      ["#####","#####","..#..","..#..","..#.."],
}

def draw_marker(g, shape, color, x0, y0):
    for j, row in enumerate(MARKERS[shape]):
        for i, ch in enumerate(row):
            if ch == "#":
                g.set(x0 + i, y0 + j, color)

# ---------- monkey ----------
def monkey(view, anim, f, player):
    g = Grid(32, 32)
    pc, shape = player["color"], player["marker"]
    dy = 0; legL = legR = 0; armL = armR = 0; arms_up = False; sink = 0; arms_out = False
    if anim == "idle":
        dy = f % 2
    elif anim == "run":
        dy = -(f % 2)
        legL, legR = [(0, -2), (0, 0), (-2, 0), (0, 0)][f]
        armL, armR = [(1, -1), (0, 0), (-1, 1), (0, 0)][f]
    elif anim == "splash":
        arms_up = True; sink = [2, 6, 11, 32][f]
    elif anim == "crouch":   # Amendment E Canopy Slam tell (new anim; other anims unchanged)
        dy = [2, 4, 4][f]; legL = legR = -dy; arms_out = f >= 1
    oy = dy + sink
    # tail
    if view == "back":
        for (x, y) in [(17,25),(18,25),(19,24),(20,23),(21,22),(22,21),(22,20),(21,19)]:
            g.set(x, y + oy, "fur_dark"); g.set(x, y + oy - 1, "fur_dark")
    if view == "side_r":
        for (x, y) in [(10,23),(9,23),(8,22),(7,21),(6,20),(6,19),(7,18)]:
            g.set(x, y + oy, "fur_dark"); g.set(x + 1, y + oy, "fur_dark")
    # legs
    if view == "side_r":
        g.rect(13, 24 + oy, 15, 27 + oy + legL, "fur_dark"); g.rect(16, 24 + oy, 18, 27 + oy + legR, "fur")
    else:
        g.rect(12, 24 + oy, 14, 27 + oy + legL, "fur"); g.rect(18, 24 + oy, 20, 27 + oy + legR, "fur")
    # body
    g.ellipse(16, 21 + oy, 5, 4, "fur")
    if view == "front":
        g.ellipse(16, 22 + oy, 3, 2, "skin")
    # arms
    if arms_out:   # crouch: arms flung out wide (widest silhouette in the game)
        if view == "side_r":
            g.rect(17, 21 + oy, 23, 22 + oy, "fur_dark"); g.set(24, 21 + oy, "skin"); g.set(24, 22 + oy, "skin")
        else:
            g.rect(4, 18 + oy, 10, 19 + oy, "fur"); g.rect(22, 18 + oy, 28, 19 + oy, "fur")
            for y in (18, 19): g.set(3, y + oy, "skin"); g.set(29, y + oy, "skin")
    elif arms_up:
        if view == "side_r":
            g.rect(16, 12 + oy, 17, 19 + oy, "fur"); g.set(16, 11 + oy, "skin"); g.set(17, 11 + oy, "skin")
        else:
            g.rect(9, 12 + oy, 10, 20 + oy, "fur"); g.rect(22, 12 + oy, 23, 20 + oy, "fur")
            for x in (9, 10, 22, 23): g.set(x, 11 + oy, "skin")
    else:
        if view == "side_r":
            g.rect(15 + armL, 19 + oy, 16 + armL, 23 + oy, "fur_dark"); g.set(15 + armL, 23 + oy, "skin"); g.set(16 + armL, 23 + oy, "skin")
        else:
            g.rect(9, 19 + oy + armL, 10, 23 + oy + armL, "fur"); g.rect(22, 19 + oy + armR, 23, 23 + oy + armR, "fur")
            if view == "front":
                for x in (9, 10): g.set(x, 23 + oy + armL, "skin")
                for x in (22, 23): g.set(x, 23 + oy + armR, "skin")
    # identity scarf (marker band; placeholder, not a costume)
    g.rect(11, 18 + oy, 21, 19 + oy, pc)
    if view == "back":
        g.set(16, 20 + oy, pc); g.set(15, 21 + oy, pc); g.set(17, 21 + oy, pc)
    # head
    hx = 15 if view == "side_r" else 16
    if view == "side_r":
        g.ellipse(11, 12 + oy, 2, 2, "fur"); g.set(11, 12 + oy, "skin")
    else:
        g.ellipse(9, 12 + oy, 2, 2, "fur"); g.ellipse(23, 12 + oy, 2, 2, "fur")
        if view == "front":
            g.set(9, 12 + oy, "skin"); g.set(23, 12 + oy, "skin")
    g.ellipse(hx, 13 + oy, 6, 5, "fur")
    if view == "back":
        g.ellipse(16, 12 + oy, 3, 2, "fur_dark")
    if view == "front":
        g.ellipse(16, 15 + oy, 4, 2, "skin")
        g.ellipse(14, 11 + oy, 1, 1, "skin"); g.ellipse(18, 11 + oy, 1, 1, "skin")
        g.set(14, 11 + oy, "outline"); g.set(18, 11 + oy, "outline")
        g.set(15, 16 + oy, "fur_dark"); g.set(16, 16 + oy, "fur_dark"); g.set(17, 16 + oy, "fur_dark")
    if view == "side_r":
        g.ellipse(20, 15 + oy, 2, 2, "skin"); g.ellipse(18, 11 + oy, 1, 1, "skin"); g.set(19, 11 + oy, "outline")
        g.set(21, 16 + oy, "fur_dark")
    # overhead identity marker (always on, same position in every view)
    my = 0 + dy + (sink if sink < 32 else 18)
    draw_marker(g, shape, pc, 14, 1 + my)
    if anim == "splash":
        wl = 26  # waterline: erase everything below it
        for y in range(wl, 32):
            for x in range(32):
                g.p[y][x] = None
        g.outline()
        for y in range(wl, 32):
            for x in range(32):
                g.p[y][x] = None
        r = 6 + 2 * f
        for x in range(32):
            for y in range(wl - 2, 32):
                d = ((x - 16) / (r + .5)) ** 2 + ((y - 27) / 2.5) ** 2
                if 0.55 <= d <= 1.0 and (g.p[y][x] is None or y >= wl):
                    g.p[y][x] = "foam"
        for i, (x, y) in enumerate([(6, 20), (26, 19), (9, 16), (23, 15)]):
            if i < 4 - abs(f - 1):
                g.set(x, y - f, "foam"); g.set(x, y - f + 1, "fx_white")
    elif anim == "crouch":
        if f == 2:   # wind-up ticks above the raised hands
            for (x, y) in [(8, 7), (10, 6), (22, 6), (24, 7), (16, 4)]:
                if g.get(x, y + dy) is None: g.set(x, y + dy, "fx_white")
        g.outline()
        g.ellipse(16, 29, 7 + f, 1, "shadow", only_empty=True)
        if f >= 1:   # dust puffs at the feet (ground tell)
            for x in (4, 5, 27, 28):
                if g.get(x, 28) is None: g.set(x, 28, "fx_slam")
    else:
        g.outline()
        # ground shadow under the feet, never over the sprite
        g.ellipse(16, 29, 7, 1, "shadow", only_empty=True)
    return g

def monkey_sheet(player):
    rows = []
    for view in SPEC["monkey"]["rows"]:
        row = []
        for col in SPEC["monkey"]["cols"]:
            anim, f = col.rsplit("_", 1)
            row.append(monkey(view, anim, int(f), player))
        rows.append(row)
    return sheet(rows, 32, 32)

# ---------- tiles ----------
def tiles():
    out = []
    def plank(g, y0=0):
        for y in range(y0, 16):
            for x in range(16):
                g.p[y][x] = "wood"
        for y in (4, 8, 12):
            if y >= y0:
                for x in range(16): g.p[y][x] = "wood_dark"
        for (x, y) in [(5, 1), (12, 5), (3, 9), (10, 13)]:
            for k in range(3):
                if y + k >= y0: g.set(x, y + k, "wood_dark")
    g = Grid(16, 16); plank(g); out.append(g)
    g = Grid(16, 16); plank(g)
    for x in range(16):
        g.p[0][x] = "edge_light"; g.p[1][x] = "moss"; g.p[2][x] = "moss"; g.p[3][x] = "wood_dark"
        if x % 5 == 2: g.p[3][x] = "moss"
    out.append(g)
    for ph in (0, 1):
        g = Grid(16, 16)
        for y in range(16):
            for x in range(16): g.p[y][x] = "water_deep"
        for y in (3, 11):
            for x in range(16):
                if (x + ph * 4 + (y // 8) * 6) % 8 < 3: g.p[y][x] = "water"
        g.set((5 + ph * 6) % 16, 7, "water")
        out.append(g)
    g = Grid(16, 16)
    for y in range(16):
        for x in range(16): g.p[y][x] = "water_deep"
    for x in range(16):
        g.p[0][x] = "foam"; g.p[1][x] = "foam" if x % 3 else "water"; g.p[2][x] = "water" if x % 4 < 2 else "water_deep"
    out.append(g)
    return sheet([out], 16, 16)

# ---------- fx helpers ----------
def rot(dx, dy, ang):
    c, s = math.cos(ang), math.sin(ang)
    return dx * c - dy * s, dx * s + dy * c

def polar_fill(g, cx, cy, fn):
    for y in range(g.h):
        for x in range(g.w):
            dx, dy = x - cx, y - cy
            c = fn(math.hypot(dx, dy), math.atan2(dy, dx), dx, dy)
            if c: g.p[y][x] = c

def angdiff(a, b):
    return (a - b + math.pi) % (2 * math.pi) - math.pi

def bolt(d, f):
    g = Grid(16, 16); ux, uy = DIRVEC[d]
    tl = [4, 5, 3][f]
    for k in range(tl, 0, -1):
        c = "fx_bolt" if k < tl else "fx_white"
        g.set(8 - ux * (2 + k), 8 - uy * (2 + k), c)
    g.ellipse(8, 8, 2, 2, "fx_bolt")
    g.set(8 + ux, 8 + uy, "fx_white"); g.set(8 + ux * 2, 8 + uy * 2, "fx_white")
    g.outline()
    return g

def swipe(d, f):
    g = Grid(64, 64); a0 = math.radians(SPEC["direction_angles_deg"][DIRS.index(d)])
    half = math.radians(55)
    prog = [0.35, 0.75, 1.0, 1.0][f]; rin = [18, 18, 19, 23][f]
    start = -half; end = -half + 2 * half * prog
    def fn(r, a, dx, dy):
        t = angdiff(a, a0)
        if start <= t <= end and rin <= r <= 27:
            if f < 3 and t > end - 0.18: return "fx_white"
            if r >= 26: return "fx_white"
            return "fx_swipe"
    polar_fill(g, 32, 32, fn); g.outline(); return g

def burst(d, f):
    g = Grid(112, 112); a0 = math.radians(SPEC["direction_angles_deg"][DIRS.index(d)])
    half = math.radians(32.5); reach = [20, 36, 52, 52][f]
    def fn(r, a, dx, dy):
        t = abs(angdiff(a, a0))
        if t > half or r > reach or r < 4: return None
        if f == 3:
            return "fx_white" if 46 <= r <= 52 and int(math.degrees(t)) % 8 < 4 else None
        if r >= reach - 2: return "fx_white"
        if int(r) % 9 in (0, 1): return "fx_white"
        return "fx_burst"
    polar_fill(g, 56, 56, fn); g.outline(); return g

def knockback(d, f):
    g = Grid(32, 32); ux, uy = DIRVEC[d]; px, py = -uy, ux
    for lane, ln in ((-4, 6), (0, 9), (4, 6)):
        off = f * 2
        for k in range(ln - f):
            x = 16 - ux * (k + off) + px * lane; y = 16 - uy * (k + off) + py * lane
            g.set(x, y, "fx_white")
    g.outline(diag=False); return g

def shield(f):
    g = Grid(32, 32); cx, cy = 16, 17
    r = [9, 13, 13, 15][f]
    def fn(rr, a, dx, dy):
        if f == 3:
            return "fx_white" if r - 1 <= rr <= r and int(math.degrees(a) + 360) % 40 < 18 else None
        if r - 2 <= rr <= r: return "fx_white"
        return None
    polar_fill(g, cx, cy, fn)
    if f < 3:
        for i in range(6):
            a = math.radians(i * 60 + f * 15)
            lx, ly = cx + math.cos(a) * (r - 1), cy + math.sin(a) * (r - 1)
            for ddx, ddy in ((0,0),(1,0),(-1,0),(0,1),(0,-1)):
                g.set(lx + ddx, ly + ddy, "fx_shield")
    g.outline(); return g

def hit(f):
    g = Grid(16, 16)
    if f == 0:
        g.rect(7, 5, 8, 10, "fx_white"); g.rect(5, 7, 10, 8, "fx_white")
    elif f == 1:
        for k in range(-5, 6):
            g.set(7.5 + k, 7.5, "fx_white"); g.set(7.5, 7.5 + k, "fx_white")
            if abs(k) <= 3: g.set(7.5 + k, 7.5 + k, "fx_bolt"); g.set(7.5 + k, 7.5 - k, "fx_bolt")
        g.rect(7, 7, 8, 8, "fx_white")
    elif f == 2:
        for i in range(8):
            a = math.radians(i * 45); g.set(7.5 + math.cos(a) * 5, 7.5 + math.sin(a) * 5, "fx_white")
            g.set(7.5 + math.cos(a) * 4, 7.5 + math.sin(a) * 4, "fx_bolt")
    else:
        for i in range(4):
            a = math.radians(i * 90 + 45); g.set(7.5 + math.cos(a) * 6, 7.5 + math.sin(a) * 6, "fx_white")
    g.outline(); return g

def splash(f):
    g = Grid(32, 32)
    r = 5 + 3 * f
    for x in range(32):
        for y in range(22, 32):
            d = ((x - 16) / (r + .5)) ** 2 + ((y - 27) / 2.5) ** 2
            if 0.5 <= d <= 1.0: g.p[y][x] = "foam"
    h = [8, 12, 7, 0][f]
    for i, x in enumerate((10, 13, 16, 19, 22)):
        hh = h - abs(i - 2) * 2
        for k in range(max(0, hh)):
            g.set(x, 25 - k, "fx_white" if k == hh - 1 else "foam")
    if f >= 2:
        for (x, y) in [(7, 14), (25, 13), (11, 9), (21, 10)]:
            g.set(x, y + (f - 2) * 4, "foam")
    g.outline(); return g

def build():
    for p in PLAYERS:
        pl = {"color": p["color"], "marker": p["marker"]}
        monkey_sheet(pl).save(os.path.join(OUT, SPEC["monkey"]["file"].format(n=p["n"])))
    tiles().save(os.path.join(OUT, SPEC["tiles"]["file"]))
    fxf = SPEC["fx"]["file"]
    for name, fn in (("bolt", bolt), ("swipe", swipe), ("burst", burst), ("knockback", knockback)):
        fw, fh = SPEC["fx"][name]["frame"]
        rows = [[fn(d, f) for f in range(SPEC["fx"][name]["frames"])] for d in DIRS]
        sheet(rows, fw, fh).save(os.path.join(OUT, fxf.format(name=name)))
    for name, fn in (("shield", shield), ("hit", hit), ("splash", splash)):
        fw, fh = SPEC["fx"][name]["frame"]
        sheet([[fn(f) for f in range(SPEC["fx"][name]["frames"])]], fw, fh).save(os.path.join(OUT, fxf.format(name=name)))


# ======================= Amendments A + C (2026-10-15) =======================
def strip_sheet(frames, fw, fh, vertical=False):
    rows = [[f] for f in frames] if vertical else [frames]
    return sheet(rows, fw, fh)

# ---------- HUD: HP bar ----------
def hp_track():
    g = Grid(20, 5)
    g.rect(1, 1, 18, 3, "hp_empty")
    g.outline()
    for x in (0, 19):  # square corners
        for y in (0, 4): g.p[y][x] = "outline"
    # threshold notches at 30% and 60% of the 18px fill (bottom row bumps)
    return g

def hp_fill(color):
    g = Grid(20, 5)
    g.rect(1, 1, 18, 3, color)
    if color == "hp_yellow":
        for x in range(3, 19, 3): g.set(x, 3, "outline")
    if color == "hp_red":
        for x in range(1, 19):
            if x % 2: g.set(x, 1, "hp_empty")
    return g

def hp_pulse(f):
    g = Grid(20, 5)
    c = "hp_pulse" if f == 0 else "fx_white"
    for x in range(20): g.set(x, 0, c); g.set(x, 4, c)
    for y in range(5): g.set(0, y, c); g.set(19, y, c)
    return g

DIG = {"0":["###","#.#","#.#","#.#","###"],"1":[".#.","##.",".#.",".#.","###"],"2":["###","..#","###","#..","###"],
       "3":["###","..#",".##","..#","###"],"4":["#.#","#.#","###","..#","..#"],"5":["###","#..","###","..#","###"],
       "6":["###","#..","###","#.#","###"],"7":["###","..#",".#.",".#.",".#."],"8":["###","#.#","###","#.#","###"],
       "9":["###","#.#","###","..#","###"],"hp_icon":["#.#","###","###",".#.","..."]}
def digit(k):
    g = Grid(5, 7)
    for j, row in enumerate(DIG[k]):
        for i, ch in enumerate(row):
            if ch == "#": g.set(1 + i, 1 + j, "hp_red" if k == "hp_icon" else "fx_white")
    g.outline(); return g

# ---------- status: water tint ----------
def water_tint(view, f):
    base = monkey(view, "idle", f % 2, {"color": "p1", "marker": "circle"})
    g = Grid(32, 32)
    for y in range(32):
        for x in range(32):
            c = base.p[y][x]
            if c not in (None, "shadow", "outline") and 8 <= y and (x + y + f) % 2 == 0 and y >= 19 - (f % 2):
                g.p[y][x] = "water"
    # steam puffs rising beside the head
    for i, (x, y) in enumerate([(6, 12), (25, 10), (8, 6), (23, 4)]):
        yy = y - f
        if (i + f) % 4 != 3:
            g.set(x, yy, "foam"); g.set(x + 1, yy, "foam"); g.set(x, yy - 1, "fx_white")
    # flail marks by the hands (alternate sides)
    side = [(7, 18), (25, 18)][f % 2]
    for k in range(3): g.set(side[0] + (k if f % 2 else -k), side[1] - k, "hp_pulse")
    return g

# ---------- props ----------
def rock(state):
    g = Grid(24, 28); cx, cy = 12, 16
    sink = {"sink_0": 4, "sink_1": 9}.get(state, 0)
    g.ellipse(cx, cy + sink, 9, 9, "rock_dark")
    g.ellipse(cx, cy - 2 + sink, 9, 8, "rock")
    g.ellipse(cx - 2, cy - 5 + sink, 4, 3, "rock_light")
    for (x, y) in [(15, 14), (16, 15), (17, 15), (8, 18), (9, 19)]: g.set(x, y + sink, "rock_dark")
    if state.startswith("telegraph"):
        for (x, y) in [(12, 8), (12, 9), (13, 10), (13, 11), (12, 12), (11, 13), (14, 12), (15, 13)]:
            g.set(x, y, "outline")
    if sink:
        for y in range(cy + 4, 28):
            for x in range(24): g.p[y][x] = None
    g.outline()
    if state == "telegraph_1":  # flash rim, readable in grayscale
        for y in range(28):
            for x in range(24):
                if g.p[y][x] == "outline": g.p[y][x] = "fx_white"
    if sink:
        for x in range(24):
            for y in range(cy + 3, cy + 6):
                d = ((x - cx) / 11.5) ** 2 + ((y - cy - 4) / 2.0) ** 2
                if 0.45 <= d <= 1: g.p[y][x] = "foam"
    return g

def trunk(state):
    g = Grid(20, 24); cx, cy = 10, 14
    sink = 5 if state == "sink_0" else 0
    g.ellipse(cx, cy + sink, 5, 4, "fur_dark")              # footprint r=6 incl. outline
    g.rect(cx - 4, 2 + sink, cx + 4, cy + sink, "fur_dark")   # trunk column going up
    g.rect(cx - 2, 2 + sink, cx - 1, cy + sink, "wood")       # bark highlight
    g.set(cx + 2, 6 + sink, "wood_dark"); g.set(cx + 3, 9 + sink, "wood_dark")
    if state == "damaged":
        for (x, y) in [(10, 5), (11, 6), (10, 7), (11, 8), (12, 9)]: g.set(x, y, "skin")
        g.set(6, 11, "leaf_dark")
    if state.startswith("telegraph"):
        for (x, y) in [(9, 8), (10, 9), (9, 10), (10, 11)]: g.set(x, y, "outline")
    if sink:
        for y in range(cy + 3, 24):
            for x in range(20): g.p[y][x] = None
    g.outline()
    if state == "telegraph_1":
        for y in range(24):
            for x in range(20):
                if g.p[y][x] == "outline": g.p[y][x] = "fx_white"
    if sink:
        for x in range(20):
            for y in range(cy + 2, cy + 6):
                d = ((x - cx) / 8.5) ** 2 + ((y - cy - 3) / 2.0) ** 2
                if 0.45 <= d <= 1: g.p[y][x] = "foam"
    return g

def stump(state):
    g = Grid(16, 16); cx, cy = 8, 9
    g.ellipse(cx, cy, 5, 4, "fur_dark")
    g.ellipse(cx, cy - 1, 4, 3, "skin")
    g.ellipse(cx, cy - 1, 2, 1, "wood")
    g.set(cx, cy - 1, "wood_dark")
    for (x, y) in [(3, 6), (12, 5), (5, 4)]: g.set(x, y, "fur_dark")  # splinters
    g.outline()
    if state == "telegraph_0":
        for y in range(16):
            for x in range(16):
                if g.p[y][x] == "outline": g.p[y][x] = "fx_white"
    return g

def canopy(mode):
    g = Grid(64, 56); cx, cy = 32, 22
    blobs = [(32, 22, 22, 16), (18, 26, 12, 10), (46, 26, 12, 10), (26, 12, 11, 8), (40, 12, 11, 8), (32, 32, 14, 8)]
    for (x, y, rx, ry) in blobs: g.ellipse(x, y, rx, ry, "leaf_dark")
    for (x, y, rx, ry) in blobs: g.ellipse(x - 1, y - 2, rx - 3, ry - 3, "leaf")
    for (x, y) in [(24, 10), (38, 9), (16, 22), (46, 21), (31, 18), (28, 30), (40, 28)]:
        g.ellipse(x, y, 3, 2, "leaf_light")
    g.outline()
    if mode == "dither50":
        for y in range(56):
            for x in range(64):
                if (x + y) % 2: g.p[y][x] = None
    return g

# ---------- arena (Amendment A rings) ----------
def rim(kind):
    g = Grid(64, 8)
    for y in range(8):
        for x in range(64):
            g.p[y][x] = "wood"
    if kind == "rim_intact":
        for x in range(64):
            g.p[0][x] = "edge_light"; g.p[1][x] = "moss"; g.p[2][x] = "moss" if x % 5 else "wood_dark"; g.p[3][x] = "wood_dark"
        for x in range(0, 64, 16): 
            for y in range(4, 8): g.p[y][x] = "wood_dark"
    elif kind == "seam":
        for x in range(64):
            g.p[3][x] = "outline"; g.p[4][x] = "wood_dark"; g.p[2][x] = "edge_light" if x % 4 else "wood"
    elif kind == "rim_broken":
        prof = [0, 1, 0, 2, 3, 1, 0, 0, 2, 4, 2, 1, 0, 1, 3, 1] * 4
        for x in range(64):
            top = prof[x]
            for y in range(top): g.p[y][x] = None
            g.p[top][x] = "edge_light"
            if top + 1 < 8: g.p[top + 1][x] = "wood_dark"
            if x % 9 == 4 and top + 2 < 8: g.p[top + 2][x] = "wood_dark"
    return g

def ring_fx(kind):
    g = Grid(64, 12)
    if kind.startswith("crack"):
        n = 1 if kind == "crack_0" else 2
        paths = [[(4, 0), (5, 1), (5, 2), (6, 3), (7, 4), (7, 5), (8, 6)], [(22, 0), (21, 1), (21, 2), (22, 3), (23, 4), (22, 5), (21, 6), (21, 7), (22, 8)],
                 [(40, 0), (41, 1), (42, 2), (42, 3), (41, 4), (41, 5), (42, 6)], [(55, 0), (55, 1), (54, 2), (54, 3), (55, 4), (56, 5), (56, 6), (57, 7), (57, 8), (58, 9)]]
        for i, path in enumerate(paths):
            ln = len(path) if n == 2 else len(path) // 2 + 1
            for (x, y) in path[:ln]: g.set(x, y, "outline")
        if n == 2:
            for x in range(64):
                if x % 7 in (0, 1): g.set(x, 11, "outline")   # ring seam opening up
    else:
        c = "edge_light" if kind == "flash_0" else "fx_white"
        for y in range(12):
            for x in range(64):
                if (x + y) % 4 == 0 or y in (0, 11): g.p[y][x] = c
    return g

def debris(f):
    g = Grid(16, 16)
    sink = [0, 1, 3, 6][f]
    pts = [[(4, 6, 11, 8)], [(5, 5, 11, 7)], [(5, 7, 10, 9)], [(6, 9, 9, 10)]][f]
    for (x0, y0, x1, y1) in pts:
        g.rect(x0, y0 + sink // 2, x1, y1 + sink // 2, "wood")
        g.rect(x0, y1 + sink // 2, x1, y1 + sink // 2, "wood_dark")
        g.set(x0 + 1, y0 + sink // 2, "moss")
    g.outline()
    r = 3 + f * 2
    for x in range(16):
        for y in range(9, 16):
            d = ((x - 8) / (r + .5)) ** 2 + ((y - 12) / 2.0) ** 2
            if f >= 1 and 0.45 <= d <= 1: g.p[y][x] = "foam"
    if f == 3:
        for y in range(12, 16):
            for x in range(16):
                if g.p[y][x] not in (None, "foam"): g.p[y][x] = None
    return g

def marker_overlay(p):
    g = Grid(7, 7); draw_marker(g, p["marker"], p["color"], 1, 1); g.outline(); return g

# ---------- Amendment E: Canopy Slam ----------
def slam_wave(f):
    g = Grid(48, 48); cx = cy = 24
    if f == 0:
        g.ellipse(cx, cy, 6, 6, "fx_slam"); g.ellipse(cx, cy, 3, 3, "fx_white")
    elif f == 1:
        polar_fill(g, cx - .5 + .5, cy, lambda r, a, dx, dy: "fx_white" if 9 <= r <= 12 else ("fx_slam" if r < 9 and (int(dx) + int(dy)) % 2 == 0 else None))
    elif f == 2:   # max extent: outer edge incl. outline at 18
        polar_fill(g, cx, cy, lambda r, a, dx, dy: "fx_white" if 16 <= r <= 17.4 else ("fx_slam" if 13.5 <= r < 16 else None))
    elif f == 3:
        polar_fill(g, cx, cy, lambda r, a, dx, dy: "fx_slam" if 16 <= r <= 17.4 and int(math.degrees(a) + 360) % 30 < 18 else None)
    else:
        polar_fill(g, cx, cy, lambda r, a, dx, dy: "fx_slam" if 16 <= r <= 17.4 and int(math.degrees(a) + 360) % 30 < 6 else None)
    if f >= 2:   # leaf / dust burst flecks
        for i in range(8):
            ang = math.radians(i * 45 + 20); rr = 10 + (f - 2) * 3
            g.set(cx + math.cos(ang) * rr, cy + math.sin(ang) * rr, "leaf_light" if i % 2 else "leaf")
    g.outline()
    return g

ICON = {
 "coconut": lambda g: (g.ellipse(9, 9, 5, 5, "fur_dark"), g.ellipse(8, 8, 3, 3, "fur"), [g.set(x, y, "outline") for x, y in [(7, 6), (10, 6), (8, 9)]], g.set(12, 12, "skin")),
 "canopy_slam": lambda g: ([g.rect(8, 2, 10, 8, "fur")], g.rect(6, 7, 12, 10, "fur"), g.rect(7, 8, 11, 9, "skin"),
                           [g.set(x, 13, "fx_slam") for x in range(2, 16)], [g.set(x, 12, "fx_white") for x in (3, 15)], [g.set(x, 14, "fx_slam") for x in (1, 16)],
                           g.set(4, 11, "fx_slam"), g.set(14, 11, "fx_slam")),
 "lightning": lambda g: (   # AMEND-O: D = Lightning (zigzag bolt, white core)
                         [g.set(x, y, "fx_bolt") for (x, y) in [(11,2),(12,2),(10,3),(11,3),(9,4),(10,4),(8,5),(9,5),(7,6),(8,6),(6,7),(7,7),(6,8),(7,8),(8,8),(9,8),(10,8),(11,8),(10,9),(11,9),(9,10),(10,10),(8,11),(9,11),(7,12),(8,12),(6,13),(7,13),(6,14)]],
                         [g.set(x, y, "fx_white") for (x, y) in [(11,3),(10,4),(9,5),(8,6),(7,7),(8,8),(9,8),(10,9),(9,10),(8,11),(7,12)]]),
 "teleport": lambda g: ([g.set(5 + 1.2 * math.cos(t / 8), 9 + 3 * math.sin(t / 8), "fx_shield") for t in range(0, 51)],   # AMEND-O Gate 3: R = Teleport
                        [g.set(x, y, "fx_white") for x in (11, 12) for y in range(4, 14)], [g.set(x, y, "fx_shield") for (x, y) in [(10, 4), (13, 4), (9, 8), (14, 8), (10, 13), (13, 13)]],
                        [g.set(x, 9, "fx_white") for x in range(6, 10)], g.set(9, 8, "fx_white"), g.set(9, 10, "fx_white")),
 "bananarang": lambda g: (polar_fill(g, 11, 12, lambda r, a, dx, dy: "fx_bolt" if 5 <= r <= 7.5 and -math.pi <= a <= -math.pi / 6 and not (r > 7 and a < -2.8) else None),
                          g.set(4, 11, "fur_dark"), g.set(15, 6, "fur_dark"), g.set(14, 5, "fur_dark"),
                          [g.set(11 + math.cos(t) * 6, 12 + math.sin(t) * 6, "fx_white") for t in (-2.2, -1.6)]),
}
def ability_icon(name, state):
    g = Grid(18, 18)
    g.rect(1, 1, 16, 16, "hp_empty")
    ICON[name](g)
    if state.startswith("cd_"):
        k = int(state[3:]); rem = 1 - k / 8.0   # fraction still cooling down
        for y in range(1, 17):
            for x in range(1, 17):
                a = (math.degrees(math.atan2(y - 8.5, x - 8.5)) + 90) % 360   # 0 = 12 o'clock, clockwise
                if a >= 360 * (1 - rem) and (x + y) % 2 == 0: g.p[y][x] = "outline"
    border = {"ready": "fx_white", "ready_flash": "fx_white"}.get(state, "outline")
    for i in range(18):
        for (x, y) in ((i, 0), (i, 17), (0, i), (17, i)): g.p[y][x] = border
    if state == "ready_flash":
        for i in range(1, 17):
            for (x, y) in ((i, 1), (i, 16), (1, i), (16, i)): g.p[y][x] = "fx_white"
    elif state.startswith("cd_"):
        for i in range(1, 17):   # inner dark ring separates cooling icons from ready ones in grayscale
            for (x, y) in ((i, 1), (i, 16), (1, i), (16, i)): g.p[y][x] = "outline"
    return g

# ---------- Amendment B: Coconut + Bananarang ----------
def coconut_body(g, cx, cy, f):
    g.ellipse(cx, cy, 2, 2, "fur_dark")
    a = f * math.pi / 2   # the 3 "eyes" rotate 90 deg per frame = spin
    for ex, ey in ((-1, -1), (1, -1), (0, 1)):
        rx, ry = rot(ex, ey, a); g.set(cx + rx, cy + ry, "fur")
    g.set(cx - 1, cy - 2, "skin")   # fixed top-left highlight

def coconut_body2(g, cx, cy, f):
    """AMEND-O 2x coconut: fill disk r=4 (+0.5) = 9 px across ~ 4.6 WU hit radius; 2x2 'eyes' rotate 90 deg per frame."""
    g.ellipse(cx, cy, 4, 4, "fur_dark")
    a = f * math.pi / 2
    for ex, ey in ((-1, -1), (1, -1), (0, 1)):
        rx, ry = rot(ex * 2, ey * 2, a); bx, by = int(round(cx + rx)), int(round(cy + ry))
        for ox in (0, 1):
            for oy in (0, 1): g.set(bx + ox - (1 if rx < 0 else 0), by + oy - (1 if ry < 0 else 0), "fur")
    g.set(cx - 2, cy - 3, "skin"); g.set(cx - 1, cy - 3, "skin"); g.set(cx - 2, cy - 2, "skin")   # fixed top-left highlight

def coconut_flight(d, f):
    """AMEND-O: 2x size, frame 32x32, pivot (16,16). Was 16x16 / r 2.3 WU (Amend B)."""
    g = Grid(32, 32); ux, uy = DIRVEC[d]
    for k, c in ((10, "foam"), (14, "fx_white")):   # detached 2x2 puff dots behind
        kk = k + 2 * (f % 2)
        for ox in (0, 1):
            for oy in (0, 1): g.set(16 - ux * kk + ox - .5, 16 - uy * kk + oy - .5, c)
    coconut_body2(g, 16, 16, f)
    g.outline(); return g

def coconut_impact2(f):
    """AMEND-O: Amend B impact upscaled 2x (nearest) to 48x48 so it matches the 2x coconut; outline redrawn at 1 px."""
    src = coconut_impact(f); g = Grid(48, 48)
    for y in range(24):
        for x in range(24):
            c = src.p[y][x]
            if c and c != "outline":
                for oy in (0, 1):
                    for ox in (0, 1): g.p[2 * y + oy][2 * x + ox] = c
    g.outline(); return g

def coconut_impact(f):
    g = Grid(24, 24); c = 12
    if f == 0:
        g.ellipse(c, c, 3, 3, "fur_dark"); g.rect(c - 1, c - 3, c, c + 3, "skin"); g.set(c, c, "fx_white")
    else:
        rr = [0, 4, 7, 9, 10][f]
        for i in range(6):   # husk shards (2x2 chunks)
            a = math.radians(i * 60 + 15); x, y = c + math.cos(a) * rr, c + math.sin(a) * rr
            if f < 4 or i % 2 == 0:
                g.set(x, y, "fur_dark"); g.set(x + 1, y, "fur_dark"); g.set(x, y + 1, "fur")
        if f <= 3:   # milk splash: white drops between shards
            for i in range(6):
                a = math.radians(i * 60 + 45); r2 = rr - 2
                g.set(c + math.cos(a) * r2, c + math.sin(a) * r2, "foam")
            if f == 1: g.ellipse(c, c, 2, 2, "foam"); g.set(c, c, "fx_white")
    g.outline(); return g

def banana(g, cx, cy, ang):
    pts = []
    for t in range(-60, 61, 12):   # crescent arc, r=4 around an offset centre
        a = math.radians(t)
        for rr in (3.5, 4.5):
            pts.append((math.cos(a) * rr - 2, math.sin(a) * rr))
    for (x, y) in pts:
        rx, ry = rot(x, y, ang); g.set(cx + rx, cy + ry, "fx_bolt")
    for t in (-12, 0, 12):
        a = math.radians(t); rx, ry = rot(math.cos(a) * 4.5 - 2, math.sin(a) * 4.5, ang); g.set(cx + rx, cy + ry, "fx_white")
    for t in (-66, 66):
        a = math.radians(t); rx, ry = rot(math.cos(a) * 4 - 2, math.sin(a) * 4, ang); g.set(cx + rx, cy + ry, "fur_dark")

def banana_spin(i):
    g = Grid(16, 16); banana(g, 8, 8, math.radians(45 * i)); g.outline(); return g

def banana_trail(leg, d, f):
    g = Grid(16, 16); ux, uy = (round(v) for v in DIRVEC[d]); px, py = -uy, ux   # integer steps keep diagonals clean
    if leg == "out":
        for k in range(3, 8):
            if (k + f) % 2 == 0: g.set(8 - ux * k, 8 - uy * k, "fx_white")
            else: g.set(8 - ux * k, 8 - uy * k, "fx_bolt")
    else:   # chevrons ">" pointing along travel, spaced behind
        diag = ux != 0 and uy != 0
        for base in ((3, 6) if diag else (4, 7)):
            b = base + (f % 2)
            tipx, tipy = 8 - ux * (b - 1), 8 - uy * (b - 1)
            g.set(tipx, tipy, "fx_white")
            if diag:   # arrowhead corner: arms run back along x and along y
                g.set(tipx - ux, tipy, "fx_white"); g.set(tipx, tipy - uy, "fx_white")
                g.set(tipx - 2 * ux, tipy, "fx_bolt"); g.set(tipx, tipy - 2 * uy, "fx_bolt")
            else:
                for s in (-1, 1):
                    g.set(tipx - ux + px * s, tipy - uy + py * s, "fx_white")
                    g.set(tipx - 2 * ux + px * 2 * s, tipy - 2 * uy + py * 2 * s, "fx_bolt")
    g.outline(); return g

def banana_bounce(f):
    g = Grid(24, 24); c = 12
    r = [3, 6, 9, 10][f]
    for i in range(4):   # 4 short contact rays (cross)
        a = math.radians(i * 90 + 45)
        for k in range(2):
            if f < 3 or k == 0: g.set(c + math.cos(a) * (r - k), c + math.sin(a) * (r - k), "fx_white")
    if f <= 1: g.ellipse(c, c, 1 + f, 1 + f, "fx_bolt"); g.set(c, c, "fx_white")
    if f == 2:
        for i in range(4):
            a = math.radians(i * 90); g.set(c + math.cos(a) * 5, c + math.sin(a) * 5, "fx_bolt")
    g.outline(); return g

def build_v4():
    S = SPEC["abilities"]; j = lambda rel: os.path.join(OUT, rel)
    v = S["coconut_flight"]; sheet([[coconut_flight(d, f) for f in range(4)] for d in DIRS], *v["frame"]).save(j(v["file"]))   # AMEND-O 2x
    strip_sheet([coconut_impact2(f) for f in range(5)], *S["coconut_impact"]["frame"]).save(j(S["coconut_impact"]["file"]))
    strip_sheet([banana_spin(i) for i in range(8)], 16, 16).save(j(S["bananarang_spin"]["file"]))
    sheet([[banana_trail(leg, d, f) for f in range(3)] for leg in ("out", "ret") for d in DIRS], 16, 16).save(j(S["bananarang_trail"]["file"]))
    strip_sheet([banana_bounce(f) for f in range(4)], 24, 24).save(j(S["bananarang_bounce"]["file"]))

def build_v3():
    S = SPEC
    j = lambda rel: os.path.join(OUT, rel)
    mc = S["monkey_crouch"]
    for p in PLAYERS:
        pl = {"color": p["color"], "marker": p["marker"]}
        sheet([[monkey(v, "crouch", f, pl) for f in range(3)] for v in mc["rows"]], 32, 32).save(j(mc["file"].format(n=p["n"])))
    sw = S["abilities"]["slam_shockwave"]
    strip_sheet([slam_wave(f) for f in range(5)], 48, 48).save(j(sw["file"]))
    ic = S["abilities"]["icons"]
    sheet([[ability_icon(r, c) for c in ic["cols"]] for r in ic["rows"]], 18, 18).save(j(ic["file"]))

def build_v2():
    S = SPEC
    j = lambda rel: os.path.join(OUT, rel)
    strip_sheet([marker_overlay(p) for p in PLAYERS], 7, 7).save(j(S["hud"]["markers"]["file"]))
    hb = S["hud"]["hpbar"]
    strip_sheet([hp_track(), hp_fill("hp_green"), hp_fill("hp_yellow"), hp_fill("hp_red"), hp_pulse(0), hp_pulse(1)], 20, 5).save(j(hb["file"]))
    strip_sheet([digit(k) for k in S["hud"]["digits"]["cols"]], 5, 7).save(j(S["hud"]["digits"]["file"]))
    wt = S["status"]["water_tint"]
    sheet([[water_tint(v, f) for f in range(4)] for v in wt["rows"]], 32, 32).save(j(wt["file"]))
    P = S["props"]
    strip_sheet([rock(c) for c in P["rock"]["cols"]], 24, 28).save(j(P["rock"]["file"]))
    strip_sheet([trunk(c) for c in P["tree_trunk"]["cols"]], 20, 24).save(j(P["tree_trunk"]["file"]))
    strip_sheet([stump(c) for c in P["stump"]["cols"]], 16, 16).save(j(P["stump"]["file"]))
    strip_sheet([canopy(c) for c in P["canopy"]["cols"]], 64, 56).save(j(P["canopy"]["file"]))
    A = S["arena"]
    strip_sheet([rim(r) for r in A["rim_strip"]["rows"]], 64, 8, vertical=True).save(j(A["rim_strip"]["file"]))
    strip_sheet([ring_fx(r) for r in A["ring_fx"]["rows"]], 64, 12, vertical=True).save(j(A["ring_fx"]["file"]))
    strip_sheet([debris(f) for f in range(4)], 16, 16).save(j(A["debris"]["file"]))

if __name__ == "__main__":
    build(); build_v2(); build_v3(); build_v4()
    from roster import build_roster, build_roster_full; build_roster(); build_roster_full()
    from ui_kl import build_kl; build_kl()
    from variant_grass import build_grass; build_grass()
    from amend_o import build_o; build_o(); print("built")
