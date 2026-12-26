#!/bin/bash
# Shops, prices and repairs with three players, also after the server dies without warning.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24641}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 100 $G --headless --path . -- --tradetest --who $1 --part $2 --port $PORT > $D/$2-$1.log 2>&1; }
serve 1
bot Ann one & A=$!; bot Ben one & B=$!; bot Cid one & C=$!; wait $A $B $C
kill -9 $S; wait $S 2>/dev/null
serve 2
bot Ann two
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/{one-Ann,one-Ben,one-Cid,two-Ann}.log | cut -c1-240
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 4 ] && echo "TRADE PASSED" || { echo "TRADE FAILED ($D)"; exit 1; }
