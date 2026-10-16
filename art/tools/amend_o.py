"""AMEND-O (BINDING 2026-10-16) art: Lightning line, Coconut Bomb FX, blast crater decal, D-pick toggle, elongated mud shape reference.
2x coconut + lightning HUD icon live in gen_art.py. Palette-locked, 1 px outline, no alpha (fades by pixel removal)."""
import math, os, random
from common import Grid, sheet, SPEC, ART
from gen_art import rot

BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

# ---------- Lightning line (G2-AC65, moved from B G3-AC16) ----------
ZIG = [0, -1, -2, -3, -2, -1, 0, 1, 2, 3, 2, 1, 0, -1, 0, 0]   # tileable: centre at x=0 and x=15
def lightning_seg(f):
    g = Grid(16, 11); ph = [0, 5, 10][f]
    zig = [ZIG[(x + ph) % 15] if 0 < x < 15 else 0 for x in range(16)]
    for x in range(16):
        y = 5 + zig[x]
        y = max(2, min(8, y))
        g.set(x, y - 1, "fx_bolt"); g.set(x, y + 1, "fx_bolt")
        if x > 0:   # connect vertical steps
            yp = max(2, min(8, 5 + zig[x - 1]))
            for yy in range(min(y, yp), max(y, yp) + 1): g.set(x, yy - 1, "fx_bolt"); g.set(x, yy + 1, "fx_bolt")
    for x in range(16):
        y = max(2, min(8, 5 + zig[x])); g.set(x, y, "fx_white")
        if x > 0:
            yp = max(2, min(8, 5 + zig[x - 1]))
            for yy in range(min(y, yp), max(y, yp) + 1): g.set(x, yy, "fx_white")
    g.outline(); return g

# ---------- Coconut Bomb (G2-AC65) ----------
R_BLAST = 21
def _rng(): return random.Random(20261016)
_R = _rng()
SHARDS = [(math.radians(i * 36 + _R.uniform(-12, 12)), _R.uniform(0.85, 1.0), i % 3) for i in range(10)]
MILK = [math.radians(-150 + i * 24) for i in range(6)]   # crown arc (upper half, viewer-facing)

def bomb_frame(fi):
    t = 2 * fi; g = Grid(48, 48); c = 24
    # dust ring (ticks 4-30): grows r 6 -> 21, dashes thin out from t18
    if 4 <= t <= 30:
        rr = 6 + (R_BLAST - 1 - 6) * (t - 4) / 26.0
        keep = 1.0 if t < 18 else max(0.2, 1 - (t - 16) / 16.0)
        for i in range(160):
            a = 2 * math.pi * i / 160
            if (i * 7 % 16) / 16.0 >= keep: continue
            for dr in (0, -1):
                g.set(c + math.cos(a) * (rr + dr), c + math.sin(a) * (rr + dr) * 0.92, "sand")
    # milk splash (ticks 0-20): crown drops arc out + centre splat
    if 2 <= t <= 20:
        k = t / 20.0; rm = 3 + 11 * k
        for a in MILK:
            x, y = c + math.cos(a) * rm, c + math.sin(a) * rm - 6 * math.sin(math.pi * k) + 3 * k
            g.set(x, y, "fx_white"); g.set(x + 1, y, "foam"); g.set(x, y + 1, "foam")
        sr = 2 + (3 if t >= 8 else t // 3)
        for y in range(-sr, sr + 1):
            for x in range(-sr - 1, sr + 2):
                if (x / (sr + 1.5)) ** 2 + (y / (sr + .5)) ** 2 <= 1 and (x * 3 + y * 5) % 7: g.set(c + x, c + y, "foam")
        g.set(c, c, "fx_white")
    # husk shards (ticks 0-20)
    if t <= 20:
        k = 1 - (1 - t / 20.0) ** 2
        for a, sp, sh in SHARDS:
            rr = 3 + 17 * k * sp; x, y = int(round(c + math.cos(a) * rr)), int(round(c + math.sin(a) * rr))
            pat = [[(0, 0), (1, 0), (0, 1)], [(0, 0), (1, 0), (1, 1)], [(0, 0), (0, 1), (1, 1)]][(sh + fi) % 3]   # tumble
            for j, (ox, oy) in enumerate(pat): g.set(x + ox, y + oy, "wood_dark" if j else "fur_dark")
            if t >= 18 and sh == 0: continue
    # flash (ticks 0-3): r 21 = blast radius, drawn on top
    if t <= 2:
        for y in range(48):
            for x in range(48):
                d = math.hypot(x - c, y - c)
                if d <= R_BLAST - 0.5: g.p[y][x] = ("fx_white" if (d < R_BLAST - 4 if t == 0 else d < 9) else "fx_bolt")
    g.outline(); return g

# ---------- crater decal (G2-AC66) ----------
def crater_full(row):
    g = Grid(32, 32); c = 15.5; rnd = random.Random(7 if row == "ground" else 11)
    for y in range(32):
        for x in range(32):
            dx, dy = x - c, (y - c) * 1.12; d = math.hypot(dx, dy); a = math.atan2(dy, dx)
            wob = 1.2 * math.sin(3 * a + 0.7) + 0.8 * math.sin(5 * a)
            if row == "ground":
                if d < 6 + wob * .5: g.p[y][x] = "earth_dark"
                elif d < 9 + wob: g.p[y][x] = "earth" if (x + y) % 4 else "earth_dark"
                elif d < 12.5 + wob and ((x * 3 + y) % 3 or d < 11): g.p[y][x] = "grass_dry"
            else:   # mud: dark splash
                if d < 7 + wob: g.p[y][x] = "outline" if d < 4 else "mud_dark"
                elif d < 13 + 2 * wob and (math.sin(7 * a) > 0.1 or d < 9.5): g.p[y][x] = "mud_dark"
    for i in range(9):   # milk stain specks
        a = rnd.uniform(0, 2 * math.pi); rr = rnd.uniform(3, 10)
        x, y = int(c + math.cos(a) * rr), int(c + math.sin(a) * rr)
        g.set(x, y, "foam");
        if i % 3 == 0: g.set(x + 1, y, "foam")
    g.set(14, 14, "fx_white"); g.set(16, 15, "foam")
    return g

def crater(row, stage):
    g = crater_full(row); keep = (6 - stage) / 6.0
    for y in range(32):
        for x in range(32):
            if g.p[y][x] is not None and (BAYER[y % 4][x % 4] + 0.5) / 16.0 > keep: g.p[y][x] = None
    return g   # no outline: decal sits flat on the ground (outline would pop the fade)

# ---------- D-pick toggle (G2-AC61) ----------
BOLT9 = ["....##", "...##.", "..##..", ".#####", "...##.", "..##..", ".##...", ".#....", "#....."]
BAN9 = ["......#", ".....##", "#....##", "##...##", ".##.##.", "..###..", "......."]
def _icon(g, x0, y0, pat, col, core=None):
    for r, row in enumerate(pat):
        for cc, ch in enumerate(row):
            if ch == "#": g.set(x0 + cc, y0 + r, col)

def toggle(state):
    g = Grid(100, 14); lk = state.endswith("_locked"); sel = state.split("_")[0]
    g.rect(0, 0, 99, 13, "outline"); g.rect(1, 1, 98, 12, "hp_empty")
    for name, (tx, ty, tw, th) in (("lightning", (1, 1, 13, 12)), ("bananarang", (86, 1, 13, 12))):
        lit = state != "disabled" and sel == name
        g.rect(tx, ty, tx + tw - 1, ty + th - 1, "outline")
        if lit:
            g.rect(tx + 1, ty + 1, tx + tw - 2, ty + th - 2, "water")
            if not lk:
                for i in range(tw):
                    g.set(tx + i, ty, "fx_white"); g.set(tx + i, ty + th - 1, "fx_white")
                for i in range(th):
                    g.set(tx, ty + i, "fx_white"); g.set(tx + tw - 1, ty + i, "fx_white")
        else:
            for yy in range(ty + 1, ty + th - 1):
                for xx in range(tx + 1, tx + tw - 1):
                    if (xx + yy) % 2 == 0: g.set(xx, yy, "shadow")
        if lit or not lk:
            col = ("fx_bolt" if lit else "rock") if name == "lightning" else ("fx_bolt" if lit else "rock")
            if name == "lightning": _icon(g, tx + 4, ty + 2, BOLT9, col)
            else: _icon(g, tx + 3, ty + 3, BAN9, col)
    if lk:   # locked: small check mark right of the label box
        for (x, y) in [(80, 7), (81, 8), (82, 9), (83, 8), (84, 7), (85, 6)]: g.set(x, y, "fx_shield")
    return g

# ---------- elongated mud (AMEND-O Q-O11) ----------
MUD_MAX_TRIES = 64
def _mud_try(rng):
    n = rng.choice([3, 4, 5]); r = [rng.uniform(12.5, 20)]
    for _ in range(n - 1): r.append(r[-1] * rng.uniform(0.70, 0.85))
    offs = [(r[i] + r[i + 1]) * 0.55 for i in range(n - 1)]; jit = [rng.uniform(-0.15, 0.15) * r[i] for i in range(n - 1)]
    L = sum(offs) + r[0] + r[-1]
    if not 60 <= L <= 80:
        tgt = 60 if L < 60 else 80; s = (tgt - r[0] - r[-1]) / sum(offs); offs = [o * s for o in offs]
    offs = [min(o, 0.9 * (r[i] + r[i + 1])) for i, o in enumerate(offs)]   # PM ruling 2026-10-16: cap keeps neighbours overlapping
    L = sum(offs) + r[0] + r[-1]; rotn = rng.uniform(0, 2 * math.pi)
    pts = [(0.0, 0.0)]
    for o, j in zip(offs, jit): pts.append((pts[-1][0] + o, pts[-1][1] + j))
    mid = (-r[0] + pts[-1][0] + r[-1]) / 2.0
    return [(*rot(x - mid, y, rotn), rr) for (x, y), rr in zip(pts, r)], L, rotn

def mud_shape(seed, stats=None):
    """Q-O11 + PM ruling (2026-10-16): offsets capped at 0.9 x (r_prev + r_next); a shape that is split or shorter than 60 WU
    after the cap is re-rolled with the next draws of the same seed stream (random.Random(seed)), up to MUD_MAX_TRIES."""
    rng = random.Random(seed)
    for k in range(MUD_MAX_TRIES):
        circ, L, rotn = _mud_try(rng)
        if 60 - 1e-9 <= L <= 80 + 1e-9 and connected(circ):
            if stats is not None: stats.append(k)
            return circ, L, rotn
    raise RuntimeError(f"mud seed {seed}: no valid shape in {MUD_MAX_TRIES} tries")

def extent_length(circ, rotn):
    ux, uy = math.cos(rotn), math.sin(rotn); p = [(x * ux + y * uy, r) for x, y, r in circ]
    return max(a + r for a, r in p) - min(a - r for a, r in p)

def connected(circles):
    n = len(circles); seen = {0}; st = [0]
    while st:
        i = st.pop()
        for j in range(n):
            if j not in seen and math.hypot(circles[i][0] - circles[j][0], circles[i][1] - circles[j][1]) < circles[i][2] + circles[j][2]: seen.add(j); st.append(j)
    return len(seen) == n

def inside(circles, x, y): return any((x - cx) ** 2 + (y - cy) ** 2 <= cr * cr for cx, cy, cr in circles)

# ---------- Teleport depart / arrive (G3-AC16, AMEND-B; Gate 3 per AMEND-O) ----------
def teleport(kind, f):
    """32x32, pivot (16,22) = monkey ground point. depart = ring of 8 dashes closing in + vertical slit rising (vanish);
    arrive = 4-point star burst + flat ground ring opening out (appear). Distinct by shape and motion direction."""
    g = Grid(32, 32); cx, cy = 16, 22
    if kind == "depart":
        rr = [12, 10, 7, 5, 3, 1][f]
        for i in range(8):
            a = math.radians(i * 45 + f * 15)
            for k in range(2): g.set(cx + math.cos(a) * (rr + k * .9), cy - 8 + math.sin(a) * (rr + k * .9), "fx_shield")
        top = [6, 4, 2, 0, 0, 0][f]; bot = [2, 0, -4, -8, -14, -20][f] + cy
        for y in range(max(0, top), min(32, int(bot) + 1)):
            g.set(cx, y, "fx_white")
            if f < 3: g.set(cx - 1, y, "fx_shield"); g.set(cx + 1, y, "fx_shield")
        if f >= 3:
            for k in range(3): g.set(cx + (k - 1) * 4, (f - 3) * 3 + 2 + k * 2, "fx_white")
    else:
        L = [3, 7, 10, 8, 5, 0][f]
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            for k in range(L): g.set(cx + dx * k, cy - 8 + dy * k, "fx_white" if k < L - 2 else "fx_shield")
        er = [0, 3, 6, 9, 11, 13][f]
        if er:
            for i in range(64):
                a = 2 * math.pi * i / 64
                if f < 5 or i % 2: g.set(cx + math.cos(a) * er, cy + math.sin(a) * er * 0.45, "fx_shield")
    g.outline(); return g

def build_o():
    A = SPEC["abilities"]; u = SPEC["ui"]; j = lambda rel: os.path.join(ART, rel)
    sheet([[lightning_seg(f)] for f in range(3)], 16, 11).save(j(A["lightning_line"]["file"]))
    sheet([[bomb_frame(f) for f in range(16)]], 48, 48).save(j(A["coconut_bomb"]["file"]))
    cr = A["coconut_bomb_crater"]; sheet([[crater(r, s) for s in range(6)] for r in cr["rows"]], 32, 32).save(j(cr["file"]))
    tp = A["teleport"]; sheet([[teleport(k, f) for f in range(6)] for k in tp["rows"]], 32, 32).save(j(tp["file"]))
    t = u["d_pick_toggle"]; sheet([[toggle(s)] for s in t["rows"]], 100, 14).save(j(t["file"]))
