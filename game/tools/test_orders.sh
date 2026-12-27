#!/bin/bash
# Contracts for miners, and what the shops of a town order: two players fill it together, one is away when it is full, and the server dies in between.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24644}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 100 $G --headless --path . -- --tradetest --who $1 --part $2 --port $PORT > $D/$2-$1.log 2>&1; }
serve 1
bot Ann orders & A=$!; bot Ben orders & B=$!; wait $A $B
kill -9 $S; wait $S 2>/dev/null
serve 2
bot Ann again
bot Ann deals
kill -9 $S; wait $S 2>/dev/null
serve 3
bot Ann later
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/{orders-Ann,orders-Ben,again-Ann,deals-Ann,later-Ann}.log | cut -c1-240
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 5 ] && echo "ORDERS PASSED" || { echo "ORDERS FAILED ($D)"; exit 1; }
