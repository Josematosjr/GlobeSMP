#!/bin/bash
# Distress calls, world events, treasure, photos, fishing and the museum: a real server with players who are only made up.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d)
timeout 45 $G --headless --path . -- --funtest --data $D/w --port ${PORT:-24632} > $D/log 2>&1
grep -h -A6 "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/log | grep -v "^$" | cut -c1-600
grep -q "^RESULT PASSED" $D/log && ! grep -q "SCRIPT ERROR" $D/log && echo "FUN PASSED" || { echo "FUN FAILED ($D)"; exit 1; }
