#!/usr/bin/env bash
# G1-AC18/AC21 recording: P1 (Patch) walks into rock and tree (fixture direct walk: block + slide), P2 test monkey
# (Cinder) on move orders; rock telegraph 930 / sinks 990, tree telegraph 3108 / sinks 3168 (L, R 288).
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"
Xvfb :76 -screen 0 1920x1080x24 >/dev/null 2>&1 & XP=$!; sleep 1
ffmpeg -y -loglevel error -draw_mouse 0 -f x11grab -framerate 30 -video_size 1920x1080 -i :76 -c:v libx264 -preset ultrafast -crf 28 -pix_fmt yuv420p proof/g1_obstacles_session.mp4 & FP=$!
sleep 1
DISPLAY=:76 "$G" --rendering-driver opengl3 --resolution 1920x1080 --position 0,0 -- --fixture-layout --fixture-picks=patch,cinder --pick-tick=30 --autoplay-obstacles --log-ring --quit-after-ticks=3230 > logs/client_obstacles_session.log 2>&1
sleep 1; kill -INT $FP; wait $FP; kill $XP
