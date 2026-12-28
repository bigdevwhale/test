"""Kommunalnikov: the road along the wood and the earthen lane behind its houses.

Yandex panoramas of May 2025 stand every 31 m on the road from (-1175,770) to
(-1512,783) and show the five houses of the south row, the hangar and the grey
fence of the yard at the east end, a grey block house under construction, the
scrub on both sides, a dead poplar and the pavement on the wood side. The lane
behind (z 624-740) is known from the overhead picture (Esri) alone: footprints,
roofs, outbuildings, crowns and beds are measured, walls, windows and fences
are estimates.
Plots and houses come from tools/private_homes.py, the rest is drawn by
game/streets/kommunalnikov.gd.
"""
import json
import math
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
import private_homes
from private_homes import Quarter, MAPLE, LILAC, HAZEL, BIRCH, APPLE
from private_street import Street
from agadullina import corners, _inside

SPRUCE, ALDER = 2, 10
K = Street([(-1118, 758), (-1133, 765), (-1150, 769), (-1171, 771), (-1231, 776), (-1335, 777), (-1520, 786)], 1151)
L = Street([(-1335, 777), (-1334, 766), (-1328, 736), (-1318, 695), (-1400, 663), (-1464, 624)], 11510)
private_homes.YARDS["kommunalnikov"] = json.loads((Path(__file__).parent/"kommunalnikov_yards.json").read_text())


def _h(wall, fabric, roof, top, eaves=2.95, rise=None, **more):
    out = dict(wall=wall, fabric=fabric, roof=roof, top=top, eaves=eaves, **more)
    if rise:
        out["rise"] = rise
    return out


# id, street, x, z, width, depth, angle, storeys, roof, ridge. The first five rows are on the panoramas.
ROOFS = [
    (427812451, "K", -1351.7, 750.5, 13.8, 13., 1.6, 1, "a82f45", "z"), (427812518, "K", -1384.2, 753.4, 18.1, 11.7, 1.5, 1, "3fa9b0", "z"),
    (427812514, "K", -1410., 753.6, 12.5, 10.1, 1.6, 1, "6f4638", "h"), (427812510, "K", -1430.6, 754.5, 11.9, 11.4, 1.6, 1, "9d9584", "x"),
    (427812498, "K", -1458.3, 754.6, 11.9, 11.4, 1.6, 1, "a8565a", "x"), (427812447, "K", -1496.8, 758.8, 13.1, 10.4, 3.1, 1, "7a4d43", "x"),
    (427812459, "L", -1347.4, 696.1, 30.1, 13., .2, 1, "cfd3d1", "x"), (427812462, "L", -1371.5, 688.9, 13.8, 12.9, 1.8, 1, "a39f90", "x"),
    (427812467, "L", -1391.5, 682.3, 14.8, 12., .3, 1, "8d9ea3", "z"), (427812470, "L", -1407.7, 669.6, 9.1, 6.6, -1.2, 1, "9a9282", "x"),
    (427812479, "L", -1418.3, 666., 12.1, 10.8, -1.1, 2, "42303a", "x"), (427812482, "L", -1392.4, 652.2, 13.1, 11.8, 2.1, 1, "6f8794", "z"),
    (427812484, "L", -1364.2, 667., 15.7, 7.3, .5, 1, "a4b5ba", "x"), (427812487, "L", -1311.7, 682., 11.6, 10.9, .4, 1, "b3ae9c", "h"),
    (427812488, "L", -1310.2, 664., 12.3, 9.8, -1., 1, "73909c", "x"),
]
SEEN = {
    # Yellow brick, one storey and a high attic under a raspberry roof, gables to the lane and to the west.
    427812451: _h("d2a868", "brickw", "gable", "a82f45", 3.5, 4.9, verge="d9d9d2", n=3, porch=0, flues=[[3.4, -.6, .8, 1.5, "8c2c3c"], [-1.6, -.6, .5, .6, "8c2c3c"], [-3., -.6, .5, .6, "8c2c3c"]]),
    # Pale walls under a steep turquoise roof, two windows in the western gable.
    427812518: _h("cfd4d2", "plaster", "gable", "3fb0b4", 3.2, 6.7, verge="e4e8e6", n=3, porch=0, flues=[]),
    # Dark boarded house with a brown roof over a pale garage wall.
    427812514: _h("4b3229", "planks", "gableend", "6d4437", 3.1, 4., verge="3f2c26", trim="e4e4df", n=2, porch=0, flues=[]),
    427812510: _h("cfc8b8", "brickw", "gable", "a39a86", 2.8, 2.7, verge="8d8576", trim="e4e4df", n=3),
    # White front with two wide windows, low gable to the road.
    427812498: _h("e8e9e6", "plaster", "gableend", "ad5b5c", 2.8, 2.6, verge="e4e4df", n=2, porch=0),
    # White siding under a brown broken roof, its glazed gable looks east.
    427812447: _h("e9eae6", "siding_wall", "gambrel", "7a4d43", 2.9, 4., verge="e6e6e0", front=(1., 0.), n=2, porch=0, flues=[], attic=2.6),
}
FENCE = {427812451: ("8a3a3c", "6b2c2e", "sheet", 1.7), 427812518: ("2f9fae", "2b7f8b", "sheet", 1.7), 427812514: ("5a3428", "e3d8bd", "sheet", 1.8),
         427812510: ("8f8478", "7a3b34", "picket", 1.3), 427812498: ("9b9fa0", "7c8081", "sheet", 1.5), 427812447: ("8d8272", "6f6353", "rail", 1.1)}
# Metres to the viewer's right, width, height, leaf, posts, style.
DOORS = {427812518: (-8.6, 4.2, 2., "3f8f98", "2b7f8b", "wrought"), 427812514: (-2.6, 3., 2., "5a3a2e", "e3d8bd", "flat"), 427812447: None, 427812498: (6.4, 5., 2., "4a2618", "5b3020", "flat")}
GARAGES = {427812514: (-7., 5.4, 7., 2.7, "e3d8bd", "plaster", "5a3428", "5f3c30", "flat", 1, dict(off=11.6)),
           427812447: (15.6, 6.6, 8., 2.7, "cbb79c", "brickw", "35363a", "e2e2dc", "flat", 1, dict(off=19.4))}
SHEDS = [[-1380, 662, 5, 7.5, .45, "a8232c", "shed"], [-1367, 658.6, 7, 4.6, .5, "7f969c", "shed"], [-1414., 675, 3.4, 12, .45, "8da5ad", "shed"], [-1379, 690, 3.2, 8, .25, "9fb0ae", "shed"],
         [-1389, 707, 5.2, 14, .15, "b0b8b0", "shed"], [-1399.6, 718.6, 2.6, 5.4, .12, "e2e8e6", "glass"], [-1421.6, 697, 6, 2.2, .3, "e2e8e6", "glass"], [-1414.4, 697.4, 4.6, 2.2, .3, "e2e8e6", "glass"],
         [-1351.4, 725, 5.6, 7.6, .15, "a9b4b4", "shed"], [-1344, 725, 4.6, 8.4, .15, "a9bcc4", "shed"], [-1369, 729, 6, 5.4, .02, "c0343b", "shed"], [-1369.6, 738.8, 7, 5.4, .02, "a92c33", "shed"],
         [-1386.6, 730, 6, 2.6, .02, "d8dedb", "glass"], [-1388, 739, 6, 2, .02, "e4e6e4", "shed"], [-1397.2, 741, 2.2, 4, .02, "9aa9ab", "shed"], [-1428, 742.4, 6.4, 6.6, .02, "a7bcbc", "shed"],
         [-1363.6, 760., 7.6, 2.8, .02, "e2ddb8", "glass"], [-1446.6, 762, 5, 6, .02, "8d8f8f", "shed"]]
# Lines of the overhead picture: how far the plots reach behind the houses.
def _deep(s):
    return 53. if 190 < s < 262 else 40.


# Thicket between the old slate house and the road, crowns of the panoramas on both verges.
PLANTS = [(-1339.6, 768.4, LILAC, 1.25), (-1342.6, 769.2, LILAC, 1.2), (-1345.8, 768.8, LILAC, 1.25), (-1349., 769.6, LILAC, 1.1), (-1343., 762.4, APPLE, 1.35), (-1354., 769.4, HAZEL, 1.2), (-1359.6, 768.6, MAPLE, .62),
          (-1366., 768.8, HAZEL, 1.1), (-1372.4, 769.6, LILAC, 1.), (-1391.6, 768.6, HAZEL, 1.2), (-1382.8, 763.4, LILAC, .95), (-1412.4, 769.4, HAZEL, .8), (-1407., 769., MAPLE, .5), (-1405., 771., LILAC, .7),
          (-1424., 768.4, MAPLE, .95), (-1428.6, 770.2, MAPLE, .85), (-1433.4, 768.4, MAPLE, 1.), (-1438., 770., HAZEL, 1.7), (-1441.6, 767.6, MAPLE, .7), (-1420.4, 770.6, HAZEL, 1.5),
          (-1463.4, 769.4, HAZEL, 1.1), (-1467.8, 770.2, HAZEL, 1.2), (-1472., 769.6, HAZEL, 1.), (-1486., 768.4, HAZEL, .5), (-1510.4, 768., MAPLE, .8), (-1515., 766.6, MAPLE, .85),
          # Opposite side of the lane mouth: a broad maple over bare earth.
          (-1326.2, 767.4, MAPLE, 1.25), (-1311.4, 766.6, HAZEL, 1.2)]
QUARTER = Quarter("kommunalnikov", 1151, dict(K=K, L=L), ROOFS, SEEN, FENCE, asphalt=("K",), bounds=(-1518, 634, -1300, 773), fade=(-1530, 622, -1296, 790),
                  face={427812451: ("K", 11.6), 427812518: ("K", 12.6), 427812514: ("K", 11.6), 427812510: ("K", 12.4), 427812498: ("K", 13.4), 427812447: ("K", 12.)},
                  short={("K", -1): _deep, ("K", 1): _deep, ("L", 1): 30., ("L", -1): 30.}, garages=GARAGES, doors=DOORS, wires=("L",), sheds=SHEDS, plants=PLANTS,
                  # The turquoise roof stands clear above two bushes.
                  bald=[[(-1398, 755), (-1364, 755), (-1364, 772), (-1398, 772)]])
SITES = QUARTER.sites

# West of the plots, panoramas of May 2025 at (-1542,785), (-1572,789), (-1603,793),
# (-1631,803), (-1659,817) and of July 2025 at (-1612,794): crossroads with
# Kamyshlinskaya, birches on the south side, a shed for refuse bins, the fork.
# One arm goes to the cemetery, the other between the allotments to Blagodatnaya;
# the allotments themselves are read from the overhead picture.
W = Street([(-1520, 786), (-1555.2, 787.6), (-1572.4, 788.9), (-1607.8, 793), (-1631, 803.2), (-1658.9, 816.7), (-1686.4, 829.4), (-1713., 849.6), (-1744., 871.)], 11513)
NW = Street([(-1607.8, 793), (-1697.3, 727.6), (-1824.7, 639.6)], 11514)
KAM = Street([(-1514., 694.5), (-1543.5, 736.5), (-1555.2, 787.6)], 11515)
# Lane along the fence of the cemetery to the south of its yard.
SOUTH = Street([(-1655., 816.), (-1657.6, 842.), (-1660.4, 870.), (-1663., 896.)], 11517)
WEST = (W, NW, KAM, SOUTH)
_west = cKDTree(np.vstack([v._path(0.).data for v in WEST]))
# x, z, half sizes, turn, kind, height: crossings, the gravel between the arms, dug earth by the grey house.
PADS = [(-1361.6, 789., 11.6, 7.8, .05, .65, .046), (-1366.4, 793.6, 6.4, 3.4, .1, .5, .06), (-1553.8, 786.4, 7.6, 6.4, 0., 0., .027), (-1611., 795., 8., 6.6, .3, .2, .027), (-1667., 829.6, 14., 7.4, .5, 0., .03), (-1659., 838., 5.6, 11., -.1, 0., .028), (-1589., 795.6, 3.4, 2.2, 0., .65, .034),
        (-1356., 794.6, 5.6, 2.6, .1, .65, .05), (-1372.4, 794.8, 5., 2.4, -.2, .65, .05), (-1364.6, 795.6, 4.6, 1.5, 0., .5, .056), (-1352.4, 800.4, 3., 2.6, .4, .5, .05), (-1373.4, 803., 2.6, 3.6, .2, .65, .05),
        (-1310.6, 768.6, 2.4, 1.5, .3, .5, .05), (-1250.6, 770.4, 2.6, 1.6, .2, .5, .05)]
# Spoil heaps: x, z, radius, height.
HEAPS = [(-1353.6, 797.4, 1.7, .75), (-1369.8, 796.4, 1.5, .6), (-1357.8, 796.6, 1.1, .45), (-1250.8, 770.6, 1.4, .42)]
WEST_POSTS = [(-1541.9, 772.4, 7.6), (-1555., 793.9, 7.8), (-1598., 808., 8.), (-1631., 808.4, 8.6), (-1662., 824.8, 8.6)]
WEST_BRACES = [[-1539.2, 772.6, -1541.9, 772.4], [-1552.6, 794.6, -1555., 793.9]]
FORK = [(-1607.8, 793.), (-1621.6, 783.4), (-1628., 788.), (-1628.6, 797.), (-1625.4, 800.8)]
THICKET = [(-1629., 786.), (-1637., 779.), (-1641., 793.), (-1645., 803.), (-1637., 803.), (-1630., 798.)]
# Yard of the cemetery as the panorama (-1659,817) shows it from the road: open blue gates, a low
# dark fence, behind it a pale house with a small lantern on the roof. Nothing of the graves is drawn.
CEMETERY = dict(gate=[-1682.6, 832.2, -1686.8, 825.4, 2.9], bucket=[-1662., 824.8], green=[-1722.6, 880.6, 4., 3.4, -.5],
                house=dict(rect=[-1730., 889., 16., 8., .24], eaves=3.3, wall="d6dad8", fabric="siding_wall", roof="gable", rise=1.9, top="c3cbcd", verge="e2e5e3", socle=[.4, "8f8b82"],
                           open=[[2, x, 1.1, 1.2, 1.4, "window"] for x in (-5.4, -1.8, 1.8, 5.4)]+[[1, 0., 1.1, 1.2, 1.4, "window"]]),
                fences=[["picket", 1.2, "4d524d", "3b403d", 1, [-1682.6, 833.2, -1675., 838.6, -1664.6, 846.8]], ["picket", 1.2, "4d524d", "3b403d", 1, [-1664.6, 846.8, -1665.4, 866., -1667.6, 892.]]])
# Broken slabs, blocks and boards by the grey house: x, z, height, size, turn, tilt, colour, stuff.
DEBRIS = [(-1366.8, 795.2, .12, 2.6, .18, 1.2, .5, .12, "a9a499", "stone"), (-1367.6, 794., .3, 2.3, .16, 1.1, .9, -.18, "9f9a90", "stone"), (-1364.6, 793.4, .05, 1.5, .2, .9, 2.1, .2, "b3aea3", "stone"), (-1370.4, 795.8, .1, 3., .06, .22, .2, .06, "9b7d5c", "planks"),
          (-1370., 796.2, .18, 2.8, .06, .2, .5, .1, "8c7052", "planks"), (-1369.2, 794.8, .2, 2.6, .06, .2, -.3, .05, "a58763", "planks"), (-1356.4, 794.2, .1, 1.2, .5, .6, .4, .1, "8f8a84", "stone"), (-1355.2, 795., .1, .8, .4, .5, 1.4, .3, "a39e94", "stone"),
          (-1354.6, 793.2, .06, 1.9, .16, .9, 1., .14, "b0aba0", "stone"), (-1361.8, 791.6, .04, .7, .3, .5, .7, .2, "a65d45", "brickw"), (-1362.6, 792.4, .04, .5, .25, .4, 1.9, .3, "a65d45", "brickw"), (-1358.4, 790.6, .03, 1.1, .12, .7, 2.6, .1, "a9a499", "stone")]
# x, z, azimuth of the face, plate: main road or give way. The first is seen from behind only.
SIGNS = [[-1537., 781.4, 1.57, "main"], [-1568., 794.9, -1.57, "yield"], [-1555.6, 771.6, 3.14, "yield"]]
BINS = [-1589.4, 798.2, 3.6, 2.6, 3.05]
# Sheds and greenhouses of the allotments next to the road.
WEST_SHEDS = [[-1789., 672.6, 5., 4., -.6, "dfe4e2", "shed"], [-1786.4, 682.4, 3., 7., -.6, "c9d2d2", "shed"], [-1741., 709.4, 6.4, 3., -.6, "a9a79c", "shed"], [-1769.8, 737.6, 5., 3.6, -.7, "8fa3a1", "shed"],
              [-1717., 757.8, 3.6, 3., .4, "3f5f8c", "shed"], [-1692.4, 652.6, 3.4, 3., .7, "3f6f8c", "shed"], [-1645.6, 662.4, 6., 2.4, -.6, "dfe6e4", "glass"], [-1632.4, 712.6, 4.4, 4., .2, "8a8880", "shed"],
              [-1577.6, 764.6, 4., 3., .1, "dcd9e2", "shed"], [-1663.4, 632.8, 6., 4., -.6, "b9c2c0", "shed"], [-1711.4, 806., 4., 3., .3, "9a9890", "shed"], [-1766.4, 741.6, 3.4, 6., .8, "b5b3a8", "shed"]]


def west_bare(q):
    return -1840 < q.real < -1512 and 630 < q.imag < 860 and bool(_west.query((q.real, q.imag))[0] < 6.)


def _west_clear(q):
    q = np.asarray(q, float)
    out = _west.query(q)[0] < 4.5
    for r in (*WEST_SHEDS, BINS):
        out |= _inside(q, corners(r[:5], 1.2))
    for x, z, a, b, turn, *_ in PADS[2:6]:
        out |= np.hypot((q[:, 0]-x)/a, (q[:, 1]-z)/b) < 1.
    out |= _inside(q, FORK)
    # Meadow between the arms and the lawn of young trees south of the bend.
    return out


def west_beds():
    import yasnaya
    return yasnaya.cells("gardens", lambda q: (_west.query(q)[0] > 11.) & (_west.query(q)[0] < 74.) & ~_west_clear(q) & (q[:, 0] < -1556.) & ((q[:, 1] < 800) | (q[:, 0] < -1660)))


def _west_rows():
    """Hedges, birches and crowns of the panoramas, then the crowns of the picture."""
    rng = np.random.default_rng(11516)
    rows = []
    def run(v, s0, s1, step, offs, kinds):
        for d, lo, hi in offs:
            for s in np.arange(s0+rng.uniform(0, step), s1, step):
                k = int(rng.choice(kinds))
                rows.append((*v.at(float(s+rng.uniform(-.7, .7)), d+float(rng.uniform(-.8, .8))), k, round(float(rng.uniform(lo, hi))*(1. if k in (HAZEL, LILAC) else .46), 2)))
    # Round willows and shoots east of Kamyshlinskaya.
    rows += [(-1531.6, 772., MAPLE, .74), (-1526.4, 775., MAPLE, .8), (-1521.4, 771.4, MAPLE, .7), (-1545.6, 758.4, MAPLE, .62), (-1562.4, 762., MAPLE, .6)]
    rows += [(float(rng.uniform(-1538., -1516.)), float(rng.uniform(766., 778.)), HAZEL, round(float(rng.uniform(.45, .95)), 2)) for _ in range(26)]
    # South side: maples and hazel up to the crossroads, birches in rows behind it.
    run(W, 0., 26., 2.3, ((-6.6, 1.1, 1.6), (-9., 1.5, 2.1)), (HAZEL, HAZEL, MAPLE))
    run(W, 14., 76., 3.3, ((-11.4, 1.9, 2.4), (-15., 2., 2.5), (-19., 2., 2.6), (-24., 2.1, 2.7)), (BIRCH, BIRCH, BIRCH, ALDER))
    run(W, 22., 72., 3., ((-8.6, .5, .9), (-13., .7, 1.2)), (HAZEL, HAZEL, LILAC))
    # North side between the crossroads and the fork: a wall of maple.
    run(W, 44., 84., 2.1, ((6.6, 1.1, 1.6), (8.8, 1.5, 2.2)), (HAZEL, HAZEL, MAPLE, MAPLE))
    run(W, 42., 84., 4., ((12.5, 1.6, 2.2),), (MAPLE, HAZEL))
    # Behind the trodden fork a thicket closes the view between the arms.
    # Only the front of it is planted: nothing behind the second row can be seen.
    for _ in range(420):
        p = float(rng.uniform(-1682., -1628.)), float(rng.uniform(748., 818.))
        if len(rows) and _inside(np.array([p]), THICKET)[0] and min(math.dist(p, r[:2]) for r in rows) > 2.5:
            k = int(rng.choice((HAZEL, HAZEL, LILAC, MAPLE)))
            rows.append((*p, k, round(float(rng.uniform(1.2, 2.1))*(.5 if k == MAPLE else 1.), 2)))
    # Undergrowth between the birches and before the round willows.
    for a, b, c, d, n in ((-1660., 808., -1606., 834., 22), (-1556., 758., -1520., 772., 18), (-1690., 838., -1668., 856., 8)):
        rows += [(float(rng.uniform(a, c)), float(rng.uniform(b, d)), int(rng.choice((HAZEL, LILAC, HAZEL))), round(float(rng.uniform(.35, .8)), 2)) for _ in range(n)]
    # Closed hazel beyond the junction with Kamyshlinskaya, trees far behind it.
    run(Street([(-1571., 771.), (-1575., 749.), (-1561., 719.)], 11518), 0., 55., 2.2, ((0., 1.1, 1.5), (3.4, 1.4, 1.9)), (HAZEL, HAZEL, HAZEL, LILAC))
    run(Street([(-1632., 690.), (-1592., 648.), (-1548., 628.)], 11519), 0., 104., 4.4, ((0., 2.1, 2.7),), (MAPLE, BIRCH, ALDER))
    # Dark wall of trees along the lane by the cemetery.
    run(SOUTH, 6., 78., 4., ((-7., 1.3, 1.9), (-10.5, 2.1, 2.6)), (HAZEL, MAPLE, MAPLE, BIRCH))
    # The arm between the allotments.
    run(NW, 5., 52., 2.6, ((6., 1.5, 2.1), (8.8, 2.1, 2.7)), (HAZEL, HAZEL, MAPLE))
    run(NW, 52., 262., 2.6, ((5.8, .9, 1.5), (8., 1.2, 1.9)), (HAZEL, HAZEL, HAZEL, MAPLE, LILAC))
    run(NW, 34., 262., 2.8, ((-5.8, .8, 1.4), (-8., 1.1, 1.8)), (HAZEL, HAZEL, HAZEL, MAPLE, APPLE))
    # Birches by the bend, firs and young trees of the lawn, scrub over the meadow.
    rows += [(-1641., 818.6, BIRCH, 1.1), (-1644.6, 820., BIRCH, 1.2), (-1648., 822.6, BIRCH, 1.05), (-1636.6, 819.4, BIRCH, .95), (-1651.6, 826., BIRCH, 1.), (-1618.4, 816., BIRCH, .8), (-1609.6, 806.4, BIRCH, .7),
             (-1624.6, 822.4, SPRUCE, .5), (-1613.6, 826.4, SPRUCE, .42), (-1602.4, 822., SPRUCE, .46), (-1606.6, 812.6, APPLE, .7), (-1613., 815.4, APPLE, .75), (-1622., 813.6, APPLE, .7), (-1628., 819., APPLE, .75), (-1616.6, 822., HAZEL, .7),
             (-1642.4, 791.4, HAZEL, 1.5), (-1645.2, 790., HAZEL, 1.7), (-1640., 789., HAZEL, 1.3)]
    run(W, 118., 146., 2.6, ((6.6, .7, 1.1), (9., 1.1, 1.6), (12., 1.4, 1.9)), (HAZEL, HAZEL, MAPLE))
    run(W, 146., 206., 3.8, ((7.6, .5, .85), (10.4, .7, 1.15)), (HAZEL, LILAC, HAZEL))
    g = json.loads((Path(__file__).parent/"yasnaya_yards.json").read_text())["gardens"]["crowns"]
    q = np.array([r[:2] for r in g])
    d = _west.query(q)[0]
    for (x, z, r), far in zip(g, d):
        if not 10.5 < far < 62. or z > 800 and x > -1660 or x > -1560:
            continue
        n = int(abs(x*7.3+z*3.1)*10)
        if r < 1.6 or far > 34. and n % 5 > 1:
            continue
        rows.append((x, z, (APPLE, HAZEL, MAPLE, APPLE, LILAC)[n % 5], round((.45 if n % 5 == 2 else .7)+(r-1.6)*.16, 2)))
    q = np.array([r[:2] for r in rows])
    stand = cKDTree(np.array([p[:2] for p in (*WEST_POSTS, *SIGNS)]))
    ok = ~_west_clear(q) & (stand.query(q)[0] > 1.5)
    return [r for r, k in zip(rows, ok) if k]

# East end: grey corrugated hangar with white gates and a blue end wall, newer
# than the overhead picture; rows of sheet garages of the yard, its office.
HANGAR = dict(rect=[-1171.8, 755.2, 24., 8., .06], eaves=4.2, wall="8f9596", fabric="steel_wall", roof="gable", rise=.5, top="7c8486", verge="e6e6e0", socle=[.2, "8d897f"], open=[])
ROWS = [dict(rect=[-1191.5, 731.2, 48., 6.6, -.03], eaves=3.2, wall="a3adb0", fabric="steel_wall", roof="gable", rise=.5, top="9fb0b8", verge="8b9396", socle=[.2, "8d897f"], open=[]),
        dict(rect=[-1156.4, 734.6, 22., 6.6, .3], eaves=3.2, wall="a3adb0", fabric="steel_wall", roof="gable", rise=.5, top="93a9b2", verge="8b9396", socle=[.2, "8d897f"], open=[]),
        dict(rect=[-1146.8, 750.6, 10., 8.4, -.3], eaves=3., wall="c9c5b8", fabric="brickw", roof="gable", rise=1.2, top="9aa9ae", verge="8b9396", socle=[.3, "8d897f"], open=[])]
# Two storeys of grey blocks under a new grey hip roof, still being built in May 2025.
BLOCK = dict(rect=[-1364.4, 802.6, 10.6, 10.2, 3.2], eaves=6.4, wall="a39d93", fabric="brickw", roof="hip", rise=1.9, top="6d7277", verge="5d6064", socle=[.7, "77736d"],
             open=[[0, -3.4, 1.2, 1.5, 1.4, "window"], [0, -3.4, 4.1, 1.5, 1.6, "window"], [0, 3.4, 1.2, .9, 3.6, "window"], [0, 3.4, 5., .9, 1., "window"], [0, .8, .7, 1.1, 2.1, "door", "5e6266"],
                   [1, -2.6, 1.2, 1.3, 1.4, "window"], [1, 2.6, 4.1, 1.3, 1.4, "window"], [3, -2.6, 1.2, 1.3, 1.4, "window"], [3, 2.6, 4.1, 1.3, 1.4, "window"]])
YARD = [(-1231, 727), (-1231, 765.4), (-1186, 765), (-1186, 762), (-1158, 760), (-1141, 756), (-1141, 744), (-1146, 736), (-1168, 727)]
FENCES = [["sheet", 2.1, "9ba1a3", "7c8284", 1, [-1188.6, 765., -1200., 765.1, -1215., 765.3, -1230.6, 765.5]], ["sheet", 2.1, "9ba1a3", "7c8284", 0, [-1230.6, 765.5, -1230., 746., -1229.4, 727.6]],
          ["sheet", 2.1, "9ba1a3", "7c8284", 0, [-1229.4, 727.6, -1216.4, 727.2]]]
SIGN = [-1186.9, 765.2, 2.]
MAST = [-1149.6, 741., 22.]
DEAD = [-1300.6, 768.4, 13.]
FALLEN = [-1299., 771., -1291.6, 764.6]
BALCONY = [-1344.2, 750.4]
PALLETS = [[-1376., 797.4, .3], [-1378., 798.2, 1.2], [-1374.2, 799., .1]]
# Concrete posts of the north verge, the braced one and the lamp of the panoramas; twin posts on the south side.
POSTS = [(-1163., 765.2, 9.), (-1197.5, 769.4, 9.), (-1232., 771.2, 9.), (-1267., 771.6, 9.), (-1311., 772.2, 9.), (-1344., 772.6, 8.6), (-1388., 774.4, 8.6), (-1402.4, 773.4, 8.6), (-1422.6, 775., 8.6), (-1453.6, 776.8, 8.6), (-1484., 778., 8.6), (-1515., 779.6, 8.6)]
BRACE = [-1313.6, 770.4, -1311., 772.2]
LAMP = [-1402.4, 773.4]
TWIN = [-1374.8, 788.4, 8.]
WALK = (62., 224.)  # pavement on the wood side, metres along K

_axis = K._path(0.)
_lane = L._path(0.)


def _clear(points):
    """Nothing grows here: buildings, the yard, roadways, the pavement."""
    q = np.asarray(points, float)
    out = _inside(q, YARD) | (_axis.query(q)[0] < 4.4) | (_lane.query(q)[0] < 3.6)
    for v in (HANGAR, *ROWS, BLOCK):
        out |= _inside(q, corners(v["rect"], 2.))
    i = _axis.query(q)[1]
    along = np.array([_along(p) for p in q[(q[:, 1] > 765) & (q[:, 1] < 790)]]).reshape(-1, 2)
    on = np.zeros(len(q), bool)
    on[(q[:, 1] > 765) & (q[:, 1] < 790)] = (along[:, 0] > WALK[0]-1) & (along[:, 0] < WALK[1]+1) & (along[:, 1] > 0) & (along[:, 1] < 6.2)
    return out | on


def _along(p):
    """Metres along K and to the south of it."""
    best = (1e9, 0., 0.)
    s0 = 0.
    for a, b in zip(K.axis, K.axis[1:]):
        l = math.dist(a, b)
        u = (b[0]-a[0])/l, (b[1]-a[1])/l
        t = min(max((p[0]-a[0])*u[0]+(p[1]-a[1])*u[1], 0.), l)
        q = a[0]+u[0]*t, a[1]+u[1]*t
        d = math.dist(p, q)
        if d < best[0]:
            best = d, s0+t, math.copysign(d, p[1]-q[1])
        s0 += l
    return best[1], best[2]


def _belts():
    """Scrub on both verges: dense young maples and hazel east of the lane,
    birches with undergrowth on the wood side west of the grey house."""
    rng = np.random.default_rng(11512)
    rows = []
    def belt(x0, x1, step, offs, kinds):
        for d, lo, hi in offs:
            for x in np.arange(x0, x1, step):
                i = int(np.argmin(abs(_axis.data[:, 0]-x)))
                p = float(x+rng.uniform(-.8, .8)), float(_axis.data[i, 1]+d+rng.uniform(-.9, .9))
                k = int(rng.choice(kinds))
                rows.append((*p, k, round(float(rng.uniform(lo, hi))*(1. if k in (HAZEL, LILAC) else .46), 2)))
    belt(-1331., -1158., 2.5, ((7.4, 1., 1.5), (10., 1.3, 1.9)), (HAZEL, HAZEL, HAZEL, MAPLE, ALDER))
    belt(-1331., -1158., 4.6, ((13.4, 1.5, 2.1),), (HAZEL, MAPLE, ALDER))
    belt(-1288., -1236., 1.9, ((-6., .7, 1.1), (-7.8, 1., 1.5), (-10., 1.4, 1.9)), (HAZEL, HAZEL, HAZEL, MAPLE))
    belt(-1331., -1158., 2.2, ((6.3, .45, .8),), (HAZEL, HAZEL, LILAC))
    belt(-1512., -1400., 2.7, ((6.4, .9, 1.4), (8.8, 1.2, 1.8)), (HAZEL, HAZEL, MAPLE, ALDER))
    belt(-1512., -1400., 5., ((12., 1.9, 2.3), (17., 2., 2.5)), (BIRCH, BIRCH, MAPLE))
    # The wood goes on behind the edge on the overhead picture.
    for x0, x1 in ((-1512., -1400.), (-1331., -1158.)):
        belt(x0, x1, 7., ((23., 1.9, 2.6), (30., 1.9, 2.6), (38., 2., 2.7), (47., 2., 2.8)), (BIRCH, MAPLE, MAPLE, ALDER) if x0 > -1400 else (BIRCH, BIRCH, MAPLE))
    # Overgrown waste ground round the dead poplar.
    for _ in range(190):
        x, z = float(rng.uniform(-1322., -1240.)), float(rng.uniform(734., 768.))
        if not (-1308 < x < -1288 and z > 763):
            low = -1306 < x < -1290
            rows.append((x, z, int(rng.choice((HAZEL, HAZEL, HAZEL, LILAC))), round(float(rng.uniform(.35, .6) if low else rng.uniform(.55, 1.25)), 2)))
    rows += [(-1352.8, 792., BIRCH, .95), (-1359.4, 789.6, BIRCH, 1.05), (-1336.8, 789., BIRCH, .85), (-1381.6, 790., MAPLE, .9), (-1346., 799., HAZEL, 1.2), (-1341., 803., HAZEL, 1.4), (-1307., 767., HAZEL, .9), (-1304., 764., HAZEL, .8)]
    q = np.array([r[:2] for r in rows])
    posts = cKDTree(np.array([p[:2] for p in POSTS]+[TWIN[:2], DEAD[:2], [-1481., 790.], [-1481., 795.], [-1482., 800.]]))
    ok = ~_clear(q) & (posts.query(q)[0] > 1.5) & (_axis.query(q)[0] > 5.2)
    return [r for r, k in zip(rows, ok) if k]


def _west_trees(tr, height):
    rows = _west_rows()
    q = tr[:, [0, 2]].astype(float)
    near = np.flatnonzero((q[:, 0] > -1840) & (q[:, 0] < -1514) & (q[:, 1] > 630) & (q[:, 1] < 896))
    spots = cKDTree(np.array([r[:2] for r in rows]))
    lawn = _inside(q[near], [(-1614, 797), (-1634, 807), (-1634, 830), (-1600, 830), (-1600, 799)]) | _inside(q[near], [(-1618, 789), (-1640, 776), (-1654, 811), (-1630, 800)])
    move = near[_west_clear(q[near]) | lawn | (spots.query(q[near])[0] < 1.6)]
    rng = np.random.default_rng(11517)
    for i, (x, z, kind, size) in zip(move, rows):
        tr[i, :5] = x, height(x, z), z, kind, size
    if len(move) > len(rows):
        raise ValueError("more trees than places west of Kommunalnikov")
    print("Kommunalnikov, west:", len(move), "trees moved,", len(rows)-len(move), "added", flush=True)
    return np.vstack((tr, np.array([(x, height(x, z), z, k, c, rng.uniform(0, 6.283)) for x, z, k, c in rows[len(move):]]))).astype("<f4")


def trees(tr, height):
    tr = _west_trees(QUARTER.trees(tr, height).copy(), height)
    rng = np.random.default_rng(11513)
    rows = _belts()
    q = tr[:, [0, 2]].astype(float)
    near = np.flatnonzero((q[:, 0] > -1530) & (q[:, 0] < -1138) & (q[:, 1] > 722) & (q[:, 1] < 815))
    move = near[_clear(q[near]) | (np.hypot(q[near, 0]-DEAD[0], q[near, 1]-DEAD[1]) < 1.6)]
    for i, (x, z, kind, size) in zip(move, rows):
        tr[i, :5] = x, height(x, z), z, kind, size
    if len(move) > len(rows):
        raise ValueError("more trees than places on Kommunalnikov")
    print("Kommunalnikov:", len(move), "trees moved,", len(rows)-len(move), "added", flush=True)
    return np.vstack((tr, np.array([(x, height(x, z), z, k, c, rng.uniform(0, 6.283)) for x, z, k, c in rows[len(move):]]))).astype("<f4")


def surfaces(layers, x0, z0, pixel):
    QUARTER.lanes(layers, x0, z0, pixel)
    paved, stone, dirt = layers
    i0, j0 = int((-1524-x0)//pixel), int((720-z0)//pixel)
    cut = np.s_[j0:j0+44, i0:i0+196]
    zz, xx = np.mgrid[cut]
    q = np.column_stack((xx.ravel()*pixel+x0+1., zz.ravel()*pixel+z0+1.))
    yard = _inside(q, YARD).reshape(xx.shape)
    for layer, v in ((paved, 0), (stone, 0), (dirt, 225)):
        layer[cut] = np.where(yard, v, layer[cut])
    # Trodden pale ground before the hangar, on the panorama right up to the road.
    fore = _inside(q, [(-1187, 761), (-1158, 758), (-1158, 767), (-1186, 770)]).reshape(xx.shape)
    for layer, v in ((paved, 0), (stone, 0), (dirt, 225)):
        layer[cut] = np.where(fore, v, layer[cut])
    rim = np.clip((6.-_axis.query(q)[0])/1.8, 0, 1).reshape(xx.shape)*(q[:, 0] < -1160).reshape(xx.shape)*(1-paved[cut]/255.)
    dirt[cut] = np.maximum(dirt[cut], (rim*215).astype(dirt.dtype))
    # The arm to the cemetery is not among the streets of the map.
    i0, j0 = int((-1750-x0)//pixel), int((775-z0)//pixel)
    cut = np.s_[j0:j0+52, i0:i0+77]
    zz, xx = np.mgrid[cut]
    d = W._path(0.).query(np.stack((xx*pixel+x0+1., zz*pixel+z0+1.), -1))[0]
    k = np.clip((3.6-d)/1.2, 0, 1)*np.clip((xx*pixel+x0+1742.)/16., 0, 1)
    paved[cut] = np.maximum(paved[cut], (k*215).astype(paved.dtype))
    q = np.stack((xx*pixel+x0+1., zz*pixel+z0+1.), -1)
    fork_ = _inside(q.reshape(-1, 2), FORK).reshape(xx.shape)
    # Grass comes right up to these roads, the map would add a wide gravel rim.
    i0, j0 = int((-1830-x0)//pixel), int((636-z0)//pixel)
    cut = np.s_[j0:j0+130, i0:i0+153]
    zz, xx = np.mgrid[cut]
    q = np.stack((xx*pixel+x0+1., zz*pixel+z0+1.), -1)
    d = _west.query(q)[0]
    ends = np.min([np.hypot(q[..., 0]-x, q[..., 1]-z) for x, z in (NW.at(float(NW.cum[-1]), 0.), KAM.at(0., 0.))], 0)
    hide = (d > 2.4) & (d < 13.) & (ends > 18.)
    for layer in (paved, stone, dirt):
        layer[cut] = np.where(hide, 0, layer[cut])
    i0, j0 = int((-1750-x0)//pixel), int((775-z0)//pixel)
    cut = np.s_[j0:j0+52, i0:i0+77]
    paved[cut] = np.where(fork_, 215, paved[cut])


def mown(near, x0, z0, pixel):
    """Weeds and no garden flowers along the road and on the waste ground."""
    QUARTER.mown(near, x0, z0, pixel)
    i0, j0 = int((-1530-x0)//pixel), int((724-z0)//pixel)
    zz, xx = np.mgrid[j0:j0+56, i0:i0+196]
    d = _axis.query(np.stack((xx*pixel+x0+1., zz*pixel+z0+1.), -1))[0]
    cut = np.s_[j0:j0+56, i0:i0+196]
    near[cut] = np.where(d < 48, np.maximum(near[cut], 112), near[cut]).astype(near.dtype)
    # Nobody mows between the arms, under the birches and by the round willows.
    i0, j0 = int((-1840-x0)//pixel), int((636-z0)//pixel)
    cut = np.s_[j0:j0+130, i0:i0+162]
    zz, xx = np.mgrid[cut]
    d = _west.query(np.stack((xx*pixel+x0+1., zz*pixel+z0+1.), -1))[0]
    near[cut] = np.where(d < 34, np.minimum(near[cut], 92), near[cut]).astype(near.dtype)
    i0, j0 = int((-1838-x0)//pixel), int((630-z0)//pixel)
    zz, xx = np.mgrid[j0:j0+115, i0:i0+160]
    d = _west.query(np.stack((xx*pixel+x0+1., zz*pixel+z0+1.), -1))[0]
    cut = np.s_[j0:j0+115, i0:i0+160]
    near[cut] = np.where(d < 60, np.maximum(near[cut], 112), near[cut]).astype(near.dtype)


def lamps(rows):
    """One lamp on the panoramas between the lane and the old slate house."""
    return [q for q in rows if not (-1520 < q[0] < -1160 and 755 < q[1] < 800 and _axis.query(q[:2])[0] < 9.) and not (-1345 < q[0] < -1322 and 715 < q[1] < 776) and not (q[0] < -1524 and _west.query(q[:2])[0] < 9.)]


def verge(rows):
    at = lambda p: (p[0], p[2] if len(p) == 6 else p[1])
    return [p for p in rows if not (-1520 < p[0] < -1150 and 740 < at(p)[1] < 800 and _axis.query(at(p))[0] < 13.) and not (-1840 < p[0] < -1524 and 630 < at(p)[1] < 860 and _west.query(at(p))[0] < 13.)]


def lanes(add):
    end = float(K.cum[-1])
    add(0., K, 44., end, 2.95, .036, (14., 0.), skirt=.9)
    add(0., W, 0., float(W.cum[-1]), 2.95, .036, (0., 14.), skirt=.9)
    add(0., SOUTH, .5, float(SOUTH.cum[-1]), 2.5, .032, (3., 14.), skirt=.7)
    add(0., NW, 0., float(NW.cum[-1]), lambda s: (2.8+4.4*max(0., 1-s/13.)**2,)*2, .042, (0., 0.), skirt=1.)
    last = float(KAM.cum[-1])
    add(0., KAM, 0., last, lambda s: (2.85+5.*max(0., 1-(last-s)/12.)**2,)*2, .042, (40., 0.), skirt=.9)
    add(0., L, 1.2, 92., lambda s: (2.2+4.*max(0., 1-(s-1.2)/9.)**2,)*2, .052, (0., 14.))


def fork(out):
    """Trodden ground from one arm to the other. Returns points of it: the roads
    draw no shoulder there."""
    start = float(W._path(0.).query((-1607.8, 793.))[1])
    start = min(np.arange(0., W.cum[-1], .5), key=lambda s: math.dist(W.at(float(s), 0.), (-1607.8, 793.)))
    rows, points = [[] for _ in range(6)], []
    for s in np.arange(2., 19.4, 1.4):
        a, b = np.array(NW.at(float(s), 0.)), np.array(W.at(float(start+s*1.12), 0.))
        l = float(np.hypot(*(b-a)))
        n = (b-a)/l
        # From edge to edge of the two roadways, not over them.
        cut = min(2.3, l*.32)
        a, l = a+n*cut, l-2*cut
        # Six strips side by side, a single one would not follow the ground.
        for k, row in enumerate(rows):
            m = a+n*l*(k+.5)/6
            row.append([*np.round(m, 2).tolist(), *np.round(n, 4).tolist(), round(l/12+.02, 2), round(l/12+.02, 2), round(min(1., (19.-s)/6.), 2), 1., 1., 0.])
        points += [a+n*l*k for k in np.linspace(0., 1., max(2, int(l)))] if s < 17 else []
    out.extend([.65, .052, row, .3] for row in rows)
    return cKDTree(np.array(points))


def _off_fork(tufts):
    q = np.array(tufts).reshape(-1, 2)
    return [float(v) for v in q[~_inside(q, FORK)].ravel()]


def furniture():
    plots = QUARTER.plot_set()
    plots["fences"] = [*plots["fences"], *FENCES, *CEMETERY["fences"]]
    walk = [[*K.at(float(s), 3.5), *K.at(float(s), 5.4)] for s in np.arange(*WALK, 3.)] if K.at(100., 4.)[1] > K.at(100., 0.)[1] else [[*K.at(float(s), -3.5), *K.at(float(s), -5.4)] for s in np.arange(*WALK, 3.)]
    rng = np.random.default_rng(1151)
    tufts = []
    for s in np.arange(50., float(K.cum[-1])-4, .6):
        for side in (-1, 1):
            p = K.at(float(s), side*float(rng.uniform(3.7, 6.4)))
            if rng.random() < .75 and not _clear([p])[0] and _lane.query(p)[0] > 4.6:
                tufts += [round(float(v), 2) for v in p]
    for _ in range(7200):
        p = float(rng.uniform(-1326., -1236.)), float(rng.uniform(734., 772.))
        if _axis.query(p)[0] > 3.6 and _lane.query(p)[0] > 4.4 and not _clear([p])[0]:
            tufts += [round(p[0], 2), round(p[1], 2)]
    for v, top in ((W, 172.), (NW, 262.), (KAM, 90.)):
        for s in np.arange(1., top, .5):
            for side in (-1, 1):
                p = v.at(float(s), side*float(rng.uniform(3.5, 6.2)))
                if rng.random() < .8 and _west.query(p)[0] > 3.4:
                    tufts += [round(float(q), 2) for q in p]
    for a, b, c, d, n in ((-1664., 806., -1602., 836., 2600), (-1562., 766., -1524., 783., 900)):
        for _ in range(n):
            p = float(rng.uniform(a, c)), float(rng.uniform(b, d))
            if _west.query(p)[0] > 3.6 and not _west_clear([p])[0]:
                tufts += [round(p[0], 2), round(p[1], 2)]
    # Uncut meadow round the fork and before the birches.
    for _ in range(3400):
        p = float(rng.uniform(-1660., -1530.)), float(rng.uniform(770., 826.))
        if 3.6 < _west.query(p)[0] < 17. and not _west_clear([p])[0]:
            tufts += [round(p[0], 2), round(p[1], 2)]
    plots["barns"] = [*plots["barns"], *WEST_SHEDS]
    x, z = SITES[427812498][0]["rect"][:2]
    g = min((g for g in plots["gates"] if g["w"] == 5.), key=lambda g: math.dist((g["x"], g["z"]), (x, z)))
    return dict(arch=[g["x"], g["z"], g["a"], g["w"]], heaps=[list(h) for h in HEAPS], west_posts=[list(p) for p in WEST_POSTS], west_braces=WEST_BRACES, signs=SIGNS, bins=BINS, debris=DEBRIS, cemetery=CEMETERY,
                homes=[g[0] for g in SITES.values()], plots=plots, hangar=HANGAR, rows=ROWS, block=BLOCK, sign=SIGN, mast=MAST, dead=DEAD, fallen=FALLEN, balcony=BALCONY, pallets=PALLETS,
                posts=[list(p) for p in POSTS], brace=BRACE, lamp=LAMP, twin=TWIN, walk=walk, tufts=_off_fork(tufts))
