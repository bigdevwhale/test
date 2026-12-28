"""Koshevogo: no. 10 and its verge, conifers at no. 6, tree belt of the school.

pan:atmos_s1154_b3 (no. 10), av_stk6 and atmos_s1154_b6 (nos. 6 and 6A),
atmos_s1154_b9 (belt west of the school, no. 26). The recorded place of b3
is about six metres off: its bay spacing fits two equal sections only from
z = 1495.7. Rear walls and stairs of no. 10 are estimates.
"""
import numpy as np

# Foot of the walls of no. 10: 1.5 m above the street before the north half.
Y10 = 46.3
_FRONT10 = [(-928.5,1472.),(-921.6,1472.),(-922.9,1541.),(-932.,1541.)]
_FRONT6 = [(-935.,1296.),(-924.6,1296.),(-924.6,1352.),(-937.,1352.)]
# Belt between the lane and the drive of the school, also on the aerial view.
_BELT = [(-1062.5,1803.),(-1046.,1803.),(-1043.,1826.),(-1039.,1836.),(-1062.5,1836.)]
# Forecourt of no. 25B: neither trees, slabs nor a kerb (atmos_s1154_3).
_SHOP = [(-895.5,1896.),(-879.5,1895.5),(-868.,1911.5),(-864.,1921.),(-877.5,1926.5)]
GARAGE = (-1046.5,1845.,12.6,8.2,.12)

# x, z, kind, size
TREES = [
    # Birch, rowan and bushes on the verge of no. 10.
    (-923.9,1517.4,0,.62),(-924.,1503.,5,.62),(-923.9,1507.5,7,.62),(-924.,1509.6,7,.55),(-923.6,1495.4,9,.3),
    # Spruces before nos. 6 and 6A, the birch is on the left of av_stk6.
    (-930.7,1304.1,2,.62),(-930.6,1324.,2,.66),(-928.4,1339.,2,.26),(-928.5,1346.,0,.8),
    (-931.6,1311.4,9,.36),(-932.,1331.5,9,.32),
]


# Sadovaya 8, av_sdy_SV8: a planted strip along the wall between the entrances.
_DOORS8 = (-38.33,-18.57,6.4,27.32,49.96)


def _at8(u,out):
    """Metres along the west wall from its middle, metres out from it."""
    a = -1.6198
    return -1238.0966-u*np.cos(a)+(5.84+out)*np.sin(a),1629.8895-u*np.sin(a)-(5.84+out)*np.cos(a)


def _beds8():
    out = []
    for a,b in zip((-54.,*_DOORS8[:-1]),_DOORS8):
        lo,hi = a+(2. if a>-54. else 1.8),b-2.
        out.append([_at8(lo,.2),_at8(hi,.2),_at8(hi,2.5),_at8(lo,2.5)])
    return out


def _green8():
    dice = np.random.default_rng(31135279)
    out = [(*_at8(-13.,1.9),1,.5),(*_at8(-10.4,1.8),2,.34)]
    for a,b in zip(_DOORS8,_DOORS8[1:]):
        for u in np.arange(a+3.4,b-3.,2.7):
            if dice.random()<.72 and not -16.<u<-8.:out.append((*_at8(u,1.5),int(dice.choice([7,9])),float(dice.uniform(.32,.5))))
    return out


def _belt():
    """A close row behind the fence with undergrowth, few trees farther in."""
    dice = np.random.default_rng(1154)
    out = []
    for i in range(10):
        out.append((-1054.4+dice.uniform(-.5,.5),1804.+i*3.5+dice.uniform(-.5,.5),int(dice.choice([4,4,3])),float(dice.uniform(.78,.98))))
    for i in range(11):
        out.append((-1053.+dice.uniform(-.6,.6),1803.+i*3.3+dice.uniform(-.5,.5),9,float(dice.uniform(.8,1.1))))
    for z in (1809.,1820.,1831.):out.append((-1049.6,z,4,.8))
    return out


def _inside(line,x,z):
    out = np.zeros(np.shape(x),bool)
    for (x0,z0),(x1,z1) in zip(line,line[1:]+line[:1]):
        if z0!=z1:out ^= ((z0>z)!=(z1>z))&(x<(x1-x0)*(z-z0)/(z1-z0)+x0)
    return out


def clear_sight(q):
    return any(bool(_inside(v,q.real,q.imag)) for v in (_FRONT10,_FRONT6,_BELT,_SHOP))


def kerbless(q):
    return bool(_inside(_SHOP,q.real,q.imag))


def bare(q):
    """Grass and a worn path instead of slabs, the kerb stays."""
    return bool(_inside(_FRONT10,q.real,q.imag)|_inside(_FRONT6,q.real,q.imag)|_inside(_SHOP,q.real,q.imag))


def outer_walks(walk,trail,mask):
    """No. 10 has an earth path below the wall, drawn by koshevogo_front.gd."""
    gone = mask([_FRONT10,_FRONT6,_BELT,_SHOP],[])
    gone = np.maximum(gone,mask(_beds8(),[]))
    walk[gone>90] = 0
    trail[gone>90] = 0
    # Trodden ground before the shop, no blades of grass come through it.
    np.maximum(trail,(mask([_SHOP],[])*.92).astype(trail.dtype),out=trail)


def outer_trees(trees,road,building,X,Z,PIXEL,sample):
    x,z = trees[:,0],trees[:,2]
    old = np.zeros(len(trees),bool)
    for line in (_FRONT10,_FRONT6,_BELT,_SHOP):old |= _inside(line,x,z)
    old |= np.hypot(x-GARAGE[0],z-GARAGE[1])<8.
    new = []
    for a,b,kind,size in TREES+_belt()+_green8():
        i,j = int((a-X)/PIXEL),int((b-Z)/PIXEL)
        if road[j,i]>110 or building[j,i]>60:
            print("Koshevogo: no room at",round(a,1),round(b,1),flush=True)
            continue
        new.append((a,b,kind,size))
    a,b,kind,size = np.asarray(new).T
    yaw = np.random.default_rng(1155).uniform(0,2*np.pi,len(a))
    print("Koshevogo: planted",len(new),"removed",int(old.sum()),flush=True)
    return np.vstack((trees[~old],np.column_stack((a,sample(a,b)-.13,b,kind,size,yaw)).astype("<f4")))
