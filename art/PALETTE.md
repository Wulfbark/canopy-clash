# Canopy Clash locked placeholder palette (v1, 2026-10-15; amended 2026-10-15 for Amendments A + C)

Source of truth: `palette.json` (scripts read it, so edit that file, never this table). LOCKED: adding or changing a colour needs an Art Director change note in this file and a rerun of `tools/gen_art.py` + `tools/verify_and_preview.py`.
Pixels are either fully transparent or fully opaque, with no alpha blending in source art.

| id | hex | luminance (Rec.709) | role |
|---|---|---|---|
| transparent | `#00000000` | n/a | Empty pixel (alpha 0). Only fully transparent or fully opaque pixels are allowed. |
| outline | `#140c1c` | 14.9 | 1px outline on every sprite, monkey eyes, marker outlines |
| shadow | `#3a2e3f` | 49.8 | Ground shadow under monkeys (opaque, no alpha) |
| fur_dark | `#5a3a22` | 63.1 | Monkey fur shade, tail, back of legs |
| fur | `#8a5a32` | 97.3 | Monkey fur base (identical for all players) |
| skin | `#d8a878` | 174.7 | Muzzle, belly, palms, inner ears |
| wood_dark | `#4e3b1f` | 61.0 | Platform tile shade / crack lines |
| wood | `#7d6233` | 100.3 | Platform tile base |
| moss | `#5f8a3a` | 123.1 | Platform top-edge moss strip (edge readability) |
| edge_light | `#c9d48a` | 204.3 | Platform rim highlight, 1px, marks the walkable edge |
| water_deep | `#173a5e` | 53.2 | Water base |
| water | `#2a6a9a` | 95.9 | Water ripple mid-tone |
| foam | `#e6f4f1` | 240.8 | Water foam, splash droplets, shoreline |
| fx_white | `#ffffff` | 255.0 | Effect cores, hit sparks, shield rim (max luminance for grayscale) |
| fx_bolt | `#ffd23f` | 209.0 | Lightning glow / Fireball core, Bananarang body |
| fx_swipe | `#ff7b3a` | 146.4 | Fireball body / Fireball Bomb |
| fx_burst | `#c56cf0` | 136.5 | Teleport |
| fx_shield | `#7fe0a0` | 198.8 | Leaf Shield ring fill / leaves |
| p1 | `#fff3b0` | 240.7 | Player 1 identity (marker: circle) |
| p2 | `#8ee6ff` | 213.1 | Player 2 identity (marker: square) |
| p3 | `#98d02f` | 184.5 | Player 3 identity (marker: triangle) |
| p4 | `#f5922a` | 159.5 | Player 4 identity (marker: diamond) |
| p5 | `#ef5e90` | 128.4 | Player 5 identity (marker: plus) |
| p6 | `#256eb4` | 99.5 | Player 6 identity (marker: X) |
| p7 | `#7331a7` | 71.6 | Player 7 identity (marker: ring) |
| p8 | `#7a1426` | 43.0 | Player 8 identity (marker: bar / T) |
| hp_green | `#3fae4a` | 143.2 | HP bar fill above 60 HP (solid fill) |
| hp_yellow | `#ffd84a` | 214.0 | HP bar fill at 60 HP or below (fill has 1px dark tick every 3rd column) |
| hp_red | `#c8283a` | 75.3 | HP bar fill at 30 HP or below (fill has a dashed top row) |
| hp_empty | `#2a2030` | 35.3 | HP bar empty track behind the fill |
| hp_pulse | `#ff5a5a` | 125.1 | HP bar in-water red pulse frame border; water tint flail marks |
| rock_dark | `#4a4a58` | 75.0 | Rock shade / underside |
| rock | `#7a7a88` | 123.0 | Rock base |
| rock_light | `#b4b4c0` | 180.9 | Rock top highlight |
| leaf_dark | `#2f5a2a` | 77.4 | Canopy shade, trunk-damage moss |
| leaf | `#4f8a3a` | 119.7 | Canopy base |
| leaf_light | `#8fc05a` | 174.2 | Canopy highlight clusters |
| fx_slam | `#e0b860` | 186.2 | Canopy Slam shockwave dust band and Slam HUD icon (Amendment E) |

## Player identity (grayscale-safe)
Luminance steps are about 28 apart (minimum pairwise difference 24.9, P3 to P4). Every player also gets a unique overhead marker shape, so identity never depends on colour or brightness alone.

| Player | colour | luminance | marker |
|---|---|---|---|
| P1 | `#fff3b0` | 240.7 | circle |
| P2 | `#8ee6ff` | 213.1 | square |
| P3 | `#98d02f` | 184.5 | triangle |
| P4 | `#f5922a` | 159.5 | diamond |
| P5 | `#ef5e90` | 128.4 | plus |
| P6 | `#256eb4` | 99.5 | x |
| P7 | `#7331a7` | 71.6 | ring |
| P8 | `#7a1426` | 43.0 | tee |

## Change note, 2026-10-15 (Amendments A + C, Game Art Director)
Added 11 colours, all appended so existing ids and hexes are unchanged: hp_green, hp_yellow, hp_red, hp_empty, hp_pulse, rock_dark, rock, rock_light, leaf_dark, leaf, leaf_light.
HP bar in grayscale: fills read 143.2 (green), 214.0 (yellow) and 75.3 (red) against a 35.3 track. Each state also has a shape cue: green is solid, yellow has ticks, and red has a dashed top row. Fill length shows HP.
Canopy transparency is an engine setting (alpha 0.55, see SPRITE_SPEC). No partly transparent colours were added.

## Change note, 2026-10-15 (Amendment E, Game Art Director)
Appended `fx_slam` #e0b860 (luminance 186.2). Existing rows are unchanged. HUD cooldown states use only existing colours: a ready icon has an fx_white frame (255), and a cooling icon has an outline frame (14.9) plus a dithered outline sweep.

## Change note, 2026-10-16 (Amendment I roster, Game Art Director)
Appended 32 roster colours: fur, fur shade, dominant and accent for each of the 8 monkeys. Existing ids and hexes are unchanged. Identity-colour clashes are listed in ROSTER_STYLE_SHEET.md; identity stays on the markers.

| id | hex | luminance | role |
|---|---|---|---|
| boulder_fur | `#6a3e20` | 69.2 | Roster Boulder fur base (Amendment I, G2-AC46) |
| boulder_fur_shade | `#4c2a12` | 47.5 | Roster Boulder fur shade (Amendment I, G2-AC46) |
| boulder_dom | `#e8483a` | 105.0 | Roster Boulder dominant clothing: red vest (Amendment I, G2-AC46) |
| boulder_acc | `#e6b98a` | 191.2 | Roster Boulder accent: exposed belly (Amendment I, G2-AC46) |
| brutus_fur | `#4a4650` | 71.6 | Roster Brutus fur base (Amendment I, G2-AC46) |
| brutus_fur_shade | `#2e2c34` | 45.0 | Roster Brutus fur shade (Amendment I, G2-AC46) |
| brutus_dom | `#f07a1e` | 140.4 | Roster Brutus dominant clothing: orange singlet (Amendment I, G2-AC46) |
| brutus_acc | `#e8d0b0` | 210.8 | Roster Brutus accent: oversized fists / hand wraps (Amendment I, G2-AC46) |
| tuck_fur | `#d4a040` | 164.1 | Roster Tuck fur base (Amendment I, G2-AC46) |
| tuck_fur_shade | `#a87a28` | 125.9 | Roster Tuck fur shade (Amendment I, G2-AC46) |
| tuck_dom | `#efe2c0` | 226.3 | Roster Tuck dominant clothing: cream tunic (Amendment I, G2-AC46) |
| tuck_acc | `#2a5fb8` | 90.2 | Roster Tuck accent: thick blue sash (Amendment I, G2-AC46) |
| patch_fur | `#b08458` | 138.2 | Roster Patch fur base (Amendment I, G2-AC46) |
| patch_fur_shade | `#86603a` | 101.3 | Roster Patch fur shade (Amendment I, G2-AC46) |
| patch_dom | `#3e7e30` | 106.8 | Roster Patch dominant clothing: green poncho (Amendment I, G2-AC46) |
| patch_acc | `#f4f2ea` | 241.8 | Roster Patch accent: white head wrap (Amendment I, G2-AC46) |
| cinder_fur | `#38323e` | 52.1 | Roster Cinder fur base (Amendment I, G2-AC46) |
| cinder_fur_shade | `#221e28` | 31.6 | Roster Cinder fur shade (Amendment I, G2-AC46) |
| cinder_dom | `#ff8a1a` | 154.8 | Roster Cinder dominant clothing: orange sleeveless coat (Amendment I, G2-AC46) |
| cinder_acc | `#e2d2a8` | 210.4 | Roster Cinder accent: cream trousers (Amendment I, G2-AC46) |
| sage_fur | `#9a9aa2` | 154.6 | Roster Sage fur base (Amendment I, G2-AC46) |
| sage_fur_shade | `#707078` | 112.6 | Roster Sage fur shade (Amendment I, G2-AC46) |
| sage_dom | `#1c7a70` | 101.3 | Roster Sage dominant clothing: teal robe + pointed hood (Amendment I, G2-AC46) |
| sage_acc | `#d9c58a` | 197.0 | Roster Sage accent: sand rope belt (Art choice; owner gave no accent) (Amendment I, G2-AC46) |
| flick_fur | `#b8502e` | 99.7 | Roster Flick fur base (Amendment I, G2-AC46) |
| flick_fur_shade | `#8a3820` | 71.7 | Roster Flick fur shade (Amendment I, G2-AC46) |
| flick_dom | `#5a2e98` | 63.0 | Roster Flick dominant clothing: oversized purple jacket (Amendment I, G2-AC46) |
| flick_acc | `#f0c040` | 193.0 | Roster Flick accent: yellow collar/cuffs (Art choice; owner gave no accent) (Amendment I, G2-AC46) |
| kip_fur | `#cfa06a` | 166.1 | Roster Kip fur base (Amendment I, G2-AC46) |
| kip_fur_shade | `#a87c4c` | 129.9 | Roster Kip fur shade (Amendment I, G2-AC46) |
| kip_dom | `#2f6fd0` | 104.4 | Roster Kip dominant clothing: blue shorts (Amendment I, G2-AC46) |
| kip_acc | `#ffd23f` | 209.0 | Roster Kip accent: long yellow scarf (Amendment I, G2-AC46) |
| fx_arc_light | `#c8f0ff` | 232.6 | Spell FX (Addendum E, owner-approved 2026-10-28): lightning core edge, ground glow inner, sparks |
| fx_arc | `#5cc8ff` | 181.0 | Spell FX (Addendum E, owner-approved 2026-10-28): lightning branch body and halo |
| fx_arc_dark | `#2a6fc0` | 102.2 | Spell FX (Addendum E, owner-approved 2026-10-28): lightning outer halo falloff, far sub-branch tips, ground glow edge |
| fx_smoke | `#8e8a96` | 139.7 | Spell FX (Addendum E, owner-approved 2026-10-28): smoke wisps for Fireball and Lightning, Slam dust (alpha 0.15-0.45) |

- 2026-10-16: sage_acc (sand belt) and flick_acc (yellow collar) are owner-approved FINAL. No new colours in pass 3.

- 2026-10-16 (AMEND-N, LIVE since 2026-10-16 ship): appended grass #a8c060, grass_shade #8aa84a, grass_dry #6e7a3a, earth #7a5030, earth_dark #4a2e1a for the live grass-island terrain (formerly the `art/variants/grass/` variant; not used by live sheets).
- 2026-10-16 (AMEND-N extension, LIVE): appended grass_light #bcd070, dirt_light #c8a878, sand #e8d49c, mud #8c6c48, mud_dark #6e5236, mud_light #a88a62 (live terrain).

- 2026-10-28 (Spell VFX Addendum E, approved by Barked via Game Art Director: "Palette additions approved"): appended fx_arc_light #c8f0ff, fx_arc #5cc8ff, fx_arc_dark #2a6fc0, fx_smoke #8e8a96. Existing rows unchanged.

## Terrain status (AMEND-N shipped 2026-10-16)
- **Current:** grass island. Floor = grass / grass_shade / grass_light / dirt_light (+ grass_dry tufts); shore rim = sand + wet_sand; mud = mud / mud_dark / mud_light; debris = earth / earth_dark clods.
- **Superseded:** the plank floor, plank rim, plank ring fx and plank debris. Their roles (plank fill / plank seam / plank edge) are no longer used by live terrain; copies live only in `art/superseded/planks/` (not loaded by Godot, `.gdignore`). The `wood*` colours stay in the palette because select cards and props still use them.
