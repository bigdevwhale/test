"""Survey of Leningradskaya and Sovetskaya and their adjoining courts.

Distances in metres. In each facade frame +u runs to the right as seen
from the selected street and +v points outwards. Negative v is the usual
side of the landings. The two maps have different raster resolutions,
but all roads and doorsteps use the same local coordinates on both.
"""
from math import cos, sin, hypot, pi

import numpy as np

from photo_kuibysheva import _at, _box


# The streets at the four corners are pairs of ways sharing a diagonal.
# Preserve that seam even where the upstream rectangular fit loses it.
CORNERS = {"l22":"m2", "l28":"t27", "l30":"t26", "l45":"t29", "l47":"t28"}
SHAPE = {
    "t27":[[178.39,825.78],[92.77,745.30],[101.32,736.17],[176.44,806.97]],
    "t26":[[108.38,902.18],[89.29,902.30],[12.86,830.59],[21.79,821.46]],
}

# OSM way -> facade key, inhabited storeys, street side, metal roof tone.
# Numbers 12, 21, 33, 37, 75 have their own models in other street sets.
SITES = {
    28944258: ("l10",  2, 1,"644a3d"),
    28938159: ("l10a", 5,-1,"727677"),
    80719012: ("l10b", 1,-2,"513f39"),
    29025970: ("l10v", 5,-1,"386083"),
    88734733: ("l10c", 2,-2,"a63e35"),
    28938160: ("l14",  5, 1,"665f58"),
    353998520:("l14a", 1, 1,"6e7374"),
    353998521:("l14b", 1, 1,"7d3032"),
    28938170: ("l16",  4,-1,"67696d"),
    28943652: ("l18",  2, 1,"555b63"),
    28943654: ("l20",  2,-1,"a54236"),
    28943653: ("l22",  2,-1,"8c5041"),
    31127519: ("m2",   2,-1,"70463e"),
    28966400: ("l24",  3,-1,"b9352c"),
    28966408: ("l26",  3,-1,"873f37"),
    298759274:("l26a", 1, 1,"8b685c"),

    31127479: ("l28",  4,-1,"8b493e"),
    28966406: ("t27",  4,-1,"8b493e"),
    31127360: ("l30",  4,-1,"904c42"),
    28966411: ("t26",  4,-1,"904c42"),
    28999856: ("l45",  4,-1,"834639"),
    31127480: ("t29",  4,-1,"834639"),
    31127361: ("l47",  4,-1,"954a3d"),
    28966613: ("t28",  4,-1,"954a3d"),

    88734647: ("l19",  5,-1,"6d6c6d"),
    88734717: ("l21a", 5,-1,"33584a"),
    88734664: ("l21",  9, 1,"717375"),
    28952413: ("l23",  9, 1,"737473"),
    88734721: ("l23a", 3, 1,"3c586f"),
    28944373: ("l25",  2, 1,"727e8b"),
    28952411: ("l25a", 9, 1,"717375"),
    28952410: ("l27",  9,-1,"6a6d6d"),
    88734692: ("l27b", 9,-1,"6a6d6d"),
    28944343: ("l29",  5,-1,"707171"),
    28944344: ("l29a", 5, 1,"716b68"),
    28944345: ("l31",  5,-1,"767678"),
    28937197: ("l35",  5, 1,"6f7376"),
    28937202: ("l35a", 2, 1,"827e77"),
    28937198: ("l35m", 1,-2,"695e5a"),
    28937199: ("l35b", 1, 1,"6e7375"),
    28937832: ("l39",  5, 1,"707071"),
    28937842: ("l41",  2, 2,"404e64"),
    303946804:("l41a", 1,-1,"64798f"),
    303946805:("l41b", 1, 1,"674846"),
    28999855: ("l43",  5,-1,"717378"),
    79474373: ("l32a", 2, 1,"774d42"),

    28966418: ("l32",  4,-1,"874335"),
    28966419: ("l34",  4, 1,"954238"),
    28966421: ("l36",  4,-1,"874333"),
    28966422: ("l38",  4,-1,"964a3c"),
    28994828: ("l40",  3, 1,"6c6967"),
    28994927: ("l44",  2,-1,"ad4033"),
    80719010: ("l46",  5, 1,"8d4a43"),
    28994925: ("l48",  1,-1,"9c4939"),
    528062494:("l52",  1,-1,"963c35"),
    28994934: ("l56",  2,-1,"868b83"),
    28966609: ("l49",  5, 1,"686b6b"),
    28966606: ("l51",  5, 1,"6a6c72"),
    28966604: ("l53",  5,-1,"6b6d6e"),
    28966605: ("l55",  5, 1,"686e72"),
    28966616: ("l57",  4,-1,"346282"),
    28995789: ("l61",  5, 1,"606269"),
    28995661: ("l71",  4,-1,"674842"),
    28995660: ("l73",  5,-1,"6b6f73"),
    28995657: ("l77",  3, 1,"88463c"),
    28995074: ("l81",  2, 1,"8b4336"),
    28995057: ("l85",  5, 1,"794239"),
    304042158:("l87",  2,-1,"7e594e"),
    28995066: ("l93",  2,-1,"884538"),
    28936996: ("k44",  5, 1,"6e7478"),
    28936999: ("k48",  9, 1,"747b80"),

    304482241:("d2",   3,-1,"8c3934"),
    88734667: ("d3",   2,-1,"365b90"),
    88734679: ("d4",   2,-1,"385e96"),
    88734702: ("d5",   2, 1,"355a96"),
    88734694: ("d6",   2,-1,"365993"),
    88734699: ("d7",   2, 1,"385a94"),
    88734714: ("d8",   2, 1,"385c93"),
}

# A few roof surfaces are only resolved in the orthophoto. The fence line
# follows the road, independently from the orientation of each cottage.
COTTAGES = {
    528049951:(4,1,"788184"), 528049949:(5,2,"bdbcb1"),
    528049950:(6,1,"366c67"), 528049948:(7,1,"944437"),
    528049953:(8,1,"a04436"), 528049954:(10,2,"724841"),
    528049941:(11,2,"397557"),528049933:(13,1,"336975"),
    528049956:(16,2,"593d39"),528049955:(18,2,"7b3537"),
    528049910:(19,2,"704a3b"),528049959:(20,1,"41638f"),
    528049911:(21,1,"973d32"),528049961:(22,2,"788186"),
    528049960:(24,2,"737c7c"),528049900:(25,1,"795045"),
    528049968:(26,1,"6a4440"),528049965:(27,1,"855845"),
    528049969:(28,2,"9c452f"),528049901:(29,1,"9ca2a4"),
    528049970:(30,1,"7b3736"),527846501:(31,2,"68433a"),
    528051205:(32,1,"778387"),527846500:(33,2,"724939"),
    528051209:(34,2,"87483a"),527846499:(35,1,"633f39"),
    528051210:(36,2,"763e37"),527846482:(37,2,"893d31"),
    527846481:(39,2,"c0b9a2"),527846480:(41,2,"8b3834"),
}
SITES.update({way:("v"+str(n),lv,0,tint)
              for way,(n,lv,tint) in COTTAGES.items()})
DESIGNED = set(SITES)

DOORS = {
    "l10":(-43.6,-27.6,-11.6,7.6,26.5),
    "l10a":(-32.8,-13.1,2.1,18.5), "l10v":(-3.9,),
    "l14":(-28.5,-11.2,6.6,24.5),
    "l19":(-5.6,), "l21a":(-2.2,),
    "l24":(-21.4,-2.6,15.1), "l26":(-12.6,6.6),
    "l27":(-1.2,), "l27b":(-1.6,),
    "l29":(-21.6,-3.9,11.6,28.9), "l29a":(-19.8,15.5),
    "l31":(-24.,-7.2,8.,24.),
    "l35":(-36.8,-20.,-4.9,9.5,23.4,41.8),
    "l39":(-29.4,-12.6,2.2,16.5,30.9,47.3),
    "l43":(-24.8,-5.1,10.1,28.5),
    "t26":(-31.7,-2.6,26.9,54.8),
    "t27":(-54.9,-35.6,-25.,-8.6,13.2,27.5,42.23),
    "t29":(-15.5,.5,14.4), "t28":(-9.9,6.2),
    "l32":(-28.2,-11.4,7.5,22.7), "l34":(-26.,-11.6,7.7,22.),
    "l36":(-25.3,-11.,9.5,23.1), "l38":(-17.8,1.3,18.7),
    "l44":(-4.6,9.9), "l56":(-3.8,10.1),
    "l49":(-8.2,9.8), "l51":(-21.9,-5.5,9.3,26.5),
    "l53":(-21.1,-3.9,9.7,27.3), "l55":(-27.,-10.2,5.8,24.7),
    "l71":(-6.1,13.6), "l73":(-16.,3.7,24.), "l77":(-5.8,13.9),
    "l85":(-46.1,-24.1,-13.7,7.8,18.8,40.2), "l93":(-7.8,1.4),
    "k44":(-53.5,-38.3,-22.7,-6.3,8.9,24.5,40.9,57.3),
    "k48":(-72.,-45.6,-19.9,5.7,30.8,50.3,69.5),
    "d3":(-7.7,5.7), "d4":(-5.7,8.2), "d5":(-1.2,),
    "d6":(4.6,), "d7":(-6.8,9.5), "d8":(-3.7,11.7),
}

SOV_AXIS = np.array([
    [1356.61,-161.18],[1349.28,-174.92],[1317.92,-230.24],
    [1292.24,-289.81],[1277.83,-313.35],[1246.81,-324.55],
    [1218.95,-335.00],[1129.83,-289.12],[1036.01,-240.81],
    [949.80,-196.42],[849.51,-144.78],
])

# House 32 straddles the terrain seam at z = 950 and belongs to the city
# file. Its north staircase and the forecourt of 49 reach the centre map.
# Use its survey elevation on both meshes, not two independent DEM samples.
_EDGE = {
    28966418:([49.3299,954.8355,65.4726,12.8833,2.3231],15.41),
    28966609:([93.9209,972.9222,41.7823,12.5636,2.3311],16.67),
}
# At the two street junctions the original house-centre heights create
# a 3.7 m escarpment across an entrance only 22 m wide. Match both wings
# to the top landing, and the two terraces across the road to its slope.
_FLOOR = {
    "l45":12.8,"t29":13.3,"l47":13.0,"t28":13.6,
    "l30":11.2,"t26":11.2,"l28":11.1,"t27":11.1,
    "l25":-14.09,
}

# Absolute street-level heights in each western block are measured on
# the road side of the frontage. The pharmacy is inside a U-shaped block.
_OUTER = {"l48":23.03,"l52":23.71}

_sites = {}


def _fence(b, n):
    """Project onto the nearest segment and align gates with the verge."""
    x,z,w,d,a = b["rect"]
    delta = np.diff(SOV_AXIS,axis=0)
    t = np.sum(([x,z]-SOV_AXIS[:-1])*delta,axis=1)/np.sum(delta*delta,axis=1)
    q = SOV_AXIS[:-1]+delta*t.clip(0,1)[:,None]-[x,z]
    i = np.argmin(np.sum(q*q,axis=1))
    direction = delta[i]/np.linalg.norm(delta[i])
    normal = np.array([-direction[1],direction[0]])
    if np.dot(normal,q[i])<0:
        direction = -direction
        normal = -normal
    turn = float(np.arctan2(direction[1],direction[0]))
    side = (1,2,-1,-2)[round((turn-a)*2/pi)%4]
    # The low wall at no. 5 splits around the recessed parking bay.
    outer = float(np.dot(normal,q[i])) - {5:4.7,6:4.2,13:3.74,16:4.1,18:3.96}.get(n,4.76)
    if n==13:
        turn = a+pi
    length = max(d,w)+{5:7.,10:6.,13:3.,16:5.,28:2.,30:4.}.get(n,5.)
    gate = (-1 if n in (4,7,10,16,19,21,24,28,30,31,34,37,39)
            else 1)*(length*.5-3.04)
    b["sov_gate"] = [round(turn,6),round(outer,3),round(length,3),round(gate,3)]
    return side


def _assign(b):
    name,floors,side,roof = SITES[b["id"]]
    if name in _FLOOR:
        b["y"] = _FLOOR[name]
    if b["id"] in _EDGE:
        b["y"] = _EDGE[b["id"]][1]
    if name in SHAPE:
        b["poly"] = SHAPE[name]
    if name=="l52":
        # At this stop the red roof also covers an open waiting bay.
        # The shelter and bench are not part of the closed shop.
        x,z,w,d,a = b["rect"]
        left,right,near = -w*.5+5.73,w*.5,d*.5
        f = [x,z,w,d,a-pi]
        b["poly"] = [list(_at(f,u,v)) for u,v in
                     [(left,near),(right,near),(right,-near),(left,-near)]]
    if side == 0:
        side = _fence(b,COTTAGES[b["id"]][0])
    x,z,w,d,a = b["rect"]
    if abs(side)==2:
        a += side*pi*.25
        w,d = d,w
    elif side<0:
        a += pi
    a = (a+pi)%(2*pi)-pi
    b.update(sov=name, lv=floors, roof=roof,
             sov_frame=[x,z,w,d,round(a,6)],
             sov_doors=list(DOORS.get(name,())))


def revise(houses):
    _sites.clear()
    for b in houses:
        if b["id"] in SITES:
            _assign(b)
            _sites[b["sov"]] = b
    for head,wing in CORNERS.items():
        if head in _sites and wing in _sites:
            _sites[wing]["y"] = _sites[head]["y"]
    if "t28" in _sites:
        for i,(rect,y) in _EDGE.items():
            b = dict(id=i,rect=rect,y=y)
            _assign(b)
            _sites.setdefault(b["sov"],b)


def _houses(buildings):
    """Outer terrain also needs the south end of the Tukaya corner."""
    sites = {b["sov"]:b for b in buildings if "sov" in b}
    if "l32" in sites:
        # Keep a matching strip just past the map edge for filtering.
        for n in (31127361,28966613):
            b = dict(id=n,rect={
                31127361:[142.592,922.245,41.424,14.622,-.826],
                28966613:[169.541,932.848,68.822,19.743,.756],
            }[n],y=16.08)
            _assign(b)
            sites.setdefault(b["sov"],b)
    return sites

# Origin of the pedestrian strip on each lot. Door locations and apron
# sizes below are shared with the geometry in game/streets/sovetskaya*.
WALKS = {
    "l10":14.1,"l10a":11.6,"l10b":9.2,"l10v":10.2,
    "l14":12.8,"l14a":6.4,"l14b":5.3,"l16":21.5,
    "l18":21.3,"l19":12.2,"l20":13.6,"l21a":11.4,
    "l22":12.7,"m2":12.2,"l24":10.7,"l26":11.3,"l26a":7.5,
    "l28":12.8,"l29":12.9,"l29a":11.7,"l30":12.2,
    "l31":13.8,"l32":11.3,"l32a":10.3,
    "l34":11.1,"l35":11.6,"l35m":15.5,"l35b":12.7,"l36":10.7,"l38":10.4,
    "l39":15.5,"l41":21.5,
    "l43":11.2,"l44":12.8,"l45":12.2,"l47":12.4,"l48":9.8,
    "l49":11.6,"l51":11.5,"l52":5.4,"l53":12.4,"l55":11.4,
    "l56":13.4,"l71":12.3,"l73":11.8,"l77":11.8,"l81":19.1,
    "l85":9.6,"l87":10.6,"l93":12.8,
    "t26":11.58,"t27":12.22,"t28":16.95,"t29":15.3,
    "d3":10.2,"d4":10.1,"d5":12.95,"d6":12.67,"d7":10.5,"d8":10.2,
    "k44":11.5,"k48":9.6,
}

# Front of shop, landing centre, width and depth. Distances from building
# centre, so recessed shop entrances do not shift on non-rectangular ways.
PORCH = {
    "l10b":[(0.,6.35,4.,2.7)],
    "l14":[(-9.2,7.51,13.4,3.8)],
    "l14a":[(.12,3.4,4.1,1.93)],"l14b":[(.15,3.2,4.62,1.97)],
    "l16":[(-6.25,15.04,10.03,4.82),(7.7,15.04,8.9,4.54)],
    "l18":[(-4.37,16.56,8.4,2.2)],"l20":[(7.7,8.93,3.4,2.5)],
    "l22":[(-5.4,6.51,7.7,2.4)], "m2":[(.16,6.44,6.77,3.7)],
    "l24":[(-20.1,6.31,4.4,2.7),(-8.6,6.31,4.4,2.7),(24.2,6.31,3.8,2.9)],
    "l25":[(-.52,17.26,16.46,4.41),(-40.19,9.52,7.36,3.5),(37.9,11.81,8.75,3.7)],
    "l26":[(7.8,6.42,6.4,3.3)],
    "l28":[(4.24,6.96,9.84,3.16)],"l30":[(-6.3,6.77,5.94,3.84)],
    "l32":[(-22.,6.45,8.5,2.44)],"l34":[(14.8,6.35,7.,3.2)],
    "l35":[(-22.,6.32,5.,2.8)],"l36":[(20.3,6.57,6.,2.6)],
    "l38":[(.6,6.21,6.41,2.81)],
    "l35m":[(-6.43,10.72,6.12,2.52)],"l35b":[(6.,8.35,7.53,4.76)],
    "l39":[(-18.3,1.59,14.18,4.33),(-4.5,1.59,9.18,3.43)],
    "l40":[(.96,6.3,14.33,6.63)],
    "l41":[(.37,13.83,18.6,6.4)],
    "l41a":[(-14.63,3.46,6.52,2.6)],
    "l43":[(-13.9,6.31,5.2,3.3),(-5.6,6.31,5.4,3.3),(15.2,6.31,9.6,3.2),(27.9,6.31,6.4,3.2)],
    "l44":[(7.4,8.07,4.6,2.6)],
    "l45":[(8.61,6.31,10.63,3.64),(-12.72,6.31,9.21,4.1)],
    "l47":[(-9.1,7.31,10.14,3.53),(8.83,7.31,9.,3.11)],
    "l48":[(-6.7,6.24,7.43,2.12)],
    "l49":[(-.41,6.28,5.94,2.32)],
    "l52":[(.48,3.1,11.63,1.8)],
    "l53":[(-29.4,6.4,5.2,2.6),(-18.2,6.4,7.68,3.53),(6.1,6.4,9.67,3.91)],
    "l56":[(.37,9.18,5.7,2.73)],
    "l71":[(-11.1,6.5,5.15,3.74),(2.77,6.5,6.32,3.75),(12.48,6.5,5.14,3.75)],
    "l73":[(-3.21,6.41,8.8,3.56)],"l77":[(-11.5,6.23,7.,3.12),(6.4,6.23,8.7,3.2)],
    "l81":[(-11.6,14.61,2.6,1.8)],"l93":[(-7.24,8.16,4.12,3.42)],
    "t26":[(-38.3,6.54,8.21,3.57),(-6.36,6.54,7.43,3.12),(30.22,6.54,11.73,3.72)],
    "t27":[(-40.1,6.25,8.84,3.75),(-16.8,6.25,7.3,3.13),(22.9,6.25,9.8,2.93),(44.8,6.25,9.75,3.86)],
    "t28":[(22.64,9.87,8.86,3.8),(.13,9.87,9.55,3.57),(-18.6,9.87,6.58,2.88)],
    "t29":[(-23.6,9.53,6.88,3.89),(-6.87,9.53,8.12,3.42),(19.86,9.53,8.31,3.7)],
}

# Short perpendicular access lanes from the visible row of signs.
_CURB = {
    "l14":16.9,"l18":22.42,"l20":23.7,"l22":16.3,"l24":18.8,
    "l26":18.8,"l28":20.3,"l30":18.36,"l32":17.4,"l34":17.6,
    "l36":16.7,"l38":13.77,"l39":22.6,"l41a":13.88,"l43":16.8,
    "l44":13.,"l45":15.7,"l47":17.3,"l49":16.2,"l53":19.8,
    "l56":17.9,"l71":16.36,"l73":19.5,"l77":15.2,"l81":19.3,
    "l93":16.65,"t26":13.3,"t27":16.7,"t28":26.8,"t29":21.6,
}


def _works(sites):
    """Return paving, vehicle aprons and the portions of graded entrances."""
    tiles,paths,pads,lanes,decks = [],[],[],[],{}
    for name,b in sites.items():
        f = b["sov_frame"]
        _,_,w,d,_ = f
        m,v = w*.5,d*.5
        deck = decks[name] = []

        def path(u,z,i,q,width,car=False):
            (lanes if car else paths).append(([_at(f,u,z),_at(f,i,q)],width))

        def lot(u,z,width,depth,car=False):
            (pads if car else tiles).append(_box(f,u,z,width,depth))

        if name.startswith("v"):
            a,z,length,gate = b["sov_gate"]
            f = [*f[:4],a]
            path(gate,z-.31,gate,z+3.1,3.58,True)
            path(gate,z,gate,max(v+.28,z-5.8),2.92)
            path(gate,z-.19,.06,max(v+.18,z-1.6),1.01)
            continue
        if name in WALKS:
            z = WALKS[name]
            end = m-1.8 if name=="l35" else m+1.6
            path(-end,z,end,z,2.21 if name[0]!="d" else 1.64)
        for u,base,width,depth in PORCH.get(name,()):
            deck.append((u,base+depth*.46,width,depth+.26))
            lot(u,base+depth*.5,width+.66,depth+.83)
            if name in WALKS:
                path(u,base+1.2,u,_CURB.get(name,WALKS[name]),min(3.43,width*.66))
        if name in DOORS:
            s = 1 if name=="k48" else -1
            near = v
            if name in ("t28","t29"):
                near = 4.2 if name=="t28" else 3.04
            elif name=="l44": near = 8.1
            elif name=="l56": near = 9.2
            elif name=="l93": near = 4.4
            z = s*(near+4.23)
            lo,hi = -m-1.1,m+1.1
            if name=="l39": lo = -34.44
            if name=="l27b": lo = -11.18
            if name=="l71": lo = -14.9
            if name in ("t28","t29","t26","t27"):
                lo,hi = min(DOORS[name])-2.4,max(DOORS[name])+2.4
            if name=="t27": hi = 43.23
            path(lo,z,hi,z,2.29 if s<0 else 3.9)
            for u in DOORS[name]:
                lip = near
                if name=="l44" and u<5.6: lip=4.4
                if name=="l56" and u> -4.7: lip=3.7
                deck.append((u,s*(lip+1.06),3.05,2.63))
                path(u,s*lip,u,z,2.32)
            if name in WALKS and name[0] not in ("t","k") and name!="l35":
                side = lo-.72 if name in ("l10v","l34","l36","l77","l56","l85","d3","d4") else hi+.81
                path(side,z,side,WALKS[name],1.99)
        if name=="l16":
            lot(0.,18.6,35.9,7.15)
            lot(.58,24.85,35.52,7.1,True)
            lot(18.14,.92,5.06,36.16)
            lot(25.1,2.1,7.44,24.5,True)
            path(28.3,-6.84,34.4,-6.45,4.7,True)
        elif name=="l18":
            lot(-21.33,.25,6.24,38.8)
            path(-21.57,-18.68,-21.57,21.21,2.7)
            deck.append((-19.88,.41,4.08,23.2))
            path(-21.21,0.,-27.76,0.,3.38)
        elif name=="l25":
            lot(0.,20.2,48.46,5.34)
            lot(-39.52,13.04,31.43,7.44)
            lot(39.58,15.34,32.73,6.88)
            lot(0.,27.99,119.7,10.54,True)
            lot(-40.68,20.54,33.12,7.94,True)
            lot(40.21,21.24,32.6,5.16,True)
            for u in (-52.4,52.4):
                path(u,28.,u,35.23,6.16,True)
        elif name in ("l23","l25a"):
            for u,base in ((-14.5,-13.26),(12.2,-4.18)) if name=="l23" else ((-7.,5.04),(19.2,12.38)):
                s = 1 if name=="l25a" else -1
                path(u,base,u,base+s*5.56,2.37)
                path(u-11.,base+s*5.56,u+7.,base+s*5.56,2.26)
                deck.append((u,base+s*1.21,4.67,3.14))
        elif name=="l35a":
            path(-33.,20.6,35.,20.6,2.12)
            path(.25,4.1,.25,30.65,3.42)
            for u in (-27.,27.):
                path(u,3.51,u,20.6,1.66)
        elif name=="l35":
            path(-46.4,12.,47.5,12.,3.82,True)
            for u in (-37.65,17.8,44.22):
                path(u,12.4,u,34.,2.4)
        elif name=="l35m":
            lot(0.,14.1,21.82,6.44)
            path(-6.42,14.4,-6.42,30.77,2.66)
        elif name=="l35b":
            lot(.13,11.44,20.56,6.5)
            path(6.,12.4,6.,27.1,2.33)
        elif name=="l39":
            lot(-10.2,6.32,39.32,9.6)
        elif name=="l41a":
            # Passage behind the brick corner pavilion.
            path(-20.6,5.9,26.,5.9,2.1)
            path(-7.4,14.1,1.2,6.4,2.1)
            path(26.,5.9,27.6,13.6,2.1)
        elif name=="l40":
            path(1.11,9.34,1.28,56.67,4.7)
            path(-32.8,37.74,32.4,37.74,2.52)
            for u in (-8.,9.):
                path(u,17.4,u,36.2,1.62)
            lot(1.3,14.77,28.2,14.81)
        elif name=="l41":
            lot(-.17,19.1,27.61,10.35)
            lot(-.34,28.5,28.58,8.31,True)
        elif name in ("l43","l71","l73","l77","l45","l47","t26","t27","t28","t29"):
            lot(.11,(v+WALKS[name])*.5+.32,w+1.,WALKS[name]-v+.51)
        elif name=="l46":
            for u in (-26.15,26.21):
                lot(u,12.21,3.8,43.04,True)
            for u in (-32.9,32.7):
                path(u,-22.3,u,22.17,2.14)
                path(u*.89,-18.8,u*.89,32.36,4.31,True)
            path(-32.9,-19.11,32.7,-19.11,3.04)
            path(-29.1,-15.31,29.5,-15.31,4.42,True)
        elif name=="l48":
            lot(.2,10.88,30.32,8.8)
            lot(2.9,19.51,41.25,9.38,True)
        elif name=="l52":
            lot(-6.34,.87,6.42,8.05)
            path(-9.24,2.4,-12.,5.27,2.51)
        elif name=="l57":
            tiles.extend(PLAZA)
            # The pavement ends on the lawn on the aerial picture. A trodden
            # line runs on round the corner of No. 55, its width is estimated.
            paths.append(([(-9.5,1062.2),(-4.2,1059.6),(2.,1056.4),(9.4,1057.2)],2.1))
            paths.append(([(9.4,1055.6),(9.2,1064.),(11.6,1069.),(17.6,1071.6)],2.1))
            deck.append((-2.,15.4,9.3,4.5))
        elif name=="l61":
            for u,start,z in ((-62.,-7.5,-1.),(61.,-4.1,1.5)):
                path(u,z,0.,25.8,2.1)
                path(u,start-13.7,0.,4.1,2.31)
        elif name=="k48":
            path(-m-.54,15.4,m+.41,15.4,4.28,True)
            for u in DOORS[name]:
                path(u,8.3,u,15.7,2.36)
            for u in (-56.11,-29.6,13.59,38.36,76.21):
                lot(u,12.28,11.5,4.36,True)
        elif name=="k44":
            path(-m-1.,-11.78,m+1.,-11.78,4.33,True)
            for u in (-48.8,-18.4,15.6,48.9):
                lot(u,-15.1,19.1,4.68,True)
    paths.extend((line,2.2) for line in pavements(sites))
    return tiles,paths,pads,lanes,decks

def _grade(sites,terrain,X,Z,step,decks):
    for name,b in sites.items():
        x,z,w,d,a = b["sov_frame"]
        raised = list(decks[name])
        if name in ("l32","l49","l47","l45","t28","t29","l48","l52"):
            raised.append((0.,0.,w+2.5,d+2.5))
        if name in ("l30","t26","l28","t27","t29","t28","l45","l47"):
            raised.append((0.,d*.5+1.91,w+.33,4.52))
        if name=="l52":
            raised.append((-6.34,1.04,7.23,7.26))
        if name=="l48":
            raised.append((0.,7.86,w+1.,5.74))
        if name=="l25":
            # Broad retaining terrace below the furniture shop. The old
            # 5 m drop crossed the left-hand parking aisle.
            raised.extend([(0.,4.,w+3.,36.42),(.18,22.58,108.1,5.27)])
        if not raised:
            continue
        r = hypot(w,d)*.5+17.
        l,t=max(0,int((x-X-r)//step)),max(0,int((z-Z-r)//step))
        j,i=min(terrain.shape[0],int((z-Z+r)//step)+2),min(terrain.shape[1],int((x-X+r)//step)+2)
        if i<=l or j<=t:
            continue
        g=terrain[t:j,l:i]
        zz,xx=np.ogrid[t:j,l:i]
        dx,dz=xx*step+X-x,zz*step+Z-z
        u,v=dx*cos(a)+dz*sin(a),dz*cos(a)-dx*sin(a)
        k=np.zeros_like(u)
        for cx,cz,width,depth in raised:
            dist = np.hypot(np.maximum(abs(u-cx)-width*.5,0),
                            np.maximum(abs(v-cz)-depth*.5,0))
            spread = step*.5+2.64
            if name in ("t26","t27","l28","l30","l45","l47","t28","t29"):
                spread = 8.31
            if name in ("t26","t27"):
                spread = 5.  # Tukaya by the square: the bank ends on the lawn
            if name=="l25":
                # The grade continues gently to the left-hand access
                # road but does not touch the tower behind the block.
                spread = 9.84 + 23.1*np.clip((v-11.)/15.,0.,1.)
            np.maximum(k,np.clip(1.-dist/spread,0,1),out=k)
        g+=(b["y"]-g)*k*k*(3.-2.*k)


# Small semicircular iron pergola at the head of Tukaya's pedestrian
# section, opposite the Palace of Culture. The steps are walkable geometry.
_ALLEE = [159.22,887.08,0.,0.,-.839]


def _entrance(terrain,X,Z,step):
    x,z,_,_,angle = _ALLEE
    l,t=int((x-X-38.)/step),int((z-Z-26.)/step)
    n=int(81./step)
    zz,xx=np.ogrid[t:t+n,l:l+n]
    dx,dz=xx*step+X-x,zz*step+Z-z
    u,v=dx*cos(angle)+dz*sin(angle),dz*cos(angle)-dx*sin(angle)
    patch=terrain[t:t+n,l:l+n]
    # Transition to the continuous pavement starts just behind the four
    # risers. Keep the centre under the paving stones, with two broad side
    # strips joining the existing approaches to the shops.
    fall=np.maximum(np.maximum(abs(u)-12.91,-v-1.42),v-10.68)
    weight=np.clip(1.-fall/5.53,0.,1.)
    rise=np.clip((v-1.61)/3.48,0.,1.)
    # On the level of the streets by the square: numbers 45 and 29 stand at 12.8 and 13.3.
    target=12.8+.544*rise
    patch+=(target-patch)*weight*weight*(3.-2.*weight)


def _everest(terrain,X,Z,step):
    """Continue the graded apron across both lanes at the shopping centre."""
    x,z,_,_,angle = _sites["l25"]["sov_frame"]
    l,t=int((x-X-132.)/step),int((z-Z-132.)/step)
    n=int(265./step)
    zz,xx=np.ogrid[t:t+n,l:l+n]
    dx,dz=xx*step+X-x,zz*step+Z-z
    u,v=dx*cos(angle)+dz*sin(angle),dz*cos(angle)-dx*sin(angle)
    patch=terrain[t:t+n,l:l+n]
    # The road climbs diagonally along the storefront. Keep the crossfall
    # low over the traffic lanes, distributing the rise between both verges.
    across=v-(33.86+.041*u)
    apron=np.clip((across+12.)/7.,0.,1.)
    taper=np.maximum((abs(u)-50.)/49.,np.maximum((-across-6.)/7.,(across-6.)/29.))
    weight=np.clip(1.-taper,0,1)
    target=_sites["l25"]["y"]+apron*(u*.0224-.36)
    patch+=(target-patch)*weight*weight*(3.-2.*weight)


# The brick pavilion with two white caps at the corner of the market is not on
# the map. Its place follows from two panoramas (54.59983 52.44995 and
# 54.60002 52.45027): right at the kerb, 20 by 7 m.
PAVILION = [280.4,752.6,20.,7.2,2.325593]
OFFICE = [548.62,431.35,61.9,17.,-.827]


def _pads(terrain,X,Z,step):
    """Level ground before the steps of no. 12 and under the shop."""
    for f,cu,cv,w,d,y,fade in ((OFFICE,32.3,-21.4,3.4,12.4,-3.08,3.4),
                               (MAYAK,0.,1.,15.,8.,None,4.5)):
        x,z,_,_,a = f
        zz,xx = np.mgrid[:terrain.shape[0],:terrain.shape[1]]
        dx,dz = xx*step+X-x,zz*step+Z-z
        u,v = dx*cos(a)+dz*sin(a)-cu,dz*cos(a)-dx*sin(a)-cv
        dist = np.hypot(np.maximum(abs(u)-w*.5,0),np.maximum(abs(v)-d*.5,0))
        if y is None:
            y = float(terrain[dist==0].mean())
        k = np.clip(1.-dist/fade,0,1)
        terrain += (y-terrain)*k*k*(3.-2.*k)


def _corner_works(stone,paved,dirt,mask):
    clear = 1.-mask([_box(PAVILION,0.,.35,20.6,7.9)])
    for a in (stone,paved,dirt):
        a *= clear
    # Way in to the oil company from the boulevard, on the aerial picture.
    m = mask([_box(OFFICE,33.4,-21.4,5.2,12.)])*(1.-paved)
    np.maximum(stone,m,out=stone)
    m = mask([_box(MAYAK,.3,6.8,15.4,8.6)])*(1.-paved)
    np.maximum(stone,m,out=stone)
    pits = mask([_box(OFFICE,u,6.7,1.7,1.7) for u in SPRUCES])
    for a in (stone,paved,dirt):
        a *= 1.-pits
    dirt[:] = np.maximum(dirt,pits*.6)


def grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    tiles,paths,pads,lanes,decks = _works(_sites)
    if "l45" in _sites:
        tiles.append(_box(_ALLEE,.95,4.14,31.7,17.92))
        for x in (-7.12,8.74):
            paths.append(([_at(_ALLEE,x,10.),_at(_ALLEE,x,32.24)],2.55))
    _grade(_sites,hgt,X0,Z0,gx[0,1]-gx[0,0],decks)
    if "l45" in _sites:
        _entrance(hgt,X0,Z0,gx[0,1]-gx[0,0])
    if "l14" in _sites:
        _pads(hgt,X0,Z0,gx[0,1]-gx[0,0])
    if "l25" in _sites:
        _everest(hgt,X0,Z0,gx[0,1]-gx[0,0])
    m = mask(pads,lanes)
    np.maximum(paved,m,out=paved)
    dirt *= 1.-m
    stone *= 1.-m
    stone *= 1.-mask([],[(line,4.6) for line in LAWNS])
    m = mask(tiles,paths)
    np.maximum(stone,m*(1.-paved),out=stone)
    dirt *= 1.-m
    if "l45" in _sites:
        _corner_works(stone,paved,dirt,mask)


def foundations(terrain,X,Z,DX,buildings):
    sites = _houses(buildings)
    for key,y in _OUTER.items():
        if key in sites:sites[key]["y"] = y
    for way,(_,y) in _EDGE.items():
        if SITES[way][0] in sites:
            sites[SITES[way][0]]["y"] = y
    _grade(sites,terrain,X,Z,DX,_works(sites)[-1])


def outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL):
    tiles,paths,pads,lanes,_ = _works(_houses(buildings))
    m = mask(pads,lanes)
    np.maximum(road,m,out=road)
    np.minimum(trail,255-m,out=trail)
    np.minimum(walk,255-m,out=walk)
    np.minimum(walk,255-mask([],[(line,5.6) for line in LAWNS]),out=walk)
    # Pavements of 2.2 m get lost between the 2 m cells of the outer map.
    m = mask(tiles,[(line,3.2 if 2.<w<2.3 else w) for line,w in paths])
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-m,out=trail)


# Distance from centre, species, size, sequence of individual trees
# along the facade. -1 is the custom pollarded lime, with a whitewashed
# foot. Preserve the actual openings in front of stairs and shopfronts.
ROWS = {
    "l14":(12.1,2,.87,(-33.72,-27.1,-21.6,2.4,16.,24.86,33.)),
    "l19":(10.3,4,.83,(-7.3,2.7)),
    "l21a":(12.9,3,.5,()),
    "l10":(12.9,3,.5,()),
    "l20":(22.8,-1,1.,(1.5,5.4,9.3,12.8)),
    "l22":(15.42,-1,1.,(-14.6,-10.1,.12,4.53,9.3,14.4)),
    "m2":(14.53,-1,1.,(-13.7,-8.7,-3.6,7.63,12.64)),
    "l24":(14.91,3,1.,(-26.04,-14.2,5.7,11.4)),
    "l26":(15.47,3,1.14,(-14.72,-4.77,3.8,9.59,15.46)),
    "l27":(14.53,6,1.2,(-11.,-4.5,2.44,10.1)),
    "l27b":(13.13,6,1.29,(-9.24,-3.19,3.3,8.85)),
    "l28":(17.22,3,1.07,(-15.73,-10.26,-4.64,10.62,16.25)),
    "l30":(15.28,3,.98,(-15.6,-10.43,2.7,10.37,16.22)),
    "l32":(14.37,3,1.04,(-31.,-26.,-15.,-8.,-2.,5.,12.,18.,24.,30.)),
    "l34":(14.33,3,1.03,(-31.,-25.,-18.,-10.,-3.,5.,19.,25.,31.)),
    "l35":(18.9,4,.91,(-46.,-40.,-31.4,-17.21,-10.2,-4.9,3.21,11.3,21.6,28.,34.5,43.)),
    "l35m":(25.1,-1,1.,(-10.,-1.42,4.6,9.95)),
    "l35b":(18.6,-1,1.,(-9.8,-5.27,-.88,3.98,9.3)),
    "l36":(14.1,3,1.1,(-30.8,-24.41,-18.,-10.,-3.1,2.56,9.7,15.4,25.3,31.4)),
    "l38":(12.84,3,.98,(-24.,-17.5,-11.2,-4.8,5.9,13.,19.8,25.44)),
    "l39":(18.84,3,1.1,(-57.,-51.,-44.5,-37.4,-30.1,-24.11,-10.57,2.,10.79,18.16,24.4,31.,39.4,47.26,55.)),
    "l40":(44.6,3,1.,(-41.,-35.6,-30.,-24.5,-19.,-13.4,-8.,8.4,13.7,19.2,24.6,30.,35.5,41.)),
    "l43":(14.51,3,.98,(-32.,-25.,-18.,4.2,21.,32.5)),
    "l44":(16.2,-1,1.,(-26.,-22.4,-18.8,-15.2,-11.5,-7.9,-4.3,9.4,13.,16.7,20.4)),
    "l45":(15.1,3,.84,(-20.3,-6.23,.54,14.1,20.44)),
    "l47":(15.91,3,.92,(-18.38,-2.6,2.72,15.93)),
    "l48":(14.8,-1,1.,(-13.1,-.3,7.3,12.44)),
    "l49":(14.46,3,1.02,(-18.8,-10.64,-4.22,6.15,12.2,18.57)),
    "l53":(15.46,3,.92,(-31.71,-25.,-12.72,-6.12,12.81,20.86,27.22,32.3)),
    "l56":(16.14,-1,1.,(-16.,-11.,-5.22,6.3,12.29,17.53)),
    "l71":(14.83,3,1.03,(-15.84,-5.3,1.,7.14,15.82)),
    "l73":(15.17,3,.92,(-24.6,-18.,-11.28,4.97,11.49,17.6,25.01)),
    "l77":(14.78,3,1.04,(-15.5,-6.7,.53,11.2,16.51)),
    "l81":(22.3,-1,1.,(-12.5,-8.7,-4.9,-1.,2.9,6.9,10.8,14.8,18.7,22.5)),
    "l85":(13.6,-1,1.,(-46.8,-42.6,-26.6,-22.2,-18.,-13.4,-9.4,7.6,11.2,18.6,22.6,28.,35.,39.)),
    "l93":(15.34,-1,1.,(-13.2,-.91,5.,11.93)),
    "t26":(13.32,3,1.03,(-57.,-51.,-45.,-30.,-22.,-16.,-10.,.15,8.61,15.8,23.1,37.5,44.,51.,56.)),
    "t27":(15.38,3,1.1,(-56.,-50.,-34.,-27.,-20.,-10.,-3.,4.,11.,17.,29.,36.,51.)),
    "t28":(20.61,3,1.09,(-32.,-25.,-12.4,-5.7,7.2,15.,27.1,32.22)),
    "t29":(18.5,3,.97,(-30.,-17.3,-12.1,.65,6.66,13.2,26.3,30.84)),
    "d3":(13.52,-1,1.,(-12.4,-7.5,-2.5,3.4,8.96,12.81)),
    "d4":(12.82,-1,1.,(-12.41,-7.22,-1.7,3.3,8.45,13.)),
    "d5":(16.3,3,1.02,(-9.82,-5.23,.6,5.43,10.26)),
    "d6":(14.5,3,.99,(-9.55,-4.62,.73,5.39,10.42)),
    "d7":(13.07,3,.94,(-12.42,-7.7,-3.21,3.1,8.75,12.9)),
    "d8":(12.7,3,.98,(-12.43,-7.1,-1.63,3.11,8.97,13.14)),
    "k44":(14.8,0,1.,(-58.,-45.,-36.,-27.,-15.3,-5.43,6.3,15.6,29.3,40.,52.2,61.)),
    "k48":(12.47,2,.78,(-83.4,-77.5,-65.6,-50.76,-38.7,-22.87,-12.2,-5.3,7.7,20.5,26.3,42.4,57.7,65.2,81.1)),
}


# Second rows on the central part of Leningradskaya, from the panoramas:
# clipped limes along the kerb, a pair of birches, an apple tree.
MORE = [
    ("l20",22.5,3,1.06,(-9.,-15.,-21.)),("l20",18.4,6,1.2,(-2.,)),
    ("l24",13.2,-1,1.,(.6,-5.4,17.6)),
    ("l43",14.6,0,.96,(-.6,9.2)),("l43",13.4,-1,1.,(14.5,26.4)),
    ("l39",21.8,-1,1.,(-56.,-50.6,-45.,-39.8,-34.4,-29.,-22.,-16.4,-11.,-5.4,5.,10.4,15.8,21.,26.4,35.,40.4,46.)),
    ("l39",12.3,3,.96,(-55.,-48.,-41.,-34.,14.,21.,28.,36.,44.,52.)),
    ("l35",25.8,-1,1.,(-44.4,-32.,-26.,-14.,-7.6,-3.2,1.2,9.4,14.6,24.,31.,39.)),
]
# Old limes on both sides of the western pavements.
MORE += [
    ("l32",17.6,3,1.02,(-28.5,-23.,-17.4,-12.,-6.4,-.8,4.6,10.,15.6,21.,26.6,32.)),
    ("l34",17.8,3,1.02,(-33.,-27.6,-22.,-16.6,-11.,-5.6,0.,8.,13.4,19.,24.4,30.)),
    ("l36",17.4,3,1.02,(-31.,-25.6,-20.,-14.6,-9.,-3.6,1.8,7.2,17.,22.4,28.)),
    ("l38",13.4,6,1.25,(-20.6,-14.6,-7.8,9.4)),
    ("l53",18.4,3,1.05,(-31.,-25.6,-14.,.6,9.6,15.2,20.8,26.4,32.)),
    ("l49",15.6,3,1.,(-19.,-13.2,-7.4,15.)),("l49",15.4,0,.95,(8.6,)),
    ("l71",15.8,3,1.04,(-13.4,-8.2,-2.8,3.6,9.,14.4)),
    ("l73",17.2,3,1.04,(-27.,-21.6,-15.,-9.6,-4.,1.6,7.,12.4,18.,23.4)),
    ("l77",14.,3,1.02,(-13.,-8.,-3.4,6.,11.)),
    ("l40",50.9,3,.98,(-43.,-38.,-32.6,-27.,-21.6,-16.,-10.6,-5.,5.4,11.,16.4,22.,27.4,33.,38.4,43.6)),
    ("l61",24.6,3,1.06,(-52.,-46.4,-41.,-35.4,-30.)),("l61",28.,3,1.06,(-10.,-4.4,1.,6.6,12.)),
    ("l44",16.2,3,.72,(-.4,)),
]
# Single trees, east and south coordinates: spruces inside the railings of
# no. 57 and at the gymnasium of the school, two birches by its path.
SOLO = [("l57",x,z,2,s) for x,z,s in [(-44.4,1124.2,.5),(-41.2,1126.6,.46),(-38.3,1127.7,.49),
        (-34.,1132.4,.57),(-29.7,1137.2,.53),(-26.2,1141.,.45)]]
SOLO += [("l40",x,z,k,s) for x,z,k,s in [(-355.4,1018.6,0,.95),(-357.6,1016.9,0,.9),(-356.,1026.4,2,.72),
        (-355.6,1032.6,2,.76),(-355.4,1039.,2,.7),(-343.6,1026.4,2,.66),(-338.8,1023.8,2,.6),
        (-318.4,1023.,2,.7),(-316.6,1030.,2,.72),(-315.6,1037.,2,.68)]]
# Old limes by the gate of no. 57 beside no. 55.
SOLO += [("l53",.6,1051.3,3,1.06),("l53",4.2,1047.4,3,1.02),("l53",8.2,1043.2,3,1.06)]
# Two clipped limes at the same gate.
GATE_LIMES = [("l57",-2.2,1053.6),("l57",-1.2,1055.4)]
# No shelter here on the panorama from no. 34, it is across the road at no. 53.
BARE_STOP = (5.4,1024.2)
# A lime cut into one tall ball stands before the gable of no. 44.
BALLS = [("l44",5.2,16.)]

# Kerbside walks which the panoramas do not show: a lawn with trees lies
# between the road and the pavement at the houses. Middle line of each strip.
LAWNS = [
    [(90.3,953.6),(74.6,970.7)],[(46.8,1001.9),(-3.3,1055.4)],
    [(76.9,949.7),(55.6,972.2),(34.7,994.8),(-20.5,1053.6),(-61.6,1095.9)],
    [(-104.,1106.8),(-160.6,1108.9)],
    [(-196.,1123.4),(-385.,1130.2)],[(-404.,1130.9),(-464.,1133.1)],
    [(-491.,1134.1),(-531.,1135.5)],[(-541.5,1135.9),(-584.,1137.4)],[(-601.,1138.),(-640.,1139.4)],
    [(-498.,1120.9),(-541.,1122.4)],
]
# Pavements along those houses in one line, for the gaps between plots.
LINKS = (("l49",1,"l53",-1),("l32",-1,"l34",1),("l34",-1,"l36",1),("l71",1,"l73",-1),("l73",1,"l77",-1))


def lawn(q,margin=0.):
    return any(_along(q.real,q.imag,a,b)<1.5+margin for r in LAWNS for a,b in zip(r,r[1:]))


def pavements(sites):
    """Centre lines of the walks that replace the strips above."""
    lines = []
    for a,s,b,e in LINKS:
        if a in sites and b in sites:
            f,g = sites[a]["sov_frame"],sites[b]["sov_frame"]
            lines.append([_at(f,s*f[2]*.5,WALKS[a]),_at(g,e*g[2]*.5,WALKS[b])])
    return lines


def strolls(houses):
    """Walking lines for footpaths.py along the western pavements."""
    sites = {b["sov"]:b for b in houses if "sov" in b}
    for row in (("l49","l53"),("l36","l34","l32"),("l71","l73","l77"),("l81",),("l85",),("l44",)):
        line = []
        for name in row:
            f = sites[name]["sov_frame"]
            line += [_at(f,s*(f[2]*.5-.6),WALKS[name]) for s in (-1,1)]
        yield "Leningradskaya west",line


# Round paved court of no. 57 with its two arms, and the open corner.
PLAZA = [
    [(-31.5+12.2*cos(k*pi/14),1115.4+12.2*sin(k*pi/14)) for k in range(28)],
    [(-27.4,1092.1),(-22.6,1087.8),(-17.4,1099.4),(-12.6,1115.),(-21.4,1108.)],
    [(-27.4,1128.),(-21.7,1127.),(-21.7,1138.8),(-14.4,1149.2),(-17.4,1150.5),(-27.8,1139.7)],
    [(-51.6,1101.6),(-43.8,1107.7),(-42.9,1118.9),(-48.6,1128.),(-58.9,1114.6),(-59.4,1110.7)],
]
RAILS57 = [(-45.5,1121.9),(-42.1,1117.6),(-42.1,1112.),(-43.2,1109.),(-40.1,1105.9),(-13.9,1075.7),(-5.3,1065.3)]


def _court(x,z):
    """Inside the railings of no. 57."""
    p = [*RAILS57,(20.,1090.),(22.,1125.),(-11.8,1159.1)]
    inside = False
    for (a,b),(c,d) in zip(p,p[1:]+p[:1]):
        if (b>z)!=(d>z) and x<a+(z-b)*(c-a)/(d-b):
            inside = not inside
    return inside or _along(x,z,(-45.5,1121.9),(-11.8,1159.1))<7.4


# Spruces between the pavement and the front of no. 12.
SPRUCES = (-26.,-21.6,-16.,-12.6,-8.6,-4.2,.8,4.,8.,13.6,18.6)

# Verges where only the trees above belong: centre, angle, then the extent
# along and across, in metres.
VERGES = [
    (349.62,623.098,-.813593,-24.,22.,10.,29.), (305.106,682.656,-.828593,-17.,18.,8.,21.),
    (291.818,684.287,.741593,-15.5,17.,7.,25.), (261.45,727.687,-.828593,-28.,28.,8.,18.6),
    (251.783,804.5,2.319593,-35.,35.,8.,17.), (406.787,645.468,2.315,-59.,58.,19.9,28.),
    (547.42,513.877,2.318,-50.,50.,21.6,31.6), (548.62,431.35,-.827,-32.,32.,0.,13.),
    (387.,723.,2.671,-7.,25.,-11.,11.),
]


# Young limes with conical heads in one row along the kerb. Ends of the rows
# from the aerial picture, first building of each row draws it.
CONES = [
    ("l10",(642.8,340.6),(721.,254.5)),("l29",(694.4,321.6),(742.7,271.4)),
    ("l31",(642.5,368.4),(682.3,335.5)),
    ("l23",(872.5,143.),(891.5,139.6)),
    ("l23",(902.,137.9),(957.3,130.9)),("l21a",(961.,129.2),(995.3,124.6)),
]
# Shop "Mayak" by the pines, opposite no. 21.
MAYAK = [1046.5,85.8,14.6,5.4,-.1]


def _along(x,z,a,b):
    a,b,q = complex(*a),complex(*b),complex(x,z)
    s = min(max(((q-a)*(b-a).conjugate()).real/abs(b-a)**2,0.),1.)
    return abs(q-a-(b-a)*s)


# Belt of tall pines between the road and the park, centre line and depth.
PINES = [((926.,92.),(1037.,82.),15.),((1057.,78.),(1118.,73.),9.)]


def _pines(free,claimed,occupied):
    rng = np.random.default_rng(2024)
    trees = []
    for a,b,half in PINES:
        a,b = complex(*a),complex(*b)
        e = (b-a)/abs(b-a)
        for i in range(int(abs(b-a)/5.6)+1):
            for j in range(int(2*half/6.)+1):
                q = a+e*(i*5.6+rng.uniform(-1.5,1.5)+(j%2)*2.8)+1j*e*(-half+j*6.+rng.uniform(-1.3,1.3))
                x,z = q.real,q.imag
                if verge(q) or not free(x,z) or occupied.query([x,z])[0]<2.6:
                    continue
                if any((x-p)**2+(z-r)**2<9. for p,r in claimed):
                    continue
                claimed.append((x,z))
                trees.append((x,z,1,rng.uniform(.88,1.16)))
    return trees


def _cones(sites,free,claimed):
    rng = np.random.default_rng(1910)
    for name,a,b in CONES:
        if name not in sites:
            continue
        n = max(1,round(hypot(b[0]-a[0],b[1]-a[1])/3.95))
        row = sites[name].setdefault("ks_cones",[])
        for i in range(n+1):
            x = a[0]+(b[0]-a[0])*i/n+rng.uniform(-.25,.25)
            z = a[1]+(b[1]-a[1])*i/n+rng.uniform(-.25,.25)
            if not free(x,z) or any((x-p)**2+(z-q)**2<6. for p,q in claimed):
                continue
            claimed.append((x,z))
            tall = rng.uniform(6.2,7.9) if name=="l29" else rng.uniform(5.4,7.4)
            row.append([round(x,2),round(z,2),round(tall,2)])


def verge(q):
    u = (q-complex(*MAYAK[:2]))*complex(cos(MAYAK[4]),-sin(MAYAK[4]))
    if abs(u.real)<11. and -5.<u.imag<24.:
        return True
    if lawn(q,1.2) or -60.<q.real<20. and 1060.<q.imag<1165. and _court(q.real,q.imag):
        return True
    if any(_along(q.real,q.imag,a,b)<(9.5 if n in ("l23","l21a","l29") else 6.8) for n,a,b in CONES):
        return True
    for x,z,a,p,q1,r,s in VERGES:
        v = (q-complex(x,z))*complex(cos(a),-sin(a))
        if p<v.real<q1 and r<v.imag<s:
            return True
    return False


def _more(sites,free,claimed):
    """Extra rows of the verges. Trees are kept apart from the first rows."""
    trees = []
    rng = np.random.default_rng(1055)
    rows = [(sites[n]["sov_frame"],sites[n],*r) for n,*r in MORE if n in sites]
    if "l14" in sites:
        rows.append((OFFICE,None,6.7,2,.86,SPRUCES))
    for f,b,v,kind,scale,row in rows:
        for u in row:
            for delta in (0.,-.85,.81,-1.56,1.48):
                x,z = _at(f,u,v+delta)
                if not free(x,z) or any((x-a)**2+(z-c)**2<5.3 for a,c in claimed):
                    continue
                claimed.append((x,z))
                if kind<0:
                    b.setdefault("ks_limes",[]).append([round(x,2),round(z,2)])
                else:
                    trees.append((x,z,kind,scale*rng.uniform(.91,1.08)))
                break
    return trees


# Houses behind the old limes with dense yellow-green crowns.
OLD = ("l34","l36","l38","l61","l71","l73")


def _old_limes(sites,trees,free=None):
    """Mark those limes, their lower crown is filled in by sovetskaya.gd."""
    for name in OLD:
        if name in sites:sites[name].pop("ks_old",None)
    for i,(x,z,kind,scale) in enumerate(trees):
        if kind!=3:continue
        for name in OLD:
            if name not in sites:continue
            a,c,w,_,r = sites[name]["sov_frame"]
            u,v = (x-a)*cos(r)+(z-c)*sin(r),(z-c)*cos(r)-(x-a)*sin(r)
            if abs(u)<w*.5+6. and 0.<v<30.:
                # Half of the row is thinner, and the spacing is uneven.
                h = np.mod(sin(x*12.9898+z*78.233)*43758.5453,1.)
                scale *= .66+.14*h if h<.55 else .86+.1*h
                step = 1.7*(np.mod(h*7.13,1.)-.5)
                p,q = x+step*cos(r),z+step*sin(r)
                if free is None or free(p,q):
                    x,z = p,q
                trees[i] = (x,z,kind,scale)
                sites[name].setdefault("ks_old",[]).append([round(float(x),2),round(float(z),2),round(float(scale),3)])
                break


def _long_grass(sites,free):
    """Uncut grass of the verges seen on the panoramas between road and
    pavement. Each tuft is kept with the nearest house."""
    rng = np.random.default_rng(3027)
    lines = [(row,1.9) for row in LAWNS]
    lines += [([p,q],2.4) for name,p,q in CONES if name=="l29"]
    if "l24" in sites:
        f = sites["l24"]["sov_frame"]
        lines.append(([_at(f,-27.,15.2),_at(f,27.,15.2)],1.9))
    names = [n for n in sites if n in WALKS or n in ("l57","l61","l40")]
    for b in sites.values():
        b.pop("ks_grass",None)
    if not names:
        return
    mid = np.array([sites[n]["sov_frame"][:2] for n in names])
    for row,half in lines:
        for a,b in zip(row,row[1:]):
            a,b = complex(*a),complex(*b)
            long = abs(b-a)
            for _ in range(int(long*half*2.*2.6)):
                q = a+(b-a)*rng.random()+1j*(b-a)/long*rng.uniform(-half,half)
                x,z = q.real,q.imag
                if not all(free(x+i,z+j) for i in (-.6,.6) for j in (-.6,.6)):
                    continue
                name = names[int(np.argmin(np.hypot(mid[:,0]-x,mid[:,1]-z)))]
                sites[name].setdefault("ks_grass",[]).extend([round(x,1),round(z,1)])


def _plant(sites,tr,free):
    """Treat large commercial forecourts and the cottage gates separately."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(195711)
    keep = np.ones(len(tr),bool)
    for name,b in sites.items():
        b.pop("ks_limes",None)
        b.pop("ks_cones",None)
        b.pop("ks_balls",None)
        x,z,w,d,a = b["sov_frame"]
        r = max(hypot(w,d)*.5+17.,38.)
        idx = np.flatnonzero((abs(tr[:,0]-x)<r)&(abs(tr[:,1]-z)<r))
        dx,dz = tr[idx,0]-x,tr[idx,1]-z
        u,v = dx*cos(a)+dz*sin(a),dz*cos(a)-dx*sin(a)
        if name.startswith("v"):
            a,z,length,gate = b["sov_gate"]
            u,v = dx*cos(a)+dz*sin(a),dz*cos(a)-dx*sin(a)
            keep[idx[(abs(u)<length*.5+1.)&(abs(v-z)<1.76)]] = False
            keep[idx[(abs(u-gate)<2.64)&(abs(v-z)<4.2)]] = False
            continue
        near = d*.5
        limit = ROWS.get(name,(0,))[0]+2.16
        if name in ("l16","l25","l41","l41a"):
            limit = {"l16":28.6,"l25":34.1,"l41":30.53,"l41a":13.6}[name]
        if name=="l57":
            limit = 27.
        if name in ("l25","l39"):
            near = 8. if name=="l25" else 2.67
        if name=="l52":
            keep[idx[(abs(u)<w*.5+2.3)&(abs(v)<d*.5+3.46)]] = False
        if name=="l16":
            keep[idx[(abs(v)<19.)&(u>15.)&(u<31.)]] = False
        if limit>near:
            keep[idx[(abs(u)<w*.5+.7)&(v>near-1.)&(v<limit)]] = False
        for u0,base,width,depth in PORCH.get(name,()):
            keep[idx[(abs(u-u0)<width*.5+1.2)&(v>base)&(v<base+depth+2.2)]] = False
    if "l14" in sites:
        keep &= ~np.array([verge(complex(x,z)) for x,z in tr[:,:2]])
    if "l57" in sites or "l49" in sites:
        near = (abs(tr[:,0]+270.)<400.)&(tr[:,1]>930.)&(tr[:,1]<1165.)
        for i in np.flatnonzero(near&keep):
            x,z = tr[i,:2]
            keep[i] = not (lawn(complex(x,z),.9) or "l57" in sites and _court(x,z))
        if "l40" in sites:
            keep &= ~((abs(tr[:,0]+349.)<12.)&(abs(tr[:,1]-1025.)<15.))
    occupied = cKDTree(tr[keep,:2])
    claimed,trees = [],[]
    for name,b in sites.items():
        if name not in ROWS and not name.startswith("v"):
            continue
        f = b["sov_frame"]
        if name.startswith("v"):
            # Individual garden trees behind the enclosure. No conifers
            # over the gate or across the service lane.
            _,v,length,gate = b["sov_gate"]
            kind = 2 if name in ("v6","v11","v19","v31","v39") else 6
            scale = .94 if kind==2 else 1.16
            row = [-np.sign(gate)*(length*.5-1.6)]
            v -= 2.14
        else:
            v,kind,scale,row = ROWS[name]
        for u in row:
            for delta in (0.,-.85,.81,-1.56,1.48):
                x,z = _at(f,u,v+delta)
                if clear_sight(complex(x,z)) or not free(x,z):continue
                if occupied.query([x,z],distance_upper_bound=2.63)[0]<2.63:continue
                if any((x-a)**2+(z-c)**2<6.57 for a,c in claimed):continue
                claimed.append((x,z))
                if kind<0:
                    b.setdefault("ks_limes",[]).append([round(x,2),round(z,2)])
                else:
                    trees.append((x,z,kind,scale*rng.uniform(.91,1.065)))
                break
    for name,u,v in BALLS:
        if name in sites:
            x,z = _at(sites[name]["sov_frame"],u,v)
            claimed.append((x,z))
            sites[name]["ks_balls"] = [[round(x,2),round(z,2)]]
    for name,x,z,kind,scale in SOLO:
        if name in sites:
            claimed.append((x,z))
            trees.append((x,z,kind,scale))
    for name,x,z in GATE_LIMES:
        if name in sites:
            claimed.append((x,z))
            sites[name].setdefault("ks_limes",[]).append([x,z])
    trees += _more(sites,free,claimed)
    _old_limes(sites,trees,free)
    _long_grass(sites,free)
    if "l14" in sites:
        _cones(sites,free,claimed)
        trees += _pines(free,claimed,occupied)
    return keep,np.asarray(trees,dtype=np.float32).reshape(-1,4)


def landscape(tr,way,bm,spots,X0,Z0):
    seats = [(p["x"],p["z"]) for p in spots]

    def free(x,z):
        i,j = int(x-X0),int(z-Z0)
        if min(i,j)<2 or i>=way.shape[1]-2 or j>=way.shape[0]-2:
            return False
        if way[j,i]>.36 or bm[j-1:j+2,i-1:i+2].max()>.22:
            return False
        return not any((x-a)**2+(z-b)**2<2.45 for a,b in seats)

    if "l45" in _sites:
        x,z,_,_,angle = _ALLEE
        dx,dz = tr[:,0]-x,tr[:,1]-z
        u,v = dx*cos(angle)+dz*sin(angle),dz*cos(angle)-dx*sin(angle)
        tr = tr[~((abs(u-.95)<16.55)&(v>-9.77)&(v<13.36))]
    keep,trees = _plant(_sites,tr,free)
    tr = np.vstack((tr[keep],trees))
    for center,rot,p,q,r,s in _VIEWS:
        uv = ((tr[:,0]+1j*tr[:,1])-center)*rot
        tr = tr[~((p<uv.real)&(uv.real<q)&(r<uv.imag)&(uv.imag<s))]
    return tr


def outer_trees(trees,road,walk,X,Z,PIXEL,sample):
    def free(x,z):
        i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
        if x>-1102. and x<1502. and z>-1252. and z<952.:
            return False
        return road[j,i]<80 and walk[j,i]<107

    keep,new = _plant(_sites,trees[:,[0,2,3,4]],free)
    if not new.size:
        return trees[keep]
    x,z,kind,scale = new.T
    yaw = np.random.default_rng(195712).uniform(0,2*pi,len(x))
    placed = np.column_stack((x,sample(x,z)-.135,z,kind,scale,yaw))
    return np.vstack((trees[keep],placed.astype("<f4")))

# LOS reservations are also read during separate road and lamp builds,
# when revise() has not run. Distances are local to the photographed
# entrance or to the waiting bay under the stop roof.
_SIGHT = [
    (159.22,887.08,-.839,-16.5,17.4,-9.6,13.4),
    (-628.11,1122.14,-.027,-11.2,10.73,-4.76,6.65),
    (485.84,487.01,-.822,-16.8,-3.15,7.3,18.9),
    (393.82,568.85,-2.398,-33.5,-18.31,-8.,-3.1),
    (426.37,516.18,.76,-16.9,17.3,15.,27.35),
    (831.96,206.2,2.328,-55.53,55.82,10.,30.6),
    (358.64,742.91,-2.383,-14.5,14.55,13.,32.6),
    (976.2,147.56,3.034,-7.3,7.4,6.7,18.2),
    (-8.33,1118.01,1.79,-7.2,7.24,2.9,23.27),
    (280.4,752.6,-.816,-13.,17.5,-5.2,5.6),
]
_VIEWS = [(complex(x,z),complex(cos(a),-sin(a)),p,q,r,s)
          for x,z,a,p,q,r,s in _SIGHT]


def clear_sight(q):
    for center,rot,p,q1,r,s in _VIEWS:
        z = (q-center)*rot
        if p<z.real<q1 and r<z.imag<s:
            return True
    return False


# Within the photographed off-street bays. The distribution is sparser
# than the maximum number of spaces, leaving gaps beside store entrances.
PARKING = {
    "l16":[(-10.8,24.3,1.535),(-7.74,24.36,1.589),(.11,24.32,-1.56),
           (7.18,24.27,1.563),(10.21,24.19,-1.527),(13.14,24.28,1.536),
           (24.74,-4.51,.045),(24.65,-1.54,-.076),(24.74,4.27,3.136)],
    "l25":[(-45.,20.3,1.557),(-41.91,20.31,1.552),(-36.11,20.39,-1.56),
           (-33.02,20.41,1.581),(-30.,20.26,1.572),(-27.01,20.4,-1.561),
           (-19.88,25.79,-1.578),(-16.94,25.77,-1.57),(-11.,25.78,1.558),
           (-7.92,25.73,1.606),(7.13,25.78,-1.554),(10.11,25.86,1.588),
           (16.14,25.65,-1.611),(19.11,25.66,1.519),(28.18,21.26,1.58),
           (34.,21.55,-1.536),(42.83,21.22,-1.61),(45.93,21.32,1.587)],
    "l41":[(-12.15,28.42,1.524),(-9.14,28.42,-1.584),(-6.14,28.31,1.594),
           (2.84,28.41,-1.547),(5.87,28.57,1.532),(11.79,28.37,-1.535)],
    "l48":[(-13.08,19.74,.067),(-6.72,19.67,-.049),(.33,19.64,.029),
           (8.37,19.75,3.133),(15.1,19.61,3.127)],
    "l46":[(-26.1,26.29,1.554),(-26.17,20.57,-1.61),(-26.39,7.55,1.576),
           (26.34,25.29,1.58),(26.42,18.94,-1.588),(26.23,7.52,1.579)],
    "k48":[(-59.56,12.11,.037),(-52.84,12.37,3.15),(-32.68,12.23,3.13),
           (-26.37,12.31,-.03),(10.31,12.28,.045),(16.98,12.16,3.135),
           (35.32,12.21,-.055),(41.29,12.19,.049),(75.01,12.18,3.132)],
}


def park(d,stalls,stops,zebra):
    from photo_kuibysheva import checked_stalls
    frames = {b["sov"]:b["sov_frame"] for b in d.core["houses"]+d.city["houses"] if "sov" in b}
    checked_stalls(d,stalls,stops,zebra,frames,PARKING,outer=True)
