"""Verify palette/sizes/grayscale separation and build previews (contact sheet, 1080p mockup, GIF)."""
import glob, itertools, json, math, os, sys
from PIL import Image, ImageDraw
from common import *
from gen_art import MARKERS, monkey, bolt, swipe, burst, shield, hit, water_tint

ok = True; report = {}
def fail(msg):
    global ok; ok = False; print("FAIL:", msg)

palset = {v for v in COL.values()}
# 1) palette + alpha
files = sorted(glob.glob(os.path.join(ART, "sprites", "**", "*.png"), recursive=True))
for fpath in files:
    im = Image.open(fpath).convert("RGBA")
    bad = {p for p in im.get_flattened_data() if (p if p[3] else (0, 0, 0, 0)) not in palset}
    if any(0 < p[3] < 255 for p in im.get_flattened_data()): fail(f"{fpath}: semi-transparent pixels")
    if bad: fail(f"{fpath}: {len(bad)} off-palette colours e.g. {list(bad)[:3]}")
report["files_checked"] = len(files)
# 2) sizes
exp = {SPEC["monkey"]["file"].format(n=p["n"]): SPEC["monkey"]["sheet"] for p in PLAYERS}
exp[SPEC["tiles"]["file"]] = SPEC["tiles"]["sheet"]
for k, v in SPEC["fx"].items():
    if k == "file": continue
    exp[SPEC["fx"]["file"].format(name=k)] = v["sheet"]
    rows = 8 if v["rows"] == "directions" else v["rows"]
    if [v["frame"][0] * v["frames"], v["frame"][1] * rows] != v["sheet"]: fail(f"spec grid mismatch {k}")
for rel, size in exp.items():
    p = os.path.join(ART, rel)
    if not os.path.exists(p): fail(f"missing {rel}"); continue
    if list(Image.open(p).size) != size: fail(f"{rel} size {Image.open(p).size} != {size}")
mf = SPEC["monkey"]
if [mf["frame"][0] * len(mf["cols"]), mf["frame"][1] * len(mf["rows"])] != mf["sheet"]: fail("monkey grid")
for sec in ("hud", "status", "props", "arena"):
    for k, v in SPEC[sec].items():
        if isinstance(v, dict) and "file" in v:
            exp[v["file"]] = v["sheet"]
            n = len(v.get("cols", [0])) ; m = len(v.get("rows", [0]))
            if [v["frame"][0] * n, v["frame"][1] * m] != v["sheet"]: fail(f"spec grid mismatch {sec}.{k}")
            p = os.path.join(ART, v["file"])
            if not os.path.exists(p): fail(f"missing {v['file']}")
            elif list(Image.open(p).size) != v["sheet"]: fail(f"{v['file']} size")
report["sizes_checked"] = len(exp)
# canopy: source pixels opaque (checked above for every file); transparency is an engine setting
cp = SPEC["props"]["canopy"]
if not (0 < cp["engine_alpha"] < 1): fail("canopy engine_alpha must be in (0,1)")
cim = Image.open(os.path.join(ART, cp["file"])).convert("RGBA"); fw = cp["frame"][0]
solid = sum(1 for p in cim.crop((0, 0, fw, cp["frame"][1])).get_flattened_data() if p[3])
dith = sum(1 for p in cim.crop((fw, 0, 2 * fw, cp["frame"][1])).get_flattened_data() if p[3])
report["canopy"] = {"engine_alpha": cp["engine_alpha"], "solid_px": solid, "dither50_px": dith, "dither_ratio": round(dith / solid, 3)}
if not 0.45 <= dith / solid <= 0.55: fail("canopy dither not ~50%")
# collision radii vs drawn footprint (1 px = 1 WU)
for k in ("rock", "tree_trunk"):
    v = SPEC["props"][k]; im = Image.open(os.path.join(ART, v["file"])).convert("RGBA").crop((0, 0, *v["frame"]))
    px, py = v["pivot"]; row = [im.getpixel((x, py))[3] for x in range(im.width)]
    xs = [x for x, a in enumerate(row) if a]
    report[f"{k}_footprint_halfwidth_px_incl_outline"] = round((xs[-1] - xs[0] + 1) / 2, 1)
    report[f"{k}_collision_radius_wu"] = v["collision_radius_wu"]
# HP bar grayscale
hl = {c: round(lum(COL[c]), 1) for c in ("hp_green", "hp_yellow", "hp_red", "hp_empty", "outline", "hp_pulse", "fx_white")}
report["hp_luminance"] = hl
d = min(abs(hl[a] - hl[b]) for a, b in itertools.combinations(("hp_green", "hp_yellow", "hp_red", "hp_empty"), 2))
report["hp_min_pairwise_fill_track_diff"] = round(d, 1)
if d < 30: fail("hp fills not separable in grayscale")
report["hp_pattern_cues"] = "green solid, yellow 1px ticks every 3rd col, red dashed top row; plus fill length"
# 3) grayscale separation
pl = [(p["n"], p["color"], lum(COL[p["color"]]), p["marker"]) for p in PLAYERS]
pairs = [(abs(a[2] - b[2]), a[0], b[0]) for a, b in itertools.combinations(pl, 2)]
mn = min(pairs)
report["player_luminance"] = {f"P{n}": round(L, 1) for n, _, L, _ in pl}
report["min_pairwise_player_luminance_diff"] = {"value": round(mn[0], 1), "pair": f"P{mn[1]}-P{mn[2]}"}
adj = sorted(L for *_, L, _ in [(n, c, L, m) for n, c, L, m in pl])
report["adjacent_steps"] = [round(b - a, 1) for a, b in zip(adj, adj[1:])]
if mn[0] < 20: fail("player luminance separation < 20")
masks = {k: "".join(v) for k, v in MARKERS.items()}
used = [p["marker"] for p in PLAYERS]
if len(set(used)) != 8: fail("marker shapes not unique")
ham = min(sum(a != b for a, b in zip(masks[x], masks[y])) for x, y in itertools.combinations(used, 2))
report["marker_min_hamming_px_of_25"] = ham
if ham < 3: fail("markers too similar")
o = lum(COL["outline"])
report["marker_vs_outline_min_diff"] = round(min(L for *_, L, _ in pl) - o, 1)
report["shield_rim_vs_fur_diff"] = round(lum(COL["fx_white"]) - lum(COL["fur"]), 1)
report["shield_rim_vs_platform_diff"] = round(lum(COL["fx_white"]) - lum(COL["wood"]), 1)
report["platform_edge_vs_water_diff"] = round(lum(COL["edge_light"]) - lum(COL["water_deep"]), 1)
report["pass"] = ok

# ---------- previews ----------
PV = os.path.join(ART, "preview"); os.makedirs(PV, exist_ok=True)
ld = lambda rel: Image.open(os.path.join(ART, rel)).convert("RGBA")
tiles = ld(SPEC["tiles"]["file"])
T = lambda i: tiles.crop((i * 16, 0, i * 16 + 16, 16))
rimS = ld(SPEC["arena"]["rim_strip"]["file"]); rfx = ld(SPEC["arena"]["ring_fx"]["file"])
W, H = SPEC["logical_viewport"]; CX, CY = 320, 180; RW = SPEC["arena"]["ring_width_wu"]

def frame_of(img, fw, fh, col, row=0):
    return img.crop((col * fw, row * fh, col * fw + fw, row * fh + fh))

def arena(R0, radius, telegraph_frame=None, crack=None):
    """Python stand-in for the engine shader: cut at server radius, seams every 12 WU from R0, rim on the edge."""
    sc = Image.new("RGBA", (W, H))
    for ty in range(0, H, 16):
        for tx in range(0, W, 16): sc.paste(T(2 + ((tx // 16 + ty // 16) % 2)), (tx, ty))
    fill = T(0).load(); spx = sc.load(); rp = rimS.load(); fp = rfx.load()
    for y in range(H):
        for x in range(W):
            dx, dy = x + .5 - CX, y + .5 - CY; d = math.hypot(dx, dy)
            if d > radius: continue
            u = int((math.atan2(dy, dx) + math.pi) * max(d, 1)) % 64
            inward = radius - d
            c = fill[x % 16, y % 16]
            sd = (R0 - d) % RW   # distance past the last seam
            if 0 < R0 - d and sd < 8 and inward >= 8: c = rp[u, 8 + int(sd)]
            if inward < 8:
                rc = rp[u, (16 if radius < R0 else 0) + int(inward)]
                if rc[3]: c = rc
                else: continue
            if inward < RW:
                for row in ([crack] if crack is not None else []) + ([telegraph_frame] if telegraph_frame is not None else []):
                    oc = fp[u, row * 12 + int(inward)]
                    if oc[3]: c = oc
            spx[x, y] = c
    return sc

def put(sc, img, x, y, pivot):
    sc.alpha_composite(img, (int(round(x - pivot[0])), int(round(y - pivot[1]))))

hpS = ld(SPEC["hud"]["hpbar"]["file"]); hb = SPEC["hud"]["hpbar"]
def hpbar(sc, x, y, hp, pulse=None):
    bx, by = x + hb["offset_from_monkey_pivot"][0], y + hb["offset_from_monkey_pivot"][1]
    put(sc, frame_of(hpS, 20, 5, 0), bx, by, hb["pivot"])
    col = 1 if hp > 60 else (2 if hp > 30 else 3)
    n = math.ceil(18 * hp / 100)
    put(sc, frame_of(hpS, 20, 5, col).crop((0, 0, 1 + n, 5)), bx, by, hb["pivot"])
    if pulse is not None: put(sc, frame_of(hpS, 20, 5, 4 + pulse), bx, by, hb["pivot"])

def save_pair(sc, name):
    s3 = SPEC["display_scale"]; m = sc.resize((W * s3, H * s3), Image.NEAREST)
    m.convert("RGB").save(os.path.join(PV, name + ".png")); to_gray(m).convert("RGB").save(os.path.join(PV, name + "_gray.png"))

R8 = (9 + math.floor(math.sqrt(8))) * 12
# Mockup 1: 8 players at start (Amendment A: R=132, spawns R/2=66, rocks at 0.8R on halfway angles, no trees for 5-8p)
sc = arena(R8, R8)
for i in range(8):
    a = math.radians(i * 45 + 22.5 + 10); put(sc, frame_of(ld(SPEC["props"]["rock"]["file"]), 24, 28, 0), CX + math.cos(a) * 0.8 * R8, CY + math.sin(a) * 0.8 * R8, SPEC["props"]["rock"]["pivot"])
views = ["front", "side_r", "back", "front", "side_r", "front", "back", "front"]; pos = []
for i, p in enumerate(PLAYERS):
    a = math.radians(i * 45 + 10); x, y = CX + math.cos(a) * R8 / 2, CY + math.sin(a) * R8 / 2; pos.append((x, y))
    im = monkey(views[i], "run" if i % 2 else "idle", i % 2, p).image()
    if i == 4: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    put(sc, im, x, y, (16, 28)); hpbar(sc, x, y, 100)
put(sc, shield(1).image(), *pos[1], (16, 28))
put(sc, swipe("w", 2).image(), pos[0][0], pos[0][1] - 12, (32, 32))
put(sc, burst("n", 2).image(), pos[3][0], pos[3][1] - 12, (56, 56))
put(sc, bolt("e", 1).image(), pos[5][0] + 30, pos[5][1] - 12, (8, 8))
put(sc, hit(1).image(), pos[6][0], pos[6][1] - 14, (8, 8))
save_pair(sc, "mockup_1080p_8monkeys")

# Mockup 2: Amendments A+C, 4 players, R0=132 shrunk to 108, outer ring telegraphing (crack_1 + flash_1)
R4 = (9 + math.floor(math.sqrt(4))) * 12; radius = R4 - 2 * RW
sc = arena(R4, radius, telegraph_frame=3, crack=1)
Pp = SPEC["props"]
rockS, trS, stS, caS = ld(Pp["rock"]["file"]), ld(Pp["tree_trunk"]["file"]), ld(Pp["stump"]["file"]), ld(Pp["canopy"]["file"])
spawn_a = [10 + 90 * i for i in range(4)]; half = [a + 45 for a in spawn_a]
for k, a in enumerate(half):   # rocks at 0.8R = 105.6 sit in the telegraphing ring (96 < 105.6 <= 108)
    r = math.radians(a); put(sc, frame_of(rockS, 24, 28, 2), CX + math.cos(r) * 0.8 * R4, CY + math.sin(r) * 0.8 * R4, Pp["rock"]["pivot"])
trees = []
for k, a in enumerate(half):
    r = math.radians(a); x, y = CX + math.cos(r) * 0.35 * R4, CY + math.sin(r) * 0.35 * R4; trees.append((x, y))
    if k == 2: put(sc, frame_of(stS, 16, 16, 0), x, y, Pp["stump"]["pivot"])
    else: put(sc, frame_of(trS, 20, 24, 1 if k == 1 else 0), x, y, Pp["tree_trunk"]["pivot"])
for (x, y) in [(CX + math.cos(math.radians(a)) * (radius + 6), CY + math.sin(math.radians(a)) * (radius + 6)) for a in (70, 160, 250, 300)]:
    put(sc, frame_of(ld(SPEC["arena"]["debris"]["file"]), 16, 16, 2), x, y, (8, 8))
mons = []
hps = [100, 50, 25, 61]
for i in range(4):
    r = math.radians(spawn_a[i]); x, y = CX + math.cos(r) * R4 / 2, CY + math.sin(r) * R4 / 2
    mons.append([x, y])
mons[1] = [trees[0][0] + 2, trees[0][1] + 6]           # P2 standing under a canopy
mons[3] = [CX + math.cos(math.radians(200)) * (radius + 14), CY + math.sin(math.radians(200)) * (radius + 14)]  # P4 in water
for i, (x, y) in enumerate(mons):
    p = PLAYERS[i]
    if i == 3:
        put(sc, monkey("front", "idle", 0, p).image(), x, y, (16, 28))
        put(sc, water_tint("front", 1).image(), x, y, (16, 28))
        put(sc, frame_of(ld(SPEC["fx"]["file"].format(name="splash")), 32, 32, 3), x, y, (16, 28))
    else:
        put(sc, monkey(["front", "side_r", "front"][i], "idle", 0, p).image(), x, y, (16, 28))
# canopies (alpha 0.55) over monkeys, below HP bars
for k, (x, y) in enumerate(trees):
    if k == 2: continue
    c = frame_of(caS, 64, 56, 0); a = c.split()[3].point(lambda v: int(v * cp["engine_alpha"]))
    c.putalpha(a); put(sc, c, x, y, Pp["canopy"]["pivot"])
mk = ld(SPEC["hud"]["markers"]["file"]); mo = SPEC["hud"]["markers"]["offset_from_monkey_pivot"]
for i, (x, y) in enumerate(mons):
    put(sc, frame_of(mk, 7, 7, i), x + mo[0], y + mo[1], SPEC["hud"]["markers"]["pivot"])
    hpbar(sc, x, y, hps[i] if i != 3 else 22, pulse=0 if i == 3 else None)
# keep only palette colours except the alpha-blended canopy (engine-side blending): flatten
sc2 = sc.copy()
# HUD own-HP readout, bottom-left (3x in engine; 1x here in logical px, scaled with the scene)
dg = ld(SPEC["hud"]["digits"]["file"]); hx = 8
for ch in ["hp_icon", "1", "0", "0"]:
    put(sc2, frame_of(dg, 5, 7, SPEC["hud"]["digits"]["cols"].index(ch)), hx, 344, (0, 0)); hx += 6
hpbar(sc2, 52, 384, 100)
save_pair(sc2, "mockup_1080p_amendAC")

# HP states strip: 61 / 60 / 31 / 30 / in-water pulse (for G1-AC16 proof framing)
st = Image.new("RGBA", (200, 48), COL["wood"])
for i, (hp, pl) in enumerate([(61, None), (60, None), (31, None), (30, None), (22, 0), (22, 1)]):
    x = 18 + i * 32; put(st, monkey("front", "idle", 0, PLAYERS[i]).image(), x, 44, (16, 28)); hpbar(st, x, 44, hp, pl)
    if pl is not None: put(st, water_tint("front", i).image(), x, 44, (16, 28))
st = st.resize((800, 192), Image.NEAREST); st.convert("RGB").save(os.path.join(PV, "hp_states_61_60_31_30_water.png"))
to_gray(st).convert("RGB").save(os.path.join(PV, "hp_states_61_60_31_30_water_gray.png"))

# contact sheet
items = [os.path.join(ART, SPEC["monkey"]["file"].format(n=p["n"])) for p in PLAYERS] + [os.path.join(ART, SPEC["tiles"]["file"])] + \
        [os.path.join(ART, SPEC["fx"]["file"].format(name=n)) for n in ("bolt", "knockback", "shield", "hit", "splash", "swipe", "burst")] + \
        [os.path.join(ART, v["file"]) for sec in ("hud", "status", "props", "arena") for v in SPEC[sec].values() if isinstance(v, dict) and "file" in v]
ims = [Image.open(f).convert("RGBA") for f in items]
sc_ = 2; pad = 12; x = y = pad; rowh = 0; placements = []
for im in ims:
    w, h = im.width * sc_, im.height * sc_
    if x + w + pad > 1600: x = pad; y += rowh + pad + 14; rowh = 0
    placements.append((x, y + 14)); x += w + pad; rowh = max(rowh, h)
cs = Image.new("RGBA", (1600, y + rowh + pad + 14), (128, 128, 128, 255)); dr = ImageDraw.Draw(cs)
for (px, py), im, f in zip(placements, ims, items):
    cs.alpha_composite(im.resize((im.width * sc_, im.height * sc_), Image.NEAREST), (px, py))
    dr.text((px, py - 13), os.path.basename(f), fill=(0, 0, 0, 255))
to_gray(cs).convert("RGB").save(os.path.join(PV, "contact_sheet_gray.png"))
cs.convert("RGB").save(os.path.join(PV, "contact_sheet_color.png"))
# GIF
seq = [("front", "idle", f) for _ in range(3) for f in range(2)] + [("front", "run", f) for _ in range(2) for f in range(4)] + \
      [("side_r", "run", f) for _ in range(2) for f in range(4)] + [("front", "splash", f) for f in range(4)] + [("front", "splash", 3)] * 2
frames = []
for v, a, f in seq:
    fr = Image.new("RGBA", (8 * 36, 36), COL["wood"])
    for i, p in enumerate(PLAYERS):
        fr.alpha_composite(monkey(v, a, f, p).image(), (i * 36 + 2, 2))
    frames.append(fr.resize((fr.width * 4, fr.height * 4), Image.NEAREST).convert("RGB"))
frames[0].save(os.path.join(PV, "anim_idle_run_splash.gif"), save_all=True, append_images=frames[1:], duration=140, loop=0, disposal=1)
json.dump(report, open(os.path.join(PV, "verify_report.json"), "w"), indent=2)
print(json.dumps(report, indent=2))
sys.exit(0 if ok else 1)
