"""Fix C checks + proof: 5x7 font atlas/metrics and select cards with the real K text (called from verify_and_preview.py)."""
import json, os
from PIL import Image, ImageDraw
import pixfont as P
from common import COL, ART, SPEC, to_gray
REPO = os.path.dirname(ART)
def run(fail):
    rep = {}; u = SPEC["ui"]; f5 = u["font_5x7"]; L = u["cards"]["layout"]
    at = Image.open(os.path.join(ART, f5["file"])).convert("RGBA"); meta = json.load(open(os.path.join(ART, f5["metrics"])))
    if list(at.size) != f5["atlas"] or meta["atlas"]["size"] != f5["atlas"]: fail("font atlas size")
    vals = {p for p in at.get_flattened_data()}
    if any(p[3] not in (0, 255) for p in vals) or {p for p in vals if p[3]} - {COL["fx_white"]}: fail("font atlas not palette-locked / has AA")
    ch = json.load(open(os.path.join(REPO, "data/characters.json")))
    need = set("".join(ch["card_format"].format(**c) + c["name"].upper() for c in ch["characters"].values()))
    miss = sorted(need - set(meta["char_map"]))
    if miss: fail(f"font missing glyphs {miss}")
    rep["font"] = {"glyphs": len(meta["char_map"]), "cell": meta["cell"], "advance": meta["advance"], "baseline": meta["baseline"], "line_height": meta["line_height"], "missing_for_card_text": miss}
    cards = Image.open(os.path.join(ART, u["cards"]["file"])).convert("RGBA")
    if list(cards.size) != u["cards"]["sheet"]: fail("cards sheet size")
    tx, ty, tw, th = L["text_panel"]; bt = L["body_text"]; nt = L["name_text"]; ov = {}
    TXT = COL["foam"]
    rows = u["cards"]["rows"]; states = u["cards"]["cols"]
    big = Image.new("RGBA", (len(states) * 104 + 4, len(rows) * 154 + 4), COL["outline"])
    for ri, k in enumerate(rows):
        c = ch["characters"][k]; text = ch["card_format"].format(**c); lines = P.wrap("57", text, bt["max_width"])
        widest = max(P.measure("57", ln) for ln in lines); hdr_w = P.measure("57", c["name"].upper())
        bottom = bt["pos"][1] + (len(lines) - 1) * bt["line_pitch"] + 9   # incl. descender rows
        ok = len(lines) <= bt["max_lines"] and widest <= bt["max_width"] and bottom <= ty + th and hdr_w <= nt["max_width"] - 2 and bt["pos"][0] + widest <= tx + tw
        ov[k] = {"lines": len(lines), "widest_px": widest, "text_bottom_y": bottom, "panel_bottom_y": ty + th, "header_px": hdr_w, "fits": ok}
        if not ok: fail(f"card text overflow {k}")
        for si, st in enumerate(states):
            cc = cards.crop((si * 100, ri * 150, si * 100 + 100, ri * 150 + 150)).copy()
            P.draw(cc, "57", nt["pos"][0], nt["pos"][1], c["name"].upper(), TXT)
            for li, ln in enumerate(lines): P.draw(cc, "57", bt["pos"][0], bt["pos"][1] + li * bt["line_pitch"], ln, TXT)
            big.alpha_composite(cc, (4 + si * 104, 4 + ri * 154))
    rep["cards_overflow"] = ov
    pv = os.path.join(ART, "preview"); b3 = big.resize((big.width * 3, big.height * 3), Image.NEAREST)
    b3.convert("RGB").save(os.path.join(pv, "fixC_cards_all8_all_states_x3.png")); to_gray(b3).convert("RGB").save(os.path.join(pv, "fixC_cards_all8_all_states_x3_gray.png"))
    at.resize((at.width * 6, at.height * 6), Image.NEAREST).save(os.path.join(pv, "fixC_font_5x7_atlas_x6.png"))
    return rep
