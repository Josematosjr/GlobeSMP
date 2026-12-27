#!/bin/bash
# Puts Globe into the app menu of a Linux computer, with its icon:
#   curl -fsSL https://raw.githubusercontent.com/Josematosjr/GlobeSMP/main/launcher/linux/shortcut.sh | bash -s play.example.com
# Fetches the launcher from that address into ~/Applications. Running it again repairs the shortcut. Needs no sudo.
main() {
	set -euo pipefail
	local address=${1:-} icon=${GLOBE_ICON:-https://raw.githubusercontent.com/Josematosjr/GlobeSMP/main/launcher/assets/icon.png}
	[[ $address =~ ^[a-z0-9.-]+$ ]] || stop "Say where Globe lives, for example: play.example.com"
	[ "$(id -u)" != 0 ] || stop "Run this as yourself, without sudo."
	local app=$HOME/Applications/Globe-Launcher.AppImage data=${XDG_DATA_HOME:-$HOME/.local/share}
	mkdir -p "$HOME/Applications" "$data/applications" "$data/icons/hicolor/512x512/apps"
	new=$(mktemp "$HOME/Applications/.globe-XXXXXX")
	trap 'rm -f -- "$new"' EXIT
	echo "Downloading the launcher ..."
	curl -fL --progress-bar -o "$new" "https://$address/download/linux" || stop "https://$address has no launcher to download yet. Try again in a few minutes."
	[ "$(head -c 4 "$new" | tail -c 3)" = ELF ] || stop "What came from https://$address is not the launcher."
	chmod 755 "$new"
	mv -f -- "$new" "$app"
	curl -fsSL -o "$data/icons/hicolor/512x512/apps/globe-launcher.png" "$icon" || echo "NOTE: the icon could not be downloaded."
	cat > "$data/applications/globe-launcher.desktop" <<-E1
		[Desktop Entry]
		Type=Application
		Name=Globe
		Comment=Sign in, update and play Globe
		Exec="$app" %U
		Icon=$data/icons/hicolor/512x512/apps/globe-launcher.png
		Terminal=false
		Categories=Game;
		StartupWMClass=Globe Launcher
	E1
	update-desktop-database "$data/applications" 2> /dev/null || true
	echo "Done. Globe is in your app menu now."
}
stop() { printf '%s\n' "$*" >&2; exit 1; }

main "$@" # at the end, so that a download that breaks off does nothing
