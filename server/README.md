# Globe Server

One program that runs a Globe world: it starts the backend and the game server, makes backups, installs updates and goes back when an update doesn't work. Whoever runs a world starts it and never handles files.

    Globe-Server                      update to the kit it was started from if that is newer, then run
    Globe-Server update <kit file>    the same from a downloaded kit, also while it runs as a service
    Globe-Server help                 everything else: backup, backups, restore, return, import, status, stop

The commands also work in its window. Anything else typed there goes to the game server.

## On a rented server

`setup.sh` turns a fresh Ubuntu 24.04 server into Globe's home, with one command and the address as its only argument. It sets up https (Caddy), the firewall, security updates, swap and the service, and makes the signing key. The key is shown once for the owner's password manager and GitHub. The server keeps only the public half. Afterwards `globe status`, `globe log`, `globe help` work on the server. `test_setup.sh` runs all of it for real on a computer that is thrown away afterwards; the workflow does that for every pull request to `main`.

With `update_from` and `update_key` in the settings, the server looks every five minutes for a newer signed kit (`online.go`): it checks the signature on `globe-release.json`, downloads (and goes on after a break), checks the file, warns the players 10, 5, 2 and 1 minutes before, or goes ahead at once if nobody plays, and then does the update below. An update that didn't go in is not tried again unless somebody types `globe update`. How a version gets there: `release/README.md`.

If the backend stops answering or the game stands still for more than a minute, Globe Server restarts it.

## Release an update by hand

    game/tools/export.sh 0.2.0
    server/make_kit.py --version 0.2.0 --game game/builds/0.2.0 --key <release-signing.key> --notes "What is new" --out <folder>

That gives one file for Windows and one for Linux, each with the server for that system and the game for players on both. Unzip it anywhere and start Globe-Server. `--launcher` publishes a new launcher too.

With `--signed`, the kit holds finished signatures instead of the key, for a server that must not have it, and `globe-release.json` comes with it. `--before <folder signed/ of the last release>` adds the signatures that a return to that version needs.

## What an update does

1. The running Globe Server is asked to save and close.
2. The new version is copied to the home folder and every file is checked.
3. A backup is made, restored to a scratch folder, and opened with the version that wrote it.
4. The data is copied. The new version upgrades and checks the copy.
5. Players, credits, items, blocks, accounts and every table are counted. If anything became fewer, the update stops. If a version lowers a count on purpose, name it with `make_kit.py --fewer`.
6. The new version runs once on ports nobody knows, and the game has to sign in at the backend.
7. `state.json` is replaced. That is the one moment that counts. Before it, everything is as it was. After it, the new data and version are in use.

If a step fails, or the power goes off, the old version starts again with its data as it was. The earlier data and version stay until the next update.

If the new version stops three times within ten minutes and nobody has joined yet, it goes back by itself. Once someone has played, going back would lose what they did, so only a person can decide that: type `return`. The newer data is kept as a backup then.

Launchers only install higher build numbers, so every update and every return publishes the game under a new one.

## Backups

- Every hour while people play, once a day otherwise, and before every update, return and restore.
- Each one is unpacked again and checked. Once a day, and before updates, the game and the backend also open the restored copy.
- Kept: 24 hourly, 14 daily, 8 weekly, and the last 5 of every other kind. When the disk is nearly full, only the newest 6.
- If the world or the accounts are damaged at a start, the newest backup that works takes their place. The damaged files go to `set-aside/`.

## Home folder

`%LOCALAPPDATA%\Globe Server` or `~/.local/share/globe-server`, or `--home`. An optional `settings.json`:

    {"backend_address": "127.0.0.1:8787", "game_port": 24565, "trust_proxy": false, "backup_copy_to": "D:\\Globe backups"}

Also: `public_address` (where players' games connect), `max_players`, `update_from`, `update_key`, `update_warning` (minutes).

`backup_copy_to` puts every backup in a second place as well. Without it, a broken disk takes the backups with it.

`home.go` lists what is in the folder. It holds every account and the signing key, so keep it private.

## The first start

It looks for the folders of the 0.1.x test kits near the kit and in Downloads, Desktop and Documents, and takes over the one that was really used. It works on a copy. The old folder is never changed.

## Tests

`test_server.py` runs the real exported games: power cuts in the middle of updates, a full disk, damaged data and backups, versions that don't start or keep crashing. Its help text says how to start it.

## Still open

- Test kits carry the signing key, so whoever has one can sign for the test launchers. Kits for a rented server don't: they are signed on GitHub.
- The Windows program was tested under Wine, not on a real Windows PC.
