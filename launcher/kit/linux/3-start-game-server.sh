#!/bin/sh
cd "$(dirname "$0")" || exit 1
[ -f globe-data/main-server.key ] || { echo 'Start the backend first with 1-start-backend.sh.'; exit 1; }
[ -f game/Globe.x86_64 ] || { echo 'Put the Linux game files in the "game" folder first.'; exit 1; }
chmod +x game/Globe.x86_64
echo 'Type help for commands, stop to save and close.'
GLOBE_SERVER_KEY=$(cat globe-data/main-server.key) GLOBE_BACKEND_URL=http://127.0.0.1:8787 \
  exec ./game/Globe.x86_64 --headless -- --server --stdin --data "$PWD/server-data"
