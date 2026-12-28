"""Buildings and footways at the edge of Jubilee Park and on Gagarina.

Coordinates are local metres, +v out of the surveyed facade. Work inside
the amphitheatre and the play spaces stays with south.py and jubilee.gd.
"""
from math import cos, sin, hypot, pi

import numpy as np

from photo_kuibysheva import _at, _box


# OSM address labels for the college wings differ from the actual college
# entrance number. Keep both identities in the map index. Dimensions and
# evidence for the garage blocks are in survey_sky_infill.json.
SITES = {
    28937016: ("college",  4,-1,"public","2c5091"),
    28937024: ("sports",   2, 1,"public","2d5393"),
    353986336:("link",     1, 1,"public","2a4d8c"),
    28937015: ("workshop", 1, 1,"hall",  "acb5bd"),
    28999871: ("orchard",  2, 1,"public","3e799e"),
    28937026: ("argo",     2, 1,"public","76736d"),
    28937010: ("d27",      5, 1,"flat",  "757676"),
    354583787:("astoria",  2, 1,"public","5f4948"),
    353985446:("pavilion", 1, 1,"public","916044"),
    28937031: ("nursery",  2, 1,"public","6e6e69"),
    303901171:("rows",     1,-1,"public","8397a1"),
    303901192:("unit",     1,-1,"public","94403a"),
}
for _i,_roof in zip((935,936,937,938,939,942,943,944),
                    ("505056","6f838c","898b89","af9371","898b89","505056","898b89","505056")):
    SITES[-300000-_i] = ("yard"+str(_i),1,1 if _i<939 else -1,"hall",_roof)

DESIGNED = set(SITES)
_sites = {}
# Fence and garden on the college side of Dobrolyubova run across the
# 950 m seam. Both masks need a copy, but only one building is created.
_ARGO = (596.3659,966.2891,24.2174,12.8447,-.8083)
_SCHOOL = (374.6746,954.8633,42.958,12.5098,-.8209)
_PARKING = (686.8,976.8,117.,52.,-.8)
_TUKAYA = (445.,1150.,250.,50.,.774)
_GATE = (627.7202,1056.0442,10.48,4.62,.8108)
_PARK = (573.7,1114.6,0.,0.,-2.36)


def revise(houses,footprints=None):
    _sites.clear()
    for i,b in enumerate(houses):
        if b["id"] not in SITES:continue
        name,lv,side,kind,roof = SITES[b["id"]]
        x,z,w,d,a = b["rect"]
        if name=="pavilion":
            # The old rectangle was 23.55 by 12.23. The two small windows
            # and slatted entrance belong to a much narrower timber kiosk.
            b["rect"] = list(_GATE)
        elif name=="workshop":
            # The old south wall overlaps a long, narrow public footpath.
            b["rect"] = [668.70,896.38,61.25,22.29,2.342]
        if name in ("workshop","pavilion"):
            x,z,w,d,a = b["rect"]
            b["poly"] = []
            if footprints is not None:
                footprints[i] = _box(b["rect"],0,0,w,d)
        if side<0:a+=pi
        f = [x,z,w,d,round((a+pi)%(2*pi)-pi,6)]
        b.update(jub=name,jub_frame=f,kind=kind,lv=lv,roof=roof)
        _sites[name]=b


# Apron centre and size relative to the wall. In the kindergarten the
# doorway is set back into the courtyard between projecting wings.
STEPS = {
    "college":[(2.03,6.26,13.2,4.36)],
    "sports":[(9.42,16.32,4.27,3.54)],
    "orchard":[(-10.56,6.25,3.27,3.07),(10.36,6.25,3.27,3.07)],
    "d27":[(-9.57,5.88,3.38,3.21),(11.33,5.88,3.38,3.21)],
    "astoria":[(-5.,6.03,3.4,3.42)],
    "nursery":[(-.45,7.69,5.19,3.24)],
    "pavilion":[(0,2.31,11.86,3.)],
    "unit":[(1.34,5.04,3.6,2.07)],
    "rows":[(.02,4.74,4.48,2.07)],
}


def _grade(sites,terrain,X,Z,step):
    for name,b in sites.items():
        f = b["jub_frame"]
        for u,v,w,d in STEPS.get(name,()):
            x,z = _at(f,u,v+d*.5)
            c,s = cos(f[4]),sin(f[4])
            r = hypot(w,d)*.5+step+6.
            i,j = max(0,int((x-X-r)//step)),max(0,int((z-Z-r)//step))
            k,l = min(terrain.shape[1],int((x-X+r)//step)+2),min(terrain.shape[0],int((z-Z+r)//step)+2)
            if i>=k or j>=l:continue
            q = terrain[j:l,i:k]
            zz,xx = np.ogrid[j:l,i:k]
            dx,dz = xx*step+X-x,zz*step+Z-z
            delta = np.hypot(np.maximum(abs(dx*c+dz*s)-w*.5,0),
                             np.maximum(abs(dz*c-dx*s)-d*.5,0))
            fac = np.clip(1.-(delta-step*.42)/(3.37+.67*step),0.,1.)
            q += (b["y"]-q)*fac*fac*(3.-2.*fac)


def _paths(sites):
    tiles,paths,pads,lanes = [],[],[],[]
    def path(f,width,*coords):
        paths.append(([_at(f,u,v) for u,v in coords],width))

    for name,b in sites.items():
        f = b["jub_frame"]
        m,n = f[2]*.5,f[3]*.5
        for u,v,w,d in STEPS.get(name,()):
            tiles.append(_box(f,u,v+d*.5,w+.52,d+.96))
        if name.startswith("yard"):
            pads.append(_box(f,0,n+1.24,2*m+.34,3.16))
            continue
        if not b.get("poly"):
            for sign in (-1,1):
                tiles.extend([_box(f,0.,(n+.32)*sign,2*m+1.02,1.19),
                              _box(f,(m+.32)*sign,0.,1.19,2*n+1.02)])
        else:
            paths.append((b["poly"]+[b["poly"][0]],1.73))
        if name=="college":
            tiles.append(_box(f,2.03,13.37,15.51,14.61))
            path(f,3.41,(-30,20.5),(1.91,18.76),(28.,16.6),(48.,15.08))
            path(f,4.31,(2.03,7.),(2.03,23.64))
            path(f,2.57,(31.,16.3),(31.,8.),(31.,-25.))
        if name=="sports":
            path(f,2.27,(9.42,16.39),(9.42,23.11),(14.,26.45))
            path(f,2.62,(-20.,25.86),(17.,25.53))
        if name=="workshop":
            pads.append(_box(f,4.28,30.46,46.19,35.87))
            lanes.append(([_at(f,u,v) for u,v in [(3.14,12.4),(3.14,32.),(-41.04,32.)]],5.04))
        if name=="d27":
            for u in (-9.57,11.33):
                path(f,2.21,(u,6.3),(u,14.41))
            path(f,1.94,(-19.,10.29),(17.16,10.29))
        if name=="astoria":
            pads.append(_box(f,1.39,12.38,11.38,5.13))
            path(f,2.55,(-5.,6.33),(-5.,15.91))
            path(f,2.04,(-9.97,10.36),(10.12,10.88))
        if name=="nursery":
            path(f,2.53,(-.45,7.9),(-.45,21.13),(-3.61,23.04),(-3.61,41.03))
            path(f,2.06,(-24.,20.82),(-1.3,20.82),(21.,19.17))
            path(f,2.34,(-23.,20.82),(-23.,-19.32),(22.,-19.32),(22.,19.52))
        if name=="pavilion":
            for u in (-3.82,3.82):path(f,2.22,(u,2.42),(u,13.19))
            path(f,2.47,(-23.,12.72),(12.47,12.82),(22.,11.62))
            # Apron for the football field on the south-east side.
            pads.append(_box(_PARK,-69.,8.5,20.61,56.36))
            path(_PARK,2.27,(-55.,-62.),(-59.,-53.),(-59.,58.3),(-54.,74.8))
            path(_TUKAYA,2.42,(-111.,-12.14),(-21.,-12.23),(48.,-11.89),(133.,-11.13))
            for u in (-24.12,44.22,131.71):
                path(_TUKAYA,2.17,(u,-3.),(u,-24.99))
            path(_TUKAYA,2.59,(-110.21,8.52),(-56.,8.81))
        if name=="rows":
            pads.append(_box(f,0.,-7.57,24.7,23.8))
            path(f,1.87,(0.,5.),(0.,18.1))
        if name=="unit":
            pads.append(_box(f,-13.21,-.57,13.7,18.7))
            path(f,2.08,(1.34,5.),(1.34,15.2))
    # The upper gate parking and the Argo garden cross the terrain seam.
    pads.append(_box(_PARKING,8.,2.36,112.6,54.44))
    path(_ARGO,1.71,(-20.2,16.14),(6.,16.53),(34.,16.97),(62.,17.33))
    path(_ARGO,1.49,(4.29,11.86),(4.29,17.04))
    pads.append(_box(_ARGO,39.61,8.48,34.65,11.73))
    path(_SCHOOL,2.17,(-25.5,13.47),(24.,13.24))
    for u in (-10.56,10.36):path(_SCHOOL,1.88,(u,6.24),(u,13.3))
    path(_SCHOOL,2.32,(-1.,13.4),(-1.,38.7))
    return tiles,paths,pads,lanes


def grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    _grade(_sites,hgt,X0,Z0,gx[0,1]-gx[0,0])
    tiles,paths,pads,lanes = _paths(_sites)
    m = mask(pads,lanes)
    np.maximum(paved,m,out=paved)
    dirt *= 1.-m
    stone *= 1.-m
    m = mask(tiles,paths)
    np.maximum(stone,m*(1.-paved),out=stone)
    dirt *= 1.-m


def _houses(buildings):
    return {b["jub"]:b for b in buildings if "jub" in b}


def foundations(terrain,X,Z,DX,buildings):
    _grade(_houses(buildings),terrain,X,Z,DX)


def outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL):
    tiles,paths,pads,lanes = _paths(_houses(buildings))
    m = mask(pads,lanes)
    np.maximum(road,m,out=road)
    np.minimum(trail,255-m,out=trail)
    np.minimum(walk,255-m,out=walk)
    m = mask(tiles,paths)
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-m,out=trail)


# Boxes reserved for custom fronts and the flowering strip in front of
# the high brown gate. The same boxes also trim the random roadside pass.
_FRONT = (
    (_GATE,0.,6.7,14.4,11.38), (_PARKING,8.,2.36,114.6,55.55),
    (_ARGO,22.,13.4,81.4,12.41), (_ARGO,40.86,-2.974,31.89,14.18),
    (_ARGO,53.242,-31.534,18.92,19.48), (_ARGO,52.931,11.021,15.2,8.47),
    (_PARK,-69.,8.5,23.,58.), (_TUKAYA,6.,-15.,232.,21.),
    (_SCHOOL,0.,18.,48.,24.),
)
_SIGHT = []
for _f,_u,_v,_w,_d in _FRONT:
    _SIGHT.append((complex(*_at(_f,_u,_v)),complex(cos(_f[4]),-sin(_f[4])),
                   _w*.5,_d*.5,hypot(_w,_d)*.5))


def clear_sight(q):
    if not (320.<q.real<780. and 850.<q.imag<1300.):return False
    for p,r,w,d,limit in _SIGHT:
        if abs(p-q)>limit:continue
        point = (q-p)*r
        if abs(point.real)<w and abs(point.imag)<d:return True
    return False


def _plant(sites,tr,free):
    from scipy.spatial import cKDTree
    # Positions in the road or building frames, with variable crowns.
    rows = [
        (_TUKAYA,-7.41,6,.96,[-102,-95,-91,-84,-77,-71,-66,-61,-55,-49,-41,-36,-30,
                              -18,-11,-6,2,7,14,21,29,39,49,56,62,70,78,87,94,104,116]),
        (_TUKAYA,-16.6,0,.98,[-96,-86,-77,-62,-46,-39,-32,-14,-8,2,12,23,31,53,60,74,92,107]),
        (_TUKAYA,-20.4,3,.73,[-103,-81,-71,-50,-12,6,25,48,68,85,101,111]),
        (_SCHOOL,18.2,6,.88,[-21,-17,-11,-5.7,6,12,18]),
        (_SCHOOL,24.7,0,1.08,[-18,-9,-4,8,15,21]),
        (_ARGO,22.94,1,.77,[-3,5,13,31,40,47]),
    ]
    clear = list(_FRONT)
    for name,b in sites.items():
        f = b["jub_frame"]
        for u,v,w,d in STEPS.get(name,()):
            clear.append((f,u,v+d*.5,w+2.18,d+3.73))
        if name=="college":
            rows += [(f,12.55,3,.9,(-23.6,-19.5,-14.5,15.,20.9,24.5)),
                     (f,13.16,10.5,1.04,(-9.8,28.5))]
            clear.append((f,0.,12.51,55.,11.73))
        if name=="sports":
            rows += [(f,20.23,3,.91,(-17.7,-13.1,-7.09,2.,14.8)),
                     (f,21.53,6,1.14,(-2.39,18.78))]
        if name=="nursery":
            rows += [(f,24.97,0,.87,(-19,-11,-7,4,10,15)),
                     (f,31.28,0,.81,(-24,-15,-9,3,7,18,24)),
                     (f,36.57,6,1.08,(-18,-12,-6.76,2,11,21))]
            clear.append((f,0.,31.46,47.51,16.33))
        if name=="pavilion":
            for v in (-5.77,-9.6):
                rows.append((f,v,6,1.16,(-16.,-11,-7.,-1.,4.7,10.,15.,20.)))
    keep = np.ones(len(tr),bool)
    ids = np.flatnonzero((tr[:,0]>305)&(tr[:,0]<831)&(tr[:,1]>757)&(tr[:,1]<1464))
    x,z = tr[ids,0],tr[ids,1]
    for f,u,v,w,d in clear:
        a,b = _at(f,u,v)
        c,s = cos(f[4]),sin(f[4])
        keep[ids[(abs((x-a)*c+(z-b)*s)<w*.5)&(abs((z-b)*c-(x-a)*s)<d*.5)]]=False
    taken = cKDTree(tr[keep,:2])
    claimed,trees = [],[]
    rng = np.random.default_rng(353985446)
    for f,v,k,h,points in rows:
        for u in points:
            du,dv = rng.uniform(-.51,.51,2)
            for s in (0.,-.83,.84,-1.47,1.34):
                x,z = _at(f,u+du,v+dv+s)
                if not free(x,z):continue
                if taken.query((x,z),distance_upper_bound=2.77)[0]<2.77:continue
                if any((x-a)**2+(z-b)**2<6.86 for a,b in claimed):continue
                claimed.append((x,z))
                trees.append((x,z,k,h*rng.uniform(.894,1.141)))
                break
    return keep,np.asarray(trees,dtype="<f4").reshape(-1,4)


def landscape(tr,way,bm,spots,X0,Z0):
    seats = [(p["x"],p["z"]) for p in spots]

    def free(x,z):
        i,j = int(x-X0),int(z-Z0)
        if min(i,j)<2 or i>=way.shape[1]-2 or j>=way.shape[0]-2:return False
        return (way[j,i]<.34 and bm[j-1:j+2,i-1:i+2].max()<.22 and
                all((x-a)**2+(z-b)**2>3. for a,b in seats))

    keep,new = _plant(_sites,tr,free)
    return np.vstack((tr[keep],new))


def outer_trees(trees,road,walk,X,Z,PIXEL,sample):
    def free(x,z):
        if z<952.:return False
        i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
        if min(i,j)<1 or i>=road.shape[1]-1 or j>=road.shape[0]-1:return False
        return road[j,i]<80 and walk[j,i]<102

    keep,new = _plant(_sites,trees[:,[0,2,3,4]],free)
    if not new.size:return trees[keep]
    x,z,k,h = new.T
    yaw = np.random.default_rng(353985448).uniform(0,2*pi,len(x))
    return np.vstack((trees[keep],np.column_stack((x,sample(x,z)-.135,z,k,h,yaw)))).astype("<f4")


def park(d,stalls,stops,zebra):
    from photo_kuibysheva import checked_stalls
    # Four short rows interrupted by the three existing access lanes.
    positions = []
    rng = np.random.default_rng(18775)
    for v,row in [(-20.27,[-39,-23,-15,6,19,22,25,36,49]),
                  (-4.65,[-42,-37,-31,-16,-11,3,6,16,19,29,44,47,51]),
                  (10.62,[-38,-35,-29,-21,-17,-8,-4,2,13,24,31,36,47,51]),
                  (26.47,[-39,-31,-28,-14,-4,7,16,22,35,43])]:
        for u in row:
            positions.append((u,v+rng.uniform(-.31,.31),rng.choice((-1.,1.))*pi*.5+rng.uniform(-.041,.041)))
    frames = {b["jub"]:b["jub_frame"] for b in d.city["houses"] if "jub" in b}
    frames["lot"] = _PARKING
    checked_stalls(d,stalls,stops,zebra,frames,
                   {"lot":positions,"astoria":[(3.91,12.41,1.61),(.69,12.48,-1.57)]},outer=True)
