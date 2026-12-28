"""The real stairs above the north-east corner of the first pond.

Plan: Yandex satellite (undated, tile level 19), +-1 m. Look: two panoramas of
25 May 2025, cars at 571.57,-71.72 and 597.62,-84.4. A straight flight between
two parapets, an orange post at its foot, a low wall of pale blocks from there
to the lower walk, paving with a grass island in front. The number of steps and
the height of the lawn above are estimates.
"""
import numpy as np
import shapely
from shapely import LineString,Polygon

FOOT=np.array((592.75,-109.1))
HEAD=np.array((598.1,-119.6))
WIDTH=3.7
RISERS=38
# Fieldstone wall, from the stairs to the side road. Cars at 627.9,-86 and
# 659.5,-85.4 see its foot 8.7 and 9.7 m away and its bend at the side road.
WALL=((595.,-107.3),(598.,-104.6),(602.1,-101.6),(606.1,-99.),(610.3,-96.9),(614.6,-95.4),(620.,-94.8),
      (632.,-94.7),(646.,-95.),(660.,-95.1),(671.,-94.7),(675.2,-95.5),(677.8,-98.2))
COURT=((578.4,-112.2),(584.,-111.8),(590.6,-110.6),(594.9,-108.4),*WALL[:-2],(676.,-94.6),(680.5,-92.5),(683.,-89.5),
       (679.,-89.6),(672.,-90.4),(660.,-90.6),(644.,-90.9),(628.,-91.5),(614.,-91.5),(606.,-91.),(600.,-91.),
       (588.,-91.4),(581.,-91.2),(577.6,-93.5),(578.2,-104.))
ISLAND=((588.,-95.4),(589.8,-99.6),(592.,-101.3),(596.8,-99.6),(600.8,-96.2),(600.6,-94.9),(594.6,-94.7))
LOWER=((580.,-92.5),(588.,-92.9),(600.,-92.9),(606.5,-93.2),(614.,-93.4),(628.,-93.1),(644.,-93.),(660.,-92.9),
       (672.,-92.5),(679.,-91.),(684.,-88.6))
UPPER=((598.4,-120.2),(596.8,-123.4),(592.8,-129.4),(586.6,-137.3),(579.2,-144.2),(570.,-147.9),(556.,-149.),
       (540.,-148.4),(528.,-149.2),(519.4,-151.))
# Between the lower walk and the kerb there is grass with birches (597.62,-84.4).
VERGE=((579.6,-90.7),(588.,-91.),(600.,-90.7),(605.8,-90.1),(614.,-90.8),(628.,-90.8),(644.,-90.2),(660.,-89.9),(672.,-89.7),(681.,-88.6),
       (681.,-83.2),(666.,-83.),(646.,-84.),(622.4,-83.),(613.,-79.),(597.,-77.),(583.,-73.5),(577.,-72.5),(572.8,-78.),(574.8,-84.),(577.6,-88.5))
LOW=-16.736
# The pitch by the wall. The older plan had it 12 m too far west, over the wall.
OLD=(624.6,-117.9)
PITCH=(635.5,-115.)
YAW=-.207
# Foot of the cage 0.6 deg below the horizon at 23 m and 2 deg above it at 17 m
# on the two panoramas: the pitch lies about 1.4 m lower than in the old plan.
PITCH_LEVEL=-10.8


def level(x):
    """The court rises evenly from the walk on the dam towards the street."""
    return np.interp(x,(580.5,603.,612.,628.,645.,660.,682.),(LOW,-14.15,-13.8,-13.65,-13.45,-13.3,-13.05))


def grade(gx,gz,hgt,x0,z0):
    part=np.s_[int((-134-z0)//2):int((-66-z0)//2),int((566-x0)//2):int((692-x0)//2)]
    x,z,h=gx[part],gz[part],hgt[part]
    p=shapely.points(x,z)
    court=Polygon(COURT)
    line=LineString(COURT[:5])
    wall=LineString(WALL)
    d=shapely.distance(court,p)
    near=shapely.get_coordinates(shapely.line_interpolate_point(court.exterior,shapely.line_locate_point(court.exterior,p)))
    base=level(near[:,0].reshape(x.shape))
    fresh=np.clip(h,base-.45*d,base+.04+.6*d)
    # The lawn starts at the top of the wall, a hedge stands on the joint.
    behind=(shapely.distance(wall,p)<d+.05)&(d>0)
    fresh=np.where(behind,np.minimum(h,base+.95*np.clip((d-.2)/1.4,0,1)+.75*np.maximum(d-1.6,0)),fresh)
    fresh=np.where(d<=0,level(x),fresh)
    k=np.clip((-86.4-z)/2.4,0,1)*np.clip((x-576.5)/2.5,0,1)*np.clip((688-x)/6.,0,1)
    fresh=h+(fresh-h)*k
    # An even verge between the walk and the kerb; the older ground had a hump
    # above the street. Everything around it stays, the inside is relaxed.
    hgt[part]=fresh
    free=shapely.contains(Polygon(VERGE),p)
    # North of the kerb only, the carriageway keeps its surface.
    kerb=np.interp(x,(572.,577.,581.,596.7,613.7,646.,666.,680.),(-72.,-75.2,-78.2,-83.4,-84.7,-86.,-84.9,-83.6))
    free&=z<kerb
    free[[0,-1]]=False;free[:,[0,-1]]=False
    for _ in range(300):
        mean=.25*(np.roll(fresh,1,0)+np.roll(fresh,-1,0)+np.roll(fresh,1,1)+np.roll(fresh,-1,1))
        fresh=np.where(free,mean,fresh)
    # The bed of the flight and the cut on both sides.
    lo,hi=float(level(FOOT[0])),float(sample(hgt,*HEAD,x0,z0))
    axis=HEAD-FOOT
    long=np.hypot(*axis)
    axis=axis/long
    u=(x-FOOT[0])*axis[0]+(z-FOOT[1])*axis[1]
    side=np.abs((x-FOOT[0])*axis[1]-(z-FOOT[1])*axis[0])
    run=lo+(hi-lo)*np.clip(u/long,0,1)
    bed=run-.3*np.clip(np.minimum(u+.2,long-u)/1.2,0,1)
    out=np.maximum(side-WIDTH*.5-.55,0)
    cut=np.where(out<=0,bed,np.clip(fresh,run-.75*out-.3,run+.12+.62*out))
    inside=(u>-.3)&(u<long+.5)
    done=np.where(inside,cut,fresh)
    # Flat ground under the slab at the head, then back to the lawn.
    k=np.clip((3.4-(u-long))/1.4,0,1)*np.clip((WIDTH*.5+2.2-side)/1.4,0,1)*(u>long-.2)
    hgt[part]=done+(hi-.05-done)*k
    return lo,hi


def plate(c,w,d):
    a,b=np.cos(YAW),np.sin(YAW)
    return Polygon([(c[0]+i*w*a-j*d*b,c[1]+i*w*b+j*d*a) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))])


def pitch(gx,gz,hgt,stone,paved,dirt,mask,x0,z0):
    """Move the terrace and the paved border of the pitch to the surveyed place."""
    old,new=(mask([list(plate(c,w,d).exterior.coords)[:4]]) for c,w,d in((OLD,22.,13.5),(PITCH,20.9,11.8)))
    court=mask([list(COURT)])
    stone[:]*=1.-mask([list(VERGE)])
    stone[:]=np.maximum.reduce([stone*(1.-old),new,court])
    for other in(paved,dirt):other*=1.-np.maximum(new,court)
    part=np.s_[int((-146-z0)//2):int((-88-z0)//2),int((604-x0)//2):int((674-x0)//2)]
    d=shapely.distance(plate(PITCH,21.6,12.4),shapely.points(gx[part],gz[part]))
    h=hgt[part]
    hgt[part]=np.where(d<=0,PITCH_LEVEL,np.clip(h,PITCH_LEVEL-.62*d,PITCH_LEVEL+.62*d))


def sample(hgt,x,z,x0,z0):
    a,b=(x-x0)/2,(z-z0)/2
    i,j=int(a),int(b)
    u,v=a-i,b-j
    return (hgt[j,i]*(1-u)+hgt[j,i+1]*u)*(1-v)+(hgt[j+1,i]*(1-u)+hgt[j+1,i+1]*u)*v


def model(lo,hi):
    return dict(foot=[*FOOT.tolist(),round(lo,3)],head=[*HEAD.tolist(),round(hi,3)],w=WIDTH,n=RISERS,
                wall=[[a,b,round(float(level(a)),3)] for a,b in WALL])
