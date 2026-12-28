"""Chaikovskogo from Shashina to Koshevogo, panoramas of May 2025 and Bing.

No pavement or kerb runs along the avenue here: the grass begins at the
guardrail or at a dirt shoulder. Trees follow the panoramas in rows, their
single places are estimated. Hooks are called from photo_krupskaya.
"""
from math import cos, hypot, pi, sin

import numpy as np

_P = [(-359.59,1811.34),(-542.86,1946.28),(-750.70,2095.78),(-853.73,2167.60)]
_L = [hypot(b[0]-a[0],b[1]-a[1]) for a,b in zip(_P,_P[1:])]

MIRAGE = 244427755
# The aerial shows the porch at the east end that the map leaves out.
MIRAGE_RECT = [-789.71,2143.68,18.6,6.2914,-.6968]


def at(s,n):
    """s metres from the crossing with Shashina, n to the south of the axis."""
    for i,length in enumerate(_L):
        if s<=length or i==len(_L)-1:
            a,b = _P[i],_P[i+1]
            u,v = (b[0]-a[0])/length,(b[1]-a[1])/length
            return a[0]+u*s-v*-n,a[1]+v*s-u*n
        s -= length


def along(x,z):
    best = (1e9,0.,0.)
    start = 0.
    for i,length in enumerate(_L):
        a,b = _P[i],_P[i+1]
        u,v = (b[0]-a[0])/length,(b[1]-a[1])/length
        d = (x-a[0])*u+(z-a[1])*v
        n = (x-a[0])*v-(z-a[1])*u
        t = min(max(d,0.),length)
        gap = hypot(n,d-t)
        if gap<best[0]:best = (gap,start+d,n)
        start += length
    return best


def _band(s0,s1,n0,n1):
    ss = [s0,*[s for s in np.arange(s0+12.,s1,12.)],s1]
    return [at(s,n0) for s in ss]+[at(s,n1) for s in ss[::-1]]


def _near(q):
    return -870.<q.real<-350. and 1795.<q.imag<2185.


# Grass reaches the asphalt on the shop side of Koshevogo at no. 26 and
# between the road and the car park of no. 28.
_SHOP = [(-884.,2098.),(-876.,2094.),(-846.,2150.),(-854.,2157.)]
_LAWN28 = [(-989.6,1966.4),(-985.8,1964.),(-945.6,2022.6),(-949.4,2025.)]


def _inside(q,p):
    side = [(b[0]-a[0])*(q.imag-a[1])-(b[1]-a[1])*(q.real-a[0]) for a,b in zip(p,p[1:]+p[:1])]
    return all(v>=0. for v in side) or all(v<=0. for v in side)


# Slim poplars before nos. 16 and 18: heights differ a lot, places estimated
# by the spacing on the panoramas. x and z in the frame of the house.
_HEIGHTS = (9.6,5.1,8.1,4.4,6.3,10.2,4.,7.2,5.6)
POPLARS = {"h16":((-31.,31.,23.4,4.1,1.),(-29.,32.,32.8,5.3,.86)),
           "h18":((-41.,42.,27.,5.2,.74),(-39.,42.,36.2,6.,.7))}


def grown(key,frame):
    x,z,_,_,a = frame
    rng = np.random.default_rng(len(key)*1009+int(key[1:]))
    out = []
    for u0,u1,v,step,k in POPLARS[key]:
        for i,u in enumerate(np.arange(u0,u1,step)):
            p,q = u+rng.uniform(-.9,.9),v+rng.uniform(-1.3,1.3)
            high = _HEIGHTS[(i*4+int(v))%9]*k
            out.append([round(float(x+p*cos(a)-q*sin(a)),2),round(float(z+p*sin(a)+q*cos(a)),2),
                        round(high,2),round(.75+high*.13,2)])
    return out


def kerbless(q):
    if not _near(q):return False
    gap,s,n = along(q.real,q.imag)
    return gap<8.6 and 236.<s<(436. if n<0. else 598.)


def bare(q):
    if _inside(q,_SHOP) or _inside(q,_LAWN28):return True
    if not _near(q):return False
    gap,s,n = along(q.real,q.imag)
    return gap<13. and (n<0. and 8.<s<479. or n>0. and (8.<s<386. or 428.<s<598.))


def clear_sight(q):
    """The mown strip and the views to the walls."""
    if not _near(q):return False
    gap,s,n = along(q.real,q.imag)
    return gap<67. and (8.<s<478. and -39.<n<-6. or 8.<s<600. and 6.<n<12. or
                        489.<s<590. and 12.<n<33. or 556.<s<640. and -66.<n<-6.)


def surfaces(road,walk,trail,mask):
    gone = mask([_SHOP,_LAWN28,_band(8.,479.,-13.8,-6.7),_band(8.,386.,6.7,13.8),_band(428.,598.,6.7,13.8)],[])
    walk[gone>90] = 0
    road[mask([_LAWN28],[])>110] = 0
    # Dirt shoulder from Sadrieva on, on both sides.
    dirt = mask([_band(240.,436.,-9.4,-6.4),_band(240.,386.,6.4,9.2),_band(428.,598.,6.4,9.6),
                 _band(12.,216.,-7.6,-6.4)],[])
    np.maximum(trail,np.minimum(dirt,255-road),out=trail)
    # Yard of the red office on Koshevogo: the wall of slabs closes the plot
    # north of the car park.
    plot = mask([[(-1006.,1944.),(-1001.,1941.),(-984.6,1972.4),(-990.6,1978.4),(-1001.,1963.)]],[])
    road[plot>90] = 0
    walk[plot>90] = 0


def planting():
    rng = np.random.default_rng(1197)
    rows = []
    def add(s,n,kind,size):
        rows.append((*at(s,n),kind,size))
    # Tall growth behind the Mirage shop.
    for n,step in ((23.5,4.8),(28.6,5.2),(33.4,6.)):
        for s in np.arange(488.+rng.uniform(0.,3.),586.,step):
            add(s+rng.uniform(-.8,.8),n+rng.uniform(-.8,.8),int(rng.choice((10,10,10,3))),rng.uniform(.95,1.32))
    # Saplings in rows south of the avenue, seen on the aerial between
    # Shashina and the plot before no. 21.
    for n in np.arange(13.,36.,4.6):
        for s in np.arange(6.+(n%3.),128.,5.4):
            if rng.random()<.2:continue
            add(s+rng.uniform(-.6,.6),n+rng.uniform(-.5,.5),1,rng.uniform(.2,.32))
    return rows


def outer_trees(trees,road,walk,building,X,Z,PIXEL,sample):
    from scipy.spatial import cKDTree
    box = (trees[:,0]>-870.)&(trees[:,0]<-350.)&(trees[:,2]>1795.)&(trees[:,2]<2190.)
    drop = np.zeros(len(trees),bool)
    for i in np.flatnonzero(box):
        gap,s,n = along(trees[i,0],trees[i,2])
        drop[i] = gap<67. and (6.<s<600. and 5.<n<12. or 486.<s<590. and 12.<=n<37. or
                               4.<s<130. and 12.<=n<37. or 556.<s<640. and -66.<n<-5.)
    trees = trees[~drop]
    near = cKDTree(trees[:,[0,2]])
    new = []
    rows = planting()
    for x,z,kind,size in rows:
        i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
        if max(road[j,i],walk[j,i])>120 or building[j,i]>50:continue
        if near.query((x,z),distance_upper_bound=2.)[0]<2.:continue
        if any((x-q[0])**2+(z-q[1])**2<4.4 for q in new):continue
        new.append((x,z,kind,size))
    x,z,kind,size = np.asarray(new).T
    yaw = np.random.default_rng(11971).uniform(0,2*pi,len(x))
    placed = np.column_stack((x,sample(x,z)-.135,z,kind,size,yaw))
    print("Chaikovskogo west: trees removed",int(drop.sum()),"planted",len(new),"of",len(rows),flush=True)
    return np.vstack((trees,placed.astype("<f4")))
