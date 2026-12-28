"""Street survey from Osipenko to the western end of Gorkogo.

The short axis of this survey starts at the old street alignment. s goes
southwest along Gorkogo, d towards the forest. Coordinates are metres.
Only observations, footprint measurements and approximate dimensions are
baked into the game. Map photos are external references, see the field notes
in docs/gorky_street.md.
"""
from math import cos, sin, radians, atan2, pi
import numpy as np
from streetscape import pairs, outline
from photo_avenues import Wall
import gorky_carriageway


ORIGIN = -184 + 8j
ANGLE = radians(132.7)
ALONG = complex(cos(ANGLE), sin(ANGLE))


def point(s, d):
    return ORIGIN + ALONG * complex(s, d)


def pair(p):
    return [round(p.real, 3), round(p.imag, 3)]


# The standard footprints on this block had almost identical 15 x 12 m
# dimensions, including the sheds. Roof edges were measured independently
# on both sides of the street. Roof parallax is corrected towards the road.
# key, centre, frontage, depth, base level, floors, roof colour
HOMES = {
    31132553: ("G2",    5.84,  8.44, 13.42, 11.46, 3.40, 2, "543c37"),
    31132552: ("G4",   35.41,  7.59, 12.26,  9.12, 4.07, 1, "278899"),
    31132557: ("G2a",  32.87, 23.91,  8.68,  7.36, 3.61, 1, "477aa8"),
    31132551: ("G6",   58.74,  8.38, 11.54,  9.74, 4.58, 1, "986045"),
    31132550: ("G8",   89.27,  8.72, 13.85,  8.36, 5.39, 1, "8c5a58"),
    31132549: ("G10", 120.74,  8.32,  9.49,  8.57, 5.93, 1, "867867"),
    31132548: ("G12", 145.74,  8.55,  9.37,  8.39, 6.46, 1, "827669"),
    31132546: ("G12a",145.45, 24.63,  7.73,  7.04, 5.84, 1, "9e9286"),
    31132547: ("G14", 164.63,  8.84, 10.26,  8.93, 6.98, 1, "7a7165"),
    31132533: ("G16", 204.13, 12.68, 15.32, 12.84, 7.24, 1, "354d4f"),
    31132532: ("G18", 228.22, 10.45, 10.47,  9.54, 7.52, 1, "b6b9b7"),
    31132531: ("G20", 258.37, 10.59, 11.06,  8.16, 7.73, 1, "625850"),
    31132530: ("G22", 289.68, 10.22, 10.21,  8.97, 8.04, 1, "abb5ba"),
    31132529: ("G24", 319.71, 13.42, 11.85,  9.72, 8.91, 1, "9a4943"),
    31132555: ("C1",    6.53, 50.96, 13.28, 10.73, 2.82, 2, "983438"),
    31132556: ("C3",   34.67, 45.94, 10.54, 10.12, 3.21, 1, "919092"),
    31132558: ("C5",   57.18, 43.59, 11.85, 10.32, 3.76, 1, "b9c3c4"),
    31132559: ("C7",   92.15, 40.94, 12.91, 10.87, 4.67, 2, "ac4a36"),
    31132560: ("C9",  119.66, 46.57, 12.45, 10.12, 4.89, 1, "5e4039"),
    31132561: ("C11", 146.28, 45.34, 14.13, 11.27, 5.34, 2, "395661"),
    31132545: ("C13", 171.98, 51.74,  8.94,  7.27, 6.17, 1, "816457"),
    31132535: ("C15", 201.59, 50.23, 12.78,  9.78, 6.65, 1, "a79c86"),
    31132536: ("C17", 224.92, 48.48, 13.57, 10.12, 6.73, 1, "64564e"),
    31132537: ("C21", 290.44, 52.32, 11.16, 10.04, 7.13, 1, "70524e"),
    31132538: ("C23", 316.32, 52.21, 13.23, 10.53, 8.26, 1, "754e42"),
    31132564: ("C2",    1.52, 74.41, 11.62, 10.75, 2.84, 1, "2056ae"),
    31132540: ("C10", 244.86, 82.24, 13.62, 11.51, 5.87, 2, "5b4942"),
    771857408: ("North",282.04,83.37, 12.98, 11.46, 5.75, 2, "664550"),
    31132541: ("C14", 318.25, 82.92, 13.76, 11.06, 8.15, 2, "a94437"),
}


# Street edges and side boundaries of the private gardens. A drive and a
# separate pedestrian gate are recorded even where the facade is hidden.
# s0, s1, d at roadside, d at rear, gate centre, drive centre, fence
PLOTS = {
    "G2":  (-12.53, 18.24, -.43, 31.6, 10.5, 15.11, "amber"),
    "G4":  (18.24, 46.09, -.61, 31.6,  29.7, 23.94, "cyan"),
    "G6":  (50.28, 74.52, -.87, 31.6,  66.3, 70.34, "umber"),
    "G8":  (74.52,104.74,-1.23, 31.6,  78.9,100.16, "mesh"),
    "G10": (104.74,130.9,-1.31, 31.6, 111.5,107.81, "pine"),
    "G12": (130.9,154.84,-1.07, 31.6, 148.8,151.89, "green"),
    "G14": (154.84,176.8, -.93, 31.6, 165.2,158.37, "sage"),
    "G16": (188.2,215.28, -.81, 31.6, 206.8,211.45, "moss"),
    "G18": (215.28,241.6, -.67, 31.6, 231.7,237.12, "mesh"),
    "G20": (241.6,274.39, -.54, 31.6, 251.9,247.31, "lead"),
    "G22": (274.39,303.7, -.24, 31.6, 283.8,276.1, "mint"),
    "G24": (303.7,332.18, -.07, 31.6, 311.3,307.57, "bars"),
    "C1":  (-12.53,19.02,  57.8, 31.6,   .8, -8.13, "brick"),
    "C3":  (19.02,46.09, 58.57, 31.6,  31.1, 41.88, "cloud"),
    "C5":  (50.28,73.64, 59.13, 31.6,  63.6, 69.64, "mint"),
    "C7":  (73.64,104.74,59.81, 31.6,  88.6, 79.62, "brick"),
    "C9":  (104.74,130.9,60.38, 31.6, 112.6,108.23, "umber"),
    "C11": (130.9,154.84,61.03, 31.6, 139.1,135.17, "moss"),
    "C13": (154.84,176.8,61.37, 31.6, 165.2,160.99, "cyan"),
    "C15": (188.2,215.28,61.46, 31.6, 198.3,211.85, "cloud"),
    "C17": (215.28,241.6,61.48, 31.6, 234.8,220.73, "lead"),
    "C21": (274.39,303.7,61.32, 31.6, 284.2,279.54, "cloud"),
    "C23": (303.7,332.18,61.18, 31.6, 309.5,327.67, "umber"),
    "C2":  ( -5.76,13.43,67.48, 91.3,  5.77, 10.24, "blue"),
    "C10": (227.2,262.44,72.27,110.5, 251.5,234.32, "cloud"),
    "North":(262.44,290.8,72.33,110.5,273.7,268.82, "lead"),
    "C14": (306.8,332.96,72.31,110.5, 323.8,328.22, "brick"),
}

# Additional roofs clearly present on the imagery but without a distinct
# footprint in the source map. The game does not assign street numbers to
# these. The letters provide internal keys for roof/fence assembly only.
INFILL = {
    # local site, position, dimensions, storeys, colour, ground level, plot
    "Pond1": (32.7,82.47,12.41,12.33,2,"214e98",2.84,
              (13.43,40.31,68.12,97.6,27.2,17.4,"blue")),
    "Pond2": (46.6,79.48,10.64,11.44,1,"685853",2.94,
              (40.31,55.8,68.61,97.6,46.6,52.74,"cloud")),
    "Pond3": (66.95,83.17,13.4,11.52,2,"503c48",3.33,
              (55.8,84.8,69.14,97.3,67.1,78.26,"umber")),
    "Pond4": (105.97,82.48,15.3,12.79,2,"ac3435",4.04,
              (84.8,127.6,70.43,97.8,94.5,118.61,"brick")),
    "Yard": (256.18,49.34,17.33,11.93,1,"b0babd",6.65,
              (241.6,274.39,61.41,31.6,249.1,269.49,"mint")),
}

# Detached outbuildings visible over the fences. s, d, width, depth,
# roof colour. 1 = gable, 0 = low garage or timber shed.
OUTBUILDINGS = [
    (-7.92, 23.81, 5.34, 8.67, "716351", 0), (3.8, 24.7, 7.8, 6.42, "816254", 1),
    (23.55, 9.91, 6.27, 8.49, "448e9e", 0), (65.5, 25.65, 8.62, 6.02, "a4a8a2", 1),
    (70.23,11.86, 5.35, 7.44, "595151", 0), (78.14,24.21, 5.38, 7.22, "6c4a46", 0),
    (99.65,8.55, 5.11, 6.32, "924742", 0), (108.41,10.4, 5.78, 6.82, "787465", 0),
    (134.92,9.78, 4.77, 7.06, "82756b", 0), (161.84,25.61, 8.18, 7.67, "958e82", 1),
    (193.42,16.9, 4.04, 8.82, "228177", 0), (218.71,10.12,5.64,10.33, "357965", 1),
    (225.27,24.2, 8.64, 6.02, "a5a9a9", 0), (266.1,24.4, 5.64, 8.17, "397c78", 1),
    (276.1,3.98, 3.24, 5.1, "8d8f8e", 0, "dedcd3", "24272a"),
    (289.6,24.76, 8.74, 6.73, "395d96", 1), (307.49,11.2, 5.24, 6.64, "74443d", 0),
    (-7.88,51.57, 6.29, 8.63, "a2a3a0", 0), (17.08,51.07, 3.13, 6.6, "685d5a", 0),
    (41.89,55.25, 5.84, 5.44, "bfc2c2", 0), (66.1,39.58, 4.11, 6.38, "aab4b7", 0),
    (80.03,44.22, 7.14, 7.54, "2f5596", 1), (108.67,52.41, 5.79, 6.44, "74413d", 0),
    (134.13,53.42, 5.17, 7.7, "445460", 0), (159.73,53.43, 7.57, 6.77, "866b62", 1),
    (213.0,41.01, 3.86, 7.55, "a59987", 0), (236.23,56.15, 5.38, 7.4, "675143", 0),
    (270.76,53.46, 5.29, 7.86, "46759b", 0), (306.8,54.1, 4.89, 8.55, "8c8381", 0),
    (20.2,72.55,11.1,7.25, "244f9f", 0), (44.06,92.4,5.82,6.11,"8f9494",1),
    (120.1,78.71,6.1,12.41, "a13836", 0), (295.6,82.7,6.4,10.28,"909395",0),
    (327.56,99.48,6.41,13.24,"914641",1),
]

# Source footprint, tag, observed storeys, roof, street elevation.
BLOCKS = {
    28965757: ("G1a",  2,"346c70",0),
    28965758: ("G3",   6,"376abc",2),
    28965759: ("G3a",  6,"3868b0",2),
    28965746: ("G7",   5,"767377",3),
    28965743: ("G9",   2,"2a7979",0),
    28965737: ("G11",  2,"a03a46",1),
    28965537: ("G15",  2,"2f9160",0),
    28965538: ("G17",  2,"9c3e3a",2),
    28965529: ("G19",  6,"6d6a64",1),
    28965525: ("G21",  6,"626366",3),
    31132525: ("G30",  6,"267b78",2),
    28965522: ("G31",  5,"a23736",0),
    31132524: ("G32",  5,"286f69",0),
    28988449: ("G33",  2,"2f9285",3),
    254907487:("G34",  6,"337e7b",0),
    # The unnumbered east and west blocks on the map hold numbers 35 and 39
    # in the actual street line. No. 9 is behind the two-storey corner.
    246030856:("G35",  6,"763f39",2),
    28988437: ("Rear", 5,"984139",0),
    28988441: ("G35a", 2,"76726e",0),
    31132522: ("G36",  3,"5f4e47",0),
    28988438: ("G37",  5,"825552",0),
    28988440: ("G37a", 2,"984139",2),
    246030854:("G39",  5,"376054",0),
    28988442: ("G39a", 2,"9e4238",0),
    28988853: ("G54",  5,"922e30",0),
    28988852: ("G56",  5,"8f3c41",0),
    31132565: ("C8",   2,"304951",3),
}

# The offset is measured in metres along the outside face, relative to
# its midpoint. Angled and L-shaped buildings use an explicit edge index.
STAIRS = {
    "G3": {7:(-.46,)}, "G3a": {7:(-.44,)},
    "G7": {2:(-12.31,-.34,14.88),3:(-13.31,3.54,19.24)},
    "G9": {3:(-4.9,)}, "G15": {3:(-5.67,6.24,)},
    "G17": {1:(1.72,)}, "G19": {5:(-1.6,),6:(-3.05,)},
    "G21": {7:(-21.16,-1.88,9.2,29.7),1:(3.9,)},
    "G30": {1:(-.25,)}, "G32": {3:(-.08,)}, "G34": {3:(.30,)},
    "G31": {3:(-38.82,-21.59,-7.24,7.93,21.46,37.87)},
    "G33": {3:(.04,),6:(.63,)},
    "G35": {1:(-6.35,)}, "G37": {3:(-.54,)}, "G39": {3:(-7.40,4.49)},
    "Rear": {3:(-5.02,6.87)},
    "G35a": {1:(-7.13,7.6)}, "G37a": {3:(-7.1,7.3)}, "G39a": {1:(-5.83,9.33)},
    "G54": {3:(-22.72,-4.27,10.07,29.75)}, "G56": {3:(-21.31,-5.32,9.03,25.84)},
}
DESIGNED = set(HOMES) | set(BLOCKS)
_sites = {}
_plots = {}
_aux = []


def _home(tag, s, d, w, depth, lv, roof, level, plot):
    orient = ANGLE if plot and plot[2] > plot[3] else ANGLE - pi
    return dict(tag=tag, rect=pair(point(s,d))+[w, depth, round(orient,6)],
                lv=lv, roof=roof, y=level, plot=plot or [])


def _lower(bl):
    for b in bl:
        if b["id"] in gorky_carriageway.zavarykina.FLOORS:
            b["y"] = gorky_carriageway.zavarykina.FLOORS[b["id"]]


def revise(houses):
    _lower(houses)
    _sites.clear()
    _plots.clear()
    _aux.clear()
    for b in houses:
        if b["id"] in HOMES:
            tag,s,d,w,depth,level,lv,roof = HOMES[b["id"]]
            home = _home(tag,s,d,w,depth,lv,roof,level,PLOTS.get(tag))
            b.update(kind="cottage", poly=[], rect=home["rect"], y=level,
                     roof=roof, lv=lv, area=w*depth, gorky_street=home)
            if tag in PLOTS:
                _plots[tag] = PLOTS[tag]
            if tag=="C2":
                home["additional"] = []
                for key, values in INFILL.items():
                    extra = _home(key, *values)
                    _plots[key] = extra["plot"]
                    _aux.append(extra["rect"])
                    home["additional"].append(extra)
                home["sheds"] = OUTBUILDINGS
                _aux.extend(pair(point(s,d))+[w,depth,ANGLE]
                            for s,d,w,depth,*_ in OUTBUILDINGS)
            continue
        if b["id"] not in BLOCKS:
            continue
        tag,lv,roof,street = BLOCKS[b["id"]]
        b.update(lv=lv, roof=roof)
        if tag in ("G35","G39"):
            b.update(street="улица Горького", number=tag[1:])
        if tag=="Rear":
            b.update(street="улица Заварыкина",number="9",kind="flat")
        if tag=="G36":
            b.update(name="Медицинский центр «Здоровье»", number="36к1")
        if tag=="G1a":
            b.update(name="Детский сад № 7")
        vertices = outline(b)
        walls = []
        encoded = []
        for i,(a,c) in enumerate(zip(vertices,vertices[1:]+vertices[:1])):
            u = (c-a) / abs(c-a)
            side = (round((atan2(u.imag,u.real) - b["rect"][4]) / (.5*pi)) - street) % 4
            stairs = STAIRS.get(tag, {}).get(i, ())
            walls.append(Wall(side, (a+c)*.5, u, abs(c-a), stairs))
            encoded.append([round(a.real,4), round(a.imag,4), side, stairs])
        b["gorky_street"] = dict(tag=tag, walls=encoded)
        _sites[tag] = (b, walls)

    for b in houses:
        if b["id"]==31132564:
            b["gorky_street"]["partitions"] = _partitions()
            break


def _partitions():
    """Shared garden walls. Keep each boundary only once on the street."""
    result = []
    for tag,(a,b,face,rear,*_) in _plots.items():
        # The backs of the gardens on Gorkogo and Chkalova meet at d=31.6.
        if face<rear:
            result.append([a,rear,b,rear,"back"])
        previous = next((p for p in _plots.values() if abs(a-p[1])<.001 and abs(face-p[2])<2.1),None)
        f = face
        if previous:
            f = min(face,previous[2]) if face<rear else max(face,previous[2])
        result.append([a,f,a,rear,tag])
        if not any(abs(b-c[0])<.001 and abs(face-c[2])<2.1 for c in _plots.values()):
            result.append([b,face,b,rear,tag])
    return result

# Clearways in front of actual public doors. Last two entries are the
# landing depth used in the stair model and the extent of the walk.
ENTRIES = {
    "G1a": [(0.,3.8,1.58,18.75)],
    "G19": [(-9.85,3.55,3.74,9.92)],
    "G36": [(-12.2,3.88,2.77,15.46)],
    "G54": [(22.48,2.64,1.93,12.84)],
    "C8": [(0.,4.75,2.31,9.55)],
}


def _garden_edges():
    """Coherent boundaries. The front follows the street in short steps."""
    for tag, (a,b,face,rear,*_) in _plots.items():
        yield complex(a,face),complex(b,face)
        yield complex(a,rear),complex(b,rear)
        yield complex(a,face),complex(a,rear)
        if not any(abs(b-c[0])<.001 and abs(face-c[2])<2.1 for c in _plots.values()):
            yield complex(b,face),complex(b,rear)


def grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    if not (_sites or _plots):
        return
    walks = []
    drives = []
    gravel = []
    strips = []
    unpaved = []
    def pit(s,d,width=1.28):
        at = point(s,d)
        unpaved.append((pairs([at,at+ALONG*.156]),width))

    def path(dest,width,*sd):
        dest.append((pairs([point(*p) for p in sd]),width))

    def patch(wall,start,end,left=None,right=None):
        left = -.5*wall.w - .26 if left is None else left
        right = .5*wall.w + .26 if right is None else right
        def at(x,z):
            return wall.point(x,z)
        walks.append(pairs([at(left,start),at(right,start),at(right,end),at(left,end)]))

    def level(wall,offset,width,reach):
        q = wall.point(offset, reach*.5)
        r = int(width+reach+5)
        sl = np.s_[max(0,int((q.imag-Z0-r)//2)):int((q.imag-Z0+r)//2)+1,
                   max(0,int((q.real-X0-r)//2)):int((q.real-X0+r)//2)+1]
        a = gx[sl] - q.real
        b = gz[sl] - q.imag
        l = np.maximum(0.,abs(a*wall.u.real+b*wall.u.imag) - .5*width)
        d = np.maximum(0.,abs(b*wall.u.real-a*wall.u.imag) - .5*reach)
        fade = np.clip(1.-np.hypot(l,d)/2.3, 0., 1.)
        hgt[sl] += (house["y"] - hgt[sl]) * fade**2 * (3.-2.*fade)

    for tag,(a,b,face,rear,gate,drive,style) in _plots.items():
        sign = 1 if face>rear else -1
        path(strips,1.18,(gate,face-sign*4.76),(gate,face+sign*2.85))
        dist = 7.24 if style in ("mesh","pine","mint") else 9.17
        surface = drives if style in ("amber","cyan","brick","umber","blue") else gravel
        path(surface,3.26,(drive,face-sign*dist),(drive,face+sign*3.59))

    if "G17" in _sites:
        gorky_carriageway.grade(hgt,gx,gz,stone,paved,dirt,mask,X0,Z0,point)
    if "G2" in _plots:
        # Gaps for the lanes between numbers 4 and 6, 14 and 16 and
        # along the short link back to Osipenko.
        # The private side has a narrow unsealed shoulder alongside the
        # gas pipe, separated by occasional paved vehicle aprons. Retain
        # the established continuous sidewalk on the apartment side.
        shoulder = [
            [(-12.4,-1.68),(43.73,-1.92)],
            [(52.29,-2.15),(106.,-2.67),(161.,-2.46),(175.14,-2.32)],
            [(189.33,-2.16),(248.3,-1.99),(314.,-1.57),(330.3,-1.22)],
        ]
        for segment in shoulder:
            path(unpaved,4.1,*[(s,d+.34) for s,d in segment])
            path(gravel,.83,*segment)
        path(strips,1.14,(-15.27,-1.56),(-15.11,37.33),(-15.05,57.22))
        path(drives,3.11,(48.14,-4.88),(48.21,29.89),(48.25,61.76))
        path(gravel,1.12,(49.8,60.13),(95.26,60.87),(139.11,62.12),(179.14,62.58))
        path(gravel,1.09,(186.19,62.55),(245.73,62.56),(321.9,62.37))
        path(gravel,2.61,(335.08,60.28),(333.8,47.),(333.34,4.92),(339.19,-3.22))
        path(gravel,2.15,(329.52,69.61),(333.4,74.9),(333.58,95.4))
        path(gravel,2.64,(-10.74,61.12),(-6.47,65.27),(5.18,65.63))

    for tag,(house,walls) in _sites.items():
        front = max((w for w in walls if w.kind==0),key=lambda w:w.w)
        for wall in walls:
            patch(wall,-.09,.75)
            if wall.stairs:
                patch(wall,.58,1.43)
            for x in wall.stairs:
                reach = 6.37
                for i in range(2,12):
                    q = wall.point(x,i)
                    v,u = int(q.imag-Z0),int(q.real-X0)
                    if max(stone[v,u],paved[v,u])>.32:
                        reach = i+.48
                        break
                patch(wall,0.,reach,x-1.13,x+1.13)
                level(wall,x,2.73,1.66)
        for x,width,landing,reach in ENTRIES.get(tag,()):
            patch(front,.0,reach,x-width*.5,x+width*.5)
            level(front,x,width,landing)

        if tag=="G1a":
            path(strips,1.65,(59.74,-52.7),(59.63,-30.31),(83.3,-30.31))
            # The only gate towards the street, with a drive across the verge.
            path(strips,1.9,(35.2,-31.2),(33.6,-23.),(33.6,-13.2))
            path(drives,5.6,(33.6,-8.8),(33.6,-10.4))
            path(strips,1.69,(42.7,-30.2),(59.78,-30.31))
            path(strips,1.46,(34.79,-42.25),(34.86,-31.14),(47.36,-30.31))
            path(strips,1.46,(84.,-31.78),(85.34,-41.45))
        elif tag in ("G3","G3a"):
            patch(front,.1,3.41)
            path(strips,2.57,(115.,-65.),(110.41,-62.4),(108.63,-28.5),(114.7,-21.))
            path(strips,2.24,(116.7,-20.),(115.91,-10.17))
        elif tag=="G7":
            patch(front,.13,1.19)
            path(strips,1.16,(248.8,-11.03),(305.42,-10.8))
            path(strips,1.55,(248.52,-12.51),(249.89,-81.16))
        elif tag=="G9":
            patch(front,.2,1.51)
            path(strips,1.73,(324.77,-10.77),(351.1,-10.65))
        elif tag=="G11":
            path(strips,1.3,(378.6,-12.),(378.6,-45.4))
        elif tag=="G15":
            patch(front,.0,1.61)
            pass
        elif tag=="G17":
            path(drives,3.71,(514.6,-21.62),(528.4,-20.71),(528.4,-5.7))
        elif tag=="G19":
            patch(front,.13,3.31)
            path(strips,1.73,(570.04,-8.7),(570.8,-25.1))
        elif tag=="G21":
            patch(front,.5,1.16)
            path(strips,1.86,(592.11,-115.67),(611.08,-118.66))
            path(strips,1.42,(605.92,-32.19),(608.35,-99.57),(609.2,-101.6))
        elif tag in ("G30","G32","G34"):
            u = {"G30":465.7,"G32":563.,"G34":616.4}[tag]
            path(strips,1.47,(u-21.2,3.4),(u-18.5,26.01),(u-7.9,36.64))
        elif tag=="G31":
            patch(front,.1,2.21)
        elif tag in ("G33","G35","G37","G39"):
            patch(front,.2,2.05)
        elif tag in ("G35a","G37a","G39a","Rear"):
            patch(front,.33,1.51)
            patch(walls[3] if tag!="G37a" else walls[1],1.22,2.55)
        elif tag=="G36":
            patch(front,.1,3.08)
            path(strips,2.19,(695.27,19.51),(713.81,19.85),(712.96,53.42))
            path(drives,4.48,(712.77,18.4),(717.8,18.69),(718.59,39.61))
        elif tag in ("G54","G56"):
            patch(front,3.76,5.51)
        elif tag=="C8":
            path(strips,3.14,(161.41,101.37),(160.94,90.13),(161.98,68.55))

    for s,d,_,_ in VERGE:
        pit(s,d)
    if unpaved:
        stone *= 1.-mask([],unpaved)
    # Asphalt from the road to the pool, with one long bed at the kerb.
    court = mask([pairs([point(*p) for p in POOL_COURT])])
    court *= 1.-mask([pairs([point(*p) for p in POOL_BED])])
    outer = mask([pairs([point(*p) for p in POOL_COURT])])
    stone *= 1.-outer
    parking = np.maximum(mask([],drives),court)
    paved[:] = np.maximum(paved, parking*(1.-stone))
    walks_mask = mask(walks,strips)
    if unpaved:
        # Keep vehicle aprons but avoid resealing the garden-edge pits.
        pits = unpaved[-len(VERGE):]
        walks_mask *= 1.-mask([],pits)
    stone[:] = np.maximum(stone, walks_mask*(1.-paved))
    dirt[:] = np.maximum(dirt, mask([],gravel))*(1.-np.maximum(stone,paved))

# Forecourt of the pool, Gorkogo 5, and the bed between it and the kerb.
POOL_COURT = [(166.6,-8.7),(211.2,-8.7),(211.2,-13.4),(205.6,-20.2),(171.,-20.2),(166.6,-14.)]
POOL_BED = [(177.6,-9.),(200.6,-9.),(202.,-10.4),(200.6,-12.1),(177.6,-12.1),(176.4,-10.4)]


def opening(q):
    """No raised kerb where drives of the odd side meet the carriageway."""
    r = (q-ORIGIN) / ALONG
    return -10.5<r.imag<-7. and (30.6<r.real<36.6 or 166.6<r.real<179. or 199.6<r.real<211.2)


def planted(x,z):
    """Verges where every tree is set by later_trees() from the panoramas."""
    if any(abs(complex(x,z)-q)<1. for q in (177.1+350.6j,171.2+362.4j,187.5+344.5j)):
        return True  # the open lawn by Lenina, see kuibysheva_junction.gd
    r = (complex(x,z)-ORIGIN) / ALONG
    return 22.5<r.real<212. and -13.<r.imag<-8.5 or gorky_carriageway.planted(r.real,r.imag) or gorky_carriageway.zavarykina.planted(x,z) or gorky_carriageway.moryakova.planted(x,z) or gorky_carriageway.north_side.planted(x,z)


# Set from the panoramas of May 2025: trunks at the kerb of the odd side, the
# wood between no. 3 and the pool, spruces and poplars by the lane at no. 14,
# spruces by the lane at no. 7. Positions in the depth of the groves are
# approximate.
LATER = [
    (24.6,-9.9,4,1.06),(41.,-9.95,3,1.08),(49.6,-9.9,4,1.1),(58.2,-9.95,3,1.02),
    (66.7,-9.9,4,1.12),(76.8,-9.95,3,1.14),(85.6,-9.9,4,1.08),(93.8,-9.9,3,1.04),
    (40.6,-19.6,4,.9),(51.2,-18.9,4,.95),(57.6,-20.6,5,.9),(76.9,-19.3,4,1.),
    (84.2,-20.5,0,.95),(91.2,-19.8,3,.96),
    (129.6,-9.9,4,1.1),(135.2,-9.9,3,1.),(142.,-9.95,3,1.03),(150.6,-9.9,4,1.12),(157.9,-9.9,3,1.02),
    (147.4,-19.,3,1.),(151.2,-24.4,4,.9),(154.6,-17.4,0,1.05),(158.2,-22.8,3,.95),
    (161.3,-17.2,4,1.),(155.4,-30.2,3,.9),
    (179.4,-10.6,4,1.12),(189.2,-10.5,3,1.),(198.,-10.6,4,1.05),
    (214.9,-19.,4,1.),(221.4,-17.2,3,.96),(226.2,-21.4,3,1.),(219.,-26.2,4,.9),(214.6,-28.4,3,.9),
    (177.7,4.4,2,.62),(177.8,9.2,2,.7),(177.6,13.8,2,.66),(177.8,18.6,2,.72),(177.6,23.2,2,.64),(177.7,27.8,2,.68),
    (187.,5.4,10.5,1.),(186.9,10.6,10.5,1.06),(187.1,15.8,10.5,.98),(186.9,21.2,10.5,1.04),(187.1,26.6,10.5,1.),
    (246.6,-17.2,2,.58),(246.7,-23.4,2,.64),(246.6,-30.,2,.6),(246.7,-37.,2,.62),
    (393.,-20.4,2,.35),(392.2,-23.5,2,.31),(382.7,-23.4,2,.5),(388.5,-16.5,2,.53),(387.5,-13.6,2,.48),(390.2,-26.4,2,.26),(392.5,-28.2,2,.27),(383.6,-14.6,2,.44),
    (339.6,8.6,4,.75),(344.8,8.3,3,.7),(349.,9.4,5,.9),(341.9,13.6,4,.85),(347.3,14.8,3,.85),(337.9,17.8,5,.9),
]


def later_trees():
    out = []
    for s,d,kind,scale in LATER:
        q = point(s,d)
        out.append((q.real,q.imag,kind,scale))
    import kuibysheva_street
    return out+gorky_carriageway.trees()+kuibysheva_street.gate_trees()


# Single trees that the panoramas contradict: the corner lawn by Lenina and
# the open front garden of no. 9.
GONE = [(163.,349.1),(175.9,341.2)]


def outcast(tr):
    """Final filter over (x, y, z, kind, scale, turn), after every draw."""
    r = ((tr[:,0]+tr[:,2]*1j)-ORIGIN)/ALONG
    gone = gorky_carriageway.cleared(tr[:,0],tr[:,2],tr[:,3])
    gone |= (abs(r.real-342.1)<1.) & (abs(r.imag+15.3)<1.)
    gone |= (abs(r.real-517.)<16.) & (r.imag>-13.) & (r.imag<-8.) & (tr[:,3]==0)
    for x,z in GONE:
        gone |= np.hypot(tr[:,0]-x,tr[:,2]-z)<1.
    keep = ~gone
    own = [(q.real,q.imag) for q in (point(s,d) for s,d,*_ in LATER)]
    own += [(x,z) for x,z,*_ in gorky_carriageway.trees()]
    for x,z in own:
        keep |= np.hypot(tr[:,0]-x,tr[:,2]-z)<.2
    print("Gorkogo: trees removed",int((~keep).sum()))
    return tr[keep]


# Narrow soil openings at houses where the crown grows directly over
# the sidewalk and the usual road-clearance mask would discard the tree.
VERGE = [
    (115.7,-12.63,3,.75), (129.94,-12.48,4,.85), (139.06,-11.96,3,.92),
    (255.1,-10.17,3,.94),(261.7,-10.22,4,.91), (268.4,-10.17,3,.89),
    (275.8,-10.16,4,1.01),(282.3,-10.14,3,1.03),(289.8,-10.09,3,.96),
    (297.0,-10.02,4,1.08),(302.8,-9.98,3,.89),
    (314.67,-10.04,3,.86),(321.64,-9.92,3,.97),(327.5,-9.88,4,1.03),
    (614.33,-120.77,3,.82),
]

# Species IDs are those of game/flora.gd. Keep the two open stretches in
# front of the wooden houses, the taller row on no. 10 and the conifers
# flanking the lane to Chkalova. Heights vary within each row.
TREES = [
    (735.81,-47.6,4,.93),(736.16,-41.37,0,.98),(735.89,-35.64,4,1.08),
    (742.76,-47.9,0,1.04),(748.41,-47.73,4,.95),(754.72,-47.8,0,.91),
    (4.4, 1.57, 7,.73), (38.66,1.23,7,.85), (43.91,3.8,5,.70),
    (76.81,5.31,7,.82), (82.14,-2.14,3,.98), (96.1,3.19,7,1.12),
    (88.1,1.46,7,1.05),(91.03,1.69,9,1.21),(96.41,-2.17,3,.86),
    (105.39,-2.61,4,.94),(115.84,-2.67,3,1.01),(124.3,-2.71,3,.94),
    (129.81,7.44,2,.77), (139.62,13.63,2,.79), (160.73,2.38,7,.71),
    (173.73,9.13,2,1.03), (174.39,15.57,2,.96), (172.64,24.3,2,.94),
    (191.66,6.12,3,1.1),(194.91,21.64,3,1.19),(205.61,24.5,3,1.06),
    (217.77,25.69,3,1.1),(227.58,3.9,9,.48),(230.77,4.01,9,.45),
    (243.36,6.12,5,.86), (261.79,4.52,9,.56), (274.1,-1.61,3,1.12),
    (285.66,4.21,6,.79), (300.16,-1.56,0,.81),(310.13,4.19,2,.84),
    (317.43,4.44,6,.67), (330.17,6.1,4,1.08),
    (30.36,-16.71,3,1.08),(46.23,-15.31,4,1.07),(62.33,-16.67,0,1.03),
    (72.26,-16.44,3,.99),(95.17,-14.31,4,1.14),
    (105.1,-12.58,4,1.06),(124.91,-11.57,0,.81),(133.77,-11.84,3,1.1),
    (151.18,9.12,2,.81),(158.92,17.61,2,.86),
    (193.36,20.47,3,1.03),(198.89,21.64,3,.96),
    (270.61,2.196,7,1.21),(272.41,4.23,9,1.06),
    (305.47,4.75,9,.88),(312.66,3.36,9,.91),(323.1,5.41,7,.71),
    

    (575.46,-30.41,4,1.05),(584.82,-22.87,3,1.02),
    (608.18,-122.34,6,.85),(604.7,-119.55,9,.74),
    (602.61,-118.34,7,.47),(597.51,-118.59,7,.41),(605.74,-118.73,9,.48),
]


def landscape(tr,way,bm,spots,X0,Z0):
    if not (_sites or _plots):
        return tr
    rng = np.random.default_rng(31132564)
    old = tr[:,0]+tr[:,1]*1j
    keep = np.ones(len(old),bool)
    sd = (old-ORIGIN)/ALONG
    keep &= ~((sd.real>-14.)&(sd.real<333.8)&(sd.imag>-4.)&(sd.imag<19.3))
    keep &= ~((sd.real>-6.21)&(sd.real<334.)&(sd.imag>56.2)&(sd.imag<75.2))
    keep &= ~((sd.real>187.)&(sd.real<237.4)&(sd.imag>4.)&(sd.imag<27.7))
    keep &= ~((sd.real>36.)&(sd.real<84.)&(sd.imag<-13.3)&(sd.imag>-36.3))
    # The planting by the point towers is low and dense. Tall roadside
    # specimens are kept to the two ends of each stretch.
    for a,b in [(440.,481.),(539.,576.),(601.,637.)]:
        keep &= ~((sd.real>a)&(sd.real<b)&(sd.imag>0.)&(sd.imag<20.1))
    for a,b in _garden_edges():
        p = (sd-a) / (b-a)
        keep &= ~((p.real>=-.015)&(p.real<=1.015)&(abs(p.imag)<.57/abs(b-a)))
    for x,z,w,d,a in _aux:
        p = (old-complex(x,z)) / complex(cos(a),sin(a))
        keep &= ~((abs(p.real)<w*.5+.97)&(abs(p.imag)<d*.5+.97))
    for tag,(house,walls) in _sites.items():
        front = max((w for w in walls if w.kind==0),key=lambda w:w.w)
        for wall in walls:
            q = (old - wall.q) / wall.u
            length = min(3.13,.36*wall.w)
            if wall==front:
                length = {"G17":6.2,"G19":11.14,"G36":9.58,"G54":7.12}.get(tag,length)
            keep &= ~((abs(q.real)<wall.w*.5+.83)&(q.imag>-.2)&(q.imag<length))

    occupied = np.array([complex(a["x"],a["z"]) for a in spots],complex)
    rows = []
    def add(q,kind,scale,allow_sidewalk=False):
        nonlocal keep
        j,i = int(q.imag-Z0),int(q.real-X0)
        if not (1<=i<bm.shape[1]-1 and 1<=j<bm.shape[0]-1):
            return
        if (not allow_sidewalk and way[j,i]>.36) or bm[j,i]>.01:
            return
        if np.any(abs(occupied-q)<2.06):
            return
        for x,z,w,d,a in _aux:
            p = (q-complex(x,z)) / complex(cos(a),sin(a))
            if abs(p.real)<w*.5+.91 and abs(p.imag)<d*.5+.91:
                return
        radius = .72 if kind in (7,9) else (1.38 if kind in (5,6) else 2.25)
        if any(abs(q-complex(other[0],other[1]))<radius for other in rows):
            return
        keep &= abs(old-q)>radius+.83
        rows.append((q.real,q.imag,kind,scale))

    for s,d,kind,scale in VERGE:
        add(point(s,d),kind,scale,True)
    for s,d,kind,scale in TREES:
        add(point(s,d),kind,scale, -3.2<d<-.5 and 0<s<321)
    for tag,(a,b,face,rear,*_) in _plots.items():
        k = 1 if rear>face else -1
        for j in range(5):
            s = (b-a)*(j+.5)/5+a
            d = rear - k*rng.uniform(1.71,6.11)
            add(point(s,d),[6,7,9,6,5][j],rng.uniform(.68,1.04))

    # Orderly hedge and independent mature specimens opposite the point
    # towers. No. 34 has a gap at the little path to the green entrance.
    for s0,s1,depth in [(441.3,479.8,9.32),(541.66,572.79,10.72),(599.17,632.21,12.05)]:
        for i,s in enumerate(np.arange(s0,s1,2.51)):
            if 608.<s<620. or 471.1<s<473.1:
                continue
            add(point(s,depth+rng.uniform(-1.21,1.27)),(7,9,7,5)[i%4],rng.uniform(1.,1.29))
            add(point(s+1.24,depth+rng.uniform(2.1,3.76)),(7,6,9,7)[i%4],rng.uniform(1.09,1.67))
        for i,s in enumerate(np.arange(s0,s1,7.36)):
            if 606.<s<622.:
                continue
            add(point(s,depth+5.33),(4,5,3,0)[i%4],rng.uniform(.44,.67))

    for start,end,d,spacing,mix in (
        (594.4,680.1,-4.82,13.43,(3,4)),
        (781.62,895.62,-108.9,8.7,(0,3,0,4)),(775.1,841.,14.6,9.37,(4,3,0)),
        (875.1,941.,15.4,9.17,(0,3,4)),
    ):
        for i,s in enumerate(np.arange(start,end,spacing)):
            if 782.<s<788. and d>0.:
                continue
            add(point(s,d+rng.uniform(-.42,.42)),mix[i%len(mix)],rng.uniform(.81,1.07))
    if not rows:
        return tr[keep]
    return np.vstack((tr[keep], np.asarray(rows,dtype=tr.dtype)))


def clear_sight(q):
    """Leave planting gaps along the hand-fitted gardens and public doors."""
    if not (-891.<q.real<-109. and -85.<q.imag<754.):
        return False
    r = (q-ORIGIN) / ALONG
    s,d = r.real,r.imag
    if -16.<s<335.:
        return -4.<d<5.4 or 55.<d<75. or (249.<s and -13.<d<-7.4)
    if 440.<s<639. and -2.<d<18.:
        return True
    if 617.<s<686. and -9.1<d<-2.:
        return True
    if 535.<s<569. and -16.<d<-4.:
        return True
    if 669.<s<705. and 18.<d<33.9:
        return True
    if 725.<s<738. and -51.<d<-29.:
        return True
    return 741.<s<928. and (-8.<d<3.86 or 773.<s<842. and 9.<d<15.2)
