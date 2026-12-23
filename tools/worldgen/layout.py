"""Handcrafted geography of the Emerald Reef and the Drop. Metres; y=0 is the surface."""
import numpy as np
import zones as Q
X0, X1, Y0, Y1 = 0.0, 1600.0, -504.0, 8.0
REEF = (0.0, 448.0, -144.0)     # the first survey block: its noise is baked on its own grid so it never shifts
OX, OY = 100.0, -11.3       # screen centre of reference 1 in world space ("the Overlook")


def box(x, y, x0, y0, x1, y1, r=.6):
    cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, abs(x1 - x0) / 2 - r, abs(y1 - y0) / 2 - r
    dx, dy = np.abs(x - cx) - hx, np.abs(y - cy) - hy
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r


def ell(x, y, cx, cy, rx, ry):
    k = np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2)
    return (k - 1) * min(rx, ry)


def cap(x, y, pts, r):
    """Polyline with radius (scalar or per point)."""
    r = np.broadcast_to(r, len(pts)); d = np.full(np.shape(x), 1e3)
    for (a, b, ra, rb) in zip(pts[:-1], pts[1:], r[:-1], r[1:]):
        vx, vy = b[0] - a[0], b[1] - a[1]
        t = np.clip(((x - a[0]) * vx + (y - a[1]) * vy) / (vx * vx + vy * vy), 0, 1)
        d = np.minimum(d, np.hypot(x - a[0] - vx * t, y - a[1] - vy * t) - (ra + (rb - ra) * t))
    return d


U = lambda *d: np.minimum.reduce(d)
CUT = lambda d, *c: np.maximum(d, -np.minimum.reduce(c))


def floor(x):
    px = [0, 20, 34, 60, 78, 100, 125, 150, 170, 200, 232, 262, 290, 306, 316, 330, 338, 352, 362, 380, 420, 448, 458, 470, 482, 498, 576, 590, 608, 640, 996, 1012, 1040, 1080, 1100, 1226, 1244, 1270, 1290, 1420, 1436, 1452, 1470, 1600]
    py = [2, -6, -17, -21, -20.0, -19.6, -20.4, -24, -27, -30, -28, -26, -24, -25, -83, -85, -86, -88, -104, -122, -126, -118, -124, -144, -168, -174.5, -174.5, -160, -140, -104, -104, -130, -190, -234, -240, -240, -262, -318, -350, -354, -372, -430, -478, -482]
    s = np.interp(x, px, py)
    k = np.hanning(17); k /= k.sum()
    s = np.convolve(np.pad(s, 8, mode="edge"), k, "valid")
    s = s + .5 * np.sin(x * .21) + .3 * np.sin(x * .47 + 1); k = np.clip((21.5 - np.abs(x - PLACES["reef"][0])) / 2.5, 0, 1)
    return s * (1 - k) + np.minimum(s, PLACES["reef"][1] - 10.9) * k          # the painted reef brings its own sand


def top(x):
    """Crest of the Sunward Banks: the shallow plateau beyond the trench."""
    px = [598, 606, 616, 640, 664, 690, 728, 756, 772, 790, 858, 872, 890, 904, 968, 982, 998, 1006]
    py = [-46, -30, -19.5, -18, -16.6, -19.2, -20, -23.5, -27.5, -29, -29, -33, -33, -31, -31, -28.5, -33, -60]
    return np.interp(x, px, py) + .35 * np.sin(x * .37) + .25 * np.sin(x * .83 + 2)


def banks(x, y):
    """Kelp forest, coral-tree garden, clam lagoon and crash site above; the Echo Caverns inside."""
    d = np.maximum((y - top(x)) * .85, np.maximum(602 - x, x - 1000 + .12 * (y + 60)))
    # kelp forest boulders and a low arch for the sea lions
    kelp = U(ell(x, y, 632, -17.5, 7, 3.6), ell(x, y, 668, -16, 9, 4.2), ell(x, y, 706, -18.5, 8, 3.4), CUT(box(x, y, 676, -20, 692, -8.8, 1.6), ell(x, y, 684, -16.4, 4.6, 4.3)))
    # garden: pale limestone columns carrying terraces
    gard = U(box(x, y, 764, -31, 770, -18, 1), box(x, y, 760, -20.4, 776, -17.4, .8), box(x, y, 798, -31, 803, -20, 1), box(x, y, 812, -31, 816, -20, 1), box(x, y, 793, -21.4, 820, -18.2, .9),
             box(x, y, 836, -31, 856, -24.4, 1), box(x, y, 842, -26, 853, -20.6, 1), box(x, y, 785, -31, 792, -26.2, .8))
    d = U(d, kelp, gard)
    hall = U(box(x, y, 696, -69.5, 733.7, -48.7, 1.6), cap(x, y, [(684, -62), (700, -61)], [6, 6]), cap(x, y, [(690, -52), (700, -54)], [4, 4]), cap(x, y, [(740, -46), (734, -53), (728, -54)], [5, 5, 4]), ell(x, y, 800, -67, 32, 12.5), ell(x, y, 772, -87, 13, 6.5), ell(x, y, 660, -78, 14, 7),
             cap(x, y, [(590, -66), (622, -62), (650, -59), (690, -62)], [5, 4.2, 4.4, 6]), cap(x, y, [(747, -10), (746, -34), (736, -52)], [4.6, 4.2, 7]),
             cap(x, y, [(740, -64), (775, -66)], [5, 5]), cap(x, y, [(795, -76), (782, -86)], [3.6, 4]), cap(x, y, [(645, -61), (650, -74)], [3.6, 4]),
             cap(x, y, [(826, -66), (870, -73), (930, -65), (1010, -72)], [5, 4, 5.4, 5]), cap(x, y, [(690, -52), (664, -42), (640, -46), (624, -60)], [4, 3.2, 3.6, 3.6]), cap(x, y, [(930, -64), (936, -46), (934, -24)], [3.8, 3.2, 3.4]))
    # flowstone left standing in the great halls
    keep = U(
             cap(x, y, [(812, -82), (812, -73)], [6, 1.8]), cap(x, y, [(790, -53), (790, -60)], [4, 1.0]))
    return U(CUT(d, hall), np.maximum(keep, U(hall, d)))


def abyss(x, y):
    """Drowned Observatory (860 m), Mount Cinder (2,340 m) and the Lumen Garden (11,000 m)."""
    # the outer face of the banks, falling in giant steps
    fall = U(box(x, y, 990, -140, 1014, -84, 3), box(x, y, 1000, -200, 1040, -132, 3), box(x, y, 1030, -250, 1066, -188, 3))
    ruin = U(box(x, y, 1116, -250, 1222, -207, .8), box(x, y, 1092, -250, 1119, -233.6, .5), box(x, y, 1074, -250, 1096, -238, .5), box(x, y, 1128, -209, 1140, -196, .6), box(x, y, 1196, -209, 1206, -200, .6), box(x, y, 1096, -214, 1120, -210.6, .5))
    ruin = CUT(ruin, box(x, y, 1108, -233.4, 1127, -216, .6), box(x, y, 1154, -233.8, 1176, -224.6, .3), cap(x, y, [(1165, -229), (1165.2, -229)], [5.3, 5.3]), box(x, y, 1170, -233.4, 1212, -215, .6), box(x, y, 1146, -225, 1154, -204, .4), box(x, y, 1184, -246, 1191, -231, .4), box(x, y, 1176, -247, 1214, -240, .6))
    # the volcano: a cone with a throat, and a lava tube passing under it
    # the mountain itself is painted (life/young_volcano.py, CINDER below); this is the crust it stands on, the cliff its arch springs from, and the tubes underneath
    cone = U(np.maximum((y + 331.5 + .5 * np.sin(x * .5)) * .9, np.maximum(1262 - x, np.maximum(x - 1400, -358 - y))), box(x, y, 1238, -356, 1274, -250, 3), box(x, y, 1240, -356, 1281, -287, 2), box(x, y, 1240, -356, 1289, -296, 2), box(x, y, 1240, -356, 1297, -305, 2))
    cone = CUT(cone, cap(x, y, [(1286, -344), (1310, -341), (1340, -341.5), (1364, -340), (1392, -343)], [5, 4.6, 6, 4.8, 5]), cap(x, y, [(1364, -340), (1376, -334), (1388, -324)], [4, 3.8, 4.6]), cap(x, y, [(1300, -341), (1305, -332), (1307, -324)], [4, 3.8, 4.4]))
    vents = U(CUT(U(box(x, y, 1396, -358, 1428, -326, 2)), ell(x, y, 1412, -343, 9, 9.5)), box(x, y, 1424, -420, 1440, -348, 3))
    # the lumen garden: tiers of dark cliffs around a bowl
    tier = U(box(x, y, 1436, -496, 1462, -420, 3), box(x, y, 1458, -496, 1482, -462, 2), box(x, y, 1500, -474.5, 1520, -470.5, 1.4), box(x, y, 1507, -486, 1513, -472, 1), box(x, y, 1540, -486, 1556, -471, 1.6), box(x, y, 1552, -486, 1572, -462, 2),
             box(x, y, 1570, -496, 1620, -446, 3), box(x, y, 1584, -470, 1630, 20, 5), box(x, y, 1530, -455, 1550, -451, 1.4), cap(x, y, [(1590, -430), (1562, -432), (1550, -431)], [6, 3, 1.4]))
    # Midnight Canyon (1,640 m): stepped cliffs around open water, a slot in the floor, and the Emperor's court beneath
    west = U(box(x, y, 1428, -352, 1447, -258, 3), box(x, y, 1440, -312, 1470, -268, 2), box(x, y, 1444, -262, 1476, -256, 1.5), box(x, y, 1450, -293, 1482, -287, 1.5), box(x, y, 1450, -312, 1478, -302, 1.5), box(x, y, 1444, -322, 1484, -311, 2), box(x, y, 1440, -354, 1486, -319, 3))
    west = CUT(west, cap(x, y, [(1404, -342), (1430, -338), (1450, -341), (1490, -346)], [7, 5.6, 5.2, 7]))
    east = U(box(x, y, 1572, -374, 1604, -262, 3), box(x, y, 1561, -292, 1584, -286, 1.5), box(x, y, 1553, -308, 1584, -302, 1.5), box(x, y, 1539, -331, 1584, -309, 2), box(x, y, 1524, -334, 1546, -317, 2), box(x, y, 1504, -374, 1604, -329, 3))
    east = CUT(east, ell(x, y, 1554, -350, 25, 12.5), cap(x, y, [(1494, -358), (1516, -356), (1536, -352)], [9, 7.5, 8]))
    return U(fall, ruin, cone, vents, tier, west, east)


# --- the four great rooms under the floor of the world, each at the depth its painting gives
FLEET, ANVIL, NAVE, CITY = (890, -268), (1140, -371), (1338, -449), (1050, -122)       # where the camera stands in each painting
# --- one screen each: rooms cut to the size of a painting (39 x 22 m), centred where the painting is (life/painted_place.gd)
PLACES = {"vents": (1312, -383.9), "orchard": (1338, -480.5), "cavern": (715, -59), "vault": (1141.3, -233.3), "liner": (625, -149.2), "boiler": (672, -157.5), "hold": (718, -158.2), "trees": (806, -25.9), "kelp": (645, -16.4), "reef": (100, -12.6)}
CINDER = (1272, 1402, -331, -215)          # Mount Cinder: the painted mountain and its smoke, in open water (life/young_volcano.gd)
def cinder(x, y, m=0.0): return (x > CINDER[0] - m) & (x < CINDER[1] + m) & (y > CINDER[2] - m) & (y < CINDER[3] + m)
CHAMBER = (1384, -382)          # the magma chamber: a painting three screens wide (life/magma_chamber.gd)
def chamber(x, y, m=0.0): return (np.abs(x - CHAMBER[0]) < 35 + m) & (np.abs(y - CHAMBER[1]) < 20 + m)
def rooms(x, y): return U(halls(x, y), box(x, y, 1351, -400.6, 1417, -364, 3), cap(x, y, [(1366, -342), (1368, -353), (1373, -368)], [4.8, 4.8, 5.4]), cap(x, y, [(1412, -378), (1428, -377), (1446, -379)], [5.4, 5, 5.6]), *[box(x, y, cx - 19, cy - 10.5, cx + 18.7, cy + 10.3, 1.6) for k, (cx, cy) in PLACES.items() if k != "cavern"])
def halls(x, y):
    """Open water dug out of deep rock: the Silent Fleet, Anvil Flats, Cathedral Deep."""
    return U(np.maximum(ell(x, y, 900, -276, 108, 44), -287 - y), np.maximum(ell(x, y, 1140, -374, 90, 36), -381.4 - y), box(x, y, 1108.5, -389, 1171.5, -374, 1.2), np.maximum(ell(x, y, 1338, -452, 90, 44), -459.6 - y), np.maximum(ell(x, y, 1130, -458, 74, 32), -469.6 - y))
def tunnels(x, y):
    return U(cap(x, y, [(594, -150), (610, -150)], [6.5, 6.5]), cap(x, y, [(640, -153), (656, -156)], [4.8, 4.8]), cap(x, y, [(688, -159), (702, -159)], [4.8, 4.8]), cap(x, y, [(728, -164), (735, -192), (729, -222)], [4.8, 4.6, 5]), cap(x, y, [(1190, -462), (1232, -474), (1284, -484), (1322, -482)], [5.5, 5, 4.8, 5]), cap(x, y, [(1352, -480), (1392, -482), (1420, -470), (1440, -452)], [5, 4.8, 4.8, 5]), cap(x, y, [(1236, -397), (1262, -390), (1297, -383)], [5.5, 4.8, 5]), cap(x, y, [(1290, -346), (1291, -364), (1299, -380)], [4.4, 4.6, 4.8]), cap(x, y, [(586, -160), (612, -176), (680, -206), (760, -238), (806, -264)], [4.6, 5, 4.6, 5.2, 6.5]), cap(x, y, [(992, -266), (1030, -254), (1064, -238), (1084, -223), (1099, -219)], [6, 4.8, 5, 4.8, 5]),
             cap(x, y, [(975, -280), (1010, -312), (1034, -336), (1062, -362)], [6, 5, 4.8, 6.5]), cap(x, y, [(1218, -360), (1243, -342), (1266, -341), (1288, -344)], [6, 5, 4.8, 5]), cap(x, y, [(1243, -342), (1250, -310), (1251, -276), (1255, -244)], [5, 4.6, 4.6, 5]),
             cap(x, y, [(1208, -374), (1235, -396), (1262, -428)], [6, 5, 6.5]), cap(x, y, [(1388, -343), (1408, -343), (1434, -340)], [4.8, 5.4, 5]), cap(x, y, [(1415, -448), (1440, -450), (1472, -455)], [7, 5, 6]), cap(x, y, [(1190, -455), (1216, -441), (1238, -420), (1252, -414)], [7, 5, 5, 5]))
QUARTER = (926, -170, 1018, -82)          # the Drowned Quarter: streets of the Sleeping City, a loop of four rooms, and the crypts under it (play/quarter.gd)
STREETS = dict(upper=(932, -104, 976, -90), shaft_w=(936, -124, 946, -96), lower=(930, -132, 968, -115), breach=(960, -129.5, 982, -118.5), cistern=(974, -133, 1011, -117), shaft_e=(986, -124, 996, -104),
               court=(980, -113, 1012, -93), arcade=(967, -103.8, 988, -95.2), gate=(1000, -116.5, 1034, -104), cellar=(947, -141.6, 966, -134.8), trap=(957.6, -139.5, 964.4, -127),
               well=(997, -156, 1005, -128), crypt=(966, -165, 1007, -150.5), passage=(948, -163.5, 976, -153), winch=(931, -167, 957, -150), riser=(948.4, -156, 957.4, -137), loft=(1000.5, -98, 1010, -84.5), hatch=(1000.8, -92, 1009.4, -78.5), vault=(1000, -163.5, 1016.5, -153.8), cell=(972, -146.4, 991, -137.6), cellway=(987, -145, 1000, -138.6))
# down from the canyon tunnel, and out west by the old drain to the Andromeda and the Breakers' Shelf
CHUTE = [(937, -64), (938.5, -78), (938, -94)]
DRAIN = [(936, -123.6), (922, -123.6), (900, -127), (862, -141), (812, -151), (764, -155), (732, -157)]
# the ways between run well into the rooms: where two openings only touch, the carver's grain leaves a skin of rock
def quarter(x, y): return CUT(U(*[box(x, y, *q, .8) for q in STREETS.values()], cap(x, y, CHUTE, [5, 4.6, 5]), cap(x, y, DRAIN, [4.4, 4.4, 4.8, 5.2, 4.8, 5.2, 5])), box(x, y, 946, -133, 952, -127.5, .5), box(x, y, 989.5, -134, 997.5, -130, .5), box(x, y, 938, -168, 945, -163, .5), box(x, y, 981, -166, 990, -161.5, .5))
def in_quarter(x, y, m=0.0): return (x > QUARTER[0] - m) & (x < QUARTER[2] + m) & (y > QUARTER[1] - m) & (y < QUARTER[3] + m)
def hollow(x, y): return U(rooms(x, y), tunnels(x, y))
def furnish(x, y):
    """Ledges, cones and boulders standing inside the great rooms, and the slab the Sleeping City lies on."""
    b = lambda *q: box(x, y, *q)
    fleet = U(b(792, -300, 826, -250, 2), b(820, -300, 842, -266, 2), b(838, -300, 856, -277, 1.5), b(790, -254, 834, -249, 1.5), b(921, -300, 934, -280.2, 1.4), b(950, -300, 966, -274, 1.6), b(964, -300, 1010, -262, 2), b(958, -270, 976, -266, 1.2))
    anvil = U(b(1040, -392, 1076, -366, 2), b(1072, -392, 1090, -376, 1.6), b(1200, -392, 1240, -364, 2), b(1188, -392, 1206, -377, 1.6))          # the floor between is lower: the cones and the lava field are the painting's own, in life/anvil_crab.gd
    nave = U(b(1240, -470, 1286, -436, 2), b(1276, -470, 1296, -450, 2), b(1250, -432, 1290, -427, 1.6), b(1384, -470, 1394, -454.6, 1.4), b(1388, -470, 1408, -450, 1.8), b(1402, -470, 1414, -452.5, 2), b(1392, -436, 1430, -430, 1.6),
             cap(x, y, [(1290, -452), (1291, -441)], [2.4, .8]))
    city = U(CUT(b(1000, -148, 1100, -133.6, 1.4), ell(x, y, 1074, -149, 17, 9)), b(1000, -136, 1019, -127, 1.2), b(1008, -128, 1022, -117.5, .8), b(1024, -135, 1030, -131.4, .6), b(1084, -136, 1100, -130.6, .8))
    city = CUT(city, ell(x, y, 1014.6, -124.5, 3.4, 4.4))
    return U(np.maximum(fleet, -300 - y), anvil, nave), city


def bed(x):
    """The sea bed you see behind the action (the plateau hides the true floor)."""
    return np.where((x > 603) & (x < 1000), top(x) - .8, np.where((x >= 1000) & (x < 1100), -134.0, floor(x)))
DEEPS = [[776, 1016, -293], [1036, 1240, -382], [1240, 1436, -463], [1040, 1216, -476]]       # further beds, one under each great room


def sealed(x, y):
    """Enclosed chambers: caverns, the Observatory's halls, the glass tunnels, the grotto passage."""
    s = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1)
    roof = np.interp(x, [600, 740, 1000], [-36, -40, -42])
    cave = s(604, 612, x) * s(1002, 994, x) * s(0, -5, y - roof) * s(-106, -100, y)
    hall = s(1112, 1118, x) * s(1224, 1218, x) * s(-206, -211, y) * s(-252, -249, y)
    tube = s(1284, 1296, x) * s(1396, 1384, x) * s(-316, -322, y) * s(-362, -356, y)
    pit = s(424, 430, x) * s(470, 462, x) * s(-94, -98, y) * s(-126, -120, y)
    moon = s(309, 313, x) * s(346, 338, x) * s(-60, -63, y) * s(-82, -79, y)
    court = s(1504, 1510, x) * s(1590, 1580, x) * s(-333, -337, y) * s(-372, -367, y)
    narrows = s(1424, 1430, x) * s(1480, 1474, x) * s(-328, -331, y) * s(-354, -351, y)
    bore = np.clip((3 - tunnels(x, y)) / 4, 0, 1) * np.clip(rooms(x, y) / 9, 0, 1) * s(600, 612, x)
    out = np.maximum.reduce([cave, hall, tube, pit, moon, court, narrows, bore])
    for cx, cy in PLACES.values(): out = out * np.clip(np.maximum(np.abs(x - cx) - 20, np.abs(y - cy) - 12) / 3, 0, 1)          # a painting is its own rear wall
    out = out * np.clip(np.maximum(np.abs(x - CHAMBER[0]) - 34, np.abs(y - CHAMBER[1]) - 19) / 3, 0, 1)
    return out


def sandy(x, y):
    """1 where the plateau is dressed as sand rather than rock."""
    return ((x > 860) & (x < 975) & (y > -40)) * 1.0


_GX = np.arange(X0, X1 + 1, 1.0); _FL = floor(_GX)
def rock(x, y):
    o = lambda a, b, c, d, r=.6: box(x, y, OX + a, OY + b, OX + c, OY + d, r)
    # --- the Overlook, left column (reference 1): two ledges, pillar, octopus den
    left = U(o(-26, .2, -14.9, 1.9), o(-27, -4, -18.2, 1), o(-27, -5.2, -14.8, -2.6), o(-24, -5.6, -11.2, -4.4),
             o(-13.0, -9.5, -9.9, -4.7), o(-27, -10, -19.0, -4))
    left = CUT(left, ell(x, y, OX - 15.8, OY - 7.0, 3.0, 1.75))
    right = U(o(15.4, .0, 27, 2.0), o(19.2, -9, 27, 1), o(11.5, -10, 27, -7.2), o(15.2, -9, 27, -5.2), o(17.6, -8, 27, -3.0))
    # shore cliff and harbour shelf
    shore = U(box(x, y, -10, -30, 11, 12, 2), box(x, y, 0, -30, 22, -9, 2), box(x, y, 10, -30, 36, -16.5, 2))
    # the Old Arch: a swim-through gate
    arch = CUT(U(box(x, y, 140, -32, 150, -6, 1.5), box(x, y, 166, -34, 177, -7, 1.5), box(x, y, 142, -11, 175, -5.2, 1.5), box(x, y, 136, -30, 146, -17, 1.5)),
               ell(x, y, 158, -17.5, 8.5, 6.8))
    # Honeycomb caves
    cave = U(box(x, y, 188, -36, 238, -9, 3), box(x, y, 196, -14, 226, -5, 2.5))
    cave = CUT(cave, cap(x, y, [(184, -20), (196, -21), (205, -17), (214, -20), (226, -18), (242, -21)], [3, 3, 2.6, 3.6, 2.7, 3.4]),
               cap(x, y, [(214, -20), (216, -11), (222, -2)], [2.8, 2.2, 2.6]), cap(x, y, [(205, -17), (203, -26), (212, -28.5), (219, -26)], [2.2, 2.1, 2.4, 3.2]))
    # stepping terraces and the leaning needle before the Drop
    terr = U(box(x, y, 258, -32, 282, -19, 1.5), box(x, y, 264, -22, 276, -13.5, 1.2), cap(x, y, [(296, -28), (300, -14), (297, -7)], [4.5, 2.6, 1.5]),
             box(x, y, 292, -16, 306, -13.6, 1))
    # the Drop: stepped wall with a grotto
    drop = U(box(x, y, 300, -60, 322, -31, 2), box(x, y, 303, -95, 336, -40, 2), box(x, y, 312, -62, 336, -44, 2), box(x, y, 320, -96, 346, -57, 2), box(x, y, 330, -99, 356, -82, 2), box(x, y, 334, -140, 366, -108, 2))
    drop = CUT(drop, cap(x, y, [(352, -70), (338, -71), (328, -68), (322, -72)], [4, 3.2, 3.6, 4.2]))
    wall = U(cap(x, y, [(452, 10), (446, -30), (450, -70), (438, -100), (442, -150)], [12, 10, 14, 11, 16]), box(x, y, 418, -66, 450, -58, 2), box(x, y, 408, -140, 430, -112, 3))
    # Marigold Trench: a swim-through leads east out of the basin
    wall = CUT(U(wall, box(x, y, 424, -230, 452, -118, 4)), cap(x, y, [(404, -104), (430, -105), (448, -110), (476, -122)], [5.5, 4.4, 4.6, 6]), cap(x, y, [(405, -21), (440, -19), (490, -22)], [9, 6.4, 9]))      # and a shallow gate opens to the blue
    shelf = U(box(x, y, 446, -111, 538, -107.6, 1.5), box(x, y, 478, -115, 534, -109, 3))          # the ledge the breakers' yard hangs on; the rest of it is painted, in life/breaker.gd
    east = U(shelf, cap(x, y, [(606, -40), (600, -90), (598, -150)], [5, 8, 7]), cap(x, y, [(470, -60), (452, -64)], [2.6, 6]), banks(x, y), abyss(x, y))
    isle = cap(x, y, [(444, -62), (424, -59), (414, -58)], [6, 3.6, 2])      # a ledge grown out of the outer wall
    # cut last, so no neighbouring rock can fill these back in: Moonmilk Grotto, and the ways through the Old Arch
    big, gone = rooms(x, y), hollow(x, y); inside, city = furnish(x, y)
    deep = U(np.maximum(np.maximum(gone - 15, -gone), y - np.interp(x, _GX, _FL) - 1), np.maximum(inside, big - 6))                # rock around the great rooms, and what stands in them
    base = U(CUT(U(left, right, shore, arch, cave, terr, drop, wall, isle, east), gone), city, deep); base = CUT(base, tunnels(x, y))
    return CUT(base, quarter(x, y), cap(x, y, [(356, -70), (339, -71), (327, -69), (317, -73.5)], [4.4, 3.5, 6.2, 4.8]),
               cap(x, y, [(132, -20.5), (152, -18)], [3.4, 3]), cap(x, y, [(164, -18), (186, -20.5)], [3, 3.4]))


def back(x, y):
    """How fast rock closes in behind the gameplay plane: open reef stays airy, caves get walls."""
    b = np.full(np.shape(x), .10)
    for cx, cy, rx, ry in ((213, -20, 36, 16), (334, -76, 30, 34), (OX - 16.5, OY - 7.2, 3.4, 2.4), (715, -62, 50, 20), (800, -72, 44, 24), (640, -62, 46, 24), (910, -68, 100, 14), (1166, -226, 58, 22), (1340, -338, 60, 9)):
        b = np.maximum(b, .42 - .32 * np.clip(ell(x, y, cx, cy, rx, ry) / 5, 0, 1))
    for cx, cy in PLACES.values(): b = np.where((np.abs(x - cx) < 23) & (np.abs(y - cy) < 14), -.55, b)          # walls draw back behind a painting
    b = np.where(cinder(x, y, 2) | chamber(x, y, 1.5) | in_quarter(x, y, 2), -.55, b)
    return b


LANDMARKS = [
    dict(id="harbour", name="Lantern Harbour", x=30, y=-6, r=16),
    dict(id="overlook", name="The Overlook", x=100, y=-11, r=20),
    dict(id="old_arch", name="The Old Arch", x=158, y=-17, r=12),
    dict(id="honeycomb", name="Honeycomb Caves", x=212, y=-19, r=14),
    dict(id="needle", name="The Leaning Needle", x=298, y=-16, r=12),
    dict(id="drop", name="The Drop", x=345, y=-55, r=16),
    dict(id="grotto", name="Moonmilk Grotto", x=330, y=-70, r=9),
    dict(id="basin", name="Whale Basin", x=390, y=-108, r=18),
    dict(id="gate", name="The Blue Gate", x=440, y=-20, r=14),
    dict(id="trench", name="Marigold Trench", x=486, y=-128, r=20),
    dict(id="boiler", name="Wreck of the Marigold, boiler room", x=502, y=-158, r=15),
    dict(id="hold", name="Wreck of the Marigold, cargo hold", x=548, y=-157, r=17),
    dict(id="kelp", name="The Kelp Cathedral", x=698, y=-10, r=36),
    dict(id="garden", name="Garden of Coral Trees", x=806, y=-16, r=30),
    dict(id="lagoon", name="Clam Lagoon", x=880, y=-26, r=12),
    dict(id="albatross", name="The Fallen Albatross", x=936, y=-24, r=24),
    dict(id="caverns", name="Echo Caverns", x=716, y=-61, r=26),
    dict(id="geode", name="The Geode", x=772, y=-87, r=11),
    dict(id="ruins", name="The Drowned Observatory", x=1134, y=-226, r=26),
    dict(id="vault", name="The Tide Vault", x=1192, y=-225, r=15),
    dict(id="volcano", name="Mount Cinder", x=1345, y=-292, r=30),
    dict(id="lava_tube", name="The Glass Tunnels", x=1340, y=-338, r=24),
    dict(id="canyon", name="Midnight Canyon", x=1512, y=-296, r=40),
    dict(id="court", name="The Emperor's Court", x=1552, y=-350, r=19),
    dict(id="lumen", name="The Lumen Garden", x=1520, y=-464, r=36),
    dict(id="quarter", name="The Drowned Quarter", x=941, y=-98, r=15),
    dict(id="city", name="The Sleeping City", x=1046, y=-122, r=26),
    dict(id="fleet", name="The Silent Fleet", x=890, y=-268, r=44),
    dict(id="anvil", name="Anvil Flats", x=1140, y=-368, r=44),
    dict(id="nave", name="Cathedral Deep", x=1338, y=-441, r=46),
    dict(id="yard", name="The Breakers' Shelf", x=505, y=-88, r=26),
    dict(id="coral_trees", name="The Great Coral Trees", x=806, y=-26, r=18),
    dict(id="kelp_clearing", name="The Kelp Clearing", x=645, y=-16, r=18),
    dict(id="andromeda", name="The Andromeda", x=625, y=-149, r=19),
    dict(id="boiler_room", name="The Boiler Room", x=672, y=-157, r=18),
    dict(id="engine_hold", name="The Engine Hold", x=718, y=-158, r=18),
    dict(id="young_cone", name="The Lava Arch", x=1298, y=-280, r=14),
    dict(id="magma", name="The Magma Chamber", x=1384, y=-380, r=22),
    dict(id="orchard", name="The Glass Orchard", x=1338, y=-480, r=19),
    dict(id="vents", name="The Lantern Vents", x=1312, y=-384, r=19),
    dict(id="ribbon", name="Ribbon Deep", x=1130, y=-452, r=32),
]

FORCE_ZONE = None
def zone(x, y):
    if FORCE_ZONE: return FORCE_ZONE
    if 1000 < x < 1104 and -152 < y < -110: return "city"
    if 590 < x < 1100 and y < -164 and not (x > 1062 and y > -232): return "fleet" if y > -306 else "anvil"
    if 1030 < x < 1236 and y < -330: return "anvil" if y > -388 else "nave"
    if 1286 < x < 1338 and -400 < y < -368: return "midnight"
    if 1342 < x < 1428 and -404 < y < -355: return "volcano"
    if 1230 <= x < 1434 and y < -390: return "nave"
    if 600 < x < 1002:
        if y < -38: return "cavern"
        return "kelp" if x < 744 else ("garden" if x < 862 else "crash")
    if x > 1430 and y < -400: return "lumen"
    if x > 1430 and y < -240: return "midnight"
    if x > 1236 and y < -262: return "volcano"
    if x > 1066 and y < -190: return "ruins"
    return "reef" if y > -34 else ("slope" if y > -72 else "twilight")


STAGES = [(503, -88), (890, -268), (1140, -370), (1338, -442), (1130, -454)]
def clear(kind, x, y, z):
    """Keep automatic dressing out of hand-composed spots."""
    a, b = x - OX, y - OY
    if -19.5 < a < -10 and -9 < b < -5: return True                      # octopus den
    if abs(a) < 21 and b > -9.5 and z > -9 and kind[:4] in ("stag", "fan_", "tabl"): return True
    if 472 < x < 580 and y < -140: return True                         # under the wreck
    if kind[:4] in ("kelp", "tree") and z > -1.6: return True         # keep the lane in front of the lens open
    if kind.startswith("cave_stalactite") and z > -2.4: return True  # nothing hangs between the lens and the boat
    if 1156 < x < 1174 and -235 < y < -222: return True
    for cx, cy in STAGES:                                              # the painted animals bring their own ground
        if abs(x - cx) < 30 and abs(y - cy) < 22: return True
    for cx, cy in PLACES.values():
        if abs(x - cx) < 21.5 + max(z, 0) and abs(y - cy) < 13 + max(z, 0) * 2: return True
        if kind[:4] in ("kelp", "tree") and abs(x - cx) < 23 and cy - 32 < y < cy + 13: return True         # nothing tall grows up into one from below
    if in_quarter(x, y, 1): return True
    if chamber(x, y, 1) or 1358 < x < 1382 and -368 < y < -346 and z > .5: return True          # the shaft down to it stays in plain sight
    if cinder(x, y, 1) and not (x < 1300 and z > -2.4 and z < 1.5): return True          # only the ledges under the arch are planted
    if x < 40 and y > -15: return kind[:4] in ("stag", "fan_")
    return False


# kind, weight, (min, max scale), spacing radius
DRESS = {
    "reef": {
        "top": [("stag_orange_a", .7, (.5, 1.0), 1.4), ("stag_orange_b", .6, (.4, .9), 1.3), ("bush_yellow", 1.5, (.6, 1.1), .9), ("table_purple_a", .8, (.6, 1.1), 1.5), ("table_purple_b", .6, (.6, 1.0), 1.6),
                ("stag_magenta_a", 1.0, (.4, .8), 1.1), ("bush_pink", 1.6, (.6, 1.1), .9), ("finger_coral", 1.3, (.6, 1.1), .9), ("stag_purple_a", .9, (.4, .8), 1.1), ("bush_violet", 1.0, (.5, .9), .8), ("finger_teal", 1.0, (.5, 1.0), .8), ("fan_pink_a", .5, (.5, .9), 1.3), ("weed_a", 1.0, (.5, .9), .8), ("grass_a", 1.6, (.7, 1.3), .6), ("tube_violet", .5, (.7, 1.0), .8)],
        "lip": [("moss_a", 3, (.7, 1.4), 1.0), ("moss_b", 2, (.7, 1.2), 1.5)],
        "wall": [("moss_a", .4, (.6, 1.1), 1.8), ("fan_pink_b", .12, (.3, .6), 1.6), ("bush_yellow", .3, (.3, .6), 1.2), ("bush_violet", .3, (.3, .6), 1.2), (None, 3, (1, 1), 1)],
        "sand": [("boulder_a", .8, (.5, 1.6), 1.8), ("boulder_b", .7, (.5, 1.4), 2.4), ("boulder_c", .8, (.5, 1.4), 1.6), ("grass_a", .8, (.6, 1.2), 1.4), ("bush_yellow", .6, (.4, .9), 1.8), ("finger_coral", .3, (.5, 1), 1.9), ("weed_b", .5, (.5, .9), 1.8), (None, 7, (1, 1), 1)],
    },
    "slope": {
        "top": [("fan_pink_a", 1.0, (.5, 1.0), 1.5), ("fan_pink_b", 1.0, (.5, 1.0), 1.5), ("bush_violet", 1.2, (.6, 1.1), 1.0), ("tube_violet", 1.8, (.7, 1.3), 1.0), ("table_purple_c", .8, (.6, 1.0), 1.7), ("stag_purple_a", 1.0, (.5, .9), 1.3), ("finger_teal", 1.2, (.6, 1.1), 1.0), ("weed_c", 1.0, (.6, 1.0), 1.0), ("grass_b", 1.4, (.7, 1.3), .8)],
        "lip": [("moss_a", 2, (.7, 1.3), .9), (None, 1.5, (1, 1), 1)],
        "wall": [("fan_pink_b", .3, (.3, .7), 1.8), ("moss_a", .6, (.6, 1.1), 1.4), (None, 3, (1, 1), 1)],
        "sand": [("boulder_b", .7, (.6, 1.4), 2.4), ("weed_c", .6, (.5, .9), 2.0), (None, 7, (1, 1), 1)],
    },
    "twilight": {
        "top": [("tube_violet", 1.6, (.8, 1.4), 1.2), ("fan_pink_b", .7, (.5, .9), 1.8), ("bush_violet", 1.0, (.5, 1.0), 1.2), ("grass_b", 1.2, (.6, 1.1), 1.0), (None, 2, (1, 1), 1)],
        "lip": [(None, 1, (1, 1), 1), ("moss_a", .5, (.6, 1.0), 1.2)],
        "wall": [("fan_pink_b", .2, (.3, .6), 2), (None, 3, (1, 1), 1)],
        "sand": [("boulder_b", .8, (.6, 1.4), 2.6), ("tube_violet", .4, (.6, 1.1), 2.4), (None, 7, (1, 1), 1)],
    },
    "backdrop": {
        "top": [("stag_purple_a", 1.2, (.6, 1.0), 1.3), ("stag_magenta_a", 1.3, (.7, 1.2), 1.4), ("bush_yellow", 1.4, (.8, 1.5), 1.1), ("bush_pink", 1.2, (.8, 1.4), 1.1), ("table_purple_a", .8, (.7, 1.1), 1.6), ("weed_a", 1.2, (.5, .9), 1.0), ("stag_orange_b", .5, (.5, .8), 1.4), ("grass_a", 2, (1, 1.8), .8), ("finger_teal", 1.2, (.8, 1.4), 1.0)],
        "lip": [("moss_b", 3, (.9, 1.6), .9), ("moss_a", 2, (.9, 1.6), .8)],
        "wall": [("moss_a", .4, (.7, 1.2), 2), (None, 3, (1, 1), 1)],
    },
}

# hand-placed props reproducing reference 1. (kind, x, y to drop from, z, scale, yaw, tilt)
h = lambda k, a, b, z, s, yaw=0.0, tilt=0.0: (k, OX + a, OY + b, z, s, yaw, tilt)
HERO = [
    h("stag_orange_a", -17.4, 3.5, .2, 2.0), h("bush_yellow", -19.7, 3.5, 1.4, 1.35), h("bush_pink", -16.6, 3.5, 1.7, .8), h("bush_violet", -18.2, 3.5, 2.0, .6), h("finger_coral", -15.3, 3.5, 1.3, .5),
    h("moss_b", -19.6, 3.5, 2.4, 1.5), h("moss_b", -16.2, 3.5, 2.5, 1.3), h("moss_a", -15.0, 3.5, 2.0, 1.2),
    h("stag_purple_a", -19.0, -1.0, 2.0, 1.25), h("bush_pink", -17.0, -1.0, 2.2, 1.0), h("bush_yellow", -15.5, -1.0, 2.0, .7), h("weed_a", -16.2, -1.0, .8, .95), h("moss_b", -17.8, -1.2, 2.7, 1.5), h("moss_b", -15.4, -1.2, 2.5, 1.2),
    h("fan_pink_a", -14.2, -2.5, .4, 1.25, .12, .06), h("fan_pink_b", -11.9, -3.2, .8, 1.15, -.1, -.28), h("bush_pink", -14.4, -3.3, 1.9, .65),
    h("moss_b", -13.2, -3.4, 2.4, 1.4), h("moss_b", -11.0, -3.4, 2.3, 1.3), h("stag_magenta_a", -10.4, -4.0, 1.0, .95), h("weed_b", -9.3, -7, -1.0, 1.15), h("weed_a", -8.0, -7, -.5, .8),
    h("bush_yellow", -9.0, -6, 1.4, 1.1), h("finger_coral", -10.2, -7.5, 3.4, 1.35), h("finger_coral", -6.6, -7.5, 3.0, 1.15), h("stag_magenta_a", -12.2, -7.5, 3.6, .55), h("bush_violet", -8.6, -7.5, 2.8, .8),
    h("weed_a", -5.4, -7.5, .6, 1.1), h("weed_a", -4.4, -7.5, .8, .95), h("boulder_b", -7.0, -7, -1.4, 1.2), h("boulder_a", -3.2, -7.5, .4, 1.3), h("bush_yellow", -3.8, -7.5, 2.8, .7), h("grass_a", -1.0, -7.5, 3.0, 1.2), h("bush_yellow", -.4, -7.5, 3.0, .6), h("bush_yellow", .5, -7.5, 2.8, .45),
    h("boulder_b", -14.6, -7.5, 4.6, 1.25), h("boulder_b", -11.4, -7.5, 4.8, 1.3), h("boulder_b", -7.6, -7.5, 4.9, 1.6), h("boulder_a", -17.4, -7.0, 3.8, 1.3), h("boulder_a", 2.9, -7.5, -1.0, .9), h("finger_teal", -17.6, -6.2, 3.6, .7), h("grass_a", -9.9, -7.5, 5.0, .9), h("bush_yellow", -5.6, -7.5, 5.0, .55),
    h("fan_pink_b", 6.2, -7, .3, .98, .1), h("bush_yellow", 6.4, -7.5, 1.9, .9), h("bush_yellow", 5.2, -7.5, 2.2, .6), h("weed_b", 7.9, -7, -1.5, .95), h("boulder_a", 8.6, -7.5, .8, 1.1), h("boulder_c", 10.4, -7.5, 2.0, 1.2),
    h("table_purple_b", 9.3, -6.5, .2, .95), h("table_purple_a", 13.3, -5.8, 1.6, 1.55, .3), h("table_purple_c", 10.6, -5.5, -1.4, 1.0, .5), h("table_purple_a", 17.6, -3.0, 1.0, 1.35, 1.0), h("table_purple_b", 19.6, -1.5, .2, 1.15, 2.0),
    h("stag_orange_b", 14.2, -4.5, -.4, 1.35), h("stag_orange_b", 11.6, -5.5, -1.2, .85), h("fan_pink_a", 18.3, -1.5, -.4, 1.45, -.1), h("weed_b", 15.7, -3.5, -1.8, .9), h("bush_yellow", 13.8, -5.5, .4, .9), h("bush_pink", 16.9, -5, 3.0, .85), h("bush_yellow", 18.5, -5, 3.0, 1.1), h("stag_magenta_a", 12.6, -7, 3.6, .55), h("weed_c", 12.8, -7.2, 4.4, .9), h("bush_violet", 9.7, -7.5, 3.8, .7),
    h("boulder_b", 17.2, -7, 3.6, 1.5), h("boulder_b", 13.2, -7.2, 3.2, .9), h("boulder_b", 9.8, -7.8, 5.2, 1.7), h("moss_b", 9.6, -7.5, 5.8, 1.4),
    h("stag_orange_b", 17.4, 3.5, .8, .75), h("stag_magenta_a", 19.4, 3.5, .6, .8), h("bush_yellow", 18.6, 3.5, 1.6, .8), h("moss_b", 16.6, 3.5, 2.2, 1.3), h("moss_b", 18.8, 3.5, 2.4, 1.3),
    h("finger_teal", 1.6, -7.5, 1.0, .0001),
]


DRESS.update(Q.DRESS); HERO = [p for p in HERO + Q.PLACE if not any(abs(p[1] - cx) < 21 and abs(p[2] - cy) < 13 for cx, cy in PLACES.values()) and not (cinder(p[1], p[2]) or chamber(p[1], p[2], 1) or p[1] in (1262, 1284, 1282))]


def arch_a(x, y):   # hanging double arch, reference 1 left background (traced from the painting)
    return CUT(U(box(x, y, -11, .6, 10, 3.7, .8), box(x, y, -11, -3.4, 10, 2.5, .8), box(x, y, -8, 3, 3, 4.6, .6), box(x, y, -13, -14, -4.6, 1.4, 1), box(x, y, -10, -20, -5.6, 1, 1), box(x, y, 5, -3.9, 13, -2.2, .6), box(x, y, 1.6, -5.2, 6, -2, .8)),
               ell(x, y, -1.2, -.9, 2.5, 2.7), ell(x, y, 5.3, -.7, 2.2, 2.4), box(x, y, -3.6, -9, 1.3, -1.2, .8))
def arch_b(x, y):   # smaller twin arch
    return CUT(U(box(x, y, -9, -4, 9, 8, 1.5), box(x, y, 6, 5, 13, 8.5, 1)), ell(x, y, -3.4, 2.6, 3.1, 3.7), ell(x, y, 4.0, 2.4, 2.9, 3.3))
def mound(x, y):
    return U(box(x, y, -8, -4, 7, 2.2, 1), box(x, y, -4, -4, 4, 4.2, 1), box(x, y, 3, -4, 11, 1, 1))
def shelf(x, y):
    return U(box(x, y, -4, -4, 5, 9, 1.2), box(x, y, -9, 5.5, 6, 8.6, 1), box(x, y, -6, -4, 9, 2.6, 1), box(x, y, 3, 10, 6, 6, .6))
def spire(x, y):
    return U(cap(x, y, [(0, -4), (.6, 9), (-.4, 17)], [5, 3, 1.4]), cap(x, y, [(4, -4), (4.6, 7)], [3.4, 1.6]), box(x, y, -7, 5, 2, 7, .8))
def cliff(x, y):
    return U(box(x, y, -16, -4, 16, 14, 2), box(x, y, -10, 10, 8, 20, 2), box(x, y, 8, 4, 22, 9, 1.5))
def mesa(x, y):     # a stepped cliff that runs down out of sight
    return U(box(x, y, -8, -40, 7, 2, 1), box(x, y, -11, -40, 3, -4, 1), box(x, y, 2, -40, 12, -7, 1), box(x, y, -14, -40, -4, -13, 1.2), box(x, y, -5, -4, 1, 5, .8), box(x, y, 8, -40, 16, -17, 1))
def arcade(x, y):   # two storeys of a drowned aqueduct
    a = U(box(x, y, -14, -30, 14, 6.5, .5), box(x, y, -15, 5.4, 15, 7.2, .3), box(x, y, -14.6, -3.2, 14.6, -2, .3), box(x, y, 6, 6, 13, 10, .4))
    holes = [U(box(x, y, c - 2.7, -30, c + 2.7, 1.2 - 5.6, .2), ell(x, y, c, -5.6, 2.7, 2.6)) for c in (-9.2, -.0, 9.2)] + [U(box(x, y, c - 1.7, -1.6, c + 1.7, 2.6, .2), ell(x, y, c, 2.6, 1.7, 1.8)) for c in (-10.5, -5.2, 0, 5.2, 10.5)]
    return CUT(a, *holes, ell(x, y, -15, 9, 5, 4.5))
BACKDROPS = [("arcade", 32, 12, arcade, 95, -24), ("mesa", 34, 7, mesa, 83, -40), ("arch_a", 32, 6, arch_a, 21, -20), ("arch_b", 28, 10, arch_b, 33, -3), ("mound", 26, 6, mound, 45, -3), ("shelf", 24, 12, shelf, 57, -3), ("spire", 20, 20, spire, 69, -3), ("cliff", 46, 22, cliff, 71, -3)]

# parallax compositions: (piece, x, y offset from sea floor, z, scale, flip)
LAYERS = [
    # behind the Overlook, matching reference 1
    ["arch_a", 92.8, 13.6, -15, 1.12, 0], ["mound", 101.5, -1.6, -13, .72, 0], ["mound", 85.0, -1.2, -19, .9, 1], ["mound", 110.5, -2.4, -22, .8, 1],
    ["arch_b", 114.5, 4.4, -32, 1.75, 0], ["cliff", 70.0, 0, -44, 1.3, 0], ["spire", 126.0, 1, -40, 1.3, 1], ["mound", 104.0, -1, -36, 1.4, 1], ["cliff", 141, -2, -62, 1.6, 1],
]
_r = np.random.default_rng(7)
for _x in np.arange(40, 446, 11.0):
    if 74 < _x < 128: continue
    LAYERS.append([str(_r.choice(["arch_a", "arch_b", "mound", "shelf", "mound", "spire"])), float(_x + _r.uniform(-4, 4)), (lambda k: k)(0.0), float(-_r.uniform(17, 26)), float(_r.uniform(.8, 1.2)), int(_r.integers(2))])
for _x in np.arange(-10, 470, 19.0):
    if 88 < _x < 132: continue
    LAYERS.append([str(_r.choice(["arch_a", "arch_b", "cliff", "spire", "shelf"])), float(_x + _r.uniform(-6, 6)), float(_r.uniform(-2, 2)), float(-_r.uniform(34, 66)), float(_r.uniform(1.3, 2.1)), int(_r.integers(2))])

_r = np.random.default_rng(23)
for _x in np.arange(462, 610, 13.0):
    LAYERS.append([str(_r.choice(["mound", "shelf", "spire", "cliff"])), float(_x + _r.uniform(-4, 4)), 0.0, float(-_r.uniform(18, 40)), float(_r.uniform(1.0, 1.7)), int(_r.integers(2))])

_r = np.random.default_rng(31)
for _x in np.arange(616, 1600, 12.0):       # the last flag strips reef growth from pieces standing in the deep
    _d = _x > 1010; _k = ["mound", "shelf", "spire", "cliff", "arch_b"] if _d else ["arch_a", "arch_b", "mound", "shelf", "mound"]
    LAYERS.append([str(_r.choice(_k)), float(_x + _r.uniform(-4, 4)), float(_r.uniform(-2, 0)), float(-_r.uniform(17, 27)), float(_r.uniform(.8, 1.3)), int(_r.integers(2)), int(_d)])
    if _r.random() < .7: LAYERS.append([str(_r.choice(_k)), float(_x + _r.uniform(-6, 6)), float(_r.uniform(-2, 1)), float(-_r.uniform(34, 62)), float(_r.uniform(1.4, 2.3)), int(_r.integers(2)), int(_d)])

# canyon walls far behind the Emperor: tall pieces whose feet are lost in the dark
for _x, _t, _z, _s, _f in [(1450, -292, -22, 1.5, 0), (1486, -324, -20, 1.2, 1), (1492, -330, -46, 2.2, 0), (1530, -330, -24, 1.4, 0), (1550, -318, -40, 2.0, 1), (1574, -300, -26, 1.5, 1), (1462, -286, -58, 2.6, 0), (1566, -290, -62, 2.6, 1)]:
    LAYERS.append(["mesa", float(_x), float(_t - 3 * _s - float(np.interp(_x, [1420, 1436, 1452, 1470, 1600], [-354, -372, -430, -478, -482]))), float(_z), float(_s), int(_f), 1])
_at = lambda k, x, t, z, s, f=0: LAYERS.append([k, float(x), float(t - (3 * s if k == "mesa" else 0) - float(bed(np.arange(X0, X1 + 1, 1.0))[int(x)])), float(z), float(s), int(f), 1])
for _x, _t, _z, _s, _f in [(808, -262, -20, 1.5, 0), (838, -272, -30, 1.5, 1), (862, -279, -22, .9, 0), (884, -281, -38, 1.5, 0), (908, -279, -26, 1.1, 1), (934, -276, -34, 1.6, 0), (960, -268, -22, 1.4, 1), (985, -258, -40, 2.2, 0), (850, -258, -58, 2.4, 1), (916, -262, -62, 2.4, 0), (790, -250, -46, 2.2, 1),
                           (1062, -362, -24, 1.6, 0), (1086, -372, -34, 1.5, 1), (1142, -377, -30, 1.2, 0), (1186, -370, -24, 1.3, 1), (1214, -358, -34, 2.0, 0), (1110, -358, -60, 2.4, 0), (1168, -352, -62, 2.6, 1), (1050, -350, -52, 2.2, 1),
                           (1268, -444, -20, 1.6, 0), (1296, -452, -34, 1.7, 1), (1322, -456, -26, 1.1, 0), (1350, -456, -40, 1.5, 1), (1378, -452, -24, 1.4, 0), (1406, -440, -36, 2.0, 1), (1290, -434, -58, 2.6, 1), (1386, -430, -62, 2.8, 0), (1336, -444, -64, 2.0, 0)]: _at("mesa", _x, _t, _z, _s, _f)
for _x, _t, _z, _s in [(1290, -444, -15, 1.0), (1311, -450, -20, .9), (1358, -451, -18, .8), (1388, -442, -22, 1.2), (1274, -436, -30, 1.4)]: _at("spire", _x, _t - 15 * _s, _z, _s)
LAYERS[:] = [l for l in LAYERS if not (1000 < l[1] < 1104 and l[2] > -8 and l[0] in ("mound", "shelf", "spire", "cliff", "arch_b"))]
for _x, _t, _z, _s, _f in [(1011, -119, -16, .85, 0), (1037, -121, -30, 1.1, 1), (1062, -112, -24, 1.0, 0), (1090, -112, -34, 1.3, 1), (1022, -108, -52, 1.7, 0), (1070, -100, -58, 1.9, 1), (1108, -118, -20, 1.1, 0)]: _at("arcade", _x, _t - 7 * _s, _z, _s, _f)
for _l in LAYERS:                       # hanging arches ride above the sea floor
    if _l[0] == "arch_a" and _l[1] != 92.8: _l[2] = 11.0 * _l[4]
_by = bed(np.arange(X0, X1 + 1, 1.0))
LAYERS = [l for l in LAYERS if not any(abs(l[1] - PLACES[k][0]) < 21 + 11 * l[4] and l[3] > -20 for k in ("reef", "trees", "kelp")) and not any(abs(l[1] - cx) < 34 + abs(l[3]) * .7 and cy - 70 < l[2] + float(_by[int(l[1] - X0)]) < cy + 22 for cx, cy in STAGES[1:]) and not (1240 < l[1] < 1430 and l[3] > -70)]          # nothing looms behind the paintings
