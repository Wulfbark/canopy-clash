# Deviations / interpretations (Gate 1, base cut + Amendments A-I; F-I binding 2026-10-16 12:08 AM PT)
Each item is the safest literal reading; items marked **PM-Q** are open questions for PM.

1. Step-log `alive` is the count at the arena-radius phase (phase 1), before that tick's water phase. Approved by PM 2026-10-15.
2. Gate 1 sandbox: P1 keyboard+mouse; P2 is the G1-AC13 deterministic moving dummy (seeded 8-dir input, same move/water/shrink rules). Extra players (`--players=N`) are idle. Gamepad P2 is Gate 2 (G2-AC1).
3. Diagonal displacement over 60 ticks is 74.99976 WU (float32 Vector2), inside the ±0.01 tolerance.
4. Round end (PM ruling 2026-10-15, matches Amendment A): the round ends when a round started with >=2 players has <=1 alive; final monkeys reaching 0 HP on the same tick = draw. The shrink stops at round end. After radius 0 there are no more steps; everyone in water burns 150 milli-HP/tick.
5. G1-AC7: Amendment A has two "NEW" texts; the later "health update" text supersedes the instant-elimination one (as A states). Built: 150 milli-HP drain per water tick including the entry tick; death on hp <= 0 (667th consecutive water tick from 100 HP).
6. G1-AC6: start radius uses the player count at round start, clamped to 1..8 (start_radius(1) = 168 is only used by single-monkey unit tests). Each step's interval is fixed when it is scheduled (alive count at that moment), so an elimination between steps changes only the next interval.
7. Spawns for Gate 1: evenly spaced on the start_radius/2 ring with a fixed rotation (angle PI first). **PM-approved 2026-10-15** for Gate 1; the seeded offset and obstruction rule stay in G2-AC11 (Gate 2).
8. **G1-AC8: PASS under Amendment F** (binding 2026-10-16 12:08 AM PT). Measured on the platform layer only (`--hide-monkeys --log-edge`), 360 rays, every shrink step: outside 0 WU on every ray, median <= 2.0, worst ray <= 5.0, 0 platform px at radius 0. Numbers in the Amendment F-I section below. (Was FAILED at 19829f5 pending F.)
9. HUD digits drawn at 1x logical px (= 3x screen px at 1080p). **PM-approved 2026-10-15.** HUD HP = ceil(HP), so 0 shows only when hp <= 0 (eliminated). **PM-approved 2026-10-15**; covered by T-G1-AC16-hud-hp-rounds-up-0-only-on-elim.
10. HP bar fill = ceil(18 * hp / 100) px per art spec; colours green > 60, yellow 30 < hp <= 60, red <= 30 (thresholds in data/game_rules.json).
11. Ground shadow while in water: shadow is baked into the monkey frames, so the build makes a copy of each sheet with the `shadow` palette colour (#3a2e3f) set transparent and uses it while in water.
12. (Superseded by Amendment D) Props are placed per D/G.
13. G1-AC14 8p screenshot: 8 monkeys (P1, dummy P2, 6 idle) at start radius 192 in the 720x405 view (G1-AC23).
14. G1-AC11/G1-AC16 "readable in grayscale at 1080p": the 1080p proof PNGs are 3x nearest-neighbour copies of in-engine 640x360 frames (identical to the integer-scaled window, see G1-AC3 check on a live 1920x1080 grab).
15. **PM-Q:** Amendment B's tick order puts "monkey movement and friction" before water; Gate 1 order is arena step -> inputs -> move -> water -> 0 HP eliminations/round end, which is consistent. No Gate 2 items built.

## Amendment D (Gate 1 obstacles), binding 2026-10-15 11:04 PM PT
16. Rock at spawn1+90deg = straight up, tree at spawn1-90deg = straight down (PM-approved, ruling #16). With Amendment G the distances scale with R: (320, 45.6) and (320, 238.8) at R 168.
17. Knockback in Gate 1 is fixture-injected only (PlayerState.kb, WU/tick). It decays by the Amendment B friction 0.978/tick (data/obstacles.json) so injected velocity doesn't travel forever. No Gate 1 input creates knockback.
18. Collision damage speed = |knockback velocity| on the contact tick (walking speed excluded, matching D's "walking never damages"). Damage applies once per contact (only while the knockback points into the obstacle). HP/DP are stored in milli-HP, round(dmg × 1000): 2.0 → 2653. **PM-Q:** confirm speed = knockback only (not walk + knockback), and the rounding.
19. Block-and-slide: an overlapping monkey is pushed to the obstacle surface along the contact normal. The tangential part of the move stays (slide). The bounce reflects the knockback normal component ×0.5. Sub-tick sweeping isn't done: knockback above about 17 WU/tick could tunnel the rock. That is out of range for Gate 1, where the fixture max is 9.0 (cap case).
20. Tree "damaged" trunk frame (optional) is shown at HP <= 15. The canopy is drawn only while the tree stands (not as a stump, not sunk), with modulate alpha 0.55 (art spec engine_alpha), above monkeys and props and below HP bars and markers.
21. (Superseded by Amendment H) Monkeys are solid r=7 bodies; see G1-AC24/25.
22. Sinking: an obstacle sinks on the step tick where the new radius < centre distance. A stump also sinks with its ring. Sink frames are visual only, for 10 ticks per frame after removal.

## Amendment F prep (now binding) — 2026-10-15
- F rules: every ray at most 5 WU inside the edge, median gap ≤ 2 WU, nothing drawn outside the server radius.
- Platform shader discards every pixel whose centre is past r (same pixel-centre test QA uses). The self-check now logs `max_outside_gap` and `nonwater_beyond_r` against r itself, not r+0.5.
- The 60-tick telegraph now follows the true server ring: inside the doomed band (r-12..r), gaps in the jagged rim are filled with platform_fill and overlaid with crack/flash, so the highlight reaches r exactly. Rim art unchanged.
- Re-measured (logs/g1_ac8_edge_vs_server.log, 360 rays, monkeys hidden): worst ray -4.927 WU (tick 1017, r=84); largest median gap 1.393 WU (r=12); max outside gap 0.000, 0 pixels beyond r on every step; radius 0 → 0 platform pixels. Passes F's numbers; AC8 stays FAILED until F is owner-approved.

## PM rulings on Amendment D (2026-10-15)
- #16: the rock is fixed straight up from centre and the tree straight down. PM-approved as built.
- #18: collision speed is knockback velocity only (not walk velocity), and the milli-HP rounding is correct. PM-approved.
- #19: no sub-tick sweep is accepted for Gate 1; re-check in Gate 2 when real knockback speeds exist.

## Amendments F-I (binding 2026-10-16 12:08 AM PT), Gate 1 build
23. **G scaling (PM ruling 2026-10-16 12:09 AM PT).** FIXED: 12 WU step, interval round_half_up(240*sqrt(alive)), 60-tick telegraph, obstacle body radii (rock 10, trunk 6). SCALES with R: spawns R/2, rock 0.8R, tree 0.35R. Gate 1 2-3p R 168 (spawns 84, rock 134.4, tree 58.8; rock sinks step 3 at 1017, tree step 10 at 3390; 14 steps, radius 0 at 4746). Gate 1 4-8p R 192 fixture (spawns 96, C layout rocks 153.6, trees 67.2 at 4p; rock step 4, tree step 11). All in data/game_rules.json + data/obstacles.json; tests T-G1-AC6-*, T-G1-AC17-*, T-G1-AC21-R168-*, T-G1-AC21-R192-*, T-G1-AC23-*. Nothing was previously logged as fixed that scales.
24. Gate 1 3-player games (2-3 bracket, R 168) use Amendment D's single rock/tree pair, since D defines the Gate 1 layout and C's per-player layout is used only for the 4-8p fixture (G Q-G4). **PM-Q:** confirm 3p uses the D pair.
25. 720x405 is centred on world (320,180) per G, but 405 is odd: the exact centre puts the top edge at y = -22.5, which splits every logical pixel across world pixels and made 0.5 WU of platform appear outside r in the measurement. The build snaps the view's top-left to whole WU: camera centre (320, 180.5), view y -22..383 (platform -12..372 still has >= 10 WU margin on all sides). **PM-Q:** accept the 0.5 WU camera offset.
26. G1-AC3 exception (G): 720x405 is drawn with fractional nearest-neighbour stretch (x2.667 at 1920x1080), no filtering. Proof: tools/check_nearest_scale.py on the live 1920x1080 grabs (colour changes only at source-texel boundaries). 640x360 stays integer x3 (tools/check_integer_scale.py).
27. Round-end worst case (G G1-AC10 / A): G gives 5412 for 2 idle monkeys at centre (radius 0 at 4746 + 666). Under H two monkeys can't share the centre; they settle at +-7 WU, are wet from the step to radius 12 (tick 4407) and both hit 0 HP at 4407 + 666 = **5073** (same-tick draw). Test T-ROUND-END-2p-centre-draw-5073. **PM-Q:** confirm 5073 replaces 5412 (owner playtest worst case 84.6 s, not 90.2 s).
28. H walk push (Gate 1, equal mass 1.0, data/game_rules.json monkey_collision): after the move step, each contacting pair (ascending id) uses the contact normal from start-of-tick positions; the walker's into-contact walk component is removed (tangential slide kept) and the pair moves along the normal at 0.5 x walk_n x min(1, m_w/m_t), or (m1 w1 - m2 w2)/(m1+m2) head-on. Then up to 8 passes of obstacle push-out + inverse-mass separation in the same tick (H Push step, before water). Knockback transfer, chains credit and unequal masses are Gate 2 (not built). The 60deg case is a direct-walk fixture (8-dir input can't make 60deg).
29. H "same-tick obstacle push-out": monkey-obstacle overlaps (fixture-injected or created by monkey separation) are resolved inside the same tick; positional only, no bounce or damage when the overlap isn't from knockback. Test T-G1-AC18-injected-overlap-resolved-same-tick.
30. Amendment I: nothing in Gate 1 changes. The default monkey stays r 7, 100 HP, 75 WU/s, mass 1.0; no per-monkey hitbox data added (I places it in Gate 2). data/player_state.json mass range left at 0.95-1.5 until Gate 2 (I widens it to 0.85-1.5 for G2-AC18). **PM-Q:** OK to defer.
31. project.godot pins (physics 60 Hz, max steps 8, stretch aspect keep, snap_2d_transforms_to_pixel=false) restored after the editor re-save in 0ecacd6 (QA b24bf02 note 4).
32. **G1-AC8 final measurements (Amendment F, binding).** 2p R 168, to radius 0 (logs/g1_ac8_edge_vs_server.log; P2 placed at centre+14 so the round reaches radius 0): worst ray -4.927 WU (r 84), largest median gap 1.393 WU (r 12), max outside gap 0.000 on all 15 frames, radius 0 at tick 4746 → 0 platform px. 4p R 192 in 720x405 (logs/g1_ac8_edge_vs_server_4p_R192.log): worst -4.927, median gap <= 1.393, outside 0.000, radius 0 at 7680 → 0 px. The edge self-check reads the frame's world origin from the canvas transform; the platform shader cuts on the exact world position of each pixel centre.

## PM rulings on fcdb8d5 (2026-10-16)
- #25 camera: the 0.5 WU offset (camera centre 320,180.5 at 720x405; view y -22..383) is **PM-approved**.
- #24 layout: all of Gate 1 at R 168, 3 players included, uses Amendment D's single rock + tree. **PM-approved** as built.
- #30 mass: the mass range change waits for Gate 2. The Gate 1 default monkey stays mass 1.00, 1.25 WU/tick, r 7 (binding per Amendment I). **PM-approved.**
- #27 round end: the idle-at-centre worst case is **5073 ticks** (84.6 s), replacing G's 5412. This corrects G's arithmetic under H's solid bodies; it isn't a scope change. Fixture: `T-ROUND-END-2p-centre-draw-5073` (tests/run_tests.gd t_round_end); log: logs/test_run.log. **PM-approved.**
- 2p session video re-recorded on fcdb8d5 code: proof/g1_session_autoplay.mp4 (1920x1080, 85.1 s; rock gone after 17 s, tree present until 56.5 s, round end P1 wins at tick 4745, shrink stops at radius 12). Its log's [edge] lines are taken with monkeys and the HUD visible, so their outside counts include sprites; the AC8 proof is the monkeys-hidden log (logs/g1_ac8_edge_vs_server.log).

## Amendments J, K, L (binding 2026-10-16 1:33 AM PT), Gate 1 build
33. **J1 superseded by L.** L's numbers are the ones built: R 288 (2-3p) / 336 (4-8p), interval round_half_up(140*sqrt(alive)), spawns R/2, rock 0.8R, tree 0.35R, map/camera bound R+24 (312 / 360). Items #23, #25, #26 and #32 (R 168/192, 720x405, fractional stretch) are superseded: the view is always 640x360 at integer x3.
34. **G1-AC10 worst case.** Monkeys are solid and differ in r, so the worst case is the latest round end over idle *touching* placements on a line through the centre (a at C-x, b at C+(ra+rb-x), x swept 0..ra+rb in 0.5 WU). Boulder+Patch **5320** (Boulder wet from the radius-12 step at 4554 +766; Patch dry until radius 0), Kip+Flick **5318** (both fit inside 12, wet at radius 0 at 4752 +566), Patch+Cinder **5220** (one is always wet at radius 12, 4554 +666), all 28 pairs max **5320**. Replaces #27 (5073). Test T-G1-AC10-*.
35. **Proof fixture picks.** `--fixture-picks=patch,cinder` makes the human lock Patch on select tick `--pick-tick`, and then overwrites the test monkey's random pick with Cinder. The select log still shows the server's random pick, followed by a `[fixture] picks forced` line. Real play never uses this flag. **PM-Q:** OK for the proofs?
36. **Select screen input.** LMB on a card highlights it (no grey-out); LMB on LOCK locks it. There is no keyboard lock and no skip. Card text is engine-rendered exactly per K at 6 logical px (fallback font); the 8 px size didn't fit the 88x33 text panel. All layout is in data/ui_layout.json. The select screen is the load screen: sim, rules and art load at global tick 0, and the log records `select screen closed select_tick=N`.
37. **Countdown.** It runs inside the sim (Simulation.countdown_left = 180). While it runs, nothing shrinks, drains or moves, and commands are dropped (not queued). Round tick 0 is the first tick after the countdown; global_tick counts the countdown too.
38. **HP bar per character.** Fill is ceil(18*hp/max_hp) with the character's own max (85/100/115). The green/yellow/red bands keep the absolute 60/30 HP thresholds from data. **PM-Q:** should the bands become % of max?
39. **HP bar position.** The bar sits 6 px above the identity-marker centre, and the marker centre is at anchor + roster.marker_offset. The spec only gave the default monkey's bar offset. **PM-Q.**
40. **Edge arrows (G1-AC35, PM ruling).** One arrow for every alive monkey off-screen, own monkey included. It is drawn 10 px (data arrow_inset_px) inside the view edge, on the line from the view centre. The arrow is the dir_00 column of ui_edge_arrow_tintable.png, rotated by the engine to the exact angle; row 0 is multiplied by the fur colour (art/palette.json <name>_fur) and row 1 rim is drawn on top. The 32-direction sheet is not loaded. The telegraph arrow (G1-AC37) uses the same rotation of dir_00 from ui_telegraph_arrow_sheet.png (f0/f1 at 8 fps). **PM-Q:** the ruling named AC35/36; I applied it to the telegraph arrow too, for the 1° check.
41. **Edge-scroll margin = 8 logical px** (data arena.camera.edge_scroll_margin_px; 24 screen px at x3). Edge-scroll is off while the window is unfocused. Per-axis pan at 4 WU/tick, so a diagonal is both axes at full speed (as in WC3). **PM-Q:** diagonal speed.
42. **Recording fixture camera.** In --autoplay / --autoplay-obstacles the client presses the arrow keys (same CameraRig.step path) to keep P1 near the middle of the view, and edge-scroll is ignored. Real play never does this. --cam=x:y parks the camera (clamped to R+24) for the arrow proofs.
43. **G1-AC8 under L.** A 640x360 pan view can't show the whole platform, so the edge self-check renders the platform layer (same shader, same uniforms) into an offscreen SubViewport covering R+24 around the centre. Transparent pixels count as water. It is the same 360-ray QA method and the same thresholds.
44. **Move orders (L, PM ruling).** A* on 12 WU tiles, 8 neighbours, no corner cutting, then string-pulling; a straight line when the segment is clear. Monkeys don't block. Water destinations are accepted, and destinations beyond R+24 are clamped onto that circle. No overshoot: arrival clears the order. S and a re-order act on the tick the command arrives. Steering is locked while |knockback| ≥ walk speed (Q-L3).
45. **Walking-contact demos (D AC18-20)** still use the fixture-only direct walk (`walk_dir`), which is never bound to input. The obstacle video reaches the obstacle with a real move order and then walks into it with the fixture.
46. **Hotkeys.** G/D/E/R/F are bound to hotkey_* actions that only log "no effect in Gate 1". W/A/Q/Z/X/V/B/Space have no game action. Godot's built-in ui_* actions (for example ui_accept on Space/Enter) still exist in the engine, but the game never reads them. **PM-Q:** acceptable?
47. **G1-AC13 test monkey.** Every 30 ticks it issues an ordinary move order: 40 WU in a seeded random direction, or towards the centre once it is farther than 0.5R. It takes a random untaken pick right after the human locks (PM ruling). There is no bot. Monkeys 3-8 in the 4p/8p fixtures stay idle.
48. **Mass range check.** characters.json records outside 0.85-1.5 are rejected at load with push_error. The test feeds 0.84 on purpose, so one ERROR line in the test log is expected.
49. Draft Amendments M and N (awaiting owner) are not applied.
50. **Obstacle sink timing under L (PM ruling: placement scales with R).** Gate 1 2p (R 288): rock telegraph 930, sinks 990 (radius 228); tree telegraph 3108, sinks 3168 (radius 96). 3p 1210 / 3872; 4p (R 336) 1680 / 5320. Tests T-G1-AC21-*; logs/g1_ac21_obstacle_sink.log, logs/client_obstacles_session.log.

## PM rulings on 4bb8af0 (2026-10-16)
- #35 fixture picks: approved as fixture-only. Live servers reject every fixture flag (scripts/shared/fixture_guard.gd; server_main refuses to start; tests T-PM35-*). The client prints `[fixture] proof fixture flags in use: [...]` at start. Every committed proof log that used --fixture-picks also has its `[fixture] picks forced` line: client_autoplay_session, client_obstacles_session, g1_ac33, g1_ac37 and both g1_ac8 logs. The PNG screenshots from tools/capture_shots.sh have no per-shot log; the script states the fixture picks in its header.
- #36 card text: 6 px is **provisionally accepted**. It is logged as a deviation from K's card layout: the 8 px header size doesn't fit the 88x33 text panel.
- #38 HP bands: these stay absolute for every monkey (green > 60 HP, yellow > 30 to 60, red ≤ 30), from GameRules.bar_band in milli-HP (data health thresholds). Only the bar fill length uses the character's max.
- #39, #40: approved as built.
- #41 diagonal pan: each axis pans 4 WU/tick on its own, so a diagonal moves 4*sqrt(2) ≈ 5.66 WU/tick. Approved and logged.
- #46 ui_* actions: approved. Verified that no game action (stop, cam_*, hotkey_*) is a ui_* action, and that the client never reads a ui_* action (test T-PM46-no-ui-action-bound-to-game-action). The arrow keys are also bound to Godot's built-in ui_left/right/up/down for GUI focus, but the game only reads cam_*.
- Also fixed: server_main.gd (Gate 1 headless stub) still used the pre-K API. It now adds players in roster order and drives the test monkey with move orders.

## 2026-10-16 updates (Fix C, QA fdbe653 AC30, PM #35)
- **#36 RESOLVED (overturned by PM, replaced by Fix C).** 6 px fallback-font card text failed legibility. Cards now use the Art 5x7 bitmap font (art/sprites/ui/ui_font_5x7.png, advance 6, line 9, nearest, no AA, modulate #e6f4f1) via scripts/shared/pixfont.gd; every position comes from art/spec.json ui.cards.layout (name 5,4 upper max 88; body 8,67 wrap 84, pitch 9, max 8 lines; panel 6,64 88x82; portrait 84x45 @8,17 baked in sheet). ThemeDB.fallback_font and card_text_font_size_px removed from the select screen. Test T-G1-AC30-fixC-all-8-cards-fit-deepest-130-of-146.
- **#35 follow-up.** tools/capture_shots.sh writes logs/shots/<shot id>.log (+ INDEX.log) for every capture: shot id, seed, fixture-picks=true (picks)/false, full args.
- **QA fdbe653 AC30.** Select closes only when every player (humans and test monkeys) has locked, or at timer end. Test monkeys lock on the select tick after the human lock; select closes the tick after that, so greyed cards are drawn (proof/g1_ac30_greyed_cards.png, logs/g1_ac30_qa_repro_greyed_client.log). `--pick-tick` / `--shot-select-tick` now compare against the SelectServer tick (was one tick early). Tests T-G1-AC30-QA-*.
- **AMEND-O float HP (Q-O9).** HP, DP, damage are float64 (PlayerState.hp/dp, Obstacle.hp); milli-HP storage and rounding (#5, #18) are superseded. Water drain 0.15 HP/tick and bar bands 60/30 HP stay in data (game_rules.json water.drain_hp_per_tick, health.bar.*_at_or_below_hp). HUD/bar show ceil(HP). Tests: T-G1-AC7-*, T-G1-AC15-float-water-death-567-667-767, T-G1-AC16-* (59.95 → 60 yellow, 0.01 → 1). Collision damage is unrounded (2.0 → 2.6533…).
- **AMEND-M/N/O Gate 1 build.** G1-AC40: random rock+tree layout per round (seed = match_seed + round_index), live client/server default; all fixtures, unit tests and the D/J2/K3 proofs use the fixture-injected layout (`--fixture-layout`, the previous D/C fixed positions) or a fixed `--match-seed`; both flags are fixture-only (live server rejects). Stage built in Gate 1 is pool1 (rocks+trees); the 28 pool2/pool3 Gate 1 fallbacks are stored but unused until palms/boulders/mud/wrecks/grass exist. Fixed sink ticks 930/990, 3108/3168 (#50) now hold for the injected layout only; live ticks are per seed and logged. G1-AC38 ramp strength 0.45 toward wet_sand is a render value in data (PM may tune). Floor variants within ±0.82% of base (G1-AC39).
- **QA 5be52d8 fixes.** G1-AC35/36 (M addendum): each edge arrow now carries its player glyph from Art's hud_markers_sheet (p1..p8), glyph_gap_px 11 inward along the centre line; ~~arrows spread along the edge~~ **RESOLVED by M-QC2 (supersedes M-QC1):** arrows whose bearings are within group_bearing_deg 3 (circular, inclusive, wraps across 0°) form a group on ONE shared line at the circular mean of their bearings; the nearest target's arrow sits at the edge (10 px inset on that line) and the rest stack inward, each step = the arrow sprite's opaque extent along the line (from ui_edge_arrow_tintable.png pixels at each arrow's own rotation, 13 px at 0°) + stack_gap_px 2 (data/ui_layout.json), so no two arrows overlap; each arrow keeps its own pointing angle and lies ≤ 3 px off the shared line after rounding; glyph beside the arrow (glyph_gap_px 9, perpendicular). stack_spacing_px 14 removed. Tests T-G1-AC35-M-QC2-* (8 on one bearing, QA 7-off-screen repro with monkeys 4/5 1.20° apart, 358.5°/1.5° wrap). No separate arrow-glyph asset exists in 903d342 (that commit is a verifier/register change); the hud markers sheet is the M "HUD marker glyph per player". G1-AC38 (N-QC1): flash rows no longer drawn (they were opaque and hid the ramp); pulse = crack_0/crack_1 alternating every 10 ticks; luminance scales linearly to 0.55 x base at telegraph tick 60 (data platform.telegraph_end_luma_frac); per-frame log logs/g1_ac38_n_qc1_per_frame.log via tools/ac38_ramp_log.py, measured in display grey (sRGB-encoded, N-QC2) (fixture flag --shot-range, one tick per frame).
- **QA 939394e release client.** A non-debug build (OS.is_debug_build() false) strips every fixture/proof flag (FixtureGuard FIXTURE_ONLY + CLIENT_PROOF) and logs `[release] REFUSED ...`; only `players` and `quit-after-ticks` remain. Debug/editor runs keep them for the proof tools. tools/test_release_flags.sh exports a release build and checks each of 26 flags (refused + 0 frames), with a debug control run proving frames would be detected (logs/release_fixture_flags.log). CI runs the unit test (T-QA939-*); the export test runs locally because CI has no export templates.

## AMEND-Q 3D port (branch q-3d), milestone 1-2 + proof pipeline (2026-10-16)
- Q-1 FOV (PM ruling 2026-10-27, replaces the vertical-70 reading): 70 deg HORIZONTAL, 43.0 deg vertical at 16:9
  (Godot keep_width). The value lives in data/ui_layout.json `camera3d` {fov_deg 70, fov_axis horizontal, pitch_deg 56}
  (display only; the one allowed data change: tools/ac50_replay_compare.sh checks the ui_layout diff is exactly that
  key and the rest of data/ is byte-identical to 1683a51). Camera distance 457.007 so the ground at the look point is
  640 WU across 640 logical px. Ground footprint at look point L: top edge ~296 WU north, bottom ~172 WU south, top
  width ~872 WU, bottom width ~506 WU (logged as [proj] footprint). AC8 / AC35 / AC37 proofs re-taken with it.
- Q-2 Viewport: stretch mode changed viewport -> canvas_items (integer scale kept) so the 3D world renders at native
  resolution and the 2D UI keeps 640x360 logical px integer-scaled (Q-A2). Captures are now 1920x1080 native.
  tools/check_integer_scale.py / check_nearest_scale.py (2D-era) are not re-run yet (milestone 5).
- Q-3 Engine note (4.7.2 Compatibility): an offscreen SubViewport 3D render target holds the shaded value without
  the final sRGB encode. The proof copy shader therefore writes display (sRGB) values directly; the AC38 log proves
  it (base frame: 5280/5280 sampled pixels equal a floor-sheet texel exactly). Gameplay view unaffected.
- Q-4 Placeholders (Q milestone 1): monkeys = cylinder at the body radius + nose cone + ground identity ring, procedural
  idle/run bob and eliminate sink (no AnimationPlayer until glTF, milestone 6); rock = squashed sphere r 10; trunk =
  cylinder r 6; canopy = sphere r 30, alpha 0.45 when a monkey is under/behind it. No third-party assets.
  Milestone 3 (2026-10-27): the shapes are now builder placeholder .glb models (art/src3d/ph/*_ph.glb + .blend,
  generated by art/tools/gen3d_ph.py, byte-reproducible, register rows, `tris` filled) loaded by scene path
  (arena3d.gd MODELS) so Art's models swap in by path at milestone 6. They are NOT Art's gen3d.py output: G1-AC54
  runs on them (tools/ac54_check.py) but the AC54 sign-off needs Art's assets.
- Q-5 3D proof flags (log-proj, log-canopy, proof-topdown, proof-from, proof-to) are stripped in release builds by
  game.gd (CLIENT_PROOF_3D, same logged line as FixtureGuard), because scripts/shared is frozen by G1-AC51.
- Q-6 [GUESS, owner OK pending] golden tolerance: >= 99.5% pixels within 8/255 per channel, max 64 (tools/img_tol.py).
  CI gates on two consecutive runs; the box golden vs CI comparison is informational (different Mesa builds).
- Q-7 G1-AC8 (b) classifies the live frame by colour distance to the rendered water colour (median of samples 30 WU
  outside the radius), marching 0.25 WU along each of 36 bearings whose edge point is on screen (19 at the start view).
- Q-8 G1-AC52: the round trip is exact in maths (worst 2e-4 WU, float32); Camera3D.unproject_position vs WorldMap
  differs by <= 7.2e-5 px. Mouse orders land on WorldMap.unproject(mouse) and go through the same order command.
  Far-field ground resolution is coarser than 1 WU/px (perspective), so a 1-px mouse step near the top edge moves the
  order point several WU; inherent to Q-A1.
- Q-9 G1-AC22 footprint ring test is headless: the imported model's SceneState mesh (no node instanced, Invariant Q1)
  -> max horizontal vertex radius x runtime x/z scale == collision radius (rock 10, trunk 6, monkey body = char r).
- Q-10 G1-AC39 on the top-down proof render: --proof-topdown now writes a third frame s_tNNNN (platform proof + a
  water/foam proof copy on render layer 4). Foam is a water shader band (solid 0..2.5 WU, broken 2.5..6 WU outside
  the server radius; palette foam/water/water_deep), not a mesh. Grey contrast threshold >= 40 levels (rim vs water,
  foam vs water) is a builder [GUESS]; the +-10% variant band is the AMEND-N number. AC8 (b) treats foam-coloured
  pixels (min channel > 0.78, b >= r) as water so the shoreline does not read as platform.
- Q-11 Select-card portraits (G1-AC30/31): tools/bake_portraits.gd renders the placeholder model (rest pose standing
  in for idle_0, no rig yet) at 84x45 under the fixed sun into art/sprites/ui/portraits3d/<char>.png (byte-identical
  on rerun on the box; register rows). select_view.gd clears the card's portrait box to the card's own box colour and
  draws the bake on top; taken cards tint it 50% grey. Card sheet, text, layout and lock/grey ticks unchanged.
- Q-12 FX: shrink-step debris (2 x 10 clods, 12 tris each, ring emitter over the dropped band) and water-entry splash
  (10 foam droplets, 120 tris) for monkeys and sinking obstacles. CPUParticles3D, fixed seed, fixed 60 fps; display
  only. Hit sparks / knockback lines / coconut-bomb FX are Gate 2+ and not built.
