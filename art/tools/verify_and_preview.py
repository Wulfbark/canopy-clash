"""Verify palette/sizes/grayscale separation and build previews (contact sheet, 1080p mockup, GIF)."""
import glob, itertools, json, math, os, sys
from PIL import Image, ImageDraw
from common import *
from gen_art import MARKERS, monkey, bolt, swipe, burst, shield, hit

ok = True; report = {}
def fail(msg):
    global ok; ok = False; print("FAIL:", msg)

palset = {v for v in COL.values()}
# 1) palette + alpha
files = sorted(glob.glob(os.path.join(ART, "sprites", "**", "*.png"), recursive=True))
for fpath in files:
    im = Image.open(fpath).convert("RGBA")
    bad = {p for p in im.getdata() if (p if p[3] else (0, 0, 0, 0)) not in palset}
    if any(0 < p[3] < 255 for p in im.getdata()): fail(f"{fpath}: semi-transparent pixels")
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
report["sizes_checked"] = len(exp)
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
tiles = Image.open(os.path.join(ART, SPEC["tiles"]["file"]))
T = lambda i: tiles.crop((i * 16, 0, i * 16 + 16, 16))
W, H = SPEC["logical_viewport"]; CX, CY, R = 320, 180, 136
scene = Image.new("RGBA", (W, H))
for ty in range(0, H, 16):
    for tx in range(0, W, 16): scene.paste(T(2 + ((tx // 16 + ty // 16) % 2)), (tx, ty))
fill = T(0).load(); edge = T(1).load(); spx = scene.load()
for y in range(H):
    for x in range(W):
        d = math.hypot(x + .5 - CX, y + .5 - CY)
        if d <= R:
            spx[x, y] = edge[0, min(3, int(R - d))] if R - d < 4 else fill[x % 16, y % 16]
        elif d <= R + 2: spx[x, y] = COL["foam"]
def put(img, x, y, pivot):
    scene.alpha_composite(img, (int(x - pivot[0]), int(y - pivot[1])))
views = ["front", "side_r", "back", "front", "side_r", "front", "back", "front"]
pos = []
for i, p in enumerate(PLAYERS):
    a = math.radians(i * 45 + 10); x, y = CX + math.cos(a) * 70, CY + math.sin(a) * 70; pos.append((x, y))
    im = monkey(views[i], "run" if i % 2 else "idle", i % 2, p).image()
    if i in (4,): im = im.transpose(Image.FLIP_LEFT_RIGHT)
    put(im, x, y, (16, 28))
put(shield(1).image(), *pos[1], (16, 28))
put(swipe("w", 2).image(), pos[0][0], pos[0][1] - 12, (32, 32))
put(burst("n", 2).image(), pos[3][0], pos[3][1] - 12, (56, 56))
put(bolt("e", 1).image(), pos[5][0] + 30, pos[5][1] - 12, (8, 8))
put(hit(1).image(), pos[6][0], pos[6][1] - 14, (8, 8))
s = SPEC["display_scale"]
mock = scene.resize((W * s, H * s), Image.NEAREST)
mock.save(os.path.join(PV, "mockup_1080p_8monkeys.png"))
to_gray(mock).convert("RGB").save(os.path.join(PV, "mockup_1080p_8monkeys_gray.png"))
# contact sheet (grayscale, 2x, on mid-grey)
items = [os.path.join(ART, SPEC["monkey"]["file"].format(n=p["n"])) for p in PLAYERS] + [os.path.join(ART, SPEC["tiles"]["file"])] + \
        [os.path.join(ART, SPEC["fx"]["file"].format(name=n)) for n in ("bolt", "knockback", "shield", "hit", "splash", "swipe", "burst")]
ims = [Image.open(f).convert("RGBA") for f in items]
sc = 2; cw = 4 * 1100; pad = 12
# simple shelf packing
x = y = pad; rowh = 0; placements = []
for im in ims:
    w, h = im.width * sc, im.height * sc
    if x + w + pad > 1600: x = pad; y += rowh + pad + 14; rowh = 0
    placements.append((x, y + 14)); x += w + pad; rowh = max(rowh, h)
cs = Image.new("RGBA", (1600, y + rowh + pad + 14), (128, 128, 128, 255)); dr = ImageDraw.Draw(cs)
for (px, py), im, f in zip(placements, ims, items):
    cs.alpha_composite(im.resize((im.width * sc, im.height * sc), Image.NEAREST), (px, py))
    dr.text((px, py - 13), os.path.basename(f), fill=(0, 0, 0, 255))
to_gray(cs).convert("RGB").save(os.path.join(PV, "contact_sheet_gray.png"))
cs.convert("RGB").save(os.path.join(PV, "contact_sheet_color.png"))
# GIF: 8 players, front idle x3, run x2, side run x2, splash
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
