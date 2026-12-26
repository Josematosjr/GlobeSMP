#!/bin/bash
# Shifts, the borrowed taxi, passengers and pay with a real server and made-up players, then the rules and the data.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d)
timeout 90 $G --headless --path . -- --jobstest --data $D/w --port ${PORT:-24721} > $D/log 2>&1 &
timeout 60 $G --headless --path . -- --selftest jobs > $D/rules 2>&1 &
wait
grep -h -A6 "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/rules $D/log | grep -v "^$\|^--$" | cut -c1-600
[ "$(cat $D/rules $D/log | grep -c '^RESULT PASSED')" = 2 ] && ! grep -q "SCRIPT ERROR" $D/log $D/rules && echo "JOBS PASSED" || { echo "JOBS FAILED ($D)"; exit 1; }
