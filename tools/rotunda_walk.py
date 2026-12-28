"""Stone stairs at the forest park and lakefront. All positions are in metres.
The long ascent has 211 steps. Locations of the bends follow the mapped route.
Landing widths and the division into flights are estimated from photographs.
"""
import math
import numpy as np
from scipy.spatial import cKDTree

WHITE = 94550848
# Below the ascent three paths meet. The broad way from the sports complex
# reaches this fork without crossing a rail. The lakeside promenade itself
# continues past the ramp. No stair or railing projects onto the shore.
FORK = (363.73,-200.51)
FOOT = (367.71,-207.39)
START = (347.51,-170.69)
PROMENADE = [START,(347.81,-174.73),(348.83,-179.63),(352.09,-184.38),
             (356.58,-189.67),(360.67,-194.91),FORK,FOOT]
FROM_GYM = [FORK,(375.16,-191.73),(391.63,-183.18),(404.13,-176.26),
            (425.2,-166.92),(451.89,-157.61),(478.23,-149.16),(501.14,-142.17)]
FROM_TREES = [(304.74,-284.53),(315.15,-272.33),(321.31,-253.8),
              (332.21,-234.46),(345.53,-218.15),(356.32,-206.82),FORK]
ROUTE = [FOOT,(379.,-219.61),(394.22,-246.12),(398.32,-256.26),
         (401.83,-276.92),(402.61,-285.31),(402.81,-290.95),(403.91,-303.16)]
RISERS = [[16,16],[15,15,15,15],[10,11],[13,13,14],[9,10],[13],[13,13]]
assert sum(map(sum,RISERS)) == 211
# Half-landings are included on both sides of each measured change in bearing.
ENDS = [.73,1.08,1.08,1.08,1.02,.746,.742,1.174]
RESTS = [[3.52],[2.43,3.54,2.43],[1.68],[3.52,2.04],[1.12],[],[1.94]]
POCKETS = {(0,1):-1, (1,2):1, (3,1):-1}
SEATS = []
# The two lowest landings open to both sides (rotRev36, the view down). The
# bench stays in the first pocket, the opposite one is empty in the picture.
TWINS = {(0,1),(1,2)}
FORK_Y = -9.723

def routes(roads):
    for r in roads:
        key=r['id']
        if key==WHITE:r.update(w=3.12,pts=ROUTE)
        if key==146905196:r.update(w=4.64,pts=FROM_GYM)
        if key==96557062:
            r.update(w=2.62,surf='stone',pts=[(348.83,-179.63),(341.41,-180.16),
                (331.19,-181.65),(318.91,-180.05),(308.32,-178.46),
                (301.11,-176.23),(294.35,-172.19),r["pts"][-1]])
        if key==96557050:
            r.update(pts=[p for p in r["pts"] if p[0]>413.65]+[(411.14,-303.57),ROUTE[-1]])

def approach_grade(gx,gz,hgt):
    # The road beside Khasanov is several metres above the waterline.
    # Restrict the grading to the near side of the bank and ease both ends.
    active=(gx>=333)&(gx<=460)&(gz<-167)&(gz>-230)
    x,z=gx[active],gz[active]
    current=hgt[active]
    mind=np.full(x.shape,1e3)
    target=current.copy()
    for points,levels,width in [
        (FROM_GYM[:5],[FORK_Y,-9.41,-8.12,-6.69,-6.41],2.75),
        (FROM_TREES[-3:],[ -4.25,-8.04,FORK_Y],1.61),
        (PROMENADE,[-16.725,-16.53,-15.58,-14.12,-12.56,-10.98,FORK_Y,FORK_Y],2.29)]:
        for a,b,y1,y2 in zip(points,points[1:],levels,levels[1:]):
            dx,dz=np.subtract(b,a)
            u=np.clip(((x-a[0])*dx+(z-a[1])*dz)/(dx**2+dz**2),0.,1.)
            distance=np.hypot(x-a[0]-dx*u,z-a[1]-dz*u)-width
            target=np.where(distance<mind,y1+(y2-y1)*u,target)
            mind=np.minimum(mind,distance)
    k=np.clip(1.-mind/5.49,0.,1.)*np.clip((-z-167.)/4.15,0.,1.)
    # Reconnect exposed banks between the three arms. A short constrained
    # relaxation avoids carving a narrow trench into each side of the ramp.
    from scipy.ndimage import gaussian_filter
    neck=(gx>=322)&(gx<=431)&(gz>=-226)&(gz<=-162)
    rows,cols=np.nonzero(neck)
    s=np.s_[rows.min():rows.max()+1,cols.min():cols.max()+1]
    fixed=np.zeros(gx.shape,dtype=bool)
    fixed[active]=mind<=.34
    hgt[active]=current+(target-current)*k*k*(3.-2.*k)
    locked=(fixed[s]|(gz[s]>=-172)|(gz[s]<-218)|
            ((gx[s]>=364)&(gz[s]<=-203))|(gx[s]<=328)|(gx[s]>420))
    field=hgt[s]
    for _ in range(32):
        avg=gaussian_filter(field,.817)
        field[~locked]=avg[~locked]


def layout(pts,lo,hi,principal,w):
    edges = np.diff(np.asarray(pts),axis=0)
    lengths = np.linalg.norm(edges,axis=1)
    if principal:
        risers, ends = RISERS, ENDS
    else:
        risers = []
        for length in lengths:
            count = max(1,round(abs(hi-lo)/.174*length/sum(lengths)))
            n = math.ceil(count/18)
            risers.append([count//n+int(i<count%n) for i in range(n)])
        ends = [.0]+[1.16]*(len(pts)-2)+[.0]
    inc = (hi-lo)/sum(map(sum,risers))
    path = [[*pts[0],lo]]
    counts, bays, twins = [], [], []
    def add(q,n=0,side=0):
        if math.dist(q,path[-1][:2]) < .001:
            return
        path.append([float(q[0]),float(q[1]),path[-1][2]+inc*n])
        counts.append(n)
        bays.append(side)
    for k,(start,move,dist,fly) in enumerate(zip(pts,edges,lengths,risers)):
        axis = move/dist
        rests = RESTS[k] if principal else [min(1.63,.092*dist)]*(len(fly)-1)
        tread = (dist-ends[k]-ends[k+1]-sum(rests))/sum(fly)
        if principal:assert .26<tread<.393, (k,tread)
        q = np.array(start)+axis*ends[k]
        add(q)
        for j,n in enumerate(fly):
            if j:
                rest = rests[j-1]
                side = POCKETS.get((k,j),0) if principal else 0
                if side:
                    normal = np.array([axis[1],-axis[0]])*side
                    pos = q + axis*rest*.5 + normal*3.443
                    SEATS.append((*np.round(pos,3),*-normal))
                    if (k,j) in TWINS:twins.append(len(bays))
                q += axis*rest
                add(q,side=side)
            q += axis*tread*n
            add(q,n)
        add(pts[k+1])
    return dict(white=principal,pts=np.round(path,4).tolist(),n=counts,bay=bays,twin=twins,w=w)

def grade(r,gx,gz,hgt,ht):
    white = r["id"]==WHITE
    pts = ROUTE if white else r["pts"]
    lo = FORK_Y if white else float(ht(*pts[0]))
    hi = float(ht(422,-297) if white else ht(*pts[-1]))
    data = layout(pts,lo,hi,white,r['w'])
    pts = np.array(data['pts'])
    if white:
        pts = np.vstack((pts, [414.22,-303.39,hi]))
    # Project actual DEM vertices onto each span. A sampled nearest vertex
    # would quantize the slope and leave dirt visible through the risers.
    active = ((gx>=min(pts[:,0])-13)&(gx<=max(pts[:,0])+13)&
              (gz>=min(pts[:,1])-13)&(gz<=max(pts[:,1])+13))
    x,z = gx[active],gz[active]
    best = np.full(x.shape,1e3)
    target = np.zeros_like(x)
    for j,(a,b) in enumerate(zip(pts,pts[1:])):
        dx,dz,dy = b-a
        u = np.clip(((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz),0,1)
        dist = np.hypot(x-a[0]-dx*u,z-a[1]-dz*u)
        below = np.minimum(.287,.047+.099*np.minimum(np.hypot(x-pts[0,0],z-pts[0,1]),
                                                       np.hypot(x-pts[-1,0],z-pts[-1,1])))
        if white and j>=len(pts)-2: below = .057*(1-u)
        if white and j==len(pts)-3: below = np.minimum(below,.047+.24*(1-u))
        target = np.where(dist<best,a[2]+dy*u-below,target)
        best = np.minimum(dist,best)
    for j,side in [*enumerate(data['bay']),*[(j,-data['bay'][j]) for j in data['twin']]]:
        if not side: continue
        a,b = pts[j:j+2]
        dx,dz = (b-a)[:2]/np.linalg.norm((b-a)[:2])
        rx,rz = x-(a[0]+b[0])*.5,z-(a[1]+b[1])*.5
        dist = np.hypot(np.maximum(abs((rx*dz-rz*dx)*side-2.95)-1.48,0),
                        np.maximum(abs(rx*dx+rz*dz)-1.72,0))
        w = np.clip(1.-dist/2.09,0,1)
        target += (a[2]-.311-target)*w
        best = np.minimum(dist+1.6,best)
    k = np.clip(1.-(best-r['w']*.5-1.071)/(6.42 if white else 4.5),0,1)
    hgt[active] += (target-hgt[active])*k*k*(3.-2.*k)
    return data

def cut(tr):
    tree = cKDTree(np.concatenate([np.linspace(a,b,45) for a,b in zip(ROUTE,ROUTE[1:])]))
    near = ((tr[:,0]>343)&(tr[:,0]<415)&(tr[:,1]<-157)&(tr[:,1]>-316))
    keep = np.ones(len(tr),dtype=bool)
    keep[near] = tree.query(tr[near,:2])[0]>2.475
    access = cKDTree(np.concatenate([np.linspace(a,b,67) for line in
                [PROMENADE,FROM_GYM,FROM_TREES] for a,b in zip(line,line[1:])]))
    near = ((tr[:,0]>282)&(tr[:,0]<502)&(tr[:,1]<-166)&(tr[:,1]>-293))
    keep[near]&=access.query(tr[near,:2])[0]>2.64
    for x,z,*_ in SEATS:
        keep &= np.hypot(tr[:,0]-x,tr[:,1]-z)>2.49
    return tr[keep]


def _ease(v):
    v=np.clip(v,0.,1.)
    return v*v*(3.-2.*v)


# Corners of the asphalt yard at the west end of the sports hall, read off the
# aerial picture (Google, 2026). Its north edge is the foot of the wooded bank.
YARD = [(396.1,-194.1),(443.2,-202.9),(436.3,-179.),(439.3,-171.),(442.3,-161.8),
        (437.6,-147.4),(423.8,-153.1),(408.2,-166.9),(403.6,-180.5),(396.1,-187.2)]


GLADE = [(406.5,-291.),(405.,-262.),(420.,-260.),(438.,-263.),(452.,-271.),
         (455.,-288.),(441.,-291.),(433.,-289.),(421.,-284.5),(412.,-287.)]
BLACK_GRASS = [(1283.,-629.5),(1287.2,-630.2),(1287.4,-637.),(1289.5,-640.8),
               (1292.6,-641.5),(1293.4,-645.5),(1298.,-648.6),(1300.,-653.),
               (1288.,-651.),(1281.5,-642.)]


def _stair_line():
    data=np.array(layout(ROUTE,FORK_Y,24.383,True,3.12)['pts'])
    SEATS[3:]=[]
    return data


def finish(gx,gz,hgt,stone,paved,wood,lawn,x0,z0):
    """Open the banks beside the ascent and level the yard.

    Runs after the trees are listed. The game picks each trunk's model by its
    place in trees.bin, and heights decide which trees the views remove.
    Photographs along the stairs show ground close to the kerbs on both sides,
    not a cutting: rotRev47, 60, 66 of yandex.com/maps/org/207166867819.
    """
    import shapely
    s=np.s_[int((-300-z0)//2):int((-138-z0)//2),int((336-x0)//2):int((470-x0)//2)]
    x,z=gx[s],gz[s]
    ground=hgt[s].copy()
    pts=_stair_line()
    best=np.full(x.shape,1e3)
    level=np.zeros(x.shape)
    for a,b in zip(pts,pts[1:]):
        dx,dz,dy=b-a
        if dx*dx+dz*dz<1e-6:continue
        u=np.clip(((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz),0,1)
        d=np.hypot(x-a[0]-dx*u,z-a[1]-dz*u)
        level=np.where(d<best,a[2]+dy*u,level)
        best=np.minimum(best,d)
    d=np.maximum(best-3.1,0.)
    from scipy.ndimage import gaussian_filter
    roof=level+.09*d+.0062*d*d
    cut=np.minimum(roof-ground,0.)*_ease((best-2.6)/2.2)
    # The tablet and the terrace keep their own grade.
    cut*=_ease((z+291.)/15.)*_ease((32.-best)/6.)
    away=_ease((best-2.4)/3.)
    ground+=cut*(1.-away)+gaussian_filter(cut,1.1)*away
    # The first landing lay in one plane with the path and flickered.
    toe=(x-FOOT[0])*.66+(z-FOOT[1])*-.75
    under=(best<2.6)&(toe>-1.1)&(toe<4.)
    ground=np.where(under,np.minimum(ground,level-.055),ground)
    yard=shapely.Polygon(YARD)
    out=shapely.distance(yard,shapely.points(x,z))
    plane=-6.38+.05*np.clip(-178.-z,0.,30.)-.12*np.clip(407.-x,0.,14.)
    north=_ease((-161.-z)/9.)*_ease((x-392.)/6.)*_ease((446.5-x)/2.5)
    bank=np.minimum(ground,plane+.61*np.maximum(out-1.,0.))
    ground+=(np.where(out<.8,plane,bank)-ground)*north
    hgt[s]=ground
    h,w=stone.shape
    j,i=np.mgrid[int(-208-z0):int(-143-z0),int(392-x0):int(448-x0)]
    flat=shapely.contains_xy(yard,i+x0+.5,j+z0+.5)
    area=(j[:,0].min(),j[:,0].max()+1,i[0].min(),i[0].max()+1)
    t=np.s_[area[0]:area[1],area[2]:area[3]]
    paved[t]=np.where(flat,1.,paved[t])
    stone[t]=np.where(shapely.contains_xy(yard.buffer(1.5),i+x0+.5,j+z0+.5),0.,stone[t])
    # Mown grass between the stairs, the tablet and the trees below.
    j,i=np.mgrid[int(-296-z0):int(-256-z0),int(400-x0):int(462-x0)]
    k=shapely.contains_xy(shapely.Polygon(GLADE),i+x0+.5,j+z0+.5).astype(float)
    k=gaussian_filter(k,1.2)
    t=np.s_[int(-296-z0):int(-256-z0),int(400-x0):int(462-x0)]
    wood[t]*=1.-k
    lawn[t]=np.maximum(lawn[t],k*(1.-stone[t]))
    # West and north of the Black Rotunda the fence encloses grass. Only the
    # part between the drum and the road is asphalt (aerial picture, black8.jpg).
    j,i=np.mgrid[int(-655-z0):int(-616-z0),int(1280-x0):int(1300-x0)]
    k=shapely.contains_xy(shapely.Polygon(BLACK_GRASS),i+x0+.5,j+z0+.5).astype(float)
    k=gaussian_filter(k,.7)
    t=np.s_[int(-655-z0):int(-616-z0),int(1280-x0):int(1300-x0)]
    paved[t]*=1.-k
    # Undergrowth follows the trees added on the slope.
    j,i=np.mgrid[int(-262-z0):int(-205-z0),int(396-x0):int(522-x0)]
    k=shapely.contains_xy(shapely.Polygon(GROVE),i+x0+.5,j+z0+.5).astype(float)
    k=gaussian_filter(k,2.5)
    t=np.s_[int(-262-z0):int(-205-z0),int(396-x0):int(522-x0)]
    wood[t]=np.maximum(wood[t],k)
    lawn[t]*=1.-k


# Tree cover between the meadow under the rotunda and the sports hall, from the
# same aerial picture. The meadow itself stays open.
GROVE = [(399.5,-256.5),(419.,-257.5),(438.,-261.),(455.,-270.),(470.,-266.),
         (486.,-248.),(505.,-250.),(521.,-257.),(521.,-222.),(484.,-211.),
         (456.,-211.),(443.,-210.),(398.,-203.5),(392.,-215.),(398.,-236.)]
MAPLE,BIRCH,LINDEN,ROWAN,ALDER,HAZEL = 4,0,3,5,10,9


# Centre line of the walk from the mosaic to the sports fork.
MOSAIC = [(348.83,-179.63),(341.41,-180.16),(331.19,-181.65),(318.91,-180.05),(308.32,-178.46),
          (301.11,-176.23),(294.35,-172.19)]


def beside_walk(tr,ht):
    """Trunks on the axis of the walk step well off its edge, crowns included. Rows keep their place."""
    import shapely
    axis=shapely.LineString(MOSAIC)
    near=(tr[:,0]>285)&(tr[:,0]<356)&(tr[:,2]>-190)&(tr[:,2]<-165)
    others=tr[near][:,[0,2]].astype(float)
    ids=np.nonzero(near)[0]
    for n,i in enumerate(ids):
        p=shapely.Point(tr[i,0],tr[i,2])
        # Large hazels within two metres close the walk at eye level.
        if axis.distance(p)>=(1.985 if tr[i,3]==HAZEL and tr[i,4]>.6 else .6):continue
        s=axis.project(p)
        a,b=axis.interpolate(max(0,s-.5)),axis.interpolate(min(axis.length,s+.5))
        u=np.array([b.x-a.x,b.y-a.y]);u/=np.hypot(*u)
        c=axis.interpolate(s)
        side=1. if (p.x-c.x)*-u[1]+(p.y-c.y)*u[0]>=0 else -1.
        options=[(np.array([c.x,c.y])+np.array([-u[1],u[0]])*k*off+u*slip)
                 for off in (4.4,5.1,5.8,3.7,3.) for k in (side,-side) for slip in (0.,1.,-1.,2.,-2.)]
        def gap(q):
            d=np.hypot(*(others-q).T);d[n]=9.
            return d.min()
        good=[q for q in options if gap(q)>1.25 and axis.distance(shapely.Point(q))>1.95]
        q=good[0] if good else max(options,key=gap)
        others[n]=q
        tr[i,[0,1,2]]=q[0],float(ht(*q))-.12,q[1]
        print('Mosaic walk trunk',i,np.round(q,2),flush=True)


def thicket(tr,g,heights):
    """Move trunks off the yard, then append the slope planting at the end."""
    import shapely
    from scipy.ndimage import map_coordinates
    field=np.asarray(heights,float).reshape(g['nz'],g['nx'])
    def ht(x,z):
        return map_coordinates(field,[[(z-g['z0'])/g['step']],[(x-g['x0'])/g['step']]],order=1)[0]
    if not SEATS:_stair_line()
    rng=np.random.default_rng(94550848)
    grove=shapely.Polygon(GROVE)
    line=shapely.LineString(ROUTE)
    lounge=shapely.unary_union([shapely.Point(a,b).buffer(3.4) for a,b,*_ in SEATS[:3]])
    walks=shapely.unary_union([shapely.LineString(p) for p in (PROMENADE,FROM_GYM,FROM_TREES)])
    tr=tr.copy()
    taken=[tuple(p) for p in tr[(tr[:,0]>330)&(tr[:,0]<530)&(tr[:,2]>-330)&(tr[:,2]<-190)][:,[0,2]]]
    def free(x,z,gap):
        a=np.array(taken)
        return np.hypot(a[:,0]-x,a[:,1]-z).min()>gap
    def pick(gap,need):
        for _ in range(4000):
            x,z=rng.uniform(394,521),rng.uniform(-272,-203)
            p=shapely.Point(x,z)
            if grove.contains(p) and p.distance(line)>need and walks.distance(p)>3.2 and lounge.distance(p)>1. and free(x,z,gap):
                taken.append((x,z))
                return x,z
    def limited(kind,x,z,size):
        tall={0:15.,3:14.,4:13.,5:7.,9:2.64,10:10.96}[kind]
        room=24.4+1.9-.085*np.hypot(x-422.,z+297.)-float(ht(x,z))
        return min(size,room/tall) if 392<x<482 else size
    yard=shapely.Polygon(YARD).buffer(1.6)
    inside=np.nonzero(shapely.contains_xy(yard,tr[:,0],tr[:,2]))[0]
    for i in inside:
        q=pick(4.2,4.)
        if q:tr[i,[0,1,2]]=q[0],float(ht(*q))-.12,q[1]
    new=[]
    def put(x,z,kind,size):
        size=limited(kind,x,z,size)
        if size>.28:new.append((x,float(ht(x,z))-.12,z,kind,size,rng.uniform(0,6.283)))
    kinds=[MAPLE,MAPLE,LINDEN,BIRCH,ROWAN,ALDER]
    for _ in range(110):
        q=pick(5.6,4.2)
        if q is None:break
        put(*q,kinds[rng.integers(6)],rng.uniform(.52,.88))
    # Self-sown shrubs press against both handrails above the lower landings
    # and form a loose row below the drum.
    for dist in np.arange(26.,line.length-9.,1.9):
        for side in (-1,1):
            if rng.random()>.66:continue
            a,b=line.interpolate(dist-.4),line.interpolate(dist+.4)
            u=np.array([b.x-a.x,b.y-a.y])/.8
            off=side*rng.uniform(2.9,5.6)
            x,z=a.x-u[1]*off,a.y+u[0]*off
            p=shapely.Point(x,z)
            if p.distance(line)<2.75 or lounge.distance(p)<.8 or not free(x,z,1.5):continue
            if np.hypot(x-410.73,z+289.26)<6. or z<-292:continue
            taken.append((x,z))
            put(x,z,HAZEL,rng.uniform(.45,.86))
    for a,b in zip(((412.,-279.),(424.,-280.5),(433.,-284.5)),((424.,-280.5),(433.,-284.5),(441.,-287.))):
        for k in np.arange(0,1,.17):
            x=a[0]+(b[0]-a[0])*k+rng.normal(0,.7)
            z=a[1]+(b[1]-a[1])*k+rng.normal(0,.8)
            if not free(x,z,1.3):continue
            taken.append((x,z))
            put(x,z,HAZEL,rng.uniform(.4,.72))
    # Pockets on the other side of the two lowest landings stay clear.
    walls=shapely.unary_union([shapely.Point(a-b*6.886,c-d*6.886).buffer(3.1) for a,c,b,d in
                               [(s[0],s[1],-s[2],-s[3]) for s in SEATS[:2]]])
    new=[v for v in new if not walls.contains(shapely.Point(v[0],v[2]))]
    for i in np.nonzero(shapely.contains_xy(walls,tr[:,0],tr[:,2]))[0]:
        q=pick(4.2,4.)
        if q:tr[i,[0,1,2]]=q[0],float(ht(*q))-.12,q[1]
    beside_walk(tr,ht)
    print('Rotunda slope',len(inside),'moved',len(new),'added',flush=True)
    return np.vstack((tr,np.array(new,dtype=tr.dtype)))
