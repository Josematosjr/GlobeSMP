#!/bin/bash
# Draws the menu pictures of all tools and weapons (scripts/client/tool_art.gd) into data/tools.art.map.
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}
timeout 100 $G --headless --path . -- --bake-tools 2>&1 | grep "tools drawn\|ERROR"
