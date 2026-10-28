BINDING: approved by the owner in PM chat on 2026-10-16 at 11:03 AM PT. Covers the original draft plus the owner answers Q-A1 to Q-A7 and the two [GUESS] tolerances.
NOTE: Q-A1 to Q-A7 at the end of this file replace anything earlier that conflicts with them. The camera is perspective, about 70° FOV, with a 56° pitch. Any orthographic wording below is superseded.

**STATUS: BINDING (owner 2026-10-16 11:03 AM PT).** Needs the owner's direct approval (base cut rules 2 and 5). Warlock Sage's delegated approval covered only the night of 2026-10-16 and has ended. Order: after M → N → O (binding) and P (draft). Where Q rewords an AC, Q governs once approved.

# Canopy Clash — Amendment Q to PRD Cut "Gates 1-3" (CUT-2026-10-15-gates-1-3.md): 2D → 3D view layer
- Date: 2026-10-16 (drafted ~11:00 AM PT)
- Status: BINDING. The owner approved it in PM chat on 2026-10-16 at 11:03 AM PT.
- Source: `proposals/3d-switch-plan.md` at commit `ad90dbf` (builder, "planning only, no code changes"). Owner direction relayed by Warlock Sage: 3D models/particles for monkeys, rocks, boulders, trees, palms, wrecks, grass, mud, water, platform and spell FX; fixed tilted top-down camera like WC3; controls and camera behaviour per Amendment L, no zoom; simulation stays flat; every approved number carries over; arcs cosmetic; UI stays 2D.
- Depends on: base cut and AMEND-A … AMEND-O (binding); AMEND-P (draft). Engine stays Godot 4.7.2-stable.official (G1-AC1/AC2 unchanged).
- Tags: **[F]** fact from the plan or Warlock/WC3, **[J]** Warlock Sage call, **[B]** builder proposal (plan), **[GUESS]** placeholder. Rules 1–6 of the base cut apply.
- QA context: QA is on the 2D Gate 1 at `1683a51`. Q does not touch that run (Q-Q4 decides sequencing).

## Invariant (binding once Q is approved)
**Q1. The server, simulation and data are unchanged, and every number is identical.**
- Untouched: `scripts/server/*`, `scripts/shared/*` (simulation, arena_state, game_rules, layout_gen, pathing, select_server, fixture_guard), every gameplay value in `data/*.json`, `controls.gd` input mapping, `camera_rig.gd` logic (centre in WU, 4 WU/tick pan, clamp at start radius + 24 WU, edge-scroll off when unfocused, starts on own monkey), wire protocol, tick rate (60 Hz).
- Every approved number in the base cut and A–O (and P if approved) carries over literally, in WU and ticks. Height is cosmetic only: no 3D height, arc, model size or animation feeds back into simulation, hits, pathing or visibility.
- The authoritative server and `tests/run_tests.gd` keep running with `--headless` (dummy renderer) and never instance a 3D node.
- Proof: G1-AC50 (replay hash) and G1-AC51 (diff/grep).

## In (dated 2026-10-16)
- Compatibility renderer (OpenGL 3.3 / GLES3) for the client [B].
- New view layer `scripts/client/view3d/` replacing `arena_view.gd` drawing only: `world_map.gd`, `arena3d.gd`, `camera3d_rig.gd` [B].
- Fixed perspective camera, ~70° FOV, 56° pitch (Q-A1), 1 WU = 1 unit (spec below).
- 3D platform (shader cut at the server radius), water plane, ring telegraph, obstacles, monkeys (model + AnimationPlayer idle/run/splash/eliminate), particles.
- 2D UI kept on a 640x360 CanvasLayer: HP bars, scoreboard, edge arrows (`indicators.gd`), select screen (`select_view.gd` + `pixfont.gd`), move marker, telegraph arrow.
- Proof pipeline: client proof/screenshot jobs under `xvfb-run … --rendering-driver opengl3`, deterministic fixed sun, MSAA off, fixed seed, golden-image comparison with tolerance; top-down orthographic proof render for AC8/AC38/AC39.
- Art pipeline: glTF 2.0 binary (`.glb`) per asset, `.blend` sources in `art/src3d/`, scripted Blender headless generation (`blender -b -P art/tools/gen3d.py`), hash rows in ASSET_REGISTER.md, single palette atlas from `art/palette.json`.
- Milestones: placeholder primitives first, then glTF models (below).

## Out (dated 2026-10-16)
- Any change to server, simulation, shared rules, data values, wire protocol, tick rate, controls or CameraRig logic (Invariant Q1).
- Gameplay height (jumping, arcs that change hits, elevation), camera zoom or rotation (Amendment L), perspective camera (unless Q-Q1 says otherwise), Forward+/Mobile renderers, SSAO/SSR/GI, more than one shadow-casting light.
- Third-party or paid/marketplace assets without an owner OK (CC0 for placeholders is Q-Q6).
- Gate 2/3 3D FX (Coconut arc, Lightning, mud shapes, Slam) — built as those gates start (milestone 7), no AC in Gate 1.
- Gate 4 cut content (separate draft).

## Renderer and camera spec
```yaml
renderer: {client: compatibility_opengl3, server_and_tests: headless_dummy, proof_jobs: "xvfb-run ... --rendering-driver opengl3", forward_plus_fallback: project_setting_only, shaders: work_under_both}   # [B]
world_map:                        # world_map.gd, the single mapping [B]
  wu_to_3d: "(x, y) -> (x, 0, y)"
  scale: "1 WU = 1 Godot unit"
  ground_plane_y: 0
  height: cosmetic_only           # monkey models, coconut arc, sink animation
  inverse: "screen ray -> y=0 plane -> WU"   # right-click move and mouse aim
camera:                           # camera3d_rig.gd follows CameraRig.centre; CameraRig unchanged
  projection: perspective  # fov ~70, Q-A1
  pitch_deg_below_horizontal: 56  # WC3 default angle of attack (304 deg = -56) [F]; Q-Q3
  yaw_deg: 0                      # north up
  roll_deg: 0
  zoom: none
  rotate: none                    # Amendment L
  size: "screen horizontal = 640 WU (1 WU = 1 px at 640x360)"
  visible_ground_depth_wu: 434    # 360 / sin 56 deg ~= 434 (2D today: 360) [B]
  pan: "4 WU/tick (unchanged) -> 4 px horizontal, 4 x sin56 ~= 3.3 px vertical on screen"
  clamp: "start radius + 24 WU (Amendment L, unchanged)"
  on_screen: "point on y=0 inside the camera frustum"
viewport:
  logical_ui: 640x360             # UI and input
  layer_3d: option_A              # Q-Q2: A = SubViewport 640x360, integer-scaled, nearest (recommended); B = native resolution 3D
lighting: {sun: directional_fixed, ambient: true, shadows: Q-Q5, proof_render: no_shadows_fixed_sun_lighting_baked_into_material}
platform_edge: {method: shader_cut_at_server_radius, or_mesh_segments_min: 128}   # keeps AC8 headroom
release_builds: {fixture_guard: unchanged, applies_to_3d_client: true}
art_budgets: {monkey_tris_max: 1500, obstacle_tris_max: 800, palm_tris_max: 1200}   # [B]
```

## Reworded ACs (Gate 1; count-neutral)
Unaffected (sim/server/data; logs and numeric tests stand): G1-AC1, AC2, AC4–AC7, AC9, AC13, AC15, AC17–AC21, AC24–AC28, AC32–AC34, AC40, AC41 [B]. They must still pass on the 3D client build (covered by G1-AC50).

- **G1-AC3 (viewport/renderer)** → "Client uses the Compatibility renderer (OpenGL 3.3). UI and input use a 640x360 logical viewport, nearest-neighbour, integer-scaled, no blurred UI pixels at 1920x1080 (3x). The 3D layer renders per Q-Q2: option A, a 640x360 SubViewport integer-scaled with nearest filtering (no blurred pixels at 3x); or option B, native-resolution 3D with only the UI integer-scaled." Proof: screenshot (1920x1080 capture) + SHA (project settings) + log (renderer string from the proof job).
- **G1-AC8 (danger edge vs server radius)** → "(a) An offscreen top-down orthographic render (pitch 90°, 1 WU = 1 px) of the platform mesh with the same cut shader passes the same 360 rays at the same tolerance as today (≤ 5.0, nothing drawn outside the radius). (b) For 36 rays, the edge seen through the gameplay camera, unprojected to y = 0, is within the same tolerance of the server radius. The edge is shader-cut or ≥ 128 segments, so polygon error doesn't eat headroom (2D worst today 4.927 / 5.0)." Proof: log (per-ray table, both checks) + fixture id + screenshot (top-down proof render).
- **G1-AC10 / G1-AC12 (owner sign-offs)** → "Same protocol and wording, on the 3D client build." Proof: video/recording (consent) + written sign-off; build SHA recorded.
- **G1-AC11 (art: placeholder monkey, tiles)** → "Platform is a ground mesh/material with the cut at the server radius by shader/mask (same contract as `platform.gdshader`); no 16x16 tile requirement. Placeholder monkey is a 3D model (primitive first, glTF later) at the collision radius with a facing cue, ground shadow/blob, identity marker, and idle/run/splash/eliminate animation. Two players distinguishable in grayscale at 1080p." Proof: screenshot (color + grayscale) + SHA with asset register rows.
- **G1-AC14 (camera)** → "CameraRig behaviour unchanged (pan 4 WU/tick, clamp start radius + 24 WU, edge-scroll off when unfocused, starts on own monkey). Camera3D is fixed perspective, FOV ~70°, pitch 56°, yaw 0, roll 0, no zoom or rotate. 'On screen' = a point on y = 0 inside the camera frustum." Proof: fixture id (camera params, pan delta per tick in WU) + log + screenshot.
- **G1-AC16 (HP bar)** → "A 2D bar drawn at `unproject_position(monkey_pos + up × h)` snapped to integer pixels; colour thresholds (green > 60, yellow ≤ 60, red ≤ 30) and ceil(HP) display unchanged." Proof: screenshot + fixture id (HP 59.95 → 60 yellow; 0.01 → 1).
- **G1-AC22 (obstacle art)** → "Rock and trunk models with footprints at the collision radii 10 / 6 WU (footprint ring test). The canopy fades to ≤ 50% alpha when a monkey is under it or behind it from the camera's view." Proof: fixture id (footprint ring vs collision radius) + screenshot (monkey under and behind canopy).
- **G1-AC23 (large-arena fixtures)** → "Same fixtures and seeds, captured in 3D." Proof: screenshot + fixture id.
- **G1-AC29 (roster art)** → "8 low-poly models (shared rig; colour/accessories per monkey), readable at 640x360 by silhouette and colour; grayscale-readable test kept." Proof: screenshot (color + grayscale lineup) + SHA with asset register rows.
- **G1-AC30 / G1-AC31 (select screen)** → "UI, font, layout, lock rules and timings unchanged (incl. the AC30 lock/grey ticks); the portrait is a pre-rendered 3D idle_0 at 84x45 from a bake step." Proof: screenshot + fixture id (AC30 repro) + SHA (baked portraits).
- **G1-AC35 (edge arrows; M-QC1/QC2)** → "Bearing = angle of the target's screen-space projected position from screen centre. Off-screen = outside the frustum. Grouping within 3°, the circular-mean line, spacing = sprite length + 2 px and the 3 px perpendicular rule are unchanged, in screen px. Tests: 0, 13, 45, 137, 359°, 8-on-one-bearing, QA 7-off, 0° wrap, with positions projected through the 56° camera." Proof: fixture id + screenshot.
- **G1-AC36 (marker/arrow art)** → "UI glyphs unchanged. The move marker is a ground decal or a projected 2D glyph at the order point; rule unchanged." Proof: screenshot.
- **G1-AC37 (telegraph arrow)** → "Ring visible = any ring point on y = 0 inside the frustum; arrow rules unchanged." Proof: fixture id + screenshot.
- **G1-AC38 (telegraph darkening; N-QC1/N-QC2)** → "Numbers unchanged: display grey (sRGB) reaches 0.55 × base ± 0.03 at tick 60, non-decreasing with 0.005 tolerance, ≤ 0.12 of base per 10 ticks. Measured on the fixed-light top-down orthographic proof render (no shadows, fixed sun, lighting baked into material colour). Cracks, monkeys and objects are masked by a render-layer ID pass, not by colour." Proof: log (per-frame) + fixture id + screenshot (proof render and ID mask).
- **G1-AC39 (floor/shoreline)** → "3D grass material variation and a shoreline foam mesh/shader; the same grayscale contrast checks, run on the top-down proof render." Proof: screenshot (color + grayscale) + log.
- **All screenshot ACs (incl. AC3, AC11, AC16, AC22, AC23, AC29–AC31, AC35–AC39 and P's shot ACs)** → "Captured from the 3D client under Xvfb + `opengl3`, fixed sun, MSAA off, fixed seed, with per-shot log lines (#35). Where a golden image exists, the capture matches within a stated per-channel tolerance (software GL may differ by a few levels)." Proof: screenshot + log (per-shot) + SHA of goldens.

## New ACs (Gate 1)
Numbered G1-AC50+ to avoid clashing with P's draft G1-AC42–AC49.
- **G1-AC50 (simulation identical in 2D and 3D):** the same fixture replays (fixed seeds, recorded input streams; at minimum the AC6/AC7 shrink-and-water fixture, the AC30 select repro, a large-arena seeded layout and one 8-player bot round) run through the server/simulation from the last 2D commit and from the 3D client commit, producing a per-tick state hash (positions, HP, radius, eliminations, events, as float64 bytes) and a final replay hash. Every per-tick hash and the final hash are identical. Proof: fixture id + log (hash per tick and final, both builds) + SHA (both commits).
- **G1-AC51 (no sim/server/data change):** `git diff <last-2D>..<3D>` is empty for `scripts/server/`, `scripts/shared/` and gameplay values in `data/*.json`; the headless server and `tests/run_tests.gd` run with `--headless` and instance no 3D node. Proof: SHA + log (diff stat, headless run, node-class grep).
- **G1-AC52 (world mapping and input):** `world_map.gd` maps (x, y) WU ↔ (x, 0, y) at 1 unit per WU; a screen point → ray → y = 0 → WU round trip is within 0.5 WU across the screen; right-click move and mouse aim through the 56° camera land on the same WU as the 2D build for the same screen-to-world fixture. Proof: fixture id + log.
- **G1-AC53 (CI proof job):** CI runs the 3D client proof job under Xvfb + `opengl3` (Mesa llvmpipe), with two consecutive runs producing captures within the golden tolerance; headless tests stay green. Proof: log (CI run) + SHA.
- **G1-AC54 (asset pipeline):** every 3D asset is a `.glb` with a committed `.blend` source in `art/src3d/`, generated reproducibly by `art/tools/gen3d.py` (hash match on rerun), within the tri budgets (monkey ≤ 1.5k, obstacle ≤ 800, palm ≤ 1.2k), using the locked palette, with an ASSET_REGISTER row (origin, licence, sha256). Proof: SHA + log (budget and hash check).
- **G1-AC55 (release fixture guard in 3D):** the exported 3D release client refuses all fixture/proof flags exactly as the 2D one does (`fixture_guard.gd`, `OS.is_debug_build`). Proof: log (export run per flag) + fixture id.

## Milestones (placeholder shapes first, then glTF models)
| # | Milestone | Effort [B] |
|---|---|---|
| 0 | AMEND-Q owner approval; 2D Gate 1 QA result on `1683a51` recorded either way | – |
| 1 | Renderer switch on a branch; Xvfb + opengl3 CI proof job; ortho camera + `world_map.gd`; **primitives** (CylinderMesh monkeys with a nose cone, sphere rocks, cylinder trunk + sphere canopy, disc platform, water plane) sized to the exact collision radii; input via ray → ground | 1–2 days |
| 2 | Platform shader cut at server radius; AC8 top-down rays + gameplay-camera check | 0.5–1 day |
| 3 | Re-hook 2D UI: HP bars, edge arrows (AC35/36/37 projected), select screen, telegraph arrow; port tests | 1–2 days |
| 4 | Telegraph/grass/shoreline materials; AC38 proof render with ID mask; AC39 | 1 day |
| 5 | All shots/videos re-captured; DEVIATIONS/README; G1-AC50 replay hash; **Gate 1 3D to QA on primitives** | 0.5–1 day |
| 6 | **glTF swap-in** by scene path (monkeys, rock, tree/stump, canopy fade, splash/debris particles); re-shoot; AC22/AC29 | art 3–5 days; wiring 1 day |
| 7 | Gate 2/3 FX in 3D as those gates start | per gate |
All Gate 1 ACs may pass on primitives (milestone 5); AC11, AC22 and AC29 are re-shot after milestone 6. Estimate to a primitives QA submission: 4–7 working days [B]. Main risks [B]: software-GL determinism for goldens; AC38 luminance under lighting; monkey readability at 640x360 (option A); perspective would change AC8/AC35 math.

## Counts
- Gate 1 binding baseline: 41. Q rewords 17 ACs (AC3, 8, 10, 11, 12, 14, 16, 22, 23, 29, 30, 31, 35, 36, 37, 38, 39) plus a rule covering every screenshot AC, count-neutral, and adds **6** (G1-AC50 – AC55).
- **Gate 1 = 47** on the binding baseline (**55** if AMEND-P's G1-AC42 – AC49 are approved). Gates 2 and 3 unchanged by Q: 54 / 36 (P's G2 additions aside).

## Handoff
### Builder — Canopy Clash
- No code until Q is approved. Work on a branch; leave `1683a51`/main 2D untouched for QA.
- Build milestones 1–5 on primitives. Never edit `scripts/server/`, `scripts/shared/` or gameplay data (G1-AC51); produce the G1-AC50 replay hashes against the last 2D commit.
- Own import settings, `world_map.gd`, shaders, particle wiring, proof renders, CI Xvfb job, golden tolerances (state them in DEVIATIONS).
### Art — Game Art Director
- Own models, materials and FX: 8 roster monkeys (shared rig, idle/run/splash/eliminate), rock, boulder, tree/stump with fading canopy, palm, wreck, grass, mud, water, platform, splash/debris particles.
- `.glb` + `.blend` in `art/src3d/`, scripted via `gen3d.py`, tri budgets, locked palette (PALETTE.md), grayscale-readable at 640x360, register rows. Originals only unless Q-Q6 allows CC0 placeholders. 2D UI art stays (Q-Q7 for the rest).
### QA — QA bot
- Finish and record the 2D Gate 1 run on `1683a51` independently of Q.
- QA Q only after owner approval. Check Invariant Q1 first (G1-AC50 hashes, G1-AC51 diff) before any visual AC; any hash mismatch fails the 3D build.
- Re-run all unaffected ACs on the 3D build; the visual ACs use the reworded text and the top-down proof render where stated. Re-verify release-build flag refusal on an exported 3D client (G1-AC55).

## Open questions for the owner (plan §6; all open)
- **Q-Q1** Ortho vs perspective: ortho (recommended; keeps every distance/edge check linear) or true WC3 perspective (~70° FOV)?
- **Q-Q2** Pixel look: 3D at 640x360 integer-scaled (chunky, recommended) or full-resolution 3D with UI at 640x360?
- **Q-Q3** Camera pitch: is 56° (WC3 default) OK? Any rotation? (Proposal: none, per Amendment L.)
- **Q-Q4** Gate 1 sequence: finish 2D Gate 1 QA/sign-off on `1683a51` first, then port (recommended), or stop 2D Gate 1 now?
- **Q-Q5** Shadows: one directional sun shadow, or none (simpler, more deterministic proofs)?
- **Q-Q6** Art sourcing: originals only (current policy), or CC0 packs allowed for placeholders?
- **Q-Q7** Does the existing 2D pixel art (GAD's grass, font, roster sheets) stay anywhere, e.g. select cards and icons only?

## Notes for Warlock Sage / PM (not blocking)
- The 434 WU visible depth (vs 360) shows more of the arena north–south; Amendment L's clamp is unchanged, but visibility-based rules (on-screen tests, edge arrows) will trigger at different positions than in 2D. This is a behaviour change on screen, not a number change.
- Golden-image tolerance and the G1-AC52 0.5 WU round-trip bound are new numbers proposed here [GUESS]; they need the owner's OK under rule 5.
- G1-AC50 assumes float64 determinism across the two client builds; it holds because the simulation code is byte-identical (G1-AC51).

## Owner answers to the section 6 questions (relayed 2026-10-16 11:01 AM PT via Warlock Sage and Canopy Clash; these replace the defaults above; confirmed by the owner in PM bot chat 2026-10-16 11:03 AM PT with "Approve Q")
- Q-A1: The camera is perspective, about 70° FOV, replacing orthographic. AC8, AC35 and AC37 are measured in world space on the y=0 plane, using unproject.
- Q-A2: The 3D world renders at native resolution. The UI renders at a logical 640x360 and is integer-scaled. G1-AC3 is reworded to match.
- Q-A3: Pitch is 56°, and the camera doesn't rotate.
- Q-A4: 2D Gate 1 QA finishes on 1683a51 before the port starts. That build is the AC50 baseline.
- Q-A5: One fixed, deterministic directional sun shadow. AC38 is measured on a top-down proof render with shadows off.
- Q-A6: Final assets are original. CC0 placeholders are allowed, each with a row in the asset register.
- Q-A7: 2D pixel art stays only for the UI and icons: the shop, scoreboard, cards and markers.
- Still [GUESS]: the screenshot-comparison tolerance and the 0.5 WU limit on the screen-to-ground round trip.
