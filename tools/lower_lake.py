"""Shores of the Lower Pond north, west and east of the water.

Lines are traced on the Yandex satellite picture (undated, spring, before the
street was resurfaced in May 2025). Its registration was checked against the
centre lines of Naberezhnaya and Leningradskaya: about a metre. Panoramas of
25 May 2025 (cars at 501,44; 514,57; 529,-24; 691,-82; 776,-76; 839,-82;
869,-86; 859,140) show the pale stone slope, the pink walk above it, twin
hooded lamps and the wooden signpost. Heights are estimated: the old model
put the walk 0.7 m above the water and nothing measured contradicts it.
"""
import numpy as np
import shapely
import south_shore
from shapely import LineString,Polygon

LEVEL=-20.622
WATER=-21.32
LEDGE=.6
# The dam in the east. In the panorama 869,-86 the bridge and the top of the dam
# lie only 1-2 m below the street. The street of the game is 3 m too high above
# the water, so the dam rises towards the bridge and its stones run wider there.
CREST=-17.7
CREST_Z=(-47.6,13.)


def raised(z):
    return np.clip((CREST_Z[1]-np.asarray(z,float))/(CREST_Z[1]-CREST_Z[0]),0,1)
# Edge of the water, clockwise from the boat station to the beach.
SHORE=((533.,44.5),(531.5,39.8),(529.8,34.5),(529.,28.6),(529.5,23.2),(531.2,18.5),(536.8,11.4),(543.3,1.4),
       (548.7,-6.3),(549.4,-9.3),(548.7,-12.5),(550.1,-16.4),(553.,-19.7),(556.5,-21.4),(564.,-26.7),
       (569.9,-32.6),(576.,-38.1),(584.1,-46.1),(591.2,-50.4),(599.7,-54.3),(609.7,-56.6),(619.6,-56.7),
       (631.,-56.3),(648.,-55.6),(662.2,-54.8),(676.5,-53.),(689.9,-49.7),(701.9,-45.9),(714.,-43.),
       (726.,-41.4),(738.,-40.9),(750.1,-41.),(762.1,-42.2),(774.1,-43.9),(783.8,-45.4),(795.,-47.6),
       (817.9,-53.),(840.8,-58.5),(858.,-62.5),(873.,-65.),(877.6,-64.6),(878.3,-60.),(878.6,-50.),
       (878.9,-40.),(880.1,-20.),(881.3,-8.),(881.9,0.),(883.,20.),(885.,40.),(885.8,55.),(885.1,62.8),
       (881.2,70.),(873.6,77.6),(867.,83.3),(857.4,89.1),(848.3,93.4),(840.7,96.5),(832.6,98.7),(824.4,101.5))
# Width of the slope and of slope plus walk, by the numbers of SHORE.
SLOPE=(3.9,4.2,4.4,4.1,3.6,2.9,2.7,2.7,
       2.2,1.2,1.1,1.1,1.1,1.2,1.8,
       2.,2.,2.,2.,2.,2.,2.,
       2.,2.,2.,2.,2.1,2.1,2.1,
       2.1,2.1,2.1,2.1,2.1,2.1,2.1,
       2.1,2.1,2.1,2.1,2.1,2.2,2.5,
       2.9,2.9,2.7,2.9,3.1,2.8,2.9,3.,
       3.3,3.2,3.2,3.2,3.2,3.2,3.1,3.)
INLAND=((526.,47.3),(524.,42.6),(520.6,34.5),(520.,29.7),(520.3,25.),(521.5,20.3),(523.8,15.9),(529.8,7.3),(536.8,-2.5),
        (542.8,-9.9),(543.6,-12.8),(551.3,-24.3),(565.8,-37.3),(577.,-48.2),(584.1,-53.2),(591.2,-56.4),
        (598.3,-59.6),(609.7,-62.3),(619.6,-62.6),(631.,-62.4),(648.,-61.7),(662.2,-60.8),(678.6,-58.7),
        (689.9,-56.),(701.9,-52.2),(714.,-49.2),(726.,-47.5),(738.,-46.8),(750.1,-47.1),(762.1,-48.3),
        (774.1,-50.3),(787.4,-52.3),(800.,-54.9),(817.9,-59.4),(840.8,-64.8),(858.,-68.8),(875.2,-71.7))
EAST=((883.6,-70.),(884.,-65.),(885.4,-50.),(885.8,-40.),(887.6,-20.),(889.2,-8.),(889.7,0.),(891.7,20.),(892.7,40.),
      (892.3,55.),(891.4,62.8))
EAST=tuple((x+(2.*float(raised(z)) if z>-61 else 0.),z) for x,z in EAST)
CORNER=((874.6,-82.),(883.3,-82.5),(884.,-65.),(878.,-66.),(873.,-67.),(875.2,-71.7))
PLAZA=((825.2,104.4),(845.9,98.7),(846.5,105.),(843.6,107.6),(845.,115.),(838.,120.5),(828.,121.5),(821.5,117.5))
# Bare ground of the same way and the sand that runs up to the square.
WORN=((886.3,60.),(891.8,60.),(891.6,70.),(891.3,79.),(893.,90.),(894.,100.),(894.,113.),(886.,113.),(887.,104.),
      (890.6,99.),(888.8,88.),(886.,80.),(883.7,72.5))
BEACH=((806.,109.),(812.,106.5),(824.3,100.8),(825.4,104.4),(821.7,117.6),(806.,118.5))
TRAIL=((888.,61.),(887.6,69.),(888.6,78.),(890.,88.),(892.3,98.),(892.5,106.),(888.,117.5))
SIGNPOST=(828.6,108.5)
# Top and foot of the two flights from the street, and the piers below them.
FLIGHTS=(((685.6,-71.2),(683.1,-57.4)),((783.,-65.6),(786.4,-51.6)))
FLIGHT_IDS=(94550892,94550889)
OUTFALL_ID=373946893
OUTFALL=((547.,-18.9),(541.86,-22.))
PIERS=((680.25,-48.,-.201),(787.7,-41.9,.16))
# Shadows of the lamp posts on the satellite picture.
LAMPS=((586.5,-54.3),(609.5,-62.1),(632.5,-62.2),(657.,-61.),(710.,-50.1),(733.,-46.9),(757.,-47.7),(808.,-56.8),
       (830.,-62.2),(853.,-67.5))


def _curve(points,steps=6):
    p=np.array((points[0],*points,points[-1]),float)
    out=[]
    for a,b,c,d in zip(p,p[1:],p[2:],p[3:]):
        for t in np.arange(steps)/steps:
            out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array((*out,points[-1]))


def rows():
    """(water x,z, top x,z, metres run, walk width) at one-metre steps."""
    ring=_curve([(*p,s) for p,s in zip(SHORE,SLOPE)])
    run=np.r_[0,np.cumsum(np.hypot(*np.diff(ring[:,:2],axis=0).T))]
    at=np.linspace(0,run[-1],int(round(run[-1]))+1)
    x,z,wide=(np.interp(at,run,ring[:,k]) for k in range(3))
    # A broad tangent keeps the top edge from folding at the corners.
    from scipy.ndimage import gaussian_filter1d as soft
    tx,tz=np.gradient(soft(x,2.4,mode='nearest')),np.gradient(soft(z,2.4,mode='nearest'))
    n=np.hypot(tx,tz)
    out=np.column_stack((tz/n,-tx/n))
    p=np.column_stack((x,z))
    top=p+out*wide[:,None]
    line=LineString(np.vstack((_curve(INLAND),)))
    dam=(x>877)&(z>-61)&(z<CREST_Z[1])
    top[dam,0]+=2.*raised(z[dam])
    east=LineString(_curve(EAST))
    walk=np.zeros(len(p))
    for i,q in enumerate(top):
        if z[i]<46 and not (x[i]>877 and z[i]>-65):walk[i]=line.distance(shapely.Point(q))
        elif z[i]<62.5:walk[i]=east.distance(shapely.Point(q))
    level=np.where(dam,LEVEL+(CREST-LEVEL)*raised(top[:,1]),LEVEL)
    return np.column_stack((p,top,at,walk,level))


R=rows()


def lake(old):
    """Old outline with the traced shore in place of three of its sides."""
    k=[i for i,p in enumerate(old) if tuple(p) in ((811,108),(539,49))]
    keep=[tuple(p) for p in old[k[0]:k[1]+1]]
    out=[*keep,*(tuple(np.round(q,2)) for q in R[::3,:2]),tuple(np.round(R[-1,:2],2)),keep[0]]
    assert Polygon(out).is_valid
    return [list(map(float,q)) for q in out]


def shapes():
    slope=Polygon([*R[:,:2],*R[::-1,2:4]]).buffer(0)
    north=R[(R[:,1]<46)&~((R[:,0]>877)&(R[:,1]>-65))]
    side=R[(R[:,0]>877)&(R[:,1]>-65)&(R[:,1]<62.6)]
    walk=shapely.union_all([Polygon([*north[:,2:4],*_curve(INLAND)[::-1]]).buffer(0),
                            Polygon([*side[:,2:4],*_curve(EAST)[::-1]]).buffer(0),Polygon(CORNER)])
    return slope,walk.buffer(.4).buffer(-.4).difference(slope).difference(shapely.box(876.,-67.,891.,-56.)),Polygon(PLAZA).buffer(.05).difference(slope)


def routes(roads):
    mid=lambda a,b,line:[tuple(map(float,(q+np.array(line.interpolate(line.project(shapely.Point(q))).coords[0]))/2)) for q in R[a:b:9,2:4]]
    east=int(np.argmax((R[:,0]>877)&(R[:,1]>-60)))
    end=int(np.argmax((R[:,0]>877)&(R[:,1]>60)))
    for r in roads:
        if r['id']=='pond_north_prom':r.update(w=3.7,pts=[*mid(3,east-6,LineString(_curve(INLAND))),(879.2,-69.5)])
        elif r['id']=='pond_east':r.update(w=4.3,pts=[(879.,-79.),(880.,-69.),*mid(east,end,LineString(_curve(EAST))),TRAIL[0]])
        elif r['id']=='pond_south_prom':r['pts']=[*[p for p in r['pts'] if p[0]<820],(828.,115.)]
        elif r['id'] in FLIGHT_IDS:r.update(w=2.2,pts=list(FLIGHTS[FLIGHT_IDS.index(r['id'])]))
        elif r['id']==OUTFALL_ID:r['pts']=list(OUTFALL)
        elif r['id']=='dam_east':r['pts']=[*r['pts'][:-1],(585.6,-53.)]
        elif r['id']=='lowercross':r['pts']=[*r['pts'][:-1],(891.,34.)]
        elif r['id']=='boardwalk':r['pts']=[(903.6,86.3),(903.9,79.5),*r['pts'][1:]]
        elif r['id']=='love_west':r['pts']=[*r['pts'][:-1],(889.2,81.5)]
    # The second line of the same walk and the old links to the piers.
    roads[:]=[r for r in roads if r['id'] not in(94550915,'pier_conn_1','pier_conn_2')]
    return south_shore.routes(roads)


def bed(gx,gz,hgt,wm,wl,mask,x0,z0):
    """Water, slope, walk and the foot of the hill, over the old shore."""
    old=wl[0]['poly']
    wl[0]['poly']=lake(old)
    pond=Polygon(wl[0]['poly'])
    s=np.s_[(-92-z0)//2:(126-z0)//2,(506-x0)//2:(906-x0)//2]
    x,z,y=gx[s],gz[s],hgt[s]
    before=y.copy()
    p=shapely.points(x,z)
    shore=LineString(R[:,:2])
    d=shapely.distance(shore,p)
    from scipy.spatial import cKDTree
    i=cKDTree(R[:,:2]).query(np.column_stack((x.ravel(),z.ravel())))[1].reshape(x.shape)
    slope=np.hypot(*(R[i,2:4]-R[i,:2]).transpose(2,0,1))
    wide=slope+R[i,5]
    wet=shapely.contains(pond,p)
    end=shapely.distance(shapely.MultiPoint([R[0,:2],R[-1,:2]]),p)
    # Beyond the last stones the sandy bottom of the beach stays as it was.
    stones=(i<len(R)-1)&(d<15)
    y[:]=np.where(wet&stones,np.minimum(y,WATER-np.minimum(.12+d*.27,2.4)),y)
    dry=~wet&(d<34)&(end>2.5)
    level=R[i,6]
    face=level-(level-WATER)*np.clip((slope-LEDGE-d)/np.maximum(slope-LEDGE,.3),0,1)-.045
    flat=dry&(d<wide+.5)
    y[flat]=np.where(d<slope,face,level)[flat]
    # The hill above: the old bank starts again a few metres inland.
    streets=LineString([(504,8),(522,-12),(548,-39),(568,-59),(583,-70),(600,-73.2),(646,-74.4),(690,-71.5),(726,-65.4),(780,-66.8),(798,-68.),(845,-74.),(872,-79)])
    room=np.clip(shapely.distance(streets,p)+d-wide-.5,2.5,9.)
    k=np.clip((d-wide-.5)/room,0,1)
    k*=k*(3-2*k)
    hill=dry&~flat&(d<wide+9.5)&(R[i,5]>0)
    y[hill]=(level+(y-level)*k)[hill]
    # South-east there is no walk, the ground rises gently from the slope.
    k=np.clip((d-slope-.4)/6.,0,1)
    k*=k*(3-2*k)
    plain=dry&~flat&(R[i,5]==0)&(d<slope+6.4)
    y[plain]=(LEVEL+(y-LEVEL)*k)[plain]
    # Both flights of the boat station keep the ground they were built on.
    flights=shapely.MultiLineString([[(523.,61.5),(528.18,55.72),(533.,50.3)],[(537.6,72.7),(542.02,68.29),(547.,63.3)]])
    k=np.clip((shapely.distance(flights,p)-3.)/3.5,0,1)
    k=k*k*(3-2*k)
    y[:]=np.where(~wet&(before>y),before+(y-before)*k,y)
    settle(hgt,gx,gz)
    part=np.s_[-92-z0:126-z0,506-x0:906-x0]
    fresh=mask([wl[0]['poly']])[part]
    keep=mask([old])[part]
    wm[part]=np.maximum(wm[part]*(1-keep),fresh)
    return old


def settle(hgt,gx,gz):
    """Lowers grid points under the stones where the ground, straight between
    them, would come through. Points at the walk keep their height."""
    n=R[:,2:4]-R[:,:2]
    wide=np.hypot(*n.T)
    n/=wide[:,None]
    ledge=np.minimum(LEDGE,wide*.25)
    qs,tops=[],[]
    for d in np.arange(-.9,2.6,.2):
        ok=d<wide-ledge+.1
        qs.append((R[:,:2]+n*d)[ok])
        tops.append((WATER+(R[:,6]-WATER)*np.clip(d/(wide-ledge),-.2/(R[:,6]-WATER),1))[ok])
    q,top=np.vstack(qs),np.concatenate(tops)-.035
    u=(q-(gx[0,0],gz[0,0]))/2
    i=np.floor(u).astype(int)
    f=u-i
    # Distance of every grid point below the edge of the walk.
    near=np.unique(np.vstack([i+k for k in((0,0),(1,0),(0,1),(1,1))]),axis=0)
    from scipy.spatial import cKDTree
    p=near*2+(gx[0,0],gz[0,0])
    k=cKDTree(R[:,2:4]).query(p)[1]
    inside=((p-R[k,2:4])*-n[k]).sum(1)
    loose=np.zeros(hgt.shape,bool)
    hgt0=hgt.copy()
    loose[near[:,1],near[:,0]]=inside>.75
    floor=np.maximum(hgt-1.1,WATER-2.6)
    corner=[(i[:,1]+b,i[:,0]+a,(f[:,0] if a else 1-f[:,0])*(f[:,1] if b else 1-f[:,1])) for a in(0,1) for b in(0,1)]
    for _ in range(60):
        over=sum(hgt[r,c]*w for r,c,w in corner)-top
        if over.max()<.004:break
        free_=sum(loose[r,c]*w*w for r,c,w in corner)
        for r,c,w in corner:
            hit=(over>.002)&loose[r,c]&(w>.05)
            np.minimum.at(hgt,(r[hit],c[hit]),(hgt[r,c]-np.minimum(over*w/np.maximum(free_,.05),.4)*.6)[hit])
        hgt[loose]=np.maximum(hgt,np.minimum(floor,hgt0))[loose]
    print('Ground over the stones of the lower shore',round(float(over.max()),3),int((over>.03).sum()),q[over>.03][:6].round(1).tolist())


def even(hgt,gx,gz,flight,foot):
    """Level slabs again round the foot of a flight."""
    x,z=flight[foot]
    s=np.s_[int((z-12-gz[0,0])/2):int((z+12-gz[0,0])/2),int((x-14-gx[0,0])/2):int((x+14-gx[0,0])/2)]
    p=shapely.points(gx[s],gz[s])
    flat=shapely.contains(shapes()[1].buffer(.3),p)&(shapely.distance(LineString(flight),p)>.9)
    hgt[s]=np.where(flat,np.maximum(hgt[s],LEVEL),hgt[s])


def stairs(steps,roads,gx,gz,hgt,ht,grade):
    """Three flights end at the new walk. The old ones had their own cut."""
    fresh=[]
    for key in (*FLIGHT_IDS,OUTFALL_ID):
        r=next(r for r in roads if r['id']==key)
        if key==OUTFALL_ID:
            fresh.append(grade(r,gx,gz,hgt,ht))
            even(hgt,gx,gz,r['pts'],0)
            continue
        # The old cut had pulled the walk and the carriageway down with it.
        # They get their even height back before and after the new one.
        x,z=r['pts'][0]
        j=np.arange(int(np.ceil((z-13-gz[0,0])/2)),int(np.floor((z-.05-gz[0,0])/2))+1)
        i=np.arange(int(np.floor((x-12-gx[0,0])/2)),int(np.ceil((x+12-gx[0,0])/2))+1)
        area=np.ix_(j,i)
        line=np.linspace(0,1,len(i))
        level=np.maximum(hgt[area],hgt[j,i[0]][:,None]*(1-line)+hgt[j,i[-1]][:,None]*line)
        hgt[area]=level
        lower=hgt[j[-1]+1,i].copy()
        hgt[j[-1]+1,i]=np.maximum(lower,level[-1]-.35*(lower<level[-1]))
        fresh.append(dict(grade(r,gx,gz,hgt,ht),pale=True))
        hgt[area]=level
        even(hgt,gx,gz,r['pts'],-1)
    old=((685.1,-69.6),(782.9,-66.3),(550.4,-17.))
    left=[s for s in steps if not any(np.hypot(s['pts'][0][0]-x,s['pts'][0][1]-z)<1.5 for x,z in old)]
    assert len(left)==len(steps)-3
    return left+fresh


def trail(dirt,stone,mask,roads):
    """The worn way to the street under the pines, in place of a fan of slabs."""
    fan=mask([[(892.,58.),(906.,58.),(908.,72.),(907.,84.),(897.,84.),(892.,76.)]])
    keep=mask([],[(r['pts'],r['w']) for r in roads if r['id'] in('boardwalk','love_west')])
    stone[:]=np.where(fan>.02,np.maximum(stone*(1-fan),keep),stone)
    dirt[:]=np.maximum(dirt,mask([list(WORN)],[(list(TRAIL),2.6)])*.85)


def ground(sand,wm,mask,x0,z0):
    """No sand along the stones."""
    slope,walk,_=shapes()
    part=np.s_[-92-z0:126-z0,506-x0:906-x0]
    band=mask([list(slope.buffer(3.4).exterior.coords)])[part]*(wm[part]<.5)
    sand[part]*=1.-band
    sand[part]=np.maximum(sand[part],mask([list(BEACH)])[part]*(wm[part]<.5))


def free(x,z):
    """No old lamp or bench on the new walk, the slope or in the water."""
    return not AREA.contains(shapely.Point(x,z))


def trees(data,ht):
    """The ground under the standing trees has moved, they have not."""
    rows_=np.fromfile(data/'trees.bin','<f4').reshape(-1,6)
    near=(rows_[:,0]>506)&(rows_[:,0]<906)&(rows_[:,2]>-92)&(rows_[:,2]<126)
    y=ht(rows_[near,0].astype(float),rows_[near,2].astype(float))-.12
    moved=np.abs(rows_[near,1]-y)>.03
    rows_[np.nonzero(near)[0][moved],1]=y[moved]
    rows_.tofile(data/'trees.bin')
    print('Lower pond trees set on the new ground',int(moved.sum()))


# Small spruces along the top of the bank: dots on the satellite picture,
# young trees on the panoramas 691,-82; 714,-75 and 776,-76.
SPRUCES=((694.,-63.4,.17),(731.,-62.2,.13),(735.6,-62.,.14),(745.5,-60.5,.18),(760.,-62.6,.14),(772.2,-63.3,.13),(776.3,-63.8,.15),(780.2,-63.9,.13),
         (806.,-66.6,.13),(811.5,-67.4,.14),(820.3,-69.,.12),(828.7,-69.4,.17),(852.4,-72.3,.13))


def model():
    return dict(level=LEVEL,water=WATER,ledge=LEDGE,rows=R.round(3).tolist(),wall=np.round(_curve(INLAND,3),3).tolist(),lamps=[list(p) for p in LAMPS],
                sign=list(SIGNPOST),piers=[list(p) for p in PIERS],
                gates=[list(map(float,b)) for a,b in(*FLIGHTS,OUTFALL[::-1])])


AREA=shapely.union_all([*shapes()[:2]]).buffer(.6)
