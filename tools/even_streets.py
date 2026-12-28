"""Even slopes where the ledge of a graded yard or building lies across a street.

Modules that level a square, a stadium or the ground of a house set a fixed
height with a rim of 5 to 12 m. In the places of ZONES that rim runs over the
carriageway as a step of 1 to 4 m, or the ground of the house itself lies on
another level than the open elevation of the street; the panoramas named there show an even
street. The step is spread along the street, the levels at both ends, the
houses, the water and the steps keep their height.
"""
import math
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree

# L-shaped houses whose bounding rectangle covers a street: the ground is levelled under
# their real outline (None) or the given one. Shkolnaya 9 (ks_pub9), the sanatorium (av_gr36).
BENT = {88734637:[(1432,-245),(1462,-193),(1461,-185),(1463,-130),(1426,-136),(1420,-185),(1418,-238)],31132527:None}

# x, z, radius of the place and length over which the slope is spread, all in metres; then
# 1 to fill only and -1 to cut only, so that the level ground on the other side stays, or 0.
ZONES = [
    (871.,134.,55.,80.,1),(752.,239.,50.,72.,-1),  # Leningradskaya on both sides of the shopping centre (ks_ln25, ks_ln27)
    (940.,745.,45.,44.,0),                         # 50 let Pobedy at the hotel (pv17a, pv17, pv20)
    (-749.,464.,35.,56.,0),                        # Zavarykina at the sanatorium (av_gg36, av_gr36)
    (1222.,-163.,45.,60.,1),(1190.,-196.,25.,40.,-1),(1212.,-203.,25.,40.,-1), # roundabout (atmos_s1078_1, av_nb18a)
    (790.,852.,14.,40.,0),(826.,884.,12.,30.,0),   # paths down to the pond by the hotel: no picture shows steps
]


def outside(x, z, poly):
    """Distance to the outline, nothing inside."""
    p = np.asarray(poly,float)
    far,cross = np.full(x.shape,1e9),np.zeros(x.shape,bool)
    for (ax,az),(bx,bz) in zip(p,np.roll(p,-1,axis=0)):
        dx,dz = bx-ax,bz-az
        t = np.clip(((x-ax)*dx+(z-az)*dz)/max(dx*dx+dz*dz,1e-9),0.,1.)
        far = np.minimum(far,np.hypot(x-ax-t*dx,z-az-t*dz))
        cross ^= ((az>z)!=(bz>z))&(x<ax+(z-az)*dx/(dz if dz else 1e-9))
    return np.where(cross,0.,far)


# Discs of the esplanade at the registry office: the photos show one even paving (zags5 to 7).
ESPLANADE = {(394.1,198.1),(444.,136.),(478.,109.)}


def tilt(hgt, gx, gz, x, z, r):
    """Half of the natural fall across a disc."""
    m = np.hypot(gx-x,gz-z)<r
    a = np.column_stack((gx[m]-x,gz[m]-z))
    g = np.linalg.lstsq(np.column_stack((a,np.ones(len(a)))),hgt[m],rcond=None)[0]
    return .5*(g[0]*(gx-x)+g[1]*(gz-z))


def _dense(points, step=2.):
    p = np.asarray(points,float)
    s = np.r_[0.,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]
    if s[-1]<step:return p[[0,-1]]
    t = np.linspace(0.,s[-1],max(2,int(math.ceil(s[-1]/step))+1))
    return np.column_stack((np.interp(t,s,p[:,0]),np.interp(t,s,p[:,1])))


def ease(hgt, X0, Z0, step, roads, houses, water, zones=None):
    """Changes hgt in place. roads: pts, w, kind; houses: rect, poly; water: mask of the
    grid with twice the detail."""
    wet = water[::2,::2]>.4
    wet = np.pad(wet,[(0,max(0,n-k)) for n,k in zip(hgt.shape,wet.shape)],mode="edge")[:hgt.shape[0],:hgt.shape[1]]
    for x,z,reach,length,way in ZONES if zones is None else zones:
        far = reach+3.*length+10.
        i0,i1 = max(0,int((x-far-X0)//step)),min(hgt.shape[1],int((x+far-X0)//step)+2)
        j0,j1 = max(0,int((z-far-Z0)//step)),min(hgt.shape[0],int((z+far-Z0)//step)+2)
        h = hgt[j0:j1,i0:i1]
        zz,xx = np.mgrid[j0:j1,i0:i1]
        xx,zz = xx*step+X0,zz*step+Z0
        read = lambda p:nd.map_coordinates(h,[(p[:,1]-Z0)/step-j0,(p[:,0]-X0)/step-i0],order=1,mode="nearest")
        lines = []
        for r in roads:
            if r["kind"] in ("steps","path","track"):continue
            p = _dense(r["pts"])
            inside = np.hypot(p[:,0]-x,p[:,1]-z)<far-4.
            edge = np.flatnonzero(np.diff(np.r_[0,inside.astype(int),0]))
            for a,b in zip(edge[::2],edge[1::2]):
                if b-a>4 and np.hypot(p[a:b,0]-x,p[a:b,1]-z).min()<reach:lines.append((p[a:b],r["w"]*.5))
        if not lines:continue
        # Room to change: full on the street, nothing under houses and water.
        near = lambda m:nd.distance_transform_edt(~m[j0:j1,i0:i1])*step if m[j0:j1,i0:i1].any() else np.full(h.shape,99.)
        keep = np.clip((near(wet)-3.)/6.,0.,1.)
        for b in houses:
            u,v,w,d,a = b["rect"]
            if math.hypot(u-x,v-z)>far+math.hypot(w,d)*.5:continue
            c,q = math.cos(a),math.sin(a)
            o = outside(xx,zz,b["poly"] or [(u+i*w/2*c-j*d/2*q,v+i*w/2*q+j*d/2*c) for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))])
            keep = np.minimum(keep,np.clip((o-4.5)/4.,0.,1.))
        for r in roads:
            if r["kind"]!="steps":continue
            p = _dense(r["pts"])
            if np.hypot(p[:,0]-x,p[:,1]-z).min()>far:continue
            o = cKDTree(p).query(np.column_stack((xx.ravel(),zz.ravel())))[0].reshape(h.shape)
            keep = np.minimum(keep,np.clip((o-r["w"]*.5-1.)/4.,0.,1.))
        rim = np.clip((reach+length-np.hypot(xx-x,zz-z))/length,0.,1.)
        keep *= rim*rim*(3.-2.*rim)
        for turn in range(3):
            points,level,half = [],[],[]
            for p,w in lines:
                y = read(p)
                sigma = length/2./(1.73 if turn else 1.)
                # Straight continuation at the ends, so they keep their height and slope.
                n = min(len(y)-1,int(sigma*2)+1)
                q = np.r_[2*y[0]-y[n:0:-1],y,2*y[-1]-y[-2:-n-2:-1]]
                points.append(p);level.append(nd.gaussian_filter1d(q,sigma/2.)[n:n+len(y)]);half.append(np.full(len(p),w))
            points,level,half = np.vstack(points),np.hstack(level),np.hstack(half)
            dist,i = cKDTree(points).query(np.column_stack((xx.ravel(),zz.ravel())),k=min(8,len(points)),distance_upper_bound=20.)
            ok = np.isfinite(dist);i = np.where(ok,i,0)
            w = np.where(ok,np.clip(1.-(dist-half[i]-1.2)/8.,0.,1.),0.)
            w = w*w*(3.-2.*w)
            ww = w/(np.where(ok,dist,1.)+.7)**2
            s = ww.sum(1)
            target = np.where(s>0,(level[i]*ww).sum(1)/np.maximum(s,1e-9),0.).reshape(h.shape)
            move = target-h
            if way:
                move = way*np.maximum(way*move,0.)
            h += move*w.max(1).reshape(h.shape)*keep
    spread(hgt,X0,Z0,step,(-700,-540,-70,200),FORECOURT,RAMPS,(14.79,15.32))
    spread(hgt,X0,Z0,step,(-720,-630,410,500),None,GATE,(14.9,))
    for b in houses:
        if b["id"] in PLINTHS:lower(hgt,X0,Z0,step,b)


# Forecourt of Yunost and the ice arena: one even sheet of asphalt up to the walls (av_ya_s7,
# s8, s9). The doors keep their levels, 14.79 and 15.32; in between the sheet leans a little
# towards the street. FORECOURT: outline of the asphalt. RAMPS: streets that leave it, with
# x, z, level (None: level of the sheet) and half the width.
FORECOURT = [(-659.,-32.),(-617.,-43.),(-600.,-40.),(-597.,-14.),(-600.,4.),(-613.,24.),(-622.,42.),(-630.,66.),
             (-633.,79.),(-655.,81.),(-642.,24.),(-657.,18.),(-664.,-8.)]
RAMPS = [([(-641.,74.,None),(-644.,96.,13.6),(-642.,115.,12.2),(-637.,124.,11.5),(-625.,140.,10.1),(-611.,154.,8.7),(-596.,168.,7.2),(-582.,181.,6.1)],4.),
         ([(-602.,-3.,None),(-594.,-9.,14.),(-588.,-16.,13.2),(-581.,-24.,12.4),(-578.,-33.,11.9),(-578.,-43.,11.8)],3.6),
         ([(-583.,-17.,12.8),(-589.,1.,11.8),(-595.,20.,10.6),(-604.,38.,9.3),(-608.,57.,7.7),(-605.,77.,5.5),(-604.,97.,3.9),(-604.,107.,3.8)],3.2)]
# The gate of the sanatorium from Gorkogo into its garden court (av_gr36).
GATE = [([(-691.,438.,13.4),(-674.,455.,14.5),(-657.,472.,15.6)],3.4)]


def sheet(x, z):
    """Height of the forecourt."""
    k = np.clip((22.-z)/54.,0.,1.)
    u = (x+634.)*math.cos(.194)+(z-64.)*math.sin(.194)
    return 14.79+.53*k*k*(3.-2.*k)-.015*np.maximum(0.,u)*np.clip((z+45.)/40.,0.,1.)


def spread(hgt, X0, Z0, step, box, floor, ramps, keep=()):
    """Sets the sheet inside the outline `floor` and the ramps; the ground beside them is
    stretched evenly over 11 m to the present relief. keep: levels of walls, left alone."""
    i0,i1,j0,j1 = [int(round(v/step)) for v in (box[0]-X0,box[1]-X0,box[2]-Z0,box[3]-Z0)]
    h = hgt[j0:j1,i0:i1]
    zz,xx = np.mgrid[j0:j1,i0:i1]
    xx,zz = xx*step+X0,zz*step+Z0
    level = sheet(xx,zz)
    near = outside(xx,zz,floor) if floor else np.full(h.shape,99.)
    fixed = near<=0.
    for p,half in ramps:
        p = np.array([(x,z,float(sheet(np.array(x),np.array(z))) if y is None else y) for x,z,y in p])
        s = np.r_[0.,np.cumsum(np.hypot(*np.diff(p[:,:2],axis=0).T))]
        t = np.linspace(0.,s[-1],int(s[-1])+1)
        line = np.column_stack([np.interp(t,s,p[:,k]) for k in range(3)])
        line[:,2] = nd.gaussian_filter1d(line[:,2],4.,mode="nearest")
        d,k = cKDTree(line[:,:2]).query(np.column_stack((xx.ravel(),zz.ravel())))
        d,k = d.reshape(h.shape),k.reshape(h.shape)
        new = (d<=half)&~fixed
        level = np.where(new,line[k,2],level)
        fixed |= new
        near = np.minimum(near,np.maximum(0.,d-half))
    free = (near<11.)&~fixed
    for y in keep:free &= abs(h-y)>=.02
    out = np.where(fixed,level,h)
    for _ in range(900):
        mean = (np.roll(out,1,0)+np.roll(out,-1,0)+np.roll(out,1,1)+np.roll(out,-1,1))*.25
        out = np.where(free,mean,out)
    hgt[j0:j1,i0:i1] = out


# Houses along a slope: the ground follows the hill and the base of the wall is exposed in
# steps (game/streets/stepped_plinth.gd). For both long sides: metres along the rectangle and
# ground level, read off the untouched relief. The ground is only ever lowered.
PLINTHS = {
    28999855:([(-20.,11.),(-12.,9.3),(0.,9.2),(8.,8.8),(16.,8.4),(24.,8.),(32.,7.6),(40.,7.1)],
              [(-22.,11.),(-14.,9.3),(0.,8.9),(8.,8.6),(16.,8.3),(24.,8.1),(28.,8.),(32.,7.6),(40.,7.)]),
    28966414:([(-52.,13.7),(-41.,14.),(-21.,14.),(-10.,14.1),(0.,14.3),(10.,14.7),(21.,15.2),(31.,15.56),(41.,17.5)],
              [(-52.,13.9),(-41.,14.3),(-31.,14.36),(-21.,14.4),(-10.,14.6),(0.,15.),(10.,15.56),(20.,17.5)]),
}


def lower(hgt, X0, Z0, step, b):
    x,z,w,d,a = b["rect"]
    r = w*.5+14.
    sl = np.s_[int((z-r-Z0)//step):min(hgt.shape[0],int((z+r-Z0)//step)+1),int((x-r-X0)//step):int((x+r-X0)//step)+1]
    zz,xx = np.mgrid[sl]
    dx,dz = xx*step+X0-x,zz*step+Z0-z
    c,s = math.cos(a),math.sin(a)
    u,v = dx*c+dz*s,dz*c-dx*s
    one,two = [np.interp(u,*zip(*side)) for side in PLINTHS[b["id"]]]
    m = np.clip(v/d+.5,0.,1.)
    y = one*(1.-m)+two*m
    k = np.clip(1.-(np.hypot(np.maximum(abs(u)-w*.5,0.),np.maximum(abs(v)-d*.5,0.))-2.5)/7.,0.,1.)
    k = k*k*(3.-2.*k)
    hgt[sl] += np.minimum(y-hgt[sl],0.)*k
