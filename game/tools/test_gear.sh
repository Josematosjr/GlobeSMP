#!/bin/bash
# Parachute, glider, jetpack, hammer, drill and water bucket, played with real keys while a second player watches.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24681}
timeout 60 $G --headless --path . -- --selftest gear > $D/rules.log 2>&1 & R=$!
$G --headless --path . -- --server --port $PORT --data $D --admin ann,ben > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
play() { mkdir -p $D/$1/godot; XDG_DATA_HOME=$D/$1 timeout 150 $G --headless --path . -- --geartest --join 127.0.0.1:$PORT --name $1 > $D/$1.log 2>&1; }
play Ben & B=$!
play Ann; wait $B $R; kill $S; wait $S 2>/dev/null
cat $D/rules.log $D/Ann.log $D/Ben.log | grep "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" | cut -c1-220
grep -h -A4 "SCRIPT ERROR\|USER ERROR" $D/*.log | head -20
[ $(cat $D/*.log | grep -c "^RESULT.*PASSED") = 3 ] && ! grep -q "SCRIPT ERROR" $D/*.log && echo "GEAR PASSED" || { echo "GEAR FAILED ($D)"; exit 1; }
