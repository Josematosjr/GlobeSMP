#!/bin/bash
# The tutorial as a player sees it, on both planets: words, lines, marker and what the inventory puts first
# (tools/films/lesson.txt). SHOTS=<folder> draws it too and keeps pictures (slow, needs xvfb).
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; D=$(mktemp -d); PORT=${PORT:-24976}; bad=0
one() { local w=$1 o=$D/$1; mkdir -p $o/godot
	sed "s/PLANET/$w/g; s/LOG/$2/g; s/STONE/$3/g; s/PLANK/${2%_log}_planks/g; s/FUEL/$4/g" ../tools/films/lesson.txt > $o/film.txt
	[ $SHOTS ] || sed -i '/^shot /d; s/^wait 6$/wait 0.5/' $o/film.txt # nothing is drawn
	$G --headless --path . -- --server --port $5 --data $o/save --admin jose > $o/server.log 2>&1 & local s=$!
	for i in $(seq 80); do grep -q "ready on port" $o/server.log && break; sleep 0.2; done
	local run=($G --headless --path .); [ $SHOTS ] && run=(xvfb-run -a -s "-screen 0 1920x1080x24" $G --path . --audio-driver Dummy --resolution ${R:-1280x720})
	XDG_DATA_HOME=$o timeout ${T:-110} "${run[@]}" -- --windowed --film $o/film.txt --shots ${SHOTS:-$o}/$w --join 127.0.0.1:$5 --patience ${P:-15} --name Jose > $o/client.log 2>&1
	kill $s; wait $s 2>/dev/null
	grep -h "^ok\|^FAIL\|SCRIPT ERROR\|film:" $o/client.log $o/server.log | cut -c1-240 | uniq | sed "s/^\(ok  \|FAIL\)/\1 $w:/"
	[ $(grep -c "^ok" $o/client.log) = $(grep -c "^check " $o/film.txt) ] && ! grep -q "^FAIL\|SCRIPT ERROR" $o/*.log; }
one earth oak_log cobblestone coal $PORT & a=$!; one oruna goldleaf_log violet_cobble emberstone $((PORT+1)) & b=$!
wait $a || bad=1; wait $b || bad=1
[ $bad = 0 ] && echo "LESSON PASSED" || { echo "LESSON FAILED ($D)"; exit 1; }
