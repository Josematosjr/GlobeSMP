#!/bin/bash
# Turns a fresh Ubuntu 24.04 server into the home of Globe. Run it once, as root:
#
#   curl -fsSL https://raw.githubusercontent.com/Josematosjr/GlobeSMP/main/server/setup.sh | sudo bash -s play.example.com
#
# It installs what is needed, opens the right ports, makes the key that signs Globe's versions and shows it once, and
# starts a service that installs Globe and every later version by itself. Running it again repairs the setup and never
# touches player data or the key.
#
# Options after the address: --key PUBLICKEY  for a new server of a Globe that already has a signing key
#                            --players N      how many may play at once (default 300)
#                            --backup-disk D  an extra, empty disk for a second copy of every backup: its name, such as
#                                             /dev/vdb, or the word auto if only one empty disk is there
main() {
	set -euo pipefail
	umask 022
	local address=${1:-} key="" players="" spare="" from=${GLOBE_UPDATE_FROM:-https://github.com/Josematosjr/GlobeSMP/releases/latest/download}
	[ $# -gt 0 ] && shift
	while [ $# -gt 0 ]; do
		case $1 in
			--key) key=${2:?--key needs the public key}; shift 2 ;;
			--players) players=${2:?--players needs a number}; shift 2 ;;
			--backup-disk) spare=${2:?--backup-disk needs a disk, such as /dev/vdb, or auto}; shift 2 ;;
			*) stop "I don't know the option $1." ;;
		esac
	done
	[[ $address =~ ^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z][a-z0-9-]*[a-z0-9]$ ]] || stop "Say where Globe will live, in small letters, for example: play.example.com"
	[[ -z $players || $players =~ ^[1-9][0-9]{0,3}$ ]] || stop "--players needs a number."
	[ "$(id -u)" = 0 ] || stop "Run this as root (put sudo before bash)."
	[ "$(uname -m)" = x86_64 ] || stop "Globe needs a server with an Intel or AMD processor (x86_64). This one is $(uname -m)."
	. /etc/os-release
	[ "${ID:-}" = ubuntu ] && [ "${VERSION_ID%%.*}" -ge 24 ] || stop "This is made for Ubuntu 24.04 or later. This is ${PRETTY_NAME:-something else}."
	local mem disk
	mem=$(awk '/^MemTotal/ {print int($2/1024)}' /proc/meminfo)
	disk=$(df -BG --output=avail / | tail -1 | tr -dc 0-9)
	[ "$mem" -ge 3500 ] || say "WARNING: this server has only $mem MB of memory. 8 GB or more is right for many players."
	[ "$disk" -ge 20 ] || say "WARNING: only $disk GB are free on the disk. Globe should have 40 GB or more for its backups."

	say "1/5  Installing the web server, the firewall and automatic security updates ..."
	export DEBIAN_FRONTEND=noninteractive
	apt-get -qq update
	apt-get -qq -y install caddy ufw unattended-upgrades openssl curl ca-certificates > /dev/null
	cat > /etc/apt/apt.conf.d/20auto-upgrades <<-'E1'
		APT::Periodic::Update-Package-Lists "1";
		APT::Periodic::Unattended-Upgrade "1";
	E1

	say "2/5  Opening the ports for the web page, the game and your own access ..."
	local p
	for p in $( (sshd -T 2>/dev/null || true) | awk '$1 == "port" {print $2}'; [ -z "${SSH_CONNECTION:-}" ] || echo "$SSH_CONNECTION" | cut -d' ' -f4; echo 22); do
		ufw allow "$p/tcp" > /dev/null
	done
	ufw allow 80/tcp > /dev/null; ufw allow 443/tcp > /dev/null; ufw allow 24565/udp > /dev/null
	ufw --force enable > /dev/null

	say "3/5  Preparing Globe's folder ..."
	id globe > /dev/null 2>&1 || useradd --system --home-dir /var/lib/globe --shell /usr/sbin/nologin globe
	install -d -o globe -g globe -m 700 /var/lib/globe /var/lib/globe/home
	install -d -m 755 /usr/local/lib/globe /etc/globe
	[ -z "$spare" ] || backup_disk "$spare"
	local secret=""
	if [ -n "$key" ]; then
		[ "$(printf %s "$key" | base64 -d 2>/dev/null | wc -c)" = 32 ] || stop "The public key after --key is not complete."
		echo "$key" > /etc/globe/update.key
	elif [ ! -s /etc/globe/update.key ]; then
		# The server keeps only the public half. Whoever breaks into it can't sign a version for the players.
		local der
		der=$(openssl genpkey -algorithm ed25519 -outform DER | base64 -w0)
		secret=$(base64 -d <<< "$der" | tail -c 32 | base64)
		base64 -d <<< "$der" | openssl pkey -inform DER -pubout -outform DER | tail -c 32 | base64 > /etc/globe/update.key
	fi
	key=$(cat /etc/globe/update.key)
	# A second run keeps the number of players that was chosen before.
	[ -n "$players" ] || players=$(sed -n 's/.*"max_players": \([0-9]*\).*/\1/p' /var/lib/globe/home/settings.json 2>/dev/null || true)
	local second
	[ -z "$spare" ] || second=/var/lib/globe/backup-disk/backups
	[ -n "${second:-}" ] || second=$(sed -n 's/.*"backup_copy_to": "\(.*\)".*/\1/p' /var/lib/globe/home/settings.json 2>/dev/null || true)
	cat > /var/lib/globe/home/settings.json <<-E1
		{
		  "backend_address": "127.0.0.1:8787",
		  "game_port": 24565,
		  "trust_proxy": true,
		  "backup_copy_to": "$second",
		  "public_address": "$address:24565",
		  "max_players": ${players:-300},
		  "update_from": "$from",
		  "update_key": "$key",
		  "update_warning": 10
		}
	E1
	chown globe:globe /var/lib/globe/home/settings.json
	if [ ! -f /swapfile ] && [ -z "$(swapon --noheadings 2>/dev/null)" ] && [ "$disk" -ge 20 ]; then # for the moment an update tries itself out
		if fallocate -l 4G /swapfile && chmod 600 /swapfile && mkswap /swapfile > /dev/null && swapon /swapfile 2> /dev/null; then
			grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
			echo 'vm.swappiness = 10' > /etc/sysctl.d/60-globe.conf; sysctl -q -p /etc/sysctl.d/60-globe.conf || true
		else
			say "NOTE: no swap could be set up. Globe runs without it too."
		fi
	fi

	# Hundreds of games answer within the same moment. The usual buffer overflows then, and people drop out.
	printf 'net.core.rmem_max = 16777216\nnet.core.wmem_max = 16777216\n' > /etc/sysctl.d/61-globe-network.conf
	sysctl -q -p /etc/sysctl.d/61-globe-network.conf || say "NOTE: the network buffers could not be made larger."

	say "4/5  Setting up https://$address ..."
	cat > /etc/caddy/Caddyfile <<-E1
		# Written by Globe's setup.sh. The certificate is fetched and renewed by itself.
		$address {
			encode gzip
			header -Server
			reverse_proxy 127.0.0.1:8787 {
				lb_try_duration 5s
			}
			handle_errors {
				header Content-Type "text/plain; charset=utf-8"
				respond "Globe is taking a short break. Try again in a few minutes." 503
			}
		}
	E1
	systemctl enable -q caddy
	systemctl restart caddy

	say "5/5  Starting the Globe service ..."
	write_programs
	systemctl daemon-reload
	systemctl enable -q globe
	systemctl restart globe

	local here there
	here=$(hostname -I 2>/dev/null || true)
	there=$(getent ahostsv4 "$address" | awk 'NR == 1 {print $1}' || true)
	echo
	say "The server is ready."
	if [ -z "$there" ]; then
		say "NOTE: $address leads nowhere yet. Add an A record for it at your domain provider that points to this server${here:+ (${here%% *})}. The rest happens by itself."
	elif [[ " $here " != *" $there "* ]]; then
		say "NOTE: $address leads to $there, and this server says it is ${here:-unknown}. If that is not the same server, correct the A record at your domain provider."
	fi
	if [ -n "$secret" ]; then
		cat <<-E1

			  ============================================================================
			  This is Globe's signing key. It is shown only now and is not kept here.

			      $secret

			  1. Save it in your password manager.
			  2. On GitHub add it as a secret named  GLOBE_SIGNING_KEY :
			     https://github.com/Josematosjr/GlobeSMP/settings/secrets/actions/new
			  3. Add your address as a variable named  GLOBE_ADDRESS  with the value  $address :
			     https://github.com/Josematosjr/GlobeSMP/settings/variables/actions/new

			  Never send this key to anybody. Whoever has it can put programs on your players' computers.
			  ============================================================================

		E1
	fi
	say "The first version installs itself within minutes after GitHub has built it. To see how it is going, type: globe log"
}

say() { printf '%s\n' "$*"; }
stop() { printf '\n%s\n' "$*" >&2; exit 1; }

empty_disk() { [ -z "$(wipefs -n "$1")" ] && [ "$(lsblk -no NAME "$1" | wc -l)" = 1 ] && ! findmnt "$1" > /dev/null; }

# Makes an empty disk ready for second copies of the backups. A disk with anything on it is never touched.
backup_disk() {
	local disk=$1 at=/var/lib/globe/backup-disk d found=()
	if [ "$disk" = auto ]; then
		mountpoint -q "$at" && return
		disk=$(blkid -L globe-backups || true) # from an earlier run
		if [ -z "$disk" ]; then
			for d in $(lsblk -dnbpo NAME,TYPE,SIZE | awk '$2 == "disk" && $3 >= 5e9 {print $1}'); do ! empty_disk "$d" || found+=("$d"); done
			[ ${#found[@]} = 1 ] || stop "I found ${#found[@]} empty disks (${found[*]:-none}), so I can't choose. All disks: $(lsblk -dnpo NAME,SIZE | tr -s ' ' | paste -sd, -)"
			disk=${found[0]}
		fi
	fi
	[ -b "$disk" ] || stop "There is no disk $disk. These are here: $(lsblk -dnpo NAME,SIZE | tr -s ' ' | paste -sd, -)"
	if [ "$(blkid -p -s LABEL -o value "$disk" 2>/dev/null || true)" != globe-backups ]; then
		empty_disk "$disk" || stop "The disk $disk isn't empty, so I left it alone. Give me the name of an empty one."
		mkfs.ext4 -q -L globe-backups "$disk"
	fi
	mkdir -p "$at"
	grep -q '^LABEL=globe-backups ' /etc/fstab || echo "LABEL=globe-backups $at ext4 defaults,nofail 0 2" >> /etc/fstab
	mountpoint -q "$at" || mount "$disk" "$at"
	install -d -o globe -g globe -m 700 "$at/backups"
}

write_programs() {
	# Fetches the first version: the same checks as in server/online.go, done with openssl.
	cat > /usr/local/lib/globe/run <<-'E1'
		#!/bin/bash
		# Runs Globe Server. Before the first version is there, waits for it. Started by systemd as the user globe.
		set -uo pipefail
		H=/var/lib/globe/home
		[ -x $H/Globe-Server ] && [ -f $H/state.json ] && exec $H/Globe-Server run --service --home $H
		from=$(sed -n 's/.*"update_from": "\(.*\)".*/\1/p' $H/settings.json); key=$(sed -n 's/.*"update_key": "\(.*\)".*/\1/p' $H/settings.json)
		F=$(mktemp -d) # systemd gives the service its own /tmp and empties it when the service ends
		field() { sed -n "s/.*\"$1\": *\"\{0,1\}\([^\",}]*\).*/\1/p" "$F/note"; }
		first() {
			curl -fsSL --retry 2 -m 60 -o "$F/answer" "$from/globe-release.json" 2> /dev/null || { why="There is no version yet"; return 1; }
			why="The newest version is not signed with this server's key"
			sed -n 's/.*"payload": *"\([^"]*\)".*/\1/p' "$F/answer" | base64 -d > "$F/note" 2> /dev/null || return 1
			sed -n 's/.*"signature": *"\([^"]*\)".*/\1/p' "$F/answer" | base64 -d > "$F/signature" 2> /dev/null || return 1
			{ printf '\x30\x2a\x30\x05\x06\x03\x2b\x65\x70\x03\x21\x00'; base64 -d <<< "$key"; } > "$F/key.der"
			{ echo globe-kit-v1; cat "$F/note"; } > "$F/signed"
			openssl pkeyutl -verify -pubin -keyform DER -inkey "$F/key.der" -rawin -in "$F/signed" -sigfile "$F/signature" > /dev/null 2>&1 || return 1
			local file sum
			file=$(field file); sum=$(field sha256)
			[[ $file =~ ^[A-Za-z0-9][A-Za-z0-9.+-]*$ && $sum =~ ^[0-9a-f]{64}$ ]] || return 1
			why="The first version could not be downloaded"
			echo "Downloading Globe $(field version) ..."
			curl -fsSL --retry 5 -m 3600 -o "$F/kit.tar.gz" "$from/$file" || return 1
			echo "$sum  $F/kit.tar.gz" | sha256sum -c --quiet || return 1
			why="The first version could not be unpacked"
			mkdir -p "$F/kit" && tar -xzf "$F/kit.tar.gz" -C "$F/kit"
		}
		said=""
		until first; do
			[ "$why" = "$said" ] || echo "$why. I look again every minute."
			said=$why; sleep 60 & wait $!
		done
		exec "$F"/kit/Globe-Server-*/Globe-Server run --service --empty --home $H
	E1
	cat > /usr/local/bin/globe <<-'E1'
		#!/bin/bash
		# globe status, globe backup, globe log ... See: globe help
		[ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
		case ${1:-help} in
			log) exec journalctl -u globe -n 100 -f -o cat ;;
			start | stop | restart) exec systemctl "$1" globe ;;
			help) cat <<-'E2'
				globe status                 which version runs, since when, and the backups
				globe log                    what is happening right now (Ctrl+C to leave)
				globe update [now]           look for a new version at once; now: without waiting for players
				globe return                 go back to the version before the last update
				globe backup | backups       make a backup, list them
				globe restore <name>         go back to a backup
				globe user promote <name>    make an account an admin (also demote, ban, unban, list)
				globe stop | start | restart
				Anything else goes to the game, for example: globe say Hello
			E2
			;;
			*) [ -x /var/lib/globe/home/Globe-Server ] || { echo "Globe is not installed yet. See: globe log"; exit 1; }
				cd / && exec runuser -u globe -- /var/lib/globe/home/Globe-Server --home /var/lib/globe/home "$@" ;;
		esac
	E1
	chmod 755 /usr/local/lib/globe/run /usr/local/bin/globe
	cat > /etc/systemd/system/globe.service <<-'E1'
		[Unit]
		Description=Globe
		After=network-online.target
		Wants=network-online.target
		StartLimitIntervalSec=0

		[Service]
		User=globe
		Group=globe
		WorkingDirectory=/var/lib/globe
		Environment=HOME=/var/lib/globe
		ExecStart=/usr/local/lib/globe/run
		Restart=always
		RestartSec=10
		TimeoutStopSec=150
		KillMode=mixed
		LimitNOFILE=65536
		OOMScoreAdjust=-500
		NoNewPrivileges=yes
		ProtectSystem=strict
		ReadWritePaths=/var/lib/globe
		ProtectHome=yes
		PrivateTmp=yes
		PrivateDevices=yes
		ProtectKernelTunables=yes
		ProtectKernelModules=yes
		ProtectControlGroups=yes
		RestrictSUIDSGID=yes
		RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX AF_NETLINK
		LockPersonality=yes

		[Install]
		WantedBy=multi-user.target
	E1
}

main "$@" # at the end, so that a download that breaks off does nothing
