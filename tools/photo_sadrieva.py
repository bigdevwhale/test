"""Entrances on Sadrieva and adjacent streets, registered to the courtyard plans."""
from math import atan2, pi
from streetscape import DESIGNED, pairs, outline
import numpy as np

# ID, address, floors, roof, wall seen from the reference, entry offsets
# in metres along each wall. Winding follows streetscape.outline.
SITES = {
    28995058: ("SD23", 5, "694948", 1, {1: [-25.09, 32.36]}),
    28995060: ("LM23", 5, "694346", 3, {1: [-32.54, -9.95, 1.07, 12.06, 34.67]}),
    254907657: ("BE3", 3, "315590", 1, {1: [-8.02, 0.17]}),
    254907506: ("BE47", 5, "514950", 0, {2: [-2.4], 3: [-5.52, 9.36]}),
    28966416: ("KP14", 5, "b2b6b4", 1, {3: [-26.13, -6.4, 8.11, 26.09]}),
    88291472: ("SD27", 5, "865555", 4, {1: [1.55], 2: [-9.03, 10.69]}),
    28999312: ("SD56", 5, "79726a", 2, {1: [-37.27, -22.31, -9.1, 5.05, 20.35, 35.31]}),
    28999313: ("SD58", 5, "988f87", 3, {1: [-8.82, 11.11]}),
    28995116: ("GR19", 2, "4b814a", 0, {3: [0.17]}),
    28995114: ("SD37", 5, "687170", 11, {1: [-63.8, -53.37, -30.14, -19.7, 2.35, 15.7, 34.85, 47.62, 59.24], 2: [-14.73, 3.83], 7: [-13.55, 6.76], 8: [5.65]}),
    303759246: ("LM24", 2, "2a5494", 1, {3: [2.19]}),
    28995113: ("LM30a", 2, "488eca", 3, {3: [-10.9, 9.36]}),
    28995112: ("LM36", 3, "746d67", 3, {1: [-28.22, -6.79, 5.38, 23.37]}),
    28995686: ("LM44", 5, "686365", 0, {1: [-24.03, -6.65, 7.85, 26.52]}),
    28995685: ("LM42", 5, "595d59", 1, {3: [-24.8, -7.5, 7.2, 24.5]}),
    28995687: ("LM46", 5, "6f6b6d", 3, {1: [-25.51, -8.93, 6.73, 24.58]}),
    28995688: ("LM48", 5, "625f64", 1, {3: [-27.53, -9.68, 4.81, 23.83]}),
    28994911: ("SD7a", 3, "56595c", 3, {1: [-18.25, 1.53, 20.04]}),
    28994922: ("SD11", 2, "3b739a", 2, {3: [1.74]}),
    28994875: ("SD9a", 5, "625d5b", 3, {1: [-37.22, -20.39, -5.88, 9.21, 23.13, 39.38]}),
    28995064: ("SD25", 5, "5a5857", 2, {3: [-8.37, 8.44]}),
    28999293: ("GR13", 5, "706363", 2, {3: [-7.6, 9.8]}),
    28999294: ("GR15", 5, "878587", 1, {3: [-4.71, 11.51]}),
    28999295: ("SD50", 2, "87a3a6", 5, {1: [-2.32, 10.1]}),
    28999288: ("SD48", 2, "96a9b5", 1, {3: [-9.03, 7.8]}),
    28999287: ("SD44", 2, "93a9af", 3, {1: [-5.88, 7.47]}),
    28999286: ("SD42", 2, "8fa8af", 1, {3: [-9.03, 7.22]}),
    28999300: ("SD38", 2, "44858a", 1, {5: [-10.28, -1.58]}),
    28998597: ("SD34", 2, "86a9ae", 3, {1: [-7.61, 5.16]}),
    28998598: ("SD36", 2, "22a6b6", 3, {5: [-6.34, 8.76]}),
    28998596: ("SD32", 2, "899493", 1, {3: [-5.92, 7.43]}),
    28998594: ("SD30", 2, "91a8ae", 3, {1: [-10.56, 4.53]}),
    28998595: ("SD28", 2, "7c9a9d", 3, {3: [-4.72, 10.95]}),
    28998593: ("SD26", 2, "7a9fac", 3, {1: [-10.19, 5.48]}),
    28998592: ("SD24", 5, "6c6661", 1, {3: [-23.94, -7.13, 7.36, 25.33]}),
    28998599: ("LM17", 5, "625d5b", 3, {1: [-39.23, -25.3, -10.79, 3.14, 17.65, 31.59]}),
    -200313: ("PS10", 2, "7f8186", 3, {3: [-0.07]}),
    1434661905: ("PS5", 2, "335bb6", 0, {1: [0.37]}),
    -300605: ("PS6", 2, "335bb6", 3, {1: [0.1]}),
    1081705479: ("SV6", 5, "98382f", 3, {3: [-3.58, 6.87]}),
    31135279: ("SV8", 5, "6c6d71", 3, {3: [-38.33, -18.57, 6.4, 27.32, 49.96]}),
    632061260: ("SV8b", 3, "5f423d", 3, {3: [-23.63, -13.17, 6.01, 15.28]}),
    31149728: ("SV10", 5, "69686b", 3, {3: [-43.24, -28.13, -14.78, 3.82, 17.18, 35.16, 49.13, 62.04]}),
    31173728: ("MR1", 2, "3f86d0", 1, {3: [-7.99, 6.12]}),
    31173727: ("MR3", 2, "3f86d0", 3, {1: [-7.7, 5.27]}),
    31173732: ("MR7", 2, "4a86c8", 3, {1: [-15.42, 0.06, 17.13]}),
    31173730: ("MR2", 2, "3f86d0", 3, {1: [-8.2, 6.47]}),
    31173725: ("MR8", 3, "a8323c", 1, {3: [-18.54, -0.22, 13.89]}),
    28999315: ("SD52", 5, "686166", 1, {3: [-39.9, -22.6, -7.8, 7, 21.4, 38.5]}),
    28999314: ("SD54", 5, "766d69", 3, {3: [-36.2, -21.6, -7, 7.5, 22.1, 36.7]}),
    28999311: ("SD56a", 5, "6a6365", 2, {1: [-36, -21.6, -7.1, 7.3, 21.8, 36.5]}),
    303761565: ("SD51a", 3, "437e6b", 7, {7: [.0]}),
    28995270: ("SD51", 3, "375c9f", 7, {7: [-11.4, 14.13]}),
    28999303: ("SD60", 5, "6c7477", 3, {1: [-38.37, -22.6, -8.91, 6.4, 20.55, 37.12]}),
    28999318: ("SD58a", 2, "853734", 1, {1: [.0]}),
    154976117: ("SD24a", 1, "7c3434", 2, {2: [.0]}),
    28995067: ("SD21", 2, "7d4f38", 3, {3: [.0]}),
    244427752: ("SD44a", 1, "878689", 3, {3: [-.66]}),
    632061265: ("GR14", 1, "8a3a45", 2, {2: [-2.1]}),
}

# On the second volume to the east only the roof and the outline agree.
# Do not display a second entrance under the address of the west school.
ANNEX = {28995269: ("SDwing", 3, "486977", 3, {3: [.0]})}

# These two are in the high-resolution map, handled by revise_core.
CORE = {
    88734662: ("DB4", 5, "535253", 1, {3: [-14.66, 1.13]}),
    28937833: ("KR3", 5, "899694", 1, {1: [-6.57]}),
}

STREETS = {
    "DB": "улица Добролюбова", "KR": "Краснокамская улица",
    "SD": "улица Садриева", "GR": "улица Грибоедова", "LM": "улица Лермонтова",
    "KP": "улица Крупской", "BE": "улица Белинского", "PS": "Подстанция 15 улица",
    "SV": "Садовая улица", "MR": "улица Мира",
}

VIEWS = {
    "SD7a": 9.23, "SD26": 8., "SD30": 8., "SD34": 7., "SD36": 8.,
    "SD38": 9., "SD42": 9., "SD44": 9., "SD48": 9., "SD50": 9.,
    "SD21": 12., "SD24a": 12., "SD44a": 15., "SD58a": 23., "SD60": 9.,
    "LM36": 10., "LM48": 10., "GR14": 11., "KR3": 9.,
    "MR1": 13., "MR2": 14., "MR3": 12., "BE3": 9.,
}
_PUBLIC = {
    "SD21": "Аптека «Вита»", "SD24a": "Кедр", "SD44a": "Красное & Белое",
    "SD58a": "Изобилие", "GR14": "Лавка фермера",
}
_NAMES = {"SD7a": "Аптека «Доктор Пилюлькин»", "SD60": "Салям", "KR3": "Зоомаркет"}
_structures = {}

# The twin blue roofs have different lengths and perpendicular ridge lines.
_UPDATES = {
    244427752: [-709.97, 1515.45, 17.9, 12.12, 1.5361],
    28999303: [-626.05, 1868.60, 97.74, 13.31, .9328],
    28999318: [-714.22, 1781.64, 18.59, 12.02, -2.13],
    154976117: [-723.03, 1226.29, 12.41, 5.12, -.036],
    28995067: [-681.06, 1190.16, 13.01, 8.19, -1.6132],
    -300605: [3600.65, 1836.43, 23.72, 13.34, 2.117],
    1434661905: [3577.91, 1826.63, 16.27, 10.8, -2.5817],
}


# The projecting diagonal window bays next to the intersections are part of
# the walls themselves. Only the corner cut changes the collider. The two
# adjacent uncut walls retain their measured doorway axes.
_BAYS = {"SD36": (3, 3.18), "SD38": (2, 3.27), "SD50": (5, 3.32)}


def revise_core(houses):
    DESIGNED.update(CORE)
    _encode(houses, CORE)


def revise(buildings, footprints=None):
    _structures.clear()
    _encode(buildings, SITES | ANNEX, footprints)


def _encode(buildings, sites, footprints=None):
    for i, b in enumerate(buildings):
        key = b["id"]
        spec = sites.get(key)
        if not spec:
            continue
        tag, lv, roof, front, stairs = spec
        number = tag[2:].replace("a", "А").replace("b", "Б")
        b.update(lv=lv, roof=roof, kind="flat", number=number, street=STREETS[tag[:2]])
        if key in ANNEX:
            b.pop("number", None)
            b.update(kind="public")
        if tag in ("SD51", "SD51a"):
            b.update(kind="public")
        if tag in _PUBLIC:
            b.update(kind="public", name=_PUBLIC[tag])
        elif tag in _NAMES:
            b["name"] = _NAMES[tag]
        if key in _UPDATES:
            b.update(rect=list(_UPDATES[key]), poly=[])
        vertices = outline(b)
        u = vertices[(front + 1) % len(vertices)] - vertices[front]
        corner = -1
        if tag in _BAYS and len(vertices) == 6:
            corner, cut = _BAYS[tag]
            p = vertices[corner]
            a = vertices[corner-1] - p
            c = vertices[(corner+1) % len(vertices)] - p
            vertices[corner:corner+1] = [p + cut*a/abs(a), p + cut*c/abs(c)]
            stairs = {k + int(k >= corner): v for k, v in stairs.items()}
            b["poly"] = [[round(x, 4), round(z, 4)] for x, z in pairs(vertices)]
        elif tag in _BAYS:
            corner = _BAYS[tag][0]
            stairs = {k + int(k >= corner): v for k, v in stairs.items()}
            if front >= corner:
                u = vertices[(front + 2) % len(vertices)] - vertices[front + 1]
        if footprints is not None and (key in _UPDATES or corner >= 0):
            footprints[i] = pairs(vertices)
        walls = []
        for edge, (a, c) in enumerate(zip(vertices, vertices[1:] + vertices[:1])):
            r = (c - a) / u
            side = round(atan2(r.imag, r.real) / (.5 * pi)) % 4
            walls.append([round(a.real, 4), round(a.imag, 4), side, stairs.get(edge, [])])
        b["scourts"] = dict(tag=tag, walls=walls, corner=corner)
        x, z, _, _, a = b["rect"]
        b.update(bel="sc", bel_frame=[x, z, a])
        if tag=="SD37":
            b["scourts"]["sections"] = _step_sections(vertices, walls)
        if key in SITES or key in ANNEX:
            _structures[tag] = b


# Four changes of sill level along the 150 m leg, plus the northern wing.
# Coordinates are measured along the actual long wall, so roof edges stay
# perpendicular to the entrance line instead of walking across windows.
_TERRACES = [(1400., 1444.5, 41.7), (1444.5, 1472., 43.35),
             (1472., 1516., 45.2), (1516., 1550., 47.15),
             (1550., 1583., 49.05), (1583., 1635., 50.95)]
_ALONG = complex(.037387, .999301)
_ORIGIN = complex(-657., 1516.)


def _step_sections(p, walls):
    import shapely as sh
    outline_shape = sh.Polygon(pairs(p))
    result = []
    for lo, hi, y in _TERRACES:
        corners = [_ORIGIN + _ALONG * (a-1516.+1j*d)
                   for a,d in ((lo,-91.), (hi,-91.), (hi,91.), (lo,91.))]
        section = outline_shape.intersection(sh.Polygon(pairs(corners)))
        points = [complex(*v) for v in sh.orient_polygons(section, exterior_cw=True).exterior.coords[:-1]]
        body = []
        for a,b in zip(points,points[1:]+points[:1]):
            u = (b-a)/abs(b-a)
            mid = (a+b)*.5
            ids, stairs = -1, []
            side = round(atan2((u/_ALONG).imag, (u/_ALONG).real)/(.5*pi))%4
            for i,(c,d) in enumerate(zip(p,p[1:]+p[:1])):
                v = (d-c)/abs(d-c)
                loc = (mid-c)/v
                if abs(v-u)>.001 or abs(loc.imag)>.003 or not -.001<loc.real<abs(d-c)+.001:
                    continue
                ids = i
                side = walls[i][2]
                for x in walls[i][3]:
                    offset = ((c+d)*.5 + x*v - mid)/u
                    if abs(offset.real)<abs(b-a)*.5:
                        stairs.append(round(offset.real, 3))
                break
            body.append([round(a.real,4),round(a.imag,4),side,stairs,ids])
        result.append(dict(walls=body,y=y))
    return result


def foundations(terrain, X, Z, DX, buildings):
    import shapely as sh
    import numpy as np
    _entry_levels(terrain, X, Z, DX)
    # The source raster flattened the entire 200 x 67 m bounding rectangle,
    # including the court and parking lanes. Rebuild the slope in this area
    # and blend the real L-shaped footprint into it, with level door landings.
    house = next((b for b in buildings if b["id"]==28995114 and "scourts" in b),None)
    if not house:
        return
    i,j = int((-706-X)/DX), int((1380-Z)/DX)
    if min(i,j)<0:
        return
    patch = terrain[j:j+int(282./DX), i:i+int(142./DX)]
    if not patch.size:
        return
    z,x = np.ogrid[j:j+patch.shape[0], i:i+patch.shape[1]]
    x,z = X+x*DX, Z+z*DX
    at = (x+657.)*_ALONG.real+(z-1516.)*_ALONG.imag+1516.
    cross = (x+657.)*_ALONG.imag-(z-1516.)*_ALONG.real
    def smooth(q):
        a = np.clip(q,0.,1.)
        return a*a*(3.-2.*a)
    # The southern edge returns to the parking terrace at Griboedova 19.
    base = np.interp(at, [1395.,1416.,1440.,1468.,1500.,1536.,1570.,1600.,1639.],
                     [39.34,40.21,41.68,43.32,45.18,47.41,49.19,50.65,52.92])
    base -= np.clip(cross,-34.,58.)*.042
    envelope = smooth((at-1401.)/14.)*smooth((1635.-at)/18.)
    envelope *= smooth((cross+29.)/14.)*smooth((67.-cross)/17.)
    # Keep neighbouring level foundations and the existing street.
    taper = 1.-smooth((1462.-at)/11.)*smooth((-cross-2.)/11.)
    # Other structures use their own level footings, notably Lermontova 24.
    # Preserve the raster nodes used by their walls and entrance landings.
    pts = sh.points(np.broadcast_to(x,patch.shape), np.broadcast_to(z,patch.shape))
    for other in buildings:
        if other["id"] in (28995112, 28995187, 298155963, 303759246):
            foot = sh.Polygon(pairs(outline(other)))
            taper *= smooth((sh.distance(pts,foot)-3.4)/6.4)
    envelope *= taper
    patch += (base-patch)*envelope
    distance = sh.distance(pts, sh.Polygon(house["poly"]))
    level = np.full(at.shape,_TERRACES[0][2],np.float64)
    for prev,group in zip(_TERRACES,_TERRACES[1:]):
        level += (group[2]-prev[2])*smooth((at-group[0]+5.1)/10.2)
    amount = smooth((14.-distance)/10.2) * taper
    patch += (level-patch)*amount


# The outward normal of each face is local +Z, as in the model. The same
# frame drives the surface polygons, the elevation adjustment and planting.
def _fronts():
    for tag, b in _structures.items():
        edges = b["scourts"]["walls"]
        sides = [(abs(q-p), p, q) for a,c in zip(edges,edges[1:]+edges[:1])
                 if a[2] == 0 for p,q in [(complex(*a[:2]),complex(*c[:2]))]]
        w, p, q = max(sides, key=lambda elem: elem[0])
        yield tag, b, (p+q)*.5, (q-p)/w, w


# Store entrances face older streets whose levels differ from the new
# courtyard plans. This is needed at the bottom of both Lermontova flights.
_LANDINGS = {
    # local centre, half width, depth in front of wall
    "SD7a": [(7.35, 3.2, 2.92)], "SD21": [(0., 4.1, 4.8)],
    "SD24a": [(0., 3.3, 4.25)], "SD44a": [(-.86, 7.65, 3.65)],
    "SD58a": [(.0, 7.71, 4.3)], "GR14": [(-2.1, 3.29, 4.26)],
    "SD60": [(43.83, 6.37, 4.6)], "SD51a": [(0., 6.34, 5.615)],
    "SD51": [(-11.4, 3.89, 5.471), (14.13, 3.816, 5.383)],
    "SDwing": [(0., 4.25, 5.1)], "LM48": [(-13.14, 4.75, 4.136), (28.16, 5.09, 4.21)],
}


def _entry_levels(terrain, X, Z, DX):
    for tag, b, centre, u, width in _fronts():
        for station, span, depth in _LANDINGS.get(tag, ()):
            point = centre+u*(station+1j*.5*depth)
            i, j = int((point.real-X)/DX), int((point.imag-Z)/DX)
            rad = int((span+depth+16.)/DX)+2
            left, top = max(i-rad,0), max(j-rad,0)
            if i+rad<=0 or j+rad<=0:
                continue
            patch = terrain[top:j+rad+1,left:i+rad+1]
            if not patch.size:
                continue
            yy,xx = np.ogrid[top:top+patch.shape[0], left:left+patch.shape[1]]
            local = (X+DX*xx+1j*(Z+DX*yy)-point)/u
            d = np.hypot(np.maximum(abs(local.real)-span, 0.),
                         np.maximum(abs(local.imag)-.5*depth-1., 0.))
            ease = np.clip(1.-d/(12.67 if tag in ("SDwing","LM48") else 6.213), 0., 1.)
            patch += (float(b["y"])-patch)*ease*ease*(3.-2.*ease)


def access(forecourts, footpaths, loading):
    for tag, _, centre, u, width in _fronts():
        def coords(seq):
            return pairs([centre+u*complex(x,z) for x,z in seq])

        def rect(x0,x1,z0,z1,group=forecourts):
            group.append(coords([(x0,z0), (x1,z0), (x1,z1), (x0,z1)]))

        def path(seq,w):
            footpaths.append((coords(seq),w))

        h = width*.5
        if tag == "SD7a":
            rect(-h,h,0.,1.66)
            rect(-.42,10.36,.0,5.75)
            path([(-h-1.,3.937),(h+1.,4.016)],2.286)
        elif tag in ("SD42","SD44","SD48","SD50","SD38"):
            # Narrow service apron, planted strip, then the continuous walk.
            rect(-h,h,.0,.978)
            path([(-h-2.7,6.11),(h+2.7,6.19)],2.082)
        elif tag=="SD21":
            rect(-h-.871,h+.554,.0,1.048)
            rect(-1.789,1.727,.0,8.52)
            rect(-8.087,8.175,6.879,11.9,loading)
            path([(-7.71,6.016),(7.79,6.112)],2.04)
            path([(-7.751,-5.56),(-7.64,.0),(-7.461,6.04)],1.463)
        elif tag=="SD24a":
            rect(-h-1.11,h+1.11,.0,1.148)
            rect(-1.773,1.954,1.1,6.487)
            rect(-6.263,7.77,6.062,12.84,loading)
            rect(4.187,8.912,-15.53,7.21,loading)
            path([(-7.4,5.283),(7.612,5.432)],1.76)
        elif tag=="SD44a":
            rect(-h,h,.0,2.127)
            rect(-1.852,.961,.0,6.6)
            rect(-h+.212,h-.415,2.492,8.624,loading)
        elif tag=="SD58a":
            rect(-h-.167,h+.277,.0,3.717)
            rect(-3.597,3.531,.0,7.79)
            # Paving wraps the two planters below the brick and green gable.
            rect(-11.212,13.061,4.427,15.119,loading)
            rect(-14.153,-9.957,-13.233,14.31,loading)
            rect(-12.931,-8.501,11.19,30.526,loading)
            path([(.052,3.11),(-.126,12.67),(-.838,19.92),(-5.4,29.638)],2.242)
        elif tag=="GR14":
            rect(-h-.524,h+.563,.0,4.103)
            path([(-4.382,2.11),(-2.425,4.228),(-2.926,9.21)],2.75)
            path([(-6.023,6.99),(6.843,7.781)],2.175)
        elif tag=="SD60":
            rect(h-11.426,h+1.22,.0,6.01)
            path([(-h-2.82,5.867),(h+4.363,5.621)],2.514)
            path([(h+1.643,-14.279),(h+1.668,5.813)],2.638)
        elif tag=="LM48":
            rect(-h,h,.0,4.928)
            rect(20.41,h,3.74,7.94)
            path([(-h-.853,5.4),(h-1.43,5.781)],2.494)
            path([(-13.164,3.343),(-17.632,11.243),(-24.63,15.627)],2.471)
        elif tag=="SD51a":
            rect(-h,h,.0,10.348)
            rect(-3.19,3.2,8.09,22.64)
            path([(-25.918,19.833),(25.418,19.773)],2.348)
            path([(-20.374,-17.083),(-20.348,4.32),(-11.97,4.42)],2.718)
            path([(15.426,3.881),(20.711,3.763),(20.47,-13.807),(22.783,-35.939)],2.814)
        elif tag=="SD51":
            rect(-h,h,.0,1.87)
            for x in [-11.4,14.13]:
                rect(x-2.01,x+2.09,.0,16.477)
            path([(-h-1.917,13.132),(-22.173,16.397),(h+6.812,16.757)],2.323)
            path([(-h+.261,5.199),(h-.323,5.201)],1.868)
        elif tag=="SDwing":
            rect(-h,h,.0,6.311)
            path([(-10.231,3.774),(-1.72,5.758),(1.392,10.227),(.726,32.061)],2.188)


def outer_trees(trees, road, walk, X, Z, PIXEL, sample):
    # The city and highway passes both use landscape vegetation. Remove
    # only the generated stems facing doors before placing measured rows.
    rng = np.random.default_rng(19730712)
    points = trees[:,0]+1j*trees[:,2]
    keep = np.ones(len(points),bool)
    additions = []
    for tag, _, centre, u, width in _fronts():
        low = tag in ("SD38","SD42","SD44","SD48","SD50")
        school = tag in ("SD51","SD51a")
        if not (low or school or tag in _LANDINGS):
            continue
        d = (points-centre)/u
        near = (d.imag>-.8)&(abs(d.real)<.5*width+1.)
        if low:
            keep &= ~(near & (d.imag<7.01))
        if school:
            keep &= ~(near & (d.imag<16.2))
        for x,r,z in _LANDINGS.get(tag,()):
            keep &= ~(near & (abs(d.real-x)<r+1.473) & (d.imag<z+5.23))
        if tag in ("SD58a","SD24a","SD21"):
            keep &= ~(near & (d.imag<13.54))
        if low:
            n = max(3,round(width/5.23))
            for j in range(n):
                x = ((j+.56)/n-.5)*(width-.617) + rng.uniform(-.255,.373)
                p = centre + u*complex(x,rng.uniform(3.018,3.754))
                additions.append((p,0 if j%4 else 3,rng.uniform(.411,.558)))
        if school:
            # Beyond the railing, the crowns frame the pedestrian gate.
            for x in np.arange(-width*.5+1.23,width*.5,5.321):
                if any(abs(x-v)<3.42 for v,_,_ in _LANDINGS[tag]):
                    continue
                z = 13.161 if tag=="SD51a" else 9.141
                p = centre + u*complex(x,z+rng.uniform(-.236,.324))
                additions.append((p,3 if tag=="SD51" else 4,rng.uniform(.689,.967)))
            if tag=="SD51a":
                for x in [-14.134,-9.671,-6.719,6.921,12.322,16.018]:
                    additions.append((centre+u*complex(x,11.632),2,.363))
    rows = []
    for proposed,k,s in additions:
        offsets = (0., .41, -.43, .71, -.78, 1.1, -1.13) if k != 2 else (0., .411, -.441)
        for move in offsets:
            p = proposed+move
            i,j = int((p.real-X)/PIXEL),int((p.imag-Z)/PIXEL)
            if i<0 or j<0 or j>=road.shape[0] or i>=road.shape[1]:
                continue
            if road[j,i]>76 or walk[j,i]>96:
                continue
            if np.any(keep & (np.abs(points-p)<2.732)):
                continue
            if any(abs(p-complex(v[0],v[2]))<2.136 for v in rows):
                continue
            rows.append((p.real,0.,p.imag,k,s,rng.uniform(0.,2.*pi)))
            break
    if not rows:
        return trees[keep]
    out = np.asarray(rows,dtype="<f4")
    out[:,1] = sample(out[:,0],out[:,2])-.107
    return np.vstack((trees[keep],out))


# Sidewalk or court, point on facade. Sight lines were checked against
# the street widths, building footprints, parked cars, lamps and fences.
# On 15 Podstantsiya 10 there is only a short walk beside the drive.
CAMERA = {
    28995058: (-691.94+1261.61j, -676.41+1267.12j),  # SD23
    28995060: (-583.26+1397.14j, -588.98+1381.44j),  # LM23
    254907657: (-583.22+2456.01j, -586.27+2438.66j),  # BE3
    254907506: (-25.71+3171.39j, -19.47+3175.97j),  # BE47
    28966416: (-92.44+971.39j, -112.28+979.92j),  # KP14
    88291472: (-689.76+1352.76j, -674.09+1363.42j),  # SD27
    28999312: (-755.52+1757.66j, -740.69+1811.78j),  # SD56
    28999313: (-647.90+1796.07j, -676.41+1802.55j),  # SD58
    28995116: (-692.74+1642.23j, -668.86+1649.99j),  # GR19
    28995114: (-683.85+1549.22j, -669.35+1540.17j),  # SD37
    303759246: (-687.88+1422.08j, -675.83+1427.81j),  # LM24
    28995113: (-568.95+1431.10j, -568.59+1441.91j),  # LM30a
    28995112: (-554.36+1396.00j, -565.77+1420.25j),  # LM36
    28995686: (-272.54+1479.73j, -280.41+1485.54j),  # LM44
    28995685: (-404.60+1426.90j, -373.40+1437.70j),  # LM42
    28995687: (-232.06+1511.92j, -249.58+1461.39j),  # LM46
    28995688: (-218.35+1385.45j, -209.61+1426.03j),  # LM48
    28994911: (-701.97+986.27j, -694.78+991.68j),  # SD7a
    28994922: (-712.06+1052.17j, -685.69+1035.72j),  # SD11
    28994875: (-609.75+986.63j, -623.30+984.05j),  # SD9a
    28995064: (-633.50+1331.80j, -628.11+1327.10j),  # SD25
    28999293: (-773.96+1684.01j, -785.31+1648.76j),  # GR13
    28999294: (-739.87+1665.92j, -738.84+1658.99j),  # GR15
    28999295: (-692.79+1642.12j, -707.68+1642.98j),  # SD50
    28999288: (-694.51+1579.65j, -709.42+1590.16j),  # SD48
    28999287: (-683.96+1547.60j, -710.00+1542.68j),  # SD44
    28999286: (-685.91+1482.32j, -711.16+1490.41j),  # SD42
    28999300: (-687.76+1447.20j, -713.48+1439.37j),  # SD38
    28998597: (-690.00+1323.26j, -714.06+1330.95j),  # SD34
    28998598: (-689.44+1379.80j, -714.64+1373.32j),  # SD36
    28998596: (-723.88+1324.68j, -735.68+1316.88j),  # SD32
    28998594: (-691.90+1292.88j, -715.80+1293.26j),  # SD30
    28998595: (-724.85+1284.18j, -737.11+1275.17j),  # SD28
    28998593: (-691.61+1263.58j, -716.38+1253.22j),  # SD26
    28998592: (-746.01+1223.84j, -745.77+1212.00j),  # SD24
    28998599: (-791.60+1354.36j, -786.15+1349.71j),  # LM17
    -200313: (3488.60+1921.04j, 3482.25+1931.06j),  # PS10
    1434661905: (3592.21+1832.38j, 3584.80+1830.95j),  # PS5
    -300605: (3582.70+1820.08j, 3594.95+1832.97j),  # PS6
    1081705479: (-1255.87+1560.67j, -1245.21+1555.35j),  # SV6
    31135279: (-1266.02+1630.51j, -1243.93+1630.18j),  # SV8
    632061260: (-1249.95+1619.26j, -1279.96+1616.29j),  # SV8b
    31149728: (-1248.03+1774.61j, -1234.76+1778.76j),  # SV10
    31173728: (97.66+3770.41j, 75.95+3768.35j),  # MR1
    31173727: (123.63+3644.17j, 103.74+3643.02j),  # MR3
    31173732: (110.88+3705.68j, 89.23+3706.30j),  # MR7
    31173730: (98.42+3763.95j, 125.15+3779.35j),  # MR2
    31173725: (110.76+3705.06j, 140.23+3712.08j),  # MR8
    28999315: (-742.63+1685.60j, -742.23+1699.11j),  # SD52
    28999314: (-738.89+1758.00j, -738.00+1749.86j),  # SD54
    28999311: (-774.77+1829.37j, -776.85+1836.22j),  # SD56a
    303761565: (-615.33+1832.85j, -600.00+1821.93j),  # SD51a
    28995270: (-659.04+1781.80j, -643.63+1770.99j),  # SD51
    28999303: (-630.00+1820.59j, -647.23+1829.40j),  # SD60
    28999318: (-702.09+1751.81j, -710.32+1780.65j),  # SD58a
    154976117: (-693.93+1229.62j, -718.38+1225.98j),  # SD24a
    28995067: (-691.61+1187.78j, -683.37+1188.73j),  # SD21
    244427752: (-685.78+1511.77j, -711.16+1517.66j),  # SD44a
    632061265: (-679.72+1672.79j, -670.48+1686.35j),  # GR14
    88734662: (1223.35+433.93j, 1215.77+425.01j),  # DB4
    28937833: (391.26+730.00j, 405.61+709.01j),  # KR3
}
