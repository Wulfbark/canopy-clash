#!/usr/bin/env bash
# Records a 2p autoplay round (P1 scripted water entry + walk-out, P2 deterministic dummy) through round end
# at 1920x1080 on a private Xvfb; writes the per-step edge log and ring log.
set -u; cd "$(dirname "$0")/.."; G="${1:-$HOME/bin/godot}"
Xvfb :77 -screen 0 1920x1080x24 >/dev/null 2>&1 & XP=$!; sleep 1
DISPLAY=:77 "$G" --rendering-driver opengl3 --resolution 1920x1080 --position 0,0 -- --autoplay --log-ring --log-edge --quit-after-round-end > logs/client_autoplay_session.log 2>&1 & GP=$!
sleep 2
ffmpeg -y -loglevel error -draw_mouse 0 -f x11grab -framerate 30 -video_size 1920x1080 -i :77 -c:v libx264 -preset ultrafast -crf 28 -pix_fmt yuv420p proof/g1_session_autoplay.mp4 & FP=$!
wait $GP; sleep 1; kill -INT $FP; wait $FP; kill $XP
