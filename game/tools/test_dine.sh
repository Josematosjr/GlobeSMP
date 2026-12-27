#!/bin/bash
# A restaurant and a salon with two players: table, order, money back, haircut from the chair.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24646}
$G --headless --path . -- --server --port $PORT --data $D > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
bot() { timeout 150 $G --headless --path . -- --dinetest --who $1 --part one --port $PORT > $D/$1.log 2>&1; }
bot Ann & A=$!; bot Ben & B=$!; wait $A $B
kill $S; wait $S 2>/dev/null
grep -h -A5 "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/Ann.log $D/Ben.log | grep "^ok\|^FAIL\|^RESULT\|last mess\|ERROR\|at:" | cut -c1-260
grep -h -A2 "ERROR" $D/server.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 2 ] && echo "DINE PASSED" || { echo "DINE FAILED ($D)"; exit 1; }
