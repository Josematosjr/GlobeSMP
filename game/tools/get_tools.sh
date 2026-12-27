#!/bin/bash
# Puts the official Godot 4.8 and its C++ bindings where the project expects them (/home/claude), checked against fixed
# sums. For building on GitHub (.github/workflows/release.yml) and on any clean Ubuntu 24.04. About three minutes.
set -euo pipefail
T=/home/claude/godotengine; V=4.8-stable; U=https://github.com/godotengine/godot/releases/download/$V
CPP=7d69bf214ce5f4bd2a75ce9047f606bdd536e679 # godot-cpp 10.0.1
S=$([ "$(id -u)" = 0 ] || echo sudo)
need=(); for p in scons g++ x86_64-w64-mingw32-g++-posix unzip; do command -v $p >/dev/null || need+=("$p"); done
if [ ${#need[@]} -gt 0 ]; then $S apt-get update -qq; $S apt-get install -y -qq scons g++ g++-mingw-w64-x86-64-posix unzip > /dev/null; fi
$S mkdir -p $T; $S chown "$(id -u):$(id -g)" /home/claude $T
if [ ! -x $T/godot/bin/godot.linuxbsd.editor.x86_64 ]; then
	W=$(mktemp -d); mkdir -p $T/godot/bin
	curl -fsSL --retry 5 -o $W/editor.zip $U/Godot_v${V}_linux.x86_64.zip
	curl -fsSL --retry 5 -o $W/templates.zip $U/Godot_v${V}_export_templates.tpz
	sha512sum -c --quiet <<-E
		3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b  $W/editor.zip
		1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307  $W/templates.zip
	E
	unzip -q $W/editor.zip -d $W
	unzip -qj $W/templates.zip templates/linux_release.x86_64 templates/windows_release_x86_64.exe templates/windows_release_x86_64_console.exe -d $W
	for f in LICENSE.txt COPYRIGHT.txt; do curl -fsSL --retry 5 -o $T/godot/$f https://raw.githubusercontent.com/godotengine/godot/$V/$f; done
	install -m 755 $W/linux_release.x86_64 $T/godot/bin/godot.linuxbsd.template_release.x86_64
	install -m 755 $W/windows_release_x86_64.exe $T/godot/bin/godot.windows.template_release.x86_64.exe
	install -m 755 $W/windows_release_x86_64_console.exe $T/godot/bin/godot.windows.template_release.x86_64.console.exe
	install -m 755 $W/Godot_v${V}_linux.x86_64 $T/godot/bin/godot.linuxbsd.editor.x86_64 # last, so a half finished run starts over
	rm -rf $W
fi
if [ ! -f $T/godot-cpp/SConstruct ]; then
	mkdir -p $T/godot-cpp
	curl -fsSL --retry 5 https://codeload.github.com/godotengine/godot-cpp/tar.gz/$CPP -o $T/cpp.tgz
	[ "$(zcat $T/cpp.tgz | git get-tar-commit-id)" = $CPP ]
	tar -xzf $T/cpp.tgz -C $T/godot-cpp --strip-components 1; rm $T/cpp.tgz
fi
ln -sfn $T/godot/bin/godot.linuxbsd.editor.x86_64 /home/claude/godot48
/home/claude/godot48 --headless --version
