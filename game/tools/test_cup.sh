#!/bin/bash
# A tournament of three for money, the ranking, and two who are brought together because they look for an opponent.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24620}
$G --headless --path . -- --server --games-anywhere --port $PORT --data $D/save --quick > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
bot() { timeout 170 $G --headless --path . -- --arenatest --who $1 --part $2 --port $PORT > $D/$1.log 2>&1; }
bot Ben guest & A=$!; bot Cleo guest & B=$!; bot Ann cup; wait $A $B; kill $S; wait $S 2>/dev/null
for p in Ann Ben Cleo; do grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/$p.log | cut -c1-600 | uniq; done
grep -h -A2 "ERROR" $D/*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 3 ] && echo "CUP PASSED" || { echo "CUP FAILED ($D)"; exit 1; }
