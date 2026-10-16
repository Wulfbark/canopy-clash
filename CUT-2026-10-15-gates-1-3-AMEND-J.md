# Amendment J: Gate 1 corrections found by QA (camera centre, end tick)
- Status: BINDING. Owner approved 2026-10-16 1:33 AM PT after Warlock Sage sign-off (order J, K, L).
- Source: QA run qa/run-2026-10-16-gate1-c9755d0.md (head c9755d0). AC5 ruled PASS by QA under the binding text; no change.

## J1. G1-AC23 camera centre (supersedes G item 4 centre)
The 720x405 view is centred at (320, 180.5), because 405 is odd and a whole-pixel centre is needed. Pass criteria: the full platform is visible plus at least a 10 WU margin on every side; no pan or zoom. Measured at c9755d0: margins 11/10 (top/bottom).
Proof: screenshot (4p and 8p fixture at 1920x1080) plus fixture/test id.

## J2. G1-AC10 worst-case end tick (supersedes G's 5412)
With H's solid bodies (r = 7), two idle monkeys can't both sit at the centre, so G's 5412 can't happen. The worst-case end tick for 2 idle monkeys at R168 is 5073 (84.6 s), measured by a deterministic fixture. AC10 also still needs the owner's playtest sign-off.
Derivation: 5073 is the tick at which the last ring reaches a monkey sitting 7 WU off centre (body radius 7). Recompute it if radii change.
Proof: fixture id plus server log showing tick 5073, plus the owner's playtest sign-off.

## Counts
No ACs added or removed. Gate 1 25, Gate 2 40, Gate 3 25, total 90.
