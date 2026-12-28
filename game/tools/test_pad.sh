#!/bin/bash
# The game played with nothing but a controller (tools/films/pad_*.txt), each film as a player of its own.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24701}
$G --headless --path . -- --server --port $PORT --data $D --admin ann,ben,cat,dan > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
play() { mkdir -p $D/$1/godot; XDG_DATA_HOME=$D/$1 timeout ${T:-130} $G --headless --path . -- --film ${FILMS:-$PWD/../tools/films/pad_}$2.txt --shots $D --join 127.0.0.1:$PORT --name $1 > $D/$1.log 2>&1; }
W=(); for n in ${WHO:-Ann Ben Cat Dan}; do play $n ${n,,} & W+=($!); done; wait ${W[@]}
kill $S; wait $S 2>/dev/null
for n in ${WHO:-Ann Ben Cat Dan}; do grep "^ok\|^FAIL\|SCRIPT ERROR\|film:" $D/$n.log | cut -c1-220; done
want=0; for n in ${WHO:-Ann Ben Cat Dan}; do want=$((want+$(grep -c "^gd print(\['FAIL" ${FILMS:-../tools/films/pad_}${n,,}.txt))); done
[ $(cat $D/*.log | grep -c "^ok") = $want ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "PAD PASSED" || { echo "PAD FAILED ($D)"; exit 1; }
