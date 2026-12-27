#!/bin/bash
# What 40 busy players cost the server. Each has a real connection; the server weighs every part (scripts/meter.gd).
# Fails when something is over its limit in tools/speed_limits.json. test_speed.sh [players] [seconds] [mixed|spread|crowd] [all|evening]
# Connections are encrypted as in the real game. OPEN=--open measures without that. The limits are for 40. More than 120 players come from several programs, so that these are not what is slow; look at their pictures per second.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24711}; N=${1:-40}; T=${2:-24}; W=${3:-mixed}; L=${4:-all}; P=$(( (N + 119) / 120 ))
$G --headless --path . -- --server --port $PORT --data $D/save --cost 5 --max-players $N ${OPEN:---encrypt} > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
[ "$OPEN" ] || export GLOBE_SERVER_CERT=$D/save/connection.crt
B=""
for p in $(seq 0 $((P-1))); do a=$((N * p / P)); timeout 420 nice -n 15 $G --headless --path . -- --bots $((N * (p + 1) / P - a)) --first $a --place $W --life $L --go $D/go --port $PORT --seconds $T > $D/bots$p.log 2>&1 & B="$B $!"; done
until [ $(cat $D/bots?.log | grep -c "^THERE\|^FAIL") -ge $P ] || ! kill -0 $B 2>/dev/null; do sleep 0.2; done
touch $D/go
until [ $(cat $D/bots?.log | grep -c "^BUSY\|^FAIL") -ge $P ] || ! kill -0 $B 2>/dev/null; do sleep 0.2; done
spent() { cut -d')' -f2 /proc/$S/task/$S/stat | cut -d' ' -f13,14; }
echo "START $(grep -c ^COST $D/server.log) $(cat /proc/$S/stat | cut -d' ' -f14,15) $(date +%s%N) 0 $(spent)" > $D/marks
sleep $((T-2)); echo "STOP $(grep -c ^COST $D/server.log) $(cat /proc/$S/stat | cut -d' ' -f14,15) $(date +%s%N) $(grep VmRSS /proc/$S/status | tr -dc 0-9) $(spent)" >> $D/marks
wait $B; cat $D/bots?.log > $D/bots.log; kill $S 2>/dev/null; wait $S 2>/dev/null
grep -h "^FAIL\|SCRIPT ERROR\|^lost [1-9]\|res://scripts/bots" -A3 $D/bots.log $D/server.log | head -20
# A part that breaks costs nothing, so that is a failure and not a good result.
broken=$(cat $D/bots.log $D/server.log | grep -c "SCRIPT ERROR")
python3 -I ../tools/speed_table.py $D $N ../tools/speed_limits.json && [ $broken = 0 ] || { [ $broken = 0 ] || echo "SPEED FAILED: $broken script errors, see above"; exit 1; }
