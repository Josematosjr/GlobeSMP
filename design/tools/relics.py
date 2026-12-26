#!/usr/bin/env python3
"""Keepsakes of the forgotten peoples: one kind for each people, always in the chest of their ruins (hidden.py).
Usage: relics.py     writes game/project/data/items.world.json and trade.world.json. Then make_items.py --part world (pictures: world_art.py)."""
import json, os
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "game/project/data")
RELICS = {   # people: id, name, colour, what it is
    "The Ribwrights": ("keystone", "Signed Keystone", "#b8a09a", "The last stone of an arch, with a thumbprint in it."),
    "The Lamplighters": ("pocket_lamp", "Pocket Lamp", "#5a6478", "Small enough to take along when you go to look for somebody."),
    "The Beekeepers": ("honey_spoon", "Honey Spoon", "#a87444", "Still sticky. Good honey never gives up."),
    "The Sun Court": ("noon_dial", "Noon Dial", "#e0b04a", "It shows one hour, the important one."),
    "The River Mothers": ("jade_fish", "Jade Fish", "#4fae84", "Whoever held it was allowed to speak."),
    "The Snow Wardens": ("tally_board", "Traveller Tally", "#7a5a44", "One notch in, one notch out. They match."),
    "The Ash Singers": ("tuning_fork", "Mountain Fork", "#8a8fa0", "Strike it, and something far below hums back."),
    "The Shore Folk": ("sorted_shell", "Best Shell", "#f0a88c", "First in its row, on every sill along the coast."),
    "The Long Fleet": ("ship_bell", "Ship's Bell", "#d8a23c", "The ship's name is on it, spelled two ways."),
    "The Ice Whalers": ("cat_medal", "The Cat's Medal", "#e8c04a", "For bravery, and for going back."),
    "The Tin Company": ("golden_apology", "Golden Apology", "#f0b83a", "Stamped: we are sorry, it is not tin."),
    "The Ruby Partners": ("half_shovel", "Half a Shovel", "#9aa0ac", "Each partner kept a half. This is the useful one."),
    "The Undertown": ("summer_clock", "Summer Clock", "#4a78b8", "It has a hand for the hour and a hand for the weather."),
    "The Lanternkin": ("lantern_seed", "Lantern Seed", "#4fd8b8", "Plant it, say the instructions, and be patient."),
    "The Copper Choir": ("flat_chime", "Flat Chime", "#c8743a", "The second pipe is a little low. Forty years of argument."),
    "The Amber Court": ("leaf_law", "Law on a Leaf", "#e89a34", "Law 212: whoever finds this may stay for dinner."),
    "The Dusk Readers": ("lent_book", "Lent Book", "#6a4a9a", "Due back three hundred years ago. No fine."),
    "The Glass Tribe": ("small_lens", "Practice Lens", "#8adcf0", "For writing small words with the sun."),
    "The Cloud Herders": ("cloud_comb", "Cloud Comb", "#d8c8a0", "There is still a bit of cloud in it."),
    "The Ember Smiths": ("perfect_nail", "The Perfect Nail", "#a8b0c0", "Nobody ever dared to hammer it in."),
    "The Salt Folk": ("summer_jar", "Jar of Summer", "#f4cf6a", "Open in case of winter."),
    "The Tide Merchants": ("honest_map", "Honest Map", "#f0e2bc", "Marked in red: we do not know either."),
    "The Quiet City": ("paper_star", "Paper Star", "#f6e27a", "One of the disputed ones."),
    "The Listeners": ("brass_ear", "Brass Ear", "#d0a048", "Hold it up at night, and it is a little less quiet."),
    "The First Flyers": ("page_nine", "Page Nine", "#eef2f8", "So this is where it went."),
    "The Helion Works": ("soup_tin", "Tin of Soup", "#5a94c8", "Low gravity recipe. Open slowly."),
    "The Kiln People": ("wedding_tile", "Wedding Tile", "#b8542c", "Two names, one very careful heart."),
    "The Winter Choir": ("quiet_bell", "Storm Bell", "#8ab4d0", "It only rings when somebody is lost."),
}
if __name__ == "__main__":
    out = [dict(id=i, name=n, color=c, icon="gem", stack=16, groups=["relics"], relic=who, info=f"{t} Made by {who[0].lower() + who[1:]}.") for who, (i, n, c, t) in RELICS.items()]
    open(f"{OUT}/items.world.json", "w").write('{"items": [\n' + ",\n".join("\t" + json.dumps(q, ensure_ascii=False) for q in out) + "\n]}\n")
    open(f"{OUT}/trade.world.json", "w").write('{"values": {"#relics": 40}}\n')   # collectors in towns buy them ("Curios" in trade.json)
    print(len(out), "keepsakes")
