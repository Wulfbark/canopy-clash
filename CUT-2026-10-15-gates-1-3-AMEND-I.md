Decision needed: approve Amendment I (8-monkey roster: per-character HP, speed, mass, hitbox radius and perks; character data in Gate 2, character select and sync in Gate 3)

# Canopy Clash — Amendment I to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-15 (owner roster 11:58 PM PT; hitbox override relayed by Warlock Sage 2026-10-16 12:00 AM PT)
- Status: BINDING. Owner approved 2026-10-16 12:08 AM PT after Warlock Sage sign-off.
- Depends on: Amendments A-E (BINDING) and F, G, H (assumed approved). Counts build on H (25 / 32 / 23).
- Sources: owner roster /workspace/canopy-clash/proposals/roster-owner-2026-10-15.md and .png (HP is the owner's call); Warlock Sage (Game Design Lead) stat calls; owner hitbox override (per-character radius). Arithmetic is PM-verified. Q-I1 to Q-I9 resolved by Warlock Sage at sign-off (I6 and I9 replace the earlier hitbox wording for Slam and Lightning).
- Rules 1-6 of the binding cut apply. Unlock order unchanged. Units: 60 ticks = 1s, WU, WU/tick. HP is stored in thousandths (A OQ-A7).

## Roster (final stats)
| Character | HP (owner) | walk WU/tick | mass | body r (WU) | perk |
|---|---|---|---|---|---|
| Boulder (Heavyweight) | 115 | 1.05 | 1.40 | 9.0 | — |
| Brutus (Bruiser) | 115 | 1.15 | 1.20 | 8.5 | Slam 12 damage, 12 DP, base push 1.25 |
| Tuck (Monk) | 115 | 1.10 | 1.20 | 8.0 | regen 1.0 HP/s after 180 ticks without damage |
| Patch (Survivor) | 100 | 1.25 | 1.00 | 7.0 | regen 0.75 HP/s, always on |
| Cinder (Powercaster) | 100 | 1.25 | 1.00 | 7.0 | damage and base push ×1.15 on every ability; cooldowns ×1.15 |
| Sage (Longcaster) | 85 | 1.25 | 0.92 | 6.5 | ranges ×1.2 (Coconut, Bananarang turn clamp, Lightning, Teleport) |
| Flick (Quickcaster) | 85 | 1.35 | 0.90 | 6.0 | all cooldowns ×0.85, rounded half-up |
| Kip (Runner) | 85 | 1.45 | 0.85 | 5.5 | — |
| Gate 1 default monkey | 100 | 1.25 | 1.00 | 7.0 | — |
- Mass range widens to 0.85-1.5 (load rejects anything outside it).
- Regen: none by default. No regen while in water; never above max HP.
- Selection: free pick, duplicates allowed. Default is Patch.
- Walk 1.25 WU/tick = 75 WU/s (binding G1-AC4). Kip 87 WU/s, Flick 81, Brutus 69, Tuck 66, Boulder 63. All are below the 1.56 collision-damage threshold, so walking never damages.

## Hitbox: per-character r replaces the fixed 7 everywhere
| rule | old (r = 7) | new |
|---|---|---|
| Water entry | dist + 7 > safe_radius | dist + r > safe_radius |
| Coconut hit | 2.3 + 7 = 9.3 | 2.3 + r |
| Bananarang hit | 3.6 + 7 = 10.6 | 3.6 + r |
| Lightning hit | strip ±4.7 on the target centre | perpendicular distance from the target centre ≤ r − 2.3 (4.7 at r 7; Q-I9) |
| Slam reach | d < 18 centre-to-centre | d ≤ R_s, R_s = r_caster + r_target + 4 (trees: r_caster + 6 + 4); push × (1 − (d/R_s)²) (Q-I6) |
| Obstacle contact | rock 17, tree 13 | rock 10 + r, tree 6 + r |
| Monkey contact | 14 | r1 + r2 |
Per character (centre distances, WU):
| Character | r | Coconut | Bananarang | Lightning (≤ r − 2.3) | rock | tree | contact with itself | Gates 2-3 2p water edge (R 156) |
|---|---|---|---|---|---|---|---|---|
| Boulder | 9.0 | 11.3 | 12.6 | 6.7 | 19.0 | 15.0 | 18.0 | safe at dist 147, in water at 147.01 |
| Brutus | 8.5 | 10.8 | 12.1 | 6.2 | 18.5 | 14.5 | 17.0 | 147.5 / 147.51 |
| Tuck | 8.0 | 10.3 | 11.6 | 5.7 | 18.0 | 14.0 | 16.0 | 148 / 148.01 |
| Patch, Cinder | 7.0 | 9.3 | 10.6 | 4.7 | 17.0 | 13.0 | 14.0 | 149 / 149.01 |
| Sage | 6.5 | 8.8 | 10.1 | 4.2 | 16.5 | 12.5 | 13.0 | 149.5 / 149.51 |
| Flick | 6.0 | 8.3 | 9.6 | 3.7 | 16.0 | 12.0 | 12.0 | 150 / 150.01 |
| Kip | 5.5 | 7.8 | 9.1 | 3.2 | 15.5 | 11.5 | 11.0 | 150.5 / 150.51 |

### Slam reach per pair (I6; at contact d = r1 + r2)
| caster + target | R_s | falloff at contact 1 − ((r1+r2)/R_s)² |
|---|---|---|
| Kip + Kip (5.5 + 5.5) | 15.0 | 0.462 |
| Patch + Patch (7 + 7) | 18.0 (= old 18) | 0.395 |
| Kip + Boulder (5.5 + 9) | 18.5 | 0.386 |
| Patch + Boulder (7 + 9) | 20.0 | 0.360 |
| Boulder + Brutus (9 + 8.5) | 21.5 | 0.338 |
| Boulder + Boulder (9 + 9) | 22.0 | 0.331 |
| tree, caster r 5.5 / 7 / 9 (R_s 15.5 / 17 / 19) | — | at trunk contact (r + 6): 0.450 / 0.415 / 0.377 |
Boundary change: the old rule was strictly inside (d < 18); the new rule is inclusive (d ≤ R_s). At d = R_s the target is hit and takes full damage and DP, with push 0. Note: for trees at r 7, R_s = 17, which is 1 WU shorter than the old 18 (flagged below; the formula is applied as called).

## Verification (PM)
### Water death tick from full HP (drain 150 thousandths per tick; death on the tick HP ≤ 0)
| HP | thousandths | death on water tick | HP after one tick fewer | seconds |
|---|---|---|---|---|
| 85 | 85000 | 567 | 0.100 | 9.45 |
| 100 | 100000 | 667 | 0.100 | 11.12 |
| 115 | 115000 | 767 | 0.100 | 12.78 |
(ceil(HP × 1000 / 150); "HP / 0.15" rounded up.)

### Regen in thousandths (resolved, Q-I1)
- Patch 0.75 HP/s = 12.5 per tick, which isn't an integer. Rule: +25 on every even tick (counted from round start). That is exactly 750 per 60 ticks.
- Tuck 1.0 HP/s = 16.667 per tick, which isn't an integer. Rule: +50 every 3rd tick, counted from the end of the 180-tick no-damage window. That is exactly 1000 per 60 ticks. The window restarts on any damage, including water drain and Slam self-cost.
- Both clamp at max HP and stop while in water.

### Cooldowns (ticks)
| ability | base | Flick ×0.85 (half-up) | Cinder ×1.15 (half-up) |
|---|---|---|---|
| Coconut | 288 | 244.8 → 245 | 331.2 → 331 |
| Bananarang | 960 | 816 | 1104 |
| Canopy Slam | 600 | 510 | 690 |
| Lightning | 990 | 841.5 → 842 | 1138.5 → 1139 |
| Teleport | 960 | 816 | 1104 |
Cinder ×1.15 rounds half-up like Flick (resolved, Q-I2).

### Sage ranges ×1.2
| range | base | Sage |
|---|---|---|
| Coconut range | 94 | 112.8 (flight 72.3 ticks at 1.56) |
| Bananarang turn clamp | 28-75 | 34-90 (minimum rounded to 34; resolved, Q-I3) |
| Lightning range | 51 | 61.2 |
| Teleport range | 72 | 86.4 |
Spacing and camera: no break. Ranges don't affect obstacle layout, spawn spacing or the camera (G). Sage's Teleport (86.4) exceeds the spawn radius (78 / 84 / 96), so Sage can teleport from a spawn past the centre. That's legal (no legality check, B).

### Damage and push (thousandths storage)
| source | damage | DP | base push |
|---|---|---|---|
| Coconut / Bananarang / Lightning (default) | 7 (7000) | 7 | 1.10 / 1.05 / 1.05 |
| Cinder Coconut / Bananarang / Lightning | 8.05 (8050) | 8.05 | 1.265 / 1.2075 / 1.2075 |
| Slam (default) | 10 (10000) | 10 | 1.10 |
| Brutus Slam | 12 (12000) | 12 | 1.25 |
| Cinder Slam | 11.5 (11500) | 11.5 | 1.265 |
| Slam self-cost (all) | 2 (2000) | 0 | — |
| Tree damage | spell 7 / Cinder 8.05; Slam 10 / Brutus 12 / Cinder 11.5 (resolved, Q-I4) | — | — |
All damage values are whole thousandths, so storage fits. DP is fractional (8.05, 11.5) and is stored in thousandths (resolved, Q-I5).
Cinder breaks a 30 HP tree with 4 Coconuts (32.2), not 5.

### Push examples (target at DP 0, mass from the roster; push = base × (1 + DP/100) / mass, DP after the hit)
| target | Coconut 7 (1.10 × 1.07) | Slam d = 0 (1.10 × 1.10) | Brutus Slam d = 0 (1.25 × 1.12) | Cinder Slam d = 0 (1.265 × 1.115) | Cinder Coconut (1.265 × 1.0805) |
|---|---|---|---|---|---|
| Kip 0.85 | 1.385 | 1.424 | 1.647 | 1.659 | 1.608 |
| Flick 0.90 | 1.308 | 1.344 | 1.556 | 1.567 | 1.519 |
| Sage 0.92 | 1.279 | 1.315 | 1.522 | 1.533 | 1.486 |
| Patch / Cinder 1.00 | 1.177 | 1.210 | 1.400 | 1.410 | 1.367 |
| Brutus / Tuck 1.20 | 0.981 | 1.008 | 1.167 | 1.175 | 1.139 |
| Boulder 1.40 | 0.841 | 0.864 | 1.000 | 1.007 | 0.976 |
Slam d = 0 is reachable only through a same-tick Teleport landing (H). At contact, multiply the Slam columns by the falloff in the Slam reach table (for example, Brutus Slam on a touching Patch: 1.400 × (1 − (15.5/19.5)²) = 1.400 × 0.368 = 0.515).

### Spawn clearance with per-character r (C, G)
- Obstacle–spawn clearance (25 WU centre-to-centre) vs the largest contact distance (rock 10 + 9 = 19, tree 6 + 9 = 15): a Boulder at a spawn exactly 25 WU from a rock has a 6 WU gap. PASS. The actual smallest obstacle–spawn distance in G's tables is 59.4 (tree, Gates 2-3, 4p).
- Monkey–monkey at spawn: two Boulders need 18 WU. The smallest spawn spacing at the smallest arena (Gates 2-3, R 156, spawns 78, 3p) is 135.1; the smallest overall (Gates 2-3, R 168, 8p, spawns 84) is 64.3. PASS with the ±5 WU adjustment (worst case 64.3 − 2 × 5 × sin 22.5° still > 18).
- Water at spawn: spawns at R/2 are ≥ 78 WU from the edge. PASS.

## Gate placement
- Gate 1: unchanged. One default monkey (100 HP, 1.25, mass 1.00, r 7.0, no regen). Gate 1 fixtures stay at r = 7.
- Gate 2: character data and all stats, perks and per-r hitboxes, tested with fixtures (LocalTest may pick characters by data; no select screen required).
- Gate 3: character select (free pick, duplicates, default Patch) and network sync of character choice and stats.

## Defaults (YAML)
```yaml
characters:
  default_gate1: {hp: 100, walk: 1.25, mass: 1.00, r: 7.0, regen: none}
  default_pick: patch
  selection: {free_pick: true, duplicates: true}
  mass_range: [0.85, 1.5]
  roster:
    boulder: {hp: 115, walk: 1.05, mass: 1.40, r: 9.0}
    brutus:  {hp: 115, walk: 1.15, mass: 1.20, r: 8.5, slam: {damage: 12, dp: 12, base_knockback: 1.25}}
    tuck:    {hp: 115, walk: 1.10, mass: 1.20, r: 8.0, regen: {hp_per_s: 1.0, after_no_damage_ticks: 180, milli_hp: 50, every_ticks: 3}}
    patch:   {hp: 100, walk: 1.25, mass: 1.00, r: 7.0, regen: {hp_per_s: 0.75, always: true, milli_hp: 25, every_ticks: 2}}
    cinder:  {hp: 100, walk: 1.25, mass: 1.00, r: 7.0, damage_mult: 1.15, push_mult: 1.15, cooldown_mult: 1.15, slam_self_cost: 2}
    sage:    {hp: 85, walk: 1.25, mass: 0.92, r: 6.5, range_mult: 1.2, bananarang_turn_clamp: [34, 90], range_applies: [coconut_range, bananarang_turn_clamp, lightning_range, teleport_range]}
    flick:   {hp: 85, walk: 1.35, mass: 0.90, r: 6.0, cooldown_mult: 0.85, cooldown_round: half_up}
    kip:     {hp: 85, walk: 1.45, mass: 0.85, r: 5.5}
  regen_rules: {in_water: none, cap: max_hp}
  dp_storage: integer_milli_dp
  hp_bar_thresholds: {yellow: 60, red: 30}   # absolute
  walk_push: {still_target: "0.5 * w_walker_along_normal * min(1, m_walker / m_target)", head_on_drift: "(m1*w1 - m2*w2) / (m1 + m2)"}
hitbox:
  water: "dist + r > safe_radius"
  coconut: "2.3 + r"
  bananarang: "3.6 + r"
  lightning: "perp_dist <= r - 2.3"
  slam: {hit: "d <= r_caster + r_target + 4", tree: "d <= r_caster + 10", push_falloff: "1 - (d / R_s)^2"}
  obstacle: "obstacle_radius + r"
  monkey: "r1 + r2"
```

## Superseded ACs and rules (old → new)
- Binding fairness rule "Collision radius 7 and speed 75 stay the same for everyone" and the brief's "body, outfit, and prop are visual only": superseded by the owner's roster and hitbox override (per-character HP, speed, mass, r).
- Binding G2-AC18 / OQ-11 (mass range 0.95-1.5): range 0.85-1.5; load rejects outside. Proof addition: fixture/test id (0.84 rejected, 0.85 and 1.5 accepted).
- Binding G1-AC4 (75 WU/s): Gate 1 unchanged; from Gate 2 the walk speed is per character (G2-AC39).
- A G1-AC15 (100 HP for all; no regen): Gate 1 unchanged. From Gate 2, max HP and regen are per character, and the water death tick is ceil(HP × 1000 / 150) (567 / 667 / 767).
- A G1-AC7 (water, dist + 7): Gate 1 unchanged at r 7. From Gate 2, dist + r per character (G2-AC45 fixtures).
- A G1-AC16 (bar thresholds 60 / 30 HP): unchanged; thresholds stay absolute at 60 / 30 HP for every max HP (resolved, Q-I7).
- A G2-AC19 / G worst-case rounds: a same-tick draw at radius 0 needs equal HP; with mixed rosters the lowest-HP monkey dies first (85 → water tick 567, 115 → 767).
- B G2-AC2 / G2-AC22 (Coconut hit 9.3): 2.3 + r (7.8-11.3). Proof: hit at 2.3 + r, miss at 2.3 + r + 0.01, for r 5.5, 7.0 and 9.0.
- B G2-AC3 / G2-AC23 (Bananarang hit 3.6 + monkey radius): 3.6 + r per target. Proof: same three r cases.
- B G3-AC12 (Lightning strip ±4.7, edge 4.7 hit / 4.71 miss): hit when the perpendicular distance from the target's centre ≤ r − 2.3. Proof: r 7 → 4.7 hit / 4.71 miss (unchanged for the default); Kip r 5.5 → 3.2 / 3.21; Boulder r 9 → 6.7 / 6.71.
- B G2-AC7 / G2-AC8: damage and base push per source (table above); the mass examples use roster masses.
- B G2-AC6 and E G2-AC6: cooldowns per character (table above).
- E G2-AC31 (kit identical, no classes): the kit stays identical; stats and perks differ by character. E G2-AC32 (Slam identical for all; d < 18 inclusive-exclusive rule; tree d < 18): NEW: a monkey is hit when d ≤ r_caster + r_target + 4 and a tree when d ≤ r_caster + 10, with push = base × (1 − (d/R_s)²) × (1 + DP/100) / mass. Brutus and Cinder exceptions per the table above; the self-cost stays 2 for everyone. Proof: fixture/test id (Patch on Patch: d 18.0 hit with damage 10 and push 0, d 18.01 miss; Kip on Kip: 15.0 hit / 15.01 miss; Boulder on Boulder: 22.0 / 22.01; tree with caster r 7: 17.0 / 17.01; d 9 Patch on Patch at DP 0 → 1.10 × 0.75 × 1.10 = 0.9075). E's edge case E1 and E's YAML `range_measure: centre_to_centre_strict_lt_18` are superseded the same way.
- D tree Slam rule (D/E: "every tree within 18 WU takes 10"; D's G2-AC28 and G3-AC18 tree-damage clauses): trees are hit when d ≤ r_caster + 10 and take Slam 10 / Brutus 12 / Cinder 11.5, and spell damage 7 / Cinder 8.05. Proof addition: fixture/test id (Cinder: 4 Coconuts break a tree, 32.2 ≥ 30; Brutus Slam → 18 HP left).
- C/D G1-AC18, G1-AC19 (obstacle contact 17 / 13): Gate 1 unchanged at r 7. From Gate 2, rock 10 + r and tree 6 + r (G2-AC45).
- H G1-AC24 (no overlap, min pair distance 14): Gate 1 unchanged at r 7. From Gate 2, r1 + r2. H G1-AC25 / G2-AC38 (walk push uses one walk speed): each walker's push uses its own walk speed; head-on drift = (m1·w1 − m2·w2)/(m1 + m2) (resolved, Q-I8). Proof addition (Gate 2): Kip (1.45, 0.85) head-on with Boulder (1.05, 1.40) → 0.106 WU/tick toward Kip's side; Kip onto a still Boulder → 0.5 × 1.45 × 0.607 = 0.440.

## New ACs
### Gate 2
- G2-AC39 (character data): All 8 characters load from character data (not code): HP, walk speed, mass, r and perks exactly as in the Roster table. Mass outside 0.85-1.5 is rejected. LocalTest can assign any character to any slot, duplicates allowed. Proof: fixture/test id (all 8 records; walk displacement over 60 ticks = 60 × walk ±0.01 for each; a 0.84-mass record rejected).
- G2-AC40 (per-character HP and water death): Each character starts every round at its max HP (115 / 100 / 85) and dies on water tick 767 / 667 / 567 from full. Proof: fixture/test id (one character per HP tier).
- G2-AC41 (regen): Patch gains +25 thousandths on every even tick (0.75 HP/s), always on. Tuck gains +50 every 3rd tick (1.0 HP/s) once 180 ticks pass without damage; any damage restarts the window. Neither regenerates in water or above max HP. Everyone else has no regen. Proof: fixture/test id (Patch +45.0 HP over 3600 ticks from 50; Tuck at tick 179 after damage → +0, at 180 + 60 → +1.0; in water → +0; cap at max).
- G2-AC42 (Flick and Cinder cooldowns): Flick's cooldowns are 245 / 816 / 510 / 842 / 816 and Cinder's are 331 / 1104 / 690 / 1139 / 1104 (Coconut / Bananarang / Slam / Lightning / Teleport). Proof: fixture/test id (each value −1 rejected, exact accepted; Lightning and Teleport cases in the Gate 3 build).
- G2-AC43 (Sage ranges): Sage's Coconut range is 112.8 and its Bananarang turn clamp is 34-90. Lightning (61.2) and Teleport (86.4) follow in the Gate 3 build. Projectile speed and Slam radius are unchanged. Proof: fixture/test id (Coconut despawns at 112.8; turn at aim 10 → 34, at 100 → 90).
- G2-AC44 (Cinder and Brutus power): Cinder's spell damage is 8.05 with base push ×1.15 (1.265 / 1.2075 / 1.2075), and its Slam is 11.5 damage at 1.265. DP gained equals the damage dealt and is stored in thousandths. Trees take 8.05 from Cinder's spells, 12 from Brutus's Slam and 11.5 from Cinder's Slam. Brutus's Slam is 12 damage, 12 DP, base 1.25. Slam self-cost stays 2 for all. Proof: fixture/test id (Cinder Coconut on a Patch at DP 0 → HP 91.95, DP 8.05, push 1.367; Brutus Slam at d 0 → 1.400; Cinder Slam at d 0 → 1.410).
- G2-AC45 (per-character hitbox): r replaces 7 in water entry (dist + r), Coconut (2.3 + r), Bananarang (3.6 + r), Lightning (perpendicular ≤ r − 2.3), obstacle contact (10 + r / 6 + r), monkey contact (r1 + r2) and Slam reach (R_s = r_caster + r_target + 4; trees r_caster + 10). Proof: fixture/test id (for r 5.5, 7.0, 9.0: hit at the limit and miss at +0.01 for each rule; Boulder at dist 147 safe, 147.01 in water at R 156; Boulder–Kip contact at 14.5; no-overlap check per H using r1 + r2).
- G2-AC46 (Art, roster): 8 placeholder character sprites per the Art handoff, distinguishable in grayscale at 1080p by silhouette and clothing shape. Proof: screenshot (all 8, color and grayscale) plus commit SHA with asset register entries.

### Gate 3
- G3-AC25 (character select): Free pick in the pre-match flow, duplicates allowed, default Patch if a player doesn't pick. Proof: video/recording plus fixture/test id (2 clients both pick Kip; no pick → Patch).
- G3-AC26 (character sync): The server owns each player's character and stats and replicates them to both clients under both network profiles. Client-sent stat values are ignored. Proof: fixture/test id plus server and client logs (character id and derived stats match; a forged mass is ignored).

## AC counts if approved (based on H: 25 / 32 / 23)
- Gate 1: 25 (unchanged).
- Gate 2: 40 (32 + 8: G2-AC39-46).
- Gate 3: 25 (23 + 2: G3-AC25-26).
- Total 90.

## Art handoff (Role Art: Game Art Director). Placeholder, locked palette.
- 8 silhouettes. Each has one dominant clothing colour plus one contrasting accent and exaggerated proportions, with no fine detail (no buckles, jewellery or patterns). The owner's descriptions, verbatim:
  - Boulder (Heavyweight): "Very round brown monkey, exposed belly, bright red vest, thick legs"
  - Brutus (Bruiser): "Large charcoal monkey, broad shoulders, oversized fists, orange wrestling singlet"
  - Tuck (Monk): "Short, wide golden monkey, square stance, cream tunic with a thick blue sash"
  - Kip (Runner): "Tiny tan monkey, thin limbs, large ears, blue shorts and a long yellow scarf"
  - Flick (Quickcaster): "Skinny reddish monkey, pointed fur silhouette, oversized purple jacket"
  - Sage (Longcaster): "Tall, thin grey monkey, triangular teal robe and large pointed hood"
  - Patch (Survivor): "Medium brown monkey, hunched silhouette, blocky green poncho and white head wrap"
  - Cinder (Powercaster): "Medium black monkey, large hands, bright orange sleeveless coat and cream trousers"
- Owner style note, verbatim: "Pixel style: one dominant clothing colour, one contrasting accent, and exaggerated body proportions per character. Big scarves, robes, vests and fists read clearly; tiny buckles, jewellery and detailed patterns won't."
- Hitboxes are per-character circles (Boulder 9.0, Brutus 8.5, Tuck 8.0, Patch and Cinder 7.0, Sage 6.5, Flick 6.0, Kip 5.5). Each sprite's ground footprint (shadow) should match its r so players can read the hitbox. Upper-body art (hoods, ears, scarves) may extend past it.
- Check readability at the 720x405 non-integer scale (G) as well.
- Each asset goes in ASSET_REGISTER.md with origin, rights, and sha256. Proof per G2-AC46.

## Conflicts and notes
- Fairness: the binding cut and the brief made bodies visual-only with one radius and speed. The owner's roster and hitbox override replace that. Recorded here; no further action.
- Lightning and Slam: the override's "half-width + r" and "Slam unchanged" are replaced by Warlock Sage's sign-off (I9: ≤ r − 2.3; I6: body-aware reach). At r 7 both match the old values (Lightning 4.7; Slam 18), except Slam vs a tree.
- Note for the owner: Slam vs a tree at caster r 7 is now R_s = 17, which is 1 WU shorter than the old 18 under E. Applied as called; it's recorded here and doesn't block approval.
- Boundary: Slam moves from strictly inside (d < 18) to inclusive (d ≤ R_s); at d = R_s, damage applies with zero push (boundary fixture in E G2-AC32).

## Open questions: all resolved (Warlock Sage sign-off, 2026-10-16 12:03 AM PT)
- Q-I1: Resolved. Patch +25 thousandths on even ticks; Tuck +50 every 3rd tick. → G2-AC41.
- Q-I2: Resolved. Cinder's cooldowns round half-up (Lightning 1139). → G2-AC42.
- Q-I3: Resolved. Sage's Bananarang minimum turn is 34 (clamp 34-90). → G2-AC43, YAML.
- Q-I4: Resolved. Trees take 8.05 (Cinder spells), 12 (Brutus Slam) and 11.5 (Cinder Slam). → G2-AC44, D tree rule.
- Q-I5: Resolved. DP is stored in thousandths. → G2-AC44, YAML.
- Q-I6: Resolved. Body-aware Slam: hit when d ≤ R_s = r_caster + r_target + 4 (trees r_caster + 6 + 4), push × (1 − (d/R_s)²); 18 at 7/7; inclusive boundary. → E G2-AC32 supersede, G2-AC45, Slam reach table.
- Q-I7: Resolved. Health bar thresholds stay absolute at 60 / 30 HP. → A G1-AC16.
- Q-I8: Resolved. Each walker uses its own speed; drift = (m1·w1 − m2·w2)/(m1 + m2). → H G1-AC25 / G2-AC38.
- Q-I9: Resolved. Lightning hits when the perpendicular distance from the target's centre ≤ r − 2.3 (4.7 at r 7, 3.2 Kip, 6.7 Boulder). → B G3-AC12, hitbox tables.
