"""Fast exact check whether a new point stands too close to earlier ones."""
import bisect
import math
import numpy as np


class Near:
    """Points in square cells. near(p, gap) equals any(math.dist(p,q)<gap for q in points)."""

    def __init__(self, cell, points=()):
        self.cell,self.cells = cell,{}
        for p in points:self.add(p)

    def add(self, p):
        p = float(p[0]),float(p[1])
        self.cells.setdefault((math.floor(p[0]/self.cell),math.floor(p[1]/self.cell)),[]).append(p)

    def near(self, p, gap):
        p = float(p[0]),float(p[1])
        n = math.ceil(gap/self.cell)
        i,j = math.floor(p[0]/self.cell),math.floor(p[1]/self.cell)
        cells = self.cells
        for a in range(i-n,i+n+1):
            for b in range(j-n,j+n+1):
                for q in cells.get((a,b),()):
                    if math.dist(p,q)<gap:return True
        return False


def draw(rng, centre, radii, some, accept, single=False):
    """The first point of the loop
        for r in radii: p = x+rng.uniform(-r,r), z+rng.uniform(-r,r)
    that passes some(points), which takes an array, and accept(p). None without one.
    Counted in blocks. single: the centre is of single precision and so are the sums. The generator is left as the plain loop would leave it."""
    x,z = float(centre[0]),float(centre[1])
    start,size = 0,8
    while start<len(radii):
        r = np.asarray(radii[start:start+size],float)
        state = rng.bit_generator.state
        raw = rng.random((len(r),2))
        a,b = -r+(r+r)*raw[:,0],-r+(r+r)*raw[:,1]
        if single:points = np.column_stack((np.float32(x)+a.astype("f4"),np.float32(z)+b.astype("f4")))
        else:points = np.column_stack((x+a,z+b))
        for k in np.flatnonzero(some(points)):
            p = (points[k,0],points[k,1]) if single else (float(points[k,0]),float(points[k,1]))
            if accept(p):
                rng.bit_generator.state = state
                rng.random((int(k)+1,2))
                return p
        start += size
        size = min(size*2,256)
    return None


class Line:
    """np.interp over fixed knots, many times faster for single numbers."""

    def __init__(self, x, y):
        self.x,self.y = np.asarray(x,float),np.asarray(y,float)
        self.a,self.b = self.x.tolist(),self.y.tolist()

    def __call__(self, v):
        if not isinstance(v,float):return np.interp(v,self.x,self.y)
        a,b = self.a,self.b
        j = bisect.bisect_right(a,v)-1
        if j<0:return b[0]
        if j>=len(a)-1:return b[-1]
        if a[j]==v:return b[j]
        return (b[j+1]-b[j])/(a[j+1]-a[j])*(v-a[j])+b[j]
