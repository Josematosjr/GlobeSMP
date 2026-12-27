#!/bin/bash
# Dangers of the land, played by four players at once (tools/films/perils_*.txt): thrown, burned, poisoned, struck, blown, carried.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24992}
$G --headless --path . -- --server --port $PORT --data $D --admin ann,ben,cat,dan > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
play() { mkdir -p $D/$1/godot; XDG_DATA_HOME=$D/$1 timeout 110 $G --headless --path . -- --film $PWD/../tools/films/perils_$1.txt --shots $D --join 127.0.0.1:$PORT --name $1 > $D/$1.log 2>&1; }
w=(); for n in ann ben cat dan; do play $n & w+=($!); done; wait ${w[@]}; kill $S; wait $S 2>/dev/null
cat $D/{ann,ben,cat,dan}.log | grep "^ok\|^FAIL\|SCRIPT ERROR\|film:" | cut -c1-220
grep -h -A2 "SCRIPT ERROR" $D/server.log | head
[ $(cat $D/{ann,ben,cat,dan}.log | grep -c "^ok") = 9 ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "PERILS PASSED" || { echo "PERILS FAILED ($D)"; exit 1; }
