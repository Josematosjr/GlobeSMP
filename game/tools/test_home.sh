#!/bin/bash
# Furniture, doors and beds with two players, and what is left of them after the server dies without warning.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24980}
$G --headless --path . -- --selftest home > $D/check.log 2>&1 & CHECK=$!
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 100 $G --headless --path . -- --hometest --who $1 --part $2 --port $PORT > $D/$2-$1.log 2>&1; }
serve 1
bot Ann one & A=$!; bot Ben one & B=$!; wait $A $B
kill -9 $S; wait $S 2>/dev/null
serve 2
bot Ben two
kill $S; wait $S 2>/dev/null
wait $CHECK
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/{check,one-Ann,one-Ben,two-Ben}.log | cut -c1-240
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 4 ] && echo "HOME PASSED" || { echo "HOME FAILED ($D)"; exit 1; }
