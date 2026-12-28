"""Measured footprints, forecourts and planting, Kuybysheva and Shashina.

All coordinates are local metres. The positive v axis of a facade frame
points out of the side photographed from the road. Entrance positions run
left to right in that frame. See docs/kuibysheva.md for survey references.
"""
from math import cos, sin, hypot, pi

import numpy as np


# OSM way -> key, inhabited storeys, street face relative to rect, roof.
# Existing authored shops, mosaics and the boiler house remain independent.
SITES = {
    28965760: ("k6",   6,  1, "3371b2"),
    28965011: ("k7",   5,  1, "696d76"),
    28965751: ("k10",  5, -1, "a0473d"),
    31131659: ("k14",  2,  1, "704844"),  # also Shashina 5
    203485047:("k15",  2,  1, "84564d"),
    28952602: ("k15a", 5,  1, "727576"),
    28943875: ("k16",  2, -1, "644040"),
    28952607: ("k17",  2, -1, "694841"),
    28943877: ("k18",  1, -1, "7f9d90"),
    31127552: ("k21",  2,  1, "3d766a"),
    28938168: ("l13",  2, -1, "3d766a"),  # same corner as k21
    28943887: ("k22",  3,  1, "2b5599"),
    28938171: ("k23",  5,  1, "6e777d"),
    28943657: ("k24",  3, -1, "83433d"),
    28943650: ("k26",  2, -1, "854945"),
    28943658: ("k28",  1, -1, "9e9fa6"),
    28937196: ("k31",  2, -1, "c4523a"),  # Leningradskaya 37
    28937195: ("k33",  5, -1, "737477"),
    28937194: ("k35",  5, -1, "706d6d"),
    31127807: ("k37",  5,  1, "787774"),
    298745814:("k37a", 1,  1, "59565b"),
    28937829: ("k38",  5,  1, "766d65"),
    28937022: ("k42",  5,  1, "2c5191"),

    28952605: ("s1",   5, -1, "6b7278"),
    28952603: ("s1a",  5,  1, "676e7a"),
    79429114: ("s3",   3, -1, "aa4935"),
    28965010: ("s4",   5, -1, "726d69"),
    28965749: ("s6",   5, -1, "756e69"),
    89137686: ("s6a",  2, -1, "6e737a"),
    28943879: ("s7",   2, -1, "684340"),
    28965754: ("s8",   2, -1, "bfbdb3"),
    28965755: ("s8b",  2,  1, "a1a7aa"),
    28943881: ("s9",   2, -1, "704f46"),
    28965748: ("s10",  5,  1, "385e9a"),
    28943883: ("s11",  2, -1, "754a44"),
    28965744: ("s12",  2, -1, "2f568d"),
    28944091: ("s13",  4, -1, "34598f"),
    28944089: ("s15",  2, -1, "427567"),
    28944090: ("s15a", 5, -1, "627588"),
    28944092: ("s17",  1,  1, "64837c"),
    28944094: ("s17a", 1,  1, "8c5a51"),
    28965536: ("s18",  2,  1, "87625a"),
    28965542: ("s22",  3, -1, "b4513a"),
    30323411: ("s23",  4, -1, "974537"),
    28965528: ("s24",  3, -1, "445a89"),
    28965527: ("s26",  3,  1, "3657a1"),
    354228314:("s26a", 1,  1, "646873"),
    28994819: ("s29",  4, -1, "747578"),
    354557325:("s29a", 1,  1, "81483e"),
    28988454: ("s32",  2,  1, "3872bc"),
    28994999: ("s34",  2,  1, "3659a1"),
    28994929: ("s36",  2,  1, "4770a9"),
    28994930: ("s38",  3, -1, "744544"),
}

# Correct long map boxes to the eaves visible in the vertical image.
# Dimensions are masonry, before the ledges and balcony slabs are added.
RECT = {
    "k6":  (-167.65, 40.62, 16.63, 16.04, 3.116),
    "k7":  (-63.82, 75.31, 127.84, 12.35, .752),
    "k10": (-73.57, 127.55, 73.62, 12.55, .758),
    "k15a":(188.87, 199.86, 96.53, 12.62, -.812),
    "k16": (57.90, 244.47, 25.84, 11.81, .761),
    "k17": (136.25, 259.10, 35.41, 20.25, 3.907),
    "k18": (84.62, 275.62, 29.76, 17.45, .752),
    "s1":  (117.85, 109.14, 129.03, 12.38, -.813),
    "s4":  (38.19, 104.22, 118.24, 11.84, 2.326),
    "s6":  (-59.59, 210.14, 118.21, 11.88, 2.324),
    "s7":  (-15.45, 241.61, 25.89, 11.72, -.814),
    "s9":  (-50.36, 279.42, 26.02, 11.78, -.814),
}

# Stairwell centrelines measured on the map, projected onto the revised
# wall. They are allowed to be asymmetric, notably at the ends of No 7.
ENTRIES = {
    "k6":  (0.,),
    "k7":  (-53.73,-36.49,-21.33,-6.16,8.19,23.36,39.34,57.38),
    "k10": (-18.58,13.43),
    "k15a":(-37.60,-19.98,-5.63,9.14,23.49,41.12),
    "k16": (-8.63,4.48),
    "k26": (-6.85,7.38),
    "k33": (-42.02,-24.83,-9.61,5.98,20.80,38.82),
    "k35": (-35.44,-18.96,-4.32,10.94,25.32,42.57),
    "k38": (-22.95,-5.80,8.98,25.84),
    "s1":  (-55.49,-38.41,-23.25,-8.07,6.26,21.48,36.57,52.61),
    "s1a": (-21.16,-5.91,9.76,22.44),
    "s4":  (-46.18,-31.01,-17.88,-2.71,12.06,25.59,39.96,54.32),
    "s6":  (-47.63,-33.28,-19.33,-4.98,8.97,23.32,37.67,52.45),
    "s7":  (-6.57,7.36),
    "s9":  (-9.16,5.18),
    "s10": (-12.35,4.52),
    "s12": (-1.62,),
    "s13": (-7.44,9.78),
    "s15a":(.20,),
    "s23": (-5.35,14.57),
    "s29": (-22.24,-1.92,11.51,30.73),
}

# Fixed sites on the original polygons. Remaining walls are built directly
# along polygon edges, and use the exact same frame for shop steps.
DESIGNED = {way for way, (name, *_) in SITES.items()
            if name in ENTRIES or name in {
                "k14","k15","k17","k18","k21","l13","k22","k24","k28",
                "k37a","k42","s3","s6a","s8","s8b","s15","s17","s17a",
                "s22","s24","s26","s26a","s29a","s32","s38"
            }}
_sites = {}


def revise(houses):
    """Attach the photographed side and entrance offsets to world.json."""
    _sites.clear()
    for b in houses:
        if b["id"] not in SITES:
            continue
        name, floors, side, roof = SITES[b["id"]]
        if name in RECT:
            b.update(rect=list(RECT[name]), poly=[])
        x,z,w,d,a = b["rect"]
        if side < 0:
            a = a - pi if a > 0 else a + pi
        b.update(lv=floors, roof=roof, ks=name,
                 ks_frame=[x,z,w,d,round(a,6)],
                 ks_doors=list(ENTRIES.get(name,())))
        if name == "s22":
            # The two short wings wrap the recessed entrance court on the
            # north-west side of the school. It is walkable right up to the
            # portico, including on the generated jump / obstacle map.
            u, v = w*.5,d*.5
            wing = u-10.621
            b["poly"] = [list(_at(b["ks_frame"],x,z)) for x,z in (
                (-u,-v),(u,-v),(u,v),(wing,v),(wing,v-7.75),
                (-wing,v-7.75),(-wing,v),(-u,v))]
        _sites[name] = b
    if "l13" in _sites and "k21" in _sites:
        # The two map objects share a continuous ridge and corner plinth.
        _sites["l13"]["y"] = _sites["k21"]["y"]


def _at(frame, u, v):
    x,z,_,_,angle = frame
    c,s = cos(angle),sin(angle)
    return x+c*u-s*v, z+s*u+c*v


def _box(frame, u, v, w, d):
    return [_at(frame,u+i*w*.5,v+j*d*.5)
            for i,j in [(-1,-1),(-1,1),(1,1),(1,-1)]]

# Local frontage centre, width, distance out of wall. The long widths include
# the landing of the accessible ramp and its side flight, where present.
PORCH = {
    "k6":   [(0.,4.7,4.2)],
    "k7":   [(-58.9,6.6,3.54),(-48.4,6.3,3.8),(-5.4,4.9,4.05)],
    "k10":  [(3.,11.4,3.85)],
    "k14":  [],
    "k15":  [(8.1,14.4,4.42)],
    "k17":  [(11.9,14.2,2.7)],
    "k18":  [(0.,28.7,3.18)],
    "k21":  [(-10.2,4.1,1.9)],
    "k22":  [(-7.3,9.3,2.82)],
    "k24":  [(5.9,8.5,2.81)],
    "k26":  [(-3.7,5.1,2.66)],
    "k28":  [(0.,11.8,4.21)],
    "k37a": [(0.,7.1,1.87)],
    "k38":  [(-12.2,6.3,3.91),(1.2,6.7,3.1),(26.5,7.2,4.01)],
    "k42":  [(6.3,7.7,4.03)],
    "s1":   [(0.,10.4,5.23)],
    "s4":   [(-4.3,4.3,3.38)],
    "s6":   [(-3.1,4.3,3.38)],
    "s6a":  [(-1.,17.2,3.86)],
    "s10":  [(9.9,7.7,3.6)],
    "s12":  [(-4.8,5.3,3.)],
    "s13":  [(5.7,8.11,4.1)],
    "s15":  [(7.6,11.44,4.9)],
    "s17":  [(-6.,9.2,3.6),(5.4,7.3,3.1)],
    "s17a": [(-1.5,4.11,2.17)],
    "s23":  [(9.23,7.23,3.2)],
    "s26":  [(16.9,6.32,2.76)],
    "s29":  [(-9.,9.2,3.2),(4.9,12.12,2.4),(20.5,7.,2.8)],
    "s32":  [(10.,5.9,3.12)],
}

# A pedestrian path, a nature strip, then the roadway. Offset to the path
# closest to the houses, measured from the centre of each footprint.
WALKS = {
    "k7":9.54, "k10":14.9, "k14":13.6, "k15":21.1,
    "k16":10.2, "k21":8.2, "k22":13.45, "k24":13.6,
    "k26":10.5, "k33":11.9, "k38":10.5, "k42":10.3,
    "s1":12.93, "s4":13.62, "s6":13.42, "s7":9.81, "s9":9.87,
    "s10":12.82, "s12":10.61, "s13":10.45, "s15":13.6, "s15a":12.4,
    "s17":10.55, "s18":9.58, "s23":11.41, "s24":12.47, "s29":10.22,
    "s32":12.6, "s36":10.8,
}

# Lines on the ground, independent of the block axes. Connect the forecourts
# to existing service lanes. Keep the grass triangle west of Osipenko 1 open.
LANES = [
    (3.94,[(-143.52,18.05),(-149.56,23.13),(-159.4,26.06),(-171.8,26.57),
           (-181.3,25.86),(-185.43,19.53)]),
    (4.11,[(-111.9,27.03),(-112.9,31.76),(-119.7,39.58),(-126.4,45.21)]),
    (4.35,[(-109.1,243.3),(-82.92,214.82),(-45.01,174.02),(-31.24,159.55),
           (-26.3,154.4),(-21.12,141.76)]),
    (4.81,[(-145.2,301.7),(-124.63,286.77),(-105.38,266.4),(-114.92,256.94),
           (-133.42,241.79)]),
    (4.64,[(-148.9,276.8),(-146.14,272.13),(-141.9,260.7),(-134.56,250.8)]),
    (4.65,[(76.53,166.87),(74.61,173.37),(69.91,179.91)]),
    (4.44,[(142.34,220.3),(157.14,204.36),(180.93,178.97),(213.33,144.01)]),
    (4.51,[(140.5,230.9),(140.81,224.03),(142.34,220.3)]),
]
PADS = [
    [(-170.26,301.73),(-162.49,292.44),(-149.56,281.92),(-137.13,292.54),
     (-143.13,303.57),(-155.52,312.46)],
    [(-151.7,24.3),(-156.3,29.8),(-160.2,32.45),(-173.6,33.2),
     (-182.7,29.8),(-179.7,23.4),(-162.1,22.58)],
    [(-160.22,276.6),(-137.2,251.12),(-117.4,262.95),(-100.4,274.4),
     (-122.56,298.07),(-138.17,303.45),(-155.71,289.36)],
    [(103.32,246.12),(116.98,237.03),(132.45,239.36),(159.72,265.88),
     (161.44,283.95),(149.35,294.33),(103.62,253.55)],
    [(95.75,294.6),(114.1,275.72),(102.09,265.66),(85.67,283.86)],
]
# Pink pavers in front of Shashina 3 and tan ones round the corner pavilion.
PROSECUTOR_COURT = [(39.67,170.76),(43.73,160.31),(54.79,155.14),(65.11,166.06),
                    (69.96,183.17),(55.64,197.97),(42.19,184.08)]
PAVILION_COURT = [(11.6,157.6),(17.7,150.9),(23.2,155.7),(16.6,163.4)]
PATHS = [
    # Forecourt and broad stairs from Shashina to the short end of the hall.
    (7.21,[(-156.28,290.56),(-145.2,300.83),(-135.19,310.31),(-130.1,314.7)]),
    (2.11,[(-150.07,303.81),(-156.77,311.19),(-168.55,321.93)]),
    (2.51,[(-144.13,297.6),(-133.26,291.56),(-127.09,289.14),(-119.73,288.78)]),
    (2.02,[(258.69,451.26),(264.1,452.46),(269.31,455.54),(274.81,454.89)]),
    (2.12,[(-128.1,4.11),(-129.21,17.41),(-125.99,27.54),(-116.7,35.86)]),
    (2.05,[(-131.8,45.5),(-118.,60.9),(-104.5,76.),(-91.1,90.3)]),
    (2.31,[(-37.9,148.32),(-32.71,152.6),(-19.1,139.37)]),
    (1.87,[(-1.69,148.7),(6.16,156.71),(13.33,164.31),(19.11,169.67)]),
    (2.26,[(-7.9,173.27),(-14.55,168.83),(-26.9,156.42)]),
    (2.68,[(-94.1,266.74),(-103.31,257.24),(-117.8,242.63)]),
    (2.52,[(14.4,183.99),(29.9,198.43),(52.5,220.),(68.97,236.2),
           (79.33,246.97),(87.18,254.69)]),
    (2.34,[(129.3,293.13),(145.32,307.19),(169.34,331.88)]),
    (2.52,[(280.02,409.43),(304.91,432.24),(318.11,444.83)]),
    (2.34,[(279.08,406.6),(296.92,386.12),(303.49,378.94)]),
]


def _smooth_landings(gx,gz,hgt,frame,y,aprons,x0,z0):
    """Provide contact under doors. Fade to the street profile at the kerb."""
    if not aprons:
        return
    x,z,w,d,a = frame
    margin = hypot(w,d)*.5 + 13.
    step = gx[0,1]-gx[0,0]
    sl = np.s_[max(0,int((z-margin-z0)/step)):int((z+margin-z0)/step)+1,
               max(0,int((x-margin-x0)/step)):int((x+margin-x0)/step)+1]
    dx,dz = gx[sl]-x, gz[sl]-z
    u,v = dx*cos(a)+dz*sin(a), dz*cos(a)-dx*sin(a)
    k = np.zeros_like(u)
    for cx,cz,width,depth in aprons:
        r = np.hypot(np.maximum(abs(u-cx)-width*.5,0),
                     np.maximum(abs(v-cz)-depth*.5,0))
        np.maximum(k, np.clip(1.-r/3.2,0.,1.), out=k)
    hgt[sl] += (y-hgt[sl])*k*k*(3.-2.*k)


def grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    import kuibysheva_street
    kuibysheva_street.grade(gx,gz,hgt)
    drive = list(PADS)
    paths = [(line,width) for width,line in PATHS+kuibysheva_street.stair_paths()+kuibysheva_street.aprons()]
    hardstand = [PROSECUTOR_COURT,PAVILION_COURT,kuibysheva_street.square()]
    kerbside = []
    lanes = [(line,width) for width,line in LANES]
    for name,b in _sites.items():
        f = b["ks_frame"]
        _,_,w,d,_ = f
        near = d*.5
        decks = []

        def walk(a,z,c,v,width,road=False):
            (lanes if road else paths).append(([_at(f,a,z),_at(f,c,v)],width))

        if name in WALKS:
            z = WALKS[name]
            # The walk by No. 10 runs on to the drive at its far end.
            walk(-w*.5-(13.4 if name=="k10" else 1.42),z,w*.5+1.24,z,1.96 if name in ("k7","s9") else 2.34)
        for u,width,depth in PORCH.get(name,()):
            decks.append((u,near+depth*.47,width,depth+.2))
            hardstand.append(_box(f,u,near+depth*.5,width+.88,depth+.84))
            if name in WALKS:
                walk(u,near+depth*.5,u,WALKS[name],min(3.47,width*.83))
        if name in ENTRIES and name!="k6":
            s = 1 if name=="k35" else -1
            by = s*(near+4.04)
            # K7 and Shashina 1 open onto the parallel service drives.
            if name in ("k7","s1","s4","s6","k35","k15a"):
                by = s*{"k7":15.95,"s1":16.4,"s4":10.77,
                        "s6":11.19,"k35":13.4,"k15a":12.02}[name]
            if name in ("k7","s1","s6","k15a","s1a","k33","k38","s29"):
                walk(-w*.5-1.3,by,w*.5+1.45,by,3.81 if name in ("s6","k15a") else 2.31)
            elif name!="k35":
                walk(-w*.5-.4,by,w*.5+.4,by,1.96)
            for u in b["ks_doors"]:
                width = 2.84
                decks.append((u,s*(near+1.02),width,2.39))
                walk(u,s*near,u,by,width)
            if name not in ("k7","k10","s1","s6","s4","k35","k15a","s1a"):
                side = (w*.5+1.86)*(-1 if name=="s10" else 1)
                walk(side,by,side,WALKS.get(name,near+4.9),2.11)

        if name=="s22":
            decks.append((17.56,0.,6.919,24.712))
            drive.extend((_box(f,24.38,-.36,17.249,41.28),
                          _box(f,5.22,21.04,33.52,10.64)))
            hardstand.append(_box(f,0.,10.65,7.931,11.021))
            walk(1.13,18.3,1.13,30.31,4.14,True)
            walk(1.13,30.31,21.31,30.31,4.38,True)
            walk(22.73,-17.87,22.69,30.31,4.62,True)
            walk(.12,-12.91,.29,-39.35,3.8)
            decks.append((0.,6.79,6.45,3.74))
        elif name=="s24":
            hardstand.append(_box(f,-20.69,.11,9.58,15.92))
            walk(-18.12,.01,-26.4,.01,4.22)
            walk(-20.87,-7.2,-20.87,12.58,2.52)
            decks.append((-18.32,0.,5.44,6.47))
        elif name=="s38":
            drive.append(_box(f,-1.69,-13.1,39.61,7.57))
            hardstand.append(_box(f,-11.66,12.89,8.33,7.711))
            walk(-11.604,11.37,-11.881,18.03,4.629,True)
            walk(-19.48,-12.2,-19.58,18.25,2.17)
            decks.extend(((-11.727,10.913,5.861,3.963),
                          (-3.472,-10.264,5.265,2.769)))
        elif name=="k35":
            drive.append(_box(f,-.1,17.05,87.34,3.42))
            for u in (-37.,-11.24,29.28):
                walk(u,12.85,u,18.,3.41,True)
        elif name=="s6a":
            # Between the leaning rows of glass and the road, the south apron
            # opens out to the shops. Leave the steeper eastern bank unparked.
            drive.append(_box(f,1.229,24.04,30.212,15.72))
            hardstand.append(_box(f,-2.16,14.93,24.53,4.94))
            decks.append((-2.19,14.23,21.21,4.031))
            walk(-3.24,14.91,-3.249,31.07,2.104)
        elif name=="s8":
            # Utility lane against the gym loading doors. In the street view
            # the gutter follows the whole wall and the soft verge is opposite.
            walk(-46.4,22.64,46.36,22.64,5.51,True)
            walk(-46.1,-21.62,46.8,-21.62,3.911,True)
            walk(49.52,-21.64,49.52,22.57,3.83,True)
            for s in (-1.,1.):
                drive.append(_box(f,-3.91,22.71*s,7.19,7.36))
                hardstand.append(_box(f,.08,19.616*s,93.94,1.173))
                decks.append((-3.91,20.54*s,5.46,3.06))
            hardstand.append(_box(f,34.61,-21.32,4.14,4.44))
            decks.append((34.61,-20.71,3.92,3.15))
        elif name=="s8b":
            decks.append((-w*.5-2.62,.19,6.12,12.41))
            walk(-w*.5-.24,.06,-w*.5-15.06,.22,6.531)
        elif name=="k24":
            decks.append((10.88,-9.86,3.98,3.28))
            walk(10.88,-9.18,10.88,-14.5,2.68)
            walk(5.9,near+2.,5.9,16.44,3.05)
        elif name=="k7":
            walk(-w*.5-4.,-5.,-w*.5-4.,11.26,1.82)
            walk(63.3,9.5,68.3,-13.6,2.31)
            for u in (-58.85,-49.2,-4.67):
                walk(u,8.33,u,12.65,2.61)
        elif name=="k10":
            walk(-37.1,14.87,-41.62,13.07,2.24)
            walk(37.1,14.87,43.72,17.25,2.24)
        elif name in ("s4","s6"):
            for u in (-57.73,56.88):
                walk(u,13.63,u,23.81,2.15)
            walk(58.71,13.62,62.12,-10.88,2.11)
            if name=="s4":
                walk(-4.8,13.4,-5.24,24.04,2.26)
        elif name=="s1":
            drive.append(_box(f,.06,21.32,17.21,20.36))
            walk(-64.1,13.,-68.82,28.41,2.52)
            walk(64.1,13.,68.4,24.17,2.52)
        elif name=="k15":
            pass  # no lay-by in the panoramas of May 2025, lawn with limes
        elif name=="k17":
            # Tiles reach the kerb here, not asphalt, over the yard in PADS.
            kerbside.append(_box(f,1.6,12.88,41.2,5.74))
            hardstand.append(kerbside[-1])
        elif name=="k18":
            hardstand.append(_box(f,.36,13.87,33.11,11.67))
            drive.append(_box(f,.65,22.35,34.4,6.34))
        elif name=="k28":
            hardstand.append(_box(f,0.,11.,31.49,8.34))
            drive.append(_box(f,0.,17.22,43.61,7.32))
        elif name=="s13":
            hardstand.append(_box(f,1.8,15.77,10.94,6.17))
            walk(1.13,10.4,1.13,18.32,2.57)
        elif name in ("k22","s10","s26","s29"):
            for u,_,_ in PORCH[name]:
                walk(u,near+2.,u,{"k22":18.6,
                                    "s10":20.19,"s26":26.21,"s29":14.1}[name],3.05)
            if name=="s26":
                hardstand.append(_box(f,.41,16.23,42.66,18.82))
                decks.append((.1,9.87,10.6,9.12))
                drive.append(_box(f,.01,26.49,40.377,3.347))
            elif name=="s29":
                drive.append(_box(f,.04,14.883,63.98,3.24))
                hardstand.append(_box(f,-.17,10.14,66.97,6.41))
        elif name=="s26a":
            hardstand.append(_box(f,24.38,.49,9.57,18.81))
            decks.append((21.863,.377,6.771,11.639))
            drive.append(_box(f,12.03,8.118,14.082,3.861))
            walk(24.67,1.55,32.311,1.55,3.06)
        elif name=="s29a":
            hardstand.append(_box(f,-7.76,.12,4.6,12.59))
            walk(-7.77,.16,-14.5,.16,2.13)
            walk(-11.6,-15.79,-11.32,13.65,2.74)
            decks.extend(((-7.624,0.,2.879,10.76),(1.282,6.332,2.33,2.24)))
        elif name=="s17a":
            hardstand.append(_box(f,.04,10.24,19.77,12.6))
            walk(-2.51,12.81,-2.61,26.16,2.73)
        elif name in ("s15","s17","k42","s32","k26","s23","k38"):
            if name in ("s15","s17"):
                drive.append(_box(f,.014,21.97 if name=="s15" else 15.92,34.4,3.27))
            length = {"s15":22.4,"s17":15.2,"k42":16.34,"s32":14.26,
                      "k26":12.81,"s23":18.5,"k38":12.65}[name]
            for u,_,_ in PORCH[name]:
                walk(u,near+1.,u,length,2.64)
        _smooth_landings(gx,gz,hgt,f,b["y"],decks,X0,Z0)

    seal = mask(drive,lanes)
    if kerbside:
        clear = 1.-mask(kerbside)
        seal *= clear
        paved *= clear
    # Pavers in front of counters and doors should remain distinct from driveways.
    tiles = mask(hardstand,paths)
    np.maximum(paved,seal,out=paved)
    dirt *= 1.-np.maximum(seal,tiles)
    np.maximum(stone,tiles*(1.-paved),out=stone)
    stone *= 1.-seal
    # Cut the beds out of the tiled aprons. Keep the vehicle lanes intact.
    beds = kuibysheva_street.pits()
    for name in ("s26","s29"):
        if name in _sites:
            v,row = _POLLARDS[name]
            for u in row:
                beds.append(_box(_sites[name]["ks_frame"],u,v,1.77,1.67))
    for key in ("k21","k24","s32"):
        if key in _sites:
            v,_,_,row = _ROWS[key]
            for u in row:
                beds.append(_box(_sites[key]["ks_frame"],u,v,1.912,1.882))
    for x,zz in _EAST_RETURN.values():
        for z in zz:
            beds.append([(x+a,z+b) for a,b in [(-.72,-.83),(-.72,.83),(.72,.83),(.72,-.83)]])
    if beds:
        stone *= 1.-mask(beds)

# Street tree positions are kept in the same facade coordinates as the
# entrances. The large gap in front of s13 is the glass shelter.
_ROWS = {
    # distance across the verge, tree species, typical scale, along
    # Both sides of the first block are in kuibysheva_street.limes().
    "k14":(17.,3,.94,(-15.53,-10.,-3.85,12.2,16.91)),
    "k15":(19.2,3,1.04,(-24.,-16.,-8.5,.4,17.4,22.3,27.)),
    "k16":(14.55,3,.98,(-12.,-7.9,1.5,11.3)),
    "k21":(10.49,3,1.074,(-12.97,-4.73,2.11,9.21,14.12)),
    "k22":(15.47,3,1.04,(-16.,-.3,7.,12.,16.8)),
    "k23":(20.,3,1.06,(-31.,-23.,-19.,-13.,-2.,11.,17.,26.,34.)),
    "k24":(14.9,3,.975,(-16.,-11.,-2.7,14.18,17.06)),
    "k26":(9.86,3,.98,(-10.,.6,6.8,11.4)),
    "k33":(14.4,3,1.02,(-44.,-37.,-29.,-23.,-15.,-7.,2.7,9.,16.4,27.,33.,42.)),
    "k35":(9.64,2,.56,(-45.,-30.,-9.,2.,17.,33.)),
    "k37":(33.,2,.78,(-41.,-35.,-23.,-4.1,1.61,8.1,26.,35.,41.)),
    "k38":(9.01,3,1.06,(-31.,-20.4,-5.7,8.,15.7,29.8)),
    "k42":(13.,0,1.12,(-13.5,-8.6,19.1,24.6,27.4)),
    "s1": (19.8,3,1.04,(-60.4,-53.,-46.1,-40.,-32.,-21.,-15.,11.8,20.9,28.,37.,43.,55.,60.1)),
    "s4": (20.7,3,1.09,(-56.8,-49.,-40.4,-32.,-25.7,-18.,-11.2,5.9,13.,21.6,27.4)),
    "s7": (16.1,3,1.1,(-11.,-4.4,1.4,8.7,12.3)),
    "s9": (17.,3,1.08,(-11.1,-2.4,4.6,10.75)),
    "s10":(16.6,4,.93,(-15.,-9.,-4.,3.,15.6)),
    "s12":(10.21,3,1.06,(-9.,1.43,6.2)),
    "s13":(13.13,4,1.01,(-14.6,11.76,16.3)),
    "s15":(17.67,3,1.04,(-16.5,-9.41,-3.3,1.1,14.8)),
    "s15a":(18.8,3,.96,(-7.3,-1.8,5.4,10.1)),
    "s17":(12.8,3,.85,(-15.,1.5,10.2,16.1)),
    "s22":(30.2,2,.84,(-16.2,-11.9,-8.2)),
    "s23":(14.5,3,.99,(-15.4,-8.01,-2.63,3.8,16.)),
    "s24":(13.9,3,1.03,(-14.4,-8.9,-1.8,12.8)),
    "s32":(12.32,3,.83,(-15.1,14.61)),
    "s36":(10.316,3,1.021,(-21.7,-17.4,-10.3,-4.05,3.05,8.9)),
}

# Trees whose thick, cut-back forks are visible in the street photos.
# They are modelled separately, using the game's own seasonal twig material.
_POLLARDS = {
    "k10": (18.5,(-43.,-37.3,-31.6)),
    "s6": (20.77,(-55.,-49.,-42.9,-35.7,-29.4,-22.3,-15.1,-9.6,-3.5,
                  2.9,9.1,15.2,22.11,29.4,37.3,43.6,50.4,55.)),
    "s18": (11.89,(-12.2,-7.3,-2.94,1.5,6.65,11.41)),
    "s26": (23.81,(-18.1,-10.45,-5.2,10.03,15.12)),
    "s29": (11.89,(-29.6,-22.4,-15.9,-2.7,11.4,16.7,24.1,29.8)),
}
_EAST_RETURN = {
    "s34":(-495.27,(834.4,840.,847.4)),
    "s38":(-493.39,(913.3,917.1,922.45,927.)),
}
_GROVES = [
    (-153.09,32.72,4,.81),(-152.11,43.52,3,.974),(-158.38,53.42,3,1.1),
    (-184.7,37.63,4,1.01),(-177.4,57.5,0,.92),(-133.74,24.81,3,1.1),
    (21.46,181.6,3,.92),(28.92,178.1,3,.82),(38.84,195.89,3,1.04),
    (-83.48,298.66,3,1.12),(-91.4,311.67,3,1.07),(-86.96,320.,4,.975),
    (-220.18,236.,5,.8),(-248.4,179.1,0,.85),(-235.81,191.7,0,.97),
    (-440.81,516.,0,1.18),(-437.5,511.9,0,1.13),(-433.6,509.3,0,1.08),
    (-385.1,526.3,2,.95),(-381.2,519.8,2,.91),(-377.34,513.2,2,.94),
]


def landscape(tr,way,bm,spots,X0,Z0):
    """Match the photographed verges while leaving the Osipenko yard intact."""
    from scipy.spatial import cKDTree

    rng = np.random.default_rng(195812)
    keep = np.ones(len(tr),bool)
    for name,b in _sites.items():
        b.pop("ks_limes",None)
        f = b["ks_frame"]
        x,z,w,d,a = f
        idx = np.flatnonzero((abs(tr[:,0]-x)<w*.5+d+22.) &
                             (abs(tr[:,1]-z)<w*.5+d+22.))
        dx,dz = tr[idx,0]-x,tr[idx,1]-z
        u,v = dx*cos(a)+dz*sin(a), dz*cos(a)-dx*sin(a)
        # Clear only the facade band. Preserve mature trees beside end walls.
        reach = _ROWS.get(name,_POLLARDS.get(name,(0,)))[0]+3.
        if name in ("k17","k18","k28","s6a","s17a"):
            reach = {"k17":13.6,"k18":24.2,"k28":19.2,"s6a":34.47,"s17a":12.7}[name]
        if reach>d*.5:
            keep[idx[(abs(u)<w*.5+.7)&(v>d*.5-1.)&(v<reach)]] = False
        if name=="k35":
            keep[idx[(abs(u)<44.)&(v>14.7)&(v<24.823)]] = False
        for u0,width,depth in PORCH.get(name,()):
            keep[idx[(abs(u-u0)<width*.5+1.)&(v>=d*.5)&(v<d*.5+depth+1.)]] = False
    tr = tr[keep]
    occupied = cKDTree(tr[:,:2])
    picked = []
    reserve = []
    benches = [(p["x"],p["z"]) for p in spots]

    def free(x,z,dist):
        i,j = int(x-X0),int(z-Z0)
        if i<2 or j<2 or i>=way.shape[1]-2 or j>=way.shape[0]-2:
            return False
        if way[j,i]>.36 or bm[j-1:j+2,i-1:i+2].max()>.21:
            return False
        if occupied.query([x,z],distance_upper_bound=dist)[0]<dist:
            return False
        if any((x-a)**2+(z-b)**2<dist*dist for a,b,*_ in picked+reserve):
            return False
        return not any((x-a)**2+(z-b)**2<2.5 for a,b in benches)

    def try_plant(name,u,v,kind,scale):
        b = _sites[name]
        for offset in (0.,-.83,.65,-1.37,1.41):
            x,z = _at(b["ks_frame"],u,v+offset)
            if not free(x,z,2.4 if kind>=0 else 2.9):
                continue
            if kind<0:
                p = [round(x,2),round(z,2)]
                reserve.append(p)
                b.setdefault("ks_limes",[]).append(p)
            else:
                picked.append((x,z,kind,scale))
            break

    for name,(v,row) in _POLLARDS.items():
        if name in _sites:
            for u in row:
                try_plant(name,u,v,-1,1.)
    # East faces of the college and supermarket use the shorter return.
    for name,(x,zz) in _EAST_RETURN.items():
        for z in zz:
            if name in _sites and free(x,z,2.12):
                reserve.append((x,z))
                _sites[name].setdefault("ks_limes",[]).append([x,z])

    for name,(v,kind,scale,row) in _ROWS.items():
        if name in _sites:
            for u in row:
                try_plant(name,u,v+rng.uniform(-.27,.27),kind,scale*rng.uniform(.91,1.06))
    import kuibysheva_street
    for x,z,kind,scale in _GROVES+kuibysheva_street.limes()+kuibysheva_street.later_limes():
        if free(x,z,2.75) or (x,z)==(-17.05,153.95):  # the last one grows through the steps
            picked.append((x,z,kind,scale))
    picked.extend(kuibysheva_street.PITS)
    # Added last, so that no tree elsewhere changes its place in the list.
    import photo_gorky_street
    picked.extend(photo_gorky_street.later_trees())
    return np.vstack((tr,picked)) if picked else tr

# Only places seen as lay-bys in the survey. Each row gives the centres of
# individual stalls in local (u, v) metres, and headings for parked vehicles.
# Large gaps are intentional. The asphalt still carries through traffic.
PARKING = {
    "k6": [(-9.85,12.41,.2),(-5.3,11.02,-1.62),(4.78,11.12,1.58)],
    # The corner porch and its fence take the former bays by the end wall.
    "k17": [(25.68,9.52,1.63),(-20.78,-1.25,-.01)],
    "k18": [(-12.4,21.82,3.16),(9.27,21.58,-.026)],
    "k28": [(-12.4,17.41,-1.592),(-9.78,17.52,-1.531),(-6.43,17.23,1.56),
            (-3.38,17.38,-1.578),(7.81,17.19,1.617),(15.38,17.45,-1.54)],
    "k35": [(-36.7,16.98,.036),(-13.61,17.17,-.017),(-4.3,16.92,3.15),
            (10.91,17.02,.04),(31.21,17.24,3.18),(39.38,17.15,.016)],
    "s1": [(-5.78,16.05,-1.548),(-2.87,16.02,1.566),(3.86,16.12,1.576),
           (6.59,16.07,1.606),(-5.84,22.2,1.539)],
    "s6a": [(14.26,23.41,-1.583),(10.781,23.18,-1.602),
            (7.569,23.504,1.552),(4.519,23.281,-1.588)],
    "s15": [(-12.41,21.84,.045),(-5.76,21.94,3.12),(10.41,22.04,.009)],
    "s17": [(-5.41,16.03,3.167),(13.4,16.1,.011)],
    "s22": [(18.32,-9.41,3.16),(18.1,-6.11,.031),(18.09,.18,3.155),
            (18.28,3.44,3.13),(18.19,7.23,-.01),(18.12,10.36,3.16),
            (-7.81,18.98,1.572),(-5.12,19.1,1.592),(5.16,19.34,-1.583),
            (11.39,19.24,-1.56),(14.16,19.22,-1.552),(30.39,-12.1,.027)],
    "s26": [(-11.29,26.67,.019),(-4.22,26.81,3.15),(15.23,26.66,-.023)],
    "s26a": [(8.76,7.94,.011),(15.77,7.86,3.161)],
    "s29": [(-27.7,14.83,.032),(-14.63,14.96,3.123),(20.03,14.87,3.19)],
}


_views = {}


def park(d,stalls,stops,zebra):
    """Populate real roadside pockets through the existing vehicle batches."""
    sites = {b["ks"]:b for b in d.core["houses"] if "ks" in b}
    _views.clear()
    for key,b in sites.items():
        x,z,_,depth,a = b["ks_frame"]
        _views[key] = (complex(x,z),complex(cos(a),-sin(a)),depth*.5)
    checked_stalls(d,stalls,stops,zebra,{name:b["ks_frame"] for name,b in sites.items()},PARKING)


def checked_stalls(d,stalls,stops,zebra,frames,parking,outer=False):
    """Filter marked spaces against existing models and the actual road grade."""
    from scipy.spatial import cKDTree
    from shapely import Polygon, STRtree

    obstacles = []
    houses = []
    for zone,filename in ([(d.core,"trees.bin"),(d.city,"city_trees.bin")] if outer
                          else [(d.core,"trees.bin")]):
        houses.extend(zone["houses"])
        stems = np.fromfile(d.D/filename,dtype="<f4").reshape(-1,6)
        obstacles.append(stems[:,[0,2]])
        obstacles.append(np.asarray([p[:2] for p in zone["lamps"]]).reshape(-1,2))
    nearby = [[*row[:2]] for row in stops+zebra]
    nearby.extend(p for b in houses for p in b.get("ks_limes",[]))
    nearby.extend((p["x"],p["z"]) for p in d.core["benches"]+d.core["spots"])
    obstacles.append(np.asarray(nearby).reshape(-1,2))
    nearby = cKDTree(np.vstack(obstacles))
    existing = [complex(*row[:2]) for row in stalls+d.core["osipenko"]["parking"]]
    solid = STRtree([Polygon(b["poly"] or _box(b["rect"],0,0,*b["rect"][2:4]))
                     for b in houses])
    for name,row in parking.items():
        if name not in frames:
            continue
        x,z,w,h,ang = frames[name]
        for u,v,turn in row:
            q = complex(x,z) + complex(u,v)*complex(cos(ang),sin(ang))
            heading = complex(cos(ang+turn),sin(ang+turn))
            if any(abs(q-a)<2.57 for a in existing):
                continue
            if any(nearby.query([p.real,p.imag])[0]<1.42
                   for p in (q,q-heading*1.52,q+heading*1.52)):
                continue
            poly = Polygon(_box((q.real,q.imag,0,0,ang+turn),0,0,4.77,2.1))
            if solid.query(poly,predicate="intersects").size:
                continue
            if max(abs(d.height(q+heading*s)-d.height(q-heading*s))
                   for s in (1.683,1.12j))>.34:
                continue
            existing.append(q)
            stalls.append([round(q.real,3),round(q.imag,3),
                           round(heading.real,6),round(heading.imag,6)])


def clear_sight(q):
    """Leave the open forecourt at Alma and the recessed shop fronts clear."""
    for name,u,stop in (("s6a",18.1,34.38),("s26a",21.2,14.),("s17a",8.,17.2),
                        ("k28",15.6,20.11),("k18",15.8,25.24),("s1",8.6,25.3)):
        if name not in _views:
            continue
        center,rot,near = _views[name]
        r = (q-center)*rot
        if abs(r.real)<u and near<r.imag<stop:
            return True
    return False
