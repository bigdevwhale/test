"""Vakhitova and Gafiatullina. Distances are local to the street-facing wall.

The lock between the two map tiles lies south of Gafiatullina 7A and
north of the fire station. No pavement or planting crosses this seam.
"""
from math import cos, sin, pi
import numpy as np

from photo_kuibysheva import _at, _box
import photo_gubkina as campus
from photo_fahretdina import add_missing as add_fahretdina


# Address key, storeys, street-facing normal in the footprint frame,
# roof and use. Two OSM ways form the long low discount shop. The fire
# station, formerly 6A on the map, has the current street address 4.
SITES = {
    28938051:  ("v1",  2,-2,"ad3931","public"),
    28966612:  ("v3",  5,-1,"5f5e58","flat"),
    28966617:  ("v5",  5,-1,"696865","flat"),
    28995790:  ("v6",  5, 1,"62605c","flat"),
    28995868:  ("v4",  2,-1,"a75149","public"),
    245104422: ("v10", 1,-1,"7d8a8e","public"),
    28995796:  ("v12", 1,-1,"aea69a","public"),
    28937846:  ("h2",  1,-1,"569b74","public"),
    28937843:  ("h6",  2, 1,"376e57","public"),
    28999853:  ("h7",  5, 1,"655852","flat"),
    28999875:  ("h7a", 6, 1,"70706d","flat"),
    28999854:  ("h9",  5,-1,"776b61","flat"),
    28937840:  ("h12", 1, 1,"754238","public"),
    303945700: ("h12b",1,-2,"754238","public"),
    # Market pavilion between Nos. 6 and 2, missing on the map.
    -485101:   ("mk1", 1, 1,"5b3a34","public"),
    # Krasnokamskaya. The front of No. 5 faces the yard, its stairs the road.
    28937831:  ("kr5", 5,-1,"6d655d","flat"),
    28937841:  ("kr4", 1, 2,"7d2531","public"),
    28937839:  ("kr6", 2,-1,"6d3038","hall"),
    28937838:  ("kr8", 1, 1,"4f6a6b","public"),
    377446814: ("kr8b",1,-1,"5f4a45","public"),
    28995072:  ("s54", 2, 1,"32674f","public"),
    # Low bay row on the SE edge of the 53B service lane.
    28995701:  ("gar53",1,-1,"505457","hall"),
}
# Further down Shashina, the even numbers face east across the road.
# A few short ends alternate with long facades. 46 and 48 are modelled
# as their second addresses on Leningradskaya (44 and 81).
SOUTH = {
    28994822:  ("sh31",  5,-1,"706964","flat"),
    28994823:  ("sh31a", 4,-1,"6e6c63","flat"),
    28994825:  ("sh33",  4, 1,"81746a","flat"),
    28994826:  ("sh35",  4, 1,"836f62","flat"),
    28994827:  ("sh37",  4,-1,"776657","flat"),
    28995658:  ("sh39",  2,-1,"a44038","flat"),
    28994874:  ("sh40",  3, 1,"805c4b","flat"),
    354558045: ("sh40a", 1,-1,"395997","public"),
    28995677:  ("sh41",  5, 1,"7d7770","flat"),
    28995680:  ("sh41a", 5,-1,"807d6d","flat"),
    28994932:  ("sh42",  2, 1,"846852","flat"),
    28995676:  ("sh43",  5, 1,"707069","flat"),
    28994928:  ("sh44",  2,-1,"9c5948","flat"),
    28995675:  ("sh45",  5, 1,"797264","flat"),
    28995674:  ("sh45a", 5,-1,"797366","flat"),
    28995673:  ("sh47",  2,-1,"a64841","flat"),
    28995683:  ("sh49",  4, 1,"813e39","flat"),
    28995071:  ("sh50",  2,-1,"945449","flat"),
    28995689:  ("sh51",  4, 1,"706e69","flat"),
    28995684:  ("sh51a", 5,-1,"686b6b","flat"),
    28995075:  ("sh52",  2,-1,"8c5749","flat"),
    28995690:  ("sh53",  4,-1,"6e706c","flat"),
    155027317: ("sh53a", 1,-1,"69666a","hall"),
    248977094: ("sh53b", 9,-2,"7b7372","flat"),
    28995702:  ("sh55",  3, 1,"918a7f","public"),
    28995076:  ("sh56",  2, 1,"984236","flat"),
    28995073:  ("sh58",  2, 1,"a65743","flat"),
    28995077:  ("sh60",  2,-2,"9c4940","flat"),
    28995107:  ("sh64",  2, 1,"a15044","flat"),
    28995106:  ("sh66",  2,-1,"a94e41","flat"),
    28995108:  ("sh68",  9, 1,"7d7a75","flat"),
    28995109:  ("sh70",  2,-1,"9d4b40","flat"),
    28995110:  ("sh72",  2, 1,"a8453a","flat"),
    28995111:  ("sh74",  2, 1,"9c4035","flat"),
    28995262:  ("sh76",  5, 1,"776d5d","flat"),
    28995261:  ("sh76a", 5,-1,"77726c","flat"),
}
SITES.update(SOUTH)
_SOUTH_KEYS = {v[0] for v in SOUTH.values()}
# Buildings crossing the z=950 seam keep the same reference height,
# forecourts and stair landings on either side of the terrain join.
_SEAM = {
    28994822:([-466.065,960.1241,67.8847,12.5051,-1.5946],22.67),
    28994823:([-428.06,959.6282,67.8794,12.5074,1.5402],21.28),
    28994874:([-522.0487,974.1509,57.824,15.4703,-1.5894],21.79),
}
SITES.update(campus.SITES)
DESIGNED = set(SITES)

# Dwelling stairwells measured from address cards, in facade coordinates.
# 7A has two opposing recessed entries between its offset wings.
DOORS = {
    # Positions along the stair side from entrance markers. Junction
    # wings 41A, 53B and 60 have separate side-facing landings below.
    "sh31":(-21.1,-6.,7.9,27.6), "sh31a":(-28.4,-9.8,4.1,23.3),
    "sh33":(-24.9,-6.4,9.3,28.4), "sh35":(-23.7,-5.2,9.3,27.3),
    "sh37":(-24.4,-6.5,9.2,27.7), "sh39":(-7.2,9.),
    "sh40":(-13.9,-.5,14.6), "sh41":(-27.2,-9.2,8.2,25.6),
    "sh42":(-5.4,8.6), "sh43":(-27.4,-11.2,3.8,20.1),
    "sh44":(-12.8,1.1), "sh45":(-28.8,-11.4,3.1,19.9),
    "sh45a":(-27.2,-11.6,2.3,19.7), "sh47":(-9.3,10.5),
    "sh49":(-10.3,8.9), "sh50":(1.1,),
    "sh51":(-16.5,1.5,19.5), "sh51a":(-25.4,-9.1,11.6,26.9),
    "sh52":(-10.8,3.1), "sh53":(-24.2,-5.6,8.3,25.7),
    "sh56":(-.5,13.9), "sh58":(-2.,), "sh64":(-5.1,10.),
    "sh66":(-9.6,5.5), "sh68":(1.1,), "sh70":(-8.2,8.),
    "sh72":(-7.1,9.7), "sh74":(-8.1,7.),
    "sh76":(-21.2,-3.4,11.1,28.2),
    "sh76a":(-46.9,-32.4,-18.7,-4.6,9.6,24.1,37.8,51.9),
    "v3":(-20.4,-3.6,11.5,28.3),
    "v5":(-41.5,-27.1,-11.1,3.2,18.8,37.3),
    "v6":(-43.82,-29.8,-14.6,1.4,15.3,31.3),
    "h7":(-40.3,-25.9,-8.7,8.1,24.5,40.08),
    # Two of the canopies are on the panoramas, the rest follow the balconies.
    "kr5":(47.6,34.6,19.4,7.3,-9.,-21.2,-36.6,-48.8),
    "h7a":(-16.,14.4),
    "h9":(-23.2,-5.6,12.5,29.3),
}
DOORS.update(campus.DOORS)
_sites = {}

# Balance the grade between the lower market and the high back courts.
_LEVELS = {"mk1":4.42,"h2":4.42,"h6":4.42,"h7":5.13,"h9":5.35,
           "h12":4.23,"h12b":4.23,"v10":16.27,"v4":20.23}


_LEVELS.update({SOUTH[oid][0]:row[1] for oid,row in _SEAM.items()})


# Shift along and out of the front wall, then the real width and depth.
_MOVED = {
    "h7":(4.1,0.,95.5,12.51),
    "h6":(3.,.65,35.,12.5),
    "h2":(-3.2,.2,24.,15.4),
    "h12":(.9,3.35,30.2,13.2),
    "h12b":(-6.8,3.35,13.9,13.2),
}
MARKET_HALL = -485101


def _add_market(houses):
    ids={b["id"] for b in houses}
    if 28937843 not in ids or MARKET_HALL in ids:return
    houses.append(dict(id=MARKET_HALL,street="",number="",kind="public",lv=1,area=319.2,
                       rect=[391.6,863.6,28.,11.4,.7526],y=4.42,poly=[],osip="",
                       roof="5b3a34",hip=False,name=""))


def revise(houses):
    _sites.clear()
    add_fahretdina(houses)
    _add_market(houses)
    active=[b for b in houses if b["id"] in SITES]
    ids={b["id"] for b in active}
    if 28937843 in ids:
        active.extend(dict(id=oid,rect=frame[:],y=y)for oid,(frame,y)in _SEAM.items()if oid not in ids)
        active.extend(campus.shadows(ids))
    for b in active:
        key,lv,side,roof,kind = SITES[b["id"]]
        x,z,w,d,a = b["rect"]
        if abs(side)==2:
            a += side*pi*.25
            w,d=d,w
        elif side<0:
            a += pi
        if key in _MOVED and "vah" not in b:
            # Outlines on the map are shorter than the roofs on the aerial
            # picture. Offsets in the frame of the front wall.
            u,v,w,d=_MOVED[key]
            x,z=_at([x,z,w,d,a],u,v)
            b["rect"]=[round(x,3),round(z,3),w,d,round((a+pi)%(2*pi)-pi,6)]
            b["poly"]=[]
        if key=="sh68" and d<16.:
            # The old rectangular trace is from a demolished two-storey
            # block. The shop now projects from a deeper nine-storey tower.
            x,z=_at([x,z,w,d,a],.19,-10.51)
            w,d=30.76,20.86
            b["rect"]=[round(x,3),round(z,3),w,d,a]
        if key=="v10" and w<35.:
            # The address contour stops at the last glazed bay. On the
            # orthophoto the projecting shop and service end continue.
            x,z = _at([x,z,w,d,a],-2.59,-2.84)
            w=37.95
            b["rect"]=[round(x,3),round(z,3),w,d,b["rect"][4]]
        if key=="v12" and w<52.:
            # Both the orthophoto and two panoramas place the shop further
            # from the car park and longer towards Vakhitova.
            x,z = _at([x,z,w,d,a],-2.5,-3.9)
            w,d = 56.,50.5
            b["rect"]=[round(x,3),round(z,3),w,d,b["rect"][4]]
        b.update(vah=key,lv=lv,roof=roof,kind=kind,
                 vah_frame=[x,z,w,d,round((a+pi)%(2*pi)-pi,6)],
                 vah_doors=list(DOORS.get(key,())))
        if key in _LEVELS:b["y"]=_LEVELS[key]
        if key=="v4":b["number"]="4"
        if key=="v10":b["name"]="Автостанция Лениногорск"
        if key=="s54":b["name"]="Банк Зенит"
        if key in _SOUTH_KEYS:
            b["number"]=key[2:].replace("a","А").replace("b","Б")
            if key=="sh55":b["name"]="Средняя школа № 8"
            if key in _S_LIMES:
                b["ks_limes"]=[list(_at(b["vah_frame"],u,v)) for u,v in _S_LIMES[key]]
        if key in campus.KEYS:campus.revise(b)
        _sites[key]=b


# Vakhitova runs along the axis of Tukaya: s along the street towards the
# roundabout, n across it. The road lies at n 317-326.
STREET = (-506.13,254.98,0.,0.,.7608)


def _street(x,z):
    dx,dz=x-STREET[0],z-STREET[1]
    c,s=cos(STREET[4]),sin(STREET[4])
    return dx*c+dz*s,dz*c-dx*s


def _local(key,rows,frame=STREET):
    """Rows of s, n, species, scale in the frame of one house."""
    if frame=="KR3":frame=(412.27,714.015,0.,0.,.752)
    x,z,a={"kr5":(480.42,786.74,.746-pi),"v1":(215.3537,1325.6421,.304804),"v3":(42.9171,1152.8001,2.349193),
           "v6":(32.3439,1304.048,-.8067)}[key]
    out=[]
    for s,n,kind,scale in rows:
        px,pz=_at(frame,s,n)
        dx,dz=px-x,pz-z
        out.append((dx*cos(a)+dz*sin(a),dz*cos(a)-dx*sin(a),kind,scale))
    return out


# Main entrances, shop steps and ramp footings. The photo of the fire
# station shows a separate pedestrian route to the left of the truck bays.
_FRONT = {
    "v4":[(-10.68,14.18,7.23,1.9)],
    "v10":[(-4.52,5.41,8.7,4.76),(15.85,5.41,6.32,4.27)],
    "v12":[(-20.45,25.25,9.44,4.16)],
    "h2":[(1.1,7.7,3.48,2.1)],
    "h6":[(8.2,6.25,13.22,4.2)],
    "kr4":[(1.35,12.76,2.6,1.3)],
    "h7":[(2.82,6.25,4.25,2.85),(11.26,6.25,4.23,2.88),
          (17.77,6.25,4.23,2.86),(24.5,6.25,4.25,2.83),
          (33.09,6.25,4.13,2.84)],
    "h9":[(4.2,6.25,4.6,2.88),(12.9,6.25,5.6,2.7),
          (26.1,6.25,4.69,2.93)],
    "h12":[(-12.4,6.6,17.,3.)],
    "s54":[(1.16,12.18,8.88,5.24)],
}


# Cross-sections are in each house's own coordinates. West-facing shop
# windows alternate with narrow north/south blocks turned on end.
_S_WALK = {
    "sh31":(12.81,-18.54), "sh31a":(12.4,-12.47),
    "sh33":(10.43,-17.23), "sh35":(10.14,-10.16), "sh37":(13.16,-11.87),
    "sh39":(12.17,-14.68), "sh40":(12.54,-13.7), "sh41":(18.91,-14.6),
    "sh42":(11.9,-16.3), "sh43":(11.9,-14.23), "sh44":(11.4,-11.47),
    "sh45":(11.9,-14.67), "sh45a":(11.9,-14.42),
    "sh47":(11.48,-14.72), "sh49":(11.54,-13.89),
    "sh50":(11.74,-14.09), "sh51":(11.01,-13.38), "sh51a":(10.11,-13.98),
    "sh52":(11.67,-14.1), "sh53":(11.51,-13.54), "sh56":(11.62,-14.1),
    "sh58":(8.02,-13.6), "sh64":(9.92,-11.71), "sh66":(9.61,-12.1),
    "sh70":(9.71,-13.8), "sh72":(10.4,-12.2), "sh74":(10.12,-13.55),
    "sh76":(15.24,-13.36), "sh76a":(9.61,-13.54),
}
_S_END = {
    "sh33":-40.81,"sh35":-40.53,"sh37":-40.95,"sh42":-21.23,
    "sh43":-45.47,"sh45a":-44.65,"sh52":21.16,"sh56":-18.95,
    "sh66":20.29,"sh70":-21.01,"sh74":22.04,
}
# Whitewashed, regularly pruned linden rows along the older blocks.
_S_LIMES = {
    "sh39":[(u,9.53)for u in (-12.2,-4.41,3.8,11.44)],
    "sh42":[(-19.36,v)for v in (-8.91,-3.93,2.38,7.92)],
    "sh44":[(u,9.44)for u in (-12.83,-7.21,6.52,12.41)],
    "sh50":[(u,10.02)for u in (-6.77,-1.34,6.22)],
    "sh52":[(19.2,v)for v in (-5.77,.69,6.64)],
    "sh60":[(u,17.41)for u in (-11.24,-5.7,1.08,7.45,12.19)],
    "sh64":[(u,8.52)for u in (-13.4,-6.59,1.53,8.97,13.43)],
    "sh66":[(19.01,v)for v in (-4.2,1.48,5.25)],
    "sh70":[(-18.05,v)for v in (-5.,.53,5.7)],
    "sh72":[(u,8.76)for u in (-13.22,-7.08,.72,6.91,13.12)],
}


def align_services(eid,points):
    """Keep the original intersections and bend around the new entrances."""
    if eid==155032164 and len(points)==5:
        # The south return road had cut into the short end wall of 76.
        f=[-456.1132,1721.6095,68.0011,12.9117,-2.198]
        return [points[0],_at(f,-39.51,14.4),_at(f,-39.53,-8.7),
                _at(f,-38.22,-11.88),*points[1:]]
    if eid==81141151 and len(points)==2:
        # Keep the first rear stair and the pet shop's approach clear.
        f=[-434.9492,1065.6407,67.4617,12.4989,-.0016]
        return [points[0],_at(f,-34.97,-11.83),_at(f,-21.19,-12.16),points[-1]]
    return points


def _south_works(b,walk,lot,stone,level,porch):
    key=b["vah"]
    _,_,w,d,_=b["vah_frame"]
    left,right=-w*.5,w*.5
    if key in _S_WALK:
        lane,back=_S_WALK[key]
        level(0.,0.,w+1.03,d+1.16)
        spine=_S_END.get(key)
        u0=min(left-1.,spine) if spine else left-1.
        u1=max(right+1.,spine) if spine else right+1.
        walk(u0,lane,u1,lane,2.02 if not spine else 1.68)
        walk(u0,back,u1,back,1.89)
        turn=spine if spine else right+2.35
        walk(turn,back,turn,lane,2.21)
        if key in ("sh31","sh33","sh35","sh37","sh41","sh43","sh49","sh53","sh76","sh76a"):
            u=left-2.14 if not spine else right+2.33
            walk(u,back,u,lane,1.63)
        for u in b["vah_doors"]:
            lip=d*.5
            if key=="sh42":lip=7.74
            if key=="sh52":lip=3.62
            if key=="sh56":lip=3.04
            porch(u,-lip-1.11,3.68,2.83)
            walk(u,-lip-1.84,u,back,2.26)

    if key=="sh31":
        stone(-1.22,8.85,66.1,5.41)
        for u in (-27.21,-20.71,8.52,28.96):
            porch(u,7.43,4.76,3.01)
            walk(u,8.29,u,13.62,2.34)
        lot(-16.1,-15.08,26.24,5.16)
        lot(18.01,-15.13,18.76,5.14)
    elif key=="sh33":
        porch(-35.42,-.45,3.77,9.96)
        walk(-35.05,-.28,-41.37,-.28,3.47)
    elif key=="sh35":
        porch(-35.46,1.3,4.29,9.84)
        walk(-35.05,.54,-40.63,.65,2.82)
    elif key=="sh37":
        stone(2.81,10.7,58.74,7.61)
        level(1.05,7.69,52.58,4.16)
        for u in (-19.33,-11.1,-.86,12.28,22.):
            walk(u,8.73,u,14.73,2.26)
    elif key=="sh39":
        walk(-18.38,12.17,6.01,12.17,2.16)
    elif key=="sh40":
        stone(.81,10.13,56.04,4.8)
        for u in (-18.2,-.08,24.38):
            porch(u,9.68,5.22,4.)
            walk(u,9.53,u,29.61,2.23)
        walk(-33.13,29.63,31.43,29.63,2.3)
        lot(12.98,18.95,29.71,10.61)
    elif key=="sh40a":
        level(0.,0.,w+1.04,d+1.44)
        stone(0.,3.18,13.68,6.34)
        walk(-9.45,7.13,8.76,7.13,2.39)
    elif key=="sh41":
        porch(.16,8.26,6.72,4.91)
        walk(.16,8.58,.16,18.97,3.86)
    elif key=="sh41a":
        level(.23,.18,29.23,9.56)
        for sign in (-1.,1.):
            level(sign*10.08,sign*9.44,17.12,11.22)
            porch(sign*16.72,sign*.15,3.8,4.62)
            walk(sign*17.27,sign*.18,sign*22.69,sign*.18,1.91)
            walk(sign*22.67,sign*.21,sign*22.67,sign*22.,1.96)
    elif key=="sh42":
        porch(-12.07,-12.45,10.41,4.18)
        stone(-11.38,-13.47,12.27,4.61)
        walk(-12.83,-13.76,-21.24,-13.66,2.1)
    elif key=="sh43":
        porch(-30.54,8.45,6.82,5.09)
        walk(-30.68,8.71,-30.68,11.92,2.52)
    elif key=="sh44":
        porch(-2.27,7.39,4.19,3.28)
        walk(-2.31,7.45,-2.31,11.46,2.22)
    elif key=="sh49":
        stone(-.47,-9.6,36.57,5.52)
    elif key=="sh53":
        level(-36.27,-.11,6.67,10.68)
        stone(-36.62,.24,7.21,11.32)
        walk(-36.26,3.41,-36.26,11.52,2.85)
    elif key=="sh53a":
        level(0.,0.,w+1.2,d+1.33)
        walk(1.04,-4.6,1.04,-18.88,2.34)
    elif key=="sh53b":
        level(.24,.1,19.7,32.83)
        porch(-8.14,.36,5.2,6.21)
        walk(-9.2,.35,-14.7,.35,2.37)
        walk(-14.65,-19.64,-14.65,18.15,2.05)
        lot(-20.87,-.57,9.21,34.4)
    elif key=="sh55":
        level(0.,20.38,109.41,13.27)
        level(47.32,-5.46,14.68,42.01)
        level(-1.83,6.02,21.82,19.73)
        porch(-2.17,28.94,15.92,5.85)
        stone(-2.18,35.6,23.84,11.81)
        walk(-2.18,31.75,-2.18,46.13,4.36)
        walk(-56.92,46.17,55.8,46.17,2.79)
        walk(-54.86,31.16,52.73,31.16,2.93)
        walk(-57.43,45.83,-57.43,-17.88,2.35)
        walk(53.42,30.77,53.42,46.32,2.54)
        walk(-21.61,26.88,-21.61,31.52,2.26)
    elif key=="sh56":
        porch(-19.1,-1.1,4.33,4.37)
        walk(-17.88,-1.14,-20.17,-1.16,2.16)
    elif key=="sh60":
        level(-8.98,-.21,11.47,31.94)
        level(.05,10.18,29.51,11.66)
        walk(-18.84,17.96,17.74,17.96,2.09)
        walk(-2.36,-12.44,3.24,-12.44,1.94)
        walk(3.21,-12.41,3.21,2.59,2.01)
        walk(-2.64,2.48,17.17,2.48,2.1)
        walk(17.16,-8.04,17.16,17.97,2.22)
        porch(-2.22,-12.42,3.87,4.3)
        for u in (-1.6,6.5):
            porch(u,3.3,3.72,3.87)
    elif key=="sh68":
        level(0.,-.13,w+1.42,d+1.23)
        porch(1.13,-d*.5-1.88,4.37,5.17)
        level(.03,d*.5+3.49,w+2.21,8.21)
        stone(-.13,d*.5+5.23,w+5.81,8.17)
        walk(-24.4,d*.5+19.81,23.51,d*.5+19.81,2.7)
        walk(1.32,d*.5+8.,1.31,d*.5+19.84,3.54)
        lot(-11.82,d*.5+15.35,16.63,6.09)
        lot(13.41,d*.5+15.38,18.61,6.1)
        walk(1.18,-13.84,20.87,-13.84,2.08)
        walk(20.91,-13.86,20.91,25.79,2.11)
    elif key=="sh74":
        porch(19.01,.26,4.08,5.72)
        walk(18.37,.28,22.24,.28,2.53)
        walk(-19.32,10.27,22.12,10.27,2.31)
    elif key=="sh76":
        for u in (-28.1,-6.44,19.08):
            porch(u,8.5,6.17,4.66)
            walk(u,9.82,u,15.29,2.42)
        walk(-38.83,15.26,39.12,15.26,2.67)


def _works(sites):
    tiles,paths,pads,lanes = [],[],[],[]
    decks = {k:[] for k in sites}
    for key,b in sites.items():
        f=b["vah_frame"]
        _,_,w,d,_=f

        def walk(u,v,xx,zz,width=1.96):
            paths.append(([_at(f,u,v),_at(f,xx,zz)],width))

        def lot(u,v,width,depth):
            pads.append(_box(f,u,v,width,depth))

        def stone(u,v,width,depth):
            tiles.append(_box(f,u,v,width,depth))

        def level(u,v,width,depth):
            decks[key].append((u,v,width,depth))

        def porch(u,v,width,depth):
            stone(u,v,width,depth)
            level(u,v,width+.46,depth+.46)

        if key in campus.KEYS:
            campus.works(b,walk,lot,stone,level,porch)
            continue
        if key == 'gar53':
            # Keep the gradual fall of the lane across the individual bays.
            lot(0.,d*.5+1.66,w+.31,3.68)
            continue
        if key in _SOUTH_KEYS:
            _south_works(b,walk,lot,stone,level,porch)
            continue
        if key=="kr5":
            level(0.,0.,w+1.1,d+1.2)
            for u in b["vah_doors"]:
                porch(u,-d*.5-1.1,2.9,2.3)
                walk(u,-d*.5-1.6,u,-15.4,1.7)
            continue
        if key not in ("h7a","v1","v4","h12b"):
            level(0.,0.,w+1.16,d+1.33)
        if key!="h7a":
            for u in b["vah_doors"]:
                porch(u,-d*.5-1.42,3.81,3.3)
                target={"v3":-19.76,"v5":-13.52,"v6":-14.86,
                        "h7":-14.94,"h9":-11.52}.get(key,-12.)
                walk(u,-d*.5-1.49,u,target)
        for u,base,width,depth in _FRONT.get(key,()):
            porch(u,base+depth*.5-.16,width,depth+.37)

        if key=="v1":
            # The stepped side wall runs parallel with the bus yard. The
            # paving forks round the grass triangle on the Vakhitova side.
            for j in range(6):
                level(-9.56+j*3.79,22.17-j*8.81,19.84,10.33)
            # Panorama of May 2025 and the orthophoto: a long flight runs
            # square to the street, a second pavement beside it, and the
            # bus yard lies behind two strips of spruces.
            def paved(s,n,width,depth):
                tiles.append(_box(STREET,s,n,width,depth))
            paved(1277.6,309.4,4.2,15.6)
            paved(1271.7,309.2,5.6,15.4)
            paved(1276.6,299.8,13.6,5.8)
            paved(1258.3,313.6,3.2,6.6)
            paths.append(([_at(STREET,1277.3,298.),_at(STREET,1277.3,253.)],1.9))
            paths.append(([_at(STREET,1270.4,272.),_at(STREET,1283.5,272.)],2.4))
            pads.append(_box(STREET,1306.2,276.2,43.8,52.4))
            lanes.append(([_at(STREET,1324.,297.),_at(STREET,1333.5,302.),_at(STREET,1339.,309.)],8.2))
        elif key=="v3":
            walk(39.69,-19.35,39.69,20.31,2.35)
            walk(35.98,-19.57,35.98,-5.57)
            walk(-34.81,-18.05,37.41,-18.05,1.73)
        elif key=="v4":
            level(-11.09,7.3,23.87,17.04)
            level(9.46,-1.23,27.23,27.64)
            level(9.43,15.9,25.1,12.56)
            lot(10.98,17.83,23.04,15.93)
            lot(11.13,26.36,20.67,4.34)
            level(-24.63,-19.11,21.14,8.66)
            level(-40.19,3.54,8.21,21.75)
            lot(-27.22,-7.76,13.27,43.89)
            lot(-12.19,-17.54,25.47,30.13)
            walk(-51.27,9.78,-47.62,9.78,1.71)
            walk(-54.9,22.8,28.04,22.8,2.45)
            walk(-50.89,21.93,-50.89,8.81,1.69)
            walk(-23.72,14.21,-23.72,22.82,2.01)
            walk(-11.28,15.27,-22.18,15.27,1.65)
            walk(-23.69,22.38,-23.71,30.64)
        elif key=="v5":
            walk(-52.3,15.,51.92,15.,2.14)
            walk(51.5,-12.11,51.5,15.02,2.32)
            walk(-51.91,-15.3,-51.91,15.05,1.85)
            walk(49.84,2.52,55.46,2.52,2.44)
            porch(50.08,3.08,3.34,5.66)
            lot(22.13,17.21,29.61,3.05)
            lot(-16.96,-11.52,41.97,4.1)
        elif key=="v6":
            # The open court in the middle of the grove.
            tiles.append(_box(STREET,1158.8,378.5,11.4,31.))
            walk(51.88,-14.81,52.,14.41,2.33)
            walk(-48.94,-13.7,44.32,-13.7,2.25)
            walk(44.19,-13.71,51.92,-10.78,2.32)
            walk(-48.94,-13.86,-48.94,11.48)
            lot(22.99,-18.46,38.71,7.55)
            lot(-19.27,-17.95,30.67,6.49)
        elif key=="v10":
            lot(-1.51,-20.47,42.36,30.98)
            lot(-4.19,16.93,52.92,22.46)
            lot(21.83,-.67,9.75,16.33)
            lot(-22.14,-.67,11.79,17.09)
            stone(.15,7.11,39.14,3.82)
            walk(-4.55,9.61,-4.49,26.8,3.87)
            level(-.29,6.68,39.7,9.26)
            level(-5.38,-7.13,40.34,6.83)
        elif key=="v12":
            # Wide parking aisles and a paved footway along the shopfront.
            lot(-1.86,43.12,57.27,33.38)
            lot(.82,-30.9,59.42,11.63)
            lot(33.2,-.57,10.6,54.44)
            walk(-27.9,26.8,28.,26.8,3.08)
            walk(-29.09,-28.43,-29.11,61.96,2.35)
            walk(-27.,27.4,-31.,28.,3.42)
            walk(-20.5,28.2,-20.4,33.43,2.31)
            level(-.42,26.3,56.,6.44)
        elif key=="h2":
            lot(-.6,10.9,30.,6.)
            walk(-13.4,8.3,13.4,8.3,1.3)
        elif key=="mk1":
            lot(0.,8.4,30.,4.8)
        elif key=="h6":
            lot(0.,9.6,36.,6.4)
            walk(-18.4,6.95,1.,6.95,1.4)
        elif key=="h7":
            # Trodden asphalt under the windows, then uncut grass to the kerb.
            walk(-48.4,7.35,-1.4,7.35,1.6)
            walk(-1.4,7.35,.6,9.4,1.6)
            walk(.6,9.4,37.2,9.4,1.7)
            walk(37.2,9.4,39.2,7.35,1.6)
            walk(39.2,7.35,50.2,7.35,1.6)
            walk(-49.4,-15.14,-49.4,9.21,1.9)
            stone(50.6,-2.6,5.2,8.)
            porch(49.3,1.9,3.2,8.9)
            lot(57.6,-2.,9.,28.)
        elif key=="h7a":
            # The narrow re-entrant joints are at u=-16.49 and +17.40.
            for sign in (-1,1):
                level(sign*13.4,sign*10.91,12.06,16.02)
                level(sign*14.19,sign*15.09,23.41,10.04)
                porch(sign*19.07,sign*7.65,4.25,4.41)
                walk(sign*20.78,sign*7.71,sign*29.31,sign*7.75,2.33)
                walk(sign*29.28,sign*7.72,sign*29.28,sign*41.11,2.03)
            level(-.51,.61,43.64,11.66)
            walk(-29.41,25.32,29.4,25.32,1.92)
            walk(-29.28,-7.72,-29.28,43.74,2.28)
            walk(-1.36,25.13,-1.54,44.77,2.29)
            lot(-13.47,39.77,27.1,5.84)
        elif key=="h9":
            walk(-36.1,7.5,-.4,7.5,1.9)
            walk(-.4,7.5,1.7,10.17,1.9)
            walk(1.7,10.17,36.03,10.18,2.)
            walk(-36.06,-10.04,-36.06,11.53,2.33)
            walk(35.28,-14.27,35.28,10.28,1.97)
            lot(3.57,12.61,34.8,2.95)
        elif key=="h12":
            lot(-6.9,11.6,45.5,5.4)
            walk(-29.4,7.9,15.4,7.9,2.)
            level(-7.,.6,45.8,14.6)
            level(-7.,7.6,44.6,4.8)
        elif key=="kr4":
            lot(-9.4,7.4,7.4,13.)
            stone(0.,14.,11.4,2.5)
        elif key=="kr6":
            lot(0.,8.,23.4,4.6)
        elif key=="kr8":
            lot(0.,8.2,31.,3.2)
        elif key=="s54":
            stone(-.14,13.69,35.13,8.65)
            for s in (-1,1):
                stone(s*16.95,-3.11,7.32,30.76)
            stone(.64,-13.77,31.4,8.91)
            walk(-25.73,19.49,24.41,19.49,2.66)
            walk(-20.93,19.42,-20.93,-33.16,2.34)
            walk(1.16,16.22,1.16,23.54,2.73)
            lot(-13.55,24.49,15.6,3.96)
            lot(12.1,24.44,12.77,4.24)
            level(.94,9.95,14.82,7.6)
    return tiles,paths,pads,lanes,decks

def _level(sites,terrain,X,Z,step,decks):
    from photo_sovetskaya import _grade
    for key,b in sites.items():
        if key in _LEVELS:b["y"]=_LEVELS[key]
    faces = {k:dict(sov_frame=b["vah_frame"],y=b["y"]) for k,b in sites.items()}
    # Include the extended gym and the court's rear wings in the
    # search radius without changing the registered building footprint.
    for name in ("sc8","ag12"):
        if name in faces:
            x,z,w,d,a=faces[name]["sov_frame"]
            faces[name]["sov_frame"]=[x,z,102.,d,a]
    _grade(faces,terrain,X,Z,step,decks)
    if 'gu59' in sites:campus.bank(terrain,X,Z,step)
    if "v1" in sites:
        # The concourse along the right wall is one flight below the
        # street. The bus yard starts at that level and follows the slope.
        b=sites["v1"]
        x,z=b["vah_frame"][:2]
        i,j=int((x-X-95.)/step),int((z-Z-75.)/step)
        g=terrain[j:j+int(200./step),i:i+int(190./step)]
        zz,xx=np.ogrid[j:j+g.shape[0],i:i+g.shape[1]]
        s,n=_street(xx*step+X,zz*step+Z)
        low=b["y"]-1.42
        def blend(target,s0,s1,n0,n1,soft):
            dist=np.hypot(np.maximum(abs(s-(s0+s1)*.5)-(s1-s0)*.5,0.),
                          np.maximum(abs(n-(n0+n1)*.5)-(n1-n0)*.5,0.))
            k=np.clip(1.-dist/soft,0.,1.)
            g[:]+=(target-g)*k*k*(3.-2.*k)
        blend(low-(s-1283.)*.04+(302.-n)*.02,1286.,1328.,252.,301.,7.)
        blend(low-.07+1.42*np.clip((n-302.)/13.,0.,1.),1266.,1282.,296.,316.,6.)


def grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    tiles,paths,pads,lanes,decks = _works(_sites)
    _level(_sites,hgt,X0,Z0,gx[0,1]-gx[0,0],decks)
    m = mask(pads,lanes)
    np.maximum(paved,m,out=paved)
    dirt *= 1.-m
    stone *= 1.-m
    m = mask(tiles,paths)
    np.maximum(stone,m*(1.-paved),out=stone)
    dirt *= 1.-m


def court(plans,houses,line,polygon,union):
    """Paving round 7 and 9 Gafiatullina. The yard plan of 2021 shows lawn on
    the drive between them, the aerial picture and the panoramas asphalt."""
    sites={b["vah"]:b for b in houses if b.get("vah") in ("h7","h9")}
    if len(sites)<2:return
    tiles,paths,pads,_,_=_works(sites)
    hard=union([polygon(q)for q in pads])
    walk=union([polygon(q)for q in tiles]+[line(q).buffer(w*.5)for q,w in paths]).difference(hard)
    for plan in plans:
        if plan.key!="8515":continue
        layers=plan.layers
        walk=walk.difference(union([layers["drive"],layers["parking"]]))
        for k in ("grass","sand","walk"):layers[k]=layers[k].difference(union([hard,walk]))
        layers["parking"]=layers["parking"].union(hard)
        layers["walk"]=layers["walk"].union(walk)
        plan.paved=union([layers["drive"],layers["parking"],layers["walk"]])
        plan.busy=union([q for k,q in layers.items()if k!="grass"])
        plan.affected=union([plan.busy,layers["grass"]])
        plan.rim=plan.bounds.union(plan.affected)


def _outer(buildings):
    return {b["vah"]:b for b in buildings if "vah" in b}


def foundations(terrain,X,Z,DX,buildings):
    sites = _outer(buildings)
    _level(sites,terrain,X,Z,DX,_works(sites)[-1])


def outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL):
    tiles,paths,pads,lanes,_ = _works(_outer(buildings))
    m = mask(pads,lanes)
    np.maximum(road,m,out=road)
    np.minimum(walk,255-m,out=walk)
    np.minimum(trail,255-m,out=trail)
    # The dug flower bed in front of the fire station is bare soil.
    if any(b.get("vah")=="v4" for b in buildings):
        bed = mask([_box(STREET,1047.6,333.2,15.4,6.)],[])
        np.maximum(trail,bed,out=trail)
    m = mask(tiles,paths)
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-m,out=trail)


def _grove():
    rng=np.random.default_rng(1158)
    rows=[]
    for i,s in enumerate(np.arange(1131.,1192.,8.4)):
        for n in np.arange(342.+4.*(i%2),432.,8.6):
            a,b=s+rng.uniform(-1.6,1.6),n+rng.uniform(-1.6,1.6)
            if abs(a-1158.8)<8.2 and abs(b-378.5)<18.:continue
            if 1143.<a<1156. and b<353.:continue
            kind=2 if i==1 or rng.random()<.12 else int(rng.choice((3,3,4,0)))
            rows.append((a,b,kind,(.62 if kind==2 else .92)*rng.uniform(.88,1.14)))
    return rows


_GROVE = _grove()

# Vakhitova 5 has a mature birch row between the footway and the
# apartment wall. No trees in the bus and fire engine turning areas.
_ROWS = {
    "v1":_local("v1",[(s,n,2,scale) for s,rows in (
             (1273.6,((286.,1.14),(279.5,.7),(266.,.66),(260.,.6),(254.,.68))),
             (1281.9,((291.,.78),(284.5,.6),(278.5,.66),(265.,.6),(259.,.68),(253.,.62))))
             for n,scale in rows]
          # The dense grove behind the terminal and the screen of the yard.
          +[(1246.,299.,3,.9),(1242.,293.,4,1.),(1246.5,287.,3,1.),(1245.,262.,0,1.1),
            (1239.,266.,3,1.05),(1232.,262.,4,1.),(1243.,253.,4,1.05),(1235.,252.,3,1.1),
            (1251.,241.,3,1.),(1259.,238.,4,1.05),(1267.,239.,3,.95)]
          +[(1332.5+.8*(i%2),n,3+i%2,.72)for i,n in enumerate((228.,235.,242.,249.,256.,263.,270.,277.,284.))]),
    # The west side of No. 3 is an open lawn near the street.
    "v3":[(u,11.67,4,.94) for u in (-27.74,-20.47)]
         +[(u,-11.52,3,.94)for u in (-27.2,-14.4,-7.42,3.8,20.8,34.1)]
         +_local("v3",[(994.,295.,2,.55),(990.4,299.,2,.42),(996.4,287.,2,.62),(995.3,280.,2,.66),(989.,291.,2,.46)]),
    "v4":[(-29.71,18.51,0,1.06),(-25.65,18.27,0,.94),
          (26.12,18.95,0,.98),(30.62,19.65,0,1.02)],
    # Three trunks measured on the panorama (u -9.8, .4 and 5.9), the rest
    # continue the row. Tall crowns leave the lower windows open.
    "v5":[(u,v,0,s)for u,v,s in (
        (-45.,11.,1.28),(-36.2,11.6,1.4),(-27.4,11.2,1.33),(-19.3,11.7,1.42),
        (-9.8,11.6,1.36),(.4,11.7,1.45),(5.9,11.3,1.3),(16.4,11.7,1.41),
        (25.9,11.2,1.34),(35.6,11.6,1.44),(44.9,11.,1.3))],
    "v6":[(u,11.44,3,.95) for u in (-37.08,-23.78,-10.71,-4.78,3.93,15.77,29.3,36.91)]
         +[(u,v,j,s)for u,v,j,s in ((48.22,6.52,4,.89),(49.25,1.54,3,1.14),
           (48.31,-4.83,0,1.08),(45.22,-9.41,3,1.08))]
         # The grove between the house and the car park of the shops.
         +_local("v6",_GROVE),
    # Two dense dark rows on the orthophoto. Spruces are an estimate.
    "v12":[(-32.4,v,2,.5+.05*(i%3))for i,v in enumerate(
           (-20.,-15.2,-10.4,-5.6,-.8,10.,14.8,19.6,24.4))],
    # Panoramas of May 2025: tall birches and one maple by the road, trunks
    # at u 25.7, 20.3, 15.8, -2.2 and -11.4 measured, the rest estimated.
    "kr5":[(u,v,k,s) for u,v,k,s in (
        (57.,-12.8,0,1.12),(50.6,-14.,0,1.2),(44.,-12.4,3,1.02),(38.4,-13.6,0,1.16),
        (31.4,-12.6,0,1.1),(25.7,-11.,0,1.16),(20.3,-10.6,0,1.08),(15.8,-13.3,4,1.06),
        (10.4,-13.8,0,1.1),(4.6,-12.8,0,1.2),(-2.2,-13.1,0,1.18),(-6.4,-13.8,0,1.08),
        (-11.4,-12.2,0,1.2),(-17.4,-13.4,0,1.12),(-24.2,-12.9,4,1.05),(-30.2,-13.6,0,1.18),
        (-36.,-12.4,3,1.04),(-42.4,-13.8,0,1.16),(-51.8,-12.8,4,1.1),(-57.8,-13.4,0,1.1),
        (36.,-9.6,5,.8),(-14.6,-9.8,7,1.2),(27.,-13.9,7,1.1))]
         # Birches and a clump beyond the end of No. 3, in the same frame.
         +_local("kr5",[(-7.,12.6,0,1.12),(-6.4,17.4,0,1.2),(5.2,13.2,0,1.16),(12.4,13.8,0,1.1),
                        (-21.,12.6,0,1.08),(-20.4,6.,3,1.),(1.,18.,0,1.1)],"KR3"),
    "h7a":[(u,17.92,3,.94) for u in (-22.24,-12.86,-7.2,-1.69)]
          +[(17.9,-12.1,3,.86),(2.14,-16.2,0,.96),(24.67,-4.34,3,1.09)],
}

# Locally modelled forecourts. Green strips between them are retained.
_CLEAR = {
    # Lawns with no trees on either side of the terminal, by s and n.
    "street":[(1236.,1257.,303.,317.5),(1097.,1115.,313.,317.8),(1283.,1330.,302.5,316.5)],
    "v1":[(-21.,8.,25.,40.),(1.,23.,-30.,38.),(-3.,12.,16.,26.)],
    "v3":[(33.9,51.,-8.5,12.),(5.,33.9,7.,16.)],
    "v4":[(-24.6,23.,9.,26.),(-52.3,-13.,-24.8,15.2)],
    "v5":[(-49.,49.,6.,14.)],
    "v6":[(44.2,53.42,-11.,10.)],
    "v10":[(-25.,23.,-34.,25.)],
    "v12":[(-36.,34.,-26.,59.)],
    "h2":[(-15.,14.,-8.,15.)],
    "h6":[(-19.,19.,5.,14.)],
    "mk1":[(-16.,17.,-7.,13.)],
    "kr5":[(-62.,62.,-16.5,-6.6)],
    "kr4":[(-13.,8.,11.,19.),(-13.,-5.,-2.,13.)],
    "kr6":[(-13.,13.,5.,11.)],
    "kr8":[(-16.,16.,6.,11.)],
    "h7":[(-48.,64.,5.,13.),(47.,64.,-14.,6.)],
    "h9":[(-34.,34.,5.,15.)],
    "h7a":[(-10.,5.,7.,71.)],
    "h12":[(-29.5,15.5,6.,15.)],
    "s54":[(-22.,24.,-16.,25.)],
}


# Open the actual shop approaches. Long smooth-barked rows on Shashina
# have their own pruned-tree meshes and should not receive duplicate trees.
for _key,_items in _S_LIMES.items():
    _CLEAR.setdefault(_key,[]).extend((u-2.84,u+2.84,v-2.97,v+2.97)
                                     for u,v in _items)
_CLEAR.update({
    "sh31":[(-34.,34.,6.,14.1)], "sh33":[(-41.,-32.5,-4.,4.)],
    "sh35":[(-40.6,-32.,-4.,5.8)], "sh37":[(-34.,34.,6.,16.)],
    "sh40":[(-30.,31.,6.,13.14)], "sh40a":[(-8.,8.,-3.,8.)],
    "sh41":[(-4.5,4.6,5.4,19.1)], "sh43":[(-36.,-24.,5.,12.6)],
    "sh53":[(-40.,-32.,-6.,12.)],"sh53b":[(-21.,10.,-14.,19.)],
    "sh55":[(-54.,54.,25.,32.),(-9.8,7.1,27.,43.)],
    "sh68":[(-19.,19.,-13.,26.)], "sh74":[(16.,23.,-2.7,3.)],
    "sh76":[(-34.,32.,6.,13.3)],
})
_CLEAR["sh42"].append((-19.,-5.,-14.,-9.))
_CLEAR["sh44"].append((-5.,.6,5.,12.7))
_ROWS.update({
    "sh31":[(u,14.01,0,s)for u,s in ((-31.,.87),(-15.27,.92),(-5.4,1.01),
                                                    (2.12,.97),(19.92,1.05))],
    "sh31a":[(u,12.41,3,.94)for u in (-26.63,-18.68,-4.47,11.02,25.44)],
    "sh33":[(-38.3,4.61,0,.98),(-38.54,-6.02,3,.99)],
    "sh35":[(-39.02,6.11,0,1.04),(-38.39,-5.61,3,1.09)],
    "sh37":[(u,16.56,3,.91)for u in (-24.01,-13.6,-4.3,5.22,19.69,28.22)],
    "sh40":[(-20.69,14.89,1,1.17),(-15.8,15.46,0,.96),
            (-10.87,17.26,3,.99),(-6.07,21.02,3,1.08),
            (7.12,26.67,1,1.19),(17.51,25.35,1,1.22)],
    "sh41":[(u,13.43,0,.97)for u in (-30.2,-23.41,-14.62,-8.13,9.56,16.42,24.51,31.11)],
    "sh43":[(-40.53,7.33,0,.97),(-39.54,-5.18,3,.94)],
    "sh45a":[(-42.28,7.26,0,1.03),(-41.44,-5.79,3,.94)],
    "sh47":[(-13.51,10.48,3,.98),(12.51,8.85,3,1.12)],
    "sh53":[(15.13,9.01,9,.53)],
    "sh55":[(u,v,0,s)for u,v,s in ((-48.7,37.83,.98),(-35.33,38.52,1.1),
               (-27.4,38.74,.94),(-18.34,38.73,1.05),(12.34,38.69,.99),
               (21.71,38.42,.97),(31.84,37.52,1.02),(39.49,38.64,.87),(49.13,37.51,.91))],
    "sh56":[(-20.32,6.22,3,.97),(-20.83,-7.76,3,.91)],
    "sh58":[(-8.04,8.16,3,1.01),(-2.31,9.26,3,1.08),(5.24,8.94,3,.95)],
    "sh76":[(u,12.27,3,1.04)for u in (-19.6,-13.42,4.16,11.52,27.61)]
})


_ROWS.update(campus.ROWS)
_CLEAR.update(campus.CLEAR)


def _plant(sites,tr,free):
    from scipy.spatial import cKDTree
    keep = np.ones(len(tr),bool)
    rng = np.random.default_rng(197211)
    for key,b in sites.items():
        x,z,w,d,a = b["vah_frame"]
        idx = np.flatnonzero((abs(tr[:,0]-x)<84.)&(abs(tr[:,1]-z)<84.))
        dx,dz = tr[idx,0]-x,tr[idx,1]-z
        u,v = dx*cos(a)+dz*sin(a),dz*cos(a)-dx*sin(a)
        for l,r,near,far in _CLEAR.get(key,()):
            keep[idx[(u>l)&(u<r)&(v>near)&(v<far)]]=False
        for door in b["vah_doors"]:
            if key!="h7a":
                keep[idx[(abs(u-door)<1.9)&(v<0.)&(v>-d*.5-5.)]]=False
    if "v1" in sites:
        s,n=_street(tr[:,0],tr[:,1])
        for l,r,near,far in _CLEAR["street"]:
            keep[(s>l)&(s<r)&(n>near)&(n<far)]=False
    occupied=cKDTree(tr[keep,:2])
    claimed,trees=[],[]
    for key,b in sites.items():
        for u,v,kind,scale in _ROWS.get(key,()):
            for shift in (0.,-.75,.65,-1.25,1.16):
                x,z=_at(b["vah_frame"],u,v+shift)
                if not free(x,z):continue
                if occupied.query([x,z],distance_upper_bound=2.61)[0]<2.61:continue
                if any((x-a)**2+(z-c)**2<6.87 for a,c in claimed):continue
                claimed.append((x,z))
                trees.append((x,z,kind+rng.uniform(.012,.98),scale*rng.uniform(.94,1.06)))
                break
    return keep,np.asarray(trees,dtype=np.float32).reshape(-1,4)


# Uncut grass on the panoramas: between the path and the kerb of No. 7, by
# the end of No. 9 and under the birches of Krasnokamskaya.
_GRASS = {
    "h7":[(-47.4,9.1,-1.6,9.1,.75),(39.8,9.1,46.6,9.1,.75)],
    "h9":[(-35.6,9.3,-1.4,9.3,.7)],
    "kr5":[(-60.,-14.6,60.,-14.6,.8),(-60.,-9.4,60.,-9.4,1.5)],
}


def _long_grass(sites,free):
    rng=np.random.default_rng(1135)
    for b in sites.values():b.pop("vah_grass",None)
    for key,rows in _GRASS.items():
        if key not in sites:continue
        b=sites[key]
        for u0,v0,u1,v1,half in rows:
            thick=2.4 if half<1. else .7
            for _ in range(int(np.hypot(u1-u0,v1-v0)*half*2.*thick)):
                k=rng.random()
                u,v=u0+(u1-u0)*k,v0+(v1-v0)*k+rng.uniform(-half,half)
                if key=="kr5" and min(abs(u-q)for q in b["vah_doors"])<1.3:continue
                x,z=_at(b["vah_frame"],u,v)
                if all(free(x+i,z+j)for i in(-.5,.5)for j in(-.5,.5)):
                    b.setdefault("vah_grass",[]).extend([round(x,1),round(z,1)])


def landscape(tr,way,bm,spots,X0,Z0):
    seats = [(p["x"],p["z"]) for p in spots]

    def free(x,z):
        i,j=int(x-X0),int(z-Z0)
        if min(i,j)<2 or i>=way.shape[1]-2 or j>=way.shape[0]-2:return False
        return (way[j,i]<.34 and bm[j-1:j+2,i-1:i+2].max()<.22
                and all((x-a)**2+(z-b)**2>2.45 for a,b in seats))

    keep,new = _plant(_sites,tr,free)
    _long_grass(_sites,free)
    return np.vstack((tr[keep],new))


def outer_trees(trees,road,walk,X,Z,PIXEL,sample):
    def free(x,z):
        i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
        return road[j,i]<80 and walk[j,i]<107

    keep,new = _plant(_sites,trees[:,[0,2,3,4]],free)
    if not new.size:return trees[keep]
    x,z,kind,scale = new.T
    yaw = np.random.default_rng(197212).uniform(0,2*pi,len(x))
    placed = np.column_stack((x,sample(x,z)-.135,z,kind,scale,yaw))
    return np.vstack((trees[keep],placed.astype("<f4")))


PARKING = {
    "sh31":[(u,-15.08,pi*.5)for u in (-26.9,-23.84,-17.71,-11.64,12.41,15.48,21.69)],
    "sh40":[(u,18.86,-pi*.5)for u in (4.11,7.28,13.58,16.74,19.83)],
    "sh53b":[(-20.88,v,0.)for v in (-12.3,-9.17,-2.61,4.11,7.36,13.78)],
    "sh68":[(u,25.85,-pi*.5)for u in (-17.84,-11.62,-8.36,9.11,12.25,18.39)],
    "v1":[(*_local("v1",[(s,n,0,0)])[0][:2],a) for s,n,a in ((1289.,299.,.456),(1322.,262.,2.027),(1322.,268.,2.027))],
    "v5":[(u,17.14,0.)for u in (11.,20.2,27.1,33.25)],
    "v6":[(u,-18.48,pi*.5)for u in (9.1,12.11,18.39,21.46,24.77,31.43,34.52)],
    "v12":[(u,v,(1 if i%4 else -1)*pi*.5)
           for i,u in enumerate((-22.,-18.92,-15.84,-9.68,-6.6,-.44,2.64,5.72,8.8,14.96))
           for v in ((40.4,45.9) if i%3 else (45.9,))]
          +[(u,-28.3,pi*.5)for u in (-17.81,-14.69,-11.61,-4.92,4.15,7.21,13.55)]
          +[(33.4,v,0.)for v in (9.,5.9,-2.6,-5.7,-12.,-15.1,-21.3)],
    "h2":[(u,11.2,-pi*.44) for u in (-9.4,-5.6,-1.8,4.6,8.4)],
    "h6":[(u,9.9,pi*.45)for u in (-14.6,-11.2,-7.7,-4.3)],
    "h7":[(54.1,-.6,0.),(54.1,-6.4,pi)],
    "h12":[(u,12.1,-pi*.43)for u in (-26.4,-23.1,-19.8,-16.5,-9.4,-6.1,-2.8,.6,3.9,7.2,10.5)],
    "kr5":[(u,-17.6,0. if i%3 else pi)for i,u in enumerate((41.6,29.,22.8,8.6,2.4,-10.4,-23.4,-29.8,-42.4))],
    "kr6":[(3.2,8.6,0.),(-9.,8.6,pi)],
    "kr4":[(-9.6,5.6,pi*.5)],
    "h7a":[(-23.62,39.77,pi*.5),(-15.53,39.77,pi*.5),(-12.4,39.77,pi*.5)],
    "h9":[(-13.02,12.62,0.),(-6.42,12.62,pi),(17.36,12.62,0.)],
    "s54":[(-9.85,24.35,pi),(10.09,24.43,0.)],
}


PARKING.update(campus.PARKING)


def park(d,stalls,stops,zebra):
    from photo_kuibysheva import checked_stalls
    frames = {b["vah"]:b["vah_frame"] for b in d.core["houses"]+d.city["houses"] if "vah" in b}
    checked_stalls(d,stalls,stops,zebra,frames,PARKING,outer=True)


# The separate motorway planting pass runs after the two terrain passes.
# Exclude only the shop canopies and those forecourts the photos show open.
_VIEWS=[(complex(x,z),complex(cos(a),-sin(a)),_CLEAR[key])for key,x,z,a in (
    ("sh31",-466.07,960.12,1.547),("sh33",-435.4,1027.5,-.028),
    ("sh35",-434.93,1065.61,-.018),("sh37",-433.04,1102.83,-.022),
    ("sh39",-460.12,1156.8,1.539),("sh40",-522.05,974.15,-1.589),
    ("sh40a",-499.61,995.92,-1.622),("sh41",-450.5,1222.,1.54),
    ("sh42",-512.5,1020.,3.109),("sh43",-423.04,1279.9,-.028),
    ("sh44",-500.,1060.42,-1.608),("sh50",-496.8,1199.46,-1.608),
    ("sh52",-505.11,1228.58,-.032),("sh53",-447.5,1562.5,1.533),
    ("sh53b",-401.54,1594.,.918),("sh55",-381.1,1694.8,.93),
    ("sh60",-495.38,1372.7,-1.609),("sh64",-485.71,1455.5,-1.61),
    ("sh66",-495.3,1488.67,-.032),("sh68",-506.35,1532.33,-1.624),
    ("sh70",-493.8,1577.18,3.11),("sh72",-481.88,1611.1,-1.6),
    ("sh74",-492.,1646.02,-.042),("sh76",-456.08,1721.6,-2.16),
    ("h2",420.34,882.63,.75),("h6",365.19,835.43,.74),
    ("mk1",391.6,863.6,.7526),("kr5",480.42,786.74,.746-pi),
    ("kr4",394.58,757.71,2.361+pi*.5),("kr6",413.77,767.68,.743-pi),
    ("kr8",442.56,796.98,-2.395),
    ("h7a",314.23,905.36,-2.41),
    ("h7",396.88,901.49,-2.389),("h9",315.01,832.94,-2.4),
    ("h12",341.28,814.31,.741),("v4",3.86,1225.65,-2.38),
    ("street",*STREET[:2],STREET[4]),("v1",215.35,1325.64,.3048),("v3",42.92,1152.8,2.3492),
    ("v5",88.43,1235.04,.76),("v10",93.63,1394.23,-2.41),
    ("v12",149.9,1387.87,2.31),("s54",-508.43,1265.61,-1.59),
)]


def clear_sight(q):
    if campus.clear_sight(q):return True
    if not (-567.<q.real<536. and 690.<q.imag<1789.):
        return False
    for origin,rotation,areas in _VIEWS:
        delta = (q-origin)*rotation
        for l,r,near,far in areas:
            if l<delta.real<r and near<delta.imag<far:return True
    return False
