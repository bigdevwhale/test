"""Prospekt 50 let Pobedy from the oil monument to Gagarina: planting and drives.

Compared with street panoramas (data/src/street_sources.json, keys pan:av_*,
pan:pv*, pan:ln10v, pan:ks_ln*) and an overhead view. d is metres from the oil
monument, k is positive towards the even side, as in tools/avenues.py. Rows
of trees.bin keep their order, a tree is only moved, resized or replaced.
"""
import math
import numpy as np
from avenues import victory, position

# Kerbs facing the median: d, k on the odd side, k on the even side.
KERB = np.array([(55,-15.4,12.8),(200,-14.1,12.8),(262,-15.2,13.6),(290,-13.2,14.8),
                 (380,-11.7,15.9),(545,-9.5,16.7),(566,-9.3,17.),(610,-9.4,14.4),(800,-12.1,13.4)])
# Limes on the paved yard of no. 8, seen from the carriageway.
YARD = [(161.8,23.7,3,1.),(166.4,23.5,3,1.08)]
# Birch and a broad low crown hiding the end wall of no. 19, panorama key pan:pv19.
CORNER_19 = [(1011.5,822.6,0,.95),(1003.2,815.4,3,.84),(1004.9,816.6,6,1.45)]


# Lawns of the memorial square between the tiled plazas: d from, d to.
LAWNS = {1: [(569.5,579.5),(601.,634.),(652.,666.),(684.,700.),(718.,732.),(750.,765.),(786.8,795.)],
         -1: [(629.,634.),(652.,666.),(684.,700.),(718.,732.),(750.,765.),(786.8,795.)]}


def _kerb(d):
    return np.interp(d,KERB[:,0],KERB[:,1]), np.interp(d,KERB[:,0],KERB[:,2])


def trees(tr, ht):
    rng = np.random.default_rng(5011)
    d,k = victory(tr[:,0],tr[:,2])
    placed = []
    spruce = linden = lawn = front = 0
    for i in np.flatnonzero((d>57)&(d<797)&(abs(k)<13.)):
        odd,even = _kerb(d[i])
        s = 1. if k[i]>0 else -1.
        edge = even if s>0 else -odd
        a,kind,size = float(d[i]),2,0.
        if a<550:
            walk = 8. if a<285 else 5.5
            row = round(a/6.62)
            if row%3==(1 if s>0 else 0):
                # High crowns between the spruces, trunks next to the kerb.
                kind,size,off = (3 if row%2 else 4),rng.uniform(.84,1.02),edge-(1.55 if a<285 else 2.4)
                linden += 1
            else:
                size = min(rng.uniform(.78,.95),(edge-walk)*.128)
                off = min((edge+walk)*.5,edge-2.9)
                off = max(off,walk+1.1)
                if s>0 and 290<a<550:
                    # Panorama pan:av_s1111p1 (May 2025): dark spruces next to
                    # the walk, limes along the kerb, open grass between.
                    size,off = min(size,.85),walk+3.4
                spruce += 1
                if s<0 and a<150 and (row//3)%2:
                    # Panorama pan:av_s1111p0: few spruces, leafy trees between.
                    kind,size = (4,3)[row%2],size*.8
        else:
            # Open lawns of the memorial square with knee-high to man-high
            # young spruces. Nothing tall grows here in the panorama.
            size = rng.choice([.1,.13,.16,.2,.27])*rng.uniform(.9,1.1)
            for _ in range(900):
                spans = LAWNS[int(s)]
                w = np.array([v-u for u,v in spans])
                u,v = spans[rng.choice(len(spans),p=w/w.sum())]
                a = rng.uniform(u,v)
                odd,even = _kerb(a)
                off = rng.uniform(4.6,(even if s>0 else -odd)-1.5)
                if all(math.hypot(a-p,off*s-q)>2.3 for p,q in placed):break
            placed.append((a,off*s))
            # Inside the rounded fence at the crossing.
            if a>789.:a,off = min(a,791.8),min(off,8.6)
            lawn += 1
        x,z = position(a,off*s)
        tr[i,:5] = x,float(ht(x,z))-.12,z,kind,size
    # Blue spruces hide the front of Leningradskaya 33 from the avenue.
    for i in np.flatnonzero((d>302)&(d<379)&(k>29.)&(k<33.5)):
        tr[i,3],tr[i,4] = 2,rng.uniform(.8,1.02)
        front += 1
    # A maple stood on the drive between no. 8 and the house next to it.
    for i in np.flatnonzero((d>170)&(d<183)&(k>21)&(k<58)):
        # Its crown shows overhead at the kerb, the lawn by the fence is bare.
        x,z = 541.5,306.5
        tr[i,0],tr[i,1],tr[i,2] = x,float(ht(x,z))-.12,z
    # Panorama key pan:ln10v shows one low leafy tree on the lawn and no spruce.
    for i in np.flatnonzero((d>183)&(d<187)&(k>26)&(k<30)):
        x,z = 548.5,309.5
        tr[i,:5] = x,float(ht(x,z))-.12,z,3,.37
    rows = []
    for a,b,kind,size in YARD:
        x,z = position(a,b)
        rows.append((x,float(ht(x,z))-.1,z,kind,size,rng.uniform(0,6.283)))
    rows += [(x,float(ht(x,z))-.1,z,kind,size,rng.uniform(0,6.283)) for x,z,kind,size in CORNER_19]
    print("50 let Pobedy: spruces",spruce,"limes and maples",linden,"young spruces",lawn,"Leningradskaya 33",front)
    return np.vstack((tr,np.array(rows))).astype("<f4")


# Cross paths, displays and their aprons stay open: d from, d to.
GAPS = [(286.,336.),(405.5,431.5),(504.,540.)]


def infill(height):
    """Crowns missing beside the kerbs. Appended to the roadside rows, after
    all seeded planting, so that no other tree of the town changes its place."""
    rng = np.random.default_rng(1111)
    rows = []
    def add(a,b,kind,size):
        x,z = position(a,b)
        rows.append((x,height(complex(x,z))-.122,z,kind,size,rng.uniform(0,2*math.pi)))
    # The limes stand trunk to trunk along the even kerb in pan:av_s1111p1.
    for row in range(43,82):
        a = row*6.62
        if row%3==1 or any(p<a<q for p,q in GAPS) or abs(a-498.)<6.:
            continue
        add(a+rng.uniform(-.5,.5),_kerb(a)[1]-2.4+rng.uniform(-.3,.3),3,rng.uniform(.8,.98))
    print("50 let Pobedy: crowns added at the kerbs",len(rows))
    return rows


# Bright green bush down to the grass opposite no. 25 (pan:av_s1111p0): x, z, reach, height.
THICKETS = [[*map(lambda v:round(float(v),2),position(a,b)),r,h] for a,b,r,h in
            [(81.6,-13.2,2.1,4.6),(84.6,-13.4,2.5,5.6),(87.6,-13.1,2.,4.4)]]


def limbed(data):
    """Bare trunks under the spruces between the walk and the kerb (byte 2 of
    painted_trunks.bin, see photo_shore.limbed)."""
    marks = np.fromfile(data/"painted_trunks.bin","u1")
    core = np.fromfile(data/"trees.bin","<f4").reshape(-1,6)
    d,k = victory(core[:,0],core[:,2])
    at = np.flatnonzero((d>57)&(d<550)&(abs(k)<13.)&(core[:,3]==2)&(core[:,4]>.6))
    marks[at] = 2
    marks.tofile(data/"painted_trunks.bin")
    print("50 let Pobedy: limbed spruces",len(at))


def uncut(hm, x0, z0):
    """High grass between the walk and both kerbs in the May panoramas."""
    cut = np.s_[int(205-z0):int(640-z0),int(404-x0):int(840-x0)]
    zz,xx = np.mgrid[cut]
    d,k = victory(xx+x0+.5,zz+z0+.5)
    odd,even = _kerb(d)
    walk = np.where(d<285,9.2,8.3)
    lawn = (d>60)&(d<545)&(abs(k)>walk)&(k<even-.3)&(k>odd+.3)
    for p,q in GAPS:
        lawn &= ~((d>p+3)&(d<q-3)&(abs(k)<12.5))
    from scipy.ndimage import gaussian_filter
    hm[cut] *= 1.-.5*gaussian_filter(lawn.astype(np.float32),.7)
    return hm


# d from, d to, k from, k to, surface
# The forecourt of no. 8 runs from the kerb to the wall and stops at the drive.
# In the panorama the tiles also continue past the left lime, to about d=139.
DRIVES = [(171.5,180.5,20.6,57.,"paved"),(200.4,205.,20.6,33.,"stone"),
          (139.5,171.5,19.8,33.6,"stone"),
          # Grass reaches the odd kerb without a pavement (pan:av_s1111p0).
          (58.,131.,-16.6,-12.6,"turf"),
          # No path crosses the even lawn here (pan:av_s1111p1).
          (488.,494.,6.4,16.3,"turf"),
          # Lawn behind the three stelae, the square has no exit to the crossing.
          (782.8,796.,-3.4,3.4,"lawn")]

# Front of no. 22 in the frame of the wall: x to the right, z towards the road.
# Panorama pan:av_lab, distances from its bearings, about half a metre.
OFFICE = (1103.002,865.953,32.182,14.907,.748)
FRONT22 = [([(-19.,1.),(8.2,1.),(8.2,10.9),(-19.,10.9)],"lawn"),
           ([(-7.4,.6),(-3.4,.6),(-3.4,1.9),(2.,10.9),(-1.2,10.9),(-7.4,1.9)],"paved"),
           ([(5.,.2),(8.2,.2),(8.2,10.9),(5.,10.9)],"stone"),
           ([(8.4,.9),(18.4,.9),(18.4,10.9),(8.4,10.9)],"dirt")]

# Open paved apron from the hotel to the road (pan:pv17а), axes seen from the
# street. The lawns beside the entrance are not there in the panorama.
HOTEL = (927.434,758.648,18.86,17.64,.745+math.pi)
APRON = [(-12.,.2),(13.,.2),(13.,7.),(-12.,7.)]

# Houses stepped along the slope. Heights are the mean ground of the open
# lawn on both long sides, west end of the local axis first. The number of
# steps of no. 25 is visible from the square, the exact drops are estimated.
TERRACES = {28936645: ([-14.95,-14.6,-14.15,-13.7,-13.3,-12.7],4.),
            28936641: ([-10.6,-10.1,-9.35,-8.4,-7.2,-5.7],4.),
            28936656: ([-9.4,-10.9,-12.4],9.)}


def in_forecourt(q):
    """No asphalt sidewalk across the tiles of no. 8 and of the hotel."""
    d,k = victory(q.real,q.imag)
    x,z,w,b,a = HOTEL
    u = (q.real-x)*math.cos(a)+(q.imag-z)*math.sin(a)
    v = (q.imag-z)*math.cos(a)-(q.real-x)*math.sin(a)-.5*b
    return 139.<d<171.5 and 19.<k<28. or -12.<u<13. and 0.<v<7.


def terraces(houses, gx, gz, hgt, x0, z0):
    for b in houses:
        if b["id"] not in TERRACES:
            continue
        levels,flat = TERRACES[b["id"]]
        x,z,w,d,a = b["rect"]
        span = w/len(levels)
        # The drawn frame of no. 25 is turned round.
        b["levels"] = levels[::-1] if b["id"]==28936656 else levels
        mid = (np.arange(len(levels))+.5)*span-.5*w
        at = np.ravel(np.column_stack((mid-flat,mid+flat)))
        r = .5*w+14.
        sl = np.s_[max(0,int((z-z0-r)//2)):int((z-z0+r)//2)+1,
                   max(0,int((x-x0-r)//2)):int((x-x0+r)//2)+1]
        dx,dz = gx[sl]-x,gz[sl]-z
        u,v = dx*math.cos(a)+dz*math.sin(a),dz*math.cos(a)-dx*math.sin(a)
        grade = np.interp(u,at,np.repeat(levels,2))
        off = np.hypot(np.maximum(abs(v)-.5*d-2.2,0.),np.maximum(abs(u)-.5*w-1.,0.))
        k = np.clip(1.-off/6.5,0.,1.)
        hgt[sl] += (grade-hgt[sl])*k*k*(3.-2.*k)


def _polygon(house, points, name, layer, x0, z0):
    from PIL import Image,ImageDraw
    x,z,w,d,a = house
    c,s = math.cos(a),math.sin(a)
    q = np.array([(x+u*c-(v+.5*d)*s,z+u*s+(v+.5*d)*c) for u,v in points])
    i0,j0 = (q.min(0)-(x0,z0)-2).astype(int)
    i1,j1 = (q.max(0)-(x0,z0)+3).astype(int)
    im = Image.new("L",((i1-i0)*8,(j1-j0)*8))
    ImageDraw.Draw(im).polygon([((u-x0-i0+.5)*8,(v-z0-j0+.5)*8) for u,v in q],fill=255)
    m = np.asarray(im.resize((i1-i0,j1-j0),Image.BOX))/255.
    cut = np.s_[j0:j1,i0:i1]
    for key,g in layer.items():
        g[cut] = np.maximum(g[cut],m) if key==name else g[cut]*(1-m)


def surfaces(paved, stone, dirt, x0, z0):
    layer = dict(paved=paved,stone=stone,dirt=dirt)
    for a,b,k0,k1,name in DRIVES:
        c = np.array([position(u,v) for u in (a,b) for v in (k0,k1)])
        i0,j0 = (c.min(0)-(x0,z0)-2).astype(int)
        i1,j1 = (c.max(0)-(x0,z0)+3).astype(int)
        cut = np.s_[j0:j1,i0:i1]
        zz,xx = np.mgrid[cut]
        u,v = victory(xx+x0,zz+z0)
        m = np.clip(np.minimum(u-a,b-u)+.5,0,1)*np.clip(np.minimum(v-k0,k1-v)+.5,0,1)
        if name=="turf":
            stone[cut] *= 1-m
            continue
        for key,g in layer.items():
            if key!=name and not (key=="paved" and name=="stone"):
                g[cut] *= 1-m
        if name=="lawn":
            continue
        if name=="stone":
            m = m*(1-paved[cut])
        layer[name][cut] = np.maximum(layer[name][cut],m)
    _polygon(HOTEL,APRON,"stone",layer,x0,z0)
    for points,name in FRONT22:
        _polygon(OFFICE,points,name,layer,x0,z0)
