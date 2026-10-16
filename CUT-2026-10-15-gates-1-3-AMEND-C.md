**STATUS: BINDING — approved by owner 2026-10-15 10:48 PM PT. Approval order A → B → C.**

Decision needed: approve Amendment C (rocks in Gate 2, trees in Gate 3) adding obstacle ACs to the Gates 1-3 cut

# Canopy Clash — Amendment C to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-15
- Status: BINDING. Approved by the owner 2026-10-15 10:48 PM PT.
- Source: Warlock Sage (Game Design Lead) obstacle calls, 2026-10-15. Numbers used exactly; nothing invented. Arithmetic in [brackets] is PM's.
- Depends on: Amendment A (start radius, ring steps, 60-tick telegraph, spawn ring), Amendment B (Coconut, Bananarang, Lightning, Teleport, DP, knockback friction) and the health update (HP, DP, kill credit). Recommended approval order: A, B, then C.
- Rules 1-6 of the binding cut apply (no soft pass, no scope creep through chat, success is not PR count). Units: 60 ticks = 1s, distances in WU.

## Warlock Sage calls (2026-10-15)
1. Spells vs obstacles: Coconut is destroyed on obstacle contact. A Bananarang hitting an obstacle counts as a hit: it bounces and starts homing back. The Lightning line stops at the first obstacle. Teleport is allowed through obstacles; if it lands overlapping one, collision pushes the monkey out on the next tick.
2. Rocks and trees both block movement. On knockback, velocity along the surface normal reverses with 0.5 restitution. Collision damage only above 1.56 WU/tick: damage = 4 × sqrt(speed − 1.56), capped at 10. It lowers HP and adds DP; kill credit goes to whoever caused the knockback.
3. Rocks: indestructible, collision radius 10 WU. Trees: trunk radius 6 WU, 30 HP; spells and monkey collisions damage them; Coconut breaks one in 5 hits (7 dmg). A broken tree leaves a stump with no collision. Canopy is art only, drawn semi-transparent over monkeys; not climbable, no stealth.
4. Layout (final, replaces the earlier count rule): 2-4 players: 1 rock and 1 tree per player; rocks at 0.8R and trees at 0.35R, both on the angle halfway between neighbouring spawns. 5-8 players: n rocks at 0.8R on the halfway angles, no trees. R = start radius; spawns at R/2. Constraints kept as checks: ≥ 25 WU from any spawn, ≥ 20 WU apart edge-to-edge, within 30-85% of R, centre 15 WU clear.
7. Follow-ups (2026-10-15): every spell does 7 damage to a tree; monkey-tree collisions use the collision-damage formula and both the monkey and the tree take it; spacing is edge-to-edge; an obstacle sinks with the ring that contains its centre.
5. Obstacles sink with their ring on the same 60-tick telegraph; no islands.
6. Gates: rocks in Gate 2, trees in Gate 3 (destructible state is network-synced).

## In / Out (dated 2026-10-15)
- Gate 2 In: rocks for 2-8 players (layout, movement block, knockback bounce, collision damage, Coconut/Bananarang interaction, sinking).
- Gate 3 In: trees for 2-4 players (layout, 30 HP, stump, canopy art), Lightning stop at first obstacle, Teleport overlap push-out, network sync of tree state.
- Out: climbing, stealth/concealment, any other obstacle type, obstacle regrowth.

## Defaults (YAML; adds to Amendments A and B)
```yaml
obstacles:
  layout:
    players_2_to_4: {rocks: players, trees: players, rock_r: "0.8 * R", tree_r: "0.35 * R", angle: halfway_between_neighbouring_spawns}
    players_5_to_8: {rocks: players, trees: 0, rock_r: "0.8 * R", angle: halfway_between_neighbouring_spawns}
    R: start_radius_wu          # spawns at R/2
  checks: {min_dist_from_spawn_wu: 25, min_gap_edge_to_edge_wu: 20, radial_band: "0.30..0.85 * R", centre_clear_wu: 15}
  sink: {with_ring: ring_containing_centre, telegraph_ticks: 60, islands: none}
  movement: blocks
  knockback_bounce: {normal_restitution: 0.5}
  collision_damage: {threshold_wu_per_tick: 1.56, formula: "min(10, 4*sqrt(speed - 1.56))", adds_dp: true, credit: knockback_source}
rock: {gate: 2, collision_radius_wu: 10, destructible: false}
tree: {gate: 3, trunk_radius_wu: 6, hp: 30, damaged_by: {spell_hit: 7, monkey_collision: "min(10, 4*sqrt(speed - 1.56)) to both monkey and tree"}, broken: {stump: true, collision: none}, canopy: {art_only: true, draw: semi_transparent_over_monkeys, climbable: false, stealth: false}, net_synced: true}
spell_vs_obstacle: {coconut: destroyed, bananarang: counts_as_hit_bounce_then_home, lightning: stops_at_first, teleport: passes_through_overlap_pushed_out_next_tick}
```
Layout distances (PM-verified, centre-to-centre; Warlock Sage's figures confirmed):
| players | R | rock r | tree r | rock–spawn | rock–rock | tree–spawn | tree–tree | tree–rock |
|---|---|---|---|---|---|---|---|---|
| 2 | 120 | 96 | 42 | 113.2 | 192.0 | 73.2 | 84.0 | 54.0 |
| 3 | 120 | 96 | 42 | 84.0 | 166.3 | 53.3 | 72.7 | 54.0 |
| 4 | 132 | 105.6 | 46.2 | 75.2 | 149.3 | 46.7 | 65.3 | 59.4 |
| 5 | 132 | 105.6 | — | 65.0 | 124.1 | — | — | — |
| 8 | 132 | 105.6 | — | 51.3 | 80.8 | — | — | — |
Smallest edge-to-edge gaps: tree–tree 65.3 − 12 = 53.3 (4p), tree–rock 54.0 − 16 = 38.0 (2p/3p), rock–rock 80.8 − 20 = 60.8 (8p); all ≥ 20. Smallest obstacle–spawn: 46.7 (4p tree), ≥ 25. All obstacles sit at 35% or 80% of R (inside 30-85%) and ≥ 42 WU from centre.
Worked numbers: speed 2.56 → 4 × 1 = 4.0 dmg; 3.56 → 4 × √2 = 5.66; cap 10 reached at speed 1.56 + 6.25 = 7.81. Coconut vs tree: 4 hits = 28 (stands), 5th = 35 (broken).

## New ACs

### Gate 2 (rocks)
- G2-AC25 (obstacle layout, rocks): The server places one rock per player at 0.8 × R (R = start radius) on each angle halfway between neighbouring spawns (spawns at R/2), for 2-8 players. Every layout also satisfies the checks: ≥ 25 WU from every spawn, ≥ 20 WU edge-to-edge from every other obstacle, within 30-85% of R, none within 15 WU of (320,180). Same seed (spawn rotation) gives the same layout. Proof: fixture/test id (2p: rocks at r 96, 113.2 from spawns; 4p: r 105.6, 75.2; 8p: r 105.6, 51.3 from spawns, 80.8 apart; constraint checks for every player count 2-8). Resolved 2026-10-15 by Warlock Sage (OQ-C1, C2, C3, C5).
- G2-AC26 (rock collision): Rocks are indestructible with collision radius 10 WU and block monkey movement. On a knockback contact, the velocity component along the surface normal is reversed and scaled by 0.5; the tangential component is kept. Proof: fixture/test id (head-on 2.0 WU/tick → 1.0 out; 45° contact keeps tangential) plus video/recording.
- G2-AC27 (collision damage): A monkey hitting an obstacle at a speed above 1.56 WU/tick takes min(10, 4 × sqrt(speed − 1.56)) damage, which lowers HP and adds the same DP. At or below 1.56 there is no damage. Kill credit for the damage, and for any resulting elimination, goes to whoever caused the knockback (G2-AC13 window). Proof: fixture/test id (1.56 → 0; 2.56 → 4.0; 3.56 → 5.66; 9.0 → 10 cap; credit to the pusher; walking into a rock → 0).
- G2-AC28 (Coconut and Bananarang vs obstacles): A Coconut touching an obstacle is destroyed (no push, no damage to monkeys). A Bananarang touching an obstacle counts as a hit: it bounces off and starts homing back to the thrower (G2-AC23 bounce behavior). Proof: fixture/test id (Coconut despawns on rock contact; Bananarang bounce then return).
- G2-AC29 (obstacle sinking): An obstacle sinks with the ring that contains its centre (Resolved, OQ-C6), telegraphing on the same 60-tick telegraph as that ring and disappearing (no collision) on the ring's server step tick. No obstacle ever stands in water or forms an island. Proof: fixture/test id (2p rock at r 96 survives the step to 96, sinks on the step to 84; 4p rock at r 105.6 sinks on the step to 96) plus server log (telegraph start, step tick, obstacle removal tick) plus video/recording.
- G2-AC30 (Art, rock): Placeholder rock sprite matching the 10 WU collision radius, with sink telegraph, readable in grayscale at 1080p, in the locked palette. Proof: screenshot (color and grayscale) plus commit SHA with asset register entries.

### Gate 3 (trees and remaining spell interactions)
- G3-AC18 (trees and tree layout): For 2-4 players, the server places one tree per player at 0.35 × R on the same halfway angles as the rocks (no trees for 5-8 players). Trees have trunk radius 6 WU and 30 HP, block movement, and use the G2-AC26 bounce. Every spell hit (Coconut, Bananarang, Lightning) deals 7 damage to a tree, so 5 hits break it. A monkey colliding with a tree above 1.56 WU/tick takes min(10, 4 × sqrt(speed − 1.56)) and the tree takes the same amount. At 0 HP the tree becomes a stump with no collision. Proof: fixture/test id (2p: trees at r 42, 73.2 from spawns; 4p: r 46.2, 46.7 from spawns, 65.3 apart, 59.4 from rocks; 5p: 0 trees; 4 Coconuts → 2 HP, 5th → stump; Bananarang and Lightning each −7; collision at 2.56 → monkey −4 and tree −4; monkey walks through stump). Resolved 2026-10-15 by Warlock Sage (OQ-C4).
- G3-AC19 (Lightning vs obstacles): The Lightning line stops at the first obstacle along it; monkeys behind it are not hit. Proof: fixture/test id (rock between caster and target → no hit; target in front → hit).
- G3-AC20 (Teleport vs obstacles): Teleport passes through obstacles. If the landing position overlaps an obstacle, collision pushes the monkey out on the next tick, with no damage. Proof: fixture/test id (teleport across a rock; landing overlap resolved on tick +1).
- G3-AC21 (tree network sync): Tree HP, break events and stump state are server-authoritative and replicated identically to both clients under both network profiles; client-sent tree state is ignored. Proof: fixture/test id plus server and client logs.
- G3-AC22 (Art, trees): Placeholder tree trunk, a semi-transparent canopy drawn over monkeys (monkeys stay readable beneath; no stealth), and a stump sprite. Proof: screenshot (color and grayscale: monkey under canopy, stump) plus commit SHA with asset register entries.

## AC counts if approved (assuming A and B approved: 16 / 22 / 17)
- Gate 1: 16 (unchanged).
- Gate 2: 28 (22 + 6: AC25-30).
- Gate 3: 22 (17 + 5: AC18-22).

## Art handoff (Role Art: Game Art Director). Placeholder, locked palette.
- Rock sprite (10 WU radius) with a sink telegraph state.
- Tree trunk (6 WU radius), damaged state optional.
- Semi-transparent canopy drawn over monkeys; must not hide identity markers or HP bars.
- Stump sprite (no collision).
- Each asset goes in ASSET_REGISTER.md with origin, rights, and sha256. Proof per G2-AC30 / G3-AC22.

## Superseded or affected
- Binding cut: nothing superseded; additions only. G2-AC9 tick order: obstacle collisions resolve in step 2 (movement) and projectile/obstacle contacts in step 4 (hits) (PM placement within Warlock Sage's 6-step order; no new rule).
- Amendment B: G2-AC20 gains "Coconut destroyed on obstacle contact" as a despawn path; G2-AC23 bounce applies to obstacles.

## Open questions: all resolved
- OQ-C1: Resolved 2026-10-15 by Warlock Sage. No split rule: 2-4 players get 1 rock + 1 tree per player, 5-8 get rocks only. → G2-AC25, G3-AC18, YAML.
- OQ-C2: Resolved 2026-10-15 by Warlock Sage. Obstacles sit on the halfway angles between spawns, giving n-fold symmetry at any player count. → G2-AC25, G3-AC18.
- OQ-C3: Resolved 2026-10-15 by Warlock Sage; distances verified by PM (table above). → G2-AC25, G3-AC18.
- OQ-C4: Resolved 2026-10-15 by Warlock Sage. Every spell does 7 to a tree; monkey-tree collisions use the same formula and both take the damage. → G3-AC18.
- OQ-C5: Resolved 2026-10-15 by Warlock Sage. 20 WU spacing is edge-to-edge. → G2-AC25.
- OQ-C6: Resolved 2026-10-15 by Warlock Sage. An obstacle sinks with the ring that contains its centre. → G2-AC29.

## PM note (flag, for Warlock Sage confirmation; does not change any number)
- Ring boundary: at 2p and 3p (R 120), rocks sit at r 96, exactly on a ring boundary (120 → 108 → 96). G2-AC29 reads "contains its centre" with the same convention as water: the obstacle sinks on the step where the new radius is less than its centre distance (so the 96 WU rock stays at radius 96 and sinks on the step to 84). Proof case added to G2-AC29.
