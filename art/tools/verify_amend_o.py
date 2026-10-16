"""AMEND-O checks + mockups (called from verify_and_preview.py): 2x coconut, Coconut Bomb FX + shake spec, crater fade,
D-pick toggle on the Fix C select screen, elongated mud (Q-O11) render rules, HUD icons. Mockups = 640x360 view at x3 + Rec.709 gray."""
import json, math, os
from PIL import Image
from common import COL, ART, SPEC, lum, to_gray
import pixfont as P
import amend_o as O
REPO = os.path.dirname(ART); PV = os.path.join(ART, "preview"); W, H = SPEC["logical_viewport"]
ld = lambda rel: Image.open(os.path.join(ART, rel)).convert("RGBA")
def fr(img, fw, fh, c, r=0): return img.crop((c * fw, r * fh, c * fw + fw, r * fh + fh))
def put(sc, img, x, y, pv): sc.alpha_composite(img, (int(round(x - pv[0])), int(round(y - pv[1]))))
def opaque(img): return [(x, y) for y in range(img.height) for x in range(img.width) if img.getpixel((x, y))[3]]
def save_pair(sc, name):
    s3 = SPEC["display_scale"]; m = sc.resize((sc.width * s3, sc.height * s3), Image.NEAREST)
    m.convert("RGB").save(os.path.join(PV, name + ".png")); to_gray(m).convert("RGB").save(os.path.join(PV, name + "_gray.png"))
    return [f"art/preview/{name}.png", f"art/preview/{name}_gray.png"]
def int3(path):
    im = Image.open(path).convert("RGB"); px = im.load(); bad = 0
    for y in range(0, im.height, 3):
        for x in range(0, im.width, 3):
            if len({px[x + i, y + j] for i in range(3) for j in range(3)}) > 1: bad += 1
    return bad

A = SPEC["abilities"]; FL = SPEC["floor"]; UI = SPEC["ui"]
FLOOR = ld(FL["file"]); TIL = ld(SPEC["tiles"]["file"]); RIM = ld(SPEC["arena"]["rim_strip"]["file"]); MFX = ld(FL["mud_ring_fx"]["file"])
GV = [fr(FLOOR, 16, 16, k, 0).load() for k in range(6)]; MF = [fr(FLOOR, 16, 16, k, 1).load() for k in range(2)]
def scene(R, radius, cam, muds=(), tele=None):
    sc = Image.new("RGBA", (W, H)); spx = sc.load(); rp = RIM.load(); mp = MFX.load(); RW = SPEC["arena"]["ring_width_wu"]
    w0, w1 = fr(TIL, 16, 16, 2).load(), fr(TIL, 16, 16, 3).load()
    for y in range(H):
        for x in range(W):
            wx, wy = x - W // 2 + cam[0], y - H // 2 + cam[1]; d = math.hypot(wx + .5, wy + .5)
            if d > radius:
                spx[x, y] = (w0 if ((wx // 16) + (wy // 16)) % 2 else w1)[wx % 16, wy % 16]; continue
            gx, gy = int(wx + 4096), int(wy + 4096); th = ((gx // 16 * 73856093) ^ (gy // 16 * 19349663))
            c = GV[th % 6][gx % 16, gy % 16]; onmud = False
            for circ in muds:
                if O.inside(circ, wx + .5, wy + .5):
                    onmud = True
                    edge = any(not O.inside(circ, wx + .5 + dx, wy + .5 + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                    c = COL["mud_dark"] if edge else MF[th % 2][gx % 16, gy % 16]
            inward = radius - d; u = int((math.atan2(wy + .5, wx + .5) + math.pi) * max(d, 1)) % 64
            if tele is not None and inward < RW:
                oc = (mp if onmud else ld_ringfx)[u, tele * 12 + int(inward)]
                if oc[3]: c = oc
            if inward < 8:
                rc = rp[u, int(inward)]
                if rc[3]: c = rc
            spx[x, y] = c
    return sc
ld_ringfx = ld(SPEC["arena"]["ring_fx"]["file"]).load()
RS = {n: ld(SPEC["roster"]["sheet"]["file"].format(name=n)) for n in SPEC["roster"]["characters"]}
def mon(sc, n, x, y, cam, col=0, row=0):
    put(sc, fr(RS[n], 40, 44, col, row), x - cam[0] + W // 2, y - cam[1] + H // 2, SPEC["roster"]["anchor"])
ICS = ld(A["icons"]["file"])
def hud(sc, slots):
    x0 = W // 2 - len(slots) * 12
    for i, (key, row, col) in enumerate(slots):
        sc.alpha_composite(fr(ICS, 18, 18, col, A["icons"]["rows"].index(row)), (x0 + i * 24, H - 30))
        P.draw(sc, "57", x0 + i * 24 + 6, H - 10, key, COL["fx_white"])

def run(fail):
    rep = {}; outs = []
    # 1) coconut 2x
    cf = ld(A["coconut_flight"]["file"]); f0 = fr(cf, 32, 32, 0, 0); pv = A["coconut_flight"]["pivot"]
    body = [(x, y) for (x, y) in opaque(f0) if math.hypot(x - pv[0], y - pv[1]) <= 7]
    fill = [(x, y) for (x, y) in body if f0.getpixel((x, y))[:3] != COL["outline"][:3]]
    req = math.sqrt(len(fill) / math.pi); rout = math.sqrt(len(body) / math.pi)
    old_fill_eq = math.sqrt(21 / math.pi)
    rep["coconut"] = {"frame": A["coconut_flight"]["frame"], "fill_px": len(fill), "fill_r_eq_px": round(req, 2), "incl_outline_r_eq_px": round(rout, 2), "hit_radius_wu": A["coconut_flight"]["hit_radius_wu"],
                      "fill_width_px": max(x for x, _ in fill) - min(x for x, _ in fill) + 1, "luma_fur_dark_vs_grass": round(lum(COL["grass"]) - lum(COL["fur_dark"]), 1), "luma_fur_dark_vs_mud": round(lum(COL["mud"]) - lum(COL["fur_dark"]), 1)}
    if not (4.0 <= req <= 5.2): fail(f"coconut fill r_eq {req:.2f} not ~4.6")
    if A["coconut_flight"]["hit_radius_wu"] != 4.6: fail("coconut hit radius spec")
    # 2) bomb
    bs = ld(A["coconut_bomb"]["file"]); fr_ = [fr(bs, 48, 48, i) for i in range(16)]; c = 24
    reach = [round(max(math.hypot(x - c, y - c) for x, y in opaque(f)) if opaque(f) else 0, 1) for f in fr_]
    flash0 = [p for p in opaque(fr_[0]) if fr_[0].getpixel(p)[:3] in (COL["fx_white"][:3], COL["fx_bolt"][:3])]
    flash_r = max(math.hypot(x - c, y - c) for x, y in flash0)
    shard_px = [sum(1 for p in opaque(f) if f.getpixel(p)[:3] in (COL["wood_dark"][:3], COL["fur_dark"][:3])) for f in fr_]
    sand_r = [round(max([math.hypot(x - c, y - c) for x, y in opaque(f) if f.getpixel((x, y))[:3] == COL["sand"][:3]] or [0]), 1) for f in fr_]
    milk_px = [sum(1 for p in opaque(f) if f.getpixel(p)[:3] in (COL["foam"][:3],)) for f in fr_]
    rep["coconut_bomb"] = {"frames": 16, "ticks_per_frame": 2, "unique_frames": len({f.tobytes() for f in fr_}), "flash_r_px_frame0": round(flash_r, 2), "blast_radius_wu": A["coconut_bomb"]["radius_wu"],
        "shards": len(O.SHARDS), "shard_px_by_frame": shard_px, "milk_px_by_frame": milk_px, "dust_ring_r_by_frame": sand_r, "max_reach_by_frame": reach,
        "luma_vs_grass": {k: round(lum(COL[k]) - lum(COL["grass"]), 1) for k in ("fx_white", "fx_bolt", "foam", "sand", "wood_dark", "fur_dark", "outline")},
        "screen_shake": A["coconut_bomb"]["screen_shake"]}
    if abs(flash_r - 21) > 1: fail(f"bomb flash radius {flash_r}")
    if not (20 <= sand_r[15] <= 21.5): fail(f"dust ring end radius {sand_r[15]}")
    if any(shard_px[i] == 0 for i in range(2, 11)) or any(shard_px[i] for i in range(11, 16)): fail("shard timing (t0-20)")
    if any(sand_r[i] for i in range(2)) or any(not sand_r[i] for i in range(2, 16)): fail("dust ring timing (t4-30)")
    ss = A["coconut_bomb"]["screen_shake"]
    if len(ss["offsets_by_tick"]) != ss["ticks"] or max(max(abs(a), abs(b)) for a, b in ss["offsets_by_tick"]) != ss["amplitude_px"]: fail("shake spec")
    # 3) crater
    cr = ld(A["coconut_bomb_crater"]["file"]); cnt = {}; lm = {}
    for ri, row in enumerate(A["coconut_bomb_crater"]["rows"]):
        cnt[row] = [len(opaque(fr(cr, 32, 32, s, ri))) for s in range(6)]
        px = [fr(cr, 32, 32, 0, ri).getpixel(p) for p in opaque(fr(cr, 32, 32, 0, ri))]
        lm[row] = round(sum(lum(p) for p in px) / len(px), 1)
        if any(b >= a for a, b in zip(cnt[row], cnt[row][1:])): fail(f"crater fade not monotonic {row}")
    rep["crater"] = {"px_by_stage_s0_to_s5": cnt, "s5_over_s0": {k: round(v[5] / v[0], 3) for k, v in cnt.items()}, "mean_luma_s0": lm, "floor_luma": {"grass": round(lum(COL["grass"]), 1), "mud": round(lum(COL["mud"]), 1)},
                     "fade_ticks": A["coconut_bomb_crater"]["fade_ticks"], "stage_at_tick": {"0": "s0", "300": "s3", "599": "s5", "600": "removed"}}
    # 4) toggle
    tg = UI["d_pick_toggle"]; ts = ld(tg["file"]); lb = tg["layout"]["label_box"]
    wl, wb = P.measure("57", "Lightning"), P.measure("57", "Bananarang")
    fits = max(wl, wb) <= lb[2]; card_rows_y = [22, 190]; tb = [y + 152 + 14 for y in card_rows_y]
    gap_ok = tb[0] <= card_rows_y[1] and tb[1] <= H
    def tile_l(row, rect):
        im = fr(ts, 100, 14, 0, row); x, y, w, h = rect; px = [im.getpixel((xx, yy)) for yy in range(y + 1, y + h - 1) for xx in range(x + 1, x + w - 1)]
        return round(sum(lum(p) for p in px) / len(px), 1)
    rep["d_pick_toggle"] = {"frame": tg["frame"], "label_px": {"Lightning": wl, "Bananarang": wb}, "label_box_w": lb[2], "fits": fits, "toggle_bottoms_y": tb, "next_row_top_y": card_rows_y[1], "screen_h": H, "fits_under_cards": gap_ok,
        "tile_mean_luma": {"lit": tile_l(0, tg["layout"]["tile_lightning"]), "dim": tile_l(0, tg["layout"]["tile_bananarang"]), "lit_locked": tile_l(2, tg["layout"]["tile_lightning"])},
        "unique_states": len({fr(ts, 100, 14, 0, r).tobytes() for r in range(len(tg["rows"]))})}
    if not fits: fail("toggle label overflow")
    if not gap_ok: fail("toggle does not fit under cards")
    if rep["d_pick_toggle"]["unique_states"] != len(tg["rows"]): fail("toggle states not distinct")
    # 5) mud shape stats (Q-O11) + lip rule
    ns = {3: 0, 4: 0, 5: 0}; Ls = []; Ex = []; fat = []; disc = 0; N = 20000; tries = []
    for s_ in range(N):
        circ, L, rotn = O.mud_shape(s_, tries); ns[len(circ)] += 1; Ls.append(L); Ex.append(O.extent_length(circ, rotn)); fat.append(2 * max(r for _, _, r in circ)); disc += not O.connected(circ)
        ux, uy = math.cos(rotn), math.sin(rotn)   # cap applies to the axis offset (perp jitter is separate, Q-O11)
        if any(abs((b[0] - a[0]) * ux + (b[1] - a[1]) * uy) > 0.9 * (a[2] + b[2]) + 1e-6 for a, b in zip(circ, circ[1:])): fail(f"mud offset cap seed {s_}")
    rr = sum(1 for t in tries if t); 
    rep["mud_shape"] = {"samples": N, "circle_count": ns, "length_rule_wu": [round(min(Ls), 2), round(max(Ls), 2)], "length_extent_wu": [round(min(Ex), 2), round(max(Ex), 2)],
        "fat_width_wu": [round(min(fat), 1), round(max(fat), 1)], "split_shapes": disc, "rerolled_seeds": rr, "rerolled_pct": round(100 * rr / N, 2), "max_tries_used": max(tries) + 1,
        "offset_cap": "0.9 x (r_prev + r_next)"}
    if disc: fail(f"{disc} split mud shapes")
    if min(Ls) < 60 - 1e-6 or max(Ls) > 80 + 1e-6: fail("mud length out of 60-80")
    fb = os.path.join(REPO, "proposals", "O-reference-fallback-layouts.json")   # PM file, read only
    if os.path.exists(fb):
        lay = json.load(open(fb))["layouts"]; pt = []; bad = []
        for key, objs in lay.items():
            for i, o in enumerate(objs):
                if o.get("kind") != "mud": continue
                cc = [(c_["x"], c_["y"], c_["r"]) for c_ in o["circles"]]
                ext = O.extent_length([(x - o["x"], y - o["y"], r) for x, y, r in cc], o["rotation_rad"])
                ux, uy = math.cos(o["rotation_rad"]), math.sin(o["rotation_rad"])
                capok = all(abs((b[0] - a[0]) * ux + (b[1] - a[1]) * uy) <= 0.9 * (a[2] + b[2]) + 1e-2 for a, b in zip(cc, cc[1:]))
                row = {"layout": key, "i": i, "k": len(cc), "length_wu": o.get("length_wu"), "extent_wu": round(ext, 2), "connected": O.connected(cc), "cap_ok": capok}
                pt.append(row)
                if not (row["connected"] and capok and 60 - .05 <= o.get("length_wu", ext) <= 80 + .05 and len(cc) in (3, 4, 5)): bad.append(row)
        fbrep = {"file": "proposals/O-reference-fallback-layouts.json (PM, read only, not committed)", "mud_patches": len(pt), "split": sum(not r["connected"] for r in pt),
            "over_cap": sum(not r["cap_ok"] for r in pt), "length_range": [min(r["length_wu"] for r in pt), max(r["length_wu"] for r in pt)], "failing": bad}
        if bad: fail(f"PM fallback mud patches failing: {len(bad)}")
        print("FALLBACK_CHECK:", json.dumps(fbrep))   # stdout only: the PM file is not in the repo, so it stays out of verify_report.json (hash-stable on a clean checkout)
    else: print("FALLBACK_CHECK: file not present (PM file, untracked; skipped)")
    # 5b) teleport (G3-AC16)
    tp = A["teleport"]; ti = ld(tp["file"]); tpv = tp["pivot"]
    def stats(r, c_):
        im = fr(ti, 32, 32, c_, r); op = [p for p in opaque(im) if im.getpixel(p)[:3] != COL["outline"][:3]]
        return len(op), round(max([math.hypot(x - tpv[0], (y - tpv[1]) / 0.45) for x, y in op] or [0]), 1)
    dep = [stats(0, c_) for c_ in range(6)]; arr = [stats(1, c_) for c_ in range(6)]
    def sil(r, c_): return {p for p in opaque(fr(ti, 32, 32, c_, r))}
    iou = [round(len(sil(0, c_) & sil(1, c_)) / max(1, len(sil(0, c_) | sil(1, c_))), 3) for c_ in range(6)]
    rep["teleport"] = {"frames": 6, "ticks_per_frame": 2, "depart_px_by_frame": [a for a, _ in dep], "arrive_px_by_frame": [a for a, _ in arr], "depart_vs_arrive_iou_by_frame": iou, "max_iou": max(iou),
        "luma_vs_grass": {k: round(lum(COL[k]) - lum(COL["grass"]), 1) for k in ("fx_white", "fx_shield", "outline")}, "range_wu": 72, "cast": "instant, no cast frames"}
    if max(iou) > 0.5: fail(f"teleport depart/arrive too similar (IoU {max(iou)})")
    if len({fr(ti, 32, 32, c_, r).tobytes() for r in range(2) for c_ in range(6)}) != 12: fail("teleport frames not unique")
    # 6) icons
    rep["hud_icons"] = {"rows": A["icons"]["rows"], "sheet": A["icons"]["sheet"], "lightning_bolt_luma": round(lum(COL["fx_bolt"]), 1), "icon_bg_luma": round(lum(COL["hp_empty"]), 1)}

    # ---------- mockups ----------
    R = 300; cam = (0, 40)
    caster, tgt = (-90, 60), (60, 30); coco = (-10, 48)
    mons = [("cinder", *caster, 0, 2), ("kip", *tgt, 0, 0), ("tuck", 20, 100, 0, 0), ("sage", -150, -10, 0, 0)]
    base = scene(R, R, cam)
    LL = ld(A["lightning_line"]["file"]); BM = bs; CR = cr
    def blit_w(sc, img, wx, wy, pv): put(sc, img, wx - cam[0] + W // 2, wy - cam[1] + H // 2, pv)
    for t in (0, 4, 12, 20, 30):
        sc = base.copy()
        for n, x, y, col, row in mons: mon(sc, n, x, y, cam, col, row)
        if t == 0:   # lightning from the caster's hand to the coconut (line drawn this tick only)
            seg = fr(LL, 16, 11, 0, 0); x0 = caster[0] + 8
            for k in range(0, int(coco[0] - x0) - 4, 16): blit_w(sc, seg.crop((0, 0, min(16, int(coco[0] - x0) - 4 - k), 11)), x0 + k, coco[1], (0, 5))
        blit_w(sc, fr(BM, 48, 48, min(15, t // 2)), *coco, (24, 24))
        dx, dy = A["coconut_bomb"]["screen_shake"]["offsets_by_tick"][t] if t < 8 else (0, 0)
        if dx or dy: sh = Image.new("RGBA", (W, H)); sh.alpha_composite(sc, (dx, dy)); sc = sh
        hud(sc, [("G", "coconut", 1), ("D", "lightning", 1 + min(7, t // 6))])
        outs += save_pair(sc, f"o_bomb_t{t:02d}")
    # crater on grass and on mud at ticks 0 / 300 / 600
    mud_c = [(cx_ + 110, cy_ + 50, r_) for cx_, cy_, r_ in O.mud_shape(4)[0]]
    base2 = scene(R, R, cam, muds=[mud_c])
    for t in (0, 300, 600):
        sc = base2.copy(); st = t // 100
        for (wx, wy, row) in ((-60, 40, 0), (mud_c[0][0], mud_c[0][1], 1)):
            if st < 6: blit_w(sc, fr(CR, 32, 32, st, row), wx, wy, (16, 16))
        mon(sc, "patch", -120, 80, cam); mon(sc, "brutus", 30, 110, cam)
        outs += save_pair(sc, f"o_crater_t{t:03d}")
    # elongated mud: one patch clipped by the shoreline (rim over mud), one in the doomed band with the pale-crack telegraph
    R3 = 252; rad = 252; best = None
    for s in range(200):
        circ, L, rotn = O.mud_shape(s)
        if len(circ) >= 4 and abs(math.cos(rotn)) > 0.8: best = circ; break
    shore = [(x - 238, y + 50, r) for x, y, r in best]           # pushed past the edge (rings already sunk: clipped)
    band = [(x + 40, y + 205, r) for x, y, r in O.mud_shape(9)[0]]
    cam3 = (-80, 110)
    sc = scene(R3, rad, cam3, muds=[shore, band], tele=0)
    for n, x, y in (("patch", -150, 60), ("kip", -40, 190), ("sage", 30, 120), ("flick", -210, 150)): mon(sc, n, x, y, cam3)
    outs += save_pair(sc, "o_mud_elongated_shore_telegraph")
    sc = scene(R3, rad, cam3, muds=[shore, band], tele=3)
    for n, x, y in (("patch", -150, 60), ("kip", -40, 190), ("sage", 30, 120), ("flick", -210, 150)): mon(sc, n, x, y, cam3)
    outs += save_pair(sc, "o_mud_elongated_shore_flash")
    # teleport (Gate 3): depart at A, arrive at B = A + 72 WU along aim, ticks 0 / 4 / 8
    TI = ld(A["teleport"]["file"]); camt = (0, 40); Apt, Bpt = (-60, 70), (12, 40)
    Bpt = (Apt[0] + 72 * math.cos(math.radians(-22.6)), Apt[1] + 72 * math.sin(math.radians(-22.6)))
    baset = scene(R, R, camt)
    for t in (0, 4, 8):
        sc = baset.copy(); mon(sc, "flick", 80, 110, camt); mon(sc, "boulder", -150, 10, camt)
        put(sc, fr(TI, 32, 32, t // 2, 0), Apt[0] - camt[0] + W // 2, Apt[1] - camt[1] + H // 2, A["teleport"]["pivot"])
        mon(sc, "sage", *Bpt, camt)
        put(sc, fr(TI, 32, 32, t // 2, 1), Bpt[0] - camt[0] + W // 2, Bpt[1] - camt[1] + H // 2, A["teleport"]["pivot"])
        hud(sc, [("G", "coconut", 0), ("D", "lightning", 0), ("R", "teleport", 1 + t // 4), ("F", "canopy_slam", 0)])
        outs += save_pair(sc, f"o_teleport_t{t:02d}")
    rep["teleport"]["mockup_jump_wu"] = round(math.hypot(Bpt[0] - Apt[0], Bpt[1] - Apt[1]), 2)
    # select screen with D-pick toggles (Fix C text)
    CD = ld(UI["cards"]["file"]); RN = UI["cards"]["rows"]; L = UI["cards"]["layout"]
    ch = json.load(open(os.path.join(REPO, "data/characters.json")))
    ss = Image.new("RGBA", (W, H), COL["leaf_dark"]); order = ["boulder", "brutus", "tuck", "kip", "flick", "sage", "patch", "cinder"]
    cstate = {"patch": 1, "cinder": 2, "brutus": 3}; tstate = {"patch": 1, "cinder": 2, "brutus": 4, "kip": 1, "sage": 3}
    for k, n in enumerate(order):
        x0, y0 = 50 + (k % 4) * 140, 22 + (k // 4) * 168
        cc = fr(CD, 100, 150, cstate.get(n, 0), RN.index(n)).copy(); c_ = ch["characters"][n]
        P.draw(cc, "57", L["name_text"]["pos"][0], L["name_text"]["pos"][1], c_["name"].upper(), COL["foam"])
        for li, ln in enumerate(P.wrap("57", ch["card_format"].format(**c_), L["body_text"]["max_width"])): P.draw(cc, "57", L["body_text"]["pos"][0], L["body_text"]["pos"][1] + li * 9, ln, COL["foam"])
        ss.alpha_composite(cc, (x0, y0))
        r = tstate.get(n, 0); tgi = fr(ts, 100, 14, 0, r).copy()
        if tg["rows"][r] != "disabled":
            lab = "Lightning" if tg["rows"][r].startswith("lightning") else "Bananarang"
            P.draw(tgi, "57", lb[0] + (lb[2] - P.measure("57", lab)) // 2, tg["layout"]["label"]["y"], lab, COL["fx_white"])
        ss.alpha_composite(tgi, (x0, y0 + 152))
    P.draw(ss, "57", 262, 6, "SELECT  20", COL["fx_white"])
    outs += save_pair(ss, "o_select_d_pick_toggle")
    # proof sheet x4: coconut old-vs-2x on grass, bomb frames, crater stages, lightning, toggles, icons
    pf = Image.new("RGBA", (420, 300), COL["grass"])
    for i in range(4): pf.alpha_composite(fr(cf, 32, 32, i, 0), (4 + i * 34, 4))
    mon(pf, "kip", 160 - W // 2, 40 - H // 2, (0, 0))
    for i in range(16): pf.alpha_composite(fr(bs, 48, 48, i), (4 + (i % 8) * 50, 42 + (i // 8) * 50))
    for r in range(2):
        for s in range(6): pf.alpha_composite(fr(cr, 32, 32, s, r), (4 + s * 34 + r * 210, 146))
    for r in range(3): pf.alpha_composite(fr(LL, 16, 11, 0, r).resize((16, 11)), (4 + r * 20, 182))
    for r in range(5): pf.alpha_composite(fr(ts, 100, 14, 0, r), (70 + (r % 2) * 104, 182 + (r // 2) * 16))
    for r in range(len(A["icons"]["rows"])):
        for cc_ in (0, 1, 5, 9): pf.alpha_composite(fr(ICS, 18, 18, cc_, r), (290 + [0, 1, 5, 9].index(cc_) * 20, 160 + r * 20 - 4 if r < 4 else 0))
    TI = ld(A["teleport"]["file"])
    for r in range(2):
        for c_ in range(6): pf.alpha_composite(fr(TI, 32, 32, c_, r), (4 + c_ * 34 + r * 210, 262))
    p4 = pf.resize((pf.width * 4, pf.height * 4), Image.NEAREST)
    p4.convert("RGB").save(os.path.join(PV, "o_proof_sprites_x4.png")); to_gray(p4).convert("RGB").save(os.path.join(PV, "o_proof_sprites_x4_gray.png"))
    outs += ["art/preview/o_proof_sprites_x4.png", "art/preview/o_proof_sprites_x4_gray.png"]
    bad = {o: int3(os.path.join(REPO, o)) for o in outs if "proof" not in o and not o.endswith("_gray.png")}
    if any(bad.values()): fail(f"AMEND-O mockups not integer x3: {bad}")
    rep["mockups"] = outs; rep["mockups_non_uniform_3x3_blocks"] = sum(bad.values())
    return rep
