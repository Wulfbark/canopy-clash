**STATUS: BINDING, approved by Warlock Sage (owner-delegated approver) 2026-10-16 3:01 AM PT.** Order M → N → O. Other binding files are not edited; where O rewords their ACs, O governs.

Approved: Amendment O (Warlock 1.02 key groups with one spell per key; D = Lightning / Bananarang / Homing; Slam moves to Gate 3 with Teleport; Coconut 2× size; Coconut Bomb and the other in-cut combos at Warlock values with no invented bonuses; Coconut Bomb art; elongated multi-circle mud, changing N's G2-AC57)

# Canopy Clash — Amendment O to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-16
- Status: BINDING, approved by Warlock Sage (owner-delegated approver) 2026-10-16 3:01 AM PT. Q-O2–Q-O19 resolved by Warlock Sage at sign-off [J unless tagged].
- Depends on: base cut and Amendments A–N (M and N BINDING, approved by Warlock Sage as owner-delegated approver 2026-10-16 2:51 AM PT). Counts build on M + N: **41 / 49 / 32 = 122**.
- Source: `proposals/combos-and-skills-2026-10-16.md` (Warlock Sage, 2026-10-16) plus Warlock Sage's summary relayed to PM 2026-10-16 ~2:50 AM PT. Tags kept from the source: **[F]** Warlock fact (source in the proposal), **[J]** Warlock Sage's call, **[GUESS]** placeholder (owner-approved guess, not from map code). Every [GUESS] is a **logged data value** in AbilityData / GameRules, never a hard AC number: ACs check that the value is read from data and logged, not that it equals the guess.
- Authority: the owner confirmed in the PM chat at 2:50 AM PT that Warlock Sage is tonight's approver (Q-O2 closed). Rules 2 and 5 are met through that delegation.
- Rules 1–6 of the binding cut apply. Units: 60 ticks = 1 s, WU, WU/tick. **HP, DP, damage and push are floats (Q-O9); HP in thousandths integer storage is superseded.** Conversions from the proposal §0 [J]: 1 WU = 10.67 Warlock units; Warlock s × 60 = ticks; damage 1:1; knockback k = 0.157 WU/tick per (damage × factor).
- Numbering: N already used "Q-O1" (resolved, placement bands). This amendment's questions start at **Q-O2** to avoid a clash.

## Unlock order
Gate order unchanged: Gate 1 → Gate 2 → Gate 3 (binding rule). Ability unlock by gate under O:

| Gate | Abilities a player owns (one spell per key) | Keys live |
|---|---|---|
| 1 | none (no cast; D's "Gate 1 has no cast" stands, Q-O3) | S stop, right-click move |
| 2 | G Coconut (fixed); D pick: Lightning (default) or Bananarang | G, D, S |
| 3 | adds R Teleport (fixed in Gates 1-3) and F Slam (fixed) | G, D, R, F, S |
| 4+ (out of this cut) | shop: buy or swap any key's pick from its group (D, E, R, T, Y, C); G and F stay fixed | all group keys |

## Owner / Warlock Sage direction (2026-10-16) [J unless tagged]
1. Original Warlock 1.02 spells and names. Only reskins: Fireball → Coconut, Boomerang → Bananarang. Scourge is not added; F = Slam (owner).
2. Key groups, one owned spell per key [F column letters; J placements]: G Coconut (fixed); D Lightning, Bananarang, Homing; E Meteor, Magma, Splitter, Orb, Fury, Burst, Arc, Wind Walk, Invisibility; R Teleport, Multiport, Thrust, Ghost, Phoenix, Swap, Relocate; T Drain, Weaken, Bouncer, Recharge, Fire Spray, Cluster; Y Gravity, Link, Entangle, Silence, Control, Remote; C Shield, Absorb, Time Shift, Mirror, Vector, Barrier, Force Field; F Slam (fixed); S stop.
3. D holds **one** of Lightning / Bananarang / Homing. **Supersedes Amendment B's "Gate 2: Coconut and Bananarang" + "Gate 3 adds Lightning" and L's "E = Lightning".** Lightning leaves E.
4. Unlocks: Gate 2 = Coconut + D pick (default Lightning, or Bananarang); Gate 3 adds Teleport (R) and Slam (F). Gate 4+: shop, 20 starting gold [F], +10 per round [F], 11 rounds [F]; prices 8 basic / 11 strong / 14 big **[GUESS]**; swap refund UNDECIDED.
5. Combos use Warlock values; no invented bonuses (Q-O4: the earlier 14 / 1.6 reference is dropped).
6. Coconut is 2× size: hit radius 4.6 WU + monkey radius (owner).
7. Coconut Bomb visuals: white flash, shell shards, coconut-milk splash, dust ring, small screen shake, scorched crater on grass fading over ~10 s.
8. Mud: elongated irregular shape of 3–5 overlapping circles, 60–80 WU long, 25–40 WU wide at the fat end, tapering; shape and rotation seeded per round; slowdown anywhere inside; all M/N mud rules stay.

## In / Out (dated 2026-10-16, replaces the listed In/Out lines of B, E, L)
- **Gate 1 In:** unchanged (no cast). N's mud is not in Gate 1's pool until built in Gate 2 (N G1-AC40); once built, Gate 1's 2 mud patches use O's shape.
- **Gate 2 In:** Coconut (G, 2× size); D pick Lightning (default) or Bananarang, one owned; Lightning local mechanics and Lightning vs obstacles (moved from Gate 3); Coconut Bomb (C1); Thunder Finisher (C2, emergent, no bonus); Bananarang catch/return (existing B rules); Coconut Bomb art and crater; elongated mud (O changes N G2-AC57). M/N obstacles unchanged.
  - Gate 2 Out (was In): Canopy Slam (moves to Gate 3), Brutus/Cinder Slam traits (move with Slam).
- **Gate 3 In:** Teleport (R); Slam (F) with every E/H/I/K Slam rule (moved from Gate 2); Teleport → Slam (C4, no bonus); Slam → Lightning (emergent); server authority for Lightning, Coconut Bomb, Slam, Teleport; M's wrecks and grass.
- **Out (Gate 4+):** Homing and every E/R(except Teleport)/T/Y/C spell; the shop and its prices **[GUESS]**; upgrades; and these combos (spec kept, values tagged, no AC in this cut): C3 Lightning + Magma **[GUESS]**; C5 Double Thrust (Thrust + Time Shift; rewind 216 t, keep 70% DP [F]); C6 Charged Thrust (Thrust + Wind Walk; 10.8 dmg, kb 1.70 **[GUESS]**); C7 Launched Thrust (values UNKNOWN); C8 Homing self-pop (7 dmg, kb 0.82, r 19 WU **[GUESS]**); C9 Weaken redirect (+10% dmg 450 t [F/J]; +15% speed 120 t **[GUESS]**); C10 Splitter bounce (6 × 3 **[GUESS]**); C11 Shield reflects Lightning (r 11.2 WU, −1 dmg/bounce, stop ≤ 2.1 dmg or < 9.4 WU range left [F→J]); C12 Link escape; C13–C19 emergent. Gate 4, the shop and these combos go to a separate future cut (Q-O5); logged here as out.

## Combo → gate assignment

| Combo | Spells needed | Gate | AC |
|---|---|---|---|
| C1 Coconut Bomb | Coconut + D=Lightning | 2 | G2-AC62, G2-AC63, G2-AC65, G2-AC66; server G3-AC12 |
| C2 Thunder Finisher (no bonus) | any hit + D=Lightning | 2 | G2-AC64 |
| Bananarang catch | D=Bananarang | 2 | existing B G2-AC3 / G2-AC20; no bonus beyond B's catch (Q-O6 [F/J]) |
| C4 Teleport → Slam (no bonus) | Teleport + Slam | 3 | G3-AC39 |
| Slam → Lightning (emergent) | Slam + D=Lightning | 3 | covered by G3-AC39 fixture (no bonus) |
| C12 Slam breaks Link | Link | 4+ | out |
| C3, C5–C11, C13–C19 | Gate 4+ spells | 4+ | out |

## Defaults (YAML; adds to B/E/I/L/M/N; [GUESS] values are data, logged)
```yaml
keys:
  fixed: {G: coconut, F: slam, S: stop}
  groups: {D: [lightning, bananarang, homing], E: [meteor, magma, splitter, orb, fury, burst, arc, wind_walk, invisibility],
           R: [teleport, multiport, thrust, ghost, phoenix, swap, relocate], T: [drain, weaken, bouncer, recharge, fire_spray, cluster],
           Y: [gravity, link, entangle, silence, control, remote], C: [shield, absorb, time_shift, mirror, vector, barrier, force_field]}
  owned_per_key: 1
  by_gate: {1: {}, 2: {G: coconut, D: {default: lightning, options: [lightning, bananarang]}}, 3: {add: {R: teleport, F: slam}}, 4_plus: shop}
  unbound_in_gates_1_3: [E, T, Y, C, W, A, Q, Z, X, V, B, Space]   # supersedes L reserved [T, Y, C] and L E=lightning
coconut: {hit_radius_wu: "4.6 + r", contact_radius_wu: 4.6, contact_applies_to: everything, sprite_scale: 2.0}   # Q-O14; was 2.3 + r; speed 1.56, range 94, CD 288, dmg 7, kb 1.10 unchanged
lightning_vs_own_coconut: {hit: "perpendicular distance from coconut centre <= 4.6 and along-ray distance <= lightning range", others_coconuts_block: false}   # Q-O16 [F for others]
tick_order_lightning: [movement, lightning_ray_test]   # Q-O8: targets along the ray = monkeys, obstacles, own coconuts; nearest hit wins; own coconut -> lightning stops, bomb resolves same tick before any monkey damage
numeric: {hp: float64, dp: float64, damage: float64, push: float64, hp_display: "ceil(HP)", rounding: none}   # Q-O9
coconut_bomb:
  trigger: own_lightning_hits_own_coconut_in_flight             # [F] enemy coconuts never trigger
  radius_wu: 21                                                  # [J] 225 / 10.67
  damage: {centre: "2(L+F)/3 = 9.333...", edge: "0.6 x centre = 5.6", falloff: linear_in_d}   # [F]; float, unrounded (Q-O9)
  base_knockback: {centre: "dmg x 0.75 x 0.157 = 1.0990", edge: 0.6594, falloff: linear_in_d, dir: radial_from_blast_centre}   # [J]; float, unrounded (Q-O9)
  d: "max(0, centre_distance - target_hitbox_radius)"            # Q-O17
  obstacles: {palm: damaged, wreck_segment: damaged, rock: no, boulder: no, tree: damaged}   # Q-O17; trees reversed 3:06
  resolve: same_tick_as_lightning_before_monkey_damage          # Q-O8; only the blast hits monkeys
  push_formula: "base_kb(d) x (1 + DP/100) / mass_factor"
  excludes: [caster, caster_team]                                # [F]
  credit: lightning_caster
  coconut: destroyed
  perks: {source: lightning_caster_only, cinder_x1_15: [damage, push], sage_x1_2: lightning_range_only, brutus: none}   # Q-O10
thunder_finisher: {bonus: none, lightning_factor: "95 / (100 + 11.5 x v_away) when moving away, else 0.95"}   # [F] B G3-AC12 rule
teleport_slam: {bonus: none}                                      # [F]
shop: {gate: 4, start_gold: 20, per_round: 10, rounds: 11, prices: {basic: 8, strong: 11, big: 14}, price_tag: GUESS, swap_refund: undecided}   # out of cut; data + log
cast_time_ticks: {coconut: 18, bananarang: 18, teleport: 0, slam_crouch_unchanged: true, tag: GUESS, applies_from_gate: 2}   # Q-O7; data value, logged; Lightning see note under G2-AC68
coconut_bomb_fx: {flash: {color: white_yellow, radius_wu: 21, ticks: 4}, shards: {count: [8, 12], ticks: [0, 20], color: brown_husk},
                  milk_splash: {ticks: [0, 20], decal: splat}, dust_ring: {ticks: [4, 30], to_radius_wu: 21, fade: true},
                  shake: {px: 2, ticks: 8, only_if_in_view: true}, crater: {fade_ticks: 600, cosmetic: true, on: [grass, ground], mud_variant: dark_splash}, sound: crack_boom_plus_slosh}
mud:   # O changes N
  shape: {circles: uniform_choice_3_4_5, fat_r_wu: "U(12.5, 20)", next_r: "prev x U(0.70, 0.85)", axis_offset: "(r_prev + r_next) x 0.55",
          perp_jitter: "+-0.15 x r_prev", length_wu: [60, 80], length_fit: scale_axis_offsets_to_nearest_bound, widths: accept_result,
          rotation: uniform_0_2pi, seed: "match_seed + round_index (+ patch index)"}   # Q-O11
  inside_rule: monkey_centre_inside_union_of_circles
  centre_band_R: [0.15, 0.75]                                     # every circle centre (Q-O12)
  min_from_spawn_wu: 40                                           # nearest circle edge to each spawn (Q-O13)
  unchanged: [walk_speed_mult_0_8, astar_cost_mult_1_25, knockback_unchanged, friction_unchanged, sinks_ring_by_ring_clipped, rim_over_mud, no_overlap_solids_grass, telegraph_pale_cracks_no_darken, counts_gate1_2_else_1, draw_order]
```

## Superseded / reworded ACs (count-neutral unless marked MOVED)

### Keys, kit and controls
- **B/E/L G2-AC21 (controls, Gate 2)** → "G Coconut and D (the owned D spell: Lightning or Bananarang) via hotkey → reticle → left-click (G2-AC48); S stops/cancels. F, E, R, T, Y, C, W, A, Q, Space and every other key produce no cast in Gate 2." (Was: G Coconut, D Bananarang, F Canopy Slam.) Proof: fixture/test id (input map, both D picks) plus video/recording.
- **B/E/L G3-AC14 (controls, Gate 3)** → "adds R Teleport via the reticle and F Slam (instant, L/E rules). E, T, Y, C stay unbound." (Was: adds E Lightning and R Teleport.) Proof: fixture/test id plus video/recording.
- **L hotkey table and YAML `hotkeys`** → D = owned D spell (Lightning default / Bananarang), E unbound, F = Slam from Gate 3. L's [J] note "Lightning moves to E" is withdrawn.
- **E G2-AC31 (starting kit)** → "Every monkey starts every round with every ability of the current gate for its keys, cooldowns ready, one spell per key: Gate 2 G Coconut + its D pick; Gate 3 adds R Teleport and F Slam." Supersedes E's "Gate 2 Coconut, Canopy Slam, Bananarang" and E9 / Q-E1. Proof: fixture/test id (rounds 1 and 2, both D picks; Bananarang absent when D = Lightning and vice versa).
- **E G2-AC4 (no-cast buttons)** → gamepad clauses already dropped by L; "X/Square casts Canopy Slam" removed; F produces no cast in Gate 2. Proof: fixture/test id.
- **E G2-AC6 (cooldown rejection)** → "Coconut 288, the owned D spell (Lightning 990 or Bananarang 960), independent; cooldown starts at cast start (G2-AC68; confirmed 3:06)." Slam's 600 moves to Gate 3 (G3-AC36). Proof: fixture/test id (each −1 rejected / exact accepted).
- **L G2-AC48 (targeting reticle)** → left-click starts the cast; Coconut and Bananarang then run their 18-tick cast (G2-AC68) before the projectile spawns. Reticle rules unchanged.
- **B/E G2-AC9 (tick order)** → arena step → 1 inputs (Teleport from Gate 3, Slam accept from Gate 3, cast starts) → 2 monkey movement and friction → **2b Lightning ray test** (Q-O8; was resolved in step 1) → 3 projectiles move → 4 hits resolve → 5 push applied → 6 water. Along the ray, monkeys, obstacles and the caster's own Coconuts are targets; the nearest hit wins. If it is an own Coconut, Lightning stops there and the Coconut Bomb resolves on the same tick, before any other monkey damage that tick; only the blast hits monkeys. Proof: commit SHA plus per-tick phase log plus fixture/test id (monkey nearer than own Coconut → monkey hit, no bomb; own Coconut nearer → bomb, monkey behind takes only blast damage).
- **E G2-AC13 (kill credit)** → Slam clause moves to Gate 3 (G3-AC37 proof); ADD: Coconut Bomb damage/push credits the Lightning caster (G2-AC63).
- **B/E G3-AC15 (exclusions)** → "The ability registry lists exactly 5: Coconut, Lightning, Bananarang, Teleport, Slam. Homing and every other group spell are absent from AbilityData and reachable code." (Same five; Homing named explicitly.) Proof: commit SHA plus fixture/test id.
- **K owner rule 8 / I G2-AC44 (Cinder and Brutus power)** → spell clauses stay Gate 2 (Cinder 8.05 spells, ×1.15 push, also on Coconut Bomb damage and push per Q-O10); "DP stored in thousandths" → float (Q-O9); Slam clauses (Brutus 12 / 1.25, Cinder Slam 11.5 / 1.265, tree damage by Slam) move to Gate 3 with Slam (G3-AC35). Brutus values unchanged.
- **I G2-AC42 (Flick / Cinder cooldowns)** → Lightning values (842 / 1139) are proven in Gate 2; Slam (510 / 690) and Teleport (816 / 1104) in Gate 3.
- **I G2-AC43 (Sage ranges)** → Lightning 61.2 now proven in Gate 2; Teleport 86.4 in Gate 3.
- **D G2-AC28 (spells vs tree)** → Slam-on-tree clause moves to Gate 3; ADD Lightning (Gate 2) 7 to tree.

### Lightning moves to Gate 2
- **B G3-AC12 (Lightning, server authority)** → split. Mechanics (D key, 51 WU line, ±4.7 strip / I9 r − 2.3, 990 CD, 7 dmg, base 1.05, velocity factor, own-Coconut target) **MOVED** into new G2-AC60 (local, Gate 2). G3-AC12 keeps only: "Lightning and any Coconut Bomb it triggers are resolved server-side once per numbered cast under both network profiles; client-claimed hits ignored." Proof: fixture/test id plus log.
- **C/D G3-AC19 (Lightning vs obstacles)** → **MOVED to Gate 2 as G2-AC67**, text unchanged plus D's "stopping at a tree deals it 7". (−1 Gate 3, +1 Gate 2.)
- **B G3-AC16 (Art: Lightning, Teleport)** → Teleport only; the Lightning line art moves to G2-AC65.

### Coconut 2× size
- **B G2-AC2 / G2-AC22, I G2-AC45 (Coconut hit)** → hit radius **4.6 + r** (was 2.3 + r): Kip 10.1, default 11.6, Boulder-size 13.6. Contact radius 4.6 against everything (Q-O14): rocks (contact at 14.6), trees (10.6), palms (9.6), boulders (20.6), wreck segments (closest point ≤ 4.6). Proof: hit at 4.6 + r, miss at 4.6 + r + 0.01, for r 5.5, 7.0, 9.0, and the same pair for each obstacle type.
- **C G2-AC28 / M G2-AC50 (Coconut vs obstacles, palm hits)** → contact uses the 4.6 radius above.
- **B G2-AC17 (Art effects)** → Coconut sprite at 2× scale reading at the 4.6 WU hit radius. Proof: screenshot (grayscale) unchanged.

### Slam moves to Gate 3 (MOVED, renumbered)
- **E G2-AC32 → G3-AC35** (Slam effect; I G2-AC45 Slam reach R_s, Brutus/Cinder Slam power, tree damage, E/H/L Slam rules incl. instant F, crouch, Q-H8, Q-L8/L9). 
- **E G2-AC33 → G3-AC36** (cast delay, tell, cooldown 600 / Flick 510 / Cinder 690).
- **E G2-AC34 → G3-AC37** (Slam self-damage and credit).
- **E G2-AC35 → G3-AC38** (Art: Slam crouch tell, 18 WU shockwave, Slam HUD icon). Coconut / D-spell HUD icons stay in Gate 2 (G2-AC65).
- Text and proofs unchanged except the gate. E G3-AC23 (Slam server authority) unchanged. H G2-AC38 Slam clause moves with G3-AC35.

### Mud: O changes N
- **N G2-AC57 (mud patch)** → "One mud patch per Gate 2+ round (2 in Gate 1 once built, N G1-AC40), each an elongated irregular shape built from the round seed (match seed + round index, patch index for Gate 1's second patch) by the Q-O11 rule: circle count uniform from {3, 4, 5}; fat circle r = U(12.5, 20); each next r = previous × U(0.70, 0.85); each centre offset (r_prev + r_next) × 0.55 along the axis plus perpendicular jitter ±0.15 × r_prev; if the total length (offsets + first r + last r) falls outside 60–80 WU, the axis offsets are scaled to the nearest bound, each capped at 0.9 × (r_prev + r_next) (3:06); if any two adjacent circles still don't touch, or the final length is under 60 WU (hard minimum, 3:09), the shape is re-rolled from the next draws of the same seed stream; after 256 re-rolls the layout fails and the stored fallback is used, as for other objects (3:09); rotation uniform. Mud is always one connected piece, 60–80 WU long. Every circle centre lies within 0.15R–0.75R (Q-O12); the nearest circle edge is ≥ 40 WU from every spawn (Q-O13); the shape overlaps no solid, no tall grass and no other mud patch. While a monkey's centre is inside any of its circles, walk speed ×0.8; A* cost ×1.25 on tiles whose centre is inside the shape; knockback and friction unchanged. Clipped at the shoreline, rim drawn over it, sinks ring by ring." Proof: fixture/test id on fixed seeds — (a) **Patch walk fixture** (below); (b) equal-push knockback gives identical displacement on mud and grass; (c) A* detour fixture; (d) shape-generator test: over 1,000 seeds every shape follows the Q-O11 rule (count 3/4/5, fat r 12.5–20, each ratio 0.70–0.85, length 60–80 (never under 60), every offset ≤ 0.9 × (r_prev + r_next), adjacent circles touching, jitter within ±0.15 r_prev), and same seed → identical shape over 2 runs, different round index → different shape; (e) placement checks for n = 2-8 at R 252/300 (Gates 2-3) and 288/336 (Gate 1) over 1,000 seeds and all 70 fallback layouts; (f) a seed with mud crossing the shoreline shows rim over clipped mud and the sunk part gone on the step tick — plus server log (shape parameters per round) and screenshot.
  - **Patch walk fixture (fixed):** seed string `O-patch-walk-1`, Gate 2, n = 2, R 252, M/N generator with O's mud (Q-O11–O13). Reference shape: 3 circles, length 60.18, fat width 36.22, rotation 5.3871 rad; circles (11.36, 51.18, r 18.11), (20.33, 35.98, r 13.66), (28.36, 25.02, r 11.02). Path: straight move order from (−6.68, 78.94) to (42.54, 3.20) (the line through the first and last circle centres, extended 15 WU beyond each end circle), length 90.33 WU, of which 60.33 WU is inside the mud. Patch (1.25 WU/tick): grass-only walk 72.3 ticks; with mud 84.3 ticks; the in-mud segment takes 1.25× its grass time (48.3 → 60.3), ±1 tick. Values are from the PM reference generator; the build fixture logs its own generated shape and computes the expected ticks from it (pass = in-mud ticks 1.25× ±1 and out-of-mud ticks equal to grass). A second fixture uses an injected straight 3-circle shape (no seed) so the walk test doesn't depend on the generator.
- **N G2-AC58 (Art: mud distinct)** → ADD: the mud art covers the irregular union-of-circles outline with no visible circle seams; mud value rules unchanged. Proof: screenshot (color + grayscale) of 3 different seeded shapes.
- **M G2-AC56 and N G1-AC41 (fallback layouts)** → the stored fallbacks carry explicit mud shapes (circle list, length, width, rotation). Reference set: `proposals/O-reference-fallback-layouts.json` (70 layouts). Proof unchanged (all checks on all layouts; forced-cap run).
- **N G1-AC38** (grayscale over mud) unchanged; capture uses a seeded elongated shape.

### Float HP / DP (Q-O9; supersedes A OQ-A7 and I Q-I5 integer thousandths)
Determinism note for every AC below: server and fixtures use IEEE-754 float64 with a fixed operation order per tick (B/O tick order, attack-ID order within a step); no fast-math, no fused reorderings; snapshots carry float values; clients never recompute HP. Fixtures compare with exact equality on the same build and to 1e-9 against hand-computed values.
- **A G1-AC7 (water drain)** → drain 0.15 HP per water tick (float); death on the first tick HP ≤ 0; 100 HP → tick 667 (100 − 0.15 × 666 = 0.1 > 0; × 667 = −0.05). Proof: fixture/test id (tick 666 alive, 667 dead) plus log.
- **A/I G1-AC15 (HP per character, water death tick)** → ceil(HP / 0.15) ticks: 567 / 667 / 767 for 85 / 100 / 115, verified by the float sequence, not by formula. Proof: fixture/test id.
- **A G1-AC16 (HP bar / HUD)** → colour bands compare float HP (green > 60, yellow ≤ 60, red ≤ 30); any HP number shown is ceil(HP). Proof: screenshot plus fixture/test id (HP 59.95 → shows 60, yellow; 0.01 → shows 1).
- **I G2-AC41 (regen)** → Patch +0.025 HP on every even tick; Tuck +0.05 every 3rd tick after 180 ticks undamaged; capped at max HP (clamp, float). Proof: fixture/test id (60-tick gain = 0.75 / 1.0 to 1e-9).
- **I G2-AC44 / B G2-AC8 (DP)** → DP += damage as float, unrounded (8.05, 11.5, 9.333…).
- **E G2-AC34 → G3-AC37 (Slam self-damage)** → "caster at HP ≤ 2 (float)" unchanged in meaning.
- **B G2-AC8 / G2-AC23 / G2-AC60 / G2-AC62 (push)** → push computed and applied as float, friction 0.978 per tick, no rounding.
- I's "thousandths" tables (water death, regen, damage storage) become float tables with the same values; Gate 1 evidence for G1-AC7, AC15, AC16 must be re-run on the float build.

## New ACs

### Gate 2
- **G2-AC60 (Lightning, local, D key)** [F/J]: Lightning is the default D pick. Text = B G3-AC12 mechanics with the key changed to D: instant line from the caster, range 51 WU (Sage 61.2), hits the nearest monkey whose perpendicular distance from the line ≤ r − 2.3 (I9), CD 990 (Flick 842, Cinder 1139), damage 7 (Cinder 8.05), base 1.05 × factor 95/(100 + 11.5 × v_away) when moving away, else 0.95; stops at the first obstacle (G2-AC67). Proof: fixture/test id (existing B/I Lightning fixtures re-run in the Gate 2 local build) plus log.
- **G2-AC61 (D pick toggle on the select screen; adds to K G1-AC30)** [J, Q-O15]: From the Gate 2 build, K's select screen shows a Lightning / Bananarang toggle under each monkey card, default Lightning. It locks with the monkey (K's two-step lock; a timer auto-pick keeps the default) and can't change for the rest of the match. The pick takes effect from Gate 2; Homing is not offered in Gates 1-3. Owning one D spell excludes the other for that player (casting the other does nothing, no log). Every player has the same options (rule 6). Gate 1's G1-AC30 is unchanged in the Gate 1 build. Proof: fixture/test id (default → Lightning; toggle to Bananarang then lock → no Lightning; toggle after lock rejected; timer auto-pick → Lightning; mixed picks in one match) plus screenshot (color + grayscale) of the toggle in both states.
- **G2-AC62 (Coconut Bomb)** [F/J]: Your Lightning hits your own Coconut in flight when the Coconut centre's perpendicular distance from the ray is ≤ 4.6 and it lies within Lightning range (51; Sage 61.2), and it is the nearest target on the ray (G2-AC9 / Q-O8, Q-O16). Other players' Coconuts are not targets and don't block [F]. The Coconut is destroyed and explodes at its position on the same tick, before any other monkey damage: radius 21 WU; d = max(0, centre distance − target hitbox radius) (Q-O17); damage = D_c × (0.6 + 0.4 × (1 − d/21)) with D_c = 2(L + F)/3 = 9.333… (edge 5.6); base_knockback = 1.0990 × (same falloff) (edge 0.6594), radial from the blast centre, through `base_kb × (1 + DP/100) / mass_factor`. Floats, unrounded (Q-O9). Perks: only the Lightning caster's apply (Q-O10): Cinder ×1.15 on damage and push (centre 10.733 / 1.2638); Sage's ×1.2 changes Lightning range only, not the 21 WU blast; Brutus's perk doesn't apply. Obstacles: palms, wreck segments and trees take the blast damage at their d like any other spell hit, per C (a palm hit triggers M's drop; 3:06 reverses Q-O17 for trees); rocks and boulders take none. No other bonus. Proof: fixture/test id (default caster, target r 7, DP 0, mass 1, centre distances 0 / 7 / 17.5 / 28 / 28.01 → d 0 / 0 / 10.5 / 21 / 21.01 → damage 9.333 / 9.333 / 7.467 / 5.6 / none and push 1.0990 / 1.0990 / 0.8792 / 0.6594 / none; Cinder caster ×1.15; Sage caster same blast at 61.2 range; enemy Coconut on the ray ignored; monkey nearer than own Coconut → normal Lightning hit, no bomb; palm, wreck segment and tree damaged, rock and boulder undamaged) plus log.
- **G2-AC63 (Coconut Bomb immunity and credit)** [F]: The blast never damages or pushes the caster or the caster's team; kill credit (0 HP, water window, obstacle collision from its push) goes to the Lightning caster. Proof: fixture/test id (caster at d = 0 untouched; teammate untouched once teams exist — Gates 2-3 are FFA, so the team clause is a code-path test; water death 120 ticks after a blast credits the caster).
- **G2-AC64 (Thunder Finisher: no bonus)** [F]: A Lightning hit following any other hit uses exactly the G2-AC60 factor rule and the target's current DP; no combo multiplier exists in code or data. Proof: fixture/test id (Coconut hit then Lightning on a moving-away target: push equals the formula to 0.001; registry/data grep shows no finisher multiplier).
- **G2-AC65 (Art: Coconut Bomb and Lightning)** [J]: frame 0 white-yellow flash at 21 WU for 4 ticks; 8–12 brown husk shards tumbling over ticks 0–20; white coconut-milk droplet arc with splat over ticks 0–20; expanding dust ring to 21 WU, fading, ticks 4–30; 2 px camera shake for 8 ticks only for clients with the blast in view; crack-boom + slosh sound. Also the Lightning line art (moved from B G3-AC16) and HUD icons with cooldowns for Coconut and the owned D spell (moved from E G2-AC35). All readable in grayscale at 1080p, locked palette. Proof: **screenshot** sequence (color + grayscale) at ticks 0, 4, 12, 20, 30, plus video/recording (shake visible in view, absent out of view) plus commit SHA with asset register entries.
- **G2-AC66 (Art: blast crater)** [J]: each Coconut Bomb leaves a scorched crater with a milk stain on grass or ground that fades out over 600 ticks (~10 s); on mud a dark-splash variant. Cosmetic only: no collision, speed, A* or visibility effect; cleared at round end. Proof: **screenshot** (color + grayscale) at ticks 0, 300, 600 on grass and on mud, plus fixture/test id (crater has no gameplay effect; gone by tick 600 + 1).
- **G2-AC67 (Lightning vs obstacles, MOVED from G3-AC19)**: C/D text unchanged: stops at the first obstacle; a tree (or palm, wreck segment per M) takes 7. Proof: fixture/test id.
- **G2-AC68 (missile cast time)** [J, Q-O7; value GUESS]: Coconut and Bananarang have a cast time read from AbilityData `cast_time_ticks` (current value 18 [GUESS]); the projectile spawns at the end of the cast from the caster's position then, toward the clicked point. Teleport and Slam are instant (Slam keeps its 12-tick crouch). The value used is logged per cast; the AC checks data-driven behaviour, not the number 18. Lightning is instant and exempt from the cast time (3:06). Cooldown starts at cast start (3:06). Proof: fixture/test id (spawn tick = cast tick + data value; changing the data value changes the spawn tick; Teleport/Slam unaffected) plus log.

### Gate 3
- **G3-AC35 – G3-AC38**: E's G2-AC32 – G2-AC35 (Slam), moved; text unchanged except gate and float HP (see above).
- **G3-AC39 (Teleport → Slam and Slam → Lightning: no bonus)** [F]: A Slam cast on the tick after a Teleport landing, and a Lightning following a Slam hit, use exactly their own approved values (Slam incl. Brutus 12 / 1.25, I reach; Lightning G2-AC60 rule); no combo multiplier exists. Proof: fixture/test id (Teleport + Slam damage/push equals plain Slam at the same d; Slam then Lightning equals the formula) plus data grep.

### Gate 1
- None.

## Counts
- Baseline after M + N: 41 / 49 / 32 = 122.
- Gate 1: **41** (no change).
- Gate 2: 49 + 8 new (G2-AC60 – AC66, AC68) + 1 moved in (G2-AC67 ← G3-AC19) − 4 moved out (G2-AC32 – AC35 → G3) = **54**.
- Gate 3: 32 − 1 moved out (G3-AC19) + 4 moved in (G3-AC35 – AC38) + 1 new (G3-AC39) = **36**.
- Total **41 / 54 / 36 = 131** (draft before sign-off was 41 / 53 / 36 = 130; +G2-AC68 cast time from Q-O7).

## Spacing feasibility with elongated mud (PM re-run 2026-10-16 ~3:05 AM PT, signed-off rules)
Method: `/workspace/q.py` (M/N generator, counts, largest-first order, 32 draws/object, bands) extended in `/workspace/q_o.py` with the Q-O11 shape rule, Q-O12 (every circle centre in 0.15–0.75R) and Q-O13 (nearest circle edge ≥ 40 WU from each spawn). No-overlap with solids, grass and other mud uses the circle union. 300 re-spins per cell (one re-spin = one full pass). Output `/workspace/o_final.txt`.

| Case | n = 2–5 | n = 6 | n = 7 | n = 8 |
|---|---|---|---|---|
| Gate 1 +palms/boulders/2 mud, R 288 | 100% | 100% | 100% | 99.7% |
| Gate 1 +palms/boulders/2 mud, R 336 | 100% | 100% | 100% | 100% |
| Gate 1 full pool, R 288 | 100% | 100% | 100% | 97.3% |
| Gate 1 full pool, R 336 | 100% | 100% | 100% | 100% |
| Gate 2, R 252 | 100% | 99.0% | 97.0% | 94.7% |
| Gate 2, R 300 | 100% | 100% | 100% | 100% |
| Gate 3, R 252 | 100% | 99.0% | 98.3% | 94.3% |
| Gate 3, R 300 | 100% | 100% | 100% | 100% |
| Gate 4 (×0.8), R 252 | 100% | 100% | 98.3% | 93.7% |
| Gate 4 (×0.8), R 300 | 100% | 100% | 100% | 100% |

Re-run 3:09 follow-up (connected mud, 60 WU hard minimum). Worst per-pass rate 93.7% (Gate 4, R 252, 8p); in-cut worst 94.3% (Gate 3, R 252, 8p). With the 256 re-spin cap the chance of reaching the fallback is about 0.06^256 ≈ 10^-313, effectively never.

**Fallbacks:** all 70 regenerated again at the 3:06 follow-up (same seeds; layouts whose mud shape changed under the cap/re-roll are replaced); every layout passes every check, every mud patch is connected (84 / 84), and the tightest margins are unchanged. Under the signed-off rules, 51 of the 56 mud-bearing MN layouts fail at least one seeded shape (7,118 / 11,200 trials), and the earlier O draft set used the old placeholder shapes, so all 70 were regenerated into `proposals/O-reference-fallback-layouts.json` (42 Gate 1 + 28 Gates 2-3, explicit circle lists). Every layout passes every check. Tightest solid margins over the 20/25 WU rules: Gate 1 full pool 288/8p +2.3 WU; +palms/boulders/mud 336/7p +3.9; 288/8p +4.1; full pool 288/7p +4.3. The MN file is untouched.

**Shape note (3:06, 3:09):** with the 0.9 offset cap, re-roll of split shapes and re-roll of shapes under 60 WU, every shape is connected and 60–80 WU long. Over 50,000 sampled shapes no shape reached the 256 re-roll cap. Fallbacks regenerated at 3:09: 24 of 70 changed, all 70 pass, tightest solid margin +2.4 WU (Gate 1 full pool 288/8p).

## Not affected
- Movement, water, shrink, rings, telegraph, camera, select screen, roster stats (except Slam's gate), M obstacles, N art and floor, mud slow/A*/knockback/sink rules, Bananarang mechanics, Teleport mechanics.

## Resolved questions (Warlock Sage, 2026-10-16 3:01 AM PT) [J unless tagged]
- Q-O2: Closed. Owner confirmed Warlock Sage as tonight's approver (PM chat, 2:50 AM PT).
- Q-O3: Gate 1 has no casting. → Unlock table.
- Q-O4: The 14 / 1.6 reference is dropped. → Direction 5.
- Q-O5: Gate 4, the shop and Gate 4 combos go to a separate future cut; logged as out. → Out.
- Q-O6: No bonus beyond B's catch [F/J]. → Combo table.
- Q-O7: Missiles have an 18-tick cast in Gates 2-3 [value GUESS, data]; Teleport and Slam instant. → G2-AC68, G2-AC48, YAML.
- Q-O8: Movement, then the Lightning ray test; own Coconuts are ray targets, nearest hit wins; own Coconut → Lightning stops, bomb resolves the same tick before any monkey damage; only the blast hits monkeys. → G2-AC9, G2-AC62.
- Q-O9: Damage, push, HP (and DP) are floats; HP shown as ceil(HP); no rounding of 9.333 or 1.099; supersedes thousandths storage. → Float HP / DP section.
- Q-O10: Only the Lightning caster's perks: Cinder ×1.15 on bomb damage and push; Sage ×1.2 Lightning range only; Brutus none. → G2-AC62, I G2-AC44.
- Q-O11: Shape rule (3/4/5 uniform; fat r U(12.5, 20); ratio U(0.70, 0.85); offset (r_prev + r_next) × 0.55 + jitter ±0.15 r_prev; scale offsets to 60–80; accept widths). → G2-AC57, YAML.
- Q-O12: Every circle centre within 0.15–0.75R. → G2-AC57.
- Q-O13: Nearest circle edge ≥ 40 WU from each spawn. → G2-AC57.
- Q-O14: Coconut contact radius 4.6 against everything. → G2-AC2/AC22/AC45, C G2-AC28.
- Q-O15: D pick = toggle under the monkey card, default Lightning, locks with the monkey, effective from Gate 2. → G2-AC61.
- Q-O16: Own Coconut hit = perpendicular ≤ 4.6 and within range; others' Coconuts don't block [F]. → G2-AC62.
- Q-O17: Blast d = centre distance − target hitbox radius, clamped at 0; palms and wreck segments take bomb damage; rocks, boulders, trees don't. → G2-AC62.
- Q-O18: Slam moves to Gate 3. → G3-AC35 – AC38.
- Q-O19: Lightning moves to Gate 2. → G2-AC60, G2-AC67, G3-AC12.

## O follow-ups 3:06 (Warlock Sage final calls [J], 2026-10-16 3:06 AM PT; O stays BINDING)
1. Lightning is instant and exempt from the 18-tick cast. → G2-AC68.
2. Cooldown starts at cast start. → E G2-AC6, G2-AC68.
3. Mud stays connected: each centre offset capped at 0.9 × (r_prev + r_next); a shape that still splits is re-rolled from the seed stream. q_o.py re-run, fallbacks regenerated, Patch walk fixture re-checked (seed shape unchanged; values stand). → G2-AC57, Spacing.
4. Trees take Coconut Bomb damage like any other spell hit (per C); rocks and boulders stay exempt. → G2-AC62, YAML.
5. (3:09) 60 WU is a hard minimum: a shape shorter than 60 is re-rolled from the seed stream; cap 256 re-rolls, then the stored fallback. → G2-AC57. Fallbacks regenerated (24 of 70 changed because the seed stream shifts; all 70 pass, 84 / 84 mud patches connected and ≥ 60 WU). Patch walk fixture unchanged.
Counts unchanged: 41 / 54 / 36 = 131.

## Conflicts / notes for Warlock Sage (raised by PM at fold-in; not blocking O)
- Lightning cast time: resolved 3:06 (instant).
- Mud disconnection: resolved 3:06 (cap + re-roll). Short shapes (cap binding before the length fit, ~11.2%) resolved 3:09: re-rolled; 60 WU is a hard minimum.
- Trees vs C rule: resolved 3:06 (trees damaged).
- Float HP re-opens Gate 1 evidence: G1-AC7, AC15 and AC16 were built and are in QA on thousandths storage (head fdbe653); they need a float rebuild and re-run.
- Tick order change: Lightning moves from step 1 (B) to after movement (Q-O8); B/E/H fixtures that assume Lightning in step 1 must be re-run.
- Cast time adds an 18-tick delay to Coconut/Bananarang that B, I, L fixtures and the J/K evidence don't include (Gate 2 not yet built, so no evidence is lost).
