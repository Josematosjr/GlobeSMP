#!/bin/bash
# Every shader compiles, also the simpler versions Low uses. Vulkan first, then the old driver. Without a screen shaders are not looked at, so this uses a virtual one.
cd "$(dirname "$0")/../project"; bad=0
for m in mobile gl_compatibility; do
	o=$(XDG_DATA_HOME=$(mktemp -d) timeout 40 xvfb-run -a ${GODOT:-/home/claude/godot48} --path . --rendering-method $m --audio-driver Dummy --resolution 320x180 -s res://scripts/client/shader_test.gd 2>&1)
	grep "SHADER ERROR\|SCRIPT ERROR\|^FAILED\|^ *at: .*gdshader" <<< "$o" | sort | uniq -c
	grep -q "SHADER ERROR\|SCRIPT ERROR\|^FAILED" <<< "$o" && bad=1
	grep "^compiled" <<< "$o" | sed "s/$/ ($m)/" || { echo "FAILED to run with $m"; bad=1; }
done
exit $bad
