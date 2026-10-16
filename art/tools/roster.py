"""Amendment I roster: first-pass turnaround (front/back/side idle) per monkey, 40x44, anchor (20,38) = shadow centre."""
import os
from common import *

CX, FEET, AY = 20, 36, 38   # feet bottom row, anchor row (shadow centre)

def face(g, hx, hy, view, muz=2):
    if view == "front":
        g.ellipse(hx, hy + 2, muz + 1, muz, "skin")
        g.set(hx - 2, hy - 1, "outline"); g.set(hx + 2, hy - 1, "outline")
    elif view == "side_r":
        g.ellipse(hx + 3, hy + 1, muz, muz, "skin"); g.set(hx + 2, hy - 1, "outline")

def ears(g, hx, hy, rx, er, view, fur):
    if view == "side_r":
        g.ellipse(hx - 2, hy - 1, er, er, fur); g.set(hx - 2, hy - 1, "skin")
    else:
        for s in (-1, 1):
            g.ellipse(hx + s * (rx + er - 1), hy, er, er, fur)
            if view == "front": g.set(hx + s * (rx + er - 1), hy, "skin")

def legs(g, w, top, gap, c, view, bottom=FEET):
    if view == "side_r":
        g.rect(CX - w + 1, top, CX, bottom, c); g.rect(CX + 1, top, CX + w, bottom, c)
    else:
        g.rect(CX - gap - w + 1, top, CX - gap, bottom, c); g.rect(CX + gap, top, CX + gap + w - 1, bottom, c)

def tail(g, pts, c):
    for (x, y) in pts: g.set(x, y, c); g.set(x + 1, y, c)

def trap(g, y0, y1, w0, w1, c, dx=0):
    """Filled trapezoid: half-width w0 at y0 to w1 at y1."""
    for y in range(y0, y1 + 1):
        t = (y - y0) / max(1, y1 - y0); h = round(w0 + (w1 - w0) * t)
        for x in range(CX - h, CX + h + 1): g.set(x + dx, y, c)

def boulder(g, v, n):
    F, S, D, A = n + "_fur", n + "_fur_shade", n + "_dom", n + "_acc"
    side = v == "side_r"
    rx = 9 if side else 13
    legs(g, 3, 34, 6, F, v)                                    # stubby thick legs under the ball
    if v == "back": tail(g, [(20, 35), (23, 35), (25, 34), (27, 33)], S)
    if side: tail(g, [(10, 33), (8, 32), (7, 30)], S)
    g.ellipse(CX, 26, rx, 9, F)                                # big ball body (y17-35)
    g.ellipse(CX, 25, rx, 8, D)                                # red vest
    if v == "front": g.ellipse(CX, 28, 6, 5, A)                # exposed belly
    if side: g.ellipse(CX + 5, 28, 3, 5, A)
    hx = CX + (2 if side else 0)
    g.ellipse(hx, 15, 4, 4, F); face(g, hx, 15, v, 1)          # small head sunk on top
    if side: g.ellipse(hx - 2, 14, 1, 1, F)
    else:
        for sx in (-1, 1): g.ellipse(hx + sx * 5, 15, 1, 1, F)
    return 11

def brutus(g, v, n):
    F, S, D, A = n + "_fur", n + "_fur_shade", n + "_dom", n + "_acc"
    side = v == "side_r"
    legs(g, 3, 29, 3, S, v)
    if v == "back": tail(g, [(20, 30), (22, 29), (23, 27)], S)
    if side: tail(g, [(14, 29), (12, 28), (11, 26)], S)
    if side:
        trap(g, 14, 29, 5, 3, F); g.rect(CX - 3, 19, CX + 3, 29, D)
        g.rect(CX + 3, 16, CX + 5, 22, F); g.ellipse(CX + 8, 22, 4, 4, A)   # fist punched forward
    else:
        trap(g, 14, 29, 12, 5, F)                              # V torso: very broad shoulders, narrow waist
        trap(g, 19, 29, 7, 5, D)                               # singlet
        g.rect(CX - 7, 15, CX - 6, 19, D); g.rect(CX + 6, 15, CX + 7, 19, D)
        for sx in (-1, 1):
            g.rect(CX + sx * 13 - 1, 15, CX + sx * 13, 22, F)  # arms drop from shoulder tips
            g.ellipse(CX + sx * 14, 25, 3, 3, A)               # oversized fists out wide
    hx = CX + (1 if side else 0)
    g.ellipse(hx, 10, 3, 3, F); face(g, hx, 10, v, 1)          # small head up high
    if side: g.set(hx - 3, 9, F)
    else:
        for sx in (-1, 1): g.set(hx + sx * 4, 10, F)
    return 6

def tuck(g, v, n):
    F, S, D, A = n + "_fur", n + "_fur_shade", n + "_dom", n + "_acc"
    side = v == "side_r"
    w = 11 if side else 14
    if side:   # side: square block on two legs set at its front and back edges
        g.rect(CX - w, 31, CX - w + 2, FEET, F); g.rect(CX + w - 2, 31, CX + w, FEET, F)
    else:
        legs(g, 3, 31, 11, F, v)              # legs at the far corners
    if v == "back": tail(g, [(20, 33), (22, 33), (24, 32)], S)
    if side: tail(g, [(10, 32), (8, 31), (7, 29)], S)
    g.rect(CX - w, 22, CX + w, 31, D)                          # very wide, flat, square tunic
    if not side:
        for i in range(-w, w + 1):
            y = 22 + (i + w) * 6 // (2 * w)
            for t in range(3): g.set(CX + i, y + t, A)
    else:
        g.rect(CX - w, 25, CX + w, 27, A)
    if not side:
        for sx in (-1, 1): g.rect(CX + sx * (w + 1), 23, CX + sx * (w + 2), 27, F)   # stubby arms at the tunic edge
    hx = CX + (1 if side else 0)
    if not side: ears(g, hx, 17, 5, 2, v, F)
    g.ellipse(hx, 18 if side else 17, 4 if side else 5, 3 if side else 4, F); face(g, hx, 18 if side else 17, v, 1)          # round golden head straight on the square shoulders
    return 12

def patch(g, v, n):
    F, S, D, A = n + "_fur", n + "_fur_shade", n + "_dom", n + "_acc"
    side = v == "side_r"
    legs(g, 3, 32, 4, F, v)
    if v == "back": tail(g, [(20, 33), (22, 32), (23, 30)], S)
    if side:
        tail(g, [(11, 32), (9, 31), (8, 29)], S)
        for y in range(16, 33):                                # poncho leans forward (hunch)
            off = (32 - y) // 3
            for x in range(CX - 6 + off, CX + 4 + off): g.set(x, y, D)
        hx, hy = CX + 10, 20                                   # head pushed far forward and low
    else:
        trap(g, 17, 32, 6, 11, D)                              # blocky bell poncho
        hx, hy = CX, 19
    g.ellipse(hx, hy, 4, 4, F)
    g.rect(hx - 4, hy - 5, hx + 4, hy - 3, A)                  # white head wrap
    if side: g.rect(hx - 7, hy - 5, hx - 5, hy - 4, A)
    face(g, hx, hy, v, 1)
    return 14

def cinder(g, v, n):
    F, S, D, A = n + "_fur", n + "_fur_shade", n + "_dom", n + "_acc"
    side = v == "side_r"
    legs(g, 2, 31, 2, A, v)                                    # cream trousers
    if v == "back": tail(g, [(20, 31), (22, 30), (23, 28)], S)
    if side: tail(g, [(15, 30), (13, 29), (12, 27)], S)
    w = 3 if side else 4
    g.rect(CX - w, 15, CX + w, 31, D)                          # long narrow coat
    if v == "front": g.rect(CX, 16, CX, 30, F)
    if side:
        g.rect(CX + 3, 17, CX + 9, 18, F); g.rect(CX + 9, 14, CX + 13, 19, S)   # arm forward, big hand raised
    else:
        for sx in (-1, 1):
            g.rect(min(CX + sx * 5, CX + sx * 11), 17, max(CX + sx * 5, CX + sx * 11), 18, F)   # arms straight out
            g.rect(CX + sx * 13 - 2, 13, CX + sx * 13 + 2, 19, S)                               # large raised hands
    hx = CX + (1 if side else 0)
    g.ellipse(hx, 10, 4, 4, F); face(g, hx, 10, v, 1)
    if side: g.set(hx - 4, 9, F)
    else:
        for sx in (-1, 1): g.set(hx + sx * 5, 10, F)
    return 6

def sage(g, v, n):
    F, S, D, A = n + "_fur", n + "_fur_shade", n + "_dom", n + "_acc"
    side = v == "side_r"
    hw = 7 if side else 10
    for y in range(8, FEET + 1):                               # triangular robe + hood, apex up
        t = (y - 8) / (FEET - 8); half = max(1, round(t * hw))
        for x in range(CX - half, CX + half + 1): g.set(x, y, D)
    for y in range(2, 8):                                      # large pointed hood tip
        half = (y - 2) // 2
        for x in range(CX - half, CX + half + 1): g.set(x + (-(8 - y) // 3 if side else 0), y, D)
    g.rect(CX - hw + 3, 26, CX + hw - 3, 26, A)                # rope belt
    if v != "back":
        hx = CX + (2 if side else 0)
        g.ellipse(hx, 14, 3, 3, F)                             # grey face in the hood
        if v == "front": g.set(hx - 1, 13, "outline"); g.set(hx + 1, 13, "outline"); g.set(hx, 15, "skin")
        else: g.set(hx + 1, 13, "outline"); g.set(hx + 2, 15, "skin")
    g.rect(CX - 3, FEET, CX - 2, FEET, S); g.rect(CX + 2, FEET, CX + 3, FEET, S)
    return 1

def flick(g, v, n):
    F, S, D, A = n + "_fur", n + "_fur_shade", n + "_dom", n + "_acc"
    side = v == "side_r"
    legs(g, 1, 26, 3 if not side else 1, F, v)                 # long stick legs
    if v == "back": tail(g, [(20, 27), (22, 26), (24, 24), (24, 22)], S)
    if side: tail(g, [(15, 27), (13, 26), (12, 24)], S)
    if side:
        g.rect(CX - 4, 15, CX + 4, 25, D); g.rect(CX + 3, 16, CX + 6, 26, D); g.set(CX + 5, 26, A)
        g.rect(CX - 2, 15, CX + 2, 15, A)
    else:
        trap(g, 15, 25, 6, 9, D)                               # oversized jacket, flared
        for sx in (-1, 1):
            for y in range(16, 27): g.set(CX + sx * (10 + (y - 16) // 4), y, D)   # sleeves flare out
            g.set(CX + sx * 12, 27, A)
        g.rect(CX - 3, 15, CX + 3, 15, A)
    hx = CX + (1 if side else 0)
    g.ellipse(hx, 10, 4, 3, F)
    for dx, h in ((-4, 4), (-1, 7), (2, 7), (5, 4)):           # pointed fur crown
        for k in range(h): g.set(hx + dx + (-k // 3 if side else 0), 8 - k, F)
    face(g, hx, 10, v, 1)
    return 1

def kip(g, v, n):
    F, S, D, A = n + "_fur", n + "_fur_shade", n + "_dom", n + "_acc"
    side = v == "side_r"
    legs(g, 1, 33, 2, F, v)                                    # thin limbs
    if v == "back": tail(g, [(20, 33), (22, 32), (23, 30), (22, 28)], S)
    if side: tail(g, [(15, 32), (13, 31), (12, 29)], S)
    g.ellipse(CX, 30, 3 if side else 4, 3, F)
    g.rect(CX - (3 if side else 4), 31, CX + (3 if side else 4), 33, D)   # blue shorts
    hx = CX + (1 if side else 0); hy = 22
    if side: g.ellipse(hx - 2, hy - 1, 3, 3, F); g.set(hx - 2, hy - 1, "skin")
    else:
        for s in (-1, 1): g.ellipse(hx + s * 7, hy - 1, 3, 3, F); g.set(hx + s * 7, hy - 1, "skin")   # large ears
    g.ellipse(hx, hy, 4, 4, F)
    g.rect(CX - 4, 27, CX + 4, 28, A)                          # long scarf: neck wrap
    if v == "front": g.rect(CX + 3, 28, CX + 4, 34, A)         # hanging end
    elif v == "back": g.rect(CX - 4, 28, CX - 3, 33, A)
    else:
        for i in range(8): g.set(CX - 4 - i, 27 + i // 3, A); g.set(CX - 4 - i, 28 + i // 3, A)   # trails behind
    face(g, hx, hy, v, 1)
    return 14

DRAW = {"boulder": boulder, "brutus": brutus, "tuck": tuck, "patch": patch, "cinder": cinder, "sage": sage, "flick": flick, "kip": kip}

def roster_frame(name, view, r):
    g = Grid(40, 44)
    top = DRAW[name](g, view, name)
    g.outline()
    g.ellipse(CX, AY, r - 0.5, 2, "shadow", only_empty=True)   # outer pixel centres within r   # footprint = hitbox r
    return g, top

def build_roster():
    rs = SPEC["roster"]; tops = {}
    os.makedirs(os.path.join(ART, "sprites", "roster"), exist_ok=True)
    for name, r in rs["characters"].items():
        frames = []
        for v in ("front", "back", "side_r"):
            g, top = roster_frame(name, v, r); frames.append(g)
            if v == "front":
                ys = [y for y in range(44) if any(g.p[y][x] not in (None, "shadow") for x in range(40))]
                tops[name] = ys[0]
        sheet([frames], 40, 44).save(os.path.join(ART, rs["turnaround"]["file"].format(name=name)))
    return tops

if __name__ == "__main__":
    print(build_roster())


# ======================= full sheets (pass 3, 2026-10-16) =======================
def pose(name, view):
    g = Grid(40, 44); DRAW[name](g, view, name); return g

def _move(g, fn):
    """Return a new grid with every pixel moved by fn(x, y) -> (x, y) or None."""
    out = Grid(g.w, g.h)
    for y in range(g.h):
        for x in range(g.w):
            c = g.p[y][x]
            if c is None: continue
            t = fn(x, y)
            if t: out.set(t[0], t[1], c)
    return out

def anim_frame(name, view, anim, f, r):
    g = pose(name, view)
    shadow = True
    if anim == "idle":
        b = f % 2   # breathe: upper body (above the leg rows) drops 1 px
        g = _move(g, lambda x, y: (x, y + b) if y < FEET - 3 else (x, y))
    elif anim == "run":
        lift = [-1, 0, 1, 0][f]   # -1: left/back leg lifted, +1: right/front leg lifted
        bob = -(f % 2)
        strong = name in ("boulder", "flick", "kip")   # pass 4: stride + arm swing
        xs0 = [x for y in range(44) for x in range(40) if g.p[y][x] is not None]
        half = max(CX - min(xs0), max(xs0) - CX) if xs0 else 1
        def mv(x, y):
            if y >= FEET - 2 and lift and ((x < CX) == (lift < 0)):
                if y >= FEET - 1: return (x + (lift if strong else 0), y - (3 if strong else 2))
                return (x, y)
            if strong and FEET - 16 <= y < FEET - 3 and abs(x - CX) >= 0.6 * half:
                side = -1 if x < CX else 1
                sw = [1, 0, -1, 0][f] * side          # arms swing opposite to the legs
                return (x + (sw if name != "boulder" else 0), y + bob - 2 * sw)
            return (x, y + bob)
        g = _move(g, mv)
    elif anim == "splash":
        sink = [2, 6, 12, 44][f]
        g = _move(g, lambda x, y: (x, y + sink))
        wl = AY - 2
        for y in range(wl, 44):
            for x in range(40): g.p[y][x] = None
        g.outline()
        for y in range(wl, 44):
            for x in range(40): g.p[y][x] = None
        rx = r + 1 + 2 * f
        for x in range(40):
            for y in range(wl - 2, 44):
                d = ((x - CX) / (rx + .5)) ** 2 + ((y - (AY - 1)) / 2.5) ** 2
                if 0.55 <= d <= 1.0 and (g.p[y][x] is None or y >= wl): g.p[y][x] = "foam"
        for i, (x, y) in enumerate([(CX - int(r) - 4, AY - 8), (CX + int(r) + 4, AY - 9), (CX - int(r), AY - 12), (CX + int(r), AY - 13)]):
            if i < 4 - abs(f - 1): g.set(x, y - f, "foam"); g.set(x, y - f + 1, "fx_white")
        return g
    elif anim == "crouch":
        d = [2, 4, 4][f]
        xs = [x for y in range(44) for x in range(40) if g.p[y][x] is not None]
        half = max(CX - min(xs), max(xs) - CX)
        sx = min([1.0, 1.15, 1.25][f], 18.0 / half) if half else 1.0   # stay inside the 40-px frame (outline included)
        sq = {"sage": [1, .78, .62], "boulder": [1, .8, .6], "patch": [1, .8, .6]}.get(name)
        if sq and f:   # pass 4: vertical squash toward the feet so the outline clearly changes
            base = FEET - 3
            g = _move(g, lambda x, y: (round(CX + (x - CX) * sx), round(base - (base - y) * sq[f]) + 1) if y < base else (x, y))
            for x in range(40):   # fill vertical gaps
                for y in range(1, 43):
                    if g.p[y][x] is None and g.p[y - 1][x] is not None and g.p[y + 1][x] is not None: g.p[y][x] = g.p[y - 1][x]
        else:
            g = _move(g, lambda x, y: (round(CX + (x - CX) * sx), y + d) if y < FEET - 3 else (x, y))
        # fill horizontal gaps created by the stretch
        for y in range(44):
            row = g.p[y]
            for x in range(1, 39):
                if row[x] is None and row[x - 1] is not None and row[x + 1] is not None and row[x - 1] == row[x + 1]: row[x] = row[x - 1]
        if f == 2:
            top = min(y for y in range(44) if any(g.p[y]))
            for (x, yy) in [(CX - 6, top - 1), (CX + 6, top - 1), (CX, top - 2)]:
                if g.get(x, yy) is None: g.set(x, yy, "fx_white")
    g.outline()
    if shadow:
        g.ellipse(CX, AY, r - 0.5 + (1 if anim == "crouch" and f else 0), 2, "shadow", only_empty=True)
        if anim == "crouch" and f >= 1:
            for x in (CX - int(r) - 3, CX - int(r) - 2, CX + int(r) + 2, CX + int(r) + 3):
                if g.get(x, AY) is None: g.set(x, AY, "fx_slam")
    return g

def water_tint_frame(name, view, f, r):
    base = anim_frame(name, view, "idle", f % 2, r)
    g = Grid(40, 44)
    body = [(x, y) for y in range(44) for x in range(40) if base.p[y][x] not in (None, "shadow", "outline", "fx_slam")]
    top = min(y for _, y in body)
    for (x, y) in body:
        wl = AY - 14 - (f % 2)
        if y == wl or y == wl + 1 and (x + f) % 2 == 0: g.p[y][x] = "foam"      # bright waterline
        elif y > wl + 1: g.p[y][x] = "water_deep" if y >= AY - 8 or (x + y + f) % 2 == 0 else "water"
    xs = [x for x, _ in body]; l, rr = min(xs), max(xs)
    for i, (x, y) in enumerate([(l - 2, top + 4), (rr + 2, top + 2), (l, top - 1), (rr, top - 3)]):
        yy = y - f
        if (i + f) % 4 != 3: g.set(x, yy, "foam"); g.set(x + 1, yy, "foam"); g.set(x, yy - 1, "fx_white")
    for x in range(l - 1, rr + 2):   # foam lip either side of the body at the waterline
        if g.get(x, AY - 14 - (f % 2)) is None and (x <= l or x >= rr) : g.set(x, AY - 14 - (f % 2), "foam")
    side = [(l - 1, AY - 12), (rr + 1, AY - 12)][f % 2]
    for k in range(3): g.set(side[0] + (k if f % 2 else -k), side[1] - k, "hp_pulse")
    return g

def ring_frame(r, color):
    g = Grid(24, 10); cx, cy = 12, 5
    for y in range(10):
        for x in range(24):
            o = ((x - cx) / (r + 1.5)) ** 2 + ((y - cy) / 3.5) ** 2
            i = ((x - cx) / (r + 0.5)) ** 2 + ((y - cy) / 2.5) ** 2
            if o <= 1.0 and i > 1.0: g.p[y][x] = color
    g.outline(); return g

def build_roster_full():
    rs = SPEC["roster"]; j = lambda rel: os.path.join(ART, rel)
    for name, r in rs["characters"].items():
        sh = rs["sheet"]
        rows = [[anim_frame(name, v, c.rsplit("_", 1)[0], int(c.rsplit("_", 1)[1]), r) for c in sh["cols"]] for v in sh["rows"]]
        sheet(rows, 40, 44).save(j(sh["file"].format(name=name)))
        cr = rs["crouch"]
        sheet([[anim_frame(name, v, "crouch", f, r) for f in range(3)] for v in cr["rows"]], 40, 44).save(j(cr["file"].format(name=name)))
        wt = rs["water_tint"]
        sheet([[water_tint_frame(name, v, f, r) for f in range(4)] for v in wt["rows"]], 40, 44).save(j(wt["file"].format(name=name)))
    rg = rs["rings"]
    sheet([[ring_frame(r, p["color"]) for p in PLAYERS] for r in rs["characters"].values()], 24, 10).save(j(rg["file"]))
