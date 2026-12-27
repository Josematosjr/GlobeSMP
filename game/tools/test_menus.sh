#!/bin/bash
# The inventory, creative mode and the list of players with real clicks, two players against a real server (tools/films/menus_*.txt).
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24761}; F=$PWD/../tools/films
$G --headless --path . -- --server --port $PORT --data $D --admin ann > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
for n in ann ben; do cat $F/menus_start.txt $F/menus_$n.txt > $D/$n.txt; done
cp $F/menus_back.txt $D/back.txt
play() { mkdir -p $D/$2/godot; XDG_DATA_HOME=$D/$2 timeout ${T:-90} $G --headless --path . -- --film $D/$1.txt --patience 20 --shots $D --join 127.0.0.1:$PORT --name $2 > $D/$1.log 2>&1; }
play ann Ann & A=$!
play ben Ben
wait $A
play back Ben
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|SCRIPT ERROR\|film:" $D/{ann,ben,back}.log | cut -c1-260
want=$(cat $D/{ann,ben,back}.txt | grep -c "^check")
[ $(cat $D/{ann,ben,back}.log | grep -c "^ok") = $want ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/{ann,ben,back,server}.log && echo "MENUS PASSED ($want)" || { echo "MENUS FAILED ($D), wanted $want"; exit 1; }
