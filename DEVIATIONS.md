# Deviations / interpretations (Gate 1, base cut + Amendments A/B/C, binding 2026-10-15 10:48 PM PT)
Each item is the safest literal reading; items marked **PM-Q** are open questions for PM.

1. Step-log `alive` is the count at the arena-radius phase (phase 1), before that tick's water phase. Approved by PM 2026-10-15.
2. Gate 1 sandbox: P1 keyboard+mouse; P2 is the G1-AC13 deterministic moving dummy (seeded 8-dir input, same move/water/shrink rules). Extra players (`--players=N`) are idle. Gamepad P2 is Gate 2 (G2-AC1).
3. Diagonal displacement over 60 ticks is 74.99976 WU (float32 Vector2), inside the ±0.01 tolerance.
4. Round end (PM ruling 2026-10-15, matches Amendment A): the round ends when a round started with >=2 players has <=1 alive; final monkeys reaching 0 HP on the same tick = draw. The shrink stops at round end. After radius 0 there are no more steps; everyone in water burns 150 milli-HP/tick.
5. G1-AC7: Amendment A has two "NEW" texts; the later "health update" text supersedes the instant-elimination one (as A states). Built: 150 milli-HP drain per water tick including the entry tick; death on hp <= 0 (667th consecutive water tick from 100 HP).
6. G1-AC6: start radius uses the player count at round start, clamped to 1..8 (start_radius(1) = 120 is only used by single-monkey unit tests). Each step's interval is fixed when it is scheduled (alive count at that moment), so an elimination between steps changes only the next interval.
7. Spawns for Gate 1: evenly spaced on the start_radius/2 ring with a fixed rotation (angle PI first). **PM-approved 2026-10-15** for Gate 1; the seeded offset and obstruction rule stay in G2-AC11 (Gate 2).
8. **G1-AC8: FAILED (QA run qa/run-2026-10-15-gate1-19829f5.md), pending Amendment F.** PM withdrew the ±3 WU clarification (not owner-approved; cut Rules 2/5). The binding text "visible outer edge sits at the server radius" has no tolerance. The jagged broken-plank rim art (unchanged, per instruction) puts the worst ray about 4-5 WU inside the radius. Self-check now uses QA's method: `--hide-monkeys --log-edge`, 360 rays, judged on the worst ray, plus counts of non-water pixels beyond r+0.5 and water pixels inside r-3 (logs/g1_ac8_edge_vs_server.log). Correct today: no platform pixel beyond r+0.5, 0 platform pixels at radius 0, edge updates on the step frame, no overlay line.
9. HUD digits drawn at 1x logical px (= 3x screen px at 1080p). **PM-approved 2026-10-15.** HUD HP = ceil(HP), so 0 shows only when hp <= 0 (eliminated). **PM-approved 2026-10-15**; covered by T-G1-AC16-hud-hp-rounds-up-0-only-on-elim.
10. HP bar fill = ceil(18 * hp / 100) px per art spec; colours green > 60, yellow 30 < hp <= 60, red <= 30 (thresholds in data/game_rules.json).
11. Ground shadow while in water: shadow is baked into the monkey frames, so the build makes a copy of each sheet with the `shadow` palette colour (#3a2e3f) set transparent and uses it while in water.
12. Props (rock, tree trunk, stump, canopy) are committed but not placed (Amendment C obstacles are Gate 2/3; Gate 1 obstacles would need the unapproved Amendment D).
13. G1-AC14 8p screenshot: 8 monkeys (P1, dummy P2, 6 idle) at start radius 132.
14. G1-AC11/G1-AC16 "readable in grayscale at 1080p": the 1080p proof PNGs are 3x nearest-neighbour copies of in-engine 640x360 frames (identical to the integer-scaled window, see G1-AC3 check on a live 1920x1080 grab).
15. **PM-Q:** Amendment B's tick order puts "monkey movement and friction" before water; Gate 1 order is arena step -> inputs -> move -> water -> 0 HP eliminations/round end, which is consistent. No Gate 2 items built.

## Amendment D (Gate 1 obstacles), binding 2026-10-15 11:04 PM PT
16. "spawn_angle ± 90deg": spawn 1 (P1) sits at angle PI (left of centre), so the rock is at PI+90° = straight up (320,84) and the tree at PI−90° = straight down (320,222), y-down screen coords. **PM-Q:** confirm which side is intended; both are equidistant from both spawns either way.
17. Knockback in Gate 1 is fixture-injected only (PlayerState.kb, WU/tick). It decays by the Amendment B friction 0.978/tick (data/obstacles.json) so injected velocity doesn't travel forever. No Gate 1 input creates knockback.
18. Collision damage speed = |knockback velocity| on the contact tick (walking speed excluded, matching D's "walking never damages"). Damage applies once per contact (only while the knockback points into the obstacle). HP/DP are stored in milli-HP, round(dmg × 1000): 2.0 → 2653. **PM-Q:** confirm speed = knockback only (not walk + knockback), and the rounding.
19. Block-and-slide: an overlapping monkey is pushed to the obstacle surface along the contact normal. The tangential part of the move stays (slide). The bounce reflects the knockback normal component ×0.5. Sub-tick sweeping isn't done: knockback above about 17 WU/tick could tunnel the rock. That is out of range for Gate 1, where the fixture max is 9.0 (cap case).
20. Tree "damaged" trunk frame (optional) is shown at HP <= 15. The canopy is drawn only while the tree stands (not as a stump, not sunk), with modulate alpha 0.55 (art spec engine_alpha), above monkeys and props and below HP bars and markers.
21. Monkey-monkey collision isn't in Gate 1 (no AC); monkeys can overlap.
22. Sinking: an obstacle sinks on the step tick where the new radius < centre distance. A stump also sinks with its ring. Sink frames are visual only, for 10 ticks per frame after removal.

## Amendment F prep (signed off by Warlock Sage, awaiting owner) — 2026-10-15
- F rules: every ray at most 5 WU inside the edge, median gap ≤ 2 WU, nothing drawn outside the server radius.
- Platform shader discards every pixel whose centre is past r (same pixel-centre test QA uses). The self-check now logs `max_outside_gap` and `nonwater_beyond_r` against r itself, not r+0.5.
- The 60-tick telegraph now follows the true server ring: inside the doomed band (r-12..r), gaps in the jagged rim are filled with platform_fill and overlaid with crack/flash, so the highlight reaches r exactly. Rim art unchanged.
- Re-measured (logs/g1_ac8_edge_vs_server.log, 360 rays, monkeys hidden): worst ray -4.927 WU (tick 1017, r=84); largest median gap 1.393 WU (r=12); max outside gap 0.000, 0 pixels beyond r on every step; radius 0 → 0 platform pixels. Passes F's numbers; AC8 stays FAILED until F is owner-approved.

## PM rulings on Amendment D (2026-10-15)
- #16: the rock is fixed straight up from centre and the tree straight down. PM-approved as built.
- #18: collision speed is knockback velocity only (not walk velocity), and the milli-HP rounding is correct. PM-approved.
- #19: no sub-tick sweep is accepted for Gate 1; re-check in Gate 2 when real knockback speeds exist.
