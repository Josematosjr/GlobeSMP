# Loot chests and protected ground
Owner: "Add loot chests for every player". Places themselves: PLACES.md and LAND.md; this page builds on their record and adds only what is below.
Code: `scripts/places.gd` (lookup, used by client and server), `server/loot.gd`, `data/loot.json`, `data/blocks.loot.json`.

## Chests: `chests: [{x, y, z, piece, table, grade}]` in the place's record
| `grade` | Block the generator puts there | Use | How many |
|---|---|---|---|
| `crate` | `loot_crate` | everyday supplies | small spots 1 or 2, towns up to 6 |
| `chest` (when left out) | `loot_chest` | good finds, a little hidden | 1 to 3 in a place worth visiting |
| `vault` | `loot_vault` | the best, at the end of the way | at most 1, only in major places |

`table`: `ruin_common` `city` `settlement` `farm` `ancient` `industrial` `science` `military` `shipwreck` `undersea` `wild`. The loot suits the world by itself (bread on Earth, sunbread on Oruna).

- A player's opened chests are saved as `<place id>:<number in the list>`. So after launch only **add at the end** of the list, never reorder; to retire a chest leave the entry and set `"gone": true`.
- Leave air on at least one side where a player can stand. Not every ruin needs a chest.
- Never build `loot_*_open` (that is how an opened one looks to the player who opened it) or the normal `chest` (does nothing there). `crafting_table`, `bed` and `furnace` in a place work for everyone.

## Protected ground
- Built places: the circle `r`. So keep `r` to what is built plus about 8 blocks.
- Natural wonders (`design/data/places.json`): only the inner 64 blocks, however large the region is, so there is land left to claim.
- Optional `"protect": 120` sets another radius, `"protect": 0` protects nothing.

Inside: no claiming (a 32x32 plot may not even touch it). Everybody may build, also in what stands there, and nobody may break what belongs to the place:
- Room to build is what was open when the land was made: air, water and wild plants (`Places.open`). Walls, ground, furniture, doors, torches, furnaces and the crops of a village are the place's own, in every state, so a door that somebody opened is still the place's door.
- What people put there anybody may take away again, because nobody owns the land. The plant or the water that was there before comes back (`gone()` in `server.gd`), so a place always returns to how it was made.
- Nothing solid right beside a loot chest or in front of a door of the place. No poured water, no hoe, no vehicle pads.
- Trees planted there grow around what stands there, and fall whole.

Land claimed before a place was added stays its owner's. Loot chests can't be broken by anyone, only by admins in creative mode.

## For code
- `Places.at(body, x, z)`: the protected place there, or `{}`.
- `Places.no_claim(body, x, z)`: why the plot at this spot can't be claimed, or `""`. It knows the station, crash sites and places. Every claiming system asks this and nothing else.
- Discovery messages and the map are not done here (worlds thread).
- `--selftest loot` checks the tables; with places present it also checks that every chest exists, is reachable and stands on protected ground.
- `may_place(p, x, y, z, id)` and `may_break(p, x, y, z, id)` in `server.gd`: every feature that puts down or takes away blocks for a player asks these, then `gone()` to take one away.

## Tests
- `tools/test_build.sh`: two players build in a real ruin, with a server that dies without warning. At the end the ruin must look as it was made.
- `tools/test_loot.sh`: four players at the same chests, a server that dies without warning, and the checks above. About 30 seconds.
- `/loot reset [player]` (admins) fills every chest again for one player. `/setblock ~2 ~0 ~0 loot_chest` puts one anywhere.
- What chests hold is in `project/data/loot.json`. Only the server reads it, so it can be changed without an update for players.
