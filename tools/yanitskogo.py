"""Yanitskogo and Blagodatnaya, both on the map of the outer city.

Panoramas exist only at the northern mouths: Yanitskogo at (-1159,-54), May
2025, Blagodatnaya at (-1204,-210), (-1233,-155), (-1251,-128), May 2025, and
(-1254,-122), August 2025. They give the grey house 4A with its slab fence,
the tall pale house 6A, the low number 8, the new white house on the edge of
the wood, the line posts, the trees of the verge and both roadways. Every other
house is known from the overhead picture alone (Esri): footprint, roof colour
and the run of the ridge are measured, and so are outbuildings, crowns, dug beds
(tools/yanitskogo_yards.json) and the back lines of the plots. Walls, windows,
storeys, colours of the fences and the gates are estimates.
Plots and houses come from tools/private_homes.py and are drawn by
game/streets/private_plots.gd, the rest by yanitskogo.gd.
"""
import base64
import json
import math
from pathlib import Path
import zlib
import numpy as np
from scipy.spatial import cKDTree
import agadullina as north
import private_homes
from agadullina import corners, _inside, BIRCH, ROWAN, LILAC, HAZEL
from private_street import Street

import lesoparkovaya
import kommunalnikov  # Kommunalnikov and Yasnaya are hooked in through this module
import yasnaya

YAN = Street([(-1164.3, -55.4), (-1225.3, 21.5), (-1336.6, 211.8), (-1411.8, 341.4)], 1204)
BLAG = Street([(-1204.2, -207.8), (-1257.1, -123.5), (-1385.6, 80.2), (-1470.4, 207.1), (-1521.9, 279.9), (-1608.6, 369.8), (-1654.1, 421.8), (-1714.9, 494.4), (-1824.7, 639.6)], 1016)
SPRUCE, APPLE = 2, 6
# Eastern mouth of Rizy Fakhretdina, panoramas of May 2025 at (-637,-214) and
# (-648,-245): twin timber posts, uncut grass and a heap of rubble by the dark
# fence of 16, a kerb along Lyzhnaya below the lawn of 15.
FAKH = Street([(-874.49, -230.58), (-635.08, -211.22)], 1177)
TWINS = [[-648.3, -216.8, 8.8], [-683., -219.6, 8.6], [-660.8, -210.3, 8.4]]
RUBBLE = [-639.4, -207.3]
KERB = [[-653.6, -250.], [-649.3, -242.], [-647.3, -237.], [-644.2, -227.], [-642.3, -222.], [-641.2, -218.5]]
# id, street, storeys, roof colour in the sun, ridge along the mapped width (x),
# the depth (z) or a hipped roof (h). Number 20 is a bare slab from above and stays as it was.
ROOFS = [
    (31140433, "Y", 1, "a3abaa", "x"), (31140436, "Y", 2, "aca99c", "h"), (31140435, "Y", 1, "98a2a2", "x"),
    (427826754, "Y", 1, "b04a40", "x"), (427826757, "Y", 2, "a83a35", "x"), (427826756, "Y", 2, "6d5a50", "h"),
    (427826760, "Y", 2, "2f565c", "h"), (427826759, "Y", 1, "645755", "z"), (427826762, "Y", 1, "5a4748", "h"),
    (427826764, "Y", 2, "4f3c40", "h"), (427826761, "Y", 1, "544444", "h"), (427826763, "Y", 2, "563f3f", "x"),
    (427826766, "Y", 1, "6c5d58", "h"), (427826769, "Y", 1, "5f6466", "x"), (427826771, "Y", 2, "4b2d32", "x"),
    (427826773, "Y", 1, "5a4040", "h"), (427826775, "Y", 1, "842536", "x"), (427826779, "Y", 1, "71625f", "h"),
    (427826780, "Y", 1, "8f8a85", "x"), (427826777, "Y", 2, "5b4c4c", "h"), (427826781, "Y", 1, "4c3133", "z"),
    (427826785, "B", 1, "5e393b", "x"), (427826755, "B", 2, "756963", "x"), (427826758, "B", 1, "614a45", "h"),
    (427826765, "B", 2, "5a3b3d", "x"), (427826768, "B", 2, "655551", "h"), (427826772, "B", 2, "563d3f", "x"),
    (427826774, "B", 2, "593639", "h"), (427826776, "B", 2, "533c3e", "h"), (427826778, "B", 2, "5d494b", "h"),
    (427826782, "B", 1, "4a3336", "h"), (427826783, "B", 2, "56363a", "h"), (427826784, "B", 2, "532f34", "h"),
    (427826786, "B", 1, "4a3a3c", "h"), (427826787, "Y", 1, "4b3a3e", "x"), (427826767, "Y", 1, "6a5a52", "h"),
]
# Roofs of the overhead picture without an outline in the survey.
NEW = [(-11, "Y", -1190.5, -4., 13., 12.5, 2.13, 1, "655659", "h"), (-12, "Y", -1328., 234.5, 15., 11., .53, 1, "3f2529", "x")]
SEEN = {
    # Grey boarded gable towards the junction, pale blue glazed porch below.
    # Pale brick under the gable, turquoise casings, a white stack, panorama (-1181,-74).
    31140433: dict(wall="c9c6bd", fabric="brickw", gable="a9adac", eaves=2.9, rise=3.7, verge="d6d8d4", trim="86c3b2", porch=0, wing=["back", .3, 2.5, "c9c6bd", "brickw", "flat"], flues=[[0., -1., 1.1, .9, "d9d6cf"]]),
    31140436: dict(wall="d6ccb8", fabric="siding_wall", eaves=6., rise=2.5, verge="e4dccb"),
    31140435: dict(wall="c9c4b7", fabric="brickw", eaves=3.1, rise=3.1, verge="b9beba"),
}
# Cream house with a round corner and a tent-roofed lantern, panorama (-1254,-122).
ROTUNDA = 427702540
# White house built after the overhead picture: two attic lights in the gable,
# a steep dark roof with a pointed turret behind. Its place is good to 5 m.
FRESH = dict(rect=[-1253., -47., 13., 12., -2.6], eaves=3.4, wall="e6ddca", fabric="plaster", roof="gableend", rise=5.2, top="40302e", verge="d9cfbf", socle=[.5, "81796f"],
             open=[[0, x, 1.1, 1.35, 1.5, "window"] for x in (-4., -1.3, 1.3, 4.)]+[[0, x, 4.5, .95, 1.4, "arch"] for x in (-1.1, 1.1)]
             + [[s, u, 1.1, 1.3, 1.5, "window"] for s in (1, 3) for u in (-3.6, 0., 3.6)]+[[2, 0., .3, 1.1, 2.1, "door", "4a342c"]])
WALLS = (("c6a57a", "brickw"), ("b98f66", "brickw"), ("dccdaf", "plaster"), ("a5674f", "brickw"), ("cbb390", "brickw"), ("d9c39c", "plaster"), ("bd8d62", "brickw"), ("c9bda6", "brickw"))
SHEETS = (("5b3a30", "4a332c"), ("4b2d28", "3a2a26"), ("6a4a3c", "4a3a32"), ("45302c", "33302e"), ("35564a", "33524a"), ("6b6660", "4c4a46"))
LINES = dict(Y=YAN, B=BLAG)
# Both sides of the lane at the mouth of Yanitskogo are described in stadionny.py.
# While it is absent the few things of the panoramas are drawn from here.
LANE = (Path(__file__).parent/"stadionny.py").exists()
groups = {}
quarter = None
def _foot(street, x, z):
    if not hasattr(street, "points"):
        street.points = np.array([(*street.at(float(s), 0), s) for s in np.arange(0, street.cum[-1], .5)])
    return street.points[int(np.hypot(street.points[:, 0]-x, street.points[:, 1]-z).argmin())]


def _offset(street, x, z):
    q = _foot(street, x, z)
    _, u = street.frame(float(q[2]))
    return float(q[2]), float((x-q[0])*-u[1]+(z-q[1])*u[0])


def _yards():
    return json.loads((Path(__file__).parent/"yanitskogo_yards.json").read_text())


# Back lines of the plots, dark straight fences of the overhead picture, and the
# front line of Blagodatnaya behind its wide verge.
BACK = [(-1250., -34.), (-1258., -5.), (-1266., 10.), (-1287., 30.), (-1284., 44.), (-1272., 60.), (-1278., 76.), (-1287., 92.), (-1298., 112.), (-1318., 134.), (-1373., 180.), (-1392., 215.), (-1415., 250.), (-1440., 295.), (-1449., 313.)]
EAST = [(-1158., 8.), (-1170., 29.), (-1182., 50.), (-1200., 66.), (-1212., 92.), (-1243., 113.), (-1258., 141.), (-1269., 181.), (-1297., 209.), (-1305., 225.), (-1326., 260.), (-1337., 278.), (-1366., 318.)]
AHEAD = [(187., 33.7), (248., 32.7), (465., 23.), (523., 25.)]
AREA = [(-1172, -62), (-1140, -20), (-1140, 20), (-1182, 66), (-1212, 100), (-1243, 113), (-1258, 141), (-1269, 181), (-1297, 209), (-1305, 225), (-1337, 278), (-1380, 335), (-1420, 335), (-1500, 290), (-1470, 240), (-1436, 197), (-1309, 20), (-1275, -32), (-1250, -75), (-1215, -95)]
BROWN = ("5b3a30", "4a332c")


def _reach(street, sign, line):
    """Metres from the axis to a traced line."""
    def depth(s):
        p, u = street.frame(float(s))
        n = np.array((-u[1], u[0]))*sign
        best = []
        for a, b in zip(np.array(line, float), np.array(line, float)[1:]):
            m = np.column_stack((n, a-b))
            if abs(np.linalg.det(m)) > 1e-6:
                t, k = np.linalg.solve(m, a-p)
                if -.02 <= k <= 1.02 and t > 9.:
                    best.append(t)
        return round(float(min(best, default=36.)), 2)
    return depth


def _quarter(at):
    rows = [(i, key, *at[i], floors, top, ridge) for i, key, floors, top, ridge in ROOFS]+NEW
    seen, fence, face, doors = dict(SEEN), {31140433: None}, {}, {}
    for i, key, x, z, w, d, a, floors, *_ in rows:
        rng = np.random.default_rng(abs(i))
        if i not in seen:
            wall, fabric = WALLS[int(rng.integers(len(WALLS)))]
            seen[i] = dict(wall=wall, fabric=fabric, verge="ddd2bf" if rng.random() < .45 else "4d403a", eaves=round((5.4 if floors > 1 else 2.95)+float(rng.uniform(-.15, .25)), 2))
        c, post = SHEETS[int(rng.integers(len(SHEETS)))]
        if i not in fence:
            fence[i] = (c, "a5694e" if rng.random() < .3 else post, "sheet", 1.8)
        if key == "B":
            s, off = _offset(BLAG, x, z)
            q = _face(key, (x, z, w, d, a))
            face[i] = ("B", round(min(q-1., float(np.interp(s, *zip(*AHEAD)))), 2))
    seen[-12].update(wall="dcd6c8", fabric="plaster")
    y, b = Street(YAN.axis, 1204), Street(BLAG.axis, 1016)
    # Grey slabs round 4A.
    y.lines = [([YAN.at(41., 6.2), YAN.at(24., 6.2), (-1173.2, -55.2), (-1180.6, -61.6), (-1188.6, -68.6), (-1198.8, -76.6), (-1206., -80.6)], "sheet", 1.55, "7a7060", "5e564a", 2.5)]
    yards = _yards()
    if LANE:
        yards["sheds"] = [v for v in yards["sheds"] if math.dist(v[:2], (-1215.5, -77.5)) > 2. and math.dist(v[:2], (-1198., -69.5)) > 2.]
        y.lines = [([YAN.at(41., 6.2), YAN.at(24., 6.2), (-1173.2, -55.2), (-1180.6, -61.6), (-1188.6, -68.6), (-1195., -73.2)], *y.lines[0][1:])]
    private_homes.YARDS["yanitskogo"] = yards
    # Two long garages at the lane: 773 red, 779 grey; red roof before 754.
    boxes = {427826773: GAR[0], 427826779: GAR[1], 427826754: GAR[2]}
    q = private_homes.Quarter("yanitskogo", 1204, dict(Y=y, B=b), rows, seen, fence, bounds=(-1530, -100, -1140, 345), face=face, wires=("Y",), garages=boxes,
        own=(("Y", 1), ("Y", -1), ("B", -1)), short={("Y", 1): _reach(YAN, 1, BACK), ("Y", -1): _reach(YAN, -1, EAST), ("B", -1): _reach(BLAG, -1, BACK)}, plants=_planting(), stand={(-1405.85, 339.71): (-1402.7, 334.3)})
    more = [(EAST, *BROWN), (BACK[:10], *BROWN), (BACK[10:], "45302c", "33302e"),
            ([(-1482., 296.), (-1449., 313.), (-1425., 328.5), (-1412.6, 331.), (-1404.4, 314.6)], *BROWN), ([(-1198.6, -25.5), (-1212., -31.5), (-1233., -45.5), (-1250., -55.)], "6b6660", "4c4a46"),
            # Round the cream house: along the open corner and behind it.
            ([(-1254.2, -73.), (-1257., -67.), (-1244., -56.)] if LANE else [(-1230.5, -97.4), (-1238., -98.), (-1241.5, -95.), (-1257., -67.), (-1244., -56.)], "4b2d28", "3a2a26")]
    for line, c, post in more:
        for run in q._runs(line):
            y.lines.append((run, "sheet", 1.7, c, post, 2.6))
    # Low see-through fence over the lane, both views of (-1159,-54) have it.
    if not LANE:
        y.lines.append(([(-1164.6, -67.3), (-1155.6, -59.4), (-1146.6, -51.4)], "bars", 1.1, "7d7f7a", "5f6260", 2.6))
    for v in (y, b):
        rng = np.random.default_rng(12)
        v.drives = [(m, off, 1.7, "stone" if rng.random() < .6 else "dirt") for m, off, *_ in v.gates]
    return q


GAR = [(-11.4, 5., 17.5, 2.7, "b9a08c", "brickw", "7a4a40", "9a5157", "flat", 1, dict(off=8.)),
       (11.5, 6., 19., 2.8, "a9a196", "brickw", "4a4644", "6f6a68", "flat", 1, dict(off=6.6)),
       (3.6, 6.4, 6., 2.6, "c6a57a", "brickw", "5b3a30", "b04a44", "flat", 1, dict(off=6.4))]


def _face(key, rect):
    """Metres from the axis to the front wall."""
    x, z, w, d, a = rect
    street = LINES[key]
    return min(abs(_offset(street, *p)[1]) for p in corners(rect))


def prepare(buildings):
    """Footprints of the survey, then fences and gardens that depend on them."""
    global quarter
    at = {b["id"]: b["rect"] for b in buildings}
    quarter = _quarter(at)
    groups.update(quarter.sites)
    groups.update(kommunalnikov.SITES)
    for q in yasnaya.QUARTERS:
        groups.update(q.sites)
    for key, v in LINES.items():
        v.drives = quarter.lines[key].drives
    TURRET.update(rect=list(at[ROTUNDA]))
    for b in buildings:
        # No board fence at the mouth of Yanitskogo on the panoramas.
        if b["id"] in (31140417, 31140419) and not LANE:
            b.setdefault("survey", {})["boundary"] = "none"


TURRET = dict(rect=None, eaves=6.9, wall="d6c8a6", fabric="plaster", roof="hip", rise=3., top="744b3b", verge="6a4a3e", socle=[.5, "81796f"], open=[])


def rects():
    return [g[0]["rect"] for g in groups.values()]+[FRESH["rect"], TURRET["rect"]]


ROAD = Street([(-1164., -55.), (-1225., 21.)], 1204)
ROAD.verge_width = 0.
ROAD._path = lambda spare: cKDTree(np.vstack([v._path(spare).data for v in LINES.values()]))


def _planting():
    """Trees of the panoramas. Those of the gardens come from the overhead picture."""
    out = [(-1179., -56.4, SPRUCE, .6), (-1184.4, -46.4, LILAC, .7), (-1181., -47.8, APPLE, .6)]
    # The lane at the mouth of Yanitskogo: spruces, lilac in bloom, dark scrub.
    if not LANE:
        out += [(-1167., -69.8, SPRUCE, .62), (-1164.4, -73., 4, .5), (-1162.4, -64.4, LILAC, 1.1), (-1160.6, -65.4, HAZEL, .9), (-1156.2, -62.8, LILAC, 1.),
            (-1148., -55.6, HAZEL, .85), (-1127.5, -40.4, SPRUCE, .62), (-1154., -29., APPLE, 1.05), (-1161.6, -33., HAZEL, 1.), (-1166., -35., LILAC, 1.05)]
    # Mouth of Blagodatnaya: scrub over the ruined garage, two birches on the lawn.
    out += [(-1190.4, -213.6, HAZEL, 1.25), (-1188.4, -211.4, HAZEL, 1.3), (-1186.4, -214.4, 8, .5), (-1190.6, -209.2, HAZEL, 1.2), (-1194.6, -214.6, HAZEL, .7), (-1196.8, -207.4, HAZEL, .42), (-1191.2, -204.9, HAZEL, .5), (-1191.4, -206.6, HAZEL, .8), (-1184.4, -207.6, HAZEL, 1.1), (-1181.6, -223.4, BIRCH, .62), (-1180.4, -221.8, BIRCH, .5), (-1175., -221., BIRCH, .42)]
    out += [(*BLAG.at(s, d), k, c) for s, d, k, c in (
        (25.6, -9.8, APPLE, 1.25), (34., -9., APPLE, 1.3), (38.6, -10.6, HAZEL, 1.2), (47., -9.4, ROWAN, .8), (56.2, -12.4, 4, .4),
        (68.6, -10.4, APPLE, .8), (82., -10., LILAC, 1.), (86.4, -15., HAZEL, 1.1), (50., -20., APPLE, .7), (55., -23., APPLE, .75), (62., -20.6, LILAC, .8), (70., -19., APPLE, .7),
        # Two broad crowns by the pink house and the thicket before its garden.
        (18.6, -10.4, HAZEL, 1.2), (21.6, -12.6, HAZEL, 1.5), (29.4, -12.8, HAZEL, 1.4), (30.6, -8.6, HAZEL, 1.1), (36.4, -13., HAZEL, 1.5), (41.4, -11.8, HAZEL, 1.3), (43.6, -14.6, APPLE, .9),
        # Currants, cherries and small firs between the verge and the beds.
        (47., -15.6, HAZEL, .8), (49.4, -17.4, HAZEL, .95), (51.8, -16., HAZEL, .7), (53.4, -18.4, HAZEL, .9), (57., -17., HAZEL, .85), (59., -19., HAZEL, 1.), (61.6, -17.2, HAZEL, .8), (64.4, -18.6, HAZEL, 1.), (66.6, -16.4, HAZEL, .75), (69., -17.4, HAZEL, .9), (72.4, -16.6, HAZEL, .8), (75., -15.4, HAZEL, .9),
        (55., -14.6, SPRUCE, .16), (60.8, -14.4, SPRUCE, .2), (65., -13.8, SPRUCE, .17), (70.4, -13.6, SPRUCE, .22), (63., -23., APPLE, .75), (68., -22., APPLE, .8), (52., -24., APPLE, .7))]
    return out


def _built(points):
    out = np.zeros(len(points), bool)
    for r in rects():
        out |= _inside(points, corners(r, 1.8))
    return out


def _lawn(points):
    """Open verges: the strip between Blagodatnaya and the plots, the mouth of Yanitskogo."""
    out = _built(points)
    for street, areas in ((BLAG, ((62., 575., -22., 5.6), (0., 62., -8., 5.6))), (YAN, ((-2., 60., -13., 7.),))):
        for s0, s1, d0, d1 in areas:
            near = np.array([_offset(street, *p) for p in points]) if len(points) < 9000 else None
            out |= (near[:, 0] > s0) & (near[:, 0] < s1) & (near[:, 1] > d0) & (near[:, 1] < d1)
    return out


def foundations(terrain, x0, z0, step, ht):
    for g in (*groups.values(), [FRESH], [TURRET]):
        north.level(g[0], terrain, x0, z0, step, ht, yasnaya.ROAD if g[0]["rect"][:2] in yasnaya.SPOTS else kommunalnikov.K if g[0]["rect"][1] > 600 else ROAD)
    for v in (kommunalnikov.HANGAR, *kommunalnikov.ROWS, kommunalnikov.BLOCK):
        north.level(v, terrain, x0, z0, step, ht, kommunalnikov.K)
    north.level(kommunalnikov.CEMETERY["house"], terrain, x0, z0, step, ht, kommunalnikov.W)


def revise(buildings):
    import private_far
    import private_kolhoz
    private_kolhoz.revise(buildings)
    private_far.revise(buildings)
    left = {i for i in groups if i > 0}|{ROTUNDA}
    for b in buildings:
        if b["id"] not in left:
            continue
        left.discard(b["id"])
        v = groups[b["id"]][0] if b["id"] in groups else TURRET
        # Drawn by yanitskogo.gd: an empty list keeps the general house away.
        b.update(agd=[], y=v["y"], rect=list(v["rect"]), poly=[], lv=2 if v["eaves"] > 4.6 else 1)
    if left:
        raise ValueError(("Outlines missing", sorted(left)))


def bare(q):
    """No kerbs on the panoramas of the three streets or from above."""
    if -870 < q.real < -646 and -240 < q.imag < -200:
        s, d = _offset(FAKH, q.real, q.imag)
        return abs(d) < 5.2
    if yasnaya.bare(q) or kommunalnikov.west_bare(q):
        return True
    if q.imag > 620 and -1530 < q.real < -1160:
        return kommunalnikov.QUARTER.bare(q)
    if not (-1840 < q.real < -1160 and -215 < q.imag < 650):
        return False
    return any(6. < s < v.cum[-1]-4. and abs(d) < 5.6 for v in LINES.values() for s, d in [_offset(v, q.real, q.imag)])


def surfaces(finished, mask):
    """Crushed stone over old asphalt on Yanitskogo, worn asphalt between red
    earth shoulders on Blagodatnaya."""
    paved, stone, dirt = finished
    f = lambda m: m.astype(float)/255.
    line = lambda v, a, b: [v.at(float(s), 0) for s in np.arange(a, b, 4.)]
    lane = f(mask(lines=[(line(YAN, 5., YAN.cum[-1]-3.), 6.)]))
    paved[:] = (paved*(1-.52*lane)).astype(paved.dtype)
    dirt[:] = np.maximum(dirt, (lane*118).astype(dirt.dtype))
    # Old light asphalt with sand rubbed in, reddish earth beside it.
    lane = f(mask(lines=[(line(BLAG, 0., BLAG.cum[-1]), 6.)]))
    paved[:] = (paved*(1-.34*lane)).astype(paved.dtype)
    dirt[:] = np.maximum(dirt, (lane*124).astype(dirt.dtype))
    rim = f(mask(lines=[(line(BLAG, 0., BLAG.cum[-1]), 9.)]))*(1-paved/255.)
    dirt[:] = np.maximum(dirt, (rim*240).astype(dirt.dtype))
    for v in LINES.values():
        for name, layer in (("stone", stone), ("dirt", dirt)):
            k = f(mask(lines=[([v.at(s, 2.*math.copysign(1, d)), v.at(s, d)], 2*half) for s, d, half, n in v.drives if n == name]))*(1-paved/255.)
            layer[:] = np.maximum(layer, (k*(150 if name == "stone" else 205)).astype(layer.dtype))
    quarter.soil(finished, X0, Z0, 2)
    kommunalnikov.surfaces(finished, X0, Z0, 2)
    yasnaya.QUARTER.lanes(finished, X0, Z0, 2)
    yasnaya.paving(finished, X0, Z0, 2)
    import private_far
    import private_kolhoz
    private_kolhoz.paving(finished, X0, Z0, 2)
    private_far.paving(finished, X0, Z0, 2)
    import private_sovhoz
    private_sovhoz.paving(finished, X0, Z0, 2)
    # The lawn at the bend of Yanitskogo has a clean edge: the roadway drawn by
    # yanitskogo.gd is wider than what is left of the ground map under it.
    i0, j0 = int((-1250-X0)//2), int((-75-Z0)//2)
    zz, xx = np.mgrid[j0:j0+75, i0:i0+55]
    at = np.array([_offset(YAN, a*2+X0+1., b*2+Z0+1.) for a, b in zip(xx.ravel(), zz.ravel())])
    lane = ROADS[0]._path(0.).query(np.column_stack((xx.ravel()*2+X0+1., zz.ravel()*2+Z0+1.)))[0]
    hide = ((at[:, 0] > .5) & (at[:, 0] < 66.) & (abs(at[:, 1]) > 2.2) & (abs(at[:, 1]) < 5.4+7.*np.clip(1-at[:, 0]/9., 0, 1)) & (lane > 4.4)).reshape(xx.shape)
    cut = np.s_[j0:j0+75, i0:i0+55]
    for layer in finished:
        layer[cut] = np.where(hide, 0, layer[cut])


X0, Z0 = -3100, -1850


def verge_grass(near, x0, z0, pixel):
    """Nobody mows here, the grass stands knee-high on every picture.
    Below a third of the scale garden flowers would come up in carpets."""
    i0, j0 = int((-1500-x0)//pixel), int((-100-z0)//pixel)
    zz, xx = np.mgrid[j0:j0+220, i0:i0+180]
    inside = _inside(np.column_stack((xx.ravel()*pixel+x0+1., zz.ravel()*pixel+z0+1.)), AREA).reshape(xx.shape)
    # Gardens are kept short.
    cut = np.s_[j0:j0+220, i0:i0+180]
    near[cut] = np.where(inside, np.maximum(near[cut], 158), near[cut]).astype(near.dtype)
    kommunalnikov.mown(near, x0, z0, pixel)
    yasnaya.QUARTER.mown(near, x0, z0, pixel)
    i0, j0 = int((-1236-x0)//pixel), int((-406-z0)//pixel)
    zz, xx = np.mgrid[j0:j0+110, i0:i0+70]
    inside = _inside(np.column_stack((xx.ravel()*pixel+x0+1., zz.ravel()*pixel+z0+1.)), GARAGES).reshape(xx.shape)
    cut = np.s_[j0:j0+110, i0:i0+70]
    near[cut] = np.where(inside, np.maximum(near[cut], 112), near[cut]).astype(near.dtype)
    for v, width in ((YAN, 5.4), (BLAG, 23.)):
        axis = v._path(0.)
        lo, hi = axis.data.min(0)-32, axis.data.max(0)+32
        i0, i1, j0, j1 = int((lo[0]-x0)//pixel), int((hi[0]-x0)//pixel), int((lo[1]-z0)//pixel), int((hi[1]-z0)//pixel)
        zz, xx = np.mgrid[j0:j1, i0:i1]
        d = axis.query(np.stack((xx*pixel+x0+1., zz*pixel+z0+1.), -1))[0]
        k = np.clip((d-3.4)/1.2, 0, 1)*np.clip((width-d)/3., 0, 1)
        near[j0:j1, i0:i1] = (near[j0:j1, i0:i1]*(1-k)+94.*k).astype(near.dtype)


def outer_trees(tr, road, building, x0, z0, pixel, sample):
    """Trunks from the lawns and houses go to the edge of the wood. The number of rows stays."""
    tr = tr.copy()
    q = tr[:, [0, 2]].astype(float)
    near = np.flatnonzero((ROAD._path(0.).query(q)[0] < 62.) & (q[:, 0] < -1106.))
    solid = ROAD_solid()
    index = cKDTree(solid[:, :2])
    held = lambda p, slack=0.: any(math.dist(solid[i, :2], p) < solid[i, 2]+slack for i in index.query_ball_point(p, 4.+slack))
    plants = quarter._planted()
    spots = cKDTree(np.array([p[:2] for p in plants]))
    # Every tree of the gardens takes the place of a crown of the picture.
    bad = _lawn(q[near]) | _inside(q[near], AREA) | ~quarter._free(q[near], .9) | np.array([held(p) for p in q[near]]) | (spots.query(q[near])[0] < 2.3) | (np.hypot(q[near, 0]+1198., q[near, 1]+220.6) < 1.5)
    move = near[bad]
    inside, move = move[:len(plants)], move[len(plants):]
    height = lambda x, z: float(sample(np.array([x]), np.array([z]))[0])-.12
    taken = cKDTree(np.delete(q, move, 0))
    rng = np.random.default_rng(1204)
    fresh = []
    for n, i in enumerate(move):
        for _ in range(9000):
            x, z = BLAG.at(float(rng.uniform(20., 560.)), float(rng.uniform(8., 34.)))
            a, b = int((z-z0)//pixel), int((x-x0)//pixel)
            if road[a-1:a+2, b-1:b+2].max() > 40 or building[a-1:a+2, b-1:b+2].max() > 20 or taken.query((x, z))[0] < 2.4 or any(math.dist((x, z), p) < 2.4 for p in fresh):
                continue
            tr[i, 0], tr[i, 2], tr[i, 1] = x, z, height(x, z)
            fresh.append((x, z))
            break
        else:
            raise ValueError("no place at the wood")
    # Undergrowth closes the edge of the wood from the ground up on every
    # picture. A part of those bushes and the garden trees are taken from the
    # depth of the same wood, out of sight, the rest is added.
    bushes = []
    trunks = cKDTree(np.delete(q, move, 0))
    for first, last, step, rows in ((4., 150., 2.1, ((8., .95, 1.25), (9.9, 1.25, 1.6), (12.2, 1.5, 1.9))), (150., 565., 3., ((8.4, .95, 1.35), (10.8, 1.35, 1.8)))):
        for n, (d, lo, hi) in enumerate(rows):
            for s in np.arange(first+n*step/len(rows), last, step):
                x, z = BLAG.at(float(s+rng.uniform(-.6, .6)), float(d+rng.uniform(-.7, .7)))
                a, b = int((z-z0)//pixel), int((x-x0)//pixel)
                if road[a-1:a+2, b-1:b+2].max() > 40 or building[a-1:a+2, b-1:b+2].max() > 20 or held((x, z)) or trunks.query((x, z))[0] < .8:
                    continue
                young = rng.random() < .22
                bushes.append((x, z, int(rng.choice((4, 10, ROWAN))) if young else HAZEL, round(float(rng.uniform(.34, .55) if young else rng.uniform(lo, hi)), 2)))
    for i, (x, z, kind, size) in zip(inside, plants):
        tr[i, :5] = x, height(x, z), z, kind, size
    more = plants[len(inside):]
    plants = bushes
    wide = np.flatnonzero(BLAG._path(0.).query(q)[0] < 125.)
    far = [_offset(BLAG, *q[i]) for i in wide]
    deep = np.array([i for i, (s, d) in zip(wide, far) if d > 42. and 5 < s < 570])
    rng.shuffle(deep)
    plants = bushes+more
    k = min(len(plants), len(deep)//2)
    plants, more = plants[:k], plants[k:]
    for i, (x, z, kind, size) in zip(deep, plants):
        tr[i, :5] = x, height(x, z), z, kind, size
    print("Yanitskogo:", len(inside), "in the gardens,", len(move), "trees moved,", len(plants), "of", len(deep), "from the depth,", len(more), "added", flush=True)
    if more:
        tr = np.vstack((tr, np.array([(x, height(x, z), z, kind, size, rng.uniform(0, 6.283)) for x, z, kind, size in more]))).astype("<f4")
    import private_sovhoz
    return private_sovhoz.trees(yasnaya.QUARTER.trees(kommunalnikov.trees(tr, height), height), height)


def ROAD_solid():
    if not hasattr(ROAD_solid, "rows"):
        out = np.vstack([v.solid() for v in LINES.values()])
        ROAD_solid.rows = np.vstack((out, [(*p[:2], .9) for run in POLES for p in run]))
    return ROAD_solid.rows


# Line posts: x, z, height. The first five of Blagodatnaya and two of Yanitskogo are on the pictures.
POLES = [
    [(-1198.6, -79.9, 9.8), (-1158.3, -45.7, 9.8), (-1119.5, -8.5, 9.8)],
    *([] if LANE else [[(-1187., -88.7, 8.4), (-1158.9, -59.4, 8.4), (-1143., -41.7, 8.4), (-1128., -28., 8.4)]]),
    [(*BLAG.at(11., 6.5), 9.6), (*BLAG.at(43.4, 5.2), 9.6), (-1236.4, -139.6, 9.4), (-1245.6, -123.7, 9.8)],
    [(-1232., -148.8, 8.6), (-1245.6, -123.7, 9.8)],
]
BRACES = [[-1216.9, -204.4, *BLAG.at(11., 6.5)], [-1231.6, -170., *BLAG.at(43.4, 5.2)], [-1243.2, -119.4, -1245.6, -123.7], [-1241., -126.4, -1245.6, -123.7], [-1238.6, -142.2, -1236.4, -139.6]]


def lamps(rows):
    """The pictures show line posts and no street lamps at both northern mouths."""
    def gone(q):
        if not (-1300 < q[0] < -1130 and -225 < q[1] < 20):
            return False
        return any(-9 < s < top and abs(d) < 9.5 for v, top in ((BLAG, 130.), (YAN, 72.)) for s, d in [_offset(v, q[0], q[1])])
    import private_far
    import private_kolhoz
    import private_sovhoz
    return private_sovhoz.lamps(private_far.lamps(private_kolhoz.lamps([q for q in kommunalnikov.lamps(rows) if not gone(q)])))


def verge(rows):
    """No planted roadside row on either street, no rowan at the corner of 15."""
    out = []
    axis = ROAD._path(0.)
    import private_far
    import private_kolhoz
    import private_sovhoz
    for p in private_sovhoz.verge(private_far.verge(private_kolhoz.verge(kommunalnikov.verge(rows)))):
        # Nor any tree on the open lawn at the mouth of Yanitskogo.
        if any(math.dist((p[0], p[2] if len(p) == 6 else p[1]), c) < 1.5 for c in ((-651.3, -216.6), (-1158., -39.8), (-1150.2, -48.4), (-1246.2, -112.1), (-1188., -192.9))):
            continue
        if p[0] < -1130 and axis.query((p[0], p[2] if len(p) == 6 else p[1]))[0] < 14.:
            continue
        out.append(p)
    return out


# A-shaped post by the ruin, foot and azimuth of the crossarm; walls of the ruined
# garage: ends, heights, skin; the slab in the grass. Panorama (-1204,-210).
FRAME = [-1193.6, -205.7, 8.2, .35]
RUIN = [[-1192.6, -213.6, -1194.2, -209.9, 2.2, 2.3, "rust"], [-1194.2, -209.9, -1195.2, -207.7, 2.35, 1.9, "brick"], [-1195.2, -207.7, -1193.8, -207.1, 1.9, 1.3, "brick"], [-1190.4, -205.6, -1188.4, -204.7, 1.5, 2.1, "brick"]]
SLAB = [-1197.4, -212.8, 3.2, 2., .5]
# Before nos. 5 and 4A of 1-y Stadionny: garage of grey boards over a whitewashed base, its roof falls to
# the right (front corners, depth, heights); brick garage under blue sheets. Panoramas (-1206,-93), (-1181,-74).
CORNER = dict(lean=[-1209.2, -83.5, -1214.3, -87.45, 9., 3.7, 2.95],
              blue=dict(rect=[-1196.9, -69.3, 6.4, 6.6, -2.418], eaves=2.1, wall="9c5a45", fabric="brickw", roof="gable", rise=1.5, top="2a55b8", verge="8a4a3a", socle=[.2, "8f8b82"], open=[[1, 0., 0., 2.6, 2., "gate", "2c3f8e"]]))
# Broken asphalt before the camera (-1254,-122), x, z, half length; faded dashes of the lane.
PITS = [(-1249.7, -120.2, .62)]
ROADS = [Street([(-1070.5, 27.), (-1164.4, -55.4), (-1207.5, -93.3), (-1257.1, -123.4)], 1), Street([(-1204.2, -207.8), (-1158.9, -179.4)], 1), Street([(-1204.2, -207.8), (-1234.3, -258.5)], 1)]
DASHES = [[*ROADS[0].at(ROADS[0].cum[-1]-s, 0), *ROADS[0].at(ROADS[0].cum[-1]-s-1.2, 0)] for s in np.arange(7., 46., 3.6)]
# Thick-branched young pines before 15, x, z, height. Panoramas (-648,-245) and (-637,-214).
PINES = [[-654.32, -247.46, 4.6], [-657.26, -242.01, 3.6], [-655.16, -236.02, 5.2], [-655.83, -227.87, 4.4], [-653.92, -222.3, 3.8], [-659.83, -229.52, 3.4]]


# Pedestrian crossing on Lyzhnaya, panorama (-648,-245): both plates look at the camera.
SIGNS = [[-654., -268.8, .5], [-665.7, -270., .5]]
# Lawns between the garages of Lyzhnaya: grass with single flowers.
GARAGES = [(-1160, -405), (-1190, -345), (-1232, -296), (-1228, -262), (-1190, -215), (-1100, -190), (-1100, -405)]


# Garden behind the verge of Blagodatnaya next to the pink house, traced on the overhead picture:
# dug beds, sheds x, z, width, depth, angle, roof; the long one is of brick and newer than the picture.
BEDS = [[(-1203, -181), (-1197, -177), (-1201, -167), (-1207, -169)], [(-1207, -165), (-1201, -163), (-1203, -152), (-1206, -143), (-1199, -143), (-1195, -157), (-1186, -153), (-1178, -150), (-1195, -122), (-1204, -127), (-1208, -131), (-1207, -142), (-1210, -148)], [(-1184, -166), (-1174, -158), (-1177, -153), (-1188, -160)]]
SHEDS = [[-1195.5, -161.5, 5.5, 3.5, .5, "c9cbc8", "shed"], [-1197.6, -155.8, 6.6, 5.6, .5, "8fa3a1", "shed"], [-1201., -146.2, 5., 5., .5, "7f9490", "shed"], [-1209.6, -141.2, 4.6, 2., -1.05, "b9c4c0", "glass"], [-1175.2, -164.6, 12., 4.4, .56, "c4d3d6", "shed"]]
LONG = [-1213.2, -141.4, 11.6, 5., -.963]
TENT = [-1213.6, -151.4, 2.8, 3.]
DRY = [*BLAG.at(58.8, -11.6), 8.6]


# The road of the posyolok goes on to the west and joins Lyzhnaya; mouth of Lesoparkovaya.
WEST = Street([(-1066., -396.), (-1040., -377.5), (-1018., -365.), (-1000., -356.8), (-986., -353.)], 1)
LESO = Street([(-920.7, -361.5), (-915.1, -331.1), (-917.3, -292.8)], 1)


def _lanes():
    """Roadways: kind, height over the ground, sections x, z, unit normal, half widths, fade, flags, wear; width of the shoulder."""
    out = []
    def add(kind, v, a, b, wide, lift, fade=(6., 6.), step=2., skirt=1.1):
        rows = []
        for s in np.append(np.arange(a, b, step), b):
            p, u = v.frame(float(s))
            l, r = wide(float(s)) if callable(wide) else (wide, wide)
            k = min(1., (s-a)/fade[0] if fade[0] else 1., (b-s)/fade[1] if fade[1] else 1.)
            rows.append([round(float(p[0]), 2), round(float(p[1]), 2), round(float(-u[1]), 4), round(float(u[0]), 4), round(l, 2), round(r, 2), round(float(k), 2)])
        out.append([kind, lift, rows, skirt])
    flare = lambda s, far=0., extra=5., long_=13.: (2.9+extra*max(0., 1-s/long_)**2,)*2
    add(0., BLAG, 0., float(BLAG.cum[-1]), flare, .03, (0., 0.))
    add(0., ROADS[2], 0., float(ROADS[2].cum[-1]), flare, .036, (0., 34.))
    add(0., ROADS[1], 0., 34., lambda s: (2.7+5.*max(0., 1-s/13.)**2,)*2, .042, (0., 16.))
    end = float(ROADS[0].cum[-1])
    add(.248, ROADS[0], end-196., end, lambda s: (2.9+4.*max(0., 1-(end-s)/11.)**2,)*2, .048, (40., 0.), skirt=.7)
    kommunalnikov.lanes(add)
    # Sportivny Posyolok belongs to lesoparkovaya.py, its dusty asphalt is laid here.
    add(0., lesoparkovaya.SPORT, 0., float(lesoparkovaya.SPORT.cum[-1])-6., 2.9, .036, (0., 34.), skirt=.8)
    end = float(WEST.cum[-1])
    add(0., WEST, 0., end, 3., .034, (48., 0.), skirt=.8)
    # Mouth of Lesoparkovaya, dusty as far as the shade of the birches.
    add(0., LESO, .5, float(LESO.cum[-1]), lambda s: (2.75+1.7*max(0., 1-s/9.)**2,)*2, .045, (0., 24.), skirt=.35)
    yasnaya.lanes(add)
    import private_far
    import private_kolhoz
    private_kolhoz.lanes(add)
    private_far.lanes(add)
    import private_sovhoz
    private_sovhoz.lanes(add)
    add(0., lesoparkovaya.SOUTH, -2.6, 170., lambda s: (2.2+4.*max(0., 1-(s+2.6)/9.)**2,)*2, .052, (0., 14.))
    add(1., YAN, .4, 78., lambda s: (2.75+7.*max(0., 1-s/10.)**2,)*2, .056, (13., 26.))
    fork = kommunalnikov.fork(out)
    # Where two roadways meet, the later one must not draw its shoulder over the other.
    axes = [cKDTree(np.array([[r[0]+(n[0]-r[0])*k/4, r[1]+(n[1]-r[1])*k/4] for r, n in zip(rows, rows[1:]) for k in range(4)])) for _, _, rows, _ in out]
    axes.append(fork)
    for i, (_, _, rows, _) in enumerate(out):
        if len(rows[0]) > 7:
            continue
        for r in rows:
            for side, w in ((-1, r[4]), (1, r[5])):
                p = [(r[0]+r[2]*side*(w+q), r[1]+r[3]*side*(w+q)) for q in (0., 1.)]
                r.append(float(any(j != i and t.query(p)[0].min() < 3.6 for j, t in enumerate(axes))))
        # The shoulder narrows towards a mouth and does not end in a step.
        for k in (7, 8):
            f = np.array([r[k] for r in rows])
            for part in (.75, .5, .25):
                f = np.maximum(f, part*np.r_[f[1:] >= part+.25, False])
                f = np.maximum(f, part*np.r_[False, f[:-1] >= part+.25])
            for r, v in zip(rows, f):
                r[k] = round(float(v), 2)
        for r in rows:
            r.append(round(max(max(0., min(1., (reach-math.dist(r[:2], c))/8.)) for *c, reach in WORN), 2))
    return out


# Broken asphalt of the crossroads: x, z, radius.
WORN = [(-1254., -122., 26.), (-1164.4, -55.4, 13.), (-1607.8, 793., 20.)]
# Ground laid over a crossing or a trodden place: x, z, half sizes, turn, kind, height.
PADS = [(-1204.4, -208.2, 6.6, 6.2, 0., 0., .027), (-1257., -123.4, 7., 6.4, .6, .2, .027), (-985., -352.6, 6.4, 5.6, 0., 0., .03), (-920.6, -362., 5.6, 5., 0., 0., .03),
        # Bare earth and gravel by the swings before number 17 and beside the bend.
        (-893.4, -385.2, 5., 2.9, -.9, .65, .05), (-889.2, -391.6, 3.4, 1.9, -1., .65, .05), (-897., -383.4, 2.5, 1.5, -.5, 1., .062), (-888., -384.6, 1.7, 1., .2, .65, .052), (-891.4, -388., 5.6, 3.6, -.9, .65, .046)]


def _beds():
    """Cells of dug soil, x, z of the corner and four corner weights."""
    g = quarter.data["soil"]
    bits = np.unpackbits(np.frombuffer(zlib.decompress(base64.b85decode(g["bits"])), np.uint8))[:g["nx"]*g["nz"]].reshape(g["nz"], g["nx"]) > 0
    big = np.zeros((g["nz"]+50, g["nx"]+2), bool)
    x0, z0 = g["x0"]-2, g["z0"]-98
    big[49:49+g["nz"], 1:-1] = bits
    zz, xx = np.mgrid[0:big.shape[0], 0:big.shape[1]]
    q = np.column_stack((xx.ravel()*2+x0+1., zz.ravel()*2+z0+1.))
    for area in BEDS:
        big |= _inside(q, area).reshape(big.shape)
    solid = np.zeros(len(q), bool)
    for r in [*rects(), *[b[:5] for b in quarter.sheds], *[b[:5] for b in SHEDS], LONG]:
        solid |= _inside(q, corners(r, .9))
    road = np.min([v._path(0.).query(q)[0] for v in (YAN, BLAG, *ROADS)], 0)
    big &= ~(solid | (road < 5.6)).reshape(big.shape)
    full = np.pad(big, 1)
    node = full[:-1, :-1] & full[1:, :-1] & full[:-1, 1:] & full[1:, 1:]
    out = []
    for j, i in zip(*np.nonzero(big)):
        out += [int(i*2+x0), int(j*2+z0), int(node[j, i])+2*int(node[j, i+1])+4*int(node[j+1, i+1])+8*int(node[j+1, i])]
    return out


def furniture():
    out = dict(homes=[g[0] for g in quarter.sites.values()], plots=quarter.plot_set(), turret=TURRET, frame=FRAME, ruin=RUIN, slab=SLAB, pits=[list(p) for p in PITS], pines=PINES, dashes=DASHES, signs=SIGNS)
    out["plots"]["barns"] = [*out["plots"]["barns"], *SHEDS]
    out["homes"] = [dict(v, shutters="2fb0a4") if math.dist(v["rect"][:2], (-1190.2, -53.6)) < 3. else v for v in out["homes"]]
    out.update(corner=CORNER, lanes=_lanes(), pads=[list(p) for p in (*PADS, *kommunalnikov.PADS)], beds=_beds()+lesoparkovaya.garden_beds()+kommunalnikov.west_beds()+yasnaya.beds(), yasnaya=yasnaya.furniture(), long=LONG, tent=TENT, dry=[round(float(v), 2) for v in DRY])
    rng = np.random.default_rng(12044)
    tufts = []
    for v, s0, s1, bands in ((YAN, 4., 440., ((3.3, 6.2), (-6.2, -3.3))), (BLAG, 2., 560., ((-9.5, -4.), (4., 9.)))):
        for a, b in bands:
            for s in np.arange(s0, s1, .55):
                if rng.random() < .3 or any(abs(s-m) < half+.5 for m, d, half, _ in v.drives if d*a > 0):
                    continue
                tufts += v.at(float(s+rng.uniform(-.3, .3)), float(rng.uniform(a, b)))
    for s in np.arange(176., 233., .4):
        tufts += FAKH.at(float(s), float(rng.uniform(3.1, 4.1)))
    for _ in range(46):
        tufts += [round(float(rng.uniform(-643.6, -638.4)), 2), round(float(rng.uniform(-210.2, -205.6)), 2)]
    tufts += quarter.tufts()
    for _ in range(260):
        x, z = float(rng.uniform(-1200., -1186.)), float(rng.uniform(-216., -201.))
        if not _inside([(x, z)], corners(SLAB, .2))[0]:
            tufts += [round(x, 2), round(z, 2)]
    # Nothing grows on the carriageways that meet here.
    q = np.array(tufts).reshape(-1, 2)
    roads = cKDTree(np.vstack([v._path(0.).data for v in (YAN, BLAG, *ROADS)]))
    tufts = [round(float(v), 2) for v in q[roads.query(q)[0] > 3.4].ravel()]
    out.update(twins=TWINS, rubble=RUBBLE, kerb=KERB, tufts=tufts, fresh=FRESH, poles=[[list(p) for p in run] for run in POLES], braces=BRACES, kommunalnikov=kommunalnikov.furniture())
    import private_sovhoz
    out["outskirts"] = private_sovhoz.furniture()
    return out
