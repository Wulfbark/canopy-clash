"""Shared helpers for Canopy Clash placeholder art. Palette is loaded from art/palette.json (source of truth)."""
import json, math, os
from PIL import Image

ART = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAL = json.load(open(os.path.join(ART, "palette.json")))
SPEC = json.load(open(os.path.join(ART, "spec.json")))

def hex2rgba(h):
    h = h.lstrip("#")
    a = int(h[6:8], 16) if len(h) == 8 else 255
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

COL = {c["id"]: hex2rgba(c["hex"]) for c in PAL["colors"]}
PLAYERS = PAL["players"]
DIRS = SPEC["directions"]  # order of rows for 8-direction sheets
DIRVEC = {d: (math.cos(math.radians(a)), math.sin(math.radians(a))) for d, a in zip(DIRS, SPEC["direction_angles_deg"])}

def lum(rgb):
    r, g, b = rgb[:3]
    return 0.2126 * r + 0.7152 * g + 0.0722 * b

class Grid:
    """w x h grid of palette ids (None = transparent)."""
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.p = [[None] * w for _ in range(h)]
    def set(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[y][x] = c
    def get(self, x, y):
        return self.p[y][x] if 0 <= x < self.w and 0 <= y < self.h else None
    def ellipse(self, cx, cy, rx, ry, c, only_empty=False):
        for y in range(self.h):
            for x in range(self.w):
                if ((x - cx) / (rx + .5)) ** 2 + ((y - cy) / (ry + .5)) ** 2 <= 1:
                    if not only_empty or self.p[y][x] is None:
                        self.p[y][x] = c
    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, c)
    def outline(self, color="outline", diag=False):
        add = []
        nb = [(1,0),(-1,0),(0,1),(0,-1)] + ([(1,1),(1,-1),(-1,1),(-1,-1)] if diag else [])
        for y in range(self.h):
            for x in range(self.w):
                if self.p[y][x] is None and any(self.get(x+dx, y+dy) not in (None, color) for dx, dy in nb):
                    add.append((x, y))
        for x, y in add:
            self.p[y][x] = color
    def image(self):
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        px = im.load()
        for y in range(self.h):
            for x in range(self.w):
                c = self.p[y][x]
                if c is not None:
                    px[x, y] = COL[c]
        return im

def sheet(frames_rows, fw, fh):
    rows = len(frames_rows); cols = max(len(r) for r in frames_rows)
    im = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))
    for r, row in enumerate(frames_rows):
        for c, g in enumerate(row):
            im.paste(g.image(), (c * fw, r * fh))
    return im

def to_gray(im, bg=None):
    """Rec.709 luminance grayscale (RGB). Optional bg colour fills transparency first."""
    im = im.convert("RGBA")
    if bg is not None:
        base = Image.new("RGBA", im.size, bg); base.alpha_composite(im); im = base
    r, g, b, a = im.split()
    from PIL import ImageMath
    L = Image.merge("RGB", (r, g, b)).convert("L", (0.2126, 0.7152, 0.0722, 0))
    out = Image.merge("RGBA", (L, L, L, a))
    return out
