#!/bin/bash
# Turrets, barriers and sensors: one player holds land, another walks in without leave. Then the server dies without warning.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24606}
serve() { $G --headless --path . -- --server --port $PORT --data $D/world > $D/server-$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server-$1.log && break; sleep 0.2; done; }
bot() { timeout 200 $G --headless --path . -- --defensetest --who $1 --part $2 --port $PORT > $D/$2-$1.log 2>&1; }
serve 1
bot Ann one & A=$!; bot Ben one & B=$!; wait $A; wait $B
kill -9 $S; wait $S 2>/dev/null
serve 2
bot Ann after
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|^NOTE\|^RESULT\|SCRIPT ERROR" $D/*.log | cut -c1-260
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 3 ] && echo "DEFENSE PASSED" || { echo "DEFENSE FAILED ($D)"; exit 1; }
