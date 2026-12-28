"""Chaikovskogo between Krupskoy and Shashina, both sides of the road.

Sources: Yandex panoramas cch8, 10, 12, 14, 14a, 19a, 19b, 19d and the
undated Bing image. Changes are applied after the seeded planting of the
outer map, so that the trees of other districts stay where they are.
s runs west along the road from Kuibysheva, n is positive to the north.
"""
from math import cos,sin,pi
import numpy as np
import photo_chaikovskogo_west as west
import photo_krupskoy
import photo_lermontova
import photo_sadrieva_row as row_

# A point of the road axis with its s, and the directions of s and n.
_S = np.array([-.8132,.582])
_N = np.array([-.582,-.8132])
_BASE = (-65.76,1598.42,1149.94)
LONG_S = 2.5205                    # rect angle whose width runs along s
LONG_N = LONG_S-pi*.5

LOT = 28995696                     # the car park of no. 8A, with garages
SHED = 378084914                   # no. 19V
OFFICE = -378084915                # the blue building beside it, not in OSM
FLATS = 298751793                  # no. 19D
RED = 89374969                     # no. 19B


def at(s,n):
    d = s-_BASE[2]
    return _BASE[0]+_S[0]*d+_N[0]*n,_BASE[1]+_S[1]*d+_N[1]*n


def along(x,z):
    dx,dz = np.asarray(x)-_BASE[0],np.asarray(z)-_BASE[1]
    return dx*_S[0]+dz*_S[1]+_BASE[2],dx*_N[0]+dz*_N[1]


def _ring(s0,s1,n0,n1):
    return [at(s0,n0),at(s1,n0),at(s1,n1),at(s0,n1)]


def _rect(s,n,w,d,a):
    x,z = at(s,n)
    return [round(float(x),3),round(float(z),3),w,d,round(a,4)]


def _corners(rect):
    x,z,w,d,a = rect
    c,s = cos(a),sin(a)
    return [(x+u*w*.5*c-v*d*.5*s,z+u*w*.5*s+v*d*.5*c) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]


# The aerial shows a bare lawn between the road and the footpath in front
# of the flats, and open ground opposite no. 8.
OPEN = [(1156.,1480.,4.,35.5),(1156.,1286.,-46.,-4.),(1291.,1470.,-50.,-4.),
        (1238.,1256.,60.,100.),(1313.,1368.,-90.,-40.),(1391.,1456.,-90.,-26.),(1199.,1263.,120.,160.),(1358.,1370.,133.,158.)]


def clear_sight(q):
    if photo_lermontova.clear_sight(q) or west.clear_sight(q) or row_.clear_sight(q):return True
    s,n = along(q.real,q.imag)
    return any(a<s<b and c<n<d for a,b,c,d in OPEN)


def bare(q):
    """Kerb without a pavement: grass comes up to the road."""
    s,n = along(q.real,q.imag)
    return 1158.<s<1506. and abs(n)<14. or photo_lermontova.bare(q) or photo_krupskoy.bare(q) or west.bare(q) or row_.bare(q)


def open_beds(layout):
    """The 2020 project rails the flower beds of no. 10. The panorama of
    November 2025 shows them open along the whole wall."""
    def inside(line):
        s,n = along(*np.asarray(line).T)
        return (s>1268.5).all() and (s<1280.).all() and (n>38.).all() and (n<146.).all()
    before = len(layout['low_fences'])
    layout['low_fences'] = [q for q in layout['low_fences'] if not inside(q)]
    for q in layout['items']:
        if q[0]=='waste' and q[6]=='8618':q[4] = 6.76      # blue sheets, see yard_fixtures.gd
    print('Open beds at Chaikovskogo 10:',before-len(layout['low_fences']),'rails removed')


def surfaces(layers,mask,X,Z,PIXEL):
    """Finished road, walk and trail layers of the outer map."""
    road,walk,trail = (m.copy() for m in layers)
    # No pavement along either kerb, only grass.
    bare = mask([_ring(1158.,1480.,6.6,12.8),_ring(1158.,1506.,-12.8,-6.6)],[])
    walk[bare>100] = 0
    lot = mask([_ring(1201.,1262.,122.,158.),_ring(1393.,1454.,-88.,-27.5),
                _ring(1314.,1365.,-71.,-48.),_ring(1335.,1353.,-88.,-70.),_ring(1414.5,1426.,-30.,-6.)],[])
    np.maximum(road,lot,out=road)
    np.minimum(walk,255-lot,out=walk)
    np.minimum(trail,255-lot,out=trail)
    m = mask([],[([at(*p) for p in ((1353.7,-38.),(1380.,-24.6),(1414.,-24.5))],2.2),
                 ([at(*p) for p in ((1427.,-24.5),(1469.,-24.6))],2.2)])
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-m,out=trail)
    row_.surfaces(road,walk,trail,mask)
    photo_lermontova.surfaces(road,walk,trail,mask)
    photo_krupskoy.surfaces(road,walk,trail,mask)
    west.surfaces(road,walk,trail,mask)
    return road,walk,trail


def finish(buildings,footprints,sample):
    """Outlines seen on the aerial. Called after the planting masks."""
    from photo_chaikovskogo import _faces
    photo_lermontova.finish(buildings,footprints,sample)
    index = {b["id"]:i for i,b in enumerate(buildings)}
    def place(i,rect):
        buildings[i]["rect"] = rect
        buildings[i]["poly"] = []
        footprints[i] = _corners(rect)
    photo_krupskoy.finish(buildings,place)
    # A fenced asphalt car park with one row of garages. OSM calls the
    # whole area a building.
    if LOT in index:
        i = index[LOT]
        place(i,_rect(1207.,137.,24.,5.8,LONG_N))
        buildings[i].update(lv=1,kind="hall",roof="8f999b")
        buildings[i]["y"] = round(float(sample(*[[v] for v in at(1207.,137.)])[0]),2)
    if SHED in index:
        # Flat pale roof with a detached shadow on both aerials: the canopy
        # of a filling station. The panorama looks through under it.
        rect = _rect(1329.5,-60.,14.,6.6,LONG_N)
        place(index[SHED],rect)
        frame = _front_east(rect)
        buildings[index[SHED]].update(cg="h19c",cg_frame=frame,cg_edges=_faces(frame,(),"h19c"),cg_doors=[])
    if RED in index:
        # The glazed bay stands left of the middle, the doors under it.
        buildings[index[RED]]["cg_shops"] = [(6,-5.,3.4,1.75,4,0)]
    if FLATS in index:
        # Panorama and aerial agree on 4 m further from the road.
        b = buildings[index[FLATS]]
        dx,dz = _N*-4.
        for key in ("rect","cg_frame"):
            b[key] = [round(b[key][0]+dx,3),round(b[key][1]+dz,3),*b[key][2:]]
        b["poly"] = [[round(x+dx,2),round(z+dz,2)] for x,z in b["poly"]]
        footprints[index[FLATS]] = [(x+dx,z+dz) for x,z in footprints[index[FLATS]]]
    if OFFICE not in index:
        # The front looks east, to the panorama. Depth from the aerial.
        rect = _rect(1353.5,-59.5,14.,15.5,LONG_N)
        frame = _front_east(rect)
        buildings.append(dict(id=OFFICE,street="",number="",kind="public",lv=2,rect=rect,poly=[],
            y=round(float(sample([rect[0]],[rect[1]])[0]),2),osip="",roof="2f5fa5",name="",area=217.,
            cg="h19v",cg_frame=frame,cg_edges=_faces(frame,(),"h19v"),cg_doors=[]))
        footprints.append(_corners(rect))


def _front_east(rect):
    """Frame of a long wall whose local z looks towards smaller s."""
    a = LONG_N if cos(LONG_N)*_S[1]-sin(LONG_N)*_S[0]<0 else LONG_N-pi
    return [*rect[:4],round(a,6)]


def _planting():
    rng = np.random.default_rng(119721)
    rows = []
    # Spruces on both sides of the gate of no. 19B, places from the shadows.
    for i,s in enumerate((1377.,1383.,1389.5,1395.5,1402.,1408.)):
        rows.append((s,-16.2,2,(.3,.24,.32,.34,.37,.36)[i]))
    for i,s in enumerate((1431.,1437.,1443.,1449.,1455.)):
        rows.append((s,-16.8,2,(.38,.3,.33,.29,.31)[i]))
    # Planted grove beside the drive, seen only from above: fruit trees
    # are an estimate.
    for n in (-12.5,-16.8,-21.,-25.4):
        for s in np.arange(1296.+(n%3.),1351.+(n+25.)*.8-8.,4.6):
            rows.append((s+rng.uniform(-.5,.5),n+rng.uniform(-.4,.4),6,rng.uniform(.62,.8)))
    # Birches by the gate of no. 19V, from the panorama.
    rows += [(1306.,-73.,0,.66),(1305.,-65.,0,.7),(1301.,-59.,0,.56)]
    # The drive at no. 14: old birches on the left of the panorama, tall
    # trees behind the bins on the right.
    rows += [(1365.5,154.6,0,1.32),(1364.9,148.1,0,1.36),(1364.,142.,0,1.28),(1363.6,136.,0,1.2),
             (1360.,150.,0,1.22),(1391.7,148.7,4,.92),(1392.5,155.5,3,1.),(1396.,151.,4,.86)]
    # Yard of no. 8: a birch and an old dark trunk stand before the wall.
    for turn,dist,kind,scale in ((-.754,12.8,0,.92),(-.19,4.6,5,1.2),(-.9,27.,4,.9)):
        a = 22.1*pi/180.+turn
        s,n = along(-184.1+dist*sin(a),1604.17-dist*cos(a))
        rows.append((float(s),float(n),kind,scale))
    # Kindergarten no. 14A: trunks behind the fence from the panorama, the
    # second row and both ends continue it.
    for s,kind,scale in ((1340.,0,1.),(1336.,0,.95),(1331.,3,.9),(1326.2,0,1.05),(1323.4,0,1.),
                         (1320.5,3,1.),(1317.3,0,.95),(1314.8,0,1.),(1310.6,0,.96),(1306.6,3,.9),(1302.,0,1.)):
        rows.append((s,173.4+rng.uniform(-.4,.4),kind,scale))
    for s in (1343.,1337.5,1328.6,1322.,1318.8,1312.6,1304.):
        rows.append((s,177.4,int(rng.choice([0,0,3])),rng.uniform(.86,1.04)))
    return rows


def outer_trees(trees,road,walk,building,X,Z,PIXEL,sample):
    from scipy.spatial import cKDTree
    s,n = along(trees[:,0],trees[:,2])
    drop = np.zeros(len(trees),bool)
    for a,b,c,d in OPEN:
        drop |= (s>a)&(s<b)&(n>c)&(n<d)
    trees = trees[~drop]
    near = cKDTree(trees[:,[0,2]])
    rows = _planting()
    new = []
    for s,n,kind,scale in rows:
        for shift in (0.,.7,-.7,1.4,-1.4):
            x,z = at(s+shift,n)
            i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
            if max(road[j,i],walk[j,i])>110 or building[j,i]>60:continue
            if near.query((x,z),distance_upper_bound=2.)[0]<2.:continue
            if any((x-a[0])**2+(z-a[1])**2<4.4 for a in new):continue
            new.append((x,z,kind,scale))
            break
    x,z,kind,scale = np.asarray(new).T
    yaw = np.random.default_rng(119722).uniform(0,2*pi,len(x))
    placed = np.column_stack((x,sample(x,z)-.135,z,kind,scale,yaw))
    print("Krupskoy block: trees removed",int(drop.sum()),"planted",len(new),"of",len(rows),flush=True)
    trees = np.vstack((trees,placed.astype("<f4")))
    trees = photo_krupskoy.outer_trees(trees,road,walk,building,X,Z,PIXEL,sample)
    trees = west.outer_trees(trees,road,walk,building,X,Z,PIXEL,sample)
    trees = photo_lermontova.outer_trees(trees,road,walk,building,X,Z,PIXEL,sample)
    return row_.outer_trees(trees,road,walk,building,X,Z,PIXEL,sample)
