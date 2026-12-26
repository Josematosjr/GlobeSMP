#!/bin/bash
# Aeris played by the real game without a picture: falling through the clouds, the wind back up, and lightning into stormglass.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24671}
$G --headless --path . -- --server --port $PORT --data $D > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
play() { XDG_DATA_HOME=$D/$1 timeout 110 $G --headless --path . -- --patient --patience 25 --film $PWD/../tools/films/$1.txt --shots $D/shots --join 127.0.0.1:$PORT --name $2 > $D/$1.log 2>&1; }
play aeris Ann & A=$!; play aeris_storm Ben & B=$!; wait $A $B
kill $S; wait $S 2>/dev/null
cat $D/aeris.log $D/aeris_storm.log | grep "^ok\|^FAIL\|^film: \|SCRIPT ERROR" | cut -c1-220
grep -h -A2 "SCRIPT ERROR" $D/server.log | head -20
[ $(cat $D/aeris.log $D/aeris_storm.log | grep -c "^ok") = 5 ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "AERIS PASSED" || { echo "AERIS FAILED ($D)"; exit 1; }
