"""Private houses of Kolkhoznaya with its lane, Shosseinaya, Krasnodonsky and
Proletarsky lanes and Podgorye, east of Asfaltnaya.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture (kolhoz_yards.json).
Panoramas of May 2025 cover Kolkhoznaya east of the bus stop (pan:ea_ko10 to
ea_ko20), the mouth of Krasnodonsky (pan:ea_kd02) and the foot of Podgorye
(pan:po0). Shosseinaya, Krasnodonsky, Proletarsky, the rest of Podgorye and the west part of Kolkhoznaya have no view from the
ground: walls, windows and fences there are estimates, fences only at the lane.
"""
import json
import math
from pathlib import Path
import numpy as np
import private_homes
from private_homes import Quarter,MAPLE,HAZEL,LILAC,APPLE,LINDEN
from private_street import Street
from private_vesel import _h

SPRUCE = 2
_data = json.loads((Path(__file__).parent/"kolhoz_yards.json").read_text())
DROP = set(_data.pop("drop"))      # outlines on dug ground and gardens, no roof there
private_homes.YARDS.update(_data)


def _way(points, wide=6.):
    """Outline of a side street of the plan: no fences or beds across it."""
    from shapely.geometry import LineString
    return [tuple(q) for q in LineString(points).buffer(wide,cap_style=2,join_style=2).exterior.coords[:-1]]


class Quiet(Quarter):
    """Fences along the lane only."""

    def _yards(self):
        self.front_runs = {k:len(v.fences) for k,v in self.lines.items()}
        for q in self.plots:
            q["deep"] = sum(self._depth(q["key"],q["sign"],q[e])[0] for e in "ab")*.5


def beside(street, points, off):
    """A fence along a lane: from the foot of one point to that of the other."""
    p = np.array([(*street.at(float(s),0.),s) for s in np.arange(0,street.cum[-1],.25)])
    a,b = sorted(float(p[np.hypot(p[:,0]-x,p[:,1]-z).argmin(),2]) for x,z in points)
    return [tuple(round(float(v),2) for v in street.at(s,off)) for s in np.linspace(a,b,max(2,round((b-a)/8.)+1))]


def moved(rows, old, new, reach=6.):
    """Lamps stand by the road of the panoramas, not by the axis of the plan."""
    p = np.array([(*old.at(float(s),0.),s) for s in np.arange(0,old.cum[-1],.25)])
    q = np.array([new.at(float(s),0.) for s in np.arange(0,new.cum[-1],.25)])
    out = []
    for r in rows:
        k = np.hypot(p[:,0]-r[0],p[:,1]-r[1])
        if k.min()<reach:
            f = p[k.argmin(),:2]
            to = q[np.hypot(q[:,0]-f[0],q[:,1]-f[1]).argmin()]
            r = [round(float(r[0]+to[0]-f[0]),2),round(float(r[1]+to[1]-f[1]),2),*r[2:]]
        out.append(r)
    return out


def narrow(layers, street, sides, x0, z0, pixel, half=1.9):
    """The ground map holds a road twice as wide and beside the real one: grass there."""
    from scipy.spatial import cKDTree
    near = lambda v:cKDTree(np.array([v.at(float(s),0.) for s in np.arange(0,v.cum[-1],.8)]))
    p = near(street).data
    i0,j0,i1,j1 = (int((v-o)//pixel) for v,o in ((p[:,0].min()-24,x0),(p[:,1].min()-24,z0),(p[:,0].max()+24,x0),(p[:,1].max()+24,z0)))
    cut = np.s_[j0:j1,i0:i1]
    zz,xx = np.mgrid[cut]
    q = np.stack((xx*pixel+x0+pixel*.5,zz*pixel+z0+pixel*.5),-1)
    d = near(street).query(q)[0]
    wipe = np.clip((d-half-.4)/1.2,0,1)*np.clip((15.-d)/2.,0,1)
    for v in sides:wipe *= np.clip((near(v).query(q)[0]-4.4)/1.2,0,1)
    for layer in layers:layer[cut] = (layer[cut]*(1-wipe)).astype(layer.dtype)
    k = np.clip((half+.9-d)/1.2,0,1)
    layers[0][cut] = np.maximum(layers[0][cut],(k*220).astype(layers[0].dtype))


def _make(name, seed, lines, seen=None, fence=None, short=None, **more):
    y = _data[name]
    p = [v for q in y["area"] for v in q]
    b = (min(p[::2])-4,min(p[1::2])-4,max(p[::2])+4,max(p[1::2])+4)
    short = {(k,s):v for k,v in short.items() for s in (1,-1)}
    return Quiet(name,seed,lines,[tuple(r) for r in y["homes"]],seen,fence,bounds=b,fade=b,verges=True,
        area=[tuple(q) for q in y["area"]],holes=[[tuple(q) for q in h] for h in y["holes"]],short=short,**more)


WEST = _make("kolhoz",7211,dict(
    KA=Street([(2530.25,982.55),(2576.62,892.37),(2643.37,795.95),(2682.93,746.46),(2693.48,734.65),(2753.13,674.25),(2819.94,601.89),(2958.83,440.8),(3044.88,344.43)],3161),
    SH=Street([(2588.23,1034.7),(2665.51,889.11),(2709.43,813.57)],3163),
    KD=Street([(2693.48,734.65),(2739.27,778.77),(2829.6,854.84)],3165)),
    # Red roof behind the bright red fence at the mouth of the lane (pan:ea_kd02).
    {-300138:_h("a5533f","brickw","hip","c8453c",3.,2.8)},
    {-300138:("e0382e","a02a24","sheet",1.8)},
    short=dict(KA=33.,SH=26.,KD=28.),wires=("KA","SH","KD"),
    clear=[[(2549,925),(2553,921.5),(2557,930),(2551,934.5)]],
    # Broad maple at the corner (pan:ea_kd02).
    plants=[(2813.4,849.4,MAPLE,1.1)],bald=[[(2797,868),(2790,846),(2808,824),(2832,836),(2826,852)]])
WEST.extra = [([(2800.5,862.5),(2809.,849.6),(2804.,843.5)],"sheet",1.8,"e0382e","7f2420",1),
    (beside(WEST.lines["KD"],[(2828.,853.5),(2804.,833.)],-5.),"sheet",1.8,"41454b","303338",1)]
# The axis of the plan, 5 m off the road of the panoramas at the west end.
PLAN = Street([(3072.36,377.26),(3205.87,306.96),(3364.18,230.82)],3169)
PROLETAR = _make("proletar",7213,dict(PR=Street([(2884.35,239.58),(2793.63,352.18),(2731.35,445.34)],3167)),short=dict(PR=26.),wires=("PR",))
EAST = _make("kolhoze",7215,dict(
    KB=Street([(3069.5,373.2),(3080.,367.3),(3122.7,345.),(3157.4,327.6),(3200.6,306.7),(3245.7,286.),(3290.,266.),(3364.18,230.82),(3437.59,198.21),(3489.26,154.71),(3521.22,130.13),(3566.96,90.27),(3609.23,41.89),(3616.74,-5.83)],3169),
    KP=Street([(3234.45,362.81),(3322.18,319.73),(3400.87,295.9),(3471.53,247.96)],3171)),
    {
    # Long dark brick house under silver sheet at the turn (pan:ea_ko11).
    -301303:_h("7a2f35","brickw","gable","b4bcb9",2.9,3.,porch=0,front=(-.82,.56),flues=[[-4.,-1.,.7,1.,"2b2b2d"],[4.,-1.,.7,1.,"2b2b2d"]]),
    # White house, orange gable with green edges (pan:ea_ko12).
    -300282:_h("e4e0d4","brickw","gable","c3c7c4",3.,2.9,gable="b4623a",verge="4f8a5c",trim="f0ede4"),
    # Cream house under a claret roof, dark gable with a window (pan:ea_ko13).
    -300248:_h("d9ceb0","brickw","gableend","a8434a",2.9,4.2,gable="4a2f30",verge="5a3030",trim="eeeae0",porch=0),
    -300246:_h("c9c2ae","brickw","hip","547eaa"),
    # Red broken roof with a white gable (pan:ea_ko14).
    -301307:_h("a8523c","brickw","gambrel","b8434c",2.6,3.6,gable="e8e8e4",verge="e8e8e4",front=(-.9,.43),porch=0,flues=[]),
    # Cream siding, dark roof and a tall dark flue; silver roof on dark brick next to it (pan:ea_ko14).
    1434334097:_h("f0dcae","plaster","gableend","5b4a44",2.9,3.8,verge="3a302c",flues=[[-2.6,3.6,.8,2.2,"2b2a2c"]],porch=0),
    -300277:_h("8d7a68","brickw","gable","c9cdca",2.7,3.9,gable="4a3a36",verge="4a3a36"),
    -300278:_h("d8d2c4","brickw","gableend","b5564c",3.,3.8),
    # Teal roofs behind the dark green fence (pan:ea_ko16).
    -300312:_h("cfd4d0","siding_wall","hip","3f9a9c",3.,3.6),
    -300310:_h("b9a88c","brickw","hip","b2433c"),
    # White brick, plastic windows, grey roof along the street (pan:ea_ko17).
    -300313:_h("e2e1db","brickw","gable","8fa29e",3.1,3.4,trim="f4f4f2",verge="8fa29e",n=4,porch=0),
    -300326:_h("e3d6a4","plaster","hip","a9b4d2",2.8,2.7,trim="f0efe8"),
    -300327:_h("d9cfa8","plaster","gable","d4d3c8",2.8,2.8),
    # Teal boarding (pan:ea_ko18).
    -300322:_h("4f9a9c","siding_wall","hip","aab6b8",2.8,2.8,trim="dfe8e8"),
    -300323:_h("e4e5e4","siding_wall","gable","8d9a90",3.1,3.),
    # White brick with red corners, bright teal roof (pan:ea_ko19).
    -300318:_h("e3e0d8","brickw","gable","3fb0a8",2.9,4.,quoin="a8452f",verge="3fb0a8",trim="f0eee8",porch=0),
    # Board gable over a cream wall, brown house behind it (pan:ea_ko19).
    -301302:_h("d8cc9a","planks","gableend","6e6660",2.8,3.4,gable="5e574c",trim="3f6fa8",porch=0),
    -301301:_h("5c4438","planks","gableend","5c4438",3.6,3.6,gable="4a372e",porch=0),
    },
    {
    -301303:None,-300274:None,-300275:None,-300310:None,-300311:None,-300319:None,-300330:None,-300276:None,-300279:None,-301307:None,-301301:None,-301302:None,-300318:None,-300286:("26349a","1f2a72","sheet",1.7),-300282:("2f6a45","24503a","sheet",1.6),-300281:("2f8a70","24604f","sheet",1.6),
    -300248:("7a2a2c","5a2022","sheet",1.3),-300246:("1f3f9a","1a2f72","sheet",1.7),-300280:("3fa0a0","2a7272","sheet",1.6),
    -300277:("6e2a2e","4a2022","sheet",1.7),1434334097:("6e2a2e","4a2022","picket",.9),-300312:("1f5a50","1a4038","sheet",1.8),
    -300313:None,-300326:("bcbdb9","74787a","sheet",1.7),-300327:("2f3f9c","24307a","sheet",1.4),-300328:("8f949c","6f747c","sheet",1.9),
    -300322:("2f8f95","24686c","sheet",1.8),-300323:("1f4a40","1a3830","sheet",1.8),
    },
    face={-300326:("KB",6.2)},short=dict(KB=35.,KP=25.),asphalt=("KB",),wires=("KB","KP"),
    clear=[_way([(3234.45,362.81),(3205.87,306.96),(3168.93,242.05)]),_way([(3489.26,154.71),(3440.,112.)])],
    # Scrub at the corner of the side road (pan:ea_ko13), hedge behind the green railing (pan:ea_ko19), tree by the grey fence (pan:ea_ko17).
    plants=[(3207.4,311.9,HAZEL,1.4),(3205.2,312.5,HAZEL,1.55),(3202.6,313.4,LILAC,1.4),(3200.,314.6,HAZEL,1.45),(3197.4,315.9,HAZEL,1.35),(3194.8,317.2,HAZEL,1.25),
        (3575.3,73.7,HAZEL,1.5),(3577.2,71.6,HAZEL,1.65),(3579.,69.4,HAZEL,1.5),(3580.8,67.2,HAZEL,1.6),(3573.2,75.8,HAZEL,1.45),(3466.4,179.8,LINDEN,.55)],
    # Open verges and yards of the panoramas ea_ko13, 14, 16, 17.
    bald=[[(3206,284),(3252,262),(3292,240),(3298,256),(3262,274),(3212,300)],[(3402,205),(3428,184),(3440,193),(3405,212)],[(3406,216),(3422,209),(3426,217),(3410,223)]])
_kb = EAST.lines["KB"]
EAST.extra = [
    ([(3077.3,374.3),(3084.2,384.5),(3090.5,393.5)],"sheet",1.5,"2f8a8a","2a6a6a",1),                # ko11
    ([(3071.1,396.2),(3072.8,398.1)],"sheet",2.,"1f3f36","1a332c",1),([(3072.8,398.1),(3084.,411.)],"sheet",1.55,"8d8f8e","6f7170",1),
    ([(3208.7,316.6),(3207.2,313.4),(3203.,314.8),(3196.5,318.),(3190.5,321.2)],"sheet",1.3,"7a2a2c","5a2022",1),     # ko13
    ([(3246.,270.),(3256.,264.8),(3265.3,260.6)],"sheet",1.8,"e0412f","7f2820",1),                    # ko14
    (beside(_kb,[(3389.,219.),(3407.9,211.)],6.),"sheet",1.7,"8d8d8b","6a6a68",1),(beside(_kb,[(3411.,210.),(3418.,206.8)],6.),"sheet",1.8,"24504a","1a3a36",1),                                    # ko16
    (beside(_kb,[(3482.,161.),(3458.,181.5)],-3.4),"sheet",1.7,"bcbfbf","74787a",1),                  # ko17
    (beside(_kb,[(3575.,83.),(3602.,50.)],-3.7),"bars",1.25,"3fa865","2f8a50",1)]                   # ko19
# Block garage with a blue door (pan:ea_ko12), sheet garage of the car park (pan:ea_ko18).
EAST.boxes += [
    # Row of three garages over the broad street, white doors and blue flat roof (pan:ea_ko11).
    dict(rect=[3063.9,392.7,13.2,6.,-2.289],h=2.6,wall="a5674f",fabric="brickw",door="d9dcd8",top="3a4f9a",kind="flat",bays=3),
    dict(rect=[3138.6,346.6,7.,6.,2.657],h=2.7,wall="a9a59a",fabric="brickw",door="2a5a9c",top="6e6a62",kind="flat",bays=1),
    dict(rect=[3523.4,117.2,3.6,6.,-.707],h=2.4,wall="d2d4cf",fabric="steel_wall",door="c4c7c2",top="a9aca8",kind="flat",bays=1)]
# The shed at (3313,237) belongs to the quarter of Karl Marx street.
EAST.sheds = [q for q in EAST.sheds if math.hypot(q[0]-3312.6,q[1]-236.9)>1. and min((q[0]-b["rect"][0])**2+(q[1]-b["rect"][1])**2 for b in EAST.boxes)>49.]
PODGORYE = _make("podgorye",7217,dict(PO=Street([tuple(p) for p in _data["podgorye"]["line"]],3173)),short=dict(PO=36.),wires=("PO",),
    # Low long house under grey slate by the pipe (pan:po0).
    seen={-301308:_h("cfc6b0","plaster","gable","8f8c84",2.3,2.6,verge="6a645a",trim="8f8a7c",porch=0,flues=[])},fence={-301308:("8a8f8a","6f7470","mesh",1.2)},
    # Meadow west of the lower end, no plots up to the first houses.
    clear=[[(3612,-60),(3700,-75),(3738,-108),(3770,-96),(3700,-58),(3650,-32),(3616,-12)]])
# White garage under a board gable at the foot of the slope (pan:po0).
PODGORYE.boxes += [dict(rect=[3619.1,-19.8,4.8,6.,.24],h=2.3,wall="e4e1d8",fabric="plaster",door="242426",top="7d7468",kind="pediment",gable="9a6c40",bays=1,bold=1)]
# Yellow gas tube on black posts: over the lane, then along it past the long house (pan:po0).
PODGORYE.pipes += [["d8a824",[[3632.3,-17.2,.2],[3632.5,-17.,4.8],[3633.,-16.3,4.8],[3634.4,-9.6,4.8],[3634.9,-9.,4.8],[3635.,-8.8,2.6],[3620.5,-2.4,2.65]]]]
QUARTERS = [WEST,PROLETAR,EAST,PODGORYE]


def lanes(add):
    """Pale dusty asphalt of the panoramas and the sandy mouth of Krasnodonsky."""
    street,end = EAST.lines["KB"],float(EAST.lines["KB"].cum[-1])
    add(.248,street,.5,end,lambda s:(2.75+2.4*max(0.,1-s/9.)**2,)*2,.062,(4.,3.),skirt=.7)
    street = PODGORYE.lines["PO"]
    add(.248,street,-.5,96.,2.4,.05,(2.,34.),skirt=.7)
    street,end = WEST.lines["KD"],float(WEST.lines["KD"].cum[-1])
    add(.65,street,end-64.,end-3.,2.9,.045,(34.,4.),skirt=.7)


def paving(layers, x0, z0, pixel):
    sides = [Street(list(p),3169) for p in (((3280.36,445.9),(3234.45,362.81),(3205.87,306.96),(3168.93,242.05)),((3489.26,154.71),(3397.68,73.83)),((3364.18,230.82),(3331.18,191.93)),((3030.,300.),(3044.88,344.43),(3069.5,373.2),(3096.,410.)),((3616.74,-5.83),(3662.27,-32.51)),((3561.,92.),(3530.,60.)))]
    narrow(layers,EAST.lines["KB"],sides,x0,z0,pixel)


def lamps(rows):
    return moved(rows,PLAN,EAST.lines["KB"])


def verge(rows):
    """No planted roadside row by these lanes, the crowns are those of the overhead picture."""
    def near(p):
        q = [(p[0],p[2] if len(p)==6 else p[1])]
        return q[0][0]>2500. and any(v.keep(*q[0]) and v._to_lane(q)[0]<16. or v._to_lane(q)[0]<8. for v in QUARTERS)
    return [p for p in rows if not near(p)]


def revise(buildings):
    buildings[:] = [b for b in buildings if b["id"] not in DROP]
