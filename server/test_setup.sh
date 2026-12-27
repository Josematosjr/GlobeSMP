#!/bin/bash
# Runs setup.sh for real on a computer that is thrown away afterwards (release.yml does it), with a kit from a local web
# folder, and looks at it from outside. test_setup.sh <folder with the kit and globe-release.json> <public key>
set -euo pipefail
out=$(realpath "$1"); cd "$(dirname "$0")"
key=$2 A=play.localhost bad=0
ok() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; bad=1; fi; }
grep -q $A /etc/hosts || echo "127.0.0.1 $A" >> /etc/hosts
web=$(mktemp -d); chmod 755 "$web"
python3 -m http.server 8900 --bind 127.0.0.1 --directory "$web" > /dev/null 2>&1 & W=$!
# When setup.sh itself stops, its services are the only ones that know why.
finish() { local r=$?; kill $W; [ $r = 0 ] || [ $bad = 1 ] || { journalctl -u caddy -u globe -o cat --no-pager | tail -40; ss -ltnp | cut -c1-160; }; }
trap finish EXIT

GLOBE_UPDATE_FROM=http://127.0.0.1:8900 ./setup.sh $A | tee /tmp/setup1.log
seed=$(sed -n 's/^ *\([A-Za-z0-9+/]\{43\}=\)$/\1/p' /tmp/setup1.log)
ok "it shows a signing key" '[ ${#seed} = 44 ]'
made=$({ printf '\x30\x2e\x02\x01\x00\x30\x05\x06\x03\x2b\x65\x70\x04\x22\x04\x20'; base64 -d <<< "$seed"; } | openssl pkey -inform DER -pubout -outform DER | tail -c 32 | base64)
ok "that belongs to the public one it keeps" '[ "$made" = "$(cat /etc/globe/update.key)" ]'
ok "and is nowhere on the server" '! grep -rqsF "$seed" /etc /var/lib/globe /usr/local/lib/globe /usr/local/bin/globe'
sleep 5
ok "it waits for a first version" 'journalctl -u globe -o cat | grep -q "There is no version yet"'

cp "$out"/globe-release.json "$out"/Globe-Server-*-Linux.tar.gz "$web"; chmod 644 "$web"/*
systemctl restart globe; sleep 5
ok "a version signed with another key is not used" 'journalctl -u globe -o cat | grep -q "not signed with this server" && [ ! -e /var/lib/globe/home/state.json ]'

truncate -s 3G /tmp/full.img /tmp/spare.img; mkfs.ext4 -q -L holiday-photos /tmp/full.img
full=$(losetup -f --show /tmp/full.img); spare=$(losetup -f --show /tmp/spare.img)
ok "a disk with something on it is left alone" '! ./setup.sh $A --backup-disk "$full" > /tmp/setup3.log 2>&1 && grep -q "left it alone" /tmp/setup3.log && [ "$(blkid -p -s LABEL -o value "$full")" = holiday-photos ]'
GLOBE_UPDATE_FROM=http://127.0.0.1:8900 ./setup.sh $A --key "$key" --players 250 --backup-disk "$spare" > /tmp/setup2.log
ok "a second run shows no key" '! grep -q "signing key" /tmp/setup2.log'
for _ in $(seq 120); do [ "$(curl -ksm 5 https://$A/v1/servers | jq -r '.servers[0].online' 2>/dev/null)" = true ] && break; sleep 2; done
journalctl -u globe -o cat | tail -25
ok "the game is up behind https" '[ "$(curl -ksm 5 https://$A/v1/servers | jq -r ".servers[0].online")" = true ]'
# The first sign of life can still be from the moment the new version was tried out, with its own number.
for _ in $(seq 30); do [ "$(curl -ksm 5 https://$A/v1/servers | jq -r '.servers[0].max_players')" = 250 ] && break; sleep 1; done
ok "with room for the chosen number of players" '[ "$(curl -ksm 5 https://$A/v1/servers | jq -r ".servers[0].max_players")" = 250 ]'
ok "http leads to https" '[ "$(curl -so /dev/null -w "%{redirect_url}" http://$A/)" = "https://$A/" ]'
ok "the page offers both downloads" '[ "$(curl -ks https://$A/ | grep -o "/download/[a-z]*" | sort | tr "\n" " ")" = "/download/linux /download/windows " ]'
ok "a download is complete" '[ "$(curl -ks https://$A/download/linux | sha256sum | cut -c1-64)" = "$(sha256sum "$out/Globe-Launcher.AppImage" | cut -c1-64)" ]'
ok "nobody outside can reach the backend directly" '[ "$(ss -ltnH "sport = :8787" | awk "{print \$4}")" = 127.0.0.1:8787 ]'
ok "the firewall is on" 'ufw status | grep -q "Status: active" && ufw status | grep -q "24565/udp"'
ok "globe status answers" 'globe status | tee /dev/stderr | grep -q "New versions go in by themselves"'

# A player, the way the launcher does it: account, pass, certificate, encrypted connection.
j() { curl -ksf -m 10 "https://$A/v1/$1" -H "Content-Type: application/json" ${3:+-H "Authorization: Bearer $3"} -d "$2"; }
t=$(j auth/register '{"username":"Tester","password":"correct horse battery"}' | jq -r .access_token)
p=$(j play '{}' "$t"); jq -r .cert <<< "$p" > /tmp/server.crt; chmod 644 /tmp/server.crt
ok "players are sent to this address" '[ "$(jq -r .address <<< "$p")" = "$A:24565" ]'
game=$(ls -d /var/lib/globe/home/app/*/game-linux); cp -r "$game" /tmp/game
look() { HOME=/tmp GLOBE_SERVER_CERT=$1 GLOBE_TEST_TOKEN=$(jq -r .play_token <<< "$p") timeout 60 /tmp/game/Globe.x86_64 --headless -- --savetest look --port 24565 2>&1; }
ok "a player gets in over the encrypted connection" 'look /tmp/server.crt | tee /tmp/look.log | grep -q PICTURE || { tail -5 /tmp/look.log; false; }'
ok "and not without it" '! look "" | grep -q PICTURE'
globe user promote Tester; globe backup | tail -1
ok "the backup is on the second disk too" 'findmnt "$spare" > /dev/null && find /var/lib/globe/backup-disk/backups -type f -size +10k | grep -q .'

game_pid() { pgrep -u globe -f "Globe.x86_64.*--server"; }
g=$(game_pid); kill -9 "$g"
for _ in $(seq 60); do n=$(game_pid || true); [ -n "$n" ] && [ "$n" != "$g" ] && break; sleep 1; done
ok "after a crash the game starts again" '[ -n "$n" ] && [ "$n" != "$g" ]'
systemctl kill -s KILL globe
for _ in $(seq 60); do sleep 2; [ "$(curl -ksm 5 https://$A/v1/servers | jq -r '.servers[0].online' 2>/dev/null)" = true ] && pgrep -u globe -f "Globe.x86_64.*--server" > /dev/null && break; done
ok "after everything was killed it is back" '[ "$(systemctl is-active globe)" = active ] && game_pid > /dev/null'
ok "the account is still there" 'globe user list | grep -q "Tester.*admin"'
free -m; systemctl show globe -p MemoryCurrent
systemctl stop globe
ok "it saves and closes" 'journalctl -u globe -o cat -n 30 | grep -q "Globe is closed"'
[ $bad = 0 ] && echo "SETUP PASSED" || { echo "SETUP FAILED"; journalctl -u globe -o cat | tail -60; systemctl status caddy --no-pager | tail; exit 1; }
