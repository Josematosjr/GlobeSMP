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

On Linux, `linux/shortcut.sh` fetches the launcher into `~/Applications` and puts Globe into the app menu with its icon.

Building the Windows installer on Linux needs Wine with its 32-bit part. Before building, set `src/config.json`:

- `backendUrl`: where the backend is hosted. It must be https unless it is your own PC or home network.
- `publicKeys`: the output of `globe-backend public-key`. The launcher installs only releases signed with a matching key.

If the game crashes within 15 seconds and before its own code runs (it writes `start.cfg` in its settings folder as soon as it does), the graphics driver is the likely cause. The launcher then starts that build with `--rendering-method gl_compatibility`, until an update arrives or that crashes as well. Later crashes at start are handled by the game itself (`tuner.gd`).

Split screen (`src/split.js`): the button under Play opens a window where the second player signs in, then two games start. Both must be different accounts. On a computer with fewer than 8 threads, less than 12 GB of memory or no separate graphics card it says that it may run slowly, and starts anyway. If one half closes, the other plays on over the whole screen. The launcher comes back when both have closed.

On the first start on a computer a welcome window asks for help with the running costs, once and never again. A small donate button stays in the top right corner. Both appear only when the backend's `/v1/links` names a donation page. `xvfb-run node test/welcome.js` checks it.

Players can't change the address. To test another one on your own network, start a launcher that was built for a local address with `--globe-address=http://192.168.1.20:8787`. It keeps its own sign-in and game folder. A launcher built for the real https address ignores this.

## Before the public can use it

1. Set up a rented server with `server/setup.sh`. It also makes the real signing key. Losing that key means every player has to download the launcher again.
2. Set up signing for Windows, see `release/README.md`. Without it, Windows warns people or refuses to open the installer.

The backend also serves the website (`backend/site.go`, `backend/page/`), where players download the newest published launcher, look at the worlds and ships, read the news and sign in to see their own map. It uses the launcher's own `ui/style.css`, `ui/space/`, `ui/ships/`, `ui/worlds/` and `icon.png` through `src/embed.go`, so a change there changes both. Pictures from the game are `backend/page/shots/<world>-<n>.webp` (1280x720, and `-s` at 240x135), their captions are in `backend/page/site.js`.

The addresses for donations and for YouTube are in `backend/links.json` and nowhere else. An empty one is not shown. The launcher asks for them with `GET /v1/links`.

`BACKEND=/path/to/globe-backend node test/site.js` tries the whole website in a browser, on a computer and on a phone; `SHOTS=folder` keeps pictures.

## Release an update

Merging a pull request with a new version to `main` does everything, see `release/README.md`. Raise the version in `package.json` whenever something in `src/` changes, or launchers won't update themselves.

For tests on your own computer, `server/make_kit.py` puts the game, the launcher and the backend into one kit. Starting the kit's Globe-Server updates everything and publishes the new game to the launchers. See `server/README.md`.

By hand, for development:

    globe-backend release --platform windows --version 0.1.1 --exe Globe.exe --dir path/to/export --notes "What changed"
    globe-backend release --product launcher --platform windows --version 0.1.1 --exe Globe-Launcher-Setup-0.1.1.exe --dir folder-with-only-the-installer

The tables in `backend/db.go` hold real people's accounts. Change them only by adding a step at the end of `steps`.
