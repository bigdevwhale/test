"""Planting and pedestrian paving on Prospekt Lenina and 50 let Pobedy.
Along the cross avenue the longitudinal coordinate is metres from the oil
monument towards the memorial. Across is positive on the NE side.
"""
import numpy as np
from scipy.spatial import cKDTree
from centre import place,world

# Surveyed paving polygons in metres relative to u=310, v=0. Longitudinal
# axis from the ballet fountain to the oil monument. Keep in step with
# the clipped foreground paving in game/streets/avenues_memorials.gd.
# Surface codes: patterned tiles, checkerboard, flagstones, grey bricks.
SQUARE = [
    (1, [(-8.04,-7.41),(6.92,-7.41),(11.03,-1.92),(11.03,1.49),
         (7.53,5.31),(-5.41,5.31),(-8.04,1.49)]),
    (2, [(-14.79,-12.62),(-8.51,-19.58),(-1.88,-19.58),(-1.83,-17.42),
         (-4.08,-13.71),(-3.22,-9.41),(1.18,-7.25),(-7.96,-6.18)]),
    (2, [(2.41,3.98),(8.44,4.76),(11.17,8.35),(17.36,12.85),
         (11.62,17.33),(2.28,17.73),(-1.13,13.86),(.69,8.32)]),
    (3, [(-18.98,-2.16),(17.31,-2.16),(17.31,1.51),(-18.98,1.51)]),
    (3, [(-17.54,-16.83),(-6.19,-7.65),(-7.64,-5.88),(-18.99,-15.06)]),
    (3, [(5.52,-6.34),(16.04,-15.65),(17.52,-13.98),(7.0,-4.67)]),
    (3, [(8.15,4.87),(17.82,12.11),(16.5,13.87),(6.83,6.63)]),
    (3, [(-17.39,15.72),(-3.34,2.95),(-1.78,4.67),(-15.83,17.44)]),
    (4, [(-16.68,-6.045),(-13.39,-6.045),(-13.39,-5.69),(-7.98,-5.69),
         (-7.98,-4.64),(-13.39,-4.64),(-13.39,-4.18),(-16.68,-4.18)]),
]
# Narrow arms outside the foreground, towards the inner sidewalks.
SPURS = [
    ((-16.88,-14.85),(-30.66,-25.99)),
    ((15.19,-13.44),(29.27,-25.92)),
    ((16.01,12.1),(34.64,25.98)),
    ((-15.31,15.31),(-27.01,26.01)),
    ((-2.3,-18.48),(-1.9,-39.2)),
]


def radial(u, v, margin=0.):
    """Clear the three real aprons and the radiating paths under trees."""
    from shapely import Polygon, contains_xy, prepare
    route = np.zeros_like(u, dtype=bool)
    for _, coords in SQUARE:
        p = Polygon(coords).buffer(margin+.17 if margin else -.2, join_style=2)
        prepare(p)
        route |= contains_xy(p,u,v)
    for (a,b),(c,d) in SPURS:
        t = np.clip(((u-a)*(c-a)+(v-b)*(d-b))/((c-a)**2+(d-b)**2),0,1)
        route |= np.hypot(u-(a+(c-a)*t),v-(b+(d-b)*t))<1.17+margin
    # The east and west axial walks are narrower between the hedges.
    return route | (abs(v+.325)<(1.956+margin if margin else 1.71))


class Square:
    """The same aprons and paths for the fine 17 cm surface field. The one
    metre plan cannot follow a walk that is only a metre wide: it left grey
    stains beside the tiles and let the grass grow through them."""
    def __init__(self):
        from shapely import Polygon,LineString,box,affinity,union_all
        walk=[Polygon(p) for _,p in SQUARE]
        # The arms run on beyond the modelled tiles at the same width.
        walk+=[LineString([a,b]).buffer(1.13,cap_style=2) for a,b in SPURS]
        walk.append(box(-36.,-2.16,38.,1.51))
        zone=box(-35.6,-25.9,37.1,25.9)
        def town(g):
            return affinity.affine_transform(g,[.6843,.72918,-.72918,.6843,*world(310.,-133.)])
        walk=union_all(walk).intersection(zone)
        self.layers=dict(grass=town(zone.difference(walk)),gravel=Polygon(),walk=town(walk),
                         sand=Polygon(),sport=Polygon(),drive=Polygon(),parking=Polygon())


def victory(x,z):
    return .72235*(x-394.1)+.691525*(z-198.1), .691525*(x-394.1)-.72235*(z-198.1)
def position(d,k):
    return 394.1+.72235*d+.691525*k,198.1+.691525*d-.72235*k
def precinct(x,z):
    d,k=victory(x,z)
    return 55<d<791 and abs(k)<17.3

def grade(gx,gz,hgt,ht,stone,paved,dirt,x0,z0):
    # Local plazas, gently merged with the cross streets and sloping approaches.
    def terrace(a,b,w,r,m,total):
        distance=np.hypot(np.maximum(abs(a)-w,0),np.maximum(abs(b)-r,0))
        v=np.clip(1.-distance/m,0,1)
        hgt[sl]+=v*v*(3.-2*v)*(total-hgt[sl])
    sl=np.s_[int((320-z0)/2):,int((-270-x0)/2):int((318-x0)/2)]
    along,normal=place(gx[sl],gz[sl])
    for u,v,w,r in [(-93.5,0,7,5),(67.8,0,3.8,3),(126,0,4,3.7),(310.,0,20.41,21.13)]:
        terrace(along-u,normal+133-v,w,r,9,float(ht(*world(u,v-133))))
    sl=np.s_[int((204-z0)/2):int((817-z0)/2),int((395-x0)/2):int((1020-x0)/2)]
    d,k=victory(gx[sl],gz[sl])
    for center,radius,width,smooth in [(171,24.5,6.7,17),(317.5,12,10,12),(518.8,8,9,10),
                                       (587.,6,8,9),(642,6,6,7),(675,5,6,7),
                                       (708.7,6,6,8),(741,6,6,8),(775,6,6,7)]:
        terrace(d-center,k,radius,width,smooth,float(ht(*position(center,0))))

    sl=np.s_[330-z0:900-z0,-260-x0:305-x0]
    yy,xx=np.ogrid[sl]
    u,v=place(xx+x0,yy+z0)
    v+=133
    # Open paths through the tree canopy and transverse connections.
    c=(u>-181)&(u<422)&(abs(v)<26)
    lateral=(abs(u+4.77)<4.39)&(v>0)
    side=abs(v)
    route = side < np.select([u<-110,u<64,u<214,u<414],[5.3,5.48,7.82,0.],6.)
    # Narrow tiled walk between the hedges, the same band as at the memorials.
    # In step with game/streets/alley_paving.gd.
    route |= (abs(v+.325) < 1.71)&(u>=214)
    route |= (np.hypot(u+4.46,v) < 16.56)
    route |= (np.hypot((u+93.51)*.65,v)<9.93)
    route |= (np.hypot(u-68,v)<8.6) | (np.hypot(u-126,v)<10.3)
    for at in [-175,-115,-70,0,61,126,180,215,254,399]:
        route |= abs(u-at)<1.71
    affected = c & (u>275.1) & (u<347.18)
    route[affected] = radial(u[affected]-310.,v[affected])
    paved[sl][affected] = 0.
    stone[sl][c]=np.maximum(lateral[c],route[c])
    dirt[sl][c]=0.
    # Between Tukaya and Kuibysheva both roads run directly along the lawn.
    # Panoramas of May 2025 show a kerb, limes and a hedge, no pavement on
    # the side of the alley. Join the few cross paths to the kerb instead.
    side=(u>222)&(u<408)&(((v>-40.4)&(v<-26))|((v>=26)&(v<36.9)))
    link=(abs(u-254)<1.35)|(abs(u-399)<1.35)
    for (a,b),(p,q) in SPURS:
        link |= abs(u-310.-(a+(v-b)*(p-a)/(q-b)))<1.45
    stone[sl][side]=link[side]
    dirt[sl][side]=0.
    sl=np.s_[205-z0:819-z0,404-x0:1016-x0]
    yy,xx=np.ogrid[sl]
    d,k=victory(xx+x0,yy+z0)
    c=(d>55)&(d<799)&(abs(k)<14.6)
    route=(d<285)&(abs(k)<8.01)
    route |= (d>=285)&(d<545)&(abs(k)<5.47)
    route |= (d>=545)&(d<794)&(abs(k)<2.78)
    route |= (abs(k)<11.48)&(((d>300)&(d<332))|((d>508)&(d<536)))
    route |= (abs(k)<8.72)&(abs(d-171)<27)
    for i in [68,125,179,214,278,289,326,409,428,491,533,551,567,590,641,675,708,741,781]:
        route |= abs(d-i)<1.51
    for i in [590,643,675,708.7,741,776]:
        route |= np.maximum(abs(d-i),abs(k))<(9 if i==590 or i==776 else 7.31)
    # Keep a nearly continuous avenue, with short spurs at each display.
    route |= ((d>578)&(d<628)&(k<-4.)&(k>-11.3))
    stone[sl][c]=route[c]
    dirt[sl][c]=0.
    # No asphalt intrusion from generic side-street masks between intersections.
    no_car=c&(abs(k)<12.91)
    for i in [51,289,549,566,803]:
        no_car &= abs(d-i)>6.4
    paved[sl][no_car]=0

def plant(tr,bm,way,paved,wm,x0,z0,spots,bench):
    rng=np.random.default_rng(6259)
    u,v=place(tr[:,0],tr[:,1]);v+=133
    d,k=victory(tr[:,0],tr[:,1])
    tr=tr[~(((u>-182)&(u<419)&(abs(v)<37.5)) |
            ((d>57)&(d<797)&(abs(k)<15.7)))]
    special=[]
    def add(x,z,kind,scale,edge=True):
        j,i=int(z-z0),int(x-x0)
        if max(way[j,i],bm[j,i],wm[j,i])>.27:return
        if edge and np.any(paved[j-1:j+2,i-1:i+2]>.5):return
        special.append((x,z,kind,scale))
    for s in [-1,1]:
        # A regular inside row and an older, mixed, irregular outer row.
        for j,u in enumerate(np.arange(-177,418,6.64)):
            if abs(u+4)<18 or abs(u-350)<11:continue
            radius=7.65 if u<64 else 9.52 if u<211 else 5.37
            if abs(u+93.5)<12 or abs(u-126)<9 or abs(u-66)<7:radius=12.4
            kind=rng.choice([0,3,3,4,4,4,2]) if u<245 else rng.choice([3,3,4,2,2])
            add(*world(u,-133+radius*s),kind,rng.uniform(.92,1.22))
            if u>227 and abs(u-350)>17:
                for t in range(3):
                    add(*world(u-2.24+t*2.15,-133+4.7*s),7,rng.uniform(.19,.28),False)
        for j,u in enumerate(np.arange(-179,414,5.4)):
            for offset in [13.93,19.5,25.9,32.13]:
                v=-133+(offset+rng.uniform(-1.1,1.1))*s
                a=u+rng.uniform(-2.01,2.01)
                if (abs(a-350)<8 and offset<18) or (abs(a+5)<7 and s==1):continue
                kind=rng.choice([3,3,4,6,0,4,5,6,4]) if offset>18 else rng.choice([0,2,2,3,4,6])
                add(*world(a,v),kind,rng.uniform(.82,1.31))
        for u in [-46,-33,-25,19,24,39,83,98,133,158,235,257]:
            add(*world(u,-133+s*rng.uniform(11,14)),6,rng.uniform(1.13,1.28))
        # Two additional rows of blue and green spruce above the oil parterre.
        for u in np.arange(449.,626.,7.14):
            if any(abs(u-k)<4.7 for k in (468,520,584)):continue
            add(*world(u,-133+s*25.39),2,rng.uniform(.78,1.06))
        for j,d in enumerate(np.arange(66.,796.,6.62)):
            if abs(d-289)<10 or abs(d-316)<13 or abs(d-519)<13 or abs(d-556)<17:continue
            if d<285:
                add(*position(d,10.69*s),2,rng.uniform(.82,1.04),False)
            elif d<550:
                add(*position(d,8.94*s),2,rng.uniform(.95,1.3))
            else:
                add(*position(d,10.36*s),rng.choice([0,3,5,6]),rng.uniform(.61,.96))
    # Use the same clearance as the visible paving and the small paths.
    # Do this after the original rows so the rest of the city keeps the
    # established distribution on both sides of the avenue.
    points=np.asarray(special)
    x,y=place(points[:,0],points[:,1])
    path=(abs(x-310.)<36.) & (abs(y+133.)<30.)
    reject=(abs(x-310.)<20.1)&(abs(y+133.)<21.07)
    reject[path] |= radial(x[path]-310.,y[path]+133.,1.04)
    special=points[~reject].tolist()
    # Old apple trees and lilac bloom over the hedges of the narrow walk.
    # Only the species of the first row changes, the places stay.
    n=0
    for row in special:
        a,b=place(np.array([row[0]]),np.array([row[1]]))
        if 218<a[0]<415 and abs(abs(b[0]+133)-5.37)<.05:
            row[2]=7 if n%3==1 else 6
            row[3]=(1.02 if n%3==1 else 1.2)+.09*((n*7)%5-2)/2
            n+=1
    for u,v,kind,scale in [
        (-18.91,-8.66,4,1.08),(-15.27,-16.99,0,1.26),(-10.74,-20.56,0,.941),
        (-3.82,-21.02,0,1.08),(-.58,-16.08,0,1.03),(.88,-12.26,2,.81),
        (4.39,-16.37,3,1.07),(10.77,-16.29,4,.91),(17.96,-8.12,3,.94),
        (13.19,-4.56,3,1.16),(17.14,4.23,4,.88),(15.11,7.88,2,1.01),
        (15.22,18.32,2,1.21),(8.44,20.76,3,1.04),(2.73,19.77,0,1.11),
        (-3.91,17.92,0,.96),(-2.01,10.38,4,1.14),(-6.07,12.41,0,1.02),
        (-18.42,12.53,3,1.08),(-14.76,8.05,4,1.3),(-7.83,4.39,4,1.04),
        (-12.06,5.06,0,.87),(-13.98,-8.38,4,.98),(-19.67,-4.74,0,1.12)
    ]:
        add(*world(u+310.,v-133.),kind,scale)
    extras=np.asarray(special)
    clear=cKDTree([(r['x'],r['z']) for r in spots+bench]).query(extras[:,:2])[0]>1.8
    clear &= cKDTree(tr[:,:2]).query(extras[:,:2])[0]>1.4
    return np.vstack((tr,extras[clear]))
