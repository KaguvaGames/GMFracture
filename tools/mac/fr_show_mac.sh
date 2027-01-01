#!/bin/bash
# Renders the demo's film on the Mac, after fr_run_mac.sh has built it: pictures in the runner's save folder, fracture_show/
#     bash tools/mac/fr_show_mac.sh temple|sword|throw|burst|cut|window|castle|geode|vase
D=/tmp/gmx_gmfracture/bin/game.ios; RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
S="$HOME/Library/Application Support/com.yoyogames.macyoyorunner/fracture_show"; rm -rf "$S"
open -n -a "$RT/mac/YoYo Runner.app" --env GMFRACTURE_SHOW=$1 --args -game "$D"
sleep 5; for i in $(seq 1500); do pgrep -f "game $D" >/dev/null || break; sleep 1; done
pkill -f "game $D"; echo "film $1 done"
