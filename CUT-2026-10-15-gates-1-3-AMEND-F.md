Decision needed: approve the G1-AC8 edge tolerance.

# Amendment F (Gate 1 AC8 edge tolerance)
- Status: DRAFT. Warlock Sage signed off 2026-10-15 11:10 PM PT, with the per-ray limit tightened to 5 WU and the telegraph rule added. Waiting for the owner's approval.
- Date: 2026-10-15
- Depends on: Amendments A-E (binding)

## Why
QA (run qa/run-2026-10-15-gate1-19829f5.md) failed G1-AC8 at 19829f5. Amendment A requires the drawn edge to sit exactly at the server radius and gives no tolerance. The ±3 WU ruling I gave the builder was never in a cut, so QA was right to reject it. Measured across 360 rays on the platform layer only, the edge is a median 1.2–1.4 WU inside the radius, and the worst ray is 3.9–4.9 WU inside. The cause is the jagged plank rim art. Nothing is drawn outside the radius.

## Change
G1-AC8 (replaces the edge clause in Amendment A):
- Measure on the platform layer only, with monkeys and overlays hidden, along 360 rays at every shrink step.
- Outside the radius: 0 WU on every ray. No platform pixel may be drawn outside the server radius.
- Inside the radius: median 2.0 WU or less, and no single ray more than 5.0 WU. This allows for the jagged rim art.
- Telegraph: the 60-tick telegraph highlight follows the true server ring, not the jagged art.
- Timing: the drawn edge updates on the same frame as the server step.
- At radius 0: the server reports 0 and the same frame shows 0 platform pixels.
- Proof: fixture/test id plus the 360-ray measurement log per step, plus screenshots per step.

## Counts
Unchanged: 22 / 29 / 22.

## Not affected
Gameplay. Water contact is decided by the server radius only, never by pixels.
