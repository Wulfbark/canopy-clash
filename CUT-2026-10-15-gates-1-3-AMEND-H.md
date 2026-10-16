Decision needed: approve Amendment H (monkey-on-monkey collision: solid 7 WU bodies, walk push in Gate 1, knockback transfer in Gate 2, same-tick obstacle push-out)

# Canopy Clash — Amendment H to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-15
- Status: BINDING. Owner approved 2026-10-16 12:08 AM PT after Warlock Sage sign-off.
- Depends on: Amendments A-E (BINDING) and F, G (assumed approved). Counts build on G (23 / 30 / 22).
- Source: Warlock Sage (Game Design Lead) calls and sign-off, 2026-10-15 (Q-H1 to Q-H8 resolved; H6 changed from the PM proposal). Arithmetic is PM-verified.
- Rules 1-6 of the binding cut apply. Unlock order unchanged. Units: 60 ticks = 1s, WU, velocities in WU/tick.

## Warlock Sage calls (2026-10-15)
1. Monkeys are solid circles with the binding monkey radius of 7 WU everywhere (Q-H1 resolved; replaces the earlier "5 WU"). Monkeys touch at 14 WU centre-to-centre.
2. Monkeys never overlap. Any overlap is separated on the same tick, split by inverse mass.
3. A knocked-back monkey hitting another exchanges velocity along the contact normal by mass ratio, restitution 0.8; tangential velocity is kept.
4. The transferred push does no damage and adds no DP. Kill credit goes to whoever caused the original hit, within the 180-tick window. Chains of 3 or more monkeys resolve in the same tick.
5. Walk push (Q-H2, Q-H3): onto a still target, push speed = 0.5 × walk_along_normal × min(1, m_walker / m_target), where walk_along_normal is the walk component along the contact normal; the walker slides tangentially. Head-on, the pair drifts at walk × (m1 − m2)/(m1 + m2) toward the lighter monkey; equal masses stall. Walking never damages and adds no DP.
8. Walk-push credit (Q-H6, changed): a walk push counts as contact for kill credit. The last monkey to touch the victim, by hit or walk push, within 180 ticks before water entry gets the kill.
9. Same-tick push-out (Q-H7): a Teleport landing on a monkey resolves on the same tick, and obstacle push-out also happens on the same tick (supersedes C/D "next tick").
10. Slam (Q-H8): a transfer can push a crouching Slam caster; the crouch still blocks movement input.
6. C's obstacle collision damage applies only to obstacles (never monkey-monkey).
7. Tick order: monkey collision runs in the Push step, after Hits and before Water.

## Radius check (resolved)
The monkey radius is 7 WU everywhere (Q-H1), matching the binding cut ("collision radius 7", water dist + 7), B (Coconut 9.3, Bananarang 3.6 + 7) and C/D obstacle contact (17 rock, 13 tree). Monkey-monkey contact is at 14 WU. No other numbers change.

## Verification of the collision math (1D along the normal; m = mass_factor; e = 0.8)
v1' = (m1·v1 + m2·v2 − m2·e·(v1 − v2)) / (m1 + m2)
v2' = (m1·v1 + m2·v2 + m1·e·(v1 − v2)) / (m1 + m2)
| striker m1 | target m2 | v1, v2 | v1' | v2' | momentum before / after |
|---|---|---|---|---|---|
| 1.0 | 1.0 | 2.0, 0 | 0.20 | 1.80 | 2.0 / 2.0 |
| 1.0 | 1.5 | 2.0, 0 | −0.16 (bounces back) | 1.44 | 2.0 / 2.0 |
| 1.5 | 1.0 | 2.0, 0 | 0.56 | 2.16 | 3.0 / 3.0 |
| 1.0 | 1.0 | 2.0, −1.0 (head-on) | −0.70 | 1.70 | 1.0 / 1.0 |
Warlock Sage's "about 0.2 and 1.8" is exact. After transfer, both velocities are knockback velocity and decay by 0.978/tick (B).
Overlap separation: each monkey moves δ × (1/m_i) / (1/m1 + 1/m2) along the normal; equal masses split δ in half; 1.0 vs 1.5 moves 60% / 40%.
Walk push (walk = 75 WU/s = 1.25 WU/tick; mass range 0.95-1.5):
| case | walker m | target m | formula | speed (WU/tick) |
|---|---|---|---|---|
| still target, straight | 1.0 | 1.0 | 0.5 × 1.25 × 1 | 0.625 (37.5 WU / 60 ticks) |
| still target, straight | 1.0 | 1.5 | 0.5 × 1.25 × 0.667 | 0.4167 (25.0 WU / 60 ticks) |
| still target, straight | 1.5 | 1.0 | 0.5 × 1.25 × min(1, 1.5) | 0.625 (capped at 1) |
| still target, 60° off normal | 1.0 | 1.0 | 0.5 × (1.25 × cos 60°) × 1 | 0.3125; walker slides at 1.25 × sin 60° = 1.0825 tangentially |
| head-on | 1.0 | 1.0 | 1.25 × 0 / 2 | 0 (stall) |
| head-on | 1.5 | 1.0 | 1.25 × 0.5 / 2.5 | 0.25 toward the 1.0 monkey (= 0.2 × walk) |
| head-on | 1.0 | 0.95 | 1.25 × 0.05 / 1.95 | 0.0321 toward the 0.95 monkey |
| head-on | 1.5 | 0.95 | 1.25 × 0.55 / 2.45 | 0.2806 toward the 0.95 monkey |
Gate 1 uses only the placeholder mass 1.0, so only the equal-mass rows apply there; the unequal-mass rows are Gate 2 fixtures.

## Gate placement (PM decision)
- Gate 1: solid bodies, no overlap, equal-mass walk push and stall, same-tick obstacle push-out (the G1-AC13 moving test monkey exists; all masses are the placeholder 1.0). Gate 1 has no kill credit, so walk-push credit (H6) lands in Gate 2 via G2-AC13.
- Gate 2: knockback transfer, unequal-mass walk push (per-character mass_factor is Gate 2 in the binding cut), credit (hits and walk pushes), chains, Slam interaction.
- Gate 3: server authority and sync, Teleport landing on a monkey.

## Interactions (confirmed by Warlock Sage unless marked PM)
- Tick order (call 7): within step 5 (Push), spell pushes are applied first, then monkey-monkey resolution (transfer, walk push, overlap separation) runs, then step 6 water. Walking movement itself stays in step 2; resulting overlaps are resolved in step 5 of the same tick.
- Chains: resolved in the same tick by a fixed-order pass over contact pairs (ascending player id), repeated until no pair overlaps or approaches, max 8 passes per tick. Deterministic for the same inputs (Q-H4).
- Credit: a monkey moved by transfer carries the original hitter's credit (same 180-tick window, G2-AC13). If it then hits an obstacle above 1.56 WU/tick, it takes C's obstacle damage and gains the same DP, credited to the original hitter within 180 ticks (Q-H5).
- Walk-push credit (Q-H6): a walk push counts as contact. Credit for a water death goes to the last monkey to touch the victim, by hit or walk push, within the 180 ticks before water entry (or while in water, per B OQ-B12). The walk push still does no damage and adds no DP.
- Slam (E): Slam pushes are spell pushes in step 5; transfers between Slammed monkeys and onto bystanders follow in the same step. A transfer can push the crouching Slam caster; the crouch still blocks movement input (Q-H8). With solid bodies, a target can't sit at d < 14 from the caster, so E's zero-distance rule (E6) is reachable only through a same-tick Teleport landing (Teleport in step 1, Slam hits in step 4, separation in step 5).
- Teleport (B G3-AC13): landing on a monkey is an overlap, separated in step 5 of the same tick by inverse mass. It's positional only (no velocity, no damage, no credit). B's "overlaps separated by collision, no hit" stands. Obstacle push-out after a Teleport landing is now also same-tick (Q-H7; supersedes C/D below).
- Spawn layout: the smallest spawn-to-spawn distance is 64.3 WU (Gates 2-3, 8p, spawns at 84). Gate 1 at 4-8p (spawns at 96) is 73.5 WU, and 2p is diametric. All are ≥ 14, so no spawn overlaps. The spawn ±5 WU radius adjustment must also keep ≥ 14 WU between monkeys.
- Gate 3 sync: the server is authoritative for all monkey-monkey resolution. Clients predict their own contacts and reconcile. Separation and transfer are normal corrections (not hard snaps), so they count in G3-AC7's correction statistics.

## Defaults (YAML)
```yaml
monkey_collision:
  body: solid_circle
  radius_wu: 7                 # everywhere (Q-H1); contact at 14
  overlap: {allowed: false, resolve: same_tick, split: inverse_mass}
  knockback_transfer: {gate: 2, restitution: 0.8, along: contact_normal, tangential: kept, damage: 0, dp: 0, credit: original_hitter_180_ticks}
  walk_push: {gate: 1, still_target: "0.5 * walk_along_normal * min(1, m_walker / m_target)", head_on_drift: "walk * (m1 - m2) / (m1 + m2) toward lighter", tangential: walker_slides, damage: 0, dp: 0, counts_as_contact_for_credit: true}
  chains: {resolve: same_tick, order: ascending_player_id, max_passes_per_tick: 8, deterministic: true}
  obstacle_push_out: same_tick   # supersedes C 'pushed_out_next_tick'
  slam_crouch: {can_be_pushed_by_transfer: true, movement_input: blocked}
  obstacle_damage_applies: obstacles_only
  tick_step: push_after_spell_push_before_water
```

## Superseded ACs
- B G2-AC9 (tick order, as amended by E): step 5 becomes "push applied (spell pushes, then monkey-monkey collision: transfer, walk push, separation)". Proof: commit SHA plus per-tick phase log.
- B G2-AC13 (kill credit, Gate 2): ADD: transfer-pushed monkeys carry the original hitter's credit, including C obstacle damage they then take. A walk push counts as contact: the last monkey to touch the victim, by hit or walk push, within the 180 ticks before water entry (or while in water) gets the kill. Proof addition: fixture/test id (Coconut on A, A into B, B into water at tick ≤ 180 → Coconut thrower credited; C walk-pushes B into water → C credited; Coconut hit on B, then C walk-pushes B later → C credited, latest contact wins; walk push 181 ticks before entry → self-elimination). Gate 1 has no kill credit, so this lives in Gate 2 only.
- B G3-AC13 (Teleport): ADD: landing on a monkey is separated on the same tick by inverse mass, with no velocity change. Landing on an obstacle is pushed out on the same tick. Proof addition: fixture/test id (both cases resolved on the landing tick).
- C call 1 and C YAML (`teleport: passes_through_overlap_pushed_out_next_tick`): "pushed out on the next tick" → "pushed out on the same tick" (`passes_through_overlap_pushed_out_same_tick`).
- C/D G3-AC20 (Teleport vs obstacles): NEW: Teleport passes through obstacles. If the landing position overlaps an obstacle, collision pushes the monkey out on the same tick (Push step), with no damage. Proof: fixture/test id (teleport across a rock; landing overlap resolved on the landing tick, not tick +1).
- D G1-AC18 (obstacle collision): ADD: any monkey-obstacle overlap (from a fixture, a transfer or a Teleport landing) is pushed out on the same tick. Proof addition: fixture/test id (an injected overlap is resolved by the end of that tick).
- A G2-AC11 (spawn): ADD: adjusted spawns keep ≥ 2 × monkey radius between monkeys. Proof addition: fixture/test id.

## New ACs
### Gate 1
- G1-AC24 (solid bodies, no overlap): Monkeys are solid circles of the monkey radius. At the end of every tick, no two monkeys overlap (centre distance ≥ 2 × radius, tolerance 0.001 WU). Overlaps created during the tick are separated in the Push step by inverse mass. Proof: fixture/test id (fixture 3: a 2-monkey run, including the moving test monkey walking through the player's path, logs the minimum pair distance on every tick ≥ 14 − 0.001; equal-mass overlap of 2 WU splits 1 / 1) plus per-tick log.
- G1-AC25 (walk push, equal mass): A walking monkey in contact with a still monkey pushes it at 0.5 × the walk component along the contact normal (× min(1, m_walker / m_target), which is 1 in Gate 1), and the walker slides tangentially. Equal masses walking straight into each other stall. Walking never deals damage or DP. Proof: fixture/test id (fixture 2: straight push 37.5 WU over 60 ticks ±0.01; 60° approach → 0.3125 WU/tick push and 1.0825 slide; head-on stall = 0 ±0.01; HP and DP unchanged).

### Gate 2
- G2-AC37 (knockback transfer): A knocked-back monkey touching another exchanges velocity along the contact normal by mass ratio with restitution 0.8, and keeps tangential velocity. No damage, no DP. Proof: fixture/test id (fixture 1: 2.0 into a still monkey, equal mass → 0.20 / 1.80; 1.0 into 1.5 → −0.16 / 1.44; 1.5 into 1.0 → 0.56 / 2.16; 45° contact keeps tangential; HP and DP unchanged).
- G2-AC38 (chains, unequal-mass walk push, Slam): Chains of 3 or more monkeys resolve in the same tick in ascending player id order, up to 8 passes per tick, deterministically. Walk push with unequal masses follows 0.5 × walk × min(1, m_walker / m_target), and head-on pairs drift at walk × (m1 − m2)/(m1 + m2) toward the lighter. Slam pushes transfer onto bystanders in the same step, and a transfer can push a crouching caster (its movement input stays blocked). Proof: fixture/test id (3-monkey line: all three move on the impact tick, the same result over 2 runs; 1.0 onto a still 1.5 → 0.4167; head-on 1.5 vs 1.0 → 0.25 toward the 1.0; Slam on 2 adjacent targets transfers between them; transfer moves a crouching caster while its input is ignored).

### Gate 3
- G3-AC24 (collision authority and sync): The server alone resolves monkey-monkey contact, separation and transfer. Clients predict and reconcile within the correction limits, and both clients show identical positions after each resolve under both network profiles. Proof: fixture/test id plus server and client logs (contact events matched by tick; correction stats per G3-AC7).

## AC counts if approved (based on G: 23 / 30 / 22)
- Gate 1: 25 (23 + G1-AC24, G1-AC25).
- Gate 2: 32 (30 + G2-AC37, G2-AC38).
- Gate 3: 23 (22 + G3-AC24).
- Total 80.

## Art handoff (Role Art: Game Art Director)
- Optional bump puff on monkey-monkey impacts above walk speed, readable in grayscale. No new required sprites. Placeholder sprites should read as about 14 WU wide bodies (radius 7).

## Open questions: all resolved (Warlock Sage, 2026-10-15)
- Q-H1: Resolved. Monkey radius is 7 WU everywhere; contact at 14 WU. → call 1, YAML, G1-AC24.
- Q-H2: Resolved. Walk push = 0.5 × walk × min(1, m_walker / m_target); head-on drift walk × (m1 − m2)/(m1 + m2) toward the lighter; equal masses stall. → call 5, walk-push table, G1-AC25, G2-AC38.
- Q-H3: Resolved. 50% of the walk component along the normal; the walker slides tangentially. → G1-AC25.
- Q-H4: Resolved. Ascending player id, up to 8 passes per tick, deterministic. → G2-AC38, YAML.
- Q-H5: Resolved as proposed. Transfer-pushed obstacle hits above 1.56 take C damage plus DP, credited to the original hitter within 180 ticks. → interactions, G2-AC13.
- Q-H6: Resolved (changed). A walk push counts as contact for kill credit; the last toucher within 180 ticks before water entry gets the kill. No damage or DP. Gate 1 has no kill credit, so this lands in Gate 2 (G2-AC13). → call 8, G2-AC13.
- Q-H7: Resolved. Same-tick resolution for Teleport landings on monkeys and for obstacle push-out. → B G3-AC13, C call 1 and YAML, G3-AC20, D G1-AC18.
- Q-H8: Resolved as proposed. A transfer can push a crouching Slam caster; the crouch still blocks movement input. → G2-AC38, YAML.
