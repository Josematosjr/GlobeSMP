#!/bin/bash
# Group games: lobbies, bets, bots, leaving and coming back, a sudden stop of the server in the middle, belongings.
# Four servers side by side: a whole game, lost connections, a game that lends things and places, races. Then two who build.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24691}
serve() { $G --headless --path . -- --server --games-anywhere --port $2 --data $D/$2 --quick > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 240 $G --headless --path . -- --gamestest --who $1 --part $2 --port $3 > $D/$2.log 2>&1; }
whole() { serve 1 $PORT; bot Ben guest $PORT & local b=$!
	for i in $(seq 400); do grep -q "Ben ran /credits" $D/server1.log && break; sleep 0.2; done # who is online is invited
	bot Ann host $PORT; wait $b; kill $S; wait $S 2>/dev/null; }
lost() {
	local p=$((PORT + 1)); serve 2 $p
	bot Ann drops $p; bot Ann returns $p & local b=$!
	for i in $(seq 400); do grep -q "is taken again" $D/returns.log 2>/dev/null && break; sleep 0.2; done
	kill -9 $S; wait $S 2>/dev/null; wait $b
	serve 3 $p; bot Ann refund $p; bot Ann tables $p; kill $S; wait $S 2>/dev/null
}
lent() {
	local p=$((PORT + 2)); serve 4 $p
	bot Ann aboard $p; bot Ann aboard2 $p & local b=$!
	for i in $(seq 400); do grep -q "still without own things" $D/aboard2.log 2>/dev/null && break; sleep 0.2; done
	kill -9 $S; wait $S 2>/dev/null; wait $b
	serve 5 $p; bot Ann ashore $p; kill $S; wait $S 2>/dev/null
}
races() {
	local p=$((PORT + 3)); serve 6 $p
	bot Ann race $p; bot Ann race2 $p & local b=$!
	for i in $(seq 200); do grep -q "waiting for the end" $D/race2.log 2>/dev/null && break; sleep 0.2; done
	sleep 2.5; kill -9 $S; wait $S 2>/dev/null; wait $b # by then everything was saved in the middle of the race
	serve 7 $p; bot Ann race3 $p; kill $S; wait $S 2>/dev/null
}
shows() { # two build, and one of them loses the connection
	local p=$((PORT + 4)); serve 8 $p
	{ bot Ben show2 $p; bot Ben show3 $p; } & local b=$!
	for i in $(seq 400); do grep -q "Ben ran /credits" $D/server8.log && break; sleep 0.2; done
	bot Ann show $p; wait $b; kill $S; wait $S 2>/dev/null
}
whole & A=$!; lost & B=$!; lent & C=$!; races & E=$!; wait $A $B $C $E; shows
P="guest host drops returns refund tables aboard aboard2 ashore race race2 race3 show show2 show3"
for p in $P; do grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/$p.log | cut -c1-330 | uniq; done
grep -h -A2 "ERROR" $D/*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = $(echo $P | wc -w) ] && echo "GAMES PASSED" || { echo "GAMES FAILED ($D)"; exit 1; }
