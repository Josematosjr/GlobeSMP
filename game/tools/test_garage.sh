#!/bin/bash
# Vehicle pads: placing, leaving a vehicle somewhere, leaving the game and coming back, calling it to its pad, landing pads.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24971}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 150 $G --headless --path . -- --garagetest --who $1 --part $2 --port $PORT > $D/$2.log 2>&1; }
serve 1; bot Ann place; kill $S; wait $S 2>/dev/null
serve 2; bot Ben gone; bot Ann back; bot Ann seated; bot Ben town; kill $S; wait $S 2>/dev/null
for p in place gone back seated town; do grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/$p.log | cut -c1-330 | uniq; done
grep -h -A2 "ERROR" $D/*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 5 ] && echo "GARAGE PASSED" || { echo "GARAGE FAILED ($D)"; exit 1; }
