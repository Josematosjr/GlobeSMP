#!/bin/bash
# Leaving the game in a ship and coming back inside it: parked, over a planet, in space, after a crash of the game,
# after somebody built in that place, with a passenger, and after a server that died without warning.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24970}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 60 $G --headless --path . -- --seattest --who $1 --part $2 --port $PORT > $D/$2.log 2>&1; }
note() { for i in $(seq 150); do grep -q "NOTE $2" $D/$1.log 2>/dev/null && return; sleep 0.2; done; }
serve 1
for p in first lost again; do bot Ann $p; done
bot Ben builder
bot Ann built
bot Ann space
bot Ben rider & B=$!
bot Ann pilot
note rider "flying on"
bot Ann passenger; bot Ann taker & A=$!
wait $B
note taker "stop the server"; kill -9 $S; wait $S 2>/dev/null; wait $A
serve 2
bot Ann after & A=$!; for i in $(seq 100); do grep -q "sudden stop" $D/after.log && break; sleep 0.1; done
bot Ben friend; wait $A
kill $S; wait $S 2>/dev/null
for p in first lost again builder built space pilot rider passenger taker after friend; do grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/$p.log | cut -c1-330; done
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 12 ] && echo "SEAT PASSED" || { echo "SEAT FAILED ($D)"; exit 1; }
