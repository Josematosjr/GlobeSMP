#!/bin/bash
# Players who do nothing: asked, let go, saved, and back in the same place, on foot, in the air and in a game for money.
# At the same time one real game (tools/films/idle.txt), where a key and the mouse answer the question.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24731}
$G --headless --path . -- --server --games-anywhere --port $PORT --data $D --idle 8,20,5,30 > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
bot() { timeout 60 $G --headless --path . -- --idletest --who $1 --part $2 --port $PORT > $D/$2.log 2>&1; }
(bot Ann sleeps; bot Ann wakes) & A=$!
bot Ben works & B=$!
(bot Cat flies; bot Cat lands) & C=$!
(bot Dan bets; bot Dan broke) & E=$!
mkdir -p $D/eve/godot; XDG_DATA_HOME=$D/eve timeout 90 $G --headless --path . -- --film $PWD/../tools/films/idle.txt --shots $D --join 127.0.0.1:$PORT --name Eve > $D/eve.log 2>&1 & F=$!
wait $A $B $C $E $F; kill $S; wait $S 2>/dev/null
P="sleeps wakes works flies lands bets broke"
for p in $P eve; do grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/$p.log | cut -c1-300; done
grep -h -A2 "ERROR" $D/server.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = $(echo $P | wc -w) ] && [ $(grep -c "^ok" $D/eve.log) = 8 ] && echo "IDLE PASSED" || { echo "IDLE FAILED ($D)"; exit 1; }
