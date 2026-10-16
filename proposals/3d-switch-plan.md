# Canopy Clash: 2D to 3D switch plan (PROPOSAL, planning only)

Status: draft for PM bot to turn into an amendment. Owner approved **planning only** (2026-10-16). No game code changes. QA is on the 2D Gate 1 at `1683a51`; nothing here touches it.
Base: Godot 4.7.2 (pinned, `ENGINE_VERSION`), BRIEF, CUT + AMEND A-O, DEVIATIONS, ASSETS, `scripts/`.

Owner direction (via Warlock Sage): 3D models/particles for monkeys, rocks, boulders, trees, palms, wrecks, grass, mud, water, platform, spell FX. Fixed tilted top-down camera like WC3; controls and camera behaviour as approved (Amendment L), no zoom. Simulation stays flat; every approved number carries over; arcs are cosmetic. UI stays 2D.

## 1. Renderer: **Compatibility (OpenGL 3.3 / GLES3)**
- **Why:** low-poly flat/toon shading needs no Forward+ features (SDFGI, volumetrics, clustered lights). Compatibility runs on software GL (Mesa llvmpipe under Xvfb) in CI, so screenshot/proof ACs stay reproducible on the box and in CI without a GPU. Forward+ and Mobile need Vulkan, which is flaky/slow on lavapipe. It also gives the widest player hardware reach and the cheapest web export later.
- **Cost:** no SSAO/SSR/GI; limited shadows (one directional shadow is enough). Fine for the WC3 look.
- **Headless:** the authoritative server and `tests/run_tests.gd` keep running with `--headless` (dummy renderer). They never instance a 3D node. Only proof/screenshot jobs run the client under `xvfb-run ... --rendering-driver opengl3`.
- **Server unchanged:** `scripts/server/`, `scripts/shared/` (simulation, arena_state, game_rules, layout_gen, pathing, select_server, fixture_guard) are untouched. Wire protocol and tick rate do not change.
- Fallback: if a later gate needs Forward+, switching is a project-setting change. Shaders are written to work under both.

## 2. Architecture
- **Unchanged:** `scripts/shared/*`, `scripts/server/*`, `data/*.json` gameplay values, `controls.gd` input mapping, `camera_rig.gd` logic (centre in WU, 4 WU/tick pan, clamp at start radius + 24 WU, edge-scroll off when unfocused, starts on own monkey).
- **New 3D view layer** `scripts/client/view3d/` replaces `arena_view.gd` drawing only:
  - `world_map.gd`: one mapping. WU (x, y) → 3D (x, 0, y), **1 WU = 1 Godot unit**, ground plane y = 0. Height is cosmetic only (monkey models, coconut arc, sink animation). Inverse: screen ray → y=0 plane → WU, used for right-click move orders and mouse aim (replaces 2D screen→world).
  - `arena3d.gd`: platform mesh (disc with a shader cut at the **server radius**, same contract as `platform.gdshader`), water plane, ring telegraph, obstacles, monkeys (model + AnimationPlayer: idle/run/splash), particles.
  - `camera3d_rig.gd`: Camera3D follows `CameraRig.centre`. CameraRig itself is unchanged.
  - 2D UI stays a `CanvasLayer` at 640x360 logical: HP bars (world pos → `unproject_position`), scoreboard, edge arrows (`indicators.gd`), select screen (`select_view.gd` + `pixfont.gd`), move marker.
- **Camera (recommended): orthographic**, pitch **56° below horizontal** (WC3 default angle of attack, 304° = -56°), yaw 0 (north up), no roll.
  - Ortho keeps a constant WU→pixel scale everywhere on screen, so the edge ray check, edge-arrow bearings, pan speed and visibility rules stay linear, and approved numbers hold literally.
  - Scale: `size` set so screen horizontal = 640 WU (1 WU = 1 px, same as today). Ground depth visible = 360 / sin 56° ≈ **434 WU** (vs 360 now). The view sees slightly more north-south; Amendment L's camera clamp is unchanged.
  - Perspective (WC3's actual FOV ~70°) is listed as an owner question. It makes WU/px vary with screen y and complicates AC8/AC35/AC37.
- **640x360:** keep it as the logical size for UI and input. Two options for the 3D layer (owner question 2):
  - A (recommended): 3D rendered in a SubViewport at 640x360 and integer-scaled with nearest filtering. Keeps the chunky pixel look and G1-AC3 as written, and keeps screenshots cheap.
  - B: 3D at native window resolution, with UI still at 640x360 integer-scaled. Smoother, but G1-AC3 needs rewording.
- **Panning:** 4 WU/tick moves the camera 4 px horizontally and 4·sin 56° ≈ 3.3 px vertically on screen. The rule stays in WU, so no number changes.
- **Release builds:** the fixture/proof flag gate (`fixture_guard.gd`, `OS.is_debug_build`) applies to the 3D client unchanged.

## 3. Gate 1 ACs to reword (41 ACs)
Unaffected (sim/server/data): AC1, AC2, AC4-7, AC9, AC13, AC15, AC17-21, AC24-28, AC32-34, AC40, AC41. Logs and numeric tests stand as-is.

| AC | Today | Proposed 3D wording |
|---|---|---|
| AC3 viewport | 640x360, nearest, integer scale | Logical 640x360 UI; 3D per option A (SubViewport 640x360, integer, nearest) or B (native 3D). Compatibility renderer. |
| AC8 edge vs server | 360 rays on offscreen full-arena render of the platform layer, ±tolerance (F) | Offscreen **top-down orthographic** render (pitch 90°, 1 WU = 1 px) of the platform mesh with the same shader; same 360 rays and same tolerance. Plus a second check: for 36 rays, the edge seen through the gameplay camera, unprojected to y=0, is within tolerance of the server radius. Keep AC8 headroom (4.927/5.0 today): the 3D edge mesh should be ≥128 segments or shader-cut so there is no polygon error. |
| AC10 / AC12 owner sign-off | recorded session, 2D build | Same, on the 3D build. |
| AC11 art tiles | 16x16 tile texture, shader cut at radius | Platform is a ground mesh/material; the cut at the server radius is a shader/mask (same contract). No 16x16 requirement. |
| AC14 camera | 640x360 pan, no zoom | Add: fixed ortho, pitch 56°, yaw 0, no zoom/rotate. "On screen" = point on y=0 inside the camera frustum. |
| AC16 HP bar | bar above monkey sprite | 2D bar at `unproject_position(monkey_pos + up*h)`, integer pixels; thresholds unchanged. |
| AC22 obstacle art | rock/trunk sprites, semi-transparent canopy over monkeys | Models at collision radius 10/6 WU (footprint ring test). Canopy: fades to ≤50% alpha when a monkey is under it or behind it from the camera view. |
| AC23 / large-arena fixtures | 2D shots | Same fixtures, 3D shots. |
| AC29 roster art | 8 sprite sheets | 8 low-poly models, readable at 640x360 (silhouette and colour per monkey). Grayscale-readable test kept. |
| AC30/31 select | cards with portraits | UI unchanged; portrait = pre-rendered 3D idle_0 at 84x45 (bake step). Font and layout unchanged. |
| AC35 edge arrows (M-QC1/QC2) | bearing from screen centre in 2D | Bearing = angle of the target's **screen-space projected position** from screen centre. Off-screen = outside the frustum. Grouping (3°), circular-mean line, sprite length + 2 px, 3 px rule stay unchanged in screen px. Tests: same 13/45/137/359°, 8-on-one-bearing, QA 7-off, 0° wrap cases, with positions projected. |
| AC36 marker/arrow art | 2D glyphs | Unchanged (UI). The move marker becomes a ground decal or a projected 2D glyph; rule unchanged. |
| AC37 telegraph arrow | ring "on screen" test in 2D | Ring visible = any ring point on y=0 inside the frustum. |
| AC38 / N-QC1 / N-QC2 | doomed-ring grass display grey 0.55×base ±0.03, monotonic, ≤0.12/10 ticks, masked | Keep the numbers. Measure on the **fixed-light top-down ortho proof render** (no shadows, fixed sun, lighting baked into the material colour) so luminance is not lit-angle noise. Mask cracks/monkeys/objects by a render-layer ID pass, not colour. Display grey stays sRGB. |
| AC39 floor/shoreline | grass shades, specks | 3D grass material variation + shoreline foam mesh/shader; same grayscale contrast checks on the top-down proof render. |
| Screenshots (all shot ACs) | 2D client frames | Xvfb + `opengl3`; deterministic fixed sun, MSAA off, fixed seed. Per-shot log lines kept. Golden-image comparisons with a small tolerance (software GL can differ by a few levels). |

## 4. Art pipeline
- **Format:** glTF 2.0 binary (`.glb`) per asset. Godot imports it natively. Source `.blend` files committed under `art/src3d/`. Textures are small PNG palettes (single palette atlas from `art/palette.json`), and the gradient is mapped by UV.
- **Look:** low-poly stylized, flat/toon shaded, WC3-ish chunky proportions. Budgets: monkey ≤1.5k tris, obstacle ≤800, palm ≤1.2k. One directional light plus ambient. Keep the locked palette (PALETTE.md) and grayscale readability.
- **Animation:** monkeys idle/run/splash/eliminate as glTF animations. Rig shared by all 8 roster monkeys; colour/accessories per monkey.
- **Who:** Game Art Director owns models, materials and FX (same role as today). Build side (me) owns import settings, `world_map.gd`, shaders, particles wiring and proof renders.
- **Scripted generation:** Blender headless (`blender -b -P art/tools/gen3d.py`) so assets are reproducible like `gen_art.py` today, plus hash rows in ASSET_REGISTER.md.
- **Licensing:** keep "no third-party assets". All models original (or CC0 with a register row: source URL, licence, sha256). Blender is GPL but its output is ours. No paid/marketplace packs without an owner OK.
- **Placeholders first:** Godot primitives (CylinderMesh monkeys with a nose cone for facing, sphere rocks, cylinder trunks + sphere canopy, a disc platform, a plane for water) sized to the exact collision radii. All ACs can pass on primitives; real art swaps in by scene path.
- 2D UI art (HP bars, digits, markers, arrows, pixfont, cards) is kept as is.

## 5. Milestones (Gate 1 first, least rework)
| # | Milestone | Effort | Risk |
|---|---|---|---|
| 0 | PM amendment (AMEND-Q 3D) + owner approval; Gate 1 2D QA result on `1683a51` recorded either way | - | low |
| 1 | Renderer switch on a branch; Xvfb+opengl3 proof job in CI; ortho camera + `world_map.gd`; primitives for platform/water/monkeys/rock/tree; input via ray→ground | 1-2 days | med (software GL in CI) |
| 2 | Platform shader cut at server radius + AC8 top-down ray proof and gameplay-camera check | 0.5-1 day | med (AC8 headroom) |
| 3 | Re-hook 2D UI: HP bars, edge arrows (AC35/36/37 projected), select screen, telegraph arrow; port the tests | 1-2 days | med |
| 4 | Telegraph/grass/shoreline materials + AC38 proof render with ID mask; AC39 | 1 day | med (luminance under light) |
| 5 | All shots/videos re-captured; DEVIATIONS/README; submit Gate 1 3D to QA on primitives | 0.5-1 day | low |
| 6 | Game Art Director glTF swap-in (monkeys, rock, tree/stump, canopy fade, splash/debris particles); re-shoot; AC22/AC29 | art: 3-5 days; wiring 1 day | med (readability at 640x360) |
| 7 | Gate 2/3 FX (Coconut arc cosmetic, Lightning, mud shapes, Slam) in 3D as those gates start | per gate | - |

Total to a Gate 1 3D QA submission on primitives: about **4-7 working days**. With final art, add about 1 week in parallel.
Main risks: CI software-GL determinism for golden shots; AC38 luminance stability under lighting; monkey readability at 640x360 option A; perspective request changes AC8/AC35 math.

## 6. Open questions for the owner
1. **Ortho vs perspective:** ortho (recommended: keeps every distance/edge check linear) or true WC3 perspective (~70° FOV)?
2. **Pixel look:** keep 3D rendered at 640x360 and integer-scaled (chunky, recommended) or render 3D at full resolution with UI at 640x360?
3. **Camera pitch:** 56° (WC3 default) OK? Any rotation? (Proposal: none, per Amendment L.)
4. **Gate 1 sequence:** finish 2D Gate 1 QA/sign-off on `1683a51` first and then port (recommended), or stop 2D Gate 1 now?
5. **Shadows:** one directional sun shadow, or no shadows (simpler and more deterministic proofs)?
6. **Art sourcing:** originals only (current policy), or are CC0 packs allowed for placeholders?
7. Does the existing 2D pixel art (GAD's grass, font, roster sheets) stay anywhere, e.g. select cards and icons only?
