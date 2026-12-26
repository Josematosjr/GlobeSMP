#!/bin/bash
# Starts a throwaway server, plays through the whole tutorial as a bot, restarts it and checks the save.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=24990
for round in 1 2; do
  $G --headless --path . -- --server --port $PORT --data $D --admin tester > $D/server$round.log 2>&1 & S=$!
  for i in $(seq 50); do grep -q "ready on port" $D/server$round.log && break; sleep 0.2; done
  timeout 55 $G --headless --path . -- --selftest play --port $PORT 2>&1 | grep -v "^$" | grep "^ok\|^FAIL\|^RESULT\|last mess\|ERROR" | cut -c1-230 | uniq | head -70
  kill -INT $S 2>/dev/null; sleep 1; kill $S 2>/dev/null; wait $S 2>/dev/null
done
echo "--- server log ($D)"; grep -h -A2 "ERROR\|Autosave" $D/server*.log | head -${LINES_MAX:-40}
