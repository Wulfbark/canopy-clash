#!/usr/bin/env bash
# Gate 1 (Amendment A) proof screenshots: in-engine 640x360 frames + 3x nearest 1920x1080 copies.
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"; mkdir -p proof
Xvfb :78 -screen 0 1920x1080x24 >/dev/null 2>&1 & XP=$!; sleep 1
shot() { local name=$1 tick=$2; shift 2
  for mode in color gray; do
    local extra=""; [[ $mode == gray ]] && extra="--grayscale"
    DISPLAY=:78 "$G" --rendering-driver opengl3 --resolution 1920x1080 -- --screenshot=$PWD/proof/${name}_${mode}.png --shot-tick=$tick --quit-after-ticks=$((tick+2)) $extra "$@" >/dev/null 2>&1
    ffmpeg -y -loglevel error -i proof/${name}_${mode}.png -vf scale=1920:1080:flags=neighbor proof/${name}_${mode}_1080p.png
  done; echo "shot $name"; }
shot g1_2p_intact 30
shot g1_2p_telegraph 300
shot g1_2p_dropped 345
shot g1_8p_intact 30 --players=8
shot g1_hp_bars_61_60_31_30_water 20 --players=5 --no-dummy --set-hp=1:61000,2:60000,3:31000,4:30000 --place=5:452:180
shot g1_obst_monkey_under_canopy 30 --no-dummy --place=2:320:214
shot g1_obst_stump 30 --no-dummy --tree-hp=0 --place=2:320:205
shot g1_obst_rock_telegraph 985 --no-dummy
# live 1920x1080 X grab for integer-scale check
DISPLAY=:78 "$G" --rendering-driver opengl3 --resolution 1920x1080 --position 0,0 -- --quit-after-ticks=400 >/dev/null 2>&1 & GP=$!
sleep 3; ffmpeg -y -loglevel error -draw_mouse 0 -f x11grab -video_size 1920x1080 -i :78 -frames:v 1 proof/g1_screen_1920x1080.png; wait $GP
kill $XP
