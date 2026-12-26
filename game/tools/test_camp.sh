#!/bin/bash
# Three players at one crash site: new players may take what the tutorial needs, nobody runs short, and everything
# grows back when they finish or leave, also after the server died without warning. test_camp.sh [earth|oruna]
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24930}; PL=${1:-earth}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 170 $G --headless --path . -- --camptest --who $1 --part $2 --planet $PL --port $PORT > $D/$2-$1.log 2>&1; }
serve 1
bot Ann one & A=$!; bot Ben one & B=$!; bot Cat one & C=$!; wait $B $C
for i in $(seq 200); do grep -q "waits for the server\|^RESULT" $D/one-Ann.log && break; sleep 0.2; done
kill -9 $S; wait $A; wait $S 2>/dev/null
serve 2
bot Ann two
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/{one,two}-*.log | cut -c1-240
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 4 ] && echo "CAMP PASSED" || { echo "CAMP FAILED ($D)"; exit 1; }
