#!/bin/bash
# A bow has a button to aim and one to shoot: Ann with the mouse, Ben with a controller (tools/films/bow_*.txt).
cd "$(dirname "$0")"
WHO="Ann Ben" FILMS=$PWD/films/bow_ PORT=${PORT:-24755} exec ./test_pad.sh
