#!/bin/bash
# Asteroid belts: digging, missing a rock, calling a ship there, a belt that drifts on while its visitors are away, also over a restart.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24665}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 90 $G --headless --path . -- --rockstest --who $1 --part $2 --port $PORT > $D/$2.log 2>&1; }
serve 1; bot Ann dig; bot Ben drift; kill $S; wait $S 2>/dev/null
serve 2; bot Ann back; kill $S; wait $S 2>/dev/null
for p in dig drift back; do grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/$p.log | cut -c1-330 | uniq; done
grep -h -A2 "ERROR" $D/*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 3 ] && echo "ROCKS PASSED" || { echo "ROCKS FAILED ($D)"; exit 1; }
