# Canopy Clash: spell visual spec (3D, g4-spells), 2026-10-28

Owner: Game Art Director. Builder: Canopy Clash. Status: SPEC for build. Display only: nothing here changes a gameplay number (Invariant Q1). Every size is taken from `data/ability_data.json` and `data/characters.json` on `g4-spells` (a6e43cb) and must be read from data at runtime, not hard-coded.

Replaces the 2D placeholder circles and lines in `arena_view.gd` `_draw_spells()` with 3D effects. Owner feedback (2026-10-28): "the artwork for the spells are bad."

## 0. Shared rules

- **Units:** 1 WU = 1 Godot unit, ground y = 0, world (x, y) -> (x, 0, y). 60 ticks = 1 s (`physics_ticks_per_second=60`). Gameplay camera: 70° FOV, 56° pitch.
- **Palette:** locked ids only (`art/palette.json`). Every hex below is an existing id. Shaders take colours as uniforms set from palette.json at load. No in-shader colour maths except alpha.
- **Role reuse (FLAG for PM register):** the retired Gate-1 ids `fx_swipe` #ff7b3a, `fx_burst` #c56cf0 and `fx_bolt` #ffd23f (STYLE_GUIDE Amendment B retired their effects, not the colours) get new roles: `fx_swipe` = fire body, `fx_burst` = teleport, `fx_bolt` = lightning glow / fire core. **No new palette ids are added.** PM records the role text change in palette.json/PALETTE.md in its own commit.
- **Team-neutral:** no spell uses p1-p8 colours. Ownership is shown by the caster's identity marker only. Same look for all 8 players.
- **Silhouette per spell (grayscale-distinct):** Fireball = ball + tapered tail. Lightning = long jagged line. Bananarang = spinning crescent. Slam = filled-then-hollow ring at the caster. Teleport = vertical column + inward/outward ring. Combo blast = largest filled disk + crown. Mud = flat lobed ground blob. Only Slam and the combo blast are radial; Slam is centred on a monkey and dust-coloured, the blast is white/yellow and ~2.5-3x wider.
- **Readability for 2-8 players:** every telegraph is on the ground plane or at the caster, never full-screen; max 1 screen flash (combo only). No telegraph covers an identity marker (markers draw last, see draw order).
- **Materials:** all FX use one of two shaders below (unshaded). No lights cast by FX except where noted (combo blast one OmniLight3D, optional). No shadows from FX: `cast_shadow = SHADOW_CASTING_SETTING_OFF` on every FX node.
- **Compatibility renderer notes (Godot 4.7.2):** GPUParticles3D runs but particle trails, collision (SDF/heightfield) and attractors are not supported, and sub-emitters are unreliable; use **CPUParticles3D for everything** (deterministic with `fixed_fps = 60`, `use_fixed_seed = true`, `seed` = fx tick so replays match). No screen-space effects, no glow/bloom (post FX are Out under Q), so "glow" is a larger unshaded shell in `fx_bolt` behind the `fx_white` core. Keep `transparency` to alpha-blend only where stated; prefer alpha-scissor (0.5) to avoid sort issues.
- **Draw order (render_priority on materials, all transparent FX `no_depth_test = false`):**
  1. ground decals (mud, scorch, telegraph rings): `render_priority -2`, mesh at y +0.02 (mud) / +0.04 (rings, scorch)
  2. opaque world (monkeys, obstacles): default
  3. projectile bodies (fireball, banana): opaque or scissor, default
  4. additive-look shells / particles: `render_priority 1`
  5. lightning bolt: `render_priority 2`
  6. 2D overlay (HP bars, identity markers, reticle): CanvasLayer, always on top (unchanged)

### Shader A: `fx_unshaded.gdshader` (all FX)
```glsl
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float alpha = 1.0;          // animated by script / particle color ramp
uniform bool use_vertex_color = false; // CPUParticles3D color ramp
void fragment() {
    vec4 c = use_vertex_color ? COLOR : col;
    ALBEDO = c.rgb;
    ALPHA = c.a * alpha;
}
```
Opaque variant (`fx_unshaded_opaque`): same without ALPHA, `depth_draw_opaque`, `cull_back`.

### Shader B: `fx_ring.gdshader` (ground rings and disks, on a PlaneMesh)
```glsl
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform vec4 rim : source_color = vec4(0.078,0.047,0.110,1.0); // outline #140c1c
uniform float r_outer = 1.0;   // 0..1 of plane half-size
uniform float thickness = 0.2; // 0..1; 1 = filled disk
uniform float dashes = 0.0;    // 0 = solid, N = dashed ring with N dashes
uniform float alpha = 1.0;
void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float d = length(p);
    float r_in = r_outer * (1.0 - thickness);
    if (d > r_outer || d < r_in) discard;
    if (dashes > 0.0 && fract(atan(p.y, p.x) / 6.2832 * dashes) > 0.5) discard;
    float edge = r_outer - d < 0.02 ? 1.0 : 0.0;   // 1-texel dark rim for grayscale
    ALBEDO = mix(col.rgb, rim.rgb, edge);
    ALPHA = alpha;
}
```
PlaneMesh size = 2 x radius (WU) so `r_outer = 1.0` is the gameplay radius exactly.

### Global budget
At most 8 casters, so worst case all effects at once. Per-effect caps below; total FX ≤ 40 draw calls and ≤ 400 live particles on screen. Each CPUParticles3D = 1 draw call (QuadMesh, 2 tris).

---

## 1. Fireball (replaces Coconut visuals; gameplay = `coconut`)

Numbers: cast 18 ticks (0.3 s), speed 3.89 WU/tick (233 WU/s), range 233 WU (~60 ticks / 1.0 s flight), hit radius 4.6 WU, cooldown 288.

**Telegraph (cast, 18 ticks):** a fire bead grows in the caster's throwing hand (`socket_hand_r`): SphereMesh r 0 -> 2.3 WU over 18 ticks, `fx_swipe` #ff7b3a with `fx_bolt` #ffd23f inner sphere (r x0.55). 6 CPUParticles3D sparks rising (lifetime 0.3 s, `fx_bolt`). Plus a ground aim line from caster to reticle: QuadMesh 1.2 WU wide, length = min(dist, 233), `fx_white` alpha 0.35, dashed (Shader B not needed: use a 4-stripe UV discard), visible to the caster only (local player), so 8-player screens are not cluttered.

**Body (flight):** diameter 9.2 WU = 2 x hit radius (matches the 2x coconut rule).
- Core: SphereMesh r 2.6, radial_segments 12, rings 6, `fx_white` #ffffff, opaque.
- Mid: SphereMesh r 3.6, `fx_bolt` #ffd23f, alpha 0.9.
- Shell: SphereMesh r 4.6, `fx_swipe` #ff7b3a, alpha 0.75, outline hull r 4.95 `outline` #140c1c front-culled (cull_front, opaque) for the grass contrast rule.
- Flicker: shell scale 1.0/1.08 alternating every 3 ticks (no noise, deterministic).
- Tail: CPUParticles3D, `local_coords = false`, amount 24, lifetime 0.25 s (15 ticks), emission sphere r 2.0, initial velocity 0, scale 3.0 -> 0.5 via curve, color ramp `fx_bolt` -> `fx_swipe` -> `shadow` #3a2e3f (smoke end), billboard quad. Tail length ≈ 233 x 0.25 ≈ 58 WU visually tapering; reads as a comet, unlike the round coconut.
- Ground: blob disc r 4.6 `shadow`, alpha 0.5, on ground under the ball (sells height; fireball flies at y = 8 WU, hand height).
- Light: none (Compatibility has an 8-omni-per-object limit; 8 fireballs would cost too much).

**Impact (hit monkey/obstacle, or range end):**
- Flash disk: Shader B, r 9.2 (2 x hit radius), thickness 1.0, `fx_white`, 4 ticks, then ring thickness 0.25 `fx_swipe` expanding r 9.2 -> 14 over 10 ticks, alpha 1 -> 0.
- Embers: CPUParticles3D one-shot, explosiveness 1.0, amount 16, lifetime 0.4 s, spread 180°, velocity 40-70 WU/s, gravity (0,-120,0), scale 1.5, ramp `fx_bolt` -> `fx_swipe` -> `wood_dark` #4e3b1f.
- Smoke puff: 4 quads r 4, `shadow` #3a2e3f alpha 0.6 -> 0, 20 ticks, rise 10 WU.
- Range-end fizzle (no hit): embers only, amount 8, no flash.
- Total impact life 24 ticks (0.4 s).

Budget: body 4 meshes + 1 particle system = 5 draws, 24 particles; impact 3 draws, 20 particles. 8 live fireballs = 40 draws peak (fits since impacts replace bodies).

---

## 2. Lightning strip (`lightning`)

Numbers: instant (cast 0), range 127 WU, hits the first monkey whose centre is within `r - 2.3` WU of the ray (so the hit strip is a ray of zero width against a monkey shrunk by 2.3 WU), fx 8 ticks, cooldown 990. Draw from `fx.a` (caster) to `fx.b` (end/hit point), which the server already sends.

**Telegraph:** none in gameplay (instant). Reticle-hover only (local player): a thin ground line 0.8 WU wide, 127 WU long from the caster, `fx_bolt` #ffd23f alpha 0.3, so the player sees the full reach.

**Body (8 ticks):**
- Bolt: a jagged ribbon built per cast as an ImmediateMesh / ArrayMesh triangle strip, 1 segment per 8 WU (≤ 16 segments for 127 WU), lateral jitter ±2.3 WU (= `strip_minus_r_wu`, so the zig-zag visually stays inside the hit band), seeded by fx tick. Height y = 8 WU (chest).
  - Core ribbon width 1.2 WU, `fx_white` #ffffff, opaque, render_priority 2.
  - Glow ribbon width 3.6 WU, same points, `fx_bolt` #ffd23f alpha 0.6, render_priority 1.
  - Billboard the strip to face the camera (build in view space each frame or offset along camera-perpendicular).
- Timing: ticks 0-1 full; tick 2 re-jitter (new seed +1) for a flicker; ticks 3-7 core width 1.2 -> 0.4, glow alpha 0.6 -> 0.
- Caster spark: 4-point star card r 4 at the hand, `fx_white`, 4 ticks.

**Impact:** at `fx.b` if a monkey/obstacle was hit: star spark card r 6 `fx_white` with `outline` rim, 6 ticks; 10 CPUParticles3D sparks (lifetime 0.2 s, velocity 60 WU/s, `fx_bolt`), and a ground scorch tick: Shader B ring r 5, `outline` #140c1c alpha 0.5, 30 ticks. No impact on a miss except the end-point fades.
- If the ray hits the caster's own fireball, the combo blast (section 6) plays instead of this impact.

Budget: 2 ribbons + 1 card + 1 particle system + 1 ring = 5 draws, 10 particles, ≤ 34 tris per ribbon.

---

## 3. Bananarang (`bananarang`)

Numbers: cast 18 ticks, outward 5.85 WU/tick forward + 1.175 WU/tick sideways (curves), turns back between 70 and 187.5 WU, homes at 3.89 WU/tick, caught within 7 WU of the thrower, bounce 1.95 WU/tick, hit radius 3.6 WU, max life 900 ticks (15 s), cooldown 960.

**Telegraph (cast 18 ticks):** banana appears in hand and the arm winds back (rig clip `cast_throw`). Local-player reticle shows the curve preview: 12 dots on the ground along the predicted out path (sim-free approximation: straight to 70 WU, then bending to the throw side), `fx_bolt` alpha 0.35, r 0.8 each (one MultiMeshInstance3D).

**Body:**
- Mesh: crescent built from a TorusMesh section is not available; use a short-arc ArrayMesh (generated once): arc 140°, radius 3.6 WU (outer edge = hit radius), tube thickness 1.4 WU tapering to 0.4 at tips, 10 segments, ≤ 120 tris. Colour `kip_acc`/`fx_bolt` #ffd23f body, tips 1.2 WU `fur_dark` #5a3a22 (stem ends), outline hull `outline` #140c1c 0.3 WU.
- Flight height y = 7 WU, lies flat (plane parallel to ground, tilted 15° toward camera so it reads from 56° pitch).
- Spin: yaw 8 steps per revolution, 1 step every 2 ticks (one revolution per 16 ticks); stepped, not smooth, keeps the 2D identity.
- Out leg trail: CPUParticles3D amount 12, lifetime 0.2 s, scale 1.0, `fx_bolt` alpha 0.5, emitted from the tips (two points), local_coords false.
- Return leg (after turn): trail switches to 3 white chevron cards (`fx_white`, 2.5 WU) spaced 6 WU behind the banana pointing toward the thrower, so "coming home" reads in grayscale.
- Ground blob shadow r 3.6 `shadow` alpha 0.5.

**Impact / events:**
- Monkey hit (out or back, it doesn't stop): 4-point star r 5 `fx_white` + 6 sparks `fx_bolt`, 6 ticks.
- Bounce (obstacle): 4-ray contact flash r 4 `fx_white`, 4 ticks, plus 4 `rock_light` #b4b4c0 chips.
- Catch (within 7 WU): banana scales 1 -> 0 over 6 ticks into the hand + Shader B ring r 7 `fx_bolt` thickness 0.15, 8 ticks.
- Timeout (900 ticks): drops, 3 hops, fades (dither discard, not alpha) over 20 ticks.

Budget: mesh + hull + shadow + trail = 4 draws, 12 particles; events ≤ 2 draws, ≤ 6 particles.

---

## 4. Canopy Slam (`canopy_slam`)

Numbers: crouch / cast delay 12 ticks (0.2 s), fx 20 ticks, hit radius to another monkey = `p.r + q.r + 4` (body-relative, AMEND-S unscaled), tree reach `p.r + 10`, view radius from server `fx.r = 2r + 4` (15-22 WU across the roster: r 5.5 -> 15, r 9.0 -> 22). Self damage 2, cooldown 600.

**Telegraph (crouch, 12 ticks):** rig clip `slam_crouch` (widest silhouette, arms flung wide; existing Amendment E pose). Ground ring at the caster: Shader B, r computed client-side as `2*p.r + reach_plus_wu` client-side (from data); thickness 0.08, dashed 16, `fx_slam` #e0b860, alpha 0 -> 0.8 over 12 ticks, ring contracts r x1.15 -> x1.0 (closing in = "about to hit"). Telegraph is 12 ticks only, readable because it's at a monkey and dust-coloured.

**Body / blast (on slam tick, 20 ticks):**
- Shockwave: Shader B on PlaneMesh 2 x `fx.r`, `fx_slam` #e0b860 with `outline` rim. Ticks 0-3: filled disk (thickness 1.0) at r x0.6. Ticks 3-20: expands to r x1.0 while thickness 1.0 -> 0.12, then dashed 18 for ticks 14-20, alpha 1 -> 0 (matches STYLE_GUIDE E: thick bright core -> thin dashed ring).
- Ground crack: 6 thin QuadMesh spokes (0.8 x `fx.r`*0.5) radiating, `earth_dark` #4a2e1a, 20 ticks, rendered as decal (render_priority -2).
- Dust: CPUParticles3D one-shot, amount 20, emission ring radius = `fx.r` * 0.5, radial velocity 30 WU/s, lifetime 0.33 s (20 ticks), gravity 0, scale 3 -> 1, ramp `fx_slam` -> `dirt_light` #c8a878 alpha 0.
- Leaf flecks: amount 8, `leaf_light` #8fc05a, velocity up 40 + gravity -150, lifetime 0.4 s.
- Camera: 1-tick 1 WU vertical dip only if on screen (camera-side, builder).
- No light.

Budget: ring + 6 spokes (1 MultiMesh) + 2 particle systems = 4 draws, 28 particles.

---

## 5. Teleport (`teleport`)

Numbers: instant (cast 0), range 180 WU (Sage 216 via range_mult), destination clamped to range; knockback kept x0.8 (floor 0.63). Server sends `fx.a` (from) and `fx.b` (to). Cooldown 960.

**Telegraph:** none for others (instant). Local reticle: destination ring Shader B r = caster `p.r`, `fx_burst` #c56cf0 thickness 0.2, snapped to the clamped point (clamp to 180 / range_mult client-side), plus a max-range circle r 180 dashed 48, alpha 0.25, only while aiming.

**Out (at `fx.a`, 14 ticks):**
- Column: CylinderMesh r = `p.r`, height 30 WU, top radius = `p.r` * 0.4, `fx_burst` #c56cf0 alpha 0.7, scale Y 0 -> 1 over 3 ticks, then radius -> 0 over 11 ticks.
- Inward ring: Shader B r `p.r`*2 -> `p.r`*0.5, thickness 0.2, `fx_burst`, 10 ticks.
- Afterimage: a flat silhouette of the monkey is too costly; use 8 particles `fx_white` rising, lifetime 0.3 s.
**In (at `fx.b`, 14 ticks, starts same tick):**
- Flash: Shader B filled disk r `p.r` x1.5, `fx_white`, 3 ticks.
- Outward ring: r `p.r`*0.5 -> `p.r`*2.5, thickness 0.2 -> 0.05, `fx_burst`, 12 ticks, alpha 1 -> 0.
- Monkey shader `flash` = 1 -> 0 over 6 ticks (existing per-instance param).
- Faint path: none (would point at the teleporter in a crowd; the two rings are enough).
Silhouette: tall column (out) + expanding ring (in), unlike any other spell.

Budget: out 2 meshes + 1 particle (8) ; in 2 meshes = 5 draws total, 8 particles.

---

## 6. Fireball + Lightning combo blast (`coconut_bomb`)

Numbers: Lightning ray hits the caster's own fireball -> blast at the fireball position, radius 52 WU, damage falls to 0.6 at the edge, fx 30 ticks (0.5 s).

**Telegraph:** the fireball itself (any player can see a fireball in a lightning lane). On the trigger tick, the lightning plays normally and ends on the fireball (so cause reads).

**Blast (30 ticks):**
- Flash disk: Shader B PlaneMesh 104 x 104 (r 52 = exact blast radius), thickness 1.0, `fx_white` ticks 0-2, `fx_bolt` #ffd23f ticks 3-5, alpha 0.85. This is the only full-radius filled shape in the game; it shows exactly who was in range.
- Fireball pop: SphereMesh r 4.6 -> 18 over 6 ticks, `fx_swipe` #ff7b3a, alpha 1 -> 0.
- Shockwave ring: Shader B r 20 -> 52 over 12 ticks, thickness 0.15, `fx_swipe` with `outline` rim; then holds at r 52 dashed 32 ticks 12-30, alpha -> 0. Edge stays exactly at 52.
- Embers crown: CPUParticles3D one-shot amount 40, spread 180° upward hemisphere, velocity 60-110 WU/s, gravity -150, lifetime 0.5 s, scale 2.0, ramp `fx_white` -> `fx_bolt` -> `fx_swipe` -> `wood_dark`.
- Smoke: amount 10, `shadow` #3a2e3f, lifetime 0.5 s, rise 20 WU, scale 6 -> 10, alpha 0.6 -> 0.
- Scorch decal: Shader B r 14, `earth_dark` #4a2e1a centre + `grass_dry` #6e7a3a rim, fades by dither discard in 6 steps over 600 ticks (Amendment O ruling).
- Light (optional, 1 max): OmniLight3D range 60, energy 2 -> 0 over 10 ticks, colour `fx_bolt`, shadow off. Drop if > 2 blasts live.
- Camera: 2 WU shake 6 ticks if on screen (builder).

Budget: 4 meshes + 2 particle systems + decal = 7 draws, 50 particles, 1 light.

---

## 7. Mud patches (`mud`, terrain)

Numbers: 1 patch per round, 3-5 overlapping circles, fat circle r 12.5-20 WU, ratio 0.70-0.85 for the others, length 60-80 WU, centred in 0.15-0.75 R band, walk x0.8. Shapes come from the server circle list (`sim.spells.mud`).

**Telegraph:** none (static from round start). Present at countdown.

**Body:**
- One ArrayMesh per patch built at round start from the union of circles (marching squares on a 1 WU grid, or draw each circle as a Shader-B disk with a shared material and let them overlap; the overlap version is simpler: N PlaneMeshes, 1 draw each, `depth_draw_never` with same colour so overlaps are invisible). Height y +0.02, render_priority -2.
- Fill `mud` #8c6c48, ruts: 3-6 thin stripes `mud_dark` #6e5236 along the long axis (shader: `step(0.92, fract(dot(world_xz, axis)/7.0))`).
- Lip: 1 dark ring only around the outer union edge, `mud_dark`, 0.8 WU (with the overlap approach: draw the circles twice, first at r + 0.8 in `mud_dark` render_priority -3, then fill at r).
- Sheen: 2-3 small ellipses `mud_light` #a88a62, alpha 1, static.
- Monkey in mud (feedback for "slowed"): 2 CPUParticles3D splat drops per step, `mud_dark`, lifetime 0.25 s, only while moving inside; max 8 live per monkey.
- Rim/shoreline draws over mud (ART_PLAN_Q_3D).

Budget: ≤ 10 draws (5 lip + 5 fill), 0 particles static, ≤ 64 splat particles with 8 monkeys.

---

## 8. Assets

No sourced assets. All effects are primitives, CPUParticles3D and the two shaders above, generated by script where meshes are needed (`art/tools/gen3d.py` for the banana arc; the lightning strip and mud are runtime-built). If sourced textures are wanted later (e.g. Kenney "Particle Pack", CC0, https://kenney.nl/assets/particle-pack), they must be recoloured to palette and registered; not required for this spec.

## 9. Build order and checks

1. Shaders A/B, then Fireball, Lightning, combo blast (they chain), then Slam, Teleport, Bananarang, mud.
2. Checks: grayscale capture of each effect from the gameplay camera; 8-player smoke test with all spells cast in the same 2 s (≤ 40 FX draws, ≤ 400 particles, 60 fps on Compatibility); combo flash disk measured = 52 WU; slam ring = `2r + 4` per roster monkey.
3. Determinism: all particle systems `use_fixed_seed`, seed = fx tick, `fixed_fps 60`.

## 10. Gaps (not found in data; builder or PM to confirm)
- Fireball/banana flight height is not in data; spec uses 8 WU / 7 WU (hand height, cosmetic).
- Slam crouch fx has no radius field; client computes `2*p.r + reach_plus_wu`.
- The "Fireball" rename is visual only in this spec; data key stays `coconut` unless PM records a rename. HUD icon (round coconut) needs a fire version — 2D HUD, separate task.
- Teleport out/in fx durations are not in data (fx list prunes after 60 ticks); spec uses 14 ticks.
- Bananarang curve preview is an approximation, not a sim prediction.

---

## Addendum A (2026-10-28, audit of build 82e921b on g4-spells)

Audit by Game Art Director of Canopy Clash's build of this spec, from the shots in `qa/vfx-shots/` (1280x720, all 46 images reviewed) and pixel samples. Gameplay numbers unchanged.

### A1. Verdict per spell
| Spell | Verdict | Why |
|---|---|---|
| Fireball | **FIX** | Telegraph bead is a 4-5 px speck on the hand. Flight shell samples #ff9240 (fx_swipe at alpha 0.75 over fx_bolt), not a palette colour; no white core visible. Impact smoke renders as an opaque **square** `shadow` quad. |
| Lightning | **FIX** | Only the glow ribbon shows (#c4c62f = fx_bolt at 0.6 over grass, luma close to grass); no `fx_white` core, almost no zig-zag, no visible impact spark. Fails grayscale. |
| Bananarang | **FIX** | Shape and colours right, but ~14 px wide at 720p (below the projectile minimum). Catch ring not visible in the "impact" shot: reshoot at catch tick +2. |
| Canopy Slam | **PASS, minor fix** | Shockwave disk-to-ring and `fx_slam` (#d6b261 sampled, blended) read well. Telegraph dashes are too thin and dark to see. |
| Teleport | **PASS** | Purple column out + white disk in reads clearly and distinctly. Add the monkey flash (A3). |
| Combo blast | **PASS** | 52 WU disk with rim, orange ring, ember pop: clearest effect in the set. |
| Mud | **PASS** | Fill samples exactly `mud` #8c6c48, lobed shape, dark lip. |

### A2. Screen-size check (normal game camera)
Camera (`scripts/client/view3d/world_map.gd`, `data/ui_layout.json camera3d`): perspective, FOV 70° horizontal (keep_width, so 42.9° vertical at 16:9), pitch 56°, distance set so 640 WU span the screen width at the look point: **1 WU = 1 logical px of a 640-wide view at screen centre**. Perspective at 56° pitch scales a ground object by about **x1.27 at the bottom edge and x0.73 at the top edge**.

px per WU = window width / 640 (at centre):
| Window | px/WU centre | top edge (x0.73) |
|---|---|---|
| 1280x720 | 2.0 | 1.46 |
| 640x360 (phone landscape, logical) | 1.0 | 0.73 |
| 360x640 (phone portrait, keep_width) | 0.5625 | 0.41 |

| Object (visual size) | WU | 1280x720 centre / top | 360x640 centre / top |
|---|---|---|---|
| Fireball bead, full (dia 4.6) | 4.6 | 9.2 / 6.7 px | 2.6 / 1.9 px |
| Bananarang span (140° arc r 3.6, chord 6.8) | 6.8 | 13.6 / 9.9 px | 3.8 / 2.8 px |
| Fireball body (dia 9.2) | 9.2 | 18.4 / 13.4 px | 5.2 / 3.8 px |
| Monkey (r 5.5-9, dia 11-18) | 11-18 | 22-36 px | 6-10 px |

**Proposed minimums:** telegraph **12 px**, projectile **16 px**. Reason: the smallest element already proven readable in this game is the 2D identity marker, 7x7 logical px = 14 px at 720p; the 2D coconut was 9 logical px = 18 px. A telegraph is near a monkey you are already watching, so it can sit just under the marker (12 px); a projectile crosses open ground and must be found, so it matches the old coconut (16 px). Both must hold at the **top edge** of a 1280x720 view.

**Rule (display only, hitboxes untouched):** `visual_scale = clamp(min_px / (wu_size * px_per_wu_at_object), 1.0, 2.5)`, where `px_per_wu_at_object = viewport_height_px / (2 * tan(fov_v/2) * view_depth)`. Evaluate per frame per effect (cheap). The 2.5 cap stops the art lying about hit size by more than that.

**Resulting fixed sizes for 1280x720 (use these as the defaults; the rule only kicks in below):**
- Fireball bead: radius 2.3 -> **4.1 WU** (dia 8.2 = 12 px at top edge). Also lift it off the hand to `socket_hand_r + (0, 3, 0)` and draw it with `render_priority 1, no_depth_test = true` so the body never hides it.
- Bananarang: mesh scale **x1.6** (span 11 WU = 16 px at top edge). Outer radius 5.8 WU visual vs 3.6 hit; within the 2.5 cap.
- Fireball body: shell radius 4.6 -> **5.5 WU** (dia 11 = 16 px at top). Core 3.1, mid 4.3.

**Phone portrait 360x640:** it needs x2.5-6 to meet the minimums; even monkeys are only 6-10 px. The cap covers part of it, but the root cause is the camera (the whole game is 0.56 px/WU). **FLAG for PM:** portrait needs its own camera ruling (e.g. keep_height, or a 360-WU span), not bigger effects.

### A3. Reported deviations
| Deviation | Verdict | Reason |
|---|---|---|
| Shared draws batching Fireball bodies and projectile shadows | **Accept** | Same look, fewer draws. |
| Limiter drops optional layers first, never bodies/flashes/rings/bolts (worst 40 draws, 344 particles) | **Accept** | Inside budget (≤ 40, ≤ 400); priority order is right. Add: telegraphs (bead, slam ring) are never dropped. |
| Billboard toggle on Shader A, off by default | **Accept, with use** | Turn it **on** for lightning ribbons, star/spark cards and smoke quads (A4). |
| Aim previews left out (quick-cast removed the reticle) | **Accept** | No reticle, nothing to preview. |
| Mud ruts and splash left out | **Accept (defer)** | Mud reads by fill + lip. Splash is nice-to-have for "slowed"; revisit after spells. |
| Teleport monkey flash left out | **Fix** | One existing per-instance `flash` param; marks who arrived in a crowd. |
| Camera shake left out | **Accept** | Camera-side, optional in the spec. |
| Banana mesh generated in code | **Accept** | Fine if deterministic (fixed segments, no randomness). |

### A4. Fixes
1. Fireball bead: radius 4.1 WU, lifted 3 WU above the hand, `no_depth_test`, render_priority 1.
2. Fireball body: radius 5.5 / mid 4.3 / core 3.1 WU. Make all three shells **opaque** (or alpha-scissor) so they read exactly `fx_swipe` #ff7b3a, `fx_bolt` #ffd23f, `fx_white` #ffffff; the white core must be visible from the camera (the shell may cut a front window or the core sits 1 WU toward the camera).
3. Fireball impact smoke: round, not square. Use a SphereMesh r 4 (8 segments) or a QuadMesh with a circle alpha-scissor in Shader A, billboard on, alpha 0.6 -> 0.
4. Lightning: draw the `fx_white` core ribbon (1.6 WU, opaque, render_priority 2) and an `outline` #140c1c under-ribbon 2.4 WU (render_priority 0) so it reads on grass in grayscale; glow ribbon opaque `fx_bolt` 3.6 WU at alpha-scissor, not 0.6 blend. Jitter must be the full ±2.3 WU per 8 WU segment. Billboard on. Impact star r 6 `fx_white` with outline rim must show on hit.
5. Bananarang: mesh scale x1.6; reshoot catch ring (r 7, `fx_bolt`) on the catch tick +2.
6. Slam telegraph: thickness 0.08 -> **0.15**, colour `fx_slam` #e0b860 with the 1-texel `outline` rim, alpha 0.9 at end.
7. Teleport: monkey `flash` 1 -> 0 over 6 ticks at arrival.
8. Min-screen-size rule (A2) applied to bead, banana and fireball body, cap 2.5.
9. Limiter: never drop telegraphs.
10. Re-shoot all spells at 1280x720 and one at 640x360, plus a grayscale copy of fireball/lightning/banana.

---

## Addendum B — re-audit of d7f31bd (g4-spells), 2026-10-28

Shots: /workspace/cc-g4/qa/vfx-shots/ (1280x720, 640x360, gray). Evidence: /workspace/gad-vfx-reaudit/.
Measured at full res at screen centre (2.0 px/WU); top-edge = ×0.73.

Result vs Addendum A: PASS 2, 3, 4 (jitter soft), 7, 10; FAIL 1, 5, 6, 8; 9 not verifiable from shots (accepted on build notes).

### Remaining FIXES
1. **Bead size.** Measured 13x13 px at centre, so about 9.5 px at the top edge. Spec r 4.1 WU = 16.4 px at centre. Two changes:
   - Restore r 4.1.
   - Make min-size use the **top-edge** px/WU (1.46 at 1280x720), not the object's own screen position, so the bead is ≥12 px anywhere on screen.
2. **Bead grayscale.** Orange on grass has the same luma, so it vanishes in gray. Add a 1 px #140c1c outline plus a #ffffff core of r 1.6 WU, matching the fireball body.
3. **Banana size.** In flight the yellow is 16x10 px at centre, about 12 px at the top edge, below the 16 px projectile minimum. Apply the min-size rule from item 1 (top-edge basis) to the banana's long axis. The in-hand banana at telegraph is 3x8 px; give it the ×1.6 scale too.
4. **Catch ring missing.** Log has bananarang_catch at tick 186. The impact shot shows no ring at the caster. Requirements:
   - Ring of 8 WU radius, #ffd23f with a #140c1c rim.
   - Lasts 10 ticks.
   - Drawn with no_depth_test.
   - Reshoot exactly at catch tick +2 (188).
5. **Slam warning.**
   - Telegraph dashes render #bdb946, a blend. Use an opaque #e0b860.
   - Add the #140c1c outer rim (absent in all three frames).
   - Thickness stays 0.15.
6. **Fireball trail.** The trail shows off-palette blends (#ff8d3b, #ff983b, #ffa43c, #ffaf3d). Use only #ff7b3a/#ffd23f, opaque, with stepped size instead of alpha/colour lerp.
7. **Lightning jitter (minor).** The segments look straighter than ±2.3 WU. Verify the amplitude is in WU and not scaled by 0.5.

Reshoot: same set, plus bananarang_catch at tick 188, plus a top-edge placement shot (caster at y≈40 px) for the bead, banana and fireball.

---

## Addendum C: decision on phone-portrait readability (Oct 28 2026)

**Decision:** Barked, via Projects Manager, Oct 28 2026.

- **No portrait camera.** Do not add a portrait-specific camera. Portrait keeps the shared camera (70° horizontal FOV, keep_width).
- **Minimums unchanged.** The Addendum A minimums stay as they are: 12 px for warnings, 16 px for projectiles, and a 2.5x cap on the min-size scale. They are defined at the top edge of 1280x720, using the one top-edge scale from Addendum B (viewport width / 640 x 0.73).
- **Reduced portrait readability is accepted.**
  - At 360x640 the scale is about 0.56 px/WU at screen centre and about 0.41 px/WU at the top edge.
  - Even with the 2.5x cap, spell effects in portrait will fall below the minimums.
  - Monkeys are small there too, at about 6-10 px.
  - This is a known, accepted trade-off, not a defect.
- **Flag closed.** This resolves the "FLAG for PM" note on portrait in the size analysis above.
- **No code changes.** Nothing changes for portrait: no extra scaling, and no portrait test gate or portrait QA minimums.

---

## Addendum D: owner-request round, audit of fc52e04 (g4-spells), 2026-10-28

I audited the owner-request round against the spec and Addenda A-C. Shots are in /workspace/cc-g4/qa/vfx-shots/. Evidence crops are in /workspace/gad-vfx-owner/.

**Checked and fine:**
- Hit boxes are unchanged (fireball 4.6, banana 3.6, catch 7).
- The budget is at its limit but within it: 40/40 draws and 394/400 particles. There is no headroom, so any new FX draw must be offset by batching.
- Slam x2 is a gameplay change (blast_radius_mult 2.0, ruled by Warlock as AMEND-S S6), not a cosmetic one.
  - The visual radius is 2 x (2 p.r + 4), which tracks the gameplay radius 2 x (p.r + q.r + 4).
  - The measured disc is about 130-135 px across at centre, so r ≈ 33 WU, which is consistent.
  - The worst case (p.r 9) is r 44 WU against an arena start radius of 252-336 WU, so it does not cover the arena.
- The catch ring/burst at tick 188 is visible.
- The banana reads in grayscale.
- Lightning forks are readable, not noisy, and the core stays white.

### FIXES
1. **Fireball tail reads as extra projectiles.**
   - Problem: from segment 2 back, the comet segments carry white cores, so the flight frame shows a chain of 3-4 white beads. That reads as several fireballs, or a caterpillar. The head's white core is still visible.
   - Fix: set `comet_white_from` to 5, so no tail segment gets a white core. Trailing segments use only the outline, #ff7b3a and #ffd23f, with #ffd23f dropped from the last two.
   - Fix: overlap the segments (offsets ×0.8) so they form one continuous taper, not separate balls.
   - Acceptance: the head is the only white disc on screen.
2. **Lightning outer glow is fireball orange.**
   - Problem: `outer_col` is fx_swipe (#ff7b3a). It is the dominant colour, at 1334 px against 826 px of #ffd23f, which makes Lightning share Fireball's identity.
   - Fix: set `outer_col` to fx_bolt and keep the existing 7.2 glow fx_bolt. Lightning must contain no #ff7b3a.
3. **Banana exceeds the 2.5x cap and swamps the monkey.**
   - Problem: the total visual scale is mesh_scale 1.6 × size_k 2.0 = 3.2x the base art. At the top edge the body is about 36 px long (yellow plus white edge plus rim), longer than the monkey (about 20-25 px).
   - Fix: limit the total to 2.5x, e.g. size_k 1.56. That is about 28 px at the top edge, still well above the 16 px minimum.
   - Problem: the 3 spikes render as 1 px dark hairlines that read as noise.
   - Fix: make the spikes filled #ffd23f triangles with the #140c1c rim, at least 3 px at the top edge.
4. **Slam blast fades through off-palette blends and its cracks don't show.**
   - Problem: the fade uses alpha blends (#d0b855, #cbb453, #c3a652, #d8bf58).
   - Fix: fade by stepped shrink or dashing (opaque #e0b860, then a dashed ring, then off), not alpha.
   - Problem: the 6 earth_dark spokes and the dust aren't visible in any impact frame.
   - Fix: draw the spokes above the fill (render_priority +1), 1.2 WU wide, scaled with the doubled radius.
5. **Shots.**
   - Add a top-edge lightning frame and top-edge slam frames.
   - Re-shoot fireball_flight, lightning_flight, bananarang_flight/topedge_banana and slam_impact after fixes 1-4.
   - Keep the budget test at ≤40 draws and ≤400 particles.

---

## Addendum E: Owner direction 2026-10-28

Source: Barked's two reference paintings, 2026-10-28 (fireball over a dry-grass field at dusk; blue-white lightning running along the ground with a scorched trench). This addendum **replaces the Fireball and Lightning looks** from the base spec and Addenda A-D. Everything not named here stands.

### E0. Overall direction
- Painterly, luminous energy, not flat cel stacks. Light comes from a bright core that falls off into soft additive halos; shapes are organic (swirls, tongues, wandering branches) rather than concentric discs or regular zig-zags.
- Each spell leaves a mark on the ground (scorch, smoke, glow) so the world reacts to it.
- Unchanged: all gameplay numbers and hit boxes (fireball hit_radius_wu 4.6, bananarang 3.6 / catch 7, slam blast_radius_mult 2.0, all speeds, timings, damage), the minimum-size rule (12 px warnings / 16 px projectiles, 2.5x cap, top-edge scale = viewport_w/640 x 0.73), the Addendum C portrait decision, and the Compatibility-renderer limits: CPUParticles3D only, unshaded or additive (blend_add) materials, **no glow / WorldEnvironment post-processing**. Luminosity is faked with stacked additive soft-falloff quads.
- **Superseded:** Addendum D fix 1 (fireball tail beads / white discs on the 5 comet segments) is void. The comet-segment tail is removed entirely (E2).
- **Pending:** Slam and Bananarang direction is pending from the owner. Do not restyle them yet; keep their Addendum D state.

### E1. Palette proposal (NEEDS OWNER APPROVAL)
Smallest addition: one blue ramp (3 steps) and one smoke grey. Appended to art/PALETTE.md only after Barked approves; until then the build may use them behind a palette-pending flag.

| id | hex | use |
|---|---|---|
| fx_arc_light | `#c8f0ff` | lightning bolt core-edge, ground glow inner |
| fx_arc | `#5cc8ff` | lightning branch body, halo |
| fx_arc_dark | `#2a6fc0` | outer halo falloff, thin sub-branches at distance |
| fx_smoke | `#8e8a96` | smoke wisps for both spells (alpha 0.15-0.45) |

Fireball needs no new colours: fx_white core, fx_bolt #ffd23f inner halo, fx_swipe #ff7b3a outer halo/tongues, earth_dark #4a2e1a + outline #140c1c scorch, fx_swipe/fx_bolt embers. Lightning core is fx_white.

### E2. Fireball recipe
1. **Sphere (1 MultiMesh draw, all live fireballs):** one camera-facing billboard quad with a painted swirl texture (white-hot centre -> fx_bolt -> fx_swipe edge, soft dark-orange rim line using outline at 40% for the painterly edge). Slow spin 90 deg/s to sell the swirl. Visual diameter = 2 x 4.6 WU x 1.0 (matches hit box), min-size rule applies.
2. **Halo (same MultiMesh, 2nd instance per ball -> still 1 draw if packed in one MM with per-instance colour; else +1):** additive soft radial quad, 1.7x sphere diameter, fx_bolt centre to fx_swipe at alpha 0 edge. This is the "luminous" glow.
3. **Flame tongues (1 CPUParticles3D per live fireball, budget pooled):** 10 particles, lifetime 0.35 s, emitted from the back hemisphere, velocity = -direction x 6 WU/s + small random, textured as a curved flame tongue sprite, additive, colour ramp fx_white -> fx_bolt -> fx_swipe -> alpha 0, scale shrinks 1.0 -> 0.3. Trail length about 2 sphere diameters. Replaces the 5 comet segments x 4 layers.
4. **Embers (shared emitter):** 6 per fireball, lifetime 0.6 s, tiny 0.4 WU sparks, fx_bolt/fx_swipe, drift upward and back.
5. **Ground trail (decal pool, 1 MultiMesh draw):** every 0.1 s drop a scorch quad on the ground under the ball: earth_dark at 70% with an outline-coloured ragged edge and 2-3 fx_swipe glowing ember flecks fading over 0.8 s; scorch fades out over 2.5 s. Pool 24 quads, oldest recycled. Reuses the existing scorch/crack decal MultiMesh.
6. **Smoke (shared emitter):** 3 particles per 0.1 s from the trail, fx_smoke alpha 0.35 -> 0, rising and widening, lifetime 1.2 s.
7. **Impact:** keep the existing impact timing; burst uses the same sphere texture scaled up + 12 embers + one larger scorch decal.

### E3. Lightning recipe
1. **Fork (1 draw, ImmediateMesh or prebuilt ribbon MultiMesh):** one main channel from caster to impact plus 3-5 branches, each a thin ribbon (main 0.5 WU wide core fx_white, 1.4 WU fx_arc_light/fx_arc additive sheath). Path is generated by midpoint displacement with 5-6 subdivisions, jitter 12-18% of segment length, so it wanders irregularly (no regular zig-zag). Branches split off at random 25-70% points, angled 20-45 deg, length 15-40% of main, thinner (60%) and using fx_arc_dark at their tips. Re-randomise the path every 3 ticks while visible to flicker. Strands may braid (2 near-parallel strands on the main channel), as in the reference.
2. **Halo (1 MultiMesh draw):** soft additive quads placed along the main channel, fx_arc at alpha 0.35, giving the luminous blue bloom without post-processing.
3. **Ground glow (same halo MultiMesh):** flat additive radial quad under each impact point and a faint strip along the ground under the channel, fx_arc_light -> fx_arc_dark -> alpha 0, fades over 0.4 s.
4. **Scorch craters (shared decal pool):** at each impact: crater decal, earth_dark centre, outline cracks radiating, ragged rim; fades over 3 s. Optional faint scorch trench along the strike line (decal strip) as in the reference.
5. **Smoke (shared emitter):** 8 particles per impact, fx_smoke, rising wisps, lifetime 1.5 s.
6. **Sparks (shared emitter):** 6 fx_arc_light sparks per impact, lifetime 0.3 s.
7. Remove all fx_bolt yellow from lightning. Keep telegraph timing and hit areas exactly as now.

### E4. Budget at 8 players (limits 40 draws / 400 particles)
Current d3a11e2: 40/40 draws, 394/400 particles.

| item | old | new |
|---|---|---|
| Fireball body (hull/core/mid/shell MM) | 4 draws | sphere+halo MM: 2 draws |
| Fireball comet tail (5 seg x 4 layers MM) | 4 draws | removed: 0 |
| Fireball flame tongues | - | 1 draw (pooled CPUParticles3D), 10 x up to 8 = 80 p |
| Lightning glow + forks | 3 draws | fork 1 + halo/ground glow 1 = 2 draws |
| Scorch/crater decals (shared pool) | 1 draw | 1 draw (reused) |
| Shared smoke emitter (fx_smoke) | - | 1 draw, 60 p cap |
| Shared ember/spark emitter | existing | merged into one, 1 draw, 50 p cap |
| **Net draws** | 40 | **about 37-38** (saves 2-3) |
| Particles | 394 | removed comet/old fork particles free about 140 p; new tongues 80 + smoke 60 + embers/sparks 50 = 190, so implementer must cap: tongues 8/ball (64), smoke 50, embers 40 -> **~398 worst case**. If over 400, the limiter drops smoke first, then embers, never telegraphs (A4.9). |

Implementer to re-measure with the in-game counter at 8 players and report exact numbers; these figures are the target.

### E5. Reference images
- art/refs/owner_ref_fireball_2026-10-28.jpg
- art/refs/owner_ref_lightning_2026-10-28.jpg
(See commit note if not yet present.)

### E6. Acceptance
- Fireball reads as one glowing sphere with trailing tongues, never a caterpillar of discs; scorch + smoke trail visible behind it.
- Lightning is blue-white, irregular and branched, with craters, smoke and ground glow; no yellow.
- Min-size rule, hit boxes, gameplay numbers and budget limits all pass at 1280x720 and the Addendum C portrait setting.

### E7. Owner direction, Bananarang + Canopy Slam (2026-10-28, 22:34 PDT)
Barked, verbatim: "Banana rang needs to look like it looked before instead of the pointy sharp bits, slam needs to not have a circle just a subtle outline of the area while its happening."
This closes the "pending" note in E0 for both spells.

**E7.1 Bananarang: revert to the pre-blade look (Addendum A/B state, before fc52e04)**
- Shape: smooth, rounded crescent banana. Body fx_bolt `#ffd23f`, tips earth_dark `#4a2e1a` (brown), rim outline `#140c1c`.
- Spin: 8-step stepped spin (unchanged from A/B).
- Trail: dotted fx_bolt trail on the outbound flight; white (fx_white `#ffffff`) chevrons on the return; catch ring at the caster as in A/B.
- REMOVE: the angular blade silhouette, the 3 filled spikes, the white cutting edge, the ragged edge past the tips, and the off-palette shadow blob `#61732f`. No ground shadow is drawn.
- KEEP: the 2.5x cap and the min-size rule (16 px projectile). Hit box unchanged at 3.6 WU, catch radius 7.

**E7.2 Canopy Slam: outline only, no circle fill**
- No filled disc or filled shockwave at any stage (telegraph, crouch, impact, fade).
- The area is shown only by a subtle **paired ring**, drawn during the crouch telegraph and the shockwave, then faded out over 0.25 s:
  - dark under-stroke: outline `#140c1c` at **alpha 0.40**, 0.25 WU wide;
  - gold line on top: fx_slam `#e0b860` at **alpha 0.55**, 0.12 WU wide, dashed (24 dashes, 60% duty), slow rotation 20 deg/s.
  - The shockwave moment is the same ring briefly brightened to gold alpha 0.75 / dark 0.50 for 6 ticks; no expanding filled disc.
- Readability check (WCAG contrast of the blended stroke vs ground): gold alone at 0.55 is only 1.04:1 on grass `#a8c060` and 1.11:1 on dirt_light `#c8a878` (fails); dark at 0.40-0.45 gives 2.0-2.7:1 on grass, grass_dry, dirt_light and mud; gold gives 1.7-2.2:1 on the darker mud/earth. So the pair reads on all ground. If playtest finds it too loud, lower the dark stroke to 0.30 minimum; do not go lower.
- Crouch telegraph: ring only (the same paired ring), no fill.
- Cracks (outline-coloured decal, 0.6 alpha max), dust (fx_smoke if approved, else dirt_light, alpha 0.3) and leaf flecks (grass/grass_dry, 8 max) stay, kept small and subtle.
- Radius follows gameplay: 2 x (2r + 4), 44 WU max. Hit area unchanged. Note: the x2 radius is the AMEND-S S6 gameplay change and is separate from this look change.

**E7.3 Budget recompute (8 players; limits 40 draws / 400 particles)**
| item | E4 | after E7 |
|---|---|---|
| Fireball + Lightning (E4) | ~37-38 draws | unchanged |
| Bananarang blade/spikes/edge layers + shadow blob | in base | -2 draws (spikes/edge layer and shadow-blob MM removed; body + rim + trail MM remain) |
| Slam filled telegraph disc + shockwave disc | in base | -2 draws; ring replaces them in one line MultiMesh (+1) = net -1 |
| **Draws** | ~37-38 | **~34-35 of 40** |
| Particles | ~398 | slam dust 24 -> 16, leaf 12 -> 8 (-12); banana unchanged -> **~386 of 400** |
Telegraph rings are never dropped by the limiter (A4.9). Implementer re-measures and reports exact counts.

---

## Addendum F: Audit of 01fbd0c against Addendum E (2026-10-28, 23:30 PDT)

Honest read against Barked's references: Bananarang and Slam now match what he asked for. **Fireball and Lightning do not yet look like the references.** The fireball reads as a flat orange disc with a white dot and a faint pale smear; the lightning reads as a thick, cartoon water-stream ribbon, not thin crackling branches.

Verdicts: Fireball FIX, Lightning FIX, Bananarang PASS (one minor note), Slam PASS (tuning notes). Teleport, mud and bomb unchanged.

### F1. Deviation rulings
1. Normal alpha instead of additive: ACCEPTED (additive washes to yellow on bright grass). The core must still be the brightest value and halos must fade to alpha 0, never to a hard edge.
2. Minimum stroke widths (lightning core 2 px, sheath 4.5 px, slam under-stroke 3 px, gold 1.5 px): ACCEPTED as minimums only. Add maximums: in close-up/1280 the lightning sheath must not exceed 1.2 WU (currently far thicker).
3. Procedural teardrop tongues: ACCEPTED as a technique, but the result fails (see FIX 2).
4. Pooled shared-draw quads, smoke cap 50, embers/sparks 40: ACCEPTED.
5. Lightning core + sheath one mesh, brighten 6 ticks then fade 15: ACCEPTED.
6. Slam dust in shared pool at fx_smoke 0.3, leaves as CPUParticles: ACCEPTED (tuning in FIX 8).
7. Scorch decals fade with alpha: ACCEPTED.

### F2. FIXES
1. **Fireball sphere: painted swirl, not a flat disc.** Replace the flat orange disc and centred white dot with the E2 swirl: a spiral of 3-4 flame bands (fx_white -> fx_bolt -> fx_swipe) curling into an off-centre white-hot core, with an irregular flame-licked outer edge rather than a perfect circle. Keep a thin outline-coloured edge at 30-40% for the painterly line. Spin 90 deg/s.
2. **Fireball tongues: orange-to-yellow, long, licking.** Current tongues read pale yellow-white and short. Colour ramp per tongue: fx_bolt at the root -> fx_swipe at mid -> fx_swipe at alpha 0 at the tip; no fx_white past the first 15% of life. Length 2.5-3 sphere diameters. Tongues are curved, wavy teardrops with 2-3 lobes, not a straight smear. At least 6 visible at any frame.
3. **Fireball embers visible.** Embers are not visible in flight shots. 0.5 WU minimum, fx_bolt/fx_swipe, drifting up and back beside the tongues; at least 5 on screen per ball.
4. **Fireball ground trail: continuous charred strip with smoke.** Only two small dark spots show behind the impact. Make the scorch a continuous ragged strip under the full flight path (earth_dark 70% centre, outline-coloured ragged edges, fx_swipe ember flecks for 0.8 s), plus fx_smoke wisps rising from it, as in the reference.
5. **Lightning: thin and branched, not a thick ribbon.** Main channel core 2 px min / 0.35 WU, sheath max 1.2 WU (now about 3-4 WU, reads as water). Use the midpoint-displacement path with 6 subdivisions and 12-18% jitter so the line crackles with many small kinks, not two smooth sine waves. 5-8 branches per strike, plus 1-3 tiny sub-branches each, tapering to fx_arc_dark tips. The current dark-blue straight stubs read as sticks: replace them with tapered jagged branches.
6. **Lightning grass tufts poke through.** Render the fork and halo with depth test off (or no_depth_test on the material) and a render priority above grass tufts, so tufts never cut the bolt.
7. **Lightning craters, smoke and ground glow visible.** Craters are not readable in impact shots. Crater decal at least 3 WU across, earth_dark centre with outline cracks; ground glow fx_arc_light -> alpha 0 radial at 4 WU; at least 6 fx_smoke wisps rising for 1.5 s.
8. **Slam (tuning only):** at tick 58 the cracks and dust barely show. Cracks to outline #140c1c at 0.6 alpha for the first 20 ticks after impact, then fade; dust fx_smoke 0.3 -> 0.4 peak. Keep the ring exactly as built (it reads on grass at top edge and close-up, with no fill at any frame).
9. **Bananarang (minor):** the dotted outbound trail and white return chevrons do not show in the flight/return shots. Confirm they are drawn (A/B look) and visible at the 12 px rule.

Re-shoot after fixes: fireball_flight/impact, lightning_flight/impact, topedge fireball and lightning, plus slam_impact at tick 58.

## Addendum G — Warlock reference pack (inspiration only) (2026-10-28)

### G1. Source
- Warlock Sage / Barked via the Canopy Clash agent supplied the reference pack at `/workspace/warlock-kb/spell-refs/INDEX.md`.
- Stills are in `spell-refs/{lightning,fireball,general}` relative to that pack. Videos are listed in the pack's `INDEX.md`; the Warlock handbook is available at https://www.warlockbrawl.com/handbook/.

### G2. Purpose and originality
This pack is **REFERENCE ONLY** for feel, colour, and motion. Canopy Clash final art must be original. Do not copy, trace, or reuse any WC3 Warlock map assets, models, textures, or effects.

### G3. Feel notes mapped to Canopy Clash spells
These are inspiration, not a prescription to copy shapes:
- **Fireball:** Warlock's orange-yellow bolt with a fiery burst on impact aligns with our painterly swirling flame, white-hot centre, orange-to-yellow halo, and long flame licks.
- **Lightning:** Warlock's instant straight bright blue-cyan beam with a cyan splash is colour and feel inspiration only. **LOCKED DIRECTION UNCHANGED:** use the Addendum F jagged 6-level path, 5–8 thin crackling branches, electric blue-white colour, and smoking scorch craters. Do not replace the jagged path with a straight beam.
- **Slam / Scourge:** the ground shockwave / thunderclap ring feel informs our Slam, which remains a faint outline of the blast area while it is happening, with no filled circle.
- **Bananarang / Boomerang:** the curving out-and-back glaive path informs our projectile, which remains a smooth rounded banana with brown tips, with no spikes or blade edge.
- **Teleport:** use the blink-flash feel at both the start and end points.
- **Combo:** a Lightning hit on Fireball supplies bolt-impact / thunderclap feel for the Fireball Bomb combo, as already specified.

### G4. General Warlock presentation (context only)
The reference presentation is tilted top-down, 3D on a flat platform, with a lava ring. This is context only and is not our camera or art style.

### G5. Conflict resolution
Warlock's straight beam conflicts with Addendum F's jagged path. Barked's painterly jagged Lightning direction wins: **Addendum F stands.** Addendum G documents the references without changing F geometry.

### G6. Locked rules carried forward
All performance, palette, and outline rules from prior addenda still apply: use the locked palette plus electric blue and smoke grey; use thick dark outlines on monkeys only, not on spells.

## Addendum H — Lightning condensed (Barked 2026-10-28)

**Owner direction:** condense Lightning so it is not all over the place.

### H1. Keep
- Jagged, painterly electric blue-white bolt (not a straight beam).
- Warlock reference pack stays inspiration only.
- Thick dark outlines on monkeys only, not on spells.

### H2. Change vs Addendum F path density
- One main jagged bolt, caster → target.
- Only a few short secondary forks (~2–4), kept close to the main stroke.
- No dense web and no long stray branches filling the frame.

### H3. Impact
- Smoking scorch craters, unchanged.

### H4. Scope
- Fireball, Slam, Bananarang and Teleport are unchanged unless they reuse the old busy lightning mesh (if so, swap to the condensed bolt).
- H supersedes only the Lightning branch-count / scatter density in Addendum F; the jagged path and painterly look remain.

## Addendum I — Post F/G/H audit (2026-10-28)

### I1. Rulings
1. **Lightning core/sheath:** cap the core at 0.55× the sheath; the sheath has a hard maximum of 1.2 WU.
2. **Lightning halos and sparks:** keep them in a separate pool rendered above grass (+1 draw), within budget. If the 8-player peak requires trimming, trim Teleport particles before Lightning.
3. **Slam on dirt:** provide a centred-on-dirt shot during the cracks/dust window, plus a grayscale version.
4. **Bomb rings and spell outlines:** remove dark outlines and opaque fills from Bomb rings. The no-outlines-on-spells rule applies to all spells.

### I2. Fixes
- **I1 Lightning:** make one coherent single stroke; do not double it with parallel core/sheath geometry. The impact must show a crater at least 3 WU across, a 4 WU glow, and smoke wisps. Re-shoot `lightning_impact` and `topedge2_lightning` with the strike on screen.
- **I2 Fireball:** replace the cog/sunburst with a painterly swirl of curling bands and an off-centre white-hot core. Use long curved tongues 2.5–3 sphere diameters long, at least 5 visible embers, and a continuous ragged char strip with rising smoke. The impact must read as swirling flame, not a cog.
- **I3 Slam:** retain a faint outline that is never filled. Make cracks at alpha 0.6 and dust at alpha 0.4 readable in impact frames.
- **I4 Bananarang:** make the brown tips and dotted outbound trail readable at 12 px. Keep the projectile a smooth banana with no spikes or blade edge.
- **I5 Bomb:** use no outline and no opaque filled rings. Use a soft radial orange-to-yellow falloff to alpha 0, with at most one faint ring at approximately 30–40% alpha for the blast area.
- **I6 Re-shoots:** `lightning_impact`, `topedge2_lightning`, `fireball_flight`, `fireball_impact`, `slam_impact` (crack window), `slam_dirt` (full dirt + grayscale), `bananarang_flight`, and `bomb_impact`.

### I3. Budget
The 40-draw / 366-particle budget is accepted.

## Addendum J — Lightning impact (post I audit, 2026-10-29)

### J0. Rulings
1. **slam_dirt not fully on dirt:** ACCEPTED. The mud area is smaller than the ring; cracks and dust on mud are OK. Hit box unchanged.
2. **Lightning ground glow:** do NOT accept the ~1.4 WU glow. Use the full 4 WU radius, about 0.5 alpha at the crater fading to 0, rendered above grass.
3. **Bomb ring at 0.35 alpha:** keep it faint like Slam; 0.45 is optional if playtest finds it unclear.

### J1–J5. Fixes (Lightning impact only, plus optional Fireball)
- **J1:** Crater at least 3 WU across.
- **J2:** Blue-white ground glow at the full 4 WU radius, about 0.5 alpha at the crater fading to 0, above grass.
- **J3:** Smoke wisps visible for about 1.5 s.
- **J4:** Re-shoot `lightning_impact` with the bolt/flash AND crater both in frame (during the 6-tick brighten window), plus a later smoke frame. It must read as electric, painterly and glowing, not a dirt dot.
- **J5 (optional):** Re-shoot `fireball_flight` with no occlusion to confirm the swirl bands.

I1–I6 otherwise stand. Slam, Bananarang, Bomb and Fireball (except optional J5) passed at 5e2f3f2.

## Addendum K — Lightning crater + glow (post J audit, 2026-10-29)

### K0. J re-audit at 7202666
- Bolt: PASS. Smoke: PASS.
- Crater: FAIL (reads ~2.7 WU, not the claimed 3.5 WU).
- Glow: FAIL (blue-white glow not visible).
- Fireball flight: ACCEPTED. Slam, Bananarang and Bomb stand.

**Halo ruling:** a ~0.5 WU visible halo is REJECTED as insufficient. The glow must read as electric.

### K1–K4. Fixes
- **K1:** Crater 3 WU across, opaque earth-dark centre, ragged edge, visible on every strike.
- **K2:** Blue-white glow radius **5 WU** (exception to the prior 4 WU). Alpha ≥0.6 at the crater rim, fading to 0 at 5 WU, drawn above crater and grass. White-hot centre r 1.8 WU, alpha ~0.7 for ticks 0–6.
- **K3:** Brighten ticks 43–45 must show the glow; blue-white pixels (B>200, R>150) cover a ring at least 3 WU wide past the crater rim.
- **K4:** Re-shoot `lightning_ground_brighten` and `lightning_ground_impact` with bolt + flash + crater + glow in frame. Optional: a clean `fireball_flight`.

Once K passes, GAD can give full sign-off on the Canopy Clash spells.
