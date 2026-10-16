# Canopy Clash — Gate 1 build (movement + water)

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
$GODOT                                                      # play: WASD move, mouse aim (P1). P2 is an idle placeholder in Gate 1.
$GODOT -- --log-ring                                        # play + log rule radius vs drawn radius
$GODOT -- --autoplay --log-ring --quit-after-ticks=10300    # scripted demo through full shrink
$GODOT -- --grayscale                                       # grayscale check view
$GODOT --headless -s res://scripts/server/server_main.gd -- --players=4 [--kill-at=TICK]   # server stub, logs shrink steps
tools/check_engine_version.sh $GODOT
tools/record_session.sh                                     # 1080p recording into proof/
$GODOT --headless --export-release Linux build/linux/canopy_clash.x86_64
```

## Layout
- `data/game_rules.json`, `data/player_state.json`, `data/ability_data.json` — every rule number.
- `scripts/shared/` — GameRules, ArenaState (server-authoritative radius), PlayerState, Simulation (60 Hz).
- `scripts/client/` — game.gd (input, fixed camera), arena_view.gd (display only, render snap), grayscale shader.
- `scripts/server/server_main.gd` — headless server entry (stub until Gate 3).
- `tests/run_tests.gd` — headless tests. `proof/`, `logs/` — evidence.
