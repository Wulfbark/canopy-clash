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
