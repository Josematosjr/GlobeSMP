#!/bin/bash
# Makes everything of Aeris again after a change in design/tools/aeris.py or aeris_art.py: data, pictures of blocks and items, and puts them into the game.
cd "$(dirname "$0")/../.."
python3 design/tools/aeris.py && python3 design/tools/make_textures.py | tail -1 && python3 design/tools/make_items.py | tail -1 && python3 game/tools/import_design.py design game/project | tail -1
