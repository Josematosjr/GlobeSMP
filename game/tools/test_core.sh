#!/bin/bash
# What features share: money set aside, alerts, what players did. The first run is killed, the second looks at what was saved.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); P=${PORT:-24950}
timeout 60 $G --headless --path . -- --coretest one --data $D/w --port $P > $D/one.log 2>&1
timeout 60 $G --headless --path . -- --coretest two --data $D/w --port $P > $D/two.log 2>&1
grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/one.log $D/two.log
[ $(cat $D/*.log | grep -c "^RESULT PASSED") = 2 ] && ! grep -q "SCRIPT ERROR" $D/*.log && echo "CORE PASSED" || { echo "CORE FAILED ($D)"; exit 1; }
