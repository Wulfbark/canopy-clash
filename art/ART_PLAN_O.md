# AMEND-O art (BINDING 2026-10-16, Warlock Sage as owner delegate)

ACs: G2-AC61 (D pick toggle), G2-AC65 (Coconut Bomb + Lightning art + HUD icons), G2-AC66 (crater), O's G2-AC57 rewrite (elongated mud), Q-O14 (2x coconut).
Generator: `art/tools/gen_art.py` (2x coconut, lightning icon) + `art/tools/amend_o.py` (everything else). Checker: `art/tools/verify_amend_o.py`, run from `verify_and_preview.py`. Spec keys in `spec.json`.

| Item | File | Spec key | Notes |
|---|---|---|---|
| Coconut 2x | `sprites/fx/fx_coconut_flight_sheet.png` (now 32x32 frames, 128x256) | `abilities.coconut_flight` | fill disk 9 px across (r_eq 4.69 px) for hit radius 4.6 WU; pivot (16,16) |
| Coconut impact 2x | `sprites/fx/fx_coconut_impact_sheet.png` (48x48 frames, 240x48) | `abilities.coconut_impact` | Amend B frames upscaled x2 nearest |
| Lightning line | `sprites/fx/fx_lightning_line_strip.png` 16x33 | `abilities.lightning_line` | 16 px tileable segment, 3 flicker rows, rotate to the ray |
| Coconut Bomb | `sprites/fx/fx_coconut_bomb_sheet.png` 768x48 | `abilities.coconut_bomb` | 16 frames x 2 ticks: flash t0-3 at r 21, 10 husk shards t0-20, milk crown + splat t2-20, dust ring t4-30 to r 21; `screen_shake` 2 px x 8 ticks, only if in view |
| Crater | `sprites/fx/fx_coconut_bomb_crater_sheet.png` 192x64 | `abilities.coconut_bomb_crater` | rows ground / mud (dark splash); 6 dither stages x 100 ticks; removed at tick 600 |
| D pick toggle | `sprites/ui/ui_d_pick_toggle_sheet.png` 100x70 | `ui.d_pick_toggle` | 100x14 under each card (+152 px); label engine-drawn with font_5x7 |
| HUD icons | `sprites/hud/hud_ability_icons_sheet.png` 180x72 | `abilities.icons` | row 4 `lightning` appended; keys G / D / F |
| Elongated mud | no new sprite; floor fill_0/1 texture | `floor.mud_shape` | per-pixel circle union + 1 px mud_dark lip; telegraph strip unchanged; rim over mud; shoreline clip |

Mockups (640x360 view at x3, plus `_gray` Rec.709): `preview/o_bomb_t00|04|12|20|30`, `o_crater_t000|300|600`, `o_mud_elongated_shore_telegraph`, `o_mud_elongated_shore_flash`, `o_select_d_pick_toggle`, proof sheet `o_proof_sprites_x4`.

Engine changes needed: load the new frame sizes for coconut flight/impact; Lightning line quad; bomb FX + shake; crater decal layer and fade; toggle under cards with D input and lock; mud drawn as a circle-union mask (not tiles); HUD slots G + D (owned pick) in Gate 2, F in Gate 3.

## PM rulings (2026-10-16, 3:2x AM PT)
1. **Crater fade is final:** the 6 stepped dither stages (100 ticks each, removed at tick 600). No alpha modulate.
2. **Mud stays connected and 60-80 WU:** each axis offset is capped at 0.9 x (r_prev + r_next) after the length fit; a shape that is split or shorter than 60 WU is re-rolled from the same seed stream (`random.Random(seed)`, max 64 tries). Verifier: 20,000 seeds, 0 split, length 60-80; PM's fallback file (84 mud patches) also checked read-only: 0 split, 0 over cap.
3. **Lightning is instant:** no cast or wind-up frames exist or are needed; the line shows on the cast tick.

## Teleport (G3-AC16, Gate 3)
| Item | File | Spec key | Notes |
|---|---|---|---|
| Depart / arrive FX | `sprites/fx/fx_teleport_sheet.png` 192x64 | `abilities.teleport` | rows depart / arrive, 6 frames x 2 ticks, pivot (16,22) = monkey anchor. Depart = closing dashed ring + rising slit; arrive = 4-point star + opening ground ring |
| HUD icon | `sprites/hud/hud_ability_icons_sheet.png` row 5 (`teleport`), now 180x90 | `abilities.icons` | key R, cooldown 960 |
Mockups: `preview/o_teleport_t00|04|08` (+ `_gray`), 72 WU jump. No Homing art (out of cut).
