#!/bin/bash
# Two players fight: who may hurt whom, blows, guard, dodge, shots, fire, grenades, losing.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24611}
$G --headless --path . -- --server --port $PORT --data $D > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
bot() { timeout 100 $G --headless --path . -- --combattest --who $1 --part $2 --port $PORT > $D/$1.log 2>&1; }
bot Ann build & A=$!; bot Ben late & B=$!; wait $A $B
kill $S; wait $S 2>/dev/null
cat $D/Ann.log $D/Ben.log | grep "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" | cut -c1-220
grep -h -A2 "ERROR" $D/server.log | head -20
[ $(cat $D/Ann.log $D/Ben.log | grep -c "PASSED") = 2 ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "COMBAT PASSED" || { echo "COMBAT FAILED ($D)"; exit 1; }
