"""Verify palette/sizes/grayscale separation and build previews (contact sheet, 1080p mockup, GIF)."""
import glob, itertools, json, math, os, sys
from PIL import Image, ImageDraw
from common import *
from gen_art import MARKERS, monkey, bolt, swipe, burst, shield, hit, water_tint, slam_wave, ability_icon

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
# Amendment E sections
mc = SPEC["monkey_crouch"]
for p in PLAYERS:
    exp[mc["file"].format(n=p["n"])] = mc["sheet"]
    q = os.path.join(ART, mc["file"].format(n=p["n"]))
    if not os.path.exists(q) or list(Image.open(q).size) != mc["sheet"]: fail(f"crouch sheet P{p['n']}")
if [32 * len(mc["cols"]), 32 * len(mc["rows"])] != mc["sheet"]: fail("crouch grid")
for k, v in SPEC["abilities"].items():
    exp[v["file"]] = v["sheet"]
    n = len(v.get("cols", [0])); m = len(v.get("rows", [0]))
    if [v["frame"][0] * n, v["frame"][1] * m] != v["sheet"]: fail(f"spec grid mismatch abilities.{k}")
    q = os.path.join(ART, v["file"])
    if not os.path.exists(q) or list(Image.open(q).size) != v["sheet"]: fail(f"{v['file']} size")
report["sizes_checked"] = len(exp)
# Slam shockwave extent: frame 2 outer edge == radius_wu (1 WU = 1 px)
sw = SPEC["abilities"]["slam_shockwave"]; swi = Image.open(os.path.join(ART, sw["file"])).convert("RGBA")
f2 = swi.crop((2 * 48, 0, 3 * 48, 48)); px0, py0 = sw["pivot"]
reach = max(math.hypot(x - px0, y - py0) for y in range(48) for x in range(48) if f2.getpixel((x, y))[3])
report["slam_frame2_max_reach_px"] = round(reach, 2)
row = [x for x in range(48) if f2.getpixel((x, py0))[3]]
report["slam_frame2_axis_reach_px"] = [px0 - row[0], row[-1] - px0]
if report["slam_frame2_axis_reach_px"] != [sw["radius_wu"]] * 2: fail("slam ring axis reach != 18")
# crouch reads by silhouette: width and height vs idle
def bbox_alpha(im):
    b = im.split()[3].point(lambda a: 255 if a else 0).getbbox(); return (b[2] - b[0], b[3] - b[1])
mi = Image.open(os.path.join(ART, SPEC["monkey"]["file"].format(n=1))).convert("RGBA").crop((0, 0, 32, 32))
ci = Image.open(os.path.join(ART, mc["file"].format(n=1))).convert("RGBA")
report["crouch_vs_idle_bbox_front"] = {"idle_0": bbox_alpha(mi), "crouch_2": bbox_alpha(ci.crop((64, 0, 96, 32)))}
mi_s = Image.open(os.path.join(ART, SPEC["monkey"]["file"].format(n=1))).convert("RGBA").crop((0, 64, 32, 96))
report["crouch_vs_idle_bbox_side"] = {"idle_0": bbox_alpha(mi_s), "crouch_2": bbox_alpha(ci.crop((64, 64, 96, 96)))}
# icons: sweep coverage strictly decreases cd_0 -> cd_7; ready vs cooling border luminance
ic = SPEC["abilities"]["icons"]; ii = Image.open(os.path.join(ART, ic["file"])).convert("RGBA")
cov = {}
for r, name in enumerate(ic["rows"]):
    cnt = []
    for c in range(1, 9):
        fr = ii.crop((c * 18 + 2, r * 18 + 2, c * 18 + 16, r * 18 + 16))
        cnt.append(sum(1 for p in fr.get_flattened_data() if p[:3] == COL["outline"][:3]))
    cov[name] = cnt
    if any(b >= a for a, b in zip(cnt, cnt[1:])): fail(f"icon sweep not monotonic {name}: {cnt}")
report["icon_sweep_dark_px_cd0_to_cd7"] = cov
report["icon_border_lum"] = {"ready": round(lum(COL["fx_white"]), 1), "cooling": round(lum(COL["outline"]), 1)}
report["fx_slam_lum"] = round(lum(COL["fx_slam"]), 1)
# Amendment B effects
AB = SPEC["abilities"]
cf = Image.open(os.path.join(ART, AB["coconut_flight"]["file"])).convert("RGBA").crop((0, 0, 16, 16))
col = [y for y in range(16) if cf.getpixel((8, y))[3]]   # measure across the trail axis (row e trail is horizontal)
report["coconut_body_halfwidth_px_incl_outline"] = round((max(col) - min(col) + 1) / 2, 1)
report["coconut_body_halfwidth_px_fill_only"] = round(sum(1 for y in col if cf.getpixel((8, y))[:3] != COL["outline"][:3]) / 2, 1)
report["coconut_hit_radius_wu"] = AB["coconut_flight"]["hit_radius_wu"]
bs = Image.open(os.path.join(ART, AB["bananarang_spin"]["file"])).convert("RGBA")
fr = [bytes(bs.crop((i * 16, 0, i * 16 + 16, 16)).tobytes()) for i in range(8)]
report["bananarang_spin_unique_frames"] = len(set(fr))
if len(set(fr)) != 8: fail("bananarang spin frames not unique")
bt = Image.open(os.path.join(ART, AB["bananarang_trail"]["file"])).convert("RGBA")
diffs = []
for r in range(8):
    a = bt.crop((0, r * 16, 16, r * 16 + 16)); b = bt.crop((0, (r + 8) * 16, 16, (r + 8) * 16 + 16))
    diffs.append(sum(1 for p, q in zip(a.get_flattened_data(), b.get_flattened_data()) if (p[3] > 0) != (q[3] > 0)))
report["bananarang_out_vs_return_trail_shape_diff_px_min"] = min(diffs)
if min(diffs) < 5: fail("out/return trails too similar")
report["retired_fx"] = SPEC["retired_fx"]["names"]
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

# Amendment E proof sheet: crouch tell (3 views, 3 frames), slam on platform with a target inside 18 WU, HUD icons all states
pf = Image.new("RGBA", (320, 200), (0, 0, 0, 0))
for ty in range(0, 200, 16):
    for tx in range(0, 320, 16): pf.paste(T(0), (tx, ty))
crS = [ld(SPEC["monkey_crouch"]["file"].format(n=n)) for n in (1, 8)]
for k, cs_ in enumerate(crS):
    for r in range(3):
        put(pf, frame_of(ld(SPEC["monkey"]["file"].format(n=1 if k == 0 else 8)), 32, 32, 0, r), 18 + r * 108 + 0, 34 + k * 40, (16, 28))
        for f in range(3):
            put(pf, frame_of(cs_, 32, 32, f, r), 18 + r * 108 + 26 * (f + 1), 34 + k * 40, (16, 28))
swS = ld(SPEC["abilities"]["slam_shockwave"]["file"])
for f in range(5):
    cx_ = 30 + f * 60; cy_ = 132
    put(pf, frame_of(swS, 48, 48, f), cx_, cy_, (24, 24))
    put(pf, monkey("front", "crouch" if f == 0 else "idle", 2 if f == 0 else 0, PLAYERS[0]).image(), cx_, cy_ + 4, (16, 28))
put(pf, monkey("side_r", "idle", 0, PLAYERS[4]).image(), 30 + 120 + 14, 132 + 4, (16, 28))   # target at d=14 < 18 on the max-extent frame
icS = ld(SPEC["abilities"]["icons"]["file"])
icrow = Image.new("RGBA", (10 * 20 + 4, 3 * 20 + 4), COL["hp_empty"])
for r in range(3):
    for c in range(10): icrow.alpha_composite(frame_of(icS, 18, 18, c, r), (3 + c * 20, 3 + r * 20))
big = Image.new("RGBA", (960, 600 + 3 * (icrow.height) + 26), (60, 60, 60, 255))
big.alpha_composite(pf.resize((960, 600), Image.NEAREST), (0, 0))
big.alpha_composite(icrow.resize((icrow.width * 3, icrow.height * 3), Image.NEAREST), (6, 606))
dr2 = ImageDraw.Draw(big)
for c, lab in enumerate(SPEC["abilities"]["icons"]["cols"]): dr2.text((6 + (3 + c * 20) * 3, 606 + (3 * 20 + 4) * 3 - 2), lab, fill=(255, 255, 255, 255))
for r, lab in enumerate(SPEC["abilities"]["icons"]["rows"]): dr2.text((640, 620 + r * 60), lab + "  (" + SPEC["abilities"]["icons"]["keys"][lab] + ")", fill=(255, 255, 255, 255))
dr2.text((6, 4), "crouch tell: P1 / P8, views front | back | side_r: idle, crouch_0, crouch_1, crouch_2 (3x)", fill=(255, 255, 255, 255))
dr2.text((6, 300), "Canopy Slam shockwave frames 0-4 (18 WU ring on frame 2; P5 at d=14 is inside)", fill=(255, 255, 255, 255))
big.convert("RGB").save(os.path.join(PV, "proof_amendE_slam_hud.png")); to_gray(big).convert("RGB").save(os.path.join(PV, "proof_amendE_slam_hud_gray.png"))

# Amendment B proof sheet: Coconut throw + impact, Bananarang out / bounce / return
pb = Image.new("RGBA", (320, 180), (0, 0, 0, 0))
for ty in range(0, 180, 16):
    for tx in range(0, 320, 16): pb.paste(T(0), (tx, ty))
cfS = ld(AB["coconut_flight"]["file"]); ciS = ld(AB["coconut_impact"]["file"])
bsS = ld(AB["bananarang_spin"]["file"]); btS = ld(AB["bananarang_trail"]["file"]); bbS = ld(AB["bananarang_bounce"]["file"])
# coconut lane (y=40): thrower P1 at x=20, target P5 at x=140
put(pb, monkey("side_r", "idle", 0, PLAYERS[0]).image(), 20, 44, (16, 28))
put(pb, monkey("front", "idle", 0, PLAYERS[4]).image(), 150, 44, (16, 28))
for k, x in enumerate((44, 68, 92, 116)): put(pb, frame_of(cfS, 16, 16, k % 4, 0), x, 32, (8, 8))
put(pb, frame_of(ciS, 24, 24, 2), 141, 32, (12, 12))
for f in range(5): put(pb, frame_of(ciS, 24, 24, f), 180 + f * 26, 32, (12, 12))
for k, d in enumerate(DIRS): put(pb, frame_of(cfS, 16, 16, 0, k), 186 + k * 16, 58, (8, 8))
# bananarang (y=120): thrower P2 at x=24, target P6 at x=200; out leg arcs up, bounce, return arcs low with chevrons
put(pb, monkey("side_r", "idle", 0, PLAYERS[1]).image(), 24, 136, (16, 28))
put(pb, monkey("front", "idle", 0, PLAYERS[5]).image(), 206, 136, (16, 28))
def nearest_dir(dx, dy):
    a = (math.degrees(math.atan2(dy, dx)) + 360) % 360; return DIRS[int(round(a / 45)) % 8]
pts_out = [(40 + t * 150, 124 - math.sin(t * math.pi) * 30) for t in [i / 6 for i in range(7)]]
for i in range(1, len(pts_out)):
    (x0, y0), (x1, y1) = pts_out[i - 1], pts_out[i]
    put(pb, frame_of(btS, 16, 16, i % 3, DIRS.index(nearest_dir(x1 - x0, y1 - y0))), x1, y1, (8, 8))
    put(pb, frame_of(bsS, 16, 16, i % 8), x1, y1, (8, 8))
put(pb, frame_of(bbS, 24, 24, 1), 196, 124, (12, 12))
pts_ret = [(190 - t * 150, 124 + math.sin(t * math.pi) * 22) for t in [i / 6 for i in range(1, 7)]]
prev = (190, 124)
for i, (x1, y1) in enumerate(pts_ret):
    put(pb, frame_of(btS, 16, 16, i % 3, 8 + DIRS.index(nearest_dir(x1 - prev[0], y1 - prev[1]))), x1, y1, (8, 8))
    put(pb, frame_of(bsS, 16, 16, (i * 3) % 8), x1, y1, (8, 8)); prev = (x1, y1)
for f in range(4): put(pb, frame_of(bbS, 24, 24, f), 236 + (f % 2) * 30, 100 + (f // 2) * 30, (12, 12))
bigb = Image.new("RGBA", (960, 540 + 20), (60, 60, 60, 255))
bigb.alpha_composite(pb.resize((960, 540), Image.NEAREST), (0, 20))
dr3 = ImageDraw.Draw(bigb)
dr3.text((6, 4), "Amend B: Coconut (P1 -> P5: flight spin, impact; impact frames 0-4; 8 dirs) | Bananarang (P2 -> P6: out leg dotted streak, bounce on hit, return leg chevrons; bounce frames 0-3)", fill=(255, 255, 255, 255))
bigb.convert("RGB").save(os.path.join(PV, "proof_amendB_coconut_bananarang.png")); to_gray(bigb).convert("RGB").save(os.path.join(PV, "proof_amendB_coconut_bananarang_gray.png"))

# contact sheet
items = [os.path.join(ART, SPEC["monkey"]["file"].format(n=p["n"])) for p in PLAYERS] + [os.path.join(ART, SPEC["tiles"]["file"])] + \
        [os.path.join(ART, SPEC["fx"]["file"].format(name=n)) for n in ("bolt", "knockback", "shield", "hit", "splash", "swipe", "burst")] + \
        [os.path.join(ART, v["file"]) for sec in ("hud", "status", "props", "arena", "abilities") for v in SPEC[sec].values() if isinstance(v, dict) and "file" in v] + [os.path.join(ART, SPEC["monkey_crouch"]["file"].format(n=p["n"])) for p in PLAYERS]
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
