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

---
# Amendments A + C additions (2026-10-15)
Existing files, sheet layouts and spec.json keys are unchanged (build 8c30aee reads `monkey` and `tiles`). New assets live under new top-level spec.json keys: `wu_to_px`, `hud`, `status`, `props`, `arena`.

## Scale
1 WU = 1 px (binding cut, "Units": 1 px = 1 WU at the 640x360 logical viewport), shown at 3x at 1080p. Collision radii are drawn 1:1. The footprint circle including its outline has a radius of 10 px for the rock (diameter 21) and 6 px for the trunk (diameter 13). The verifier measures the footprint at the pivot row.

## HP bar (G1-AC16): `sprites/hud/hud_hpbar_sheet.png`, 120x5, frames 20x5
- Columns: `track`, `fill_green`, `fill_yellow`, `fill_red`, `pulse_0`, `pulse_1`. Pivot (10,4). Draw it at monkey pivot + (0,-30), just above the overhead marker.
- Draw order: track, then the fill cropped to x < 1 + ceil(18*hp/100). Use green when hp > 60, yellow when 30 < hp <= 60, red when hp <= 30 (OQ-A6).
- Grayscale cues: fill length, a distinct brightness per state (143/214/75 against a 35 track), and a pattern per state (solid, ticks, dashed).
- In water: draw `pulse_0`/`pulse_1` (a red border, then a white border) over the bar, alternating every 8 ticks. Stop on the first dry tick.
- HUD own-HP readout: `sprites/hud/hud_digits_sheet.png` (55x7, 5x7 cells: 0-9 plus `hp_icon`) with the same HP bar, both at 3x integer scale, bottom-left.
- Z order: monkeys < canopy < HP bars (and the marker overlay, see Gaps).

## Water feedback (G1-AC16)
- `sprites/status/status_water_tint_sheet.png`, 128x96: rows front/back/side_r × 4 frames, 32x32, pivot (16,28), same as the monkey. Overlay it on the monkey's current view while in water, loop at 8 fps, and mirror it with side_r. It adds dithered water over the lower body, steam puffs and flail marks. Optionally also modulate the monkey to Color(0.75,0.85,1.0).
- Splash is covered: `fx_splash` plays once on the water entry tick. The monkey `splash_0..3` frames are now the elimination animation (HP reaches 0 while in water). Water fill reuses `water_0/1`.

## Props (Amendment C)
| asset | file | frame | pivot (= collision centre) | collision | columns |
|---|---|---|---|---|---|
| rock (Gate 2) | sprites/props/prop_rock_sheet.png | 24x28 | 12,16 | r 10 WU | idle, telegraph_0, telegraph_1, sink_0, sink_1 |
| tree trunk (Gate 3) | sprites/props/prop_tree_trunk_sheet.png | 20x24 | 10,14 | r 6 WU | idle, damaged (HP <= 15, optional), telegraph_0, telegraph_1, sink_0 |
| stump | sprites/props/prop_stump_sheet.png | 16x16 | 8,9 | none | idle, telegraph_0 |
| canopy | sprites/props/prop_canopy_sheet.png | 64x56 | 32,40 (place on the trunk pivot) | none (art only) | solid, dither50 |

- Telegraph frames alternate every 10 ticks during the ring's 60-tick telegraph. A sinking obstacle uses its `sink_*` frames on the step tick, purely as a visual; collision is removed on that tick.
- **Canopy transparency:** the source pixels are opaque (the verifier enforces alpha 0 or 255 in every file). The engine draws `solid` with modulate alpha **0.55** (`spec.json props.canopy.engine_alpha`; the verifier checks 0 < a < 1). If per-sprite alpha isn't available, draw `dither50` (a checkerboard; the verifier checks it keeps 45–55% of the pixels) at full opacity. Canopies draw above monkeys and props and below HP bars. No stealth.

## Shrinking rings (Amendment A, G1-AC8/11/12)
The 16x16 tiles stay as texture only. One shader (or a mask) on the arena quad takes these uniforms: `center = (320,180)`, `start_radius R0` (server value), `radius` (the server's current safe radius, updated on the step tick), `ring_w = 12`, `telegraph_t` (0..60 ticks, or -1 when off).

For each fragment, compute `d = distance(px_center, center)`, `u = int(atan2 * d) mod 64` (arc length in px), `inward = radius - d`:
1. If `d > radius`: draw water (`water_0/1`). This is the lethal edge, with no separate line.
2. If `inward < 8`: sample `arena_rim_strip` row `rim_intact` (before any drop) or `rim_broken` (after the first drop) at (u, inward). Transparent texels show the water underneath, which gives a jagged plank edge.
3. Else if `(R0 - d) mod 12 < 8`: sample row `seam` at (u, (R0-d) mod 12), which puts a ring seam every 12 WU from R0, independent of the tile seams.
4. Else: the platform_fill tile at (x mod 16, y mod 16).
5. If `inward < 12` and the telegraph is active: overlay `arena_ring_fx_strip` `crack_0` for ticks 0–29 and `crack_1` for 30–59, plus `flash_0`/`flash_1` (edge_light, then fx_white) alternating every 10 ticks. The drop happens on the server step tick, never early.
6. On the step tick: spawn `arena_plank_debris_sheet` (4 frames, 16x16, pivot 8,8, 10 fps, once) about every 24 px along the dropped arc, just outside the new radius.

- Rim strip `sprites/arena/arena_rim_strip.png` is 64x24 (rows rim_intact, seam, rim_broken, each 64x8).
- Ring FX `sprites/arena/arena_ring_fx_strip.png` is 64x48 (rows crack_0, crack_1, flash_0, flash_1, each 64x12).
- The mockup `preview/mockup_1080p_amendAC.png` uses a Python version of this shader (`arena()` in `tools/verify_and_preview.py`).

## Identity marker overlay (canopy safety, Amendment C)
`sprites/hud/hud_markers_sheet.png`, 56x7: 8 frames of 7x7 (p1..p8), pivot (3,3). Draw at monkey pivot + (0,-25) on the HUD layer above the canopy. It is pixel-identical to the marker baked into the monkey sheets, so no canopy can hide identity.

---
# Amendment D (2026-10-15): obstacle art moves to Gate 1
D changes no prop sizes, states or radii: rock r 10 WU (sink telegraph state), trunk r 6 WU, canopy over monkeys with markers and HP bars readable, stump with no collision. D says "No new assets beyond Amendment C's list." The only change is the gate label. `spec.json` props entries gained `gate: 1` and `ac: G1-AC22`, and all existing keys and values are unchanged. Gate 1 places exactly 1 rock (r 96) and 1 tree (r 42) at 2 players, which is layout data for the build, not art.

# Amendment E (2026-10-15): Canopy Slam and HUD ability icons
## Crouch tell: `sprites/monkey/monkey_crouch_p{1-8}_sheet.png`, 96x96
- Separate sheets, so `monkey_p{n}_sheet.png` stays byte-identical for the build. Frames are 32x32 with pivot (16,28), the same as the main monkey sheet.
- Rows front, back, side_r (mirror side_r for left). Columns crouch_0, crouch_1, crouch_2.
- 12-tick timing from cast tick T: crouch_0 for T..T+3, crouch_1 for T+4..T+7, crouch_2 for T+8..T+11. The shockwave starts at T+12. If the cast is cancelled (caster eliminated), return to idle or splash.
- Grayscale cue: the silhouette, not colour. The body drops 4 px and the arms fling out to 29 px wide, the widest pose in the game (idle is 21x31, crouch_2 is 29x27). Dust puffs appear at the feet and white wind-up ticks above the hands. The cut says "every body shape". Gates 1-3 have one placeholder body, so it is covered in all 3 views for all 8 identity variants.

## Shockwave: `sprites/fx/fx_slam_shockwave_sheet.png`, 240x48 (5 frames 48x48, pivot 24,24)
- Spawn at the caster pivot on T+12. Play at 15 fps, once.
- Frame 0 is a bright solid core (r 6). Frame 1 is a thick ring (r 9-12) with a dithered fill. Frame 2 is the full 18 WU ring: the outer pixel incl. outline is exactly 18 px from the pivot on both axes, which is the hit radius (d < 18). Frames 3-4 break into dashes with leaf/dust flecks.
- Falloff reads as thick and bright in the centre, then thin at the edge.
- Shape: a full concentric circle centred on the caster, with no direction. This is distinct from projectiles (Bolt, Coconut), the arc (Swipe), the wedge (Burst) and the spinning banana.

## HUD ability icons: `sprites/hud/hud_ability_icons_sheet.png`, 180x54 (18x18 cells)
- Rows coconut (LMB/RT, 288 ticks), canopy_slam (F/X-Square, 600 ticks), bananarang (RMB/LT, 960 ticks).
- Columns: ready, cd_0..cd_7, ready_flash. Use k = floor(8 × elapsed / cooldown_ticks). A dithered dark clockwise sweep from 12 o'clock covers the remaining fraction.
- Cooling icons have a 2px dark frame. Ready icons have a white frame, and ready_flash has a doubled white frame, shown for 6 ticks when the cooldown ends.
- Optional seconds-left countdown: `hud_digits_sheet`.
- Draw at 3x integer scale in the bottom HUD bar, in the order Coconut, Slam, Bananarang. Round start = ready (E7).

---
# Amendment B (2026-10-15): Coconut and Bananarang (G2-AC17)
## Retired, not deleted
`fx_bolt`, `fx_swipe`, `fx_burst` and `fx_shield` are **retired/unused** (`spec.json` `retired_fx`). The files and the `fx` spec entries are unchanged byte-for-byte. Don't load them in the active build. `fx_knockback`, `fx_hit` and `fx_splash` stay active.

| old file | cut name (old) | replaced by |
|---|---|---|
| fx_bolt_sheet | Seed Bolt | Coconut: `fx_coconut_flight_sheet` and `fx_coconut_impact_sheet` |
| fx_swipe_sheet | Swipe | Bananarang: `fx_bananarang_spin_sheet`, `_trail_sheet` and `_bounce_sheet` |
| fx_burst_sheet | Wand Burst | removed (Out) |
| fx_shield_sheet | Leaf Shield | Out (Gate 4+) |

## Coconut
- **Flight:** `sprites/fx/fx_coconut_flight_sheet.png`, 64x128. Rows are the 8 travel directions e…ne, columns are 4 spin frames (15 fps loop), 16x16 with pivot (8,8).
- The shell fill is 5 px across (radius 2.5 px fill, 3.5 px with outline), which matches the 2.3 WU hit radius at 1 WU = 1 px. Two detached puff dots trail behind.
- It despawns at 94 WU or on the first hit.
- **Impact:** `sprites/fx/fx_coconut_impact_sheet.png`, 120x24. 5 frames of 24x24, pivot (12,12), 15 fps, played once.
  - Frame 0 is a cracked coconut. Frames 1-4 show 6 husk shards flying out radially with milk drops.
  - Spawn it at the missile position on the hit tick. For a range-end despawn or a hit on a rock or tree, play frames 2-4 only.

## Bananarang
- **Spin:** `sprites/fx/fx_bananarang_spin_sheet.png`, 128x16. 8 rotations at 45° steps, 16x16, pivot (8,8), 20 fps clockwise loop.
  - The same spin is used on both legs, regardless of direction.
  - The crescent is about 9 px across, matching the 3.6 WU hit radius.
- **Trail:** `sprites/fx/fx_bananarang_trail_sheet.png`, 48x256, drawn under the banana.
  - Rows `out_<dir>` (8): a dotted streak behind.
  - Rows `ret_<dir>` (8): chevrons pointing along travel, i.e. toward the thrower. Use these for the mirrored return and the homing phase.
  - 3 frames at 12 fps. Pick the row from the leg and the nearest of the 8 travel directions.
- **Bounce:** `sprites/fx/fx_bananarang_bounce_sheet.png`, 96x24. 4 frames of 24x24, pivot (12,12), 15 fps, played once.
  - Play it at the contact point on a hit, or on an obstacle contact (Amendment C). Then switch the trail to `ret_*`.
  - If the thrower is eliminated, the banana flies straight for 90 ticks. Keep the trail as it was at that moment.
- **Grayscale:** the legs are told apart by shape (dots vs chevrons), not colour.

## Amendments K and L (binding 2026-10-16)
- No default monkey: the 8 roster sheets are the Gate 1 sprites (G1-AC29; idle + run wired; side_l = mirrored side_r). `monkey_p*` sheets are kept byte-identical but not loaded.
- View fixed at 640x360, integer ×3 for 1080p; the 720x405 case is removed (L). The `roster_mockup_cam720x405_*` previews are superseded.
- New UI art in `sprites/ui/` (spec `ui`): select cards 100x150 (normal/highlight/locked/taken; text engine-rendered), move marker 17x11 ×4, fur edge arrows 13x13 × 32 directions with foam rim, tintable arrow (mask + rim layers), telegraph arrow ×2 frames × 32 dirs, reticle 17x17 point/hover ×2. Details and risks: `ART_PLAN_K_L.md`.

## Fix C — select cards + 5x7 bitmap font (PM-approved 2026-10-16)
- 6 px vector card text (Godot fallback font, AA) failed legibility: cap 4 px, x-height 3 px, 168 AA colours in the panel, 1/l/I and e/a/s indistinguishable.
- `ui_select_cards_sheet.png` re-laid (sheet 400x1200, rows/cols/states unchanged): header band 2,2 96x13; fur stripe 2,15 96x2; portrait box 8,17 84x45 with front idle_0 at **1x**, origin 30,17; text panel 6,64 88x82; locked tick 78,23. Spec `ui.cards.layout` (existing `portrait_box`, `text_panel` values updated, keys unchanged).
- Font `ui_font_5x7.png` (96x54 atlas, 16x6 cells of 6x9, ASCII 32-126, 76 glyphs, fx_white, no AA) + `ui_font_5x7.json` metrics: advance 6, line height 9, ascent 7, descent 2, baseline 7, glyph 5x7, x-height 5. Spec `ui.font_5x7`.
- Text: name upper-case at 5,4 (max 88 px); body = K card text exactly, word-wrapped to 84 px at 8,67, pitch 9: 5-7 lines, bottom ≤ 130 of panel bottom 146; no overflow (verifier).
