#!/bin/bash
# Games are opened and joined where they are played, not from the menu: two players against a real server (tools/films/stands_*.txt).
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24763}; F=$PWD/../tools/films
$G --headless --path . -- --server --port $PORT --data $D > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
for n in cat dan; do cat $F/menus_start.txt $F/stands_$n.txt > $D/$n.txt; done
play() { mkdir -p $D/$2/godot; XDG_DATA_HOME=$D/$2 timeout ${T:-120} $G --headless --path . -- --film $D/$1.txt --patience 30 --shots $D --join 127.0.0.1:$PORT --name $2 > $D/$1.log 2>&1; }
play dan Dan & A=$!; play cat Cat; wait $A
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|SCRIPT ERROR\|film:" $D/{cat,dan}.log | cut -c1-260
want=$(cat $D/{cat,dan}.txt | grep -c "^check")
[ $(cat $D/{cat,dan}.log | grep -c "^ok") = $want ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/{cat,dan,server}.log && echo "STANDS PASSED ($want)" || { echo "STANDS FAILED ($D), wanted $want"; exit 1; }
