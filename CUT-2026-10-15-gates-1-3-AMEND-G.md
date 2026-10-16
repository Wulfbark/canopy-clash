Decision needed: approve Amendment G (platform size by player bracket and gate; 720x405 camera for Gate 1 at 4-8 players)

# Canopy Clash — Amendment G to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-15
- Status: BINDING. Owner approved 2026-10-16 12:08 AM PT after Warlock Sage sign-off.
- Owner direction (2026-10-15): the Gate 1 platform should be double its current size, and Gate 2 should then reduce it by 20%. Owner override (2026-10-15, 11:35 PM PT): sizes by player bracket and a 720x405 camera case, as below.
- Design calls: Warlock Sage (Game Design Lead), 2026-10-15. All numbers re-computed by PM (see "Verification").
- Rules 1-6 of the binding cut apply. Unlock order unchanged. Units: 60 ticks = 1s, WU; 1 tile = 12 WU.

## Calls (owner override + Warlock Sage, 2026-10-15, final)
1. Start radius by bracket and gate:
| bracket | Gate 1 | Gates 2-3 |
|---|---|---|
| 2-3 players | 14 tiles, 168 WU | 13 tiles, 156 WU |
| 4-8 players | 16 tiles, 192 WU | 14 tiles, 168 WU |
2. Rings stay 12 WU. Shrink interval stays round_half_up(240 × √alive), no initial hold.
3. Spawns at R/2; rocks at 0.8R, trees at 0.35R, scaled from each gate's R for that bracket. Each gate's layout comes from that gate's R. D's Gate 1 positions stay fixed within Gate 1 only.
4. Camera: static, full arena always visible, no panning. Default logical view 640x360 at integer scale. When arena diameter + margin exceeds 360, use a fixed logical 720x405 view (×1.125 of 640x360), nearest-neighbour scaled to the window. Only Gate 1 at 4-8 players triggers it: 384 + 2 × 10 margin = 404 ≤ 405.
5. Gate 1 acceptance stays at 2 monkeys; the 4-8 player Gate 1 layout is proven by fixture (G1-AC23).
6. Spell ranges, 8-player cap and pace unchanged.

## Area ratios (replaces the earlier "double the size" note)
| comparison | 2-3 players | 4-8 players |
|---|---|---|
| Gate 1 vs old (A: 120 / 132) | 168²/120² = 1.96× | 192²/132² = 2.12× |
| Gates 2-3 vs Gate 1 | 156²/168² = 0.862× (−13.8%) | 168²/192² = 0.766× (−23.4%) |
| Gates 2-3 vs old | 1.69× | 1.62× |
| 4-8 bracket vs 2-3 bracket | Gate 1: 192²/168² = 1.31×; Gates 2-3: 168²/156² = 1.16× | |
"Double" is met to within tile rounding in both brackets (1.96× and 2.12×). The −20% step is −13.8% (2-3) and −23.4% (4-8), because tiles are whole.

## Defaults (YAML; replaces A's arena.start_radius_wu and C/D layout radii)
```yaml
arena:
  start_radius_wu:
    players_2_3: {gate1: 168, gate2: 156, gate3: 156}
    players_4_8: {gate1: 192, gate2: 168, gate3: 168}
  ring_width_wu: 12
camera:
  mode: static_full_arena
  default_logical_view: [640, 360]   # integer scale
  large_logical_view: [720, 405]     # x1.125, nearest-neighbour to window
  use_large_when: "2 * R + 2 * margin > 360"   # only Gate 1 at 4-8 players
  margin_wu: 10
  centre_world: [320, 180]
spawn: {ring_radius_wu: "R / 2", max_radius_adjustment_wu: 5}
obstacles: {rock_r: "0.8 * R", tree_r: "0.35 * R"}
```

## Camera check
| case | diameter | + 2×10 margin | view height | result |
|---|---|---|---|---|
| Gate 1, 2-3p | 336 | 356 | 360 | 640x360 |
| Gate 1, 4-8p | 384 | 404 | 405 | 720x405 |
| Gates 2-3, 2-3p | 312 | 332 | 360 | 640x360 |
| Gates 2-3, 4-8p | 336 | 356 | 360 | 640x360 |
All PASS. At 720x405 the view is centred on world (320,180), so it spans world x −40..680 and y −22.5..382.5; the platform (y −12..372) fits with 10.5 WU spare.

## Verification (PM)
- Warlock Sage's figures confirmed: tiles/radii above; 192²/168² = 1.306 ("about 1.31×"); 384 + 20 = 404 ≤ 405; Gate 1 2p spawns 84, rock 134.4, tree 58.8; rock sinks on step 3 (957/1017) and tree on step 10 (3330/3390); Gate 2 2p rocks 124.8, tree 54.6.
- Sink steps per gate and bracket: R 168 → rock step 3, tree step 10; R 156 → rock 3, tree 9; R 192 → rock (153.6) step 4, tree (67.2) step 11.
- Sink ticks and round lengths assume nobody is eliminated earlier (all monkeys idle at centre at full HP; last 0 HP = radius-0 tick + 666).

### Spacing, sink and round tables (limits: ≥ 25 to spawns, ≥ 20 edge-to-edge, 30-85% of R, ≥ 15 from centre). C layout (1 rock per player; trees at 2-4 players).
Gate 1, 2-3 players (R 168, spawns 84, rock 134.4, tree 58.8):
| n | interval | rock–spawn | rock–rock edge | tree–spawn | tree–tree edge | tree–rock edge | rock tel/sink | tree tel/sink | radius 0 / last 0 HP |
|---|---|---|---|---|---|---|---|---|---|
| 2 | 339 | 158.5 | 248.8 | 102.5 | 105.6 | 59.6 | 957/1017 | 3330/3390 | 4746/5412 |
| 3 | 416 | 117.6 | 212.8 | 74.7 | 89.8 | 59.6 | 1188/1248 | 4100/4160 | 5824/6490 |
D's Gate 1 pair (2p): rock–tree edge 177.2.

Gate 1, 4-8 players (R 192, spawns 96, rock 153.6, tree 67.2; fixture only):
| n | interval | rock–spawn | rock–rock edge | tree–spawn | tree–tree edge | tree–rock edge | rock tel/sink | tree tel/sink | radius 0 / last 0 HP |
|---|---|---|---|---|---|---|---|---|---|
| 4 | 480 | 109.3 | 197.2 | 67.9 | 83.0 | 70.4 | 1860/1920 | 5220/5280 | 7680/8346 |
| 5 | 537 | 94.6 | 160.6 | — | — | — | 2088/2148 | — | 8592/9258 |
| 6 | 588 | 85.3 | 133.6 | — | — | — | 2292/2352 | — | 9408/10074 |
| 7 | 635 | 79.0 | 113.3 | — | — | — | 2480/2540 | — | 10160/10826 |
| 8 | 679 | 74.6 | 97.6 | — | — | — | 2656/2716 | — | 10864/11530 |

Gates 2-3, 2-3 players (R 156, spawns 78, rock 124.8, tree 54.6):
| n | interval | rock–spawn | rock–rock edge | tree–spawn | tree–tree edge | tree–rock edge | rock tel/sink | tree tel/sink | radius 0 / last 0 HP |
|---|---|---|---|---|---|---|---|---|---|
| 2 | 339 | 147.2 | 229.6 | 95.2 | 97.2 | 54.2 | 957/1017 | 2991/3051 | 4407/5073 |
| 3 | 416 | 109.2 | 196.2 | 69.3 | 82.6 | 54.2 | 1188/1248 | 3684/3744 | 5408/6074 |

Gates 2-3, 4-8 players (R 168, spawns 84, rock 134.4, tree 58.8):
| n | interval | rock–spawn | rock–rock edge | tree–spawn | tree–tree edge | tree–rock edge | rock tel/sink | tree tel/sink | radius 0 / last 0 HP |
|---|---|---|---|---|---|---|---|---|---|
| 4 | 480 | 95.7 | 170.1 | 59.4 | 71.2 | 59.6 | 1380/1440 | 4740/4800 | 6720/7386 |
| 5 | 537 | 82.8 | 138.0 | — | — | — | 1551/1611 | — | 7518/8184 |
| 6 | 588 | 74.6 | 114.4 | — | — | — | 1704/1764 | — | 8232/8898 |
| 7 | 635 | 69.1 | 96.6 | — | — | — | 1845/1905 | — | 8890/9556 |
| 8 | 679 | 65.3 | 82.9 | — | — | — | 1977/2037 | — | 9506/10172 |
All PASS in every gate and bracket. Tightest: Gates 2-3 3p tree–rock edge 54.2 (limit 20); Gates 2-3 4p tree–spawn 59.4 (limit 25). All obstacles sit at 35% or 80% of R and ≥ 54.6 WU from centre.

## ACs whose numbers change (old → new; text otherwise unchanged)
- Binding G1-AC3 (viewport) [consequence of the camera call; see Conflicts]: "Logical viewport is 640x360 with nearest-neighbor filtering and integer scaling" → 640x360 at integer scale, except the G1-AC14 large case, which is a 720x405 logical view nearest-neighbour scaled to the window (non-integer: ×2.667 at 1920x1080). No blurred pixels in either case. Proof: screenshot at 1920x1080 for both views plus commit SHA.
- A G1-AC14 (static camera) → "static full-arena camera, 640x360, or 720x405 when the arena needs it". The whole start-radius platform is visible at all times, with no pan or zoom during a round; the 720x405 view is used only when 2R + 20 > 360 (Gate 1 at 4-8 players). Proof: screenshot at 2p (640x360) plus video/recording; the 4-8p case is proven by G1-AC23.
- A G1-AC6 (shrink): 2-3p start radius 168 (was 120), 4-8p 192 (was 132). 2p sequence 168 → 156 → …, 14 steps to 0; 4p 192 → 180 → …, 16 steps. First step 2p tick 339, 8p tick 679 (unchanged). Proof: fixture/test id plus server log (2p at 168, 4p at 192).
- A G1-AC7 (water): 2p test case at radius 168: dist 161 safe (0 drain), dist 161.01 drains 0.15.
- A G1-AC10 (owner playtest, 2 monkeys): 2p worst case 5412 ticks (90.2s), was 4056 (67.6s). Pace confirmed by Warlock Sage.
- A G2-AC11 (spawn): Gates 2-3 spawns at 78 WU for 2-3p (allowed 73-83) and 84 WU for 4-8p (79-89); Gate 1 at 84 (2-3p) and 96 (4-8p, fixture). Was 60 / 66.
- A G2-AC19 (termination): Gate 2 2p: 13 steps × 339 = radius 0 at tick 4407 (73.5s); both reach 0 HP at tick 5073 (84.6s), a same-tick draw.
- A YAML and worked numbers (2p=120, 4p=132, 8p=132): replaced by the bracket table.
- C G2-AC25 (rock layout) proof numbers: 2p r 124.8, 147.2 from spawns; 4p r 134.4, 95.7; 8p r 134.4, 65.3 from spawns, 82.9 edge-to-edge.
- C G3-AC18 (trees) proof numbers: 2p r 54.6, 95.2 from spawns; 4p r 58.8, 59.4 from spawns, 71.2 edge-to-edge, 59.6 edge to rocks.
- C distance table: replaced by the Gates 2-3 tables above.
- D G1-AC17 (Gate 1 placement, 2p): rock r 134.4, 158.5 from each spawn; tree r 58.8, 102.5 from each spawn; 177.2 edge-to-edge.
- D G1-AC21 (sinking, 2p): rock telegraph 957, removed 1017 (the drop to 132); tree telegraph 3330, removed 3390 (was 2313 / 2373).
- D G1-AC18, G1-AC19, G1-AC20 (fixtures): speeds and damage unchanged; fixture positions move to the new obstacle positions.
- D G2-AC25 (scale-up): "2p: Gate 1 rock position unchanged" → the Gate 1 positions stay fixed within Gate 1 only; each gate's layout comes from that gate's R (2p rock 134.4 in Gate 1 → 124.8 in Gate 2).
- D YAML gate1_obstacles comments (r 96 / 42): now 134.4 / 58.8 (2-3p).
- Unchanged: every spell number (B, E), HP and water drain, knockback, collision damage, telegraph length, interval rule, 8-player cap.

## New ACs
- G1-AC23 (Gate 1 large-arena camera, fixture): a fixture loads the Gate 1 layout at 4-8 players (R 192, spawns at 96, the C layout at R 192: rocks at 153.6, trees at 67.2 for 4 players). The camera switches to the fixed 720x405 logical view, and the full platform plus the 10 WU margin is visible with no pan or zoom. Gate 1 acceptance play stays at 2 monkeys. Proof: screenshot (4p and 8p fixture at 1920x1080, platform edge visible on all sides) plus fixture/test id.
- G2-AC36 (gate and bracket size switch): each build reads R from GameRules data by gate and bracket (Gate 1: 168 / 192; Gates 2-3: 156 / 168), not hard-coded. Spawns, obstacle radii and the camera view derive from that R. Proof: fixture/test id (n = 2-8 per gate: R, spawn radius, obstacle radii, view size) plus commit SHA.

## AC counts if approved (based on A-E: 22 / 29 / 22; F excluded)
- Gate 1: 23 (22 + G1-AC23).
- Gate 2: 30 (29 + G2-AC36).
- Gate 3: 22.
- Total 75.

## Art handoff (Role Art: Game Art Director)
- Check every placeholder sprite (monkeys, tiles, rim strip, rock, trunk, canopy, stump, HP bar, effects) at the non-integer 720x405 scale (×2.667 at 1920x1080, nearest-neighbour). Uneven pixel widths will appear; confirm 1px outlines, identity markers and HP bars stay readable and nothing shimmers during movement. Proof: screenshot per G1-AC23 plus Art sign-off note in ASSET_REGISTER.md.

## QA notes
- Gate 1 evidence for G1-AC3, G1-AC6, G1-AC7, G1-AC14, G1-AC17, G1-AC21 and the G1-AC10 session must be re-run at R = 168. G1-AC23 needs first-time QA.

## Conflicts
- Binding G1-AC3 and the brief require integer scaling ("nearest-neighbor filtering, integer scaling"). The 720x405 view is non-integer at common window sizes (×2.667 at 1080p, ×1.778 at 720p). G supersedes G1-AC3 for that one case, as written above. The owner's camera call implies this, but it's flagged here because it changes a binding AC and a brief rule.
- G1-AC23's 4-8 player Gate 1 fixture uses C's layout at R 192 (all checks pass). D's single rock and tree pair is defined only for 2 players. At odd player counts (5, 7), D's "opposite halfway angles" pair would put the tree on a spawn's angle, 28.8 WU from that spawn: it still passes the 25 WU check, but it isn't on a halfway angle. See Q-G4.

## Open questions
- Q-G1 to Q-G3: Resolved 2026-10-15 by Warlock Sage (flat sizes, then superseded by the owner's bracket override; rock moving between gates is fine; pace confirmed).
- Q-G4 (open, Warlock Sage): the Gate 1 camera fixture at 4-8 players needs an obstacle layout. Should it use C's full layout scaled to R 192 (1 rock per player, trees at 4 players; every check passes), or D's single rock and tree? D's pair at 5 or 7 players would put the tree on a spawn's angle, 28.8 WU from it. I propose C's layout.

## Warlock Sage review (2026-10-15 11:36 PM PT)
- G signed off.
- Q-G4 resolved: the Gate 1 4-8p camera fixture uses C's full layout scaled to R 192.
- The G1-AC3 integer-scaling exception covers the 720x405 case only, with nearest-neighbour scaling (no smoothing or blur). The owner must confirm this exception when approving.
