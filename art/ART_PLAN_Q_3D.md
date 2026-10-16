# Canopy Clash: 3D art plan (Amendment Q, binding 2026-10-16 11:03 AM PT)
Owner: Game Art Director. Status: PLAN ONLY, rev 2 (2026-10-16 ~11:10 AM PT: PM bot answers to section 9 folded in). No models are built yet. Nothing in this doc changes a gameplay number (Invariant Q1); every size below is cosmetic and sized to the existing collision radii in WU.
Sources read: `CUT-2026-10-15-gates-1-3-AMEND-Q.md` (incl. owner answers Q-A1..Q-A7), `art/STYLE_GUIDE.md`, `art/palette.json`, `art/spec.json`, `art/ROSTER_STYLE_SHEET.md`, `ASSET_REGISTER.md`.

## 0. Ground rules carried over
- 1 WU = 1 Godot unit; the ground is y = 0; world (x, y) WU maps to (x, 0, y). Model footprints match collision radii exactly (G1-AC22 footprint ring test).
- Palette stays locked: every material colour comes from `art/palette.json` (no new hex without a palette amendment). Luma = Rec.709 on sRGB 0-255, as today.
- Readability beats detail. Grayscale readability is a hard check, not a nice-to-have.
- Fairness: collision radius and HP come from data only; model size, height and animation never feed the simulation.

## 1. 3D style
- **Low-poly, flat-shaded**, faceted, no textures except one 1D/2D **palette atlas** (`art/src3d/palette_atlas.png`, one texel per palette id, nearest filter). UVs point at swatch centres, so a material colour is exactly a palette hex.
- **Material model:** Godot StandardMaterial3D, unshaded = off, roughness 1, metallic 0, no specular, vertex colours off, albedo from the atlas. Team/identity colours use per-instance shader parameters (section 2.5), not separate textures.
- **Colour roles (palette-derived):**
  | role | palette ids | used on |
  |---|---|---|
  | fur base / shade | per-monkey `fur`, `fur shade` (roster table) | body, limbs, tail |
  | skin | `skin` | muzzle, palms, ears, belly |
  | costume dominant / accent | per-monkey dominant / accent | coat, poncho, belt, crown |
  | identity (team tint) | the 8 player colours | scarf band + ground ring (tint slot) |
  | ground | grass ids from AMEND-N (`grass*`), `sand`, mud ids | island top, shore, mud |
  | water | `water_deep`, `water`, `foam` | water plane, foam shader |
  | wood / stone | `wood`, `wood_dark`, stone ids | trunks, wreck, rocks |
  | FX | `fx_white`, coconut ids, `fx_*` | particles, flash |
  | shadow | `shadow` | blob decal under monkeys (in addition to the sun shadow) |
- **Camera readability (Q-A1/Q-A3; the Q file is now fixed to this spec):** perspective, ~70° FOV, 56° pitch, yaw 0, no rotate or zoom. At 56° we see tops and fronts: heads, shoulders and the top of costumes carry the silhouette, so identity shapes go on the **top and front** (crown, hat brims, shoulder width, tail curl), not the back.
- **Light (Q-A5):** one fixed directional sun, one shadow, plus flat ambient. Sun at azimuth 135°, elevation 50° (PM-agreed; pending the builder's confirmation, builder owns the light) so contact shadows fall down-right and never hide the monkey's front. Ambient high enough that the shadowed side stays readable (visual check).
- **Outline replacement:** 2D used a 1 px outline. In 3D: a dark inverted-hull shell (`outline` colour, 0.35 WU, monkeys and coconut only) to keep silhouettes crisp against grass. The shell counts inside the 1,500 monkey cap (PM, OQ-7), so body budget is ~half the cap; see 2.2. Fallback if too costly: none on props.
- **Ground contact:** every monkey keeps a `shadow`-coloured blob disc at its collision radius (G1-AC11) under the real sun shadow.
- **Native-resolution 3D (Q-A2):** MSAA off for proofs; no post FX, SSAO, SSR, GI (Out per Q).

## 2. Monkey models (8 roster monkeys)
### 2.1 Silhouette distinctness from the camera view
- Carry over the pass-2 silhouette concepts from ROSTER_STYLE_SHEET.md, re-read for a 56° top-front view:
  | monkey | r (WU) | key 3D silhouette | top-view cue |
  |---|---|---|---|
  | Boulder | 9.0 | low round ball, short legs | widest round disc |
  | Brutus | 8.5 | V torso, fists out wide | broad shoulders + 2 fist knobs |
  | Tuck | 8.0 | wide flat box on corner legs | square top |
  | Patch | 7.0 | bell poncho, forward hunch | cone/bell top |
  | Cinder | 7.0 | narrow coat, arms out, hands raised (T) | thin bar + raised hands |
  | Sage | 6.5 | slim, tall, belt | tall head, ring belt |
  | Flick | 6.0 | flared high jacket, long legs, 4-spike crown | 4-spike star |
  | Kip | 5.5 | small, big ears, long curled tail | ears + tail curl |
- Brutus vs Cinder (worst in 2D side view, 0.645; also similar fur) gets the most separation: Brutus = width, Cinder = height (raised hands + taller coat).
- **Check (scripted):** render each monkey's silhouette mask from the gameplay camera (70° FOV, 56° pitch) at screen centre and at the 4 screen corners (perspective distorts edges), idle_0 and run_1, 8 yaw facings (0..315°). Pixel IoU aligned at the projected anchor, every pair ≤ 0.75 (same target as 2D). The top-down orthographic proof render stays for AC8, AC38 and AC39 only.

### 2.2 Triangle budgets (AC54 cap: monkey ≤ 1500 tris, incl. hull and accessories)
| monkey | body | accessories | outline hull | total budget |
|---|---|---|---|---|
| Boulder | 640 | 60 | 700 | **1400** |
| Brutus | 620 | 100 | 720 | **1440** |
| Tuck | 620 | 80 | 700 | **1400** |
| Patch | 600 | 120 | 720 | **1440** |
| Cinder | 600 | 120 | 720 | **1440** |
| Sage | 580 | 80 | 660 | **1320** |
| Flick | 580 | 140 | 720 | **1440** |
| Kip | 560 | 100 | 660 | **1320** |
Headroom ≥ 60 tris on every monkey. If the hull is dropped, body may grow, never past 1500 total. Shared LOD: none (8 monkeys max, small screen).

### 2.3 Rig and bone list (one shared skeleton, per-monkey bone lengths)
26 deform bones + 2 sockets, 4 weights max per vertex (Godot default):
`root` (on ground, at anchor; never animated in translation by gameplay) → `hips` → `spine` → `chest` → `neck` → `head` → `ear.L`, `ear.R`, `jaw`;
`chest` → `shoulder.L/R` → `upper_arm.L/R` → `forearm.L/R` → `hand.L/R`;
`hips` → `thigh.L/R` → `shin.L/R` → `foot.L/R`;
`hips` → `tail.01` → `tail.02` → `tail.03` → `tail.04`;
sockets (non-deform): `socket_marker` (above head, for the 2D marker unproject and HP bar height h), `socket_hand.R` (coconut / bananarang hold).
Bone names are identical across all 8 so one AnimationLibrary retargets to all; per-monkey proportions via rest pose only.

### 2.4 Animation list (carried over from the 2D sheets + Q additions)
| clip | 2D source | frames → 3D | loop | notes |
|---|---|---|---|---|
| idle | idle_0-1 | 2 keys, 1.0 s | yes | breathing + tail sway; idle_0 is the portrait bake pose (AC30/31, 84x45) |
| run | run_0-3 | 4 keys, cycle per data run speed | yes | the strengthened 2D run (approved) is the reference |
| splash | splash_0-3 | 4 keys | no | sink to y < 0 is cosmetic; water tint carried as material param |
| eliminate | new (Q, G1-AC11) | ~0.6 s | no | KO/hit-reaction stays out of scope; this is the minimum Q asks |
| crouch | crouch_0-2 | 3 keys = 12 ticks | no | Slam tell (Gate 2/3); strengthened Sage crouch is the reference |
| throw | Coconut cast (AMEND-O) | short | no | Gate 2+, milestone 7 |
| bananarang | (AMEND-O) | short | no | Gate 2+, milestone 7 |
| teleport_out / teleport_in | Gate 3 Teleport art (G3-AC16) | short | no | milestone 7 |
Lightning is instant (no cast clip; FX only). Direction rows (front/back/side) disappear: the model yaws to facing.

### 2.5 Team-colour / tint slots
Per-instance shader params on one shared monkey shader (no per-player material copies):
- `tint_identity` — scarf band across the chest + ground ring; one of the 8 player colours (luma spaced ~28 steps, STYLE_GUIDE).
- `tint_dominant`, `tint_accent` — costume colours per monkey (roster table); fixed per monkey, exposed so costumes (Gate 5) can swap later.
- `tint_fur`, `tint_fur_shade`, `tint_skin` — per monkey.
- `water_tint` (0..1) — splash darkening, reuses the 2D water-tint values from spec.json.
- `flash` (0..1) — hit flash to `fx_white`.
The overhead identity marker stays a **2D glyph** (circle, square, triangle…) projected from `socket_marker` (section 6), so grayscale identity does not depend on 3D at all.

## 3. Obstacles, terrain and FX models
| asset | footprint / size (WU) | tri budget | AC54 class | notes |
|---|---|---|---|---|
| island platform | disc cut by shader at the server radius | ≤ 2000 (grid for grass variation) | terrain (PM-accepted) | `platform.gdshader` contract; ≥ 128 rim segments or shader cut |
| rim / shoreline | sand band + foam | ≤ 512 (ring strip) + shader | terrain (PM-accepted) | AC8 headroom; rim drawn over mud |
| water plane | covers view | 2 + shader | terrain | foam/ripple in shader, palette water ids |
| ring telegraph | shader on platform | 0 | — | 12 WU rings, server radius driven; AC38 darkening on top-down proof render |
| mud blob | 3-5 overlapping circles, 60-80 WU | ≤ 300 per blob (decal mesh, +0.02 WU) | terrain (PM-accepted) | built from `proposals/O-reference-fallback-layouts.json` shapes; connected, re-rolled per AMEND-O |
| rock | r 10 | ≤ 400 (+ sink/telegraph via shader) | obstacle ≤ 800 | |
| boulder (large rock) | per data | ≤ 600 | obstacle ≤ 800 | |
| tree trunk / stump | r 6 | ≤ 300 trunk, ≤ 200 stump | obstacle ≤ 800 | damaged state = stump swap |
| tree canopy | per spec | ≤ 500 | obstacle ≤ 800 | fades to ≤ 50% alpha when a monkey is under/behind it (AC22) |
| palm | per spec | ≤ 1200 | palm ≤ 1200 | trunk + 5-6 fronds |
| wreck | per spec | ≤ 800 | obstacle ≤ 800 | |
| grass tufts (decor) | — | ≤ 24 each, instanced | terrain | tall grass still deferred (Amendment M) |
| coconut | hit r 4.6 (AMEND-O 2x) | ≤ 80 (+ hull 80) | obstacle | arc height cosmetic |
| coconut bomb FX | — | particles: quads/tetra ≤ 16 tris each, ≤ 64 live | FX | flash, shards, milk splash, dust ring; shake is camera-side (builder) |
| scorch crater | — | decal ≤ 64 | FX | stepped dither fade over 600 ticks (PM ruling) |
| debris chunks | — | ≤ 40 each, set ≤ 240 | FX | sink/splash particles |
| splash | — | particle quads + ring mesh ≤ 128 | FX | foam ring + droplet crown |
| hit spark, knockback lines | — | 2 tris per card | FX | flat billboard cards, palette colours, fixed frame timing, render deterministically (PM, OQ-5) |

## 4. Pipeline
- **Source:** one `.blend` per asset in `art/src3d/<kind>/` (kinds: `monkey`, `obstacle`, `terrain`, `fx`), generated by `art/tools/gen3d.py` run as `blender -b --factory-startup -P art/tools/gen3d.py -- --asset <id>`. Deterministic: fixed seeds, no timestamps; rerun hash must match (AC54). Hand-made assets (PM, OQ-2): a committed hand-made `.blend` with its own register row plus a scripted, reproducible export (`gen3d.py --export-only`) also satisfies G1-AC54.
- **Export:** glTF 2.0 binary `.glb` next to the blend: `art/src3d/<kind>/<id>.glb`. Export settings fixed in the script: +Y up, apply modifiers, no cameras/lights, animations as NLA clips named per 2.4, no Draco compression, embedded palette atlas or shared external atlas (one copy).
- **Naming:** `mon_<name>` (mon_boulder…mon_kip), `mon_rig` (shared armature + animation library), `obs_rock`, `obs_boulder`, `obs_trunk`, `obs_stump`, `obs_canopy`, `obs_palm`, `obs_wreck`, `ter_platform`, `ter_rim`, `ter_mud_<layout>`, `fx_coconut`, `fx_bomb_*`, `fx_crater`, `fx_debris`, `fx_splash`. Placeholders end in `_ph` (e.g. `obs_rock_ph`).
- **Godot import (builder owns the .import files; recommended values):** Scene import, root type Node3D, meshes: generate LODs off, shadow meshes on, lightmap UV off; materials: use external / keep on reimport off; animation: import on, FPS 60 (ticks), loop mode set per clip; atlas texture: filter nearest, mipmaps off, compress lossless. Scene paths fixed so milestone 6 swaps by path.
- **Register rows (one per file):** existing columns kept (`asset id | path | type | AC | status | origin | rights / licence | dependencies | sha256 (12) | added | commit`). Now with a `tris` column (PM, OQ-4; added in rev 2): the triangle count for mesh rows, `-` for non-mesh rows. `dependencies` names the `.blend` source and Blender version; `.blend`, `.glb` and the atlas each get their own row so the hash check covers them. The verifier finds `tris` by header name, requires an integer on `.glb` rows, and still passes on registers without the column.

## 5. CC0 placeholder policy (Q-A6)
- Allowed only for placeholders; final assets are originals. Every CC0 file gets its own register row with: origin URL, author, licence `CC0-1.0`, download date, sha256, status `placeholder (CC0)`, and asset id ending `_ph`.
- CC0 files keep their tri budgets and get recoloured to the locked palette (or are not used). No CC-BY, no marketplace, no "free for personal use".
- A CC0 placeholder may not ship as a final: AC29/AC22 re-shoots require originals.
- Preferred order: my scripted procedural blockouts first (they are originals and need no licence), CC0 only where a blockout reads badly (likely palms and the wreck).

## 6. What stays 2D (Q-A7) and what is superseded
- **Stays 2D (live):** UI font (`ui_font_5x7`), select cards and the Lightning/Bananarang toggle, shop, scoreboard, HUD icons, HP bars, edge arrows and Brutus/Cinder marker glyphs, identity markers, move marker, telegraph arrow, preview/mockup tooling.
- **Superseded by 3D (kept byte-identical in the repo, not deleted):** world sprites — `art/sprites/monkey/*`, `art/sprites/roster/*` sheets (turnarounds stay as the modelling reference), `art/sprites/tiles/*`, `art/sprites/props/*`, `art/sprites/arena/*` (rim strip, ring fx), world `art/sprites/fx/*` (splash, hit, knockback, coconut/bomb, crater, teleport). Their register rows get status `superseded by AMEND-Q 3D (kept, used by the 2D build 1683a51 until the port)` **at milestone 6 swap-in**, not now: the 2D build is still the QA baseline (Q-A4) and the AC50 reference, so flipping statuses today would mislabel live files.
- The 2D generators stay; they keep producing the UI and the AC30/31 portrait frames until the bake step replaces portraits.

## 7. Milestones (after the builder's placeholder milestone)
Builder milestones 1-5 run on Godot primitives (Q). Art starts in parallel but lands only after milestone 5:
| step | when | deliverable | checks |
|---|---|---|---|
| A0 | now | this plan; Blender 4.5.3 headless + glTF validator installed on my box | — |
| A1 | during builder M1-M5 (off the live paths) | `gen3d.py`, palette atlas, scripted **blockouts** of all 8 monkeys + rig + idle/run/splash/eliminate, rock, trunk/stump, canopy, palm, wreck, mud blobs, coconut, platform/rim | tri counts, validator, IoU, luma |
| A2 | after builder M5 (Gate 1 3D on primitives to QA) | review renders from the real camera; owner/PM look approval | grayscale lineup |
| A3 | milestone 6 | swap-in by scene path; register rows; superseded statuses flipped on 2D world sprites | full check suite + AC11/22/29 re-shoots (builder) |
| A4 | modeller pass (if approved) | hand-refined monkeys replacing blockouts, same names/rig | same suite |
| A5 | milestone 7, per gate | Coconut/bomb/crater, Lightning, Teleport, Slam FX in 3D | same suite |

### Scripted checks (all runnable on my box)
1. **Tri count / budget:** Blender `-b` script per `.glb` (evaluated mesh) + independent count from the glTF accessors; fail over budget.
2. **glTF validity:** Khronos `gltf-validator` (npm), 0 errors required, warnings listed.
3. **Reproducibility:** run `gen3d.py` twice, sha256 identical (AC54).
4. **Silhouette IoU:** Blender renders (Workbench, flat, mask) from the gameplay camera spec at centre + corners, 8 facings; all pairs ≤ 0.75.
5. **Grayscale readability:** Rec.709 grayscale renders of the lineup and arena for a **visual** check only (PM, OQ-6: no numeric thresholds). The one numeric gate is AC38 (N-QC1/N-QC2) on the shadowless top-down orthographic proof render; that render also serves AC8 and AC39.
6. **Palette lock:** every material colour / atlas texel is a palette.json hex.
7. **Footprint:** XZ bounds / ring test vs collision radius (AC22).
8. **Register:** existing `verify_and_preview.py` hash check by header name covers every new row.
Caveat: these are Blender renders approximating the Godot camera. Final proof shots are the builder's Godot Xvfb captures.

## 8. What I can produce by script vs what needs a person
- **Verified today (2026-10-16 ~11:05 AM PT):** Blender is not in Debian trixie apt, but the official Blender 4.5.3 LTS Linux build installs and runs headless on my box (`blender -b`, bpy, primitive → `.glb` export OK, Workbench and Cycles CPU renders OK). Khronos glTF validator 2.0.0-dev.3.10 runs via npm and passed the test file with 0 errors. No GPU; EEVEE was not tested.
- **By script, honestly good enough:** palette atlas, platform/rim/water meshes, mud blob meshes from the layout JSON, rocks, stumps, trunks, coconut, debris, particles, crater decals, wreck blockout, palm (procedural fronds), the shared rig and simple keyframed idle/run/splash/eliminate/crouch, all checks above, portrait bakes.
- **By script, placeholder quality only:** the 8 monkeys. Procedural low-poly (metaballs/primitives + decimate + auto-weights) will hit budgets and IoU, but faces, hands and appeal will look like blockouts. Animation will be serviceable, not expressive.
- **Needs a modeller or the user's tool:** final monkey sculpt/retopo, hand weight painting, expressive animation polish, any character appeal pass. If the user has a generator (e.g. a 3D-capable tool in the connected apps), its output still needs a licence check and retopo to budget.

## 9. Answers from PM bot (2026-10-16)
- **OQ-1** Q file fixed to perspective, ~70° FOV, 56° pitch; top-down ortho proof render kept for AC8/AC38/AC39. (Canopy Clash owns the Q file.)
- **OQ-2** Hand-made `.blend` + scripted reproducible export satisfies G1-AC54 if the source is committed and has a register row.
- **OQ-3** Terrain budgets accepted: platform 2,000, rim 512, mud blob 300.
- **OQ-4** `tris` column added to ASSET_REGISTER.md (`-` for non-mesh); verifier reads it by header name, backward compatible.
- **OQ-5** Hit sparks and knockback lines: flat billboard cards, deterministic.
- **OQ-6** No grayscale thresholds; readability is visual. Only numeric gate: AC38 (N-QC1/N-QC2) on the shadowless top-down proof render.
- **OQ-7** Outline shell counts in the 1,500 cap.
- **OQ-8** Sun azimuth 135°, elevation 50°, pending builder confirmation.
- **OQ-9** Modeller / user tool for finals: **still open, waiting on the owner.**

## 10. Blocked
- Model building waits for this plan to be accepted and for the builder's placeholder milestone (Q-A4 also holds the port until 2D Gate 1 QA on `1683a51` is done).
- Final-quality monkeys are blocked on OQ-9 (no modeller today).
- Superseded register statuses wait for milestone 6 (section 6).
