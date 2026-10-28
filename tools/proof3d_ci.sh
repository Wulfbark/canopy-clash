#!/usr/bin/env bash
# AMEND-Q G1-AC53: 3D client proof job under Xvfb + opengl3 (Mesa llvmpipe). Two consecutive runs of the same
# fixture capture must match within the tolerance (tools/img_tol.py); the G1-AC8 (a)+(b) edge checks and the
# G1-AC38 top-down proof ramp and the G1-AC39 floor/shoreline checks must pass. Writes logs/q3d_proof_ci.log. Usage: tools/proof3d_ci.sh [godot]
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"; OUT=logs/q3d_proof_ci.log; T=$(mktemp -d); fail=0
mkdir -p logs; : > $OUT
Xvfb :91 -screen 0 1920x1080x24 >/dev/null 2>&1 & XP=$!; sleep 1; export DISPLAY=:91
FX="--fixture-picks=patch,cinder --pick-tick=2 --fixture-layout"
run() { timeout 300 "$G" --path . --rendering-driver opengl3 --resolution 1920x1080 -- "$@" 2>&1; }
for i in 1 2; do run $FX --screenshot=$T/run$i.png --shot-tick=60 --quit-after-ticks=62 --log-proj | grep -E "^\[(client3d|proj|shot)\]" >> $OUT; done
python3 tools/img_tol.py $T/run1.png $T/run2.png consecutive_runs >> $OUT || fail=1
[ -f proof/q3d/golden_t60.png ] && { python3 tools/img_tol.py proof/q3d/golden_t60.png $T/run1.png golden_vs_ci_info >> $OUT || echo "[img-tol] golden differs on this GL stack (informational, not gating)" >> $OUT; }
run $FX --no-dummy --log-edge --quit-after-ticks=400 | grep -E "^\[edge" > $T/edge.log; cat $T/edge.log >> $OUT
python3 - "$T/edge.log" >> $OUT <<'PY' || fail=1
import sys,re
L=open(sys.argv[1]).read().splitlines()
a=[abs(float(re.search(r"worst_ray_gap=(-?[\d.]+)",l).group(1))) for l in L if l.startswith("[edge] ")]
o=[int(re.search(r"nonwater_beyond_r=(\d+)",l).group(1)) for l in L if l.startswith("[edge] ")]
b=[abs(float(re.search(r"worst_gap=(-?[\d.]+)",l).group(1))) for l in L if l.startswith("[edge3d]")]
v=[int(re.search(r" visible=(\d+)",l).group(1)) for l in L if l.startswith("[edge3d]")]
ok=bool(a) and bool(b) and max(a)<=5.0 and max(b)<=5.0 and max(o)==0 and min(v or [0])==36   # QA 0b18956: all 36 rays evaluated
print(f"[ac8-3d] topdown_worst={max(a or [99]):.3f} gameplay_worst={max(b or [99]):.3f} beyond_r={max(o or [1])} rays_evaluated_min={min(v or [0])}/36 limit 5.0 {'PASS' if ok else 'FAIL'}"); sys.exit(0 if ok else 1)
PY
run $FX --no-dummy --proof-topdown=$T/pt --proof-from=130 --proof-to=200 --quit-after-ticks=201 >/dev/null
python3 tools/ac38_proof3d_log.py $T/pt > logs/g1_ac38_q3d_proof_ramp.log || fail=1; grep -E "texel|RESULT" logs/g1_ac38_q3d_proof_ramp.log >> $OUT
mkdir -p proof/q3d; python3 tools/ac39_proof3d_log.py $T/pt 130 288 proof/q3d/g1_q3d_ac39_shoreline_topdown > logs/g1_ac39_q3d_shoreline.log || fail=1; grep -E "seams|shoreline|RESULT" logs/g1_ac39_q3d_shoreline.log >> $OUT
# G1-AC22 (QA 0b18956): fade must change the canopy pixels (same fixed camera; unfaded = monkey 120 WU away)
CF="$FX --no-dummy --log-canopy --cam=320:294.8 --shot-tick=30 --quit-after-ticks=31"
run $CF --place-near=1:tree:0:120 --screenshot=$T/c_unfaded.png | grep -E "^\[canopy\] tick=30" > $T/cu.log
run $CF --place-near=1:tree:0:14 --screenshot=$T/c_under.png >/dev/null
run $CF --place-near=1:tree:0:-40 --screenshot=$T/c_behind.png >/dev/null
read CX CY CR < <(sed -E 's/.*screen_px=[0-9]+:([0-9.]+):([0-9.]+):([0-9.]+).*/\1 \2 \3/' $T/cu.log)
python3 tools/ac22_fade_pixel_check.py $T/c_unfaded.png $CX $CY $CR $T/c_under.png $T/c_behind.png > logs/g1_ac22_q3d_fade_pixels.log || fail=1; cat logs/g1_ac22_q3d_fade_pixels.log >> $OUT
cp $T/c_under.png proof/q3d/g1_q3d_canopy_fade_under.png; cp $T/c_behind.png proof/q3d/g1_q3d_canopy_fade_behind.png; cp $T/c_unfaded.png proof/q3d/g1_q3d_canopy_unfaded.png
kill $XP; rm -rf $T
echo "[q3d-proof] RESULT $([ $fail -eq 0 ] && echo PASS || echo FAIL)" >> $OUT; cat $OUT; exit $fail
