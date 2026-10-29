# Amendment S (requested as "AMEND-Q"; the letter Q is already used by the binding 3D-port amendment) — spell scale ×2.5, D pick, cast/walk, M2/M3 kit

Ruled by Warlock Sage (owner's approver) 2026-10-28 ~5:09 PM PT. Branch g4-spells only.

**Relay note:** Warlock Sage states the owner approved, on 2026-10-16 in Warlock's chat, scaling every spell range and radius by body size: **7/30 ≈ 0.233 WU per Warlock unit** (old conversion was 7/75, so ×2.5). This approval was **relayed by Warlock Sage; the builder did not see the owner's message directly.**

## S1 — Scale (supersedes the spell numbers in AMEND-B, AMEND-L and AMEND-O)
| Value | Old | New (data/ability_data.json) |
|---|---|---|
| Lightning range | 51 WU | **127 WU** (Sage ×1.2 = 152.4) |
| Teleport range | 72 WU | **180 WU** (Sage 216) |
| Coconut Bomb radius | 21 WU | **52 WU**; damage 9.33 centre → 5.6 edge, push 1.10 → 0.66 (exact 1.0990 / 0.6594), linear in edge distance |
| Coconut range | 93.2 WU | **233 WU**; speed **3.89 WU/tick** |
| Bananarang forward speed | 2.34 | **5.85 WU/tick** |
| Bananarang sideways speed | 0.47 | **1.175 WU/tick** |
| Bananarang homing speed | 1.556 | **3.89 WU/tick** |
| Bananarang bounce speed | 0.78 | **1.95 WU/tick** |
| Bananarang turn clamp | 28–75 | **70–187.5 WU** (Sage, data/characters.json: 34–90 → **84–225**) |

Not rescaled (builder's reading: body-, owner- or terrain-based, not "Warlock-unit" ranges) — **flag for Warlock Sage**: Coconut hit radius 4.6 (owner 2× size), Lightning strip r−2.3, own-coconut hit 4.6, Bananarang hit 3.6 / catch 7, Canopy Slam reach r_caster + r_target + 4 and tree reach r + 10, mud shape (60–80 WU), all knockback values, cooldowns.

**Ruling (Warlock Sage, 2026-10-28 ~6:09 PM PT):** body-relative values, knockback, damage, cooldowns and mud sizes stay **unscaled** (the list above is confirmed; no code change). Lightning strip half-width = monkey r − 2.3 WU per data/characters.json: Boulder 6.7, Brutus 6.2, Tuck 5.7, Patch 4.7, Cinder 4.7, Sage 4.2, Flick 3.7, Kip 3.2 (±4.7 holds only for r = 7).

## S2 — D pick
D is a pick between Lightning and Bananarang, **Lightning by default** (AMEND-O G2-AC61). Toggle on the select screen (button "D: …" or the D key) before locking; locks with the monkey. Data: ability_data.json kit.d_pick_options / d_pick_default; hotkey game_rules.json controls.hotkeys.d_pick = D. E is reserved.

## S3 — Cast vs walk (amends AMEND-L G2-AC48 with AMEND-R)
A cast clears any right-click order. Held arrow keys are not cancelled. Instant cast (Lightning, Teleport, Slam key-press): walking continues the next tick. Missile cast (Coconut, Bananarang, 18 ticks): walking pauses during the cast and resumes if the key is still held. (Slam's 12-tick crouch also pauses walking.) Data: ability_data.json casting.

## S4 — Kit per milestone (Warlock Sage design call; AMEND-P stays on hold)
- **M2 (Gate 2):** Coconut (G) and Canopy Slam (F) are starter spells owned from round 1, plus the D pick; Gate 2 ACs D pick, Coconut Bomb combo (Lightning on your own coconut), mud (Q-O11), reticle casting (hotkey → left-click; RMB/Esc/S back out; Slam casts instantly).
- **M3 (Gate 3):** adds Teleport (R) only.
- **Supersedes** the Gate 3 placement of Canopy Slam in the older amendments (AMEND-O and its "Slam in Gate 3 if P is not approved" rule) and in ROADMAP-2026-10-16-warlock-parity.md: Slam is a Gate 2 starter spell. Data: ability_data.json spells_gate / kit.

## Not built yet (open)
A* mud cost ×1.25 (no pathfinding in the build), stored mud fallback layouts (logs FAILED after 256 re-rolls), Bananarang after thrower elimination (despawns), kill credit beyond last hitter, Gate 2 regen perks (Patch, Tuck), server authority for casts, final spell art/FX (placeholder 2D overlay). Mud changes the AC50 large_seeded replay hash (verified: with 0 mud patches it matches baseline).

## CI scope on g4-spells (owner via Projects Manager, 2026-10-28)
G1-AC50 still replays against 1683a51 here, with mud forced to 0 patches (proves movement is unchanged); the mud-on large_seeded replay is checked against the g4 baseline tools/ac50_g4_mud_baseline.log (head 0b7757c). The G1-AC51 freeze does not apply on g4-spells (gameplay changes are intended) and is only reported. Switches: tools/ci_checks.json (absent on q-3d, so q-3d is unchanged).

## S5 — Fireball + quick-cast (OWNER CHANGE 2026-10-28, owner request "lets go back to fireball instead of the coconut … it should be instant as soon as i click … depending where my mouse is"; details ruled by Warlock Sage)
- **Rename:** Coconut → **Fireball** everywhere (data keys `fireball`, `fireball_bomb`, code, UI, tests). Every number unchanged (range 233, speed 3.89, dmg 7, kb 1.10, hit 4.6, cd 288, cast 18). The combo is the **Fireball Bomb** (Lightning on your own Fireball), same numbers and rules as S1. A placeholder scorch mark is drawn where a Fireball hits (ui_layout.json spells_view.scorch_*); final art from Game Art Director.
- **Keys (data, game_rules.json controls.hotkeys):** G Fireball, D pick, F Canopy Slam, R Teleport; swapping G/F is a data-only change.
- **G2-AC48 amended — quick-cast replaces reticle casting:** a hotkey press casts immediately toward the cursor's ground point at that moment. Reticle mode and LMB confirm are removed; no aim-assist. Missiles (Fireball, Bananarang) and Lightning fire along the cursor direction for their full range (Bananarang turns at the max of its turn clamp, 187.5 / Sage 225). Teleport lands on the cursor, clamped to 180 WU (Sage 216) along the line; if that spot is in water or inside an obstacle it steps back along the line (0.5 WU steps, ability_data.json teleport.invalid_step_back_wu) to the nearest valid point. The 18-tick missile windup stays, with the direction locked at keypress; instant spells stay instant; S3 cast/walk rules unchanged. Data: ability_data.json casting. Proof: T-QC-*, T-S3-teleport-*-steps-back.

## S6 — Canopy Slam area x2 (Warlock Sage ruling on owner request 2026-10-28, "Slams area of effect needs to be double the size")
- Blast radius x2: a monkey q is hit when its distance d <= Rs = 2 x (p.r + q.r + 4). The damage/knockback falloff stretches over the new radius (push = base x (1 - (d/Rs)^2)), so damage (10) and push (base 1.1) at every relative distance are unchanged: full push at the centre, the minimum at the edge. View radius fx.r = 2 x (2r + 4) (30-44 WU across the roster).
- Tree reach (p.r + 10), cast delay 12, self damage 2, cooldown 600 unchanged. Data: ability_data.json canopy_slam.blast_radius_mult = 2.0.
- Note: the S4 "reach" (p.r + q.r + 4) was the only Slam radius in the build, so it is the value doubled; there is no separate melee-trigger reach (Slam casts instantly on the caster).
