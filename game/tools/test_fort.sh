#!/bin/bash
# Fortresses: a nation raises its banner, another one challenges it, both fight over a copy. Then the server dies in the
# middle of a drill: the real land, everybody's things and the save must be as they were.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24623}
serve() { $G --headless --path . -- --server --games-anywhere --port $PORT --data $D/save --quick > $D/server-$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server-$1.log && break; sleep 0.2; done; }
bot() { timeout 220 $G --headless --path . -- --forttest --who $1 --part $2 --port $PORT > $D/$2-$1.log 2>&1; }
timeout 100 $G --headless --path . -- --selftest fort > $D/rules.log 2>&1
serve 1
bot Ben war & A=$!; bot Ann war; wait $A
bot Ann cut & A=$!
for i in $(seq 600); do grep -q "in the middle of it\|^RESULT" $D/cut-Ann.log 2>/dev/null && break; sleep 0.2; done
kill -9 $S; wait $S 2>/dev/null; wait $A
grep -h "in the middle of it" $D/cut-Ann.log > /dev/null || echo "FAIL the server was not in the middle of a drill" >> $D/save.log
python3 - $D/save/world.db >> $D/save.log <<'PY'
import sqlite3, sys
c = sqlite3.connect(sys.argv[1])
n = c.execute("SELECT count(*) FROM chunks WHERE body='station' AND cz >= 28").fetchone()[0]
print(("ok   " if n == 0 else "FAIL ") + " nothing of the copy is in the save  %d" % n)
c.execute("INSERT INTO things VALUES(?,?,?)", ("nation", "77", '{"id": "77", "name": "Oldland", "tag": "OLD", "color": "#5ad1c0", "gov": "Republic", "leader": "local_cat", "members": {"local_cat": {"name": "Cat", "role": "leader"}}, "treasury": 0, "tax": 0, "laws": "", "relations": {}, "founded": 1}'))
c.commit()
PY
serve 2
bot Ann after
kill $S; wait $S 2>/dev/null
for k in bag land; do [ "$(grep -h "^NOTE Ann $k" $D/cut-Ann.log)" = "$(grep -h "^NOTE Ann $k" $D/after-Ann.log)" ] && echo "ok    the $k is as it was before the server died" >> $D/save.log || echo "FAIL the $k is not as it was before the server died" >> $D/save.log; done
for p in rules war-Ann war-Ben cut-Ann save after-Ann; do echo "-- $p"; grep -h "^ok\|^FAIL\|^RESULT\|SCRIPT ERROR" $D/$p.log | cut -c1-500 | uniq; done
grep -h -A2 "SCRIPT ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 5 ] && echo "FORT PASSED" || { echo "FORT FAILED ($D)"; exit 1; }
