"""Krupskoy from Leningradskaya to Lermontova, panoramas of May 2025.

The house cards, the panoramas and the aerial put the houses three to four
and a half metres west of the mapped outlines, measured from the carriageway.
"""
from math import cos, pi, sin

import numpy as np

# id: key, floors, turn, shift to the west, roof, entrances (local offset).
HOUSES = {28995791:("kr2",5,pi,4.3,"66686a",(25.,8.2,-8.1,-24.9)),
          28995792:("kr4",5,pi,4.3,"66686a",(39.7,22.3,7.8,-8.4,-22.4,-39.8)),
          28995662:("kr5",5,-pi,3.,"5f6163",(55.3,40.3,20.5,5.4,-12.,-28.2,-43.3,-56.7)),
          28995670:("kr1a",3,-2*pi,4.5,"6d3b38",()),
          28966417:("kr12",4,0.,3.,"2f4a86",(27.3,7.,-7.5,-26.1))}
PORCHES_1A = (8.8,-8.8)

_Z = [998.,1082.,1116.,1155.,1240.,1307.,1358.,1390.,1450.]
_X = [-178.,-176.,-176.,-174.,-172.,-170.,-169.,-169.,-167.]


from near import Line
axis = Line(_Z,_X)


def bare(q):
    """Lawn between the kerb and the footpath along the walls."""
    v = q.real-axis(q.imag)
    return 1098.<q.imag<1346. and abs(v)<10. or 1002.<q.imag<1076. and 0.<v<10. or 1398.<q.imag<1452. and 0.<v<9. or \
        1450.<q.imag<1486. and -166.<q.real<-138.


def _strip(z0,z1,a,b):
    zs = np.arange(z0,z1+.1,6.)
    return [(float(axis(z)+a),float(z)) for z in zs]+[(float(axis(z)+b),float(z)) for z in zs[::-1]]


def _frame(b):
    key,floors,turn,west,roof,doors = HOUSES[b["id"]]
    x,z,w,d,a = b["rect"]
    return [x-west,z,w,d,round((a+turn+pi)%(2*pi)-pi,6)]


# Mapped outlines before the move.
RECTS = {28995791:[-144.5116, 1196.969, 68.2603, 12.7677, -1.6004],
         28995792:[-141.5294, 1295.3521, 97.6206, 13.1417, -1.6015],
         28995662:[-192.2068, 1235.6253, 129.5874, 13.2196, 1.5348],
         28995670:[-183.4198, 1330.5357, 30.1715, 12.7978, 4.682],
         28966417:[-149.7274, 1038.1187, 67.9483, 13.0417, 1.5434]}


def door_paths():
    """Paths have to reach the entrances behind the moved walls."""
    out = []
    for i,rect in RECTS.items():
        x,z,w,d,a = _frame({"id":i,"rect":rect})
        for u in HOUSES[i][5] or PORCHES_1A:
            out.append(([(x+u*cos(a)+v*sin(a),z+u*sin(a)-v*cos(a)) for v in (d*.5+.5,d*.5+6.)],1.9))
    return out


def surfaces(road,walk,trail,mask):
    gone = mask([_strip(1100.,1160.,4.6,9.4),_strip(1166.,1236.,4.6,9.4),_strip(1246.,1346.,4.6,9.4),
                 _strip(1002.,1074.,4.6,9.4),_strip(1174.,1300.,-9.,-4.6),_strip(1312.,1346.,-7.6,-4.6)],[])
    walk[gone>100] = 0
    # The carriageway mask spills over the east kerb.
    spill = mask([_strip(1100.,1160.,4.35,8.),_strip(1166.,1236.,4.35,8.),_strip(1246.,1346.,4.35,8.),
                  _strip(1002.,1074.,4.35,8.)],[])
    np.minimum(road,255-spill,out=road)
    walk[mask([[(-163.6,1398.),(-155.6,1398.),(-154.4,1452.),(-162.6,1452.)]],[])>100] = 0
    # The passage between nos. 2 and 4 is asphalt from wall to wall and opens
    # on a car park in the yard.
    lane = mask([[(-169.,1236.),(-161.,1235.4),(-156.6,1232.4),(-124.5,1232.4),(-124.5,1246.),
                  (-157.,1245.8),(-161.,1245.4),(-169.,1245.4)]],[])
    np.maximum(road,lane,out=road)
    np.minimum(walk,255-lane,out=walk)
    np.minimum(trail,255-lane,out=trail)
    # Bare earth beside the bend at the school, no paving and no kerb.
    # A strip about a metre wide along the asphalt, grass behind it.
    edge = mask([],[([(-159.6,1451.),(-157.6,1460.),(-154.6,1468.),(-149.6,1474.6),(-143.4,1481.2)],.6)])
    walk[mask([[(-161.,1450.),(-155.,1450.),(-148.,1465.),(-138.,1478.5),(-141.,1484.),(-160.,1470.)]],[])>90] = 0
    np.maximum(trail,np.minimum(edge*.8,255-road).astype(trail.dtype),out=trail)
    west = [(float(axis(z)-10.8),float(z)) for z in np.arange(1168.,1303.,9.)]
    m = mask([],[(west,2.5),*door_paths()])
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-m,out=trail)


def finish(buildings,place):
    from photo_chaikovskogo import _faces,STAIRS
    for i,b in enumerate(buildings):
        if b["id"] not in HOUSES:continue
        key,floors,_,_,roof,doors = HOUSES[b["id"]]
        frame = _frame(b)
        place(i,frame[:])
        STAIRS[key] = doors
        walls = _faces(frame,(),key)
        b.update(cg=key,cg_frame=frame,cg_edges=walls,lv=floors,roof=roof,
                 cg_doors=[[j+1,u] for j,p in enumerate(walls) for u in p[4]])


def planting():
    rng = np.random.default_rng(1155)
    rows = []
    def row(z0,z1,v,step,kinds,lo,hi,gap=.08):
        for z in np.arange(z0,z1,step):
            if rng.random()<gap:continue
            z += rng.uniform(-.7,.7)
            rows.append((float(axis(z)+v+rng.uniform(-.5,.5)),float(z),int(rng.choice(kinds)),rng.uniform(lo,hi)))
    # Birches before nos. 2 and 4, two loose rows. Spacing from the trunks
    # visible at the camera, the far part of the row is estimated.
    row(1100.,1160.,6.2,3.7,(0,),.7,1.02)
    row(1166.,1235.,6.2,3.6,(0,),.7,1.04)
    row(1246.5,1346.,6.2,3.5,(0,),.7,1.04)
    row(1168.,1233.,9.2,4.9,(0,0,5),.62,.92,.1)
    row(1248.,1346.,9.2,4.7,(0,),.62,.94,.1)
    # Whitewashed maples and limes before no. 5.
    row(1172.,1302.,-6.4,5.1,(3,5,5),.78,1.08)
    row(1174.,1300.,-8.9,6.3,(3,5),.6,.9,.1)
    # Young growth fills the view under the crowns.
    row(1175.,1300.,-7.6,8.3,(5,3),.36,.5,.1)
    # Tall limes before no. 12.
    row(1003.,1073.,5.6,5.4,(5,5,3),.98,1.24)
    row(1005.,1071.,8.9,5.2,(5,3),.8,1.08,.08)
    row(1004.,1072.,7.2,7.4,(5,3),.36,.52,.1)
    # Grove before the school no. 2A. Outline from the aerial, the mix of birch
    # and lime from two panoramas, single places estimated.
    for x in np.arange(-154.,-132.,4.7):
        for z in np.arange(1397.,1466.,5.1):
            if rng.random()<.16:continue
            rows.append((float(x+rng.uniform(-1.4,1.4)),float(z+rng.uniform(-1.5,1.5)),int(rng.choice((0,0,5,5,3))),rng.uniform(.74,1.14)))
    # No. 1A: birches at the corner, maples in the lawn.
    for z,v,kind,size in ((1334.6,-6.2,0,1.12),(1331.,-7.1,3,.9),(1339.8,-7.4,0,.98),(1323.,-6.3,5,.84),(1317.,-6.8,3,.88)):
        rows.append((float(axis(z)+v),z,kind,size))
    return rows


def outer_trees(trees,road,walk,building,X,Z,PIXEL,sample):
    from scipy.spatial import cKDTree
    z,v = trees[:,2],trees[:,0]-axis(trees[:,2])
    drop = (z>1098.)&(z<1348.)&(v>3.6)&(v<13.) | (z>1166.)&(z<1346.)&(v<-3.6)&(v>-13.5) | (z>1001.)&(z<1075.)&(v>3.6)&(v<13.)
    i = ((trees[:,0]-X)/PIXEL).astype(int).clip(0,building.shape[1]-1)
    j = ((z-Z)/PIXEL).astype(int).clip(0,building.shape[0]-1)
    drop |= (z>1394.)&(z<1468.)&(trees[:,0]>-162.)&(trees[:,0]<-130.)
    drop |= (abs(v)<48.)&(z>1000.)&(z<1348.)&(building[j,i]>90)
    trees = trees[~drop]
    near = cKDTree(trees[:,[0,2]])
    new = []
    rows = planting()
    for x,z,kind,size in rows:
        i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
        if max(road[j,i],walk[j,i])>130 or building[j,i]>50:continue
        if near.query((x,z),distance_upper_bound=1.7)[0]<1.7:continue
        if any((x-q[0])**2+(z-q[1])**2<4. for q in new):continue
        new.append((x,z,kind,size))
    x,z,kind,size = np.asarray(new).T
    yaw = np.random.default_rng(11551).uniform(0,2*pi,len(x))
    placed = np.column_stack((x,sample(x,z)-.135,z,kind,size,yaw))
    print("Krupskoy: trees removed",int(drop.sum()),"planted",len(new),"of",len(rows),flush=True)
    return np.vstack((trees,placed.astype("<f4")))
