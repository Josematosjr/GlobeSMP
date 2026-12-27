# Launcher and backend: how the game plugs in

Owned by the launcher thread. The game thread's CONTRACTS.md can point here or override it; say so in that file if it does.

The backend is one Go program with a SQLite file. Default address `http://127.0.0.1:8787`. Everything is JSON unless noted.
Errors are always `{"error":{"code":"...","message":"..."}}`.

## 1. How the launcher starts the game

The launcher runs the executable named in the signed release manifest, with the release's folder as working directory and these environment variables (never command-line arguments, because other programs can read those):

| Variable | Example | Meaning |
|---|---|---|
| `GLOBE_LAUNCHED` | `1` | Started by the launcher |
| `GLOBE_SERVER` | `127.0.0.1:24565` | Game server to join (host:port) |
| `GLOBE_SERVER_CERT` | `/home/jose/.config/Globe Launcher/server.crt` | File with the one certificate this server may show. The connection is encrypted (DTLS). Missing when the server has not told the backend one |
| `GLOBE_SERVER_ID` | `main` | Which server; room for more later |
| `GLOBE_PLAY_TOKEN` | opaque text | Send this to the game server when joining. Never log it |
| `GLOBE_PLAYER_ID` | `p_...` | Stable player id, for display/debug only. The server must use the id it gets from the backend |
| `GLOBE_PLAYER_NAME` | `Jose` | Display name, same caveat |
| `GLOBE_BUILD` | `12` | Installed build number |

For split screen the launcher runs the game twice, each with the pass, id and name of its own player in the variables above, and with these arguments: `--windowed -- --split 1 --split-link 41234,41235 --share 2` (`--split 2` for the right half). `--split-link` holds two free UDP ports of this computer, for the left and the right half. Games older than `SINCE` in `src/split.js` are never started like this, because the button doesn't show. The second player's sign-in is kept in `session-2.json`, sealed like the first.

In Godot: `OS.get_environment("GLOBE_PLAY_TOKEN")`. With no `GLOBE_LAUNCHED`, the game may offer an offline/dev join.

## 2. How the game server checks a player

The game server needs `GLOBE_BACKEND_URL` and `GLOBE_SERVER_KEY` in its environment. With neither set it may run in dev mode and trust names; with them set it must refuse players the backend refuses.
Every call below carries `Authorization: Bearer <GLOBE_SERVER_KEY>`. The key never goes in the game client.

`POST /v1/server/redeem` `{"token":"<GLOBE_PLAY_TOKEN>"}`
- 200 `{"player_id":"p_...","username":"Jose","role":"player"|"admin"}`
- 401 `bad_token` (expired, signed out, for another server), 403 `banned`

A play token lasts 12 hours and works again after a disconnect. Use `player_id` as the save key, never the name. `role: admin` allows admin mode.

The game sends the pass only over an encrypted connection to a server that has the key for `GLOBE_SERVER_CERT`. Without that file it doesn't join and asks for a newer launcher.

## 3. What the game server reports

`PUT /v1/server/cert` `{"pem":"-----BEGIN CERTIFICATE-----..."}` once at start: the certificate of its encrypted connections, made once and kept beside the world. `POST /v1/play` gives it to launchers as `cert`.

`POST /v1/server/heartbeat` `{"players":3,"max_players":40,"build":12,"time":5321.5}` every 15 s. `time` is optional: the seconds on the universe clock that turns the planets, so the launcher shows the same day and night as the game. The launcher shows the server as offline after 45 s without one.

`PUT /v1/server/universe` (optional) once at start: the contents of `universe.json`. The launcher places and names every planet, moon and station from it. Without it, the launcher uses the copy it was built with.

`PUT /v1/server/worlds/{world}` once at start, for each world:
`{"name":"Earth","width":8192,"depth":4096,"wraps_x":true,"order":1}` (sizes in blocks; world ids are lowercase `a-z0-9_-`)

Pictures from space (optional, raw PNG as the body, twice as wide as high, 64 to 2048 pixels wide, at most 6 MB, left edge = x 0, top = north):
- `PUT /v1/server/worlds/{world}/orbit`: the ground. Height in blocks goes in alpha (1 to 255); leave alpha out for a flat picture. Send it at start and after the terrain changes.
- `PUT /v1/server/worlds/{world}/glow`: what shines by itself, on black: placed lights, lit places, lava. No day and night in it, the launcher does that. Send it at most every few minutes, when something changed.

Anyone can see these pictures, so they must show nothing secret. Launchers get them from `GET /v1/universe` (`{"universe":...,"time":...,"orbits":{"earth":"<sha256>"},"glows":{...}}`) and `GET /v1/orbits/{sha256}`, without signing in. New pictures show up without a launcher update.

`POST /v1/server/worlds/{world}/tiles` `{"tiles":[{"x":0,"z":0,"rgb":"<base64>"}]}`
- The map is cut into cells of 64x64 blocks. `x = floor(block_x/64)`, `z = floor(block_z/64)`, both from 0 up to the world size.
- `rgb` is 16x16 pixels, 3 bytes each (768 bytes), top row = north (lowest z), left = west. One pixel is 4x4 blocks: top block colour, shaded by height if you like.
- Send a tile when it is first discovered and again (at most every 30 s or so) when its blocks changed. Up to 256 per call.

`POST /v1/server/players/{player_id}/discoveries`
`{"world":"earth","cells":[[12,7],[13,7]],"places":[{"id":"poi_31","name":"Old Harbor","kind":"structure","x":812,"z":470}]}`
Safe to repeat. A player only ever receives tiles for cells reported here, so undiscovered land never reaches their computer. Up to 1024 cells per call.

`PUT /v1/server/players/{player_id}/summary` every 30 s or so and when they leave:
`{"world":"earth","x":812,"z":470,"credits":250,"nation":"Atlantis","playtime_s":5400}` (all optional; omitted fields keep their value)

`nation_id` (`""` for none) says whose land is the player's own, and `bed` `{"world":"earth","x":900,"z":512}` (or `null`) where they live. Both keep their value when left out.

In flight the same call carries the ship, for the pilot and for passengers, every 30 s and when they leave. The launcher shows it on the home screen, where it was:
`{"ship":{"item":"ship_wren","name":"Wren","near":"luna","frame":"space","pos":[-9000,6000,-14000],"q":[0,0.6,0,0.8]}}`
- `near` is the closest world or station, `pos` the way from its centre in blocks, `q` the rotation (nose at -Z).
- `frame` is `space` for fixed axes, or `world` when the ship stays over the same ground; then `pos` and `q` are for spin 0 and turn with the world.
- `null` means on foot, landed, docked or in another vehicle. Left out, the last value stays. In space leave out `world`, `x` and `z`.
- The launcher draws the ships in `src/ui/ships/`. After changing a ship's model or adding a ship, run `tools/ships.gd` in the game project and add new ones to `SHIPS` in `src/ui/space/ship.js`.

Land, for the map:
- `PUT /v1/server/land` `{"holders":["n:7","p:p_ab12"]}` once at start: everybody who still has land. Others are forgotten.
- `PUT /v1/server/land/{holder}` `{"name":"Auria","color":"#3f86d8","emblem":["3f86d8------...", ...],"land":{"earth":[[12,7,15],[13,7,5]]}}` whenever something about a holder changed, always whole. `{holder}` is `n:<nation id>` or `p:<player id>`. Cells are the 64x64 ones above; the third number says which quarters are theirs, 1 north-west + 2 north-east + 4 south-west + 8 south-east. `emblem` is a square picture, a line for each row, six hex digits or `------` for each pixel. Without cells the holder is gone.
- A player only ever receives land in cells they have discovered, plus their own plot and their nation's land. `GET /v1/me/map/{world}` carries it as `land` with a `stamp`; send the stamp back and `land` is left out while nothing changed. `GET /v1/me` has `homes`: `bed`, `plot` and `nation`, each a world with a position or `null`.

If the backend is down, keep the game running and retry later; only new joins fail.

Open to everyone, for the website and the launcher:
- `GET /v1/links` `{"donate":"https://...","youtube":null}`: `null` means there is none, show nothing.
- `GET /v1/community` `{"players":12,"hours":340,"nations":[{"name":"Auria","color":"#3f86d8","emblem":[...]}]}`, at most a minute old. It must never say where a nation's land is, or who the players are.

## 4. Releases

A release is a folder per platform, exported from Godot. Publish with:

    globe-backend release --platform windows --version 0.1.0 --exe Globe.exe --dir path/to/export --notes "What changed"
    globe-backend release --platform linux   --version 0.1.0 --exe Globe.x86_64 --dir path/to/export

It hashes every file, signs the manifest and assigns the next build number. The launcher downloads only files that changed, so exporting a separate `.pck` (not embedded) keeps updates small. Going back to an old version = publishing the old folder again.
The game must not write inside its own folder; use `user://`.
