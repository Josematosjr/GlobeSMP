#!/bin/bash
# Stalls of players: two of them, one who leaves, and a server that dies without warning.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24643}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 100 $G --headless --path . -- --stalltest --who $1 --part $2 --port $PORT > $D/$2-$1.log 2>&1; }
serve 1
bot Ann one & A=$!; bot Ben one & B=$!; wait $A $B
bot Ben away
kill -9 $S; wait $S 2>/dev/null
serve 2
bot Ann two
bot Ann meal & A=$!; bot Ben meal & B=$!; wait $A $B
bot Ann paid
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/{one-Ann,one-Ben,away-Ben,two-Ann,meal-Ann,meal-Ben,paid-Ann}.log | cut -c1-240
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 7 ] && echo "STALLS PASSED" || { echo "STALLS FAILED ($D)"; exit 1; }
