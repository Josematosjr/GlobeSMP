#!/bin/bash
# The room inside a large ship with two people: door, walking, shelf, guests, flight, leaving the game and coming back,
# and a server that died without warning.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24668}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 80 $G --headless --path . -- --decktest --who $1 --part $2 --port $PORT > $D/$2.log 2>&1; }
note() { for i in $(seq 150); do grep -q "NOTE $2" $D/$1.log 2>/dev/null && return; sleep 0.2; done; }
serve 1
bot Ann first
bot Ann back & A=$!; note back shut
bot Ben guest & B=$!
wait $A
bot Ann again & A=$!
note again "stop the server"; wait $B; kill -9 $S; wait $S 2>/dev/null; wait $A
serve 2
bot Ann after
kill $S; wait $S 2>/dev/null
for p in first back guest again after; do grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/$p.log | cut -c1-330; done
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 5 ] && echo "DECK PASSED" || { echo "DECK FAILED ($D)"; exit 1; }
