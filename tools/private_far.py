"""Private houses of Solnechnaya, Novosyolov, the lower end of Novaya and
Energetikov at the east edge of the town.

Roofs, outbuildings, crowns and dug beds were measured on the overhead picture
(far_yards.json). Panoramas of May 2025 run along Solnechnaya (pan:so1 to
so12). Novosyolov, Novaya and Energetikov have no view from the ground: walls,
windows and fences there are estimates. Fences stand only along the lanes.
"""
import json
import numpy as np
from pathlib import Path
import private_homes
from private_homes import MAPLE,LINDEN,BIRCH,HAZEL,LILAC,APPLE
from private_kolhoz import Quiet,beside,moved,narrow
from private_street import Street
from private_vesel import _h

SPRUCE = 2
_data = json.loads((Path(__file__).parent/"far_yards.json").read_text())
DROP = set(_data.pop("drop"))      # sheds and garages that the plan counted as houses
private_homes.YARDS.update(_data)
# The road of the panoramas and of the overhead picture runs up to 6 m south of the plan.
PLAN = Street([tuple(q) for q in _data["solnech"]["lines"]["SO"]],3181)
_seen = {(4052.09,1872.02):[(4056.,1877.)],(4040.82,1866.23):[(4041.,1872.6),(3968.,1857.4),(3932.,1850.)],(3875.06,1834.5):[(3875.,1838.)]}
_data["solnech"]["lines"]["SO"] = [list(v) for q in _data["solnech"]["lines"]["SO"] for v in _seen.get(tuple(q),[tuple(q)])]
SEEN = {
    # Mint house of two parts behind a pale railing (pan:so6, so7).
    379310612:_h("a9d6b4","plaster","gable","9fa9a8",3.,2.9,trim="f0f2ee",verge="9fa9a8",porch=0,annex=[[9.1,1.,4.4,5.,2.4,"hip","9a9d9c","c4c8c6","plaster","door"]]),
    379310677:_h("a9d6b4","plaster","gable","9fa9a8",3.,2.9,trim="f0f2ee",verge="9fa9a8",porch=0),
    # Blue broken roof with a cream gable, brown boards below (pan:no0).
    -301304:_h("5a3f36","siding_wall","gambrel","3558b4",2.7,3.6,gable="dccb98",verge="3558b4",trim="dccb98",porch=0,front=(-.97,-.24)),
    -301305:_h("8d8a80","brickw","gableend","7d7a72",2.7,3.,gable="77756e"),
    # Pink and orange brick, brown gable roof (pan:so3).
    -300590:_h("cf8a68","brickw","gableend","6a4a42",3.6,3.8,gable="cf8a68",trim="8a3f30",verge="6a4a42"),
    -300589:_h("9a8f84","brickw","hip","9c3f42",3.,3.6),
    -300591:_h("b7a890","brickw","hip","96363a",2.8,2.8),
    -300599:_h("a9a294","brickw","gable","8a8578",2.8,2.9),
    # Blue boards over pale brick, claret roof (pan:so10).
    -300601:_h("cbb79c","brickw","gableend","a03a40",2.9,3.8,gable="4a7fc0",verge="a03a40",trim="f0eee6"),
    # Pale brick, dark green gable with two round lights (pan:so4).
    -301306:_h("cbbfa8","brickw","gableend","77736a",2.9,3.8,gable="1f5a40",verge="2f7a50",trim="e8ece4",porch=0),
}
FENCE = {
    379310612:("c3cac6","7d8482","bars",1.35),379310677:("c3cac6","7d8482","bars",1.35),-300588:None,-300596:("9a9b94","85867f","slab",1.4),-301304:("2b45a0","a5583c","sheet",1.7),-301305:("5a2a28","4a2422","sheet",1.9),
    -300589:("a8332c","7a2622","sheet",1.7),-300590:("a39c90","77726a","slab",1.1),-300598:("d2d2ca","b9b9b0","slab",1.5),-300599:("7a5a48","5a4236","sheet",1.7),
    -300600:("3a52b4","27357c","sheet",1.7),-300591:("4a3a30","3f322a","picket",1.4),-300601:("3a52b4","27357c","sheet",1.8),-300593:None,-301306:None,
}


def _make(name, seed, short, **more):
    y = _data[name]
    p = [v for q in y["area"] for v in q]
    b = (min(p[::2])-4,min(p[1::2])-4,max(p[::2])+4,max(p[1::2])+4)
    lines = {k:Street([tuple(q) for q in v],3181+2*n+seed%7) for n,(k,v) in enumerate(y["lines"].items())}
    return Quiet(name,seed,lines,[tuple(r) for r in y["homes"]],bounds=b,fade=b,verges=True,area=[tuple(q) for q in y["area"]],
        holes=[[tuple(q) for q in h] for h in y["holes"]],short={(k,s):v for k,v in short.items() for s in (1,-1)},**more)


SUN = _make("solnech",7219,dict(SO=34.,NO=26.),seen=SEEN,fence=FENCE,asphalt=("SO",),wires=("SO","NO"),
    face={379310612:("SO",5.6),379310677:("SO",5.6),-300589:("SO",9.6)},
    # Wrought gate by the blue roof (pan:no0).
    doors={-301304:(9.,3.2,2.1,"26282c","a5583c","wrought")},
    # Brick garage with rusty doors (pan:so7), claret sheets with blue gates (pan:so8), whitewashed one (pan:so4).
    garages={-300588:(-9.,5.6,6.,2.6,"a5563f","brickw","6a3f34","6a5f58","flat",1,dict(off=8.2,bold=1)),
        -300589:(-10.,8.6,5.,2.5,"7f2a2e","steel_wall","1c55c8","6a2428","flat",2,dict(off=9.,bold=1)),
        -301306:(-9.5,3.8,6.,2.6,"e2dfd4","plaster","242424","8a8780","flat",1,dict(off=6.4,bold=1))},
    bald=[[(3796,1822),(3798,1800),(3836,1806),(3834,1826)],[(4028,1864),(4030,1846),(4052,1850),(4052,1868)],[(3976,1870),(3978,1858),(3996,1862),(3996,1874)]],
    # Spruce and old trees by the mint house, pine and spruce further on (pan:so1, so6, so7, so8, so9).
    plants=[(3810.4,1813.4,SPRUCE,.75),(3768.6,1803.4,MAPLE,1.05),(3764.,1818.6,LINDEN,.95),(3890.5,1829.,SPRUCE,.8),(3921.,1833.,SPRUCE,.7),(3898.,1850.4,BIRCH,.95)])
SUN.extra = [([(3815.4,1819.4),(3816.5,1816.4)],"bars",1.35,"c3cac6","7d8482",1),
    (beside(SUN.lines["SO"],[(4006.,1866.),(4037.4,1871.4)],7.6),"sheet",1.4,"a83238","7a2428",1),
    ([(4044.3,1866.4),(4047.2,1868.),(4055.,1870.5),(4063.2,1873.2)],"sheet",1.9,"108a40","0c5a2c",1)]
# Yellow gas tube over the street at the corner of Novosyolov (pan:so7, no0).
SUN.pipes += [["d8a824",[[3812.7,1827.3,4.4],[3813.1,1820.9,4.4]]],["d8a824",[[3813.1,1820.9,4.4],[3813.7,1819.6,4.4],[3813.9,1819.4,2.2],[3816.,1812.5,2.2]]],["d8a824",[[3812.7,1827.3,4.4],[3812.2,1828.5,4.4],[3812.1,1828.7,2.2],[3811.4,1831.2,2.2]]]]
QUARTERS = [SUN,_make("novaya",7223,dict(NV=34.),wires=("NV",)),_make("energet",7221,dict(EN=38.),wires=("EN",))]


def lanes(add):
    """Pale dusty asphalt of the panoramas."""
    street = SUN.lines["SO"]
    add(.248,street,3.,float(street.cum[-1])-60.,2.8,.062,(4.,30.),skirt=.7)


def paving(layers, x0, z0, pixel):
    no = SUN.lines["NO"]
    street = SUN.lines["SO"]
    part = Street([tuple(street.at(float(s),0.)) for s in np.arange(4.,float(street.cum[-1])-50.,8.)],3181)
    narrow(layers,part,[no],x0,z0,pixel)


def lamps(rows):
    return moved(rows,PLAN,SUN.lines["SO"])


def verge(rows):
    def near(p):
        q = [(p[0],p[2] if len(p)==6 else p[1])]
        return q[0][0]>3000. and any(v.keep(*q[0]) and v._to_lane(q)[0]<16. or v._to_lane(q)[0]<8. for v in QUARTERS)
    return [p for p in rows if not near(p)]


def revise(buildings):
    buildings[:] = [b for b in buildings if b["id"] not in DROP]
