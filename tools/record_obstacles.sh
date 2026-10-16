#!/usr/bin/env bash
# G1-AC18/AC21 recording: P1 walks into rock and tree (block + slide), dummy P2 moving, rock sinks at 1017, tree at 3390 (Amend G, R 168).
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"
Xvfb :76 -screen 0 1920x1080x24 >/dev/null 2>&1 & XP=$!; sleep 1
DISPLAY=:76 "$G" --rendering-driver opengl3 --resolution 1920x1080 --position 0,0 -- --autoplay-obstacles --log-ring --quit-after-ticks=3450 > logs/client_obstacles_session.log 2>&1 & GP=$!
sleep 2
ffmpeg -y -loglevel error -draw_mouse 0 -f x11grab -framerate 30 -video_size 1920x1080 -i :76 -c:v libx264 -preset ultrafast -crf 28 -pix_fmt yuv420p proof/g1_obstacles_session.mp4 & FP=$!
wait $GP; sleep 1; kill -INT $FP; wait $FP; kill $XP
