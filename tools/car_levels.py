"""Two simpler detail levels and shadow outlines of the cars from tools/road_cars.py.

Every part of a car is a grid of rows and columns. Rows and columns that the
eye cannot tell from a straight run at the distance of the level are left out, the kept
points, normals, colours and joints are those of the full model. Writes
data/car_levels.bin, data/cars.bin itself stays as it is.
"""
import struct
import sys
import numpy as np
import moving_mesh
from moving_mesh import Mesh, OUT, normal

_patch = Mesh.patch


def patch(self, points, *args, **kw):
    before = len(self.v)
    _patch(self,points,*args,**kw)
    self.__dict__.setdefault('grids',{})[before] = np.shape(points)[:2]


Mesh.patch = patch
import road_cars


def bend(g, a, b, tol, turn):
    """Largest departure of the lines between a and b from a straight run, 1 = the limit."""
    p0,p1,q = g[a],g[b],g[a+1:b]
    d = p1[:,:3]-p0[:,:3]
    l = (d*d).sum(-1)
    t = np.clip(((q[...,:3]-p0[:,:3])*d).sum(-1)/np.maximum(l,1e-9),0,1)[...,None]
    mix = p0+(p1-p0)*t
    e = np.linalg.norm(q[...,:3]-mix[...,:3],axis=-1)/tol
    n = np.linalg.norm(q[...,3:6]-normal(mix[...,3:6]),axis=-1)/turn
    c = abs(q[...,6:]-mix[...,6:])/np.array([.04,.04,.02,.02,.03,.03,.03,.004])
    # Shading on a part of a few pixels does not show the turn of the normal.
    n *= min(1.,np.sqrt(l.max()+np.ptp(g[...,:3],axis=(0,1)).max()**2)/.25)
    return np.maximum(np.maximum(e,n),c.max(-1)).max(1)


def keep(g, tol, turn):
    """Douglas-Peucker for whole rows."""
    out = {0,len(g)-1}
    stack = [(0,len(g)-1)]
    while stack:
        a,b = stack.pop()
        if b-a<2:
            continue
        e = bend(g,a,b,tol,turn)
        k = int(e.argmax())
        if e[k]>1.:
            out.add(a+1+k)
            stack += [(a,a+1+k),(a+1+k,b)]
    return sorted(out)


def clustered(v, t, cell):
    """Heads of the driver and passengers are free meshes, join near points."""
    key = np.floor(v[:,:3]/cell).astype(int)
    _,first,index = np.unique(key,axis=0,return_index=True,return_inverse=True)
    t = index.reshape(-1)[t]
    t = t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
    return v[first],t


def reduced(m, tol, turn, small, skip=None):
    out = Mesh()
    grids = getattr(m,'grids',{})
    base = 0
    for i,(v,t) in enumerate(zip(m.v,m.t)):
        t = np.asarray(t)-base
        base += len(v)
        if skip is not None and skip(v):
            continue
        if np.linalg.norm(np.ptp(v[:,:3],axis=0))<small:
            continue
        if i in grids:
            r,c = grids[i]
            g = v.reshape(r,c,14)
            flip = tuple(t[0])!=(0,c,1)
            rows = keep(g,tol,turn)
            cols = keep(g.transpose(1,0,2),tol,turn)
            g = g[np.ix_(rows,cols)]
            v = g.reshape(-1,14)
            r,c = g.shape[:2]
            k = np.arange(r*c).reshape(r,c)[:-1,:-1].ravel()
            t = np.stack([k,k+c,k+1,k+1,k+c,k+c+1],axis=1).reshape(-1,3)
            if flip:
                t = t[:,::-1]
        else:
            v,t = clustered(v,t,max(tol,.021))
        # Faces folded to a line by the kept rows are of no use.
        a,b,c = v[t,:3].transpose(1,0,2)
        t = t[np.linalg.norm(np.cross(b-a,c-a),axis=1)>1e-9]
        if not len(t):
            continue
        out.v.append(v)
        out.t.append(t+out.n)
        out.n += len(v)
    return out


def main():
    tmp = OUT/'car_levels.tmp'
    with tmp.open('wb') as f:
        f.write(b'CRL2')
        for index in (0,1,None,2,3):
            m = road_cars.Transit() if index is None else road_cars.Body(index,True)
            wide = 1.6 if index is None else 1.
            body = reduced(m,.0075*wide,.24,.03)
            inner = reduced(m.inside,.022*wide,.8,.11)
            glass = reduced(m.glazing,.0065*wide,.17,.03)
            shade = reduced(m,.036*wide,9.,.45)
            for v,t in [(np.vstack(q.v),np.vstack(q.t)) for q in
                        [reduced(m.inside,.08,9.,.6,lambda v:np.floor(v[0,13]*32.)>=8)]]:
                v = v.copy()
                v[:,8:10] = 0
                shade.v.append(v)
                shade.t.append(t+shade.n)
                shade.n += len(v)
            rider = lambda v:v[0,13]*32.>=8 and wide<1.1
            far = [reduced(m,.035*wide,9.,.18),
                   reduced(m.inside,.1*wide,9.,.5,rider),
                   reduced(m.glazing,.02*wide,.4,.07)]
            low = reduced(m,.07*wide,9.,.75)
            print(index,'full',[sum(map(len,q.t)) for q in (m,m.inside,m.glazing)],
                  'middle',[q.save(f)[1] for q in (body,inner,glass)],'shadow',shade.save(f)[1],
                  'light',[q.save(f)[1] for q in far],'its shadow',low.save(f)[1],flush=True)
    print('Car levels',tmp.stat().st_size)
    tmp.replace(OUT/'car_levels.bin')


if __name__ == '__main__':
    main()
