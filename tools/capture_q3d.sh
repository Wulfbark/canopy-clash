#!/usr/bin/env bash
# AMEND-Q 3D proof screenshots (native 1920x1080 3D, UI 640x360 x3): round color/gray, 8p edge arrows, canopy fade
# (monkey under / behind the canopy, G1-AC22), select cards with baked 3D portraits (G1-AC30/31 repro), FX
# (shrink debris, obstacle sink splash). Logs per shot in logs/shots/q3d_*.log.
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"; mkdir -p proof/q3d logs/shots
Xvfb :79 -screen 0 1920x1080x24 >/dev/null 2>&1 & XP=$!; sleep 1
FP="--fixture-picks=patch,cinder --pick-tick=2 --fixture-layout"
run() { local id=$1; shift; echo "[shot-log] $(date -u +%FT%TZ) shot=$id args=$*" > logs/shots/q3d_$id.log
  DISPLAY=:79 timeout 600 "$G" --path . --rendering-driver opengl3 --resolution 1920x1080 -- "$@" 2>&1 | grep -E "^\[(client3d|shot|canopy|arrows|fx|select)\]" >> logs/shots/q3d_$id.log; }
shot() { local id=$1 tick=$2; shift 2
  run ${id} --screenshot=$PWD/proof/q3d/${id}.png --shot-tick=$tick --quit-after-ticks=$((tick+2)) "$@"
  run ${id}_gray --screenshot=$PWD/proof/q3d/${id}_gray.png --shot-tick=$tick --quit-after-ticks=$((tick+2)) --grayscale "$@"; echo "shot $id"; }
shot g1_q3d_round 60 $FP
shot g1_q3d_telegraph 170 $FP
shot g1_q3d_8p_arrows 40 --players=8 --fixture-layout --no-dummy --cam=600:-200 --log-arrows
shot g1_q3d_canopy_fade_under 30 $FP --no-dummy --place-near=1:tree:0:14 --log-canopy
shot g1_q3d_canopy_fade_behind 30 $FP --no-dummy --place-near=1:tree:0:-40 --log-canopy
shot g1_q3d_fx_debris 203 $FP
shot g1_q3d_fx_sink_splash 994 $FP --no-dummy --place-near=1:rock:0:40
run g1_q3d_ac30_select --players=8 --pick=kip --pick-tick=30 --shot-select-tick=31 --screenshot=$PWD/proof/q3d/g1_q3d_ac30_select.png --quit-after-ticks=40
run g1_q3d_select_screen --screenshot=$PWD/proof/q3d/g1_q3d_select_screen.png --shot-select-tick=60 --quit-after-shot
kill $XP
