#!/bin/bash
# What 40 busy players cost the server. Each has a real connection; the server weighs every part (scripts/meter.gd).
# Fails when something is over its limit in tools/speed_limits.json. test_speed.sh [players] [seconds]
# Connections are encrypted as in the real game. OPEN=--open measures without that.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24711}; N=${1:-40}; T=${2:-24}
$G --headless --path . -- --server --port $PORT --data $D/save --cost 5 ${OPEN:---encrypt} > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
[ "$OPEN" ] || export GLOBE_SERVER_CERT=$D/save/connection.crt
timeout 150 $G --headless --path . -- --bots $N --port $PORT --seconds $T > $D/bots.log 2>&1 & B=$!
until grep -q "^BUSY\|^FAIL" $D/bots.log || ! kill -0 $B 2>/dev/null; do sleep 0.2; done
echo "START $(grep -c ^COST $D/server.log) $(cat /proc/$S/stat | cut -d' ' -f14,15) $(date +%s%N)" > $D/marks
sleep $((T-2)); echo "STOP $(grep -c ^COST $D/server.log) $(cat /proc/$S/stat | cut -d' ' -f14,15) $(date +%s%N) $(grep VmRSS /proc/$S/status | tr -dc 0-9)" >> $D/marks
wait $B; kill $S 2>/dev/null; wait $S 2>/dev/null
grep -h "^FAIL\|SCRIPT ERROR\|^lost [1-9]\|res://scripts/bots" -A3 $D/bots.log $D/server.log | head -20
# A part that breaks costs nothing, so that is a failure and not a good result.
broken=$(cat $D/bots.log $D/server.log | grep -c "SCRIPT ERROR")
python3 -I ../tools/speed_table.py $D $N ../tools/speed_limits.json && [ $broken = 0 ] || { [ $broken = 0 ] || echo "SPEED FAILED: $broken script errors, see above"; exit 1; }
