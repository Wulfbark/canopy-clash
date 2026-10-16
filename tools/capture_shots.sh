#!/usr/bin/env bash
# Gate 1 (K/L) proof screenshots: in-engine 640x360 frames + 3x nearest 1920x1080 copies; live X grabs for the
# integer-scale check. Fixture picks Patch (P1, human) vs Cinder (P2) unless stated (--fixture-picks, DEVIATIONS).
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"; mkdir -p proof logs
Xvfb :78 -screen 0 1920x1080x24 >/dev/null 2>&1 & XP=$!; sleep 1
FP="--fixture-picks=patch,cinder --pick-tick=2 --fixture-layout"
FL="--fixture-layout"
# PM ruling #35: every capture gets logs/shots/<shot id>.log (shot id, seed, fixture-picks flag, full args).
SEED=$(python3 -c "import json;print(json.load(open('data/game_rules.json'))['dummy']['default_seed'])" 2>/dev/null || echo 1)
mkdir -p logs/shots; rm -f logs/shots/*.log
logshot() { local id=$1; shift; local fp=false sd=$SEED lay="random(unseeded)" a
  for a in "$@"; do case $a in --fixture-picks=*) fp="true (${a#*=})";; --dummy-seed=*) sd=${a#*=};; --fixture-layout) lay=injected;; --match-seed=*) lay="random(match_seed=${a#*=})";; esac; done
  [[ " $* " == *" --fixture-layout "* ]] && lay=injected
  local line="[shot-log] $(date -u +%FT%TZ) shot=$id seed=$sd layout=$lay fixture-picks=$fp args=$*"
  echo "$line" >> logs/shots/$id.log; echo "$line" >> logs/shots/INDEX.log; }
run() { local a; for a in "$@"; do [[ $a == --screenshot=* ]] && { local f=${a##*/}; logshot "${f%.png}" "$@"; }; done
  DISPLAY=:78 timeout 600 "$G" --rendering-driver opengl3 --resolution 1920x1080 -- "$@" 2>&1 | grep -E "^\[(client|select|shot|fixture|arrows)\]" ; }
up() { ffmpeg -y -loglevel error -i proof/$1.png -vf scale=1920:1080:flags=neighbor proof/$1_1080p.png; }
shot() { local name=$1 tick=$2; shift 2
  for mode in color gray; do
    local extra=""; [[ $mode == gray ]] && extra="--grayscale"
    run --screenshot=$PWD/proof/${name}_${mode}.png --shot-tick=$tick --quit-after-ticks=$((tick+2)) $extra "$@" >/dev/null
    up ${name}_${mode}
  done; echo "shot $name"; }
# QA fdbe653 AC30 repro: 8p, human locks kip on select tick 30; test monkeys lock on 31 (greyed cards drawn), close 32
run --players=8 --pick=kip --pick-tick=30 --shot-select-tick=31 --screenshot=$PWD/proof/g1_ac30_greyed_cards.png --quit-after-ticks=40 > logs/g1_ac30_qa_repro_greyed_client.log; up g1_ac30_greyed_cards
# K select load screen (G1-AC30/31) and the frozen countdown (G1-AC33)
run --screenshot=$PWD/proof/g1_select_screen.png --shot-select-tick=60 --quit-after-shot > logs/g1_ac31_select_screen_client.log; up g1_select_screen
run --players=8 --screenshot=$PWD/proof/g1_select_screen_8p.png --shot-select-tick=60 --quit-after-shot >/dev/null; up g1_select_screen_8p
run $FP --screenshot=$PWD/proof/g1_countdown.png --shot-global-tick=60 --quit-after-shot > logs/g1_ac33_countdown_client.log; up g1_countdown
shot g1_2p_intact 30 $FP
shot g1_2p_telegraph 160 $FP
shot g1_2p_dropped 205 $FP
shot g1_4p_intact 30 --players=4 $FL
shot g1_8p_intact 30 --players=8 $FL
shot g1_hp_bars_61_59.95_31_30_water 20 --players=5 $FL --no-dummy --set-hp=1:61,2:59.95,3:31,4:30 --place=2:200:150,3:200:210,4:110:150,5:-20:180
shot g1_obst_monkey_under_canopy 30 $FP --no-dummy --place-near=1:tree:0:14
shot g1_obst_stump 30 $FP --no-dummy --tree-hp=0 --place-near=1:tree:0:5
shot g1_obst_rock_telegraph 950 $FP --no-dummy --place-near=1:rock:0:40
# AMEND-N G1-AC38: doomed band early / late in the 60-tick telegraph (2p: telegraph 138..197), color + grayscale
shot g1_ac38_telegraph_early 140 $FP
shot g1_ac38_telegraph_late 196 $FP
# AMEND-N N-QC1: one grayscale frame per tick across the telegraph -> per-frame luminance log
rm -rf /tmp/ac38_frames && mkdir -p /tmp/ac38_frames
run --fixture-picks=patch,cinder --pick-tick=2 --fixture-layout --no-dummy --grayscale --shot-range=130:200:/tmp/ac38_frames --quit-after-ticks=201 >/dev/null
python3 tools/ac38_ramp_log.py /tmp/ac38_frames > logs/g1_ac38_n_qc1_per_frame.log
# M addendum G1-AC35: 8p, 7 monkeys off-screen with glyphs (camera parked at the bound)
shot g1_ac35_glyph_arrows_8p 40 --players=8 $FL --no-dummy --cam=600:-200 --log-arrows
shot g1_ac35_m_qc2_qa_7off 40 --players=8 --cam=320:-180 --place=1:320:-100 --fixture-picks=patch,cinder --pick-tick=2 --fixture-layout --no-dummy --log-arrows
# AMEND-N G1-AC40: random per-round layout on fixed seeds (2p R288 and 8p R336)
shot g1_ac40_random_layout_2p_seed7 30 --fixture-picks=patch,cinder --pick-tick=2 --match-seed=7
shot g1_ac40_random_layout_8p_seed7 30 --players=8 --match-seed=7
# L edge arrows (G1-AC35): camera parked at the bound, 4p, every monkey off-screen
shot g1_edge_arrows_4p 40 --players=4 $FL --no-dummy --cam=320:-200 --log-arrows
run --players=4 --no-dummy --cam=320:-200 $FL --log-arrows --quit-after-ticks=61 > logs/g1_ac35_edge_arrows_client.log
# L telegraph arrow (G1-AC37): camera parked at C+(220,220); ring off-screen during the 4296..4355 telegraph
run $FP --no-dummy --place=1:313:180,2:327:180 --cam=540:400 --log-arrows --screenshot=$PWD/proof/g1_telegraph_arrow.png --shot-tick=4320 --quit-after-ticks=4322 > logs/g1_ac37_telegraph_arrow_client.log; up g1_telegraph_arrow
# live 1920x1080 X grabs for the integer-scale check (G1-AC3): 2p R288 and 4p R336
for n in 2 4; do
  rm -f logs/shots/g1_screen_${n}p_1920x1080.log; logshot g1_screen_${n}p_1920x1080 --players=$n $FP
  DISPLAY=:78 "$G" --rendering-driver opengl3 --resolution 1920x1080 --position 0,0 -- --players=$n $FP --quit-after-ticks=400 >/dev/null 2>&1 & GP=$!
  sleep 8; ffmpeg -y -loglevel error -draw_mouse 0 -f x11grab -video_size 1920x1080 -i :78 -frames:v 1 proof/g1_screen_${n}p_1920x1080.png; wait $GP
done
rm -f logs/shots/g1_select_screen_1920x1080.log; logshot g1_select_screen_1920x1080 --quit-after-ticks=99999
DISPLAY=:78 "$G" --rendering-driver opengl3 --resolution 1920x1080 --position 0,0 -- --quit-after-ticks=99999 >/dev/null 2>&1 & GP=$!
sleep 5; ffmpeg -y -loglevel error -draw_mouse 0 -f x11grab -video_size 1920x1080 -i :78 -frames:v 1 proof/g1_select_screen_1920x1080.png; kill $GP
kill $XP
