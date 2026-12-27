#!/bin/bash
# Every quest and random job in the data, then a real player at a notice board, and what is left after the server was killed.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24631}
timeout 100 $G --headless --path . -- --selftest quests > $D/data.log 2>&1
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 150 $G --headless --path . -- --questtest --who $1 --part $2 --port $PORT > $D/$1-$2.log 2>&1; }
serve 1; bot Ann build; kill -9 $S; wait $S 2>/dev/null
serve 2; bot Ann after; kill $S; wait $S 2>/dev/null
cat $D/data.log $D/*-*.log | grep -A12 "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" | grep -v "^Godot\|^$" | cut -c1-240
grep -h -A3 "ERROR" $D/server*.log $D/*-*.log | head -30
[ $(cat $D/data.log $D/*-*.log | grep -c "^RESULT.*PASSED") = 3 ] && ! grep -q "SCRIPT ERROR" $D/*.log && echo "QUESTS PASSED" || echo "QUESTS FAILED ($D)"
