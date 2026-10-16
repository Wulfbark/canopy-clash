# Deviations / interpretations (Gate 1)
1. Step log `alive` is the count at the arena-radius phase (phase 1), before that tick's water phase, per tick order. Approved by PM 2026-10-15.
2. Gate 1 sandbox has P1 (keyboard+mouse) and an idle P2 placeholder; gamepad P2 is Gate 2 (G2-AC1).
3. Diagonal displacement over 60 ticks is 74.99976 WU (float32 Vector2), inside the ±0.01 tolerance.
4. Round end (PM ruling 2026-10-15): the round ends when <=1 player remains (survivor or same-tick draw) and the shrink stops then. Consequence: radius 0 is never reached in play (at the 3.5 step dist+7 > 3.5 for everyone), so the round always ends by then. Open item for PM: G1-AC8 and G1-AC10 say "until radius 0".
