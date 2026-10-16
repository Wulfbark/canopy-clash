# Deviations / interpretations (Gate 1)
1. Final shrink with 0 alive: interval = round_half_up(600*sqrt(0)) = 0, so remaining steps fire on consecutive ticks. Formula followed literally; only reachable after everyone is out. Needs PM ruling (round end is Gate 2).
2. Step log `alive` is the count at the arena-radius phase (phase 1), before that tick's water phase, per tick order.
3. Gate 1 sandbox has P1 (keyboard+mouse) and an idle P2 placeholder; gamepad P2 is Gate 2 (G2-AC1).
4. Diagonal displacement over 60 ticks is 74.99976 WU (float32 Vector2), inside the ±0.01 tolerance.
