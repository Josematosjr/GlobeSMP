#!/bin/bash
# The training yard: one player goes through drills on a real server.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24619}
$G --headless --path . -- --selftest training > $D/self.log 2>&1
$G --headless --path . -- --server --games-anywhere --port $PORT --data $D/data --quick > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
(timeout 100 $G --headless --path . -- --arenatest --who Ann --part train --port $PORT > $D/train.log 2>&1) & B=$!; while kill -0 $B 2>/dev/null; do grep -q "Failed to load script" $D/train.log 2>/dev/null && { pkill -P $B; break; }; sleep 0.5; done; wait $B 2>/dev/null
kill $S; wait $S 2>/dev/null
grep -h "^FAIL\|^RESULT\|SCRIPT ERROR" $D/self.log | cut -c1-330
grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/train.log | cut -c1-330 | uniq
grep -h -A2 "SCRIPT ERROR" $D/*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && grep -q "^RESULT.*PASSED" $D/train.log && grep -q "^ok" $D/self.log && echo "TRAINING PASSED" || { echo "TRAINING FAILED ($D)"; exit 1; }
