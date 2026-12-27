#!/bin/bash
# What the screen says during play, with two games: requests of friends and nations come as one card at a time and are
# answered with a key, the work card knows the shift, gauges and flight hints appear (tools/films/hud_*.txt).
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24961}
timeout 60 $G --headless --path . -- --selftest alerts > $D/rules.log 2>&1 & R=$!
$G --headless --path . -- --server --port $PORT --data $D --admin ann,ben > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
W=(); for n in Ann Ben; do mkdir -p $D/$n/godot; XDG_DATA_HOME=$D/$n timeout ${T:-110} $G --headless --path . -- --film $PWD/../tools/films/hud_${n,,}.txt --shots $D --join 127.0.0.1:$PORT --patience 25 --name $n > $D/$n.log 2>&1 & W+=($!); done; wait ${W[@]}; wait $R
kill $S; wait $S 2>/dev/null
for n in rules Ann Ben server; do grep "^ok\|^FAIL\|SCRIPT ERROR\|film:" $D/$n.log | cut -c1-240; done
want=$(cat ../tools/films/hud_*.txt | grep -c "^check ")
[ $(cat $D/Ann.log $D/Ben.log | grep -c "^ok") = $want ] && grep -q "^RESULT PASSED" $D/rules.log && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "HUD PASSED" || { echo "HUD FAILED ($D)"; exit 1; }
