"""Visible facades, street plantings and paths on Gagarina and Chaykovskogo.

Coordinates in metres, relative to Osipenko. In a building frame +u goes
to the right from a viewer facing the selected elevation, +v towards the
viewer. The same edge, doorway and landing records drive paving, height
and rendered steps. Survey notes and exceptions in docs/chaikovskogo.md.
"""
from math import atan2, cos, sin, hypot, pi

import numpy as np
import photo_gagarina
import photo_griboedova
import photo_tolstogo
import photo_dostoevskogo
import photo_koshevogo
import photo_sadrieva_row
import photo_krupskaya

from photo_kuibysheva import _at, _box


# Each way is modelled once, including the two joined volumes of no. 18.
# A panorama sometimes shows an adjacent wing or a smaller shop in front.
# In those cases the visible object owns the details, not the address used
# for the search. No existing special-purpose building is replaced here.
# OSM way -> key, levels, front relative to rect, category, roof colour.
SITES = {
    31141201:  ("g3",    9, -1, "flat",   "868489"),
    31141204:  ("g3a",   9, -1, "flat",   "868489"),
    28952416:  ("g4",    5, -1, "flat",   "666e70"),
    31141189:  ("g5",    5,  1, "flat",   "8d8d85"),
    28952415:  ("g6",    5, -1, "flat",   "366092"),
    298509287: ("g6a",   2, -1, "public", "764235"),
    28952417:  ("g8",    5, -1, "flat",   "3365a6"),
    31141188:  ("g9",    5,  1, "flat",   "81858c"),
    31243751:  ("g9s",   1,  1, "public", "757a7e"),
    -28952418: ("g10w",  2,  1, "public", "4a4744"),
    28952418:  ("g10",   5,  1, "flat",   "2d65a2"),
    31141186:  ("g11",   5, -1, "flat",   "686d72"),
    31141187:  ("g13",   5, -1, "flat",   "536e83"),
    28937193:  ("g16",   5, -1, "flat",   "6b7074"),
    31141185:  ("g17",   5,  1, "flat",   "717b72"),
    31243752:  ("g17a",  1,  1, "public", "6b5747"),
    31141175:  ("g19",   5,  1, "flat",   "436696"),
    31141178:  ("g19m",  6,  1, "flat",   "914932"),
    314677478: ("g23a",  1,  1, "public", "76716a"),
    28936656:  ("g25",   5, -1, "flat",   "696e72"),
    28936651:  ("g27",   5, -1, "flat",   "63676a"),
    28937003:  ("g33",   5,  1, "flat",   "66696e"),
    28937828:  ("g36",   5, -1, "flat",   "766e62"),
    298529154: ("g38a",  2,  2, "public", "75797b"),
    31127481:  ("g44w",  3,  1, "flat",   "716966"),
    28966615:  ("g44",   3, -1, "flat",   "716966"),
    28966610:  ("g46",   5,  1, "flat",   "796854"),
    28966607:  ("g48",   5,  1, "flat",   "75726c"),
    28966611:  ("g50",   5, -1, "flat",   "8a7062"),
    89422247:  ("g50s",  1, -1, "public", "526379"),
    28938046:  ("g51",   3,  1, "public", "619641"),
    28966618:  ("g52",   2,  1, "public", "3f8f78"),
    254907618: ("h3",    2, -1, "public", "b6b8ad"),
    96557054:  ("h4",    2,  1, "public", "335f52"),
    28995694:  ("h6",    2,  1, "public", "8f9290"),
    254907499: ("h7",    1, -1, "hall",   "787576"),
    28995695:  ("h8",    5, -1, "flat",   "746b65"),
    254907276: ("h9",    1,  1, "public", "6ea247"),
    28995693:  ("h10",   5,  1, "flat",   "686963"),
    28995692:  ("h12",   5,  1, "flat",   "686963"),
    254907634: ("h13",   1, -1, "public", "868573"),
    28995691:  ("h14",   5,  1, "flat",   "695e53"),
    28995697:  ("h14a",  2, -1, "public", "568669"),
    254907584: ("h15",   2, -1, "public", "457463"),
    28995263:  ("h16",   5,  1, "flat",   "727477"),
    377291273: ("h17",   1,  1, "public", "a3a39b"),
    28995272:  ("h18",   5, -1, "flat",   "767677"),
    28995273:  ("h18w",  5,  1, "flat",   "767677"),
    254907553: ("h19",   2,  2, "public", "858477"),
    254907525: ("h19s",  2,  2, "public", "643b30"),
    89374969:  ("h19b",  3, -1, "public", "a43d31"),
    298751793: ("h19d",  5, -1, "flat",   "674238"),
    28999301:  ("h20",   5,  1, "flat",   "747370"),
    28999309:  ("h20a",  5,  1, "flat",   "716e64"),
    31135814:  ("h21",   5, -1, "flat",   "707476"),
    28999302:  ("h22",   5, -1, "flat",   "72726f"),
    378081718: ("h22s",  1,  1, "public", "3c625b"),
    244427755: ("h25",   1, -1, "public", "3682b6"),
    31135170:  ("h26",   2, -1, "public", "757575"),
    209231510: ("h27",   2,  1, "public", "6d5744"),
    304078377: ("h29",   3, -1, "public", "604f49"),
    89069074:  ("h30",   2, -1, "public", "8b7774"),
    298791378: ("h30a",  2,  1, "public", "794736"),
    89374959:  ("h31",   3, -1, "public", "6d5f56"),
    559175787: ("h32b",  1,  1, "public", "42705d"),
    89374930:  ("h35",   2,  1, "public", "716b65"),
    # Outer shops and the adjoining Koshevogo courtyards.
    715296772: ("h21g", 2, 1, "public", "8d9395"),
    298155971: ("h32", 1, -2, "hall", "6c969a"),
    559175786: ("h32e", 1, 1, "hall", "6a3d37"),
    771857417: ("h32n", 1, -2, "hall", "969b98"),
    1032469306:("h35a", 1, -1, "public", "a3a6a4"),
    298155966: ("h36", 2, -1, "public", "3e76a5"),
    298155984: ("h36n", 1, 1, "hall", "8fa5af"),
    254907653: ("h43", 1, 1, "hall", "5698a7"),
    31177846:  ("h45", 3, -1, "public", "8f3332"),
    31177794:  ("h45s", 2, 2, "public", "953d30"),
    244427762: ("k2", 1, -2, "public", "305ab2"),
    28999296:  ("k11", 5, 1, "flat", "68433e"),
    28999297:  ("k11a", 5, -1, "flat", "6f3b3b"),
    28999686:  ("k18", 5, 1, "flat", "777978"),
    28999684:  ("k16", 5, -1, "flat", "868078"),
    # Koshevogo 10, atmos_s1154_b3.
    28998704:  ("k10", 5, 1, "flat", "3f4144"),
    # Tolstogo 5, 6 and 8, Sadrieva 63 and the block opposite.
    245104413: ("tl5",  5, -1, "flat", "5c4a3f"),
    245104415: ("tl6",  5,  1, "flat", "4d4039"),
    245104414: ("tl8",  5,  1, "flat", "4a3f39"),
    245104411: ("tl63", 5,  1, "flat", "564840"),
    245104410: ("tl65", 5,  1, "flat", "5d6762"),
    # Dostoevskogo 15 and 11, panoramas of 25 May 2025 (av_s1144n1, n0).
    524056842: ("do15", 5,  1, "flat", "8f8a86"),
    453791217: ("do11", 9,  1, "flat", "747478"),
    28999685:  ("k20", 5, -1, "flat", "716e70"),
    28999317:  ("k23", 5, -1, "flat", "386387"),
    28999319:  ("k25", 5, -1, "flat", "7c8183"),
    28999310:  ("k25a", 5, -1, "flat", "6b6d74"),
    154998945: ("k25b", 1, -1, "public", "8a2338"),
    28999321:  ("k27", 5, 1, "flat", "a13731"),
    244427754: ("k27a", 5, -1, "flat", "9d3e2e"),
    31135168:  ("k30", 5, 1, "flat", "74757b"),
    89069067:  ("k30a", 1, -2, "public", "336e79"),
    28999306:  ("k31", 5, 1, "flat", "943431"),
    28999307:  ("k31a", 5, 2, "flat", "9c332e"),
    89069087:  ("k32", 5, -1, "flat", "878a88"),
    28999305:  ("k35a", 4, 1, "flat", "3d61a0"),
    28999316:  ("kgr10", 5, 1, "flat", "686a70"),
    28999335:  ("kgr11", 5, -1, "flat", "797c7e"),
    28999298:  ("kl20a", 5, -1, "flat", "6e3d3d"),
}

# Industrial frontage on Stroitelnaya and the station neighbourhood.
SITES.update({
    304047802: ("dg13", 3, 1, "public", "a54739"),
    231141038: ("m1p", 1, 1, "public", "b2aa96"),
    373943577: ("mfc", 1, 1, "public", "5f3b35"),
    31173737: ("mira_tower", 1, 1, "public", "664c41"),
    304067391: ("post6", 1, -1, "public", "929ea5"),
    254907293: ("sc13", 3, 1, "public", "aa4738"),
    313783837: ("sp4", 1, 1, "public", "5b4541"),
    313783835: ("sp12", 1, 1, "public", "704836"),
    313783834: ("sp14", 1, 1, "public", "865348"),
    313783830: ("sp20", 1, -1, "public", "7c6947"),
    31503390: ("sr1", 1, -2, "public", "b83a26"),
    254907549: ("sr2", 2, -2, "public", "8b969c"),
    303728610: ("sr4", 2, 1, "public", "8d969b"),
    -301013: ("sr10", 1, -2, "public", "a93032"),
    -301014: ("sr12", 1, 1, "public", "7d3333"),
    254907268: ("sr16", 1, -1, "public", "8c3938"),
    1564845883: ("sr18", 1, 2, "public", "808680"),
    254907616: ("sr20", 2, 2, "public", "787083"),
    303939338: ("sr24", 1, -1, "public", "3e5691"),
    303939276: ("sr26", 1, -1, "public", "8d3e2e"),
    254907644: ("sr28", 1, -1, "public", "537798"),
    254907466: ("sr34", 2, 1, "public", "5c9282"),
    254907640: ("sr36", 1, -1, "public", "509982"),
})
DESIGNED = set(SITES)|{photo_krupskaya.OFFICE}

# Stair axes measured along the building, rounded to the nearest plausible
# mullion or panel joint. Entries on the courtyard side face -v.
STAIRS = {
    "g3": (-.8,), "g3a": (-1.1,),
    "g4": (-28.1,-15.7,6.1,19.7),
    "g5": (-37.1,-21.2,-5.2,10.8,27.,43.),
    "g6": (-28.1,-18.7,7.2,19.2), "g8": (-28.,-16.4,6.3,19.8),
    "g9": (-25.1,-9.6,6.6,22.7),
    "g10": (-48.,-37.7,-16.3,-5.7,15.9,27.,38.),
    "g11": (-18.5,-4.8,11.8,25.9), "g13": (-23.8,-7.3,9.9,25.7),
    "g16": (-53.,-33.8,-10.9,8.9,28.2,45.9),
    "g17": (-21.,-4.9,11.,27.1), "g19": (-27.4,-11.8,5.9,22.9),
    "g19m": (-8.3,8.3),
    "g25": (-40.1,-30.1,-7.,4.,24.8,35.9),
    "g27": (-39.,-25.9,-5.4,5.3,28.,38.,49.7),
    "g36": (-32.,-19.,-3.1,11.4,25.,39.4),
    "g44w": (-16.37,3.11),
    "g44": (-4.6,1.9), "g46": (-26.9,-9.3,6.4,22.3),
    "g48": (-42.,-25.3,-10.3,5.,19.2,37.),
    "g50": (-41.1,-25.,-10.1,5.2,20.3,38.6),
    "h8": (-22.9,-6.2,9.1,25.),
    "h10": (-38.8,-23.2,-7.2,8.8,22.4,38.6),
    "h12": (-38.7,-22.3,-7.1,8.3,22.2,39.),
    "h14": (-38.,-22.,-6.,8.4,22.4,39.),
    "h16": (-28.8,-12.9,2.7,19.9),
    "h18": (-41.,-22.,-8.5,11.,25.), "h18w": (1.6,17.4),
    "h20": (-44.5,-27.1,-12.,2.3,17.2,34.8), "h20a": (-3.7,),
    "h21": (-51.,-34.9,-19.2,-3.9,12.4,28.2,44.5,60.),
    "h22": (-29.9,-14.1,2.9,19.8),
    "k11": (0.14,),
    "k11a": (-0.14,),
    "kl20a": (-0.48,),
    "k35a": (-0.22,),
    "k31": (1.47,),
    "k31a": (0.49,),
    "k25a": (-36.25, -21.73, -7.59, 6.73, 21.39, 35.71),
    "kgr10": (-31.92, -17.91, -4.3, 9.68, 23.17, 37.26),
    "k23": (-34.95, -21.54, -7.09, 7.36, 21.44, 35.53),
    "k25": (-19.93, 1.39, 22.45),
    "k27": (-11.19, -0.69, 12.55),
    "kgr11": (-37.75, -27.26, -6.04, 4.58, 25.81, 36.3),
    "k20": (-33.57, -10.89, 11.08, 33.24),
    # Porches seen at no. 8. The outer sections show no door to the street.
    "tl8": (-16.7, 3.2),
    "tl5": (-15.8, 0., 15.8),
    "do15": (-33.5,-11.2,11.2,33.5),  # yard side, estimated
    "do11": (-9.8,9.8),  # estimated
    "k10": (-24.,-8.,8.,24.),  # estimated, yard side not seen
    "k16": (-21.7, .1, 21.6),  # estimated, three sections as at no. 20
    "k18": (-18.34, 2.89),
    "k30": (-41.04, -31.84, -12.01, -2, 20.17, 29.95, 52.12),
    "k32": (-22.21, -6.47, 8.47, 24.12),
    "k27a": (-4.16, 5.01),
}
FRONT_STEPS = {"g44w","h10","h12","h14","h18w","k35a"}

# Entrances inside the nearly closed courtyard and on the two perpendicular
# wings of the new building cannot be described by a single signed offset.
COURTYARDS = {
    "tl63": [(22.42,14.37),(-4.75,14.38),(-18.33,2.61),(-18.31,-20.93)],
    "tl6": [(-44.81,4.17),(-19.93,4.17),(4.96,4.17),(29.84,4.17),(42.3,-7.94)],
    "tl65": [(28.75,-3.11),(6.7,-3.11),(-15.35,-3.11),(-26.38,7.27)],
    "k18": [(-18.34,-2.36),(2.89,-2.37)],
    "g33": [(u,30.) for u in (-53.,-37.,-26.,-6.,9.,25.,40.,55.)]
         + [(-58.,v) for v in (-23.,-13.,9.,20.)]
         + [(58.,v) for v in (-18.,-10.,6.,15.)]
         + [(u,-33.5) for u in (28.,40.,53.)],
    "h19d": [(18.,3.),(2.8,3.),(-8.5,-5.8),(-8.5,-15.)],
}
# edge (zero based), position on the edge, width, top landing depth,
# risers and side of the ramp. Narrow entries are kept out of storefronts.
PORCH = {
    "g6a":  [(0,-3.8,3.55,1.52,2,0),(0,3.34,3.76,1.48,2,0)],
    "g9s":  [(1,-5.7,3.7,1.34,3,0),(1,5.2,3.24,1.52,3,0)],
    "g17a": [(4,-1.7,3.52,1.48,2,0)],
    "g23a": [(0,11.05,2.5,1.45,4,0)],
    "g38a": [(0,2.7,1.9,.9,1,0)],
    "g50s": [(0,-7.18,2.67,1.65,5,0),(0,1.65,11.67,1.55,5,0),
             (0,12.41,3.28,1.47,5,0)],
    "g51":  [(5,-14.5,3.4,1.3,2,0),(5,23.1,5.,3.4,2,0)],
    "g52":  [(6,1.75,4.62,1.8,3,0)],
    "h3":   [(0,-1.81,3.87,1.64,4,0)],
    "h4":   [(5,4.3,3.24,1.35,2,0)],
    "h6":   [(0,-27.,2.46,1.27,1,0),(0,13.68,2.73,1.23,1,0),
             (0,38.35,2.81,1.23,1,0)],
    "h9":   [(9,-1.97,3.45,1.48,3,0)],
    "h13":  [(0,-4.34,2.78,1.29,2,0)],
    "h14a": [(10,-7.64,3.72,1.76,3,0),(10,9.52,3.73,1.67,3,0)],
    "h15":  [(0,-15.86,3.36,1.41,3,0),(0,16.9,3.36,1.41,3,0)],
    "h17":  [(0,2.61,2.63,1.34,2,0)],
    "h19s": [(0,-1.33,2.36,1.34,1,0)],
    "h19b": [(6,-.21,4.86,1.75,4,0)],
    "h22s": [(0,-1.37,2.31,1.24,1,0)],
    "h25":  [(0,-4.85,2.2,1.,1,0)],
    "h26":  [(1,-6.9,4.24,1.94,3,1)],
    "h27":  [(0,-2.61,4.02,1.62,3,0)],
    "h29":  [(0,.43,6.41,2.,4,1)],
    "h30":  [(4,-10.2,2.6,1.4,1,0)],
    "h30a": [(0,-1.83,3.42,1.47,2,0)],
    "h31":  [(0,3.32,4.57,1.71,3,0)],
    "h32b": [(0,5.1,3.34,1.56,2,0)],
    "h35":  [(1,2.13,3.85,1.72,3,0)],
    "k2": [(0, 2.14, 2.1, 1.31, 5, 0)],
    "k25b": [(0, 0.55, 2.73, 1.36, 3, 0)],
    "k30a": [(1, 0.98, 2.03, 1.36, 2, 0)],
    "h21g": [(0, -5.51, 4.96, 2.11, 1, 1),
             (0, 13.07, 3.37, 1.76, 24, 0)],
    "h32": [(0, 5.4, 2.6, 1.52, 2, 0)],
    "h32e": [(0, -7.2, 3.1, 1.37, 1, 0)],
    "h35a": [(0, 11.44, 4.37, 1.52, 2, 0)],
    "h36": [(0, 6.42, 3.24, 1.32, 2, 0)],
    "h43": [(7, 17.92, 4.12, 1.63, 2, -1)],
    "h45s": [(0, -0.52, 4.09, 1.552, 3, 0)],
    "h45": [(7, -23.46, 4.53, 1.62, 3, -1),
            (7, 2.2, 3.8, 1.71, 3, 0),
            (7, 22.07, 3.05, 1.26, 1, 0)],
}

# North corner of the long courtyard straddles the 2 m and 4 m terrain.
_RING = dict(id=28937003,rect=[482.7982,1016.8306,141.17,95.805,2.347],y=3.485,
             poly=[[498.15,932.99],[512.6,947.17],[555.74,989.52],[547.16,998.25],
                   [501.73,953.65],[498.92,956.5],[472.31,983.56],[473.22,984.46],
                   [451.01,1007.05],[448.95,1005.03],[425.14,1029.24],[418.82,1035.66],
                   [465.87,1081.85],[493.29,1053.98],[503.56,1064.06],[467.5,1100.72],
                   [399.17,1033.64],[414.2,1018.35],[436.53,995.65],[460.93,970.83],
                   [474.19,957.35],[486.93,944.4]])

_sites = {}
_views = {}


def _faces(f, poly, key):
    """Clockwise edges with a visible width and doorway offsets in metres."""
    x,z,w,d,a = f
    c,s = cos(a),sin(a)
    if poly:
        points = [((i-x)*c+(j-z)*s,(j-z)*c-(i-x)*s) for i,j in poly]
        winding = sum(i*t-j*r for (i,j),(r,t) in zip(points,points[1:]+points[:1]))
        if winding>0:
            points.reverse()
        # Collapse collinear subdivisions so there are no double drainpipes
        # and a stair near an old map node can keep its measured width.
        while len(points)>3:
            for i,(u,v) in enumerate(points):
                ax,az = points[i-1]
                bx,bz = points[(i+1)%len(points)]
                if abs((bx-ax)*(v-az)-(bz-az)*(u-ax))<.055*hypot(bx-ax,bz-az):
                    points.pop(i)
                    break
            else:
                break
    else:
        points = [(-w*.5,d*.5),(w*.5,d*.5),(w*.5,-d*.5),(-w*.5,-d*.5)]
    walls = []
    for (u,v),(r,t) in zip(points,points[1:]+points[:1]):
        width = hypot(r-u,t-v)
        if width>.015:
            walls.append([round((u+r)*.5,3),round((v+t)*.5,3),
                          round(width,3),round(atan2(t-v,r-u),6),[]])
    sign = 1 if key in FRONT_STEPS else -1
    doors = [(u,sign*d*.5) for u in STAIRS.get(key,())]
    for u,v in COURTYARDS.get(key,doors):
        options = []
        for j,(cx,cz,width,angle,landings) in enumerate(walls):
            if width<4.2:
                continue
            c,s = cos(angle),sin(angle)
            if key not in COURTYARDS and sign*c<.85:
                continue
            delta = (u-cx)*c+(v-cz)*s
            across = (v-cz)*c-(u-cx)*s
            along = max(-width*.5+1.91,min(width*.5-1.91,delta))
            if any(abs(along-other)<3.63 for other in landings):
                continue
            options.append((hypot(across,delta-along),j,along))
        if options:
            dist,j,along = min(options)
            if dist<7.:
                walls[j][4].append(round(along,2))
    if key=="h18w":
        # The sixth entrance turns the corner, just inside the courtyard.
        # Its mapped landing is on a 6.7 m return, opposite the first wing.
        returns = [row for row in walls if sin(row[3])<-.96 and row[2]>5.]
        corner = min(returns,key=lambda row:hypot(row[0]+11.3,row[1]-4.25))
        corner[4].append(.31)
    for wall in walls:
        wall[4].sort()
    return walls


def revise(houses,footprints=None):
    """Called for the fine map and again for the outer districts."""
    _sites.clear()
    _views.clear()
    if footprints is not None:
        # The second old shed disappeared. The ground view through the
        # empty plot to the water tower agrees with the overhead image.
        for i,b in enumerate(houses):
            if b["id"]==31173736:
                del footprints[i]
                del houses[i]
                break
    # A wooden house of two storeys on the far side of the lane, missing from
    # OSM. Outline from the Bing image, front and corner from the panorama.
    if any(b["id"]==28952418 for b in houses) and not any(b["id"]==-28952418 for b in houses):
        x,z = photo_gagarina.at(1051.7,-835.7)
        houses.append(dict(id=-28952418,street="",number="",kind="public",lv=2,
                           rect=[round(float(x),3),round(float(z),3),55.6,12.2,-2.3808],poly=[],
                           y=-14.64,osip="",roof="4a4744",hip=True,name="",area=678.3))
        if footprints is not None:
            footprints.append(_box(houses[-1]["rect"],0,0,55.6,12.2))
    import private_novo
    private_novo.extend(houses,footprints)
    import private_geofizikov
    private_novo.extend(houses,footprints,private_geofizikov.NEW)
    # Keep both ends of Gagarina 33 on the same datum across the seam.
    source = list(houses)
    if any(b["id"]==28952416 for b in source) and not any(b["id"]==_RING["id"] for b in source):
        source.append(dict(_RING))
    for index,b in enumerate(source):
        way = b["id"]
        if way not in SITES or any(k in b for k in ("ks","avenue","sov")):
            continue
        key,floors,side,category,roof = SITES[way]
        x,z,w,d,a = b["rect"]
        if key=="m1p":
            # The old 28 m outline by the station extends across an open
            # patch of grass. Keep the end nearest the footpath in place.
            x,z,w,d,a = 46.41,3869.96,14.113,10.845,-1.3922
            b["rect"] = [x,z,w,d,a]
            b["poly"] = []
            if footprints is not None:
                footprints[index] = _box(b["rect"],0,0,w,d)
        if key=="h25":
            # The white porch at the east end is missing in OSM.
            from photo_chaikovskogo_west import MIRAGE_RECT
            x,z,w,d,a = MIRAGE_RECT
            b["rect"] = [x,z,w,d,a]
            b["poly"] = []
            if footprints is not None:
                footprints[index] = _box(b["rect"],0,0,w,d)
        if key=="g38a":
            # The panorama shows a two-storey end wall 12 m long. Its street
            # corner is where the old outline had it.
            c,s = cos(.7608),sin(.7608)
            x,z = x-2.95*c,z-2.95*s
            w,d = (12.13,d) if abs(cos(a-.7608))>.7 else (w,12.13)
            b["rect"] = [round(x,3),round(z,3),w,d,a]
            b["poly"] = []
            if footprints is not None:
                footprints[index] = _box(b["rect"],0,0,w,d)
        if key=="mira_tower":
            # 31173737 is a long rectangle in the old basemap. Its north
            # half is the shadow of a cylindrical brick water tower.
            x,z,w,d,a = -3.15,3814.27,5.632,5.632,0.
            b["rect"] = [x,z,w,d,a]
            b["poly"] = [_at(b["rect"],2.816*cos(i*pi/12),2.816*sin(i*pi/12)) for i in range(24)]
            if footprints is not None:
                footprints[index] = list(b["poly"])
        if abs(side)==2:
            a += side*pi*.25
            w,d = d,w
        elif side<0:
            a += pi
        a = round((a+pi)%(2*pi)-pi,6)
        frame = [x,z,w,d,a]
        walls = _faces(frame,b.get("poly",()),key)
        b.update(lv=floors,kind=category,roof=roof,cg=key,cg_frame=frame,cg_edges=walls,
                 cg_doors=[[(i+1),u] for i,p in enumerate(walls) for u in p[4]])
        if key in PORCH:
            b["cg_shops"] = PORCH[key]
        if key in photo_gagarina.COLUMNS:
            b["ks_limes"] = photo_gagarina.columns(key)
        if key in photo_gagarina.GROWN:
            b["cg_grown"] = photo_gagarina.grown(key)
        if key in ("h16","h18"):
            from photo_chaikovskogo_west import grown
            b["cg_grown"] = grown(key,frame)
        if key=="g33":
            b["y"] = _RING["y"]
        _sites[key]=b
        _views[key]=(complex(x,z),complex(cos(a),-sin(a)),w*.5,d*.5)

    # Two wings share a narrow joint. A common landing level prevents a
    # five-metre cliff at the turn between staircases five and six.
    if "g44" in _sites and "g44w" in _sites:
        _sites["g44"]["y"] = _sites["g44w"]["y"] = 11.814
    if "h18" in _sites and "h18w" in _sites:
        _sites["h18"]["y"] = _sites["h18w"]["y"] = 56.914

# Signed offset of the service lane from each building's centre. These
# lanes and the principal streets are already in the OSM road network.
LANE = {
    "g3":-21., "g3a":-17., "g4":-19., "g5":-14., "g6":-21.,
    "g8":-17., "g9":-16., "g10":-16., "g11":-16., "g13":-10.,
    "g16":-18., "g17":-10.3, "g19":-13., "g19m":-15., "g25":-13.,
    "g27":-12.5, "g36":-11.2, "g44w":13.41, "g44":-14., "g46":-16., "g48":-19.,
    "g50":-11.6, "h8":-13.2, "h10":16.8, "h12":13.6, "h14":11.6,
    "h16":-18.7, "h18":-12., "h18w":12.3, "h20":-13., "h20a":-17.,
    "h21":-14., "h22":-16.,
}

# Sidewalk width and path along the measured side of the street, mostly
# separated from the carriageway by grass. Do not pave the whole verge.
WALKS = {
    "g3":(2.28,(-21.,24.),(20.,27.6)),
    "g4":(2.04,(-35.,17.2),(9.,21.),(33.8,23.)),
    "g5":(2.41,(-49.,17.1),(8.,17.5),(24.,14.1),(51.,12.5)),
    "g9":(2.31,(-51.,-20.),(-49.,21.)),
    "g13":(1.86,(37.5,-21.),(37.8,20.9)),
    "g19":(2.21,(37.5,-20.4),(37.4,19.5)),
    "g19m":(2.07,(-19.,9.2),(16.7,9.1),(22.,6.5),(22.,-18.)),
    "g25":(2.27,(-50.,15.3),(51.,15.7)),
    "g33":(2.29,(-76.,51.8),(71.2,51.8),(75.2,48.6),(75.2,-50.)),
    "g38a":(2.05,(-8.1,7.44),(9.8,7.87)),
    "g44":(2.06,(-22.,13.4),(20.,13.6)),
    "g46":(2.2,(-37.,13.1),(36.,13.5)),
    "g48":(2.2,(69.,-27.6),(69.,24.6)),
    "g50":(2.31,(68.5,-26.7),(68.4,28.)),
    "g50s":(2.82,(-18.,13.7),(20.,13.1)),
    "g51":(2.48,(-28.,21.5),(25.7,21.5)),
    "g52":(2.23,(-28.,22.1),(27.,22.5)),
    "h3":(1.97,(-21.,36.),(21.,36.6)),
    "h6":(2.11,(-52.,15.1),(51.6,15.25)),
    "h8":(2.14,(-36.,12.),(36.8,11.38)),
    "h14a":(2.51,(-30.,23.2),(29.8,23.5)),
    "h15":(2.26,(-41.,48.6),(45.,48.6)),
    "h19":(2.11,(-12.,28.),(28.,28.5)),
    "h19b":(2.17,(-27.,45.1),(23.14,45.1)),
    "h21":(2.63,(-69.,52.),(18.,52.8),(63.,51.4)),
    "h22s":(2.18,(-9.,6.2),(10.1,6.4)),
    "h25":(2.24,(-11.,8.21),(11.5,8.35)),
    "h29":(2.41,(-39.,11.37),(38.2,11.44)),
    "h30":(2.27,(-41.,24.2),(42.,24.7)),
    "h30a":(2.14,(-15.1,37.4),(19.,37.5)),
    "h31":(2.19,(-29.5,51.3),(32.,51.7)),
}

# Distinct paved forecourts actually visible between roads and shops.
# Centre and extent in the same local coordinates as WALKS.
FORECOURT = {
    "g6a":  [(0.,11.37,23.4,9.64)],
    "g9s":  [(22.12,.28,10.43,21.)],
    "g17a": [(-23.51,-1.,7.96,15.6)],
    "g38a": [(-6.48,.93,6.22,10.39)],
    "g50s": [(1.74,16.75,28.17,4.7)],
    "g51":  [(2.66,24.67,43.,4.69)],
    "h4":   [(3.42,16.82,20.41,6.21)],
    "h6":   [(-2.,10.4,95.3,4.69)],
    "h7":   [(2.2,12.7,80.,9.4)],
    "h17":  [(1.3,11.24,12.45,7.28)],
    "h19":  [(.64,18.18,14.1,14.4)],
    "h19s": [(1.54,21.55,9.22,9.81)],
    "h19b": [(-1.6,23.8,35.86,9.85)],
    "h26":  [(-21.34,16.64,17.09,7.72)],
    "h29":  [(-32.8,24.73,73.64,5.79),(-19.1,14.56,22.94,4.61),
             (17.37,14.62,24.79,4.67),(-60.7,14.51,13.61,5.4)],
    "h30":  [(-11.,17.6,52.,10.2),(24.14,20.4,20.9,6.57)],
    "h30a": [(-2.39,17.1,21.55,9.47)],
    "h31":  [(.81,21.17,48.52,6.46)],
}


# Entrances and shop yards on the south-western approach to town.
# For residential blocks the adjoining paths and parking are traced by
# yard_surfaces using the same entrance centres. Do not pave them twice.
WALKS.update({
    "k2":(2.12,(-3.89,25.9),(-3.79,31.8),(3.62,32.14),(5.24,31.8)),
    "k11":(1.62,(-13.74,11.57),(16.43,11.32)),
    "k20":(1.72,(-47.8,10.43),(-12.2,10.58),(43.32,11.04)),
    "k23":(1.59,(-51.27,11.54),(-16.15,11.46),(48.21,11.32)),
    "k25b":(2.04,(-16.11,8.52),(-8.97,7.23),(11.77,7.51),(18.23,7.83)),
    "k27":(1.65,(-26.09,13.16),(17.12,13.64),(26.42,13.34)),
    "k30":(1.94,(-53.11,12.7),(-35.43,13.37),(55.96,13.15)),
    "k32":(1.94,(-38.,11.25),(22.03,11.59),(40.71,11.71)),
    "h21g":(2.24,(-18.78,-17.07),(-18.87,14.01),(-1.16,14.34),
              (.49,18.64),(24.53,18.67),(26.42,16.91),(26.37,11.44),(19.64,8.43),(19.64,-18.96)),
    "h32":(1.72,(-18.06,54.1),(8.03,54.76),(43.4,55.03),(69.73,55.47)),
    "h35a":(1.95,(-35.09,24.5),(21.64,24.03),(25.2,20.86)),
    "h36":(1.73,(-23.81,12.19),(9.,12.32),(25.74,12.96),(37.73,11.48)),
    "h43":(2.44,(-38.12,22.23),(21.2,22.54),(26.89,20.01),(49.87,19.94)),
    "h45s":(2.62,(-13.1,29.3),(9.7,29.3),(12.48,26.1)),
    "h45":(2.39,(-43.82,17.4),(50.84,16.75)),
})
FORECOURT.update({
    "k30a":[(13.71,-2.16,12.78,10.16)],
    "h21g":[(-3.46,23.41,24.3,12.31)],
    "h32":[(5.62,34.65,17.3,16.4),(35.37,15.31,20.76,16.02)],
    "h35a":[(-7.31,27.7,47.79,12.78)],
    "h36":[(46.17,16.77,25.61,18.3)],
    "h43":[(-9.13,32.44,52.9,17.63),(30.21,30.42,24.7,17.06)],
    "h45s":[(21.86,2.57,15.03,49.34),(1.54,34.2,25.69,8.26)],
    "h45":[(.36,29.8,83.37,18.36),(-42.12,4.43,18.82,54.61)],
})
_ACCESS_LANES = {
    "h32": [(4.6,(4.95,39.12),(41.23,29.82),(75.14,36.03))],
    "h35a":[(5.3,(17.17,31.73),(30.39,45.58),(30.23,74.54))],
    "h36":[(5.36,(40.24,19.82),(62.3,21.1),(69.24,40.31),(69.89,55.58))],
    "h43":[(5.1,(-31.66,35.87),(-40.94,45.27),(-41.51,59.56)),
           (6.6,(21.2,30.25),(48.39,30.43),(57.21,34.81))],
    "h45":[(6.1,(34.77,31.96),(54.68,31.96),(69.39,44.82),(69.54,66.84))],
}

# At the station the main entrance of the club faces Volodarskogo.
# The school and the nursery share a wall. The two entrances are on
# separate elevations, both looking towards the bend into Chishma.
PORCH.update({
    "sc13": [(7,.0,5.86,2.61,2,1)],
    "dg13": [(3,.0,2.89,2.67,2,0)],
    "mfc": [(3,.11,4.2,2.64,2,0),(0,3.54,2.38,1.05,1,0),(0,-7.9,1.87,.98,1,0)],
    "post6": [(0,-6.02,2.79,1.26,1,0),(0,7.92,2.09,1.08,1,0)],
    "sr1": [(0,5.48,4.11,1.56,1,0)],
    "sr2": [(0,-3.11,3.41,1.61,2,0)],
    "sr16": [(2,1.47,3.28,1.43,1,0),(0,2.38,2.83,1.28,1,0)],
    "sr20": [(0,-.17,4.41,2.32,1,0)],
    "sr24": [(0,20.36,3.58,2.14,2,-1),(0,5.84,2.12,1.27,1,0),(0,-12.16,2.61,1.21,1,0)],
    "sr26": [(0,2.13,2.37,1.16,2,0),(2,.68,2.18,.92,1,0)],
    "sr28": [(5,-11.61,2.26,1.46,2,0),(5,13.63,2.66,1.59,3,0)],
    "sr34": [(0,-15.58,2.56,1.51,2,0)],
})

WALKS.update({
    "sc13": (1.84,(-91.,56.1),(-63.,56.76),(-3.2,58.17),(48.,59.53)),
    "mfc": (1.64,(-35.,23.71),(3.,24.08),(28.,24.34),(30.64,23.9),(32.42,22.64),(38.4,1.53)),
    "m1p": (1.82,(10.12,-6.8),(10.16,12.24),(9.18,20.71)),
    "post6": (1.73,(-18.51,8.33),(11.3,8.98)),
    "sp4": (1.98,(-47.,12.77),(30.6,13.02)),
    "sp12": (1.92,(-44.,10.04),(43.48,13.96)),
    "sp20": (1.94,(-58.,15.49),(31.73,15.17)),
    "sr1": (1.68,(-24.,14.36),(16.,12.75)),
    "sr2": (1.93,(-9.65,26.62),(13.,28.08)),
    "sr10": (1.71,(-16.42,14.61),(22.58,19.05)),
    "sr12": (1.71,(-13.41,11.38),(7.16,11.96)),
    "sr16": (1.72,(-47.,26.96),(16.44,26.83),(44.61,26.99)),
    "sr34": (1.75,(-17.48,9.37),(-4.81,10.48),(-3.52,23.11)),
    "sr36": (1.78,(-51.,21.08),(44.,15.5)),
})
FORECOURT.update({
    "sc13": [(-1.51,21.24,21.5,17.92),(-1.89,32.09,62.2,5.41),(19.8,29.13,24.,5.11)],
    "mfc": [(-24.6,.57,17.43,19.39),(-.83,13.9,37.92,10.94),(18.75,.78,6.61,20.42)],
    "post6": [(.0,9.31,23.87,6.89)],
    "sr1": [(1.26,14.03,20.61,6.61)],
    "sr2": [(-2.01,21.83,24.09,13.8)],
    "sr4": [(-9.2,17.86,7.33,18.3),(4.13,21.91,24.33,10.42)],
    "sr16": [(.23,27.54,91.23,7.43)],
    "sr18": [(.0,27.15,16.3,13.96)],
    "sr20": [(-.08,28.28,20.01,13.87)],
    "sr24": [(3.77,14.66,91.08,17.53),(4.23,25.89,40.5,9.64)],
    "sr26": [(-.12,6.33,20.96,4.45)],
    "sr28": [(-2.83,14.28,56.84,13.71)],
})
_ACCESS_LANES.update({
    "sc13": [(4.52,(-1.69,23.3),(-1.85,45.07),(-2.73,68.71)),
             (4.38,(-35.25,32.),(-35.3,-29.12),(34.58,-29.34),(34.51,28.92),
              (33.09,31.12),(30.56,32.),(21.,32.)),
             (4.31,(33.8,-28.54),(36.08,-25.99),(36.6,42.57),(37.03,69.01))],
    "mfc": [(3.7,(-11.31,-12.71),(15.46,-12.45),(19.94,-10.07),(20.13,8.26))],
    "sr1": [(5.07,(-8.67,7.79),(-8.32,18.02))],
    "sr2": [(5.41,(-11.84,8.34),(-12.31,32.07))],
    "sr4": [(4.84,(-26.66,11.96),(-11.1,18.8),(3.18,19.26))],
    "sr10": [(3.78,(4.51,10.1),(5.15,20.43))],
    "sr12": [(3.82,(-8.44,4.27),(-8.84,17.87))],
    "sr18": [(5.28,(1.17,28.13),(9.46,35.42),(11.4,48.02))],
    "sr20": [(5.63,(-12.34,.0),(-12.48,31.1),(-10.21,39.46),(-5.73,45.16))],
    "sr24": [(9.9,(8.21,20.76),(11.3,38.27)),(5.65,(34.1,18.41),(53.1,14.16))],
    "sr26": [(5.35,(-12.87,-7.56),(-13.21,13.18))],
    "sr28": [(8.58,(-17.19,16.13),(-22.48,24.93))],
})

# Preserve the two open gates, the low lawn in front of the school and
# the unplanted access bays of the workshops in the separate road pass.
_LAWNS = {
    "m1p": (16.,3.,46.,26.), "sc13": (0.,42.34,81.,45.49), "mfc": (-3.82,5.8,52.4,38.5),
    "post6": (0.,9.26,27.42,13.93),"sr1": (.0,13.06,22.05,12.85),
    "sr2": (0.,23.14,23.89,17.3), "sr4": (.0,18.33,44.01,19.5),
    "sr16": (0.,27.72,94.4,14.9), "sr20": (-1.6,32.78,29.44,26.8),
    "sr18": (2.32,31.06,23.6,24.3), "sr24": (6.,20.65,94.53,34.4),
    "sr26": (-.15,6.,20.5,10.2), "sr28": (1.,13.62,52.47,19.31),
    "sp4": (1.3,8.78,20.47,9.87),"sp12":(-7.44,8.01,34.,8.31),
    "sp20": (1.3,10.73,24.22,10.37), "sr10": (0.,12.5,26.64,8.39),
    "sr12": (.0,9.28,22.31,8.24),
}


def _edge(frame,row):
    u,v,width,a,_ = row
    return [*_at(frame,u,v),width,0.,frame[4]+a]


def _access(key,b):
    f = b["cg_frame"]
    for row in b["cg_edges"]:
        for u in row[4]:
            yield _edge(f,row),u,3.16,2.77
    for i,u,width,d,n,side in b.get("cg_shops",()):
        edge = _edge(f,b["cg_edges"][i])
        # At 21G the upper entrance faces the street but the staircase
        # runs parallel to the façade, up to a separate raised landing.
        if key=="h21g" and n>1:
            edge = _edge(edge,(15.43,1.925,width,-pi*.5,()))
            u = 0.
        yield edge,u,width,d+.328*n
        if side:
            yield edge,u+side*(width*.5+3.),6.2,d+.15


def _works(sites):
    tiles,paths,pads,lanes,decks = [],[],[],[],{}
    for key,b in sites.items():
        f = b["cg_frame"]
        _,_,w,d,_ = f
        m = w*.5
        decks[key] = []
        for width,*points in _ACCESS_LANES.get(key,()):
            lanes.append(([_at(f,u,v) for u,v in points],width))
        if key in WALKS:
            width,*pts = WALKS[key]
            paths.append(([_at(f,u,v) for u,v in pts],width))
        for p in FORECOURT.get(key,()):
            pads.append(_box(f,*p))
        for edge,u,width,depth in _access(key,b):
            tiles.append(_box(edge,u,depth*.5+.42,width+.63,depth+1.23))
            decks[key].append((edge,u,depth*.5,width+1.04,depth+1.24))
        for row in b["cg_edges"]:
            u,v,width,a,doors = row
            edge = _edge(f,row)
            if width>3.1:
                # A narrow concrete apron around the foundation.
                tiles.append(_box(edge,0.,.26,width+.68,1.14))
            if not doors or key.startswith('k'):
                continue
            if key=="h18w" and sin(a)<-.96:
                paths.append(([_at(f,i,j) for i,j in [(-10.2,4.11),(-7.12,4.11),(-7.12,12.41)]],2.08))
                continue
            reach = abs(LANE[key]-v) if key in LANE else 6.18
            reach = max(3.43,min(reach,16.4))
            strip = min(3.52,reach)
            paths.append(([_at(edge,q,strip) for q in (doors[0]-2.38,doors[-1]+2.38)],1.79))
            for q in doors:
                paths.append(([_at(edge,q,1.4),_at(edge,q,reach+.38)],2.06))
        for i,u,width,depth,n,_ in b.get("cg_shops",()):
            edge = _edge(f,b["cg_edges"][i])
            if key=="h21g" and n>1:
                edge = _edge(edge,(15.43,1.925,width,-pi*.5,()))
                u = 0.
            depth += n*.328
            paths.append(([_at(edge,u,depth*.66),_at(edge,u,depth+3.26)],min(4.4,width+.12)))
        if key=="m1p":
            paths.append(([_at(f,i,j) for i,j in [(-8.1,-.28),(-8.31,14.18),(-6.07,18.62),(14.43,19.41),(48.,21.43)]],1.87))
        if key=="sc13":
            decks[key].append((f,-1.34,21.7,62.91,22.64))
            tiles.append(_box(f,-1.58,23.2,21.06,14.7))
            paths.append(([_at(f,i,j) for i,j in [(19.54,24.),(19.54,38.2),(1.01,38.2)]],1.82))
        if key=="mfc":
            decks[key].append((f,-16.04,.0,7.32,14.36))
            paths.append(([_at(f,-17.2,12.74),_at(f,-17.2,23.94)],1.8))
        if key=="sr24":
            decks[key].append((f,45.21,5.8,7.43,6.91))
        if key=="sr20":
            decks[key].append((f,.0,22.17,15.46,7.4))
        if key=="g33":
            lanes.append(([_at(f,u,v) for u,v in [(-52.,-28.),(-52.,25.),(51.,25.),
                           (51.,-27.),(27.,-27.),(13.,-36.)]],3.68))
        if key=="h19d":
            lanes.append(([_at(f,u,v) for u,v in [(-2.,-19.),(-2.,-3.),(25.,-3.)]],4.02))
        if key in ("g3a","g27"):
            paths.append(([_at(f,u,LANE[key]) for u in (-m-2.27,m+1.51)],2.47))
        if key=="g23a":
            # Plain slabs and asphalt up to the wall. Stone here would take
            # the red pavers of the avenue from the ground shader.
            pads.append(_box(f,0.,d*.5+2.92,w+.44,5.83))
        if key in ("g6a","g50s","g51","h6","h29"):
            depth = {"g6a":4.37,"g50s":6.24,"g51":5.74,
                     "h6":2.52,"h29":5.68}[key]
            tiles.append(_box(f,0.,d*.5+depth*.5,w+.44,depth))
        if key=="g44w":
            tiles.append(_box(f,-6.18,6.12,10.43,4.87))
            decks[key].append((f,-6.18,5.87,10.26,4.66))
        if key=="g9":
            tiles.append(_box(f,-51.,6.4,3.6,5.6))
        if key=="h31":
            tiles.append(_box(f,-1.87,54.9,9.52,6.4))
        if key in ("h3","h9","h13","h14a","h15","h19b","h29","h30a","h31","g52"):
            depth = {"h3":36.2,"h9":21.62,"h13":15.13,"h14a":32.1,"h15":48.7,
                     "h19b":45.3,"h29":21.6,"h30a":37.6,"h31":52.34,"g52":22.54}[key]
            for i,u,*_ in PORCH[key]:
                row = b["cg_edges"][i]
                x = row[0]+u
                paths.append(([_at(f,x,row[1]+1.5),_at(f,x,depth)],2.43))
        if key=="h29":
            # Across the front of the former industrial block a row of
            # marked bays runs towards No. 27. The longer apron connects
            # to the parallel access road at its eastern end.
            lanes.append(([_at(f,i,j) for i,j in [(-69.1,18.96),(37.13,18.84),
                                                   (47.41,14.48),(55.44,14.48)]],6.26))
        if key=="h30a":
            lanes.append(([_at(f,-8.12,17.1),_at(f,53.79,16.9)],4.45))
        if key=="h32b":
            lanes.append(([_at(f,42.85,-23.8),_at(f,44.76,57.03)],5.42))
            lanes.append(([_at(f,-10.,30.41),_at(f,44.16,30.42),_at(f,79.8,27.18)],5.6))
            lanes.append(([_at(f,19.,1.7),_at(f,19.,29.9)],4.73))
            pads.append(_box(f,46.94,39.82,5.6,13.8))
        if key=="h20a":
            # Real footways 968154959 and 968154961. Connect the lower
            # treads and leave the lawn under the elevated bridge intact.
            paths.extend([([(-679.94,2022.08),(-682.45,2023.44),(-691.41,2007.2)],3.14),
                          ([(-663.98,2044.92),(-666.14,2046.58),(-652.33,2062.82)],3.23)])
            for x,z in [(-681.09,2022.78),(-665.05,2045.63)]:
                tiles.append(_box([x,z,0,0,-.619],-.6,.0,4.6,4.1))
    return tiles,paths,pads,lanes,decks


def _grade(sites,terrain,X,Z,step,decks):
    for name,b in sites.items():
        x,z,w,d,a = b["cg_frame"]
        boxes = decks[name]
        if name in ("g33","h18","h18w","g44","g44w"):
            boxes.append((b["cg_frame"],0.,0.,w+2.6,d+2.6))
        if not boxes:
            continue
        r = hypot(w,d)*.5+24.
        i0,j0 = max(0,int((x-X-r)//step)),max(0,int((z-Z-r)//step))
        j1,i1 = min(terrain.shape[0],int((z-Z+r)//step)+2),min(terrain.shape[1],int((x-X+r)//step)+2)
        if i1<=i0 or j1<=j0:
            continue
        patch = terrain[j0:j1,i0:i1]
        jj,ii = np.ogrid[j0:j1,i0:i1]
        mix = np.zeros_like(patch)
        for edge,u,v,width,depth in boxes:
            cx,cz = _at(edge,u,v)
            dx,dz = ii*step+X-cx,jj*step+Z-cz
            c,s = cos(edge[4]),sin(edge[4])
            dist = np.hypot(np.maximum(abs(dx*c+dz*s)-width*.5,0),
                            np.maximum(abs(dz*c-dx*s)-depth*.5,0))
            margin = 16. if name=="h30" else 24. if name=="h26" else 12.5 if name in ("h18","h18w","h21g","h45","h43","sc13","mfc","sr24","sr20","sr16") else step*.5+3.
            np.maximum(mix,np.clip(1.-(dist-step*.31)/margin,0.,1.),out=mix)
        patch += (b["y"]-patch)*mix*mix*(3.-2.*mix)


def grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    tiles,paths,pads,lanes,decks = _works(_sites)
    _grade(_sites,hgt,X0,Z0,gx[0,1]-gx[0,0],decks)
    m = mask(pads,lanes)
    np.maximum(paved,m,out=paved)
    dirt *= 1.-m
    stone *= 1.-m
    m = mask(tiles,paths)
    np.maximum(stone,m*(1.-paved),out=stone)
    dirt *= 1.-m
    photo_gagarina.grade(stone,paved,dirt,mask,X0,Z0)


def _houses(buildings):
    return {b["cg"]:b for b in buildings if "cg" in b}


def _griboedova(sites,terrain,X,Z,step,buildings):
    """Two foundations with opposing slopes meet at plan 18578.

    On the 4 m terrain they used to force a 3.57 m ledge through a 4 m
    parking strip. The small north building shares a local terrace with
    no. 11. Leave a gentle fall towards the north across the access road
    and blend both ends back into the hillside, short of the next row.
    """
    if "kgr11" not in sites:
        return
    north = next((b for b in buildings if b["id"]==89069065),None)
    if not north:
        return
    north["y"],sites["kgr11"]["y"] = 52.15,52.62
    i,j = int((-932.-X)//step),int((1570.-Z)//step)
    patch = terrain[j:int((1699.-Z)//step)+1,i:int((-783.-X)//step)+1]
    z,x = np.ogrid[j:j+patch.shape[0],i:i+patch.shape[1]]
    x,z = x*step+X,z*step+Z
    north_side = np.clip((1638.-z)/30.,0.,1.)
    # Do not raise the whole block north of the parking bays.
    blend = np.clip(np.minimum((x+929.)/21.,(-788.-x)/12.),0.,1.)
    blend = blend * np.clip(np.minimum((z-1574.)/34.,(1698.-z)/12.),0.,1.)
    level = np.interp(z,[1574.,1608.,1642.,1650.,1669.,1695.],
                      [47.80,north["y"],north["y"],sites["kgr11"]["y"],
                       sites["kgr11"]["y"],57.25])
    level = level - (.063*np.maximum(0.,x+848.)+.02*np.maximum(0.,-870.-x))*north_side
    patch += (level-patch)*blend*blend*(3.-2.*blend)


def foundations(terrain,X,Z,DX,buildings):
    sites = _houses(buildings)
    if "g44" in sites and "g44w" in sites:
        sites["g44"]["y"] = sites["g44w"]["y"] = 11.814
    if "h18" in sites and "h18w" in sites:
        sites["h18"]["y"] = sites["h18w"]["y"] = 56.914
    if "g33" in sites:
        sites["g33"]["y"] = _RING["y"]
    if "h26" in sites:
        # The shop stands lower than the crossing, panorama of May 2025.
        sites["h26"]["y"] = 59.4
    if "kgr10" in sites:
        # The plinth starts .7 m above the street at no. 10.
        sites["kgr10"]["y"] = 56.4
    if "k10" in sites:
        sites["k10"]["y"] = photo_koshevogo.Y10
    if "k16" in sites:
        sites["k16"]["y"] = 57.7
    if "tl65" in sites:
        sites["tl65"]["y"] = photo_tolstogo.Y65
    if "do11" in sites:
        sites["do11"]["y"] = photo_tolstogo.Y11
    for b in buildings:
        if b.get("vah")=="sh74":b["y"] = photo_tolstogo.Y74
    if "sc13" in sites and "dg13" in sites:
        sites["dg13"]["y"] = sites["sc13"]["y"]
    _grade(sites,terrain,X,Z,DX,_works(sites)[-1])
    _griboedova(sites,terrain,X,Z,DX,buildings)
    photo_griboedova.ground(terrain,X,Z,DX)
    photo_tolstogo.ground(terrain,X,Z,DX)
    photo_dostoevskogo.settle(buildings)
    photo_gagarina.foundations(terrain,X,Z,DX,buildings)
    photo_sadrieva_row.terrace(terrain,X,Z,DX)
    photo_sadrieva_row.lawn(terrain,X,Z,DX)
    photo_sadrieva_row.north_end(terrain,X,Z,DX)


def outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL):
    tiles,paths,pads,lanes,_ = _works(_houses(buildings))
    m = mask(pads,lanes)
    np.maximum(road,m,out=road)
    np.minimum(trail,255-m,out=trail)
    np.minimum(walk,255-m,out=walk)
    m = mask(tiles,paths)
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-m,out=trail)
    photo_gagarina.outer_walks(road,walk,trail,mask,X,Z,PIXEL)
    photo_griboedova.outer_walks(walk,X,Z,PIXEL)
    photo_tolstogo.outer_walks(road,walk,trail,mask)
    photo_koshevogo.outer_walks(walk,trail,mask)


# highways.py can also run independently, before the two revise() calls.
# Keep the area of each photographed front garden clear of the second,
# generic planting pass. Centres are midway across the garden, with the
# same street orientation as the facade. Angles in radians, sizes in m.
_GARDENS = (
    # name, x, z, angle, half-width, half-depth
    ("g4", 1049.32, 250.48, -0.79759, 35.15, 8.00),
    ("g5", 1090.04, 286.11, 2.31700, 50.74, 9.50),
    ("g6a", 1033.05, 309.52, -0.80659, 14.57, 7.25),
    ("g11", 1003.17, 390.76, 2.33659, 35.80, 7.50),
    ("g16", 704.21, 654.50, -0.82359, 66.53, 8.00),
    ("g23a", 805.67, 616.00, 0.76300, 15.25, 6.00),
    ("g27", 713.69, 696.16, 2.28759, 56.35, 6.00),
    ("g36", 579.19, 789.14, -0.82459, 51.61, 6.00),
    ("g44", 310.57, 1076.56, -0.81479, 20.36, 4.00),
    ("g46", 266.98, 1126.26, -0.80760, 36.85, 5.00),
    ("g52", 159.25, 1228.92, -0.86940, 27.21, 5.50),
    ("h6", -129.97, 1530.77, -2.21600, 53.24, 8.00),
    ("h16", -410.08, 1826.34, -0.62370, 36.44, 10.00),
    ("h18", -488.13, 1881.33, -0.64539, 47.61, 11.00),
    ("h20", -599.58, 1966.69, -0.62780, 51.33, 9.00),
    ("h20a", -665.60, 2007.71, -0.66250, 11.69, 14.50),
    ("h22", -720.67, 2050.20, -0.62929, 37.48, 10.50),
    ("h29", -1015.00, 2316.57, 2.51719, 37.49, 18.00),
    ("h31", -1269.86, 2512.73, 2.51819, 31.61, 18.00),
    ("g48", 233.29, 1153.36, 0.75770, 9.00, 17.80),
    ("h30a", -1024.06, 2263.41, -0.62410, 32.00, 18.30),
    ("h32b", -1205.20, 2395.52, 1.02420, 22.07, 42.00),
    ("h43", -1857.60, 2934.60, 2.49560, 38.5, 16.90),
    ("bridge", -663.60, 2027.48, -.61732, 19.0, 21.86),
)
_OPEN = [(complex(x,z),complex(cos(a),-sin(a)),w,d,hypot(w,d))
         for _,x,z,a,w,d in _GARDENS]


def clear_sight(q):
    """Keep the two flights, forecourts and custom tree rows unobstructed."""
    if photo_krupskaya.clear_sight(q) or photo_koshevogo.clear_sight(q):
        return True
    for centre,turn,w,d,r in _OPEN:
        if abs(q-centre)>r:
            continue
        p = (q-centre)*turn
        if abs(p.real)<w and abs(p.imag)<d:
            return True
    for name,(origin,turn,m,n) in _views.items():
        if name in _LAWNS and abs(q-origin)<104.:
            u,v,width,depth = _LAWNS[name]
            p = (q-origin)*turn
            if abs(p.real-u)<width*.5 and abs(p.imag-v)<depth*.5:
                return True
        if abs(q-origin)>max(m+n+10.,59. if name=='h31' else 0.):
            continue
        p = (q-origin)*turn
        if name=="h21g" and 4.7<p.real<27.7 and 12.52<p.imag<19.8:
            return True
        if name in PORCH and abs(p.real)<m+1.1 and n-.3<p.imag<n+4.31:
            return True
        if name=="g9" and abs(p.real+51.)<2.6 and abs(p.imag-6.4)<3.4:
            return True
        if name=="h31" and abs(p.real+1.87)<5.2 and abs(p.imag-54.9)<4.:
            return True
        if name in STAIRS:
            s = 1 if name in FRONT_STEPS else -1
            if n-.4<p.imag*s<n+4.21 and any(abs(p.real-u)<1.9 for u in STAIRS[name]):
                return True
    return False

# Fractional form of the existing tall broadleaf mesh. The high- and low-
# resolution crowns share the same width multiplier (Flora.POPLAR).
POPLAR = 10.5
# Distance out from the centre, species, scale and individual stem
# positions. A negative distance in ENDS is measured along -u.
ROWS = {
    "g3":   [(15.2,6,1.08,(-9.1,-3.3,6.45,11.8)),(20.3,7,.81,(-8.51,.7,9.12))],
    "g4":   [(10.6,2,.98,(-24.6,-18.,-12.4,-6.1,-.4,5.4,11.2,17.6)),
             (14.6,2,1.04,(-28.,-21.1,-15.2,-9.2,-3.2,2.4,8.33,14.4,22.)),
             (23.83,6,1.09,(-22.3,-13.7,3.8,12.42,19.5,26.9))],
    "g6":   [(13.8,2,1.02,(-21.8,-15.6,14.3,20.86,27.23))],
    "g6a":  [(3.2,0,.89,(-14.86,15.1))],
    "h3":   [(29.3,4,.86,(-19.1,12.2,19.86))],
    "h8":   [(15.,0,.88,(-26.,-15.,-3.1,11.4,21.8,29.))],
    "h10":  [(12.62,0,.81,(-42.88,-33.5,-27.6,-14.,-3.3,4.7,16.6,27.8,35.6,44.))],
    "h12":  [(20.9,0,.88,(-43.,-36.,-27.,-16.7,-4.14,5.94,14.,27.5,34.,42.8))],
    "h14":  [(17.7,0,1.04,(-44.,-35.,-27.,-20.,-13.,.84,14.,20.,28.,35.,41.))],
    "h14a": [(17.62,0,.81,(-23.8,-17.15,-11.4,-3.1,4.4,14.9,20.67,25.9))],
    # The slim poplars of nos. 16 and 18 are in photo_chaikovskogo_west.py.
    "h19b": [(16.2,2,.77,(-15.27,-10.61,12.48,17.3))],
    # Dense young conifers hide the house, a row of light broadleaves in front.
    # The photograph shows pines leafy to the ground. The shared pine has a
    # bare stem, so spruces of the same height stand between them.
    "h20":  [(18.4,1,.74,tuple(-42.+8.6*i for i in range(11))),(17.9,2,.6,tuple(-37.6+8.6*i for i in range(10))),
             (22.8,2,.64,tuple(-42.+4.5*i for i in range(20))),
             (27.2,2,.56,tuple(-44.+8.8*i for i in range(11))),(27.,1,.68,tuple(-39.4+8.8*i for i in range(10))),
             (31.4,5,.6,(-41.,-33.,-20.,-15.,-3.,1.,6.,18.,24.,29.,37.,43.)),(30.6,POPLAR,.5,(-26.,-9.,12.,34.))],
    "h20a": [(17.31,6,1.08,(-7.,6.5))],
    "h21":  [(31.6,0,.94,(-59.,-44.1,-29.3,-12.,24.86,40.5,51.35,60.89))],
    "h22":  [(21.38,2,.66,(-27.3,-13.43,9.89,18.4,27.3,33.6)),(29.34,2,.56,(-32.,-1.6,17.7,25.24)),
             (8.6,9,.62,(-30.,-25.6,-19.,-8.4,-3.,6.6,13.,24.,30.))],
    "h29":  [(9.62,2,.34,(-28.13,-13.68,13.42,19.5,26.83))],
    "h30":  [(24.4,5,.3,(-29.6,))],
    "h30a": [(34.4,3,.97,(-29.29,-14.73,-3.1,11.2,34.8)),
             (33.4,0,1.07,(-20.87,-8.23,17.81,30.02))],
    "h31":  [(43.3,4,.95,(-28.,-20.8,-14.,-7.9,7.46,16.4,27.8))],
}

# Pollarded birches, spruce groups, and the trees on the shop approach.
ROWS.update({
    "k2":[(25.26,3,.84,(-7.21,7.6))],
    "k20":[(14.86,2,.56,(-31.72,-15.73,-3.18,7.01,23.48,33.11))],
    "k23":[(13.71,3,.64,(-35.01,-29.85,-19.2,-4.58,2.72,21.87,31.65))],
    "k30":[(16.56,0,.92,(-36.14,-23.27,-4.15,13.77,27.35,47.03))],
    "k30a":[(9.26,2,.62,(10.13,15.67,21.56))],
    "h32":[(47.06,0,.58,(-14.11,-3.61,20.52,35.51,46.94,66.54))],
    "h35a":[(51.61,0,.76,(-14.93,-6.29,1.89,15.38)),(47.2,4,.63,(6.14,19.84))],
    "h36":[(19.45,2,.78,(-21.61,-18.05,-14.5,-11.06,-7.53,-3.81,-.14,3.48,7.04,10.67,14.07,17.58,21.11))],
    "h43":[(45.33,2,.53,(22.61,25.96,29.4,32.84,36.39))],
})

ROWS.update({
    "sc13": [(60.1,4,.93,(-13.6,12.2)),(44.43,7,.73,(-8.8,-6.34,6.24,8.98)),
             (41.26,7,.73,(-25.5,-22.4,24.68,27.11)),(46.4,4,.341,(-11.76,9.86))],
    "m1p": [(11.73,2,.97,(-5.71,2.1,10.95)),(17.91,7,1.,(-4.83,1.08,11.86)),
            (11.98,0,1.09,(19.03,23.76))],
    "sr34": [(17.97,3,1.31,(-8.37,-2.16,5.16,11.62,18.94)),
             (13.47,2,.9,(-22.54,-27.1))],
    "sr36": [(14.26,3,1.17,(-29.53,-14.72,12.42,28.09,40.2))],
    "sr1": [(2.03,0,.92,(13.33,18.7))],
    "sr12": [(7.61,6,.86,(-1.47,))],
})

ENDS = {
    "g13": [(39.67,6,1.17,(-11.,8.12))],
    "g33": [(84.4,3,1.02,(-43.,-38.,-31.4,-24.3,-16.4,-10.3,-2.4,5.7,10.,17.3,25.45,34.2,43.)),
            (93.8,0,.93,(-39.,-30.5,-23.3,-16.,-8.6,1.86,10.3,16.7,25.3,32.4,40.8))],
    "g48": [(61.3,3,1.04,(-14.52,-8.9,4.23,16.71))],
    "g50": [(63.2,4,.84,(9.86,16.65))],
    "h35": [(64.7,1,.91,(-30.24,-23.,-15.31,-8.,12.5,20.2,30.3))],
}


def _plant(sites,tr,free):
    """Thin localised patches, keeping trees behind the photographed rows."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(61412473)
    keep = np.ones(len(tr),bool)
    for name,b in sites.items():
        f = b["cg_frame"]
        x,z,w,d,a = f
        r = hypot(w,d)*.5+64.
        ids = np.flatnonzero((abs(tr[:,0]-x)<r)&(abs(tr[:,1]-z)<r))
        dx,dz = tr[ids,0]-x,tr[ids,1]-z
        u,v = dx*cos(a)+dz*sin(a),dz*cos(a)-dx*sin(a)
        if name in _LAWNS:
            cx,cz,W,D = _LAWNS[name]
            keep[ids[(abs(u-cx)<W*.5)&(abs(v-cz)<D*.5)]] = False
        if name=="sc13":
            keep[ids[(u>-82.)&(u<-36.)&(v>-11.)&(v<55.)]] = False
        for cx,cz,W,D in FORECOURT.get(name,()):
            keep[ids[(abs(u-cx)<W*.5+.97)&(abs(v-cz)<D*.5+.84)]] = False
        for edge,cx,width,depth in _access(name,b):
            dx,dz = tr[ids,0]-edge[0],tr[ids,1]-edge[1]
            c,s = cos(edge[4]),sin(edge[4])
            strip = (abs(dx*c+dz*s-cx)<width*.5+1.26)
            keep[ids[strip&(abs(dz*c-dx*s-depth*.5)<depth*.5+2.42)]] = False
        if name in ("g3","g4","g5","g8","g10","g11","g16","g17","g25","g27","g36",
                    "g44","g46","h16","h18","h20","h20a","h21","h22","h29","h31"):
            limit = {"h16":39., "h18":41., "h20":39., "h20a":44., "h21":66.,
                     "h22":34., "h29":46., "h31":56., "g17":38.}.get(name,21.)
            keep[ids[(abs(u)<w*.5+.51)&(v>d*.5-.24)&(v<limit)]] = False
        if name in ("g13","g19","g48","g50"):
            keep[ids[(abs(v)<d*.5+3.46)&(u>w*.5)&(u<w*.5+14.)]] = False
        if name=="g48":
            keep[ids[(abs(v)<18.3)&(u>w*.5)&(u<72.2)]] = False
        if name in ("h21g","h32","h35a","h36","h43","h45s","h45"):
            depth = {"h21g":44.,"h32":56.,"h35a":57.,"h36":28.,"h43":49.,"h45s":44.,"h45":46.}[name]
            keep[ids[(abs(u)<w*.5+3.46)&(v>d*.5-.4)&(v<depth)]] = False
        if name=="h30a":
            keep[ids[(abs(u)<33.)&(v>17.)&(v<52.44)]] = False
        if name=="h32b":
            keep[ids[(abs(v)<42.)&(u>12.)&(u<75.06)]] = False
        if name=="h20a":
            # Room under and to either side of both polycarbonate flights.
            dx,dz = tr[ids,0]+654.63,tr[ids,1]-2021.11
            along,across = -.8155*dx+.5788*dz,.5788*dx+.8155*dz
            keep[ids[(along>-4.7)&(along<27.2)&(abs(across)<18.41)]] = False
    occupied = cKDTree(tr[keep,:2])
    claimed,trees = [],[]
    for name,b in sites.items():
        f = b["cg_frame"]
        for reverse,table in ((False,ROWS),(True,ENDS)):
            for v,kind,scale,row in table.get(name,()):
                for u in row:
                    shift = rng.uniform(-.37,.37)
                    for dv in (0.,-.93,.82,-1.73,1.64,-2.57,2.42):
                        pt = (u,v+dv+shift)
                        x,z = _at(f,*pt[::-1] if reverse else pt)
                        if not free(x,z):
                            continue
                        if occupied.query((x,z),distance_upper_bound=2.61)[0]<2.61:
                            continue
                        if any((x-a)**2+(z-c)**2<6.35 for a,c in claimed):
                            continue
                        trees.append((x,z,kind,scale*rng.uniform(.88,1.08)))
                        claimed.append((x,z))
                        break
    return keep,np.asarray(trees,dtype=np.float32).reshape(-1,4)


def landscape(tr,way,bm,spots,X0,Z0):
    seats = [(p["x"],p["z"]) for p in spots]

    def free(x,z):
        i,j = int(x-X0),int(z-Z0)
        if min(i,j)<2 or i>=way.shape[1]-2 or j>=way.shape[0]-2:
            return False
        if way[j,i]>.32 or bm[j-1:j+2,i-1:i+2].max()>.22:
            return False
        return not any((x-a)**2+(z-b)**2<2.66 for a,b in seats)

    keep,new = _plant(_sites,tr,free)
    return photo_gagarina.landscape(np.vstack((tr[keep],new)),free)


def outer_trees(trees,road,walk,X,Z,PIXEL,sample):
    def free(x,z):
        i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
        if x>-1102. and x<1502. and z>-1252. and z<952.:
            return False
        if min(i,j)<1 or i>=road.shape[1]-1 or j>=road.shape[0]-1:
            return False
        return road[j,i]<80 and walk[j,i]<102

    keep,new = _plant(_sites,trees[:,[0,2,3,4]],free)
    if not new.size:
        return photo_gagarina.outer_trees(trees[keep],road,walk,X,Z,PIXEL,sample)
    x,z,kind,scale = new.T
    yaw = np.random.default_rng(61412474).uniform(0,2*pi,len(x))
    placed = np.column_stack((x,sample(x,z)-.135,z,kind,scale,yaw))
    trees = np.vstack((trees[keep],placed.astype("<f4")))
    return photo_gagarina.outer_trees(trees,road,walk,X,Z,PIXEL,sample)

# The stalls face the h29 lawn, leaving a gap at the access aisle.
# A smaller part of the row is turned towards the building.
PARKING = {
    # The car park of no. 8A, rows from the aerial.
    # Lay-by west of the box of no. 20B, yard end of the passage on Krupskoy.
    "lm20b": [(x,17.4,1.57) for x in (9.6,12.5,15.5,21.4)],
    # Cars at the kerbs of Griboedova, panoramas of 26 May 2025.
    "kgr10": [(-5.6,19.5,.01),(-24.3,19.5,.0),(-69.6,24.9,3.13),(-113.4,19.4,.02),(-132.,19.4,.0)],
    "kr4": [(x,-18.4,1.57) for x in (-61.2,-58.3,-52.5,-49.6)],
    "h30": [(-34.,17.4,1.57),(-26.7,17.6,1.52),(-22.4,17.3,1.6),(-16.,17.5,1.55)],
    "h8": [(-82.2,v,.02) for v in (-19.,-15.8,-4.,5.,20.)]+[(-63.2,-13.,.01)],
    "mfc": [(-29.31,v,.008) for v in (-8.96,-5.7,4.24,7.37)],
    "sr2": [(x,20.78,1.56) for x in (2.31,5.54)],
    "sr16": [(x,28.5,1.56) for x in (-40.3,-36.4,-32.1,-19.2,-4.32,.1,6.17)],
    "sr20": [(-6.26,26.67,1.69)],
    "sr24": [(-4.75,11.38,1.57),(1.2,11.85,1.46),(44.7,16.9,.063)],
    "h29":[(-66.23,24.78,1.54),(-63.25,24.61,1.56),(-60.12,24.9,-1.546),
           (-57.08,24.85,1.52),(-54.1,24.67,-1.62),(-51.05,24.8,1.567),
           (-45.18,24.79,1.596),(-42.11,24.92,-1.576),
           (-24.25,24.56,-1.55),(-21.26,24.46,1.571),(-18.21,24.69,1.584),
           (-9.1,24.67,-1.523),(-6.07,24.73,1.527),(-3.06,24.62,1.604),
           (.04,24.62,1.545),(3.07,24.61,-1.602),
           (-13.96,14.48,1.598),(12.47,14.67,-1.52)],
    "h32b":[(46.75,35.55,.044),(47.09,38.67,-.013),(47.13,41.66,3.126)],
    "h21g":[(-11.38,21.73,1.56),(-7.71,21.21,1.53),(-1.64,21.73,1.59)],
    "h32":[(1.81,31.43,1.58),(4.86,31.68,-1.47),(8.11,31.38,1.63)],
    "h35a":[(-23.81+3.1*i,28.46,1.55) for i in (0,1,3,7,8,11)],
    "h43":[(-31.23+3.23*i,35.27,1.61) for i in (0,1,4,8,10,11,13,16,19)],
    "h45s":[(21.3,-17.67+2.99*i,.02) for i in (1,2,4,6,7,8,10,11,13)],
    "h45":[(-36.27+3.21*i,30.01,1.61) for i in (0,2,3,5,7,9,10,11,13,15,18,19,21)],
}


def park(d,stalls,stops,zebra):
    from photo_kuibysheva import checked_stalls
    frames = {b["cg"]:b["cg_frame"] for b in d.core["houses"]+d.city["houses"] if "cg" in b}
    # highways.py can also run in a fresh process, without revise().
    for key in _LAWNS:
        if key in frames:
            x,z,w,depth,a = frames[key]
            _views[key] = (complex(x,z),complex(cos(a),-sin(a)),w*.5,depth*.5)
    checked_stalls(d,stalls,stops,zebra,frames,PARKING,outer=True)
