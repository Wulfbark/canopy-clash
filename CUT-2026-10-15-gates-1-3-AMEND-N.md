**STATUS: BINDING, approved by Warlock Sage (owner-delegated approver) 2026-10-16 2:51 AM PT. Order M → N.**

**Theme:** Eight monkeys are stranded on a shrinking jungle island, and only one monkey can survive. The sea eats the shore ring by ring; the last monkey standing wins.

# Canopy Clash — Amendment N to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-16
- Status: BINDING, approved by Warlock Sage (owner-delegated approver) 2026-10-16 2:51 AM PT. Applied after M (order M → N). Note: the upcoming AMEND-O will change G2-AC57's mud shape.
- Depends on: base cut and Amendments A–L (BINDING; L approved 2026-10-16 1:33 AM PT). Counts build on L: 37 / 39 / 26, then N adds +4 Gate 1, +3 Gate 2, +1 Gate 3 → 41 / 42 / 27. After M (37 / 46 / 31) + N the counts are 41 / 49 / 32 (122).
- Source: owner request, 2026-10-16 1:40 AM PT, verbatim: "Lets make the terrain be grass instead of wooden planks". Relayed by Canopy Clash. Warlock Sage sign-off [J] 2026-10-16 with two conditions (tall-grass distinctness; earth-crack telegraph contrast). Owner extension, 2026-10-16 1:55 AM PT, verbatim: "Lets get rid of the circular lines but keep they're functionality. Lets add textiles we'll do different shades of grass with bits of light dirt, and one mud area that slows the characters slightly. To help Think of an island that these monkeys got stuck on and only one monkey can survive". Warlock Sage calls on the extension [J] 2026-10-16 1:56 AM PT.
- Rules 1–6 of the binding cut apply. Unlock order unchanged. Units: 60 ticks = 1s, WU, WU/tick; HP in thousandths.

## Owner rules
6. (2:01 AM PT, relayed by Warlock Sage [J]) Gate 1 also gets a random layout each round (supersedes D's fixed rock and tree). Gate 1 counts = Gate 2 counts ×1.5, rounded up, per type (mud included: 2 patches once mud exists). Same seeding as Gate 2+. Only already-built types appear. Gate 1 fixtures use fixed seeds plus a fixture-injected layout.
1. (1:40 AM PT) Terrain is grass instead of wooden planks.
2. (1:55 AM PT) No circular ring lines are drawn; the shrinking rings keep working exactly as before.
3. (1:55 AM PT) Floor texture: different shades of grass with bits of light dirt.
4. (1:55 AM PT) One mud area that slows monkeys slightly.
5. (1:55 AM PT) Theme: a stranded island where only one monkey survives.

## Warlock Sage calls (2026-10-16) [J]
1. Sign-off on N's grass floor, earth rim, and dirt/grass debris, on the two conditions below.
2. Tall-grass hiding patches (M) must be clearly distinct from the grass floor: taller swaying blades, a darker or bluer green, and an outline at the patch edge. → G3-AC34.
3. The earth-crack telegraph must contrast with grass in both hue and value: dark cracks plus a pulse or flash over the 60 ticks. → G1-AC38.
4. (1:56 AM PT) No ring lines or ring seams are drawn. Rings are mechanically unchanged (12 WU steps, 60-tick telegraph, server radius). The current platform edge reads as an island shoreline: an earth/sand rim against the water. [F] context: Warlock draws no ring lines; its edge reads from the tiles. → G1-AC8, G1-AC11.
5. (1:56 AM PT) G1-AC38 is met by the pulsing crack on the doomed band plus a value darkening toward wet sand over the 60 ticks; it must pass the grayscale capture. → G1-AC38.
6. (1:56 AM PT; placement rewritten 1:59 AM PT) Mud, Gate 2: one patch, radius 24 WU. **Owner override 1:59 AM PT [J]:** its centre is random each round (part of M's per-round layout), anywhere from 0.15R to 0.75R and ≥ 40 WU from every spawn; this supersedes the centred-mud call; walk speed ×0.8 while the monkey's centre is inside; A* cost ×1.25 on mud tiles; no effect on knockback or friction; mud tiles sink with their rings. Mud overlaps no solid and no grass (the 20 WU mud-edge clearance is removed, 1:59 AM PT); the 15 WU clear centre still holds for solids. → G2-AC57.
8. (2:02 AM PT) Mud at the shore: mud is clipped at the shoreline and the sand rim is always drawn over it; mud sinks ring by ring (any part inside a sunk ring disappears). → G2-AC57.
9. (2:02 AM PT) Telegraph on mud: inside a doomed band mud does not darken; its telegraph is pale cracks plus the pulse. Mud is included in the G1-AC38 grayscale check. → G1-AC38.
10. (2:02 AM PT, render note) The shader must not sample the rim seam row (seams_drawn: false). → G1-AC11.
7. (1:56 AM PT) Floor variation: grass shades and light-dirt specks stay within ±10% of the base floor value; tall grass stays outside that band (G3-AC34 still passes in grayscale); mud reads distinctly from light dirt. → G1-AC39, G2-AC58.

## Scope (art, plus the readability ACs and one Gate 2 mud mechanic)
1. Platform tiles: pixel-art jungle grass on top (replaces wood-plank fill).
2. Rim: dirt / earth cliff edge where the platform meets the water (replaces broken-plank rim).
3. Shrink telegraph: **mechanics unchanged** (60 ticks, 12 WU rings, server-scheduled). Visually the ring shows cracking earth and darkening grass instead of plank cracks / creak, with Warlock Sage contrast rules (G1-AC38).
4. Debris: dirt and grass clods instead of plank splinters (same spawn cadence and sheet layout unless Art changes frame count; still ~4 frames).
5. Tall-grass patches (M): distinct from the floor per G3-AC34.
6. No ring lines or ring seams anywhere; the only edge is the shoreline (earth/sand rim against water) at the server radius.
7. Floor: patchy grass in several shades with light-dirt specks, within ±10% of the base floor value (G1-AC39).
8. Mud (Gate 2): one patch at a random spot each round, r 24 WU, ×0.8 walk speed, A* ×1.25 (G2-AC57); reads distinctly from light dirt (G2-AC58).
9. No change to timings, radii, hitboxes, water contact, or shrink steps. AC count +8 (G1-AC38, G1-AC39, G1-AC40, G1-AC41, G2-AC57, G2-AC58, G2-AC59, G3-AC34). Proof for reworded ACs stays a screenshot (plus existing logs where F/L already require them).

## Defaults (YAML; adds to A/L/M)
```yaml
platform_render: {ring_lines: none, ring_seams: none, seams_drawn: false, shader_samples_rim_seam_row: false, draw_order: [water, floor, mud, rim_over_mud, tall_grass, debris, monkeys], edge: shoreline_earth_sand_rim_at_server_radius}   # supersedes A ring_seams_every_wu: 12 (render only)
floor_tiles: {base: grass, variants: [grass_shades, light_dirt_specks], value_band: "base ±10%", tall_grass_value: outside_band}
telegraph_visual: {band: doomed_ring, cracks: dark_pulsing, value_ramp: toward_wet_sand_over_60_ticks, grayscale_identifiable: true}
mud: {gate: 2, count: 1, centre: random_per_round, centre_band_R: [0.15, 0.75], min_from_spawn_wu: 40, r_wu: 24, inside_rule: monkey_centre_inside, walk_speed_mult: 0.8, astar_cost_mult: 1.25,
      knockback: unchanged, friction: unchanged, sinks: ring_by_ring_clipped, shore: {clipped_at_shoreline: true, rim_drawn_over_mud: true}, telegraph: {darken: false, pale_cracks: true, pulse: true}, overlap: {solids: false, grass: false}}
```

## Grep of cut files (plank / wood / wooden)
Hits that are **terrain** and need rewording under N:

| Location | Text | Action |
|---|---|---|
| A §Terrain (item 1) | "Planks break off in rings…" | Supersede wording → grass/earth rings drop |
| A G1-AC8 NEW | "planks drop in 12 WU rings" | Reword AC (below) |
| A Art handoff | "broken-plank rim strip", "plank-chunk debris" | Supersede → earth rim, grass/dirt debris |
| F Why | "jagged plank rim art" | Historical; binding AC is F's G1-AC8 |
| F G1-AC8 | "jagged rim art" (binding edge proof) | Reword AC (below) to grass/earth rim |
| A G1-AC11 NEW | rim strip, debris sprite, crack overlay (plank-era deliverables) | Reword AC (below) to grass/earth |
| L G1-AC8 ADD | edge proof via offscreen render; "jagged art" tolerance from F | Keep F tolerances; rim is now earth |

Hits that are **not** terrain (no change):
- B Out list / BRIEF: "Wooden Sword Swipe" (Gate 4+ spell name).
- Palette id `wood` used for tree bark / UI chrome (Art may keep the swatch; platform fill no longer uses it as the floor).

Asset register / ASSETS.md name `arena_plank_debris_sheet` is updated by Game Art Director when the new sheet lands (rename or replace; new sha256). Not an AC reword.

## Reworded ACs

### G1-AC8 (edge visual; supersedes A NEW + F Change + L ADD for wording only)
- Measure on the platform layer only, with monkeys and overlays hidden, along 360 rays at every shrink step (L: offscreen full-arena render of the same shader when the platform does not fit the view).
- Outside the radius: 0 WU on every ray. No platform pixel may be drawn outside the server radius.
- Inside the radius: median 2.0 WU or less, and no single ray more than 5.0 WU. This allows for the jagged **earth / dirt cliff** rim art (was jagged plank rim).
- Visible edge: grass platform inside the radius, water outside; the current edge reads as an island shoreline (earth/sand rim against the water). Rings of grass/earth drop in 12 WU steps (was planks). No ring lines, ring seams, danger line or ring overlay are drawn anywhere on the platform (owner 1:55 AM PT). Lethality comes only from the server radius, never from tile or sprite bounds.
- Telegraph: the 60-tick telegraph band follows the true server ring, not the jagged art (F unchanged). Visual of the telegraph is pulsing earth cracks plus value darkening toward wet sand per G1-AC38, not plank cracks and not a line.
- Timing: the drawn edge updates on the same frame as the server step. At radius 0: server reports 0 and the same frame shows 0 platform pixels.
- Proof: fixture/test id plus the 360-ray measurement log per step, plus **screenshots** per step showing no ring line or seam (unchanged proof type).

### G1-AC11 (Art tiles; supersedes A NEW tile/edge/rim clauses; K's monkey clauses stay under G1-AC29)
- The 16×16 platform tile art is texture only: **jungle grass** fill (replaces wood-plank fill). Floor variety per G1-AC39 (grass shades, light-dirt specks). A shader or mask driven by the server radius cuts the platform at the current radius; **no ring seams or lines are drawn** (supersedes A's "draws ring seams every 12 WU"). Render note (2:02 AM PT): `seams_drawn` is false, so the shader must not sample the rim seam row; a test capture shows no seam texels inside the platform. The visible cut matches the server radius (see G1-AC8).
- Art deliverables (locked palette, grayscale-readable at 1080p):
  - **Shoreline earth / sand** rim strip (no ring seam) (intact and broken/after-drop rows) for the shader- or mask-cut edge.
  - **Dirt and grass clod** debris sprite sheet, about 4 frames (replaces plank-chunk debris; register path may rename from `arena_plank_debris_sheet`).
  - Pulsing crack overlay plus a 60-tick value ramp toward wet sand that contrasts with grass in hue and value (G1-AC38) — not plank creak art and not a line.
- Water fill reuses the existing water frames.
- Proof: **screenshot** (color and grayscale) of intact, telegraphing, and dropped states plus commit SHA with asset register entries.

### G1-AC12 (telegraph)
- Unchanged mechanically (60 ticks, server-scheduled, drop on step tick). Readable-in-grayscale clause stands; the contrast bar for the earth-crack look is G1-AC38. Visual theme follows G1-AC11. No AC reword required unless QA's checklist still says "plank creak"; then treat checklist text as editorial under N.

## New ACs

### Gate 1
- G1-AC38 (Art: earth-crack telegraph contrast) [J]: No ring line is drawn. During each 60-tick shrink telegraph, the doomed band (the ring about to drop) shows pulsing dark earth cracks plus a value darkening toward wet sand over the 60 ticks, contrasting with the grass floor in both hue and value, so the band is identifiable in grayscale at 1080p. Mechanics unchanged (60 ticks, 12 WU rings, server-scheduled; drop on the step tick). Inside a doomed band, mud does not darken: its telegraph is pale cracks plus the same pulse, and the band must also be identifiable over mud in grayscale (once mud exists in the build). Proof: **screenshot** (grayscale) of a telegraphed band on the grass floor, early and late in the 60 ticks, where the band is identifiable and no ring line is drawn; once mud exists, a second capture with the band crossing mud (pale cracks, no darkening) where the band is identifiable in grayscale.
- G1-AC39 (Art: floor variation and shoreline) [J]: The platform floor uses several grass shades with light-dirt specks, all within ±10% of the base floor value (measured as mean luminance per 16×16 variant tile vs the base tile); the current edge reads as a shoreline (earth/sand rim against water); no ring lines or seams are drawn. Proof: **screenshot** (color and grayscale) of the full platform plus a value log of every floor variant tile vs the base.

- G1-AC40 (Gate 1 random layout) [J, owner 2:01 AM PT]: Gate 1 gets one server-generated layout per round from seed = match seed + round index, using M's generator (G2-AC53: bands, spacing checks, 32 draws per object, re-spin cap 256, stored fallback). Supersedes D's fixed rock and tree (D G1-AC17). Counts are Gate 2 counts ×1.5 rounded up, per type: rocks ⌈1.5n⌉ (3/5/6/8/9/11/12 for n = 2-8), trees 2 at 2-4p and 0 at 5-8p, and once Gate 2 is built palms and big boulders ⌈1.5 × max(1, ⌊n/2⌋)⌉ (2/2/3/3/5/5/6) and 2 mud patches (no overlap between patches); once Gate 3 is built wrecks ⌈1.5 × Gate 3 count⌉ (2 at 2-4p, 3 at 5-8p) and grass ⌈1.5 × (2 + ⌊n/2⌋)⌉ (5/5/6/6/8/8/9) (Q-P1 resolved; full table in AMEND-M, G2-AC59 count scaling and 12% footprint cap apply). Only types already built appear in the pool. Gate 1 fixtures (D tests, J2, K3) use fixed seeds plus a fixture-injected layout. Proof: fixture/test id (all checks for n = 2-8 at R 288 and 336 over 1,000 seeds for each pool stage; counts per type and n; same seed + round index → identical layout over 2 runs; different round index → different layout; injected-layout hook used by the D/J2/K3 fixtures) plus server log.
- G1-AC41 (Gate 1 fallback layouts) [J]: one stored fallback layout per (pool stage, R, n) for Gate 1: stages rocks+trees, +palms/boulders/mud, full pool; R 288 and 336; n = 2-8 (42 layouts). Each passes every G1-AC40 check. A forced cap loads the right layout. Proof: fixture/test id plus a log (all checks for all 42 layouts; forced-cap run).

### Gate 2
- G2-AC59 (object counts by gate and footprint cap) [J, owner 2:02 AM PT]: Per-type counts = base × gate multiplier (Gate 1 ×1.5 up; Gate 2 ×1.0; Gate 3 ×0.75 down; Gate 4+ a further ×0.8 per gate, down), minimum 1 for rocks and grass, and from Gate 3 minimum 1 boulder, 1 palm and 1 wreck at every n after decay and rounding (Warlock Sage [J] 2:51 AM PT); mud 2 in Gate 1, 1 from Gate 2 (count table in AMEND-M). Total solid footprint ≤ 12% of πR²; over the cap, objects are dropped smallest type first until it fits; if the Gate 3+ floor itself pushes solids over the cap, drop the floored wreck first, then the floored boulder; the palm always stays. Proof: fixture/test id (counts for every type, gate 1-4 and n = 2-8 match the table; a test with inflated counts drops palms first, then trees, until ≤ 12%; Gate 3 at n = 2 → 1 boulder, 1 palm, 1 wreck; a test with an inflated floor footprint drops the wreck, then the boulder, never the palm; footprint log per layout).
- G2-AC57 (mud patch) [J]: [Note: the upcoming AMEND-O will change the mud shape in this AC.] One mud patch, radius 24 WU, its centre placed by M's per-round layout (G2-AC53) anywhere from 0.15R to 0.75R and ≥ 40 WU from every spawn; it overlaps no solid and no tall grass. While a monkey's centre is inside, its walk speed is ×0.8; A* cost is ×1.25 on mud tiles; knockback and friction are unchanged. Mud is clipped at the shoreline and the sand rim is always drawn over it; it sinks ring by ring, and any part inside a sunk ring disappears. Proof: fixture/test id on fixed seeds (Patch walks a straight line across the mud diameter: ticks = 1.25× the same walk on grass, ±1 tick; equal-push knockback fixture gives identical displacement on mud and grass; A* picks the cheaper detour when the mud path costs more; mud placement checks for n = 2-8 at R 252 and 300 over 1,000 seeds and in all 28 fallback layouts; mud tiles sink on the ticks for that seed; a seed with mud crossing the shoreline shows the rim drawn over the clipped mud and the sunk part gone on the step tick) plus server log and screenshot.
- G2-AC58 (Art: mud distinct) [J]: The mud patch reads distinctly from light dirt and from the grass floor, in colour and in grayscale (mud value outside the floor's ±10% band and separable from the light-dirt specks). Proof: **screenshot** (color and grayscale) with mud and light-dirt specks in the same frame.

### Gate 3
- G3-AC34 (Art: tall grass distinct from floor) [J]: M's tall-grass hiding patches are clearly distinct from N's grass floor: taller swaying blades, a darker or bluer green than the floor, and an outline at the patch edge. Patch edges are visible in grayscale at 1080p. Hiding rules stay as M (G3-AC31). Proof: **screenshot** (grayscale) showing patch edges visible against the grass floor.

## Counts
- After L only: 37 / 39 / 26 (total 102).
- After L + N: **41 / 42 / 27** (total 110; +G1-AC38, +G1-AC39, +G1-AC40, +G1-AC41, +G2-AC57, +G2-AC58, +G2-AC59, +G3-AC34).
- After M + N (M → 37 / 46 / 31, plus N's eight): **41 / 49 / 32** (total 122). Was 41 / 48 / 32 = 121 before G2-AC59 (count scaling and footprint cap, 2:02 AM PT).

## Not affected
- Gameplay (except G2-AC57 mud): water contact, shrink intervals, ring size (12 WU), telegraph length (60 ticks), obstacle sink ticks (L/D), hitboxes, pathfinding, M's tall-grass hide radii and reveal rules.
- Builder may keep building J–L against current plank art until Game Art Director lands the grass/earth assets; then swap tiles, rim, telegraph overlay, and debris. Tall-grass distinctness art waits on M + N.

## Art handoff (Game Art Director)
- Replace platform fill tiles with pixel-art jungle grass (16×16 texture; procedural tiling to R 336 per L).
- Replace `arena_rim_strip` broken-plank look with dirt/earth cliff rim (intact + broken rows; jagged tolerance still within F's G1-AC8 bounds).
- Replace telegraph crack overlay art: dark earth cracks + pulse/flash over 60 ticks with hue and value contrast vs grass (G1-AC38); readable in grayscale.
- Replace `arena_plank_debris_sheet` with dirt/grass clod debris (~4 frames); update ASSET_REGISTER.md / ASSETS.md name, path, and sha256.
- Floor: several grass shades plus light-dirt speck variants within ±10% of the base value (G1-AC39); shoreline earth/sand rim; no ring seams or lines.
- Mud (Gate 2): one r 24 WU centre patch, distinct from light dirt in colour and grayscale (G2-AC58).
- Telegraph: pulsing cracks plus value ramp toward wet sand on the doomed band (G1-AC38).
- Tall grass (with M): value outside the floor band, taller swaying blades, darker or bluer green than the floor, outlined patch edge (G3-AC34).
- Coordinate with Canopy Clash for the client swap (draw order: water → grass platform → tall grass → debris → monkeys). Update `art/SPRITE_SPEC.md` and `art/STYLE_GUIDE.md` ring/debris/grass lines when assets land (those docs are not binding cuts).

## Spacing feasibility with mud
- History: with centred mud and a 20 WU clearance, M's 0.16R wreck ring failed; Warlock Sage moved it to 0.20R (Q-N1, 1:57 AM PT).
- Superseded by the 1:59 AM PT owner override: mud and every object are placed randomly per round in bands, with no clearance beyond no-overlap. The pass rates, hardest case, fallback set and per-seed sink ticks are in AMEND-M, "Spacing feasibility" and "Sink ticks". Result: places at 100% of re-spins at every n on both radii, in both Gates 2 and 3; all 28 stored fallback layouts pass, mud included.

## Reworded D placement ACs (2:01 AM PT override)
- D G1-AC17 (Gate 1 obstacle placement), as amended by L: → "Gate 1 obstacles are placed by the per-round random layout of G1-AC40 (counts, pool, spacing, cap, fallback). Placement is checked: every solid ≥ 25 WU from each spawn, ≥ 20 WU edge-to-edge, centre 15 WU clear." Proof: fixture/test id on fixed seeds plus screenshot. L's fixed numbers (rock r 230.4, tree r 100.8, 315.2 edge-to-edge) become the fixture-injected layout for the D tests, not a placement rule.
- D G2-AC25 (rock layout): → "Gate 2 rocks and trees are placed by G2-AC53 (random per round); counts unchanged (rocks n; tree 1 at 2-4p, 0 at 5-8p)." The "Gate 1 rock is one of the two" and "no obstacle seed" clauses are removed.
- D YAML `rock`/`tree` fixed `r`/`angle`/`side`: superseded by M's placement YAML; D sink ticks and J2/K3 obstacle-dependent fixtures use the injected layout.

## Gate 1 feasibility (PM, re-run 2:04 AM PT: per-gate counts, 2 mud patches, fixed draw order)
Same checks and generator as M (bands, 32 draws per object in order wrecks, boulders, mud, rocks, palms, trees, grass; cap 256), Gate 1 counts from M's count table, the 2 mud patches don't overlap each other, R 288 and 336, spawns at R/2. 300 re-spins per cell.

| Pool / R | n=2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|
| Rocks + trees / 288 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Rocks + trees / 336 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| + palms, boulders, 2 mud / 288 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| + palms, boulders, 2 mud / 336 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Full pool / 288 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| Full pool / 336 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |

Hardest case: **Gate 1, full pool, R 288, 8 players** (12 rocks, 6 boulders, 6 palms, 3 wrecks, 9 grass, 2 mud; footprint 4.03%, the worst of any gate): 0 failed re-spins in 3,000. Tightest stored fallback margins over the 20/25 WU rules: Gate 1 +palms/boulders/mud 336/8p +2.6 WU, full pool 336/8p +2.9, +G2 types 288/7p +2.9, full pool 288/8p +3.5.

Fallback: all 42 Gate 1 layouts (3 pool stages × 2 radii × n = 2-8) regenerated and verified (70 total with Gates 2-3) in `proposals/MN-reference-fallback-layouts.json`.

## Superseded / changed (wording only; binding after owner approves N)
- A YAML `ring_seams_every_wu: 12` and A G1-AC11 "draws ring seams every 12 WU" → no seams or lines (render only; ring mechanics unchanged). Base cut "Danger ring drawn from the server radius" stays superseded (A).
- A terrain item 1; A G1-AC8 NEW; A G1-AC11 tile/rim/debris clauses; A Art handoff rim/debris bullets.
- F Why (plank cause) and F G1-AC8 "jagged rim" phrasing → earth rim; numeric tolerances unchanged.
- L G1-AC8 ADD remains; rim material is grass/earth under N.
- M G3-AC33 (Art: shipwreck and grass): tall-grass look must also satisfy G3-AC34 when both are approved.

## Open questions
- Q-P1: Resolved [J] 2:04 AM PT. Gate 1 wrecks/grass = Gate 3 base ×1.5; Gate 1 trees = Gate 2 tree count ×1.5 (2 at 2-4p).
- Q-P2: Resolved [J] 2:04 AM PT. Mud: 2 patches in Gate 1, 1 in Gate 2 and every later gate.
- Q-O1: Resolved [J] 2:01 AM PT (bands, 32 draws per object, fixed draw order wrecks, boulders, mud, rocks, palms, trees, grass).
- Q-N1: Resolved [J] 1:57 AM PT (wrecks 0.20R), then superseded by the 1:59 AM PT random-placement override (wreck centres in a 0.15-0.45R band).
- Gameplay otherwise: none. Optional Art: keep palette swatch id `wood` for bark/UI, or add `dirt` / `grass_mid` / `grass_tall` platform swatches — Game Art Director's call within the locked palette.

## QA correction N-QC1: G1-AC38 numeric bar (2026-10-16 3:44 AM PT, Warlock Sage [J])
- End value: at tick 60 of the telegraph, the mean relative luminance of the doomed-ring grass tiles is 0.55 × the base grass value, within ±0.03.
- Ramp: darkening never decreases from tick 0 to tick 60. No frame is brighter than the one before it, with a per-frame tolerance of 0.005. In any 10-tick window, darkening changes by at most 0.12 of the base value.
- Measurement: sample the same tiles every frame, masking out crack-overlay pixels, monkeys and objects.
- Mud tiles: N says mud tiles show pale cracks and do not darken, so they are left out of this check. Warlock Sage's note about measuring mud against its own base is not used.
- Proof: per-frame luminance log, or API JSON with the fixture id.

## N-QC2 (2026-10-16 4:17 AM PT, Warlock Sage [J])
- In N-QC1, "luminance" means display grey: the sRGB-encoded value, not linear relative luminance.
