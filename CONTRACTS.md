# Globe contracts (owned by the game thread)

Status: v2 (planet sizes raised to Jose's 100k diameter), 2026-12-25. Change requests: message the game thread.

## 1. Launcher, sign-in and backend
`launcher/LAUNCHER_API.md` is adopted as written. Choices it left open:

| Thing | Value |
|---|---|
| Windows executable | `Globe.exe` |
| Linux executable | `Globe.x86_64` |
| Pack | separate `Globe.pck`, plus the native library `globe_core.*.dll/.so` beside it. All files in the folder belong to the release |
| Default game port | UDP `24565` |
| Engine | Godot 4.8 stable |
| Dedicated server | the same executable: `Globe --headless -- --server` (scripts `run_server.bat` / `run_server.sh` ship in the folder) |
| Server save folder | `user://server/<server_id>/world.db`, or `-- --server --data <dir>` |
| Not launched by the launcher | main menu offers "Play on this PC" (starts a local server process) and "Join by address" |

Worlds reported to the backend (`name, width, depth, wraps_x`):

| id | name | width x depth (blocks) | wraps_x |
|---|---|---|---|
| earth | Earth | 315392 x 157696 (100,392 across) | true |
| oruna | Oruna | 315392 x 157696 | true |
| luna | Luna | 78848 x 39424 | true |
| ashka | Ashka | 78848 x 39424 | true |
| mirel | Mirel | 53248 x 26624 | true |
| meridian | Meridian Station | 512 x 512 | false |

Version: `build.json` in the release folder: `{"version":"0.1.0","protocol":1,"content_hash":"..."}`.
Client and server must have the same `protocol` and `content_hash`, otherwise joining is refused with "update needed".

## 2. World shape
- Blocks are 1 m. x = east, z = south, y = up, height 0 to 255, **sea level 96**. x wraps, z does not. The north and south edges are polar ice: on foot they are a solid edge, and a ship that crosses one comes out on the other side of the pole (x + half the width, heading reversed), as on a real globe.
- Terrain is generated from data plus a seed, identically on client and server; only player changes are saved and sent.
- Terrain may be changed in any version. Around everything that was built or claimed, the save also holds the original ground, and where a new version would make different ground, server and players keep using the old one. New ground meets it with a step at the edge, two columns (64 blocks) out from the last change. This only works if all ground comes from `GlobeWorld.generate()` with the settings of `Data.world_settings()`; nothing else may place blocks into a generated column.

## 3. Design data (`design/data/*.json`, copied into the game by the game thread)
Every file is `{"version":1, "<name>":[ ... ]}`. Unknown fields are ignored, so add extra design fields freely.
Ids are lowercase snake_case strings, never reused, never renamed after launch. At most 1000 blocks.
Saves already refer to them, so the server refuses to open a save when one is missing. If a block or item must go, name what takes its place in `game/project/data/renamed.json`: `{"blocks":{"old_id":"new_id"},"items":{}}`. Entries stay there for good.
Planets keep their order and their size; new ones are added at the end of the list.

**blocks.json** `blocks[]`
`{"id":"stone","name":"Stone","color":"#7d7d80","color_top":"#...","color_side":"#...","pattern":"stone","shape":"cube","solid":true,"transparent":false,"light":0,"hardness":1.5,"tool":"pickaxe","tier":1,"drops":[{"item":"cobblestone","count":1,"chance":1.0}]}`
- `pattern` (the game draws the 16x16 textures from colour + pattern): `plain noise stone cobble brick planks log grass leaves sand ore glass metal panel crystal ice snow wool lamp crate furnace table`. Ores also give `ore_color`.
- `shape`: `cube`, `cross` (plants), `liquid`. `tier` = lowest tool tier that yields drops (0 hand, 1 wood, 2 stone, 3 iron, 4 best). `hardness` < 0 = unbreakable. `light` 0 to 15.
- Must exist: `air bedrock stone cobblestone dirt grass_block sand gravel water ice snow_block oak_log oak_leaves oak_planks glass crafting_table furnace chest torch`.

**items.json** `items[]` (every block is automatically an item with the same id; only list extras or overrides)
`{"id":"iron_pickaxe","name":"Iron Pickaxe","color":"#...","icon":"pickaxe","stack":1,"tool":"pickaxe","tier":3,"speed":6,"damage":4,"durability":250,"food":0,"fuel":0}`
- `icon`: `pickaxe axe shovel sword hoe ingot lump gem stick food seed plate gear cell tank helmet suit part generic`. `fuel` = items smelted per unit.

**recipes.json** `recipes[]`: `{"id":"stick","station":"hand|crafting_table|furnace","in":[{"item":"oak_planks","count":2}],"out":{"item":"stick","count":4},"time":10}`. `item` may be `"#planks"` or `"#logs"`; items/blocks join a group with `"groups":["planks"]`.

**planets.json** `planets[]`
`{"id":"earth","name":"Earth","kind":"planet|moon|station","parent":null,"width":16384,"depth":8192,"gravity":1.0,"breathable":true,"day_minutes":20,"sky":{"day":"#...","horizon":"#...","sunset":"#...","night":"#..."},"fog":"#...","water_color":"#...","liquid":"water|null","height_map":"earth_height.png|null","biome_map":"earth_biomes.png|null","biomes":[...],"ores":[...],"space":{"x":0,"y":0,"z":0}}`
- biome: `{"id":"temperate_forest","name":"Temperate Forest","map_color":"#rrggbb","top":"grass_block","under":"dirt","rock":"stone","roughness":0..1,"trees":[{"kind":"oak|birch|spruce|palm|acacia|cactus|mushroom|crystal|spire|dead","log":"oak_log","leaves":"oak_leaves","density":0..1}],"plants":[{"block":"tall_grass","density":0..1}],"animals":["deer"]}`
- `map_color` is the exact pixel colour of that biome in `biome_map`. Moons with no maps: the game makes craters and hills and places biomes by noise in the listed order.
- ore: `{"block":"iron_ore","min_y":8,"max_y":90,"vein":6,"per_chunk":10,"biomes":null}` (per 16x16 column).
- `space` position in metres, optional; the game fills in good defaults.
- Height map: 8-bit or 16-bit grayscale, 2048x1024, equirectangular, x from the west edge, north at the top. State the sea level value and metres per unit in `maps.json`.

**crash_sites.json**: 100 per planet as `{"earth":[{"u":0.123,"v":0.456}]}` under `sites`. The game protects 24 blocks around each.

**animals.json** `animals[]`: `{"id":"deer","name":"Deer","planet":"earth","biomes":["temperate_forest"],"size":[w,h,l],"color":"#...","color2":"#...","body":"quadruped|bird|fish|biped|crab|turtle|shark|ray|jelly|squid","speed":2.0,"health":10,"habitat":"land|water|air","drops":[...],"flees":true}`. An animal listed again changes the earlier one. Fields for behaviour: section 6, "Creatures".

**tutorial.json** `steps[]`: `{"id":"wood","title":"...","text":"...","goal":{"type":"collect|craft|place|enter_ship|reach_space|talk|move","item":"#logs","count":4},"reward":[{"item":"...","count":1}]}`. Aim for 10 minutes or less in total; the last step hands over the first ship.

**rules.json**: nation and currency numbers (`starting_credits`, `nation_create_cost`, `claim_cost`, `claim_size` = 32, `claims_per_member`, `tax_max_percent`, `sell_prices` {item: credits}, `buy_prices` {item: credits}).

**intro.json** (version 2) `lines[]`: `{"t":43.0,"dur":4.0,"title":"THE ESCAPE","text":"..."}`, times in seconds on the clock of the film; `title` makes a chapter heading with `text` under it, without it `text` is a caption. Lines with `"part":"crash"` count from the start of the crash. Hold Space skips; the names on screen come only from here.

### Pictures of blocks and items, wonders, night lights
- All pictures come from programs, never from hand-edited files. In `design/tools/`: `make_textures.py` paints every block face (`plant_art.py` plants, `town_art.py` blocks of built places), `make_items.py` shapes items out of small voxels and takes their picture. A new block gets a look from its `pattern`; give it its own drawing where that is too plain. The results are `design/maps/{blocks,items}.art`, copied by `game/tools/import_design.py`. A block without a painted face falls back to the older drawings.
- Natural ground: patterns `grass noise sand snow stone` meet in short crisp teeth, at most one step apart: the stronger kind hangs over the other, turf over all (`shaders/ground.gdshaderinc`). The core keeps the 128 x 128 blocks around the player as a small picture for that (`draw_ground` in `render.cpp`), nothing is added to the meshes. Turf has three more pictures (`grass_a` tufts, `grass_b` flowers, `grass_c` worn), whose layers must come right after its top, and `grass_edge` for the sides of steps one block high; higher sides show soil. `shaders/wide.gdshaderinc` shifts colours slowly over the land, the same up close and in `lod.gdshader`.
- **The look** (Jose, Dec 26: stylized, not realistic, easy on the eye, but "way too simple" is wrong too, and the thin, even patterns of 0.5.0 looked worse than 0.4.0): depth comes from few, broad, clearly different tones, never from many thin lines. Boards, bark plates and clods are wide patches of three to five tones with one dark joint (`cells()` and `tones()`); sand and turf are large calm patches with a few marks; rock is a patchwork of upright rectangles (`quilt()`). `relief()` adds a light upper edge and a shadow, weaker or off (`depth`) where the patches do the work. No noise, no stray pixels, no outlines on natural blocks. Leaves lie over each other from very dark inside to bright in front, with real gaps, each tree with its own kind (`LEAFS`, `LEAF`). A mark that stands out must not repeat on every block of a plain. `palette.py` decides how strong nature's colours are; crowns are cooler than grass, sand and planks stay close to their own colour.
- In the game rock, soil and leaves also get one of four close shades per block and a soft edge that fades with distance (`cube()` in `block.gdshaderinc`, uniform `stout`, filled by `Tex.stout_bits()`), so a slope reads as blocks. Leaves have light, warm tops and dark, cool undersides (`side` in `cutout.gdshader`).
- **One place, few blocks**: a landscape has its own ground, up to three other kinds and two other rocks (`calm()` in `library.py`); a region has one other rock in its depth; a cave has one rock (`wall`), one floor and at most one accent in a few patches (`floor2`, `ceil2`). What glows is an accent, never a surface.
- In a texture alpha 1 means no shine, 0.5 full shine, 0 a hole.
- `wonders.py` holds the 200 natural places at their real positions. They end up in `places.json` (`kind`: region, peak, volcano, crater, table, falls, springs, arch, lake, rift, spires, cavern).
- `make_maps.py` keeps the crash sites where they are. `--new-sites` picks new ones, only before anyone has played.
- Order: `build_data.py`, `make_textures.py`, `make_items.py`, `check_data.py`, then `game/tools/import_design.py ../design project`.
- `animals.json`: `glow` 0 to 1 makes an animal shine by itself.
- Night lights: `server/lights.gd` keeps how much light players placed in each of 1536 x 768 cells per world. Nothing is saved, it is worked out from the saved blocks when the server starts. Players get message `lights` `{world index: [brightness << 21 | cell]}`, all cells on joining and changes every 5 seconds. The launcher gets `PUT .../orbit` (height in alpha) and `.../glow` from `backend.gd`, made by `NightLights.ground_png` and `NightLights.glow_png`.
- A player who reaches a natural or built place gets the message `discover` with `kind` `place` and key `place:<id>`, once.

## 4. v2 additions
- Maps are 4096x2048. One pixel is 77 blocks; the game blends heights between pixels and adds its own noise and coast detail.
- Biome `patches` and `features` (dome) are supported as the design thread proposed.
- Ship speeds are metres per second (about 90 near the ground, 1500 above 1,000 m, much faster far from any planet).
- Launcher map: Earth is 4928 x 2464 cells of 64 blocks, so store and draw cells sparsely, and never build one whole-world image from them. An overview image can be made from the design maps.

## 5. Saves and updates
Player data has to survive every update without anyone touching files.
- `world.db` carries its format in `PRAGMA user_version`. A change to the tables is a new step at the end of `UPGRADES` in `server/store.gd`; steps that shipped are never edited. All steps of an update run in one transaction, after a backup that was opened and checked. A save from a newer version is refused.
- What belongs together is written together: use `store.write()` between `store.begin()` and `store.commit()` (or a dictionary listed in `KEEP`), never a write of its own.
- `src/land_v1/`, `data/land_v1.map` and the format in `src/kept.h` belong to old saves and are never changed.
- `Globe --headless -- --check --data <folder>` opens and upgrades a save, checks it and prints `GLOBE-CHECK {json}`; exit code 0 means it is fine. Anything new that is saved adds its count there.
- Players save `seat`: the craft they left the game in and where it was, measured from the closest world or station (`server/aloft.gd`). A ship in flight with nobody aboard has `b` -2 and its place in `away`; it is not in the world until somebody who was aboard comes back or its owner calls it.
- `--managed` is for the server program: it makes the backups, and closing the input saves and stops. If a save can't be opened, the server prints `GLOBE-ERROR {json}` and ends with code 3.
- `game/tools/test_saves.py` tries the bad cases (stop in the middle, full disk, damaged file, vanished block, new terrain) with a world made by the real 0.1.0.
- `server/` runs both programs and does the updates. It relies on: `--check`, `--managed`, the line `ready on port`, `GLOBE-ERROR` with exit code 3, the line `[time] NAME joined`, and on every printed line arriving at once (`run/flush_stdout_on_print`). The backend has the same `check` and `serve --managed`, and its tables change only through `steps` in `launcher/backend/db.go`.

## 6. Features in their own files
A new feature doesn't edit `server.gd`, `client.gd` or `player_hands.gd`. It is one file on each side, found by its name (`ServerPart.NAMES`): `server/part_<name>.gd` (`extends ServerPart`, see `server/part.gd`) and `client/part_<name>.gd` (`extends ClientPart`, see `client/part.gd`). Both list every hook with a comment.
- **Data** goes in `data/{blocks,items,recipes,animals}.<name>.json`, same shape as the main file, only your additions (names in `Data.PARTS`). An item listed again adds to or changes the earlier one. A recipe id must be new.
- **Requests**: name them in `acts()`, send with `Net.act("<name>_...", [...])`. The server checks everything again: reach, land rights (`s.can_build`), what the player holds, how many.
- **Saved per player**: `mine(p)`, a dictionary that `fresh()` starts; set `p.dirty`. Don't add to `KEEP`.
- **Saved in the world**: `kinds()`, one dictionary per kind of thing; `s.store.things(kind)` in `start()`, `s.mark(kind, id)` after a change. Items inside are always `[id, count, wear]`, then renaming and checking work by themselves. A list `[text, number, number]` that is not an item stops every later update ("Players own these items, but ..."): avoid it, or add its key or the name of your part to `NO_ITEMS` in `server/store.gd`. Keys of blocks are `"body:x:y:z"` with `x` wrapped, like chests. Never read or write a save in any other way.
- What was saved once must be readable by every later version: a missing value gets a default (`d.get("x", 0)`), a value never changes its meaning.
- **Blocks that turn or change**: `"turns": 4` and `"states": [{"name": "open", "solid": false}]`. The game makes one block for each way (`door`, `door~1`, `door~open~2`), so they are saved and shown to everybody like any block. `Data.turned(id, turn, state)` gives another way, `Data.base(id)` the name in the data (use it to compare), `Data.fills(id)` says whether the space is taken. `turn` 0 was placed by a player looking north. Drops, recipes and the bag only know the first one.
- **Blocks that are not cubes**: `"shape": "model", "model": "<shape>"`. Draw the shape as `func <shape>(m: Models.Maker)` in `client/models_<name>.gd` (see the top of `client/models.gd`; sixteenths of a block, front towards +z, floor at y 0, at most 700 triangles). The core joins it into the land around it, so a hundred pieces cost no extra draw. `"tints": ["#...", "#..."]` colours it, so one shape serves every wood and wool. Pictures for the bag and the thing in the hand are made from the shape. `-- --selftest home --sheet file.png` draws them all.
- **What a model block can say**: `boxes` (what stops people and what is aimed at, sixteenths, y may pass 16), `cells` (more blocks it fills, breaking one takes all), `on` (what is different when open or lit), `flip` (the mirrored one: hinge right, upper half), `join` (shape changes beside its own kind: fences, sofas), `tall` (animals and people can't jump it), `climb`, `thin` (a rug: furniture may stand in its place), `hold` (a torch: stands on something firm or hangs on a wall as its `flip`, and comes down with it), `lid` and `pivot` (a part of its own that opens, `on` is the box without it), `look` (its front turns to an open side by itself, for what the land is made with), `use` with `hint`. `scripts/pieces.gd` explains each one and answers questions about them. Never compare ids by hand, use `Pieces.of(num)`.
- **A block listed again** in a later file adds to or changes the earlier one, like items. Without a `name` it is only an addition and is left out when the block is gone. `torch`, `chest` and `furnace` get their shapes this way in `blocks.home.json`.
- **Lids** are never saved: the server says `home_lid` [body, x, y, z, open] to everybody near, and each game shows the `on` block and a moving lid. A furnace that burns is a block of its own (`furnace~on`), set by `burning()`.
- **Where a player wakes up**: `wake(p)` on the server's part returns `{"b", "pos"}` or `{}`. Beds use it: the place lasts as long as the bed stands. The client gets `"home"` with `{"b", "pos"}`, the bed or else the starting point, and shows it on the map.
- **Items used on something**: `"apply": "block" | "liquid" | "animal"` on the item, then `apply()` or `apply_animal()` on the server.
- **What a player looks into**: open a box with `s.look_into(p, key)`, never by setting `p.box`. Every part hears `opened()` and `closed()`, for lids, lights and sounds. `burning()` says when a furnace starts and stops.
- **How a player looks**: the character picture that a game sends goes through `dress()` of every part, which can refuse it. The Look inside the picture (`client/look.gd`) is the only description of a person, for players and station people alike.
- **A hint on the screen**: `says(target, item)` on the client's part returns text such as `"[key:F] Talk"` and goes before all others.
- **Things that move by themselves and that everybody sees** (station people, ships passing by): the server sends a plan once (who, from, to, when it began, a number for the dice), each game works out the place from `view.time`. No positions over the network, nothing saved.
- **Protected land**: `allow()` lets a feature permit what the rules forbid, such as breaking an ore at a crash site during the tutorial.
- **Crash sites**: `starter.h` lays rocks with ore, trees and food on ground a player can walk to from each pod; `server/part_tutorial.gd` lets learners take them and grows them back when they finish or leave. Another feature that breaks blocks (felling a tree, a drill) asks `s.may_break(...)` for each block and then calls `broken()` of every part, or the block won't grow back. `--selftest starter` checks all sites, `tools/test_camp.sh [earth|oruna]` plays three people at one site.

### What a feature can use from the core
- **What a player does**: `s.did(p, what, id, n)` once, wherever it happens. Every part hears it in `did()`: quests, reputation, the tutorial. The core says `collect`, `craft`, `place`, `break`, `eat`, `sell`, `buy`, `discover`, `slay`, `talk`, `enter_ship`, `reach_space`, `move`; a feature adds its own words (`win`, `deliver`). Nothing is kept: who counts, saves in its own `mine(p)`.
- **Alerts and what a player is busy with**: `s.part("news")` (`server/part_news.gd`, `client/part_news.gd`, all fields at the top). `alert(p, {id, title, text, icon, color, seconds, answers, from})` shows a card, J, K and L answer it, the part named in `from` gets `answered(p, id, n)` once and only in time. `track(p, id, {title, text, have, count, seconds, at})` is a line in the list on the left with a mark in the world, `{}` removes it. No other boxes on the screen for this.
- **Money**: only `s.pay(from, to, n, why)`. Sides: a player's id, `nation:<id>`, `pot:<name>`, `exchange`, `globe`, `admin`. A pot is money set aside (bounty, bets, a till), saved as things of the kind `pot` together with the players. Whoever is paid while away gets it on joining (`pot:owed:<id>`). `s.purse(side)` says how much is there, -1 when there is no such purse.
- **What everybody knows about a player**: `card(p, d)` adds fields to it (emblem, title, gear), `s.recard(p)` sends it again.
- **Screens and marks**: `screens()` of the client part gives own screens a key and a tab, `marks()` signs in the world and on the compass. `c.part("name")` is another part or null.

### Quests, reputation and things in the world
Rules both sides share: `scripts/quests.gd`, `scripts/repute.gd`. Test: `game/tools/test_quests.sh`; `--selftest quests` checks every quest in the data in 3 seconds.
- **A quest is data.** Put a file `data/quests/<yours>.json` there and it is in the game: `{"quests": [{"id", "from", "title", "text", "goals": [...], "pay": credits, "rep": {"guardian": 3}, "items": {"bread": 4}, "thanks"}]}`. An id is kept for good once it shipped, because players have it saved as done.
- **`from`**: `place:<id>` hangs on the notice board there, `person:<id>` is told by somebody (ids of `part_aliens`), `radio` is heard anywhere, `""` is only given by code. Once each, unless `"again": true`. More: `needs` {`rep`: {path: level}, `done`: [ids], `seen`: [discoveries]}, `limit` seconds, `choose` [{text, pay, rep, items, thanks}] for more than one ending, `far` = handed in from anywhere, `back` = one has to return to end it.
- **A goal**: `{"do", "what", "n", "where", "secs", "then", "to", "text"}`. `do` is any word of `s.did()` (`mine` is `break`), or `bring` (handed in at `to`, else where the quest came from), `visit` and `stay` (`where`: world, biome, near + r, night, y_min, y_max, ship, space; `secs`), `find` (`name`, `look` = a shape of `spot_art.gd`; hidden for this player around `where.near`). `what` is an id, a list, a group such as `#logs` or `#chairs`, or `prefix*`. `then` = only after the goals before it. A new word needs nothing but a `did()` and a `text`.
- **Random jobs** are `jobs` in the same files (`quests/jobs.json`), made the same on both sides from the clock. They count towards 500 credits a day, after that they pay a fifth. Quests that can be done once don't.
- **From code**: `s.part("quests").offer(p, quest)` gives one that is not in the data (a contract), `has_done(p, id)`, `running(p, id)`, `finish(p, id)`. It says `quest` through `did()` when one ends. 12 open ones at most.
- **What it should pay**: a few minutes 20 to 40, a trip to another continent 60 to 80, another world 70 to 130. Never more than what is asked for costs at the Exchange if it is a job.
- **Reputation** (`data/reputation.json`): explorer, naturalist, merchant, architect, guardian, champion, hunter, diplomat, veteran. `gains` says which words of `did()` count and how much, 30 a day for each path; quests come on top. `s.part("rep").gain(p, path, points)`, `level(p, path)`, `standing(p, path)` 0.0 to 1.0 (`trader` is the merchant, for shops). Never for credits. `card.rep` is [path, level], what somebody shows beside the name.
- **Things that are not blocks** (`server/part_spots.gd`): `s.part("spots").add({"id", "kind", "from", "b", "x", "z", "name", "hint"})` puts one on open, level ground; F calls `spot(p, o)` of the part in `from`. `to` = for one player only, `until`, `float`, `space`. `drop(id)`. Shapes: one branch in `client/spot_art.gd`. Not saved. `level(world, b, x, z, chance)` finds such ground for anything else.
- **Distress calls** (`data/calls.json`, `server/part_calls.gd`): one every 15 to 25 minutes for whoever is out and about; friends within 300 blocks hear the same one. A new one is one entry: where (land, sea, space), what is heard, and how it can turn out by weight (nothing, credits, items, a trap: `pack`, `mine`, `toll`). Try one with `/call <id> <number of the ending>`.
- **World events** (`data/events.json`, `server/part_events.gd`): something near a player that is over after a few minutes, shared by everybody around. Also entries only, `/event <id>` starts one.
- A smoke column over a thing: `"look": {"smoke": true}` in `add()`. Shapes are drawn in `client/spot_art.gd`. Test of all this: `game/tools/test_fun.sh` (port 24632, 3 seconds).

### Creatures: animals, enemies, sea monsters
`server/part_creatures.gd` moves everything alive that is not a person, `scripts/creatures.gd` holds the rules both sides share, `data/animals.json` and `animals.<part>.json` hold the creatures. One list (`s.beasts[planet][id]`, never saved), one message (`herds` in the states), one budget (`LIMITS.md`). **A new creature is a line of data and a shape, not code.** Test: `--selftest creatures`.
- **For other parts**, with `var life = s.part("creatures")`:
  - `harm(b, id, damage, by := {}, o := {}) -> float`: the only way to hurt one; `by` is the player. `o`: `push` Vector3 (blocks a second), `stun` seconds, `slow` [share of speed left, seconds]. Gives the health left, 0 when it is gone. Anger, death, loot and `s.did(p, "slay", kind, 1)` follow by themselves, so never call them again.
  - `near(b, pos, r) -> [[id, creature]]`; `ray(b, from, dir, far, thick := 0.1) -> {id, dist}` or `{}`, for shots and blasts.
  - `spawn(kind, b, pos, o := {}) -> id`: for arenas, traps and quests. `o`: `target` (peer it goes for), `only` (peers it may hurt at all), `home` [pos, radius] it never leaves, `power` and `health` (factors), `loot` false, `gone` Callable(id, by) when it dies or vanishes. It stays until it dies or `remove(b, id)`; no land is closed to it. The place must be loaded.
- **Data of a creature** (all optional; everything else as in section 3): `temper` shy, calm (strikes back), proud (warns, then attacks whoever stays within `space` blocks for `patience` seconds) or hunter; `group` herd, night, day, cave, sea or deep: when and where it comes, and which limit counts; `biomes` for all groups but herd (herd animals stand in the biome's own list), `"*"` for all; `planets` when there are several; `weight` how often; `pack` [least, most]; `sight`; `run`; `climb` blocks it steps up; `ring` blocks it keeps away; `habitat` also `shore`; `turn` for swimmers; `fades` in the sun; `huge` (bar on the screen, loot for everybody who did 5% of the damage); drops also with `most`.
- **Attacks** are lines in `attacks`: `{"do": "lunge", "hit": 4}`. The kinds with their defaults are in `Creatures.DOES`: bite, lunge, charge (into a wall: dazed, takes half as much again), slam (jump over it), sweep, spit (`shot`, a shot of the combat part), touch. `effect` [name, seconds] goes to `combat.afflict`. Every attack shows itself `wind` seconds before; nothing bites through walls; at most two strike at the same player at once.
- **Fair**: nothing here ever changes a block. Nothing hunts players in the tutorial, in a craft, in creative mode, near crash sites (72 blocks), in towns and other lived-in places, on claimed land, or in the first seconds after joining, travelling or an accident. Hunters don't walk onto such land. Lamps keep night and cave creatures from appearing. The first hour is gentler. `/enemies off|calm|normal|fierce` is for the whole server and is saved; `/summon <creature> [count]` and `/calm` are for admins.
- **The real ones** come from `design/tools/creatures.py` (never edit `animals.creatures.json` by hand): 48 lines with where they live, how they fight and what they leave, and the seven things they leave (`items.creatures.json`, pictures in `creatures_art.py`). `--selftest creatures` fails when one lives in a landscape that does not exist, hits too hard (6, huge 7), gives no warning, is worth more than 2.4 health a second or has too many triangles (700, huge 4,000).
- **Looks**: `colors` [main, second, what glows, teeth or trousers], `glare` colour of glowing eyes. `body`: shade, caster, bug, scorpion, croc, bat, leviathan, kraken, serpent (`client/monster_shapes.gd`), zombie and skeleton with `wear` rags, bloom, suit, frost, char, crystal (`client/undead_shapes.gd`), or an animal's body with `like` panther, brute, golem, hound. Moves: `client/monster_moves.gd`. All in one picture without starting a game: `-- --windowed --selftest creatures --sheet file.png --only zombie,kraken`. `client/part_creatures.gd` shows warnings, sounds and the bar of a huge one. Wild places of each landscape for films: `--headless -- --selftest creatures --find earth`.
- **A group leaves room to breathe**: at most two strike at the same player, and after a blow nothing wild starts another for a second (`pace`).
- **Messages** to everybody within 90 blocks: `beast_mood` [id, mood, peer], `beast_does` [id, attack, seconds of warning], `beast_goes` [id, from, to, seconds, height, attack] (empty places: a charge straight on), `beast_lands` [id, attack], `beast_gone` [id], `boss` [id, kind, health, full].


### Clothes, wardrobes and shops
Rules both sides share: `scripts/wear.gd`. Goods and prices: `data/wardrobe.json` (lists in the order of `client/look.gd`, 0 = not sold). Test: `game/tools/test_wardrobe.sh`.
- **The server's picture counts.** The creator is open once, before a player starts. After that `dress()` refuses every picture a game sends, and only the server paints a new one, from the pieces a player puts on. Species, gender, hair, face and skin never change there. A barber will need its own request.
- **A piece** is `[slot, number, colours...]`. What a player owns is saved in `mine(p).own`; the first time it is what they wear. A picture painted by hand is kept in `mine(p).base`: its head stays, its clothes come back when they are put on again.
- **Where one changes**: any block with `"dress": true` (it keeps its slots) and the wardrobes beside the counters of the station's shops. Only wardrobes: mirrors are decoration. **Where one buys**: within 6 blocks of a seller in `shops` of `station.json`; `shop(kind)` on the client's part opens the screen, kind is `clothes` or `accessories`.
- **A new piece of clothing**: at the end of its list in `look.gd`, its shape in `figure.gd`, its price in `wardrobe.json`, and in `Look.SHOP_ONLY` if nobody starts with it.

### Farming, trees and things on the ground
Rules both sides share: `scripts/farm.gd`. Data: `design/tools/farm.py` (pictures: `farm_art.py`), run before `build_data.py`. Test: `game/tools/test_farm.sh`. Admins make everything planted near them grow one step with `/grow [blocks]`.
- **Plants that grow**: `grows_to` and `grow_minutes` on the block; `bed` = only on farmland; `use: "pick"` with `again` = picked by hand, and what stays. `form: "crop"` or `"bush"` draws it as rows or as a full bush. A sapling has `tree: {kind, log, leaves}`.
- **Nature or built?** `world.natural(x, y, z)` is true for blocks the land made and for trees grown from saplings (`add_grown`, saved as things of the kind `tree`). Only natural logs fall, and only natural leaves fade. A log is a block with the pattern `log` whose name ends in `_log`.
- **A whole tree falls** when what holds it up is cut. Every log is checked on its own with `allowed()` and `can_build()`, and `broken()` of the other parts is called for each.
- **Things on the ground** (`server/part_drops.gd`): `s.spill(p, item, count, wear)` puts what doesn't fit into a bag at the player's feet; `s.give()` does so by itself. Breaking never makes any. Limits: 48 in a column, 4000 in all, 10 minutes. Vehicles and bound items never lie on the ground.
- **An animal's look** (`a.look` on the server, the eighth value in `herds`): 1 shorn, 2 eating, 4 young.

### Gear for the back and big tools

Rules both sides share: `scripts/gear.gd`. Items: `data/items.gear.json`. Test: `tools/test_gear.sh`, `--selftest gear`.

- **The back** is slot 38 and there is only one: tank, parachute, glider and jetpack share it. An item for it has `"slot": "back"` and `"gear"`: `chute` (one is gone each time it opens), `glider` (its wear counts seconds in the air) or `jet`. Space in the air opens it, no extra key. `p.aloft` on the client and `p.gear` on the server say what is open, `""` for nothing.
- **Big tools** are ordinary tools with `"area"`: `face` (3 by 3), `tunnel` (two high) or `trunk` (a whole natural trunk at that height; stacked logs go one by one). `"tools"` names more kinds of blocks a tool is made for. Sneaking breaks one block. They take 45% of the time the blocks need one by one, and wear once for each.
- **Fuel**: an item with `"tank": {cell: amount}` stays when it is empty and takes the next cell from the bag. Ask `Gear.working(slot)`, not the item, what a tool can do right now.
- **Rights**: `act_break` asks `may_break` for every single block, so claims and protected places hold for big tools without extra code. New rules belong into `may_break` or a part's `allow`.
- **Several blocks at once**: put the changes inside `s.together(b, func(): ...)`. Everybody then gets one message instead of one for each block.
- **Wind**: a client part may answer `wind(at: Vector3) -> Vector3` (blocks a second). It carries gliders and parachutes, for updrafts or a storm.
- **How people look in the air**: `anim` 9 glider, 10 parachute, 11 jetpack. The server allows the speed of a glider only while one is open.
- **Falls**: water poured in the last moment saves the legs, as long as the server lets the water stay.

### People of the station
- **Where everybody is**: `game/tools/station/aliens.py` plans one 15-minute round for each person (`data/station_aliens.map`). `AlienRound.go(view.time)` works out place, direction and activity; nothing goes over the network. Run the planner again after walls or furniture of the station changed (40 seconds); `--selftest aliens` fails when somebody would walk through a wall.
- **Who they are and what they say**: `data/aliens.json`, written by hand. `people` are the regulars (`spot`: kind of place, hall, compass degrees and distance from the middle, activity). `does`: `trade` opens the Exchange, `clothes` and `accessories` call `shop(kind)` of the client part `wardrobe` if it is there, `way` shows places, `dance` makes everybody cheer. `hail` are the hellos by job, `bubble` what is said by itself.
- **How they move**: `client/alien_moves.gd`, one line in `LIST` and one branch in `_pose()` for each move, played by the engine as shared animations. Things to hold: `client/alien_props.gd`. `-- --windowed --selftest aliens --sheet file.png [--only sit]` draws them.
- **How many are drawn**: `CROWD` in `client/part_aliens.gd`, 14 on Low to 64 on Ultra. People further than 20 blocks (Low 11) take turns, every second frame.
- **Talks**: `aliens_talk` [person, on] stops somebody for everybody (`aliens_busy`); they catch up with their round afterwards. Whom a player has met is saved in the server part's `mine(p).met`.

### Living towns
27 towns on Earth, Oruna, Mirel, Ashka and Luna have a market square and people with a day of their own. Owner: `trade`. They are the same kind of people as the station's (section above): same moves, talks and hooks.
- **From a list to people**: `design/places/living.py` says for each town which shops, how many people and what wood. `game/tools/folk/stalls.py` finds room for the square and writes `design/places/market.json`; `design/places/build.py` builds it into the place; `game/tools/folk/plan.py` plans everybody's day around real walls, stairs and doors into `data/folk/<town>.map` and `data/towns.json`. Never edit those three by hand. After changing a town: these four in that order, then `--selftest towns`, which walks through everybody's whole day and fails on a wall, a gap or a jump.
- **What they say and wear**: `data/folk.json`, by hand. What they buy and sell: `data/trade.json`, a shop for each job.
- **Where everybody is** follows from the clock and the sun of that place: they open in the morning, eat, meet friends, go home at night. Nothing goes over the network. Both sides know one crowd for each place with people: `where` is `"station"` or the town's id.
- **Town at a place**: `Towns.at(b, x, z, more)`, all of them: `Towns.all()`.
- **Somebody for a quest**: on the server `s.part("aliens").who(id)` gives `{"id", "name", "title", "job", "where", "b", "pos", "awake"}` as of now, `.near(p, id)` whether the player stands before them. Ids are `"<town>/<job>"`, such as `earth_riviera_town/baker`; every town has a `/guide`. Of the people without a shop only the guide has a fixed id.
- **When players build there**: whoever's stall or way is built up stays at home, nobody walks through walls.
- Cost: planned days are read when a player comes near a town, and only one crowd at a time is drawn (`CROWD`, 14 on Low to 64).

### Shops, prices and services
One system for everybody who sells, buys or does something for money: station people, town people, the black market, the hangar. Owner: `trade`. Rules shared by both sides: `scripts/trade.gd`. Data: `data/trade.json`, and `data/trade.<part>.json` for shops of other parts (`<part>` is a name of `Data.PARTS`; no code needed).
- **A shop**: `{"id", "name", "sells": [...], "daily": {"pick": 2, "from": [...]}, "buys": [...], "purse": 200, "does": ["repair"]}`. A thing for sale is `"bread"` (price worked out), `["bread", 12]` (fixed price), `["ruby", 2]` with a number below 5 (two a day for each player) or `["item", 900, 1]` (price and how many a day). `daily` picks some of its list anew each day, for everybody the same. `buys` takes ids and `#groups`, or `["item", price]`.
- **What things are worth** comes from the recipes and the raw values in `values`; never write prices of things that can be crafted. A shop asks 1.35 times that and pays 0.78 times. Worlds and towns make some kinds dearer (`worlds`, `sorts`), and whoever brings a lot of one thing gets less for each; that calms down in about 25 minutes. Each town pays a player at most 350 credits a day in all, a single shop outside towns 200. `-- --selftest trade` fails when buying, crafting and selling again would earn money.
- **Open one** on the server: `s.part("trade").open(p, "shop id", [body, x, y, z], "name of the keeper", "town id or empty")`. The player has to stay within 9 blocks. A regular of `aliens.json` gets `"does": "shop", "shop": "<id>"` and nothing else is needed. Admins try one with `/shop <id> [town]`.
- **Services** are the tabs of the shop screen: list the name in `does` and describe it in `services` (`{"name", "text"}`). The client part whose `service(stand, what) -> bool` returns true opens its own screen (back to the counter: `c.part("trade").show_shop()`). It sends `Net.act("trade_serve", [what, [arguments]])`, the server asks every part `serve(p, stand, what, args) -> bool`; there the player is known to stand at a shop that offers it. Take the money with `s.part("trade").charge(p, cost, "why")`, and stop when it says false.
- **Money** moves only through `s.pay`. Shops use the side `"town"`, which never runs dry. Every deal says `s.did(p, "sell" or "buy", item, n)`.
- **Cheaper for friends**: a server part with `standing(p, "trader") -> 0..1` lowers what shops ask by up to a tenth.
- **Talk**: `ask(who) -> [[text, Callable, stands out]]` of a client part adds lines to what a player can say to somebody (what the Callable returns is said by them), `over(who) -> "!"` puts a sign above their head. `who`: `{"id", "name", "title", "job", "where", "b", "pos"}`.
- The Exchange on Meridian (`rules.json`: `sell_prices`, `buy_prices`, 600 credits a day) stays the place for what every world has.
- Test: `tools/test_trade.sh` (port 24641).

### The black market and bounties
- **The hall** lies hidden under the station's ring, feet at 90, reached by the stair in the market. Built by `game/tools/station/black.py`; `station.json` has `"black": {"hall": [x0, y0, z0, x1, y1, z1], "boards": [[x, y, z, yaw], ...], "way_in": [x, y, z]}`. Its people have the job `shady` in `aliens.json`: looks under `looks.shady` (`trim` is a dye worn where others have gold), shining eyes under `eyes.shady`. Its dealers are shops in `data/trade.bounty.json`.
- **A bounty** (`server/part_bounty.gd`, `client/part_bounty.gd`, all numbers in `data/bounty.json`, `"on": false` closes the board): somebody at the board pays 1,000 to 10,000 credits for 10, 15 or 20 minutes. The target and everybody online get a card; up to 5 may hunt and 3 may guard, with J, K and L or at the board. For that time hunters and the target may hurt each other, and hunters and guards, although nobody switched fighting on: `versus()` says 1. Nobody else is touched, and never on the station.
- **Against harassment**: a target has an hour of rest afterwards and at most 3 hunts a day. Nobody is hunted in their first hour of play, in the tutorial, in creative mode, or after 3 minutes without moving. The same payer can't pick the same target again for 24 hours, and pays for 3 a day at most. The first minute nobody can be hurt, hunters see only where the target was once a minute, whoever goes down keeps everything and is safe from the rest of the hunt. Who paid is told to nobody; it is in the server's history.
- **Against hiding**: the clock stands still on the station (after 45 minutes there the hunt is called off) and while the target is away, and runs at half speed on the target's own land.
- **Against farming**: whatever happens, less comes out than went in. The hunter gets 80%, a survivor 50% and their guards 10% together, the payer gets 50% back when it is called off and 80% when the target stays away for a day. Friends and people of the target's nation can't hunt, the payer can't either. The best hunters count the same pair once a day.
- **Money** waits in `pot:bounty:<target>`. Done: `s.did(p, "bounty_placed" | "bounty_hunter" | "bounty_guard" | "bounty_caught" | "bounty_survived", target)`.
- **Cost**: nothing runs without a hunt but one look per player and second; a hunt sends each of its players a line when something changes, and hunters one a minute. The hall draws 91 to 132 times and 296,000 to 368,000 triangles on High, only while somebody is down there.
- Tests: `--selftest bounty` (every rule, with a clock of its own), `tools/test_bounty.sh` (three players, port 24651).

## 7. Item cards, fighting and the map
- Item card (`client/item_info.gd`, `item_card.gd`): it reads the item's data, nothing is written twice. Fields it knows: `info` (one sentence; or a line in `data/info.json`), `type`, `damage`, `attack_speed` (full hits a second), `tool`, `tier`, `speed`, `durability`, `armor`, `food`, `heal`, `fuel`, `breath_seconds`, and of blocks `tool`, `tier`, `light`, `grow_minutes`. Anything else: `"stats": [{"icon": "water", "text": "Holds one bucket"}]`, icons are the names in `client/glyph.gd`. Any control gets the card with `set_meta("item", id)`. `--selftest ui` fails for an item that says nothing about itself.
- Eating: the right button is held for `Game.MEAL` seconds, then the client sends `eat`; `server/part_eat.gd` checks hunger and that nobody eats faster than that. Whoever wants the player to eat calls `c.player.start_meal()`. The moments of the bites and the crumbs are in `client/meal.gd`. The value after the arm swings in a player's state is true while they eat, so others see it (`Avatar.eating`). Test: `game/tools/test_eat.sh`, two games driven by `game/tools/films/eat_*.txt` with a real mouse button.
- Third person with a weapon in the hand (`Game.is_weapon`): the camera moves over the right shoulder (`_walk_camera`, `shoulder` is 0 to 1) and the crosshair shows. `_aim_at` finds what is under the crosshair from the camera and aims there from the eyes, so reach and the server's checks stay the same.
- How ready a hit is: `Game.charge(item, seconds since the last hit)` is 0 to 1, `Game.hit_damage(item, charge)` the damage. The server works both out itself; the client only draws the marker (`client/part_combat.gd`).
- `home` {b, pos}: where the player wakes up, sent on joining and when it changes. Shown on the map.
- Map (`client/map_view.gd`, `shaders/map.gdshader`): signs come from `_marks()`. Ground close up only from squares in `disc`, places only from `seen`. The 3D world is not drawn while it is open.

### Fighting: harm, shots and effects (`server/part_combat.gd`, `server/shots.gd`)
Every loss of health of a player goes through `s.hurt`, everything that flies through `shoot`. Nobody else checks who may hurt whom, draws a shot of their own or works out a burst. Rules both sides share: `scripts/arms.gd`. What flies and what it does: `data/combat.json` (a new kind of shot is a line there). Test: `game/tools/test_combat.sh`. Admins try a shot with `/shoot <kind>`.
- **Harm to a player**: `s.hurt(p, damage, why, by := {}) -> String`. It returns `"hit"`, `"blocked"`, `"parried"`, `"dodged"`, `"broken"` (through a shield) or `""` (nothing happened). Without `by` nothing stops it but armor (falling, hunger, air).
- **`by`** says who and how: `{"player": id}` or `{"beast": number, "name": "Wolf"}` or `{"foe": Callable(player) -> bool, "name": "turret"}` (machines: they harm only players for whom `foe` says yes). To let shields and dodging work, add `"way"`: `"melee"`, `"shot"` or `"blast"`, and `"pos"`: `[x, y, z]` where it came from. `"breaks"`: how hard it is on a guard, 1 is normal, 2.5 is a hammer. A creature that hits: `s.hurt(p, 3, "animal", {"beast": id, "name": "wolf", "way": "melee", "pos": [a.x, a.y, a.z]})`; when it hears `"parried"` it should be dazed. `"push"` (blocks a second) throws the player back.
- **Harm to a creature**: `s.part("creatures").harm(...)`. Blows, shots and bursts of combat call it.
- **Shoot**: `s.part("combat").shoot(b, from, v, what, by, more := {}) -> int`. `from` is `[x, y, z]`, `v` a Vector3 in blocks a second, `what` a kind of `data/combat.json`. There are `arrow`, `bolt`, `gloom_orb`, `venom`, `ember`, `water_jet`, `turret_bolt`, `ship_bolt`, `space_bolt` and more. `"hit"` in `by` or `more` replaces the kind's own damage. `b` is -1 in space, then positions are those of space. It returns 0 when too much is in the air (200 on the server, 40 around one place). With `{"beast": ...}` in `by` only players are hit.
- **Things in the way** (ships, asteroids, turrets, barriers): your part has `in_way(b, from, dir, far, shot)`, which returns `{"dist", "what"}` or `{}`, and `shot_hit(what, shot, at)`, where `shot.hit` is the damage and `shot.by` who it was. `in_way` is asked 20 times a second for each shot, so look at the distance first. Blocks stop shots by themselves, plants and water don't.
- **Bursts**: `s.part("combat").boom_at(b, pos, r, damage, what, by)`, `what` is `fire`, `plasma`, `pulse` or `smoke`. Blocks stay whole. Every part hears it in `boom()`: a `pulse` should stop machines for 5 seconds.
- **Effects**: `s.part("combat").afflict(b, target, effect, seconds, by)` with `burn`, `poison`, `slow`, `stun`, `jam` (blasters and shields don't work) or `wet` (puts out fire). `target` is the player's dictionary or a creature's number. After a stun nobody can be stunned again for 2.5 seconds. Poison never kills.
- **Smoke**: `s.part("combat").hidden(b, from, to)` is true when a cloud is between the two. Ask it before a creature or turret aims.
- **Who may hurt whom**: your part has `versus(p, q)`. 0: no opinion. 1: p may hurt q, such as with a bounty. -1: never. 2 and -2 are only for matches and win over everything. One -1 beats a 1. When nobody has an opinion, both must have switched fighting on, and neither stands on claimed land or in the station. It is asked for splash and fire too. `s.part("combat").foes(p, q)` is the answer.
- **Less damage**: `soften(p, n, why, by) -> float` in your part, after shield and armor.
- **Losing**: `downed(p, by, why) -> bool` is asked first; true means that you take care of it (a match), the player stands there with full health. Otherwise every part hears `felled(p, by, why)` while the player is still where it happened, then they wake up elsewhere and nobody can hurt them for 5 seconds. `by` is whoever hurt them within the last 10 seconds, also when they fell. The winner did `s.did(p, "beat", id of the loser)`.
- **In a fight?** `s.part("combat").fighting(p)`: gave or took a blow within 10 seconds.
- **To the one who hits**: `struck` [animal number, or minus the player's peer, damage, health left, full health, was it a full hit, what happened, was it the head]. To everybody near: `shot` [number, kind, body, from, speed, peer, count], `shot_turn` [number, from, speed], `shot_end` [number, where, 0 nothing 1 block 2 body 3 shield, normal], `boom` [body, where, radius, what, seconds], `clash` [peer, what happened]. The last number of a player's state holds the bits of `Arms` (guard, aim, burning, stunned ...) and their move.
- **What it costs**: a shot is two messages, to players within 120 blocks. Nothing runs when nothing flies.

### Ships that fight, upgrades and paint (`scripts/refit.gd`, `server/part_space.gd`, `client/part_space.gd`)
- All numbers are in `data/space.json`: what hulls and shields hold, the blaster, the steps a shipyard builds in, and the paints. `Refit.vehicle(ship)` is `Ships.spec` with the ship's upgrades counted in; use it wherever a real ship (a dictionary with `item` and `fit`) is at hand.
- A ship's `fit` is `{"guns", "engines", "shield", "hold": 0 to 3, "paint": id}`, saved with the ship. While the ship is packed it waits in the owner's `more.space.kept`.
- Shots are ordinary shots of section 7 (`ship_bolt` in the air, `space_bolt` in space). Whoever wants to hurt a ship: `s.part("space").harm(ship, n, by)`. It answers with the message `space_hull` `[ship id, hull share, shield share, 0 hit / 1 shield / 2 beaten]`. A beaten ship is never lost: the people aboard wake up at home and it waits where ships wait.
- A shop offers the shipyard with `"does": ["refit", "paint"]`. The ship has to stand within 500 blocks.
- Models: `client/curves.gd` (`Curved`, smooth shapes on top of `Hull`), `client/ship_shapes.gd` (the three ships of players), `client/traffic_ships.gd`. `Vehicle.dress(light, mark)` repaints a copy, `Vehicle.guns(item)` says where shots leave.

## 8. Controls, hints and controllers
**The key of the keyboard is the name of a control.** Code asks for keys, texts name keys, and one table says which button of a controller does the same. A press of the button arrives in the game as that key, so a feature has nothing else to do. `client/controls.gd` has all of it. Tests: `--selftest controls`, `game/tools/test_pad.sh`.
- **A new control** is a row in `data/controls.json`, or in `data/controls.<part>.json` of your part: `{"when": "foot", "key": "X", "pad": "b", "name": "Dodge"}`. `when` is `foot`, `ship`, `drive`, `menu` or `film`, one row for each where it works. `name` is what the page "Controls" and the ring say. The test fails when a key has no row or a button would do two things.
- **`pad`** goes by place: `a` low, `b` right, `x` left, `y` top, `lb rb lt rt`, `l3 r3` (stick pressed), `left right down`, `start back`, `ls_up ...`. All of them are taken on foot. So use:
  - `"wheel"` for what isn't needed in a hurry: it goes into the ring that opens with the D-pad up. A screen from `screens()` with a key gets there without a row.
  - `"asked": true` for a key that only counts at times: its button works while `[key:J]` stands somewhere on the screen, and then does nothing else. Answers, "hold to climb out", a machine one stands at.
  - `"none"` for what only a keyboard needs. `"sticky": true`: a short press keeps it down until the next.
- **In code**: `p.down(KEY_W)` in the game, `Controls.down(KEY_SHIFT)` in screens; both are 0 to 1, a stick or trigger can be half way. Never `Input.is_physical_key_pressed`, `Input.mouse_mode` or `get_local_mouse_position` in new code: use `Controls.down`, `c.mouse_free(v)`, `Controls.mouse(control)`, `Controls.pointed(viewport)`, `Controls.pointing()`. `Controls.pad` says whether a controller is in use, `Controls.rumble(0.6)` shakes it (nothing happens without one).
- **In texts**: `[key:F]` is drawn as the key or the button in use and changes by itself. `[pad:rs]` is shown only with a controller, `[kb:E]` only without. `Controls.plain(t)` for places that can't draw. The name of a key or button never stands in a text as a word.
- **Screens** work by themselves: the D-pad and left stick jump between buttons, slots, sliders and fields, fields open letters. Give a control that isn't a button but can be clicked `set_meta("pad", true)`. Helps, all metas: `first` (chosen when it opens), `last` (never chosen by itself, such as Close), `turn` = `func(by)` for pages (LB and RB), `back` = `func()` instead of Esc. For more, a method `pad_sticks(left, right, dt) -> bool` (true: the left stick was used here), and `pad_help()` for the line at the bottom. Nothing may need hovering without a click or a long way with the mouse.
- **Films and tests**: `pad a`, `pad rt down`, `stick ls 0 -1 0.8`, `choose Settings` (the button with that text).
- **Split screen** is the game twice, side by side (`client/split.gd`, started by the launcher with `--split 1|2 --split-link port,port --share 2`). Each half has its own account and hears only the controller that was chosen for it, so features have nothing to do, with three rules: a file of the player's settings goes through `Split.store("name.cfg")`, never straight to `user://`. Ask `Controls.down` and the events of `Controls`, never `Input.get_joy_*`, which hears both controllers. Nothing may pause or go quiet only because the window isn't the one with the keyboard. Test: `game/tools/test_split.sh`.

## 9. What it costs
- **The cost meter** (`scripts/meter.gd`) is always on and weighs every part by itself: `step`, `slow`, `did` and its requests on the server, `step` in the game. Admins type `/cost` (it shows the last ten seconds), `--cost 10` prints it every ten seconds, for the game too. Weigh something of your own with `var t := Meter.now()` before and `Meter.add("part x: turrets", t)` after.
- **`tools/test_speed.sh [players] [seconds]`** starts a server and 40 players with real connections who walk, dig, build, fight, craft and talk, and compares with `tools/speed_limits.json`. It belongs to `test_all.sh`. A part without a line of its own may use 10 ms in each second.
- **Make the 40 players use your part**: `scripts/bots/bot_<part>.gd` with `static func begin(b: BotCrowd.Bot)` and `static func busy(b: BotCrowd.Bot, n: int)` (twice a second). `b.act(kind, values)` sends a request, `b.cmd("give ...")` an admin command. A part that nobody uses in the test is not tested.
- **Who is near?** Never loop over all players or creatures: `s.nearby.people(b, pos, r)` gives players, `s.nearby.beasts(b, pos, r)` numbers for `s.beasts[b]`, sorted by squares of 32 blocks. They may be a few blocks too far, so check your own distance. Whoever puts somebody elsewhere at once calls `s.nearby.moved()`.
- Changing blocks: `s.set_block()` for one, for several the world first and then `s.send_blocks(b, list)` once.
- **Two games on one computer**: `--share 2` goes to both games (and the game passes it to the server it starts). `Quality.share()` says how many there are.
- Limits for drawing, people, shots and everything else: `LIMITS.md` in the toolchain folder.

## 10. Group games: lobbies, rounds, spectators, results
One system for everything that is played in rounds: card games, races, arenas. Server: `server/part_games.gd` (the hub) and `server/round.gd` (one game from lobby to results). Client: `client/part_games.gd`, `client/games_menu.gd` (screen on [B]) and `client/game_view.gd`. Test: `--selftest games`, `game/tools/test_games.sh`.

A new game is one entry and two files, nothing else is edited:
1. `data/games.<part>.json` (or `games.json`): `{"games": [{id, name, tag, color, icon, text, how: [lines], min, max, fill, where, watch, late, bots, options, stakes, split, reward}]}`. `where`: "table" (on a screen, people stay where they are) or "stage" (they are taken somewhere). `fill`: places filled by the crew at the start. `late`: whoever loses the connection keeps the place for 90 seconds. `options`: `[{id, name, list: [[value, label]], use: index of the usual one}]`. `stakes`: bets that can be chosen, `split`: how the pot is shared by place, `[0.6, 0.3, 0.1]`. `reward`: `{play, win}` credits, halved without other people and capped by `daily`.
2. `server/round_<id>.gd`, `extends Round`. Write what is listed there under "for each game": `ready_up` (countdown starts: build, lend, place people), `begin`, `tick` (five times a second), `act(seat, what, a)`, `facts(p)` (all one player may know, sent at the start, to watchers and after coming back: never put secrets of others in it), `gone`, `back`, `watch`, `finished`, `over`. End it with `finish([{id, place, note}])`. Bets, rewards, results, `s.did(p, "play" or "win", id)` and the next lobby follow by themselves.
3. `client/game_<id>.gd`, `extends GameView`: `setup`, `news(k, d)` for what the server says with `tell()` and `say()`, `table()` for a game on a screen, `key`, `marks`, `done`.

Belongings. Never touch `p.inv` of somebody in a game: `lend(p, {b, pos, yaw, inv: [[item, count]], worn: {place: item}, fly, creative, unseen})` keeps what they own and where they were, saved in the same moment, and gives them something else. It comes back by itself: at the end, when they leave, when the connection breaks, after a sudden stop of the server. `p.lent` is the id of the game while it lasts. Whatever such a player asks for (`place`, `break`, `craft`, chests, trade...) is refused unless the round's `allows(p, kind, a)` says yes. `leave()` of the hub is always possible.

Bets lie in one pot for each player, `pot:game:<round>:<player>`, and go back when the server stops in the middle.

Hooks in `server/part.gd` that came with it: `loaded(p)` (a player was read from the save, before anything else looks at them), `stops(p, kind, a) -> bool` (this request must not happen now), `tied(p) -> String` (why nobody may move this player now, "" when they are free). Anything that teleports people on somebody's wish, or starts a fight with them, asks `tied` of all parts first. `s.unseen[peer]`: nobody is told where this player is.

Fighting inside a game: `versus`, `soften` and `downed` of the hub ask the round, so arenas set their own rules there and people in different games can never hurt each other.

Speed: nothing runs while nobody plays. A game sends events and plans, not places: whatever moves on a path is worked out from the server's clock on both sides.

## 11. Land, nations and who may do what where (owned by the nations thread)
One system answers "may this player do this here": `s.access` (`scripts/access.gd`). Chests, doors, turrets, shops, bounties and vehicles ask it and never look at roles, visas or friends themselves. Rules: `server/nations.gd`. Land: `scripts/plots.gd`. Tests: `game/tools/test_land.sh` (three players, a sudden stop, a save from before plots) and `--selftest land`.

### Land
- Land is counted in **plots of 64 x 64**, on the grid of the discovery squares: plot number `(x >> 6) * 65536 + (z >> 6)`, x wrapped (`Plots.num(b, x, z)`). A holder is `"n:<nation id>"` or `"p:<player id>"`.
- **A person** holds one plot of their own, with or without a nation. **A nation** holds up to 61 plots for each member (500 x 500 blocks each), touching each other, only where the claimer has been; the first 4 are free, each further one costs `plot_cost` from the treasury. A member hands their plot to the nation with one click and may then take a new one elsewhere. Numbers: `rules.json` (`plot_size`, `nation_plots_per_member`, `nation_free_plots`, `plot_cost`).
- Protected places, crash sites and the station can never be held: `Places.no_claim()` decides that, asked for each quarter of a plot.
- **Saved** as things of the kind `land`, one for each holder: `{world id: PackedInt32Array of plot numbers}`; the settings of a person's plot as kind `plot`. **Old saves**: claims of 32 x 32 (kind `claim`, `"world:cx:cz"`) grow into the plot around them at the first start. Where two holders share such a plot, or a protected place is in the way, everybody keeps exactly their quarters; those stay in `claim` and in `Plots.odd`, and become a whole plot as soon as one holder is left. `--check` counts `land` in quarters, so an update can prove that nobody lost any.
- **What a game knows**: only land in squares its player has discovered, plus their own and their nation's. Nothing about land is broadcast. `welcome.land` is `{"land": {world: {holder: plot numbers}}, "odd": [[world, plot, [4 holders]]], "homes": {player id: plot settings}}`; later `land` [world, {holder or "" for free: plot numbers}, homes] (world -1: everything again), `land_odd` [world, plot, quarters, homes], `plot` [player id, settings]. The game keeps it in `c.land` (a `Plots`) and `c.homes`; `c.holder(o)` is the nation or the plot settings behind a holder, `c.land.rev` goes up with every change.

### Asking (server)
| Question | Call |
|---|---|
| May they place or break here, open boxes, use doors and switches, be here? | `s.access.may(p, "build" \| "open" \| "use" \| "enter", b, x, z) -> bool`. Says nothing to the player. Free land allows everything |
| May they look into this chest, furnace, hold? | `s.access.may_open(p, b, x, y, z)`: the land, and the lock of the box if it has one |
| How does the holder see them? | `s.access.standing(p, b, x, z)`: `Access.HOSTILE`, `STRANGER`, `GUEST`, `ALLY`, `MEMBER`, `OFFICER`, `OWNER` (in this order; on free land everybody is `OWNER`) |
| Should a turret, detector or alarm react? | `s.access.threat(p, b, x, z)`: 0 leave them alone, 1 they may not be here (warn, report), 2 an enemy of the holder, or somebody without leave on land with active defense |
| Somebody attacked people or things on this land | `s.access.provoke(p, b, x, z, seconds := 120)`: the holder sees them as an enemy for that long |
| A thing that belongs to a person (pad, stall, turret, locked chest): does its owner let them at it? | `s.access.trusts(owner id, p, "me" \| "friends" \| "nation")` |
| Are two people on the same side (same person, friends, one nation)? | `s.access.together(id a, id b)` |
| Whose land is this? | `s.access.holder(b, x, z)` -> `""`, `"n:<id>"` or `"p:<id>"`; `s.nations.nation_at(b, x, z)` -> nation id or `""`; `s.nations.claimed(b, x, z)`; `s.access.title(holder)` -> "Auria", "Ben's land" |
| Which nation is a player in? | `p.nation`, or `s.nations.nation_of_id(player id)` for somebody who is away |

- **Blocks** keep going through `s.may_place()` and `s.may_break()`: they add the rules of places, crash sites and the station and call `may(p, "build", ...)`. An admin in creative mode may do everything.
- **What a standing means.** On a nation's land: leader `OWNER`, officers, citizens `MEMBER`; recognised diplomats and people of an allied nation `ALLY`; holders of a valid visa and people of a friendly nation `GUEST`; under an embargo visas rest; people the nation banned are `HOSTILE`. On a person's plot: the owner, the people they trust (or all their friends, if they say so) `ALLY`, people they shut out `HOSTILE`. Everybody else is a `STRANGER`. **Walking onto somebody's land makes nobody an enemy.**
- **What an action needs** is the holder's choice (`perm` in the nation or in the plot settings). Unless decided otherwise: build and open need `MEMBER` on a nation's land and `ALLY` on a person's plot, use needs nothing. `enter` follows the border: 0 open, 1 watched, 2 visa needed (`GUEST`), 3 restricted (`ALLY`). `armed` switches active defense on: only then `threat()` answers 2 for people who merely lack leave.
- **In every game** the same rules are static: `Access.rank(holder, record, player id, their nation, is a friend, unix time)`, `Access.need(holder, record, what)`, `Access.danger(standing, record, holder)`, `Access.label(holder, record)`. Use them for hints; the server decides.
- **Cost**: `may()` is two or three lookups, 2.8 microseconds with 97,600 plots of 40 nations (`--selftest land` measures it). Call it freely, but not for every block of a blast: ask once per plot.

### Chests with a lock
- A block with `"lock"` (`me`, `friends`, `nation`, `key`) and `"box"` is a locked chest: `chest_private`, `chest_friends`, `chest_nation` (54 slots), `chest_keyed`. Whoever places it is its owner. The box carries `lock`, `owner`, `by` (name), for nation chests `nation` and `nation_name`, for key chests `number`.
- **A lock counts before the land**: whoever the lock knows may open the chest anywhere, and nobody else, not even the leader of the land. `s.access.may_open()` asks the lock first, `Access.lock_says(box)` is the sentence for the player. Ask `may_open()` before anything reads from or puts into a box (pipes, thieves, quests).
- **Taking one away**: an empty one like any block. A full one only its owner, a nation chest its officers; or, when its owner has no right to build on that land any more, whoever runs the land (`s.access.may_take(p, b, x, y, z)`, asked by `s.may_break()`). An explosion or a tool that breaks many blocks must go through `may_break()` too.
- **Keys**: the first `chest_key` comes with the chest, more are cut from a `blank_key` with the act `home_key` by somebody who can open it. Whoever holds the key in the bag may open it, so keys can be given, sold or stolen.

### Nations
- `s.nations.all[id]`, sent whole to every game (`c.nations`): `name`, `tag`, `color` (always `Look.DYES[emblem.a]`), `emblem` `{"shape", "a", "b"}`, `gov`, `leader`, `members` `{player id: {"name", "role"}}` (roles `citizen`, `officer`, `leader`), `treasury`, `tax` (percent, 0 to `tax_max_percent`: what the nation takes from trade on its land; shops pay it to `"nation:<id>"`), `laws`, `relations` `{nation id: "neutral" | "friendly" | "allied" | "embargo"}`, `join` (`invite`, `ask`, `open`), `asks` and `invited` `{player id: name}`, `visas` `{player id: {"name", "until" (unix seconds, 0 for ever), "by"}}`, `envoys` and `banned` `{player id: name}`, `perm`, `border`, `armed`. Nations from before 0.8 lack the newer fields: read them with `.get()`.
- **Requests** are `Net.act("nation", [word, ...])`: `create` name tag government shape a b; `plot`, `unplot`, `give` (one's own plot; `plot` and `claim` take plot coordinates x z, or x z x2 z2 for a block of plots, or nothing for where one stands); `claim`, `unclaim`; `invite` name, `ask` nation, `join`, `decline`, `accept` and `refuse` player id, `leave`, `role` player id role or `remove`; `deposit`, `withdraw`, `laws`, `relation`; `set` with `join`, `border`, `armed`, `tax`, `gov`, `emblem` shape a b, `perm` what level; `visa` name days, `envoy`, `ban` and their `un...` with a player id; for one's own plot `trust`, `pban`, `untrust`, `punban`, `pset` (`friends`, `border`, `armed`). The answer comes as the message `land_says`: it shows on the open nation screen, otherwise as a tip. What officers and citizens may do (`claim`, `invite`, `visa`, `spend`) is in `perm` too, as the lowest role.
- **The emblem** is painted by `Crest.paint(image, rect, shape, a, b)` (`scripts/crest.gd`), colours are indices of `Look.DYES`, shapes `Crest.SHAPES`, `Crest.NONE` (255) for nobody. `Crest.tex_of(nation)` is a ready picture. Everybody's card carries `nation` (the id, `""` for none) beside `tag`. When emblem or members change, the server part `wardrobe` hears `dress_nation(nation id)` if it has that function.
- **What counts for quests**: `s.did(p, "found", nation id)`, `"join"`, `"claim"` with `plot` or `nation` and the number of plots.

## 12. Professions: offices, shifts, borrowed vehicles (owned by the taxi thread)
One system for work: a player signs on at an office of Meridian, borrows a vehicle, does one trip after the other, and brings it back. The taxi is the first profession. Rules both sides share: `scripts/jobs.gd`; the server decides in `server/part_jobs.gd`; screens in `client/part_jobs.gd`. `data/jobs.json` has the offices and the numbers all professions share, `"on": false` takes the offices out of the world.

### A new profession is a file
- `data/jobs/<id>.json`, found by itself. Anything that brings somebody or something from one place to another needs no code (`--jobstest` proves it with a made-up post service). It has `ranks` (`at`: points, `scope`: how far, `pay`: factor), `vehicles` (`item`, `rank`, `seats`), `pay`, `people` (who asks: `to` kinds of places, `pay`, `hurry`, `bonus`, `seats`, `load` `"person"` or `"parcel"`, `text` with `{to}`), `events` and `regulars`.
- **How far**: `Jobs.scope(world, world)` is `"local"`, `"near"` (worlds close together) or `"far"`. The station counts as Earth's.
- **Events on the way**: a question of the passenger with two or three `answers`. An answer may have `pay` (part of the fare), `comfort`, `clock` (seconds more), `hurry` + `pay` (less time, more bonus), `turn` (another destination of the event's `to`), `call` (a distress call from `calls`), `item`, `rep`. Or a `hazard` (`rocks` in space, `storm` in real bad weather) that lasts `seconds`. At most one on a ride, none on the first.
- **Vehicles** are items with `vehicle.kind` `"ship"`, `cargo` 0 and `"bound": true`, plus a line in `Ships.SPEC`. They can't be crafted, bought or found.
- **Offices**: `place` is a town, the office finds level ground at its edge when the first player comes near; the station's has a fixed `at`.

### What others need to know
- A borrowed vehicle is an ordinary ship with `"lent": "jobs"`, `owner` is the driver. No weapons, no hold, no upgrades, no packing; nobody else gets in but a player who called it. It is gone when the shift ends. Skip `lent` ships when you list what a player owns.
- **The player's own ship is never touched.** `p.ship` points to the taxi during a shift (so G calls the taxi) and to their own ship again afterwards.
- `s.part("jobs").on(p)`: on a shift? `tied(p)` says so too, so nobody is taken into a match in the middle of one.
- **Leaving the game** pauses a shift: they come back into the taxi, with the passenger. After 30 minutes away the shift ends by itself, and they come back at a safe place with their own ship.
- **Money**: `s.pay("globe", ...)`, in full for 700 credits a day (`day`), then half. A player who calls a taxi (`jobs_hail`) puts the fare into `pot:ride:<id>`; it goes to the driver on arrival and back when nobody comes, somebody leaves or it is called off.
- Every finished ride says `s.did(p, "deliver", "<profession>")`, a new shift `s.did(p, "shift", "<profession>")`.
- **Messages to the client**: `jobs` (points, shift and trip, after every change), `jobs_office` (open the counter), `jobs_ask` (the request behind the card), `jobs_paid`, `jobs_done`, `jobs_no` (why not). From it: `jobs_start` office, profession, vehicle; `jobs_end` office or `""`, and true to be brought back to the first office; `jobs_drop`; `jobs_bump` how hard; `jobs_hail` place or `"station"`; `jobs_unhail`.
- Cost: only players on a shift cost anything, about 2 ms for each second with forty of them. Tests: `tools/test_jobs.sh` (port 24721).
