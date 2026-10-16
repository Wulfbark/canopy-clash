"""Card legibility proof (A): as-built 6 px vector text vs 3x5 and 5x7 bitmap options, x3."""
import json, os
from PIL import Image, ImageDraw
import pixfont as P
from common import COL, ART
REPO = os.path.dirname(ART)
ch = json.load(open(os.path.join(REPO, "data/characters.json"))); cards = Image.open(os.path.join(ART, "sprites/ui/ui_select_cards_sheet.png")).convert("RGBA")
rows = ["boulder", "brutus", "tuck", "patch", "cinder", "sage", "flick", "kip"]
TXT = (0xf4, 0xf4, 0xe8, 255); OUT = (0x14, 0x0c, 0x1c, 255)
text = lambda k: ch["card_format"].format(**ch["characters"][k])
def card_b(k):   # option B: current art + 3x5 caps in the existing 88x33 panel; header 5x7
    c = cards.crop((0, rows.index(k) * 150, 100, rows.index(k) * 150 + 150)).copy()
    P.draw(c, "57", 5, 4, ch["characters"][k]["name"].upper(), TXT)
    for i, ln in enumerate(P.wrap("35", text(k), 86)): P.draw(c, "35", 7, 115 + i * 7, ln, TXT)
    return c
def card_c(k):   # option C: re-laid card: portrait x1, text panel 6,64,88,82 with 5x7 mixed case at 9 px pitch
    src = cards.crop((0, rows.index(k) * 150, 100, rows.index(k) * 150 + 150))
    c = src.copy(); d = ImageDraw.Draw(c)
    d.rectangle((8, 19, 91, 146), fill=COL["wood"]); d.rectangle((8, 17, 91, 61), fill=COL["leaf_dark"])   # portrait box 84x45
    mon = src.crop((10, 20, 90, 108)).resize((40, 44), Image.NEAREST)      # back to x1 (exact: x2 art downsampled by 2)
    c.alpha_composite(mon, (30, 17)); d.rectangle((6, 64, 93, 145), fill=COL["wood_dark"])
    P.draw(c, "57", 5, 4, ch["characters"][k]["name"].upper(), TXT)
    for i, ln in enumerate(P.wrap("57", text(k), 84)): P.draw(c, "57", 8, 67 + i * 9, ln, TXT)
    return c
def as_built():
    im = Image.open(os.path.join(REPO, "proof/g1_select_screen_1920x1080.png")).convert("RGBA").resize((640, 360), Image.NEAREST)
    return im.crop((90, 26, 190, 176))   # first card = Boulder
if __name__ == "__main__":
    S = 3; ks = ["boulder", "flick"]
    W = 12 + 4 * (100 * S + 16); H = 40 + 150 * S + 30 + 150 * S + 150
    pf = Image.new("RGBA", (W, H), (0x22, 0x22, 0x28, 255)); d = ImageDraw.Draw(pf)
    cols = [("A as built: Godot fallback (vector, AA) 6 px", lambda k: as_built() if k == "boulder" else None),
            ("B: 3x5 bitmap caps, 7 px pitch, current panel", card_b), ("C: 5x7 bitmap, portrait x1, panel 88x82", card_c)]
    for ci, (lab, fn) in enumerate(cols):
        x = 12 + ci * (100 * S + 16); d.text((x, 8), lab, fill=(255, 255, 255, 255))
        for ri, k in enumerate(ks):
            c = fn(k)
            if c is not None: pf.alpha_composite(c.resize((100 * S, 150 * S), Image.NEAREST), (x, 30 + ri * (150 * S + 20)))
            else: d.text((x, 30 + ri * (150 * S + 20) + 200), "(build proof shows Boulder only)", fill=(200, 200, 200, 255))
    # glyph test strip "e a s c o 1 l I i , ; :" at 1x and x6 in each bitmap font
    y0 = 30 + 2 * (150 * S + 20) + 4; test = "eascol1lIi,;:85"
    for fi, f in enumerate(("35", "57")):
        strip = Image.new("RGBA", (P.measure(f, test) + 4, 11), COL["wood_dark"]); P.draw(strip, f, 2, 2, test, TXT)
        pf.alpha_composite(strip.resize((strip.width * 6, strip.height * 6), Image.NEAREST), (12 + fi * 640, y0)); d.text((12 + fi * 640, y0 + 70), f"{f[0]}x{f[1]} glyph test x6", fill=(255, 255, 255, 255))
    pv = os.path.join(ART, "preview"); pf.convert("RGB").save(os.path.join(pv, "card_text_legibility_x3.png"))
    for nm, fn in (("B", card_b), ("C", card_c)):
        sheet = Image.new("RGBA", (800, 300)); [sheet.alpha_composite(fn(k), ((i % 8) * 100, 0)) for i, k in enumerate(rows)]
        [sheet.alpha_composite(fn(k), (i * 100, 150)) for i, k in enumerate(rows)]
        sheet.crop((0, 0, 800, 150)).resize((2400, 450), Image.NEAREST).convert("RGB").save(os.path.join(pv, f"card_text_option_{nm}_all8_x3.png"))
    print({k: (len(P.wrap("35", text(k), 86)), len(P.wrap("57", text(k), 84))) for k in rows})
