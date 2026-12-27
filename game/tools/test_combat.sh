#!/bin/bash
# Two players fight: who may hurt whom, blows, guard, dodge, shots, fire, grenades, losing. Beside it, on another
# server: bows, blasters and their ammunition, throwing, shields.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; PORT=${PORT:-24611}
round() { # port, what Ann does
	local D=$(mktemp -d)
	$G --headless --path . -- --server --port $1 --data $D > $D/server.log 2>&1 & local S=$!
	for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
	bot() { timeout 100 $G --headless --path . -- --combattest --who $1 --part $2 --port $3 > $D/$1.log 2>&1; }
	bot Ann $2 $1 & local A=$!; bot Ben late $1 & local B=$!; wait $A $B
	kill $S; wait $S 2>/dev/null
	cat $D/Ann.log $D/Ben.log | grep "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" | cut -c1-220
	grep -h -A2 "ERROR" $D/server.log | head -20
	[ $(cat $D/Ann.log $D/Ben.log | grep -c "PASSED") = 2 ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "$2 passed" || { echo "$2 FAILED ($D)"; return 1; }
}
O=$(mktemp); X=0; Y=0 # ONLY=build or ONLY=arms runs one of them
[ "$ONLY" != arms ] && { round $PORT build > $O 2>&1 & W=$!; }
[ "$ONLY" != build ] && { round $((PORT + 1)) arms; Y=$?; }
[ -n "$W" ] && { wait $W; X=$?; cat $O; }
[ $X = 0 ] && [ $Y = 0 ] && echo "COMBAT PASSED" || { echo "COMBAT FAILED"; exit 1; }
