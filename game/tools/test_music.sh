#!/bin/bash
# Radio, records and instruments with two players, and what still plays after the server dies without warning.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24771}
serve() { $G --headless --path . -- --server --port ${2:-$PORT} --data $D/${3:-world} --admin ann > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -qs "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 110 $G --headless --path . -- --musictest --who $1 --part $2 --port ${3:-$PORT} > $D/$2-$1.log 2>&1; }
$G --headless --path . -- --selftest music > $D/check.log 2>&1 & CHECK=$!
mkdir -p $D/world $D/town
(serve t $((PORT + 1)) town; bot Ann town $((PORT + 1)); kill $S; wait $S) 2>/dev/null & TOWN=$!
serve 1
bot Ann one & A=$!; bot Ben one & B=$!; wait $A $B
kill -9 $S; wait $S 2>/dev/null; serve 2
bot Ben two; kill $S; wait $S $CHECK $TOWN 2>/dev/null
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/{check,one-Ann,one-Ben,two-Ben,town-Ann}.log | cut -c1-240 | uniq | head -80
grep -h -A3 "ERROR" $D/*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 5 ] && echo "MUSIC PASSED" || { echo "MUSIC FAILED ($D)"; exit 1; }
