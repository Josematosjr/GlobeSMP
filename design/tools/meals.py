#!/usr/bin/env python3
"""Writes what one cooks and shares: blocks, items, recipes and prices in game/project/data/*.meals.json.

A dish is ONE thing with servings. In the bag its wear is the number of servings left, on the table it is a block with
a state for every number of servings, so it is saved, sent and protected like everything people build. Shapes are drawn
in game/project/scripts/client/models_meals.gd, the rules are in scripts/server/part_meals.gd and CONTRACTS.md section 6.
Ids and state names are in people's saves: never rename one, never lower the servings of a dish.
After this: make_items.py --part meals (pictures of the ingredients), then --selftest meals.
"""
import json, pathlib

DATA = pathlib.Path(__file__).resolve().parents[2] / "game/project/data"
blocks, items, recipes = [], [], []


def need(text):
    return [{"item": w, "count": int(n)} for n, w in (q.split() for q in text.split(","))]


def dish(id, name, info, servings, food, seconds, recipe, color, box, turns=4, station="stove"):
    """food: how much one serving restores. seconds: how long it stands on the stove."""
    b = {"id": id, "name": name, "shape": "model", "solid": False, "transparent": True, "light": 0, "color": color, "hardness": 0.1, "tool": None, "tier": 0,
         "drops": [{"item": id, "count": 1, "chance": 1.0}], "piece": True, "model": f"{id}@{servings}", "boxes": [box], "servings": servings, "left": servings,
         "use": "dish", "hint": "Take a serving",
         "states": [{"name": f"left{n}", "model": f"{id}@{n}", "left": n} for n in range(servings - 1, 0, -1)] + [{"name": "plate", "model": f"{id}@0", "left": 0, "admin": True}]}
    if turns > 1:
        b["turns"] = turns
    blocks.append(b)
    items.append({"id": id, "info": info, "type": "Meal to share", "icon": "food", "stack": 1, "durability": servings, "serving": food,
                  "stats": [{"icon": "people", "text": f"{servings} servings"}, {"icon": "food", "text": f"Each restores {food} food"}]})
    recipes.append({"id": "meals_" + id, "in": need(recipe), "out": {"item": id, "count": 1}, "station": station, "time": seconds})


# --- the dishes: a few that everybody knows, made of what fields, pastures, forests and seas already give
dish("sandwiches", "Sandwich Platter", "Quick to make, no stove needed. Set it on a table and share it.", 4, 6, 0, "2 bread,1 cheese,1 tomato,1 #cooked_meats", "#d9a860", [2, 0, 3, 14, 5, 13], station="crafting_table")
dish("pancakes", "Pancake Stack", "Breakfast for four, with maple syrup.", 4, 6, 6, "2 dough,1 milk,1 maple_syrup", "#d9964a", [2.5, 0, 2.5, 13.5, 6, 13.5], turns=1)
dish("pizza", "Pizza", "Eight slices. Better with friends.", 8, 5, 8, "2 dough,2 tomato,1 cheese,1 #mushrooms", "#d8703a", [0.6, 0, 0.6, 15.4, 2.6, 15.4], turns=1)
dish("lasagna", "Lasagna", "Baked in layers. One dish feeds the whole table.", 6, 7, 10, "2 dough,2 cheese,2 tomato,1 #meats", "#c8452f", [1, 0, 2.6, 15, 4.6, 13.4])
dish("stew_pot", "Big Pot of Stew", "Four deep bowls from one pot.", 4, 8, 10, "2 #meats,2 potato,2 carrot,1 #mushrooms", "#a5602f", [2, 0, 2, 14, 8, 14])
dish("fish_platter", "Fish Platter", "Baked fish on greens, for a table by the sea.", 4, 7, 8, "4 #fishes,1 dried_kelp,1 salt_block", "#d98f5a", [1, 0, 2.4, 15, 3.6, 13.6])
dish("roast_dinner", "Roast Dinner", "A proper feast: roast, potatoes and carrots.", 6, 9, 14, "4 #meats,3 potato,3 carrot,1 salt_block", "#9a5128", [0.6, 0, 2.6, 15.4, 7, 13.4])
dish("berry_cake", "Berry Cake", "For birthdays and moving in. Eight slices.", 8, 4, 10, "3 dough,2 milk,6 berries", "#f0b9c0", [1.6, 0, 1.6, 14.4, 8.6, 14.4], turns=1)
dish("star_tart", "Star Fruit Tart", "What people on Oruna bake for guests.", 6, 5, 8, "2 dough,1 milk,3 star_fruit", "#f2c23c", [1.6, 0, 1.6, 14.4, 3.4, 14.4], turns=1)

# --- a place at the table. Its other state is the plate people hold while they eat
blocks.append({"id": "table_setting", "name": "Table Setting", "shape": "model", "solid": False, "transparent": True, "light": 0, "color": "#eceae4", "hardness": 0.1, "tool": None, "tier": 0,
               "drops": [{"item": "table_setting", "count": 1, "chance": 1.0}], "piece": True, "model": "table_setting", "boxes": [[1, 0, 5, 15, 1, 15]], "turns": 4,
               "states": [{"name": "plate", "model": "meal_plate", "admin": True}, {"name": "fork", "model": "meal_fork", "admin": True}, {"name": "pot", "model": "meal_pot", "admin": True}]})
items.append({"id": "table_setting", "info": "Plate, fork, knife and a cup. Put one in front of every chair.", "type": "Furniture"})
recipes.append({"id": "meals_table_setting", "in": need("1 clay_brick,1 iron_ingot"), "out": {"item": "table_setting", "count": 4}, "station": "crafting_table", "time": 0})

# --- three new ingredients
for id, name, color, info in (
        ("milk", "Milk", "#f6f3ea", "Use a bucket on a cow or a goat. You keep the bucket."),
        ("cheese", "Cheese", "#f2bf45", "Milk that was heated in a stove or a furnace."),
        ("dough", "Dough", "#ecd7a6", "Flour and water. The start of every pizza, cake and lasagna.")):
    items.append({"id": id, "name": name, "color": color, "icon": "food", "stack": 99, "info": info, "type": "Ingredient"})
recipes.append({"id": "meals_cheese", "in": need("1 milk"), "out": {"item": "cheese", "count": 1}, "station": "furnace", "time": 5})
recipes.append({"id": "meals_dough", "in": need("2 #grains"), "out": {"item": "dough", "count": 1}, "station": "hand", "time": 0})

# --- groups that dishes ask for. A new kind of meat or fish only needs the group to work in every dish
for g, ids in {"meats": ["raw_meat"], "fishes": ["raw_fish"], "cooked_meats": ["cooked_meat"], "cooked_fishes": ["cooked_fish"], "mushrooms": ["red_mushroom", "brown_mushroom"], "grains": ["wheat", "sungrain"]}.items():
    items += [{"id": i, "groups": [g]} for i in ids]

for key, rows in (("blocks", blocks), ("items", items), ("recipes", recipes)):
    ids = [r["id"] for r in rows]
    assert len(ids) == len(set(ids)), ids
    (DATA / f"{key}.meals.json").write_text('{"%s": [\n%s\n]}\n' % (key, ",\n".join(json.dumps(r, separators=(",", ":")) for r in rows)))
(DATA / "trade.meals.json").write_text(json.dumps({"values": {"milk": 4}}) + "\n")
print(len(blocks), "blocks,", len(items), "items,", len(recipes), "recipes")
