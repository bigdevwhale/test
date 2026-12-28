"""Terraces adjoining the Gorky Park summer stage.

Aerial footprints and a 2020 winter photograph register the two roofs,
the curved edge of the clearing and the equipment between the rides and
the clearing. See docs/estrada.md for limits of the reconstruction.
"""
import math
import numpy as np
import shapely
from shapely import Point, LineString, Polygon
from shapely.affinity import rotate, translate

STAGE=(120.751,-208.99)
HALL=(106.69,-198.78)
SWING=(73.32,-243.08)
HUT=(68.37,-249.81)
CAT=(75.13,-237.56)
LAWN=(107.74,-211.74)
BENCH_TREES=[(114.07,-229.52),(103.71,-229.66)]
# A round bench has an open centre. Only the two benches either side
# of the camera in the November photograph are built around trees.
RINGS=[*BENCH_TREES,(107.78,-232.28),(111.35,-234.97)]
WALL=[(93.99,-250.22),(95.73,-249.59),(96.84,-248.57),(98.85,-246.74),
      (100.67,-246.13),(102.09,-245.4),(103.63,-243.58),(105.49,-242.53),
      (109.72,-240.38),(110.61,-238.87),(111.42,-238.37),(114.76,-236.8),
      (116.19,-235.35)]
WALK=[(85.81,-237.66),(82.87,-239.27),(79.58,-241.72),(76.29,-243.93),
      (75.18,-246.71),(70.33,-248.73),(67.29,-247.18)]

def pad(c,w,d,a=0.):
    return translate(rotate(shapely.box(-w/2,-d/2,w/2,d/2),a,use_radians=True),*c)

def local(p,a,x,z):
    co,si=math.cos(a),math.sin(a)
    return (p[0]+x*co-z*si,p[1]+x*si+z*co)

def no_grass():
    """Ground obstructions in metres. Callers handle texture margins."""
    bar=(230.8,-201.3)
    a=-math.pi*.5-.045
    hut=(312.,-208.)
    b=.36
    cafe=(71.69,-346.17)
    def rect(p,rot,x,z,w,d):
        return pad(local(p,rot,x,z),w,d,rot)
    return [
        # Restaurant stairs and landings. Keep the two planted strips.
        rect(bar,a,0.,-.35,3.396,2.8),
        rect(bar,a,0.,3.60,2.38,5.1),
        rect(bar,a,-.642,7.815,4.448,3.33),
        rect(bar,a,-1.26,11.555,2.917,4.15),
        rect(bar,a,0.,-10.87,14.61,18.3),
        rect(bar,a,10.,-12.47,6.31,15.46),
        # Access to all three cycles is bare soil, not meadow grass.
        rect(hut,b,0.,1.488,8.38,6.213),
        LineString([(312.49,-203.82),(307.,-203.9),(298.,-204.5),(295.,-203.)]).buffer(1.11),
        rect(cafe,.669,0.,1.46,11.28,14.124),
        rect(cafe,.669,6.985,5.16,2.74,3.68),
        LineString([(WORK[0],WORK[1]),(79.41,-333.01)]).buffer(1.129),
        pad(STAGE,14.14,5.64,2.214297),
        pad(HALL,9.21,7.22,3.654),
        pad((97.75,-208.35),9.03,4.9,3.78),
        pad((88.22,-218.82),9.72,2.661,4.11),
        *[Point(x,z).buffer(1.82) for x,z in RINGS],
        pad(SWING,3.722,2.78,-1.456),
        pad(HUT,2.92,1.99,-1.227),pad(CAT,4.92,1.39,-3.527),
        LineString(WALK).buffer(.78),
        pad((48.5,-302.1),5.88,4.7,.553),
    ]

WORK=local((71.69,-346.17),.669,8.32,5.16)

SNACK=[(112.29,-209.64),(108.44,-206.4),(104.15,-205.94),(101.48,-203.14),
       (99.84,-198.58),(99.84,-192.46),(101.24,-186.71),(103.26,-173.74),
       (97.25,-150.47),(91.72,-117.05)]

RETURN=[(137.,-200.68),(133.61,-202.54),(132.17,-206.05),(131.5,-211.83),
        (129.92,-216.84),(123.68,-219.33),(115.27,-223.71),(105.71,-220.96)]

def lanes(roads):
    # The lane bends to the west of the house. Share these actual
    # centreline points with the fine paving mask and the heightfield.
    import park_family
    for road in roads:
        if road["id"]=="fair_snack":
            road["pts"]=park_family.spline(SNACK)
        if road["id"]=="fair_axis":
            road["pts"]=park_family.spline([(112.29,-209.64),(109.08,-215.54),*park_family.COMMON[1:]])
        if road["id"]=="terrace_return":
            road["pts"]=[p for p in road["pts"] if p[0]>138.]+park_family.spline(RETURN)

def place(gx,gz,hgt,stone,paved,dirt,x0,z0):
    """Fit the lower edge after the neighbouring pond grades have run."""
    roi=(gx>=36.)&(gx<=144.)&(gz>=-313.)&(gz<=-165.)
    x,z=gx[roi],gz[roi]
    h=hgt[roi].copy()
    pts=shapely.points(np.column_stack((x,z)))
    def smooth(k):
        q=np.clip(k,0.,1.)
        return q*q*(3.-2.*q)
    def grade(shape,alt,step=5.,margin=.53):
        weight=1.-smooth((shapely.distance(pts,shape)-margin)/step)
        h[:]=h+(alt-h)*weight
    apron=shapely.union_all([
        pad(STAGE,14.38,6.27,2.214297),
        pad(HALL,9.9,7.62,3.654),
        pad((97.75,-208.35),9.22,5.16,3.78),
        Polygon([(86.,-222.87),(90.7,-225.91),(116.4,-221.3),
                 (120.1,-217.61),(117.93,-204.18),(109.62,-197.64),
                 (102.73,-200.74),(92.44,-208.18),(86.,-216.3)])])
    grade(apron,14.01,7.95,1.39)
    # Continuous crossfall towards the lower dance floor. Do not leave
    # a ridge across the detour at the east edge of the ride terrace.
    grove=smooth((z+259.)/10.)*smooth((-z-218.)/13.)*smooth((x-60.)/9.)*smooth((90.-x)/3.2)
    transition=19.923-.046*(z+244.)
    h[:]+=(transition+(14.01-transition)*smooth((x-74.3)/13.7)-h)*grove
    grade(pad(SWING,4.32,2.95,-1.456),19.899,4.6,.64)
    grade(pad(HUT,3.91,2.38,-1.227),20.055,3.64,.52)
    grade(pad(CAT,5.12,1.85,-3.527),19.321,3.1,.42)
    # Short row of seats beside the later ticket kiosk.
    grade(pad((48.5,-302.1),5.88,4.7,.553),22.39,3.19,.47)
    grade(pad((51.46,-306.72),4.97,3.86,-.987),22.267,1.88)
    def lane(points,altitudes,apron_width,blend):
        line=LineString(points)
        walk=shapely.line_locate_point(line,pts)
        stops=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
        grade(line,np.interp(walk,stops,altitudes),blend,apron_width)
    # Share a common y at the fork. The upper branch was dropping by
    # almost five metres across a single 5 m section.
    lane([(61.43,-265.53),(73.3,-262.95),(80.37,-260.05),(86.2,-255.9),
          (90.13,-248.23),(94.65,-236.08),(97.76,-231.14)],
         [21.81,20.43,19.12,17.92,16.22,14.01,14.01],2.08,5.63)
    lane([(87.17,-284.04),(88.14,-272.27),(88.53,-267.56),(86.2,-255.9),
          (90.13,-248.23),(94.65,-236.08)],
         [21.82,21.19,20.31,17.92,16.22,14.01],1.82,4.62)
    lane([(66.91,-242.3),(68.63,-237.14),(77.75,-229.66),(87.91,-225.05),(92.15,-223.71)],
         [19.78,19.28,16.88,14.52,14.01],1.68,4.31)
    lane(RETURN[:6],[9.57,10.31,11.38,12.62,13.83,14.01],1.61,4.23)
    grade(pad(STAGE,14.04,5.46,2.214297),14.01,2.91,.73)
    lane(SNACK[3:9],[14.01,14.01,12.76,11.38,8.35,4.52],1.61,4.11)
    grade(pad(CAT,5.12,1.85,-3.527),19.321,2.1,.42)
    hgt[roi]=h
    # Traffic polish on hard-packed ground inside the fence and by the
    # swing. Keep the actual asphalt lanes and forest textures unchanged.
    for q in no_grass():
        x1,z1,x2,z2=q.bounds
        if x1<290 and not (61<x1<83 and -258<z1<-230):continue
        xa,za,xb,zb=math.floor(x1)-1,math.floor(z1)-1,math.ceil(x2)+1,math.ceil(z2)+1
        zz,xx=np.mgrid[za:zb,xa:xb]
        patch=np.s_[za-z0:zb-z0,xa-x0:xb-x0]
        np.maximum(dirt[patch],shapely.contains_xy(q.buffer(.238),xx,zz)*.914,out=dirt[patch])

def plant(tr,way,x0,z0):
    """Thin local generated undergrowth without touching the old courses."""
    x,z=tr[:,:2].T
    roi=((x>36)&(x<137)&(z>-366)&(z<-185))|((x>229)&(x<252)&(z>-205)&(z<-181))
    trees=tr[roi].copy()
    x,z,k,scale=trees.T
    keep=np.ones(len(x),dtype=bool)
    def clear(shape):
        keep[shapely.contains_xy(shape,x,z)]=False
    clear(shapely.union_all(no_grass()).buffer(.68))
    # Window beside the café door reflects the wheel just above the roof
    # of the bumper cars. Remove the six dense crowns in that narrow view.
    clear(LineString([(71.87,-339.13),(65.7,-328.28),(20.34,-251.68)]).buffer(4.23))
    clear(LineString([(63.04,-340.57),(46.53,-298.31)]).buffer(2.94))
    clear(Polygon([(59.4,-249.51),(68.74,-254.07),(75.14,-251.45),
                   (80.03,-246.76),(79.62,-239.97),(72.4,-234.66),(59.85,-233.7)]))
    clear(pad((78.84,-237.88),7.51,8.12))
    clear(pad((121.41,-209.23),18.33,10.48,2.214297))
    clear(pad((106.69,-198.78),13.11,9.43,3.654))
    clear(LineString(WALL).buffer(1.46))
    # Leave an opening in the southern birches by the restaurant.
    clear(LineString([(234.72,-196.62),(237.22,-196.51)]).buffer(.79))
    clear(Point(247.45,-186.71).buffer(1.14))
    shade=(x>231.)&(x<242.)&(z>-196.3)&(z<-186.)&(k==9)
    keep[(x>234.)&(x<241.)&(z>-196.)&(z<-193.)&(k==9)&(scale>.912)]=False
    trees[shade,3]=np.minimum(scale[shade],.714)
    # Preserve the paved holes with a low planted flower bed to the
    # south of the seats and a tall broadleaf by the west path.
    clear(Point(*LAWN).buffer(1.69))
    additions=[
        (*BENCH_TREES[0],3,1.228),(*BENCH_TREES[1],3,1.21),
        (75.31,-237.07,3,.947),(67.8,-252.3,0,.924),
        (69.56,-245.31,0,.819),(64.07,-245.1,0,.712),
        (236.08,-194.57,0,.811),
        (61.51,-334.39,0,.993),(66.37,-335.19,3,1.102),
        (57.42,-321.06,5,.834),(61.4,-318.42,5,.74),
        (91.04,-223.9,9,.67),(120.68,-232.05,9,.845),
        (120.73,-227.82,5,.923),(113.08,-241.71,2,.61)]
    out=trees[keep,:2]
    new=[]
    for tx,tz,kind,size in additions:
        if np.any((out[:,0]-tx)**2+(out[:,1]-tz)**2<1.38):continue
        if way[int(tz-z0),int(tx-x0)]>.206 and (tx,tz) not in BENCH_TREES:continue
        new.append([tx,tz,kind,size])
    return np.vstack([tr[~roi],trees[keep],np.array(new).reshape(-1,4)])

def fittings(bench,lamps):
    # Radial seats are registered by the game with the exact direction
    # of each seat. Move the three old free-standing benches to the wall.
    def near(p,coords):
        return any((p[0]-x)**2+(p[1]-z)**2<.036 for x,z in coords)
    bench[:]=[b for b in bench if not near((b['x'],b['z']),
              [(104.14,-239.38),(111.91,-232.84),(118.14,-224.37)])]
    lamps[:]=[p for p in lamps if not near(p,[(109.79,-236.31),(121.13,-218.91),(101.09,-210.95)])]
    lamps.extend([[107.59,-239.07,-.46,0],[122.12,-219.77,-.32,0],
                  [102.95,-209.33,1.1,0],[75.97,-249.13,-.09,0]])
