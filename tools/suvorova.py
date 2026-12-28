"""Suvorova street between Koshevogo and Sadrieva: houses 1, 2, 4, 6 and 8.

Yandex panoramas of 26 May 2025 (pan:av_s1185, n0-n5, p1) give the walls, the
loggias, the fence of no. 8 and the planting. Entrances and numbers come from
the address cards, the green belts from the orthophoto. The yard sides of the
houses are not visible anywhere and stay an estimate. The private rows west of
Narodnaya Stroyka follow the panorama of 9 January 2025 (pan:av_s1185p0) and
the roofs of the orthophoto.
"""
import copy
import math
import numpy as np
import kamyshlinskaya
from private_street import Street

NUMBERS = {28998579:'8',28998184:'1А'}
FENCE_TOP = 1.55
# Outline of the green belts: x0, x1, z0, z1, spacing, kinds, sizes, share of shrubs.
BELTS = [
    (-904.,-746.,1062.5,1076.6,2.7,(3,3,4),(.42,.74),.5),   # thicket before no. 1A
    (-860.5,-831.,1096.,1163.,4.2,(4,3,0),(.6,.95),.16),       # behind no. 4
    (-860.5,-843.,1163.,1186.4,3.6,(3,3,4),(.9,1.2),.4),     # its light clump at the road
    (-917.,-896.,1214.,1266.,5.2,(4,3,0),(.6,1.),.1),          # west of no. 8
    (-812.,-800.,1212.,1252.,4.8,(4,3),(.55,.85),.15),         # east of no. 8
]
# x, z, kind, size.
SINGLE = [
    (-871.,1211.4,0,.95),(-876.8,1211.6,0,.98),(-874.2,1210.,0,.9),(-868.8,1210.2,0,1.),(-864.6,1209.8,0,1.06),(-860.6,1210.2,0,.96),(-856.2,1210.4,0,1.02),(-853.8,1211.8,0,.94),(-851.4,1210.2,0,1.),
    (-866.6,1212.6,0,1.05),(-862.8,1211.2,0,.92),(-858.6,1212.4,0,1.),(-846.6,1211.6,0,.98),(-832.8,1213.2,0,1.04),
    (-889.6,1211.4,6,1.05),(-885.,1212.6,6,1.15),(-880.6,1211.2,6,1.),(-876.,1212.4,6,1.1),(-873.4,1216.,6,1.05),(-868.6,1217.2,6,1.1),
    (-864.,1216.4,6,1.),(-859.4,1217.4,6,1.1),(-855.,1215.4,5,.72),(-845.,1216.6,6,1.),(-828.6,1214.,3,.7),(-819.6,1212.4,0,1.12),
    # Low front of the thicket.
    (-838.6,1077.4,9,1.),(-835.6,1077.8,9,.8),(-832.4,1077.2,9,1.05),(-829.2,1077.8,9,.9),(-826.2,1077.2,9,1.1),(-823.2,1077.8,9,.85),(-820.2,1077.3,9,1.),(-817.,1077.7,9,.9),
    # Young stems before the block-built shed.
    (-1186.4,1203.4,9,1.2),(-1184.2,1203.6,5,.36),
    (-922.6,1143.4,5,1.05),(-922.4,1129.6,6,.95),(-922.5,1126.4,9,.6),(-922.4,1150.,4,.42),(-922.6,1116.5,5,.95),
    (-866.,1181.6,4,.72),(-861.,1183.,9,1.1),(-857.6,1183.4,9,1.),(-854.4,1182.6,4,.62),
    # Low growth under the windows of no. 1.
    (-812.4,1178.2,9,.52),(-809.,1177.8,9,.6),(-805.6,1178.,7,.5),(-802.2,1177.7,9,.56),(-798.8,1178.1,9,.5),
    (-787.2,1177.9,9,.6),(-783.8,1177.8,9,.68),(-780.6,1178.2,9,.62),(-777.2,1177.8,7,.55),
]
# Open lawns of the panoramas, trees of the former planting go to the belts.
OPEN = [(-828.,-760.,1085.5,1094.8),(-825.,-758.,1175.5,1188.),(-852.,-797.,1191.,1207.5),(-880.,-863.,1182.,1206.),(-1231.,-1167.,1199.5,1212.)]


# West of Narodnaya Stroyka: x, z, width, depth, axis; eaves, roof, rise, wall.
ROAD = Street([(-1238.,1207.),(-1166.,1205.),(-1086.,1200.)],1185)
BLOCK = "b5ab9c"
ROAD.world = {
    31135192: ([-1178.,1190.6,16.4,16.,math.pi/2],2.9,"mansard",5.6,BLOCK,"brickw","8d9a9d",dict(front=2,left=2,right=2,gable=BLOCK,verge="565b5d",stack="8d9a9d")),
    31135191: ([-1180.6,1217.2,12.4,11.,math.pi],2.8,"mansard",4.9,"c9bea6","brickw","2c5a55",dict(front=2,left=1,right=1,gable="c9bea6",verge="d9d8d2",stack="8b8172")),
    31135193: ([-1152.,1192.6,15.2,14.4,0.],3.1,"d",4.1,"9c4b38","brickw","2a3f9a",dict(front=3,left=3,right=3,gable="9c4b38",verge="d9dadb",stack="6b3a30")),
}
# Shed of large blocks, its long side on the lane, tin flue.
SHED = dict(rect=[-1191.4,1198.8,6.2,8.2,0.],kam=dict(eaves=3.1,roof="s",rise=1.,wall="b3a797",fabric="brickw",top="8d9a9d",front=0,left=0,right=0,back=0,
            gable="b3a797",verge="4a4642",plain=1,flues=[[-1.2,.6,1.1,1.15]],stack="a9b0b1"))
KIOSK = [-840.2,1167.4,6.4,3.6,0.]


# Right side of the drive of no. 1: the kerb turns from the road into the yard.
BEND = [(-816.4,1186.3)]+[(round(-817.2-5.2*math.sin(a),2),round(1181.1+5.2*math.cos(a),2)) for a in np.linspace(0,math.pi/2,9)]
MOUTH = BEND+[(-826.2,1181.),(-827.6,1184.),(-831.,1186.6),(-816.4,1186.6)]


def shapes():
    return [kamyshlinskaya._shape(r) for r in [r for r,_ in ROAD.outlines().values()]+[SHED["rect"],[-1194.6,1215.4,5.6,11.,math.pi],KIOSK]]


def furniture():
    mesh = dict(kind="wire",h=FENCE_TOP,c="4a4540",post="352f2b",gap=3.)
    grey = dict(kind="sheet",h=1.9,c="8b9193",post="33363a",gap=2.6)
    green = dict(kind="sheet",h=2.,c="1f5a47",post="33363a",gap=2.6)
    side = [[-893.,1262.],[-893.,1220.6]]
    line = [[-893.,1212.4],[-893.,1208.],[-843.2,1208.]]
    rest = [[-835.8,1208.5],[-818.4,1209.4],[-817.4,1262.]]
    rng = np.random.default_rng(11850)
    tufts = []
    def area(x0,x1,z0,z1,step):
        for _ in range(int((x1-x0)*(z1-z0)/step**2)):
            x,z = round(rng.uniform(x0,x1),2),round(rng.uniform(z0,z1),2)
            # The drive to the gate of no. 8 stays bare.
            if not (-843.6<x<-834.4 and z>1190.):
                tufts.extend((x,z))
    area(-905.,-746.,1078.6,1080.4,.72)
    area(-846.,-812.,1193.4,1205.6,.92)
    area(-890.,-854.,1193.4,1207.2,.92)
    area(-878.,-865.4,1182.8,1186.4,.62)
    area(-921.4,-919.6,1092.,1178.,.7)
    return dict(
        fences=[dict(p=side,**mesh),dict(p=line,**mesh),dict(p=rest,**mesh),
                dict(p=[[-1227.,1202.8],[-1210.,1202.9],[-1194.7,1202.8]],**grey),dict(p=[[-1188.1,1202.3],[-1168.6,1201.7]],**grey),
                dict(p=[[-1156.6,1200.9],[-1146.,1200.4]],**grey),dict(p=[[-1139.,1200.],[-1128.,1199.2]],**grey),
                dict(p=[[-1180.6,1209.8],[-1174.4,1209.6]],**green),dict(p=[[-1191.6,1210.6],[-1186.6,1210.5]],**green),
                dict(p=[[-1224.,1211.],[-1219.4,1210.9]],**green),dict(p=[[-1211.6,1210.8],[-1197.6,1210.6]],**green)],
        # Blue gate, the wicket next to it stands open.
        gates=[dict(x=-838.6,z=1208.3,a=math.pi,w=5.2,h=1.6,c="2f6ea6",post="2f5f8c",kind="flat"),
               dict(x=-1183.5,z=1209.8,a=math.pi,w=5.2,h=2.,c="1f5a47",post="c9bea6",kind="flat")],
        extra=[SHED],
        garages=[dict(rect=[-1194.6,1215.4,5.6,11.,math.pi],h=3.,wall="1f5a47",fabric="steel_wall",door="1f4d3e",top="6b5a48",kind="shed",bays=1)],
        # The first post stands just behind the camera of the panorama, an estimate.
        poles=[[-1200.5,1201.5,7.8,0,0],[-1163.6,1200.4,7.8,0,0],[-1127.,1198.1,7.8,0,0]],
        wires=[[-1200.5,1201.5,7.72],[-1163.6,1200.4,7.72],[-1127.,1198.1,7.72]],
        kiosk=KIOSK,no_entry=[-922.3,1090.6,math.pi*.5],
        tufts=tufts)


def revise(buildings, footprints):
    homes = ROAD.outlines()
    for i,b in enumerate(buildings):
        if b['id'] in homes:
            # Seeded planting of the district keeps reading the former outline.
            kamyshlinskaya._former[b['id']] = copy.deepcopy(b)
            kamyshlinskaya._old_shapes[i] = footprints[i]
    ROAD.revise(buildings)
    for i,b in enumerate(buildings):
        if b['id'] in homes:
            b['kam'] = b.pop('row')
            b['survey']['boundary'] = 'none'
            footprints[i] = kamyshlinskaya._shape(b['rect'])
    for b in buildings:
        if b['id'] in NUMBERS:
            b.update(street='улица Суворова',number=NUMBERS[b['id']])
        if b['id']==28998579:
            # Flat roofs, dark green plinth.
            b['survey'].update(shape='flat',socle='2f5546',boundary='none')
            b['hip'] = False


def _sight(x, z):
    """The cabin shows between the clump and no. 1 in the panorama av_s1185."""
    u,v = x+807.,1189.1-z
    return 46.<math.degrees(math.atan2(-u,v))<66. and math.hypot(u,v)<44.


def kerbs(rows):
    """Yard kerbs: none across the sidewalk of Koshevogo; see also bends()."""
    out = [r for r in rows if not (max(r[0],r[2])<-921. and min(r[0],r[2])>-928. and 1087.<min(r[1],r[3])<1092.)]
    return out


def bends(d):
    """Concrete kerb stones along the bends of the panoramas, for tools/highways.py."""
    import stadionnaya,stadionny
    for line in (BEND,stadionnaya.KERB,stadionny.KERB):
        for a,b in zip(line,line[1:]):
            a,b = complex(*a),complex(*b)
            q = (a+b)/2
            d.add(16,q,d.height(q),(b-a)/abs(b-a),abs(b-a)+.02,1.,.174)


def _spots(tr, blocked):
    """Free places in the belts. The draw does not depend on other streets."""
    rng = np.random.default_rng(11851)
    out,shrubs = [],[]
    # Closed light front of the thicket down to the grass: young limes in
    # place of the ash-leaved maples of the picture, hazel between them.
    for i,x in enumerate(np.arange(-902.,-747.,1.55)):
        p = (round(float(x+rng.uniform(-.4,.4)),2),round(float(rng.uniform(1076.6,1078.4)),2))
        if not blocked(*p):
            shrubs.append((*p,3,round(float(rng.uniform(.36,.5)),2)) if i%3==0 else (*p,9,round(float(rng.uniform(1.15,1.75)),2)))
    for x0,x1,z0,z1,gap,kinds,(a,b),low in BELTS:
        mine = []
        for _ in range(9000):
            p = (rng.uniform(x0,x1),rng.uniform(z0,z1))
            if any(math.dist(p,q)<gap for q in mine) or blocked(*p):
                continue
            mine.append(p)
            if rng.random()<low:
                shrubs.append((*p,9,round(float(rng.uniform(.8,1.25)),2)))
            else:
                out.append((*p,int(rng.choice(kinds)),round(float(rng.uniform(a,b)),2)))
    return out+shrubs


def outer_trees(tr, road, walk, building, x0, z0, pixel, sample):
    way = np.maximum(np.maximum(road,walk),building)
    def blocked(x,z):
        if abs(x-KIOSK[0])<5.4 and abs(z-KIOSK[1])<4.2 or _sight(x,z):
            return True
        i,j = int((x-x0)/pixel),int((z-z0)/pixel)
        return way[j-1:j+2,i-1:i+2].max()>40
    tr = tr.copy()
    q = tr[:,[0,2]]
    height = lambda x,z:float(sample(np.array([x]),np.array([z]))[0])-.12
    rows = [r for r in SINGLE if not blocked(r[0],r[1]) or r[2]==9]+_spots(tr,blocked)
    # Former trees of the lawns and of the belts stand in the first places.
    old = np.zeros(len(tr),bool)
    for x0_,x1_,z0_,z1_ in OPEN+[b[:4] for b in BELTS]:
        old |= (q[:,0]>x0_)&(q[:,0]<x1_)&(q[:,1]>z0_)&(q[:,1]<z1_)
    for shape in shapes():
        c = np.mean(shape,0)
        r = max(math.dist(c,p) for p in shape)
        old |= np.hypot(*(q-c).T)<r+.6
    old = np.flatnonzero(old)
    moved = min(len(old),len(rows))
    for i,(x,z,kind,size) in zip(old,rows):
        tr[i,:5] = x,height(x,z),z,kind,size
    room = max(0,227000-len(tr))
    extra = rows[moved:moved+room]
    if extra:
        tr = np.vstack((tr,np.array([(x,height(x,z),z,k,s,(x*7.1+z)%6.283) for x,z,k,s in extra],tr.dtype)))
    print("Suvorova:",moved,"trees moved,",len(extra),"planted, of",len(rows),flush=True)
    return tr


def verge(rows, clear):
    """Regular roadside trees in front of nos. 1 and 2, absent from the pictures."""
    rng = np.random.default_rng(11852)
    out = []
    for row in rows:
        x,z = row[0],row[2]
        if not any(a<x<b and c<z<d for a,b,c,d in OPEN):
            out.append(row)
            continue
        for _ in range(4000):
            q = (rng.uniform(-902.,-748.),rng.uniform(1064.,1077.))
            if clear(complex(*q)):
                out.append((*q,4,.7,row[5]))
                break
        else:
            raise ValueError(("no place in the thicket",x,z))
    return out
