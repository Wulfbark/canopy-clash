# Sprite and tile spec (placeholder v1)
Machine-readable version: `spec.json` (the scripts read it). Coordinates are in pixels, origin at the top-left, y pointing down. 1 px = 1 WU at 640x360.

## Monkey: `sprites/monkey/monkey_p{1-8}_sheet.png`
- Frame 32x32. Sheet 320x96: 10 columns x 3 rows, no padding or spacing.
- Rows: 0 `front` (facing the camera), 1 `back`, 2 `side_r` (facing right). Face left by flipping `side_r` horizontally in the engine (the cut says "side mirrored").
- Columns: `idle_0..1` (2 frames, 4 fps), `run_0..3` (4 frames, 10 fps), `splash_0..3` (4 frames, 10 fps, play once, hold the last frame).
- Pivot/anchor (16,28) = the feet contact point, which is the centre of the collision circle (radius 7 WU). The overhead marker occupies y 0-6.
- The ground shadow is baked into the idle/run frames. Splash frames have no shadow because the monkey is in water.

## Tiles: `sprites/tiles/tiles_jungle_placeholder.png`
- Tile 16x16. Sheet 80x16, columns: `platform_fill`, `platform_edge_n` (rim on top; rotate in the engine for other sides), `water_0`, `water_1` (2-frame loop, 3 fps), `water_shore_n`.
- The platform is a circle drawn from the server safe radius, so the engine should draw the rim per pixel or as a shader using `edge_light`/`moss` at radius R. The tiles supply the texture.

## Effects: `sprites/fx/fx_{name}_sheet.png`
8-direction sheets have one row per direction in this order: e, se, s, sw, w, nw, n, ne (0°, 45°, ... clockwise, y down). Columns are frames.

| name | frame | pivot | frames | rows | sheet | fps / loop |
|---|---|---|---|---|---|---|
| bolt | 16x16 | 8,8 (projectile centre) | 3 | 8 dirs | 48x128 | 12, loop |
| swipe | 64x64 | 32,32 (caster centre) | 4 | 8 dirs | 256x512 | 15, once |
| burst | 112x112 | 56,56 (caster centre) | 4 | 8 dirs | 448x896 | 12, once |
| knockback | 32x32 | 16,16 (victim centre) | 4 | 8 dirs (push direction) | 128x256 | 15, once |
| shield | 32x32 | 16,28 (same as monkey pivot) | 4 | 1 | 128x32 | 0 raise, 1-2 loop at 8 fps, 3 break |
| hit | 16x16 | 8,8 | 4 | 1 | 64x16 | 15, once |
| splash | 32x32 | 16,28 | 4 | 1 | 128x32 | 10, once |

Aim is continuous (G1-AC5), so pick the nearest of the 8 rows (round(angle/45) mod 8), or rotate row 0 in the engine. Both are acceptable for placeholders.

## Naming
`<category>_<subject>[_p<n>]_sheet.png`, lowercase snake_case. Frame names inside an atlas: `<row>_<anim>_<i>` (for example `side_r_run_2`, `ne_3`).

## Import settings (engine-neutral; Godot 4.7.2 equivalent in brackets)
- Filtering: nearest-neighbour [Texture filter: Nearest; project default `rendering/textures/canvas_textures/default_texture_filter = Nearest`].
- Mipmaps: off. Compression: lossless/none [Import: Compress Mode Lossless, Mipmaps off, Fix Alpha Border off].
- Scaling: integer only (3x at 1080p) [stretch mode `viewport`, aspect `keep`, scale mode `integer`]. Snap rendered positions to whole pixels; don't round sim positions (G1-AC9).
- Colour: sRGB, straight alpha, PNG RGBA8.

## Rebuild / verify
```
cd art/tools && python3 gen_art.py && python3 verify_and_preview.py
```
`verify_and_preview.py` exits non-zero if any pixel is off-palette or semi-transparent, a size doesn't match spec.json, player luminance separation drops below 20, or markers repeat. It writes `preview/verify_report.json`.
