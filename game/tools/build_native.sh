#!/bin/bash
# Builds the C++ core for Linux and Windows. Needs scons, g++ and mingw-w64 (posix threads).
cd "$(dirname "$0")/../native"
for p in "linux" "windows use_mingw=yes"; do
	scons -j4 platform=$p target=template_release arch=x86_64 api_version=4.8 "$@" | grep -i "error\|Linking\|up to date" ; done
