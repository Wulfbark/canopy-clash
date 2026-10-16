# Canopy Clash — Gate 1 build (Amendments A-L: character select, move orders, pan camera, shrinking platform, water drain, obstacles)

## Engine (pinned)
- Godot **4.7.2-stable.official** (`4.7.2.stable.official.ed1daf0bf`), standard GDScript build, Linux x86_64.
- Zip SHA-512 and binary SHA-256 recorded in `ENGINE_VERSION`; verified against the upstream `SHA512-SUMS.txt`.
- Export templates: `Godot_v4.7.2-stable_export_templates.tpz`, SHA-512 `ca4d71c4…84079` (matches upstream), installed at `~/.local/share/godot/export_templates/4.7.2.stable`.
- `tools/check_engine_version.sh <godot>` exits 1 for any other version/binary (e.g. 4.8-beta1). CI: `.github/workflows/ci.yml`.

## Run
```
GODOT=~/bin/godot          # 4.7.2-stable (tools/check_engine_version.sh)
$GODOT --headless --import                 # once after checkout (registers class_name scripts)
$GODOT --headless -s tests/run_tests.gd    # all Gate 1 tests (131 checks)
$GODOT                                     # play: select screen -> 3 s countdown -> round
$GODOT -- --players=4                      # 1 human + test monkey + 2 idle monkeys (R 336)
tools/capture_shots.sh    # proof/ screenshots (select, countdown, 2p/4p/8p, HP bars, obstacles, arrows, x11 grabs)
tools/record_session.sh   # proof/g1_session_autoplay.mp4 + logs/client_autoplay_session.log (edge/ring/arrow logs)
tools/record_obstacles.sh # proof/g1_obstacles_session.mp4 (rock 930/990, tree 3108/3168)
```
### How to play (Gate 1)
- **Pick:** on the select screen, left-click a card to highlight it, then left-click **LOCK**. Picks are unique: a locked monkey greys out for everyone. The timer is 20 s; when it runs out you keep an untaken highlight, or get a random untaken monkey. The test monkey takes a random untaken pick as soon as you lock.
- **Countdown:** 3 s (180 ticks), frozen.
- **Move:** right-click the ground (water too) to walk there along an A* path. **S** stops. G/D/E/R/F are ability hotkeys, but abilities are Gate 2/3, so they do nothing yet.
- **Camera:** arrow keys or the mouse at the window edge (8 px) pan 4 WU/tick, up to R+24 from the centre. It starts on your monkey. Arrows at the screen edge point to off-screen monkeys, tinted with each monkey's fur colour. A red arrow points to the next shrinking ring while it is off-screen.
- Fixture flags are listed at the top of scripts/client/game.gd (`--fixture-picks=patch,cinder` is used for the proofs).

## Layout
- `data/game_rules.json`, `data/player_state.json`, `data/ability_data.json` — every rule number.
- `scripts/shared/` — GameRules, ArenaState (server-authoritative radius, 12 WU steps, 60-tick telegraph), PlayerState (float64 HP/DP, AMEND-O Q-O9), Simulation (60 Hz), DummyDriver (G1-AC13), Obstacle (Amendment D rock/tree; numbers in data/obstacles.json).
- `scripts/client/` — game.gd (select -> countdown -> round, RMB/S input, CameraRig), select_view.gd (K select cards), arena_view.gd (display only: roster sheets, HP bars, markers, edge/telegraph arrows, move marker, HUD), camera_rig.gd, indicators.gd, controls.gd, platform.gdshader (server-radius ring cut), grayscale shader.
- `scripts/server/server_main.gd` — headless server entry (stub until Gate 3).
- `tests/run_tests.gd` — headless tests. `proof/`, `logs/` — evidence.

## Amendments J-L (binding 2026-10-16 1:33 AM PT), Gate 1 (37 ACs)
- R by bracket (data/game_rules.json): 2-3p 288, 4-8p 336. Spawns R/2; rock 0.8R, tree 0.35R; interval round_half_up(140*sqrt(alive)).
- Characters (data/characters.json): per-character HP, walk speed, mass and r in Gate 1; perks load but act from Gate 2.
- Camera: fixed 640x360 logical view at integer x3, pan 4 WU/tick, centre bound R+24.
- Monkey collision (H) with per-character r and mass.
- Integer-scale check: `python3 tools/check_integer_scale.py proof/g1_screen_2p_1920x1080.png` (and the _4p grab).
- Deviations and PM questions: DEVIATIONS.md #33-#49.

## Amendments F-I (binding 2026-10-16 12:08 AM PT), Gate 1 — R, camera and proof commands superseded by J-L above
- R by bracket from data/game_rules.json: 2-3p 168, 4-8p 192 (Gate 1). Spawns R/2; rock 0.8R, tree 0.35R (data/obstacles.json).
- Camera: 640x360 integer; 720x405 fractional nearest when 2R+20 > 360 (Gate 1 at 4-8p).
- Monkey collision (H): solid r=7 bodies, walk push, same-tick obstacle push-out.
- Proof commands: `bash tools/capture_shots.sh`, `bash tools/record_session.sh`, `bash tools/record_obstacles.sh`,
  `python3 tools/check_integer_scale.py proof/g1_screen_1920x1080.png`,
  `python3 tools/check_nearest_scale.py proof/g1_ac23_8p_720x405_screen_1920x1080.png 720 405`.
