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
# ---------- Amendment I roster ----------
RS = SPEC["roster"]; RN = list(RS["characters"])
for nme in RN:
    rel = RS["turnaround"]["file"].format(name=nme); exp[rel] = RS["turnaround"]["sheet"]
    q = os.path.join(ART, rel)
    if not os.path.exists(q) or list(Image.open(q).size) != RS["turnaround"]["sheet"]: fail(f"roster {nme} size")
report["sizes_checked"] = len(exp)
def rmask(nme, col):
    im = Image.open(os.path.join(ART, RS["turnaround"]["file"].format(name=nme))).convert("RGBA").crop((col * 40, 0, col * 40 + 40, 44))
    return {(x, y) for y in range(44) for x in range(40) if im.getpixel((x, y))[3] and im.getpixel((x, y))[:3] != COL["shadow"][:3]}, im
iou = {}
for vi, vn in enumerate(("front", "back", "side_r")):
    m = {n: rmask(n, vi)[0] for n in RN}
    pairs = sorted(((len(m[a] & m[b]) / len(m[a] | m[b]), a, b) for a, b in itertools.combinations(RN, 2)), reverse=True)
    iou[vn] = {"worst_pair": f"{pairs[0][1]}-{pairs[0][2]}", "worst_iou": round(pairs[0][0], 3), "top3": [(f"{a}-{b}", round(v, 3)) for v, a, b in pairs[:3]], "mean": round(sum(p[0] for p in pairs) / len(pairs), 3)}
report["roster_silhouette_iou"] = iou
# full roster sheets (pass 3)
for key in ("sheet", "crouch", "water_tint"):
    v = RS[key]
    if [v["frame"][0] * len(v["cols"]) if "frame" in v else 40 * len(v["cols"]), 44 * len(v["rows"])] != v["sheet"]: fail(f"roster {key} grid")
    for nme in RN:
        rel = v["file"].format(name=nme); exp[rel] = v["sheet"]
        q = os.path.join(ART, rel)
        if not os.path.exists(q) or list(Image.open(q).size) != v["sheet"]: fail(f"{rel} size")
rg = RS["rings"]; exp[rg["file"]] = rg["sheet"]
if list(Image.open(os.path.join(ART, rg["file"])).size) != rg["sheet"]: fail("rings size")
report["sizes_checked"] = len(exp)
def smask(nme, key, col, row):
    im = Image.open(os.path.join(ART, RS[key]["file"].format(name=nme))).convert("RGBA").crop((col * 40, row * 44, col * 40 + 40, row * 44 + 44))
    return {(x, y) for y in range(44) for x in range(40) if im.getpixel((x, y))[3] and im.getpixel((x, y))[:3] not in (COL["shadow"][:3], COL["fx_slam"][:3], COL["fx_white"][:3])}
fr_iou = {}; worst_all = (0, "")
cols = RS["sheet"]["cols"]
for ci, cn in enumerate(cols[:6]):          # idle_0-1, run_0-3
    for ri, vn in enumerate(RS["sheet"]["rows"]):
        m = {n: smask(n, "sheet", ci, ri) for n in RN}
        v, a, b = max((len(m[a] & m[b]) / len(m[a] | m[b]), a, b) for a, b in itertools.combinations(RN, 2))
        fr_iou[f"{vn}/{cn}"] = (f"{a}-{b}", round(v, 3))
        if v > worst_all[0]: worst_all = (v, f"{vn}/{cn} {a}-{b}")
        if v > 0.75: fail(f"roster IoU {vn}/{cn} {a}-{b} {v:.3f} > 0.75")
report["roster_iou_per_frame_worst_pair"] = fr_iou
report["roster_iou_worst_overall_idle_run"] = [worst_all[1], round(worst_all[0], 3)]
# idle_0 in the sheet must equal the turnaround frame (same art)
same = all(Image.open(os.path.join(ART, RS["sheet"]["file"].format(name=n))).convert("RGBA").crop((0, ri * 44, 40, ri * 44 + 44)).tobytes() ==
           Image.open(os.path.join(ART, RS["turnaround"]["file"].format(name=n))).convert("RGBA").crop((ri * 40, 0, ri * 40 + 40, 44)).tobytes() for n in RN for ri in range(3))
report["roster_sheet_idle0_equals_turnaround"] = same
if not same: fail("idle_0 != turnaround")
# crouch reads vs idle: silhouette IoU idle_0 vs crouch_2 per character (lower = more visible tell)
report["roster_crouch2_vs_idle0_iou"] = {n: round(len(smask(n, "sheet", 0, 0) & smask(n, "crouch", 2, 0)) / len(smask(n, "sheet", 0, 0) | smask(n, "crouch", 2, 0)), 3) for n in RN}
# run frames differ from idle (legs move): changed pixels idle_0 vs run_0 front
report["roster_run0_vs_idle0_changed_px_front"] = {n: len(smask(n, "sheet", 0, 0) ^ smask(n, "sheet", 2, 0)) for n in RN}
# footprint check: shadow half-width at the anchor row == r
fp = {}
for nme, r in RS["characters"].items():
    _, im = rmask(nme, 0); ay = RS["anchor"][1]
    xs = [x for x in range(40) if im.getpixel((x, ay + 2))[3] or im.getpixel((x, ay))[3]]
    row = [x for x in range(40) if im.getpixel((x, ay))[3]]
    fp[nme] = {"r_wu": r, "outer_pixel_centre_px": (row[-1] - row[0]) / 2 if row else None, "pixel_edge_px": (row[-1] - row[0] + 1) / 2 if row else None}
report["roster_footprint"] = fp
# bbox (fit check vs 32x32)
bb = {}
for nme in RN:
    _, im = rmask(nme, 0); b = im.split()[3].point(lambda a: 255 if a else 0).getbbox(); bb[nme] = [b[2] - b[0], b[3] - b[1]]
report["roster_front_bbox_wh_incl_shadow"] = bb
# grayscale contrast fur vs dominant, dominant vs accent
report["roster_gray_contrast"] = {n: {"fur_vs_dom": round(abs(lum(COL[n + "_fur"]) - lum(COL[n + "_dom"])), 1), "dom_vs_acc": round(abs(lum(COL[n + "_dom"]) - lum(COL[n + "_acc"])), 1)} for n in RN}
# clashes with player identity colours (RGB distance < 90)
cl = []
for pp in PLAYERS:
    for n in RN:
        for suf in ("dom", "acc", "fur"):
            a, b = COL[pp["color"]], COL[f"{n}_{suf}"]; dist = math.dist(a[:3], b[:3])
            if dist < 90: cl.append((f"P{pp['n']}", f"{n}_{suf}", round(dist, 1)))
report["identity_colour_clashes_rgb_lt_90"] = sorted(cl, key=lambda t: t[2])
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

# ---------- roster lineups ----------
def lineup(view_cols=(0,), bg=COL["wood"], silhouette=False):
    w = 44 * len(RN); h = 48 * len(view_cols)
    im = Image.new("RGBA", (w, h), bg)
    for vi, col in enumerate(view_cols):
        for i, nme in enumerate(RN):
            fr = Image.open(os.path.join(ART, RS["turnaround"]["file"].format(name=nme))).convert("RGBA").crop((col * 40, 0, col * 40 + 40, 44))
            if silhouette:
                a = fr.split()[3]; fr = Image.new("RGBA", fr.size, (0, 0, 0, 255)); fr.putalpha(a)
            im.alpha_composite(fr, (i * 44 + 2, vi * 48 + 2))
    return im
lu = lineup((0, 1, 2))
lu.convert("RGB").save(os.path.join(PV, "roster_lineup_1x.png")); to_gray(lu).convert("RGB").save(os.path.join(PV, "roster_lineup_1x_gray.png"))
camf = 1920 / 720   # 720x405 logical view shown at 1080p (x2.667, nearest, non-integer)
lc = lu.resize((round(lu.width * camf), round(lu.height * camf)), Image.NEAREST)
lc.convert("RGB").save(os.path.join(PV, "roster_lineup_cam720x405_at1080p.png")); to_gray(lc).convert("RGB").save(os.path.join(PV, "roster_lineup_cam720x405_at1080p_gray.png"))
sil = lineup((0, 1, 2), bg=(255, 255, 255, 255), silhouette=True)
sil.resize((sil.width * 3, sil.height * 3), Image.NEAREST).convert("RGB").save(os.path.join(PV, "roster_silhouettes_3x.png"))

# ---------- roster pass 3 previews ----------
import shutil
RSH = {n: ld(RS["sheet"]["file"].format(name=n)) for n in RN}; RCR = {n: ld(RS["crouch"]["file"].format(name=n)) for n in RN}
RWT = {n: ld(RS["water_tint"]["file"].format(name=n)) for n in RN}; RRG = ld(RS["rings"]["file"])
RFR = lambda n, key, c, r_: (RSH if key == "sheet" else RCR)[n].crop((c * 40, r_ * 44, c * 40 + 40, r_ * 44 + 44))
seqr = [("sheet", 0, f) for _ in range(2) for f in (0, 1)] + [("sheet", 0, 2 + f) for _ in range(2) for f in range(4)] + \
       [("sheet", 2, 2 + f) for _ in range(2) for f in range(4)] + [("crouch", 0, f) for f in (0, 0, 1, 1, 2, 2)] + \
       [("sheet", 0, 6 + f) for f in range(4)] + [("sheet", 0, 9)] * 2
gfr = []
for key, row, col in seqr:
    fr = Image.new("RGBA", (8 * 44, 48), COL["wood"])
    for i, n in enumerate(RN): fr.alpha_composite(RFR(n, key, col, row), (i * 44 + 2, 2))
    gfr.append(fr.resize((fr.width * 3, fr.height * 3), Image.NEAREST).convert("RGB"))
gfr[0].save(os.path.join(PV, "roster_anim_idle_run_crouch_splash.gif"), save_all=True, append_images=gfr[1:], duration=120, loop=0, disposal=1)
# 720x405 camera mockup: Amendment G Gate 1 4-8p case (R 192), 8 different monkeys, markers on the HUD layer, rings, HP bars
_W, _H, _CX, _CY = W, H, CX, CY
W, H, CX, CY = 720, 405, 360, 202
Rg = 192
sc = arena(Rg, Rg - 12, telegraph_frame=None, crack=None)
mk = ld(SPEC["hud"]["markers"]["file"]); mo = RS["marker_offset"]
hpv = [100, 85, 60, 45, 30, 20, 100, 70]
views = ["front", "side_r", "front", "back", "front", "side_r", "front", "front"]
anims = [("sheet", 0), ("sheet", 3), ("crouch", 2), ("sheet", 1), ("sheet", 4), ("sheet", 2), ("sheet", 0), ("sheet", 5)]
for i, n in enumerate(RN[:7]):
    a = math.radians(i * 51 + 10); x, y = CX + math.cos(a) * Rg / 2, CY + math.sin(a) * Rg / 2
    ri = RS["sheet"]["rows"].index(views[i]); key, col = anims[i]
    put(sc, RRG.crop((i * 24, RN.index(n) * 10, i * 24 + 24, RN.index(n) * 10 + 10)), x, y, RS["rings"]["pivot"])
    fr = RFR(n, key, col, ri)
    if i == 5: fr = fr.transpose(Image.FLIP_LEFT_RIGHT)
    put(sc, fr, x, y, RS["anchor"])
    put(sc, frame_of(mk, 7, 7, i), x + mo[n][0], y + mo[n][1], (3, 3))
    hpbar(sc, x, y + mo[n][1] + 30 - 7, hpv[i])
# one monkey (Kip) in water with its tint overlay + pulse
a = math.radians(200); x, y = CX + math.cos(a) * (Rg - 12 + 10), CY + math.sin(a) * (Rg - 12 + 10)
put(sc, RFR("kip", "sheet", 0, 0), x, y, RS["anchor"]); put(sc, RWT["kip"].crop((40, 0, 80, 44)), x, y, RS["anchor"])
put(sc, frame_of(mk, 7, 7, 7), x + mo["kip"][0], y + mo["kip"][1], (3, 3)); hpbar(sc, x, y + mo["kip"][1] + 23, 22, pulse=0)
mock = sc.resize((1920, 1080), Image.NEAREST)
mock.convert("RGB").save(os.path.join(PV, "roster_mockup_cam720x405_8monkeys.png")); to_gray(mock).convert("RGB").save(os.path.join(PV, "roster_mockup_cam720x405_8monkeys_gray.png"))
W, H, CX, CY = _W, _H, _CX, _CY
# roster contact sheet (all full sheets, crouch, tint, rings) colour + gray
rit = [RS[k]["file"].format(name=n) for n in RN for k in ("sheet", "crouch", "water_tint")] + [RS["rings"]["file"]]
rims = [ld(f) for f in rit]; x = y = 8; rowh = 0; pl = []
for im in rims:
    w2, h2 = im.width * 2, im.height * 2
    if x + w2 + 8 > 1840: x = 8; y += rowh + 22; rowh = 0
    pl.append((x, y + 14)); x += w2 + 8; rowh = max(rowh, h2)
rc = Image.new("RGBA", (1840, y + rowh + 30), (128, 128, 128, 255)); d4 = ImageDraw.Draw(rc)
for (px, py), im, f in zip(pl, rims, rit):
    rc.alpha_composite(im.resize((im.width * 2, im.height * 2), Image.NEAREST), (px, py)); d4.text((px, py - 13), os.path.basename(f), fill=(0, 0, 0, 255))
rc.convert("RGB").save(os.path.join(PV, "roster_contact_sheet_color.png")); to_gray(rc).convert("RGB").save(os.path.join(PV, "roster_contact_sheet_gray.png"))

# contact sheet
items = [os.path.join(ART, SPEC["monkey"]["file"].format(n=p["n"])) for p in PLAYERS] + [os.path.join(ART, SPEC["tiles"]["file"])] + \
        [os.path.join(ART, SPEC["fx"]["file"].format(name=n)) for n in ("bolt", "knockback", "shield", "hit", "splash", "swipe", "burst")] + \
        [os.path.join(ART, v["file"]) for sec in ("hud", "status", "props", "arena", "abilities") for v in SPEC[sec].values() if isinstance(v, dict) and "file" in v] + [os.path.join(ART, SPEC["monkey_crouch"]["file"].format(n=p["n"])) for p in PLAYERS] + [os.path.join(ART, SPEC["roster"]["turnaround"]["file"].format(name=n)) for n in SPEC["roster"]["characters"]]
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

# ---------- Amendments K/L: UI art + 640x360 integer-scale mockups ----------
UI = SPEC["ui"]
for k in ("cards", "move_marker", "edge_arrows", "edge_arrow_tintable", "telegraph_arrow", "reticle"):
    v = UI[k]
    if list(ld(v["file"]).size) != v["sheet"]: fail(f"ui {k} size")
EA = ld(UI["edge_arrows"]["file"]); TA = ld(UI["telegraph_arrow"]["file"]); MM = ld(UI["move_marker"]["file"])
RT = ld(UI["reticle"]["file"]); CD = ld(UI["cards"]["file"]); TT = ld(UI["edge_arrow_tintable"]["file"])
lw, lwd = lum(COL["water"]), lum(COL["water_deep"])
con = {}
for n in RN:
    fl = lum(COL[f"{n}_fur"])
    con[n] = {"fur_vs_water_deep": round(abs(fl - lwd), 1), "fur_vs_water": round(abs(fl - lw), 1), "rim_foam_vs_water_deep": round(lum(COL["foam"]) - lwd, 1)}
report["ui_edge_arrow_contrast"] = con
report["ui_edge_arrow_fur_gray_pairs_under_12"] = [f"{a}-{b} {abs(lum(COL[a+'_fur'])-lum(COL[b+'_fur'])):.1f}" for a, b in itertools.combinations(RN, 2) if abs(lum(COL[a+'_fur'])-lum(COL[b+'_fur'])) < 12]
if min(v["rim_foam_vs_water_deep"] for v in con.values()) < 100: fail("edge arrow rim contrast")
# integer scale check helper: every 3x3 block uniform
def int3(m):
    px = m.load(); bad = 0
    for y in range(0, m.height, 3):
        for x in range(0, m.width, 3):
            if len({px[x + i, y + j] for i in range(3) for j in range(3)}) > 1: bad += 1
    return bad
def rot_arrow(img, ang):   # img = a 32-column direction strip row
    k = round(ang / (2 * math.pi / 32)) % 32
    return img.crop((k * 13, 0, k * 13 + 13, 13))
def edge_point(dx, dy, inset=9):
    t = min((320 - inset) / abs(dx) if dx else 1e9, (180 - inset) / abs(dy) if dy else 1e9)
    return 320 + dx * t, 180 + dy * t
mo = RS["marker_offset"]; mk = ld(SPEC["hud"]["markers"]["file"]); RRG = ld(RS["rings"]["file"])
def kl_scene(R, radius, cam, mons, telegraph=None, marker=None, reticle_at=None):
    global CX, CY
    CX, CY = 320 - cam[0], 180 - cam[1]
    sc = arena(R, radius, telegraph_frame=telegraph)
    arrows = 0
    for i, (n, wx, wy, view, col, hp) in enumerate(mons):
        x, y = CX + wx, CY + wy
        if -20 < x < 660 and -10 < y < 380:
            ri = RS["sheet"]["rows"].index(view)
            put(sc, RRG.crop((i * 24, RN.index(n) * 10, i * 24 + 24, RN.index(n) * 10 + 10)), x, y, RS["rings"]["pivot"])
            put(sc, RSH[n].crop((col * 40, ri * 44, col * 40 + 40, ri * 44 + 44)), x, y, RS["anchor"])
            put(sc, frame_of(mk, 7, 7, i), x + mo[n][0], y + mo[n][1], (3, 3)); hpbar(sc, x, y + mo[n][1] + 23, hp)
        else:
            dx, dy = x - 320, y - 180; ex, ey = edge_point(dx, dy)
            put(sc, rot_arrow(EA.crop((0, RN.index(n) * 13, 416, RN.index(n) * 13 + 13)), math.atan2(dy, dx)), ex, ey, (6, 6)); arrows += 1
    if marker: put(sc, frame_of(MM, 17, 11, marker[2]), CX + marker[0], CY + marker[1], (8, 5))
    if reticle_at: put(sc, frame_of(RT, 17, 17, reticle_at[2]), CX + reticle_at[0], CY + reticle_at[1], (8, 8))
    CX, CY = 320, 180
    return sc, arrows
kl = {}
# 2p Gate 1, R 288, round start: camera centred on own monkey (Patch at spawn -144,0), Cinder off-screen at +144? (on screen) -> pan to show arrow
sc, a = kl_scene(288, 288, (-144, 0), [("patch", -144, 0, "side_r", 2, 100), ("cinder", 144, 0, "side_r", 3, 100)], marker=(-90, -30, 1))
save_pair(sc, "kl_mockup_2p_R288_start"); kl["2p_start_arrows"] = a
sc, a = kl_scene(288, 288, (-280, 60), [("patch", -230, 40, "side_r", 3, 85), ("cinder", 144, 0, "front", 0, 100)], marker=(-200, 20, 0))
save_pair(sc, "kl_mockup_2p_R288_panned_edgearrow"); kl["2p_panned_arrows"] = a
# late round: ring r 60 telegraphing (step to 48), camera panned to (0,300) so no part of the ring is on screen -> telegraph arrow
sc, a = kl_scene(288, 60, (0, 300), [("patch", 20, 250, "back", 4, 45), ("cinder", -40, 20, "front", 0, 60)], telegraph=1)
put(sc, RWT["patch"].crop((80, 44, 120, 88)), 340, 130, RS["anchor"])
ex, ey = edge_point(0 - 0, (180 - 300 + 60) - 180 if False else -1)
put(sc, rot_arrow(TA.crop((0, 0, 416, 13)), -math.pi / 2), 320, 9, (6, 6))
save_pair(sc, "kl_mockup_2p_telegraph_offscreen_arrow"); kl["telegraph_arrow_shown"] = True
# 8p Gate 1 fixture, R 336, spawns at 168, all 8 roster monkeys, camera panned to (200,120)
m8 = []
for i, n in enumerate(RN):
    ang = math.radians(i * 45); m8.append((n, 168 * math.cos(ang), 168 * math.sin(ang), ["front", "side_r", "back"][i % 3], [0, 2, 3, 4, 1, 5, 0, 2][i], [100, 90, 75, 60, 45, 30, 100, 80][i]))
sc, a = kl_scene(336, 336, (0, 0), m8); save_pair(sc, "kl_mockup_8p_R336_center"); kl["8p_center_arrows"] = a
sc, a = kl_scene(336, 336, (200, 120), m8, reticle_at=(150, 60, 0)); save_pair(sc, "kl_mockup_8p_R336_panned_arrows"); kl["8p_panned_arrows"] = a
# select load screen 640x360: 4x2 cards, engine text mocked with PIL default font
ss = Image.new("RGBA", (640, 360), COL["leaf_dark"]); d5 = ImageDraw.Draw(ss)
cards_txt = {"boulder": ("Heavyweight", 115, "slowest; hardest to knock back"), "brutus": ("Bruiser", 115, "slightly slow; resists knockback; stronger Slam"),
  "tuck": ("Monk", 115, "slow; resists knockback; heals when unhurt"), "kip": ("Runner", 85, "fastest; knocked back the most"),
  "flick": ("Quickcaster", 85, "fast; shorter cooldowns; easily knocked away"), "sage": ("Longcaster", 85, "longer spell range; weak knockback resistance"),
  "patch": ("Survivor", 100, "normal speed and knockback; heals over time"), "cinder": ("Powercaster", 100, "stronger spells; longer cooldowns")}
order = ["boulder", "brutus", "tuck", "kip", "flick", "sage", "patch", "cinder"]
states = {"patch": 1, "cinder": 2, "brutus": 3}
for k, n in enumerate(order):
    x0, y0 = 50 + (k % 4) * 140, 22 + (k // 4) * 168
    ss.alpha_composite(frame_of(CD, 100, 150, states.get(n, 0), RN.index(n)), (x0, y0))
    ro, hp, tr = cards_txt[n]
    d5.text((x0 + 5, y0 + 3), f"{n.capitalize()}", fill=COL["fx_white"])
    words = f"{ro}, {hp} HP: {tr}".split(); ln, lines = "", []
    for w_ in words:
        if len(ln + " " + w_) > 15: lines.append(ln); ln = w_
        else: ln = (ln + " " + w_).strip()
    lines.append(ln)
    for li, t in enumerate(lines[:3]): d5.text((x0 + 8, y0 + 114 + li * 10), t, fill=COL["foam"])
d5.text((260, 4), "SELECT  20", fill=COL["fx_white"])
save_pair(ss, "kl_mockup_select_screen")
for nm in ("kl_mockup_2p_R288_start", "kl_mockup_8p_R336_panned_arrows", "kl_mockup_select_screen"):
    kl[f"{nm}_non_uniform_3x3_blocks"] = int3(Image.open(os.path.join(PV, nm + ".png")).convert("RGB"))
    if kl[f"{nm}_non_uniform_3x3_blocks"]: fail(f"{nm} not integer x3")
report["kl_mockups"] = kl
# proof sheet: cards, marker, arrows (8 angles, on water_deep and wood), tintable demo, telegraph, reticle; x4
pf = Image.new("RGBA", (420, 330), COL["water_deep"]); d6 = ImageDraw.Draw(pf)
pf.paste(Image.new("RGBA", (420, 60), COL["wood"]), (0, 270))
for k, n in enumerate(RN):
    pf.alpha_composite(CD.crop((0, k * 150, 400, k * 150 + 150)).resize((100, 37), Image.NEAREST), (2 + (k % 2) * 104, 2 + (k // 2) * 40)) if False else None
for k, n in enumerate(RN):
    for j in range(8):
        pf.alpha_composite(rot_arrow(EA.crop((0, k * 13, 416, k * 13 + 13)), j * math.pi / 4), (8 + j * 16, 8 + k * 16))
    pf.alpha_composite(EA.crop((13 * 3, k * 13, 13 * 4, k * 13 + 13)), (140, 8 + k * 16))
    t = TT.crop((13 * 5, 0, 13 * 6, 13)).copy(); fc = COL[f"{n}_fur"]
    tp = t.load()
    for yy in range(13):
        for xx in range(13):
            if tp[xx, yy][3]: tp[xx, yy] = fc
    t.alpha_composite(TT.crop((13 * 5, 13, 13 * 6, 26))); pf.alpha_composite(t, (160, 8 + k * 16))
    for jj in range(2): pf.alpha_composite(EA.crop((0, k * 13, 13, k * 13 + 13)), (180 + jj * 0, 278 + 0) if False else (180 + k * 16, 280))
for f in range(2): pf.alpha_composite(frame_of(TA, 13, 13, 0, f), (8 + f * 16, 150)); pf.alpha_composite(frame_of(TA, 13, 13, 0, f), (8 + f * 16, 300))
for f in range(4): pf.alpha_composite(frame_of(MM, 17, 11, f), (50 + f * 20, 150)); pf.alpha_composite(frame_of(MM, 17, 11, f), (50 + f * 20, 300))
for f in range(4): pf.alpha_composite(frame_of(RT, 17, 17, f), (140 + f * 20, 148)); pf.alpha_composite(frame_of(RT, 17, 17, f), (140 + f * 20, 296))
for k in range(8): pf.alpha_composite(frame_of(CD, 100, 150, k % 4, k).resize((50, 75), Image.NEAREST), (230 + (k % 4) * 47 if False else 205 + (k % 4) * 53, 8 + (k // 4) * 80))
pf.alpha_composite(CD.crop((0, 0, 400, 150)), (8, 175)) if False else None
for st in range(4): pf.alpha_composite(frame_of(CD, 100, 150, st, RN.index("patch")).resize((50, 75), Image.NEAREST), (8 + st * 53, 175))
pf4 = pf.resize((pf.width * 4, pf.height * 4), Image.NEAREST)
pf4.convert("RGB").save(os.path.join(PV, "kl_proof_cards_marker_arrows_reticle.png")); to_gray(pf4).convert("RGB").save(os.path.join(PV, "kl_proof_cards_marker_arrows_reticle_gray.png"))
# cards full sheet at x3 for review
CD.resize((CD.width * 2, CD.height * 2), Image.NEAREST).convert("RGB").save(os.path.join(PV, "kl_cards_sheet_x2.png"))

# ---------- Fix C: 5x7 font + card layout (verify_ui_font.py) ----------
import verify_ui_font
report["fixC"] = verify_ui_font.run(fail)

json.dump(report, open(os.path.join(PV, "verify_report.json"), "w"), indent=2)
print(json.dumps(report, indent=2))

# ---------- register hash check (runs after every output above is written) ----------
# Definition (QA run c9755d0): sha256 of the file bytes at `path` (repo-relative), first 12 lowercase hex chars,
# in the column whose header is "sha256 (12)". Columns are located by header name, never by index.
import hashlib, re
REPO = os.path.dirname(ART)
def register_mismatches():
    rows = [l.rstrip("\n") for l in open(os.path.join(REPO, "ASSET_REGISTER.md")) if l.startswith("| ")]
    hdr = [c.strip() for c in rows[0].split("|")]
    hi = hdr.index("sha256 (12)"); bad = []
    for l in rows[1:]:
        c = [x.strip() for x in l.split("|")]
        m = re.search(r"`([^`]+)`", l)
        if len(c) != len(hdr): bad.append(f"column count {len(c)} != {len(hdr)}: {l[:60]}"); continue
        if not m: continue
        fp = os.path.join(REPO, m.group(1))
        if not os.path.exists(fp): bad.append(f"missing file {m.group(1)}"); continue
        want = hashlib.sha256(open(fp, "rb").read()).hexdigest()[:12]
        if c[hi] != want: bad.append(f"{m.group(1)} register {c[hi]} actual {want}")
    return len(rows) - 1, bad
nrows, bad = register_mismatches()
print(f"REGISTER: {nrows} rows, {len(bad)} mismatches")
for b in bad: print("FAIL: register", b)
sys.exit(0 if ok and not bad else 1)
