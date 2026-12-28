"""Tukaya, the end of the boulevard and back courts of Leningradskaya.

Every distance is in metres relative to the photographed street face.
In a facade frame, u is positive to the right as seen from the road,
and v is positive towards the camera. The exterior map has a coarser
grid but shares the same building frames and apron edges at z=950.
"""
from math import cos, sin, hypot, pi

import numpy as np
import photo_gagarina

from photo_kuibysheva import _at, _box


# OSM way, address, number of floors, street-facing side, roof colour.
# The numbered wings 26–29 belong to the Leningradskaya generator.
# On the house cards 28966410 is 24. The 22 card and its entrances
# refer to way 28966412, the neighbouring wing on Prospekt Lenina.
SITES = {
    31132528: ("t1",   5,-1,"81786d"),
    31132519: ("t2",   5, 1,"a73329"),
    28965532: ("t4",   2,-1,"557369"),
    28965739: ("t5",   2, 2,"9a4536"),
    28965531: ("t6",   2,-1,"617d79"),
    28965747: ("t7",   2,-2,"52766d"),
    28965533: ("t8",   2, 1,"598075"),
    28965540: ("t8a",  2, 1,"62867b"),
    28965740: ("t9",   2, 1,"398758"),
    28965534: ("t10",  2, 1,"597367"),
    28965535: ("t12",  2,-1,"466894"),
    28944093: ("t13",  4, 1,"526d90"),
    30323413: ("t14",  4,-1,"546f9b"),
    28944087: ("t15",  4, 1,"747373"),
    28944095: ("t15a", 5,-1,"777570"),
    28994764: ("t16",  4, 1,"516d9a"),
    28994763: ("t16a", 5,-1,"796f6b"),
    28944086: ("t17",  4, 1,"747572"),
    28994765: ("t18",  4,-1,"626587"),
    28966410: ("t24",  5,-1,"6c6965"),
    354003482:("t24a", 4,-1,"814842"),
    261130561:("t26a", 1, 1,"786d65"),
    28966409: ("t27a", 2, 1,"745756"),
    28966614: ("t30",  3, 1,"854435"),
    254907531:("t32a", 3, 1,"8c3d37"),
    28999857: ("t33",  3,-1,"914435"),
    31127482: ("g42",  3,-1,"914435"),
    304623800:("t34",  2,-1,"964536"),
    298786814:("t36",  1, 1,"7d796c"),
    28966424: ("l34a", 2, 1,"787372"),
    248977096:("l36a", 6, 1,"855542"),
    154979626:("l38a", 1, 1,"427d87"),
    28966608: ("l49a", 5,-1,"746960"),
    89422244: ("l71a", 2, 1,"767376"),
    28995679: ("l73a", 2,-1,"4b757e"),
    298761078:("l75a", 1, 2,"515f7d"),
    676828617:("l83",  6, 1,"766560"),
}
DESIGNED = set(SITES)

# Stair axes measured from mapped entrances, including the two doors
# near the ends at no. 24 and the three rear stairwells at no. 30.
DOORS = {
    "t1":(-37.6,-19.5,-5.6,9.2,24.4,42.),
    "t2":(-43.2,-26.4,-9.6,5.6,22.4,38.4),
    "t4":(-7.3,6.5),"t6":(-9.2,6.4),"t8":(-10.7,7.3),"t9":(1.7,),
    "t10":(-8.2,5.3),"t12":(-7.4,5.2),
    "t13":(-9.2,11.3),"t14":(-7.2,10.4),
    "t15":(-20.8,-2.3,19.),"t16":(-17.8,1.1,19.5),
    "t16a":(-38.5,-20.9,-5.3,9.,24.6,40.6),
    "t17":(-17.8,-.5,18.7),"t18":(-17.2,1.7,21.),
    "t24":(-25.65,),"t24a":(-8.7,16.7),
    "t30":(-12.7,.0,17.6),"t33":(-19.1,3.8),"g42":(7.7,),"t32a":(-11.1,5.4),
    "t15a":(-18.,.4,18.),"l36a":(-8.8,15.9),"l49a":(-20.7,-4.7,13.3),
    "l83":(-1.4,),
}

# Match the terraces on the corners and avoid losing the lower walls
# where the pedestrian alley crosses the split between map grids.
_LEVELS = {"t30":13.787, "t33":9.52, "g42":9.52}
_MIRROR = {28966614: [235.0863,991.401,86.5604,15.0883,-2.3829]}
# The OSM outlines of nos. 14, 16 and 18 stand too close to the street. Eaves
# on the aerial image and the panoramas of May 2025 give 33.5-34 m between the
# fronts, the outlines 27.5-28.7 m. The yard lane and yard plan 8640 are
# moved by the same distance in their own source files.
_SETBACK = {"t14":4., "t16":4., "t18":4.}
_sites = {}


def _assign(b):
    key,lv,side,roof = SITES[b["id"]]
    if key in _SETBACK and "tuk" not in b:
        x,z,w,d,a = b["rect"]
        s,n = _along(x,z)
        x,z = _at(_AXIS,s,n+_SETBACK[key])
        b["rect"] = [round(x,3),round(z,3),w,d,a]
    x,z,w,d,a = b["rect"]
    if abs(side)==2:
        a += side*pi*.25
        w,d=d,w
    elif side<0:
        a += pi
    if key in _LEVELS:b["y"] = _LEVELS[key]
    b.update(tuk=key,lv=lv,roof=roof,
             tuk_frame=[x,z,w,d,round((a+pi)%(2*pi)-pi,6)],
             tuk_doors=list(DOORS.get(key,())))


# Both corner shops have two storeys in the panoramas. Roof colours come from
# the panoramas and the aerial image.
_CORNERS = {
    28965737: dict(lv=2,roof="a8323c",survey=dict(wall="e6dcc4",trim="efe9dc",socle="7f3a36")),
    28965738: dict(lv=2,roof="a7b1b6",survey=dict(wall="ece4d6",trim="d9a58c",socle="a9a398")),
}


def revise(houses):
    _sites.clear()
    for b in houses:
        if b["id"] in SITES:
            _assign(b)
            _sites[b["tuk"]] = b
        elif b["id"] in _CORNERS:
            b.update(_CORNERS[b["id"]])
    if "t26a" in _sites:
        for i,r in _MIRROR.items():
            b = dict(id=i,rect=r)
            _assign(b)
            _sites.setdefault(b["tuk"],b)

# The alignment of the paths follows the frontage, not the roof ridge.
# Walk endpoints and the turn in the verge at Shashina are separate from
# the service lanes in the road layer.
_FORE = {
    # local left and right limits, mean distance, width
    # Panoramas of May 2025 have grass between the kerb and a narrow walk
    # under the walls. Nothing runs along the middle of the lawns.
    "t1":(-51.2,60.,11.2,2.1), "t2":(-60.,53.7,10.,2.),
    "t8":(-24.2,30.6,10.2,1.75),
    "t12":(-23.9,23.4,21.13,2.1),
    "t5":(-21.8,24.2,22.6,2.05), "t7":(-36.9,28.6,44.01,2.12),
    "t9":(-21.,31.,12.7,2.4),
    "t13":(-25.8,35.6,8.3,2.1), "t15":(-39.8,39.,8.15,1.88),
    "t17":(-38.3,32.2,8.6,2.27),
    "t14":(-34.2,21.9,7.95,2.03), "t16":(-39.3,36.16,8.,2.07),
    "t18":(-31.5,40.5,8.25,2.13), "t24":(-32.,35.,11.18,2.25),
    "t30":(-37.1,43.2,12.77,2.39),"t33":(-32.8,30.94,14.55,2.37),
    "g42":(-21.21,17.66,10.58,2.09),"t34":(-37.29,37.28,17.37,2.26),
}

# u, face distance from building centre, raised landing width, depth.
_STEPS = {
    "t1":[(-14.55,6.25,4.59,3.8)],
    "t5":[(-6.6,20.23,2.6,1.3),(6.,20.23,3.2,1.9),(14.3,20.23,4.4,2.4)],
    "t7":[(-2.87,15.,5.45,3.94)],
    "t8":[(-6.77,5.39,4.21,3.47),(13.85,5.39,4.98,3.67)],
    "t8a":[(-.41,3.81,5.12,3.84)],
    "t9":[(2.4,7.96,6.58,3.95)],
    "t13":[(-16.8,6.25,2.8,1.3),(-6.47,6.25,2.2,1.3),(6.86,6.25,1.7,1.2),(13.78,6.25,11.72,3.81)],
    "t15a":[(9.68,6.66,4.71,3.83)],
    "t15":[(-20.9,6.25,2.4,1.5),(-4.6,6.25,2.4,1.6)],
    "t17":[(-21.71,6.25,2.,1.3),(-17.62,6.25,2.3,1.3),(3.52,6.25,3.7,1.6)],
    "t18":[(17.6,6.25,2.6,1.9)],
    "t24":[(8.7,7.5,6.41,3.56)],
    "t27a":[(.48,13.,5.88,3.71)],
    "t34":[(10.43,11.65,7.39,4.51)],
    "l34a":[(.04,3.13,4.06,3.57)],
    "l38a":[(-2.46,7.55,4.06,3.57)],
    "l71a":[(2.42,6.54,5.16,3.65)],
    "l73a":[(-.02,4.47,5.17,3.87)],
    "l75a":[(.03,3.32,4.08,3.74)],
}


# Street axis: metres from the panorama point at house 1 towards Shashina,
# and metres to the right of it (the even side).
_AXIS = (-506.13,254.98,0.,0.,.7608)
# Middle of the grove before no. 36.
_YARD_36 = (370.0,1101.5)
DRIVE_6_8 = [(-387.4,376.8),(-401.5,386.),(-408.5,391.),(-420.,390.)]
# Car park before no. 11, seen on aerial images only.
_COURT_11 = (298.5,-13.,27.,18.)
# Openings in the kerb: from, to, side.
_OPEN = [(167.,173.,1.),(257.,263.,-1.),(284.5,312.5,-1.),(147.,152.,-1.)]


def _along(x,z):
    dx,dz = x-_AXIS[0],z-_AXIS[1]
    c,s = cos(_AXIS[4]),sin(_AXIS[4])
    return dx*c+dz*s,dz*c-dx*s


def dropped(q):
    """Kerb stones left out where a drive leaves Tukaya."""
    if photo_gagarina.dropped(q):return True
    s,n = _along(q.real,q.imag)
    return abs(n)<7. and any(a<s<b and n*side>0. for a,b,side in _OPEN)


# The carriageway drifts to the odd side after Shashina.
def _verge(s,n):
    """Strip of generated walk beside the kerb from no. 13 to no. 18."""
    side = abs(n+1.8+(s-350.)*.0185)
    return (s>337.)&(s<541.)&(side>3.)&(side<8.4)


def _lawns(gx,gz,stone):
    """The generated walks beside both kerbs do not exist from the start of
    the street to no. 18: grass reaches the kerb in every panorama."""
    s,n = _along(gx,gz)
    side = abs(n)
    cut = (s>-62.)&(s<59.)&(side>3.)&(side<9.9)
    cut |= (s>88.)&(s<270.)&(n>3.)&(n<9.9)
    cut |= (s>88.)&(s<284.)&(n<-3.)&(n>-9.9)
    cut |= _verge(s,n)
    # No. 24 has one walk by the wall and a lawn with trees before it.
    cut |= (s>701.)&(s<756.)&(n>37.4)&(n<47.)
    stone[cut] = 0.


def _works(sites):
    tiles,paths,pads,lanes = [],[],[],[]
    # The walk under the walls goes on past the gardens between the houses.
    for left,right in (("t6","t4"),("t12","t10")):
        if left in sites and right in sites:
            a,b = sites[left]["tuk_frame"],sites[right]["tuk_frame"]
            paths.append(([_at(a,a[2]*.5+2.,a[3]*.5+1.23),_at(b,-b[2]*.5-2.,b[3]*.5+1.23)],1.46))
    if "t9" in sites:
        pads.append(_box(_AXIS,*_COURT_11))
    decks = {k:[] for k in sites}
    for key,b in sites.items():
        f=b["tuk_frame"]
        _,_,w,d,_=f

        def walk(u,v,xx,zz,width=1.81):
            paths.append(([_at(f,u,v),_at(f,xx,zz)],width))

        def landing(u,v,width,depth):
            tiles.append(_box(f,u,v,width,depth))
            decks[key].append((u,v,width+.36,depth+.26))

        def lot(u,v,width,depth):
            pads.append(_box(f,u,v,width,depth))

        if key in _FORE:
            a,c,v,width=_FORE[key]
            walk(a,v,c,v,width)
        if key in _LEVELS:
            decks[key].append((0.,0.,w+1.68,d+1.74))
        for u,base,width,depth in _STEPS.get(key,()):
            landing(u,base+depth*.5-.124,width,depth+.32)
            to = _FORE[key][2] if key in _FORE else d*.5+7.86
            if to>base+depth-.26:walk(u,base+depth-.26,u,to,2.51)
        if key in ("t4","t6","t8","t10","t12"):
            walk(-w*.5-2.,d*.5+1.23,w*.5+2.,d*.5+1.23,1.46)
            for s in (-1.,1.):
                x = s*(w*.5+2.)
                walk(x,-d*.5-3.1,x,d*.5+1.27,1.46)
        for u in b["tuk_doors"]:
            base = -d*.5
            if key=="t24":
                continue
            if key=="t33" and u>0:base = -4.57
            if key=="l36a" and u<0:base = -5.91
            if key=="t30" and abs(u)>26:base = -5.51
            depth = 2.45 if key in ("t6","t8","t24a","l83") else 3.14
            landing(u,base-depth*.5+.14,3.8,depth+.31)
            to = {"t7":-31., "t8":-9.17, "t9":-17.4, "t15a":-14.,
                  "t30":-20.95,"t32a":-25.3,"t33":-16.2,"g42":-12.14,
                  "t24a":-8.51,"t16a":-15.29,"l36a":-16.09,"l49a":-12.4}.get(key,base-5.0)
            if to<base-depth:
                walk(u,base-depth+.41,u,to,2.03)
        if key=="t1":
            walk(-14.56,10.2,-14.56,11.2,1.97)
        elif key=="t4":
            walk(15.71,-2.81,15.71,6.67,1.95)
        elif key=="t5":
            # The crossing walk from the end of the house to the car park.
            walk(24.2,22.6,22.4,42.4,3.2)
        elif key=="t6":
            walk(-15.17,6.63,-24.5,6.63,1.6)
        elif key=="t7":
            lot(-6.6,57.11,65.3,8.74)
            lot(-7.3,62.24,64.7,3.94)
            walk(-2.87,24.01,-2.87,52.95,2.81)
            lot(27.4,50.6,15.,13.4)
            walk(-19.89,27.47,17.86,27.47,2.07)
        elif key=="t8":
            walk(13.71,10.,22.84,16.12,2.19)
            walk(22.84,16.12,29.4,21.4,1.77)
            lanes.append((DRIVE_6_8,4.2))
            walk(-22.96,-8.49,22.97,-8.49,1.91)
        elif key=="t8a":
            walk(-32.,12.45,32.,12.45,2.17)
            walk(32.,12.45,39.88,27.61,2.21)
            walk(39.88,27.61,39.88,47.26,2.37)
            walk(-.41,12.41,-.41,51.25,2.05)
        elif key=="t9":
            lanes.append(([_at(f,14.7,31.),_at(f,14.7,19.5),_at(f,14.2,11.)],4.4))
            walk(-9.5,-17.2,10.23,-17.2)
        elif key=="t10":
            walk(15.1,6.56,19.6,6.56,1.6)
        elif key=="t12":
            lot(1.,18.,22.1,13.8)
            lot(-14.73,19.36,9.34,6.41)
            walk(-15.06,7.26,-22.,7.31,2.01)
            walk(-14.96,-8.2,-15.08,17.23,2.15)
        elif key=="t13":
            walk(-23.41,-12.01,-23.37,8.4,2.4)
            # Round the steps and the ramp of the right-hand pharmacy.
            tiles.append(_box(f,14.3,11.1,17.,2.3))
            walk(6.4,8.3,6.4,11.1,1.9)
            walk(22.2,11.1,22.2,8.3,1.9)
        elif key=="t15a":
            walk(-25.89,-14.22,29.91,-14.22,2.14)
            walk(29.91,-14.22,29.91,15.13,2.2)
            walk(-5.4,14.53,29.91,14.53,1.99)
        elif key=="t17":
            tiles.append(_box(f,0.,8.3,54.6,3.9))
            # Tiled approach from the kerb to the white doors.
            walk(3.4,10.,3.4,16.2,3.3)
        elif key=="t24":
            for s,z in ((1.,-2.91),(-1.,-5.04)):
                landing(s*(w*.5+1.52),z,3.74,4.05)
                walk(s*(w*.5+2.6),-12.29,s*(w*.5+2.6),11.23,2.13)
        elif key=="t26a":
            walk(-9.34,4.96,9.11,4.96,2.64)
            walk(6.11,4.97,11.9,6.46,1.92)
        elif key=="t27a":
            walk(.43,19.56,.43,23.85,2.06)
            walk(-19.1,18.21,20.1,18.21,2.26)
        elif key in ("t30","t33"):
            for u in ((-32.33,33.1) if key=="t30" else (-20.,23.42)):
                walk(u,_FORE[key][2],u,29.6,2.21)
            if key=="t30":
                walk(-.18,12.72,-.18,29.6,2.27)
                walk(-45.42,-20.3,-45.42,12.81,1.96)
            else:
                walk(-28.14,-14.98,-28.14,14.41,1.98)
        elif key=="t34":
            walk(10.43,17.37,11.26,26.03,2.86)
            walk(-31.75,17.46,-31.75,26.31,2.04)
        elif key=="l36a":
            walk(-23.11,-15.94,21.,-15.94,2.04)
            walk(19.36,-15.71,20.53,-23.41,2.3)
        elif key=="l49a":
            walk(-26.99,-12.18,27.32,-12.18,1.91)
            walk(27.29,-11.96,27.3,9.34,1.93)
        elif key in ("l34a","l71a","l73a"):
            walk(-w*.5-2.1,d*.5+5.25,w*.5+2.04,d*.5+5.25,1.95)
            if key=="l34a":walk(.03,13.07,.03,39.97,2.15)
            if key=="l71a":walk(20.96,12.34,53.42,12.34,2.18)
            if key=="l73a":
                walk(17.91,14.01,28.27,21.11,2.14)
                walk(28.24,21.11,36.16,21.36,2.21)
        elif key in ("l75a","l38a"):
            walk(.04,d*.5+4.63,.02,d*.5+13.71,1.91)
    return tiles,paths,pads,lanes,decks



def _lake_end(b,terrain,X,Z,step):
    """Continue the Tukaya Street terrace down to the drive at the lake.

    The lane parallel to the north-west gable turns behind the block.
    Grade it as one rounded embankment. Levelling each porch in
    isolation left a 3.3 m change across two diagonal terrain cells.
    """
    x,z,w,d,a=b["tuk_frame"]
    xx,zz=_at(b["tuk_frame"],w*.5,.0)
    i,j=max(0,int((xx-X-36.)//step)),max(0,int((zz-Z-36.)//step))
    right=min(terrain.shape[1],int((xx-X+36.)//step)+2)
    bottom=min(terrain.shape[0],int((zz-Z+36.)//step)+2)
    if i>=right or j>=bottom:return
    gz,gx=np.ogrid[j:bottom,i:right]
    dx,dz=gx*step+X-x,gz*step+Z-z
    u=dx*cos(a)+dz*sin(a)
    v=dz*cos(a)-dx*sin(a)
    patch=terrain[j:bottom,i:right]
    corner=np.hypot(np.maximum(u-w*.5-1.11,0.),
                    np.maximum(abs(v+.721)-d*.5-2.04,0.))
    # A gentle crown allows the curb and the grass verge to follow the
    # same ramp. North of the drive retain the old lakeside level.
    # Retain a flatter tread at the centre of the north-west drive.
    face=np.clip((u-w*.5-.76)/4.91,0.,1.)
    rise=np.interp(corner,(0.,1.,3.,4.31,6.83,8.13,12.76,14.4),
                        (0.,.122,.824,1.161,1.327,1.569,3.376,3.79))
    q=np.clip(corner/13.24,0.,1.)
    fall=q*(.45+.55*q*(3.-2.*q))*3.79
    fall+=(rise-fall)*face*face*(3.-2.*face)
    limit=np.clip((u-w*.5+22.6)/12.6,0.,1.)
    apron=np.clip((16.-corner)/5.8,0.,1.)
    weight=limit*limit*(3.-2.*limit)*apron*apron*(3.-2.*apron)
    target=b["y"]-fall
    patch+=weight*np.maximum(.0,target-patch)


def _level(sites,terrain,X,Z,step,decks):
    # Use the same smooth apron falloff as the opposite side of the
    # boulevard, while keeping the two sets of site keys independent.
    from photo_sovetskaya import _grade
    faces = {k:dict(sov_frame=b["tuk_frame"],y=b["y"]) for k,b in sites.items()}
    _grade(faces,terrain,X,Z,step,decks)
    if 't2' in sites:_lake_end(sites['t2'],terrain,X,Z,step)


def grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    tiles,paths,pads,lanes,decks = _works(_sites)
    _level(_sites,hgt,X0,Z0,gx[0,1]-gx[0,0],decks)
    zz,xx = np.ogrid[:stone.shape[0],:stone.shape[1]]
    _lawns(xx+X0,zz+Z0,stone)
    m = mask(pads,lanes)
    np.maximum(paved,m,out=paved)
    dirt *= 1.-m
    stone *= 1.-m
    m = mask(tiles,paths)
    np.maximum(stone,m*(1.-paved),out=stone)
    dirt *= 1.-m


def _outer(buildings):
    sites = {b["tuk"]:b for b in buildings if "tuk" in b}
    for k in sites:
        if k in _LEVELS:sites[k]["y"] = _LEVELS[k]
    return sites


def foundations(terrain,X,Z,DX,buildings):
    sites = _outer(buildings)
    _level(sites,terrain,X,Z,DX,_works(sites)[-1])


def outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL):
    tiles,paths,_,_,_ = _works(_outer(buildings))
    m = mask(tiles,paths)
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-m,out=trail)

# The first two blocks have mature birches and scattered spruce, the
# setbacks on the opposite side of Gorkogo are an open orchard. The old
# trees and railings start again at the two Shashina corner houses.
_ROWS = {
    # distance, species, scale and individual trunk locations
    "t1":[(17.14,0,.98,(-44.1,-35.1,-27.1,-19.3,-7.4,1.1,7.8,14.4,23.1,31.8,42.9)),
          (13.6,2,1.16,(-37.27,-27.28,9.2,14.6,20.4,27.1,35.27,45.68))],
    "t2":[(20.13,0,1.01,(-45.4,-39.,-31.7,-23.4,-16.2,-9.6,-.47,6.8,15.2,21.7,30.4,40.31,46.6)),
          (11.24,2,1.05,(-39.62,-23.75,-9.15,5.13,10.94,15.02,36.16))],
    "t4":[(14.61,6,.83,(-10.2,-2.8,7.11))],
    "t5":[(28.8,3,.56,(9.2,16.1)),(35.2,3,.5,(11.2,17.4)),(38.8,6,1.45,(4.1,14.3)),
          (26.86,-1,1.,(-26.,-18.8,.3,4.3))],
    "t6":[(15.6,5,.56,(-10.85,-3.22,4.87,11.02)),(21.3,3,.28,(-13.6,-6.9,1.3,8.2)),
          (9.6,7,1.24,(-11.1,.4,6.83))],
    "t7":[(36.76,3,1.13,(-21.37,-14.55,-8.51,3.54,10.13,16.69,23.2,29.6)),
          (31.08,4,1.06,(-18.21,-11.52,-6.03,2.63,9.61,20.1,26.4,32.3)),
          (25.98,3,1.13,(-16.12,-6.62,5.46,13.38,18.43)),
          (39.2,9,1.3,(-19.8,-16.2,-12.4,-8.9,2.1,6.6,11.8,15.1,19.7,24.9,30.8))],
    "t8":[(18.31,5,.56,(-16.42,-10.,-3.68,2.89,8.42)),(23.4,3,.34,(-12.6,-.6,6.1,20.6)),
          (12.7,7,.91,(-14.76,.71,5.86)),(-5.7,2,1.4,(21.8,))],
    "t8a":[(16.13,4,.94,(-26.21,-16.8,-7.46,7.71,14.8,24.23))],
    "t9":[(20.6,6,1.32,(-9.4,-5.1,-1.2,2.7)),(19.4,6,1.62,(6.1,9.9)),
          (17.2,7,1.42,(-11.6,-7.2,-3.1,.8,4.4))],
    "t10":[(14.81,5,.72,(-10.43,-3.54,2.83,10.03)),(20.7,3,.38,(-7.2,-.4,6.7,12.6)),
           (9.78,7,.88,(-5.71,8.45))],
    "t12":[(-.6,3,1.1,(-16.2,)),(3.24,3,.92,(-17.76,)),(11.98,3,.94,(-17.81,)),(-7.9,7,1.7,(-12.2,-9.1))],
    "t13":[(14.2,3,.78,(-17.8,-13.4,-8.1,-3.4,1.1,6.7,11.6,16.8)),(11.2,3,.7,(-15.6,-5.8,3.6,14.2))],
    "t14":[(14.3,3,.78,(-15.6,-10.4,-4.8,11.4,16.4)),(15.6,3,.42,(4.2,7.))],
    "t15":[(13.4,3,.79,(-24.6,-19.7,-14.4,-9.8,-5.,-.4,4.6,9.4,14.3,19.4,24.3)),(10.6,3,.7,(-17.1,-7.2,7.1,21.8))],
    "t16":[(18.3,3,.78,(-24.8,-20.2,-15.6,-10.9,-6.,-1.4,3.3,8.2,13.1,18.,22.9)),(13.6,3,.7,(-13.1,1.,15.6,25.6))],
    "t17":[(13.3,3,.79,(-24.6,-19.8,-15.1,-10.4,-5.4,-.9,7.9,12.6,17.4,22.3)),(10.8,3,.7,(-12.6,10.3,24.6))],
    "t18":[(18.3,3,.79,(-24.4,-19.6,-14.7,-9.9,-5.2,-.3,4.5,9.3,14.2,19.1,24.2)),(13.6,3,.7,(-17.2,-2.8,11.8))],
    "t24":[(13.25,4,.89,(-24.06,-19.46,-5.11,13.16,19.74,24.95)),(15.1,3,1.02,(-14.6,-9.9,-1.2,3.4,16.6))],
    "t30":[(18.41,3,1.,(-39.16,-29.4,-21.45,-13.6,-5.8,5.94,13.13,21.15,28.79,37.83))],
    "t33":[(18.26,3,1.,(-23.94,-15.71,-8.37,.47,7.64,14.91,20.36))],
    "g42":[(8.79,0,.98,(-11.2,-4.41,2.96,9.16))],
    "t34":[(21.86,0,1.,(-33.41,-27.32,-21.71,-14.07,-6.83,.42,7.43,16.13,23.05,28.67,33.82))],
    "t36":[(17.44,4,.95,(-15.2,-7.3,-1.48,5.94,12.6)),(22.6,3,1.05,(-18.4,-12.2,-4.6,2.3,9.7)),(12.6,3,.98,(-11.4,-4.3,3.1,10.8))],
    "l75a":[(9.76,3,.86,(-4.66,4.43))],
}


# Trunks at the kerb of nos. 1 and 2. The eight between s=-6 and s=7 are
# measured in the two panoramas, the row beyond them is an estimate.
_KERB_BIRCHES = [(-5.2,-6.4),(-1.5,-8.),(5.5,-6.2),(8.4,-7.2),
                 (5.5,6.2),(2.4,6.6),(-1.8,6.9),(-5.6,6.2)]+[
    (s,-6.6-(i%3)*.5) for i,s in enumerate((-55.,-48.6,-41.4,-34.8,-27.4,-20.6,-13.,16.4,23.6,30.,37.4,44.6,51.6))]+[
    (s,6.3+(i%3)*.4) for i,s in enumerate((-54.,-46.4,-40.,-32.6,-26.,-19.,-12.6,12.4,19.,26.6,33.,40.4,47.6,53.4))]


def _plant(sites,tr,free):
    from scipy.spatial import cKDTree
    keep = np.ones(len(tr),bool)
    rng = np.random.default_rng(196305)
    for key,b in sites.items():
        b.pop("ks_limes",None)
        rows = _ROWS.get(key,())
        x,z,w,d,a = b["tuk_frame"]
        r = 76. if key=="t7" else hypot(w,d)*.5+19.
        idx = np.flatnonzero((abs(tr[:,0]-x)<r)&(abs(tr[:,1]-z)<r))
        dx,dz = tr[idx,0]-x,tr[idx,1]-z
        u,v = dx*cos(a)+dz*sin(a),dz*cos(a)-dx*sin(a)
        if rows:
            limit = max(q[0] for q in rows)+1.85
            keep[idx[(abs(u)<w*.5+.7)&(v>d*.5-.5)&(v<limit)]] = False
        for u0,base,width,depth in _STEPS.get(key,()):
            keep[idx[(abs(u-u0)<width*.5+1.)&(v>base)&(v<base+depth+1.6)]] = False
        if key=="t7":
            keep[idx[(abs(u+6.6)<33.4)&(v>39.9)&(v<64.26)]] = False
        elif key=="t12":
            keep[idx[(abs(u+3.)<17.3)&(v>9.9)&(v<24.62)]] = False
    if "t9" in sites:
        along,n = _along(tr[:,0],tr[:,1])
        s,c,w,d = _COURT_11
        keep[(abs(along-s)<w*.5+.6)&(abs(n-c)<d*.5+.6)] = False
    along,n = _along(tr[:,0],tr[:,1])
    keep[(along>-60.)&(along<58.)&(abs(n)>3.)&(abs(n)<11.)] = False
    occupied = cKDTree(tr[keep,:2])
    claimed,trees = [],[]
    if "t1" in sites:
        for s,n in _KERB_BIRCHES:
            x,z = _at(_AXIS,s,n)
            if free(x,z) and occupied.query([x,z],distance_upper_bound=2.2)[0]>2.2:
                claimed.append((x,z))
                trees.append((x,z,0,rng.uniform(.92,1.12)))
    for key,b in sites.items():
        for v,kind,scale,points in _ROWS.get(key,()):
            for u in points:
                for delta in (0.,-.66,.71,-1.22,1.26):
                    x,z = _at(b["tuk_frame"],u,v+delta)
                    if not free(x,z):continue
                    if occupied.query([x,z],distance_upper_bound=2.59)[0]<2.59:continue
                    if any((x-a)**2+(z-c)**2<6.57 for a,c in claimed):continue
                    claimed.append((x,z))
                    if kind<0:
                        b.setdefault("ks_limes",[]).append([round(x,2),round(z,2)])
                    else:
                        # Whole numbers: the whitewash pass compares the species exactly.
                        trees.append((x,z,kind,scale*rng.uniform(.91,1.09)))
                    break
    return keep,np.asarray(trees,dtype=np.float32).reshape(-1,4)


def landscape(tr,way,bm,spots,X0,Z0):
    seats = [(p["x"],p["z"]) for p in spots]

    def free(x,z):
        i,j = int(x-X0),int(z-Z0)
        if min(i,j)<2 or i>=way.shape[1]-2 or j>=way.shape[0]-2:return False
        if way[j,i]>.36 or bm[j-1:j+2,i-1:i+2].max()>.22:return False
        return not any((x-a)**2+(z-b)**2<2.45 for a,b in seats)

    keep,new = _plant(_sites,tr,free)
    return np.vstack((tr[keep],new))


def outer_trees(trees,road,walk,X,Z,PIXEL,sample):
    def free(x,z):
        i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
        if -1102.<x<1502. and -1252.<z<952.:return False
        return road[j,i]<80 and walk[j,i]<107

    keep,new = _plant(_sites,trees[:,[0,2,3,4]],free)
    if not new.size:return trees[keep]
    x,z,kind,scale = new.T
    yaw = np.random.default_rng(196306).uniform(0,2*pi,len(x))
    placed = np.column_stack((x,sample(x,z)-.135,z,kind,scale,yaw))
    return np.vstack((trees[keep],placed.astype("<f4")))


PARKING = {
    "t7":[(u,56.99,pi*.5*(-1 if j%3 else 1))
          for j,u in enumerate((-36.6,-33.5,-24.2,-21.1,-14.9,-8.7,-2.5,.6))],
    "t12":[(u,14.48,s*pi*.5) for u,s in ((-8.,1),(-5.,1),(-2.,-1),(4.,1),(7.,-1),(10.,-1))],
    "court11":[(s,-9.4,q*pi*.5) for s,q in ((288.,1),(291.,-1),(297.,1),(303.,1),(306.,-1))],
}


def park(d,stalls,stops,zebra):
    from photo_kuibysheva import checked_stalls
    frames = {b["tuk"]:b["tuk_frame"] for b in d.core["houses"]+d.city["houses"] if "tuk" in b}
    frames["court11"] = _AXIS
    frames["gagarina"] = _AXIS
    checked_stalls(d,stalls,stops,zebra,frames,{**PARKING,"gagarina":photo_gagarina.STALLS},outer=True)

# Existing orchard strips on the even side between Gorkogo and Shashina.
# Keep the separate roadside generator from putting full-height trees
# between the footpath and these low fruit trees.
_VIEWS = [(complex(x,z),complex(cos(a),-sin(a)),width,near,far)
          for x,z,a,width,near,far in (
    (-458.837,340.272,-2.39,18.3,5.3,25.9),
    (-424.188,374.066,-2.41,19.5,5.3,26.8),
    (-384.946,415.165,-2.38,21.8,5.3,29.3),
    (-343.552,448.798,-2.37,16.9,5.3,25.9),
    (-377.863,311.16,.77,19.1,19.8,46.8),
)]


def bare(q):
    """No strip of asphalt slabs beside the kerb from no. 13 to no. 18."""
    return bool(_verge(*_along(q.real,q.imag))) or photo_gagarina.bare(q)


def limewash(x,z):
    """Share of whitewashed trunks on the lawns of Tukaya, May 2025."""
    s,n = _along(x,z)
    share = np.where((s>86.)&(s<322.)&(abs(n)<23.),.6,0.)
    share[(s>337.)&(s<541.)&(abs(n+3.)<16.)] = .9
    share[np.hypot(x-_YARD_36[0],z-_YARD_36[1])<34.] = .8
    # Every trunk near the kerb is white at nos. 1 and 2.
    share[(s>-62.)&(s<59.)&(abs(n)<11.)] = .95
    return np.maximum(share,photo_gagarina.limewash(x,z))


def clear_sight(q):
    # No full-size street trees on the lawns from Gorkogo to Shashina.
    s,n = _along(q.real,q.imag)
    if 86.<s<322. and abs(n)<23.:return True
    # From Shashina to no. 18 the rows stand back from the kerb, and the
    # tiled approach to no. 17 is open.
    if 337.<s<541. and abs(n+1.8+(s-350.)*.0185)<6.8:return True
    if 501.<s<511. and -20.<n<0.:return True
    # Nos. 1 and 2 have birches at the kerb, set out in _KERB_BIRCHES.
    if -62.<s<59. and abs(n)<12.:return True
    if photo_gagarina.clear_sight(q):return True
    if not (-510.<q.real<-270. and 283.<q.imag<491.):
        return False
    for origin,rotation,width,near,far in _VIEWS:
        delta = (q-origin)*rotation
        if abs(delta.real)<width and near<delta.imag<far:return True
    return False
