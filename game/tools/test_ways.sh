#!/bin/bash
# The six fighting styles in real fights, three on each of two servers.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; PORT=${PORT:-24613}
round() { # port, what Ann does, who comes along
	local D=$(mktemp -d) P=$1 W=$2; shift 2
	$G --headless --path . -- --server --port $P --data $D > $D/server.log 2>&1 & local S=$!
	for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
	bot() { timeout 100 $G --headless --path . -- --waytest --who $1 --part $2 --port $P > $D/$1.log 2>&1; }
	local L=(); bot Ann $W & L+=($!); for b in "$@"; do bot $b late & L+=($!); done; wait ${L[@]}
	kill $S; wait $S 2>/dev/null
	cat $D/[A-Z]*.log | grep "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" | cut -c1-300
	grep -h -A2 "ERROR" $D/server.log | head -20
	[ $(cat $D/[A-Z]*.log | grep -c "PASSED") = $(($# + 1)) ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && echo "$W passed" || { echo "$W FAILED ($D)"; return 1; }
}
O=$(mktemp); round $PORT one Ben > $O 2>&1 & W=$!
round $((PORT + 1)) two Ben Cleo; Y=$?
wait $W; X=$?; cat $O
[ $X = 0 ] && [ $Y = 0 ] && echo "WAYS PASSED" || { echo "WAYS FAILED"; exit 1; }
