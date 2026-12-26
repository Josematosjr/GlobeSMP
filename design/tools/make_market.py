#!/usr/bin/env python3
"""Writes the market collection: blocks.trade.json, items.trade.json and recipes.trade.json in game/project/data.

Awnings, counters, signs, crates and the tools of the trades. Towns are furnished with them (design/places/market.py) and
players craft or buy the same pieces for their own shops. Shapes: game/project/scripts/client/models_trade.gd, the words used
here: game/project/scripts/pieces.gd. Ids are in people's saves: never rename or remove one."""
import json, pathlib

DATA = pathlib.Path(__file__).resolve().parents[2] / "game/project/data"
RIGHT, LEFT, FRONT, BACK = 1, 2, 16, 32
blocks, items, recipes = [], [], []


def piece(id, name, info, recipe, *, boxes, color, tool="axe", hard=0.8, count=1, solid=True, group=None, stats=(), **more):
    b = {"id": id, "name": name, "shape": "model", "solid": solid, "transparent": True, "light": 0, "color": color, "hardness": hard, "tool": tool, "tier": 0,
         "drops": [{"item": id, "count": 1, "chance": 1.0}], "piece": True, "set": "market", "model": id, "boxes": boxes, **more}
    blocks.append(b)
    it = {"id": id, "info": info, "type": "Furniture"}
    if stats: it["stats"] = [{"icon": i, "text": t} for i, t in stats]
    if group: it["family"] = group
    items.append(it)
    need = [{"item": w, "count": int(n)} for n, w in (q.split() for q in recipe.split(","))]
    r = {"id": "trade_" + id, "in": need, "out": {"item": id, "count": count}, "station": "crafting_table", "time": 0}
    if group: r["family"] = group
    recipes.append(r)


COLOURS = [("wool", "white", "White", "#e6e2da"), ("light_grey_wool", "light_grey", "Light Grey", "#a9adb5"), ("grey_wool", "grey", "Grey", "#5c606c"), ("black_wool", "black", "Black", "#2b2c36"),
           ("brown_wool", "brown", "Brown", "#7a5136"), ("red_wool", "red", "Red", "#b8403c"), ("orange_wool", "orange", "Orange", "#de7a30"), ("yellow_wool", "yellow", "Yellow", "#e6b942"),
           ("lime_wool", "lime", "Lime", "#8cc04a"), ("green_wool", "green", "Green", "#4d8449"), ("cyan_wool", "cyan", "Cyan", "#36949c"), ("light_blue_wool", "light_blue", "Light Blue", "#77b4de"),
           ("blue_wool", "blue", "Blue", "#365fa6"), ("purple_wool", "purple", "Purple", "#74509e"), ("magenta_wool", "magenta", "Magenta", "#b84f9c"), ("pink_wool", "pink", "Pink", "#e294ae")]
for wool, c, name, col in COLOURS:
    piece(c + "_awning", name + " Awning", "Striped cloth against sun and rain. Awnings side by side become one, with a hem at the edge and posts at the corners.", f"1 {wool},1 wool,1 stick", count=4,
          boxes=[[0, 11, 0, 16, 13, 16]], model="awning", join="awning", tints=[col], color=col, tool=None, hard=0.2, group="awning")

piece("market_counter", "Market Counter", "Counters side by side become one long counter. Your goods go on top.", "3 #planks,1 stick", count=2, boxes=[[0, 0, 1, 16, 14.8, 15]], turns=4, join="counter", color="#8a5a34")
piece("trade_counter", "Trade Counter", "Your own shop. Put goods on it, name your price, say what you buy. It works while you are away.", "4 #planks,1 #wool,1 gold_ingot", boxes=[[0, 0, 1, 16, 14.8, 15]], turns=4, use="stall", color="#8a5a34",
      stats=[("box", "12 goods, 6 wishes")])
piece("anvil", "Anvil", "Heavy, loud, and it never moves again.", "5 iron_ingot", boxes=[[3, 0, 4, 13, 5, 12], [0.6, 9, 4, 15.4, 14.6, 12], [5, 5, 5, 11, 9, 11]], turns=4, color="#565c68", tool="pickaxe", hard=2.0)
piece("grindstone", "Grindstone", "For blades that lost their edge.", "2 #stones,2 #planks", boxes=[[2, 0, 1, 14, 14, 15]], turns=4, color="#8e8a94", tool="pickaxe")
piece("barber_chair", "Barber Chair", "Leans back as far as you dare. Sit down with a right click.", "3 iron_ingot,2 leather,1 #wool", boxes=[[2, 0, 2, 14, 9, 14], [2, 9, 1, 14, 21, 4]], turns=4, use="seat", seat=[[8, 9.6, 9]], hint="Sit down", color="#a8433c", tool="pickaxe", stats=[("seat", "Seats 1")])
piece("barber_pole", "Barber Pole", "Red, white and blue: somebody here owns scissors.", "2 iron_ingot,1 glass,1 #dyes", boxes=[[5, 0, 5, 11, 16, 11]], light=6, color="#e6e2da", tool="pickaxe",
      cells=[{}, {"at": [0, 1, 0], "model": "", "light": 8, "boxes": [[5, 0, 5, 11, 8, 11]]}], stats=[("light", "Light 8"), ("box", "2 blocks high")])
piece("tailor_dummy", "Dress Form", "Holds still while you pin the hem.", "2 #wool,2 stick", boxes=[[4, 0, 4, 12, 16, 12]], turns=4, color="#d3b98c", tool=None, hard=0.3,
      cells=[{}, {"at": [0, 1, 0], "model": "", "solid": False, "boxes": [[4, 0, 4, 12, 8, 12]]}])
piece("cloth_shelf", "Shelf of Cloth", "Rolls of cloth in every colour. Two blocks high.", "4 #planks,3 #wool", boxes=[[0, 0, 0, 16, 16, 9]], turns=4, color="#8a5a34", cells=[{}, {"at": [0, 1, 0], "model": "", "boxes": [[0, 0, 0, 16, 14, 9]]}])
piece("keg", "Keg", "Good for forty mugs, or one long evening.", "4 #planks,1 iron_ingot", boxes=[[1, 0, 0.6, 15, 15, 15.4]], turns=4, color="#9a6a3c")
piece("tool_rack", "Tool Rack", "Everything has its nail.", "3 #planks,1 iron_ingot", boxes=[[0, 1, 0, 16, 15, 3]], turns=4, wall=True, solid=False, color="#7b5234", tool=None, hard=0.2)

for id, name, info, what, col in [
        ("fruit", "Crate of Fruit", "Apples on top, the good ones below.", "2 apple", "#b8403c"), ("bread", "Basket of Bread", "Still warm.", "2 bread", "#c98f4a"), ("fish", "Crate of Fish", "On ice, looking surprised.", "2 raw_fish", "#77b4de"),
        ("greens", "Crate of Vegetables", "Carrots, cabbages and one potato that thinks it is a carrot.", "2 carrot", "#8cc04a"), ("cloth", "Basket of Cloth", "Six colours, folded.", "2 #wool", "#74509e"), ("ore", "Crate of Ore", "Heavier than it looks.", "2 raw_iron", "#8e8a94"),
        ("gems", "Tray of Stones", "Please don't lick them.", "2 quartz", "#8fe0ff"), ("parts", "Crate of Parts", "Wires, coils and a spring that jumps.", "1 wiring", "#36949c"), ("flowers", "Bucket of Flowers", "Cut this morning.", "2 #flowers", "#e294ae"), ("books", "Crate of Books", "All of them read at least once.", "2 book", "#3f6ea8")]:
    piece("goods_" + id, name, info, f"1 #planks,{what}", boxes=[[1, 0, 2, 15, 9, 14]], turns=4, color=col, tool=None, hard=0.2, solid=False, group="goods")

for id, name, info in [("bread", "Baker", "bread"), ("mug", "Tavern", "a mug"), ("anvil", "Smith", "a hammer"), ("needle", "Tailor", "needle and thread"), ("scissors", "Barber", "scissors"), ("fish", "Fisher", "a fish"),
                       ("saw", "Carpenter", "a saw"), ("apple", "Grocer", "an apple"), ("gem", "Jeweller", "a cut stone"), ("book", "Curios", "a book"), ("gear", "Workshop", "a gear"), ("pick", "Assay Office", "a pickaxe"), ("coin", "Shop", "a credit")]:
    piece("sign_" + id, name + " Sign", f"A hanging sign with {info}. Fits on a wall or on a post.", "2 #planks,1 iron_ingot", boxes=[[7, 0, 0, 9, 16, 16]], turns=4, wall=True, solid=False, color="#9a6a3c", tool=None, hard=0.2, group="sign")

for kind, rows in (("blocks", blocks), ("items", items), ("recipes", recipes)):
    ids = [r["id"] for r in rows]
    assert len(ids) == len(set(ids))
    (DATA / f"{kind}.trade.json").write_text('{"%s": [\n%s\n]}\n' % (kind, ",\n".join(json.dumps(r, separators=(",", ":")) for r in rows)))
print(len(blocks), "pieces")
