#!/usr/bin/env bash
# AMEND-Q G1-AC50 + G1-AC51. Replays the fixtures (tools/replay_hash.gd) through the simulation of the 2D baseline
# (1683a51, QA-passed) and of HEAD; every per-tick hash and the final hashes must be identical. Also the G1-AC51
# diff: scripts/server, scripts/shared and data/*.json gameplay files unchanged since the baseline.
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"; BASE=${BASE:-1683a51}; W=$(mktemp -d); fail=0
OUT=logs/g1_ac50_replay_hash.log; mkdir -p logs
git worktree add -q "$W/base" "$BASE" && cp tools/replay_hash.gd "$W/rh.gd"
"$G" --headless --path "$W/base" --import >/dev/null 2>&1
"$G" --headless --path "$W/base" -s "$W/rh.gd" -- --out="$W/base.log" >/dev/null 2>&1
"$G" --headless --path . -s "$W/rh.gd" -- --out="$W/head.log" >/dev/null 2>&1
{ echo "[ac50] baseline=$(git rev-parse --short $BASE) head=$(git rev-parse --short HEAD) per_tick_lines=$(wc -l < $W/head.log)"
  grep FINAL "$W/base.log" | sed 's/^/[ac50] base /'; grep FINAL "$W/head.log" | sed 's/^/[ac50] head /'
  if cmp -s "$W/base.log" "$W/head.log"; then echo "[ac50] every per-tick hash identical PASS"; else echo "[ac50] MISMATCH FAIL"; diff "$W/base.log" "$W/head.log" | head; fi
  # PM ruling 2026-10-27: the display-only camera3d block (and, PM approval 2026-10-28, elimination_view) in data/ui_layout.json are the only allowed data changes
  ds=$(git diff --stat "$BASE"..HEAD -- scripts/server scripts/shared data ':!data/ui_layout.json' | tail -1)
  echo "[ac51] git diff $BASE..HEAD -- scripts/server scripts/shared data (excl. ui_layout.json): '${ds:-empty}' $([ -z "$ds" ] && echo PASS || echo FAIL)"
  git show "$BASE":data/ui_layout.json > "$W/ui_base.json"
  python3 - "$W/ui_base.json" data/ui_layout.json <<'PY'
import json, sys
a = json.load(open(sys.argv[1])); b = json.load(open(sys.argv[2]))
extra = sorted(set(b) - set(a)); changed = sorted(k for k in a if a.get(k) != b.get(k))
ok = sorted(extra) == ["camera3d", "elimination_view"] and not changed
print(f"[ac51] data/ui_layout.json vs base: added={extra} changed={changed} camera3d={b.get('camera3d')} elimination_view={b.get('elimination_view')} {'PASS (only the allowed display keys camera3d + elimination_view)' if ok else 'FAIL'}")
PY
} > $OUT
cp "$W/head.log" logs/g1_ac50_replay_per_tick_head.log
git worktree remove --force "$W/base"; rm -rf "$W"
cat $OUT; ! grep -q FAIL $OUT
