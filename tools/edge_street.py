"""A street of private houses that runs from the map of the centre onto the
outer grid. Both builders call the same functions, each takes its own part.
"""
import copy
import math
import numpy as np
from scipy.spatial import cKDTree
import kamyshlinskaya
from private_street import Street

EDGE = kamyshlinskaya.EDGE


def cut(line, gates):
    """Pieces of a front fence between its gates and garage doors.

    line: s0, s1, d0, d1, kind, height, colour, post, section."""
    s0,s1,d0,d1,*style = line
    at = lambda s:round(d0+(d1-d0)*(s-s0)/(s1-s0),2)
    out,a = [],s0
    for lo,hi in sorted((c-w*.5,c+w*.5) for c,w in gates if s0-w*.5<c<s1+w*.5)+[(s1,s1)]:
        if lo-a>.5:
            out.append((a,min(lo,s1),at(a),at(min(lo,s1)),*style))
        a = max(a,hi)
    return out


class Border(Street):
    part = None  # "core", "outer" or both
    room = None  # rows left on the outer list

    def _side(self, x):
        return self.part is None or (x>EDGE)==(self.part=="core")

    def planted(self):
        rows = [p for p in super().planted() if self._side(p[0])]
        return rows if self.part!="outer" or self.room is None else rows[:self.room]

    def shapes(self):
        """Outlines on the map of the centre."""
        return [kamyshlinskaya._shape(r) for r,_ in self.outlines().values() if r[0]>EDGE]

    def settle(self, bl, footprints=None):
        """After street_survey.apply. Each builder revises the houses of its list."""
        keep = self.homes,self.world
        here = {b["id"] for b in bl}
        for i,b in enumerate(bl):
            if b["id"] in keep[0] or b["id"] in keep[1]:
                kamyshlinskaya._former[b["id"]] = copy.deepcopy(b)
                if footprints is not None:
                    kamyshlinskaya._old_shapes[i] = footprints[i]
        self.homes,self.world = [{k:v for k,v in q.items() if k in here} for q in keep]
        try:
            self.revise(bl)
        finally:
            self.homes,self.world = keep
        for i,b in enumerate(bl):
            if b["id"] in keep[0] or b["id"] in keep[1]:
                b["kam"] = b.pop("row")
                for key in ("sov","sov_gate","sov_frame","sov_doors"):
                    b.pop(key,None)
                b["survey"]["boundary"] = "none"
                if footprints is not None:
                    footprints[i] = kamyshlinskaya._shape(b["rect"])

    def set_(self):
        out = self.furniture()
        for item in out["extra"]:
            item["kam"] = item.pop("row")
        out["tufts"] = self.tufts()
        return out

    def ground(self, paved, stone, dirt, x0, z0):
        keep = self.drives,self.drives_world,self.plots
        inside = lambda s,d:self.at(s,d*.5)[0]>EDGE+8.
        self.drives = [r for r in keep[0] if inside(*r[:2])]
        self.drives_world = [r for r in keep[1] if min(r[0][0],r[1][0])>EDGE+8.]
        self.plots = [r for r in keep[2] if inside(r[0],r[3])]
        try:
            self.surfaces(paved,stone,dirt,x0,z0)
        finally:
            self.drives,self.drives_world,self.plots = keep

    def outer_ground(self, layers, mask):
        """Drives on the 2 m grid. The carriageway keeps its own surface."""
        road,walk,trail = layers
        rows = [(name,[self.at(s,math.copysign(2.,d)),self.at(s,d)],half*2.) for s,d,half,name in self.drives]
        rows = [r for r in rows if min(p[0] for p in r[1])<EDGE+8.]
        layer = dict(paved=road,stone=walk,dirt=trail)
        for name in {r[0] for r in rows}:
            m = mask(lines=[r[1:] for r in rows if r[0]==name])
            m[road>128] = 0
            share = {"dirt":.8,"stone":.93,"paved":1.}[name]
            np.maximum(layer[name],(m*share).astype(m.dtype),out=layer[name])

    def _grid(self, outer):
        """1 m masks around the street, closed on the other side of the border."""
        lo,hi = self.axis.min(0)-110,self.axis.max(0)+110
        x0,z0 = [int(v)//2*2 for v in lo]
        w,h = [int(v)//2*2 for v in hi-lo]
        way,built = np.zeros((h,w),np.float32),np.zeros((h,w),np.float32)
        column = np.arange(w)+x0
        way[:,column>EDGE-3 if outer else column<EDGE+3] = 1.
        return x0,z0,way,built

    def core_trees(self, tr, ht, way, bm, x0, z0):
        u,v,free,built = self._grid(False)
        i0,j0 = max(u,x0),max(v,z0)
        i1,j1 = min(u+free.shape[1],x0+way.shape[1]),min(v+free.shape[0],z0+way.shape[0])
        own,big = np.s_[j0-v:j1-v,i0-u:i1-u],np.s_[j0-z0:j1-z0,i0-x0:i1-x0]
        free[own] = np.maximum(free[own],way[big])
        built[own] = bm[big]
        self.part = "core"
        try:
            return self.trees(tr,ht,free,built,u,v)
        finally:
            self.part = None

    def outer_trees(self, tr, road, walk, trail, building, x0, z0, pixel, sample, room):
        u,v,free,built = self._grid(True)
        i,j = int(u-x0)//pixel,int(v-z0)//pixel
        part = np.s_[j:j+free.shape[0]//pixel,i:i+free.shape[1]//pixel]
        big = lambda m:np.repeat(np.repeat(m[part],pixel,0),pixel,1)/255.
        free = np.maximum(free,np.maximum(big(road),np.maximum(big(walk),big(trail))))
        built[:] = big(building)
        self.part,self.room = "outer",max(0,room)
        try:
            return self.trees(tr,lambda a,b:float(sample(np.array([a]),np.array([b]))[0]),free,built,u,v)
        finally:
            self.part = self.room = None
