**STATUS: BINDING — approved by owner 2026-10-15 10:48 PM PT. Approval order A → B → C.**

Decision needed: approve Amendment A (supersedes the listed ACs of the binding cut)

# Canopy Clash — Amendment A to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-15
- Status: BINDING. Approved by the owner 2026-10-15 10:48 PM PT.
- Source: Warlock Sage (owner-granted design authority), based on the owner's 9s clip of the build at fe5c489.
- Health update (2026-10-15, owner: "lets fix the instant death to water, and get the health bar up and rolling"; calls by Warlock Sage, Game Design Lead): water drains HP instead of killing on entry, and every monkey has a 100 HP health bar. Placed in Gate 1 because water is a Gate 1 system (see "Gate placement").
- Effect when approved: the ACs listed under "Superseded ACs" are replaced by the new text below. New ACs are added. All other ACs, rules, unlock order, In/Out, and handoffs of the binding cut stay as they are. Rules 1-6 of the binding cut apply (no soft pass, no scope creep through chat, success is not PR count).

## Changes (Warlock Sage)
1. Terrain: the platform itself shrinks. Planks break off in rings of 1 tile = 12 WU and water fills in behind. There's no separate red line over a static floor; the visible edge is the lethal edge. The outer ring telegraphs (flash or creak) for about 1s before dropping. Lethality still comes from the server radius.
2. Start radius = (9 + floor(sqrt(players))) × 12 WU (2p = 120, 4p = 132). Cap 8 players, so the max start radius is 132 (C4). The spawn ring is half the start radius (60 for 2p, 66 for 4p), keeping the existing obstruction rule with ±5 WU.
3. Shrink: one rule replaces the 136 → 50 → 14-by-90s timeline and the 3.5 WU final steps. The radius shrinks 12 WU per step, with interval_ticks = round_half_up(240 × sqrt(alive)) (4s base), recomputed each step, down to round end. No timeout. The draw rule becomes: final monkeys that reach 0 HP on the same tick draw.
4. (Health update, supersedes the earlier "water stays instant death") Water drains 0.15 HP per tick (9 HP/s), no slow, no grace period, and a monkey can walk back out. Death at 0 HP (about 667 ticks, ~11s, from 100 HP). Every monkey has 100 HP, no regen, full HP at each round start. A health bar sits above every monkey (green → yellow → red), and the own HP shows on the HUD. In water: splash, steam/flail tint, HP bar pulses red. At radius 0 everyone burns at 9 HP/s until one is left.
5. The camera stays a static full-arena view.
6. Projectiles have a finite range and despawn at it (Bolt 155 WU, per the brief). No infinite travel. The 1.5 × start radius rule is dropped (OQ-A4).
7. Gate 1 testing needs a moving second monkey (a deterministic moving dummy or a second player) so hits and knockback can be checked.

## Defaults (YAML, replaces the matching keys of the binding cut; others unchanged)
```yaml
arena:
  start_radius_wu: "(9 + floor(sqrt(players))) * 12"   # 2p=120, 4p=132, 8p=132 (max)
  max_players: 8
  ring_width_wu: 12                                     # 1 tile
  edge: visible_platform_edge_is_lethal_edge            # no separate danger line
  telegraph: {kind: flash_or_creak, ticks_before_drop: 60, flash_ticks: 60, art: [edge_light, fx_white]}
  render: {tile_art: "16x16 texture only", cut: shader_or_mask_from_server_radius, ring_seams_every_wu: 12}
  camera: static_full_arena
spawn: {ring_radius_wu: "start_radius_wu / 2", max_radius_adjustment_wu: 5}   # 2p=60 (55-65), 4p=66 (61-71)
shrink:                                                 # replaces final_shrink
  step_wu: 12
  interval_ticks: "round_half_up(240 * sqrt(monkeys_alive))"   # 2p=339, 4p=480, 8p=679
  initial_hold_ticks: 0
  first_step: one_interval_after_round_start
  final_radius_wu: 0   # everyone is in water and burns at 9 HP/s; last alive wins
  recomputed: each_step
  authority: server
  until: round_end
  timeout: none
  same_tick_final_elimination: draw_no_point   # final monkeys reaching 0 HP on the same tick
water: {in_water: "dist + 7 > safe_radius", hp_drain_per_tick: 0.15, slow: none, grace_ticks: 0, can_exit: true, adds_dp: false, drain_on_entry_tick: true}   # replaces instant elimination
health: {storage: integer_milli_hp, max_milli_hp: 100000, water_drain_milli_hp_per_tick: 150, max_hp: 100, regen: none, reset: full_each_round, death: hp_lte_0, bar: {above_every_monkey: true, visible_to: all, colors: {green: "hp > 60", yellow: "30 < hp <= 60", red: "hp <= 30"}, water_pulse: red}, hud: own_hp}
projectile_range: finite_brief_range_then_despawn   # Seed Bolt 155 WU
gate1_test_opponent: deterministic_moving_dummy_or_second_player
```
Worked numbers: 240 × √2 = 339.41, so 2 alive = 339 ticks. 240 × √4 = 480, so 4 alive = 480 ticks. 240 × √3 = 415.69, so 3 alive = 416 ticks. 240 × √8 = 678.82, so 8 alive = 679 ticks.

## Superseded ACs (old → new)

### G1-AC6 (shrink)
- OLD: "Safe radius is 136 at t=0, 10, and 20s, 93 at 47.5s, 50 at 75s, 32 at 82.5s, and 14 at 90s (linear between). After 90s it steps 14 → 10.5 → 7 → 3.5 → 0 in 4 discrete 3.5 WU steps. … interval_ticks = round_half_up(600 * sqrt(alive)), so 2 alive = 849 ticks and 4 alive = 1200 ticks …"
- NEW: The start radius is (9 + floor(sqrt(players))) × 12 WU: 2p = 120, 4p = 132, 8p = 132 (cap 8 players, max 132). The server shrinks the radius in 12 WU steps (2p: 120 → 108 → 96 → …), with interval_ticks = round_half_up(240 × sqrt(alive)) recomputed at each step: 2 alive = 339, 3 alive = 416, 4 alive = 480, 8 alive = 679. There's no initial hold: the first step fires one interval after round start (2p at tick 339, 8p at tick 679). An elimination between steps changes only the next interval. Steps continue until round end. The final step reaches radius 0. There's no timeout and no 136/50/14 timeline or 3.5 WU step anywhere in code or data. Proof: fixture/test id plus server log of step ticks, radii, and alive counts (2p and 4p).

### G1-AC7 (water)
- OLD: "Water is lethal. On the tick where dist + 7 > safe_radius (center (320,180)), the player is eliminated. dist+7 == radius means safe. …"
- NEW: Same rule, applied to the Amendment A radius. A player is eliminated on the tick where dist + 7 > safe_radius (center (320,180)), and dist + 7 == safe_radius means safe. Test cases: 2p start (radius 120, so dist 113 is safe and dist 113.01 is eliminated) and right after one 12 WU step. No HP, no exposure, no slowdown, no recovery. Proof: fixture/test id plus a per-tick log.

### G1-AC7 (water), health update supersedes the NEW text above
- NEW (health update): A monkey is in water on the tick where dist + 7 > safe_radius (dist + 7 == safe_radius is safe). Each tick in water, including the entry tick, it loses 0.15 HP (9 HP/s). No slow, no grace period, and it can walk back out (drain stops on the first tick it is not in water; HP does not come back). It is eliminated on the tick its HP reaches 0 or below: HP is stored in thousandths (100 HP = 100000) and water drains 150 per tick, so from 100 HP death lands on the 667th consecutive water tick (666 × 150 = 99900, 667 × 150 = 100050). Resolved 2026-10-15 by Warlock Sage (OQ-A7). Water adds no DP. Instant elimination on entry is removed. Proof: fixture/test id (2p start radius 120: dist 113 takes 0 drain, dist 113.01 takes 0.15; 667-tick death from 100; walk-out after 100 ticks leaves 85 HP and no further drain; move speed in and out of water identical) plus per-tick log.

### G1-AC8 (edge visual)
- OLD: "The danger ring is drawn from the rules radius, within one render frame from t=0 until round end …"
- NEW: There's no separate danger line or ring overlay. The visible platform edge is the lethal edge: planks drop in 12 WU rings, and water fills in behind. Within one render frame of each server step, the visible outer edge sits at the server radius: the platform is visible inside it and water outside it. Lethality comes only from the server radius, never from tile or sprite bounds. Proof: video/recording through round end plus a log of server radius vs rendered edge radius per step plus screenshot showing no overlay line.

### G1-AC10 (owner sign-off)
- OLD: "Owner sign-off: "the boundary is understandable", after a recorded session lasting through the full shrink until round end …"
- NEW: Owner sign-off that "the boundary is understandable" after a recorded session of the Amendment A build (shrinking platform, telegraph, static full-arena camera) through round end, with the G1-AC13 moving opponent present and the G1-AC16 health bars visible. Video only with consent. Proof: video/recording plus written sign-off.

### G1-AC11 (Art tiles)
- OLD: "… 16x16 placeholder platform and water tiles. …"
- NEW: The monkey clauses are unchanged. The 16x16 platform tile art is texture only. A shader or mask driven by the server radius cuts the platform at the current radius and draws ring seams every 12 WU, so rings don't depend on tile seams. The visible cut matches the server radius (see G1-AC8). Includes the Art deliverables listed under "Art handoff (amendment)": the rim strip, the debris sprite, and the crack overlay with the 60-tick flash, all in the locked palette and readable in grayscale. Water fill reuses the existing frames. Proof: screenshot (color and grayscale) of intact, telegraphing, and dropped states plus commit SHA with asset register entries.

### G2-AC11 (spawn)
- OLD: "Spawns sit on a ring of 70 WU from (320,180) … adjusts the radius by at most ±5 WU (65-75). …"
- NEW: Spawns sit on a ring of start_radius / 2 from (320,180): 60 WU for 2p (allowed 55-65) and 66 WU for 4p (allowed 61-71). Points are evenly spaced with a server-seeded rotational offset. For an obstructed point, the game tries another angle first, then adjusts the radius by at most ±5 WU. If no legal position exists, the layout is rejected and never silently expanded. Proof: fixture/test id (2p and 4p, obstructed case, no-legal-position case).

### G2-AC19 (no timeout / termination)
- OLD: "… worst case 90s + 4 × 849 ticks (5400 + 3396 = 8796 ticks, about 146.6s) … no 90s timer exists in code or data."
- NEW: No round timeout. A round ends only when one player remains, or when the final players are eliminated on the same tick (draw, no point). Because the radius keeps shrinking in 12 WU steps until round end, every round terminates. Health update: the draw case is now final monkeys reaching 0 HP on the same tick. Worst case for 2 idle full-HP players at center (2p): 10 steps from 120 with no initial hold, so radius 0 at tick 10 × 339 = 3390 (56.5s), where both enter water (7 > 0) and burn 0.15 HP/tick; both reach 0 HP on their 667th water tick, tick 4056 (67.6s), a same-tick draw. With unequal HP the lower one dies first and the other wins. The round ends in a last survivor or a same-tick draw, never a stall, and no timer exists in code or data. Proof: fixture/test id plus log.

## New ACs
- G1-AC12 (telegraph): Before every 12 WU ring drops, the outer ring telegraphs (flash or creak) for exactly 60 ticks before each drop, starting at a server-scheduled tick (step tick − 60) and readable in grayscale. The drop and lethality happen on the server step tick, never early because of the telegraph. Proof: video/recording plus server log of telegraph-start and step ticks.
- G1-AC13 (moving test opponent): Gate 1 test builds include a second monkey that is a deterministic moving dummy (scripted path, same seed gives the same path) or a second player, so hits and knockback can be checked. It's subject to the same water and shrink rules. Proof: fixture/test id (dummy path determinism over 2 runs) plus video/recording. Gate 1 needs only the moving monkey. Hit and knockback checks stay in Gate 2 (C3).
- G1-AC14 (static camera): The camera is a static full-arena view. The whole start-radius platform (max 132 WU at the 8-player cap, a 264 WU diameter, inside the 640x360 view) is visible at all times, with no pan or zoom. Proof: screenshot at 2p and 8p plus video/recording.
- G1-AC15 (HP pool, health update): Every monkey has 100 HP at round start, with no regen in Gates 1-3. HP is lowered only by damage (Gate 1: water only). At 0 HP or below the monkey is eliminated. Every round start restores 100 HP (and DP = 0 once Amendment B applies). Proof: fixture/test id (start 100; no change over 600 idle ticks after damage; reset to 100 next round; elimination at exactly 0).
- G1-AC16 (health bar and water feedback, health update): A small HP bar above every monkey, visible to all players, green above 60 HP, yellow at 60 HP or below, red at 30 HP or below (Resolved 2026-10-15 by Warlock Sage, OQ-A6); the own HP also shows on the HUD. While a monkey is in water: splash on entry, a steam/flail tint on the monkey, and its bar pulses red; all stop the tick it leaves. Readable in grayscale at 1080p. Proof: screenshot (color and grayscale at 61, 60, 31, 30 HP; in water) plus video/recording of a water entry and walk-out.
- G2-AC20 (projectile expiry): Every projectile has its finite brief range (Bolt 155 WU) and despawns at it. Nothing travels forever. G2-AC2 is unchanged. Proof: fixture/test id (Bolt despawns at 155 WU travel, independent of player count).

AC counts if approved: Gate 1 = 16 (was 11; +G1-AC12-16), Gate 2 = 20 (was 19), Gate 3 = 11 (unchanged). Total 47.

## Gate 1 QA invalidated (qa/run-2026-10-15-gate1.md). Must re-run on the Amendment A build.
- G1-AC6 PASS: invalid (old timeline and 849/1200 intervals).
- G1-AC7 PASS: invalid (trace used start radius 136).
- G1-AC8 PASS: invalid (it verified a ring overlay, which is now removed).
- G1-AC11 PASS: invalid for the tile/edge art clause (re-check the whole AC).
- G1-AC9 PASS: re-run recommended (its evidence ac8_ring_log.txt came from the old build). The test T-G1-AC9 itself stands.
- G1-AC10 was BLOCKED: the session must be recorded on the new build.
- New: G1-AC12, G1-AC13, G1-AC14, G1-AC15, G1-AC16 need first-time QA. G1-AC7 must be tested to the health-update text.
- Still valid: G1-AC1, G1-AC2, G1-AC3, G1-AC4 (G1-AC5 owner-blocked, not affected).
- Gate 2 has no QA yet. G2-AC11, G2-AC19, and G2-AC20 are tested to Amendment A text only. G2-AC2 is not amended.

## Art handoff (amendment). Role Art: Game Art Director. Placeholder, locked palette.
- A ring-seam and broken-plank rim strip for the shader- or mask-cut edge.
- A plank-chunk debris sprite, about 4 frames.
- A crack overlay plus a 60-tick telegraph flash using edge_light/fx_white that reads in grayscale.
- Water fill reuses the existing water frames (no new water art).
- Health update: HP bar above each monkey (green/yellow/red, red pulse), HUD HP readout, splash plus steam/flail tint for monkeys in water. Proof per G1-AC16.
- Each asset goes in ASSET_REGISTER.md with origin, rights, and sha256. Proof per G1-AC11 / G1-AC12.

## Gate placement (health update; confirmed 2026-10-15 by Warlock Sage)
- HP pool, water drain, health bar and water feedback go in Gate 1 (G1-AC7, G1-AC15, G1-AC16), because water is built and tested in Gate 1; keeping instant death there would contradict the owner's request. Spell damage and DP go in Gate 2 (Amendment B).

## Superseded in the binding cut by the health update (binding cut not edited)
- Defaults `water_recovery: not implemented in MVP` (walking out stops the drain; HP still never recovers) and `same_tick_final_elimination` meaning (now same-tick 0 HP).
- Gate 1 In: "Water: lethal on entry … that eliminates them".
- G1-AC7, G2-AC19 (draw case), OQ-6 ("Entering water eliminates"), and "Conflicts with the brief: Water … Now water is lethal on entry".

## Open questions (health update): all resolved
- OQ-A6: Resolved 2026-10-15 by Warlock Sage. Yellow at 60 HP or below, red at 30 HP or below. → G1-AC16, YAML.
- OQ-A7: Resolved 2026-10-15 by Warlock Sage. HP stored in thousandths; water drain 150 per tick; death on the 667th water tick. → G1-AC7, YAML.
- Gate 1 placement of HP, water drain and bar: confirmed 2026-10-15 by Warlock Sage.

## Earlier conflicts and open questions: all resolved
- C1 / OQ-A3: Resolved 2026-10-15 by Game Art Director. Keep the 16x16 tile art as texture only. A server-radius-driven shader or mask cuts the platform at the current radius and draws ring seams every 12 WU. → G1-AC11, Art handoff.
- OQ-A1: Resolved 2026-10-15 by Warlock Sage. The gameplay telegraph is exactly 60 ticks before each drop. → G1-AC12, YAML.
- OQ-A2: Resolved 2026-10-15 by Warlock Sage. No initial hold. The first step fires one interval after round start (2p = 339 ticks, 8p = 679). → G1-AC6, G2-AC19, YAML.
- OQ-A4 / C2: Resolved 2026-10-15 by Warlock Sage. Keep the Bolt's brief range of 155 WU, and the 1.5× rule is dropped. G2-AC20 = finite brief range and despawn. G2-AC2 is unchanged. → G2-AC20, YAML.
- OQ-A5: Resolved 2026-10-15 by Warlock Sage. Confirmed: shrink to 0. (Health update: at radius 0 everyone burns at 9 HP/s; same-tick 0 HP is a draw.) → G1-AC6, G2-AC19, YAML.
- C3: Resolved 2026-10-15 by Warlock Sage. Gate 1 needs only the moving second monkey. Hit and knockback checks stay in Gate 2. → G1-AC13.
- C4: Resolved 2026-10-15 by Warlock Sage. The cap is 8 players and the max start radius is 132. The 9p example is removed. → G1-AC6, G1-AC14, YAML.
- C5 (brief, recorded): the brief's "136 … 14 by 90s" timeline and "jagged tiles" collapse visual are superseded. The server rule stays a circle, and the visual is a radius-driven cut with 12 WU seams.
