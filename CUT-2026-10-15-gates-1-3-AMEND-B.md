**STATUS: BINDING — approved by owner 2026-10-15 10:48 PM PT. Approval order A → B → C.**

Decision needed: approve Amendment B (Warlock kit, Coconut/Bananarang, damage points) superseding the listed Gate 2-3 ability ACs

# Canopy Clash — Amendment B to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-15
- Status: BINDING. Approved by the owner 2026-10-15 10:48 PM PT.
- Owner scope change (2026-10-15 9:10 PM PT, verbatim): "full warlock kit, but redesign and rename fireball to coconut, and rename boomerrang to bananarang, with a banana doing what a boomerrang does"
- Design calls: Warlock Sage (Game Design Lead). Its numbers are used exactly, and nothing is invented. All open questions (OQ-B1 to B9) are resolved by Warlock Sage.
- Builder proposal reviewed: /workspace/canopy-clash/proposals/ability-reskin.md (see "Conflicts").
- Rules 1-6 of the binding cut apply (no soft pass, no scope creep through chat, success is not PR count).
- Final values: Warlock Sage's final calls (2026-10-15, sources /workspace/warlock-kb/spells.md) are applied below. Corrections replace the earlier call 9 where they differ.
- Health update (2026-10-15, owner: "lets fix the instant death to water, and get the health bar up and rolling"; calls by Warlock Sage): impact% is replaced by damage points (DP), spells deal damage, and water drains HP (Amendment A G1-AC7). Calls 1-2 below are superseded. B depends on Amendment A's G1-AC15 HP pool; approve A first.
- Units: 60 ticks = 1s. Tick values are Warlock Sage's. The seconds and WU/s figures in [brackets] are arithmetic only.

## Warlock Sage calls (2026-10-15)
1. SUPERSEDED by the health update: 100 HP, no regen in Gates 2-3. Damage lowers HP and adds the same amount to DP. Knockback scales with DP. Coconut, Bananarang and Lightning each deal 7 (−7 HP, +7 DP). Push = base_knockback × (1 + DP/100) / mass_factor. HUD shows own HP plus DP as a small number.
2. SUPERSEDED by the health update: water drains 0.15 HP/tick, adds no DP, no instant death (Amendment A G1-AC7). Kill credit includes water deaths. Full HP and DP = 0 each round.
3. No shop in Gates 2-3. The shop is Gate 4+.
4. Same fixed kit for everyone through Gate 3. Picks come at Gate 4+.
5. Controls, KB+M: WASD move, mouse aim, LMB Coconut, RMB Bananarang, E Lightning, R Teleport. Q/F/C/Space reserved. Gamepad: left stick move, right stick aim, RT Coconut, LT Bananarang, RB Lightning, LB Teleport. Face buttons reserved.
6. Invisibility/Wind Walk deferred to Gate 4+ (the enemy sees a faint shimmer).
7. Gate 2: Coconut and Bananarang. Gate 3 adds Lightning and Teleport. Gate 4+: everything else (Meteor, Splitter, Thrust, Swap, Homing, Gravity, Link, Shield, Wind Walk, Time Shift, Mirror, etc.) plus the shop.
8. Gate 3: Lightning is a server-side instant hit, and Teleport is a server-authoritative position set. Link, Gravity, Time Shift, Swap, Mirror, and Wind Walk are excluded from Gate 3.
9. Coconut: cooldown 288 ticks; damage 7 (−7 HP, +7 DP) (Gate 4 upgrades +0.5 each to 12.5); speed 2.5 WU/tick; range 155 WU; hit radius 3 WU; stops on the first monkey hit; push along travel direction ("Fireball speed and range not yet sourced"). Bananarang: cooldown 960 ticks (upgrades to 492 at Gate 4+); damage 7 (−7 HP, +7 DP) (to 11.8); out 120 WU at 2 WU/tick, then curves back homing on the thrower at the same speed; hits on the way out and back, once per target per throw; doesn't stop on hit; despawns on reaching the thrower; push along current travel direction (a return hit pulls toward the thrower); spinning banana art.

## Warlock Sage final calls and corrections (2026-10-15). Supersede call 9 where they differ.
- Correction 1: Coconut push direction = from the missile's position toward the target's centre (not travel direction).
- Correction 2: Bananarang: the once-per-target rule is removed. On a hit it bounces off at 0.78 WU/tick and goes straight into its return.
- Correction 3: /mass_factor stays on every hit.
- Knockback: base_knockback is in WU/tick at 0 DP. Coconut 1.10, Bananarang 1.05, Lightning 1.05 (before velocity reduction). Knockback friction is 0.978 per tick. Teleport pushes no one.
- Lightning: instant line from the caster; hits the nearest monkey within a 9.4 WU wide strip (±4.7); range 51 WU; cooldown 990 ticks; damage 7 (−7 HP, +7 DP); base 1.05; push factor = 95/(100+11.5×v_away) when the target is moving away from the caster (v_away in WU/tick), else 0.95.
- Teleport: range 72 WU, cooldown 960 ticks, no cast delay. Clears move velocity. Existing knockback is kept if under 0.63 WU/tick, otherwise ×0.8 with a floor of 0.63. No legality check: the target is clamped to max range along the aim. Landing on water no longer eliminates (health update): the monkey takes normal water drain. Overlaps get pushed apart by collision and don't count as a hit.
- Bananarang: hit radius 3.6 WU + the monkey radius. Out speed 2.34 WU/tick forward and 0.47 sideways, decelerating along a parabola. The turn point is the aim distance clamped to 28-75 WU. The return mirrors the outbound curve, then homes at 1.56 WU/tick. Caught within 7 WU. If the thrower is eliminated, it flies straight for 90 ticks, still able to hit, then despawns. Replaces "out 120 WU at 2 WU/tick".
- Tick order: 1 inputs (Teleport, then Lightning), 2 monkey movement and friction, 3 projectiles move, 4 hits resolve, 5 push applied, 6 water/out-of-bounds check.
- Coconut (final for Gate 2): speed 1.56 WU/tick, range 94 WU, hit radius 2.3 WU + the monkey radius, cooldown 288, damage 7 (−7 HP, +7 DP) (replaces 2.5 WU/tick and 155 WU).
- The builder-proposal conflicts are agreed as written.

## In / Out changes (dated 2026-10-15; replaces the ability lines of the binding cut's In/Out)
- Gate 2 In: Coconut (LMB / RT) and Bananarang (RMB / LT) only. Replaces "Seed Bolt, Swipe, Leaf Shield, Wand Burst with the brief's stats" and "shield priority".
- Gate 3 In: adds Lightning (E / RB, server-side instant hit) and Teleport (R / LB, server-authoritative position set).
- Out (Gate 4+): Seed Bolt, Wooden Sword Swipe, Wand Burst, Leaf Shield, Vine Dash, Fizz Flask (the whole old kit), plus every other Warlock spell (Meteor, Splitter, Thrust, Swap, Homing, Gravity, Link, Shield, Wind Walk/invisibility, Time Shift, Mirror, etc.), the shop, spell picks and upgrades (Coconut 12.5, Bananarang 11.8 / 492 ticks are Gate 4+ values, not built now), and HP regen.
- Reserved, bound to nothing through Gate 3: Q, F, C, Space; gamepad face buttons. In Gate 2, E/R and RB/LB are also unbound.

## Defaults (YAML; adds to or overrides the binding cut and Amendment A)
```yaml
kit_fixed_through_gate: 3
controls:
  kbm: {move: WASD, aim: mouse, coconut: LMB, bananarang: RMB, lightning: E, teleport: R, reserved: [Q, F, C, Space]}
  gamepad: {move: left_stick, aim: right_stick, coconut: RT, bananarang: LT, lightning: RB, teleport: LB, reserved: face_buttons}
knockback: {units: wu_per_tick, friction_per_tick: 0.978, formula: "base_knockback * (1 + dp/100) / target.mass_factor", mass_factor_on_every_hit: true}
abilities:
  coconut:    {gate: 2, cooldown_ticks: 288, damage: 7, speed_wu_per_tick: 1.56, range_wu: 94, hit_radius_wu: "2.3 + monkey_radius", stops_on_first_monkey: true, push_dir: missile_pos_to_target_centre, base_knockback: 1.10}
  bananarang: {gate: 2, cooldown_ticks: 960, damage: 7, hit_radius_wu: "3.6 + monkey_radius", out: {forward_wu_per_tick: 2.34, sideways_wu_per_tick: 0.47, decel: parabola, turn_point_wu: "clamp(aim_distance, 28, 75)"}, return: {path: mirror_outbound, then_home_wu_per_tick: 1.56}, catch_radius_wu: 7, on_hit: {bounce_wu_per_tick: 0.78, then: return}, once_per_target: false, push_dir: current_travel_direction, base_knockback: 1.05, thrower_eliminated: {fly_straight_ticks: 90, can_hit: true, then: despawn}}
  lightning:  {gate: 3, resolution: server_side_instant_hit, shape: line_from_caster, strip_width_wu: 9.4, target: nearest_monkey_in_strip, range_wu: 51, cooldown_ticks: 990, damage: 7, base_knockback: 1.05, push_factor: "v_away > 0 ? 95/(100 + 11.5*v_away) : 0.95"}
  teleport:   {gate: 3, resolution: server_authoritative_position_set, range_wu: 72, cooldown_ticks: 960, cast_delay_ticks: 0, target: clamp_to_max_range_along_aim, legality_check: none, water_landing: normal_water_drain, overlap: collision_separates_no_hit, pushes: none, clears_move_velocity: true, knockback_carry: "k < 0.63 ? k : max(0.63, 0.8*k)"}
tick_order: [inputs (teleport then lightning), monkey_movement_and_friction, projectiles_move, hits_resolve, push_applied, water_out_of_bounds_check]
damage_model: {hp_start: 100, regen: none, spell_damage: {coconut: 7, bananarang: 7, lightning: 7}, on_damage: [hp_minus_damage, dp_plus_damage], water: hp_only_no_dp, dp_start: 0, dp_cap: none, storage: integer_milli_hp, dp_reset: each_round, death: hp_lte_0, hud: [own_hp, own_dp_small_number]}   # replaces impact%
deferred_gate4_plus: [shop, picks, upgrades, wind_walk, shield, meteor, splitter, thrust, swap, homing, gravity, link, time_shift, mirror]
```

## Superseded ACs (old → new)

### G2-AC2 (Seed Bolt → Coconut)
- OLD: "Seed Bolt: "projectile 195 px/s, 155 px range, radius 3", "push 105, swept collision", CD 1.3s, with no tunneling through a radius-7 target."
- NEW: Coconut: cooldown 288 ticks [4.8s]; speed 1.56 WU/tick [93.6 WU/s]; range 94 WU [about 60 ticks of flight], then despawns; hit radius 2.3 WU + the monkey radius (2.3 + 7 = 9.3 WU centre distance), swept, no tunneling; damage 7 (−7 HP, +7 DP); base_knockback 1.10. Proof: fixture/test id (cooldown 287 rejected / 288 accepted; position after 1 and 60 ticks; despawn at 94 WU; hit at 9.3 / miss at 9.31). Resolved 2026-10-15 by Warlock Sage (B9).

### G2-AC3 (Swipe → Bananarang)
- OLD: "Swipe: "110° arc, 27 px reach, once per target", "push 125", CD 2.4s."
- NEW: Bananarang: cooldown 960 ticks [16s]. Out-leg velocity starts at 2.34 WU/tick forward and 0.47 WU/tick sideways, decelerating along a parabola to a turn point at the aim distance clamped to 28-75 WU. The return mirrors the outbound curve, then homes on the thrower at 1.56 WU/tick. Caught (despawns) within 7 WU of the thrower. Damage 7 (−7 HP, +7 DP); base_knockback 1.05; hit radius 3.6 WU + the monkey radius. Proof: fixture/test id (turn point at aim 10 → 28, at 50 → 50, at 100 → 75; mirror symmetry; home speed 1.56; caught at 7.0 and not at 7.01) plus video/recording. Resolved 2026-10-15 by Warlock Sage (B4, B5).

### G2-AC4 (Wand Burst)
- OLD: "Wand Burst: "65° cone, 52 px", "push 165", CD 7s."
- NEW: REMOVED. Wand Burst is not in the Warlock kit and is Out. Space is reserved and does nothing. Proof: fixture/test id (Space and face buttons produce no cast and no log entry).

### G2-AC5 (Leaf Shield)
- OLD: "Leaf Shield blocks "the next hostile hit (impact and push) or lasts 1.1s; can move but can't cast", CD 10s. …"
- NEW: REMOVED. There are no shields in Gates 2-3 (Warlock Shield is Gate 4+). Q is reserved and does nothing. "Shields don't stop water" no longer applies. Proof: fixture/test id (Q produces no cast).

### G2-AC6 (cooldown rejection)
- OLD: "Casting during cooldown is rejected with no effect and no CD reset."
- NEW: Casting Coconut within 288 ticks or Bananarang within 960 ticks of its last cast is rejected with no effect and no cooldown reset. The two cooldowns are independent. Proof: fixture/test id.

### G2-AC7 (impact gain → damage and DP)
- OLD: "… gains +10 per unblocked hostile hit (default; per-ability override only if set in AbilityData JSON), caps at 100, and never decays."
- NEW (health update): Impact% is replaced by damage points (DP). Each spell hit deals its AbilityData damage: Coconut 7, Bananarang 7 (Lightning 7, Gate 3). A hit lowers the target's HP by the damage and adds the same amount to its DP. DP starts at 0, resets at round start, and never decays. Water lowers HP but adds no DP. Any damage that brings HP to 0 or below eliminates the monkey (Resolved, OQ-B11). No +10 default remains. DP has no cap; the binding cap of 100 is removed (Resolved, OQ-B10). Proof: fixture/test id (hit: 100/0 → 93/7 → 86/14; water 100 ticks: HP −15, DP unchanged; DP 98 + 7 = 105, not 100; reset to 100/0; 15th hit eliminates at −5).

### G2-AC8 (push)
- OLD: "… push = base_knockback × (1 + impact/100) / target.mass_factor, directed away from the attack origin … Example: Burst (base 165) on a target at 90 → impact 100 → push 330 at mass_factor 1.0 …"
- NEW: DP = DP + damage (no cap), then push (WU/tick) = base_knockback × (1 + DP/100) / target.mass_factor, applied on every hit, then multiplied by 0.978 each tick (knockback friction; replaces 420 WU/s² deceleration). Movement still works. base_knockback: Coconut 1.10, Bananarang 1.05 (Lightning 1.05 in G3-AC12; Teleport none). Direction: Coconut from the missile's position toward the target's centre; Bananarang along its current travel direction (out-leg away, return-leg toward the thrower). Example: Coconut on a target at DP 90 → DP 97 → 1.10 × 1.97 = 2.167 WU/tick at mass 1.0, then 2.119 the next tick. Proof: fixture/test id (magnitudes, friction decay, mass 1.5 → ÷1.5, direction vectors, DP 133 → 1.10 × 2.33 = 2.563 with no cap). Resolved 2026-10-15 by Warlock Sage (B1, corrections 1 and 3).

### G2-AC9 (tick order)
- OLD: "… arena radius → inputs → shields and dashes → move → create attacks → projectiles and hits → water → eliminations and round end."
- NEW: Per-tick order: arena radius step (binding cut, unchanged) → 1 inputs (Teleport, then Lightning, from Gate 3; casts created) → 2 monkey movement and friction → 3 projectiles move → 4 hits resolve → 5 push applied (damage applied with the hit) → 6 water/out-of-bounds check (0.15 HP drain) → 0 HP eliminations and round end. Proof: commit SHA plus a per-tick phase log. Resolved 2026-10-15 by Warlock Sage (B6).

### G2-AC10 (shield priority / once per attack)
- OLD: "Same-tick hits on a shield resolve in attack-ID order, and the shield blocks only the first. Each attack instance hits a given player at most once."
- NEW: Coconut stops and despawns on its first monkey hit. Bananarang has no once-per-target rule: on a hit it bounces off at 0.78 WU/tick and goes straight into its return, and it can hit again. Same-tick hits on one monkey resolve in attack-ID order. Shield priority is removed. Proof: fixture/test ids. Resolved 2026-10-15 by Warlock Sage (correction 2).

### G2-AC12 (round reset)
- OLD: "… A round end resets positions, impact, cooldowns, shields, and the arena. …"
- NEW: Same text without "shields", with "impact" replaced by HP and DP: each round starts at 100 HP and DP 0. A same-tick final elimination is now final monkeys reaching 0 HP on the same tick (draw, no point). A round end also despawns all in-flight Coconuts and Bananarangs. Proof: fixture/test id (win, same-tick 0 HP draw, HP/DP reset, match-end) plus video/recording of a full match.

### G2-AC13 (kill credit)
- OLD: "… Proof: fixture/test id (179/180/181-tick cases plus a shield-blocked case)."
- NEW (health update): Kill credit (stat only) for a 0 HP elimination from spell damage goes to the hitter. For a death in water, credit goes to the latest opponent hit that landed either within the 180 ticks before its most recent water entry or while it was in the water; the latest hit wins. If none, it is a self-elimination (Resolved, OQ-B12). Proof: fixture/test id (hit 179/180/181 ticks before entry, death ~667 ticks later still credited at 180, not at 181; exit and re-entry measured from the new entry; a hit while in water overrides an earlier pre-entry hit; fixture/test id (179/180/181-tick cases plus a Bananarang return-leg pull credited to the thrower, and a hit from an orphaned Bananarang after its thrower was eliminated, crediting that thrower). The shield-blocked case is removed.

### G2-AC15 (match log)
- OLD: "… casts, knockbacks, eliminations, and impact values."
- NEW: Same, with "impact values" replaced by HP and DP values per damage event, water entry/exit ticks, and cause of elimination (spell, water). Proof: log or API JSON sample.

### G2-AC17 (Art effects)
- OLD: "Placeholder effects for Bolt, Swipe, Burst, Shield, hit/knockback, and splash …"
- NEW: Placeholder effects for Coconut (thrown coconut plus impact) and Bananarang (spinning banana, readable on both out and return legs), plus hit/knockback and splash. They're distinct by shape and animation, not just color, aim effects cover 8 directions, and they read in grayscale at 1080p. Proof: screenshot (grayscale) plus video/recording plus commit SHA with asset register entries.

### G2-AC20 (projectile range; Amendment A text, or new if A isn't approved)
- OLD (Amendment A): "Every projectile has its finite brief range (Bolt 155 WU) and despawns at it. …"
- NEW: Every projectile has a finite life. Coconut despawns at 94 WU of travel or on its first monkey hit. Bananarang despawns when caught within 7 WU of the thrower, at round end, or, if the thrower is eliminated, after flying straight for 90 ticks (it can still hit during those ticks). Nothing travels forever. Proof: fixture/test id (each despawn path). Resolved 2026-10-15 by Warlock Sage (B5, B7, B9).

### G3-AC7 (hard-snap list)
- OLD: "… Hard snaps happen only for spawn, elimination, or round reset. …"
- NEW: Same, with a server-confirmed Teleport added to the allowed hard snaps. Teleport snaps (instant, no cast delay) are excluded from the correction p95/max statistics but logged. Proof: log or API JSON (correction histogram plus per-event log tagging teleport snaps).

## New ACs
- G2-AC21 (controls, Gate 2): KB+M: LMB casts Coconut, and RMB casts Bananarang toward the mouse aim. Gamepad: RT casts Coconut, and LT casts Bananarang toward the right-stick aim, with the left stick moving. In Gate 2, E, R, Q, F, C, Space, RB, LB, and face buttons produce no cast. Proof: fixture/test id (input map) plus video/recording with P1 on KB+M and P2 on gamepad.
- G2-AC22 (Coconut hit rule): Coconut stops and despawns on the first monkey within 2.3 WU + the monkey radius, and never hits the thrower. Push direction = normalized (target centre − missile position) at the hit tick, not travel direction. Proof: fixture/test id (two monkeys in line: only the first is hit; off-centre graze pushes along missile→centre). Resolved 2026-10-15 by Warlock Sage (correction 1).
- G2-AC23 (Bananarang hit rule): A hit within 3.6 WU + the monkey radius applies damage 7 (−7 HP, +7 DP) and push 1.05 base along the Bananarang's current travel direction (return-leg hits pull toward the thrower). Then the Bananarang bounces off at 0.78 WU/tick and goes straight into its return. There's no once-per-target rule, so the same monkey can be hit again on the return. It doesn't hit the thrower. Proof: fixture/test id (bounce speed 0.78 and immediate return; same target hit out and back = 2 hits; return-leg vector toward the thrower). Resolved 2026-10-15 by Warlock Sage (correction 2, B4).
- G3-AC12 (Lightning, server authority): Lightning (E / RB) is a server-side instant hit. It's a line from the caster with range 51 WU that hits the nearest monkey within a 9.4 WU wide strip (±4.7), with damage 7 (−7 HP, +7 DP) and base_knockback 1.05 × push factor, where the factor is 95/(100 + 11.5 × v_away) if the target is moving away from the caster (v_away in WU/tick), else 0.95. Cooldown 990 ticks. The client sends only a numbered cast request, and the server alone decides the target and applies damage, DP and push exactly once per cast under both profiles. A replayed ID gives 0 extra hits, and a client-claimed hit is ignored. Proof: fixture/test id (strip edge 4.7 hit / 4.71 miss; range 51 / 51.01; nearest-of-two; factor at v_away 0, 1.0 → 95/111.5 = 0.852; cooldown 989/990) plus server log (cast id → 1 hit) under both profiles. Resolved 2026-10-15 by Warlock Sage (B1, B2).
- G3-AC13 (Teleport, server authority): Teleport (R / LB): range 72 WU, cooldown 960 ticks, no cast delay. The server sets the position to the aim target clamped to 72 WU along the aim, with no other legality check. It clears move velocity. Knockback k is kept if k < 0.63 WU/tick, else becomes max(0.63, 0.8 × k). Landing on water no longer eliminates (health update): the monkey takes normal water drain. Overlaps with monkeys are separated by collision and are not a hit (no damage, no DP, no credit), and Teleport pushes no one. Exactly once per numbered request, with a hard snap allowed on clients. A forged or duplicate request produces no extra move. Proof: fixture/test id (clamp at 100 → 72; k 0.5 → 0.5, 1.0 → 0.8, 0.7 → 0.63; water landing: no elimination, 0.15 HP drain per tick; overlap → no hit) plus server and client logs. Resolved 2026-10-15 by Warlock Sage (B3, B8).
- G2-AC24 (HUD DP, health update): The HUD shows the own HP and, next to it, DP as a small number ("how far will I fly"), updated on the tick of each hit and reset to 0 at round start. Proof: screenshot (0 DP, after 2 hits = 14) plus video/recording.
- G3-AC14 (controls, Gate 3): adds E/RB = Lightning and R/LB = Teleport. Q, F, C, Space, and face buttons are still unbound. Proof: fixture/test id (input map) plus video/recording on both devices.
- G3-AC15 (Gate 3 exclusions): no Link, Gravity, Time Shift, Swap, Mirror, Wind Walk, or any other Warlock spell besides Coconut, Bananarang, Lightning, and Teleport exists in AbilityData or code paths reachable in the build. Proof: commit SHA plus fixture/test id (ability registry lists exactly 4).
- G3-AC17 (HP/DP server authority, health update): The server alone computes HP, DP, water drain and 0 HP eliminations, and replicates identical HP/DP to both clients under both network profiles. Client-sent HP or DP is ignored. Proof: fixture/test id plus server and client logs (HP/DP per tick match).
- G3-AC16 (Art): Placeholder effects for Lightning (instant line strike, about 9.4 WU wide, readable in grayscale) and Teleport (depart and arrive marks at both positions), distinct by shape. Proof: screenshot (grayscale) plus video/recording plus commit SHA with asset register entries.

## AC counts if approved
- Gate 1: unchanged (11 binding; 16 if Amendment A is approved).
- Gate 2: 22. Starting from 19 binding: −2 (AC4 and AC5 removed), +G2-AC20 (new if A isn't approved, otherwise superseded), +4 new (AC21-24) = 22. With A approved, 20 − 2 + 4 = 22.
- Gate 3: 17 (11 + 6 new: AC12-17).

## Art handoff (Role Art: Game Art Director). Placeholder, locked palette.
- Coconut: small thrown coconut sprite (hit radius 2.3 WU, so the sprite should read at that scale), impact burst, readable in grayscale at 1080p.
- Bananarang: spinning banana sprite (as Warlock Sage specified), readable along the curved parabolic out path, the mirrored return, and the hit-bounce. An optional trail makes the return direction readable.
- Lightning (Gate 3): instant line strike from caster to target (51 WU max, 9.4 WU strip), distinct by shape (not just color).
- Teleport (Gate 3): depart mark and arrive mark, distinct by shape.
- Remove or retire placeholder effects for Bolt, Swipe, Burst, and Shield from the active build (keep them in the register as unused).
- Each asset goes in ASSET_REGISTER.md with origin, rights, and sha256. Proof per G2-AC17 / G3-AC16.

## Eng and QA notes
- Eng (loops plus the Canopy Clash builder bot): implement through AbilityData JSON. Remove the old kit from the active registry. All numbers are final per Warlock Sage. Knockback is in WU/tick with friction 0.978/tick.
- QA (QA bot): re-test all superseded Gate 2 ACs against Amendment B text. Gate 2 has no QA passes yet, so nothing is invalidated. Gate 1 ACs are unaffected.

## Open questions (health update): all resolved
- OQ-B10: Resolved 2026-10-15 by Warlock Sage. DP has no cap; the cap of 100 is removed. → G2-AC7, G2-AC8, YAML.
- OQ-B11: Resolved 2026-10-15 by Warlock Sage. Any damage that brings HP to 0 kills. → G2-AC7.
- OQ-B12: Resolved 2026-10-15 by Warlock Sage. Count back 180 ticks from the most recent water entry; hits while in water also count; latest hit wins. → G2-AC13.

## Superseded in the binding cut by the health update (binding cut not edited)
- Defaults `impact: {…, default_gain_per_unblocked_hit: 10, cap: 100, affects: knockback_only}` (cap removed for DP).
- G2-AC5 "Shields don't stop water elimination", G2-AC7, G2-AC8 (impact wording), G2-AC12, G2-AC13, G2-AC15, OQ-8 and OQ-11 (impact in the formula; now DP).
- Conflicts-with-brief lines on impact ("Now it's a +10 default").

## Earlier open questions: all resolved
- OQ-B1: Resolved 2026-10-15 by Warlock Sage. base_knockback (WU/tick at 0 DP): Coconut 1.10, Bananarang 1.05, Lightning 1.05 (before velocity reduction). Friction 0.978/tick. Teleport pushes no one. → G2-AC8, G2-AC23, G3-AC12, G3-AC13.
- OQ-B2: Resolved 2026-10-15 by Warlock Sage. Lightning: line from the caster, nearest monkey in a 9.4 WU strip (±4.7), range 51 WU, cooldown 990, damage 7 (−7 HP, +7 DP), base 1.05, factor 95/(100+11.5×v_away) when moving away, else 0.95. → G3-AC12.
- OQ-B3: Resolved 2026-10-15 by Warlock Sage. Teleport: range 72 WU, cooldown 960, no cast delay, clears move velocity, knockback kept under 0.63, else ×0.8 with a floor of 0.63. → G3-AC13.
- OQ-B4: Resolved 2026-10-15 by Warlock Sage. Bananarang hit radius 3.6 WU + the monkey radius. → G2-AC3, G2-AC23.
- OQ-B5: Resolved 2026-10-15 by Warlock Sage. Out 2.34 forward / 0.47 sideways WU/tick on a decelerating parabola, turn point = aim distance clamped to 28-75 WU, mirrored return, then homing at 1.56 WU/tick, caught within 7 WU. Replaces "out 120 WU at 2 WU/tick". → G2-AC3, G2-AC20.
- OQ-B6: Resolved 2026-10-15 by Warlock Sage. Tick order: inputs (Teleport, then Lightning) → movement and friction → projectiles move → hits resolve → push applied → water/out-of-bounds. → G2-AC9.
- OQ-B7: Resolved 2026-10-15 by Warlock Sage. If the thrower is eliminated, the Bananarang flies straight for 90 ticks, can still hit, then despawns. → G2-AC20, G2-AC13.
- OQ-B8: Resolved 2026-10-15 by Warlock Sage. No legality check: the target is clamped to max range along the aim, a water landing eliminates (superseded by the health update: normal water drain), and overlaps are separated by collision with no hit. → G3-AC13.
- OQ-B9: Resolved 2026-10-15 by Warlock Sage. Coconut final for Gate 2: 1.56 WU/tick, range 94 WU, hit radius 2.3 WU + the monkey radius, cooldown 288, damage 7 (−7 HP, +7 DP). → G2-AC2, G2-AC22.

## Conflicts
With the brief:
- The brief's six actions and table (Seed Bolt 195 px/s CD 1.3s, Swipe, Leaf Shield, Vine Dash, Fizz Flask, Wand Burst; LMB/RMB/Q/E/R/Space) are replaced by the Warlock kit. Coconut is 93.6 WU/s, 94 WU range, and CD 4.8s against Bolt's 195 px/s, 155 range, and 1.3s. The brief's "Ask before changing scoring, controls, or scope" is satisfied by the owner's 9:10 PM scope change, but the change still needs this cut's approval.
- The brief's automated test list includes "shield priority", which has no subject in Gates 2-3.
- Brief props ("sword for swipe, shield, flask, wand") and outfits were designed around the old kit. Coconut and Bananarang have no matching prop. "Lightning" and "Teleport" keep magic names in a jungle theme (proposal C8). Art may want rename or reskin input.
- The brief's Gate 4 list (Dash, Flask) becomes "everything else in the Warlock kit plus the shop".
- Fairness: same fixed kit for everyone, so no conflict through Gate 3. Gate 4+ picks and Wind Walk will reopen it (proposal C5).

With the binding cut:
- G2-AC8's "directed away from the attack origin" becomes per-ability: Coconut from the missile toward the target centre, Bananarang along travel direction (the return pull is the opposite of the old rule). The "decelerating at 420 WU/s²" rule is replaced by friction 0.978/tick, and push becomes a WU/tick velocity.
- G2-AC9: Warlock Sage's 6-step order doesn't mention the arena-radius step. The binding cut's "arena radius" first is kept ahead of step 1, unchanged.
- G2-AC10's "each attack instance hits a given player at most once" no longer holds for Bananarang (no once-per-target rule).
- G2-AC7's default +10 and impact% are replaced by damage/DP (7 per spell).
- G3-AC7's hard-snap list gains Teleport.
- The binding G2-AC16 is AbilityData JSON, not an art effect (the only Gate 2 art AC is G2-AC17), so G2-AC16 is unchanged here.

With Amendment A (DRAFT, pending):
- A's G2-AC20 ("finite brief range (Bolt 155 WU)", kept by Warlock Sage in A's OQ-A4) is superseded by B's G2-AC20 (Coconut 94 WU). If A is approved first, B's version replaces it. If A isn't approved, B adds G2-AC20 as a new AC.
- A's G1-AC13 moving dummy is unaffected, and A's projectile/brief-range wording referencing "Bolt" becomes Coconut.
- A and B are independent otherwise. Recommended approval order: A, then B.

With the builder proposal (proposals/ability-reskin.md). All agreed as written by Warlock Sage, 2026-10-15:
- The proposal names "Banana". The owner says "Bananarang". This cut uses Bananarang.
- The proposal's recommended minimal option (keep Seed Bolt stats 195 px/s / CD 1.3s and the old four abilities; leave Banana, Lightning, and Teleport for later) is rejected by the owner's "full warlock kit" and Warlock Sage's calls 7-9.
- The proposal keeps Swipe (no Warlock counterpart). Amendment B drops it.
- The proposal lists Lightning damage "7 → 13.4" and velocity-reduced knockback. Warlock Sage's final call adopts damage 7 (−7 HP, +7 DP) (Gate 4 upgrades out of scope) and a velocity-reduction factor (see G3-AC12).
- The proposal's slot letters (G D E R T Y C F S) are replaced by Warlock Sage's control map (call 5).
- The proposal's suggestion to keep ids (`seed_bolt`) with a display_name doesn't fit: these are new abilities with new stats, not renames. Eng should give them new ids.

Source traceability (warlock-kb/spells.md):
- Lightning source: 95/(100−0.6·v·d) with d = the directional cosine, in Warlock units. Warlock Sage's call is 95/(100+11.5×v_away) in WU/tick. The coefficient differs by unit scaling, and the cosine is folded into v_away. Warlock Sage's value governs.
