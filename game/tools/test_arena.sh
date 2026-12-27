#!/bin/bash
# The arena: a duel for money between two players, and beside it, on another server, one player against the gates.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24616}
serve() { $G --headless --path . -- --server --games-anywhere --port $2 --data $D/$2 --quick > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 170 $G --headless --path . -- --arenatest --who $1 --part $2 --port $3 > $D/$2.log 2>&1; }
two() { serve 1 $PORT; bot Ben rival $PORT & local b=$!; bot Ann duel $PORT; wait $b; kill $S; wait $S 2>/dev/null; }
one() { serve 2 $((PORT + 1)); bot Ann gates $((PORT + 1)); kill $S; wait $S 2>/dev/null; }
two & A=$!; one & B=$!; wait $A $B
P="duel rival gates"
for p in $P; do grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/$p.log | cut -c1-330 | uniq; done
grep -h -A2 "ERROR" $D/*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = $(echo $P | wc -w) ] && echo "ARENA PASSED" || { echo "ARENA FAILED ($D)"; exit 1; }
