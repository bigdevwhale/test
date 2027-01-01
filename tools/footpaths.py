"""Plan on-foot journeys on real paths. Run after Godot -- shots=obstacles.

Favour the middle of the pavement, bend gently around obstacles and break
a route at any impassable crossing. Coordinates in local metres (X east,
Z south). No live map access or routing server is involved in the game.
"""
from pathlib import Path
import math
import json
from collections import Counter

import numpy as np
import shapely.ops
from PIL import Image
import shapely
from shapely import STRtree, Point, LineString, Polygon
from scipy.ndimage import map_coordinates, gaussian_filter1d
from scipy.spatial import cKDTree

from centre import world


root=Path(__file__).resolve().parents[1]
data=root/"data"
def read(path):
    return json.loads(path.read_bytes())

city=read(data/'city.json')
land=read(data/'world.json')
transport=read(data/'transport.json')
walks=read(root/'tests/walks.json')
sights=read(root/'build/clearance.json')
blocked=[Polygon(g) for g in sights["solid"] if len(g)>=3]
blocked.extend(LineString([s[:2],s[2:]]) for s in sights["rails"])
blocked.extend(Polygon(w["poly"]) for w in land["water"])
blocked.extend(Point(p).buffer(.36,quad_segs=5) for p in sights["benches"])
blocked.extend(Point(p) for p in sights["lamps"])
blocked.extend(Point(x,z).buffer(r+.16) for x,z,r in sights.get('seasonal',[]))
for i in range(7):
    forward=np.array([.682,-.731])
    side=np.array([.731,.682])
    c=np.array([394.1,198.1])-forward*(36+i*24)
    blocked.append(Polygon([c+side*x+forward*z for x,z in [(-1.75,-8.8),(1.75,-8.8),(1.75,8.8),(-1.75,8.8)]]))
for p in [(432,162),(456,124),(614,409)]:
    blocked.append(Point(p).buffer(2.12))
# Reserve the planting strips on the two terraces.
blocked.extend([Polygon([world(x,z) for x,z in [(s*a,v) for a,v in [(4.8,53),(4.8,89),(12.6,89),(12.6,53)]]]) for s in [-1,1]])
obstacles=STRtree(blocked)
roads=STRtree([LineString([p,q]) for row in transport["routes"] for p,q in zip(row["path"],row["path"][1:])])
def wood():
    # Use the actual trunks registered for collisions (including avenue
    # replacements). The source map is still useful during an initial bake.
    log=root/'build/walk_trees.bin'
    if log.exists():
        return np.fromfile(log,'<f').reshape(-1,3)
    raw=np.concatenate([np.fromfile(data/(key+'trees.bin'),'<f').reshape(-1,6) for key in ('','city_','avenue_')])
    fallback=raw[~np.isin(raw[:,3],[7,9])][:,[0,2]]
    return np.column_stack((fallback,np.full(len(fallback),.36)))
timber=wood()
trunks=cKDTree(timber[:,:2])
central=np.asarray(Image.open(data/'splat1.bin'))
outer=np.asarray(Image.open(data/'city_splat1.bin'))
h1=np.fromfile(data/'height.bin','<f').reshape(land['nz'],land['nx'])
h2=np.fromfile(data/'city_h.bin','<f').reshape(city['nz'],city['nx'])

def surface(xy):
    x,z=xy.T
    inside=(x>=-1100)&(x<1500)&(z>=-1250)&(z<950)
    h=np.empty(len(x))
    paving=np.empty((len(x),3))
    for mask,img,grid,x0,z0,res in [(inside,central,h1,-1100,-1250,1),(~inside,outer,h2,-3100,-1850,2)]:
        u=(x[mask]-x0)/res
        v=(z[mask]-z0)/res
        paving[mask]=img[v.astype(int).clip(0,len(img)-1),u.astype(int).clip(0,img.shape[1]-1),:3]/255.
        h[mask]=map_coordinates(grid,[v*.5,u*.5],order=1,mode="nearest")
    return h,paving.T

def clearance(xy,extra=.0):
    ok=trunks.query(xy,distance_upper_bound=1.5)[0]>max(.731,.842+extra)
    p=shapely.points(xy)
    ok[obstacles.query(p,predicate='dwithin',distance=.696+extra)[0]]=False
    ok[roads.query(p,predicate='dwithin',distance=2.14+extra)[0]]=False
    return ok

def unit(d):
    return d/np.maximum(np.linalg.norm(d,axis=1,keepdims=True),.00001)

def normal(p):
    u=unit(np.gradient(gaussian_filter1d(p,2.2,axis=0),axis=0))
    return np.column_stack((-u[:,1],u[:,0]))

def samples(line,step):
    v=np.asarray(line.coords)
    dist=np.r_[0,np.cumsum(np.linalg.norm(v[1:]-v[:-1],axis=1))]
    a=np.linspace(0,dist[-1],int(math.ceil(dist[-1]/step))+1)
    return np.column_stack([np.interp(a,dist,r) for r in v.T])

def runs(valid):
    marks=np.diff(np.r_[False,valid,False].astype(int))
    return zip(np.flatnonzero(marks==1),np.flatnonzero(marks==-1))

def corridor(line,width,street):
    import photo_sovetskaya
    # Dynamic programming through parallel sample columns, with a penalty
    # for bending and a hard cut if no adjacent free point exists.
    guide=samples(line,.61)
    n=normal(guide)
    offsets=np.arange(-width,width+1)*.328
    xy=guide[:,None,:]+offsets[None,:,None]*n[:,None,:]
    pts=xy.reshape(-1,2)
    h,(road,stone,dirt)=surface(pts)
    allow=clearance(pts).reshape(xy.shape[:2])
    if not street:
        quality=1.-np.maximum(stone,np.maximum(dirt*.84,road*.43))
    else:
        # The outer walks are separate meshes and not painted into the mask.
        quality=np.maximum(0,road-.41)*2.1
        allow&=np.array([not photo_sovetskaya.lawn(complex(x,z)) for x,z in pts]).reshape(allow.shape)
    cost=.29*(offsets**2)[None,:]+quality.reshape(allow.shape)*.494
    h=h.reshape(allow.shape)
    hdiff=np.abs(np.diff(h,axis=0))
    allow[1:] &= hdiff<.162
    allow[:-1] &= hdiff<.162
    cost[~allow]=np.inf
    dist=cost.copy()
    k=len(offsets)
    penalty=np.abs(np.subtract.outer(np.arange(k),np.arange(k)))
    penalty=np.where(penalty<=1,penalty*1.67,np.inf)
    prev=np.zeros(dist.shape,dtype=np.int16)
    cut=[0]
    for i in range(1,len(xy)):
        choices=dist[i-1][:,None]+penalty
        cost0=choices.min(axis=0)+cost[i]
        if np.isfinite(cost0).any():
            prev[i]=choices.argmin(axis=0)
            dist[i]=cost0
        else:
            cut.append(i)
    for start,end in zip(cut,cut[1:]+[len(guide)]):
        if end-start<26:continue
        j=np.argmin(dist[end-1])
        seq=[]
        for i in range(end-1,start-1,-1):
            seq.append(xy[i,j])
            j=prev[i,j]
        yield gaussian_filter1d(np.array(seq[::-1]),1.31,axis=0,mode='nearest')

def split_path(p,length):
    spline=LineString(p).simplify(.057)
    if spline.length<length+1:return
    q=samples(spline,.316)
    h,_=surface(q)
    valid=clearance(q,-.084)
    valid[1:] &= np.abs(np.diff(h))<.085
    valid[1:] &= np.linalg.norm(np.diff(q,axis=0),axis=1)>.186
    for start,end in runs(valid):
        if end-start<length/.32:continue
        pts=q[start+2:end-2]
        if len(pts)<3:continue
        path=LineString(pts).simplify(.021)
        if path.length<length:continue
        # Both lanes of the busier walks fit a shoulder-width apart.
        side=normal(pts)*.397
        edges=np.concatenate([pts+side,pts-side])
        clear=clearance(edges,-.184)
        # People walk on the two side lanes, which can be steeper than the middle.
        for lane in (pts+side,pts-side):
            run=np.maximum(np.linalg.norm(np.diff(lane,axis=0),axis=1),.07)
            if np.any(np.abs(np.diff(surface(lane)[0]))/run>.33):clear[:]=False
        yield path,bool(np.all(clear))

def guides():
    import photo_sovetskaya
    from highways import SIDEWALK, GREEN
    for k in ('lower promenade','upper lakeside loop','park to Ikhlas','branch crossings','garden west',
              'playing fields','swan lake to oil monument','victory avenue','gorky east','gorky west',
              'lodge','fair','wedding hall to stage','osipenko yard','spring','quay and dock','skate plaza',
              'stadium walk','geophysics pond','geophysics court','ski jumping runouts','ice arena'):
        p=walks[k]
        if k=='branch crossings':p=p[:5]
        if k=='fair':p=p[2:]
        if k=='swan lake to oil monument':p=p[:15]
        if k=='gorky west':p=p[4:]
        if k=='skate plaza':p=p[6:]
        yield k,LineString(p),5,0
    yield 'ascent to Gorky', LineString(walks['gorky statue'][6:]),4,0
    yield 'statue turn', LineString(walks['gorky truss to monument'][7:-1]),3,0
    yield 'wooded bank', LineString(walks['gorky two crossings'][2:8]),3,0
    yield 'oil approach',LineString([[400,170],[421,157]]+walks['center to ponds to rotunda'][3:10]),6,0
    for s in [-1,1]:
        a=np.array([394.1,198.1])+np.array([.731,.682])*s*7.981
        yield 'parterre',LineString([a-np.array([.682,-.731])*d for d in (226,36,19)]),4,0
        yield 'square',LineString([world(u*s,v) for u,v in [(8,29),(15.3,50),(15.3,92),(9,102),(7,137)]]),5,0
        yield 'upper promenade',LineString([world(u*s,v) for u,v in [(4.3,47),(2.3,56),(2.3,86),(4.5,97)]]),4,0
    import osipenko
    import embankment_north,pond_stair
    yield 'Ikhlas',LineString(embankment_north.beside()),2,1
    yield 'pond corner',LineString(pond_stair.LOWER[1:]),4,0
    yield 'Osipenko',LineString(osipenko.WALK),4,0
    yield 'plaza',LineString([world(u,46) for u in (-37,37)]),6,0
    yield 'Tukay',LineString([world(-4.3,v)for v in (-121,-83)]),5,0
    yield 'playground',LineString([(8.,40.8),(7.7,47.87),(7.8,56.21),(4.1,62.32),(-3.13,71.67)]),4,0
    yield 'Jubilee',LineString([(521,1156),(542,1136),(568,1115),(599,1077),(615,1060)]),5,0
    yield 'station',LineString([(46,3883),(64,3887),(94,3891)]),5,0
    yield 'market',LineString([(407,811),(430,836),(453,870),(483,908)]),4,0
    for k,line in photo_sovetskaya.strolls(city['houses']+land['houses']):yield k,LineString(line),3,0
    for i,rec in enumerate(city['streets']):
        if ('Осипенко' in rec['n'] or not any(t in rec['n'] for t in SIDEWALK+GREEN+("М. Джалиля","Добролюбова","Садриева","Свердлова","Лыжная","Вокзальная","Менделеева"))):continue
        axis=LineString(rec['p'])
        if axis.length<64:continue
        for sign in (-1,1):
            guide=axis.offset_curve((float(rec['w'])*.5+2.464)*sign).difference(embankment_north.side())
            for piece in shapely.get_parts(guide):
                if piece.length>=55:yield rec['n'],piece,2,1

def shorten_ends(routes):
    # People wait at the end of a route. Keep that spot off any other walk.
    lines=[LineString(r['p']) for r in routes]
    index=STRtree(lines)
    count=0
    for i,line in enumerate(lines):
        lo,hi=0.,line.length
        for end in (0,1):
            for cut in np.arange(0.,3.61,.4):
                at=line.interpolate(cut if end==0 else line.length-cut)
                if not any(j!=i for j in index.query(at,predicate='dwithin',distance=1.62)):break
            else:continue
            if cut>0:
                if end==0:lo=cut
                else:hi=line.length-cut
        if hi-lo<line.length and hi-lo>19.:
            routes[i]['p']=np.round(shapely.ops.substring(line,lo,hi).coords,3).tolist()
            count+=1
    print('Shortened',count,'routes that ended on another walk')

def main():
    routes=[]
    total=Counter()
    for name,line,width,street in guides():
        for path in corridor(line,width,street):
            for part,wide in split_path(path,42. if street else 20.):
                if street and abs(part.centroid.x-600)>2800:continue
                if street and part.centroid.y>4170:continue
                routes.append(dict(p=np.round(part.coords,3).tolist(),side=wide,street=bool(street)))
                total['streets' if street else name]+=int(part.length)
    shorten_ends(routes)
    print('Walks',len(routes),'wide',sum(row['side']for row in routes),'lengths',sum(total.values()),'m')
    print(dict(total))
    (data/'footways.json').write_text(json.dumps(routes,ensure_ascii=False,separators=(',',':'))+'\n',encoding='utf-8')

if __name__=="__main__":
    main()
