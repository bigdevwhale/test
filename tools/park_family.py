"""Amusement grounds in the wooded part of Gorky Park.

Local X/Z in metres, north at negative Z. The wheel's long shadow does not
mark the foot of the wheel. The fenced yard, concrete entry apron and bend
of the lane are better controls. The individual play fittings and the few
connections hidden by tree crowns are interpolated between photographs.
"""
import math
import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter
import shapely
from shapely import Point, LineString, Polygon
from shapely.affinity import rotate, translate

WHEEL=(-.71,-211.64)
TURN=(10.57,-198.39)
QUEUE=(3.05,-206.07)
KART=(27.81,-195.42)
ARENA=(20.34,-251.68)
COASTER=(25.45,-272.53)
TRAFFIC=(36.51,-291.35)
FLIGHT=(52.39,-237.77)
SPINNER=(23.94,-233.62)
KIOSK=(51.46,-306.72)
LIMIT=(-52,-392,140,-156)
RATIO=8

# Sparse control points denoting the centre of each lane. Preserve the
# grass strip between the looping western walk and the ride terraces.
NORTH=(64.05,-362.03)
CROSS=(79.41,-333.01)
RIDES=[TURN,(16.86,-203.69),(23.14,-211.74),(28.77,-221.89),(33.75,-235.26),
       (35.67,-243.28),(38.17,-252.17),(40.56,-261.6),(44.46,-274.2),
       (48.31,-288.04),(52.51,-296.6),(63.41,-313.17),(72.65,-326.02),CROSS]
RETURN=[TURN,(1.64,-192.04),(-8.57,-187.34),(-18.91,-187.35),(-25.73,-191.44),
        (-24.63,-200.82),(-19.42,-214.54),(-12.86,-226.33),(-7.74,-237.53),
        (-3.82,-252.86),(2.14,-267.73),(6.12,-282.48),(10.82,-296.5),
        (16.54,-308.41),(31.69,-326.85),(48.61,-345.6),NORTH]
EAST=[CROSS,(83.12,-320.46),(84.17,-314.91),(85.32,-308.03),(85.43,-297.36),
      (87.17,-284.04),(88.14,-272.27),(88.53,-267.56),(86.2,-255.9)]
SUNNY=[(85.32,-308.03),(92.22,-300.4),(96.37,-295.53),(103.5,-284.47),(116.3,-274.27),
       (130.4,-265.76),(153.07,-250.11),(183.25,-235.72),(212.94,-219.87),(233.68,-205.1)]
COMMON=[(113.87,-204.35),(105.71,-220.96),(94.65,-236.08),(86.2,-255.9),
        (73.3,-262.95),(62.2,-265.41),(49.87,-269.64),(44.46,-274.2)]
OUTHOUSE=[(31.87,-230.09),(26.53,-227.83),(17.36,-226.42),(8.03,-225.07),(-12.86,-226.33)]
LINK=[(35.67,-243.28),(43.43,-241.74),(49.82,-241.18)]
DETOUR=[(38.17,-252.17),(46.34,-255.44),(56.4,-254.32),(64.6,-248.24),
        (68.63,-237.14),(77.75,-229.66),(87.91,-225.05),(105.71,-220.96)]
# A track with two hairpins and a side grille. The small cars run on a
# narrow ribbon, not on the full grass patch.
CONTROL=[(17.18,-197.13),(22.91,-203.32),(28.55,-209.86),(31.91,-210.32),
         (38.93,-204.16),(41.97,-200.49),(40.12,-196.82),(37.27,-197.46),
         (30.63,-203.49),(27.17,-203.38),(22.89,-199.05),(23.42,-195.99),
         (30.77,-189.14),(31.25,-185.47),(27.21,-181.88),(24.14,-182.95),
         (16.14,-190.91),(15.58,-194.14),(17.18,-197.13)]

def spline(p,step=1.34,loop=False):
    a=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    curve=CubicSpline(a,p,bc_type="periodic" if loop else "natural",axis=0)
    return list(map(tuple,curve(np.unique(np.r_[a,np.arange(0,a[-1],step)])).round(3)))

def track():
    a=np.r_[0,np.cumsum(np.linalg.norm(np.diff(CONTROL,axis=0),axis=1))]
    return CubicSpline(a,CONTROL,bc_type="periodic",axis=0)(np.linspace(0,a[-1],210,endpoint=False)).round(3)

def lane(tag,w,p):
    return tag,w,'stone',spline(p) if len(p)>2 else p

PATHS=[
    lane("amusements",3.47,[(91.72,-117.05),(72.81,-140.14),(52.16,-158.26),
           (32.06,-170.38),(13.28,-178.28),(-1.47,-184.05),(-8.57,-187.34)]),
    lane("wheel_track",2.57,[(-25.73,-191.44),(-36.09,-196.09),(-47.78,-200.59),(-58.,-203.)]),
    lane("wheel_gate",3.23,[(-8.57,-187.34),(-7.32,-171.78),(2.35,-151.4),
           (13.55,-134.63),(24.22,-121.13),(30.,-109.)]),
    lane("wheel_boarding",4.35,[TURN,QUEUE]),
    lane("fair",3.73,RIDES),
    lane("fair_return",3.31,RETURN),
    lane("wheel_kids",2.11,OUTHOUSE),
    lane("cars_path",2.61,[(33.75,-235.26),(41.82,-231.69),(49.67,-227.22),
            (53.5,-226.29),(62.09,-229.84),(68.63,-237.14)]),
    lane("planes_gate",2.43,LINK),
    lane("fair_bypass",2.63,DETOUR),
    lane("fair_axis",3.65,COMMON),
    lane("fair_glade",3.26,EAST),
    lane("fair_promenade",2.69,SUNNY),
    lane("fair_cut",2.13,[(87.17,-284.04),(95.26,-285.22),(103.5,-284.47)]),
    lane("cabin_landing",2.98,[(74.74,-337.14),(77.02,-335.52),CROSS]),
    lane("fair_cabin",2.78,[NORTH,(70.48,-356.52),(82.12,-347.82),(89.45,-341.38),CROSS]),
    lane("fair_pines",2.73,[NORTH,(72.81,-374.18),(87.27,-389.24),(112.02,-401.7)]),
    lane("fair_deli",2.91,[(89.45,-341.38),(108.73,-350.22),(129.92,-358.37),(158.92,-361.01)]),
    lane("meadow_corner",1.58,[(2.14,-267.73),(8.25,-264.43),(19.39,-261.56),
           (33.61,-258.25),(39.51,-257.36)]),
    lane("north_return",1.97,[(16.54,-308.41),(29.46,-306.47),(43.21,-300.64),(52.51,-296.6)]),
    lane("grove",2.09,[(130.4,-265.76),(150.77,-275.54),(182.71,-270.3),
                           (213.64,-258.77),(246.77,-232.64),(264.74,-209.36)]),
    lane("glade",2.27,[(118.32,-229.06),(127.14,-232.59),(127.42,-249.08),(130.4,-265.76)]),
    lane("fair_snack",2.68,[(112.29,-209.64),(106.48,-201.22),(102.78,-191.39),
                    (103.26,-173.74),(97.25,-150.47),(91.72,-117.05)])]
NAMES={r[0] for r in PATHS}

# Colours and pads read from the park, at the same scale as the path map.
COMMON_PAD=Polygon([(50.21,-280.38),(78.24,-325.32),(80.49,-324.46),(82.07,-315.33),(82.99,-312.11),
                    (83.56,-309.45),(83.65,-306.11),(83.22,-298.31),(84.55,-290.71),(86.16,-274.28),
                    (83.26,-268.39),(78.31,-266.07),(59.2,-266.59),(50.84,-273.64)])
CLEARING=Polygon([(91.56,-255.83),(117.91,-234.29),(125.63,-217.87),(126.19,-212.71),
                  (118.61,-201.76),(107.61,-196.98),(87.12,-212.44),(81.37,-226.74),
                  (83.29,-245.37)])
NORTH_PAD=Polygon([(25.98,-315.23),(48.34,-340.56),(61.07,-332.64),(56.58,-317.44),
                   (49.74,-304.76),(38.32,-309.6)])
LOW_PAD=Polygon([(6.57,-231.19),(15.7,-237.46),(27.48,-238.8),(29.21,-232.37),
                 (21.4,-229.28),(13.3,-228.74),(7.72,-228.72)])
def yard(p,w,d,angle=0.):
    return translate(rotate(shapely.box(-w/2,-d/2,w/2,d/2),angle,use_radians=True),*p)

PLAZAS=[CLEARING,yard(WHEEL,19.51,12.05,-.595),yard((2.61,-206.55),8.48,3.8,-.595),
        yard(ARENA,25.79,12.65,.323),yard(COASTER,22.26,10.43,.322),
        Point(TRAFFIC).buffer(7.16),Point(FLIGHT).buffer(7.28),Point(SPINNER).buffer(4.04),
        yard(KIOSK,5.63,5.91,-.611),yard((71.69,-346.17),12.8,17.13,.669),
        yard((80.74,-355.74),19.71,5.44,.678),
        yard((33.32,-281.26),10.05,4.27,.241)]
RUBBER=[COMMON_PAD]
SAND=[NORTH_PAD,LOW_PAD]
BERMS=[Point(107.74,-211.74).buffer(1.69),Point(89.7,-226.1).buffer(2.84)]
FOLIAGE=[(-23.69,-188.74),(-12.49,-193.58),(-5.84,-191.36),
         (5.66,-195.17),(19.09,-192.71),(36.62,-191.42),(45.57,-214.51),
         (18.71,-229.06),(21.64,-225.41),(32.12,-242.89),(37.96,-236.1),
         (42.12,-250.54),(41.12,-248.13),(62.9,-235.93),(61.37,-229.22),
         (56.13,-259.34),(61.67,-258.39),(68.25,-257.33),(73.34,-254.49),
         (68.61,-245.57),(75.1,-242.87),(80.33,-236.7),(47.01,-266.67),
         (53.26,-263.75),(78.65,-263.87),(84.03,-263.64),(91.52,-302.69),
         (95.11,-312.13),(91.92,-317.67),(95.23,-281.83),(102.61,-275.94),
         (103.54,-271.69),(105.13,-268.78),(97.17,-261.15),(102.01,-255.26),
         (96.8,-274.77),(112.42,-273.33),(115.92,-250.27),(137.69,-244.11),(125.07,-241.84),(88.04,-260.93),
         (89.7,-226.1),(107.74,-211.74),(33.84,-341.74),(22.71,-328.21),(27.91,-341.29)]

def in_grove(x,z):
    return ((x>-29)&(x<133)&(z<-176)&(z>-368))

def lanes(roads):
    # The upper glade and the link to the lodge approach the open square,
    # leaving a bank of trees between the stage and the driving school.
    for r in roads:
        if r['id']=="terrace_return":
            r['pts']=[p for p in r['pts'] if p[0]>132]+spline(
                [(131.53,-202.36),(126.93,-209.92),(123.68,-219.33),
                 (115.27,-223.71),(105.71,-220.96)])
        if r['id']=="upper":
            r['pts']=spline([(-47,-136),(-62,-165),(-58,-203),(-34,-249),
                         (-13,-287),(11.66,-324.74),(32.17,-353.18),NORTH])
            r['pts']+=spline([(72.81,-374.18),(112,-402),(150,-450),(165,-505),(169,-562)])
        if r['id']=="ridge":
            r['pts']=spline([(112,-402),(170,-398),(222,-372),(262,-345),
                             (300,-335),(345,-322),(400,-300)])
    assert all(len(r['pts'])>=2 for r in roads)

def paths(roads):
    domain=shapely.box(*LIMIT).buffer(6.)
    patches=[]
    for road in roads:
        if road["surf"]!="stone" or road['kind'] not in ('path','footway','pedestrian'):continue
        axis=LineString(road["pts"]).intersection(domain)
        if not axis.is_empty:patches.append(axis.buffer(.5*road['w'],quad_segs=12))
    return shapely.union_all(patches)

def stamp(shape):
    x,z,e,s=LIMIT
    w,h=(e-x)*RATIO,(s-z)*RATIO
    work=Image.new("L",(w,h),0)
    draw=ImageDraw.Draw(work)
    def ring(poly,fill):
        points=[(round((a-x)*RATIO),round((b-z)*RATIO))for a,b in poly.coords]
        if len(points)>2:draw.polygon(points,fill)
    for part in shapely.get_parts(shape):
        if not isinstance(part,Polygon):continue
        ring(part.exterior,255)
        for hole in part.interiors:ring(hole,0)
    return work

def outline(roads,target):
    # The same contour controls pavers, ground cover, snow clearing and edging.
    walk=paths(roads)
    route=LineString(track()).buffer(1.302,quad_segs=8,join_style='round')
    apron=shapely.union_all(PLAZAS+RUBBER+[walk,route]).buffer(.727).buffer(-.727)
    sand=shapely.union_all(SAND).difference(walk)
    green=shapely.union_all(RUBBER).buffer(-.026).difference(walk.buffer(-.134))
    holes=shapely.union_all(BERMS)
    pad=apron.difference(holes).simplify(.018)
    files=[stamp(g) for g in (pad,green,sand)]
    # Alpha holds only plant clearance. Do not mix it into the road mask.
    import estrada
    allowed=stamp(shapely.union_all(estrada.no_grass()).buffer(.21)).point(lambda c:255-c)
    Image.merge("RGBA",(*files,allowed)).save(target/"park_family.bin","PNG")
    # Keep a nearly flush concrete edge inside the soft mat. No rails at
    # access points and no kerbs under the rides.
    curbs=[]
    for shape in (green,sand):
        for geom in shapely.get_parts(shape.boundary.difference(walk.buffer(.22))):
            if geom.length<1.6:continue
            curbs.append(np.asarray(shapely.segmentize(geom.simplify(.042),1.26).coords).round(3).tolist())
    return files,curbs

def place(gx,gz,hgt,stone,paved,dirt,x0,z0,files):
    x,z,e,s=LIMIT
    index=np.s_[z-z0:s-z0,x-x0:e-x0]
    masks=[np.asarray(im.resize((e-x,s-z),Image.Resampling.BOX),np.float32)/255. for im in files]
    stone[index]=masks[0]
    dirt[index]*=1.-masks[0]
    np.maximum(dirt[index],masks[2],out=dirt[index])
    # Smooth the slope of each terrace into the neighbouring hill outside
    # the equipment footprint. Small changing grades remain on both lanes.
    m=(gx>x-12)&(gx<e+12)&(gz>z-12)&(gz<s+12)
    points=shapely.points(np.column_stack([gx[m],gz[m]]))
    heights=hgt[m].copy()
    def flatten(shape,y,r,level=1.38):
        dist=shapely.distance(points,shape)
        k=np.clip((dist-level)/r,0.,1.)
        heights[:]+=(y-heights)*(1.-k*k*(3.-2.*k))
    flatten(CLEARING,14.01,9.12,2.38)
    flatten(yard((107.61,-201.13),18.21,12.41,.551),14.01,7.34)
    flatten(NORTH_PAD,24.21,7.72)
    flatten(yard((71.69,-346.17),14.1,18.1,.669),23.67,5.1)
    flatten(yard((80.74,-355.74),19.71,5.44,.678),23.67,5.1)
    flatten(yard((98.17,-327.88),13.,14.),21.32,6.45)
    flatten(yard((124.63,-301.02),12.,15.),17.93,6.45)
    flatten(COMMON_PAD,21.827,9.71,1.281)
    # The asphalt fork shares a landing with the rubber surface. A shallow
    # bank gently drops the path into the lower glade clear of the junction.
    junction=LineString(EAST[1:6]).buffer(1.862)
    flatten(junction,21.817,6.52,.796)
    flatten(LineString(SUNNY[:4]).buffer(1.736),21.817-.068*(gz[m]+308.03),5.87,.88)
    flatten(yard(KIOSK,5.64,4.36,-.61),22.267,4.18)
    flatten(Point(FLIGHT).buffer(7.51),20.31,7.16)
    flatten(Point(TRAFFIC).buffer(7.04),23.364,5.79)
    flatten(yard(COASTER,22.26,10.43,.322),22.871,6.85)
    flatten(yard((33.32,-281.26),10.05,4.27,.241),22.937,4.1)
    flatten(yard(ARENA,25.79,12.65,.323),22.227,8.6)
    flatten(Point(SPINNER).buffer(4.09),21.28,5.74)
    flatten(LOW_PAD,21.28,5.16)
    flatten(yard(WHEEL,22.62,13.61,-.595),18.764,10.67,2.07)
    flatten(yard((5.63,-202.4),6.1,6.72,-.595),18.764,7.23)
    flatten(Polygon(CONTROL),16.912-.043*(gz[m]+194.)-.022*(gx[m]-25.),7.8)
    hgt[m]=heights

def planting(wood,lawn,x0,z0):
    active=np.s_[-386-z0:-161-z0,-37-x0:137-x0]
    z,x=np.mgrid[-386:-161,-37:137]
    clear=shapely.union_all(PLAZAS+RUBBER+SAND+[Polygon(CONTROL),
        yard((14.61,-249.56),37.,92.,.354),Point(WHEEL).buffer(20.37),
        Point(FLIGHT).buffer(11.45),Point(TRAFFIC).buffer(16.43),
        yard((98.17,-327.88),13.,14.),yard((124.63,-301.02),12.,15.)])
    open_=shapely.contains_xy(clear.buffer(2.48),x,z)
    wood[active][open_]=0
    lawn[active][open_]=1

def plant(tr,way,x0,z0):
    x,z=tr[:,:2].T
    region=in_grove(x,z)
    trees=tr[region]
    area=shapely.union_all(PLAZAS+RUBBER+SAND+[Polygon(CONTROL),Point(WHEEL).buffer(15.91),
              yard((98.17,-327.88),15.,16.),yard((124.63,-301.02),15.,17.)])
    if len(trees):
        free=~shapely.contains_xy(area.buffer(3.2),*trees[:,:2].T)
        free &= way[(trees[:,1]-z0).astype(int),(trees[:,0]-x0).astype(int)]<.07
        # The line of sight to the blue pavilion is open under birch trunks.
        fits=(trees[:,0]>85.)&(trees[:,0]<108.4)&(trees[:,1]>-318.)&(trees[:,1]<-281.9)
        free &= ~fits
        tr=np.vstack([tr[~region],trees[free]])
    rng=np.random.default_rng(202612)
    new=[]
    def add(x,z,k,s):
        if way[int(z-z0),int(x-x0)]>.15 and (x,z) not in ((89.7,-226.1),(107.74,-211.74)):return
        if any((u-x)**2+(v-z)**2<1.8 for u,v,_,_ in new):return
        new.append([x,z,k,s])
    for i,(x,z) in enumerate(FOLIAGE):
        if 19<x<41 and -209<z<-180:continue
        add(x,z,[3,0,4,0,1,1,3,5][i%8],rng.uniform(.816,1.267))
    for cx,cz,count in [(68.57,-237.31,21),(78.41,-256.72,22),
            (122.53,-251.61,18),(15.27,-174.73,14),(51.22,-211.57,18),
            (110.,-268.,15),(103.,-305.,12),(115.,-321.,13)]:
        for i in range(count):
            x,z=rng.normal((cx,cz),3.875)
            if shapely.contains_xy(area.buffer(.67),x,z):continue
            add(x,z,9 if i%4 else 0,rng.uniform(.49,.936))
    new=[p for p in new if not (85.<p[0]<108.4 and -318.<p[1]<-281.9)]
    add(89.14,-292.14,0,.982)
    add(85.95,-285.63,0,.943)
    add(96.28,-288.76,9,.571)
    add(105.4,-298.15,9,.719)
    add(97.62,-291.46,9,.751)
    return np.vstack((tr,new))

SEATS=[(-5.95,-185.26,.22,-.98),(-21.72,-185.74,.2,-.98),
       (6.38,-192.75,-.53,-.86),(18.23,-201.55,-.739,-.668),
       (30.88,-220.62,-.91,-.44),(35.96,-234.51,.97,.221),
       (49.02,-281.87,.91,.31),(82.65,-297.74,-.998,.054),
       (84.11,-289.62,-.994,.081),(58.42,-302.22,.81,.56),
       (31.77,-307.52,-.4,.91),(62.03,-328.11,-.853,-.52),
       (65.82,-262.31,.063,-.998),(69.7,-260.99,.17,-.978),
       (104.14,-239.38,-.589,.808),(111.91,-232.84,-.579,.816),
       (118.14,-224.37,-.827,.56)]
LAMPS=[(-20.24,-207.04),(-1.48,-192.92),(13.52,-205.71),(28.1,-226.46),
       (37.84,-238.8),(44.43,-265.92),(50.54,-286.43),(54.66,-294.28),
       (64.76,-310.67),(82.87,-321.4),(81.73,-308.94),(89.83,-287.77),
       (85.93,-269.61),(82.86,-295.46),(83.55,-279.23),(79.4,-258.36),(61.68,-267.57),(57.71,-251.53),
       (93.67,-250.15),(109.79,-236.31),(121.13,-218.91),(101.09,-210.95),
       (85.74,-229.96),(-8.73,-227.99),(.05,-267.65),(19.2,-306.62)]

def fittings(benches,lamps):
    benches[:]=[s for s in benches if not in_grove(s["x"],s["z"])]
    lamps[:]=[s for s in lamps if not in_grove(*s[:2])]
    for x,z,dx,dz in SEATS:
        n=math.hypot(dx,dz)
        benches.append(dict(name="",x=x,z=z,dx=dx/n,dz=dz/n,view=0))
    lamps.extend([[x,z,.24*math.sin(3*x+z),0]for x,z in LAMPS])
