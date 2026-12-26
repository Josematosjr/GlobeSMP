#!/bin/bash
# Creatures with weapons fight by the rules of players. See scripts/fighters_test.gd.
cd "$(dirname "$0")"
timeout 60 ${GODOT:-/home/claude/godot48} --headless --path ../project -- --selftest fighters --port ${PORT:-24613} --data $(mktemp -d)
