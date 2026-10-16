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
| fx_bolt | `#ffd23f` | 209.0 | Seed Bolt body / trail |
| fx_swipe | `#ff7b3a` | 146.4 | Swipe arc |
| fx_burst | `#c56cf0` | 136.5 | Wand Burst cone |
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
