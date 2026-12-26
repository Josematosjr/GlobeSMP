#!/bin/bash
# film.sh <script> <out folder> [name] : private server + real client in a virtual screen (software drawing, slow)
S=$(realpath $1); O=$2; N=${3:-Jose}; cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; P=$((25000+RANDOM%4000)); D=${DATA:-$(mktemp -d)}; mkdir -p $O
$G --headless --path . -- --server --port $P --data $D > $O/server.log 2>&1 & SP=$!
for i in $(seq 50); do grep -q "ready on port" $O/server.log && break; sleep 0.2; done
XDG_DATA_HOME=$(mktemp -d) timeout ${T:-100} xvfb-run -a -s "-screen 0 1280x720x24" $G --path . --audio-driver Dummy --resolution ${R:-1280x720} -- --windowed --film $S --shots $O $( [ -n "$MENU" ] || echo --join 127.0.0.1:$P --name $N ) > $O/client.log 2>&1
kill $SP 2>/dev/null
grep -v "^$" $O/client.log | grep "shot\|film:\|ERROR\|at:" | cut -c1-220 | sort | uniq -c | sort -rn | head -${L:-40}
