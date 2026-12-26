#!/bin/bash
# export.sh <version> [linux|windows] : makes build folders in game/builds/<version>/
set -e
cd "$(dirname "$0")/../project"; G=${GODOT:-/home/claude/godot48}; V=$1; shift; H=$(cat data/content_hash.txt)
WG=$(grep -o "const WORLDGEN := [0-9]*" scripts/data.gd | grep -o "[0-9]*$")
for P in ${@:-linux windows}; do
  O=../builds/$V/$P; rm -rf "$O"; mkdir -p "$O"
  if [ $P = linux ]; then $G --headless --path . --export-release Linux $O/Globe.x86_64; chmod +x $O/Globe.x86_64
    printf '#!/bin/bash\n# Starts the Globe server. Type "help" for commands, "stop" to save and close.\ncd "$(dirname "$0")"\nexec ./Globe.x86_64 --headless -- --server --stdin --data ./server_data "$@"\n' > $O/run_server.sh; chmod +x $O/run_server.sh
  else $G --headless --path . --export-release Windows $O/Globe.exe
    cp /home/claude/godotengine/godot/bin/godot.windows.template_release.x86_64.console.exe $O/Globe.console.exe
    printf '@echo off\r\ntitle Globe server\r\ncd /d "%%~dp0"\r\necho Type help for commands, stop to save and close.\r\nGlobe.console.exe --headless -- --server --stdin --data server_data %%*\r\npause\r\n' > $O/run_server.bat
  fi
  printf '{"version":"%s","protocol":%s,"content_hash":"%s-%s"}\n' $V $(grep -o "const PROTOCOL := [0-9]*" scripts/data.gd | grep -o "[0-9]*$") "$H" "$WG" > $O/build.json
  cp ../tools/how_to_play.txt "$O/HOW TO PLAY.txt"
  cp /home/claude/godotengine/godot/COPYRIGHT.txt "$O/LICENSES.txt"; cat /home/claude/godotengine/godot/LICENSE.txt >> "$O/LICENSES.txt"
  ls -la $O
done
