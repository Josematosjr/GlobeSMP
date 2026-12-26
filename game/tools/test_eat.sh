#!/bin/bash
# Eating by holding the button and the camera over the shoulder, played with a real mouse button (tools/films/eat_*.txt),
# while a second player watches.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24985}
$G --headless --path . -- --server --port $PORT --data $D --admin ann > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
play() { mkdir -p $D/$1/godot; XDG_DATA_HOME=$D/$1 timeout 110 $G --headless --path . -- --film $PWD/../tools/films/eat_$2.txt --shots $D --join 127.0.0.1:$PORT --name $1 > $D/$1.log 2>&1; }
play Ben ben & B=$!
play Ann ann; wait $B; kill $S; wait $S 2>/dev/null
cat $D/Ann.log $D/Ben.log | grep "^ok\|^FAIL\|SCRIPT ERROR\|film:" | cut -c1-220
[ $(cat $D/Ann.log $D/Ben.log | grep -c "^ok") = 13 ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "EAT PASSED" || { echo "EAT FAILED ($D)"; exit 1; }
