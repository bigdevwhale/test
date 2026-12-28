"""Pedestrian connection at Prokhladny. Local v points down the first flight.
The two entrances, rest areas and bridges are based on September 2025 press
photos. Their dimensions and the small gully beneath the deck are estimated.
"""
import math
import numpy as np
from scipy.spatial import cKDTree

ORIGIN = (-253.61, -86.25)
ROT = .503
C,S = math.cos(ROT), math.sin(ROT)
# Center across, from, to, width, entrance level, exit level, step count.
# Each board, surface collider and handrail follows this same schedule.
WALK = [
    (0,1.58,2.18,1.94,7.68,7.68,0),
    (0,2.18,4.16,1.94,7.68,6.69,6),
    (0,4.16,5.94,1.94,6.69,6.69,0),
    (0,5.94,9.57,1.94,6.69,4.875,11),
    (.63,9.57,15.38,4.86,4.875,4.875,0),
    (0,15.38,18.68,1.84,4.875,3.225,10),
    (0,18.68,20.46,1.84,3.225,3.225,0),
    (0,20.46,23.76,1.84,3.225,1.575,10),
    (0,23.76,28.28,1.84,1.575,1.575,0),
    (-.48,28.28,33.94,4.24,1.575,1.575,0),
    (0,33.94,37.57,1.81,1.575,3.39,11),
    (0,37.57,39.12,1.81,3.39,3.39,0),
]
# Side entrances from the upper promenade, steps descend toward the middle.
WINGS = [(4.91,2.95,7.68,7.68,0),(2.95,.97,7.68,6.69,6)]
# Two mature trunks retained inside the lower platform.
OPENING = (-1.71,31.065,1.39,3.03)
FULL = dict(origin=ORIGIN,rotation=ROT,walk=WALK,wings=WINGS,opening=OPENING)

def xy(u,v):
    return ORIGIN[0]+u*C+v*S, ORIGIN[1]-u*S+v*C

def local(x,z):
    return C*(x-ORIGIN[0])-S*(z-ORIGIN[1]), S*(x-ORIGIN[0])+C*(z-ORIGIN[1])

def channel(u):
    return 26.32-.072*u+.53*np.sin(.29*u)

def smooth(x):
    x=np.clip(x,0.,1.)
    return x*x*(3-2*x)

def grade(gx,gz,hgt,stone,paved,dirt,mask,x0,z0):
    # The DEM averages tree tops and misses the narrow bottom of the ravine.
    # Join the surveyed public path at both ends without changing Chkalova.
    ix=np.s_[int((-109-z0)//2):int((-23-z0)//2),int((-292-x0)//2):int((-191-x0)//2)]
    u,v=local(gx[ix],gz[ix])
    h=hgt[ix]
    levels=np.interp(v,[r[1] for r in WALK]+[WALK[-1][2]],[r[4] for r in WALK]+[WALK[-1][5]])
    wing=np.interp(abs(u),[0,.97,2.95,4.91],[6.69,6.69,7.68,7.68])
    h+=smooth((12-abs(u))/7)*smooth((v+5)/4)*smooth((6-v)/4)*(7.635-h)
    ramp=smooth((4.-abs(u))/3)*smooth((v-1.6)/2.)
    depth=.385+.37*smooth((v-12)/9)*smooth((38-v)/6)
    bed=levels-depth
    # Soil curves away from the head of the stairs. The side stairs are
    # shallower at the outer edge, supported by two pairs of piers.
    start=7.575-ramp*(7.575-bed)
    start=np.minimum(start,7.575-smooth((2.3-abs(v-5.05))/1.4)*(7.92-wing))
    mix=smooth((v-4.1)/3.45)
    relief=start*(1.-mix)+bed*mix
    dist=abs(u)-.8*smooth((v-7)/3)*smooth((17-v)/2.)
    w=smooth((9.3+6*smooth((v-13)/9)-dist)/9.3)
    w=np.maximum(w,smooth((6.72-dist)/2.12))
    w*=smooth((v+1.6)/2.74)*smooth((42.51-v)/4.3)
    h+=(relief-h)*w
    # Keep the ground clear of the leading edge of each tread even after
    # interpolation on the 2 m height grid. Feather the stair wings back
    # into the verge rather than leaving a step off the asphalt.
    h-=.215*smooth((3.2-abs(u))/1.61)*smooth((v-1.42)/2)*smooth((6.72-v)/2.)
    end=smooth((2.26-abs(abs(u)-5.49))/1.46)*smooth((3.2-abs(v-4.9))/1.37)
    h+=(7.568-h)*end
    # Blend the bed of the little watercourse well into the wooded banks.
    bank=abs(v-channel(u))
    base=.21-.008*u
    valley=base+.23*np.maximum(0.,bank-.46)**1.39+.024*abs(u)
    h+=smooth((24.-abs(u))/12)*np.minimum(.0,valley-h)
    h+=(3.318-h)*smooth((2.4-abs(v-39.7))/1.8)*smooth((5-abs(u))/2.6)
    from shapely import LineString,Polygon
    def mark(poly,field):
        np.maximum(field,mask([list(poly.exterior.coords)]),out=field)
    # Access from the dead end of Chkalova and a pair of flares in the park.
    walk=LineString([xy(0,37.65),xy(0,39.94),(-231.3,-50.35),(-225.2,-50.46),(-216.13,-48.55)])
    mark(walk.buffer(1.11,quad_segs=5),dirt)
    for side in (-1,1):
        lead=[xy(3.94*side,4.94),xy(5.43*side,3.97),xy(6.*side,2.57),xy(6.6*side,.06)]
        mark(LineString(lead).buffer(1.043,quad_segs=5),stone)
    # Suppress grass blades on the stairs, leave a living floor underneath.
    for a,b,w in [(1.74,9.57,1.96),(9.43,15.41,4.96),(15.39,28.32,1.86),
                  (28.2,33.96,4.26),(33.94,39.,1.89)]:
        off=.63 if a==9.43 else -.48 if a==28.2 else 0
        mark(Polygon([xy(u+off,v)for u,v in [(-w/2,a),(w/2,a),(w/2,b),(-w/2,b)]]),dirt)
    mark(LineString([xy(-5,5.05),xy(5,5.05)]).buffer(.855),dirt)

def plants(tr,way,bm,x0,z0):
    u,v=local(*tr[:,:2].T)
    affected=((v>0)&(v<42.)&(abs(u)<8.6))|((v>35.)&(v<55.)&(abs(u)<14.))
    centre=np.flatnonzero(~affected)
    keep=tr[centre]
    anchors=[(-1.653,30.36,0,1.33),(-1.568,31.78,4,1.392),
             (-3.82,11.87,4,1.22),(5.83,14.18,0,1.218),
             (5.91,9.13,3,1.31),(5.4,16.05,4,1.47),
             (-3.29,18.53,0,1.43),(2.84,20.31,5,1.316),
             (4.03,29.03,3,1.144),(-4.18,29.6,4,1.24),
             (-3.7,34.41,3,1.438),(3.8,36.03,4,1.359),
             (3.57,24.05,0,1.41),(-2.87,24.07,0,1.28)]
    rng=np.random.default_rng(74511)
    fixed=cKDTree(keep[:,:2])
    planted=[(*xy(a,b),k,s) for a,b,k,s in anchors]
    for j in range(512):
        a,b=rng.uniform(-9.42,9.42),rng.uniform(2.4,40.44)
        x,z=xy(a,b)
        i,k=int(z-z0),int(x-x0)
        if way[i,k]>.16 or bm[i,k]>.04:continue
        if abs(a)<(6.19 if b<7.6 else 5.665 if b<16.2 else 4.12 if 27<b<34.79 else 2.45):continue
        if abs(b-channel(a))<1.46:continue
        kind=int(rng.choice([9,9,10,9,3,4,0,9,9]))
        near=1.27 if kind==9 else 2.771
        if fixed.query([x,z])[0]<near:continue
        if any((x-q[0])**2+(z-q[1])**2<near*near for q in planted):continue
        planted.append((x,z,kind,rng.uniform(.8,1.47) if kind!=9 else rng.uniform(.72,1.22)))
    return np.vstack((keep,planted))
