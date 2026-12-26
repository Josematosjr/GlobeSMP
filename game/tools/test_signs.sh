#!/bin/bash
# Signs people write on: two players, land of one of them, and a server that dies without warning. Then one who writes with a controller.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24661}
serve() { $G --headless --path . -- --server --port $PORT --data $D --admin cat > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 100 $G --headless --path . -- --signstest --who $1 --part $2 --port $PORT > $D/$2-$1.log 2>&1; }
serve 1
bot Ann one & A=$!; bot Ben one & B=$!; wait $A $B
kill -9 $S; wait $S 2>/dev/null
serve 2
bot Ben two & B=$!
mkdir -p $D/home; XDG_DATA_HOME=$D/home timeout 80 $G --headless --path . -- --film $PWD/../tools/films/signs_pad.txt --shots $D --join 127.0.0.1:$PORT --name Cat > $D/pad.log 2>&1
wait $B
kill $S; wait $S 2>/dev/null
$G --headless --path . -- --check --data $D 2>/dev/null | grep "GLOBE-CHECK" > $D/check
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/{one-Ann,one-Ben,two-Ben,pad}.log | cut -c1-240
grep -h -A2 "ERROR" $D/server*.log | head -20
grep -q '"ok":true' $D/check && grep -q '"sign":' $D/check || { echo "FAIL the check of the save: $(cut -c1-300 $D/check)"; exit 1; }
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -c "^ok" $D/pad.log) = $(grep -c "^gd print(\['FAIL" ../tools/films/signs_pad.txt) ] && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 3 ] && echo "SIGNS PASSED" || { echo "SIGNS FAILED ($D)"; exit 1; }
