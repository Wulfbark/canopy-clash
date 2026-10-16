# Roster sprite plan (Amendment I, Gate 2 / G2-AC46)
Machine-readable: `spec.json` → `roster`. The generator is `tools/roster.py`, called from `tools/gen_art.py`. Checks are in `tools/verify_and_preview.py`.

## Files (per monkey: boulder, brutus, tuck, patch, cinder, sage, flick, kip)
| file | size | layout | status |
|---|---|---|---|
| `sprites/roster/roster_<name>_turnaround.png` | 120x44 | front_idle, back_idle, side_r_idle (40x44 each) | **done (first pass)** |
| `sprites/roster/roster_<name>_sheet.png` | 400x132 | rows front/back/side_r × idle_0-1, run_0-3, splash_0-3 (same columns as `monkey_p*_sheet`) | planned |
| `sprites/roster/roster_<name>_crouch_sheet.png` | 120x132 | rows front/back/side_r × crouch_0-2 (same timing as `monkey_crouch_*`) | planned |
- Frame 40x44, **anchor (20,38)** = shadow centre = collision centre. 1 WU = 1 px.
- Frame counts and fps match the default monkey: idle 2 @ 4 fps, run 4 @ 10 fps, splash 4 @ 10 fps once, crouch 3 over 12 ticks.
- The total when complete is 8 × 2 sheets = 16 files, plus the 8 turnarounds, which are kept as reference.
- The default `monkey_p{1-8}_sheet.png` and `monkey_crouch_p{1-8}_sheet.png` stay for Gate 1 and are not modified.

## Player identity with costumes
- Roster sprites are **costume-only, one sheet per character, not per player**: 8 sheets instead of 64. Nothing player-specific is baked in.
- Identity is drawn by the engine on top:
  1. `hud_markers_sheet` (player colour plus a unique shape) at `roster.marker_offset[name]`, relative to the anchor, on the HUD layer above canopies.
  2. The HP bar is placed above the marker (marker offset − 6 px).
  3. Planned: a 1px player-colour ground ring at radius r around the shadow (to be made in the next pass). It also shows the per-character hitbox.
- Costume hues that overlap identity colours are listed in `ROSTER_STYLE_SHEET.md`. Identity never depends on hue, because the marker shape is unique per player.
- Duplicates (8 Kips) differ only by marker and ring. That's the intended reading under the owner's free-pick rule.

## Engine import
These are the same settings as `SPRITE_SPEC.md`: nearest-neighbour filtering, no mipmaps, lossless compression. The 720x405 camera is a non-integer ×2.667 nearest-neighbour scale (Amendment G). Expect 1-px wobble on thin details; the first-pass lineup is checked at that scale (`preview/roster_lineup_cam720x405_at1080p*.png`).

## Order of work
1. **Done:** style sheet, palette, front/back/side idle turnarounds, lineups (1x, camera scale, gray, silhouettes), IoU metric.
2. Silhouette pass 2: bring the worst pair IoU to ≤ 0.75 or lower (Boulder–Cinder front, Tuck–Patch side). Get owner/Art sign-off on the turnaround.
3. Full sheets for Patch (the default pick) first, then Kip and Boulder (the size extremes, to test hitbox reading), then Brutus, Tuck, Cinder, Sage and Flick.
4. Crouch sheets for all 8 (Brutus's crouch is the strongest, since his Slam perk is 12 dmg).
5. Identity ground-ring sprite (per r, 8 radii) and the marker-offset table finalised from the full sheets.
6. Proof per G2-AC46: screenshot of all 8 in colour and grayscale from the build, plus register entries and commit SHA.

## Status (2026-10-16)
Pass 3 done: full sheets, crouch, per-size water tint, and player-colour ground rings built and verified (see ROSTER_STYLE_SHEET.md, pass 3). Not committed.
