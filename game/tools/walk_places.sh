#!/bin/bash
# Checks on the finished land that every loot chest can be reached on foot, and lists holes nobody gets out of. [id ...]
cd "$(dirname "$0")"; G=${GODOT:-/home/claude/godot48}; T=$(mktemp -d); trap 'rm -rf $T' EXIT
g++ -O2 -std=c++17 -o $T/walk walk/walk.cpp || exit 1
$G --headless --path ../project -s ../tools/walk/dump.gd -- $T "$@" 2>&1 | grep -A2 "ERROR"
ls $T/*.land | xargs -P 4 -n 1 $T/walk
