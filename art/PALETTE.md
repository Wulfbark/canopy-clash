# Canopy Clash locked placeholder palette (v1, 2026-10-15)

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
