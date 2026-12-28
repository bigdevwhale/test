"""Central avenues, Engelsa and three blocks near the mosque, in map metres.

The records are independent of any image service. They are hand measurements,
including uncertain estimates documented address by address in docs/avenues.md.
Only local geometry, storeys and materials go into the game.
"""
from math import atan2, cos, hypot, pi, sin
from typing import NamedTuple

import numpy as np
from scipy.ndimage import map_coordinates

from streetscape import corners, outline


# OSM footprint : model, storeys, roof colour, street side in rect coordinates.
# 0 = +depth, 1 = -width, 2 = -depth, 3 = +width. Retain the outline for
# buildings with a return as large as a second wing.
SITES = {
    29025968: ("L1",   6, "6c6d71", 0),
    28964875: ("L2",   5, "346d99", 2),
    28964877: ("L2a",  5, "8c2e30", 0),
    31131658: ("L4",   3, "c4c6c3", 3),
    28944252: ("L5",   6, "656877", 0),
    28952611: ("L6",   5, "595b6b", 0),
    28952609: ("L6a",  5, "525566", 2),
    28938165: ("L7",   3, "447742", 0),
    28938164: ("L9",   5, "777672", 0),
    28952613: ("L10",  2, "713739", 3),
    28938163: ("L11",  5, "72716f", 0),
    28943885: ("L14",  3, "2c4788", 0),
    28943891: ("L16",  3, "728b95", 0),
    28943656: ("L17",  3, "355697", 2),
    28943889: ("L18",  3, "3982af", 1),
    28943655: ("L19",  2, "298e89", 0),
    28944098: ("L20",  4, "716566", 2),
    28943659: ("L21",  3, "3978a4", 2),
    28966402: ("L23",  3, "315ea1", 0),
    28944100: ("L24",  4, "736668", 2),
    28966403: ("L25",  4, "3560a0", 0),
    28966401: ("L25a", 5, "594f4f", 2),
    28994767: ("L26court", 1, "713739", 0),
    95610145: ("L26",  4, "325699", 0),
    28966404: ("L27",  4, "2d5196", 2),
    95610142: ("L28",  4, "33559e", 0),
    28966412: ("L29",  4, "264489", 0),
    61412501: ("L29a", 1, "a5373d", 0),
    28994770: ("L30",  4, "3258a0", 0),
    28966413: ("L31",  4, "244288", 2),
    28944254: ("V6",   2, "6d7379", 1),
    28944259: ("V8",   2, "176e53", 3),
    28938157: ("V9",   5, "ad3336", 2),
    28938158: ("V9a",  5, "46495e", 2),
    29025969: ("V10",  6, "5b5656", 2),
    28937200: ("V11",  5, "767574", 0),
    670448583: ("V11a", 2, "535354", 2),
    28944346: ("V12",  5, "444c63", 0),
    28937201: ("V13",  5, "737372", 0),
    # The two offset halves of Gagarina 23 / 50 Let Pobedy 14 share
    # a single address pin. The storey count comes from the street view
    # on Gagarina and the upper-floor property description.
    31141195: ("V14",  9, "666261", 2),
    31141196: ("V14b", 9, "6b6665", 0),
    354580842: ("D14a", 2, "35292a", 0),
    31141180: ("V16",  5, "485265", 0),
    254907376: ("V16a", 2, "693a3d", 1),
    31141181: ("V18",  5, "348885", 3),
    31141182: ("V20",  5, "416da7", 1),
    77601701: ("V21",  5, "38799a", 1),
    254907625: ("V22", 3, "7d929d", 0),
    254907650: ("V22yard", 1, "565354", 0),
    28965750: ("E3", 5, "646364", 0),
    28965752: ("E5", 2, "754a44", 0),
    1441622804: ("E5a", 9, "664744", 0),
    88734654: ("N18", 2, "375995", 0),
    88734706: ("N20", 1, "37665c", 0),
    88734707: ("N22", 2, "386fb8", 0),
    28998172: ("S1a", 5, "686970", 2),
    28998163: ("M35", 5, "6c6d71", 2),
}

# Staircase positions measured on the house wall, left to right as seen
# from outside. These are relative to the centre of the wall segment, not
# the global centre of the bounding rectangle. Positions along long slabs
# are corrected for the common offset between address pins and roof traces.
# Key = (elevation relative to street, rounded wall length).
STAIRS = {
    # The 2025 Sportivnaya 2 plan has two northern walks to Naberezhnaya 22.
    'N22': {(2,28): (-7.51, 7.71)},
    "S1a":  {(1,35): (-8.53,4.79), (2,67): (-30.14,-21.72,-6.64,13.08,23.51)},
    "M35":  {(1,31): (-13.26,-.21), (2,73): (-28.3,-11.49,5.7,22.51,33.1)},
    "E3":   {(2, 66): (-24.37,-7.96,8.03,24.01)},
    "E5a":  {(2, 30): (-.52,)},
    "L1":   {(2, 21): (0.,)},
    "L2":   {(0, 56): (3.4,)},
    "L5":   {(2, 21): (0.,)},
    "L6":   {(2, 33): (1.1,)},
    "L6a":  {(2, 33): (-1.6,)},
    "L7":   {(2, 27): (1.4,), (2, 21): (7.4,)},
    "L9":   {(2, 32): (-8.4,8.2)},
    "L11":  {(2, 33): (-8.9,8.1)},
    "L14":  {(2, 23): (-7.15,7.15)},
    "L17":  {(2, 22): (2.,), (3, 13): (2.47,)},
    "L18":  {(2, 22): (5.4,), (3, 29): (-6.5,8.6), (3, 11.8): (-.56,)},
    "L20":  {(2, 35): (-8.9,9.1)},
    "L21":  {(2, 41): (-14.6,.6,15.4), (3, 18): (-1.3,)},
    "L23":  {(2, 54): (-18.6,-.5,17.9)},
    "L24":  {(2, 35): (-8.9,9.1)},
    "L25":  {(2, 34): (-8.8,9.4)},
    "L25a": {(0, 61): (-22.6,-7.7,7.8,22.9)},
    "L26":  {(2, 54): (-17.9,.45,18.3)},
    "L27":  {(2, 35): (-8.4,9.1)},
    "L28":  {(2, 54): (-18.5,-.35,17.9)},
    "L29":  {(2, 69): (-26.2,-8.4,8.5,26.7)},
    "L30":  {(2, 52): (-17.7,-.55,17.65)},
    "L31":  {(2, 68): (-25.5,-7.8,8.7,25.9)},
    "V9":   {(2, 96): (-39.3,-23.4,-7.8,7.9,23.7,40.5)},
    "V9a":  {(0, 97): (-39.6,-23.5,-7.9,8.3,24.3,40.4)},
    "V10":  {(2, 25): (0.,)},
    "V11":  {(2, 67): (-25.,-8.6,8.1,25.)},
    "V12":  {(2, 72): (-27.,-9.,9.,27.)},
    "V13":  {(2, 73): (-28.1,-13.,5.2,21.8), (2, 11): (1.6,)},
    "V14":  {(2, 16.4): (-.54,)},
    "V14b": {(2, 16.4): (-.24,)},
    "V16":  {(2, 67): (-25.4,-8.1,8.3,25.2)},
    "V18":  {(1, 92): (-37.9,-22.6,-7.4,7.1,22.3,38.2)},
    "V20":  {(1, 92): (-37.4,-22.3,-7.5,7.5,22.7,38.3)},
    "V21":  {(3, 129): (-56.7,-40.2,-24.,-8.4,7.8,23.6,40.2,56.9)},
}


class Wall(NamedTuple):
    # The origin sits in the middle of the outside face, at ground level.
    kind: int
    q: complex
    u: complex
    w: float
    stairs: tuple

    def point(self, x, z):
        return self.q + self.u * complex(x, z)


# Built afresh on each invocation, before the terrain pass.
_sites = {}


def revise(houses):
    _sites.clear()
    for b in houses:
        if b["id"] not in SITES:
            continue
        tag, lv, roof, street = SITES[b["id"]]
        b.update(lv=lv, roof=roof)
        if tag == "E3":
            # Fit the rear wall to all four staircase pins and the vet on
            # the north-east gable. Leave the service road clear.
            b.update(rect=[-109.771, 196.826, 65.82, 13.43, 2.3208],
                     kind="flat", hip=True, poly=[])
        elif tag == "E5":
            # The columned building and the much newer tower to the north
            # used to have the same address point in the source map.
            b.update(rect=[-167.307, 177.425, 27.875, 12.427, .750593],
                     kind="public", number="5", hip=True, poly=[])
        elif tag == "E5a":
            # The long underground outline (layer=-1) crossed the service
            # loop at grade. Two storefront doors locate the raised deck.
            b.update(rect=[-139.643, 151.894, 29.82, 19.24, -.838593],
                     kind="flat", hip=True, number="5А", street="улица Ф.Энгельса", poly=[])
        elif tag in ("N18","N20","N22"):
            b.update(hip=True, street="Набережная улица", number=tag[1:])
        elif tag == "L29a":
            # Single-storey brick branch. The apparent square on the map
            # included its parking apron, the ridge itself is only 18 m.
            b.update(rect=[-57.1, 812.1, 18.28, 8.82, -2.402], poly=[])
        elif tag == "L26court":
            # Fill the opening between the end walls of numbers 26 and 28.
            b["rect"] = [-152.39, 692.781, 15.89, 12.783, -.824]
        walls = []
        encoded = []
        p = outline(b)
        for a,c in zip(p,p[1:]+p[:1]):
            u = (c-a) / abs(c-a)
            side = (round((atan2(u.imag,u.real) - b["rect"][4]) / (.5*pi)) - street) % 4
            w = abs(c-a)
            stations = STAIRS.get(tag, {})
            stairs = stations.get((side, round(w,1)), stations.get((side, round(w)), ()))
            walls.append(Wall(side, (a+c)*.5, u, w, stairs))
            encoded.append([round(a.real,4), round(a.imag,4), side, stairs])
        _sites[tag] = (b, walls)
        b["avenue"] = {"tag":tag, "walls":encoded}


# Public doors on the main elevation. Width, position and landing depth
# correspond to the flights in the Godot builders. A side entrance is listed
# separately below when it opens on a cross street.
ENTRIES = {
    # distance along elevation, clear walk width, landing depth, walk depth
    "E5": [(0., 7.52, 3.71, 7.75), (8.58, 2.83, 1.52, 6.85)],
    "E5a": [(0., 6.07, 4.77, 5.38)],
    "N18": [(0., 5.72, 4.45, 7.28)],
    "L2a": [(0., 4.12, 3.06, 13.3)],
    "L4": [(.4, 6., 3.18, 12.8)],
    "L10": [(1.24, 3.6, 1.71, 3.12)],
    "L14": [(-2.87, 2.44, 1.11, 3.54)],
    "L16": [(-6.66, 3.68, 3.23, 15.72)],
    "L17": [(5.15, 2.82, .92, 3.75), (12.25, 2.07, .97, 3.69)],
    "L19": [(0., 3.77, .97, 4.38)],
    "L21": [(-10.52, 4.38, 1.43, 5.34), (5.5, 2.86, 1.46, 5.42),
            (13.8, 2.57, 1.48, 5.32)],
    "L26court": [(4.31, 4.12, 3.86, 6.42)],
    "L26": [(-4.11, 3.72, 2.62, 4.34)],
    "L29a": [(0., 3.06, 3.12, 9.84)],
    "V6": [(0., 4.38, 3.68, 7.61)],
    "V8": [(2.1, 7.7, 3.28, 10.02)],
    "D14a": [(-.62, 5.47, 3.76, 8.53)],
    "V16a": [(.27, 2.24, 1.26, 5.3)],
    "V22": [(-5.28, 3.25, 2.72, 11.63), (6.6, 2.85, .92, 10.9)],
    "V22yard": [(i, 4.06, .94, 5.8) for i in (-18.,-7.,6.,17.)],
}

# The walk immediately in front of the house. Each setback was measured
# separately. The second, tree-lined boulevard is handled by tools/avenues.
# (start from wall, end from wall) in metres.
WALKS = {
    "L1": (9.54,11.3), "L2a": (1.25,3.27), "L4": (2.47,5.22),
    "L5": (10.13,12.23), "L7": (3.13,5.31), "L9": (3.42,5.61),
    "L10": (0.,3.2), "L11": (3.78,5.97), "L14": (0.,3.22),
    "L16": (11.43,14.18), "L17": (0.,3.27), "L18": (0.,2.8),
    "L19": (0.,4.51), "L20": (0.,2.76), "L21": (0.,3.46),
    "L23": (4.72,6.93), "L24": (0.,2.44), "L25": (4.76,6.92),
    "L26": (0.,4.1), "L27": (5.18,7.56), "L28": (0.,3.01),
    "L26court": (2.92,5.51), "L29": (5.95,8.35), "L30": (0.,2.94), "L31": (6.12,8.51),
    "V6": (5.36,7.94), "V8": (3.12,8.38), "V9": (5.27,7.74),
    "V10": (5.,7.14), "V11": (5.4,7.64), "V11a": (0.,6.53),
    "V12": (5.49,7.88), "V13": (6.8,9.12), "V16": (9.7,12.14),
    "V18": (9.21,11.72), "V20": (8.2,10.48), "V21": (4.36,6.28),
    "V22": (7.52,10.09),
}

# The second side of a corner, e.g. at the crossing by Gasovik.
RETURNS = {
    "L1": (1, 7.67,9.52), "L5": (3, 3.,5.02),
    "L10": (3, 4.24,6.4), "L17": (1, 0.,1.62), "L18": (1, .0,2.77),
    "L19": (3, 0.,2.45), "L21": (1, 0.,3.34),
    "L24": (1, 10.17,12.6), "L26": (3, 9.77,12.14),
    "V8": (3, 0.,3.14), "V11a": (3, 0.,5.78), "V16a": (3, 0.,2.24),
}


def _terrace_pobedy(house, gx, gz, hgt, x0, z0):
    """Eight entries climb the hill, about six metres over the whole slab.

    An average foundation height put the end visible from the boulevard
    on a four-metre mound. Use the same landings for the terrain, masonry
    and roof detailing. The eastern part meets the edge of the city grid.
    """
    x,z,w,d,a = house["rect"]
    levels = [-7.56,-6.91,-6.24,-5.61,-4.76,-4.02,-3.18,-2.36]
    house["avenue"]["levels"] = levels
    stations = STAIRS["V21"][3,129]
    r = .5*w+16.
    sl = np.s_[max(0,int((z-z0-r)//2)):int((z-z0+r)//2)+1,
               max(0,int((x-x0-r)//2)):int((x-x0+r)//2)+1]
    dx = gx[sl] - x
    dz = gz[sl] - z
    u = dx*cos(a)+dz*sin(a)
    v = dz*cos(a)-dx*sin(a)
    strip = np.hypot(np.maximum(abs(v)-.5*d-1.6,0.),np.maximum(abs(u)-.5*w-1.,0.))
    weight = np.clip(1.-strip/np.where(v<0.,7.53,4.14),0.,1.)
    grade = np.interp(u,stations,levels)
    for station,y in zip(stations,levels):
        hold = np.clip((3.72-abs(u-station))/2.21,0.,1.)
        grade += (y-grade)*hold*hold*(3.-2.*hold)
    hgt[sl] += (grade-hgt[sl])*weight*weight*(3.-2.*weight)


def grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    """Short access walks and level stair landings without paving the avenue."""
    walks, drives, tracks = [], [], []

    def patch(wall, start, end, left=None, right=None, surface=walks):
        left = -.5*wall.w - .35 if left is None else left
        right = .5*wall.w + .35 if right is None else right
        q = wall.point(.5*(left+right), .5*(start+end))
        surface.append(corners(q,wall.u,right-left,end-start))

    def level(wall, x, width, reach):
        q = wall.point(x, reach*.5)
        r = int(hypot(width,reach)+7)
        sl = np.s_[max(0,int((q.imag-Z0-r)//2)):int((q.imag-Z0+r)//2)+1,
                   max(0,int((q.real-X0-r)//2)):int((q.real-X0+r)//2)+1]
        a = gx[sl] - q.real
        b = gz[sl] - q.imag
        l = np.maximum(0.,abs(a*wall.u.real+b*wall.u.imag) - .5*width)
        d = np.maximum(0.,abs(b*wall.u.real-a*wall.u.imag) - .5*reach)
        fade = np.clip(1.-np.hypot(l,d)/2.52, 0., 1.)
        hgt[sl] += (house["y"] - hgt[sl]) * fade**2 * (3.-2.*fade)

    def approach(wall, x):
        # Join the nearest existing service lane perpendicular to the actual
        # staircase. Generic allocations would lead to the front windows.
        for i in range(2,19):
            q = wall.point(x,i)
            v,u = int(q.imag-Z0),int(q.real-X0)
            if max(stone[v,u],paved[v,u])>.32:
                return i+.45
        return 4.74

    for tag, (house, walls) in _sites.items():
        front = max((w for w in walls if w.kind==0),key=lambda w:w.w)
        for wall in walls:
            if wall.w < 1.95:
                continue
            patch(wall,-.16,.83)
            if wall==front and tag in WALKS:
                patch(wall,*WALKS[tag])
            if tag in RETURNS and wall.kind==RETURNS[tag][0] and wall.w>8.:
                patch(wall,*RETURNS[tag][1:])
            if wall.stairs:
                patch(wall,.53,1.58)
            for x in wall.stairs:
                patch(wall,0.,approach(wall,x),x-1.11,x+1.11)
                if tag!="V21":
                    level(wall,x,2.52,1.37)
        for x,width,landing,walk in ENTRIES.get(tag,()):
            patch(front,0.,walk,x-width*.5,x+width*.5)
            level(front,x,width,landing)

        if tag=="L17":
            # The tiled pavement falls evenly from the shop doors to the
            # verge. A flat pad with a one-cell edge made waves along it.
            reach=6.4
            du=(gx-front.q.real)*front.u.real+(gz-front.q.imag)*front.u.imag
            dv=(gz-front.q.imag)*front.u.real-(gx-front.q.real)*front.u.imag
            strip=(abs(du)<.5*front.w+4.)&(dv>.0)&(dv<reach)
            edge=front.q+front.u*(du[strip]+1j*reach)
            street=map_coordinates(hgt,[(edge.imag-Z0)/2,(edge.real-X0)/2],order=1)
            t=dv[strip]/reach
            hgt[strip]=house["y"]-.04+(street-house["y"]+.04)*t

        if tag=="L19":
            # The pad under the last pilaster left a paved hump at the
            # corner. Continue the even fall of the pavement past it.
            du=(gx-front.q.real)*front.u.real+(gz-front.q.imag)*front.u.imag
            dv=(gz-front.q.imag)*front.u.real-(gx-front.q.real)*front.u.imag
            corner=(du<1.7-.5*front.w)&(du>-4.3-.5*front.w)&(dv>-.4)&(dv<3.4)
            edge=front.q+front.u*(du[corner]+3.4j)
            street=map_coordinates(hgt,[(edge.imag-Z0)/2,(edge.real-X0)/2],order=1)
            hgt[corner]=np.minimum(hgt[corner],street+.1*(3.4-dv[corner]))

        if tag=="E3":
            # Vet steps on the short wall beside the lane. The band on
            # the opposite side of the fence is the parking court of 5A.
            flank = next(w for w in walls if w.kind==1)
            patch(flank,.05,6.53,-6.69,6.54)
            level(flank,-1.62,9.12,2.44)
            patch(front,4.84,11.86,-31.58,18.19,drives)
            patch(front,4.84,12.74,18.12,32.33,drives)
            patch(front,3.54,4.94,-33.5,33.4)
        elif tag=="E5":
            flank = next(w for w in walls if w.kind==3)
            patch(front,.31,9.46,-16.31,13.63,drives)
            level(front,.0,24.02,3.27)
            patch(flank,.09,7.44,-5.27,3.94)
            level(flank,-1.78,7.17,5.08)
        elif tag=="E5a":
            patch(front,.06,3.21)
            patch(front,3.12,19.01,-20.3,18.42,drives)
            patch(front,1.71,6.51,-3.87,3.87)
            level(front,-4.26,20.05,4.85)
            back = next(w for w in walls if w.kind==2)
            patch(back,1.46,3.11)
        elif tag=="N18":
            # Keep the grassy verge along the east wall, as seen from
            # Druzhby Narodov. A narrow stair joins the service court.
            patch(front,.14,4.56,-8.,7.53)
            patch(front,4.46,12.11,-13.93,8.12,drives)
        elif tag=="N20":
            short = min((w for w in walls if w.kind==0),key=lambda w:w.w)
            patch(short,.12,3.18)
            patch(short,2.9,18.34,-10.07,24.9,drives)
            level(short,.0,15.77,3.15)
            patch(front,1.24,9.36,-9.6,10.86,drives)
            patch(front,.32,1.77)
            level(front,.0,19.32,2.23)
        elif tag=="N22":
            back = next(w for w in walls if w.kind==2)
            for x in back.stairs:
                level(back,x,2.52,1.96)
        elif tag=="L2":
            patch(front,.41,3.23)
        elif tag=="L4":
            patch(front,.13,7.45,-11.41,12.58)
            patch(front,7.1,10.36,-8.173,11.31)
            # A broad weathered shortcut worn across the lawn. The wider
            # diagonal service lane below the mosaic is already mapped.
            tracks.append(([(280.41,174.813),(289.27,181.16),(297.82,188.43),
                             (307.49,196.61),(314.92,203.36)],2.14))
        elif tag=="L7":
            short = min((w for w in walls if w.kind==0 and w.w>5.),key=lambda w:w.w)
            patch(short,2.12,5.23)
            patch(short,.0,6.78,4.14,8.17)
            level(short,6.13,3.74,3.41)
        elif tag in ("L9","L11"):
            patch(front,3.46,5.59,-.5*front.w-2.8,.5*front.w+3.1)
        elif tag=="L16":
            patch(front,4.,6.,-15.15,11.23)
        elif tag=="L21":
            flank = max((w for w in walls if w.kind==1),key=lambda w:w.w)
            patch(flank,.12,4.27,11.,17.68)
        elif tag=="L26":
            level(front,0.,41.75,2.26)
        elif tag=="L26court":
            patch(front,.18,4.52,-5.64,7.77)
            level(front,.96,12.67,3.54)
        elif tag=="D14a":
            patch(front,-.1,3.98,-3.93,2.77)
            patch(front,-.42,11.67,-12.63,10.43,drives)
            patch(front,-9.41,12.08,6.11,21.14,drives)
            level(front,-.68,6.21,3.54)
        elif tag=="L29a":
            patch(front,1.42,11.7,-13.6,12.01,drives)
            patch(front,-.1,3.74,-2.5,2.5)
        elif tag=="V6":
            patch(front,-.1,6.87,-3.38,3.13)
            level(front,-1.,6.52,4.87)
        elif tag=="V8":
            patch(front,-.1,6.18,-9.41,8.33)
            level(front,1.42,13.4,4.21)
        elif tag=="V11a":
            flank = next(w for w in walls if w.kind==3)
            level(flank,-1.62,3.8,3.62)
            patch(flank,-.1,11.83,-4.32,2.05)
        elif tag in ("V14","V14b"):
            # Forecourt and parked cars on the lane behind the two lift
            # towers. A short crosswalk clears the covered cellar stair.
            rear = next(w for w in walls if w.stairs)
            patch(rear,1.21,4.22,-14.5,14.56)
            patch(rear,4.32,11.61,-15.08,14.51,drives)
            if tag=="V14":
                blank = max((w for w in walls if w.kind==3),key=lambda w:w.w)
                patch(blank,1.38,4.1,-5.51,14.72)
                patch(blank,4.67,10.06,-5.24,10.88,drives)
                level(blank,3.6,2.77,1.68)
        elif tag=="V16a":
            patch(front,-.1,3.2,-4.,5.61)
        elif tag in ("V18","V20","V21"):
            if tag=="V21":
                _terrace_pobedy(house,gx,gz,hgt,X0,Z0)
            flank = next(w for w in walls if w.stairs)
            patch(flank,1.54,3.44)
        elif tag=="V22":
            patch(front,1.15,11.05,10.94,19.5,drives)

    parking = mask(drives)
    paved[:] = np.maximum(paved, parking*(1.-stone))
    # Do not drag a sidewalk across another car lane on a short frontage.
    stone[:] = np.maximum(stone, mask(walks)*(1.-paved))
    if tracks:
        dirt[:] = np.maximum(dirt, .82*mask([],tracks)*(1.-paved))
    dirt *= 1.-np.maximum(stone,parking)
    kerbside_lawn(stone,X0,Z0)


def kerbside_lawn(stone,X0,Z0):
    """Odd side of Lenina west of 21: one tiled footway by the houses and
    grass up to the kerb. The automatic walk along the road is not there in
    the panoramas of 25, 27, 29 and 31. Crossings stay paved."""
    # The surface masks have one sample per metre, the height grid one per two.
    gx,gz = np.meshgrid(X0+np.arange(stone.shape[1])+.5,Z0+np.arange(stone.shape[0])+.5)
    c,s = cos(.8172),sin(.8172)
    u = (gx-41.03)*c-(gz-768.33)*s
    v = (gx-41.03)*s+(gz-768.33)*c+133.
    cut = (u>-207.)&(u<204.)&(v>42.4+.0052*(u+207.))&(v<47.9)
    for a,b in ((-48.,-31.),(-12.,2.),(24.,42.)):
        cut &= ~((u>a)&(u<b))
    stone[cut] = 0.


# Tree groups visible from the street. Species numbers use game/flora.gd.
# House, side, setback, spacing, species mix, nominal scale. The lime trees
# on the older frontage have been topped, unlike the taller trees by the
# western housing blocks. Only the first row next to the wall is affected.
ROWS = [
    ("L1",0,4.83,6.52,(7,9),.39), ("L2",0,6.63,6.12,(3,4),.84),
    ("L2a",0,6.52,6.47,(2,),.87), ("L5",0,7.85,8.48,(7,9),.5),
    ("L6",0,8.8,5.51,(3,4,2,3,7,9),.94),
    ("L6",0,26.4,5.9,(3,4,3),.97), ("L6",0,31.6,5.3,(3,3,4),1.),
    ("L6a",0,5.32,5.34,(3,4),.95),
    ("L10",3,8.2,7.42,(2,4,3),.73),
    ("L11",0,7.23,7.83,(0,3,7),.76),
    ("L14",0,3.54,6.23,(3,),.76), ("L16",0,9.3,5.54,(3,),.414),
    ("L17",0,4.49,5.24,(3,),.402), ("L18",0,3.13,5.49,(3,4),.91),
    ("L18",1,4.2,6.38,(3,0),.83),
    ("L20",0,3.46,6.04,(3,4),.88), ("L21",0,4.13,5.46,(3,),.421),
    ("L21",1,3.78,5.92,(3,),.408), ("L23",0,3.18,7.36,(3,3,4),.93),
    ("L24",0,3.58,6.07,(3,4),.9), ("L25",0,3.4,6.78,(3,4),.83),
    ("L26",0,4.26,6.45,(3,4),.79), ("L27",0,3.58,6.78,(4,3),.88),
    ("L28",0,3.52,7.4,(3,4),.92), ("L29",0,3.89,6.8,(3,3,4),.95),
    ("L30",0,3.57,6.67,(3,4),.89), ("L31",0,4.4,6.22,(4,3),.96),
    ("V6",0,4.36,5.8,(2,),.73), ("V9",0,3.52,6.35,(3,4,3),.93),
    ("V10",0,3.23,6.02,(0,3),.91), ("V11",0,3.83,6.12,(3,4,3),.97),
    ("V12",0,3.7,6.61,(0,3,3),.94), ("V13",0,5.1,6.48,(3,4),.96),
    ("V16",0,6.52,6.94,(4,3,5),.86), ("V16",0,3.62,5.74,(7,9),.58),
    ("V18",0,5.46,4.67,(6,7),.88), ("V20",0,4.13,4.51,(7,),.43),
    ("V21",0,2.52,3.81,(7,9),.53),
]


# In step with SITES in game/streets/avenues_larch.gd.
LARCHES=[(91.02,827.58),(96.85,833.06),(103.34,814.46),(109.17,819.93),(82.27,819.37),(94.59,806.25)]

def tiled(q):
    """The footways of Lenina that are laid with pavers up to the fronts.
    In step with game/streets/avenues_footways.gd."""
    d = (q-(41.03+768.33j))*complex(cos(.8172),sin(.8172))
    return -207.<d.real<376. and 47.<abs(d.imag+133.)<56.

def landscape(tr,way,bm,spots,X0,Z0):
    """Retain the boulevard planting and clear only the immediate doorways."""
    if not _sites:
        return tr
    rng = np.random.default_rng(11516)
    occupied = np.array([complex(a["x"],a["z"]) for a in spots],complex)
    old = tr[:,0]+tr[:,1]*1j
    keep = np.ones(len(old),bool)
    if "L4" in _sites:
        # In front of the school there is a small unwooded lawn with
        # shrubs alongside the path. Don't grow a canopy over the mural.
        q = (old - (299.48+183.14j))*complex(.7485,-.6631)
        keep &= ~((abs(q.real)<13.6)&(abs(q.imag)<10.3))
        keep &= ~(abs(old-(257.84+225.31j))<4.64)
    # Oil museum: the entrance, the pumpjack and the fence face the avenue.
    q = (old - (518.34+175.30j))*complex(cos(-2.3118),sin(-2.3118))
    keep &= ~((abs(q.real)<5.2)&(q.imag>-.6)&(q.imag<11.5))
    keep &= abs(q-(-14.3+5.6j))>3.4
    # The larches at the Lenin monument have their own model.
    for x,z in LARCHES:
        keep &= abs(old-complex(x,z))>.9
    rows = []
    stems = []
    for tag, (house,walls) in _sites.items():
        front = max((w for w in walls if w.kind==0),key=lambda w:w.w)
        house["avenue"].pop("pollards",None)
        for wall in walls:
            q = (old - wall.q) / wall.u
            length = min(3.12,.28*wall.w)
            if wall == front:
                length = {"L2a":5.83,"L4":8.35,"L9":19.6,"L7":5.72,"L16":10.63,"L21":5.1,
                          "V6":4.05,"V8":5.73,"V11a":7.16,"V22":7.5}.get(tag,length)
            # Panoramas of May 2025: open grass before the loggias of 5, only
            # low bushes below the mosaic on the end of 6.
            if tag=="L5" and wall==front:length=11.4
            if tag=="L6" and wall.kind==3:length=17.6
            if tag=="E3" and wall==front:
                keep &= ~((abs(q.real)<33.67)&(q.imag>3.32)&(q.imag<12.83))
            if tag=="E3" and wall.kind==1:
                length=6.47
            if tag=="E5":
                if wall==front:length=10.63
                if wall.kind==3:length=6.97
            if tag=="E5a" and wall==front:
                keep &= ~((q.real>-20.45)&(q.real<18.62)&(q.imag>.0)&(q.imag<19.11))
            if tag=="N22" and wall==front:
                length=11.18
            if tag=="N18" and wall==front:
                length=8.09
            if tag=="N20" and wall.kind==0:
                length=18.41
            if tag=="D14a" and wall==front:
                keep &= ~((q.real>-12.85)&(q.real<21.38)&(q.imag>-9.51)&(q.imag<12.15))
            if tag=="L26court" and wall==front:
                length=5.24
            keep &= ~((abs(q.real)<wall.w*.5+.86)&(q.imag>-.2)&(q.imag<length))

    def plant(tag,wall,x,z,kind,scale,pruned=False):
        nonlocal keep
        q = wall.point(x,z)
        j,i = int(q.imag-Z0),int(q.real-X0)
        if not (1<=i<bm.shape[1]-1 and 1<=j<bm.shape[0]-1):
            return
        if (way[j,i]>.36 and not pruned) or bm[j,i]>.01:
            return
        if np.any(abs(occupied-q)<2.06):
            return
        radius = .72 if kind in (7,9) else 2.25
        if any(abs(q-complex(other[0],other[1]))<radius for other in rows) or any(abs(q-p)<2.25 for p in stems):
            return
        keep &= abs(old-q)>radius+.83
        # A pollard is modelled whole, stem and shoots, by the avenue scripts.
        if pruned:
            stems.append(q)
        else:
            rows.append((q.real,q.imag,kind,scale))
        if pruned:
            _sites[tag][0]["avenue"].setdefault("pollards",[]).append(
                [round(q.real,3),round(q.imag,3),round(scale/.41,3)])

    for tag,side,z,spacing,mix,scale in ROWS:
        if tag not in _sites:
            continue
        wall = max((w for w in _sites[tag][1] if w.kind==side),key=lambda w:w.w)
        count = max(2,round(wall.w/spacing))
        for i in range(count):
            x = ((i+.5)/count-.5)*wall.w
            if any(abs(x-u)<width*.5+1.02 and z<end+.88 for u,width,_,end in
                   (ENTRIES.get(tag,()) if side==0 else ())):
                continue
            if tag=="L2a" and abs(x)<5.2:
                continue
            if tag=="V6" and abs(x)<4.:
                continue
            s = scale*rng.uniform(.897,1.103)
            plant(tag,wall,x+rng.uniform(-.31,.31),z+rng.uniform(-.16,.16),
                  mix[i%len(mix)],s,tag in ("L16","L17","L21"))

    for tag,specimens in (
        ("N22",[(-11.25,4.28,7,.98),(-8.1,4.34,9,.93),(-4.22,5.32,3,.284),
                (-1.6,4.55,7,.82),(3.69,4.13,7,.871),(6.37,5.07,7,.951),
                (8.85,4.14,9,1.14),(12.47,5.78,4,.397)]),
        ("E3",[(-28.5,2.15,7,.72),(-22.13,2.48,7,.52),(-10.49,2.13,9,.48),
               (12.68,2.17,7,.57),(28.78,2.06,3,.57)]),
        ("E5",[(-18.41,7.51,3,.87),(-15.27,13.53,4,.87)]),
        ("L2a",[(sign*2.9,z,9,.262) for sign in (-1,1) for z in np.arange(4.1,10.6,1.23)]),
        ("L4",[(-11.63,9.87,7,.81),(-8.88,20.36,9,.61),(-.67,23.96,9,.56),
               (-2.35,40.5,9,.69),(5.37,41.23,7,.78),(6.67,41.81,9,.82),
               (8.64,12.83,9,.62)]),
        ("L16",[(12.6,6.4,4,.79),(-13.11,7.16,4,.91)]),
        ("V14",[(-1.6,4.73,3,.78),(3.63,6.38,5,.46),(-4.64,8.13,6,.87)]),
        ("V14b",[(-3.,8.18,3,.93),(3.11,4.32,4,.72),(5.16,9.43,7,.99)]),
        ("V6",[(4.9,3.96,2,.75),(-5.28,4.02,2,.73)]),
        ("V22",[(-11.,4.46,2,.68),(-14.,3.91,2,.59),(1.6,4.66,2,.39),
                (-.4,4.2,7,.56),(-1.6,2.11,9,.38),(-10.2,6.08,9,.43)]),
    ):
        if tag not in _sites:
            continue
        wall = max((w for w in _sites[tag][1] if w.kind==0),key=lambda w:w.w)
        for row in specimens:
            plant(tag,wall,*row)
    # Spruces behind the museum fence, placed from one panorama.
    for x,scale in ((-22.5,.72),(-17.7,.8),(-7.7,.66),(-3.6,.52)):
        q = (518.34+175.30j)+complex(x,7.5)*complex(cos(-2.3118),-sin(-2.3118))
        keep &= abs(old-q)>2.4
        rows.append((q.real,q.imag,2,scale))
    if not rows:
        return tr[keep]
    return np.vstack((tr[keep], np.asarray(rows,dtype=tr.dtype)))


def clear_sight(q):
    """Leave observed clear gaps in the automatic roadside tree pass."""
    x,z = q.real,q.imag
    # Gaps aligned to the three recorded approaches. The left edge of
    # the Kosmos staircase and the low grocery door shared a row of
    # automatic roadside birches, absent from the source photographs.
    if -199.0<x<-182. and (953.<z<977.4 or 985.<z<999.6):
        return True
    if -227.<x<-168. and 2856.<z<2898.:
        return True
    if -1098.<x<-1080. and 825.<z<900.:
        return True
    if -1115.<x<-1083. and 1000.<z<1026.:
        return True
    if -1098.<x<-1039. and 1210.<z<1751.:
        if -1079.<x<-1050. and (1266.<z<1336. or 1429.<z<1549.):
            return True
        if -1063.<x<-1039. and 1586.<z<1731.:
            return True
    if -1012.<x<-961. and 1393.<z<1414.:
        return True
    if -198.<x<-72. and 120.<z<239.:
        # Keep the actual courtyard open from the gate to the right of
        # house 5. The rear trees on house 3 remain in a separate row.
        v = (q-(-139.643+151.894j))*complex(.6685,.7437)
        if -21.2<v.real<18.64 and 9.41<v.imag<40.32:return True
        v = (q-(-167.307+177.425j))*complex(.7313,-.6821)
        return abs(v.real)<14.67 and 5.94<v.imag<16.87
    if 1090.<x<1127. and -164.<z<-138.:
        v = (q-(1107.58-156.681j))*complex(.9768,.2143)
        if abs(v.real)<14.67 and .0<v.imag<13.43:return True
    if 1136.<x<1207. and -222.<z<-155.:
        v = (q-(1149.553-189.771j))*complex(.3096,.9509)
        if -18.<v.real<18.9 and 8.6<v.imag<27.9:return True
        v = (q-(1192.019-220.315j))*complex(.9562,-.2926)
        return abs(v.real)<10.3 and 7.86<v.imag<15.13
    if not (172.<x<559. and 110.<z<505.):
        return False
    # Short sections of the same angled building line. Existing trees
    # and the hand-planted row on the pavement are retained.
    if 536.<x<559. and 110.<z<134.:
        v = (q-(547.19+122.03j)) * complex(-.6869,-.7268)
        return abs(v.real)<11.1 and abs(v.imag)<2.57
    if 304.<x<331. and 184.<z<213.:
        v = (q-(318.89+198.6j)) * complex(.6631,.7485)
        return abs(v.real)<10.65 and abs(v.imag)<6.31
    if 364.<x<420. and 266.<z<322.:
        v = (q-(398.33+296.47j)) * complex(-.681,-.732)
        return abs(v.real)<22.57 and 0.<v.imag<17.54
    if 328.<x<375. and 312.<z<371.:
        v = (q-(368.08+342.84j)) * complex(-.062,-.998)
        return abs(v.real)<18.26 and 1.<v.imag<29.91
    if 211.<x<242. and 432.<z<465.:
        v = (q-(225.94+448.64j)) * complex(-.673,-.7396)
        return abs(v.real)<16.84 and abs(v.imag)<2.318
    if 172.<x<201. and 476.<z<505.:
        v = (q-(186.60+490.68j)) * complex(-.6744,-.7383)
        return abs(v.real)<14.67 and abs(v.imag)<2.63
    return False
