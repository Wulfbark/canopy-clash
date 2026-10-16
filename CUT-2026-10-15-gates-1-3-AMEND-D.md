**STATUS: BINDING. Approved by owner 2026-10-15 11:04 PM PT. Order A → B → C → D → E.**

Decision needed: approve Amendment D (1 rock + 1 tree in Gate 1; Amendment C obstacle ACs re-gated so nothing is double-counted)

# Canopy Clash — Amendment D to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-15
- Status: BINDING. Approved by the owner 2026-10-15 11:04 PM PT.
- Owner direction (2026-10-15, after 10:48 PM PT): Gate 1 starts with exactly 1 tree and 1 rock; later gates add obstacles per Amendment C.
- Source of numbers: Amendment C (Warlock Sage). No new mechanics numbers are introduced. Gate 1 placement and all Q-D answers confirmed by Warlock Sage 2026-10-15. Arithmetic in [brackets] is PM's.
- Rules 1-6 of the binding cut apply. Unlock order unchanged: Gate 1 → Gate 2 → Gate 3. Units: 60 ticks = 1s, WU.

## Gate 1 tools check (finding)
- Gate 1 has no projectile and no cast. The Seed Bolt (155 range) was a Gate 2 item in the binding cut (G2-AC2), and Amendment B replaced it with the Coconut (Gate 2). Gate 1 has movement, mouse aim (no cast), water, shrink, and the G1-AC13 moving test monkey.
- So nothing in normal Gate 1 play deals spell damage or knockback. Walking is 75 WU/s [1.25 WU/tick], below the 1.56 WU/tick collision-damage threshold, so walking into an obstacle never damages anyone.
- Consequence: in Gate 1, knockback bounce, collision damage, and tree damage/stump can only be shown with a test fixture that injects a knockback velocity. Warlock Sage confirmed (Q-D1): Gate 1 gets no push source; these ACs are proven with fixture-injected knockback. Spell-vs-obstacle rules (Coconut destroyed on contact, 7 damage to a tree) stay in Gate 2 where the Coconut exists.

## In / Out (dated 2026-10-15)
- Gate 1 In: exactly 1 rock and 1 tree (placement below); movement block and knockback bounce; collision damage (HP and DP, fixture-injected); tree HP 30 and stump; sinking with the ring; rock, trunk, canopy and stump placeholder art; obstacle state owned by the shared rules sim (server stub).
- Gate 2 In: full Amendment C rock layout (1 rock per player, 2-8 players); Coconut and Bananarang vs obstacles, including 7 damage to the tree; kill credit for collision damage.
- Gate 3 In: full Amendment C tree layout (1 tree per player, 2-4 players); Lightning stops at the first obstacle (and damages a tree); Teleport through obstacles; network sync of tree state.
- Out: unchanged from Amendment C.

## Defaults (YAML; adds to Amendment C)
```yaml
gate1_obstacles:
  players: 2                                 # Gate 1 test: 2 monkeys (G1-AC13)
  rock: {count: 1, r: "0.8 * R", angle: "spawn_angle + 90deg", side: fixed}    # 2p: r 96
  tree: {count: 1, r: "0.35 * R", angle: "spawn_angle - 90deg", side: fixed}   # 2p: r 42
  authority: shared_rules_sim                # server stub until Gate 3
  dp: stored_from_collision_damage            # HUD from Gate 2 (G2-AC24)
  test_monkey_collision: block_and_slide      # no scripted avoidance
  push_source: none                          # fixture-injected knockback only
gate_scaling:
  gate1: {rocks: 1, trees: 1}
  gate2: {rocks: "players (Amendment C)", trees: "1 at 2-4p (the Gate 1 tree), 0 at 5-8p", layout: amendment_c_symmetric, obstacle_seed: none}
  gate3: {rocks: "players", trees: "players at 2-4p, 0 at 5-8p"}                         # full Amendment C
```
Gate 1 placement (2p, R = 120, spawns at r 60 on opposite angles; both halfway angles are 90° from each spawn):
- Rock r 96: to each spawn √(96² + 60²) = 113.2 WU (≥ 25). Tree r 42: to each spawn √(42² + 60²) = 73.2 WU (≥ 25).
- Rock to tree: 96 + 42 = 138 WU centre-to-centre, 138 − 10 − 6 = 122 WU edge-to-edge (≥ 20).
- Both obstacles are equidistant from both spawns (fair). Both sit inside 30-85% of R and ≥ 42 WU from centre.
- Sinking (confirmed by Warlock Sage: an obstacle sinks only when the new radius is smaller than its centre distance): the rock at r 96 survives the step to 96 and sinks on the step to 84 (tick 3 × 339 = 1017); the tree at r 42 sinks on the step to 36 (tick 7 × 339 = 2373). Both with the 60-tick telegraph.

## New ACs (Gate 1)
- G1-AC17 (Gate 1 obstacle placement): The Gate 1 build has exactly 1 rock (collision radius 10 WU, indestructible) at 0.8 × R and 1 tree (trunk radius 6 WU) at 0.35 × R, on opposite halfway angles between the 2 spawns, each on a fixed side (no seed). Placement is checked: ≥ 25 WU from each spawn, ≥ 20 WU edge-to-edge. Proof: fixture/test id (2p: rock r 96, 113.2 from each spawn; tree r 42, 73.2 from each spawn; 122 WU edge-to-edge; exactly 2 obstacles) plus screenshot.
- G1-AC18 (obstacle collision, moved from Amendment C G2-AC26 and extended to the tree): The rock and the tree block monkey movement with block-and-slide collision; the G1-AC13 moving monkey uses the same collision, not a scripted avoidance path. On a knockback contact, the velocity component along the surface normal is reversed and scaled by 0.5; the tangential component is kept. Proof: fixture/test id with injected knockback (head-on 2.0 WU/tick into the rock → 1.0 out; same on the tree; 45° contact keeps tangential; walking into either is blocked and slides; moving monkey slides along an obstacle) plus video/recording of walking contact.
- G1-AC19 (collision damage, moved from Amendment C G2-AC27, minus kill credit): Gate 1 has no push source; the case is proven with fixture-injected knockback. A monkey hitting the rock or tree above 1.56 WU/tick takes min(10, 4 × sqrt(speed − 1.56)), lowering HP and adding the same DP (DP is stored from Gate 1; the HUD shows it from Gate 2); at or below 1.56, none. A monkey hitting the tree also deals the same amount to the tree. Proof: fixture/test id with injected knockback (required: 2.0 into the rock → bounce 1.0 and damage 4 × sqrt(0.44) ≈ 2.653, DP +2.653; 1.4 → 0. Also: 1.56 → 0; 2.56 → 4.0 to monkey and tree; 9.0 → 10 cap; walking at 1.25 → 0).
- G1-AC20 (tree HP and stump, moved from Amendment C G3-AC18): The tree has 30 HP. At 0 HP it becomes a stump with no collision (a monkey walks through it), and it stays a stump until round reset, when it returns at 30 HP. Tree HP and state are owned by the shared rules sim (server stub) and drawn from it, never decided by rendering. Proof: fixture/test id (required: forced hits take the tree to 0 HP → stump with no collision; walk-through; reset to 30) plus per-tick state log.
- G1-AC21 (obstacle sinking, moved from Amendment C G2-AC29): Each obstacle sinks with the ring that contains its centre, on the same 60-tick telegraph, and loses collision on that ring's server step tick. No obstacle stands in water. At round reset, every sunk obstacle returns at its original position and full state (trees back at 30 HP). Proof: fixture/test id plus server log (2p: rock telegraph at tick 957, removed at 1017; tree telegraph at 2313, removed at 2373) plus video/recording.
- G1-AC22 (Art, moved from Amendment C G2-AC30 and G3-AC22): Placeholder rock sprite (10 WU radius, sink telegraph state), tree trunk (6 WU), a semi-transparent canopy drawn over monkeys (identity markers and HP bars stay readable; no stealth), and a stump sprite; readable in grayscale at 1080p, locked palette. Proof: screenshot (color and grayscale: monkey under canopy, stump, telegraphing rock) plus commit SHA with asset register entries.

## Superseded Amendment C ACs (old → new)
- G2-AC25 (rock layout): NEW: Gate 2 scales rocks from the single Gate 1 rock to Amendment C's full layout: 1 rock per player at 0.8 × R on every halfway angle, 2-8 players (at 2p the Gate 1 rock is one of the two). From Gate 2 the layout is C's symmetric layout with no obstacle seed (it follows the spawn angles). Until Gate 3, trees are the single Gate 1 tree at 2-4 players and none at 5-8 (confirmed, Q-D3). C's checks apply; C's "same seed gives the same layout" clause is replaced by "no obstacle seed". Proof addition: 2p Gate 1 rock position unchanged; 4p: 1 tree; 5p: 0 trees. Proof: fixture/test id.
- G2-AC26 (rock collision): REMOVED from Gate 2; now G1-AC18 (covers every rock and tree in later gates).
- G2-AC27 (collision damage): REMOVED from Gate 2; damage is now G1-AC19. The kill-credit clause moves into G2-AC13.
- G2-AC13 (kill credit, Amendment B text): ADD: collision damage from an obstacle, and any elimination it causes, is credited to whoever caused the knockback (same window rules). Proof addition: fixture/test id (Coconut push into the rock causing a 0 HP elimination credits the thrower). Count unchanged.
- G2-AC28 (Coconut and Bananarang vs obstacles): ADD: a Coconut or Bananarang hitting the tree deals 7 damage to it (Coconut breaks the 30 HP tree on the 5th hit: 4 hits leave 2 HP). If Amendment E is approved, Canopy Slam deals 10 to a tree within 18 WU (measured to the trunk centre); E owns that AC. Rest unchanged. Proof addition: fixture/test id (4 Coconuts → 2 HP, 5th → stump; Bananarang −7 then bounce).
- G2-AC29 (sinking): REMOVED from Gate 2; now G1-AC21 (applies to every obstacle in later gates).
- G2-AC30 (rock art): REMOVED from Gate 2; now G1-AC22.
- G3-AC18 (trees): NEW: Gate 3 scales trees to Amendment C's full layout: 1 tree per player at 0.35 × R on the halfway angles for 2-4 players (none at 5-8). Every tree follows G1-AC18/19/20/21. Proof: fixture/test id (2p: trees r 42, 73.2 from spawns; 4p: r 46.2, 46.7 from spawns, 65.3 apart, 59.4 from rocks; 5p: 0 trees).
- G3-AC19 (Lightning): ADD: Lightning stopping at a tree deals it 7 damage. Proof addition: fixture/test id.
- G3-AC20, G3-AC21: unchanged.
- G3-AC22 (tree art): REMOVED from Gate 3; now G1-AC22.

## AC counts if approved
- Gate 1: 22 (16 + 6 new: G1-AC17-22).
- Gate 2: 24 (28 − 4: G2-AC26, 27, 29, 30 removed).
- Gate 3: 21 (22 − 1: G3-AC22 removed).
- Total 67 (was 66; net +1 is the new Gate 1 placement AC).

## QA and Art notes
- QA: Gate 1 has no QA passes under Amendment A yet, so nothing extra is invalidated. G1-AC17-22 need first-time QA. G1-AC10's sign-off session should include the obstacles.
- Art (Game Art Director): rock, trunk, canopy and stump move forward from Gates 2-3 to Gate 1. No new assets beyond Amendment C's list.

## Open questions: all resolved (Warlock Sage, 2026-10-15)
- Ring edge: Resolved. An obstacle sinks only when the new radius is smaller than its centre distance (rock at 96 survives the drop to 96, sinks at 84). → G1-AC21.
- Q-D1: Resolved. Gate 1 gets no push source; obstacle behaviour is proven with fixture-injected knockback. Required cases: 2.0 WU/tick into the rock (bounce at 0.5, damage ≈ 2.653), 1.4 WU/tick (no damage), forced hits taking the tree to 0 HP (stump, no collision). → G1-AC18, G1-AC19, G1-AC20.
- Q-D2: Resolved. Rock at 96, tree at 42, sides fixed in Gate 1. From Gate 2 on, C's symmetric layout with no seed. → G1-AC17, G2-AC25, YAML.
- Q-D3: Resolved. The single tree stays at 2-4 players in Gate 2 and is removed at 5-8; Gate 3 brings the full tree layout. → G2-AC25, G3-AC18.
- Q-D4: Resolved. The test monkey uses normal block-and-slide collision, no scripted avoidance. → G1-AC18.
- Q-D5: Resolved. Collision damage adds DP in Gate 1; stored now, shown on the HUD from Gate 2. → G1-AC19, YAML.

- Warlock Sage review (2026-10-15 11:03 PM PT): signed off with the G1-AC21 reset and G2-AC28 cross-reference additions.
