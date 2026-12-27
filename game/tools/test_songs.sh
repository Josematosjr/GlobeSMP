#!/bin/bash
# Song stones, played by two players at once (tools/films/songs_*.txt): one plays the song back, the other listens, then looks for an echo.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24994}
$G --headless --path . -- --server --port $PORT --data $D --admin ann,ben > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
play() { mkdir -p $D/$1/godot; XDG_DATA_HOME=$D/$1 timeout 80 $G --headless --path . -- --film $PWD/../tools/films/songs_$1.txt --shots $D --join 127.0.0.1:$PORT --name $1 > $D/$1.log 2>&1; }
w=(); for n in ann ben; do play $n & w+=($!); done; wait ${w[@]}; kill $S; wait $S 2>/dev/null
cat $D/{ann,ben}.log | grep "^ok\|^FAIL\|SCRIPT ERROR\|film:" | cut -c1-220
grep -h -A2 "SCRIPT ERROR" $D/server.log | head
[ $(cat $D/{ann,ben}.log | grep -c "^ok") = 10 ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "SONGS PASSED" || { echo "SONGS FAILED ($D)"; exit 1; }
