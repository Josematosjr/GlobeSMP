# Built places of Oruna and the moons
Numbers are from Jose's catalogue. Its "Goldilocks" is our Oruna, "Nyxar" our Ashka, "Thalos" our Mirel. Our own names and stories are used; the catalogue gives the kind of place.

## Who built what
- **The Domewrights** (Oruna, Ashka, Mirel, a door on Luna): long gone. They never built a corner: circles, rings, shells and spirals of violet stone, crimson shell and lumite light. Oruna was home, on Ashka they fired the shells of their domes.
- **The Namers**: the first settlers. They named the worlds, built Meridian and left. On Oruna sun-baked frontier towns, on Luna the tidy white Quiet Works, on Ashka the smiths of the Black Works, on Mirel the Listeners, who came because the ice sings.

## Done (wave 1)
| World | Place | Kind |
|---|---|---|
| Oruna | The Silent Gate, The Broken Crown, The Sunken City | ruins of the Domewrights, one under the sea |
| Oruna | First Landing | town |
| Oruna | Violet Deep | open mine with tunnels |
| Luna | Tranquility Base | settlement |
| Luna | First Steps | the first landing from Earth, at its real position |
| Luna | Helion Field | industry |
| Luna | The Unlit Door | dig with a hall far below |
| Ashka | The Foundry | industrial town |
| Ashka | The Dome Kiln | ruin |
| Ashka | Deepcore | drill and shaft |
| Mirel | Bluehaven | village |
| Mirel | The Listening Horns | monument |
| Mirel | The Quiet Dome | station under the ice |
| Mirel | The Frozen Ship | wreck |

## Done (wave 2)
| World | Place | Kind |
|---|---|---|
| Oruna | The Silent Colossus, The Sky Chambers, The Lost Library | ruins of the Domewrights: a seated giant, rooms in the air, a library wound into the ground |
| Oruna | Amber Harbor | harbor town with a lighthouse |
| Oruna | The Glasshouses | farm |
| Luna | The Quiet Dish | telescope on the far side |
| Luna | Underlight | street under the ground |
| Luna | The Boneyard | ship graveyard |
| Luna | Last Light | mirror mast and ice store at the south pole |
| Ashka | Pillar Town | town on stone columns |
| Ashka | The Sulfur Pans, The Breathing House | industry |
| Ashka | The Procession | nine melting statues, no loot |
| Mirel | The Warm Hollow | bath town in a cave |
| Mirel | Aurora House | observatory |
| Mirel | The Drowned Choir | ruin in a frozen lake |
| Mirel | Halfway Hut | a hut with flags, no loot |

## Done (wave 3)
| World | Place | Kind |
|---|---|---|
| Oruna | The Long Spiral | ruin of the Domewrights: a shell with a path up the outside |
| Oruna | The Bottle Kilns | glassworks |
| Luna | The Long Throw | magnetic track that threw cargo into the sky |
| Luna | The Small Garden | memorial, no loot |
| Ashka | Last Stop | railway terminal |
| Ashka | The Bell | research bell over a lake of fire |
| Mirel | The Blue Cut | ice quarry |
| Mirel | The Rib Hall | hall inside the ribs of a giant animal |

## Left
More from the catalogue parts Oruna C, D and the built part of E, Luna B, C and D, Ashka B and C, Mirel B and C: small outposts and roadside ruins, more undersea and underground sites, research stations, relay towers. No people yet, so towns are empty.

## How to work here
- `_oruna_old.py`, `_oruna_new.py`, `_luna.py`, `_ashka.py`, `_mirel.py` hold the drawings, `_draw.py` the drawing tools, `_fit.py` puts a drawing into the shared format of `../kit.py`.
- `_oruna_old2.py`, `_oruna_new2.py`, `_luna2.py`, `_ashka2.py`, `_mirel2.py` hold the second wave, `_oruna3.py`, `_luna3.py`, `_ashka3.py`, `_mirel3.py` the third.
- `_fit.py` fills small holes nobody could climb out of and cuts stairs out of larger pits while baking. `game/tools/walk_places.sh <ids>` checks the same on the finished land.
- After a release, a place that moves needs a new id. Saves remember places by id and only look for player builds under places they have not met.
- When the land changes, look at pictures too: a place can be reachable and still stand in a pit.
- `oruna.py`, `luna.py`, `ashka.py`, `mirel.py` say where each place stands, its story and its chests. Only add chests at the end of a list.
- `python3 design/places/build.py worlds [oruna ...]` bakes, `python3 design/places/worlds/_walk.py [id ...]` checks that a player can reach every chest and leave again without breaking a block. Nobody can dig or build inside a place, so being stuck there would be final.
