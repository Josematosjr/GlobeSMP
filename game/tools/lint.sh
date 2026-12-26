#!/bin/bash
# Loads every script and prints only the mistakes.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}
timeout 50 $G --headless --path . --import >/dev/null 2>&1
timeout 50 $G --headless --path . -- --lint 2>&1 | grep -A1 "Parse Error\|BAD\|lint:\|Compile Error" | grep -v "^--"
python3 ../tools/check_items.py
