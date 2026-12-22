"""What grows, lies and glows in the outer zones. Set-pieces are (kind, x, y to drop from, z, scale, yaw, tilt)."""
N = (None, 3, (1, 1), 1)
DRESS = {
    "kelp": {   # reference: kelp forest, 32 m
        "top": [("kelp_a", 2.6, (.8, 1.12), 1.9), ("kelp_b", 2.2, (.75, 1.1), 1.7), ("kelp_c", 1.6, (.6, 1.1), 1.5), ("weed_a", 1.2, (.7, 1.2), 1.0), ("grass_a", 2, (.8, 1.5), .8), ("moss_b", 1.6, (.9, 1.5), 1.0), ("starfish", 1.1, (.6, 1.0), .9), ("urchin", .9, (.6, 1.0), .8), ("bush_violet", .7, (.4, .8), .9), ("boulder_a", .7, (.6, 1.5), 1.8)],
        "lip": [("moss_a", 2, (.8, 1.5), 1.0), ("moss_b", 3, (.8, 1.4), 1.2)], "wall": [("moss_a", .8, (.6, 1.2), 1.4), ("starfish", .3, (.5, .8), 1.2), (None, 2, (1, 1), 1)]},
    "garden": {  # reference: coral-tree garden, 54 m
        "top": [("tree_red", .8, (.45, .8), 3.4), ("tree_orange", .8, (.45, .85), 3.0), ("tree_rose", .8, (.5, .9), 2.6), ("table_purple_a", .5, (.6, 1.1), 1.7), ("fan_pink_a", .7, (.6, 1.1), 1.5), ("tube_violet", .9, (.7, 1.3), 1.0), ("bush_yellow", 1.4, (.6, 1.1), .9), ("bush_pink", 1.5, (.6, 1.1), .9), ("finger_teal", 1.1, (.6, 1.1), .8), ("stag_magenta_a", .9, (.4, .8), 1.1), ("bush_violet", 1, (.5, .9), .8), (None, .6, (1, 1), 1)],
        "lip": [("moss_a", 2, (.7, 1.3), 1.0), ("moss_b", 1.4, (.7, 1.2), 1.4)], "wall": [("fan_pink_b", .5, (.3, .7), 1.5), ("moss_a", .5, (.6, 1.1), 1.5), (None, 2.4, (1, 1), 1)]},
    "crash": {
        "sand": [("grass_a", 1.6, (.7, 1.3), 1.2), ("boulder_c", .5, (.5, 1.2), 2.2), ("bush_yellow", .6, (.4, .9), 1.7), ("finger_coral", .5, (.5, 1), 1.7), ("weed_b", .6, (.5, 1.0), 1.7), ("starfish", .4, (.5, .9), 1.6), (None, 4, (1, 1), 1)],
        "top": [("bush_pink", 1.2, (.5, 1.0), 1.0), ("stag_purple_a", .8, (.4, .8), 1.2), ("table_purple_b", .5, (.5, .9), 1.6), ("grass_a", 1, (.7, 1.3), 1.0), (None, 1, (1, 1), 1)], "lip": [("moss_a", 1, (.7, 1.2), 1.2)], "wall": [("moss_a", .4, (.6, 1.1), 1.8), (None, 3, (1, 1), 1)]},
    "cavern": {  # reference: limestone cavern, 126 m
        "top": [("cave_stalagmite_a", 1.6, (.4, 1.2), 1.7), ("cave_stalagmite_b", .8, (.4, 1.0), 2.4), ("cave_flowstone", .7, (.5, 1.1), 2.8), ("crystal_amethyst", .16, (.4, .8), 2.6), (None, 3.4, (1, 1), 1)],
        "under": [("cave_stalactite_a", 2.0, (.4, 1.2), 1.2), ("cave_stalactite_b", .9, (.4, 1.0), 1.9), (None, 1.6, (1, 1), 1)], "wall": [(None, 1, (1, 1), 1)], "lip": [("cave_stalagmite_a", .4, (.2, .5), 1.0), (None, 2, (1, 1), 1)]},
    "ruins": {   # reference: sunken ruins, 860 m
        "top": [("ruin_column_broken", .5, (.5, .9), 3.8), ("boulder_b", .9, (.4, 1.1), 1.9), ("moss_b", 1.6, (.9, 1.7), 1.1), ("grass_b", 1.2, (.7, 1.3), .9), ("tube_violet", .3, (.5, .9), 1.6), (None, 2.4, (1, 1), 1)],
        "sand": [("boulder_b", .8, (.5, 1.3), 2.6), ("ruin_column_broken", .25, (.6, .9), 4.5), ("grass_b", 1, (.7, 1.2), 1.5), (None, 5, (1, 1), 1)], "lip": [("moss_a", 3, (.9, 1.8), .8), ("moss_b", 2, (.9, 1.6), 1.0)], "under": [("moss_a", 2.4, (1.0, 2.2), .9), (None, 1.5, (1, 1), 1)], "wall": [("moss_a", .7, (.8, 1.6), 1.6), (None, 2, (1, 1), 1)]},
    "volcano": {  # reference: eruption, 2,340 m
        "top": [("lava_basalt_a", 1.1, (.5, 1.2), 2.4), ("lava_basalt_b", 1.0, (.5, 1.2), 2.4), ("lava_pillow_a", .8, (.6, 1.1), 2.4), ("lava_pillow_b", .8, (.6, 1.1), 2.4), ("tubeworm", .5, (.6, 1.1), 1.8), ("crystal_violet", .35, (.4, .9), 2.6), (None, 2.0, (1, 1), 1)],
        "sand": [("lava_pillow_a", 1.0, (.6, 1.2), 2.2), ("lava_pillow_b", 1.0, (.6, 1.2), 2.2), ("lava_basalt_a", .7, (.5, 1.1), 2.6), ("tubeworm", .5, (.6, 1.2), 2.0), (None, 2.6, (1, 1), 1)], "under": [("crystal_violet", .3, (.3, .7), 2.0), (None, 3, (1, 1), 1)], "wall": [(None, 1, (1, 1), 1)], "lip": [(None, 1, (1, 1), 1)]},
    "midnight": {   # reference: midnight squid, 1,640 m
        "top": [("tube_violet", .5, (.6, 1.3), 1.1), ("lumen_fern_b", .4, (.4, .9), 1.3), ("tree_rose", .16, (.25, .5), 2.4), ("boulder_b", .5, (.4, .9), 2.2), ("crystal_violet", .16, (.4, .7), 3.0), (None, 3.0, (1, 1), 1)],
        "sand": [("tube_violet", .5, (.6, 1.2), 1.6), ("boulder_b", .6, (.4, 1.0), 2.6), (None, 4, (1, 1), 1)], "wall": [("tube_violet", .10, (.4, .7), 2.0), (None, 3, (1, 1), 1)], "lip": [("tube_violet", .6, (.4, .9), 1.4), ("lumen_fern_b", .4, (.3, .7), 1.5), (None, 2, (1, 1), 1)]},
    "fleet": {   # reference: the old whale, 1,280 m
        "top": [("tube_violet", .8, (.6, 1.2), 1.2), ("lumen_fern_b", .3, (.4, .8), 1.5), ("stag_purple_a", .5, (.5, 1.0), 1.7), ("boulder_b", .5, (.4, .9), 2.2), (None, 3.0, (1, 1), 1)],
        "sand": [("boulder_b", .6, (.4, 1.0), 2.6), (None, 4, (1, 1), 1)], "wall": [("tube_violet", .08, (.4, .7), 2.0), (None, 3, (1, 1), 1)], "lip": [("tube_violet", .5, (.4, .9), 1.4), ("stag_purple_a", .3, (.3, .7), 1.6), (None, 2, (1, 1), 1)]},
    "anvil": {   # reference: the great crab, 3,780 m
        "top": [("tubeworm", 1.5, (.5, 1.1), 1.5), ("lava_basalt_a", .5, (.4, .8), 2.6), ("lava_pillow_a", .5, (.4, .8), 2.4), (None, 3.0, (1, 1), 1)],
        "sand": [("tubeworm", 1.0, (.5, 1.0), 1.8), ("lava_pillow_b", .6, (.5, 1.0), 2.4), (None, 3, (1, 1), 1)], "lip": [("tubeworm", .6, (.4, .8), 1.4), (None, 2, (1, 1), 1)], "wall": [(None, 1, (1, 1), 1)]},
    "nave": {    # reference: the lantern jelly, 9,460 m
        "top": [("tube_violet", 1.5, (.5, 1.2), 1.1), ("lumen_fern_b", .8, (.4, 1.0), 1.2), ("stag_purple_a", .3, (.4, .8), 1.8), (None, 2.6, (1, 1), 1)],
        "sand": [("tube_violet", .8, (.5, 1.1), 1.6), (None, 4, (1, 1), 1)], "lip": [("tube_violet", .8, (.4, .9), 1.2), ("lumen_fern_b", .6, (.3, .8), 1.4), (None, 2, (1, 1), 1)], "wall": [("lumen_fern_b", .08, (.3, .6), 2.0), (None, 3, (1, 1), 1)]},
    "city": {    # reference: the octopus wearing a city, 284 m
        "top": [("ruin_column_broken", .35, (.4, .8), 3.6), ("moss_b", 2.0, (.9, 1.7), 1.0), ("grass_b", 1.6, (.7, 1.4), .8), ("tube_violet", .5, (.5, 1.1), 1.5), ("stag_orange_b", .35, (.3, .6), 1.6), ("stag_purple_a", .35, (.4, .8), 1.6), ("boulder_b", .6, (.4, 1.0), 2.0), (None, 2, (1, 1), 1)],
        "sand": [("boulder_b", .8, (.5, 1.2), 2.4), ("grass_b", 1.2, (.7, 1.2), 1.3), (None, 4, (1, 1), 1)], "lip": [("moss_a", 3, (.9, 1.8), .8), ("moss_b", 2, (.9, 1.6), 1.0)], "under": [("moss_a", 2.2, (1.0, 2.2), .9), (None, 1.2, (1, 1), 1)], "wall": [("moss_a", .8, (.8, 1.6), 1.5), (None, 2, (1, 1), 1)]},
    "lumen": {   # reference: bioluminescent garden, 11,620 m
        "top": [("lumen_fern_a", 2.4, (.6, 1.4), .9), ("lumen_fern_b", 2.0, (.6, 1.3), .9), ("lumen_shelf", 1.0, (.5, 1.0), 1.7), ("tree_rose", .5, (.25, .5), 2.0), ("tube_violet", 1.0, (.6, 1.2), 1.0), ("crystal_violet", .3, (.4, .8), 2.4), (None, 1.2, (1, 1), 1)],
        "sand": [("lumen_fern_a", 1.8, (.6, 1.5), 1.1), ("lumen_fern_b", 1.6, (.6, 1.4), 1.1), ("lumen_shelf", .5, (.4, .9), 2.0), ("tube_violet", .8, (.6, 1.2), 1.4), (None, 2.4, (1, 1), 1)], "under": [("lumen_beads", 1.0, (.5, 1.2), 2.6), (None, 1.8, (1, 1), 1)], "wall": [("lumen_shelf", .5, (.4, .9), 1.6), (None, 2, (1, 1), 1)], "lip": [("lumen_beads", .8, (.4, .8), 1.8), (None, 1, (1, 1), 1)]},
}
P = []
def put(k, x, y, z, s=1.0, yaw=0.0, tilt=0.0): P.append((k, x, y, z, s, yaw, tilt))
# --- coral-tree garden: the big ones that make the canopy
for a in [("tree_red", 767, -14, -3.6, 1.35), ("tree_orange", 782, -22, -6.5, 1.5, 1.2), ("tree_red", 796, -14, -5.2, 1.15, .4), ("tree_rose", 808, -14, -2.6, 1.25, 2.0), ("tree_orange", 818, -14, -5.0, 1.0, .8), ("tree_red", 828, -24, -6.0, 1.7, 2.6), ("tree_rose", 846, -16, -3.4, 1.1), ("tree_orange", 858, -24, -7.5, 1.6, 1.9), ("fan_pink_a", 788.6, -22, .4, 1.5), ("table_purple_a", 831, -24, .8, 1.6)]: put(*a)
# --- the Albatross
for a in [("plane_front", 909, -26, -3.0, 1.15, .10, .13), ("plane_tail", 936, -26, -3.6, 1.15, -.14, -.10), ("plane_wing", 921.5, -26, -7.0, 1.1, .05, -.16), ("plane_engine", 930.5, -26, -.9, 1.1, .5, .3), ("plane_engine", 958, -26, -3.2, 1.0, -.6, .9), ("loot_crate_porcelain", 927, -26, -2.4, 1.0, .4, .2), ("stag_magenta_a", 914, -24, .9, .9), ("bush_yellow", 923.4, -26, 1.0, 1.0), ("table_purple_a", 906, -26, -.6, 1.1), ("weed_b", 940, -26, .2, 1.3)]: put(*a)
# --- caverns: columns, the geode
for a in [("cave_stalagmite_b", 688, -66, -3.8, 1.7), ("cave_flowstone", 711, -66, -3.0, 1.6), ("cave_flowstone", 733, -66, -4.6, 1.3), ("cave_stalagmite_b", 742, -66, -2.0, 1.3), ("cave_stalagmite_b", 803, -70, -3.4, 1.6), ("cave_flowstone", 822, -70, -3.0, 1.3), ("crystal_amethyst", 764, -86, -3.0, 1.9), ("crystal_amethyst", 770, -86, -4.4, 2.6, .4), ("crystal_amethyst", 777, -86, -3.0, 2.1, 2.0), ("crystal_amethyst", 781, -86, -1.8, 1.2, 1.0), ("crystal_amethyst", 766.5, -86, .9, .8, 3.0)]: put(*a)
# --- Observatory
for a in [("ruin_column", 1098, -228, -4.0, 1.4), ("ruin_column", 1106, -228, -4.0, 1.4), ("ruin_statue", 1087, -230, -4.2, 1.5, .1), ("ruin_arch", 1115, -226, -6.4, 1.9), ("ruin_arch", 1129, -226, -7.0, 1.7), ("ruin_arch", 1142, -226, -7.0, 1.7), ("ruin_column", 1122, -226, -5.0, 1.55), ("ruin_column", 1136, -226, -5.0, 1.55), ("ruin_statue", 1152, -226, -4.0, 1.3), ("ruin_gear", 1153, -226, -5.4, 1.2), ("ruin_column", 1178, -226, -5.0, 1.6), ("ruin_statue", 1192, -226, -4.4, 1.9), ("ruin_column", 1206, -226, -5.0, 1.6), ("ruin_arch", 1185, -226, -7.4, 1.8), ("ruin_arch", 1199, -226, -7.4, 1.8), ("ruin_statue", 1134, -192, -2.6, 1.2), ("ruin_column", 1164, -200, -3.0, 1.0), ("ruin_column", 1172, -200, -3.0, 1.0), ("ruin_column", 1180, -200, -3.0, 1.0)]: put(*a)
# --- Mount Cinder
for a in [("lava_smoker", 1262, -280, -2.4, 1.0), ("lava_smoker", 1284, -336, -3.6, 1.5), ("lava_smoker", 1378, -326, -4.0, 1.3, .6), ("lava_smoker", 1406, -346, -3.8, 1.2, 2.0), ("lava_smoker", 1418, -345, -2.6, .9), ("lava_pillow_a", 1330, -300, -2.6, 1.5), ("lava_pillow_b", 1341, -300, -3.2, 1.6), ("crystal_violet", 1404, -346, -5.0, 2.2), ("crystal_violet", 1414, -346, -5.4, 2.6, 1.0), ("tubeworm", 1282, -338, -.8, 1.3), ("tubeworm", 1396, -340, -.8, 1.3)]: put(*a)
# --- Lumen Garden
for i, (x, z, s) in enumerate([(1478, -4.5, 1.3), (1489, -7.0, 1.6), (1501, -3.6, 1.15), (1516, -4.2, 1.2), (1524, -7.6, 1.75), (1536, -4.0, 1.35), (1549, -5.5, 1.2), (1562, -4.2, 1.3), (1455, -4.0, 1.1), (1576, -5.0, 1.2)]): put("orb_tree_" + "ab"[i % 2], x, -458 if 1457 < x < 1575 else -418, z, s, i * .8)
# --- the Silent Fleet
for a in [("grave_mast", 877.0, -277, -3.6, 1.0, 0, 0), ("grave_bow", 900.0, -276, -4.6, 1.0, 0, 0), ("grave_mast", 947, -274, -9.0, .9, .4, .3), ("grave_ribs", 858, -270, -5.0, 1.0, .2), ("grave_ribs", 928, -276, -7.5, 1.3, -.3), ("wreck_chain", 895, -270, -1.6, 1.0), ("grave_bow", 838, -258, -8.5, .9, 3.0, .1), ("wreck_crate", 885, -280, -1.0, 1.1, .5, .2), ("wreck_crate_broken", 926, -277, -1.6, 1.0, .4)]: put(*a)
# --- Anvil Flats
for a in [("lava_smoker", 1118, -373, -1.6, .8), ("lava_smoker", 1171, -374, -1.8, .75), ("lava_smoker", 1101, -379, -6.0, .8), ("lava_smoker", 1186, -376, -6.0, .9), ("lava_smoker", 1080, -372, -4.0, .8), ("lava_pillow_a", 1144, -380, -4.0, 1.4), ("lava_pillow_b", 1151, -380, -2.4, 1.1)]: put(*a)
# --- the Sleeping City brings its own set: the painted parts in life/ruin_octopus.gd
PLACE = P

# living clams: x, y to drop from, z, scale, pearl
CLAMS = [(789.5, -22, -1.0, 1.1, "pearl"), (825, -24, -1.2, .9, "pearl"), (866, -26, -1.4, 1.2, "pearl"), (874.5, -28, -.9, 1.75, "pearl"), (883, -28, -2.2, 1.2, "pearl"), (890, -28, -1.0, .8, "pearl"), (1510, -466, -1.2, 1.5, "golden_pearl"), (1531, -470, -1.4, 1.1, "golden_pearl"), (1473, -458, -1.6, 1.0, "pearl"), (325, -70, -1.3, 1.5, "pearl")]
VAULT = dict(x=1165, y=-229.0, locks=[[1112, -228], [1131, -228], [1150, -211]])
LAVA = [[1336, -311.5, 5.0], [1340, -343.5, 5.5]]              # molten pools: x, surface y, half width
HEAT = [[1118, -371.5, 4], [1171, -372.5, 4], [1336, -308, 9], [1340, -343, 7], [1262, -281, 4], [1284, -334, 4]]
# things of value: id, item, x, y to drop from
LOOT = [("fleet_bell", "ship_bell", 928, -276), ("fleet_sextant", "sextant", 853, -274), ("fleet_safe", "safe", 888, -284), ("anvil_obs", "obsidian", 1094, -372), ("nave_pearl", "golden_pearl", 1282, -432), ("city_tab", "tablet", 1014.6, -126), ("canyon_phone", "hydrophone", 1476, -280), ("court_ring", "sucker_ring", 1544, -350), ("court_log", "recorder", 1564, -350), ("canyon_ring", "sucker_ring", 1563, -300), ("fdr", "black_box", 946, -25), ("mail1", "mail", 917, -25), ("mail2", "mail", 926, -25), ("mail3", "mail", 953, -25), ("reel", "sextant", 903.5, -24), ("plate", "crate_porcelain", 933, -25),
        ("tab1", "tablet", 1093, -231), ("tab2", "tablet", 1139, -226), ("tab3", "tablet", 1209, -241.5), ("idol", "idol", 1194, -226), ("hoard1", "gold_bars", 1184, -226), ("hoard2", "gold_bars", 1202, -226), ("orrery", "sextant", 1200, -199),
        ("hermit_box", "crate_porcelain", 656, -76), ("diver", "diving_helmet", 938, -64), ("starstone", "golden_pearl", 1545, -448)]
# harvest beds: item, x range, y range, how many
NODES = [("obsidian", (1060, 1225), (-384, -350), 6), ("sulphur", (1060, 1225), (-384, -350), 5), ("lumen", (1258, 1420), (-458, -425), 7), ("ore", (800, 1000), (-287, -245), 7), ("amethyst", (620, 800), (-262, -170), 5), ("kelp_pod", (616, 738), (-20, -4), 12), ("amethyst", (640, 1000), (-92, -48), 13), ("ore", (640, 990), (-92, -45), 9), ("sulphur", (1250, 1430), (-352, -280), 10), ("obsidian", (1290, 1425), (-352, -296), 11), ("ore", (1010, 1070), (-236, -80), 6), ("lumen", (1440, 1580), (-480, -418), 13), ("ore", (330, 430), (-130, -60), 7)]
# lamps: x, y, z, colour, energy, range
LAMPS = [(1118, -372, 1, "ff7a2a", 3.4, 11), (1171, -373, 1, "ff7a2a", 3.4, 11), (1140, -381, 3, "ff6a1a", 2.2, 12), (1100, -379, 0, "ff7a2a", 1.6, 9), (1186, -377, 0, "ff7a2a", 1.6, 9), (1080, -366, 2, "3a90b8", 1.6, 18), (1205, -360, 2, "3a90b8", 1.6, 18),
         (905, -276, 5, "4a80e0", 2.2, 15), (876, -276, 5, "3a70d8", 1.6, 13), (838, -262, 3, "3a70d8", 1.8, 16), (962, -268, 3, "3a70d8", 1.8, 16), (890, -284, 3, "3060d0", 1.6, 16),
         (1290, -446, 3, "3a80f0", 1.8, 15), (1338, -456, 3, "30a0ff", 2.2, 18), (1316, -455, 3, "30a0ff", 1.8, 13), (1362, -455, 3, "30a0ff", 1.8, 13), (1392, -448, 3, "4a70f0", 1.8, 15), (1270, -430, 2, "8a60ff", 1.4, 13),
         (1016, -118, 3, "3ac0a0", 2.0, 13), (1040, -129, 4, "2ab0a0", 1.8, 15), (1066, -129, 4, "38b8a0", 1.8, 16), (1092, -124, 4, "38b8a0", 1.6, 14),
         (640, -190, 1, "3a80c0", 1.4, 13), (720, -222, 1, "3a70d0", 1.4, 13), (1046, -246, 1, "2a9a98", 1.4, 13), (1020, -324, 1, "3a70d0", 1.4, 13), (1246, -322, 1, "ff9a4a", 1.4, 11), (1235, -396, 1, "5a70f0", 1.6, 13), (1440, -450, 1, "8a70ff", 1.6, 12), (326, -67, 0, "9ae8ff", 2.6, 13), (317, -72, 0, "7a9aff", 1.8, 9), (1336, -307, 0, "ff6a1a", 5.0, 17), (1336, -298, 2, "ff9a3a", 2.4, 15), (1340, -340, 1, "ff6a1a", 4.0, 15), (1316, -342, 1, "ff7a2a", 2.0, 9), (1364, -338, 1, "ff7a2a", 2.0, 9), (1284, -326, 0, "ff9a4a", 1.8, 9), (1412, -342, -2, "9a6aff", 2.4, 12), (1382, -322, 0, "6a8aff", 1.6, 9),
         (771, -86, -.5, "b060ff", 3.4, 12), (746, -40, 0, "8affd8", 2.4, 14), (735, -60, 0, "7af0d0", 2.6, 18), (706, -58, 1, "5ad0b8", 1.8, 16), (800, -65, 0, "4ab8b0", 2.0, 18), (660, -76, 0, "4ab0a8", 1.4, 11), (934, -40, 0, "8affd8", 1.8, 12), (870, -70, 1, "3a9a98", 1.0, 12),
         (1116, -224, 1, "4ae0c0", 1.9, 15), (1134, -224, 1, "3ac0a8", 1.8, 15), (1150, -222, 1, "e0b868", 1.5, 10), (1178, -223, 0, "4ae0c0", 1.8, 13), (1196, -223, 1, "ffcf70", 2.4, 15), (1090, -230, 2, "3a9a90", 1.4, 14), (1200, -243, 0, "4ae0c0", 1.2, 9),
         (1480, -470, 1, "8a70ff", 2.0, 15), (1500, -466, 1, "50c0ff", 2.2, 17), (1522, -466, 0, "ff90d8", 1.8, 14), (1540, -462, 1, "8a70ff", 2.2, 17), (1562, -454, 1, "50c0ff", 1.8, 14), (1511, -467, 1, "ffcf70", 2.0, 8), (1450, -414, 1, "8a70ff", 1.6, 13), (1576, -440, 1, "8a70ff", 1.6, 13)]
# light shafts: x top, y top, width, length, lean, colour
SHAFTS = [(1040, -98, 6, 36, .30, "4af0c0"), (1050, -96, 4, 34, .28, "7affd8"), (1062, -98, 7, 34, .30, "4af0c0"), (1026, -100, 4, 32, .26, "4af0c0"), (746, -22, 5.5, 52, .10, "aef5d8"), (743, -26, 3.0, 46, .02, "d8ffe8"), (934, -30, 4.2, 40, .06, "aef5d8"), (1150, -206, 4.5, 28, .05, "6ae8cc"), (640, 0, 6, 22, .22, "e8ffb0"), (662, 0, 4, 21, .20, "e8ffb0"), (700, 0, 6, 22, .22, "e8ffb0"), (724, 0, 4, 22, .2, "e8ffb0"), (786, 0, 6, 30, .2, "d8ffff"), (820, 0, 7, 30, .2, "d8ffff"), (916, 0, 7, 32, .2, "d8ffff"), (948, 0, 5, 32, .2, "d8ffff")]
