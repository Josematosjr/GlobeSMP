"""The towns where people live: which shops they have and who lives there. Used by game/tools/folk/plan.py.
wood: posts and tables. folk: which peoples, a doubled one is seen more often. suits: nobody goes out without a helmet.
yard: the middle of level ground for ships beside a mechanic, and what its floor, rim and container are made of.
under: the town has a roof of its own, so stalls may stand below it. level: the height of the street the market is on."""
H, A, V, T, S, K = "humanid", "aelari", "vekran", "thoran", "syrith", "kaelor"
TOWNS = {
    "earth_anse_colibri": dict(shops="tavern fisher cook tailor barber grocer", wood="palm", folk=[H, H, H, S, A]),
    "earth_boca_do_sol": dict(shops="tavern fisher grocer carpenter barber cook", wood="palm", folk=[H, H, H, S, V]),
    "earth_blue_shelf_colony": dict(shops="scholar mechanic cook outfitter barber", wood="birch", folk=[H, S, S, A], under=True),
    "earth_canopy_station": dict(shops="scholar farmer cook carpenter outfitter barber", wood="palm", folk=[H, H, A, S]),
    "earth_caravan_town": dict(shops="gems tailor baker grocer smith barber", wood="acacia", folk=[H, H, H, K, T]),
    "earth_last_chance": dict(shops="tavern miner smith barber outfitter gems", wood="oak", folk=[H, H, H, T, K]),
    "earth_laurel_hollow": dict(shops="tavern baker farmer carpenter tailor barber", wood="oak", folk=[H, H, H, A]),
    "earth_little_harrow": dict(shops="tavern baker grocer tailor scholar barber", wood="oak", folk=[H, H, H, V]),
    "earth_maple_court": dict(shops="baker barber grocer mechanic scholar", wood="birch", yard=(-7, 70, "asphalt", "pavement", "container_blue"), folk=[H, H, A, V, S]),
    "earth_mbuyuni": dict(shops="grocer farmer tailor cook gems carpenter barber", wood="acacia", folk=[H, H, H, K]),
    "earth_mountain_village": dict(shops="tavern tailor cook carpenter scholar smith barber", wood="spruce", folk=[H, H, H, A]),
    "earth_north_village": dict(shops="tavern fisher smith tailor baker barber", wood="spruce", folk=[H, H, H, T]),
    "earth_nine_mouths": dict(shops="fisher cook tailor grocer barber gems", wood="bamboo", folk=[H, H, H, S]),
    "earth_qorimarka": dict(shops="farmer tailor gems baker smith barber", wood="redwood", folk=[H, H, H, T]),
    "earth_riviera_town": dict(shops="tavern fisher baker tailor barber grocer scholar smith", wood="cypress", folk=[H, H, H, A, V, S]),
    "earth_ski_town": dict(shops="tavern baker outfitter tailor mechanic barber", wood="spruce", folk=[H, H, H, A, T]),
    "earth_valle_florido": dict(shops="tavern grocer baker barber farmer outfitter", wood="acacia", folk=[H, H, H, K]),
    "oruna_amber_harbor": dict(shops="tavern fisher smith gems tailor carpenter barber", wood="goldleaf", folk=[A, V, S, H, A, V]),
    "oruna_first_landing": dict(yard=(-6, 56, "metal_panel", "hull_panel", "container_yellow"), shops="tavern scholar baker smith tailor grocer mechanic barber", wood="goldleaf", folk=[A, V, T, S, K, H]),
    "oruna_glasshouses": dict(shops="farmer grocer baker cook barber", wood="oak", folk=[A, A, V, H], under=True),
    "mirel_bluehaven": dict(shops="fisher tailor cook scholar smith barber", wood="glowcap", folk=[S, S, A, H], under=True),
    "mirel_rib_hall": dict(shops="tavern outfitter gems tailor barber", wood="glowcap", folk=[S, S, T], under=True),
    "mirel_aurora_house": dict(shops="scholar cook outfitter barber", wood="glowcap", folk=[S, A, H], under=True),
    "ashka_pillar_town": dict(shops="tavern gems smith cook tailor outfitter barber", wood="crimson", folk=[K, K, T, V], under=True),
    "ashka_the_foundry": dict(yard=(-44, -50, "dark_concrete", "metal_panel", "container_red"), shops="smith miner mechanic cook barber", wood="crimson", folk=[K, T, T], under=True),
    "luna_tranquility_base": dict(yard=(-36, -24, "metal_panel", "hull_panel", "container_blue"), shops="mechanic scholar cook outfitter barber", wood="birch", folk=[H, A, V, T], suits=True, under=True),
    "luna_underlight": dict(shops="tavern barber tailor mechanic gems baker", wood="birch", folk=[H, V, T, S], suits=True, under=True, level=69),
}
