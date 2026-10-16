# Art plan — Amendments K and L (binding 2026-10-16)

## Gate 1 (K, G1-AC29): roster idle + run, wired
- **Exists and satisfies it:** `sprites/roster/roster_{name}_sheet.png` (×8, 400x132): rows front/back/side_r, cols idle_0-1, run_0-3, splash_0-3; frame 40x44, anchor (20,38) = shadow centre = collision centre; shadow footprint = r per character; 1px outline; side_l = mirror of side_r (Q-K7). Identity marker = `hud_markers_sheet` on the HUD layer at `roster.marker_offset`; ring = `hud_roster_rings_sheet`.
- **Build needs:** load the per-character sheet by pick; cols 0-1 idle at `roster.sheet.fps`, cols 2-5 run; flip side_r for left-facing; pivot at anchor; marker + HP bar offsets from spec; drop the default `monkey_p*` sheets (K: no default monkey; files kept, not loaded). Register rows retagged to G1-AC29.
- 720x405 check dropped (L). Readability is now proofed at 640x360 ×3 only.

## Gate 1 (K G1-AC30/31): select cards — NEW
- `sprites/ui/ui_select_cards_sheet.png` 400x1200: 100x150 card, rows = 8 characters, cols normal / highlight / locked / taken (greyed 1-px shadow checker). Header band in dom colour + fur stripe; portrait = front idle_0 at ×2; text panel blank. **All card text is engine-rendered** exactly per K "Card texts" (no text in art). Layout 4x2 fits 640x360 (see mockup).

## Gate 1 (L G1-AC36/37): move marker, edge arrows, telegraph arrow — NEW
- `ui_move_marker_sheet.png` 68x11: 4-frame shrinking green ellipse 17x11, pivot (8,5); also valid on water.
- `ui_edge_arrows_sheet.png` 416x104: 13x13, pivot (6,6), rows = characters, 32 pre-rasterised directions (11.25° steps; no runtime rotation → no NN rotation mush). Fur fill, **foam rim** and dom-colour core.
- `ui_edge_arrow_tintable.png` 416x26: row 0 white fill mask (multiply by fur colour), row 1 untinted foam rim + outline.
- `ui_telegraph_arrow_sheet.png` 416x26: red/pulse 2 frames × 32 dirs, white rim, dashed foam tail (shape cue differs from monkey arrows).

## Gate 2 (G2-AC49): reticle — NEW; full frame set — EXISTS
- `ui_reticle_sheet.png` 68x17: point_0/1 (white corner brackets + dot), hover_0/1 (red tight brackets + cross), 17x17, pivot (8,8).
- Full frame set: roster sheets already have splash_0-3 (all 3 views) plus `roster_{name}_crouch_sheet` and per-size `roster_{name}_water_tint`. **Not yet drawn:** elimination/KO frames and hit/knockback reaction frames (K says "splash/elimination and the rest"; splash_3 = fully sunk can serve as elimination for water deaths only).

## Conflicts / risks with spec
- **Dark fur vs dark water:** Cinder fur vs water_deep Δlum 1.0, Boulder 16.0, Brutus 18.4, Flick vs water 3.8. A pure fur-coloured arrow would vanish → every arrow gets a foam rim (Δ 187.6 vs water_deep) + outline; fill stays fur colour per L.
- **Arrow identity clashes:** fur gray pairs Boulder–Brutus 2.4, Tuck–Kip 2.0, Tuck–Sage 9.5, Sage–Kip 11.5; Brutus and Cinder share dark grey fur + orange dom. Cores help in colour (Boulder red vs Brutus/Cinder orange), but **Brutus vs Cinder arrows are not separable**. Recommend the build draws the player's HUD marker glyph beside each edge arrow (no new art; a spec change for owner/PM).
- **Angle within 1° (G1-AC35/37):** pre-rasterised art is ±5.6°; the arrow's position on the edge carries the exact angle. If QA reads sprite orientation, the engine must rotate the tintable arrow instead.
- **R 336 platform:** tiles/rim/seam strips tile procedurally; Python stand-in renders R 288/336 in the panned 640x360 view fine (mockups). No new tile art needed.
- 640x360 ×3: all new mockups have 0 non-uniform 3×3 blocks.

## Fix C — select cards + 5x7 bitmap font (PM-approved 2026-10-16)
- 6 px vector card text (Godot fallback font, AA) failed legibility: cap 4 px, x-height 3 px, 168 AA colours in the panel, 1/l/I and e/a/s indistinguishable.
- `ui_select_cards_sheet.png` re-laid (sheet 400x1200, rows/cols/states unchanged): header band 2,2 96x13; fur stripe 2,15 96x2; portrait box 8,17 84x45 with front idle_0 at **1x**, origin 30,17; text panel 6,64 88x82; locked tick 78,23. Spec `ui.cards.layout` (existing `portrait_box`, `text_panel` values updated, keys unchanged).
- Font `ui_font_5x7.png` (96x54 atlas, 16x6 cells of 6x9, ASCII 32-126, 76 glyphs, fx_white, no AA) + `ui_font_5x7.json` metrics: advance 6, line height 9, ascent 7, descent 2, baseline 7, glyph 5x7, x-height 5. Spec `ui.font_5x7`.
- Text: name upper-case at 5,4 (max 88 px); body = K card text exactly, word-wrapped to 84 px at 8,67, pitch 9: 5-7 lines, bottom ≤ 130 of panel bottom 146; no overflow (verifier).
