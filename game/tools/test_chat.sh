#!/bin/bash
# The chat and the console with real keys and a controller: Up and Down bring back earlier lines, Tab completes commands (tools/films/chat_jose.txt).
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24966}; F=$PWD/../tools/films/chat_jose.txt
$G --headless --path . -- --server --port $PORT --data $D --admin jose > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
mkdir -p $D/u; grep -v "^shot" $F > $D/film.txt
XDG_DATA_HOME=$D/u timeout ${T:-90} $G --headless --path . -- --film $D/film.txt --patience 20 --shots $D --join 127.0.0.1:$PORT --name Jose > $D/jose.log 2>&1
kill $S; wait $S 2>/dev/null
grep "^ok\|^FAIL\|SCRIPT ERROR\|film:" $D/jose.log | cut -c1-240
want=$(grep -c "^check" $F)
[ $(grep -c "^ok" $D/jose.log) = $want ] && ! grep -q "^FAIL\|SCRIPT ERROR" $D/jose.log $D/server.log && echo "CHAT PASSED ($want)" || { echo "CHAT FAILED ($D), wanted $want"; exit 1; }
