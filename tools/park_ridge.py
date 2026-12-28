"""Forest trails north of the park. X east, Z south, widths in metres.

See docs/park_ridge.md. Mapped junctions are shared by the summer and
ski circuits. Controls follow the published race tracks through the woods.
A race line alone cannot establish a built sidewalk or a permanent fixture.
"""
import math

import numpy as np
from scipy import ndimage as nd
from scipy.interpolate import CubicHermiteSpline
from scipy.spatial import cKDTree
import shapely
from shapely.geometry import LineString, Point, Polygon


def _curve(points, step=2.3):
    """Preserve the surveyed junctions, limit overshoot at narrow hairpins."""
    p = np.asarray(points, dtype=float)
    a = np.diff(p, axis=0)
    lengths = np.linalg.norm(a, axis=1)
    assert np.min(lengths) > .05
    axes = a / lengths[:, None]
    slope = (axes[:-1] + axes[1:]) * .5
    scale = np.minimum(lengths[:-1], lengths[1:]) / np.maximum(lengths[:-1], lengths[1:])
    slope *= np.minimum(1., .26 + scale * 1.4)[:, None]
    distances = np.r_[0., np.cumsum(lengths)]
    spline = CubicHermiteSpline(distances, p, np.vstack((axes[0], slope, axes[-1])))
    spans = [np.linspace(s, s + d, int(math.ceil(d/step)), endpoint=False)
             for s, d in zip(distances, lengths)]
    return [tuple(q) for q in spline(np.concatenate(spans + [distances[-1:]])).round(2).tolist()]


def _lane(name, width, controls, surface="dirt"):
    return name, width, surface, _curve(controls)


# Existing landings, forest fork and viewpoint terraces remain in place.
WHITE_FORK = (446.94, -311.33)
HILL = (565.84, -470.66)
JUNCTION = (283.69, -463.26)
LARCH = (281.22, -368.52)
CLEARING = (242.38, -463.25)
NORTH_RIM = (185.72, -473.9)
PINES = (64.05, -362.03)
PINES_TOP = (112.02, -401.7)
PACER = (137.58, -383.58)
SKI_END = (179.16, -521.26)
PLATEAU = (260.78, -1074.24)
WEST_RIM = (249.72, -1060.97)
SUMMIT = (1296.4, -680.32)
BLACK_ENTRY = (1306.1, -646.55)
BLACK_EAST = (1311.9, -638.85)
TURNOUT = (1312.74, -621.66)
BLACK_NORTH = (1337.92, -885.6)
BLACK_TRAIL = (1174.06, -524.17)
RIDGE_TURN = (990.66, -1074.08)

# White rotunda, Pacer 216767 and the lower switchback in the 3 km
# Leninogorsk Trail plan. The line through the rides follows park_family.
FOREST = [
    _lane("ridge", 2.13, [
        PINES_TOP, (121.25,-395.2), PACER, (154.2,-391.2), (168.01,-397.4),
        (177.7,-405.7), (181.85,-422.28), (184.6,-451.3), NORTH_RIM,
        (194.42,-481.06), (205.12,-478.9), (227.71,-469.82), CLEARING,
        (242.72,-441.63), (255.17,-412.6), (272.68,-389.12), LARCH,
        (294.78,-360.62), (322.44,-360.62), (345.62,-366.37), (366.67,-370.18),
        (388.85,-351.06), (392.98,-334.38), (402.65,-324.82), (413.74,-317.7),
        (435.72,-312.55)
    ]),
    _lane("fir_triangle", 1.56, [
        (72.81,-374.18), (82.24,-382.2), (100.3,-387.9), (118.21,-389.11), PACER
    ]),
    _lane("hill_bend", 2.28, [
        NORTH_RIM, (188.75,-489.23), (185.84,-500.32), SKI_END
    ]),
    _lane("hill_meadow", 1.86, [
        SKI_END, (183.23,-525.93), (195.68,-531.46), (209.52,-534.22),
        (226.12,-519.02), (237.19,-505.2), (239.95,-487.23), CLEARING
    ]),
    _lane("north_switch", 1.97, [
        (251.02,-286.84), (240.8,-274.25), (230.51,-269.74), (217.03,-271.2),
        (196.2,-282.48), (181.8,-300.9), (177.39,-317.32), (187.67,-346.1),
        (203.7,-377.8), (219.54,-408.81), (229.82,-440.16), (227.71,-469.82)
    ]),
    _lane("north_pacer", 2.26, [
        (266.24,-326.92), (272.73,-347.16), LARCH
    ]),
    _lane("birch_hollow", 2.54, [
        (304.74,-284.53), (305.81,-303.35), (299.87,-324.12), (291.6,-347.2),
        (285.04,-358.29), LARCH, (278.3,-387.), (277.94,-414.4),
        (278.65,-441.71), JUNCTION
    ]),
    _lane("hillside_cross", 1.92, [
        JUNCTION, (323.79,-468.04), (355.64,-463.26), (395.75,-470.38),
        (426.18,-489.5), (474.6,-503.85), (492.59,-520.53), (524.44,-513.3),
        (539.7,-501.4), (545.2,-503.85), (562.85,-485.7), HILL
    ]),
    # The old chord of east_ridge ran over several private roofs. The
    # published A15 goes along the upper forest edge and down from the north.
    _lane("east_ridge", 2.24, [
        WHITE_FORK, (449.71,-322.48), (461.23,-335.6), (477.6,-350.22),
        (493.47,-370.16), (496.72,-382.08), (500.91,-410.77), (514.7,-441.8),
        (529.92,-453.7), (549.3,-462.15), HILL, (585.74,-471.21), (613.34,-471.17),
        (635.08,-475.16), (651.71,-487.06), (659.97,-503.85), (674.26,-512.39),
        (695.5,-516.3), (725.62,-526.33), (748.44,-543.65), (767.61,-550.03),
        (788.6,-562.34), (813.25,-569.63), (830.14,-573.28),
        (853.72,-577.8), (871.7,-589.69), (899.36,-584.91), (927.17,-598.53),
        (967.13,-620.72), (978.22,-635.06), (1021.09,-656.52), (1060.8,-667.78),
        (1104.07,-677.99), (1140.05,-682.77), (1159.46,-697.11), (1177.44,-697.11),
        (1199.56,-716.13), (1223.09,-711.35), (1250.91,-697.28),
        (1282.54,-677.99), SUMMIT
    ]),
    # A second track is visible across the meadow to OSM 96557050.
    _lane("ridge_drop", 1.71, [
        HILL, (571.35,-449.74), (577.29,-414.18), (586.65,-379.26), (591.8,-366.12), (591.84,-355.44)
    ]),
    _lane("black_approach", 2.37, [
        SUMMIT, (1299.23,-668.2), (1301.91,-657.1), (1304.34,-650.25), BLACK_ENTRY
    ]),
    # Continuous gap round the iron parapet, with no passage through the wall.
    _lane("lookout_apron", 2.84, [
        BLACK_ENTRY, (1305.9,-642.36), (1302.53,-638.2), (1296.7,-636.63)
    ], "stone"),
    _lane("black_lane", 2.79, [
        BLACK_EAST, (1308.68,-640.8), (1305.9,-642.36)
    ], "stone"),
    _lane("black_turn", 3.06, [
        TURNOUT, (1314.38,-627.19), (1315.4,-632.67), BLACK_EAST
    ]),
    # Worn shortcut on the south side. It starts at the lower road bend,
    # goes through breaks in three planted rows, then below the parapet.
    _lane("black_shortcut", 1.59, [
        BLACK_TRAIL, (1173.43,-533.1), (1177.36,-540.33), (1189.57,-546.32),
        (1199.09,-552.94), (1209.43,-559.34), (1219.57,-566.57), (1226.81,-571.12),
        (1235.7,-577.11), (1246.05,-581.86), (1256.18,-590.96), (1264.46,-595.71),
        (1272.11,-602.94), (1284.48,-615.75), (1292.29,-616.89),
        (1302.15,-616.17), (1307.13,-617.09), TURNOUT
    ]),
    # Upper return leg from the eastern bend to the northern service road.
    _lane("black_north", 2.31, [
        SUMMIT, (1303.3,-701.89), (1308.85,-771.06), (1325.48,-841.5), BLACK_NORTH
    ]),
    _lane("spruce_loop", 2.12, [
        BLACK_NORTH, (1318.52,-883.15), (1289.5,-864.14), (1272.87,-859.35),
        (1231.41,-818.77), (1194.01,-809.2), (1155.27,-780.62), (1117.93,-794.86),
        (1075.06,-794.86), (1039.68,-789.61), (1010.,-782.96), (993.43,-782.96),
        (975.44,-804.42), (958.81,-818.77), (956.04,-828.33), (963.,-930.97),
        (971.25,-976.22), (992.01,-1045.5), (993.43,-1064.52), RIDGE_TURN
    ]),
    _lane("north_east", 2.29, [
        RIDGE_TURN, (980.99,-1085.98), (974.03,-1100.32), (975.44,-1136.13),
        (1001.75,-1212.52), (1012.78,-1269.79), (1036.47,-1354.22), (1063.97,-1446.27),
        (1091.63,-1470.18), (1099.01,-1505.86)
    ]),
    # The far north leg follows 330917937 until its turn, then crosses
    # to 314860939. Join the service road 14 m south of the GPX turn so
    # the connection is walkable inside the northern boundary Z = -1820.
    _lane("outer_forest", 2.13, [
        (1111.62,-1677.31), (1066.74,-1689.68), (1044.63,-1687.35),
        (1003.1,-1696.8), (958.81,-1689.68), (924.25,-1711.15), (879.96,-1718.37),
        (852.3,-1727.83), (790.08,-1735.05), (741.59,-1749.4), (653.07,-1763.63),
        (615.74,-1777.98), (581.11,-1777.98), (545.2,-1787.54), (507.81,-1789.88),
        (458.03,-1804.22), (408.19,-1811.34), (350.98,-1816.5)
    ]),
    _lane("outer_west", 2.49, [
        (-842.5,-1173.17), (-842.5,-1181.5), (-842.5,-1224.42), (-794.08,-1317.5), (-796.78,-1346.08),
        (-802.33,-1369.98), (-788.53,-1453.5), (-791.3,-1482.07), (-795.43,-1529.78),
        (-792.7,-1544.28)
    ]),
    _lane("fir_return", 2.08, [
        HILL, (577.74,-552.77), (597.75,-637.4), (603.29,-677.99), (601.88,-694.67),
        (585.31,-706.68), (576.99,-749.6), (572.86,-797.3), (563.13,-833.11),
        (549.33,-852.13), (539.66,-856.91), (512.,-856.91), (502.26,-864.14),
        (478.79,-930.97), (444.17,-959.54), (431.73,-964.33), (399.87,-990.57),
        (381.89,-997.69), (354.23,-1000.13), (332.,-1017.16), (310.3,-1043.07),
        (302.14,-1048.25), (273.46,-1053.41), PLATEAU
    ]),
    _lane("birch_basin", 2.68, [
        JUNCTION, (296.13,-520.53), (307.16,-568.28), (325.2,-604.04),
        (344.44,-671.15), (354.43,-720.95), (356.11,-758.97), (348.98,-794.78),
        (345.77,-828.17), (340.4,-858.86), (327.68,-883.39), (278.23,-940.26),
        (268.4,-980.6), (266.15,-1002.17), (259.2,-1022.46), (256.71,-1048.06), WEST_RIM
    ])
]

# Published 3 km loop, longer ski course, night trail and summer
# cross-country course. Shared stretches occur only once here.
NORTH_LINK = (132.4, -846.81)
EAST_BEND = (49.9, -797.3)
EAST_FORK = (51.26, -723.36)
BIRCH_TURN = (-35.91, -613.6)
CENTRE = (-304.29, -539.6)
JUMP_TURN = (-323.66, -363.03)
WEST_SPLIT = (-658.2, -416.8)
WEST_TURN = (-773.29, -516.)
WEST_TOP = (-914.41, -953.14)
WEST_RIDE = (-1087.16, -659.32)
OUTER_TURN = (-1208.73, -946.0)
UPPER_FORK = (-512.94, -1061.88)
NORTH_WEST = (-298.15, -1103.32)
UPPER_SKI = [
    _lane("pines_climb", 2.43, [
        PINES, (43.21,-375.54), (12.51,-396.43), (.06,-413.11), (.06,-441.8),
        (-19.28,-472.82), (-20.7,-496.62), (-15.15,-527.64), (-17.92,-556.33),
        (-26.04,-581.17), BIRCH_TURN
    ]),
    _lane("ski_cross", 2.91, [
        BIRCH_TURN, (7.2,-661.28), (48.49,-706.68), EAST_FORK, (31.92,-756.72),
        (36.04,-771.06), EAST_BEND, (84.23,-815.61), NORTH_LINK
    ]),
    _lane("spruce_bend", 2.47, [
        EAST_BEND, (67.89,-792.52), (83.11,-773.4), (109.35,-761.5),
        (137.01,-763.94), (162.83,-752.3)
    ]),
    _lane("ski_north_loop", 3.18, [
        WEST_RIM, (230.04,-1069.13), (204.83,-1074.08), (149.49,-1054.99),
        (124.59,-1062.15), (87.24,-1081.24), (41.58,-1076.47), (16.68,-1081.24),
        (-1.31,-1071.7), (-10.88,-1042.43), (-12.38,-1026.36), (4.23,-985.8),
        (48.3,-968.47), (91.39,-954.78), (105.22,-933.3), (90.,-914.21),
        (63.72,-902.28), (37.43,-835.47), (22.21,-818.77), (-34.51,-828.31),
        (-45.58,-837.86), (-48.35,-854.56), (-19.29,-878.42), (-24.83,-902.28),
        (-48.35,-923.76), (-64.95,-928.53), (-87.08,-918.99), (-118.9,-885.58),
        (-124.44,-847.4), (-111.99,-825.93), (-76.01,-815.61), (-15.14,-804.45),
        (10.13,-798.01), EAST_BEND
    ]),
    _lane("summer_cut", 1.94, [
        (63.72,-902.28), (43.21,-899.1), (12.42,-901.7), (-24.83,-902.28)
    ]),
    _lane("ski_west", 3.08, [
        (-708.27,-367.8), (-755.31,-403.59), (-766.38,-415.52),
        (-773.29,-434.61), (-771.9,-494.6), WEST_TURN, (-784.3,-542.4),
        (-810.77,-572.83), (-840.35,-597.1), (-877.92,-608.54), (-897.81,-604.16),
        (-922.89,-586.67), (-940.73,-582.86), (-966.75,-582.86), (-1010.4,-592.1),
        (-1054.23,-626.04), WEST_RIDE
    ]),
    _lane("ski_west_loop", 3.15, [
        WEST_RIDE, (-1102.61,-687.3), (-1115.01,-709.03), (-1108.62,-764.5),
        (-1114.4,-835.12), (-1112.8,-859.4), (-1105.31,-879.77), (-1096.3,-897.45),
        (-1075.1,-914.52), (-1046.4,-920.1), (-1037.9,-910.24),
        (-1034.84,-883.68), (-1041.12,-828.3), (-1055.75,-754.7), (-1057.1,-718.33),
        (-1049.16,-685.37), (-1034.4,-668.21), (-1014.41,-658.21), (-988.7,-654.03),
        (-961.6,-671.6), (-943.43,-678.62), (-930.7,-692.71), (-914.74,-727.4),
        (-914.86,-741.43), (-925.08,-753.15), (-976.63,-797.32), (-989.1,-821.51),
        (-1004.42,-858.86), (-1006.1,-875.18), (-1001.28,-895.4),
        (-987.52,-916.68), (-954.98,-933.48), (-930.1,-950.14), WEST_TOP
    ]),
    _lane("ski_inside_bend", 3.04, [
        WEST_TOP, (-894.1,-919.2), (-887.7,-895.), (-894.9,-846.66),
        (-902.7,-785.8), (-902.6,-764.37), (-894.23,-700.93), (-887.83,-660.87),
        (-877.,-644.68), (-863.4,-636.3), (-850.7,-631.02), (-819.4,-634.19),
        (-790.7,-645.2), (-782.8,-651.46), (-772.01,-674.3),
        (-771.53,-717.81), (-768.27,-747.94), (-767.17,-778.99), (-756.72,-793.7),
        (-739.2,-799.1), (-721.55,-798.51), (-687.11,-800.7), (-668.14,-792.1),
        (-662.2,-782.6), (-665.06,-763.4), (-679.91,-702.73), (-688.61,-667.08),
        (-698.7,-638.48), (-722.3,-612.45), (-742.1,-603.65), (-776.71,-592.13),
        (-784.44,-581.01), (-777.73,-543.9), WEST_TURN
    ]),
    _lane("ski_south_return", 2.81, [
        WEST_TURN, (-755.2,-509.4), (-731.8,-480.83), (-686.04,-433.38), WEST_SPLIT,
        (-654.31,-377.34)
    ]),
    _lane("jump_serpentine", 2.84, [
        WEST_SPLIT, (-642.02,-431.73), (-621.18,-456.8), (-605.15,-494.04),
        (-581.07,-531.61), (-564.26,-554.82), (-547.86,-596.74), (-496.6,-630.27),
        (-459.61,-636.77), (-421.89,-627.88), (-395.6,-613.57), (-348.8,-571.), CENTRE,
        (-308.74,-492.13), (-311.21,-456.08), (-321.38,-382.12), JUMP_TURN,
        (-324.72,-327.02)
    ]),
    _lane("jump_bypass", 2.62, [
        JUMP_TURN, (-304.29,-351.1), (-289.07,-348.71), (-265.55,-386.89),
        (-236.5,-441.77), (-203.3,-451.31), (-145.19,-510.96), (-109.22,-520.51),
        (-94.,-568.23), (-56.65,-592.09), BIRCH_TURN
    ]),
    _lane("ski_larch", 2.75, [
        BIRCH_TURN, (-49.73,-608.79), (-80.17,-604.02), (-168.71,-625.5),
        (-185.31,-620.72), (-193.61,-601.64), (-186.69,-587.32), (-160.41,-575.39),
        (-157.64,-556.3), (-170.09,-544.37), (-183.93,-537.21), (-235.32,-562.7),
        (-311.24,-599.64), (-349.95,-618.34), (-383.15,-623.11), (-325.04,-670.83),
        (-297.37,-706.62), (-290.46,-730.49), (-304.29,-797.3), (-305.67,-854.56),
        (-320.89,-864.11), (-419.53,-879.61), (-563.,-902.28), (-761.83,-933.25),
        (-837.24,-955.5), (-896.42,-966.71), WEST_TOP
    ]),
    _lane("ridge_west_verge", 2.29, [
        WEST_RIM, (236.8,-1067.01), (223.28,-1098.44), (188.3,-1105.36),
        (112.51,-1111.2), (52.91,-1115.3), (0.,-1110.41), (-32.89,-1119.3),
        (-56.65,-1117.2), (-181.1,-1124.2), (-243.1,-1112.01), NORTH_WEST,
        (-336.1,-1107.1), (-393.75,-1091.03), (-417.96,-1091.18),
        (-488.1,-1067.51), UPPER_FORK, (-588.2,-1045.4), (-648.83,-1016.98),
        (-714.41,-962.04), (-761.83,-933.25)
    ]),
    _lane("ski_powerline", 2.61, [
        UPPER_FORK, (-512.98,-1093.18), (-519.8,-1107.33), (-524.11,-1122.21),
        (-570.93,-1102.72), (-656.68,-1075.5), (-761.69,-1052.59),
        (-815.21,-1036.21), (-961.2,-1010.42), (-1049.2,-986.36),
        (-1128.77,-968.78), OUTER_TURN
    ]),
    _lane("ski_west_verge", 2.36, [
        (-1261.94,-660.75), (-1197.73,-666.1), (-1172.1,-657.42),
        (-1146.79,-661.3), WEST_RIDE
    ]),
]
PATHS = FOREST + UPPER_SKI


def routes(roads):
    """Run after park_family.lanes. Let masks, elevations and navigation agree."""
    # Do not add a regular row of park benches along the wild routes.
    # Whole 3/9/15 km circuits would lay the same trail down multiple times.
    names = {name for name, *_ in PATHS}
    roads[:] = [r for r in roads if r["id"] not in names]
    for road in roads:
        key = road["id"]
        if key == "upper":
            # The stone fair_pines walk takes over from NORTH onwards.
            stop = min(range(len(road["pts"])), key=lambda i: math.dist(road["pts"][i], PINES))
            if stop > 0:
                road["pts"] = road["pts"][:stop] + [PINES]
        if key == 96557050:
            # Join on the trail above the columns. Preserve the stair landing.
            p = road["pts"]
            road["pts"] = [q for q in p if q[0] > WHITE_FORK[0]] + [WHITE_FORK] + [
                q for q in p if q[0] < WHITE_FORK[0]]
        if key in (31110114, 27913888):
            # Service road in the firebreak. The west arm is marked ground
            # in OSM. Its surface continues east to the first buildings.
            road["surf"] = "dirt"
    for name, width, surface, points in PATHS:
        if all(x < -1116 or z < -1266 for x, z in points):
            continue
        roads.append(dict(id=name, name="", w=width, kind="trail", surf=surface, pts=points))


# At the Black Rotunda the retaining edge is a broken arc on the uphill
# side and straight on the downhill side. The entrance faces the bend.
BLACK_WALL = [
    (1301.76,-652.77), (1296.48,-651.91), (1290.44,-650.25), (1285.21,-647.78),
    (1283.14,-641.89), (1282.67,-636.08), (1282.91,-632.18), (1284.79,-629.08),
    (1293.07,-625.57), (1306.,-619.89), (1312.2,-633.01)
]
BLACK_APRON = Polygon(BLACK_WALL + [(1309.65,-637.41), (1308.48,-643.47), (1305.38,-646.64)])
BLACK_PULL_OFF = Polygon([
    (1312.2,-633.01), (1306.,-619.89), (1313.01,-616.28), (1325.3,-614.45),
    (1331.83,-616.64), (1335.47,-618.88), (1345.19,-617.31), (1314.73,-638.11)
])
WHITE_APRON = Polygon([
    (408.74,-306.59), (410.24,-313.68), (421.62,-312.91), (441.47,-310.25),
    (438.28,-293.14), (430.72,-290.46), (413.41,-293.31), (407.65,-298.13)
])
WHITE_APRON = WHITE_APRON.union(Point(422.,-297.).buffer(10.97)).union(Polygon([
    (402.25,-304.89), (412.19,-305.91), (412.87,-300.22), (402.41,-301.32)
]))
# At the gates on Shkolnaya, +u follows the lots east, +v faces the street.
# Keep the front and back ridges of the attic house at No. 24 distinct.
_GATE_ORIGIN = np.array((1154.49, -464.83))
_CA, _SA = math.cos(.426), math.sin(.426)
_GATE_FRAME = np.array([[_CA, -_SA], [_SA, _CA]])


def _local(points):
    return np.asarray(points, dtype=float) @ _GATE_FRAME + _GATE_ORIGIN


_HOMES = {
    527846495: (26, "a4c699", "377757", [
        (-49.96,-11.72), (-38.6,-11.72), (-38.6,-1.62), (-49.96,-1.62)
    ]),
    # The street changes bearing by 40 degrees between the garage bays.
    528049922: (20, "d3c7ac", "a74640", [
        (49.575,-8.673), (57.736,-1.91), (49.645,7.853), (41.484,1.09),
        (42.849,-.558), (40.593,-2.428), (43.758,-6.247), (46.014,-4.377)
    ]),
    527846496: (24, "dedbd1", "9e413d", [
        (-19.56,-10.26), (-19.2,-10.26), (-19.2,-15.64), (-11.75,-15.64),
        (-11.75,-10.26), (-9.72,-10.26), (-9.72,-15.26), (-7.06,-15.26),
        (-7.06,-2.96), (-9.72,-2.96), (-9.72,-2.3), (-19.56,-2.3)
    ]),
    528049921: (22, "d8ccae", "aab1b4", [
        (13.94,-15.49), (21.84,-15.49), (21.84,-10.26), (25.54,-10.26),
        (25.54,-3.86), (21.84,-3.86), (21.84,-3.61), (13.94,-3.61)
    ])
}


def entry_houses(bl):
    for b in bl:
        if b['id'] not in _HOMES:
            continue
        number, wall, roof, outline = _HOMES[b['id']]
        b.update(ridge_home=number, kind="house", lv=1, roof=roof, hip=False,
                 poly=_local(outline).round(3).tolist())
        b.setdefault("survey", {}).update(wall=wall, roof=roof, shape="gable")


def _farm_grade(gx, gz, hgt):
    # This is the verge between the road on the lower contour and the
    # foundations uphill. Level the two garage thresholds in the bank.
    active = (gx>1083.) & (gx<1224.) & (gz>-505.) & (gz< -416.)
    p = np.column_stack((gx[active], gz[active]))
    u, v = ((p-_GATE_ORIGIN) @ _GATE_FRAME.T).T
    values = hgt[active]
    def height(a, b):
        xy = _local(np.column_stack(np.broadcast_arrays(a,b)))
        return nd.map_coordinates(hgt, [(xy[:,1]-gz[0,0])*.5,
                                         (xy[:,0]-gx[0,0])*.5], order=1)
    for x,z,w,d in [(-29.02,-2.83,9.52,6.17), (28.96,-5.015,6.42,8.52),
                        (-54.87,-3.35,4.91,8.26)]:
        dist = np.hypot(np.maximum(abs(u-x)-w*.5,0.),np.maximum(abs(v-z)-d*.5,0.))
        y = height(x,z+d*.33) + (.39 if -33.<x< -24. else .0)
        values += (y-values)*_smooth((3.62-dist)/3.08)
    hgt[active] = values
    edge = 9.89 - .043*u - .078*np.maximum(u-.86,0.)
    foot = _smooth((v+2.01)/3.06)
    side = _smooth((37.4-u)/4.3)*_smooth((u+60.36)/3.51)
    length = edge + 1.26
    val = np.clip((v+1.26)/length,0.,1.)
    grade = .77*val + .23*_smooth(val)
    garden = height(u,-1.26)
    street = height(u,edge)
    target = garden + grade*(street-garden)
    values += (target-values)*side*foot*_smooth((edge+.42-v)/1.98)
    # The red-gabled house faces the bend. Its garage is set square to the
    # access and shares a near-level threshold with the drive next door.
    x,z = p.T
    bay_dist = np.hypot(np.maximum(abs(x-1186.915)-2.44,0.),
                        np.maximum(abs(z+483.586)-3.62,0.))
    values += (-5.987-values)*_smooth((2.72-bay_dist)/2.31)
    along = .96483*(x-1199.837) + .26278*(z+485.701)
    south = .96483*(z+485.701) - .26278*(x-1199.837)
    rise = _smooth((south-6.02)/9.63)
    target = -5.612 - (1.871+.035*along)*rise
    factor = _smooth((15.33-abs(along))/5.98)*_smooth((16.88-south)/3.76)
    values += (target-values)*factor*_smooth((south-4.01)/2.37)
    hgt[active] = values


def _farm_paths(stone, paved, dirt, x0, z0):
    # Tapered gravel apron, paired wheel marks, a short walk to the wicket.
    mouth = Polygon(_local([
        (-3.81,-9.6), (2.38,-9.7), (3.53,-3.15), (4.87,.65),
        (4.39,3.8), (6.28,7.53), (8.12,9.42), (-5.85,10.76),
        (-3.88,8.23), (-3.45,3.76), (-3.76,-1.82)
    ]))
    _local_layer(dirt,x0,z0,mouth,.91,.85,clear=(paved,stone))
    for center, end, outer in [(-26.72,-25.04,11.44),(-31.52,-31.12,11.54),
                                (27.48,28.59,6.43),(30.39,31.29,6.18)]:
        tracks = [(center,.18),((center+end)*.5,outer*.53),(end,outer)]
        bed = LineString(_local(tracks))
        _local_layer(dirt,x0,z0,bed.buffer(1.34),.39,.94)
        for side in (-.81,.81):
            line = LineString(_local([(x+side,z) for x,z in tracks]))
            _local_layer(dirt,x0,z0,line.buffer(.36),.81,.33)
    walk = LineString(_local([(-21.11,-5.58),(-21.21,-.19),(-20.67,1.08),
                              (-20.46,5.51),(-20.17,10.48)]))
    _local_layer(dirt,x0,z0,walk.buffer(.69),.76,.53)
    pad = LineString(_local([(-20.68,1.04),(-20.49,3.12)]))
    _local_layer(stone,x0,z0,pad.buffer(.68,cap_style=2),.9,.26,clear=(dirt,))
    # Mint-green house, straight concrete strips on the garage thresholds.
    for u,v,stop in [(-54.87,.86,10.45),(-37.04,1.,10.67)]:
        track = LineString(_local([(u,v), (u-.31,6.12), (u-.51,stop)]))
        _local_layer(stone,x0,z0,track.buffer(1.11,cap_style=2),.74,.34,clear=(dirt,))
    track = LineString([(1186.91,-480.03),(1186.26,-476.66),(1185.59,-470.87)])
    _local_layer(dirt,x0,z0,track.buffer(1.93),.64,.48)
    for side in (-.88,.88):
        line = LineString([(x+side,z) for x,z in track.coords])
        _local_layer(stone,x0,z0,line.buffer(.32),.75,.39,clear=(dirt,))
    walk = LineString([(1190.61,-480.73),(1190.62,-477.37),(1190.86,-473.21)])
    _local_layer(stone,x0,z0,walk.buffer(.73),.78,.44,clear=(dirt,))



def _smooth(v):
    v = np.clip(v, 0., 1.)
    return v*v*(3.-2.*v)


def _signed(shape, x, z):
    p = shapely.points(x, z)
    return shapely.distance(shape.boundary, p) * np.where(shapely.contains_xy(shape, x, z), -1., 1.)


def _local_layer(channel, x0, z0, form, opacity=1., fade=.52, clear=()):
    left, top, right, bottom = form.bounds
    a, b = math.floor(left-fade), math.floor(top-fade)
    c, d = math.ceil(right+fade), math.ceil(bottom+fade)
    s = np.s_[b-z0:d-z0, a-x0:c-x0]
    z, x = np.mgrid[b:d, a:c]
    weight = _smooth(.5-_signed(form, x+.5, z+.5)/(2.*fade))
    channel[s] = np.maximum(channel[s], opacity*weight)
    for lower in clear:
        lower[s] *= 1.-weight


def _stitch_black(gx, gz, hgt):
    # Limit the flat surface to the measured edge. Retain the lower track
    # and the seat below the parapet. The standing surface drains east.
    def at(x, z):
        return float(hgt[np.argmin(abs(gz[:,0]-z)), np.argmin(abs(gx[0]-x))])

    top = at(1290., -636.)
    active = (gx>1268)&(gx<1341)&(gz>-665)&(gz< -599)
    x, z = gx[active], gz[active]
    edge = _signed(BLACK_APRON, x, z)
    parking = _signed(BLACK_PULL_OFF, x, z)
    apron = top - .023*np.maximum(0., x-1295.) - .009*np.maximum(0., z+638.)
    shelf = top - .67 - .029*(x-1312.) - .068*(z+628.)
    ground = hgt[active]
    ground += (shelf-ground)*_smooth((9.-parking)/8.86)
    ledge = top-1.653 + .042*(x-1292.) - .128*(z+619.5)
    bay = np.hypot(np.maximum(abs(x-1292.)-2.95, 0), np.maximum(abs(z+619.5)-2.4, 0))
    ground += (ledge-ground)*_smooth((6.-bay)/5.9)
    seat = np.hypot(np.maximum(abs(x-1292.)-1.44, 0), np.maximum(abs(z+619.5)-.81, 0))
    ground += (top-1.653-ground)*_smooth((2.8-seat)/2.6)
    # A steeper bank behind the real retaining wall, a graded join into
    # the tarmac at the north-east entrance.
    rim = _smooth((z+631.)/4.) * _smooth((1310.-x)/3.)
    span = 8.44 - rim*4.5
    ground += (apron-ground)*_smooth((span-edge)/span)
    # The coarse 2 m terrain cannot form the near-vertical south wall on
    # its own. Cut a narrow bank, capped by the walking strip in park_ridge.gd.
    _wall_cut(x,z,ground,top)
    hgt[active] = ground


def _wall_cut(x, z, ground, top):
    a, b = np.asarray(BLACK_WALL)[[7,9]]
    width = np.linalg.norm(b-a)
    u, v = (b-a)/width
    m, n = x-a[0], z-a[1]
    along, bank = u*m+v*n, -v*m+u*n
    fade = _smooth((along-.32)/3.3) * _smooth((width-along-.34)/3.5)
    dip = _smooth((bank+2.42)/2.58) * _smooth((4.48-bank)/2.72)
    elev = top - .023*np.maximum(0.,x-1295.) - .009*np.maximum(0.,z+638.)
    channel = fade*dip
    np.minimum(ground, elev-1.11*channel, where=channel>.0001, out=ground)


# Behind the dated tablet the supporting face rises by about half a metre.
# Join it to the west portico on the plateau side of the staircase.
_CAP_X = 422. - math.sin(.168)*1.04
_CAP_Z = -297. + math.cos(.168)*1.04
_TRIM = [
    (_CAP_X+10.73*math.sin(a-.168), _CAP_Z+10.73*math.cos(a-.168))
    for a in np.linspace(-1.28,1.25,46)
]
_LOWER = [(407.93,-303.28), (407.88,-299.8), (408.08,-297.24),
          (409.33,-295.36)] + _TRIM + [
              (432.27,-291.71), (433.65,-292.18), (435.26,-292.72),
              (436.18,-293.84), (436.39,-295.08)
          ]
_TABLET = (410.729,-289.256)


def _lower_terrace(x,z,base,top):
    r = np.hypot(x-_CAP_X,z-_CAP_Z)
    v = -(x-_CAP_X)*math.sin(.168)+(z-_CAP_Z)*math.cos(.168)
    low = top-.542-.036*np.clip(r-10.85,0.,8.)
    drop = _smooth((r-7.86)/2.69)*_smooth((v+1.53)/3.12)
    drop *= _smooth((14.87-r)/2.54)
    base += (low-base)*drop
    face = _smooth((v+2.01)/3.52)
    dist = shapely.distance(LineString(_LOWER), shapely.points(x,z))
    west = _smooth((x-406.47)/1.62)
    ramp = _smooth((z+303.17)/5.32)*(1.-_smooth((x-429.26)/5.293))
    way = (top-.088) + (low-top+.088)*ramp
    base += (way-base)*_smooth((4.25-dist)/3.58)*west
    pad = np.hypot(x-_TABLET[0],z-_TABLET[1])
    ledge = top-1.024-.036*(z-_TABLET[1])
    base += (ledge-base)*_smooth((4.52-pad)/3.29)*west
    # Stay below the coping inside the two border courses.
    cap = top-.035 - .32*_smooth((r-8.94)/1.28)
    amount = _smooth((r-7.26)/2.01) * _smooth((11.73-r)/1.83)
    base += np.minimum(0.,cap-base)*amount*face


def _white_grade(gx, gz, hgt):
    # The upper clearing is paved to the treeline. A square extending east
    # onto an ungraded DEM creates a two-metre bump beyond the columns.
    # Limit the rise of the two hill paths towards their common junction.
    active = (gx>404)&(gx<494)&(gz> -371)&(gz< -266)
    j,i = np.nonzero(active)
    cut = np.s_[j.min():j.max()+1, i.min():i.max()+1]
    x, z = gx[cut], gz[cut]
    base = hgt[cut]
    top = hgt[np.argmin(abs(gz[:,0]+297.)), np.argmin(abs(gx[0]-422.))]
    r = np.hypot(x-422.,z+297.)
    lip = _signed(WHITE_APRON, x, z)
    distance = np.maximum(0., lip)
    cap = top - .095 + .234*(distance-1.6*np.tanh(distance/1.6))
    rise = np.minimum(base, cap)
    # Meet the porticos and leave the top landing of the 211 steps intact.
    # Keep the centre even above the drum. Only its downhill edge and the
    # sides of the raised porticos should show the base course.
    pad = top + .011*_smooth((r-2.4)/2.86)
    pad -= .138*_smooth((r-11.56)/3.12)
    pad -= .272*_smooth((z+291.7)/3.9)*_smooth((r-10.62)/2.61)
    distance_to_edge = _smooth((5.2-lip)/5.)
    rise += (pad-rise)*distance_to_edge
    rise = nd.gaussian_filter(rise,.71)
    rise += (pad-rise)*_smooth((1.1-lip)/2.75)
    # No changes to the staircase, the city side of the stone or the
    # existing approach toward the stadium.
    ease = _smooth((x-405.38)/3.34)
    ease *= _smooth((z+364.)/16.)*_smooth((489.-x)/12.)
    ease *= _smooth((-282.-z)/5.)
    base += (rise-base)*ease
    _lower_terrace(x,z,base,top)


def _axis_samples(x0, z0, hgt):
    pos, widths, levels, slopes, tangent = [], [], [], [], []
    for name, w, kind, p in PATHS:
        if kind != "dirt":
            continue
        p = np.asarray(p)
        chain = np.r_[0., np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
        dist = np.linspace(0., chain[-1], int(chain[-1]/.826)+2)
        q = np.column_stack([np.interp(dist, chain, v) for v in p.T])
        y = nd.map_coordinates(hgt, [(q[:,1]-z0)*.5, (q[:,0]-x0)*.5], order=1, mode="nearest")
        yf = nd.gaussian_filter1d(y, 4.12, mode="nearest")
        if name == "black_shortcut":
            # The shortcut begins at the inside shoulder of a road curve.
            # Join the bottom smoothly rather than crossing the bank at 60%.
            yf = np.minimum(yf, y[0]+.274*dist)
            yf = np.maximum(yf, y[0]+.235*np.minimum(dist, 19.8))
            yf += (y[0]-yf[0])*_smooth(1.-dist/4.)
        pos.append(q)
        widths.append(np.full(len(q), w))
        levels.append(yf)
        slopes.append(np.gradient(yf, dist))
        axis = np.gradient(q, axis=0)
        tangent.append(axis / np.maximum(.01, np.linalg.norm(axis, axis=1))[:,None])
    return np.vstack(pos), np.concatenate(widths), np.concatenate(levels), np.concatenate(slopes), np.vstack(tangent)


def _edges(gx, gz, hgt, dirt, paved, stone, x0, z0):
    # Grade in physical distances. Project the height along the tangent so a
    # walker does not encounter the individual sample coordinates as bumps.
    points, widths, level, slope, axis = _axis_samples(x0, z0, hgt)
    tree = cKDTree(points)
    cells = np.rint((points-[x0,z0])*.5).astype(int)
    cols, rows = cells.T
    ok = (cols>=0)&(cols<gx.shape[1])&(rows>=0)&(rows<gx.shape[0])
    active = np.zeros(gx.shape, dtype=bool)
    active[rows[ok], cols[ok]] = True
    j, i = np.nonzero(nd.binary_dilation(active, iterations=6))
    x, z = gx[j,i], gz[j,i]
    dist, ind = tree.query(np.column_stack((x,z)), k=6)
    u = np.column_stack((x,z))[:,None,:] - points[ind]
    along = np.sum(u*axis[ind], axis=2)
    height = level[ind] + slope[ind]*along
    weight = np.exp(-.59*(dist**2-dist[:,:1]**2))
    target = np.sum(height*weight, axis=1)/np.sum(weight, axis=1)
    near = dist[:,0]
    half = widths[ind[:,0]]*.5
    # A narrow, draining, slightly hollow tread beneath the foliage.
    target -= .037*np.exp(-np.square(near/half))
    influence = _smooth((half+5.73-near)/4.91)
    influence *= _smooth((np.minimum(x-x0, z-z0)-1.)/9.)
    influence *= 1.-_smooth((z+327.)/14.)*_smooth((x-379.)/19.)*_smooth((427.-x)/7.)
    hgt[j,i] += influence*(target-hgt[j,i])

    # Fade into the verge along each curve. Keep footprint and wear width
    # independent: a ski cutting is wider than its summer foot traffic.
    j, i = np.nonzero(dirt>.013)
    m = j+z0 < -265
    j, i = j[m], i[m]
    x, z = i+x0+.5, j+z0+.5
    near, index = tree.query(np.column_stack((x,z)))
    half = widths[index]*.5
    growth = .54 + .23*np.sin(.188*x-.089*z) + .17*np.sin(.113*x+.247*z)
    u = _smooth((near-.22)/np.maximum(.59,half))
    wear = 1.-(.07+.14*growth) - u*(.11+.22*growth)
    ski = _smooth((half-1.14)/.31)
    wear -= ski*(.09+.18*growth)*np.exp(-np.square(near/.44))
    fade = _smooth((half+1.6-near)/.96)
    conflict = np.maximum(stone[j,i],paved[j,i])
    dirt[j,i] *= 1.-fade*(1.-wear*(1.-conflict))


def apply(gx, gz, hgt, stone, paved, dirt, mask, X0, Z0):
    _edges(gx, gz, hgt, dirt, paved, stone, X0, Z0)
    _stitch_black(gx, gz, hgt)
    _white_grade(gx, gz, hgt)
    # The old rectangular footprints extend through the parapet into the
    # grass. Retain the final stair flight in the west, redraw the paving
    # above it and let the tower sit directly on its round foundation.
    stone[-651-Z0:-616-Z0,1278-X0:1318-X0] = 0.
    stone[-317-Z0:-282-Z0,406-X0:447-X0] = 0.
    stone[-317-Z0:-303-Z0,401-X0:406-X0] = 0.
    _local_layer(stone, X0, Z0, WHITE_APRON, clear=(dirt,))
    # A stone path skirts the lower face in front of the balustrade.
    strip = LineString(_LOWER).buffer(.727)
    _local_layer(stone,X0,Z0,strip,.944,.356,clear=(dirt,))
    _local_layer(dirt,X0,Z0,Point(_TABLET).buffer(1.13),.609,.347,clear=(stone,))
    # The round footing of the tower is preserved. Its forecourt is
    # weathered road aggregate, separate from the pale stone stairs.
    _local_layer(paved, X0, Z0, BLACK_PULL_OFF, .87, .93, clear=(stone, dirt))
    _local_layer(paved, X0, Z0, BLACK_APRON, .89, .51, clear=(stone, dirt))
    _farm_grade(gx, gz, hgt)
    _farm_paths(stone, paved, dirt, X0, Z0)


def outer_walks(road, walk, trail, mask, X, Z, PIXEL):
    lines = [(np.array(p),w) for _,w,s,p in PATHS if s=="dirt" and
             any(x < -1096 or z < -1246 for x,z in p)]
    # At 2 m per texel, rounding a two-metre path to whole pixels can
    # completely drop alternating cells at shallow angles. Cover the
    # neighbouring cells analytically and avoid allocating a city-wide mask.
    origin = np.array((X,Z))
    shifts = np.array([(i,j) for i in range(-2,3) for j in range(-2,3)])
    for p,w in lines:
        centers = np.concatenate([p[:-1] + f*np.diff(p,axis=0)
                                  for f in (0.,.333,.667)] + [p[-1:]])
        cells = np.floor((centers-origin)/PIXEL).astype(int)
        indices = np.unique((cells[:,None,:]+shifts).reshape(-1,2),axis=0)
        i,j = indices.T
        ok = (i>=0)&(i<trail.shape[1])&(j>=0)&(j<trail.shape[0])
        i,j = i[ok],j[ok]
        samples = (indices[ok]+.5)*PIXEL + origin
        dist = cKDTree(centers).query(samples)[0]
        blend = _smooth((w*.5+.91*PIXEL-dist)/(1.11*PIXEL))
        trail[j,i] = np.maximum(trail[j,i],np.rint(blend*221.).astype(np.uint8))


# Open south-facing grassland lies between the ridge and rows planted
# across the slope. A separate small glade is where the ski turn starts.
GLADES = [
    Polygon([(448.,-318.), (466.,-341.), (491.,-368.), (517.,-407.), (528.,-427.),
             (552.,-458.), (572.,-467.), (611.,-463.), (653.,-493.), (672.,-505.),
             (701.,-514.), (739.,-531.), (772.,-536.), (790.,-548.), (846.,-572.),
             (871.,-589.), (921.,-602.), (978.,-628.), (1021.,-643.), (1087.,-670.),
             (1132.,-677.), (1174.,-688.), (1195.,-704.), (1228.,-683.),
             (1257.,-666.), (1274.,-657.), (1279.,-640.), (1237.,-617.),
             (1192.,-623.), (1138.,-606.), (1084.,-617.), (1064.,-596.),
             (1018.,-583.), (1014.,-530.), (982.,-520.), (922.,-497.),
             (888.,-511.), (842.,-494.), (826.,-467.), (810.,-438.),
             (757.,-428.), (714.,-448.), (636.,-387.), (618.,-330.),
             (583.,-320.), (543.,-342.), (503.,-340.), (455.,-306.)]),
    Polygon([(181.,-513.), (191.,-515.), (224.,-503.), (232.,-481.), (243.,-468.),
             (221.,-455.), (197.,-467.), (184.,-482.)]),
    Polygon([(1094.,-600.), (1123.,-604.), (1162.,-592.), (1197.,-595.),
             (1227.,-579.), (1249.,-574.), (1265.,-571.), (1315.,-577.),
             (1362.,-561.), (1447.,-524.), (1442.,-509.), (1384.,-528.),
             (1311.,-548.), (1245.,-549.), (1194.,-536.), (1159.,-523.),
             (1141.,-493.), (1084.,-476.), (1029.,-449.), (1048.,-512.)]),
    Polygon([(-1074.,-658.), (-1032.,-628.), (-974.,-600.), (-931.,-593.),
             (-908.,-600.), (-899.,-558.), (-932.,-544.), (-989.,-547.),
             (-1062.,-593.)]),
]
BELTS = [
    # Controls, number of rows, distance between them and median scale.
    ([(731.,-417.), (763.,-424.), (801.,-424.), (827.,-438.), (834.,-467.),
      (846.,-486.), (875.,-502.), (927.,-491.), (966.,-502.), (1019.,-505.),
      (1039.,-522.), (1047.,-550.), (1040.,-581.)], 4, 8.6, .81),
    ([(1067.,-599.), (1116.,-605.), (1133.,-602.), (1156.,-605.),
      (1189.,-606.), (1216.,-595.), (1218.,-581.), (1200.,-570.),
      (1174.,-578.), (1137.,-563.), (1111.,-568.)], 2, 8.2, .74),
    ([(1228.,-598.), (1250.,-604.), (1290.,-608.), (1341.,-607.),
      (1365.,-595.), (1416.,-574.)], 2, 8.8, .77),
    ([(1225.,-567.), (1250.,-581.), (1277.,-589.), (1305.,-591.),
      (1335.,-586.), (1377.,-579.), (1417.,-564.)], 1, 0., .62),
    ([(1230.,-557.), (1271.,-562.), (1304.,-561.),
      (1341.,-557.), (1372.,-547.)], 1, 0., .58)
]
_WOODS = shapely.union_all(GLADES)
_BELTS = shapely.union_all([LineString(p).buffer(4.+(n-1)*delta) for p,n,delta,_ in BELTS])
_TERRACE = BLACK_APRON.union(BLACK_PULL_OFF).buffer(1.67)
_APRON = WHITE_APRON.buffer(.96)
def fittings(bench, lamps):
    # A short painted bench stands outside the fence next to the drive.
    x,z = _local([[-39.388,1.267]])[0]
    bench.append(dict(name="",x=round(float(x),3),z=round(float(z),3),view=0,
                      dx=round(math.sin(.594),5),dz=round(math.cos(.594),5),custom=True))


def _entry_trees():
    # Foreground orchards and shrubs align to the light and dark fence lines.
    rows = np.array([
        (-58.13,-1.42,2,1.02),(-57.04,-7.26,1,.92),
        (-61.52,-2.86,0,.81),(-54.26,-13.02,6,.86),
        (-50.8,-16.24,2,1.09),(-43.73,-14.91,2,.97),
        (-42.11,-.811,7,1.37),(-45.03,-.33,7,.54),
        (-36.6,-5.43,6,.92),(-35.48,-9.41,5,.88),
        (-34.62,-16.17,6,1.02),(-47.74,2.14,7,.33),
        # At the south edge trees in the front gardens frame the gate.
        (-33.12,23.14,2,.93),(-30.74,22.17,5,.89),
        (-27.81,23.11,7,1.31),(-21.61,21.87,6,1.12),
        (-16.33,21.97,7,1.36),(-12.86,22.16,6,.98),
        (-6.77,20.86,5,1.08),(-4.08,21.46,7,1.19),
        (15.22,19.41,6,.84),(18.62,19.27,5,.95),
        (37.06,-14.11,0,.72),(43.31,-14.67,6,1.17),
        (47.52,-16.99,0,.86),(51.22,-12.52,5,.92),
        (60.13,-3.39,4,.91),(62.17,-6.72,6,.98),
        (51.79,4.52,6,.91),(45.56,10.85,5,.81),
        (50.64,15.23,7,1.33),(54.07,15.89,6,1.09),
        (-17.28,-.38,6,.94),(-13.15,-.52,6,.83),(-9.43,-.77,7,.98),
        (-6.77,-1.82,5,1.03),(-5.96,-8.25,6,1.14),
        (-22.68,-7.77,3,.59),(-24.4,-12.1,1,.96),
        (-14.46,-18.48,5,1.13),(-8.66,-18.41,6,.98),
        (-6.32,-22.16,4,.86),(-13.31,-23.89,6,1.04),
        (-20.89,-21.82,6,.99),(-27.55,-18.61,6,1.02),
        (7.21,-4.41,3,.69),(10.75,-1.45,7,.98),
        (13.77,-1.59,6,1.14),(16.93,-1.14,7,.96),
        (20.36,-1.48,6,.96),(22.91,-1.45,7,.92),
        (7.18,-10.23,4,.68),(7.7,-14.97,6,1.19),
        (10.91,-16.43,6,1.08),(11.91,-21.56,0,.79),
        (4.71,-18.91,7,1.12),(6.16,-21.93,6,1.07),
        (22.81,-18.1,5,1.13),(29.16,-13.21,6,.94)
    ])
    rows[:,:2] = _local(rows[:,:2])
    return rows


_GATE_YARD = Polygon(_local([(-59.,-13.),(-47.,-19.),(-20.,-26.),(12.,-25.),
                            (49.,-19.),(62.,-7.),(58.,19.),(44.,13.),
                            (37.,6.),(6.7,8.),(-34.,9.),(-59.,9.)]))


def meadows(wood, lawn, X0, Z0):
    # These are wild hillside grasses, outside the maintained park lawn.
    for polygon in GLADES:
        a, b, c, d = (int(v) for v in polygon.bounds)
        s = np.s_[b-Z0:d-Z0, a-X0:c-X0]
        z, x = np.mgrid[b:d, a:c]
        pocket = shapely.contains_xy(polygon, x, z)
        wood[s][pocket] = 0.
        lawn[s][pocket] = 0.


def _prune(x, z):
    p = np.vstack([np.column_stack((q, np.full(len(q), w*.5))) for _,w,_,q in PATHS])
    section = (z < -253.) & (x > -1280.) & (x < 1410.)
    keep = np.ones(len(x), dtype=bool)
    # With spacing below 2.3 m the error in clearance at midspan is
    # already small, but insert midpoints to preserve a soft forest edge.
    ab = p[1:,:2]-p[:-1,:2]
    mids = ((p[1:]+p[:-1])*.5)[np.linalg.norm(ab,axis=1)<3.42]
    p = np.vstack((p,mids))
    dist, k = cKDTree(p[:,:2]).query(np.column_stack((x[section],z[section])))
    keep[section] = dist > p[k,2] + .86
    return keep


def trees(tr, way, bm, wm, spots, X0, Z0):
    x, z = tr[:,:2].T
    keep = _prune(x, z)
    for poly in [_WOODS, _BELTS, _TERRACE, _APRON, _GATE_YARD]:
        keep &= ~shapely.contains_xy(poly, x, z)
    keep &= np.hypot(x-1292.,z+619.5)>3.4
    keep &= ~((x>1294.)&(x<1308.)&(z< -650.)&(z> -681.))
    base = tr[keep].copy()
    bx, bz = base[:,:2].T
    # Group spruce on the darker north slope. Birch trunks border the
    # east clearing. Preserve previously shortened trees under the view.
    rng = np.random.default_rng(94550848)
    north = ((bx>623.)&(bx<1285.)&(bz<-689.)&(bz>-864.))
    birch = ((bx>1261.)&(bx<1345.)&(bz<-617.)&(bz>-746.))
    base[north,2] = rng.choice([1,1,1,2,2,2,2,0,3], north.sum())
    base[birch,2] = rng.choice([0,0,0,0,0,1,3], birch.sum())
    base[birch,3] *= .83
    conifers = []
    for points, rows, interval, size in BELTS:
        line = LineString(_curve(points))
        for row in range(rows):
            gap = float(rng.uniform(3.83,4.94))
            dist = np.arange(.77 + row*2.15, line.length, gap)
            p = shapely.get_coordinates(shapely.line_interpolate_point(line,dist))
            axis = np.gradient(p,axis=0)
            normal = axis[:,::-1]*[-1.,1.] / np.maximum(.2,np.linalg.norm(axis,axis=1))[:,None]
            p += normal*row*interval + rng.uniform(-.63,.63,p.shape)
            for a,b in p:
                if rng.random() < .098:
                    continue
                scale = size*rng.uniform(.73,1.19)
                if 1181.<a<1345.:
                    scale *= .89
                conifers.append((a,b,rng.choice([1,1,1,1,1,2,2,0]),scale))

    # Old isolated trees and uneven thickets break up the grassland.
    # Preserve open pockets rather than filling the clearing on a grid.
    scattered = []
    for polygon in GLADES:
        a, b, c, d = polygon.bounds
        pts = rng.uniform([a,b],[c,d],(int((c-a)*(d-b)/201.),2))
        for x,z in pts[shapely.contains_xy(polygon,*pts.T)]:
            if math.sin(.077*x-.031*z)+.92*math.cos(.034*x+.101*z)<-.48:
                continue
            k = rng.choice([0,0,1,3,4,5,5])
            scattered.append((x,z,k,rng.uniform(.42,.91)))
            if k in (0,5) and rng.random()<.54:
                for _ in range(int(rng.integers(1,4))):
                    u,v = rng.uniform(-5.,5.,2)
                    scattered.append((x+u,z+v,rng.choice([0,5,5,7]),rng.uniform(.39,.71)))
    # Small grove immediately behind the Black Rotunda, outside its rail.
    small = [(1280.1,-634.2,0,.68), (1280.6,-649.53,0,.79),
             (1277.44,-644.1,0,.53), (1280.2,-653.1,0,.61),
             (1286.22,-655.1,0,.55), (1291.26,-654.6,5,.79)]
    small += [
        (1284.01,-660.19,0,.91), (1286.22,-666.74,0,.79),
        (1288.07,-657.39,5,.88), (1288.12,-663.47,0,.81),
        (1290.61,-655.31,0,.86), (1291.88,-661.74,0,.82),
        (1292.19,-665.09,3,.65), (1292.68,-671.61,0,.87),
        (1294.11,-657.66,0,.72), (1296.19,-664.91,0,.78),
        (1297.06,-659.53,7,.99), (1298.46,-654.41,7,.94),
        (1302.17,-672.99,5,.92), (1303.44,-666.57,7,1.07),
        (1303.99,-662.62,7,.78), (1303.87,-659.05,7,.81),
        (1275.68,-642.31,0,.91), (1279.62,-639.12,0,.84),
        (1278.14,-630.03,0,.84), (1274.17,-626.27,0,.75)
    ]
    additions = np.vstack((_entry_trees(), np.asarray(small+conifers+scattered)))
    x,z = additions[:,:2].T
    i,j = (x-X0).astype(int),(z-Z0).astype(int)
    use = _prune(x, z) & (way[j,i]<.08) & (bm[j,i]<.1) & (wm[j,i]<.1)
    use &= ~shapely.contains_xy(_TERRACE, x, z)
    use &= ~shapely.contains_xy(_APRON, x, z)
    use &= cKDTree(base[:,:2]).query(additions[:,:2])[0]>2.64
    if spots:
        seats = np.array([(s["x"],s["z"]) for s in spots])
        use &= cKDTree(seats).query(additions[:,:2])[0]>3.28
    new = additions[use]
    pairs = cKDTree(new[:,:2]).query_pairs(2.59, output_type="ndarray")
    keep = np.ones(len(new),dtype=bool)
    keep[pairs[:,1]] = False
    return np.vstack((base,new[keep]))


def outer_trees(trees, road, walk, X, Z, PIXEL, sample):
    return trees[_prune(trees[:,0], trees[:,2])]
