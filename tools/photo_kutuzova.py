"""Kutuzova and Zavarykina. Field notes and panorama links in docs/kutuzova.md.

The street turns almost forty degrees beyond the pink college. All the
landings, retaining levels, tree pits and forecourts use measured wall
coordinates, including the chamfered and recessed ends of the old houses.
"""
from math import atan2, pi
import numpy as np
from streetscape import pairs, outline
from photo_avenues import Wall
import photo_sadrieva


# Building, floor count, measured or inferred roof finish, front edge.
# Excludes the city hall, the gymnasium, the sanatorium, the ends of the
# Shashina blocks and the rear of Gorkogo, all with separate renderers.
COURTS = {
    89137682: ("K5a",   6,"503934",3),
    28988851: ("K26",   5,"883c3b",3),
    28994917: ("D1",    5,"684332",1),
    28994918: ("D5",    2,"605a53",1),
    31132526: ("M23",   5,"994c40",1),
    28988847: ("M29",   5,"8e3c36",3),
    28988850: ("M31",   5,"903f39",1),
    28998162: ("M33",   5,"514e4c",7),
    28966398: ("T3",    3,"2a5295",3),
    28966397: ("T5",    3,"284b90",1),
    28966396: ("T7",    3,"234f93",1),
    28944084: ("T13",   4,"29458c",3),
    28944085: ("T15",   4,"29458c",1),
    28966415: ("P16",   5,"2a488b",3),
    28966414: ("P18",   5,"5b5755",3),
}

SITES = {
    **COURTS,
    28994824: ("K3",    4,"59565a",3),
    354489896:("K3a",   1,"377487",0),
    28994821: ("K5",    4,"933c39",1),
    244427748:("K6",    2,"614745",1),
    28994820: ("K7",    4,"9d3e42",1),
    28988459: ("K12",   2,"3b8660",7),
    298753807:("K13",   2,"808589",3),
    28988460: ("K14",   2,"6f6561",0),
    28988461: ("K14w",  1,"9c3a36",1),
    28995000: ("K15",   2,"9e4340",7),
    28988458: ("K16",   2,"468458",7),
    634867185:("K16a",  1,"3d8254",1),
    28994916: ("K17",   2,"aa433e",3),
    28988453: ("K18",   2,"a43e3b",1),
    28994931: ("K19",   2,"ae4238",1),
    28988451: ("K20",   2,"7a4440",5),
    28998165: ("K21",   3,"74777c",7),
    28994912: ("K21a",  3,"6c6969",1),
    28994919: ("K21b",  2,"973d37",3),
    28988446: ("K22a",  6,"656669",5),
    28998160: ("K23a",  5,"575451",1),
    531888527:("K23d",  9,"683f46",3),
    28988450: ("K24",   2,"747878",1),
    28998161: ("K25",   5,"514e4d",1),
    28988457: ("Z1a",   2,"3f8098",3),
    28965518: ("Z2",    5,"706763",1),
    28965526: ("Z2a",   6,"686460",1),
    28988455: ("Z3",    2,"345793",5),
    28965519: ("Z4",    5,"565757",3),
    134711528:("Z4a",   6,"61788a",1),
    28988443: ("Z5",    1,"613f3a",1),
    28988448: ("Z7",    2,"377f9b",0),
    28988849: ("Z13",   5,"5f5e5e",1),
    28988854: ("Z13a",  2,"386986",1),
}

# Offsets measured relative to the midpoint of each individual wall.
# The numbered rear stairwells are separate from the public doors below.
STAIRS = {
    "K5a":{3:(-15.43,9.45)},
    "K26":{1:(-24.87,-8.06,6.29,24.35)},
    "D1": {3:(-2.49,)},
    "D5": {3:(-.98,)},
    "M23":{3:(-2.13,)},
    "M29":{1:(-38.75,-20.72,-7.19,7.16,21.91,39.13)},
    "M31":{1:(-24.91,-7.68,9.13,26.75)},
    "M33":{3:(4.78,),5:(-28.07,-6.36,6.36,25.62)},
    "T3": {1:(-19.79,-.92,18.35)},
    "T5": {3:(-15.70,3.59,21.21)},
    "T7": {3:(-19.37,-1.75,17.94)},
    "T13":{1:(-17.88,2.61,18.60)},
    "T15":{3:(-18.2,1.13,20.18)},
    "P16":{1:(-26.82,-7.67,8.58,27.14)},
    "P18":{1:(-36.48,-21.98,-7.47,6.44,20.95,35.46)},
    "K5": {3:(-25.71,-6.56,8.51,27.66)},
    "K7": {3:(-24.52,-5.37,8.56,27.70)},
    "K12":{2:(.26,),4:(-2.91,)},
    "K15":{3:(-5.,),4:(.57,)},
    "K16":{2:(1.34,),4:(-.31,)},
    "K17":{1:(3.18,)},
    "K18":{3:(-9.22,7.55)},
    "K19":{3:(-8.,5.53)},
    "K20":{1:(1.31,),3:(-.32,)},
    "K21a":{1:(-1.03,)},
    "K21b":{0:(7.483,)},
    "K22a":{1:(6.51,),3:(-4.78,)},
    "K23a":{3:(-36.32,-17.88,-3.53,12.04,26.39,43.6)},
    "K23d":{3:(-3.75,)},
    "K24":{6:(-.83,),7:(.62,)},
    "K25":{3:(.19,)},
    "Z1a":{1:(-9.47,9.19)},
    "Z2":{3:(-40.49,-21.22,-6.87,7.88,23.05,40.27)},
    "Z2a":{7:(-23.45,-7.46,7.31,27.82)},
    "Z3":{3:(-9.56,4.79)},
    "Z4":{1:(-45.53,-27.91,-13.98,1.58,15.51,33.13)},
    "Z4a":{3:(-28.7,-11.89,4.1,17.63)},
    "Z7":{2:(-3.64,10.02)},
    "Z13":{3:(-22.89,-4.44,11.14,30.81)},
}

# edge, door offset, entrance width, full landing length, approach depth
ENTRIES = {
    "K3": [(3,-7.4,6.27,4.74,16.81),(3,.57,3.41,3.5,10.27),
           (3,17.34,4.42,3.21,11.09)],
    "K6": [(1,-10.07,3.88,2.95,8.66),(1,15.3,3.26,3.16,8.66),(2,2.57,3.28,3.12,8.76)],
    "K13":[(3,.19,7.32,2.76,9.62)],
    "K14":[(0,.16,5.84,3.12,14.6)],
    "K16a":[(1,-2.65,4.6,1.05,2.14)],
    "K21":[(7,-2.67,4.55,3.49,34.72)],
    "Z2":[(2,.0,7.36,3.21,8.62)],
    "Z5":[(1,1.13,10.43,4.86,14.69)],
    "Z13a":[(1,-11.77,3.55,2.24,11.06),(1,12.59,3.55,2.24,11.06)],
}

_sites = {}


def revise(houses):
    photo_sadrieva.revise_core(houses)
    _sites.clear()
    for b in houses:
        if b["id"] not in SITES:
            continue
        tag,lv,roof,front = SITES[b["id"]]
        b.update(lv=lv,roof=roof)
        if tag in ("K3","K6","K13","K14","K14w","K21","K21b","Z13a"):
            b["kind"] = "public"
        if tag in ("K22a","K23d","Z2a","Z4a"):
            b["kind"] = "flat"
        if tag=="K21":
            # The clinic has a plate and an official entrance at 21. The
            # 23A apartments are a separate address across the driveway.
            b.update(number="21",name="Поликлиника ЦРБ",y=24.26)
        elif tag=="K21b":
            b["name"] = "Спортивный клуб Infitno"
        elif tag=="K13":
            b["name"] = "Спортивный мир"
        elif tag=="K16a":
            # Street alignment in the old outline placed the corner of
            # the shop on the road. Keep the lean-to under the green roof.
            b.update(street="улица Кутузова",number="16А",name="Салям",kind="public",
                     rect=[-652.75,812.5,19.8,5.11,-.016],area=101.2,y=22.69)
        elif tag=="Z13a":
            b["name"] = "Детский сад № 16"
        elif tag=="Z5":
            b["name"] = "Магнит"
        if b["id"] in COURTS:
            b["kind"] = "flat"
            if tag=="K5a":
                # Both the covered porches and northern eave appear 7 m
                # outside the incomplete base polygon on plan 8623.
                b.update(street="улица Кутузова",number="5А",poly=[],
                         rect=[-351.057,889.25,43.04,16.3,-.023],area=701.552)
            elif tag=="K26":
                b.update(street="улица Кутузова",number="26")
            elif tag=="D5":
                b.update(kind="public",name="Кабинет рентгенодиагностики ЦРБ")
        vertices = outline(b)
        orientation = vertices[(front+1)%len(vertices)]-vertices[front]
        walls = []
        encoded = []
        for i,(a,c) in enumerate(zip(vertices,vertices[1:]+vertices[:1])):
            u = (c-a)/abs(c-a)
            delta = u/orientation
            side = round(atan2(delta.imag,delta.real)/(.5*pi))%4
            stairs = STAIRS.get(tag,{}).get(i,())
            walls.append(Wall(side,(a+c)*.5,u,abs(c-a),stairs))
            encoded.append([round(a.real,4),round(a.imag,4),side,stairs])
        b["kutuzova"] = dict(tag=tag,walls=encoded)
        _sites[tag] = (b,walls)
    _sight_lines()



# The narrow linear planting pits are cut into the pedestrian paving.
# Position, distance to wall, species, size. Pruned crowns receive a
# separate trunk model and winter branch geometry from the avenue builder.
POLLARDS = {
    # Irregular intervals and clipped crowns on the open verge of no. 29.
    "M29": [(x,19.1+.018*x,3,s) for x,s in [
        (-44.71,.411),(-36.27,.354),(-27.48,.406),(-18.91,.411),(-9.83,.367),
        (-1.88,.419),(7.91,.346),(15.44,.401),(26.42,.352),(36.62,.39),(44.67,.412)]],
    "K14": [(x,z,4,s*.79) for x,z,s in [(-14.4,20.6,.384),(-10.7,20.1,.402),(-5.2,20.7,.427),(4.3,20.9,.391)]],
    "K17": [(12.4,13.3,3,.391),(8.7,11.9,4,.369)],
    "K24": [(-11.67,9.72,4,.41),(-6.46,9.74,3,.389),(6.31,9.79,4,.29)],
}


# Height factor of the globe model for the two rows that have them.
GLOBES = {"K14":4.9,"K17":3.6}


def _front(tag):
    b,walls = _sites[tag]
    return walls[SITES[b["id"]][3]]


# Forecourt of the gymnasium at no. 2, from the aerial picture. Local axes of
# the building: x to the east, z towards the road.
GYM = complex(-337.399,737.406)
GYM_U = complex(np.cos(-.047),np.sin(-.047))
GYM_BEDS = [
    [(-363.,746.),(-359.,742.),(-345.2,742.),(-345.,773.6),(-358.5,774.6),(-362.,769.)],
    [(-327.8,742.),(-314.5,741.6),(-311.,746.),(-311.4,769.),(-315.,773.4),(-327.8,774.4)],
]


def _gym(x,z):
    return GYM+complex(x,z)*GYM_U


def _gym_ground(stone,paved,dirt,mask):
    def area(x0,x1,z0,z1):
        return pairs([_gym(x0,z0),_gym(x1,z0),_gym(x1,z1),_gym(x0,z1)])
    clear = 1.-mask([area(-33.2,33.2,8.4,41.),area(-47.,47.,40.6,66.6)])
    for a in (stone,paved,dirt):
        a *= clear
    beds = mask(GYM_BEDS)
    # Old asphalt between the wings, concrete slabs from the porch to the gate.
    walk = mask([area(-8.2,8.2,8.,39.),area(-4.1,4.1,46.2,72.),area(-49.,47.,60.4,64.3)])
    court = mask([area(-33.2,33.2,8.2,40.),area(-47.,47.,38.6,47.)])*(1.-beds)
    paved[:] = np.maximum(paved*(1.-walk),court*(1.-walk))
    stone[:] = np.maximum(stone,walk*(1.-paved))
    dirt[:] = np.maximum(dirt,beds*.72*(1.-walk))


def _gym_trees():
    """Dark spruces behind, broad crowns on both sides of the front path."""
    rng = np.random.default_rng(28994772)
    out = []
    for x in (-41.,-35.,-29.,-21.,-15.,-9.,9.,13.5,18.5,24.,31.,37.,43.):
        out.append((x,50.6+rng.uniform(-1.,1.),2,rng.uniform(.68,.98)))
    for z,step,mix,gap in ((56.8,6.2,(4,6,3,4),6.8),(67.3,5.7,(6,4,6,3),4.8)):
        for x in np.arange(-44.5,45.,step):
            # The panorama camera stands under the crowns at x = 17.
            if abs(x)>gap and not (z>60. and 11.<x<23.5):
                out.append((x+rng.uniform(-.5,.5),z+rng.uniform(-.4,.4),mix[len(out)%4],rng.uniform(.98,1.18)))
    rows = [(*((q.real,q.imag)),k,s) for q,k,s in ((_gym(x,z),k,s) for x,z,k,s in out)]
    return rows+[(-360.,758.,4,1.1),(-323.5,765.,4,1.05)]


def grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    if not _sites:
        return
    walks = []
    strips = []
    bays = []
    unsealed = []
    def path(width,*xz):
        strips.append((xz,width))

    def patch(wall,start,end,left=None,right=None,dest=None):
        left = -.5*wall.w - .18 if left is None else left
        right = .5*wall.w + .18 if right is None else right
        def at(x,z):
            return wall.point(x,z)
        out = walks if dest is None else dest
        out.append(pairs([at(left,start),at(right,start),at(right,end),at(left,end)]))

    def level(wall,offset,width,reach,slope=3.12):
        # The clinic has a broad lawn sloping away from the access ramp.
        # Leave the road level untouched at the far end of each transition.
        q = wall.point(offset,reach*.5)
        r = int(width+reach+slope+4)
        sl = np.s_[max(0,int((q.imag-Z0-r)//2)):int((q.imag-Z0+r)//2)+1,
                   max(0,int((q.real-X0-r)//2)):int((q.real-X0+r)//2)+1]
        a = gx[sl] - q.real
        b = gz[sl] - q.imag
        l = np.maximum(0.,abs(a*wall.u.real+b*wall.u.imag) - .5*width)
        d = np.maximum(0.,abs(b*wall.u.real-a*wall.u.imag) - .5*reach)
        fade = np.clip(1.-np.hypot(l,d)/slope, 0., 1.)
        hgt[sl] += (house["y"] - hgt[sl]) * fade**2 * (3.-2.*fade)

    for tag,(house,walls) in _sites.items():
        front = _front(tag)
        for wall in walls:
            patch(wall,-.09,.73)
            if wall.stairs:
                patch(wall,.58,1.42)
            for x in wall.stairs:
                reach = 5.57
                for i in range(2,10):
                    q = wall.point(x,i)
                    v,u = int(q.imag-Z0),int(q.real-X0)
                    if max(stone[v,u],paved[v,u])>.32:
                        reach = i+.48
                        break
                patch(wall,0.,reach,x-1.11,x+1.11)
                level(wall,x,2.77,1.66)
        for edge,x,width,landing,reach in ENTRIES.get(tag,()):
            wall = walls[edge]
            patch(wall,.0,reach,x-width*.5,x+width*.5)
            level(wall,x,width+.5,landing)

        if tag=="D1":
            patch(front,.0,2.84,-15.86,16.14)
            patch(walls[2],.0,2.02,-8.61,9.53)
        elif tag=="D5":
            patch(front,.0,2.47,-13.62,13.61)
            patch(walls[3],.0,3.98)
            patch(walls[0],.0,2.37,-11.41,8.17)
            level(walls[3],-.98,4.78,3.15)
            # Paved continuation of the lane between the residence and
            # the X-ray room, stopping short of the adjoining walkway.
            patch(walls[0],6.34,11.06,-13.36,13.13,bays)
            patch(walls[3],3.51,6.24,-16.29,1.42)
        elif tag=="M29":
            path(1.82,(-798.98,449.76),(-832.31,481.43),(-865.84,513.2))
            patch(front,.12,1.61)
        elif tag=="M31":
            patch(front,1.24,2.91)
            patch(front,3.09,7.06,-36.,35.27,bays)
            patch(front,20.32,22.17,-40.64,41.28)
        elif tag=="M33":
            # The diagonal facade would otherwise leave a sharply
            # stepped edge in the 2 m terrain grid. Hold the full wall
            # and the narrow apron level, then ease into the bank.
            level(front,.0,72.9,1.8,6.12)
            patch(front,.31,1.65,-37.09,36.73)
        elif tag in ("T3","T7","T13"):
            # There is only a 2.0 m gap between the balcony wall and
            # the kerb on no. 3. Keep the two narrow approaches open.
            end = {"T3":.9,"T7":1.,"T13":1.4}[tag]
            patch(front,.0,end,-29.03,29.03)
            for x in (-27.96,27.96):
                patch(front,.0,{"T3":2.38,"T7":3.55,"T13":7.81}[tag],x-1.11,x+1.11)
        elif tag=="P16":
            patch(front,.23,1.66)
            patch(front,13.41,15.48,-38.41,37.42)
        elif tag=="K3":
            level(front,.0,67.53,4.7,11.06)
            patch(front,.0,5.25)
            patch(front,9.89,12.12,-36.,35.5)
            patch(front,5.,15.52,-14.19,-4.53)
        elif tag in ("K5","K7"):
            patch(walls[2],4.95,6.83,-17.68,18.3)
            patch(walls[3],2.65,4.34,-37.,41.14)
        elif tag=="K6":
            patch(front,.0,2.96)
            patch(front,5.07,7.23,-21.42,19.5)
            patch(front,7.33,12.37,-19.42,15.2,bays)
        elif tag=="K12":
            patch(front,1.16,2.84,-29.,14.79)
        elif tag=="K13":
            patch(front,.0,10.43,-12.63,12.69)
            patch(walls[0],.02,3.54,-8.1,13.07)
            patch(walls[2],.02,4.18,-15.21,6.32)
        elif tag=="K14":
            level(front,0.,30.,5.11,14.23)
            # Paving narrows from the two doors of the side wings to the
            # central forecourt. The lawn remains open on either side.
            patch(front,.0,3.02,-9.8,7.1)
            # Lawns on both sides, the paving widens towards the footway.
            walks.append(pairs([front.point(-9.4,2.9),front.point(6.6,2.9),
                                front.point(11.2,15.),front.point(-13.4,15.)]))
            patch(front,14.3,17.7,-32.,22.7)
            path(1.59,(-626.74,792.6),(-628.61,808.21),(-642.48,809.13))
        elif tag in ("K15","K17"):
            patch(front,1.18,2.91,-26.,25.56)
        elif tag=="K16":
            patch(front,.84,2.63,-20.,-.63)
            path(1.81,(-665.4,809.2),(-664.7,816.6),(-645.56,816.18),(-641.2,810.18))
        elif tag=="K16a":
            patch(front,.0,2.39,-10.6,9.9)
        elif tag=="K18":
            # Broad grass triangle inside the turn. The path cuts across
            # the grass rather than following the curved vehicle lanes.
            path(1.91,(-680.24,811.57),(-690.92,807.91),(-703.99,797.91),
                 (-719.1,785.42),(-739.54,766.42))
            path(3.1,(-727.,811.9),(-716.8,799.7),(-709.6,790.9))
        elif tag=="K19":
            patch(front,.0,1.76)
            path(1.78,(-665.8,829.77),(-681.63,832.61),(-690.48,841.35),(-705.18,855.6))
        elif tag=="K20":
            patch(front,9.01,10.78,-25.,33.)
            patch(front,10.09,15.39,24.27,32.12)
        elif tag=="K21":
            level(front,-1.7,19.07,4.27,12.48)
            patch(front,.0,4.37)
            patch(front,6.46,8.28,-23.,23.)
            patch(front,8.12,31.22,15.68,22.34,bays)
            patch(front,7.82,28.15,13.67,15.48)
        elif tag=="K23a":
            patch(front,8.59,10.39,-50.35,51.18)
        elif tag=="K24":
            patch(front,9.92,11.57,-20.69,23.97)
            patch(walls[2],8.54,10.07,-23.53,19.12)
        elif tag=="K25":
            patch(front,13.02,14.78)
        elif tag=="Z2":
            patch(walls[2],.0,8.21)
            patch(front,5.12,6.86,-51.95,48.91)
            patch(walls[3],3.73,7.18,-53.,51.,bays)
        elif tag=="Z2a":
            patch(walls[7],3.24,4.94)
        elif tag in ("Z3","Z7"):
            patch(front,5.21,6.86,-24.95,20.72)
        elif tag=="Z4":
            patch(front,6.11,8.17)
        elif tag=="Z4a":
            patch(walls[2],.0,3.24)
            patch(walls[2],3.21,12.65,-14.07,10.72,bays)
            patch(front,6.48,8.31)
        elif tag=="Z5":
            patch(front,.0,5.61)
            patch(front,5.46,14.51,-17.42,16.75,bays)
            patch(walls[0],.0,2.37)
        elif tag=="Z13":
            patch(front,6.47,8.14)
        elif tag=="Z13a":
            patch(front,.35,1.86)
            patch(front,9.37,11.19,-27.1,29.61)
            patch(walls[3],2.12,3.82)
        for x,z,*_ in POLLARDS.get(tag,()):
            patch(front,z-.62,z+.62,x-.66,x+.66,unsealed)
    paved[:] = np.maximum(paved,mask(bays)*(1.-stone))
    stone[:] = np.maximum(stone,mask(walks,strips)*(1.-paved))
    if unsealed:
        stone *= 1.-mask(unsealed)
    dirt *= 1.-np.maximum(stone,paved)
    _gym_ground(stone,paved,dirt,mask)



# Retain the varied species of the old front gardens, the birch-belt
# next to the orange houses and the open lines to the two clinic doors.
ROWS = [
    ("M29",3,11.38,11.47,(3,4,0,3),.49),
    ("M31",1,14.61,7.23,(0,4,0,3),.92),
    ("M33",7,2.77,8.36,(7,7,9,7),.76),
    ("K26",3,8.46,7.27,(0,3,4,3),.91),
    ("T5",3,14.61,6.72,(0,3,4,0),.89),
    ("T7",1,2.83,6.63,(3,4,3),.83),
    ("T13",3,5.63,6.56,(3,4,3),.78),
    ("P16",3,9.42,6.74,(3,4,3),.84),
    ("P16",3,4.38,7.68,(0,3,4),.84),
    ("K5",2,3.36,4.6,(2,2,4),.95),
    ("K7",2,3.81,4.4,(2,2,2),1.),
    ("K7",1,5.41,8.48,(0,3,7),.76),
    ("K16",7,2.24,6.87,(3,4),.81),
    ("K18",1,7.62,6.84,(0,3,4,0),.91),
    ("K18",1,16.91,8.92,(4,0,0),.78),
    ("K20",5,6.64,6.41,(0,1,1,0,4),.9),
    ("K20",0,6.83,6.13,(0,1,4,0),.94),
    ("K23a",1,5.24,6.84,(3,4,0),.92),
    ("K23a",1,14.61,8.42,(4,0,3),.77),
    ("K24",2,6.38,6.26,(0,4,0),.86),
    ("K25",1,8.21,6.68,(4,3,4,0),1.01),
    ("Z1a",1,5.17,8.12,(3,0),.94),
    ("Z2",1,4.07,6.63,(3,4,0),.86),
    ("Z3",5,4.11,7.12,(4,3,4),.81),
    ("Z4",3,4.76,8.23,(0,4,3),.97),
    ("Z4",3,10.01,6.94,(4,0,0),.86),
    ("Z7",0,4.24,7.16,(4,4,0),.87),
    ("Z13",1,4.73,5.72,(3,4,0),.75),
    ("Z13a",1,5.53,7.64,(4,3),.82),
]
# Mature trees by the carriageway from the 2025 panoramas and the aerial
# picture: x, z, species, size. Species 9 and 7 form the undergrowth.
STREET_TREES = [
    # Lawn in the bend before no. 18, and no. 16.
    (-740.,779.,4,.95),(-733.,786.5,3,.9),(-727.,778.,4,1.),(-724.,792.,3,.95),(-718.,800.5,4,.9),
    (-729.,801.,4,.85),(-716.,811.,3,1.2),(-699.,811.5,4,1.),(-697.,795.,3,1.15),(-690.,804.5,9,.8),
    (-677.,813.4,4,1.15),(-671.,813.2,4,1.1),(-666.2,813.7,3,1.),(-638.5,812.3,3,.95),
    # College and no. 12.
    (-626.,810.6,3,1.),(-590.5,811.,4,1.),(-584.6,810.4,0,1.),(-624.4,798.,2,.62),(-586.6,797.,2,.6),
    (-620.6,799.4,7,.7),(-590.4,799.4,9,.7),(-574.,811.,3,1.05),(-568.,811.3,0,1.),(-562.,811.,0,1.05),
    (-557.2,810.2,3,1.1),(-551.2,809.9,3,.72),(-547.6,810.6,0,.8),(-543.6,810.1,0,1.2),
    (-540.4,811.8,9,.8),(-538.2,809.6,4,.85),(-553.8,811.9,9,.7),
    # Limes and maples before nos. 15, 17 and 19.
    (-603.5,828.,3,1.12),(-612.5,828.2,4,1.12),(-621.5,827.8,3,1.15),(-630.,828.,4,1.1),(-638.,827.6,3,1.1),
    (-646.,828.,3,1.1),(-629.5,836.5,4,.85),(-631.5,843.,3,.85),(-628.,849.,4,.8),
    (-678.5,829.,4,1.15),(-671.,829.2,3,1.15),(-666.6,834.,7,.8),
    # Dark conifers beside nos. 5 and 7.
    (-414.,828.,2,1.),(-407.5,827.6,2,1.05),(-402.5,828.2,2,.95),(-421.,828.,4,.9),
    (-309.,829.,2,1.1),(-303.5,828.,2,1.15),(-298.5,831.,2,1.05),
]


def _bands():
    """Tree belts parallel to the road: ends, offset, spacing, species, size."""
    rng = np.random.default_rng(1157)
    a,b,c = complex(-867.18,681.24),complex(-752.28,791.6),complex(-955.95,599.6)
    out = []
    for p,q,t0,t1,off,step,mix,size in [
        (a,b,24.,146.,8.2,6.3,(0,4,0,3),1.),(a,b,26.,148.,16.6,7.2,(4,3,0),.95),
        (a,b,28.,146.,10.4,8.6,(9,7,9),.8),
        (a,b,40.,150.,-6.9,7.1,(4,3,0,4),1.),(a,b,41.,112.,-14.2,6.8,(0,4,3),.95),
        (a,b,112.,140.,-13.8,6.6,(1,4,1,0),1.),
        (c,a,14.,104.,8.6,6.1,(4,4,3),1.),(c,a,12.,106.,6.9,3.3,(9,9,7),1.),
        (c,a,14.,104.,16.7,7.4,(4,3,0),.95),
        (-433.+803j,-397.+803j,0.,36.,0.,6.2,(4,3,4),.95),(-431.+795j,-399.+795j,0.,32.,0.,6.6,(3,0,4),.95),
    ]:
        u = (q-p)/abs(q-p)
        n = round((t1-t0)/step)
        for i in range(n):
            t = t0+(i+.5+rng.uniform(-.22,.22))*(t1-t0)/n
            v = p+u*(t+1j*(off+rng.uniform(-.45,.45)))
            out.append((v.real,v.imag,mix[i%len(mix)],size*rng.uniform(.88,1.1)))
    return out


def whitewash(x,z):
    """Share of limed trunks: from the bend at no. 24 to the sports shop."""
    line = [(-805.,741.),(-752.28,791.6),(-711.86,831.23),(-679.,821.21),(-544.74,819.6)]
    best = np.full(len(x),1e3)
    for a,b in zip(line,line[1:]):
        dx,dz = b[0]-a[0],b[1]-a[1]
        t = np.clip(((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz),0.,1.)
        best = np.minimum(best,np.hypot(x-a[0]-dx*t,z-a[1]-dz*t))
    return np.where(best<12.6,1.,0.)


SPECIMENS = {
    "D1":[(-8.04,3.98,3,.64),(11.72,4.16,4,.55)],
    "T5":[(8.13,22.72,3,.95),(1.34,25.17,4,.72),(-6.24,21.21,0,.81)],
    "D5":[(10.03,4.16,4,.84)],
    "M31":[(27.4,11.71,3,.97),(19.06,12.41,4,.83),(3.43,17.42,7,.71)],
    "M33":[(19.84,3.06,3,.67),(32.11,2.89,4,.86),(-27.36,2.34,7,.93)],
    "K3": [(10.4,7.78,2,.831),(22.37,7.72,2,1.07),(27.21,7.94,2,.92),(32.42,6.54,2,.88),
           (-33.66,11.98,3,.87),(-15.27,8.72,9,.63)],
    "K6": [(x,3.79,kind,s) for x,kind,s in (
        (7.6,9,.42),(-3.4,9,.4))],
    "K14":[(-18.27,18.43,0,.91),(-14.97,16.73,7,.91),(17.36,14.64,4,.72),
           (13.19,7.42,7,.73),(18.71,18.24,0,.86)],
    "K21":[(x,z,2,s*.47) for x,z,s in [(-16.42,15.92,.31),(-12.28,24.38,.29),
           (-8.93,19.02,.27),(-13.51,12.76,.32),(3.36,19.13,.34),
           (5.76,24.17,.37),(8.99,13.21,.38),(11.41,21.13,.32)]],
    "K24":[(13.45,7.86,0,1.02),(-15.76,6.23,0,.94)],
    "Z2":[(-48.21,9.43,2,1.02),(-44.21,8.85,2,1.21)],
}
# Short clearance strips, assembled only once and reused during the
# subsequent roadside tree pass in highways.free().
_GAPS = {
    "D1":6.06,"D5":5.86,"M29":22.54,"M31":23.42,"M33":4.37,
    "T3":2.55,"T7":3.35,"T13":7.4,"P16":16.,
    "K3":16.77,"K6":11.87,"K12":8.58,"K13":11.03,"K14":28.31,
    "K15":8.52,"K16a":3.23,"K17":9.71,"K19":9.31,"K20":13.61,
    "K21":33.51,"K24":11.74,"Z5":14.21,"Z13a":12.41,
}


# A street may cross more than one sight line. The candidate bands are
# indexed by 64 m cells so distant highway trees do not test every house.
_sight_cells = {}


def prepare_sight(core, city):
    """Build the same sight lines during standalone road generation."""
    _sight_cells.clear()
    for b in core + city:
        body = b.get("kutuzova") or b.get("scourts")
        if not body:
            continue
        tag = body["tag"]
        length = _GAPS.get(tag) or photo_sadrieva.VIEWS.get(tag)
        if not length:
            continue
        walls = body["walls"]
        for a, end in zip(walls, walls[1:] + walls[:1]):
            if a[2] != 0:
                continue
            p, q = complex(*a[:2]), complex(*end[:2])
            if abs(q-p)<6.:
                continue
            wall = Wall(0,(p+q)*.5,(q-p)/abs(q-p),abs(q-p),a[3])
            _register_view(tag,wall,length)


def _sight_lines():
    _sight_cells.clear()
    for tag,length in _GAPS.items():
        if tag in _sites:
            _register_view(tag,_front(tag),length)


def _register_view(tag,wall,length):
    span = wall.w*.5+1.22
    extension = max(span,34.) if tag=="K20" else span
    reach = 17.2 if tag=="K20" else length
    corners = [wall.point(x,z) for x in (-span,extension) for z in (-.41,reach)]
    cells = [(int(q.real//64),int(q.imag//64)) for q in corners]
    for j in range(min(c[1] for c in cells),max(c[1] for c in cells)+1):
        for i in range(min(c[0] for c in cells),max(c[0] for c in cells)+1):
            _sight_cells.setdefault((i,j),[]).append((tag,wall,length))


def landscape(tr,way,bm,spots,X0,Z0):
    if not _sites:
        return tr
    rng = np.random.default_rng(28988460)
    old = tr[:,0]+tr[:,1]*1j
    keep = np.ones(len(old),bool)
    q = (old-GYM)/GYM_U
    keep &= ~((abs(q.real)<47.)&(q.imag>40.)&(q.imag<72.))
    keep &= ~((abs(q.real)<33.5)&(q.imag>2.)&(q.imag<41.))
    for tag,(house,walls) in _sites.items():
        front = _front(tag)
        house["kutuzova"].pop("pollards",None)
        house["kutuzova"].pop("globes",None)
        for wall in walls:
            q = (old - wall.q) / wall.u
            length = min(3.21,.34*wall.w)
            if wall==front:
                length = _GAPS.get(tag,length)
                if tag=="K20":
                    keep &= ~((q.real>23.)&(q.real<33.9)&(q.imag>8.)&(q.imag<17.2))
            elif tag=="Z2a" and wall==walls[7]:
                length = 9.02
            elif tag=="Z2" and wall==walls[2]:
                length = 9.02
            keep &= ~((abs(q.real)<wall.w*.5+1.06)&(q.imag>-1.02)&(q.imag<length))

    occupied = np.array([complex(a["x"],a["z"]) for a in spots],complex)
    rows = []
    def add(tag,wall,x,z,kind,scale,pruned=False):
        put(tag,wall.point(x,z),kind,scale,pruned)
    def put(tag,q,kind,scale,pruned=False):
        nonlocal keep
        j,i = int(q.imag-Z0),int(q.real-X0)
        if not (1<=i<bm.shape[1]-1 and 1<=j<bm.shape[0]-1):
            return
        if (way[j,i]>.36 and not pruned) or bm[j,i]>.01:
            return
        if np.any(abs(occupied-q)<2.06):
            return
        radius = .72 if kind in (7,9) else 2.25
        if any(abs(q-complex(other[0],other[1]))<radius for other in rows):
            return
        keep &= abs(old-q)>radius+.83
        if tag in GLOBES and pruned:
            # Round clipped heads on bare limed stems, modelled whole.
            _sites[tag][0]["kutuzova"].setdefault("globes",[]).append(
                [round(q.real,3),round(q.imag,3),round(scale*GLOBES[tag],3)])
            return
        rows.append((q.real,q.imag,kind,scale))
        if pruned:
            _sites[tag][0]["kutuzova"].setdefault("pollards",[]).append(
                [round(q.real,3),round(q.imag,3),round(scale/.352,3)])

    for group in (POLLARDS,SPECIMENS):
        for tag,specimens in group.items():
            if tag in _sites:
                for row in specimens:
                    add(tag,_front(tag),*row,pruned=group is POLLARDS)
    for x,z,kind,scale in STREET_TREES+_bands():
        j,i = int(z-Z0),int(x-X0)
        if way[j-1:j+2,i-1:i+2].max()<.4 and bm[j-1:j+2,i-1:i+2].max()<.01:
            put(None,complex(x,z),kind,scale)
    for x,z,kind,scale in _gym_trees():
        # Step aside from the edge of a walk rather than leave a gap.
        for step in (0,1.6,-1.6,2.6j,-2.6j,2.6+1.6j,-2.6+1.6j,2.6-1.6j,-2.6-1.6j):
            q = complex(x,z)+step
            j,i = int(q.imag-Z0),int(q.real-X0)
            if way[j-1:j+2,i-1:i+2].max()<.4 and bm[j-1:j+2,i-1:i+2].max()<.01:
                before = len(rows)
                put(None,q,kind,scale)
                if len(rows)>before:
                    break
    for tag,edge,z,spacing,mix,scale in ROWS:
        if tag not in _sites:
            continue
        wall = _sites[tag][1][edge]
        count = max(2,round(wall.w/spacing))
        for i in range(count):
            x = ((i+.5)/count-.5)*wall.w
            if tag=="Z13a" and (abs(x+11.77)<3.54 or abs(x-12.59)<3.54):
                continue
            if tag=="K16" and x>-3.41:
                continue
            add(tag,wall,x+rng.uniform(-.31,.31),z+rng.uniform(-.18,.18),
                mix[i%len(mix)],scale*rng.uniform(.91,1.09))
    if not rows:
        return tr[keep]
    return np.vstack((tr[keep], np.asarray(rows,dtype=tr.dtype)))


def clear_sight(q):
    """Keep the replacement street trees and public entrances clear."""
    # Keep the radiology path and the downhill view towards the upper
    # pond clear, including the corner between two measured frontages.
    if -709.6<q.real<-687.9 and 911.<q.imag<931.9:
        return True
    if -559.3<q.real<-551.9 and 209.4<q.imag<220.6:
        return True
    if -438.<q.real<-426. and 786.<q.imag<807.:
        return True
    if -503.<q.real<-478. and 682.<q.imag<704.:
        return True
    for tag,wall,length in _sight_cells.get((int(q.real//64),int(q.imag//64)),()):
        p = (q-wall.q)/wall.u
        if tag=="K20" and 23.<p.real<33.9 and 8.<p.imag<17.2:
            return True
        if abs(p.real)<wall.w*.5+1.22 and -.41<p.imag<length:
            return True
    return False
