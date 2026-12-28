"""Sadrieva from no. 24A to Chaikovskogo.

North of Griboedova a row of clipped birches, south of it old maples and
limes with low crowns, both in a strip of grass at the kerb.

Panoramas of 25 May 2025 and the undated Bing image. Both sides have a strip
of grass at the kerb with one row of clipped birches and a narrow path by the
walls, no pavement at the road. The trees are built by sadrieva_birches.gd.
"""
import numpy as np

import photo_griboedova
import photo_tolstogo
import photo_koshevogo

Z = [1231.88,1336.2,1405.79,1466.79,1614.51,1677.36]
X = [-699.77,-696.62,-694.53,-692.69,-688.23,-686.29]


from near import Line
axis = Line(Z,X)


def _band(z0,z1,n0,n1):
    zs = [z0,*[z for z in (1290.,1336.2,1366.,1466.8,1540.,1614.5) if z0<z<z1],z1]
    return [(float(axis(z)+n0),z) for z in zs]+[(float(axis(z)+n1),z) for z in zs[::-1]]


def _in(q,z0,z1,n):
    return z0<q.imag<z1 and abs(q.real-axis(q.imag))<n


# Course south of Griboedova.
_P = [(-686.2,1684.),(-685.87,1720.09),(-684.89,1737.19),(-683.22,1747.25),(-678.83,1762.68),(-670.66,1777.39),
      (-644.13,1811.46),(-598.13,1873.),(-578.17,1899.69),(-553.,1932.6)]
_S = np.r_[0.,np.cumsum([abs(complex(*b)-complex(*a)) for a,b in zip(_P,_P[1:])])]
_C = [complex(*p) for p in _P]


def at(s,n):
    """s metres south of Griboedova, n positive to the east."""
    i = int(np.clip(np.searchsorted(_S,s,"right")-1,0,len(_P)-2))
    t = (_C[i+1]-_C[i])/abs(_C[i+1]-_C[i])
    q = _C[i]+t*(s-_S[i])-1j*t*n
    return q.real,q.imag


def _south(q,n):
    if not (-705.<q.real<-540. and 1684.<q.imag<1945.):return False
    for a,b in zip(_C,_C[1:]):
        t = (b-a)/abs(b-a)
        d = (q-a)/t
        if -.5<=d.real<=abs(b-a)+.5 and abs(d.imag)<n:return True
    return False


def bare(q):
    if photo_griboedova.bare(q) or photo_tolstogo.bare(q) or photo_koshevogo.bare(q):return True
    if -705.<q.real<-698. and 979.<q.imag<1051.:return True
    return _in(q,1236.,1398.,9.6) or _in(q,1412.,1672.,9.6) or _south(q,9.6)


def clear_sight(q):
    if photo_griboedova.clear_sight(q) or photo_tolstogo.clear_sight(q):return True
    return _in(q,1236.,1397.,12.6) or _in(q,1414.,1668.,12.6) or _south(q,12.6)


def _side(n0,n1):
    ss = np.arange(2.,_S[-1]-1.,4.)
    return [at(s,n0) for s in ss]+[at(s,n1) for s in ss[::-1]]


def _course(n):
    return [at(s,n) for s in np.arange(1.,_S[-1],4.)]


def surfaces(road,walk,trail,mask):
    gone = mask([_band(1237.,1397.,-9.4,-4.3),_band(1237.,1397.,4.3,8.4),_band(1413.,1671.,-9.4,-4.3),_band(1413.,1671.,4.3,8.4),_side(4.3,8.6),_side(-8.6,-4.3)],[])
    walk[gone>90] = 0
    strip = mask([[(-704.4,979.),(-700.4,979.),(-700.4,1050.),(-704.4,1050.)]],[])
    walk[strip>90] = 0
    np.minimum(trail,255-strip,out=trail)
    # Paths by the walls. Crossings keep their asphalt.
    west = [(float(axis(z)-10.7),z) for z in (1413.,1466.8,1540.,1614.5,1668.)]
    east = [(float(axis(z)+9.8),z) for z in (1411.,1466.8,1540.,1614.5,1668.)]
    m = mask([],[(west,.95),(east,.95),*[([(float(axis(z)+n),z) for z in (1238.,1290.,1336.2,1366.,1397.)],.95) for n in (-10.4,9.8)],(_course(10.4),1.05),(_course(-10.4),1.05)])
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-m,out=trail)


def kerbless(q):
    """Kerbs across the crossing with Griboedova and the drive to no. 24A."""
    if -709.<q.real<-699. and 1216.5<q.imag<1233. or photo_griboedova.kerbless(q) or photo_tolstogo.kerbless(q) or photo_koshevogo.kerbless(q):return True
    n,m = abs(q.real-axis(q.imag)),abs(q.imag-1677.4)
    return m<9. and n<4. or m<5.5 and n<11.


def drop(trees):
    n = trees[:,0]-axis(trees[:,2])
    out = ((trees[:,2]>1236.)&(trees[:,2]<1398.)|(trees[:,2]>1412.)&(trees[:,2]<1672.))&(abs(n)<10.4)&(abs(n)>3.)
    # Nothing between the row and the walls of nos. 26-36.
    out |= (trees[:,2]>1236.)&(trees[:,2]<1398.)&(n<-9.)&(n>-13.)
    # Open lawn up to the wall of no. 37.
    out |= (trees[:,2]>1470.)&(trees[:,2]<1605.)&(n>9.)&(n<14.5)
    near = (trees[:,2]>1684.)&(trees[:,2]<1945.)&(trees[:,0]>-705.)&(trees[:,0]<-540.)
    for i in np.flatnonzero(near):out[i] = _south(complex(trees[i,0],trees[i,2]),9.7)
    return out


def terrace(terrain,X,Z,step):
    """Level ground of no. 22 above the stone wall at the pavement.

    About 1.4 m, scaled from the panorama of 25 May 2025. The wall itself is
    in sadrieva_birches.gd at x = -720.4.
    """
    i0,i1 = int((-776.-X)//step),int((-712.-X)//step)+1
    j0,j1 = int((1090.-Z)//step),int((1180.-Z)//step)+1
    z,x = np.ogrid[j0:j1,i0:i1]
    x,z = x*step+X,z*step+Z
    k = np.clip((x+764.)/16.,0.,1.)*(x<-722.)*np.clip(np.minimum((z-1104.)/8.,(1166.-z)/8.),0.,1.)
    patch = terrain[j0:j1,i0:i1]
    np.maximum(patch,patch+(27.2-patch)*k,out=patch)


def lawn(terrain,X,Z,step):
    """Take the hump off the lawn before Chaikovskogo 26.

    It rose .8 m above the crossing and hid the plinth, on the panorama of
    25 May 2025 the grass lies level with the road.
    """
    i0,i1 = int((-888.-X)//step),int((-834.-X)//step)+1
    j0,j1 = int((2078.-Z)//step),int((2126.-Z)//step)+1
    z,x = np.ogrid[j0:j1,i0:i1]
    x,z = x*step+X,z*step+Z
    top = 59.7+.042*np.maximum(0.,2100.-z)+.006*np.maximum(0.,-862.-x)
    k = np.clip((-838.-x)/8.,0.,1.)*np.clip((2126.-z)/8.,0.,1.)
    patch = terrain[j0:j1,i0:i1]
    patch -= np.maximum(0.,patch-top)*k


def north_end(terrain,X,Z,step):
    """No. 23 stood on a bank: the street climbs 8 m along the house.

    On the panorama of 25 May 2025 the grass at the northern gable is about
    1.4 m above the road, the brick wall goes further down.
    """
    i0,i1 = int((-700.-X)//step),int((-652.-X)//step)+1
    j0,j1 = int((1196.-Z)//step),int((1256.-Z)//step)+1
    z,x = np.ogrid[j0:j1,i0:i1]
    x,z = x*step+X,z*step+Z
    road = np.interp(z,[1196.,1204.,1212.,1220.,1236.,1252.],[28.,28.9,29.5,30.,30.9,31.5])
    outside = (x<-687.3)|(z<1212.2)|(x>-666.8)
    patch = terrain[j0:j1,i0:i1]
    patch -= np.maximum(0.,patch-road-.05)*outside*(x>-698.)


def replaced(x,z):
    """Trees of the courtyard plans standing in the street row."""
    if photo_griboedova.replaced(x,z) or bool(_inside(_OPEN,x,z)|_inside(_VIEW,x,z)):return True
    return x<-640. and 1236.<z<1672. and bool(drop(np.array([[x,0.,z]]))[0])


# Grounds of no. 20 and 22 west of the street, Bing image and the panoramas of
# 25 May 2025: a belt along the side road, a grove at the street, spruces and
# birches along the path before no. 22. Species of the belt are estimated.
_GROVES = [
    ([(-868.,1060.),(-722.,1066.),(-722.,1079.),(-868.,1079.)],5.2,(4,3,10,7),(.78,1.12)),
    ([(-752.,1002.),(-722.,1002.),(-722.,1060.),(-742.,1060.)],5.4,(10,4,10,0),(.78,1.12)),
    # The entrance of no. 22 stays in view.
    ([(-737.5,1092.),(-726.,1092.),(-726.,1186.),(-737.5,1186.)],4.7,(2,0,2,2),(1.02,1.5)),
]


_VIEW = [(-722.,1231.),(-707.,1231.),(-707.,1240.8),(-722.,1240.8)]
_OPEN = [(-738.,1128.),(-721.,1128.),(-721.,1141.),(-738.,1141.)]


def _inside(line,x,z):
    out = np.zeros(np.shape(x),bool)
    for (x0,z0),(x1,z1) in zip(line,line[1:]+line[:1]):
        if z0!=z1:out ^= ((z0>z)!=(z1>z))&(x<(x1-x0)*(z-z0)/(z1-z0)+x0)
    return out


def _groves(trees,road,walk,building,X,Z,PIXEL,rng):
    out = []
    old = np.zeros(len(trees),bool)
    for line,step,kinds,size in _GROVES:
        old |= _inside(line,trees[:,0],trees[:,2])
        x0,z0 = np.min(line,0);x1,z1 = np.max(line,0)
        for a,x in enumerate(np.arange(x0+1.5,x1,step)):
            for z in np.arange(z0+1.5+(a%2)*step*.5,z1,step):
                q = x+rng.uniform(-1.2,1.2),z+rng.uniform(-1.2,1.2)
                i,j = int((q[0]-X)/PIXEL),int((q[1]-Z)/PIXEL)
                if not _inside(line,*q) or max(road[j,i],walk[j,i])>70 or building[max(j-1,0):j+2,max(i-1,0):i+2].max()>40:continue
                kind = kinds[int(rng.integers(len(kinds)))]
                if 1127.5<q[1]<1141.5:continue  # view of the entrance
                out.append((*q,kind,rng.uniform(*size)))
    old |= _inside(_OPEN,trees[:,0],trees[:,2])
    # Old limes and maples in the strip of grass before nos. 7A and 11.
    old |= _inside([(-704.6,979.),(-698.6,979.),(-698.6,1051.),(-704.6,1051.)],trees[:,0],trees[:,2])
    for z in np.arange(983.,1049.,6.1):
        if 989.<z<995.5:continue
        out.append((-702.1+rng.uniform(-.3,.3),z+rng.uniform(-.7,.7),3 if rng.random()<.6 else 4,rng.uniform(.82,1.06)))
    # The view of that spruce from the street is open on the panorama.
    old |= _inside(_VIEW,trees[:,0],trees[:,2])
    # Spruce behind the far corner of no. 26: bearing from the panorama at
    # no. 24A, beside the dark crown of the aerial. Clear of the yard drive,
    # where the courtyard plans remove every trunk.
    out.append((-734.7,1244.7,2,1.05))
    return old,out


def outer_trees(trees,road,walk,building,X,Z,PIXEL,sample):
    trees = trees[~drop(trees)]
    rng = np.random.default_rng(11782)
    new = []
    for side in (-1,1):
        for s in np.arange(5. if side>0 else 7.,_S[-1]-6.,6.1):
            x,z = at(s+rng.uniform(-.8,.8),side*(6.7+rng.uniform(-.25,.35)))
            i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
            if max(road[j,i],walk[j,i])>110 or building[j,i]>50:continue
            if abs(complex(x+636.3,z-1832.6))<4.2:continue  # bus stop
            # Broad low maples, a lime now and then.
            new.append((x,z,4 if rng.random()<.72 else 3,rng.uniform(.84,1.08)))
    # No. 58 stands closer to the road than on the aerial, its row keeps to the kerb.
    for s in np.arange(97.,137.,5.4):
        x,z = at(s+rng.uniform(-.5,.5),-5.5)
        i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
        if road[j,i]>140 or any(abs(complex(x-a[0],z-a[1]))<4. for a in new):continue
        new.append((x,z,3,rng.uniform(.74,.86)))
    old,grove = _groves(trees,road,walk,building,X,Z,PIXEL,np.random.default_rng(20221))
    trees = trees[~old]
    new += grove
    print("Sadrieva 20 and 22: planted",len(grove),"removed",int(old.sum()),flush=True)
    x,z,kind,size = np.asarray(new).T
    yaw = rng.uniform(0,2*np.pi,len(x))
    print("Sadrieva south: planted",len(new),flush=True)
    trees = np.vstack((trees,np.column_stack((x,sample(x,z)-.13,z,kind,size,yaw)).astype("<f4")))
    trees = photo_griboedova.outer_trees(trees,road,walk,building,X,Z,PIXEL,sample)
    trees = photo_tolstogo.outer_trees(trees,road,building,X,Z,PIXEL,sample)
    return photo_koshevogo.outer_trees(trees,road,building,X,Z,PIXEL,sample)
