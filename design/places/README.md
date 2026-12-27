# Built places
Every ruin, town and landmark is drawn here in Python and baked into small block files that the terrain generator stamps into the land.

- `kit.py`: canvas, shapes, ageing, trees, baker, preview
- `blocks.py`: building blocks made for these places
- `earth/*.py`, `worlds/*.py`: the places, one file each or small groups. `python3 design/places/build.py earth` bakes them (add names to bake only some)
- `check.py`: overlaps, crash sites, unknown blocks, sizes
- `LIST.md`: what is done and what is left

The data format is described in PLACES.md, copied below from the project folder.

Owner: "Build Earth's landmarks and towns". Users: that thread and "Build places on Oruna and the moons". Loot chests, protection, the map and update safety read the results.
Code: `game/native/src/places.h` (one Builder for every world), `design/places/kit.py` (drawing tools and baker), `design/places/<world>/*.py` (one file per place or small group).

## The idea
A place is drawn in Python as boxes of blocks, baked to a small file, and stamped into the land by the terrain generator. No C++ per place, no maths at run time that could differ between computers. The land code reserves and levels the ground (LAND.md); the place writes its blocks last.

## Baked result
- `game/project/data/places/<id>.place`: gzip. `GPL1`, then per piece: `w*d` column lengths (uint16, x runs fastest, then z), then all runs as two byte arrays: lengths, palette numbers. Runs go from the bottom of the piece up and cover up to its height.
- `design/data/places.earth.json` / `places.worlds.json`, copied to `game/project/data/`: `{"version":1,"places":[...]}`, everything needed without opening the block file.

| Field | Meaning |
|---|---|
| `id, name, planet, x, z, r, kind, text` | as in `places.json` of the natural wonders. `r` is also the no-claim radius |
| `file, turn` | block file (default `id`), quarter turns 0 to 3. Several places may share a file |
| `palette` | block ids. Number 0 is always "keep" (leave the land as it is), 1 is always "air" (carve, dry under water too) |
| `pads` | `[{dx,dz,radius,edge,y,flags}]` handed to `add_pad`; made automatically from the footprint if you give none |
| `pieces` | `[{name,dx,dz,w,h,d,sit,y,base,ax,az}]`: smallest corner relative to the centre, size, how it sits |
| `chests` | `[{x,y,z,table,piece}]`, y counted from the bottom of that piece |
| `lights` | 0 dark ruin to 3 bright town, for the night side seen from space |
| `spawn` | optional `[dx,dz]`, a good spot to look at the place from |

`sit`:
- `ground`: on the land at the anchor (`ax, az`, default the middle), never under water
- `floor`: on the land or sea floor at the anchor
- `sea`: layer 0 is the first block above the water surface (97 on Earth)
- `fixed`: `y` is the world height of layer 0
- a piece name: same height as that piece, so linked parts stay level

`y` is added in every case (for `ground` and `floor`, 0 means layer 0 replaces the surface block, 1 stands on it).
`base`: a block id. Under every solid block in layer 0 it fills down to the first solid ground, at most 48 blocks.

## In the game
`GlobeWorld.places()` gives an array with the index entry number, final height of every piece and world positions of chests. When a save meets a place for the first time, `server/place_guard.gd` looks for changed or claimed ground and ships within 64 blocks of its edge; such a place stays switched off in that world (`Data.places_off`, told to every player on joining). Distant terrain shows places too: height and colour, and real shapes with gaps for bridges and arches.

## Rules
- Limits: 900 x 900 per piece, world height 255 (about 140 above plains), 250 palette entries per place.
- Keep 160 blocks from crash sites. `design/places/check.py` checks this, overlaps between places, and unknown block ids.
- `game/tools/walk_places.sh [id ...]` walks and swims to every chest on the finished land. Every chest has to be reachable without breaking or placing a block.
- Ids are forever. After launch, changing a place is a terrain change (update safety keeps old land around player builds).
- Every place gets its own drawing. Shared helpers draw parts (walls, arches, windows), never a whole building twice: pass a random seed and vary size, plan, damage and materials.

## Furniture
`piece.put(x, y, z, "red_bed", back="n")` places a bed, chair, door, lamp or real stair with all its parts; `back` is the side its back stands against, `on=True` opens or lights it.
`piece.homely("oak")` as the last line of a town furnishes the houses that are already drawn: beds from pairs of wool, open doors, hanging lamps, tables, rugs and pieces along the walls.

## Small buildings with people
Offices, salons and restaurants use `House` in `house.py`, which holds what they share: the place, who stands and sits where, and turning the finished house to its town. The drawing itself is never shared. After baking: `game/tools/folk/houses.py`, then `offices.py` (CONTRACTS.md, "Houses where people are served").
