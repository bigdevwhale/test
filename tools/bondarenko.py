"""Bondarenko street between Shkolnaya and the shore road.

Seen on street panoramas of May 2025 (data/src/street_sources.json, keys
pan:av_s1127n0, n2, n3, n4, r103, r105): number 2, the brick house opposite it,
the white house 7, the gable of 8, the whole of 9 and the corner house 590 with
its brick wall. Numbers 4, 6, 10 and the house without a number on the odd
side are known from above only: outlines and roofs follow the overhead
picture, their walls, windows and fences are estimates.
s - metres from Shkolnaya, d - offset, positive towards the odd side.
"""
import math
import bulgakova
import victory_avenue
from private_street import Street

ROAD = Street([(727.,-231.),(797.,-79.)],1127)
EAST,WEST,SOUTH = 1.13,-2.01,-.43
ROAD.world = {
    # Number 2: orange brick with a gable to the street, brown trim.
    525149581: ([752.4,-223.6,13.,13.2,EAST],6.3,"d",5.2,"8e5f4b","brickw","45332f",dict(front=0,left=3,right=3,back=3,gable="8e5f4b",verge="3c2b28",stack="86503d",quoins="784a39",flues=[[-1.1,2.6,1.25,1.2],[-1.5,-4.6,1.05,.75],[-1.4,-2.5,1.7,-.35]],bon="n2")),
    525149584: ([762.5,-203.2,11.5,26.4,EAST],3.5,"d",3.1,"ae6c48","brickw","4a3531",dict(front=2,left=5,right=5,gable="ae6c48",verge="3c2b28")),
    525149585: ([770.,-175.8,17.6,14.6,EAST],5.7,"hip",3.8,"bfae92","brickw","75838a",dict(front=4,left=3,right=3,cross=(-4.2,6.2,3.1),gable="bfae92",verge="5d666b")),
    # Number 8: cream gable with red-brown timbers.
    525149588: ([785.,-149.9,14.4,12.4,EAST],5.6,"s",4.3,"d9cca9","plaster","a7b0b2",dict(front=3,left=2,right=2,gable="d9cca9",verge="7a3a2b",bon="n8")),
    525149589: ([796.6,-124.5,17.,12.4,EAST],5.6,"hip",3.7,"a4503a","brickw","8a3b35",dict(front=4,left=3,right=3,verge="d6cfc2")),
    # Opposite number 2: brick, pale strips with windows, black hip and stack.
    525149574: ([716.7,-206.8,15.8,16.6,WEST],5.8,"hip",4.4,"7b5548","brickw","3d3532",dict(front=3,left=3,right=3,verge="3c2f2b",stack="3a312e",flues=[[4.3,-1.,1.5,.7]],strips="dbd4c5")),
    # Red gable with a workshop door at the corner of the shore road. Width and
    # heights from the openings of the panorama, the lower wing on the left fills
    # the mapped outline.
    525149567: ([733.76,-106.36,17.4,17.02,-.49],5.1,"d",6.2,"9c4433","brickw","36997a",dict(front=0,left=3,right=3,gable="9c4433",verge="dfe5df",plain=1,bon="n567")),
    # Number 7: white walls, red roof.
    525149569: ([746.4,-132.2,14.6,14.8,WEST],5.9,"d",3.9,"dddbd3","plaster","b24a47",dict(front=3,left=3,right=3,gable="dddbd3",verge="efece6")),
    # Number 9 turns its best side to the shore road.
    525149568: ([758.6,-111.6,13.2,14.,SOUTH],6.3,"hip",2.5,"cec8b8","stone","3dbd8b",dict(front=0,left=0,right=0,back=3,verge="dfe3dc",bon="n9")),
}
CORNER = 525149590
# House without a number, only on the overhead picture.
ROAD.extra = [(46.2,26.,13.6,12.6,3.1,"hip",3.1,"b5957a","brickw","6e5a50",dict(front=3,left=2,right=2))]

BRICK,DARK = "8f5a47","3b2826"
RED,GREEN,PALE = "a5503a","2f9d63","cfc9bb"
SLATE = "45474a"
ROAD.lines = [
    # Number 2: brick posts with brown sheets on a brick footing.
    ([(745.2,-233.3),(759.8,-241.1)],"inset",1.75,DARK,BRICK,3.2),
    ([(736.9,-228.9),(747.2,-206.6)],"inset",1.75,DARK,BRICK,3.2),
    # Two bays and a short one with the wicket between them face the tiles.
    ([(736.9,-228.9),(742.02,-231.62)],"inset",1.75,DARK,BRICK,2.9),
    ([(743.17,-232.23),(745.2,-233.3)],"inset",1.75,DARK,BRICK,2.6),
    # Opposite: slatted corner bay, then dark sheets.
    ([(722.5,-221.3),(717.6,-218.7)],"slats",1.8,SLATE,RED,2.7),
    ([(717.6,-218.7),(707.5,-213.4)],"inset",1.7,SLATE,RED,2.9),
    ([(722.5,-221.3),(733.4,-197.6)],"inset",1.7,SLATE,RED,2.9),
    # Green sheets towards the shore road: red posts, then pale ones.
    ([(738.,-82.2),(738.9,-86.6)],"sheet",1.65,GREEN,RED,2.2),
    ([(748.4,-88.),(751.,-88.4)],"sheet",1.75,GREEN,RED,2.7),
    ([(751.,-88.4),(781.,-92.4)],"sheet",1.75,GREEN,PALE,3.3),
    ([(781.,-92.4),(765.4,-125.4)],"sheet",1.75,GREEN,PALE,3.3),
    # Brick wall with a brown crest round the corner house.
    ([(791.6,-104.),(796.4,-91.6),(800.,-90.2),(827.4,-89.2)],"crest",1.65,RED,RED,4.6),
]
ROAD.gates = []
GATES = [
    dict(x=742.6,z=-231.92,a=-.4879,w=1.3,h=1.75,c=DARK,post=BRICK,kind="flat"),
    dict(x=745.4,z=-87.6,a=.14,w=5.6,h=1.85,c=GREEN,post=RED,kind="flat"),
    dict(x=740.4,z=-86.9,a=.14,w=1.3,h=1.8,c=GREEN,post=RED,kind="flat"),
]
# Estimated fences of the houses known from above.
ROAD.fences = [
    (36.,57.,8.8,8.8,"picket",1.4,"7a6a56","4b3f33",2.4),(88.,103.,8.8,8.8,"sheet",1.75,"8c4a42","4a302c",2.6),
    (56.,63.,-8.4,-8.4,"sheet",1.8,"6a5a50","3c332f",2.6),(68.4,87.,-8.4,-8.4,"sheet",1.8,"6a5a50","3c332f",2.6),
    (87.,96.,-8.6,-8.6,"sheet",1.7,"8d959a","4a4e50",2.6),(100.4,113.,-8.6,-8.6,"sheet",1.7,"8d959a","4a4e50",2.6),
    (113.,117.6,-8.8,-8.8,"sheet",1.8,"7d3b34",RED,2.8),(122.2,137.6,-8.8,-8.8,"sheet",1.8,"7d3b34",RED,2.8),
]
ROAD.gates = [(65.7,-8.4,5.,1.8,"5b4c44","3c332f","flat"),(98.2,-8.6,4.,1.8,"7f888d","4a4e50","flat"),(119.9,-8.8,4.2,1.9,"7d3b34",RED,"arch"),
              (105.2,8.8,4.,1.8,"8c4a42","4a302c","flat")]
ROAD.drives = [(65.7,-8.2,2.3,"dirt"),(98.2,-8.4,1.9,"dirt"),(119.9,-8.6,2.,"stone"),(105.2,8.6,1.9,"dirt"),(41.4,-8.,2.6,"dirt")]
ROAD.drives_world = [((739.,-233.9),(740.6,-230.9),4.4,"stone"),((746.4,-75.6),(745.3,-87.8),3.8,"paved")]
ROAD.plots = [(62.,84.,14.,38.)]
ROAD.lanes = [([ROAD.at(7.,0.),ROAD.at(148.,0.)],2.7,"worn")]
ROAD.verge_width = 7.6
ROAD.plants_world = [
    # White lilac at the corner of number 2 and a low bush by the paving.
    (733.7,-226.,7,1.2),(735.,-224.2,7,1.),(735.2,-228.6,9,.42),(738.6,-215.6,9,.6),
    # Tall spruces in the high grass in front of the green fence.
    (768.2,-82.2,2,.78),(758.,-81.4,2,.8),(752.6,-80.2,2,.74),(739.6,-79.9,2,.82),
    (781.6,-85.4,4,.86),(775.4,-98.2,6,1.5),(777.6,-103.,6,1.4),
    # Garden behind the brick wall.
    (812.6,-93.4,6,.85),(803.,-93.6,7,.8),(819.6,-93.2,7,.75),
]
ROAD.plants = [(33.,-5.6,9,1.),(37.4,-5.9,6,.95),(43.,6.4,6,1.05),(48.6,6.8,4,.62),(54.,6.3,7,1.1),(59.4,6.7,6,1.),(64.6,6.6,4,.58),(70.,6.4,7,.95)]
ROAD.open = [(744.4,-78.,3.),(745.,-80.5,3.2),(775.7,-79.5,3.2),(771.,-85.4,2.4),(806.3,-83.,2.),(770.4,-91.6,3.4),(767.6,-95.6,3.6),(764.6,-99.4,3.)]
# x, z, size, tone, bare below: young spruces turned rusty in front of the brick
# wall, uneven in height (pan:av_s1127r103, May 2025).
FIRS = [[round(801.2+k*1.62+.5*((k*7)%3),2),round(-87.3-.55*((k*5)%3),2),(.15,.24,.12,.2,.27,.14,.22,.12)[k%8],"rust",0] for k in range(16)]
# x, z, reach, height: leafy growth round the same spruces.
THICKETS = [[800.4,-88.2,1.2,2.1],[804.9,-88.4,.8,1.2],[809.2,-88.5,.9,1.5],[813.4,-88.5,.7,1.],[818.6,-88.4,1.,1.7],[824.,-88.2,.9,1.4]]
# Rusty tiles from the road to the gate of number 2: two ends and half the width.
TILES = [[[738.6,-234.7],[740.5,-231.1],4.3,"c29a80"]]
DESIGNED = set(ROAD.world)|{CORNER}


def revise(bl):
    """After sovetskaya_homes.revise, which draws the corner house."""
    ROAD.revise(bl)
    b = next(b for b in bl if b["id"]==CORNER)
    next(b for b in bl if b["id"]==525149567).pop("shk",None)
    b["row"] = dict(b["row"],front=0,left=0,bon="corner",top="6aa352",verge="5f9549")
    b["roof"] = "6aa352"


def furniture():
    out = ROAD.furniture()
    out["gates"] += GATES
    out["fences"] += bulgakova.FENCES
    out["firs"] = FIRS+bulgakova.firs()
    out["thickets"] = THICKETS+victory_avenue.THICKETS
    out["tiles"] = TILES
    return out


def trees(tr, ht, way, bm, x0, z0):
    return ROAD.trees(tr,ht,way,bm,x0,z0)


def surfaces(paved, stone, dirt, x0, z0):
    ROAD.surfaces(paved,stone,dirt,x0,z0)
    bulgakova.surfaces(stone,dirt,x0,z0)


def verge(rows, clear, near):
    return ROAD.verge(rows,clear,near)


def clear_sight(x, z):
    """A roadside maple stood in the middle of pan:av_s1127r105."""
    return math.hypot(x-773.4,z+82.1)<2.


def loose(q):
    return ROAD.loose(q.real,q.imag)
