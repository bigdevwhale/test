"""Playground on the wooded hill, 180 m north-east of the fair.

Read off the aerial picture (Google, 2026, zoom 21, centre x 208, z -471): a
green mat with a hard margin, a white-roofed tower, two frames on the west side,
two long rails and a row of four small machines. No ground photograph is known,
so the kind of each piece and the surface of the margin are estimates.
"""
import math
import numpy as np
import shapely
from shapely.geometry import LineString, Point, Polygon

MAT = Polygon([(196.6,-478.4),(201.5,-481.),(212.,-478.8),(221.5,-475.6),(227.6,-472.2),
               (223.6,-466.2),(219.6,-458.6),(214.,-455.8),(204.2,-458.6),(199.4,-466.2),(196.2,-470.6)])
HARD = Polygon([(184.,-485.5),(191.,-488.),(200.,-487.2),(209.,-485.),(213.5,-481.4),(221.5,-480.),
                (228.5,-477.6),(231.5,-473.),(227.4,-469.4),(224.6,-465.4),(220.4,-457.6),(214.1,-454.6),
                (203.4,-457.5),(198.4,-465.8),(194.4,-464.2),(190.4,-464.4),(191.,-471.),(192.2,-480.),(186.4,-481.)])
# x, z, direction faced. On the south edge, as in the picture.
BENCHES = [(208.4,-458.9,-.04,-1.),(215.2,-457.6,-.05,-1.)]
CENTRE = (208.,-471.)


def lanes():
    """Paved part of the climb from the fair and the short leg to the north."""
    import park_ridge
    named = {name:pts for name,_,_,pts in park_ridge.PATHS}
    ridge = named['ridge']
    end = min(range(len(ridge)),key=lambda i:math.dist(ridge[i],park_ridge.CLEARING))
    return shapely.union_all([LineString(ridge[:end+1]).buffer(1.35),
                              LineString(named['hill_bend']).buffer(1.25)])


def _ease(v):
    v = np.clip(v,0.,1.)
    return v*v*(3.-2.*v)


def finish(gx,gz,hgt,stone,paved,dirt,wood,lawn,x0,z0):
    """Level the pad and stamp its surfaces. Runs after the trees are listed."""
    from scipy.ndimage import gaussian_filter
    s = np.s_[int((-512-z0)//2):int((-430-z0)//2),int((160-x0)//2):int((256-x0)//2)]
    x,z = gx[s],gz[s]
    ground = hgt[s].copy()
    out = shapely.distance(HARD,shapely.points(x,z))
    inside = out<.01
    # Keep two thirds of the natural fall, so both approaches stay gentle.
    a = np.column_stack([x[inside]-CENTRE[0],z[inside]-CENTRE[1],np.ones(inside.sum())])
    u,v,c = np.linalg.lstsq(a,ground[inside],rcond=None)[0]
    plane = c+.66*(u*(x-CENTRE[0])+v*(z-CENTRE[1]))
    hgt[s] = ground+(plane-ground)*_ease((9.-out)/7.6)
    j,i = np.mgrid[int(-540-z0):int(-375-z0),int(105-x0):int(256-x0)]
    t = np.s_[int(-540-z0):int(-375-z0),int(105-x0):int(256-x0)]
    pts = shapely.points(i+x0+.5,j+z0+.5)
    track = lanes()
    k = np.clip(.5-np.where(shapely.contains(HARD,pts),-shapely.distance(HARD.exterior,pts),
                            shapely.distance(HARD,pts)),0,1)
    k = np.maximum(k,np.clip(.5-np.where(shapely.contains(track,pts),-shapely.distance(track.boundary,pts),
                                        shapely.distance(track,pts)),0,1))
    paved[t] = np.maximum(paved[t],k)
    stone[t] *= 1.-k
    dirt[t] *= 1.-np.clip(gaussian_filter(k,.8)*1.6,0,1)
    near = np.clip(gaussian_filter(k,1.4)*1.5,0,1)
    wood[t] *= 1.-near
    lawn[t] = np.maximum(lawn[t],near*(1.-k))


def move(tr,ht):
    """Trunks standing on the pad go into the trees around it, in place."""
    rng = np.random.default_rng(4713)
    hard = HARD.buffer(1.3).union(lanes().buffer(.7))
    ring = HARD.buffer(17.).difference(hard.buffer(1.))
    near = (tr[:,0]>150)&(tr[:,0]<270)&(tr[:,2]>-530)&(tr[:,2]<-410)
    taken = tr[near][:,[0,2]].tolist()
    box = ring.bounds
    moved = 0
    for i in np.nonzero(shapely.contains_xy(hard,tr[:,0],tr[:,2]))[0]:
        for _ in range(3000):
            x,z = rng.uniform(box[0],box[2]),rng.uniform(box[1],box[3])
            if ring.contains(Point(x,z)) and np.hypot(*(np.array(taken)-(x,z)).T).min()>2.9:
                break
        else:continue
        taken.append([x,z])
        tr[i,[0,1,2]] = x,float(ht(x,z))-.12,z
        moved += 1
    print('Hill playground',moved,'trunks moved',flush=True)
    return thicken(tr,ht,hard)


# The aerial picture shows closed crowns right up to the north edge.
NORTH = Polygon([(189.,-491.5),(212.,-489.5),(232.,-483.5),(240.,-482.),(243.,-497.),(236.,-512.),(214.,-514.),(188.,-512.)])


def thicken(tr,ht,hard,count=20):
    """Trees from the closest pairs of the wood behind move to its open edge."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(4714)
    x,z = tr[:,0],tr[:,2]
    wood = (x>140)&(x<290)&(z>-610)&(z<-516)&(tr[:,3]!=9)
    ids = np.nonzero(wood)[0]
    order = ids[np.argsort(cKDTree(tr[ids][:,[0,2]]).query(tr[ids][:,[0,2]],k=2)[0][:,1])]
    around = (x>175)&(x<255)&(z>-525)&(z<-470)
    taken = tr[around][:,[0,2]].tolist()
    gone,done = [],0
    for i in order:
        if done==count:break
        if gone and min(math.dist(tr[i,[0,2]],q) for q in gone)<6.:continue
        for _ in range(3000):
            a,b = rng.uniform(188,243),rng.uniform(-514,-482)
            if NORTH.contains(Point(a,b)) and hard.distance(Point(a,b))>.6 and np.hypot(*(np.array(taken)-(a,b)).T).min()>4.3:
                break
        else:break
        gone.append(tuple(tr[i,[0,2]].tolist()))
        taken.append([a,b])
        tr[i,[0,1,2]] = a,float(ht(a,b))-.12,b
        done += 1
    print('Hill playground north edge',done,'trees moved',flush=True)
    return tr
