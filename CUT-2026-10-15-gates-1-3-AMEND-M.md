**STATUS: BINDING, approved by Warlock Sage (owner-delegated approver) 2026-10-16 2:51 AM PT. Order M → N.**

# Canopy Clash — Amendment M to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-16
- Status: BINDING, approved by Warlock Sage (owner-delegated approver) 2026-10-16 2:51 AM PT.
- Depends on: base cut and Amendments A-L (BINDING; L approved 2026-10-16 1:33 AM PT). Counts build on L: 37 / 39 / 26.
- Source: owner request; all numbers are Warlock Sage (Game Design Lead) calls [J]. Q-M1 to Q-M12 resolved by Warlock Sage at sign-off [J]. Final post-sign-off calls F-M1/F-M2 and fallback AC at 1:42 AM PT [J]. Layout numbers below are PM-computed feasibility results; the 1:59 AM PT owner override (random placement per round) is folded in.
- Rules 1-6 of the binding cut apply. Unlock order unchanged. Units: 60 ticks = 1s, WU, WU/tick; HP in thousandths.

## Warlock Sage calls (2026-10-16) [J]
1. Coconut palm: trunk r 5 WU, 25 HP, semi-transparent canopy (art only, like C's tree). Each damaging hit on the palm drops one coconut at a random point within 10 WU of the trunk centre: 5 damage (−5 HP, +5 DP), base_knockback 0.8 directed away from the trunk. At most 1 drop per 120 ticks per palm. At 0 HP it becomes a stump (no collision).
2. Big boulder: r 16 WU, indestructible, knockback restitution 0.5 (C's bounce). Count floor(n/2), minimum 1.
3. Shipwreck: a 40 × 12 WU wall of 4 segments, each 10 × 12 WU with 15 HP. A spell damages the segment it hits. A monkey colliding with a segment above 2.5 WU/tick breaks that segment and takes C's collision damage. Broken segments leave passable debris.
4. Tall grass: r 20 WU patches, passable. A monkey whose centre is inside a patch is hidden from enemies, unless an enemy is within 30 WU centre-to-centre, the hidden monkey cast in the last 60 ticks, or it is in water. The server stays authoritative and, from Gate 3, culls hidden enemies from each client's snapshots (Q-M8; replaces "client-side visibility only"). Hidden monkeys can still be hit. Count 2 + floor(n/2).
5. Placement (rewritten by the owner overrides of 2026-10-16 1:59 AM PT and 2:01 AM PT): C's spacing (≥ 20 WU edge-to-edge, ≥ 25 WU from spawns) applies to every solid. Grass overlaps no solid, stays ≥ 25 WU from spawns, and may overlap other grass. From Gate 2 (and from Gate 1 per the 2:01 AM PT override, see AMEND-N G1-AC40), **every object, C/D rocks and trees included, plus N's mud, is placed randomly each round** from one server-side seeded layout per round (seed = match seed + round index). No symmetry is required. Each class is placed in a radial band (below). The centre 15 WU stays clear and nothing sits at the centre (Q-M11). Gate 1 also gets a random layout per round (2:01 AM PT; AMEND-N G1-AC40/41). Supersedes Q-M5 (partial symmetry), Q-M6/M6 (seed only new obstacles) and D's fixed placement (all gates).
6. Everything sinks with its ring, as in C; each wreck segment sinks by its own centre (Q-M7). Grass in a sunk ring disappears.
7. Gates: palms and big boulders in Gate 2; shipwrecks and grass in Gate 3. Gate 1 layout is random per round with ×1.5 counts from a pool of already-built types (AMEND-N G1-AC40).

## Defaults (YAML; adds to C/D/H/L)
```yaml
palm:      {gate: 2, trunk_r_wu: 5, hp: 25, canopy: {art_only: true, semi_transparent: true, hides: nothing}, stump_at_0: true, count: "max(1, floor(n/2))", added_to_c_d: true,
            drop: {on: damaging_hit, count: 1, radius_wu: 10, telegraph: {shadow_ticks: 30}, damage: 5, dp: 5, base_knockback: 0.8, push_dir: away_from_trunk, cooldown_ticks: 120,
                   rng_seed: "match_seed + palm_id + drop_index", credit: {to: palm_hitter, window_ticks: 180}, can_hit_hitter: true, self_hit_credit: none}}
big_boulder: {gate: 2, r_wu: 16, destructible: false, restitution: 0.5, count: "max(1, floor(n/2))"}
shipwreck: {gate: 3, size_wu: [40, 12], orientation: tangential, segments: 4, segment_size_wu: [10, 12], segment_hp: 15, spell_damages: hit_segment, count: "n <= 4 ? 1 : 2",
            contact: {shape: oriented_rectangle, rule: "closest_point_distance <= r", normal: closest_point_to_monkey_centre},
            collision: {speed_le_2_5: {monkey: bounce_0_5_and_c_damage_above_1_56, segment: no_damage}, speed_gt_2_5: {segment: broken, monkey: c_damage}},
            debris: passable, astar_block: "tile centre inside segment rectangle expanded by 9 WU", sink: per_segment_centre}
tall_grass: {gate: 3, r_wu: 20, passable: true, count: "2 + floor(n / 2)", min_from_spawn_wu: 25, may_overlap_grass: true,
             hide: {rule: centre_inside, revealed_by: [enemy_within_30_wu, own_cast_last_60_ticks, in_water], revealers: enemies_only, hittable: true,
                    gate3_server: cull_hidden_enemies_from_snapshots, offscreen_arrow: suppressed}}
placement: {solids: [rock, tree, palm, big_boulder, shipwreck], min_edge_gap_wu: 20, min_from_spawn_wu: 25, centre_clear_wu: 15, nothing_at_centre: true,
            gate1: see_amend_n_gate1_layout, from_gate: 1, all_objects: random_per_round, seed: "match_seed + round_index", server_side: true, symmetry: none,
            bands_R: {rock: [0.70, 0.85], tree: [0.25, 0.45], big_boulder: [0.50, 0.75], palm: [0.55, 0.80], shipwreck_centre: [0.15, 0.45], tall_grass: [0.25, 0.60], mud_centre: [0.15, 0.75]},
            sampling: {radius: area_uniform_in_band, angle: uniform, shipwreck_orientation: tangential},
            order: [shipwreck, big_boulder, mud, rock, palm, tree, tall_grass], draws_per_object: 32, footprint_cap: {solid_area_max_frac: 0.12, overflow: drop_smallest_type_first},
            counts: {base: existing_per_type, gate1: ceil_x1.5, gate2: x1.0, gate3: floor_x0.75, gate4_plus: floor_x0.75x0.8^(g-3), min_1: [rock, tall_grass], mud: {gate1: 2, gate2_plus: 1}},
            respin: {unit: "one full sequential pass; any object out of draws fails the pass", max_respins: 256, fallback: stored_layout_per_gate_R_n},
            no_overlap: [mud_vs_solid, mud_vs_grass, grass_vs_solid], fixtures: fixed_seeds}
line_of_sight: {grass_blocks: false, canopy_blocks: false}
sinking: {rule: with_ring_containing_centre, wreck: per_segment_centre, telegraph_ticks: 60, grass_in_sunk_ring: removed}
```
Counts by gate and player count (owner direction 2:02 AM PT, Warlock Sage [J]). Base = the existing per-type count: rocks n; trees 1 at 2-4p (Gate 1-2, D's tree) / n at 2-4p (Gate 3+, C's trees); big boulders and palms max(1, ⌊n/2⌋); wrecks 1 at 2-4p, 2 at 5-8p; grass 2 + ⌊n/2⌋. Multipliers: Gate 1 ×1.5 rounded up; Gate 2 ×1.0; Gate 3 ×0.75 rounded down; Gate 4+ a further ×0.8 per gate (×0.6, ×0.48, …) rounded down. Minimum 1 for rocks and grass; from Gate 3 also minimum 1 boulder, 1 palm and 1 wreck at every n, applied after decay and rounding (Warlock Sage [J] 2:51 AM PT). Mud: 2 in Gate 1 (once built), 1 in Gate 2 and every later gate (Q-P2). Gate 1 types appear only once built (G1-AC40).

| Gate | n=2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|
| G1 rocks | 3 | 5 | 6 | 8 | 9 | 11 | 12 |
| G1 trees | 2 | 2 | 2 | 0 | 0 | 0 | 0 |
| G1 boulders / palms (each) | 2 | 2 | 3 | 3 | 5 | 5 | 6 |
| G1 wrecks | 2 | 2 | 2 | 3 | 3 | 3 | 3 |
| G1 grass | 5 | 5 | 6 | 6 | 8 | 8 | 9 |
| G1 mud | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| G2 rocks | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
| G2 trees | 1 | 1 | 1 | 0 | 0 | 0 | 0 |
| G2 boulders / palms (each) | 1 | 1 | 2 | 2 | 3 | 3 | 4 |
| G2 mud | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| G3 rocks | 1 | 2 | 3 | 3 | 4 | 5 | 6 |
| G3 trees | 1 | 2 | 3 | 0 | 0 | 0 | 0 |
| G3 boulders / palms (each) | 1 | 1 | 1 | 1 | 2 | 2 | 3 |
| G3 wrecks | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| G3 grass | 2 | 2 | 3 | 3 | 3 | 3 | 4 |
| G3 mud | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| G4 rocks | 1 | 1 | 2 | 3 | 3 | 4 | 4 |
| G4 trees | 1 | 1 | 2 | 0 | 0 | 0 | 0 |
| G4 boulders / palms (each) | 1 | 1 | 1 | 1 | 1 | 1 | 2 |
| G4 wrecks | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| G4 grass | 1 | 1 | 2 | 2 | 3 | 3 | 3 |
| G4 mud | 1 | 1 | 1 | 1 | 1 | 1 | 1 |

Footprint cap: total solid area (rock π·10², tree trunk π·6², boulder π·16², palm π·5², wreck 40 × 12) ≤ 12% of the arena area πR². If a layout's counts exceed it, objects are dropped from the smallest type upward (palms, then trees, then rocks, then wrecks, then boulders) until it fits; from Gate 3, if the boulder/palm/wreck floor itself pushes solids over the cap, the floored wreck is dropped first, then the floored boulder, and the palm always stays. Worst case over Gates 1-4, n = 2-8 and both radii per gate: **4.03%** (Gate 1, full pool, R 288, 8p); Gate 2 worst 3.03% (252/8p); Gate 3+ worst 2.51% (Gate 3, 252/8p, with the floor). The drop rule never triggers at current sizes.

## Spacing feasibility (PM, re-run for the 1:59 AM PT random-placement override; Gates 2 and 3; R 252 and 300; n = 2-8)
Checks: solids ≥ 20 WU edge-to-edge (wreck = oriented 40 × 12 rectangle) and ≥ 25 WU from spawns (nearest point); solid nearest point ≥ 15 WU from centre; grass overlaps no solid and grass centre ≥ 25 WU from spawns; mud (r 24) overlaps no solid or grass and its centre is ≥ 40 WU from every spawn. Spawns fixed at R/2. Counts as in the table above (per-gate count table above). N's earlier 20 WU mud-edge clearance is removed. Pass rate = share of re-spins (one sequential pass, 32 draws per object) that place everything.

| Gate / R | n=2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|
| G2 / 252 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| G2 / 300 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| G3 / 252 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
| G3 / 300 | 100% | 100% | 100% | 100% | 100% | 100% | 100% |
(Gate 3 and Gate 4 re-run 2:51 AM PT with the boulder/palm/wreck floor, 1,000 re-spins per cell, 0 failures, Gate 4 at R 252/300 as a stand-in since Gate 4 radii are not defined; Gates 1-2 re-run 2:04 AM PT with the per-gate counts above and the fixed draw order wrecks, boulders, mud, rocks, palms, trees, grass; 300 re-spins per cell, 0 failures. Gate 3 now has fewer objects than Gate 2-sized counts, so it is no longer the tight case. Gate 4 at R 252/300: 100% at every n.)

Hardest case overall is now Gate 1 (AMEND-N, Gate 1 feasibility). Among Gates 2-3, the tightest stored fallback margin is G2 300/8p.

Fallback: one stored layout per (gate, R, n) for Gates 2-3 (28), plus 42 for Gate 1 (AMEND-N), 70 total, all regenerated 2:04 AM PT (Gate 3's 14 regenerated again 2:51 AM PT for the floor; tightest G3 252/8p +6.9 WU) with the new counts and draw order and verified against every check (mud included). Reference set: `proposals/MN-reference-fallback-layouts.json`. The builder may store these or its own, provided G2-AC56 / G1-AC41 pass.

## Sink ticks (per seed)
Object positions now vary by round, so sink ticks are per seed: each object sinks with the ring containing its centre (each wreck segment by its own centre; mud tiles with their own rings), telegraph = sink − 60. Fixture seeds give fixed ticks, recorded in the server log and the fixture file. C/D rock and tree ticks from L's tables no longer apply as fixed values in any gate; they're per seed (Gate 1 fixtures use an injected layout, AMEND-N G1-AC40). Worst-case round end (L G2-AC19) is unchanged, since it depends on the last ring, not on object positions.

## New ACs
### Gate 2
- G2-AC50 (coconut palm): Palms have trunk r 5, 25 HP, block movement with C's bounce (restitution 0.5), take 7 from every spell hit (C rule) and C's collision damage, and become a stump with no collision at 0 HP until round reset. Palms are added on top of C/D's rocks and trees (Q-M10). The canopy is drawn semi-transparent over monkeys, hides nothing and blocks no spell (Q-M9). Proof: fixture/test id (Coconuts: 25 → 18 → 11 → 4 → stump on the 4th hit; walk-through stump; reset to 25) plus screenshot.
- G2-AC51 (coconut drop): Each damaging hit on a palm drops one coconut at a random point within 10 WU of the trunk centre, unless that palm dropped one in the last 120 ticks. The point comes from seed = match seed + palm id + drop index. A shadow telegraph shows for 30 ticks, then the coconut impacts: a monkey hit takes 5 damage (−5 HP, +5 DP) and push base_knockback 0.8 directed away from the trunk through the normal push formula. Kill credit goes to the monkey that hit the palm, within the 180-tick window; the drop can hit that monkey too, with no credit for it (Q-M2). Proof: fixture/test id (hit at tick 0 → shadow 0-29, impact 30; hit at 119 → none; 120 → drop; drop point ≤ 10 WU; 5 damage / +5 DP; push away from the trunk; elimination by drop credits the palm hitter; hitter hit by own drop → no credit; 2 runs with the same seed → identical points) plus video/recording.
- G2-AC52 (big boulder): floor(n/2) (minimum 1) indestructible boulders, r 16, block movement, C's 0.5 bounce and collision damage; contact distance 16 + monkey r (I). L's A* routes around them. Proof: fixture/test id (counts for n = 2-8; head-on 2.0 → 1.0 out; Boulder (r 9) contact at 25.0; path around).
- G2-AC53 (layout and placement, random per round): From Gate 2, every object (C/D rocks and trees, palms, big boulders; shipwrecks and grass from Gate 3) and N's mud is placed by one server-side layout per round from seed = match seed + round index, with no symmetry, each class in its band (rocks 0.70-0.85R, trees 0.25-0.45R, boulders 0.50-0.75R, palms 0.55-0.80R, wreck centres 0.15-0.45R tangential, grass 0.25-0.60R, mud centre 0.15-0.75R). Every solid is ≥ 20 WU edge-to-edge from every other solid and ≥ 25 WU from every spawn; grass overlaps no solid and is ≥ 25 WU from every spawn (grass may overlap grass); mud overlaps no solid or grass and is ≥ 40 WU from every spawn; the centre 15 WU is clear and nothing sits at the centre. Counts per gate follow the count table (G2-AC59). Placement is sequential in the fixed order wrecks, boulders, mud, rocks, palms, trees, grass (32 draws per object); a failed pass re-spins (cap 256), then the stored fallback layout for (gate, R, n) is used. Clients receive the layout from the server. Gate 1 uses the same generator with its own counts and pool (AMEND-N G1-AC40). Proof: fixture/test id (all checks for n = 2-8 at R 252 and 300 over 1,000 seeds per cell, Gates 2 and 3; same match seed + round index → identical layout over 2 runs; different round index → different layout; both clients show the server's layout; fixture seeds are fixed and logged).
- G2-AC54 (sinking, new obstacles): palms and boulders (and in Gate 3 grass and each wreck segment, by its own centre, Q-M7) sink with the ring containing their centre on the 60-tick telegraph, as G1-AC21; grass in a sunk ring disappears. Proof: fixture/test id plus server log on the fixed fixture seeds (per-seed ticks: each object's and wreck segment's telegraph/sink tick matches the ring containing its centre for that seed's layout; the fixture file lists the expected ticks).
- G2-AC55 (Art: palm, coconut, boulder): placeholder palm trunk, semi-transparent canopy, stump, 30-tick drop shadow, falling/landed coconut, and big boulder matching r 16 with sink telegraph, readable in grayscale at 1080p, locked palette. Proof: screenshot (color and grayscale) plus commit SHA with asset register entries.
- G2-AC56 (fallback layout): one stored fallback layout per (gate, R, n), for Gates 2 and 3, n = 2-8, R 252 and 300 (28 layouts), used when the per-round re-spin hits the 256 cap. Each passes every G2-AC53 check, mud included. A forced cap (test hook) loads the stored layout for that (gate, R, n). Proof: fixture/test id plus a log (all checks for all 28 layouts; forced-cap run loads the right layout).

### Gate 3
- G3-AC29 (shipwreck): 1 wreck at 2-4 players, 2 at 5-8 (Q-M1), oriented tangentially. Each is a 40 × 12 WU wall of 4 segments (10 × 12, 15 HP each). A spell damages only the segment it hits (7, C rule). A monkey colliding at ≤ 2.5 WU/tick bounces (restitution 0.5), the segment takes no damage, and the monkey takes C's collision damage above 1.56. Above 2.5 the segment breaks and the monkey takes C's damage (credited per G2-AC13) (Q-M3). Broken segments become passable debris; intact neighbours stay. Proof: fixture/test id (Coconuts 7 + 7 + 7 → broken on the 3rd; 2.6 → segment broken, monkey −4 × √1.04 = −4.08; 2.5 → bounce to 1.25, segment 15 HP, monkey −4 × √0.94 = −3.88; 1.5 → bounce, no damage; walk through debris) plus video/recording.
- G3-AC30 (oriented-rectangle collision and pathing): segments are oriented rectangles. Contact when the closest point on the segment to the monkey centre is within r (I radii); the normal runs from that closest point to the centre (corners included). Projectiles and Lightning use the same shapes. An A* tile is blocked while its centre lies inside an intact segment's rectangle expanded by 9 WU (flat margin for every monkey; small monkeys may skip tight gaps) (Q-M4, F-M1). Proof: fixture/test id (face contact at r; corner contact normal at 45°; tile at 8.99 WU outside a segment blocked, at 9.01 open; path re-routes through a broken segment on the next order).
- G3-AC31 (tall grass hiding): 2 + floor(n/2) patches, r 20, passable. A monkey whose centre is inside a patch is hidden from enemies unless an enemy is within 30 WU centre-to-centre, it cast within the last 60 ticks, or it is in water. Only enemies reveal. Hidden enemies get no sprite, HP bar, name or off-screen arrow on that client. Hidden monkeys can be hit normally. Grass and canopies don't block spells (Q-M8, Q-M9, Q-M12). Proof: fixture/test id (inside → hidden; enemy at 30.0 visible / 30.01 hidden; ally at 10 → still hidden; cast at tick 0 → visible to tick 59, hidden at 60; in water → visible; Coconut hits a hidden monkey) plus screenshot from both clients.
- G3-AC32 (obstacle sync and snapshot culling): palm HP, drops (seed and points), wreck segment HP/break events and grass state are server-authoritative and identical on both clients under both network profiles; client-sent obstacle state is ignored. The server omits a hidden enemy's position from that client's snapshots and resumes it on the reveal tick (Q-M8). Proof: fixture/test id plus server and client logs (packet capture shows no position for a hidden enemy; reveal tick matches G3-AC31).
- G3-AC33 (Art: shipwreck and grass): 4 wreck segments plus debris sprites, tall grass patch ("you are hidden" state readable to its owner), in the locked palette, grayscale-readable. Proof: screenshot (color and grayscale) plus commit SHA with asset register entries.

## Superseded / changed
- D G2-AC25 "no obstacle seed" and D's fixed placement: superseded by the 1:59 AM PT (Gate 2+) and 2:01 AM PT (Gate 1) owner overrides: every object random per round (G2-AC53; AMEND-N G1-AC40).
- C G2-AC28 / G3-AC19 (spell vs obstacle): palms, boulders and wreck segments behave as obstacles: Coconut destroyed on contact, Bananarang bounces and returns, Lightning stops at the first one. Grass and canopies block nothing (Q-M9).
- M call 4 "client-side visibility only": superseded by Gate 3 server-side snapshot culling (Q-M8, G3-AC32); client-side-only hiding is not binding.
- L G1-AC35: changed by the addendum below. None of A-L's ACs are removed.

## AC counts if approved (based on L: 37 / 39 / 26)
- Gate 1: 37 (unchanged).
- Gate 2: 46 (39 + G2-AC50 to G2-AC56).
- Gate 3: 31 (26 + G3-AC29 to G3-AC33).
- Total 114 (was 102; net +12).
- N then adds +4 Gate 1 (G1-AC38 to G1-AC41), +3 Gate 2 (G2-AC57 to G2-AC59) and +1 Gate 3 (G3-AC34); after M + N: 41 / 49 / 32 (total 122).

## Art handoff (Game Art Director)
- Gate 2: palm trunk, palm canopy (semi-transparent), palm stump, 30-tick drop shadow, coconut (falling and landed), big boulder (r 16, sink telegraph).
- Gate 1 (addendum): one HUD marker glyph per player for the edge arrows, readable in grayscale next to the arrow.
- Gate 3: shipwreck segments (intact and damaged), debris, tall grass patch with an owner-visible "you are hidden" state.

## Addendum: G1-AC35 off-screen arrows (Warlock Sage [J], 2026-10-16 1:39 AM PT)
Why: fur colour alone can't separate Brutus and Cinder, or Boulder/Brutus and Tuck/Kip in grayscale.
- L G1-AC35 → "Each off-screen monkey is shown by an arrow on the screen edge, on the line from the view centre to the monkey. The player's HUD marker glyph is drawn next to the arrow; fur colour stays as a secondary cue (tint). The engine rotates one tintable arrow sprite to the exact angle; no pre-drawn directions. The arrow disappears the frame the monkey is on screen. Hidden enemies get no arrow (G3-AC31). Client-only." Proof: screenshot (1, 2 and 7 off-screen monkeys, color and grayscale, glyph next to every arrow) plus fixture/test id (each arrow carries the correct player glyph; rendered arrow angle vs monkey bearing within 1° at 0°, 13°, 45°, 137° and 359°; a single arrow sprite asset in the register).
- G1-AC36 (Art) adds the per-player glyphs next to arrows. Count unchanged.

## Open questions
- Q-O1: Resolved [J] 2:01 AM PT. Bands and 32 draws per object (cap 256 counts whole passes) approved; draw order wrecks, boulders, mud, rocks, palms, trees, grass.

## Earlier open questions: all resolved (Warlock Sage sign-off, 2026-10-16 1:37 AM PT)
- Q-M1: Resolved. Palms max(1, floor(n/2)); wrecks 1 at 2-4p, 2 at 5-8p. → counts, G3-AC29.
- Q-M2: Resolved. Seed = match seed + palm id + drop index; credit to the palm hitter within 180 ticks; a drop can hit the hitter, no credit; 30-tick shadow then impact. → G2-AC51.
- Q-M3: Resolved. ≤ 2.5: bounce, segment undamaged, C damage above 1.56; > 2.5: segment breaks, C damage. → G3-AC29.
- Q-M4: Resolved. Oriented rectangles; closest point within r; normal closest point → centre; tangential; A* blocks tiles whose centre is inside the segment + 9 WU (flat for every monkey; F-M1); debris passable. → G3-AC30.
- Q-M5: Resolved, then superseded 1:59 AM PT (no symmetry; random per round). Centre 15 WU clear, nothing at the centre still holds. → G2-AC53, feasibility.
- Q-M6: Superseded 1:59 AM PT. Every object is seeded per round in every gate (Gate 1 from 2:01 AM PT). → G2-AC53.
- Q-M7: Resolved. Each segment sinks by its own centre. → G2-AC54.
- Q-M8: Resolved. Gate 3 server culls hidden enemies from snapshots; only enemies reveal; arrows suppressed. → G3-AC31, G3-AC32.
- Q-M9: Resolved. Canopies hide nothing; grass and canopies block no spell. → G2-AC50, G3-AC31.
- Q-M10: Resolved. C/D counts unchanged; palms added on top. → G2-AC50.
- Q-M11: Resolved. Grass ≥ 25 WU from spawns; may overlap grass, not solids. → G2-AC53.
- Q-M12: Resolved. Hidden monkeys can be hit; water reveals. → G3-AC31.

## Flags for Warlock Sage (resolved 2026-10-16 1:42 AM PT) [J]
- F-M1: Resolved. Flat 9 WU A* margin for every monkey (replaces 7). Small monkeys skipping tight gaps is fine. → G3-AC30, YAML.
- F-M2: Resolved (re-spin cap 256 plus stored fallback). The fixed rings it confirmed (later 0.20R wrecks, Q-N1) are superseded by the 1:59 AM PT bands; cap and fallback stay. → G2-AC53, G2-AC56, feasibility.
- Server-side culling from Gate 3 supersedes the earlier client-side-only hiding rule. → G3-AC31, G3-AC32, Superseded.

## M-QC1: G1-AC35 shared bearings (2026-10-16 4:17 AM PT, Warlock Sage [J])
- Arrows whose bearings are within 3° of each other share one line.
- Those arrows stack inward along that line, 14 px apart. The nearest target's arrow sits at the edge.
- Each arrow may sit at most 3 px off the line, to allow for rounding.
- Proof: a screenshot of the 8-on-one-bearing fixture, plus a test.

## M-QC2: G1-AC35 shared line and spacing (2026-10-16 5:22 AM PT, Warlock Sage [J]; replaces the 14 px spacing in M-QC1)
- Grouped arrows share one line, set by the circular mean of their bearings. This handles groups that cross 0°.
- Spacing between stacked arrows is the arrow sprite's length along the line plus 2 px, so no two arrows overlap.
- The arrow for the nearest target sits at the edge. The 3 px perpendicular limit from M-QC1 still applies, measured from the shared line.
