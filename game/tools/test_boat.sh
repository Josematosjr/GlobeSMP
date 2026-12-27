#!/bin/bash
# A boat with two people: its dock, building things onto it, the harpoon, sharks, sinking, mending, and a restart.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24669}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout ${3:-170} $G --headless --path . -- --boattest --who $1 --part $2 --port $PORT > $D/$2.log 2>&1; }
note() { for i in $(seq 200); do grep -q "NOTE $2" $D/$1.log 2>/dev/null && return; sleep 0.2; done; }
serve 1
bot Ann ann & A=$!; note ann ready; bot Ben ben & B=$!
wait $A; wait $B; kill -9 $S; wait $S 2>/dev/null
serve 2; bot Ann after 60; kill $S; wait $S 2>/dev/null
for p in ann ben after; do grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/$p.log | cut -c1-330; done
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 3 ] && echo "BOAT PASSED" || { echo "BOAT FAILED ($D)"; exit 1; }
