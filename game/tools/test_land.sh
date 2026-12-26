#!/bin/bash
# Land, nations and access: three players claim, join, trust, give visas and ban on a real server, which then dies
# without warning. After that a save with claims of 32 by 32 is opened: nobody may lose land.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24601}
serve() { $G --headless --path . -- --server --port $2 --data $D/$1 > $D/server-$3.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server-$3.log && break; sleep 0.2; done; }
bot() { timeout 240 $G --headless --path . -- --landtest --who $1 --part $2 --port $3 > $D/$2-$1.log 2>&1; }
timeout 60 $G --headless --path . -- --selftest land > $D/rules.log 2>&1 # sums, emblems, what a question costs
( serve locks $((PORT + 2)) 5 # chests with a lock, beside the rest
bot Ann locks $((PORT + 2)) & A=$!; bot Ben locks $((PORT + 2)) & B=$!; bot Cat locks $((PORT + 2)); wait $A; wait $B; kill $S ) & LOCKS=$!
serve new $PORT 1
bot Ann one $PORT & A=$!; bot Ben one $PORT & B=$!; bot Cat one $PORT & C=$!; wait $A; wait $B; wait $C
kill -9 $S; wait $S 2>/dev/null
serve new $PORT 2
bot Ann two $PORT
kill $S; wait $S 2>/dev/null

# a world as 0.7 left it: claims of 32 by 32, one of them in a plot that a person and a nation share
serve old $((PORT + 1)) 3
bot Ann seed $((PORT + 1)) & A=$!; bot Ben seed $((PORT + 1)); wait $A
kill $S; wait $S 2>/dev/null
python3 - $D/old/world.db $(grep -h "^NOTE Ann spot" $D/seed-Ann.log | sed 's/.*\[\(.*\),\(.*\)\]/\1 \2/') <<'PY'
import sqlite3, sys
db, px, pz = sys.argv[1], int(float(sys.argv[2])), int(float(sys.argv[3]))
c = sqlite3.connect(db)
nation = '{"id": "77", "name": "Oldland", "tag": "OLD", "color": "#5ad1c0", "gov": "Republic", "leader": "local_cat", "members": {"local_cat": {"name": "Cat", "role": "leader"}}, "treasury": 0, "tax": 0, "laws": "", "relations": {}, "free": 4, "founded": 1}'
rows = [("nation", "77", nation),
	("claim", "0:%d:%d" % (px * 2, pz * 2), '{"player": "local_ann", "name": "Ann"}'),
	("claim", "0:%d:%d" % (px * 2 + 2, pz * 2), '{"player": "local_ben", "name": "Ben"}'),
	("claim", "0:%d:%d" % (px * 2 + 3, pz * 2 + 1), '{"nation": "77"}'),
	("claim", "0:%d:%d" % (px * 2, pz * 2 + 2), '{"nation": "77"}'),
	("claim", "0:%d:%d" % (px * 2 + 1, pz * 2 + 2), '{"nation": "77"}')]
c.executemany("INSERT INTO things VALUES(?,?,?)", rows)
c.commit()
PY
serve old $((PORT + 1)) 4
bot Ann old $((PORT + 1)) & A=$!; bot Ben old $((PORT + 1)); wait $A
kill $S; wait $S 2>/dev/null
$G --headless --path . -- --check --data $D/old 2>/dev/null | grep "^GLOBE-CHECK" > $D/check.log
python3 - $D/check.log <<'PY' | tee -a $D/check.log
import json, sys
d = json.loads(open(sys.argv[1]).read().split(" ", 1)[1])
n = d["counts"]
good = d["ok"] and n["land"] == 12 and n["things"].get("claim", 0) == 0 and n["things"].get("land", 0) == 2
print("ok the save holds the land: 5 old quarters are 3 whole plots" if good else "FAIL the save after the upgrade: %s" % json.dumps(n))
PY
wait $LOCKS
grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/*.log | cut -c1-260
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 12 ] && echo "LAND PASSED" || { echo "LAND FAILED ($D)"; exit 1; }
