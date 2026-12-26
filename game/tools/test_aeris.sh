#!/bin/bash
# Aeris played by the real game without a picture: falling through the clouds, the wind back up, lightning into stormglass, a ride on a whale, animals and enemies.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24671}
# every film has a world of its own, because weather and enemies are shared by everybody on one
play() { # film port
  $G --headless --path . -- --server --port $2 --data $D/world_$1 > $D/server_$1.log 2>&1 & local S=$!
  for i in $(seq 150); do grep -q "ready on port" $D/server_$1.log && break; sleep 0.2; done
  XDG_DATA_HOME=$D/$1 timeout 110 $G --headless --path . -- --patient --patience 25 --film $PWD/../tools/films/$1.txt --shots $D/shots --join 127.0.0.1:$2 --name Ann > $D/$1.log 2>&1
  kill $S; wait $S 2>/dev/null
}
W=""; for f in ${FILMS:-aeris aeris_storm aeris_life aeris_hunt}; do play $f $PORT & W="$W $!"; PORT=$((PORT + 1)); done; wait $W
cat $D/aeris*.log | grep "^ok\|^FAIL\|^film: \|SCRIPT ERROR" | cut -c1-220
grep -h -A2 "SCRIPT ERROR" $D/server_*.log | head -20
[ $(cat $D/aeris*.log | grep -c "^ok") = 10 ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "AERIS PASSED" || { echo "AERIS FAILED ($D)"; exit 1; }
