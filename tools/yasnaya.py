"""Yasnaya and the crossing stretch of Butuzova, known from the overhead picture alone.

Esri World Imagery gives the footprints, the colour of the roofs, the run of the
ridges, outbuildings, crowns and dug beds. No panorama stands inside: walls,
windows, storeys, porches, fences and gates are estimates. The corner of
Butuzova and Kamyshlinskaya is on a panorama of September 2025 at (-1312,390).
Plots and houses come from tools/private_homes.py; hooked in by yanitskogo.py.
"""
import base64
import json
from pathlib import Path
import zlib
import numpy as np
from scipy.spatial import cKDTree
import private_homes
from private_homes import Quarter, HAZEL, MAPLE, APPLE, LILAC
from private_street import Street
from agadullina import corners, _inside


def _h(wall, fabric, eaves, rise, **more):
    return dict(wall=wall, fabric=fabric, eaves=eaves, rise=rise, **more)


# Heights by the shadows of the overhead picture: a block of five storeys on Lyzhnaya throws 12 m,
# most houses here 2-3.5 m behind the eaves, that is one storey with an attic. Only 427812495 and
# 427812491 throw 4-5 m. Walls differ on purpose, there is no picture from the ground.
SEEN = {
    31134393: _h("d8c7a0", "siding_wall", 3.1, 3.7, verge="e4dcc8", n=3),
    427812508: _h("e0ddd3", "plaster", 3., 3.5, verge="d9d9d4", n=3, wing=["back", .3, 2.6, "bdb8ab", "brickw", "lean"]),
    427812512: _h("cfae7c", "brickw", 3.3, 3.6, verge="d5d3ca", n=4),
    427812516: _h("a5674f", "brickw", 2.8, 3., verge="6a4a40", n=2),
    427812449: _h("9fb0b6", "siding_wall", 3., 3.6, verge="e4e4df", n=3, wing=["back", .34, 2.5, "8f8a7f", "planks", "lean"]),
    427812453: _h("c9a184", "brickw", 3.1, 3.3, verge="8a3a40", n=3),
    427812456: _h("d3cec2", "brickw", 2.9, 3.3, verge="9aa3a2", n=3),
    427812461: _h("5f8f7c", "planks", 2.6, 2.6, trim="e4e4df", n=2),
    427812465: _h("cdbb95", "siding_wall", 3., 3.2, verge="6a645c", n=4),
    31134384: _h("6f93a8", "planks", 2.6, 2.7, trim="e4e4df", n=3),
    31134394: _h("b1aca0", "brickw", 2.9, 3.2, verge="d5d3ca", n=3, wing=["back", .36, 2.5, "c9c4b6", "brickw", "lean"]),
    427812495: _h("cbab93", "brickw", 5.2, 3.2, verge="8f4a4c", n=3),
    427812509: _h("d9cfae", "siding_wall", 3., 2.9, verge="b9bfbc", n=3),
    427812513: _h("c4bfb0", "brickw", 2.8, 2.8, verge="3a7a70", n=3),
    427812517: _h("7d6048", "planks", 2.8, 2.8, trim="d9d5c6", n=3),
    427812450: _h("dedacd", "plaster", 3.2, 3.6, verge="d9d9d2", n=3, wing=["back", .28, 2.6, "dedacd", "plaster", "lean"]),
    427812454: _h("8a6a4c", "planks", 2.5, 2.4, trim="3f6f9a", n=3),
    427812458: _h("b98f66", "brickw", 2.7, 2.5, verge="5f3f3a", n=3),
    31134403: _h("bdb4a2", "brickw", 3.3, 3.5, verge="c9cdca", n=3),
    427812463: _h("a87a5c", "brickw", 3.1, 3.2, verge="cfd3d1", n=4),
    427812491: _h("d6cdb9", "plaster", 5.2, 3., verge="8d9f9f", n=4),
    # Yellow wall under a pink roof, seen over the red fence on the panorama (-1312,390).
    427812503: _h("d9bf82", "plaster", 3.4, 4., verge="e9e2d2", n=3),
    427812477: _h("a9765a", "brickw", 3.3, 3.8, verge="4a3632", n=4),
    427650448: _h("cdbf9f", "brickw", 2.9, 3.3, verge="b9beba", n=3),
}
_data = json.loads((Path(__file__).parent/"yasnaya_yards.json").read_text())
private_homes.YARDS["yasnaya"] = _data["yasnaya"]
Y = Street([(-1218., 442.8), (-1278.5, 538.4), (-1337.7, 632.2)], 1109)
B = Street([(-1319.3, 387.8), (-1310.2, 390.8), (-1224.2, 437.), (-1218., 442.8), (-1148.7, 483.8)], 1019)
# Lane behind the last houses, from Kamyshlinskaya's back plots to the end of Stadionnaya.
E = Street([(-1356., 622.4), (-1337.7, 632.2), (-1318., 646.), (-1290., 662.), (-1275.5, 670.)], 11091)

# id, street, x, z, width, depth, angle, storeys, roof, ridge along local x or z, h for a hip.
ROOFS = [
    (31134393, "Y", -1241.7, 453., 15.1, 14.4, 2.152, 2, "c93a3c", "z"), (427812508, "Y", -1251.3, 470.5, 16., 13.1, -.973, 2, "d3d8d8", "z"),
    (427812512, "Y", -1262.1, 485.3, 16.7, 15.5, 2.204, 2, "8b9d9b", "h"), (427812516, "Y", -1275.1, 501.4, 12.7, 12.4, 3.719, 1, "ad2f3a", "z"),
    (427812449, "Y", -1285.1, 524.2, 16.2, 15.2, -1.017, 2, "a9b5b0", "z"), (427812453, "Y", -1298.1, 542.2, 14.9, 12.9, -1.039, 2, "b43c47", "z"),
    (427812456, "Y", -1312., 563.1, 14.1, 12.8, .55, 2, "9fb1b0", "z"), (427812461, "Y", -1318.9, 577.5, 11.2, 9.3, -1.034, 1, "b2bdb8", "z"),
    (427812465, "Y", -1335.3, 598.5, 14., 13.5, .564, 2, "9fadab", "x"), (31134384, "Y", -1344.4, 616.5, 13.2, 10.8, 2.152, 1, "9eadab", "z"),
    (31134394, "Y", -1216.6, 468.2, 17.9, 13.7, 3.722, 2, "a3b2b0", "z"), (427812495, "Y", -1227.5, 488.2, 15.8, 12.7, -1.053, 2, "bd484c", "z"),
    (427812509, "Y", -1241.4, 507.2, 14.5, 12.7, -.994, 2, "9caca7", "h"), (427812513, "Y", -1256.4, 526., 13., 12.7, 2.147, 1, "2b887c", "h"),
    (427812517, "Y", -1271.5, 551.7, 15.1, 10.9, 2.148, 1, "567681", "h"), (427812450, "Y", -1280.6, 568.2, 15.4, 14.6, .635, 2, "b42a38", "z"),
    (427812454, "Y", -1292.2, 587.1, 13., 8.7, .601, 1, "a61f2d", "x"), (427812458, "Y", -1307.8, 605.3, 11.2, 9.7, .585, 1, "6f4641", "x"),
    (31134403, "Y", -1320.9, 624.8, 16., 13.3, 2.152, 2, "abb9b4", "z"),
    (427812463, "E", -1334.7, 647.1, 20.3, 12.6, .548, 2, "a0aeab", "x"), (427812491, "E", -1362.7, 631.5, 18.6, 11.4, -1.004, 2, "8d9f9f", "x"),
    (427812503, "B", -1252.7, 398.4, 14., 12.1, -2.561, 2, "c65a5f", "x"),
]
# x, z, width, depth, angle, roof, kind. Long garages stand end-on to the lane.
A, D = .56, 2.13
SHEDS = [[-1219.4, 455.8, 12., 4., D, "2f66a8", "shed"], [-1280.4, 513.4, 15., 4.6, A, "7a2430", "shed"], [-1301.4, 555.2, 10.5, 4.8, A, "bd2c38", "shed"], [-1264.4, 563.4, 6., 6., A, "3a8a76", "shed"],
         [-1252.2, 551.3, 5.5, 4.5, A, "b5583f", "shed"], [-1258.3, 579., 6., 6., A, "b04a44", "shed"], [-1236.7, 528.9, 9.6, 5.6, A, "4a7fb0", "shed"], [-1228., 529.7, 2.8, 6., A, "e2e6e2", "glass"],
         [-1208., 498.6, 8.6, 4.8, D, "a03038", "shed"], [-1306.8, 484.8, 7.6, 5.4, A, "b03a40", "shed"], [-1312.9, 503., 6., 5., A, "9aa8a8", "shed"], [-1302.5, 509.9, 6., 4.6, A, "9db0b0", "shed"],
         [-1316.3, 527.1, 13., 5., A, "aebcb8", "shed"], [-1324.1, 547., 15., 5.4, A, "a3b0ac", "shed"], [-1342.3, 565.2, 19., 4.4, D, "a9a797", "shed"], [-1337., 548., 15., 4.4, D, "c5c0b4", "shed"],
         [-1326.7, 590.2, 11., 5.4, A, "6b5448", "shed"], [-1352.7, 600.6, 15., 5.6, A, "93a3a0", "shed"], [-1267., 539.2, 8., 5.4, A, "8b8a86", "shed"], [-1306., 628.2, 9.6, 4.6, A, "a9b5b0", "shed"],
         [-1301.6, 644.6, 6., 5.6, A, "2c5a60", "shed"], [-1293.8, 646.4, 15., 3.8, D, "c5c8c0", "shed"], [-1282.6, 469.2, 7.6, 5.6, A, "e0e2de", "shed"], [-1261., 439., 8.6, 4.8, D, "6f8a90", "shed"],
         [-1275.6, 457., 12., 2.8, D, "e2e8e6", "glass"]]


def _free_sheds():
    """Outbuildings read by eye keep half a metre from the measured houses."""
    from shapely import Polygon
    homes = [Polygon(corners(r[2:7])).buffer(.3) for r in ROOFS]
    return [s for s in SHEDS if sum(Polygon(corners(s[:5])).intersection(h).area for h in homes) < 1.5]


QUARTER = Quarter("yasnaya", 1109, dict(Y=Y, B=B, E=E), ROOFS, SEEN, bounds=(-1366., 378., -1182., 676.), fade=(-1326., 380., -1144., 682.), sheds=_free_sheds(), wires=("Y", "E"),
                  short={("Y", 1): 40., ("Y", -1): 35., ("B", -1): 32., ("B", 1): 14., ("E", 1): 22., ("E", -1): 22.}, own=(("E", 1), ("E", -1), ("B", 1)),
                  # Fences and yards of Kamyshlinskaya, Stadionnaya and Kommunalnikov belong to their modules.
                  plants=[(-1317.2, 383.2, HAZEL, 1.75), (-1318.8, 381.4, HAZEL, 1.5), (-1315.6, 382., HAZEL, 1.2), (-1310., 371.4, MAPLE, .75), (-1307.6, 368.2, MAPLE, .7), (-1311.6, 366.6, HAZEL, 1.6), (-1308.8, 373.4, HAZEL, 1.2),
                          # Before the green roof of no. 35 and by the red fence, panorama (-1312,390).
                          (-1302.8, 407.4, APPLE, .95), (-1300.6, 405.8, APPLE, 1.05), (-1291.3, 392.9, APPLE, .95)],
                  weeds=[[(-1330., 372.), (-1296., 372.), (-1278., 402.), (-1300., 418.), (-1330., 404.)]])
# Two single houses behind the neighbouring quarters: at the western end of the back lane and
# on Butuzova beyond Kamyshlinskaya. Shadows of 3-4 m, one storey each.
V = Street([(-1411., 582.5), (-1386., 601.), (-1356., 622.4)], 11092)
U = Street([(-1315.4, 396.6), (-1321., 393.), (-1329., 387.2), (-1336.4, 381.6), (-1350.2, 370.4), (-1376., 354.4), (-1398.9, 341.1)], 11093)
_plain = dict(sheds=[], crowns=[[-1400., 632., 1.7], [-1376., 372., 1.7]], soil=dict(_data["yasnaya"]["soil"], bits=base64.b85encode(zlib.compress(bytes(len(zlib.decompress(base64.b85decode(_data["yasnaya"]["soil"]["bits"])))))).decode()))
private_homes.YARDS["yasnaya_end"] = private_homes.YARDS["yasnaya_corner"] = _plain
END = Quarter("yasnaya_end", 11092, dict(V=V), [(427812477, "V", -1393.5, 617.2, 16.6, 14.2, -1.006, 1, "5e3c36", "h")], SEEN, bounds=(-1416., 588., -1377., 636.), wires=(), short={("V", 1): 31., ("V", -1): 31.})
CORNER = Quarter("yasnaya_corner", 11093, dict(U=U), [(427650448, "U", -1384.9, 362.8, 12.4, 11.1, 3.617, 1, "a9b1b0", "x")], SEEN, bounds=(-1402., 346., -1368., 386.), wires=(), short={("U", 1): 26., ("U", -1): 26.})
QUARTERS = (QUARTER, END, CORNER)
# Kamyshlinskaya on both sides of Butuzova: even asphalt with a broken line, September 2025.
K2 = Street([(-1238.4, 282.), (-1310.18, 390.82), (-1382., 499.4)], 11094)
SPOTS = [g[0]["rect"][:2] for q in QUARTERS for g in q.sites.values()]
ROAD = Street([(-1218., 442.8), (-1337.7, 632.2)], 1109)
ROAD._path = lambda spare: cKDTree(np.vstack([v._path(spare).data for v in (Y, B, E, V, U)]))


def bare(q):
    return QUARTER.bare(q)


def paving(layers, x0, z0, pixel):
    """The ground map keeps asphalt under these lanes, or grass grows through them."""
    i0, j0, i1, j1 = (int((v-o)//pixel) for v, o in ((-1400., x0), (270., z0), (-1190., x0), (510., z0)))
    cut = np.s_[j0:j1, i0:i1]
    zz, xx = np.mgrid[cut]
    q = np.stack((xx*pixel+x0+pixel*.5, zz*pixel+z0+pixel*.5), -1)
    paved = layers[0]
    # The mapped mouth lies too far north, there is grass under the posts.
    near = lambda v, a, b: cKDTree(np.array([v.at(float(s), 0.) for s in np.arange(a, b, .8)])).query(q)[0]
    old = Street([(-1310.18, 390.82), (-1319.28, 387.83), (-1350.2, 369.6), (-1370., 358.)], 11095)
    wipe = (near(old, 0., old.cum[-1]) < 7.5) & (near(U, 0., U.cum[-1]) > 3.2) & (near(K2, 0., K2.cum[-1]) > 3.8) & (q[..., 0] < -1311.) & (q[..., 0] > -1356.)
    for layer in layers:
        layer[cut] = np.where(wipe, 0, layer[cut])
    for v, a, b, half in ((K2, 6., K2.cum[-1]-6., 3.4), (B, 9., 116., 3.), (U, 0., 25., 3.)):
        line = np.array([v.at(float(s), 0.) for s in np.arange(a, b, .8)])
        d = cKDTree(line).query(q)[0]
        k = np.clip((half-d)/1.2+.5, 0, 1)
        paved[cut] = np.maximum(paved[cut], (k*220).astype(paved.dtype))


def lanes(add):
    """Sandy earth lanes without asphalt."""
    add(.65, Y, 1., float(Y.cum[-1]), lambda s: (2.2+3.4*max(0., 1-(s-1.)/8.)**2,)*2, .052, (2., 3.))
    # Butuzova has fresh asphalt from Kamyshlinskaya on, as far as the panorama shows it.
    # The photo shows next to no seam where it meets the old surface.
    add(.24, B, 12.3, 122., lambda s: (2.7+3.6*max(0., 1-(s-12.3)/10.)**2,)*2, .042, (0., 9.), skirt=.5)
    add(.65, B, 112., float(B.cum[-1])-2., 2.3, .03, (4., 6.))
    # Grass begins right under the posts, the mouth widens to the south only.
    add(.24, U, 1.8, 30., lambda s: (2.6+3.6*max(0., 1-(s-1.8)/10.)**2, 2.5), .036, (0., 9.), skirt=.5)
    add(.65, V, 0., float(V.cum[-1]), 2., .03, (8., 2.))
    add(.22, K2, 0., float(K2.cum[-1]), 3.1, .066, (30., 30.), skirt=.6)
    add(.65, E, 1., float(E.cum[-1])-1., 2., .046, (8., 6.))


def cells(name, keep=None):
    """Dug cells of 2 m: x, z of the corner and four corner weights."""
    g = _data[name]["soil"]
    big = np.unpackbits(np.frombuffer(zlib.decompress(base64.b85decode(g["bits"])), np.uint8))[:g["nx"]*g["nz"]].reshape(g["nz"], g["nx"]) > 0
    if keep is not None:
        zz, xx = np.mgrid[0:g["nz"], 0:g["nx"]]
        big &= keep(np.column_stack((xx.ravel()*2+g["x0"]+1., zz.ravel()*2+g["z0"]+1.))).reshape(big.shape)
    return weights(big, g["x0"], g["z0"])


def weights(big, x0, z0):
    full = np.pad(big, 1)
    node = full[:-1, :-1] & full[1:, :-1] & full[:-1, 1:] & full[1:, 1:]
    return [v for j, i in zip(*np.nonzero(big)) for v in (int(i*2+x0), int(j*2+z0), int(node[j, i])+2*int(node[j, i+1])+4*int(node[j+1, i+1])+8*int(node[j+1, i]))]


def beds():
    # The gardens north of Butuzova are not part of this quarter.
    south = lambda q: (q[:, 0]+1224.2)*-.51+(q[:, 1]-437.)*.86 > 4.
    return cells("yasnaya", lambda q: QUARTER._free(q, 1.) & south(q) & (ROAD._path(0.).query(q)[0] > 6.) & (ROAD._path(0.).query(q)[0] < 44.))


# Triangle between Kamyshlinskaya and Butuzova by the panorama and the overhead picture:
# post with struts, transformer, A-shaped posts, single post; the last is the post across the road.
POSTS = dict(tripod=[-1310.5, 382.2, 9.6, [[-1310.9, 378.4], [-1306.9, 379.8]]], kiosk=[-1317., 373.4, 2.3, 2.1, .52],
             apoles=[[-1314.2, 367.6, 10.6, .5], [-1327.8, 379.4, 10.4, 1.97]], single=[-1312., 369.8, 7.6], next=[-1297.4, 394.4, 7.2])


def furniture():
    plots = QUARTER.plot_set()
    for q in QUARTERS[1:]:
        more = q.plot_set()
        for k in ("fences", "gates", "garages", "pipes", "barns"):
            plots[k] = [*plots[k], *more[k]]
    dashes = [[round(float(v), 2) for v in (*K2.at(s, 0.), *K2.at(s+2.6, 0.))] for s in np.arange(12., K2.cum[-1]-14., 7.4)]
    # No weeds on the asphalt.
    tufts = np.array(QUARTER.tufts()).reshape(-1, 2)
    road = cKDTree(np.array([v.at(float(s), 0.) for v, a, b in ((K2, 0., K2.cum[-1]), (B, 0., 122.), (U, 0., 30.)) for s in np.arange(a, b, .6)]))
    tufts = [round(float(v), 2) for v in tufts[road.query(tufts)[0] > 4.1].ravel()]
    return dict(homes=[g[0] for q in QUARTERS for g in q.sites.values()], plots=plots, tufts=tufts, corner=POSTS, dashes=dashes)
