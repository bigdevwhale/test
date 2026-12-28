"""Cottages 9-14 of Druzhby Narodov, the upper end of the street by Shkolnaya.

Yandex panoramas of 25 May 2025 with the car at 1260.9,-373.4 (nos. 9 and 10),
1270.1,-402.2 (nos. 11 and 12) and 1277.1,-425.3 (nos. 13 and 14) show every
street front: roof shapes, garages, windows, fences, paving. The backs and the
depth of the houses follow the undated Yandex satellite picture; windows there
are estimates. Heights come from the angles in the panoramas, about +-0.5 m.
Volumes are given as s0, s1, near, far: metres along the street from the bend
at 1248.9,-328.8 and metres from its middle. Drawn by game/streets/druzhby.gd.
"""
import math
from profsoyuz_homes import Lane

LANE = Lane([(1248.9,-328.8),(1282.1,-442.)],1145)
LANE.lead = 42.
LANE.verge_width = 6.
W,E = -1,1
CLAY,ORANGE = "a8512f","b8663c"


def vol(s0, s1, near, far, h, roof, rise, wall, fabric, top, **more):
    """roof: "s" ridge along the street, "d" gable to the street, "hip", "none"."""
    return dict(s=(s0,s1),d=(near,far),h=h,roof=roof,rise=rise,wall=wall,fabric=fabric,top=top,**more)


# Windows and doors on a volume: side (0 front, 1 right, 2 back, 3 left as seen
# from the street), shift along the wall, sill, width, height.
HOMES = {
    # No. 9: orange brick, clipped gables to the street and to the south, a low
    # garage whose roof runs down over the carport.
    528049920: dict(side=W,base="5b3226",stack=None,parts=[
        vol(48.,59.2,17.3,30.3,4.5,"d",5.3,CLAY,"brickw","9c3b40",clip=.3,verge="d9d3c8",
            win=[(0,-3.,1.05,1.9,1.55),(0,.3,4.75,1.6,1.65),(1,-2.,1.1,1.5,1.4),(1,2.6,1.1,1.5,1.4),(2,-2.4,1.1,1.5,1.4),(2,2.4,1.1,1.5,1.4),(2,0.,4.9,1.4,1.4)],belt=4.3),
        vol(46.6,54.,20.4,28.4,4.5,"s",4.6,CLAY,"brickw","9c3b40",clip=.3,verge="d9d3c8",win=[(3,-1.8,1.1,1.4,1.5),(3,1.8,1.1,1.4,1.5),(3,0.,4.8,1.4,1.4)]),
        vol(55.4,61.,11.2,18.,3.5,"none",0.,ORANGE,"brickw","9c3b40",win=[(3,.6,1.6,1.1,.7)],door=(.2,2.9,2.45,"a08a86","8f2630")),
    ],slopes=[(58.2,6.5,51.4,2.95,10.6,18.4),(58.2,6.5,61.7,3.35,10.6,18.4)],slope_top="9c3b40",slope_face=(55.4,61.,11.2,3.5,58.2,6.45,ORANGE),
        posts=[(51.8,11.6,2.9),(51.8,13.2,2.9),(51.8,14.8,2.9),(51.8,16.4,2.9)],plate=(56.4,11.2,3.1)),
    # No. 10: two storeys with a three-sided bay, a garage and a covered court.
    528049927: dict(side=E,base="6a3a28",parts=[
        vol(43.6,55.,15.4,26.,6.1,"hip",2.7,"b4683f","brickw","9d2f3e",verge="d8cfc0",over=.75,
            win=[(0,-3.6,4.1,.8,1.5),(1,-2.4,1.1,1.5,1.5),(1,2.4,1.1,1.5,1.5),(1,-2.4,4.,1.5,1.5),(1,2.4,4.,1.5,1.5),(2,-3.,1.1,1.6,1.4),(2,3.,1.1,1.6,1.4),(2,-3.,4.,1.6,1.4),(2,3.,4.,1.6,1.4)]),
        vol(53.6,58.2,10.9,19.6,3.2,"none",0.,"bd6f42","brickw","9d2f3e",door=(-.3,2.7,2.35,"7c1f28","6e1a22"),win=[(3,1.,1.2,1.4,1.2)]),
    ],bay=(46.2,15.4,2.7,6.1,"b4683f"),
        lean=(49.4,58.9,10.2,15.6,20.2,3.25,5.3),lean_top="9d2f3e",posts=[(49.8,10.7,3.2)],plate=(54.3,10.9,2.75)),
    # No. 11: rubble-faced tower over the garage under a clipped gable, the
    # older plastered house behind it.
    528049919: dict(side=W,base="6b675f",parts=[
        vol(66.4,78.,19.4,30.4,4.7,"d",5.2,"a9aeae","plaster","6d5a50",clip=.34,verge="e9e6de",
            win=[(0,-3.2,1.1,1.7,1.4),(3,-2.6,1.1,1.5,1.4),(3,2.6,1.1,1.5,1.4),(2,-2.6,1.1,1.5,1.4),(2,2.6,1.1,1.5,1.4),(2,0.,5.2,1.4,1.4)]),
        vol(75.2,81.8,12.2,21.,6.3,"d",4.2,"a59a86","rubble","6d5a50",clip=.42,cap=.3,edge=.3,verge="ece9e1",gable="ebe9e3",gfabric="siding_wall",over=.85,extend=2.6,
            strip=(0.,4.35,4.2,1.65,5),door=(.35,3.5,2.95,"3a302b","2c2522"),win=[(1,1.5,4.3,1.5,1.4),(1,1.5,1.2,1.2,1.2)]),
    ],plate=(76.,12.2,2.)),
    # No. 12: brown brick, stone portal beside the garage.
    528049926: dict(side=E,base="58443b",stack=(75.2,22.,9.9,"4a2a2c"),parts=[
        vol(64.4,76.2,17.8,30.6,6.1,"hip",2.9,"9a6855","brickw","84504a",verge="cfc3b4",over=.75,
            strip=(-2.4,4.05,4.7,1.5,4),
            win=[(0,3.1,3.95,1.5,1.6),(0,3.1,1.,1.4,1.75),(1,-3.,1.1,1.5,1.5),(1,3.,1.1,1.5,1.5),(1,-3.,4.,1.5,1.5),(1,3.,4.,1.5,1.5),(3,-2.,4.,1.5,1.5),(3,3.,4.,1.5,1.5),(2,-3.,1.1,1.6,1.4),(2,3.,1.1,1.6,1.4),(2,-3.,4.,1.6,1.4),(2,3.,4.,1.6,1.4)]),
        vol(73.9,79.2,12.3,20.6,3.7,"none",0.,"9a6855","brickw","84504a",door=(.1,3.2,2.55,"6c2029","5c1c24"),win=[(3,-1.,1.4,1.2,1.1)],piers="4e3c35"),
    ],lean=(68.8,80.,11.6,17.8,23.4,3.8,6.05),lean_top="84504a",portal=(70.,73.9,12.3,3.75),plate=(74.9,12.3,3.)),
    # No. 13: yellow brick, long roof with clipped ends, a tall gabled bay and
    # an orange polycarbonate hood over the door.
    528049915: dict(side=W,base="8b7355",stack=(103.4,23.,9.6,"5b2a2a"),parts=[
        vol(90.4,105.,16.6,29.6,3.7,"s",5.3,"cda064","brickw","a4454b",clip=.32,verge="d8cdbb",
            win=[(0,-5.4,1.05,1.7,1.55),(0,5.,1.05,1.9,1.6),(1,-3.,1.1,1.5,1.4),(1,3.,1.1,1.5,1.4),(1,0.,4.2,1.5,1.4),(3,-2.6,1.1,1.4,1.4),(3,2.6,1.1,1.4,1.4),(3,-1.8,4.2,1.2,1.4),(3,1.8,4.2,1.2,1.4),(2,-4.,1.1,1.5,1.4),(2,0.,1.1,1.5,1.4),(2,4.,1.1,1.5,1.4)]),
        vol(94.6,100.4,15.4,23.,6.5,"d",2.4,"cda064","brickw","a4454b",clip=.12,verge="d8cdbb",
            win=[(0,0.,4.15,2.1,1.65),(0,-1.7,1.05,1.2,1.5)],leaf=(.7,1.1,2.2,"d9b46b")),
        vol(105.,109.6,17.4,25.,2.7,"none",0.,"b98d5c","brickw","9b8f80",flat="a58f78",hole=(.2,2.6,2.)),
    ],hood=(96.9,14.5,5.4,3.8,2.35,1.8,"f27a00",1),plate=(97.2,11.7,1.6)),
    # No. 14: sand plaster, brown trim, a hipped tower between low wings.
    528049925: dict(side=E,base="6a4b3f",stack=(107.6,24.6,7.4,"6a3032"),parts=[
        vol(91.4,109.,17.4,29.,3.4,"hip",3.3,"cfa577","plaster","7d4a45",verge="6b4238",over=.7,
            win=[(0,-3.9,1.05,1.7,1.5),(0,4.6,1.05,1.7,1.5),(1,-3.,1.1,1.5,1.4),(1,3.,1.1,1.5,1.4),(3,-3.,1.1,1.5,1.4),(3,3.,1.1,1.5,1.4),(2,-5.,1.1,1.6,1.4),(2,0.,1.1,1.6,1.4),(2,5.,1.1,1.6,1.4)],trim="6b4238"),
        vol(93.4,107.,20.6,28.4,5.3,"hip",1.5,"cfa577","plaster","7d4a45",verge="6b4238",over=.55),
        vol(95.4,101.6,16.4,27.,6.5,"hip",2.1,"cfa577","plaster","7d4a45",verge="6b4238",over=.7,
            win=[(0,-.4,4.2,1.7,1.65)],leaf=(-.3,1.2,2.15,"7a3b22"),trim="6b4238"),
    ],porch=(98.8,16.4,4.,2.1,2.75,"7d4a45"),hood=(109.,14.6,6.6,4.6,1.95,.85,"7a3a28"),plate=(99.4,12.,1.5)),
}

DARK,WINE = "3b2622","6a2a2c"
BLACK = "241f1f"
LANE.fences = [
    (42.,46.,-11.2,-11.2,"sheet",1.75,WINE,BLACK,2.6),(46.,55.2,-11.2,-11.2,"sheet",1.75,WINE,BLACK,3.),
    (61.2,75.,-12.3,-12.3,"sheet",1.7,"6b4a3c",BLACK,2.7),(82.,89.8,-12.2,-11.8,"sheet",1.65,WINE,BLACK,2.7),
    (89.8,107.,-11.8,-11.8,"sheet",1.7,WINE,BLACK,2.9),
    (40.4,49.8,11.,11.,"sheet",1.5,"56222b",BLACK,2.6),(49.8,53.4,10.9,10.9,"sheet",1.4,"63252d",BLACK,1.8),(58.4,60.4,10.9,10.9,"sheet",1.4,"63252d",BLACK,2.),
    (60.8,69.8,12.4,12.4,"stone_sheet",1.35,"61262d","c9ae7c",2.6),(79.4,84.,12.4,12.4,"sheet",1.6,"532b27",BLACK,2.5),(84.,90.,12.4,12.1,"sheet",1.7,"4d2826",BLACK,2.5),
    (90.,108.6,12.1,12.1,"sheet",1.55,"4e2a28","4a2a26",2.6),
]
LANE.sides = [(61.2,-12.6,-32.,"sheet",1.7,"6b4a3c",BLACK,2.7),(82.4,-12.6,-32.,"sheet",1.7,WINE,BLACK,2.7),(42.,-11.4,-32.,"sheet",1.6,WINE,BLACK,2.6),
              (60.6,12.6,30.,"sheet",1.5,"56222b",BLACK,2.6),(84.,12.6,32.,"sheet",1.6,"532b27",BLACK,2.6),(40.4,11.2,28.,"sheet",1.5,"56222b",BLACK,2.6)]
# Paving in front of the houses: half width, then the kind of surface.
LANE.drives = [(52.6,-11.,8.6,"stone"),(76.,-12.2,5.6,"stone"),(98.4,-11.6,7.6,"paved"),(55.4,10.8,3.6,"stone"),(74.8,12.2,4.7,"stone"),(99.4,12.,7.8,"paved")]
# The white kerbs of the flower beds at nos. 11, 13 and 14: s, d pairs.
KERBS = [[(82.,-4.2),(82.2,-12.)],[(90.4,-4.),(90.,-11.4)],[(106.4,-4.),(106.6,-11.4)],[(91.2,4.),(91.,11.8)],[(107.6,4.),(107.8,11.8)],[(69.9,4.),(70.,12.1)],[(79.7,4.),(79.7,12.1)]]
THUJAS = [(68.8,9.6,2.7),(66.2,9.8,2.6),(63.8,9.9,2.5)]
# Blue spruces at no. 10, bushes in the beds, the lilac and the birches of no. 14.
LANE.plants = [(49.2,8.6,2,.44),(44.,9.4,2,.46),(61.6,9.2,2,.36),(46.6,8.2,9,.5),(41.6,8.8,7,.7),
               (84.4,-8.4,9,.8),(86.8,-9.4,7,.8),(88.2,-7.2,9,.62),(64.,-9.4,9,.55),(68.,-8.8,9,.5),
               (109.8,-8.8,3,.62),(112.,-13.,3,.7),(82.4,8.4,3,.62),(86.4,8.6,9,.7),(89.,8.4,0,.42),(87.6,10.,0,.46),(110.2,10.,7,.85)]


def _place(side, s, d):
    return LANE.at(s,side*d)


def _model():
    """World frame of every house and its parts in the frame of the house."""
    out = {}
    for key,home in HOMES.items():
        side = home["side"]
        s0,s1 = min(p["s"][0] for p in home["parts"]),max(p["s"][1] for p in home["parts"])
        d0,d1 = min(p["d"][0] for p in home["parts"]),max(p["d"][1] for p in home["parts"])
        sc,dc = (s0+s1)*.5,(d0+d1)*.5
        rect = LANE.rect(sc,side*dc,round(s1-s0,2),round(d1-d0,2))
        x = lambda s:round((s-sc)*(1 if side<0 else -1),3)
        z = lambda d:round(dc-d,3)
        parts = []
        for p in home["parts"]:
            q = {k:v for k,v in p.items() if k not in("s","d")}
            a,b = x(p["s"][0]),x(p["s"][1])
            q["box"] = [round((a+b)*.5,3),round((z(p["d"][0])+z(p["d"][1]))*.5,3),round(abs(b-a),3),round(p["d"][1]-p["d"][0],3)]
            if "win" in q:q["win"] = [list(w) for w in q["win"]]
            for k in("door","strip","leaf","hole"):
                if k in q:q[k] = list(q[k])
            parts.append(q)
        row = dict(parts=parts,base=home["base"])
        if home.get("stack"):
            s,d,top,c = home["stack"];row["stack"] = [x(s),z(d),top,c]
        if "slopes" in home:
            row["slopes"] = [[x(a),ya,x(b),yb,z(n),z(f)] for a,ya,b,yb,n,f in home["slopes"]]
            row["slope_top"] = home["slope_top"]
            a,b,n,h,s,y,c = home["slope_face"]
            row["slope_face"] = [x(a),x(b),z(n),h,x(s),y,c]
        row["posts"] = [[x(s),z(d),h] for s,d,h in home.get("posts",())]
        if "lean" in home:
            a,b,n,m,f,low,high = home["lean"]
            row["lean"] = [min(x(a),x(b)),max(x(a),x(b)),z(n),z(m),z(f),low,high]
            row["lean_top"] = home["lean_top"]
        if "bay" in home:
            s,d,r,h,c = home["bay"];row["bay"] = [x(s),z(d),r,h,c]
        if "portal" in home:
            a,b,n,h = home["portal"];row["portal"] = [(x(a)+x(b))*.5,abs(x(b)-x(a)),z(n),h]
        if "hood" in home:
            s,d,*form = home["hood"];row["hood"] = [x(s),z(d),*form]
        if "porch" in home:
            s,d,w,deep,h,c = home["porch"];row["porch"] = [x(s),z(d),w,deep,h,c]
        s,d,h = home["plate"];row["plate"] = [x(s),z(d),h]
        out[str(key)] = (rect,row)
    return out


MODEL = _model()


LANE.outlines = lambda:{k:(r,dict(eaves=3.)) for k,(r,_) in MODEL.items()}


def revise(bl):
    left = dict(MODEL)
    for b in bl:
        if str(b["id"]) not in left:continue
        rect,row = left.pop(str(b["id"]))
        wall,top = row["parts"][0]["wall"],row["parts"][0]["top"]
        b.update(rect=rect,poly=[],kind="cottage",lv=2,roof=top,hip=row["parts"][0]["roof"]=="hip",druzhby=row)
        b.pop("row",None)
        b.setdefault("survey",{}).update(wall=wall,roof=top,shape="hip" if b["hip"] else "gable")
    if left:raise ValueError(("Outlines missing",sorted(left)))


def furniture():
    f = LANE.furniture()
    f["extra"] = []
    f["kerbs"] = [[list(LANE.at(s,d)) for s,d in k] for k in KERBS]
    f["thujas"] = [[*LANE.at(s,d),h] for s,d,h in THUJAS]
    return dict(druzhby=f)


def surfaces(paved, stone, dirt, x0, z0):
    LANE.surfaces(paved,stone,dirt,x0,z0)


def trees(tr, *rest):
    return LANE.trees(tr,*rest)


def verge(rows, clear, near, height):
    return [p if len(p)==6 else (p[0],height(complex(p[0],p[1]))-.122,*p[1:]) for p in LANE.verge(rows,clear,near)]
