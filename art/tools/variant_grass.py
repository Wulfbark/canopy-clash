"""AMEND-N (binding 2026-10-16): live grass-island terrain = tiles / rim strip (no seams) / ring fx / clod debris + floor & mud sheets.
Writes the live files under art/sprites/. The superseded plank versions are regenerated into art/superseded/planks/sprites/ (not loaded) for comparison."""
import os, json, shutil
from common import Grid, sheet, SPEC, ART
from gen_art import tiles as live_tiles
OUT = ART
SUP = os.path.join(ART, "superseded", "planks")

def grass_fill(g, y0=0):
    for y in range(y0, 16):
        for x in range(16): g.p[y][x] = "grass"
    for (x, y) in [(2, 2), (9, 1), (13, 6), (5, 8), (11, 11), (1, 13), (7, 14)]:   # tufts (V shapes)
        if y >= y0: g.set(x, y, "grass_shade"); g.set(x + 1, y - 1 if y - 1 >= y0 else y, "grass_shade")
    for (x, y) in [(4, 5), (14, 13)]:
        if y >= y0: g.set(x, y, "moss")

NFLOOR = 6
def floor_variant(k):
    """16x16 grass floor variant k (0..5): base shade + scattered blades + light dirt specks; deterministic per k. Shades limited to grass_shade/grass/grass_light (+dirt_light specks) so Patch/Sage keep >= 40 luma."""
    base = "grass"   # same base everywhere so tile borders never show; variety comes from blades, clumps and specks
    g = Grid(16, 16)
    for y in range(16):
        for x in range(16): g.p[y][x] = base
    h = lambda i: (i * 2654435761 + k * 40503) & 0xffffffff
    for i in range(2 + k % 3):   # soft clumps (light or shade), wrapped so they cross tile borders invisibly
        v = h(50 + i); cx, cy = v % 16, (v >> 8) % 16; cc = "grass_light" if (v >> 16) & 1 else "grass_shade"
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                if dx * dx + dy * dy <= 4 and ((dx + dy + k) % 2 == 0 or dx * dx + dy * dy <= 1): g.p[(cy + dy) % 16][(cx + dx) % 16] = cc
    for i in range(14):
        v = h(i); x, y = v % 16, (v >> 8) % 16
        c = ("grass_shade" if base != "grass_shade" else "grass") if i % 3 else ("grass_light" if base != "grass_light" else "grass")
        g.p[y][x] = c; g.p[(y + 15) % 16][(x + 1) % 16] = c          # 2-px blade (wraps: tileable)
    for i in range(3 + k % 2):
        v = h(100 + i); g.p[(v >> 4) % 16][(v >> 12) % 16] = "dirt_light"
    return g

def mud_tile(kind):
    """mud_fill_0/1 tileable; mud_edge_n: grass at top (rows 0-3) -> dark lip -> mud (rotate/flip for other sides); corner_out_ne, corner_in_ne; blob = 16x16 small standalone patch."""
    g = Grid(16, 16)
    def fill(ph):
        for y in range(16):
            for x in range(16):
                g.p[y][x] = "mud"
                if (x * 5 + y * 3 + ph * 7) % 17 == 0: g.p[y][x] = "mud_dark"
                if (x * 7 + y * 11 + ph * 3) % 23 == 0: g.p[y][x] = "mud_light"
        for x in range(16):                                    # ruts
            g.p[(5 + ph * 6 + (x // 5)) % 16][x] = "mud_dark" if x % 4 else "mud"
    if kind in ("fill_0", "fill_1"): fill(int(kind[-1])); return g
    fill(0)
    def grass_at(x, y): g.p[y][x] = "grass" if (x + y) % 5 else "grass_shade"
    for y in range(16):
        for x in range(16):
            if kind == "edge_n": d = y - 4
            elif kind == "corner_out_ne": d = min(y - 4, 11 - x)
            elif kind == "corner_in_ne": d = max(y - 4, 11 - x)
            else: d = 6.5 - ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** .5          # blob
            if d < 0: grass_at(x, y)
            elif d < 1: g.p[y][x] = "mud_dark"                               # lip
    return g

MUD_COLS = ["fill_0", "fill_1", "edge_n", "corner_out_ne", "corner_in_ne", "blob"]

def tiles():
    out = []
    out.append(floor_variant(0))
    g = floor_variant(0)
    for x in range(16):   # island shore (north): sand beach, dirt line, then grass
        g.p[0][x] = "sand"; g.p[1][x] = "sand"; g.p[2][x] = "sand" if x % 5 else "dirt_light"; g.p[3][x] = "dirt_light" if x % 3 else "sand"
    out.append(g)
    live = live_tiles()   # water tiles identical to live (crop from the live generator output)
    return sheet([out], 16, 16), live

def rim(kind):
    """Island shore rim. NOTE (owner AMEND-N ext): concentric seam lines are not drawn; the `seam` row must still exist for the live layout, so it is pixel-identical to rim_intact and the engine must stop sampling it (spec floor.seams_drawn = false)."""
    if kind == "seam": kind = "rim_intact"
    g = Grid(64, 8)
    for y in range(8):
        for x in range(64): g.p[y][x] = "grass"
    if kind == "rim_intact" and True:
        for x in range(64):
            g.p[0][x] = "sand"; g.p[1][x] = "sand"; g.p[2][x] = "sand" if x % 7 else "dirt_light"; g.p[3][x] = "dirt_light" if x % 3 else "sand"
            g.p[4][x] = "grass_shade" if x % 4 else "grass"
        for x in range(5, 64, 11): g.set(x, 6, "grass_shade"); g.set(x + 1, 5, "grass_shade")
    elif kind == "_old_intact":
        for x in range(64):
            g.p[0][x] = "edge_light"; g.p[1][x] = "earth"; g.p[2][x] = "earth" if x % 6 else "earth_dark"; g.p[3][x] = "earth_dark"
            g.p[4][x] = "grass_shade" if x % 3 else "grass"
        for x in range(5, 64, 11): g.set(x, 6, "grass_shade"); g.set(x + 1, 5, "grass_shade")
    elif kind == "seam":
        for x in range(64):
            g.p[3][x] = "earth_dark"; g.p[4][x] = "grass_shade"; g.p[2][x] = "edge_light" if x % 4 else "grass"
    elif kind == "rim_broken":
        prof = [0, 1, 0, 2, 3, 1, 0, 0, 2, 4, 2, 1, 0, 1, 3, 1] * 4   # identical profile to live (AC8 roughness unchanged)
        for x in range(64):
            top = prof[x]
            for y in range(top): g.p[y][x] = None
            g.p[top][x] = "sand"
            if top + 1 < 8: g.p[top + 1][x] = "earth"          # eroded bank shows earth
            if top + 2 < 8: g.p[top + 2][x] = "dirt_light"
            if x % 9 == 4 and top + 3 < 8: g.p[top + 3][x] = "earth"
    return g

def ring_fx(kind):
    """AMEND-N telegraph: doomed outer 12 WU ring darkens toward wet_sand over the 60 ticks (crack_0 -> crack_1 -> flash_0 -> flash_1 coverage 1/3, 2/3, full, full+pulse), with a pulsing crack."""
    g = Grid(64, 12)
    cov = {"crack_0": 3, "crack_1": 2, "flash_0": 1, "flash_1": 1}[kind]   # every cov-th pixel in a diagonal dither
    for y in range(12):
        for x in range(64):
            if (x + 2 * y) % cov == 0: g.p[y][x] = "wet_sand"
    paths = [[(4, 0), (5, 1), (5, 2), (6, 3), (7, 4), (7, 5), (8, 6)], [(22, 0), (21, 1), (21, 2), (22, 3), (23, 4), (22, 5), (21, 6), (21, 7), (22, 8)],
             [(40, 0), (41, 1), (42, 2), (42, 3), (41, 4), (41, 5), (42, 6)], [(55, 0), (55, 1), (54, 2), (54, 3), (55, 4), (56, 5), (56, 6), (57, 7), (57, 8), (58, 9)]]
    full = kind != "crack_0"
    for path in paths:
        for (x, y) in (path if full else path[:len(path) // 2 + 1]):
            g.set(x, y, "outline")
            if kind == "flash_1": g.set(x + 1, y, "foam")          # crack pulse: bright lip on the last frame
            elif full: g.set(x + 1, y, "earth_dark")
    if kind == "flash_1":
        for x in range(64): g.p[11][x] = "outline" if x % 7 in (0, 1) else g.p[11][x]   # inner ring seam opening (mechanical ring edge)
    return g

def mud_ring_fx(kind):
    """AMEND-N G1-AC38: telegraph on mud. Mud does NOT darken: only pale cracks + the same 4-frame pulse (transparent elsewhere).
    Cracks are 2 px wide on crack_0 (sand core + dirt_light edge) and 3 px on crack_1+ so the band brightens >= +8 / +12 in grayscale."""
    g = Grid(64, 12)
    paths = [[(4, 0), (5, 1), (5, 2), (6, 3), (7, 4), (7, 5), (8, 6), (8, 7), (9, 8)], [(22, 0), (21, 1), (21, 2), (22, 3), (23, 4), (22, 5), (21, 6), (21, 7), (22, 8), (22, 9)],
             [(40, 0), (41, 1), (42, 2), (42, 3), (41, 4), (41, 5), (42, 6), (43, 7)], [(55, 0), (55, 1), (54, 2), (54, 3), (55, 4), (56, 5), (56, 6), (57, 7), (57, 8), (58, 9)],
             [(13, 11), (13, 10), (14, 9), (15, 8), (15, 7), (16, 6)], [(31, 11), (30, 10), (30, 9), (31, 8), (31, 7)], [(48, 11), (49, 10), (49, 9), (50, 8), (50, 7), (51, 6)],
             [(62, 11), (62, 10), (63, 9), (63, 8)]]
    core = {"crack_0": "sand", "crack_1": "sand", "flash_0": "sand", "flash_1": "foam"}[kind]
    width = 2 if kind == "crack_0" else 3
    for path in paths:
        for (x, y) in path:
            g.set(x, y, core)
            g.set(x + 1, y, "dirt_light")
            if width == 3: g.set(x - 1, y, "dirt_light")
            if kind in ("flash_0", "flash_1"): g.set(x + 2, y, "dirt_light")
    if kind == "flash_1":
        for x in range(64):
            if x % 7 in (0, 1): g.set(x, 11, "foam")
    return g

def debris(f):
    """dirt clod with a grass cap, sinking with a foam ring (same timing/layout as the live plank debris)."""
    g = Grid(16, 16)
    sink = [0, 1, 3, 6][f]
    cl = [[(5, 5, 11, 9)], [(5, 5, 10, 8)], [(6, 7, 10, 9)], [(6, 9, 9, 10)]][f]
    for (x0, y0, x1, y1) in cl:
        s = sink // 2
        g.rect(x0, y0 + s, x1, y1 + s, "earth")
        g.rect(x0, y1 + s, x1, y1 + s, "earth_dark")
        g.rect(x0, y0 + s, x1, y0 + s, "grass"); g.set(x0 + 1, y0 + s - 1, "grass_shade"); g.set(x1 - 1, y0 + s - 1, "grass")
        g.set(x0 + 2, y0 + s + 2, "earth_dark")
    if f <= 1: g.set(3, 4 + f, "earth"); g.set(13, 6 - f, "grass")   # small flying chunks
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

def build_grass():
    from PIL import Image
    j = lambda rel: os.path.join(OUT, rel)
    for rel in (SPEC["tiles"]["file"], SPEC["arena"]["rim_strip"]["file"], SPEC["arena"]["ring_fx"]["file"], SPEC["arena"]["debris"]["file"]):
        os.makedirs(os.path.dirname(j(rel)), exist_ok=True)
    top, live = tiles()
    ts = Image.new("RGBA", tuple(SPEC["tiles"]["sheet"]), (0, 0, 0, 0))
    ts.paste(top, (0, 0)); ts.paste(live.crop((32, 0, 80, 16)), (32, 0))   # water_0, water_1, water_shore_n unchanged
    ts.save(j(SPEC["tiles"]["file"]))
    A = SPEC["arena"]
    sheet([[rim(r)] for r in A["rim_strip"]["rows"]], 64, 8).save(j(A["rim_strip"]["file"]))
    sheet([[ring_fx(r)] for r in A["ring_fx"]["rows"]], 64, 12).save(j(A["ring_fx"]["file"]))
    sheet([[debris(f) for f in range(4)]], 16, 16).save(j(A["debris"]["file"]))
    fl = dict(SPEC["floor"]); _unused = {"tile": [16, 16], "rows": ["grass", "mud"], "cols_grass": [f"g{k}" for k in range(NFLOOR)], "cols_mud": MUD_COLS, "sheet": [96, 32],
          "file": "sprites/tiles/tiles_grass_floor_sheet.png", "seams_drawn": False,
          "pick": "grass variant k = ((tx * 73856093) ^ (ty * 19349663)) mod 6 for world tile (tx, ty) = floor(world / 16); deterministic, same on every client",
          "mud": "tileable fill_0/1 (alternate by the same hash mod 2); edge_n = grass top -> mud; rotate 90/180/270 or flip for other sides (lossless on 16x16); corner_out_ne / corner_in_ne likewise; blob = 1-tile patch. Size/shape agnostic: any tile-aligned region. Slow amount set by Warlock Sage (not in art).",
          "telegraph": "unchanged keys: arena.ring_fx on the outer 12 WU ring; arena.rim_strip at the current edge"}
    sheet([[floor_variant(k) for k in range(NFLOOR)], [mud_tile(m) for m in MUD_COLS]], 16, 16).save(j(fl["file"]))
    fl["mud_ring_fx"] = {"frame": [64, 12], "rows": A["ring_fx"]["rows"], "sheet": [64, 48], "file": "sprites/arena/arena_mud_ring_fx_strip.png",
        "use": "replaces arena.ring_fx on mud pixels inside the doomed band (same U/V mapping and 4-frame timing); mud does not darken; pale cracks + pulse"}
    fl["draw_order"] = ["water", "floor", "mud", "rim_over_mud", "tall_grass", "debris", "monkeys"]
    fl["mud_placement"] = "per round from the M/N layout generator: r 24 WU, centre in [0.15R, 0.75R], >= 40 WU from every spawn, no overlap; Gate 1 = 2 patches. Clipped at the shoreline, rim drawn over; parts in sunk rings disappear"
    sheet([[mud_ring_fx(r)] for r in A["ring_fx"]["rows"]], 64, 12).save(j(fl["mud_ring_fx"]["file"]))
    # superseded planks (reference only)
    import gen_art as GA
    k = lambda rel: os.path.join(SUP, rel)
    for rel in (SPEC["tiles"]["file"], A["rim_strip"]["file"]): os.makedirs(os.path.dirname(k(rel)), exist_ok=True)
    GA.tiles().save(k(SPEC["tiles"]["file"]))
    GA.strip_sheet([GA.rim(r) for r in A["rim_strip"]["rows"]], 64, 8, vertical=True).save(k(A["rim_strip"]["file"]))
    GA.strip_sheet([GA.ring_fx(r) for r in A["ring_fx"]["rows"]], 64, 12, vertical=True).save(k(A["ring_fx"]["file"]))
    GA.strip_sheet([GA.debris(f) for f in range(4)], 16, 16).save(k(A["debris"]["file"]))

if __name__ == "__main__":
    build_grass(); print("grass variant built")
