#!/bin/sh
cd "$(dirname "$0")" || exit 1
[ -f game/Globe.x86_64 ] || { echo 'Put the Linux game files in the "game" folder first. It must contain Globe.x86_64.'; exit 1; }
printf 'Version number, for example 0.1.0: '; read -r version
printf 'What changed, in one line: '; read -r notes
exec ./globe-backend release --platform linux --version "$version" --exe Globe.x86_64 --dir game --notes "$notes"
