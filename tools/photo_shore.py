"""Naberezhnaya street between the two ponds, from the street panoramas.

Yandex panoramas of 25 May 2025, keys ks_s1064, ks_s1064b, ks_s1064c and
ks_s1064h528051207 in data/src/street_sources.json. Bearings come from the
image column, distances from the foot of each trunk, so a tree can be a metre
or two off. Trees on the bend are moved onto the narrow verge of the model.
The foot of the fieldstone wall follows photogoroda.com/foto-98467.
"""
import numpy as np
import pond_stair,embankment_north,lower_lake,south_shore,ikhlas_yard
import shapely
from shapely import Point,Polygon

LEVEL = -16.736
WATER = -17.41
# The dam and the bend by the college, from the panoramas of 25 May 2025 that
# look over the pond (car at 489.3,19.7; 509.9,-3.3; 529,-24.1; 550.7,-48.1)
# and from two satellite pictures (Esri 23 May 2018, Yandex undated). One paved
# walk runs between a railing and a grass verge with spruces and birches. A
# concrete slope about 4.4 m wide goes down from the railing to the water.
SLOPE = 4.4
PAVED = 5.2
BOUNDS = 316,-180,900,140
SPAN = (469.5,-5.1),(566.5,-110.6)
# Grass island with the wooden pole, the forecourt behind it, and the joint of
# the paving with the street.
ISLAND = (475.4,6.4),(479.7,11.6),(479.9,16.4),(476.,16.4),(472.6,12.5),(472.5,8.5)
FORECOURT = ((446.5,1.5),(454.,-.9),(460.5,1.6),(467.,5.4),(472.5,8.5),(472.6,12.5),(476.,16.4),
             (484.5,16.6),(483.5,22.5),(478.5,28.),(471.5,30.5),(466.5,25.),(461.,20.5),
             (455.5,15.5),(449.,14.),(443.5,9.5),(442.5,4.5))
CORNER = ((490.,11.2),(486.7,13.2),(484.8,16.6),(479.9,16.4),(479.7,11.6),(475.4,6.4),(469.5,3.))
# The game picks each trunk's model and girth by its place in the list, so a
# removed or inserted entry would change every later tree in the town. Each
# tree standing where a panorama shows water, lawn or another trunk is
# therefore overwritten: old x, z -> x, z, species (0 birch, 2 spruce,
# 3 linden), scale.
CORE = (((997.84,-119.48),(996.,-122.3,0,.49)),((827.5,-60.9),(893.,20.5,3,1.05)),((627.2,-102.),(604.,-89.2,0,.95)),((523.8,-28.3),(529.6,-30.2,2,.6)),((981.6,-115.6),(978.2,-117.6,3,.93)),((973.4,-113.6),(972.4,-114.3,2,.66)),
        ((965.3,-111.7),(965.3,-111.7,2,.74)),((957.1,-109.7),(957.1,-109.7,2,.61)))
DAM = (((508.6,-10.5),(510.6,-7.8,2,.58)),((505.1,0.),(505.1,0.,0,.94)),
       ((497.1,9.),(496.5,4.2,0,.97)),((489.9,17.),(493.2,8.2,0,1.04)),
       ((532.8,-30.9),(535.5,-38.3,2,.57)),((539.4,-38.3),(550.6,-52.3,0,1.06)),
       ((516.9,-18.5),(517.2,-18.1,0,1.02)),((476.,27.1),(463.5,37.,4,.9)),
       ((569.7,-75.2),(575.9,-83.3,0,1.05)),((587.2,-84.5),(586.4,-88.,0,1.)),((603.6,-84.4),(597.,-89.4,0,.98)))
VERGE = (((540.5,-23.4),(537.0,-21.2,2,.46)),((534.0,-16.2),(535.7,-19.5,2,.55)),
         ((527.7,-9.0),(532.6,-15.4,0,1.02)),((524.5,3.3),(522.3,-5.0,2,.57)),
         ((686.1,-72.7),(520.4,-2.3,2,.52)),((673.0,-69.5),(517.4,1.4,2,.59)),
         ((661.9,-74.7),(515.0,3.9,2,.54)),((649.7,-71.0),(511.5,8.4,2,.56)),
         ((874.5,-77.2),(866.,107.5,5,.89)),((674.3,-88.2),(672.6,-91.4,0,1.03)),((662.3,-91.4),(668.6,-88.3,0,.94)),
         # Off the lawn by the mosque: young trees east of the lane beside it.
         ((1028.33, -126.79),(1084.8,-153.5,2,0.56)),
         ((1039.6, -129.57),(1083.4,-158.2,2,0.6)),
         ((1051.1, -132.4),(1081.4,-163.,3,0.62)),
         ((1081.02, -139.77),(1079.2,-168.2,0,0.7)),
         # The car park opposite the mosque is open ground on the panoramas.
((1042.1,-119.1),(1101.,-196.,3,.8)),((1063.5,-124.4),(1107.5,-188.5,0,.8)),
         ((1074.5,-127.1),(1112.,-199.,3,.85)),((1083.6,-129.3),(1117.5,-184.5,4,.8)),((1094.7,-132.1),(1090.,-197.,4,.75)),
         ((1104.8,-134.7),(1117.,-192.5,3,.8)),((1114.8,-137.3),(1106.,-202.,3,.8)))
# The forecourt of the boat station is paved and open (537,79 in May 2025).
VERGE += (((529.92,64.4),(518.2,41.6,0,.95)),((522.88,72.54),(512.4,40.4,2,.9)))
VERGE += south_shore.AVENUE
CORE += south_shore.CORE+ikhlas_yard.CORE
OPEN = [Polygon(p) for p in (*south_shore.CLEAR,*ikhlas_yard.CLEAR)]

# Front of the wall from tools/kamyshla.py's promenade to the half-round recess.
# West of x 452 the photograph shows nothing, so the grass strip stays there.
ARC = ((481.51,-118.96),(483.03,-119.8),(485.17,-120.76),(487.89,-120.36),(489.77,-118.94),(491.67,-116.94))


def _curve(points,steps=5):
    """The same cubic as Vector2.cubic_interpolate in game/sportsbank.gd."""
    p=np.array((points[0],*points,points[-1]))
    out=[]
    for a,b,c,d in zip(p,p[1:],p[2:],p[3:]):
        for t in np.arange(steps)/steps:
            out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return tuple(tuple(q) for q in (*out,points[-1]))


ARC = _curve(ARC)
WALL = ((452.33,-125.72),(465.98,-121.9),*ARC,
        (497.14,-116.43),(505.66,-116.25),(528.05,-118.77))
WALK = ((532.4,-116.),(513.9,-114.),(502.9,-112.6),(493.7,-113.6),(482.3,-115.1),
        (469.7,-117.6),(456.2,-121.4),(451.2,-122.9))
NICHE = Polygon(ARC+((489.,-114.6),(483.,-115.4)))


def quay():
    """Rows of (water x,z, top x,z) along the bend and the dam, 1 m apart."""
    from kamyshla import UPPER
    pond=Polygon(UPPER).buffer(-7.,quad_segs=32).buffer(7.,quad_segs=32)
    ring=shapely.LinearRing(pond.exterior.coords)
    a,b,c=(ring.project(shapely.Point(q)) for q in (SPAN[0],(482.,2.),SPAN[1]))
    way=1. if (b-a)%ring.length<(c-a)%ring.length else -1.
    long=((c-a)*way)%ring.length
    n=int(round(long))
    at=lambda s:np.array(ring.interpolate((a+way*s)%ring.length).coords[0])
    rows=[]
    for i in range(n+1):
        s=long*i/n
        p=at(s)
        along=at(s+1.2)-at(s-1.2)
        along/=np.hypot(*along)
        out=np.array((-along[1],along[0]))
        if pond.contains(shapely.Point(p+out*.5)):out=-out
        # The slope narrows where the walk of the north bank takes over.
        k=np.clip((long-s)/9.,0.,1.)
        rows.append((*p,*(p+out*(2.7+(SLOPE-2.7)*k*k*(3.-2.*k)))))
    return np.array(rows)


def routes(roads):
    """One walk on the dam, and none in the water below the north bank."""
    embankment_north.routes(roads)
    lower_lake.routes(roads)
    dam=(*(tuple(p) for p in ((482.41,8.48),(490.2,5.3),(497.4,-1.5),(519.3,-27.5),(541.1,-51.3),
                              (574.6,-88.4),(578.9,-96.18),(580.41,-102.29))),)
    roads[:]=[r for r in roads if r['id'] not in (31148802,94550882)]
    for r in roads:
        if r['id']=='dam_east':r['pts']=[p for p in r['pts'] if p[1]>-75.]
        elif r['id']=='lower_crossing':
            r['pts']=list(pond_stair.LOWER)
        elif r['id']=='upper_dam':r.update(pts=list(dam),w=PAVED)
        elif r['id']=='upper_prom':
            # Both satellite pictures show one easy bend after another here.
            k=next(i for i,p in enumerate(r['pts']) if p[0]>374.5)
            r['pts']=[*r['pts'][:k],*(tuple(map(float,p)) for p in _curve(r['pts'][k:]))]
    return roads


def surface(roads,plazas,entries,target):
    """Exact outline of the walks round the pond, four texels per metre.

    R is paving, G where the outline replaces the one-metre map, B the pink
    and grey blocks of 2025. Returns the outline for the raster maps.
    """
    from PIL import Image,ImageDraw
    from shapely import LineString,box
    import kamyshla
    from shapely.affinity import scale,translate
    x0,z0,x1,z1=BOUNDS
    rect=box(*BOUNDS)
    q=quay()
    water,top=q[:,:2],q[:,2:]
    out=top-water
    out/=np.hypot(*out.T)[:,None]
    straight=int(np.argmax((top[:,0]>574.)&(top[:,1]<-60.)))
    band=Polygon([*top[:straight],*(top+out*PAVED)[:straight][::-1]]).buffer(0)
    k=int(np.argmax(top[:,0]>493.))
    corner=Polygon([*top[:k],(top+out*PAVED)[k],*CORNER]).buffer(0)
    line=lambda p,w:LineString([a[:2] for a in p]).buffer(w*.5,quad_segs=12)
    walks={r['id']:line(r['pts'],r['w']) for r in roads if r['surf']=='stone' and len(r['pts'])>1}
    walks.pop('upper_dam')
    low_slope,low_walk,low_plaza=lower_lake.shapes()
    link=line([(575.5,-88.),(578.9,-96.18),(580.41,-102.29)],4.55)
    near=[g for g in walks.values() if g.intersects(rect)]
    near+=[Polygon(p).buffer(0) for p in plazas if len(p)>3]+[line(p,w) for p,w in entries]
    near.append(Polygon([*top[straight-1:],*(top+out*1.7)[straight-1:][::-1]]).buffer(0))
    near+=[Polygon(WALL+WALK).buffer(0),line([(479,-111),(485,-108)],3.5)]
    slope=Polygon([*water,*top[::-1]]).buffer(0)
    lot=Polygon(FORECOURT)
    island=Polygon(ISLAND)
    court=Polygon(pond_stair.COURT)
    green=Polygon(pond_stair.ISLAND).buffer(.6).buffer(-.6)
    stair=line([pond_stair.FOOT,pond_stair.HEAD],pond_stair.WIDTH+.5)
    path=line(_curve(pond_stair.UPPER),3.1)
    lower=line(pond_stair.LOWER,3.6)
    link=link.union(court).difference(green)
    near+=[path,stair]
    inner=(top+out*PAVED)[k:straight]
    verge=Polygon([(486.7,13.2),(490.,11.2),*inner,*(top+out*11.2)[k:straight][::-1],(490.7,17.)]).buffer(0)
    paving=shapely.union_all([g.intersection(rect) for g in near]+[band,corner,link])
    paving=paving.buffer(.7).buffer(-.7).difference(shapely.union_all([slope,lot,island,green,verge.difference(shapely.union_all([band,corner]))]))
    shore=[walks[k].intersection(box(x,-200,604,60)) for k,x in (('upper_prom',368.),('upper_south',331.))]
    zone=shapely.union_all([*shore,band,corner,link,slope,lot,island,green,court,stair,path,lower]).buffer(1.9).union(verge.buffer(.3))
    pink=shapely.union_all([band,corner,link,lower,shore[0].intersection(box(369.,-200,604,0)),
                            walks['upper_south'].intersection(box(350.,-100,500,30))]).buffer(1.2).union(lot.buffer(.8))
    # The Lower Pond. Its zone also covers the old walk and the old fan of
    # paving in the south-east corner, where the satellite shows bare ground.
    fan=Polygon([(845.5,97.),(846.,113.),(853.,106.),(875.,100.),(907.,82.),(894.,50.),(884.,62.)])
    old_side=[line(p,8.5) for p in (kamyshla.LOWER[19:],kamyshla.PATHS[0][3],kamyshla.PATHS[2][3])]
    flights=[line(p,2.2) for p in lower_lake.FLIGHTS]
    low_zone=shapely.union_all([low_slope,low_walk,low_plaza,fan,*old_side,*flights]).buffer(1.9).difference(box(533.4,42.5,600,100)).difference(box(600,60,812,140)).difference(box(600,115.5,820,140))
    low_near=shapely.union_all([low_walk,low_plaza,Polygon(kamyshla.poly_at(540.7,57,14,9.8,.74)),
                                *(g for g in walks.values() if g.intersects(low_zone))])
    low_near=low_near.buffer(.3).buffer(-.3).difference(low_slope)
    paving=shapely.union_all([paving.difference(low_zone),low_near.intersection(low_zone)])
    zone=zone.union(low_zone)
    pink=pink.union(shapely.union_all([low_walk,low_plaza]).buffer(.5).intersection(box(500,-80.6,900,140)))
    slope_cover=slope.union(low_slope)
    fine=6
    layers=[]
    # No grass grows through the slope, but nobody walks on it either: only the
    # shader sees the last shape in place of the first.
    for shape in (paving,zone,pink,paving.union(slope_cover)):
        im=Image.new('L',((x1-x0)*4*fine,(z1-z0)*4*fine))
        draw=ImageDraw.Draw(im)
        shape=scale(translate(shape.intersection(rect),-x0,-z0),4*fine,4*fine,origin=(0,0))
        for poly in shapely.get_parts(shape):
            if not isinstance(poly,Polygon):continue
            draw.polygon(list(poly.exterior.coords),255)
            for h in poly.interiors:draw.polygon(list(h.coords),0)
        layers.append(im.reduce(fine))
    from PIL import ImageFilter
    layers[1]=layers[1].filter(ImageFilter.GaussianBlur(2))
    Image.merge('RGB',(layers[3],*layers[1:3])).save(target/'shore_surface.bin','PNG')
    return layers,slope,lot


def bank(gx,gz,hgt,stone,paved,dirt,mask,x0,z0,layers):
    """Lay the slope and copy the exact outline into the one-metre maps."""
    from PIL import Image
    a,b,c,d=BOUNDS
    part=np.s_[b-z0:d-z0,a-x0:c-x0]
    cover,zone=(np.asarray(im.resize((c-a,d-b),Image.Resampling.BOX),np.float32)/255. for im in layers[:2])
    lot=mask([FORECOURT])[part]
    stone[part]=stone[part]*(1.-zone)+cover*zone
    paved[part]=np.maximum(paved[part]*(1.-cover*zone),lot)
    dirt[part]*=1.-np.maximum(cover*zone,lot)
    # The ground stays just below the concrete. Its cells are two metres wide,
    # so a deeper cut would also pull down the paving beside the railing.
    q=quay()
    slope=Polygon([*q[:,:2],*q[::-1,2:]]).buffer(0).buffer(1.2)
    edge=shapely.LineString(q[:,2:])
    grid=np.s_[(b-z0)//2:(d-z0)//2,(a-x0)//2:(c-x0)//2]
    p=shapely.points(gx[grid],gz[grid])
    far=shapely.distance(edge,p)
    h=hgt[grid]
    under=LEVEL-(LEVEL-WATER)*(far-1.4)/(SLOPE-1.4)-.035
    hit=shapely.contains(slope,p)&(far>1.4)&(shapely.distance(shapely.Polygon([*q[:,2:],*q[::-1,2:]+(q[::-1,2:]-q[::-1,:2])*3]).buffer(0),p)>.05)
    h[hit]=np.minimum(h[hit],under[hit])


def green_shore(sand,water,x0,z0):
    """Grass reaches the water on both long banks of the first pond (panorama
    509.9,-3.3 and photogoroda.com/foto-98467), there is no strip of sand.
    The bed keeps its sand, or grass would grow under water."""
    part=np.s_[-175-z0:12-z0,372-x0:580-x0]
    sand[part]*=np.where(water[part]>.5,1.,.22)


def grade(gx,gz,hgt,stone,paved,dirt,mask,x0,z0):
    """Level the recess and carry the paving up to the foot of the wall."""
    part=np.s_[int((-128-z0)//2):int((-108-z0)//2),int((474-x0)//2):int((500-x0)//2)]
    d=shapely.distance(NICHE,shapely.points(gx[part],gz[part]))
    k=np.clip(1.-(d-.55)/1.9,0.,1.)
    k*=k*(3.-2.*k)
    k*=gz[part]<-113.5
    hgt[part]+=(LEVEL-hgt[part])*k
    # Levelling left a crease behind the east end of the recess.
    for x,z,y in ((490,-120,-16.35),(492,-120,-15.75),(490,-122,-14.25),(492,-122,-13.3)):
        hgt[int((z-z0)//2),int((x-x0)//2)]=y
    # Right of the sports centre's stairs the edge of the cut jumped from one
    # 2 m cell to the next and left dark dents. Slope it evenly instead, from
    # 1.9 m beside the axis of the stairs up to the even bank at x 514.
    column=lambda x:int((x-x0)//2)
    for z in range(-136,-117,2):
        row=int((z-z0)//2)
        axis=499.1+(-115.52-z)*6.6/26.48
        low=float(np.interp(axis,(498,500,502,504),hgt[row,column(498):column(504)+1]))
        high=float(hgt[row,column(514)])
        share=.5 if z==-136 else 1.
        for x in range(504,514,2):
            k=np.clip((x-axis-1.9)/7.2,0.,1.)
            k*=k*(3.-2.*k)
            hgt[row,column(x)]+=(low+(high-low)*k-hgt[row,column(x)])*share
    floor=mask([WALL+WALK])
    stone[:]=np.maximum(stone,floor)
    for other in (paved,dirt):other*=1.-floor


def limbed(data,white,planted):
    """Marks the street spruces whose lower boughs are sawn off (byte 2).

    Both panoramas show bare trunks up to about head height over the footway.
    """
    marks=np.fromfile(data/'painted_trunks.bin','u1')
    core=np.fromfile(data/'trees.bin','<f4').reshape(-1,6)
    avenue=np.asarray(planted,float)
    for rows,swaps,first in ((core,CORE,0),(avenue,VERGE+DAM,len(white))):
        for _,(x,z,kind,_scale) in swaps:
            if kind!=2:continue
            d=np.hypot(rows[:,0]-x,rows[:,2]-z)
            i=int(d.argmin())
            if d[i]<.1:marks[first+i]=2
    # The big spruce by Gorkogo 17 stands clear of the fence and the walk.
    d=np.hypot(core[:,0]+528.49,core[:,2]-400.12)
    marks[np.flatnonzero((d<1.)&(core[:,3]==2))]=2
    marks.tofile(data/'painted_trunks.bin')
    print('Limbed spruces',int((marks==2).sum()))


def _replace(rows,swaps,height):
    """Overwrites one tree per pair and returns the changed indices."""
    changed,missed=[],[]
    for (a,b),(x,z,kind,scale) in swaps:
        d=np.hypot(rows[:,0]-a,rows[:,2]-b)
        i=int(d.argmin())
        if d[i]>1.3:
            missed.append(((a,b),(x,z,kind,scale)))
            continue
        rows[i]=x,height(complex(x,z))-.122,z,kind,scale,(x*1.7+z)%6.283
        changed.append(i)
    # Seeded trees drift when other streets change. What still stands on the
    # open ground takes the places left over; the nearest pairs go first.
    aim=np.array([t[:2] for _,t in swaps])
    for i,row in enumerate(rows):
        q=Point(row[0],row[2])
        if row[4]<.3 or not any(area.contains(q) for area in OPEN):continue
        if np.hypot(aim[:,0]-row[0],aim[:,1]-row[2]).min()<.3:continue
        if not missed:
            print('Shore tree left on open ground',row[0],row[2])
            continue
        k=min(range(len(missed)),key=lambda j:np.hypot(missed[j][0][0]-row[0],missed[j][0][1]-row[2]))
        x,z,kind,scale=missed.pop(k)[1]
        rows[i]=x,height(complex(x,z))-.122,z,kind,scale,(x*1.7+z)%6.283
        changed.append(i)
    for (a,b),_ in missed:print('No shore tree near',a,b)
    return changed


def roadside(data,white,planted,height):
    """Runs after the seeded planting, so no other street is reshuffled."""
    core=np.fromfile(data/'trees.bin','<f4').reshape(-1,6)
    white[_replace(core,CORE,height)]=0
    core.tofile(data/'trees.bin')
    # Untouched trees keep their exact values: the whitewash is a hash of them.
    rows=np.asarray(planted,float)
    changed=_replace(rows,VERGE+DAM,height)
    print('Shore trees',len(changed),'on the verges')
    planted=list(planted)
    for i in changed:planted[i]=tuple(rows[i].tolist())
    planted+=[(x,height(complex(x,z))-.12,z,2,s,(x*1.7+z)%6.283) for x,z,s in lower_lake.SPRUCES]
    return white,planted


def open_bank(planted,height):
    """The view over the water is open on the panoramas: what is left between
    the street and the lake joins the wood in the south-east corner. Runs
    after the gardens of Shkolnaya, which take trees from here as well."""
    out=list(planted)
    spare=iter(((903.5,94.6),(917.6,87.4),(911.2,82.3),(921.4,79.2),(908.8,99.4),(924.6,96.8),(905.4,71.4),(927.4,84.2),(914.6,91.8),
                (900.4,85.6),(919.8,93.2),(912.4,72.6),(926.2,91.),(907.2,78.6),(918.4,99.6),(901.6,98.8),(923.6,75.2)))
    for i,row in enumerate(out):
        x,z=row[0],row[2]
        if 572<x<905 and np.interp(x,embankment_north.CX,embankment_north.CZ)<z<-40 and row[4]>.3 and int(row[3])!=2:
            place=next(spare,None)
            if place is None:
                print('No place left for the tree at',x,z)
                continue
            a,b=place
            out[i]=a,height(complex(a,b))-.122,b,3,.8,a%6.283
            print('Moved off the open bank',x,z)
    return out
