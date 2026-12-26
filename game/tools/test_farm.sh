#!/bin/bash
# Hoes, seeds, buckets, shears, saplings, trees that fall whole, things dropped for a friend, and all of it after
# the server was killed.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24975}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 150 $G --headless --path . -- --farmtest --who $1 --part $2 --port $PORT > $D/$1-$2.log 2>&1; }
serve 1
bot Ann build & A=$!
for i in $(seq 500); do grep -q "^ANN READY\|^RESULT" $D/Ann-build.log 2>/dev/null && break; sleep 0.2; done
bot Ben late & B=$!; wait $A $B
kill -9 $S; wait $S 2>/dev/null
serve 2; bot Ann after; kill $S; wait $S 2>/dev/null
cat $D/*-*.log | grep "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" | cut -c1-220
grep -h -A3 "ERROR" $D/server*.log $D/*-*.log | head -30
[ $(cat $D/*-*.log | grep -c "^RESULT.*PASSED") = 3 ] && ! grep -q "SCRIPT ERROR" $D/*.log && echo "FARM PASSED" || echo "FARM FAILED ($D)"
