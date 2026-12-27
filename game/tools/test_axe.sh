#!/bin/bash
# Every axe chops wood and still strikes in the open: Ann with the mouse, Ben with a controller (tools/films/axe_*.txt).
cd "$(dirname "$0")"
WHO="Ann Ben" FILMS=$PWD/films/axe_ PORT=${PORT:-24751} exec ./test_pad.sh
