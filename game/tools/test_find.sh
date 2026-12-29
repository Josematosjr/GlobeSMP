#!/bin/bash
# Friends find each other between a planet and space: three games, Ann in a ship in space, Ben on the ground and Cid, whom nobody knows, (tools/films/find_*.txt).
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24706}
$G --headless --path . -- --server --port $PORT --data $D --admin ann,ben,cid > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
W=(); for n in Ann Ben Cid; do mkdir -p $D/$n/godot; XDG_DATA_HOME=$D/$n timeout ${T:-70} $G --headless --path . -- --film $PWD/../tools/films/find_${n,,}.txt --shots $D --join 127.0.0.1:$PORT --patience 25 --name $n > $D/$n.log 2>&1 & W+=($!); done; wait ${W[@]}
kill $S; wait $S 2>/dev/null
for n in Ann Ben Cid; do grep "^ok\|^FAIL\|SCRIPT ERROR\|film:" $D/$n.log | sort -u | cut -c1-220; done
want=$(cat ../tools/films/find_*.txt | grep -c "^check ")
[ $(cat $D/*.log | grep -c "^ok") = $want ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "FIND PASSED" || { echo "FIND FAILED ($D)"; exit 1; }
