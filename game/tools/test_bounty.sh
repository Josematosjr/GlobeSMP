#!/bin/bash
# A bounty from the board to the payment, with three real players. Two minutes, because the head start is a real one.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24651}
serve() { $G --headless --path . -- --server --port $PORT --data $D > $D/server$1.log 2>&1 & S=$!; for i in $(seq 80); do grep -q "ready on port" $D/server$1.log && break; sleep 0.2; done; }
bot() { timeout 170 $G --headless --path . -- --bountytest --who $1 --part $2 --port $PORT > $D/$2-$1.log 2>&1; }
serve 1
bot Ann late & A=$!; bot Ben late & B=$!; bot Cat late & C=$!; wait $A $B $C
kill $S; wait $S 2>/dev/null
python3 - $D/world.db <<'P'
import re, sqlite3, sys
d = sqlite3.connect(sys.argv[1]) # nobody is hunted in their first hour, and a bounty is not cheap
for id, t in d.execute("SELECT id, data FROM players").fetchall():
    t = re.sub(r'"played": [\d.]+', '"played": 90000.0', re.sub(r'"credits": \d+', '"credits": 5000', t))
    d.execute("UPDATE players SET data=? WHERE id=?", (t, id))
d.commit()
P
serve 2
bot Ann after & A=$!; bot Ben after & B=$!; bot Cat after & C=$!; wait $A $B $C
kill $S; wait $S 2>/dev/null
grep -h "^ok\|^FAIL\|^RESULT\|last mess\|SCRIPT ERROR" $D/after-*.log | cut -c1-260
grep -h -A2 "ERROR" $D/server*.log | head -20
! grep -q "^FAIL\|SCRIPT ERROR" $D/*.log && [ $(grep -l "^RESULT.*PASSED" $D/*.log | wc -l) = 6 ] && echo "BOUNTY PASSED" || { echo "BOUNTY FAILED ($D)"; exit 1; }
