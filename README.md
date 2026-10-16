# Canopy Clash — Gate 1 build (Amendment A: shrinking platform, HP + water drain)

## Engine (pinned)
- Godot **4.7.2-stable.official** (`4.7.2.stable.official.ed1daf0bf`), standard GDScript build, Linux x86_64.
- Zip SHA-512 and binary SHA-256 recorded in `ENGINE_VERSION`; verified against the upstream `SHA512-SUMS.txt`.
- Export templates: `Godot_v4.7.2-stable_export_templates.tpz`, SHA-512 `ca4d71c4…84079` (matches upstream), installed at `~/.local/share/godot/export_templates/4.7.2.stable`.
- `tools/check_engine_version.sh <godot>` exits 1 for any other version/binary (e.g. 4.8-beta1). CI: `.github/workflows/ci.yml`.

## Run
```
GODOT=~/bin/godot
$GODOT --headless --import                                  # first time
$GODOT --headless -s res://tests/run_tests.gd               # tests (exit 0 = all pass)
$GODOT                                                      # play: P1 WASD + mouse aim; P2 = deterministic moving dummy
$GODOT -- --players=8                                       # 8 monkeys (Gate 1 4-8p: R 192, 720x405 camera, C obstacle layout; G1-AC23 fixture)
$GODOT -- --dummy-seed=7 --log-edge --log-ring              # logs server radius vs rendered edge per step
$GODOT -- --autoplay --log-ring --log-edge --quit-after-round-end
$GODOT -- --grayscale
$GODOT -- --autoplay-obstacles                              # walk into rock and tree (block + slide)
$GODOT -- --tree-hp=0                                       # tree starts as a stump
$GODOT -- --players=5 --no-dummy --set-hp=1:61000,2:60000,3:31000,4:30000 --place=5:452:180   # HP bar states
$GODOT --headless -s res://scripts/server/server_main.gd -- --players=4 [--kill-at=TICK] [--at-center] [--dummy-seed=S]
tools/check_engine_version.sh $GODOT
tools/capture_shots.sh                                      # proof screenshots into proof/
tools/record_session.sh                                     # 1080p round recording + edge/ring logs
tools/record_obstacles.sh                                   # 1080p obstacle contact + sinking recording
$GODOT --headless --export-release Linux build/linux/canopy_clash.x86_64
```

## Layout
- `data/game_rules.json`, `data/player_state.json`, `data/ability_data.json` — every rule number.
- `scripts/shared/` — GameRules, ArenaState (server-authoritative radius, 12 WU steps, 60-tick telegraph), PlayerState (milli-HP), Simulation (60 Hz), DummyDriver (G1-AC13), Obstacle (Amendment D rock/tree; numbers in data/obstacles.json).
- `scripts/client/` — game.gd (input, static camera), arena_view.gd (display only, render snap, HP bars, HUD), platform.gdshader (server-radius ring cut), grayscale shader.
- `scripts/server/server_main.gd` — headless server entry (stub until Gate 3).
- `tests/run_tests.gd` — headless tests. `proof/`, `logs/` — evidence.

## Amendments F-I (binding 2026-10-16 12:08 AM PT), Gate 1
- R by bracket from data/game_rules.json: 2-3p 168, 4-8p 192 (Gate 1). Spawns R/2; rock 0.8R, tree 0.35R (data/obstacles.json).
- Camera: 640x360 integer; 720x405 fractional nearest when 2R+20 > 360 (Gate 1 at 4-8p).
- Monkey collision (H): solid r=7 bodies, walk push, same-tick obstacle push-out.
- Proof commands: `bash tools/capture_shots.sh`, `bash tools/record_session.sh`, `bash tools/record_obstacles.sh`,
  `python3 tools/check_integer_scale.py proof/g1_screen_1920x1080.png`,
  `python3 tools/check_nearest_scale.py proof/g1_ac23_8p_720x405_screen_1920x1080.png 720 405`.
