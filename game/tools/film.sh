#!/bin/bash
# film.sh <script> <out folder> : a private server and the real client in a virtual screen (software drawing, slow).
# Uses the exported Linux build in game/builds/${VER:-0.1.1}/linux so pictures show what players get.
S=$(realpath $1); O=$2; B=${BIN:-$(realpath $(dirname "$0"))/../builds/${VER:-0.1.1}/linux}; P=$((25000+RANDOM%4000)); D=${DATA:-$(mktemp -d)}; mkdir -p $O; cd $B
./Globe.x86_64 --headless -- --server --port $P --data $D --patient $SERVE > $O/server.log 2>&1 & SP=$!
for i in $(seq 50); do grep -q "ready on port" $O/server.log && break; sleep 0.2; done
XDG_DATA_HOME=$(mktemp -d) timeout ${T:-100} xvfb-run -a -s "-screen 0 1920x1080x24" ./Globe.x86_64 --audio-driver Dummy --resolution ${R:-1280x720} -- --windowed --patient --film $S --shots $O $( [ -n "$MENU" ] || echo --join 127.0.0.1:$P --name ${N:-Jose} ) > $O/client.log 2>&1
kill $SP 2>/dev/null
grep -v "^$" $O/client.log | grep "shot\|film:\|ERROR\|at:" | cut -c1-220 | sort | uniq -c | sort -rn | head -${L:-40}
