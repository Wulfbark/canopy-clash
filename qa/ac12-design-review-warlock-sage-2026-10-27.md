# G1-AC12 camera design review: Warlock Sage, 2026-10-27 (PT)
Build: 1683a51 (2D Gate 1). Inputs: qa/run-2026-10-16-gate1-1683a51.md and qa/evidence/g1-1683a51/** (E/ below).
Spec: L G1-AC12 ("pan camera with edge arrows"; proof = video + written owner sign-off), L G1-AC14/AC33/AC37 + YAML camera block, M addendum AC35 + M-QC1 + M-QC2, N G1-AC12 (telegraph unchanged), O (camera unchanged, line 200).
Scope: this is a design review only. The owner still signs off AC12, and AC10 remains the owner's.

## Overall: PASS (design review). No requirement fails. Two minor items have no evidence, and there is one readability note. None of these block the review.

| # | Requirement (source) | Result | Evidence |
|---|---|---|---|
| 1 | Warlock controls copy: arrow keys + edge-scroll pan, S = stop, W/A/D don't move (L table/YAML, AC4) | PASS | E/tests.log T-G1-AC4-S-is-stop-D-is-hotkey-not-move, T-G1-AC34-S-halts; E/logs/qa_live_2p_actions.log (Right, edge left, w) |
| 2 | Pan 4 WU/tick for arrow keys and edge-scroll (60 ticks = 240 WU) (L AC14) | PASS | tests T-G1-AC14-arrows-60-ticks-240, -edge-scroll-60-ticks-240; live log cam 176→420 after Right 1 s, back to 176 by edge-left (E/logs/qa_live_2p.log ticks 450–630) |
| 3 | 640x360 logical view, integer scale, no zoom (L AC14) | PASS | T-G1-AC14-640x360-integer-no-zoom; client line "logical_view=640x360 integer_scale"; all shots 640x360 |
| 4 | No drag, no snap key (L AC14/YAML) | NO EVIDENCE (minor) | No dedicated test or log. The live action log uses only the arrow keys and edge-scroll. |
| 5 | Camera centre clamped at start radius + 24 WU (2p 312) (L AC14, Q-L5) | PASS | T-G1-AC14-stops-at-312; fixture views P clamp (e.g. --cam=540:400 → P(220,220), E/logs/g1_ac37_telegraph_arrow_client.log) |
| 6 | Edge-scroll off when window unfocused (Q-L6) | PASS | T-G1-AC14-unfocused-no-edge-scroll |
| 7 | Starts on own monkey each round / at countdown start (Q-L5, AC33) | PASS | T-G1-AC14-round-start-centre-own-monkey; live "start_on_own_monkey=(176,180)" with cam=(176,180) at tick 30 |
| 8 | Camera client-only; sim hash unchanged with 600 ticks of pan (L AC14) | PASS | T-G1-AC14-sim-hash-identical-with-600-ticks-pan |
| 9 | Edge arrow per off-screen monkey, one rotated tintable sprite, gone when on screen, angle ≤1° (L/M AC35) | PASS | T-G1-AC35-tintable-rotated-not-32dir, -no-arrow-when-on-screen, -M-bearings-0-13-45-137-359-within-1deg |
| 10 | Player glyph next to every arrow, correct player (M AC35/AC36) | PASS | T-G1-AC35-M-...-glyph-is-player, T-G1-AC36-M-glyph-art; shots/qa_arrows_8bearing_gray.png (8 distinct glyphs, viewed); arrow logs glyph=pN |
| 11 | Group within 3° on shared circular-mean line, incl. 0° wrap; 3.5° not grouped (M-QC1/QC2) | PASS | E/ac35_qa_measure.txt (7-off mean 64.38°, wrap 358.5/1.5 → 0.00°); T-G1-AC35-M-QC1-bearings-3.5-apart-not-grouped |
| 12 | Spacing = sprite length + 2 px (13+2=15), no overlap (M-QC2) | PASS | ac35_qa_measure.txt spacings 15.7 / 15.0 / 15.0×7, overlap NONE; 8-bearing shot viewed: clean column |
| 13 | Nearest at edge; ≤3 px perpendicular (M-QC1/QC2) | PASS | max perpendicular offset 0.43 / 0.00 / 0.00 px; wrap nearest at x = right edge −10 (E/logs/qa_arrows_wrap_color.log) |
| 14 | Proof shots for 1, 2 and 7 off-screen, colour + grey (M AC35 proof) | PASS with note | 1-off and 7-off present (viewed qa_arrows_7off_color.png). The qa_arrows_2off fixture drew only 1 arrow, so the 2-off case is covered by the wrap capture (2 arrows + glyphs). I accept the substitute, but recommend re-cutting a true 2-off fixture. |
| 15 | Telegraph arrow: shown ticks step−60..step−1 only when no part of ring is on screen, angle to nearest ring point ≤1°, client-only (L AC37) | PASS | T-G1-AC37-arrow-ticks-step-minus-60-to-minus-1, -no-arrow-when-ring-visible, -angle-within-1deg n=180; shots/g1_telegraph_arrow.png (viewed) |
| 16 | Telegraph mechanics unchanged (60 ticks, server ring) (N AC12) | PASS | live log telegraph start 138 → step 198; AC38 covered separately |
| 17 | AC12 proof: video/recording | PASS | shots/qa_live_2p.mp4 (30 s; arrow-key + edge panning in action log) |
| 18 | AC12 proof: written owner sign-off | NO EVIDENCE (owner item) | Not a design item. Only the owner can provide it. |

## Readability note (not a spec fail)
In g1_telegraph_arrow (tick 4320), the telegraph arrow is drawn at the same screen point as monkey p2's arrow ((370,230) in the log; the top edge in the shot). Both arrows point the same way, so the telegraph arrow is partly hidden. The spec doesn't cover this. Recommendation for later: offset the telegraph arrow along the edge or draw it on top with its own tint. Track it as a polish item, not a Gate 1 blocker.

## Verdict
The design review passes for G1-AC12 (pan camera with edge arrows) at 1683a51. The owner's written sign-off is still required.
