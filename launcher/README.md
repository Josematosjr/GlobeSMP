# Globe launcher

What players download: it signs them in, installs and updates the game, shows news and their map of discovered places, and starts the game.

- `src/`: the launcher (Electron). `main.js` runs the app, `account.js` holds the sign-in, `updater.js` checks and installs releases, `ui/` is the window. `ui/space/` draws the planets (WebGL) and `ui/worlds/` holds the pictures used until the server sends its own.
- `backend/`: one Go program with a SQLite file. Accounts, player data, news, map tiles and signed releases.
- `API.md`: how the game and its server use them.

## Run it

    cd backend && go build -o globe-backend . && ./globe-backend serve
    cd .. && npm install && npm start

`npm test` checks the updater. With `BACKEND=/path/to/globe-backend` it also checks sign-in, and `xvfb-run node test/e2e.js` drives the real window from sign-up to playing. `go test ./...` in `backend/` checks the backend.

## Build the downloads

    npm run build

Building the Windows installer on Linux needs Wine with its 32-bit part. Before building, set `src/config.json`:

- `backendUrl`: where the backend is hosted. It must be https unless it is your own PC or home network.
- `publicKeys`: the output of `globe-backend public-key`. The launcher installs only releases signed with a matching key.

Players can't change the address. To test another one on your own network, start a launcher that was built for a local address with `--globe-address=http://192.168.1.20:8787`. It keeps its own sign-in and game folder. A launcher built for the real https address ignores this.

## Before the public can use it

1. Host the backend on a small Linux server behind an https proxy such as Caddy, run it with `serve --trust-proxy`, and back up its data folder every day.
2. Make a new `release-signing.key` on a computer you trust, keep a copy offline, and never put it on the server. The current one is for testing only. Losing it means every player has to download the launcher again.
3. Buy a Windows code signing certificate. Without one, Windows warns people when they open the installer.

## Release an update

    globe-backend release --platform windows --version 0.1.1 --exe Globe.exe --dir path/to/export --notes "What changed"
    globe-backend release --product launcher --platform windows --version 0.1.1 --exe Globe-Launcher-Setup-0.1.1.exe --dir folder-with-only-the-installer

Run it where the signing key is, then copy `globe-data/releases/` to the server.

`kit/` holds the start scripts that ship beside the backend for testing on one PC.
