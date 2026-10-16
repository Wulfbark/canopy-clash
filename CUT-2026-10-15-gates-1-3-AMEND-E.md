**STATUS: BINDING. Approved by owner 2026-10-15 11:04 PM PT. Order A → B → C → D → E.**

Decision needed: approve Amendment E (Canopy Slam added to Gate 2; starting kit Coconut + Canopy Slam)

# Canopy Clash — Amendment E to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-15
- Status: BINDING. Approved by the owner 2026-10-15 11:04 PM PT.
- Depends on: Amendments A, B, C (BINDING, 2026-10-15 10:48 PM PT) and Amendment D (DRAFT, pending). E assumes D is approved; its counts and AC ids are based on A-D. If D is rejected, only the counts change (Gate 1 −6, Gate 2 +4, Gate 3 +1).
- Source: Warlock Sage (Game Design Lead), design call made at the owner's request, 2026-10-15. Edge cases E1-E7 and Q-E1 to Q-E8 resolved by Warlock Sage 2026-10-15 (E3 changed from the PM proposal; E2 adds a distance falloff).
- Rules 1-6 of the binding cut apply. Unlock order unchanged. Units: 60 ticks = 1s, WU.

## Warlock Sage call (2026-10-15)
1. Starting kit: every monkey starts each round with Coconut and Canopy Slam.
2. Canopy Slam: bound to F (KB+M) and X/Square (gamepad). Ground pound centred on the caster. Every other monkey within 18 WU takes 10 damage (−10 HP, +10 DP), pushed outward from the caster with base_knockback 1.10 through the normal push formula. The caster loses 2 HP and gains no DP. Trees within range take 10. Nothing blocks it. Cooldown 600 ticks [10s]. Cast delay 12 ticks [0.2s], shown as a visible crouch tell. No classes: everyone gets the same Slam.
3. Gates: Slam goes in Gate 2 next to Coconut. Bananarang stays Gate 2; Lightning and Teleport stay Gate 3; the shop is Gate 4+.

## Edge cases (resolved by Warlock Sage 2026-10-15)
- E1 Range and falloff: d = distance from caster centre to target centre (trees: trunk centre). A target is hit only if d < 18 WU (strictly inside; at d = 18 the falloff is 0, so it is not hit: no damage, no DP, no push). Damage is a flat 10 anywhere inside. Push = 1.10 × (1 − d²/18²) × (1 + DP/100) / mass_factor, with DP after the +10.
- E2 Self-damage: the 2 HP self-damage follows "any damage that brings HP to 0 kills" (B, OQ-B11): a caster at ≤ 2 HP dies on the resolve tick. If an opponent hit the caster within the last 180 ticks, that opponent gets the kill (latest hit wins); otherwise it is a self-elimination. If it leaves the final monkeys at 0 HP on the same tick, the same-tick draw rule applies.
- E3 Kill credit: Slam is an opponent hit. The caster gets credit for a 0 HP elimination from its damage, for a water death under the G2-AC13 window, and for obstacle collision damage caused by its push (D's G2-AC13 addition).
- E4 Tick order: the cast request is accepted in step 1 (inputs, after Teleport and Lightning) on tick T, the cooldown starts at T, and the crouch tell starts at T. The Slam resolves on tick T + 12 in step 4 (hits: damage to targets, trees and caster), with push in step 5, centred on the caster's position at T + 12. During the crouch the caster cannot move or cast (move velocity 0; existing knockback still applies). If the caster is eliminated before T + 12, the Slam is cancelled.
- E5 Water: Slam can be cast in water (no existing rule forbids casting in water). Self-damage and water drain both apply.
- E6 Zero distance: if a target's centre equals the caster's centre, the push direction is the caster's current aim direction; if aim is also zero, +x.
- E8 Teleport interaction (Gate 3): Teleport resolves in step 1, so a target that teleports in on the resolve tick is hit, and one that teleports out is not.
- E9 Kit: monkeys start every round with every ability their gate has: Gate 2 Coconut, Canopy Slam, Bananarang; Gate 3 adds Lightning and Teleport.
- E7 Round start: Slam's cooldown is ready at round start, like every cooldown (G2-AC12 reset).

## In / Out (dated 2026-10-15)
- Gate 2 In: Canopy Slam (F / X-Square). Gate 2 kit at every round start: Coconut, Canopy Slam, Bananarang (Gate 3 adds Lightning, Teleport).
- Gate 3 In: unchanged (adds Lightning, Teleport) plus server authority for Slam.
- Out: classes, Slam upgrades, the shop (Gate 4+).

## Controls (replaces B's control lists)
| Action | KB+M | Gamepad | Gate |
|---|---|---|---|
| Move | WASD | Left stick | 1 |
| Aim | Mouse | Right stick | 1 |
| Coconut | LMB | RT | 2 |
| Bananarang | RMB | LT | 2 |
| Canopy Slam | F | X (Xbox) / Square (PlayStation) | 2 |
| Lightning | E | RB | 3 |
| Teleport | R | LB | 3 |
| Reserved (no cast) | Q, C, Space | A/Cross, B/Circle, Y/Triangle | — |

## Defaults (YAML; adds to Amendment B)
```yaml
starting_kit: {gate2: [coconut, canopy_slam, bananarang], gate3: [coconut, canopy_slam, bananarang, lightning, teleport], gate4_plus: [coconut, canopy_slam]}   # gate4+ per the owner call; shop adds the rest
controls:
  kbm: {canopy_slam: F, reserved: [Q, C, Space]}
  gamepad: {canopy_slam: X_or_Square, reserved: [A_or_Cross, B_or_Circle, Y_or_Triangle]}
abilities:
  canopy_slam: {gate: 2, shape: circle_on_caster, radius_wu: 18, range_measure: centre_to_centre_strict_lt_18, falloff: "1 - d^2/18^2", targets: other_monkeys_and_trees, blocked_by: nothing, damage: 10, dp_gain: 10, tree_damage: 10, base_knockback: 1.10, push: "1.10 * (1 - d^2/324) * (1 + dp/100) / mass_factor", push_dir: caster_centre_to_target_centre, zero_distance_dir: caster_aim_else_plus_x, self_damage: 2, self_dp: 0, cooldown_ticks: 600, cast_delay_ticks: 12, tell: crouch, caster_during_delay: {move: false, cast: false}, castable_in_water: true, resolve: {step: hits, tick: "cast_tick + 12", centre: caster_pos_at_resolve}}
```
Worked numbers (mass 1.0; falloff = 1 − d²/324):
| d (WU) | falloff | target DP 0 → 10 | target DP 90 → 100 |
|---|---|---|---|
| 0 | 1.000 | 1.210 | 2.200 |
| 9 | 0.750 | 0.9075 | 1.650 |
| 12 | 0.5556 | 0.6722 | 1.222 |
| 17.99 | 0.00111 | 0.00134 | 0.00244 |
| 18 | — | not hit | not hit |
Damage is 10 at every d < 18. Mass 1.5 divides the push by 1.5. Tree (30 HP): 3 Slams break it. Push into a rock at 2.20 WU/tick → collision damage 4 × sqrt(0.64) = 3.2.

## Superseded ACs (old → new)
- G2-AC4 (B text: "Space and face buttons produce no cast"): NEW: Space, Q, C and the A/Cross, B/Circle, Y/Triangle buttons produce no cast and no log entry; X/Square casts Canopy Slam. Proof: fixture/test id.
- G2-AC6 (cooldown rejection): NEW: adds Canopy Slam: a cast within 600 ticks of its last cast is rejected with no effect and no cooldown reset; all three cooldowns are independent. Proof: fixture/test id (599 rejected / 600 accepted).
- G2-AC9 (tick order): NEW: adds Slam per E4 (accepted in step 1 after Teleport and Lightning; resolves at T + 12 in step 4; push in step 5). Proof: commit SHA plus per-tick phase log.
- G2-AC13 (kill credit): ADD: Slam credits per E2 and E3. Proof addition: fixture/test id (Slam into water → caster credited; caster dies at 2 HP with an opponent hit 180 ticks earlier → that opponent credited; at 181 or no hit → self-elimination).
- G2-AC21 (controls, Gate 2): NEW: per the Controls table for Gate 2: LMB/RT Coconut, RMB/LT Bananarang, F/X-Square Canopy Slam. E, R, Q, C, Space, RB, LB and the other face buttons produce no cast. Proof: fixture/test id (input map) plus video/recording with P1 on KB+M and P2 on gamepad.
- G3-AC14 (controls, Gate 3): NEW: adds E/RB Lightning and R/LB Teleport; Q, C, Space and A/Cross, B/Circle, Y/Triangle stay unbound. Proof: fixture/test id plus video/recording.
- G3-AC15 (exclusions): NEW: the ability registry lists exactly 5: Coconut, Canopy Slam, Bananarang, Lightning, Teleport. Proof: commit SHA plus fixture/test id.

## New ACs
### Gate 2
- G2-AC31 (starting kit): Every monkey starts every round with every ability of the current gate, cooldowns ready, identical for all players (no classes): Gate 2 Coconut, Canopy Slam, Bananarang; Gate 3 adds Lightning and Teleport. Proof: fixture/test id (round 1 and round 2 kit and cooldown state for 2 and 4 players, Gate 2 and Gate 3 builds).
- G2-AC32 (Canopy Slam effect): On resolve, every other monkey whose centre is strictly inside 18 WU of the caster's centre (d < 18) takes a flat 10 damage (−10 HP, +10 DP) and push = 1.10 × (1 − d²/18²) × (1 + DP/100) / mass_factor, directed from the caster's centre to the target's centre (caster's aim if they coincide, else +x). Every tree whose trunk centre is at d < 18 takes 10. Nothing blocks it (obstacles, other monkeys). The caster takes 2 damage, gains no DP, and is not pushed. Proof: fixture/test id (17.99 hit with push 0.00134 / 18.0 not hit; d 0 DP 0 → 1.21; d 9 DP 0 → 0.9075; d 12 DP 0 → 0.6722; d 9 DP 90 → 1.65; damage 10 at d 0 and 17.99; mass 1.5 → ÷1.5; target behind a rock still hit; tree 30 → 20; caster −2 HP, DP unchanged; zero-distance uses aim).
- G2-AC33 (cast delay, tell, cooldown): F / X-Square starts a 12-tick crouch tell, visible to all; the Slam resolves on tick T + 12 at the caster's position then. During the crouch the caster cannot move or cast; existing knockback still moves it. A caster eliminated before T + 12 cancels the Slam. Cooldown 600 ticks from T. Castable in water. Proof: fixture/test id (resolve tick T+12; knocked caster resolves at new position; cancelled on elimination; cast in water works; cooldown 599/600) plus video/recording of the tell.
- G2-AC34 (Slam self-damage): A caster at 2 HP or less is eliminated on the resolve tick (credited to the opponent who hit it within the last 180 ticks, latest hit wins; otherwise self-elimination), after targets take their damage on the same tick. Proof: fixture/test id (caster at 2 HP dies; credit at 180 / self-elimination at 181; caster at 3 HP lives at 1; last two monkeys reaching 0 HP on the same tick → draw).
- G2-AC35 (Art, Slam): Placeholder crouch tell (12 ticks, readable in grayscale at 1080p), an 18 WU shockwave ring (stronger near the centre to read the falloff) at resolve, and a HUD icon for Canopy Slam with a cooldown display (also add Coconut and Bananarang icons with cooldowns, same style). Distinct by shape, not just color. Proof: screenshot (grayscale: crouch, shockwave, HUD icon mid-cooldown) plus video/recording plus commit SHA with asset register entries.

### Gate 3
- G3-AC23 (Slam, server authority): The client sends only a numbered Slam request; the server alone runs the delay, decides the targets, and applies damage, DP, push and self-damage exactly once per cast under both network profiles. A replayed id gives no extra Slam; client-claimed hits are ignored. Other clients see the crouch tell. Proof: fixture/test id plus server and client logs (cast id → one resolve) under both profiles.

## AC counts if approved (based on A-D approved: 22 / 24 / 21)
- Gate 1: 22 (unchanged).
- Gate 2: 29 (24 + 5 new: G2-AC31-35).
- Gate 3: 22 (21 + 1 new: G3-AC23).
- Total 73.

## Art handoff (Role Art: Game Art Director). Placeholder, locked palette.
- Crouch tell: 12-tick crouch/wind-up for every body shape, readable by other players in grayscale.
- Shockwave: ground ring at 18 WU radius on resolve (with a dust/leaf burst), distinct from the Coconut and Bananarang effects.
- HUD icon: Canopy Slam icon with a cooldown display (sweep or countdown); Coconut and Bananarang icons in the same style.
- Each asset goes in ASSET_REGISTER.md with origin, rights, and sha256. Proof per G2-AC35.

## Conflicts
- B reserved F and all gamepad face buttons through Gate 3 (G2-AC4, G2-AC21, G3-AC14). E binds F and X/Square; superseded above.
- B's G3-AC15 "registry lists exactly 4" becomes 5.
- "Starting kit" vs B's "same fixed kit through Gate 3": resolved by Q-E1 (every gate ability from round start through Gate 3).
- Brief: "Six actions" and the old control table are already superseded by B; E adds a fifth spell.

## Open questions: all resolved (Warlock Sage, 2026-10-15)
- Q-E1: Resolved. Monkeys start with every ability their gate has (Gate 2: Coconut, Slam, Bananarang; Gate 3 adds Lightning, Teleport). → G2-AC31, YAML.
- Q-E2: Resolved. Centre to centre (trees: trunk centre); push × (1 − d²/18²); flat 10 damage inside 18. PM decision consistent with "inside": d = 18 is not a hit. → E1, G2-AC32, YAML.
- Q-E3: Resolved (changed from proposal). Self-damage death is credited to an opponent who hit the caster within the last 180 ticks; otherwise self-elimination. → E2, G2-AC13, G2-AC34.
- Q-E4: Resolved as proposed. → E3, G2-AC13.
- Q-E5: Resolved as proposed; cooldown starts on the press. → E4, G2-AC33.
- Q-E6: Resolved as proposed. → E5, G2-AC33.
- Q-E7: Resolved as proposed. → E6, G2-AC32.
- Q-E8: Resolved as proposed. → E8, G3-AC23.
