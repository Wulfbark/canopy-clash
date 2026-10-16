# Canopy Clash roster style sheet (Amendment I, G2-AC46). First pass, 2026-10-16

Sources: `proposals/roster-owner-2026-10-15.md` and `.png` (owner, verbatim) and `CUT-2026-10-15-gates-1-3-AMEND-I.md` (Art handoff and hitbox table). **Gate 1 keeps the default monkey** (`monkey_p*_sheet.png`, r 7, untouched). The roster ships in Gate 2.

## Rules (owner)
"Pixel style: one dominant clothing colour, one contrasting accent, and exaggerated body proportions per character. Big scarves, robes, vests and fists read clearly; tiny buckles, jewellery and detailed patterns won't."
- Every monkey must be identifiable by silhouette alone (see `preview/roster_silhouettes_3x.png`), then by fur value, then by its big clothing shape. Colour is the last cue.
- Use only 4 roster colours per monkey (fur, fur shade, dominant, accent) plus the shared `outline`, `skin` (muzzle and inner ear) and `shadow`. No clothing shading, patterns, buckles or jewellery.
- 1px dark outline, opaque pixels only, and nearest-neighbour filtering. It must read at 640x360 ×3 and at the 720x405 camera (×2.667 non-integer, Amendment G).

## Palette (appended to palette.json; luminance Rec.709 in brackets)
| Monkey | r (WU) | HP | fur | fur shade | dominant | accent | fur vs dom (gray) | dom vs acc (gray) |
|---|---|---|---|---|---|---|---|---|
| Boulder | 9.0 | 115 | `#6a3e20` (69.2) | `#4c2a12` | `#e8483a` (105.0) | `#e6b98a` (191.2) | 35.8 | 86.2 |
| Brutus | 8.5 | 115 | `#4a4650` (71.6) | `#2e2c34` | `#f07a1e` (140.4) | `#e8d0b0` (210.8) | 68.9 | 70.3 |
| Tuck | 8.0 | 115 | `#d4a040` (164.1) | `#a87a28` | `#efe2c0` (226.3) | `#2a5fb8` (90.2) | 62.2 | 136.2 |
| Patch | 7.0 | 100 | `#b08458` (138.2) | `#86603a` | `#3e7e30` (106.8) | `#f4f2ea` (241.8) | 31.4 | 135.1 |
| Cinder | 7.0 | 100 | `#38323e` (52.1) | `#221e28` | `#ff8a1a` (154.8) | `#e2d2a8` (210.4) | 102.6 | 55.6 |
| Sage | 6.5 | 85 | `#9a9aa2` (154.6) | `#707078` | `#1c7a70` (101.3) | `#d9c58a` (197.0) | 53.3 | 95.7 |
| Flick | 6.0 | 85 | `#b8502e` (99.7) | `#8a3820` | `#5a2e98` (63.0) | `#f0c040` (193.0) | 36.6 | 130.0 |
| Kip | 5.5 | 85 | `#cfa06a` (166.1) | `#a87c4c` | `#2f6fd0` (104.4) | `#ffd23f` (209.0) | 61.7 | 104.6 |

Sage's sand belt and Flick's yellow collar and cuffs are **FINAL (owner-approved 2026-10-16)** Art choices, because the owner named no accent for them (open question). Patch's poncho/fur and Sage's robe were retuned once to raise the grayscale contrast.

## Player identity vs costume colours (important)
Up to 8 players can pick the same monkey, so **costume colours never carry identity**. Identity stays on (1) the overhead marker shape plus player colour (`hud_markers_sheet`, already built, drawn on the HUD layer) and (2) a planned player-colour ground ring around the shadow. The default monkey's identity scarf is not used on roster sprites, because it would collide with Kip's scarf and Tuck's sash.
Costume colours close to identity colours (RGB distance < 60; full list < 90 in `preview/verify_report.json`):

| player colour | costume colour | RGB distance |
|---|---|---|
| P6 | tuck_acc | 16.3 |
| P4 | cinder_dom | 20.5 |
| P4 | brutus_dom | 27.3 |
| P1 | tuck_dom | 28.3 |
| P7 | flick_dom | 29.3 |
| P6 | kip_dom | 29.7 |
| P1 | brutus_acc | 41.9 |
| P4 | tuck_fur | 42.1 |
| P1 | cinder_acc | 44.7 |
| P8 | boulder_fur | 45.3 |
| P4 | flick_acc | 51.2 |
| P1 | patch_acc | 59.0 |

These clashes are acceptable because identity uses the marker shape, which differs for every player, and never colour alone. Even so, an orange P4 marker over Brutus or Cinder, or a cyan/blue P6 over Kip or Tuck, sits on the same hue. The marker's 1px dark outline separates them. QA should check these at 720x405.

## Canvas, anchor and footprint
- **32x32 no longer fits.** Boulder's 9 WU footprint does fit (shadow 19 px wide), but Brutus is 37 px wide with his fists, Cinder 33 px wide with raised hands, and Sage and Flick 40 px tall, and the overhead marker needs 7 px more. All roster frames use **40x44** (one size for every monkey, so the engine uses one atlas grid).
- **Anchor (20,38)** = the ground-shadow centre = the collision centre. The shadow is an ellipse with its outer pixel centres at r on the x axis (2 px tall, flattened ground circle). Measured outer pixel centre for each monkey: boulder 9.0 (r 9.0), brutus 8.0 (r 8.5), tuck 8.0 (r 8.0), patch 7.0 (r 7.0), cinder 7.0 (r 7.0), sage 6.0 (r 6.5), flick 6.0 (r 6.0), kip 5.0 (r 5.5). Half-integer radii (8.5, 6.5, 5.5) come out 0.5 px under, because an odd-width shadow centred on a pixel can't show a .5 radius. The engine can draw the exact hitbox ring if needed.
- Upper-body art (hoods, ears, scarves, fists) may extend past the footprint (Amendment I).
- Marker offset: draw the `hud_markers` overlay 3 px above each monkey's head top (front idle). Head-top rows from the turnaround are stored in the sprite plan.

## Silhouettes (pass 2, 2026-10-16)
### Boulder (r 9.0 WU)
- Owner (verbatim): "Very round brown monkey, exposed belly, bright red vest, thick legs"
- Silhouette: A ball: body ellipse 27x19 (vest) on stub legs 3x3, with a small sunk-in head (9x9) and tiny ears on top. No neck and no visible arms.
- Proportions (px, front): body 27x19, head 9x9, legs 3x3. Front bbox incl. shadow: 29x31.

### Brutus (r 8.5 WU)
- Owner (verbatim): "Large charcoal monkey, broad shoulders, oversized fists, orange wrestling singlet"
- Silhouette: A V torso: shoulders 25 px wide taper to an 11-px waist. Arms drop from the shoulder tips to 7x7 fists out wide (37 px total). A small head up high. In side view one fist is punched forward.
- Proportions (px, front): shoulders 25, waist 11, fists 7x7 at x±14, head 7x7, legs 3x7. Front bbox incl. shadow: 37x35.

### Tuck (r 8.0 WU)
- Owner (verbatim): "Short, wide golden monkey, square stance, cream tunic with a thick blue sash"
- Silhouette: A wide, flat, square tunic (29x10) with legs at its far corners, stub arms at the tunic edge, and a round head with ears sitting straight on the shoulders. The thick blue sash crosses it. In side view it's a square block on front and back legs.
- Proportions (px, front): tunic 29x10, head 11x9, legs 3x6 at x±11. Front bbox incl. shadow: 33x29.

### Patch (r 7.0 WU)
- Owner (verbatim): "Medium brown monkey, hunched silhouette, blocky green poncho and white head wrap"
- Silhouette: A bell-shaped poncho (13 px at the top to 23 px at the bottom) with the head low in the neck opening under a white wrap. In side view the poncho leans forward and the head is pushed 10 px ahead and low (the hunch).
- Proportions (px, front): poncho 13→23 x 16, head 9x9, legs 3x5. Front bbox incl. shadow: 25x28.

### Cinder (r 7.0 WU)
- Owner (verbatim): "Medium black monkey, large hands, bright orange sleeveless coat and cream trousers"
- Silhouette: A long narrow coat (9x17) with arms held straight out and big 5x7 hands raised at shoulder height (a T shape, 33 px wide). Cream trouser legs show below. In side view one arm reaches forward with the hand raised.
- Proportions (px, front): coat 9x17, arms 7x2, hands 5x7 at x±13, trousers 2x6. Front bbox incl. shadow: 33x36.

### Sage (r 6.5 WU)
- Owner (verbatim): "Tall, thin grey monkey, triangular teal robe and large pointed hood"
- Silhouette: Unchanged: a tall triangle robe with the apex at the pointed hood tip (40 px tall incl. shadow), a grey face in the hood and a sand belt line.
- Proportions (px, front): robe base 21, height 29 + hood tip 6. Front bbox incl. shadow: 23x40.

### Flick (r 6.0 WU)
- Owner (verbatim): "Skinny reddish monkey, pointed fur silhouette, oversized purple jacket"
- Silhouette: A pointed 4-spike fur crown (up to 7 px), a flared oversized jacket with sleeves flaring out wider at the bottom, all set high on long stick legs (11 px).
- Proportions (px, front): jacket 13→19 x 11, sleeves flare to x±12, legs 1x11, crown 4-7 px. Front bbox incl. shadow: 27x40.

### Kip (r 5.5 WU)
- Owner (verbatim): "Tiny tan monkey, thin limbs, large ears, blue shorts and a long yellow scarf"
- Silhouette: Unchanged: the smallest (24 px tall), with 7-px ears wider than the head. A long yellow scarf hangs down the front and trails behind in side view.
- Proportions (px, front): head 9x9, ears 7x7, body 9x7, legs 1x4. Front bbox incl. shadow: 23x24.
## Frame list (matches the existing default monkey sheets plus crouch)
- Main sheet: rows front, back, side_r (mirror for left) × 10 columns idle_0-1, run_0-3, splash_0-3.
- Crouch sheet: rows front, back, side_r × crouch_0-2 (12-tick Slam tell).
- First pass (this step): front, back and side idle only (`roster_<name>_turnaround.png`, 120x44).

## Silhouette distinctness (pass 2, 2026-10-16; pixel IoU of shadow-free silhouettes aligned at the anchor)
Target met: **every pair ≤ 0.75 in all three views** (28 pairs × 3 views).
- Front: worst **boulder-patch 0.719**, mean 0.49. Top 3: [['boulder-patch', 0.719], ['boulder-tuck', 0.674], ['patch-sage', 0.625]].
- Back: worst **boulder-patch 0.723**, mean 0.494. Top 3: [['boulder-patch', 0.723], ['boulder-tuck', 0.69], ['patch-sage', 0.62]].
- Side: worst **brutus-cinder 0.645**, mean 0.488. Top 3: [['brutus-cinder', 0.645], ['boulder-brutus', 0.618], ['boulder-tuck', 0.613]].
- Pass 1 had a worst of 0.802 (front, Boulder–Cinder) and 0.846 (side, Tuck–Patch).
- Changes in pass 2: Boulder is a rounder, lower ball; Brutus has a V torso with fists out wide; Tuck is a wide flat square on corner legs; Patch has a bell poncho and a forward hunch in side view; Cinder has a narrow coat with arms out and hands raised (T shape); Flick has a high flared jacket on long legs with a 4-spike crown. Sage and Kip are unchanged. No colours, canvas or anchor changed.
- Provisional: Sage's sand belt and Flick's yellow collar/cuffs remain Art placeholders until the owner picks accents.

## Pass 3 — full sheets (2026-10-16)
- Sage sand belt and Flick yellow collar: **FINAL**. Boulder and Patch both stay brown (separated by silhouette + dom colour). Markers on the HUD layer at `roster.marker_offset`.
- Per character: `roster_{name}_sheet.png` 400x132 (rows front/back/side_r; idle_0-1, run_0-3, splash_0-3), `roster_{name}_crouch_sheet.png` 120x132, `roster_{name}_water_tint.png` 160x132 (per-size tint, since the default 32x32 overlay doesn't fit 40x44). Rings: `sprites/hud/hud_roster_rings_sheet.png` 192x80 (24x10 frames, pivot 12,5; row=character, col=p1-p8). Frame 40x44, anchor (20,38). Tuck unchanged.
- idle_0 is byte-equal to the turnaround frames.
- Pairwise silhouette IoU, worst per frame: idle ≤0.726 (front/back Boulder–Patch), side ≤0.646 (Brutus–Cinder); run worst 0.729 (back/run_2 Boulder–Patch). All ≤0.75.
- Crouch_2 vs idle_0 IoU: boulder .729, brutus .659, tuck .635, patch .719, cinder .513, sage .854, flick .604, kip .540 (Sage's tell is weakest; it reads by dust + ticks).
- Known: Boulder's run reads mostly by bob (stub legs); front run_0 differs from idle by only 6-23 px.

## Pass 4 — readability fixes (2026-10-16)
- Crouch: Sage, Boulder and Patch now squash vertically toward the feet (f1/f2: Sage .78/.62, Boulder & Patch .80/.60) on top of the x-stretch. Crouch_2 vs idle_0 IoU: Sage .854→.699, Boulder .729→.603, Patch .719→.634 (others unchanged).
- Run: Boulder, Flick, Kip get a 3-px leg lift with a 1-px stride, plus an arm swing (outer body columns move ±2 px vertically opposite the legs; Flick/Kip also ±1 px horizontally). Front run_0 vs idle_0 changed px: Boulder 13→52, Flick 6→54, Kip 6→43.
- Water tint (all 8): foam waterline (2 rows) with a foam lip, solid water_deep below AY−8 and a water/water_deep dither between, instead of a sparse water checker. Existing palette colours only.
- IoU after: idle worst 0.726 (front/idle_1 Boulder–Patch); run worst 0.723 (back/run_1/3); side worst 0.646. All ≤0.75.

## Amendment K (2026-10-16)
Roster sheets retagged G1-AC29 (moved from G2-AC46). Gate 1 uses idle_0-1 and run_0-3; splash, crouch and tint are Gate 2 (G2-AC17 scope). Readability is proofed at 640x360 ×3 (`preview/kl_mockup_*`); the 720x405 lineup/mockup is superseded by L.
