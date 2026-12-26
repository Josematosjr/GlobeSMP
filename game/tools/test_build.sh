#!/bin/bash
# Players build in a real ruin and take each other's blocks away again, but nothing that belongs to the place, also
# after the server died without warning.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24940}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 170 $G --headless --path . -- --buildtest --who $1 --part $2 --port $PORT > $D/$2-$1.log 2>&1; }
serve 1
bot Ben one & A=$!; bot Cat one & B=$!; wait $B
for i in $(seq 200); do grep -q "waits for the server\|^RESULT" $D/one-Ben.log && break; sleep 0.2; done
kill -9 $S; wait $A; wait $S 2>/dev/null
serve 2
bot Ben two
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/{one,two}-*.log | cut -c1-240
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 3 ] && echo "BUILD PASSED" || { echo "BUILD FAILED ($D)"; exit 1; }
