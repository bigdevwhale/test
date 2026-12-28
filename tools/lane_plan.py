"""A private street measured on the orthophoto: rows are given in metres of the
map and turned into the frame of the street. Shared by tools/stadionny2.py,
tools/kamyshlinsky.py and tools/zemlyanichnaya.py.
"""
import math
import numpy as np
import stadionny
from edge_street import Border


class Plan(Border):
    peers = []  # all these streets: a moved tree lands in none of their clear plots
    moving = False
    keep_ = ()

    def __init__(self, axis, seed):
        super().__init__(axis,seed)
        self.verge_width,self.guard,self.shut = 4.,math.inf,[]
        Plan.peers.append(self)

    def near(self, x, z):
        best = None
        for i in range(len(self.axis)-1):
            a,length = self.axis[i],self.cum[i+1]-self.cum[i]
            u = (self.axis[i+1]-a)/length
            v = np.array((x,z))-a
            e = float(np.hypot(*(v-u*min(max(v@u,0),length))))
            if best is None or e<best[0]:
                best = e,round(float(self.cum[i]+v@u),2),round(float(v[1]*u[0]-v[0]*u[1]),2)
        return best[1:]

    def house(self, ident, x, z, w, depth, *spec, **more):
        """ident None: a building that the map does not have."""
        row = (*self.near(x,z),w,depth,*spec,more)
        if ident is None:
            self.extra.append(row)
        else:
            self.homes[ident] = row

    def garage(self, x, z, w, depth, *rest):
        s,d = self.near(x,z)
        self.garages.append((s,round(d-math.copysign(depth*.5,d),2),w,depth,*rest))

    def _gardens(self):
        """Plots that the image shows as bare beds get no automatic shrubs."""
        rows = super()._gardens()
        return [p for p in rows if not any(math.dist(p[:2],q[:2])<q[2] for q in self.shut)]

    def _open(self, points):
        hit = super()._open(points)
        if self.moving and len(points)==1 and tuple(points[0]) not in self.keep_:
            hit = hit|any(Border._open(q,points)[0] for q in self.peers if q is not self)
            # Stadionny lane is known from pictures, no stranger grows there.
            hit = hit|(stadionny.ROAD._path(3.).query(points[0])[0]<32.)
        return hit

    def trees(self, *args):
        self.moving = True
        try:
            return super().trees(*args)
        finally:
            self.moving = False

    def verge(self, *args):
        """Only destinations are checked against the neighbours: a row that
        stands on open ground of this street is moved, others keep their place."""
        self.keep_ = {(r[0],r[2]) for r in args[0]}
        self.moving = True
        try:
            return super().verge(*args)
        finally:
            self.moving,self.keep_ = False,()
