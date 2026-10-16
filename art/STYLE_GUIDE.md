# Canopy Clash: placeholder art style guide (Gates 1-3)

Scope: placeholders for G1-AC11 and G2-AC17 only. No costumes, outfits, props, or body variants before Gate 3 (the 4x4 costumes are Out until Gate 5 under the cut). All 8 players share one monkey body. Only the identity colour and the marker change.

## Look
- Crisp, readable pixel art, top-down 3/4 view. 640x360 logical viewport shown at 3x (1920x1080) using integer scaling.
- Readability beats detail. Each object has one silhouette, a 1px outline, and at most 3 interior tones.
- Every sprite gets a 1px outline in `outline` #140c1c (4-connected). No anti-aliasing, gradients, dithering, or alpha blending.
- Monkeys get an opaque ground-shadow ellipse (`shadow`) under the feet, drawn only on empty pixels and never over the sprite.
- Light comes from the top. Platform rims get a 1px `edge_light` highlight so the edge reads against water even in grayscale.

## Identity (players must be distinguishable without colour)
- An overhead marker (5x5 shape, outlined to 7x7) sits above the head in every view and frame, including splash. Shapes: circle, square, triangle, diamond, plus, X, ring, tee.
- A matching identity scarf band runs across the chest in the player's colour.
- The 8 identity colours are spaced about 28 luminance steps apart (see PALETTE.md).
- Fur, body shape, size, and collision radius are identical for every player (fairness rule 6).

## Effects (distinct by shape and motion, not colour)
| Effect | Shape | Motion |
|---|---|---|
| Seed Bolt | small round seed with a straight trail | travels; trail flickers 3 frames |
| Swipe | thin crescent arc, 110°, reach 27 | sweeps across in 3 frames, then thins out |
| Wand Burst | wide striped wedge, 65°, reach 52 | grows outward, then breaks into a dashed rim |
| Leaf Shield | white circular ring plus 6 leaf pips around the monkey | pops up, the pips rotate, then it shatters into dashes |
| Hit | 4/8-point star spark | flashes, expands into dots, scatters |
| Knockback | 3 parallel speed lines behind the push direction | streaks shrink and trail off |
| Splash | foam ring plus a crown of droplets | rises, then the ring widens and fades |

The shield rim is `fx_white` (luminance 255) with a dark outline, the highest-contrast element on screen, so a raised shield reads in grayscale.

## Do / don't
- Do: use only palette.json colours, integer pixel positions, and nearest-neighbour scaling.
- Don't: use colour-only differences, sub-pixel motion in source art, glow or blur, or costume details.

## Amendments A + C (2026-10-15)
- **HP bar:** a small outlined bar above the marker. Fill length, brightness and pattern (solid, ticks, dashed) each tell the state, so colour is never the only cue. In water, the border pulses red and white.
- **Water:** steam puffs, flail marks and a dithered water tint while a monkey is in water. Splash on entry. The sink animation is the elimination.
- **Rock:** a cool grey boulder. **Tree trunk:** dark bark (fur_dark/wood). **Stump:** a pale cut top (skin) with rings. **Canopy:** 3 leaf greens, opaque source pixels drawn at 0.55 alpha in the engine, under HP bars.
- **Rings:** 12 WU rings, no seam lines drawn (`floor.seams_drawn: false`). The outer ring telegraphs with the wet_sand/crack strip (pale-crack mud strip on mud) for 60 ticks, then drops into earth-clod debris. The visible platform edge is the lethal edge.

## Amendments D + E (2026-10-15)
- **D:** the rock, trunk, canopy and stump art is unchanged and is now Gate 1 (G1-AC22).
- **Canopy Slam crouch:** a squat with arms flung wide, the widest silhouette in the game, so it reads at a glance in grayscale.
- **Shockwave:** a full, non-directional circle that fades from a thick, bright core to a thin dashed 18 WU ring, with leaf flecks. It is the only radial effect.
- **HUD ability icons:** one silhouette per ability (round coconut, fist on a ground line, banana crescent) on a dark tile. A ready icon has a white frame. A cooling icon has a dark frame plus a dithered clockwise sweep.

## Amendment B (2026-10-15)
- **Coconut:** a small round dark-brown shell (5 px) with rotating "eyes" and a light highlight, trailing puff dots. On impact it bursts into husk shards and milk drops, unlike the white star hit spark.
- **Bananarang:** a yellow crescent with brown tips that spins in 8 steps. The out leg has a dotted streak. The return leg has white chevrons pointing home. A bounce shows as a 4-ray contact flash.
- **Retired:** Bolt, Swipe, Burst and Shield are no longer used. Don't reference them in new art.

## Amendments K and L (binding 2026-10-16)
- No default monkey: the 8 roster sheets are the Gate 1 sprites (G1-AC29; idle + run wired; side_l = mirrored side_r). `monkey_p*` sheets are kept byte-identical but not loaded.
- View fixed at 640x360, integer ×3 for 1080p; the 720x405 case is removed (L). The `roster_mockup_cam720x405_*` previews are superseded.
- New UI art in `sprites/ui/` (spec `ui`): select cards 100x150 (normal/highlight/locked/taken; text engine-rendered), move marker 17x11 ×4, fur edge arrows 13x13 × 32 directions with foam rim, tintable arrow (mask + rim layers), telegraph arrow ×2 frames × 32 dirs, reticle 17x17 point/hover ×2. Details and risks: `ART_PLAN_K_L.md`.

## Grass island terrain (AMEND-N, LIVE)
The live tiles / rim / ring fx / debris files are now grass (same filenames, sizes and frame layout as the superseded planks, which are kept in `art/superseded/planks/`). Full spec: `art/TERRAIN_GRASS.md` and `spec.json` key `floor`. Grass luma 180 sits well above Patch's poncho (106.8) and Sage's robe (101.4) and far above water_deep (53.2); the edge lip stays edge_light (151.2 vs water). See the README there.

## Amendment O (binding 2026-10-16)
- Coconut is 2x (hit radius 4.6 WU): 32x32 frames, 9 px shell. Impact upscaled 2x to match.
- Coconut Bomb reads by shape: white/yellow flash disk the size of the blast (21 WU), dark husk shards, white milk crown, a sand dust ring with outline. Small 2 px shake only when the blast is on screen.
- Crater decal: dark scorched pit with a dry-grass rim and milk specks (dark splash on mud). Fades by dropping pixels in 6 steps over 600 ticks, never by alpha. No outline, so it stays flat.
- Lightning: white core with a yellow glow and outline, tiled along the ray.
- D pick toggle: two icon tiles (bolt / banana) under each select card; lit tile = white frame on blue; dim tile = dark dither. Names are engine text in the 5x7 font.
- Mud is an elongated blob of 3-5 circles; one 1 px dark lip around the outer edge only. Full detail: `ART_PLAN_O.md`.
