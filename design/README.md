# Globe design content

The game's planets, blocks, items, recipes, animals, tutorial, rules, intro and lore. Formats are in `CONTRACTS.md`.

Do not edit the JSON or map images by hand. They are generated:

- `tools/build_data.py design/data` writes every JSON file except `maps.json` and `crash_sites.json`. Edit its tables to change content.
- `tools/make_maps.py <land-10m.json> design` writes the maps, `maps.json` and `crash_sites.json` (about 2 minutes, needs numpy, pillow and scipy). The coastline file comes from the npm package `world-atlas` (Natural Earth, public domain). Run it before `build_data.py`. It keeps the crash sites where they are.
- `tools/make_textures.py` paints every block face, `tools/make_items.py` shapes the items. See `CONTRACTS.md` section 3.
- `tools/check_data.py design` checks ids, tool tiers, map colours, that both starting planets can finish the tutorial and build the first ship, and that the Exchange has no money loops.

After launch, changing maps, biomes or ores moves terrain under players' buildings.
