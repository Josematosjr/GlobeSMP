#!/bin/bash
# vista.sh <list> <out folder> : photographs fixed views of every world (see scripts/client/vista.gd). Q=low|medium|high|ultra, R=1280x720, M=gl_compatibility for the old driver.
L=$(realpath $1); mkdir -p $2; O=$(realpath $2); cd "$(dirname "$0")/../project"
XDG_DATA_HOME=$(mktemp -d) timeout ${T:-280} xvfb-run -a -s "-screen 0 1920x1080x24" ${GODOT:-/home/claude/godot48} --path . ${M:+--rendering-method $M} --audio-driver Dummy --resolution ${R:-1280x720} -- --windowed --vista $L --shots $O --quality ${Q:-high} > $O/vista.log 2>&1
grep "vista \|ERROR\|error\|  at:" $O/vista.log | cut -c1-200 | sort | uniq -c | head -40
