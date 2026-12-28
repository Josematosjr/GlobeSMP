#!/bin/bash
# Several players at once: building in the same place across the planet's seam, leaving and returning, a late
# joiner, friends, and a server that dies without warning. All must end up seeing the same blocks.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24970}
serve() { $G --headless --path . -- --server --games-anywhere --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 100 $G --headless --path . -- --crowdtest --who $1 --part $2 --port $PORT > $D/$1-$2.log 2>&1; }
serve 1
bot Ann build & A=$!; bot Ben build & B=$!
for i in $(seq 200); do [ $(grep -l "^PICTURE" $D/Ann-build.log $D/Ben-build.log 2>/dev/null | wc -l) = 2 ] && break; sleep 0.2; done
bot Cat late & C=$!; wait $A $B $C
kill -9 $S; wait $S 2>/dev/null
serve 2
bot Ann after & A=$!; bot Dan after & B=$!; wait $A $B
kill $S; wait $S 2>/dev/null
cat $D/*-*.log | grep "^ok\|^FAIL\|^RESULT\|^PICTURE\|last mess\|SCRIPT ERROR" | cut -c1-200
grep -h -A2 "ERROR" $D/server*.log | head -20
[ $(grep -h "^PICTURE" $D/*.log | cut -d' ' -f3 | sort -u | wc -l) = 1 ] && [ $(grep -h "^PICTURE" $D/*.log | wc -l) = 5 ] && ! grep -q "^FAIL" $D/*.log && echo "CROWD PASSED" || echo "CROWD FAILED ($D)"
