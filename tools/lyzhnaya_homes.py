"""Lyzhnaya: corner houses of Sportivny Posyolok, the shop 2A, garages at the
western entry, fences, line posts and plants.

Yandex panoramas of 25 May 2025 (pan:av_s1060n0-n7, p0-p3, r16, av_s1183n14,
n16, r140, r144, av_s1168, n4, n9) show the houses 6, 15, 12, 10 and 11, the
shop, the fences and the poles. The garage rows, the drives and the size of the
boiler house follow the orthophoto. Doors of single garages, the walls of the
boiler house and rear walls of all houses are estimates.
s - metres from the bend by no. 1, d - offset, positive towards the houses.
The rows west of x = -1100 lie on the outer terrain grid.
"""
import copy
import math
import numpy as np
from scipy.spatial import cKDTree
import kamyshlinskaya
from private_street import Street

EDGE = kamyshlinskaya.EDGE
ROAD = Street([(-912.,-517.4),(-856.3,-462.),(-782.5,-393.),(-766.1,-378.6),(-691.2,-310.6),(-663.4,-273.1),(-645.8,-241.1),(-608.,-139.4)],1060)
FACE = math.atan2(.7,-.7)  # fronts looking north-west

MAROON,PINE,CREAM,BEIGE = "5c2a30","24463f","e6e1d2","c3b7a5"
ROAD.homes = {
    # Sportivny Posyolok 15: pale brick, brick-red surrounds, steep maroon hip.
    427836282: (127.6,20.6,12.,14.,5.5,"hip",5.2,BEIGE,"brickw","6e3038",dict(front=2,left=2,right=2,cross=[1.6,4.2,2.1],gable=BEIGE,verge="6e3038",surround="a5593d",stack="4a2c30")),
    # 12: white and dark brown, low gable, black frames, glazed corner.
    427836268: (157.4,22.6,14.,13.8,5.7,"d",1.9,"e9e7e0","plaster","4f3b36",dict(front=0,left=2,right=2,gable="e9e7e0",verge="3d2d29",modern=1,plain=1,stack="4a3530")),
    # 10: long side with one arched door, a triangular dormer and a tall flue.
    427836257: (193.2,19.4,12.4,12.4,3.5,"s",3.3,"c6beb0","brickw","56706d",dict(front=0,left=2,right=2,gable="c6beb0",verge="4b615e",blind=1,flues=[[1.7,1.2,1.05,1.75]],stack="54565a")),
    # 11: gable of beige brick with red patterned surrounds, teal roof.
    427836264: (222.8,21.6,10.2,13.,3.3,"d",5.7,"c0b6a4","brickw","1f8474",dict(front=1,wide=1,left=2,right=2,gable="c0b6a4",verge="1c5c50",surround="a4472f",plain=1,attic=1,stack="c0b6a4")),
}
ROAD.world = {
    # No. 6: apricot render, a ribbon of tall black panes on the upper floor.
    427836313: ([-859.7,-433.9,12.2,11.7,FACE],5.4,"hip",1.9,"dba277","plaster","7a4438",dict(front=0,left=2,right=0,verge="4a302b",panorama=1,stack="5c3a34")),
    # Shop in the yard of no. 2: grey siding under a red band.
    427836245: ([-939.65,-482.52,24.53,23.9,FACE],4.1,"hip",.5,"8d9195","siding_wall","6a6f74",dict(front=0,shop=1,verge="cf2b24")),
}
BOILER = 254907434
ROAD.extra = [
    # Side wing of 11 with its ridge along the street.
    (230.2,20.4,5.2,7.4,3.1,"s",3.5,"c0b6a4","brickw","1f8474",dict(front=1,left=1,right=0,back=1,gable="c0b6a4",verge="1c5c50",surround="a4472f",stack="c0b6a4")),
]
# s0, s1, d0, d1, kind, height, colour, post colour, section
ROAD.fences = [
    (84.6,100.6,12.6,12.6,"sheet",2.,"5a3830","33302e",2.6),
    (121.6,133.4,9.6,9.6,"sheet",2.,MAROON,"33302e",2.6),(133.4,140.6,9.6,9.6,"sheet",2.,MAROON,"33302e",2.6),
    (152.6,154.2,9.6,9.6,"block",1.9,CREAM,"8a7868",2.8),(157.8,163.6,9.6,9.6,"block",1.9,CREAM,"8a7868",2.8),(165.,171.4,9.6,9.6,"block",1.9,CREAM,"8a7868",2.8),
    (186.6,204.6,10.6,10.6,"sheet",1.9,PINE,"a8523a",3.4),
    (212.,228.6,11.2,11.2,"mesh",1.8,"1f5048","e0e0da",2.6),(245.2,286.4,11.8,11.8,"mesh",1.9,"1f4b42","d8d8d2",2.6),
    # Old concrete panels round the plot at the corner of Nikishina.
    (288.,307.,8.2,8.2,"panel",1.9,"b5aa96","a79c88",2.4),
]
ROAD.sides = [
    (84.6,12.6,40.,"sheet",2.,"5a3830","33302e",2.6),(108.4,12.6,33.,"sheet",2.,MAROON,"33302e",2.6),(140.6,9.6,36.,"sheet",2.,MAROON,"33302e",2.6),
    (152.6,9.6,34.,"block",1.9,CREAM,"8a7868",2.8),(171.4,9.6,36.,"block",1.9,CREAM,"8a7868",2.8),
    (186.6,10.6,38.,"sheet",1.9,PINE,"a8523a",3.4),(212.,11.2,38.,"mesh",1.8,"1f5048","e0e0da",2.6),
    (286.4,11.8,24.,"mesh",1.9,"1f4b42","d8d8d2",2.6),
]
ROAD.gates = [
    (104.4,12.6,6.8,2.,"5a3830","33302e","flat"),
    (156.,9.6,3.5,1.8,"3a302c","8a7868","bars"),(164.3,9.6,1.3,1.8,"b9ad84","8a7868","bars"),
    (208.2,10.6,5.2,1.9,PINE,"a8523a","flat"),
    (229.4,11.2,1.4,1.8,"1f5048","e0e0da","flat"),(232.8,11.2,5.,1.9,"1f5048","e0e0da","arch"),
]
# s, d of the front, width, depth, height, wall, fabric, door, roof, kind, bays
ROAD.garages = [
    (115.,15.4,8.6,8.6,2.7,BEIGE,"brickw","3c2529","b3a29a","hip",1),
    (207.4,14.4,6.6,13.4,2.7,"c6beb0","brickw",PINE,"2f7d6e","hip",1),
    (240.4,11.6,9.2,8.,2.7,"c0b6a4","brickw","1f4238","1f8474","hip",2),
]
ROAD.awnings = [(200.4,20.4,5.6,6.4,2.5,"3a7d5c")]
ROAD.drives = [
    (104.4,12.8,3.2,"stone"),(115.,15.4,2.8,"dirt"),(147.,18.,2.,"dirt"),(156.,9.6,1.7,"dirt"),(164.3,9.6,.8,"dirt"),
    (208.,14.4,2.1,"dirt"),(233.,11.,2.2,"paved"),(240.4,11.6,4.8,"paved"),
]
ROAD.clear_lines = [[(-782.5,-393.),(-835.9,-337.8)],[(-856.3,-462.),(-889.5,-410.1)]]
ROAD.orchard = [(86.,107.,30.,40.),(110.,140.,28.,36.),(153.,171.,28.,36.),(187.,211.,27.,38.),(213.,245.,29.,38.)]
# Open lawns of the panoramas: s0, s1, d0, d1.
ROAD.verge_width = 3.6  # oaks and maples stand right at the edge of the lane
ROAD.bare = [(-874.,-860.,-441.5,-431.)]  # nothing shows above the fence of no. 6
ROAD.clear_areas = [(76.,250.,3.,11.5)]
ROAD.plants = [
    # Young pines at the brown fence, barberry and saplings along the verge.
    (83.2,16.6,1,.32),(83.2,20.,1,.22),(82.8,30.,1,.2),(86.,10.8,1,.2),
    (128.,7.6,7,.42),(131.,7.8,9,.3),(125.,7.2,6,.66),(138.4,7.4,7,.6),(136.,8.2,9,.34),
    (169.6,8.,2,.13),(171.8,7.6,2,.1),(166.8,8.2,9,.42),(160.4,8.2,2,.1),(159.,7.4,2,.14),(158.6,8.4,9,.36),(153.4,8.,9,.6),(151.4,7.6,6,.6),
    (169.,13.6,6,1.25),(166.4,15.4,6,1.2),(168.6,18.6,3,.62),(161.6,12.,6,.72),(170.,23.,6,1.1),
    (222.2,9.6,7,.85),(220.6,9.4,9,.95),(218.6,9.8,7,1.),(225.4,13.,7,.75),(214.4,8.,9,.7),
    (247.,8.4,3,.4),(253.,8.2,4,.5),(259.4,7.8,4,.52),(264.8,8.6,9,.3),(268.,8.2,4,.46),
    # Birches and limes behind the concrete panels.
    (289.6,10.6,0,.8),(293.4,11.4,0,.9),(297.4,10.4,3,.8),(302.,11.6,0,.85),(306.6,10.2,4,.8),(310.6,9.4,4,.7),
]
# Footpath through the edge of the wood, from the map.
WALK = [(-560.,-37.7),(-568.3,-55.6),(-591.6,-125.6),(-630.1,-232.1),(-638.2,-249.2),(-646.1,-262.5),(-657.4,-278.7),(-689.6,-319.2),(-700.3,-335.1),(-812.2,-432.7),(-903.8,-522.3)]
# Its stretch under the trees is bare earth in the panoramas p3 and s1060.
PATH = [(-646.1,-262.5),(-657.4,-278.7),(-689.6,-319.2),(-700.3,-335.1),(-760.,-387.4)]
# Open lawn east of the ice palace in the panorama of 25 May 2025.
LAWN = (-609.,-582.,-112.,-34.)


# Tall belt behind the rear fences of nos. 6 and 10-15, from the orthophoto.
BELT = [(-900.,-343.7),(-867.5,-340.),(-827.5,-341.2),(-795.,-342.5),(-775.,-336.2),(-752.5,-328.7),(-722.,-321.),
        (-717.,-310.),(-735.,-309.),(-770.,-315.),(-800.,-320.),(-830.,-323.7),(-860.,-325.),(-900.,-330.)]


def _inside(p, ring):
    odd = False
    for (ax,az),(bx,bz) in zip(ring,ring[1:]+ring[:1]):
        if (az>p[1])!=(bz>p[1]) and p[0]<(bx-ax)*(p[1]-az)/(bz-az)+ax:
            odd = not odd
    return odd


def _belt():
    """Birches, limes and maples in a close stand, 14-19 m tall."""
    rng = np.random.default_rng(10608)
    out = []
    for _ in range(12000):
        p = (rng.uniform(-900.,-717.),rng.uniform(-344.,-309.))
        if not _inside(p,BELT) or any(math.dist(p,q[:2])<4.3 for q in out):
            continue
        kind = int(rng.choice([0,3,4],p=[.55,.28,.17]))
        out.append((*p,kind,round({0:1.12,3:1.25,4:1.25}[kind]*rng.uniform(.88,1.14),2)))
    return out


def _path_side(p):
    """Distance beyond the footpath, seen from the road. Negative before it."""
    best = min(((_seg(p,a,b)) for a,b in zip(WALK,WALK[1:])),key=lambda v:v[0])
    return best[0]*best[1]


def _seg(p, a, b):
    v = (b[0]-a[0],b[1]-a[1])
    t = min(1.,max(0.,((p[0]-a[0])*v[0]+(p[1]-a[1])*v[1])/(v[0]**2+v[1]**2)))
    q = (a[0]+v[0]*t,a[1]+v[1]*t)
    side = v[0]*(p[1]-a[1])-v[1]*(p[0]-a[0])
    # The wood lies to the north-east, x grows and z falls.
    return math.dist(p,q),1. if side>0 else -1.


def _undergrowth():
    """Hazel, maple and rowan of the shaded stretch, between road and wood."""
    rng = np.random.default_rng(10602)
    walk = cKDTree(np.array([(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t) for a,b in zip(WALK,WALK[1:]) for t in np.linspace(0,1,120)]))
    axis = cKDTree(np.array([ROAD.at(s,0) for s in np.arange(270.,ROAD.cum[-1],1.)]))
    from near import Near
    out,stand = [],Near(2.05)
    for _ in range(60000):
        if len(out)>=1060:
            break
        s,d = rng.uniform(286.,488.),-rng.uniform(5.2,27.) if rng.random()<.72 else rng.uniform(5.2,12.)
        if len(out)>=190:
            # The edge of the wood behind the path, along the whole street.
            s,d = rng.uniform(70. if rng.random()<.4 else 286.,488.),-rng.uniform(15.,33.)
        if len(out)>=760:
            # A closed low front behind the trodden path, which stays in sight of the lane.
            s,d = rng.uniform(286.,488.),-rng.uniform(4.3,18.)
        if d>0 and not 312.<s<352.:
            continue
        p = ROAD.at(s,d)
        if d<-14. and s<286. and _path_side(p)<2.4:
            continue
        if walk.query(p)[0]<(1.7 if len(out)>=760 else 2.5) or axis.query(p)[0]<(4.3 if len(out)>=760 else 5.) or stand.near(p,1.5 if len(out)>=760 else 2.05):
            continue
        if len(out)>=760 and not 1.2<axis.query(p)[0]-axis.query(walk.data[walk.query(p)[1]])[0]<6.5:
            continue
        kind = int(rng.choice([9,4,3,5,7],p=[.52,.18,.12,.12,.06]))
        out.append((*p,kind,round({9:1.05,4:.27,3:.25,5:.6,7:.9}[kind]*rng.uniform(.75,1.3),2)))
        stand.add(p)
    return out


# Blocks of Lyzhnaya 1, 3, 4 and 5: centre, axis, front, doors from photo_murzina.
_BLOCKS = [
    ((-1017.91,-469.71),-.79559,3.291,(-50.,53.),(-56.22,-47.18,-22.19,-10.78,10.61,20.72,43.37,51.58),1.),
    ((-978.94,-391.74),2.27359,7.43,(-31.,31.),(-24.1,-7.6,7.9,24.3),.34),
]


def _under_windows():
    """Overgrown strips under the ground-floor windows."""
    rng = np.random.default_rng(10603)
    out = []
    for (x,z),a,front,(u0,u1),doors,share in _BLOCKS:
        u = u0+1.
        while u<u1-1.:
            if min(abs(u-v) for v in doors)>2.9 and rng.random()<share:
                v = front+rng.uniform(1.7,3.4)
                kind = int(rng.choice([7,9,9,6]))
                out.append((round(x+u*math.cos(a)-v*math.sin(a),2),round(z+u*math.sin(a)+v*math.cos(a),2),kind,round({7:.62,9:.75,6:.5}[kind]*rng.uniform(.75,1.35),2)))
            u += rng.uniform(1.7,2.5)
    return out


_BUSH = _undergrowth()
ROAD.plants_world = _BUSH+_belt()+_under_windows()+[
    # Pale willows round the gravel lot of no. 2, trees by nos. 4 and 2A.
    (-875.,-458.,6,1.1),(-879.6,-460.4,6,1.2),(-885.6,-464.,6,1.1),(-891.4,-469.4,6,1.05),(-897.4,-475.2,9,1.2),
    (-976.,-364.4,4,.45),(-971.4,-366.6,4,.42),(-962.6,-374.,3,.4),(-928.2,-462.,2,.62),(-925.4,-459.,2,.5),
]

# Garage rows: ends of the centre line in world metres, depth, one or two
# rows back to back, side of the doors (+1 right of the direction), height.
ROWS = [
    ((-1148.,-398.),(-1104.,-396.5),12.,2,1,2.5),((-1101.,-395.5),(-1082.,-388.5),6.4,1,-1,2.5),
    ((-1157.5,-390.),(-1185.5,-348.),10.8,2,1,2.6),((-1150.5,-372.5),(-1174.5,-334.),6.2,1,1,2.45),
    ((-1203.,-330.),(-1225.,-299.),10.6,2,1,2.6),((-1180.5,-326.),(-1205.,-287.),6.2,1,1,2.45),
    ((-1221.,-290.),(-1205.5,-255.5),10.8,2,1,2.5),
    ((-1040.,-352.),(-1038.,-286.),6.,1,1,2.45),((-1038.5,-280.),(-1039.,-235.),6.,1,1,2.45),
    ((-1049.5,-346.5),(-1062.5,-322.),6.,1,-1,2.45),
    ((-1187.6,-208.1),(-1157.,-194.5),6.2,1,-1,2.45),((-1154.,-196.),(-1131.,-229.),6.2,1,-1,2.45),
    ((-1117.,-206.),(-1088.,-194.5),6.2,1,-1,2.45),((-1085.5,-197.),(-1059.,-228.5),6.2,1,-1,2.45),
]
# The two-storey workshop with the board, next to the panorama point.
WORKSHOP = [-1197.6,-336.9,14.4,10.2,math.atan2(.87,-.49)]
LANES = [
    [(-1149.5,-385.),(-1165.,-379.),(-1193.,-335.),(-1213.,-300.),(-1205.,-270.),(-1190.,-263.)],
    [(-1149.5,-385.),(-1125.,-385.),(-1104.,-387.)],[(-1046.,-352.),(-1045.,-290.),(-1046.,-235.),(-1052.,-222.)],
    [(-1200.,-207.),(-1158.,-187.)],[(-1147.,-190.),(-1125.,-226.)],[(-1118.,-199.),(-1086.,-187.),(-1052.,-222.)],
    [(-1149.5,-385.),(-1152.,-398.),(-1155.,-405.)],[(-1190.,-263.),(-1183.,-225.),(-1196.,-206.)],
]


def rows():
    """Rectangles of the garage rows: x, z, width, depth, angle, bays, height."""
    out = []
    for a,b,depth,n,side,h in ROWS:
        a,b = np.array(a),np.array(b)
        length = float(np.linalg.norm(b-a))
        u = (b-a)/length
        right = np.array([-u[1],u[0]])*side
        count = max(1,round(length/14.))
        for i in range(count):
            c = a+u*length*(i+.5)/count
            for k in range(n):
                n_ = right*(1 if k==0 else -1)
                p = c+n_*depth*(.25 if n==2 else 0.)
                # Local z looks at the doors: (-sin a, cos a).
                out.append([round(float(p[0]),2),round(float(p[1]),2),round(length/count,2),round(depth/n,2),
                            round(math.atan2(-n_[0],n_[1]),4),max(1,round(length/count/3.55)),h])
    return out


def _corners(rect, grow=0.):
    x,z,w,d,a = rect[:5]
    c,s = math.cos(a),math.sin(a)
    return [(x+u*(w*.5+grow)*c-v*(d*.5+grow)*s,z+u*(w*.5+grow)*s+v*(d*.5+grow)*c) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]


def shapes():
    """New outlines on the map of the centre, garages included."""
    return [_corners(r) for r in [r for r,_ in ROAD.outlines().values()]+rows() if r[0]>EDGE+8.]


def outer_shapes():
    return [_corners(r) for r in rows()+[WORKSHOP] if r[0]<EDGE+8.]


def revise(bl):
    """The centre list gets the houses, the outer list the boiler house. The
    seeded planting keeps reading the former outlines."""
    here = {b["id"] for b in bl}
    if BOILER in here:
        b = next(b for b in bl if b["id"]==BOILER)
        b["kam"] = dict(boiler=1,wall="b9b0a1",top="55524e",eaves=11.4,roof="flat")
        return
    for b in bl:
        if b["id"] in ROAD.homes or b["id"] in ROAD.world:
            kamyshlinskaya._former[b["id"]] = copy.deepcopy(b)
    ROAD.revise(bl)
    for b in bl:
        if b["id"] in ROAD.homes or b["id"] in ROAD.world:
            b["kam"] = b.pop("row")
            b["survey"]["boundary"] = "none"


def furniture():
    out = ROAD.furniture()
    for item in out["extra"]:
        item["kam"] = item.pop("row")
    out["rows"] = rows()
    out["workshop"] = WORKSHOP
    post = lambda s,d,h=7.6,foot=(0,0): [*ROAD.at(s,d),h,*foot]
    out["poles"] = [post(124.,6.6),post(145.,7.2),post(172.8,6.6),post(200.6,6.),[*post(223.6,6.4,7.8,(-1.25,-1.3)),1],post(250.,6.6),post(277.,6.2)]
    out["wires"] = [[p[0],p[1],p[2]-.08] for p in out["poles"]]
    out["signs"] = [[*ROAD.at(70.6,6.4),math.radians(140.)]]
    out["path"] = [list(p) for p in PATH]
    out["tufts"] = ROAD.tufts()
    # Light road, dark cars: bodies and finishes after the panoramas n3 and p2.
    out["cars"] = [[-941.3,-503.5,.707,-.707,1,0],[-946.4,-501.8,.707,-.707,0,5],[-952.5,-490.6,-.707,.707,3,10],
                   [-955.2,-496.2,.707,-.707,4,2],[-958.8,-489.4,-.707,.707,0,4],
                   [-868.2,-463.9,-.5,.86,0,2],[-872.4,-466.4,-.5,.86,3,0],[-877.6,-469.6,.5,-.86,4,4],[-883.,-473.2,-.5,.86,1,13]]
    # Verge by the lot of no. 2 and the strips under the windows of no. 1.
    rng = np.random.default_rng(10604)
    for x,z,*_ in ROAD.plants_world[-10:-5]:
        out["tufts"] += [round(float(v),2) for _ in range(14) for v in (x+rng.uniform(-3.,3.),z+rng.uniform(-3.,3.))]
    for x,z,*_ in _under_windows():
        out["tufts"] += [round(float(v),2) for _ in range(5) for v in (x+rng.uniform(-1.3,1.3),z+rng.uniform(-1.3,1.3))]
    return out


def trees(tr, ht, way, bm, x0, z0):
    """Trees on the lawn of the ice palace and in the garages go to the wood."""
    tr = tr.copy()
    rng = np.random.default_rng(10605)
    x,z = tr[:,0],tr[:,2]
    taken = cKDTree(tr[:,[0,2]])
    out = (x>LAWN[0])&(x<LAWN[1])&(z>LAWN[2])&(z<LAWN[3])
    for q in [_corners(r,1.6) for r in rows() if r[0]>EDGE-4.]:
        out |= _within(tr[:,[0,2]],q)
    for i in np.flatnonzero(out):
        for _ in range(4000):
            p = ROAD.at(rng.uniform(120.,470.),-rng.uniform(16.,60.))
            j,k = int(p[1]-z0),int(p[0]-x0)
            if way[j-1:j+2,k-1:k+2].max()<.1 and bm[j-2:j+3,k-2:k+3].max()<.1 and taken.query(p)[0]>2.6:
                tr[i,0],tr[i,2],tr[i,1] = *p,float(np.ravel(ht(*p))[0])-.12
                break
    # The undergrowth fills gaps between the trunks, no tree gives way to it.
    keep = ROAD.plants_world
    stand = cKDTree(tr[:,[0,2]])
    bush = set(_BUSH)
    ROAD.plants_world = [p for p in keep if p not in bush]
    low = [p for p in _BUSH if stand.query(p[:2])[0]>1.5]
    try:
        tr = ROAD.trees(tr,ht,way,bm,x0,z0)
        way_free = lambda x,z:way[int(z-z0),int(x-x0)]<.12 and bm[int(z-z0),int(x-x0)]<.1
        low = [(x,float(ht(x,z))-.1,z,k,size,(x*7.1+z)%6.283) for x,z,k,size in low if way_free(x,z)]
        print("Lyzhnaya undergrowth:",len(low),flush=True)
        return np.vstack((tr,np.array(low))).astype("<f4")
    finally:
        ROAD.plants_world = keep


def _within(points, quad):
    keep = np.ones(len(points),bool)
    for a,b in zip(quad,quad[1:]+quad[:1]):
        keep &= (b[0]-a[0])*(points[:,1]-a[1])-(b[1]-a[1])*(points[:,0]-a[0])>=0
    return keep


def outer_trees(tr, sample):
    """Same rows. Those in a garage or on its lane move to the wood opposite."""
    rng = np.random.default_rng(10606)
    q = tr[:,[0,2]]
    out = np.zeros(len(tr),bool)
    for r in outer_shapes():
        c = np.mean(r,0)
        near = np.flatnonzero(np.hypot(*(q-c).T)<16.)
        out[near] |= _within(q[near],[tuple(c+(np.array(p)-c)*1.25) for p in r])
    lane = cKDTree(np.array([(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t) for l in LANES for a,b in zip(l,l[1:]) for t in np.linspace(0,1,40)]))
    near = np.flatnonzero((q[:,0]>-1240)&(q[:,0]<-1095)&(q[:,1]>-420)&(q[:,1]<-180))
    out[near] |= lane.query(q[near])[0]<3.2
    count = 0
    for i in np.flatnonzero(out):
        u,v = rng.uniform(-1230.,-1150.),rng.uniform(-520.,-440.)
        tr[i,0],tr[i,2],tr[i,1] = u,v,float(sample(np.array([u]),np.array([v]))[0])-.12
        count += 1
    print("Lyzhnaya garages:",count,"outer trees moved",flush=True)
    return tr


def verge(rows_, clear):
    """Regular roadside trees missing from the pictures: before the houses and
    on the lawn of the ice palace. Same rows, moved to the edge of the wood."""
    axis = np.array([ROAD.at(s,0) for s in np.arange(0.,ROAD.cum[-1],1.)])
    rng = np.random.default_rng(10607)
    out = []
    for row in rows_:
        x,z = row[0],row[2]
        k = int(np.hypot(*(axis-(x,z)).T).argmin())
        p,u = ROAD.frame(float(k))
        d = u[0]*(z-p[1])-u[1]*(x-p[0])
        front = 62<k<288 and 0<d<16.
        lawn = LAWN[0]-3<x<LAWN[1]+3 and LAWN[2]<z<LAWN[3]
        if not front and not lawn:
            out.append(row)
            continue
        for _ in range(4000):
            q = ROAD.at(rng.uniform(80.,470.),-rng.uniform(13.,55.))
            if clear(complex(*q)):
                out.append((q[0],q[1],*row[3:]))
                break
        else:
            raise ValueError(("no place in the wood",x,z))
    return out


def _trodden(paved, stone, dirt, x0, z0, line):
    """Narrow pale path: dry soil with grit instead of dark loam. A weak trace of
    the road mask, below the threshold of asphalt, gives its sandy verge."""
    p = np.array(line)
    dots = cKDTree(np.array([a+(b-a)*t for a,b in zip(p,p[1:]) for t in np.linspace(0,1,160)]))
    lo,hi = p.min(0)-6,p.max(0)+6
    cut = np.s_[int(lo[1]-z0):int(hi[1]-z0),int(lo[0]-x0):int(hi[0]-x0)]
    zz,xx = np.mgrid[cut]
    q = np.stack((xx+x0+.5,zz+z0+.5),-1)
    away = dots.query(q)[0]
    old = np.clip(4.2-away,0,1)
    k = np.clip(1.15-away+.25*ROAD._grain(q[...,0],q[...,1]),0,1)
    stone[cut] *= 1-old
    paved[cut] = paved[cut]*(1-old)+.36*k
    dirt[cut] = dirt[cut]*(1-old)+.42*k


def surfaces(paved, stone, dirt, x0, z0):
    ROAD.surfaces(paved,stone,dirt,x0,z0)
    for line in LANES:
        inner = [p for p in line if p[0]>EDGE+6.]
        if len(inner)>1:
            ROAD._lane(paved,stone,dirt,x0,z0,inner,2.4,"ground")
    # Trodden earth path under the trees, no tiles in the panoramas p3 and s1060.
    _trodden(paved,stone,dirt,x0,z0,PATH)
    # Gravel lot between the road and the gardens of no. 2.
    ROAD._lane(paved,stone,dirt,x0,z0,[(-867.,-463.5),(-884.,-473.5),(-899.,-486.),(-917.,-501.)],4.9,"ground")


def outer_walks(trail, mask):
    """Dirt lanes between the garage rows on the 2 m grid."""
    np.maximum(trail,(mask(lines=[(l,5.) for l in LANES])*.8).astype(trail.dtype),out=trail)


def edge_free(x, z):
    """No bench stands on the edge of the wood in the panoramas."""
    return not any(_seg((x,z),a,b)[0]<6. for a,b in zip(WALK,WALK[1:]))


def path_lamp(q):
    """Park lamps absent from the panoramas at (-701, -320) and (-681, -297)."""
    return q[3]==0 and math.dist(q[:2],(-693.,-310.))<62. and not edge_free(*q[:2])


def wild(urban, x0, z0):
    """Shaded turf and herbs along the wood instead of a mown park lawn."""
    for s in np.arange(288.,486.,8.):
        for d in (-9.,-19.,-29.):
            x,z = ROAD.at(s,d)
            i,j,r = int(x-x0),int(z-z0),9
            zz,xx = np.mgrid[max(j-r,0):j+r,max(i-r,0):i+r]
            k = np.clip((np.hypot(xx+x0-x,zz+z0-z)-5.)/4.,.35,1)
            cut = np.s_[max(j-r,0):j+r,max(i-r,0):i+r]
            urban[cut] = np.minimum(urban[cut],k)
    # Under the trees of the edge neither meadow flowers nor ferns in rosettes.
    for s in np.arange(60.,492.,3.):
        for d in np.arange(-36.,-6.,3.):
            x,z = ROAD.at(s,d)
            i,j = int(x-x0),int(z-z0)
            if 4<i<urban.shape[1]-4 and 4<j<urban.shape[0]-4:
                cut = np.s_[j-3:j+4,i-3:i+4]
                urban[cut] = np.maximum(urban[cut],.5)


def post_instead(x, z):
    """A lamp of the regular row next to one of the wooden line posts."""
    return any(math.dist((x,z),p[:2])<5. for p in furniture_posts())


_posts = None


def furniture_posts():
    global _posts
    if _posts is None:
        _posts = [ROAD.at(s,d) for s,d in ((124.,6.6),(145.,7.2),(172.8,6.6),(200.6,6.),(223.6,6.4),(250.,6.6),(277.,6.2))]
    return _posts
