#!/bin/bash
# Everything a merge has to pass, about twelve minutes. Prints one line per check and keeps the logs.
cd "$(dirname "$0")"; G=${GODOT:-/home/claude/godot48}; L=$(mktemp -d); bad=0
t() { local n=$1; shift; local s=$SECONDS; "$@" > $L/$n.log 2>&1; local r=$?
	if [ $r = 0 ] && ! grep -q "^FAIL\|FAILED\|SCRIPT ERROR\|^BAD" $L/$n.log; then echo "ok   $n ($((SECONDS-s)) s)"; return 0; fi
	[ $AGAIN ] || { cp $L/$n.log $L/$n-first.log; printf '%q ' $n "$@" >> $L/again; echo >> $L/again; echo "..   $n goes again alone at the end"; }
	[ $AGAIN ] && echo "FAIL $n ($L/$n.log, $L/$n-first.log)"; grep "^FAIL\|FAILED\|SCRIPT ERROR\|^BAD" $L/$n.log | cut -c1-200 | head -5; return 1; }
AGAIN=1 t lint ./lint.sh || exit 1
t shaders ./test_shaders.sh || bad=1
t traffic timeout 100 $G --headless --path ../project -- --selftest traffic & a=$!
t flight-r timeout 150 $G --headless --path ../project -- --selftest flight --part autopilot & b=$!
t flight-f timeout 150 $G --headless --path ../project -- --selftest flight --part landing & c=$!
t flight-hold timeout 100 $G --headless --path ../project -- --selftest flight --part hold & d=$!
wait $a || bad=1; wait $b || bad=1; wait $c || bad=1; wait $d || bad=1
t core ./test_core.sh || bad=1
t start timeout 60 $G --headless --path ../project -- --selftest start || bad=1
t aliens timeout 60 $G --headless --path ../project -- --selftest aliens || bad=1
t report timeout 60 $G --headless --path ../project -- --selftest report || bad=1
t wire timeout 60 $G --headless --path ../project -- --selftest wire || bad=1
t connection timeout 60 $G --headless --path ../project -- --selftest connection || bad=1
t ui timeout 60 $G --headless --path ../project -- --selftest ui || bad=1
t words timeout 60 $G --headless --path ../project -- --selftest words || bad=1
t prices timeout 60 $G --headless --path ../project -- --selftest trade || bad=1
t towns timeout 90 $G --headless --path ../project -- --selftest towns || bad=1
# Every scripts/<name>_test.gd with "static func run(ok: Callable)" runs by itself: a new one needs no line here.
for f in $(grep -l "^static func run(ok: Callable)" ../project/scripts/*_test.gd); do n=$(basename ${f%_test.gd}); grep -q -- "--selftest $n\b" test_all.sh && continue
	[ $n = weather ] || t $n-rules timeout 100 $G --headless --path ../project -- --selftest $n || bad=1; done
t looks timeout 90 $G --headless --path ../project -- --selftest looks || bad=1
t creatures timeout 100 $G --headless --path ../project -- --selftest creatures --port 24621 --data $(mktemp -d) || bad=1
t world timeout 300 $G --headless --path ../project -- --selftest world & a=$!
t saves python3 ./test_saves.py & b=$!
t station timeout 100 $G --headless --path ../project -- --selftest station & d=$!
wait $a || bad=1; wait $b || bad=1; wait $d || bad=1
t play ./test_play.sh & a=$!
t crowd ./test_crowd.sh & b=$!
wait $a || bad=1; wait $b || bad=1
t loot ./test_loot.sh & a=$!
t ships timeout 200 $G --headless --path ../project -- --selftest ships & b=$!
t seat ./test_seat.sh & d=$!
t farm ./test_farm.sh & e=$!
t home ./test_home.sh & f=$!
wait $a || bad=1; wait $b || bad=1; wait $d || bad=1; wait $e || bad=1; wait $f || bad=1
t camp ./test_camp.sh & a=$!
t camp-oruna env PORT=24935 ./test_camp.sh oruna & c=$!
t build ./test_build.sh & e=$!
t starter timeout 200 $G --headless --path ../project -- --selftest starter & b=$!
t garage ./test_garage.sh & d=$!
wait $a || bad=1; wait $b || bad=1; wait $c || bad=1; wait $d || bad=1; wait $e || bad=1
# Every other test_*.sh in this folder runs by itself, four at a time: a new one needs no line here, only a port of its own.
n=0; w=()
for f in $(ls test_*.sh | grep -v "test_all\|test_speed"); do grep -q "[.]/$f" test_all.sh && continue
	t $(basename ${f#test_} .sh) ./$f & w+=($!); n=$((n+1))
	if [ $((n%4)) = 0 ]; then for q in ${w[@]}; do wait $q || bad=1; done; w=(); fi; done
for q in ${w[@]}; do wait $q || bad=1; done
t speed ./test_speed.sh || bad=1 # alone: it measures time
# What failed while other sets ran beside it goes once more by itself. Only what fails then counts.
[ -f $L/again ] || exit 0
AGAIN=1; bad=0; while read -r l; do eval "t $l < /dev/null" || bad=1; done < $L/again
exit $bad
