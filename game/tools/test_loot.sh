#!/bin/bash
# Several players at the same loot chest: everyone gets their own loot, nobody gets it twice, nobody can break
# it or claim the place, and a server that dies without warning neither loses nor doubles anything.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24960}
$G --headless --path . -- --selftest loot > $D/check.log 2>&1 & CHECK=$!
# a made-up place, 400 blocks from the first crash site
python3 - $D/places.json <<'P'
import json, sys
s = json.load(open("data/crash_sites.json"))["sites"]["earth"][0]
json.dump({"places": [{"id": "earth_test", "name": "Test Ruin", "planet": "earth", "kind": "ruin", "x": (int(s["u"] * 315392) + 400) % 315392, "z": int(s["v"] * 157696), "r": 30}]}, open(sys.argv[1], "w"))
P
X="--places $D/places.json"
serve() { $G --headless --path . -- --server --port $PORT --data $D $X > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 90 $G --headless --path . -- --loottest --who $1 --part $2 --port $PORT $X > $D/$2-$1.log 2>&1; }
serve 1
bot Ann one & A=$!; for i in $(seq 100); do grep -q "sets the scene" $D/one-Ann.log && break; sleep 0.2; done
bot Ben one & B=$!; bot Cat one & C=$!; wait $A $B $C
kill -9 $S; wait $S 2>/dev/null
serve 2
bot Ben two & A=$!; bot Dan two & B=$!; bot Ann two & C=$!; wait $A $B $C
bot Ben three
kill $S; wait $S 2>/dev/null
wait $CHECK
grep "^ok\|^FAIL\|^      [a-z]" $D/check.log | cut -c1-220
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/{one,two,three}-*.log | cut -c1-240
grep -h -A2 "ERROR" $D/server*.log | head -20
n() { grep -h "^NOTE $2 $3 " $D/$1-$2.log | head -1 | cut -d' ' -f4-; }
bad=0; say() { if [ "$2" = 1 ]; then echo "ok    $1"; else echo "FAIL  $1"; bad=1; fi; }
say "four players found four different things" $([ $(grep -h "^NOTE [A-Z][a-z]* vault" $D/*.log | cut -d' ' -f4- | sort -u | wc -l) = 4 ] && echo 1)
say "after the sudden stop the chest holds what Ben left" $([ -n "$(n one Ben left)" ] && [ "$(n one Ben left)" = "$(n two Ben left)" ] && echo 1)
say "and Ben's bag holds what he took" $([ -n "$(n one Ben bag)" ] && [ "$(n one Ben bag)" = "$(n two Ben bag)" ] && echo 1)
[ $bad = 0 ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 8 ] && echo "LOOT PASSED" || { echo "LOOT FAILED ($D)"; exit 1; }
