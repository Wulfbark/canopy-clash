#!/usr/bin/env bash
# Records a full shrink (autoplay) at 1920x1080 on a private Xvfb. Usage: tools/record_session.sh [godot]
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"
Xvfb :77 -screen 0 1920x1080x24 >/dev/null 2>&1 & XP=$!; sleep 1
DISPLAY=:77 "$G" --rendering-driver opengl3 --resolution 1920x1080 --position 0,0 -- --autoplay --log-ring --quit-after-ticks=10300 > logs/client_autoplay_ring.log 2>&1 & GP=$!
sleep 3; ffmpeg -y -loglevel error -draw_mouse 0 -f x11grab -video_size 1920x1080 -i :77 -frames:v 1 proof/g1_screen_1920x1080.png
ffmpeg -y -loglevel error -draw_mouse 0 -f x11grab -framerate 30 -video_size 1920x1080 -i :77 -t 178 -c:v libx264 -preset ultrafast -crf 28 -pix_fmt yuv420p proof/g1_full_shrink_autoplay.mp4 & FP=$!
wait $GP; wait $FP; kill $XP
