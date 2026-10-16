Decision needed: approve Amendment L (Warlock 1.02 controls copied exactly: right-click move, hotkey + reticle casting, S stop, arrow-key/edge-scroll camera; triple-area start map; faster water)

# Canopy Clash — Amendment L to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md)
- Date: 2026-10-16
- Status: BINDING. Owner approved 2026-10-16 1:33 AM PT after Warlock Sage sign-off (order J, K, L).
- Depends on: base cut and Amendments A-I (BINDING). J and K (DRAFT, awaiting owner) are assumed approved first; L's counts build on K (33 / 38 / 24).
- Source: owner override (final), relayed by Warlock Sage (Game Design Lead), plus owner correction 2026-10-16 1:27 AM PT: "copy Warlock exactly" (arrow keys + edge-scroll camera, S = stop; this supersedes the earlier WASD-camera and Space-stop changes). [F] = Warlock 1.02 fact as relayed; [J] = Warlock Sage judgment; [PM] = PM proposal, open until confirmed. proposals/HOLD-AMEND-L-partial.md is superseded and not used.
- L supersedes: B's and E's control lists (KB+M and gamepad), A/G/K camera rules (static full-arena view, 720x405 view, G1-AC3 integer-scaling exception, G1-AC23 as written), J1, G/K start radii, A's shrink interval (240 → 140 base), and every fixture tick derived from them (D sink ticks, J2, K3).
- Rules 1-6 of the binding cut apply. Unlock order unchanged. Units: 60 ticks = 1s, WU, WU/tick; 1 tile = 12 WU; HP in thousandths.

## Owner rules (2026-10-16)
1. Copy Warlock 1.02's standard WC3 input exactly, with no changes (owner correction 1:27 AM PT).
2. Start map at triple the area; water comes in faster; no zoom-out.

## Controls [F: Warlock 1.02 standard WC3 input, copied exactly]
| action | input | note |
|---|---|---|
| Move | right-click ground | walk to that point; a new right-click re-paths. WASD movement removed. |
| Cast | ability hotkey → targeting reticle → left-click a point or a monkey | right-click or Esc backs out of targeting. Mouse clicks alone never cast. |
| Stop / cancel | S | halts the current walk or cancels targeting (Warlock's S) |
| Camera pan | arrow keys, or mouse at the screen edge (edge-scroll) | No zoom, no drag, no snap key. |
| Knockback | — | a knocked-back monkey can't steer until the push ends [F] |
| Off-screen monkeys | — | edge arrows in the monkey's fur colour |

Hotkeys (slot positions [F], ability mapping [J]):
| key | ability | gate | Warlock slot |
|---|---|---|---|
| G | Coconut | 2 | Fireball |
| D | Bananarang | 2 | D (Boomerang) |
| E | Lightning | 3 | [J] Warlock shares D with Boomerang; our kit has both, so Lightning moves to E |
| R | Teleport | 3 | R |
| F | Canopy Slam | 2 | F (class spell, Scourge) |
| S | Stop / cancel | 1 | S |
| T, Y, C | reserved (future shop abilities) | — | Warlock slots |
Key note: S, D, E, F, G and R are all ability or stop keys, so WASD as a block does nothing; W, A, Q, Z, X, V, B, Space and every other unlisted key are unbound (Q-L18). Gamepad bindings are dropped from Gates 1-3 [J]; revisit later.

## Map and shrink [J]
| bracket | Gate 1 | Gates 2-3 | area vs G |
|---|---|---|---|
| 2-3 players | 24 tiles, 288 WU | 21 tiles, 252 WU | 2.94× / 2.61× |
| 4-8 players | 28 tiles, 336 WU | 25 tiles, 300 WU | 3.06× / 3.19× |
Radius = G's radius × √3 rounded to whole tiles (14→24.2→24, 16→27.7→28); Gates 2-3 = round(Gate 1 tiles × √0.8) (21.5→21, 25.0→25). Rings stay 12 WU. interval_ticks = round_half_up(140 × √alive), recomputed each step; 60-tick telegraph; no initial hold. Spawns at R/2, rocks 0.8R, trees 0.35R (C/D layouts unchanged).

## Defaults (YAML; replaces B/E `controls`, G `arena.start_radius_wu` and `camera`, A `interval_ticks`)
```yaml
controls:
  kbm:
    move: {input: RMB_ground, behaviour: walk_to_point, repath: RMB_again}
    cast: {input: hotkey_then_LMB, target: point_or_monkey, back_out: [RMB, Esc], clicks_alone_cast: false}
    stop: S                              # halts walk or cancels targeting
    hotkeys: {coconut: G, bananarang: D, lightning: E, teleport: R, canopy_slam: F, reserved: [T, Y, C]}
    camera: {pan: [arrow_keys, screen_edge], zoom: none, drag: none, snap_key: none}
    unbound: [W, A, Q, Z, X, V, B, Space]   # Q-L18: stay unbound
  gamepad: none                          # dropped from Gates 1-3 [J]
  knockback_steering: blocked_until_push_ends
camera:
  logical_view: [640, 360]               # integer scale only; 720x405 removed
  mode: client_pan                       # client-only, never affects the simulation
  offscreen_monkeys: edge_arrow_fur_colour
  start: centred_on_own_monkey_each_round      # Q-L5
  pan_speed_wu_per_tick: 4                      # arrow keys and edge-scroll (240 WU/s)
  bounds: "start_radius + 24 WU"                # camera centre limit, Q-L5
  edge_scroll_when_unfocused: false             # Q-L6
  offscreen_telegraph_arrow: true               # Q-L14
pathing: {algorithm: grid_a_star, tile_wu: 12, around: obstacles, monkeys_block: false}   # Q-L1
move_order: {walking: active_order_toward_next_waypoint, blocked_walker_keeps_pushing: true, ends: [arrival, S], destination: any_point_clamped_to_map_bounds_water_allowed}   # Q-L2, Q-L4
knockback_order: {suspend: true, steering_locked_until: "push_speed < walk", then: resume_same_destination}   # Q-L3
cast: {target: point, monkey_click: position_at_click_no_homing, stops_walk: true, slam: instant_self_cast, s_cancels_slam_crouch: false, zero_distance_fallback: facing_else_plus_x}   # Q-L7-L9
countdown_input: ignored                      # Q-L17
select_input: [LMB_highlight, LMB_lock_button]  # Q-L15
local_test_p2: scripted_bot_fixed_points_and_cast_schedule   # Q-L16; LAN in Gate 3
arena:
  start_radius_wu:
    players_2_3: {gate1: 288, gate2: 252, gate3: 252}
    players_4_8: {gate1: 336, gate2: 300, gate3: 300}
  ring_width_wu: 12
  interval_ticks: "round_half_up(140 * sqrt(monkeys_alive))"   # 2p=198, 3p=242, 4p=280, 5p=313, 6p=343, 7p=370, 8p=396
  telegraph_ticks: 60
  initial_hold: none
spawn: {ring_radius_wu: "R / 2", max_radius_adjustment_wu: 5}
obstacles: {rock_r: "0.8 * R", tree_r: "0.35 * R"}
```

## Verification (PM)
### Warlock Sage's figure
- "2p Gate 1: 24 × 198 = 4752" is CORRECT as the radius-0 tick (round_half_up(140 × √2 = 197.99) = 198; 288 / 12 = 24 steps; 79.2 s). It is NOT the round end: idle monkeys then burn in water for up to 767 ticks. The true 2p Gate 1 worst-case round end is 5320 (88.7 s), see J2/K3 below.

### Shrink sequences and first-shrink ticks (round ticks; round tick 0 = first tick after K's 180-tick countdown)
| gate / bracket | R | sequence | steps | n | interval = first step | radius-0 tick |
|---|---|---|---|---|---|---|
| G1 2-3p | 288 | 288 → 276 → … → 12 → 0 | 24 | 2 / 3 | 198 / 242 | 4752 / 5808 |
| G1 4-8p | 336 | 336 → 324 → … → 0 | 28 | 4 / 5 / 6 / 7 / 8 | 280 / 313 / 343 / 370 / 396 | 7840 / 8764 / 9604 / 10360 / 11088 |
| G2-3 2-3p | 252 | 252 → 240 → … → 0 | 21 | 2 / 3 | 198 / 242 | 4158 / 5082 |
| G2-3 4-8p | 300 | 300 → 288 → … → 0 | 25 | 4 / 5 / 6 / 7 / 8 | 280 / 313 / 343 / 370 / 396 | 7000 / 7825 / 8575 / 9250 / 9900 |
Radius-0 ticks assume nobody is eliminated earlier (an elimination changes only the next interval, binding G1-AC6).

### Sink ticks (telegraph / removed; an obstacle sinks on the first step whose new radius is below its centre distance)
| gate / bracket | rock r (step) | tree r (step) | n | rock tel/sink | tree tel/sink |
|---|---|---|---|---|---|
| G1 2-3p | 230.4 (5) | 100.8 (16) | 2 | 930 / 990 | 3108 / 3168 |
| | | | 3 | 1150 / 1210 | 3812 / 3872 |
| G1 4-8p (fixture) | 268.8 (6) | 117.6 (19) | 4 | 1620 / 1680 | 5260 / 5320 |
| | | | 5 / 6 / 7 / 8 | 1818/1878, 1998/2058, 2160/2220, 2316/2376 | — |
| G2-3 2-3p | 201.6 (5) | 88.2 (14) | 2 | 930 / 990 | 2712 / 2772 |
| | | | 3 | 1150 / 1210 | 3328 / 3388 |
| G2-3 4-8p | 240.0 (6) | 105.0 (17) | 4 | 1620 / 1680 | 4700 / 4760 |
| | | | 5 / 6 / 7 / 8 | 1818/1878, 1998/2058, 2160/2220, 2316/2376 | — |
D's Gate 1 2p pair: rock sinks on the step 240 → 228 (tick 990, telegraph 930), was 1017 / 957; tree on the step 108 → 96 (tick 3168, telegraph 3108), was 3390 / 3330.

### C spacing check at the new R (limits: ≥ 25 to spawns, ≥ 20 edge-to-edge, 30-85% of R, ≥ 15 from centre)
| gate / bracket | n | rock–spawn | rock–rock edge | tree–spawn | tree–tree edge | tree–rock edge |
|---|---|---|---|---|---|---|
| G1 2-3p (R 288, spawns 144) | 2 | 271.7 | 440.8 | 175.8 | 189.6 | 113.6 |
| | 3 | 201.6 | 379.1 | 128.0 | 162.6 | 113.6 |
| G1 4-8p (R 336, spawns 168) | 4 | 191.3 | 360.1 | 118.8 | 154.3 | 135.2 |
| | 5 / 6 / 7 / 8 | 165.6 / 149.2 / 138.2 / 130.5 | 296.0 / 248.8 / 213.3 / 185.7 | — | — | — |
| G2-3 2-3p (R 252, spawns 126) | 2 | 237.7 | 383.2 | 153.8 | 164.4 | 97.4 |
| | 3 | 176.4 | 329.2 | 112.0 | 140.8 | 97.4 |
| G2-3 4-8p (R 300, spawns 150) | 4 | 170.8 | 319.4 | 106.1 | 136.5 | 119.0 |
| | 5 / 6 / 7 / 8 | 147.8 / 133.2 / 123.4 / 116.5 | 262.1 / 220.0 / 188.3 / 163.7 | — | — | — |
D's Gate 1 2p pair: rock 271.7 and tree 175.8 from each spawn; rock–tree 315.2 edge-to-edge. All PASS. Tightest: G2-3 2-3p tree–rock edge 97.4 (limit 20); G2-3 4p tree–spawn 106.1 (limit 25). All obstacles at 35% / 80% of R and ≥ 88.2 WU from centre. Smallest spawn-to-spawn: G2-3 8p 114.8 WU (was 64.3), so H/I spawn checks pass.

### J2 / K3 worst cases (2 idle monkeys, solid bodies, no eliminations before water)
Method (reproduces K exactly at the old radii: 5312 / 5073 / 4973 / 4734): two monkeys both stay dry at radius ρ only if r1 + r2 ≤ ρ. At the last ring (ρ = 12) a pair with r1 + r2 > 12 must leave one monkey wet; the round ends when the first of the two reaches 0 HP (767 / 667 / 567 water ticks from 115 / 100 / 85 HP).
| case | old (R 168 / 156, interval 339) | new (R 288 / 252, interval 198) |
|---|---|---|
| G1 ρ = 12 tick / radius 0 | 4407 / 4746 | 4554 / 4752 |
| G1 Patch vs Cinder (fixture) | 5073 | **5220** (87.0 s) |
| G1 Kip + Flick / Kip + Sage | 5312 | 5318 (same-tick draw) |
| G1 all-pairs worst case | 5312 | **5320** (88.7 s): a 115 HP monkey (Boulder, Brutus, Tuck) with a 100 or 115 HP partner |
| G2 ρ = 12 tick / radius 0 | 4068 / 4407 | 3960 / 4158 |
| G2-AC19 Patch vs Cinder (fixture) | 4734 | **4626** (77.1 s), Cinder wet (K's measured convention); 4687 if Patch is wet and its regen runs in water (Q-L13) |
| G2 Kip + Flick / Kip + Sage | 4973 | 4724 (same-tick draw) |
| G2-AC19 all-pairs worst case | 4973 | **4726** (78.8 s): a 115 HP monkey with a 100 or 115 HP partner |
Why the worst pair changed: the interval (198) is now shorter than the 200-tick HP gap between 115 and 85 HP, so a 115 HP monkey going wet one ring early outlasts two small monkeys that stay dry until radius 0. J2 derivation line becomes: "the end tick is set by the last ring (ρ = 12) when r1 + r2 > 12, else by radius 0; recompute if radii, HP or the interval change."

## Rewritten ACs (old → new)
### Gate 1
- Binding G1-AC3 (viewport) as amended by G: the 720x405 exception is REMOVED. Back to: "Logical viewport is 640x360 with nearest-neighbor filtering and integer scaling, and no blurred pixels at 1920x1080 (3x), in every gate and bracket." Proof: screenshot (1920x1080, Gate 1 2p and 4-8p fixture) plus commit SHA.
- Binding G1-AC4 (movement) as amended by K: "8-directional, normalized diagonals" → "Right-clicking the ground issues a move order: the monkey walks in a straight line toward the clicked point at its walk speed and stops on it (no overshoot); right-clicking again re-paths on the next tick. The path is grid A* on 12 WU tiles around rocks and trees; monkeys never block a path (Q-L1). Destinations anywhere inside map bounds are accepted, including water (Q-L4). W, A, D do not move the monkey." Displacement over 60 ticks toward an unobstructed point ≥ 100 WU away = 60 × walk ±0.01 at any angle (Kip 87, Flick 81, Sage/Patch/Cinder 75, Brutus 69, Tuck 66, Boulder 63). Proof: fixture/test id (all 8; angles 0°, 37°, 90°, 225°; arrival within 0.01 and zero velocity after; re-path mid-walk; destination behind the rock → path goes around it with no contact stall; destination in water accepted; destination outside start radius + 24 WU clamped to it; W/A/D held 60 ticks → 0 displacement).
- Binding G1-AC5 (mouse aim continuous): Gate 1 has no casting, so G1-AC5 becomes "Move-order destinations are continuous, not snapped: the destination equals the cursor's world position to 0.01 WU, with a visible move marker." Reticle continuity moves to G2-AC48. QA's AC5 PASS at c9755d0 does not carry over. Proof: fixture/test id (logged destination vs cursor world position) plus video/recording.
- A G1-AC14 (camera), as amended by G: → "Pan camera: fixed 640x360 logical view at integer scale, no zoom. Arrow keys pan, and the mouse at the screen edge pans (edge-scroll). No drag, no snap key. The camera is client-only and never changes the simulation." The camera starts each round centred on the player's own monkey; pan speed is 4 WU/tick for arrow keys and edge-scroll; the camera centre is limited to start radius + 24 WU (Gate 1 2p: 312); edge-scroll is off while the window is unfocused (Q-L5, Q-L6). Proof: fixture/test id (round-start centre = own monkey; 60 ticks of each arrow key and each edge → 240 WU ±0.01; stops at the limit; unfocused window → 0 edge-scroll; sim hash identical with and without 600 ticks of pan input) plus video/recording (2p Gate 1 match, arrow-key and edge panning).
- A G1-AC6 (shrink), as amended by G: 2-3p start radius 288 (was 168), 4-8p 336 (was 192); interval round_half_up(140 × √alive). 2p 288 → 276 → …, 24 steps to 0; 4p 336 → 324 → …, 28 steps. First step 2p round tick 198, 8p 396 (was 339 / 679). Proof: fixture/test id plus server log (2p at 288, 4p at 336, intervals 198 / 280 / 396).
- A G1-AC7 (water), as rebased by K: Patch at radius 288: dist 281 safe, 281.01 drains 0.15. Proof: fixture/test id.
- A G1-AC8 (edge) as amended by F: rule unchanged. ADD: the 360-ray measurement runs on an offscreen full-arena render of the platform layer (same shader), since the platform no longer fits the view. Telegraph still follows the true server ring; the off-screen telegraph arrow is G1-AC37. Proof: fixture/test id (offscreen render) plus 360-ray log per step plus screenshots per step.
- A G1-AC10 (worst-case round, owner playtest), as amended by J2/K3: all-pairs worst case 5320 (88.7 s); Patch vs Cinder 5220 (87.0 s) fixture example. Proof: fixture id plus server log (Boulder + Patch → 5320; Kip + Flick → 5318; Patch + Cinder → 5220) plus the owner's playtest sign-off.
- A G1-AC12 (owner boundary sign-off): "static full-arena camera" → "pan camera with edge arrows". Proof: video/recording plus written sign-off.
- A G1-AC13 (moving test monkey): its scripted path is issued as move orders through the player command path; same seed, same orders. Proof: fixture/test id plus video/recording.
- D G1-AC17 (Gate 1 placement, 2p): rock r 230.4, 271.7 from each spawn; tree r 100.8, 175.8 from each spawn; 315.2 edge-to-edge. Proof: fixture/test id plus screenshot.
- D G1-AC18 / G1-AC19 / G1-AC20: fixtures move to the new positions. Because move orders pathfind around obstacles (Q-L1), "walking into either is blocked and slides" is driven by a fixture-injected walk velocity (or a destination inside the obstacle's tile) rather than a normal move order. Values unchanged. Proof: fixture/test id.
- D G1-AC21 (sinking, 2p): rock telegraph 930 / removed 990; tree 3108 / 3168. Proof: fixture/test id plus server log plus video/recording.
- G G1-AC23 as written is SUPERSEDED. New G1-AC23 (Gate 1 4-8 player fixture): R 336, spawns 168, C layout (rocks 268.8, trees 117.6 at 4p; all 8 roster monkeys at 8p) in the 640x360 view; edge arrows point to every off-screen monkey. Proof: screenshot (4p and 8p, 1920x1080) plus fixture/test id.
- H G1-AC24 (no overlap): fixture 3 drives both monkeys with crossing move orders. Proof: fixture/test id plus per-tick log.
- H G1-AC25 and K G1-AC28 (walk push / drift): "walking monkey" = a monkey executing a move order (velocity = walk × unit vector to destination). "Walking" = an active move order heading toward its next waypoint; monkeys don't block A*, so a blocked walker keeps pushing until arrival or S (Q-L2). Fixture 2: move order to a point 100 WU beyond a still target in line → 37.5 WU over 60 ticks ±0.01; 60° approach → 0.3125 push / 1.0825 slide; head-on = crossing move orders → stall 0 ±0.01 and both orders stay active. G1-AC28 water edges at R 288: Boulder 279 / 279.01, Kip 282.5 / 282.51. Proof: fixture/test id.
- K G1-AC30 / G1-AC31 / G1-AC32 (select screen): mouse only: left-click a card to highlight, then click Lock (Q-L15); hotkeys, S and arrow keys do nothing there. Proof: as K.
- K G1-AC33 (countdown): first shrink step at round tick 198 (2p) = 378 ticks after the start (was 339 / 519). Move orders, S and hotkeys are ignored (not queued) during the countdown (Q-L17); the camera may pan. The camera is centred on the own monkey at countdown start (Q-L5). Proof: fixture/test id plus video/recording.
- Binding G1-AC2 (CI pass/reject pair): text unchanged; the pass run must include the rewritten input tests (G1-AC4, G1-AC5, G1-AC34). Proof: API JSON of both CI runs.

### Gates 2-3
- B/E G2-AC21 (controls, Gate 2): → "G Coconut, D Bananarang, F Canopy Slam via hotkey → reticle → left-click (G2-AC48); S stops/cancels. LMB/RMB never cast on their own. E, R, T, Y, C, W, A, Q, Space and every other key produce no cast." Gamepad removed. Proof: fixture/test id (input map) plus video/recording.
- B/E G3-AC14 (controls, Gate 3): adds E Lightning and R Teleport via the reticle; T, Y, C reserved; gamepad removed. Proof: fixture/test id plus video/recording.
- Binding G2-AC1 (LocalTest): → "`--local-test` spawns P1 on KB+M and P2 as a scripted bot that walks to fixed points and casts on a fixed schedule through the same command path (same seed, same orders). No gamepad; P3-P4 are further scripted bots. LAN play is Gate 3." Proof: video/recording plus log of the bot's command schedule (2 runs identical) (Q-L16).
- Binding G2-AC14 (owner feel sign-off): MOVED to Gate 3 as G3-AC28. "2-4 people on one machine" → "2-4 people on separate machines over LAN (Gate 3 network build)"; every other clause unchanged, including "at least 2 independent humans per match (no bot)". In Gate 2 the G2-AC1 scripted bot is used for function tests only, never for feel sign-off. Proof: log or API JSON (match logs plus survey results) plus written sign-off.
- B Coconut, Bananarang, Lightning, Teleport (G2-AC2/AC20/AC22/AC23, G3-AC12/AC13): "toward the mouse aim" → "toward the reticle click point; clicking a monkey uses its position at the click tick, with no homing (Q-L7)". Bananarang turn = click distance clamped 28-75 (Sage ×1.2); Teleport = click point clamped to 72 WU (Sage 86.4) along caster→point (Q-L10). Numbers unchanged. Proof: fixture/test id.
- E G2-AC32 / E6: Canopy Slam casts instantly on F (no reticle, no click). Zero-distance fallback "caster aim" → caster facing (last move direction), else +x (Q-L8). S can't cancel the 12-tick crouch (Q-L9). Proof: fixture/test id (F → crouch on the press tick; S during crouch → Slam still resolves).
- A G2-AC11 (spawn): Gates 2-3 at 126 (2-3p, 121-131) and 150 (4-8p, 145-155); Gate 1 at 144 / 168. Proof: fixture/test id.
- A G2-AC19 (termination, Gate 2): radius 12 at 3960, radius 0 at 4158; Patch vs Cinder 4626 (no regen in water, Q-L13); all-pairs 4726; Kip + Flick 4724 draw. Proof: fixture/test id plus log.
- C G2-AC25 proof numbers: 2p r 201.6, 237.7 from spawns; 4p r 240, 170.8; 8p r 240, 116.5 from spawns, 163.7 edge-to-edge. Proof: fixture/test id.
- C G3-AC18 proof numbers: 2p r 88.2, 153.8; 4p r 105, 106.1 from spawns, 136.5 edge-to-edge, 119.0 to rocks. Proof: fixture/test id.
- G G2-AC36: R = 288 / 336 (Gate 1), 252 / 300 (Gates 2-3); "camera view derives from R" removed. Proof: fixture/test id plus commit SHA.

## New ACs
### Gate 1
- G1-AC34 (move order, S stop, knockback): A right-click replaces any current move order. The order ends only on arrival or S; S halts the walk on the next tick (velocity 0, order cleared). Knockback suspends the order and locks steering until push speed drops below the monkey's walk speed; then the walk resumes toward the same destination (Q-L3). Proof: fixture/test id (re-path at tick 30 → new heading tick 31; S at tick 30 → 0 displacement from tick 31; Patch with an active order takes injected knockback 2.0 → no steering while push ≥ 1.25, resumes toward the same destination on the first tick push < 1.25; same for Kip at 1.45 and Boulder at 1.05) plus video/recording.
- G1-AC35 (off-screen indicators): each off-screen monkey shows an edge arrow in its fur colour on the line from the view centre to it; gone the frame it is on screen. Client-only. Proof: screenshot (1, 2 and 7 off-screen) plus fixture/test id (arrow angle within 1°).
- G1-AC36 (Art: move marker and edge arrows): placeholder move-order marker, tintable monkey edge arrow and the telegraph edge arrow (G1-AC37), grayscale-readable at 1080p, locked palette. Proof: screenshot (color and grayscale) plus commit SHA with asset register entries.
- G1-AC37 (off-screen telegraph arrow, new, Q-L14): during each 60-tick telegraph, if no part of the telegraphed ring is on screen, an arrow on the screen edge points to the nearest point of that ring; it disappears when part of the ring is on screen or the step happens. Client-only. Proof: screenshot (camera panned away during a telegraph) plus fixture/test id (arrow shown ticks step−60 to step−1 only; angle to nearest ring point within 1°).

### Gate 2
- G2-AC48 (targeting reticle): an off-cooldown hotkey enters targeting with a reticle at the cursor; left-click casts at the point (a clicked monkey gives its position at the click tick, no homing; Q-L7); right-click, Esc or S backs out with no cast and no cooldown spent; pressing another spell hotkey while targeting switches to that spell [F, WC3]. Canopy Slam (F) skips the reticle and casts instantly (Q-L8). LMB/RMB outside targeting never cast. Reticle continuous (0.01 WU). A cast stops the walk and clears the move order; the player re-issues it (Q-L9). Proof: fixture/test id (hotkey + LMB → 1 cast; hotkey + RMB/Esc/S → 0 casts, cooldown unchanged; LMB alone → 0; cast while walking → velocity 0 and no order after the cast; click on a moving monkey → target = its click-tick position) plus video/recording.
- G2-AC49 (Art: reticle): point and monkey-hover states, grayscale-readable, locked palette. Proof: screenshot (color and grayscale) plus commit SHA with asset register entries.

### Gate 3
- G3-AC28 (owner feel sign-off, moved from G2-AC14): see the Gates 2-3 rewrite above; LAN, 2-4 humans, no bot. Proof: log or API JSON plus written sign-off.
- G3-AC27 (command sync): clients send only numbered move orders, stop commands and cast requests (ability, point or monkey id); the server alone moves and resolves; camera state is never sent; replayed ids do nothing. Proof: fixture/test id plus server and client logs under both network profiles.

## Superseded (full list)
- B call 5 and YAML `controls`; E's Controls table and gamepad bindings.
- The relayed "owner's two changes" (WASD camera, Space stop): superseded by the owner's 1:27 AM correction.
- A G1-AC14 and G's rewrite; G call 4, YAML `camera`, "Camera check" table; G's G1-AC3 720x405 exception and its owner-confirmation requirement; G1-AC23 as written; G's non-integer Art check.
- J1 (centre (320, 180.5)).
- J2's 5073 and derivation line; K3's 5312 (G1-AC10) and 4734 / 4973 (G2-AC19).
- G call 1 radii (168 / 156 / 192 / 168); A's 240 base interval.
- D/G sink ticks 957/1017, 3330/3390, and all G spacing/sink/round tables.
- Binding G1-AC4 "8-directional, normalized diagonals"; binding G1-AC5 "mouse aim"; base-cut "WASD 8-direction" / "mouse aim continuous" brief lines.
- Binding G2-AC1 device clause (gamepad; replaced by the scripted bot, Q-L16). Binding G2-AC14 in Gate 2 (moved to Gate 3 as G3-AC28).
- QA evidence at c9755d0 for G1-AC3 to G1-AC8, G1-AC10, G1-AC12, G1-AC14, G1-AC17 to G1-AC25 no longer applies.

## AC counts if approved (based on K: 33 / 38 / 24)
- Gate 1: 37 (+ G1-AC34, AC35, AC36, AC37; G1-AC23 rewritten in place).
- Gate 2: 39 (+ G2-AC48, AC49; − G2-AC14 moved to Gate 3; G2-AC1, AC21 rewritten).
- Gate 3: 26 (+ G3-AC27, G3-AC28 moved from G2-AC14; G3-AC14 rewritten).
- Total 102 (was 95; net +7).

## Art handoff (Game Art Director)
- New: targeting reticle (Gate 2), move-order marker, tintable monkey edge arrow and telegraph edge arrow (Gate 1). 720x405 check dropped. Platform tiles/shader must cover R 336 (672 WU diameter).

## QA notes
- All Gate 1 movement, camera, shrink, water, obstacle and timing evidence must be re-run. G1-AC34 to AC36 need first-time QA; G1-AC8 needs the offscreen render.

## Opening distance (Q-L12, PM-verified)
Gate 1 2p spawns are 288 WU apart (Gates 2-3: 252). Warlock Sage's "~2.5 s walk" matches only one case: a 1.25 WU/tick monkey (Patch, Cinder, Sage) walking alone from its spawn to Coconut range (288 − 94 = 194 WU) takes 155 ticks = 2.59 s. Other true values:
| case (Gate 1, 288 WU) | Kip 1.45 | Flick 1.35 | Patch/Cinder/Sage 1.25 | Brutus 1.15 | Tuck 1.10 | Boulder 1.05 |
|---|---|---|---|---|---|---|
| one monkey to Coconut range (194 WU) | 134 t, 2.23 s | 144 t, 2.40 s | 155 t, 2.59 s | 169 t, 2.81 s | 176 t, 2.94 s | 185 t, 3.08 s |
| one monkey spawn to spawn (288 WU) | 199 t, 3.31 s | 213 t, 3.56 s | 230 t, 3.84 s | 250 t, 4.17 s | 262 t, 4.36 s | 274 t, 4.57 s |
Both Patch-speed monkeys closing to Coconut range: 78 ticks (1.29 s). Gates 2-3 (252 WU): Patch alone to Coconut range 126 ticks (2.1 s). The 288 WU spacing is intended (Q-L12).

## Conflicts
- Resolved (Warlock Sage, 2026-10-16): G2-AC14's "at least 2 independent humans per match (no bot)" can't be met in Gate 2 with gamepad dropped, so the human feel sign-off moves to Gate 3 on LAN (G3-AC28) with that clause intact. The Gate 2 scripted bot is for function tests only. Owner approval of L approves this move of a binding AC.
- I's Patch perk "regen 0.75 HP/s, always on" now excludes water ticks (Q-L13). The card text "heals over time" is unchanged.
- Resolved (Warlock Sage, 2026-10-16): "map bounds" for move targets = start radius + 24 WU (Gate 1 2p: 312), the same limit as the camera.

## Open questions: all resolved (Warlock Sage sign-off, 2026-10-16 1:30 AM PT)
- Q-L1: Resolved. Grid A* on 12 WU tiles around obstacles; monkeys don't block paths. → G1-AC4, D fixtures, YAML.
- Q-L2: Resolved. Walking = active move order heading toward the next waypoint; a blocked walker keeps pushing; the order ends on arrival or S. → G1-AC25/AC28, G1-AC34.
- Q-L3: Resolved. Knockback suspends the order and locks steering until push speed < walk speed, then resumes to the same destination. → G1-AC34.
- Q-L4: Resolved. Destinations accepted, including water; clamped only to map bounds = start radius + 24 WU. → G1-AC4.
- Q-L5: Resolved. Camera starts each round centred on the own monkey; pan 4 WU/tick; limits at start radius + 24 WU. → G1-AC14, G1-AC33.
- Q-L6: Resolved. No edge-scroll while unfocused. → G1-AC14.
- Q-L7: Resolved. Spells target a point; a monkey click uses its click-time position, no homing. → G2-AC48, spell rewrites.
- Q-L8: Resolved. Slam casts instantly; zero-distance fallback = facing. → E G2-AC32, G2-AC48.
- Q-L9: Resolved. A cast stops the walk; re-issue the move. S can't cancel Slam's crouch. → G2-AC48, E G2-AC32.
- Q-L10: Resolved. Teleport 72 WU (Sage 86.4). → spell rewrites.
- Q-L11: Resolved. Art ACs OK. → G1-AC36, G2-AC49.
- Q-L12: Resolved. 288 WU spacing intended; the "~2.5 s" figure is checked above.
- Q-L13: Resolved. No regen in water; Gate 2 Patch vs Cinder = 4626. → G2-AC19.
- Q-L14: Resolved. Off-screen telegraph arrow added. → G1-AC37.
- Q-L15: Resolved. Left-click highlight, then click Lock. → G1-AC30 to AC32.
- Q-L16: Resolved. Local P2 is a scripted bot (fixed points, cast schedule); LAN in Gate 3. → G2-AC1; human feel sign-off moved to Gate 3 LAN as G3-AC28.
- Q-L17: Resolved. Inputs ignored during the countdown. → G1-AC33.
- Q-L18: Resolved. W, A, Q and other keys stay unbound. → Controls, YAML.
