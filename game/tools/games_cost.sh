#!/bin/bash
# What a group game with many people costs the server. games_cost.sh [people] [race or showpiece]. The numbers: ms a second (worst second).
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24696}; N=${1:-8}
$G --headless --path . -- --server --games-anywhere --port $PORT --data $D/save --cost 5 > $D/server.log 2>&1 & S=$!
for i in $(seq 80); do grep -q "ready on port" $D/server.log && break; sleep 0.2; done
for i in $(seq $N); do timeout $((${T:-75} + 10)) $G --headless --path . -- --gamestest --who Bot$i --part many --game ${2:-race} --port $PORT $([ $i = 1 ] && echo --open $N) > $D/bot$i.log 2>&1 & done
sleep ${T:-75}; kill $S; wait $S 2>/dev/null
grep -h "^FAIL\|SCRIPT ERROR" $D/bot*.log $D/server.log | head; grep "^COST" $D/server.log | python3 -I -c "
import sys,json
for l in sys.stdin:
    d=json.loads(l[l.index('{'):]); u=d.get('use',d)
    print(' '.join('%s %.1f (%.0f)' % (k.replace('part ',''),u[k][0],u[k][2]) for k in ['part games','sending positions','= the whole frame'] if k in u))"
echo "$D"
