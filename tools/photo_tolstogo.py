"""Tolstogo between Sadrieva and Shashina, and Shashina 74.

Panoramas of 25 May 2025: av_s1187, n1, n2, p0, av_s1112p1, x1,
atmos_s1178_b2 and, for Shashina 74, ks_sh74 and av_s1140n0. The kerb, the
trodden path, the pole and the grass are drawn by tolstogo_street.gd.
"""
import numpy as np
import photo_dostoevskogo as corner

AXIS = [(-446.68,2080.41),(-407.19,2051.3),(-363.36,2016.52),(-296.1,1964.16),(-263.99,1940.08)]
_C = [complex(*p) for p in AXIS]
_S = np.r_[0.,np.cumsum([abs(b-a) for a,b in zip(_C,_C[1:])])]


def at(s,n):
    """s metres from Sadrieva to Shashina, n positive towards no. 8."""
    i = int(np.clip(np.searchsorted(_S,s,"right")-1,0,len(_C)-2))
    t = (_C[i+1]-_C[i])/abs(_C[i+1]-_C[i])
    q = _C[i]+t*(s-_S[i])+1j*t*n
    return q.real,q.imag


def place(q):
    """Station and offset of a point, or None away from the street."""
    if not (-470.<q.real<-250. and 1920.<q.imag<2100.):return None
    best = None
    for a,b,s in zip(_C,_C[1:],_S):
        t = (b-a)/abs(b-a)
        d = (q-a)/t
        u = min(max(d.real,0.),abs(b-a))
        far = abs(d-u)
        if best is None or far<best[0]:best = far,s+u,d.imag
    return best


def _band(s0,s1,n0,n1):
    ss = np.linspace(s0,s1,max(2,int((s1-s0)/6.)))
    return [at(s,n0) for s in ss]+[at(s,n1) for s in ss[::-1]]


def kerbless(q):
    """The kerb of this street is drawn as one line with round corners."""
    if any(bool(_inside(v,q.real,q.imag)) for v in corner._VERGES):return True
    p = place(q)
    return p is not None and p[0]<7. and 6.<p[1]<_S[-1]-6.


# Open lawns on the photographs.
_FRONT63 = [(-489.,1991.),(-480.,1990.),(-436.,2050.),(-447.,2066.),(-455.,2066.),(-495.,2012.)]


def _inside(line,x,z):
    out = np.zeros(np.shape(x),bool)
    for (x0,z0),(x1,z1) in zip(line,line[1:]+line[:1]):
        if z0!=z1:out ^= ((z0>z)!=(z1>z))&(x<(x1-x0)*(z-z0)/(z1-z0)+x0)
    return out


# Lawn before the gable of Dostoevskogo 11, av_s1144n0.
_FRONT11 = [(-50.,1932.),(-37.,1921.),(-63.,1887.),(-55.,1876.),(-14.,1928.),(-20.,1941.),(-36.,1957.),(-51.,1942.)]

# Tolstogo past no. 12: a meadow and no trees at the kerb, av_s1187n3 and p1.
_EAST = [complex(-267.4,1935.6),complex(-166.8,1860.9),complex(-93.5,1806.)]


def _meadow(x,z):
    out = np.zeros(np.shape(x),bool)
    for a,b in zip(_EAST,_EAST[1:]):
        t = (b-a)/abs(b-a)
        d = ((x-a.real)+1j*(z-a.imag))/t
        out |= (d.real>-1.)&(d.real<abs(b-a)+1.)&(abs(d.imag)<13.)&(x>-178.)&(x<-101.)
    return out


def move_road(nodes):
    """300-letiya Kuzbassa meets Dostoevskogo 16 m nearer to no. 11: the road
    leaves the camera of av_s1144n0 at -28 degrees, close on its right."""
    for i,q in {8828158026:(-17.,1934.06),8828158025:(-26.8,1943.6)}.items():
        if i in nodes:nodes[i] = complex(*q) if isinstance(nodes[i],complex) else q


def bare(q):
    """No slabs of the pavement here, the kerb stays."""
    return bool(_inside(corner._SLABS,q.real,q.imag))


def clear_sight(q):
    if bool(_inside(corner._LAWN,q.real,q.imag)|_inside(corner._SOUTH,q.real,q.imag)):return True
    if bool(_inside(_FRONT63,q.real,q.imag)|_inside(_FRONT11,q.real,q.imag)|_meadow(q.real,q.imag)):return True
    p = place(q)
    return p is not None and 7.<p[1]<206. and (-9.5 if p[1]>48. else 3.)<p[2]<(19. if p[1]>48. else 14.)


# The trees that stood in front of no. 63, now north of it at the same verge,
# and the ones from the lawn of no. 8, now in its yard. Places estimated.
_TREES = [
    (-512.4,1963.2,3,.86),(-518.6,1954.8,4,.8),(-524.4,1946.6,4,.84),
    (-62.,1961.,4,.8),
    # Spruce and maple among the young pines of av_s1187p1, bearing from the
    # picture; the pines are drawn by game/streets/tolstogo_street.gd.
    *[(-126.56+r*np.sin(np.radians(-61.27)+(u-250.)/242.),1834.91-r*np.cos(np.radians(-61.27)+(u-250.)/242.),k,s)
      for u,r,k,s in ((327.,29.,2,.7),(352.,30.,4,.4))],
    (-333.,2066.,5,.7),(-324.,2059.,5,.6),(-309.,2061.,6,.7),(-342.,2075.,6,.65),(-296.,2050.,4,.6),
]


def outer_walks(road,walk,trail,mask):
    """Grass up to the walls and the kerb, one narrow path on the south side."""
    gone = mask([_band(6.,_S[-1]-7.,3.,10.2),_band(6.,_S[-1]-7.,-10.2,-3.),_band(48.,206.,9.,17.4)],[])
    # The slope before the pink block and the lawn of no. 63 have no paving.
    hill = mask([[(-512.,2008.),(-506.,2004.),(-452.,2079.),(-463.,2090.),(-492.,2102.),(-497.,2097.),(-466.,2077.)]],[])
    gone = np.maximum(gone,hill)
    # Grass to the kerb before Dostoevskogo 11 and on the bend of Kazanskaya.
    gone = np.maximum(gone,mask([[(-48.,1950.),(-42.,1957.),(-16.,1932.),(-22.,1924.)],[(842.,1992.),(884.,2001.),(896.,1984.),(884.,1976.),(866.,1985.)]],[]))
    gone = np.maximum(gone,mask(corner._VERGES+[corner._SLABS],[]))
    # Lawn between the gable of no. 6 and the round kerb of its drive.
    lawn = mask([[(-409.9,2057.),(-407.4,2055.2),(-405.2,2055.3),(-404.,2056.9),(-402.6,2060.),(-399.8,2065.6),(-403.1,2066.),(-416.,2075.2),(-418.,2063.)]],[])
    np.minimum(road,255-lawn,out=road)
    walk[gone>90] = 0
    trail[gone>90] = 0


def outer_trees(trees,road,building,X,Z,PIXEL,sample):
    x,z = trees[:,0],trees[:,2]
    old = _inside(_FRONT63,x,z)
    old |= _inside(_band(48.,206.,2.,18.6),x,z)|_inside(_band(7.,48.,2.,13.),x,z)
    old |= _inside(_FRONT11,x,z)|_meadow(x,z)
    new = []
    old |= _inside(corner._SOUTH,x,z)
    # The picture has young pines instead of the spruces of the general planting.
    old |= (trees[:,3]==2)&(np.hypot(x+126.56,z-1834.91)<70.)&(((x+126.56)*-.877+(z-1834.91)*-.481)>12.)
    old |= _inside(corner._LAWN,x,z)|_inside(corner._BEND,x,z)
    for a,b,kind,size in _TREES+corner.TREES:
        i,j = int((a-X)/PIXEL),int((b-Z)/PIXEL)
        if road[j,i]>110 or building[j,i]>60:
            print("Tolstogo: no room at",a,b,flush=True)
            continue
        new.append((a,b,kind,size))
    a,b,kind,size = np.asarray(new).T
    yaw = np.random.default_rng(1187).uniform(0,2*np.pi,len(a))
    print("Tolstogo: planted",len(new),"removed",int(old.sum()),flush=True)
    return np.vstack((trees[~old],np.column_stack((a,sample(a,b)-.13,b,kind,size,yaw)).astype("<f4")))


# Ground at the pink block: 2.7 m above the crossing on av_s1112p1 (pitch 1
# degree), not 4 m, and an even slope from the walls to the carriageway.
Y65 = 54.75
_WALL65 = [(-510.7,2012.4),(-464.1,2076.8),(-492.7,2097.5)]
_ROAD65 = [(-526.,1969.),(-468.,2051.),(-454.,2071.),(-446.7,2080.4),(-470.,2099.),(-496.,2106.),(-518.,2120.)]


def _near(line,x,z):
    """Distance to a line and the nearest point on it."""
    far = np.full(np.shape(x),1e9)
    px,pz = np.zeros(np.shape(x)),np.zeros(np.shape(x))
    for (x0,z0),(x1,z1) in zip(line,line[1:]):
        dx,dz = x1-x0,z1-z0
        k = np.clip(((x-x0)*dx+(z-z0)*dz)/(dx*dx+dz*dz),0.,1.)
        a,b = x0+k*dx,z0+k*dz
        d = np.hypot(x-a,z-b)
        less = d<far
        far = np.where(less,d,far)
        px,pz = np.where(less,a,px),np.where(less,b,pz)
    return far,px,pz


def _sample(grid,x,z):
    i,j = np.floor(x).astype(int),np.floor(z).astype(int)
    u,v = x-i,z-j
    return (grid[j,i]*(1-u)+grid[j,i+1]*u)*(1-v)+(grid[j+1,i]*(1-u)+grid[j+1,i+1]*u)*v


def ground(terrain,X,Z,step):
    i0,i1 = int((-524.-X)//step),int((-444.-X)//step)+1
    j0,j1 = int((2004.-Z)//step),int((2116.-Z)//step)+1
    z,x = np.mgrid[j0:j1,i0:i1].astype(float)
    x,z = x*step+X,z*step+Z
    patch = terrain[j0:j1,i0:i1]
    wall,_,_ = _near(_WALL65,x,z)
    road,px,pz = _near(_ROAD65,x,z)
    edge = _sample(terrain,(px-X)/step,(pz-Z)/step)
    block = [(-510.7,2012.4),(-464.1,2076.8),(-492.7,2097.5),(-539.3,2033.1)]
    # Slope between the walls and the edge of the road, 3.2 m from the axis.
    run,rest = np.maximum(0.,wall-1.4),np.maximum(0.,road-3.4)
    k = run/np.maximum(run+rest,.01)
    k = k*k*(3.-2.*k)*.5+k*.5
    goal = (Y65-.1)*(1.-k)+(edge+.12)*k
    out = ~_inside(block,x,z)&(road>3.)&(wall<26.)
    # Only the sides towards Sadrieva and the crossing.
    side = np.clip((x-(-510.7)+(z-2012.4)*.7236-2.)/6.,0.,1.)
    patch += np.where(out,(goal-patch)*side,0.)
    gable6(terrain,X,Z,step)
    lawn11(terrain,X,Z,step)
    shashina(terrain,X,Z,step)


# Dostoevskogo 11: foot of the walls .45 m under the camera of av_s1144n0, an
# even lawn from there to both roads.
Y11 = 24.7
_BOX11 = (-54.8199,1910.0912,20.006,7.175,.9158)
_ROAD11 = [(-93.5,1806.),(-64.8,1844.9),(-17.,1934.06),(-26.8,1943.6),(-37.6,1954.1)]


def lawn11(terrain,X,Z,step):
    i0,i1 = int((-92.-X)//step),int((-8.-X)//step)+1
    j0,j1 = int((1872.-Z)//step),int((1956.-Z)//step)+1
    z,x = np.mgrid[j0:j1,i0:i1].astype(float)
    x,z = x*step+X,z*step+Z
    patch = terrain[j0:j1,i0:i1]
    a,b,w,d,t = _BOX11
    c,s = np.cos(t),np.sin(t)
    o = np.hypot(np.maximum(abs((x-a)*c+(z-b)*s)-w,0.),np.maximum(abs((z-b)*c-(x-a)*s)-d,0.))
    road,_,_ = _near(_ROAD11,x,z)
    k = np.clip((o-1.4)/12.,0.,1.)
    k = np.maximum(k,np.clip(1.-(road-3.4)/5.,0.,1.)*np.clip((o-1.4)/3.,0.,1.))
    goal = (Y11-.1)*(1.-k)+patch*k
    patch += goal-patch


# Gable of Tolstogo 6: an even lawn climbs from the wall to the kerb, without
# the hump that hid the red shed. av_s1187p0, camera set by both wall corners.
_GABLE6 = [(-416.,2075.17),(-403.12,2065.91)]


def gable6(terrain,X,Z,step):
    i0,i1 = int((-440.-X)//step),int((-392.-X)//step)+1
    j0,j1 = int((2044.-Z)//step),int((2092.-Z)//step)+1
    z,x = np.mgrid[j0:j1,i0:i1].astype(float)
    x,z = x*step+X,z*step+Z
    patch = terrain[j0:j1,i0:i1]
    (ax,az),(bx,bz) = _GABLE6
    n = np.hypot(bx-ax,bz-az)
    ux,uz = (bx-ax)/n,(bz-az)/n
    s,o = (x-ax)*ux+(z-az)*uz,(x-ax)*uz-(z-az)*ux
    road,px,pz = _near(AXIS,x,z)
    edge = _sample(terrain,(px-X)/step,(pz-Z)/step)
    run,rest = np.maximum(0.,o-2.6),np.maximum(0.,road-3.4)
    k = run/np.maximum(run+rest,.01)
    goal = 45.4*(1.-k)+(edge+.1)*k
    fade = np.clip((s+7.)/6.,0.,1.)*np.clip((n+4.-s)/4.,0.,1.)
    out = (o>.2)&(o<16.)&(road>3.)
    patch += np.where(out,np.minimum(goal-patch,0.)*fade,0.)


# Shashina 74: a shop storey towards the avenue, the drive and the ground at
# the yard doors climb. Corner 2.85 m to the band, eaves about 8.7 m.
Y74 = 50.8


def shashina(terrain,X,Z,step):
    i0,i1 = int((-540.-X)//step),int((-470.-X)//step)+1
    j0,j1 = int((1604.-Z)//step),int((1676.-Z)//step)+1
    z,x = np.mgrid[j0:j1,i0:i1].astype(float)
    x,z = x*step+X,z*step+Z
    patch = terrain[j0:j1,i0:i1]
    # Drive between nos. 72 and 74: 1.2 m higher 27 m from the avenue.
    drive = np.interp(x,[-530.,-512.,-491.,-474.],[50.1,49.7,49.1,48.0])
    k = np.clip((z-1612.)/18.,0.,1.)*np.clip((1640.-z)/2.+1.,0.,1.)*np.clip((-472.-x)/4.,0.,1.)*np.clip((x+538.)/12.,0.,1.)
    # The yard of no. 72 keeps its level next to the walls.
    k = np.where((x>-499.)&(z<1630.),k*np.clip((-491.-x)/8.,0.,1.),k)
    patch += np.maximum(0.,drive-patch)*k
    # Bank at the long walls, from the second window to the west.
    bank = np.interp(x,[-514.,-488.,-481.,-476.],[50.35,50.25,49.2,48.1])
    near = np.clip(1.-np.maximum(abs(z-1646.)-7.4,0.)/6.,0.,1.)*np.clip((x+528.)/12.,0.,1.)*np.clip((-470.-x)/3.,0.,1.)
    patch += (bank-patch)*near
