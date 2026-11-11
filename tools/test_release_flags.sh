#!/usr/bin/env bash
# QA 939394e: export a RELEASE client headless, run it with each fixture/proof flag, and check every flag is refused
# (logged "[release] REFUSED ... <flag>") and no frame/screenshot is written. Writes logs/release_fixture_flags.log.
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"; OUT=logs/release_fixture_flags.log
mkdir -p build/release_test; BIN=build/release_test/canopy_clash_release.x86_64; FR=$(mktemp -d)
"$G" --headless --export-release "Linux" "$PWD/$BIN" > /tmp/release_export.log 2>&1; ec=$?
echo "[release-test] export-release exit=$ec binary=$BIN debug_build=false" > $OUT
[ $ec -ne 0 ] && { cat /tmp/release_export.log >> $OUT; echo "[release-test] RESULT FAIL (export)" >> $OUT; exit 1; }
FLAGS=$(python3 - <<'PY'
import re
s = open('scripts/shared/fixture_guard.gd').read()
body = ''.join(re.findall(r'const (?:FIXTURE_ONLY|CLIENT_PROOF) := \[(.*?)\]', s, re.S))
body += ''.join(re.findall(r'const CLIENT_PROOF_3D := \[(.*?)\]', open('scripts/client/game.gd').read(), re.S))   # AMEND-Q G1-AC55
print('\n'.join(sorted(set(re.findall(r'"([a-z-]+)"', body)))))
PY
)
fail=0
Xvfb :83 -screen 0 1920x1080x24 >/dev/null 2>&1 & XP=$!; sleep 1; export DISPLAY=:83   # real rendering, so frames could be saved
# control: the DEBUG/editor run honours --shot-range (proves the frame check can see frames). Progress is frame-driven
# (one sim tick per rendered frame, 180-tick countdown first), so the run ends itself after QT round ticks instead of a
# wall-clock budget; timeout is only a hang watchdog and a timeout exit fails the check.
QT=10; CT=$(mktemp -d); timeout 600 "$G" --path . --rendering-driver opengl3 -- --pick=kip --pick-tick=1 --shot-range=0:99999:$CT --quit-after-ticks=$QT >/dev/null 2>&1; cec=$?
cf=$(ls $CT | wc -l)
echo "[release-test] control debug run --shot-range exit=$cec frames_written=$cf (expected exit 0, frames >= $QT)" >> $OUT; { [ $cec -eq 0 ] && [ "$cf" -ge $QT ]; } || fail=1; rm -rf "$CT"
for f in $FLAGS; do
  case $f in
    screenshot) arg="--screenshot=$FR/shot_$f.png --shot-tick=1 --shot-select-tick=1";;
    shot-range) arg="--shot-range=0:99999:$FR";;
    shot-tick|shot-select-tick|shot-global-tick) arg="--$f=1 --screenshot=$FR/shot_$f.png";;
    fixture-picks) arg="--fixture-picks=patch,cinder";;
    place) arg="--place=1:0:0";; place-near) arg="--place-near=1:rock:0:0";; set-hp) arg="--set-hp=1:1";; cam) arg="--cam=0:0";;
    pick) arg="--pick=kip";;
    proof-topdown) arg="--proof-topdown=$FR --proof-from=1";;
    *) arg="--$f=1";;
  esac
  to=8; case $f in screenshot|shot-*) to=30;; esac   # long enough to pass select (20 s) + countdown in a release run
  log=$(timeout $to "$BIN" --rendering-driver opengl3 -- $arg 2>&1)
  refused=$(echo "$log" | grep -c "\[release\] REFUSED.*\"$f\"")
  frames=$(ls $FR | wc -l)
  if [ "$refused" -ge 1 ] && [ "$frames" -eq 0 ]; then r=PASS; else r=FAIL; fail=1; fi
  echo "[release-test] flag=$f args=\"$arg\" refused_logged=$refused frames_written=$frames $r" >> $OUT
done
rm -rf "$FR"; kill $XP
echo "[release-test] RESULT $([ $fail -eq 0 ] && echo PASS || echo FAIL)" >> $OUT
exit $fail
