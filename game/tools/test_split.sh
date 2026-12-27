#!/bin/bash
# Split screen: two games on one computer with an account each, both hearing the same simulated controllers.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24703}
$G --headless --path . -- --server --port $PORT --data $D --admin lea > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
half() { XDG_DATA_HOME=$D/home GLOBE_PLAYER_NAME=$3 timeout ${T:-90} $G --headless --path . -- --split $1 --split-link $((PORT+1)),$((PORT+2)) --share 2 --film $PWD/../tools/films/split_$2.txt --shots $D --join 127.0.0.1:$PORT > $D/$2.log 2>&1; }
half 1 left Lea & a=$!; half 2 right Rob & b=$!; wait $a $b
kill $S; wait $S 2>/dev/null
want=$(cat ../tools/films/split_*.txt | grep -c "^gd print(\['FAIL")
grep -h "^ok\|^FAIL\|SCRIPT ERROR\|film:" $D/left.log $D/right.log | cut -c1-220
for n in 1 2; do [ -f $D/home/godot/app_userdata/Globe/split_$n/settings.cfg ] && echo "ok   half $n keeps its own settings" || echo "FAIL half $n keeps its own settings"; done | tee $D/files.log
[ $(cat $D/left.log $D/right.log | grep -c "^ok") = $want ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "SPLIT PASSED" || { echo "SPLIT FAILED ($D)"; exit 1; }
