#!/bin/bash
# What a full arena (or, with "4 yard", the training yard, or with GAME=pit before it the Pit) costs the server. arena_cost.sh [people] [spar or yard]
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24618}; N=${1:-8}
$G --headless --path . -- --server --games-anywhere --port $PORT --data $D/save --cost 5 > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
for i in $(seq $N); do timeout 100 $G --headless --path . -- --arenatest --who Bot$i --part ${2:-spar} --calm 1.0 --game ${GAME:-arena} --port $PORT $([ $i = 1 ] && echo --open $N) > $D/bot$i.log 2>&1 & done
sleep ${T:-55}; kill $S; wait $S 2>/dev/null
grep -h "^FAIL" $D/bot*.log; grep "^COST" $D/server.log | python3 -I -c "
import sys,json
for l in sys.stdin:
    d=json.loads(l[l.index('{'):]); u=d.get('use',d)
    print(' '.join('%s %.1f (%.0f)' % (k.replace('part ',''),u[k][0],u[k][2]) for k in ['part games','part combat','sending positions','= the whole frame'] if k in u))"
echo "$D"
