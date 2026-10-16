# Deviations / interpretations (Gate 1, base cut + Amendments A/B/C, binding 2026-10-15 10:48 PM PT)
Each item is the safest literal reading; items marked **PM-Q** are open questions for PM.

1. Step-log `alive` is the count at the arena-radius phase (phase 1), before that tick's water phase. Approved by PM 2026-10-15.
2. Gate 1 sandbox: P1 keyboard+mouse; P2 is the G1-AC13 deterministic moving dummy (seeded 8-dir input, same move/water/shrink rules). Extra players (`--players=N`) are idle. Gamepad P2 is Gate 2 (G2-AC1).
3. Diagonal displacement over 60 ticks is 74.99976 WU (float32 Vector2), inside the ±0.01 tolerance.
4. Round end (PM ruling 2026-10-15, matches Amendment A): the round ends when a round started with >=2 players has <=1 alive; final monkeys reaching 0 HP on the same tick = draw. The shrink stops at round end. After radius 0 there are no more steps; everyone in water burns 150 milli-HP/tick.
5. G1-AC7: Amendment A has two "NEW" texts; the later "health update" text supersedes the instant-elimination one (as A states). Built: 150 milli-HP drain per water tick including the entry tick; death on hp <= 0 (667th consecutive water tick from 100 HP).
6. G1-AC6: start radius uses the player count at round start, clamped to 1..8 (start_radius(1) = 120 is only used by single-monkey unit tests). Each step's interval is fixed when it is scheduled (alive count at that moment), so an elimination between steps changes only the next interval.
7. Spawns for Gate 1: evenly spaced on the start_radius/2 ring with a fixed rotation (angle PI first). **PM-approved 2026-10-15** for Gate 1; the seeded offset and obstruction rule stay in G2-AC11 (Gate 2).
8. **PM clarification of G1-AC8 (2026-10-15):** the drawn edge must be within ±3 WU of the server radius, measured on the platform tile layer only. Built as `--hide-monkeys` (hides the Actors layer: monkeys, bars, debris, HUD) + `--log-edge`: on the first rendered frame after each server step the client reads the 640x360 frame and takes the median outermost non-water pixel over 8 rays, and counts all non-water pixels. At radius 0 the proof is 0 platform pixels on the same tick the server reports radius 0. Result: logs/g1_ac8_edge_vs_server.log.
9. HUD digits drawn at 1x logical px (= 3x screen px at 1080p). **PM-approved 2026-10-15.** HUD HP = ceil(HP), so 0 shows only when hp <= 0 (eliminated). **PM-approved 2026-10-15**; covered by T-G1-AC16-hud-hp-rounds-up-0-only-on-elim.
10. HP bar fill = ceil(18 * hp / 100) px per art spec; colours green > 60, yellow 30 < hp <= 60, red <= 30 (thresholds in data/game_rules.json).
11. Ground shadow while in water: shadow is baked into the monkey frames, so the build makes a copy of each sheet with the `shadow` palette colour (#3a2e3f) set transparent and uses it while in water.
12. Props (rock, tree trunk, stump, canopy) are committed but not placed (Amendment C obstacles are Gate 2/3; Gate 1 obstacles would need the unapproved Amendment D).
13. G1-AC14 8p screenshot: 8 monkeys (P1, dummy P2, 6 idle) at start radius 132.
14. G1-AC11/G1-AC16 "readable in grayscale at 1080p": the 1080p proof PNGs are 3x nearest-neighbour copies of in-engine 640x360 frames (identical to the integer-scaled window, see G1-AC3 check on a live 1920x1080 grab).
15. **PM-Q:** Amendment B's tick order puts "monkey movement and friction" before water; Gate 1 order is arena step -> inputs -> move -> water -> 0 HP eliminations/round end, which is consistent. No Gate 2 items built.
