"""A street of private houses read off the overhead picture along its axis.

Rows give metres along the axis and metres beside it, positive to the right of
the direction of the street, so a table can be checked against a straightened
strip of the picture. Walls, windows and fences follow tools/private_homes.py.
"""
import base64
import json
import math
import zlib
from pathlib import Path
import numpy as np
from private_homes import Quarter,YARDS


def homes(street, lane, rows, shift=-1.):
    """[id, s, d, width along the street, depth, colour, ridge, floors]; the carriageway
    of the picture lies `shift` metres beside the axis."""
    out = []
    for i,s,d,w,deep,top,ridge,*lv in rows:
        _,u = street.frame(s)
        x,z = street.at(s,d+shift)
        out.append((i,lane,round(x,1),round(z,1),w,deep,round(math.atan2(u[1],u[0]),4),lv[0] if lv else 1,top,ridge))
    return out


def sheds(street, rows, shift=-1.):
    out = []
    for s,d,w,deep,top in rows:
        _,u = street.frame(s)
        out.append([*(round(v,1) for v in street.at(s,d+shift)),w,deep,round(math.atan2(u[1],u[0]),3),top,"shed"])
    return out


def boxes(rows, garages, shift=-1.):
    """Garages by house: s, front offset, width, depth, then as in private_homes."""
    at = {r[0]:r for r in rows}
    out = {}
    for i,v in garages.items():
        s0,d0 = at[i][1:3]
        out[i] = [((s0-s if d0>0 else s-s0),w,deep,h,wall,fabric,door,top,kind,bays,dict(off=abs(d)+(shift if d>0 else -shift),**(more[0] if more else {})))
            for s,d,w,deep,h,wall,fabric,door,top,kind,bays,*more in v]
    return out


def yard(name, street, more):
    """Crowns and beds of the overhead picture, sheds read by eye."""
    raw = json.loads((Path(__file__).parent/"strip_yards.json").read_text())[name]
    YARDS[name] = dict(homes=[],sheds=more,crowns=raw["crowns"],soil=raw["soil"])


class StripQuarter(Quarter):
    """Houses without an outline on the map join the record of a neighbour."""

    def __init__(self, *args, guests=None, earth=None, line=None, open_=(), lawns=(), dust=None, cap=None, wear=(1.,.8,.62,.8,1.), blots=(), **more):
        self.cap = cap        # most trees of the street: the town has a common limit
        self.wear,self.blots = list(wear),blots      # loose sand across the strip; holes and patches: s, d, along, across, sand, tone
        self.dust = dust      # stretch of the axis under pale crushed stone
        # open_: stretches (s0, s1, d0, d1) where the pictures show no other trees than `plants`.
        self.open_,self.lawns = open_,lawns
        super().__init__(*args,**more)
        self.earth,self.line = earth,line      # metres of the axis without asphalt, metres with own poles
        self.single = dict(self.sites)
        self.sites = {i:list(v) for i,v in self.single.items() if i not in (guests or {})}
        for i,host in (guests or {}).items():self.sites[host] += self.single[i]

    def poles(self):
        kept,self.sites = self.sites,self.single
        try:out = super().poles()
        finally:self.sites = kept
        if self.line is None:return out
        # The rest of the street has the poles of the quarter across it.
        axis = next(iter(self.lines))
        own = [k for k,p in enumerate(out["poles"]) if self._foot(axis,*p[:2])[2]<self.line]
        new = {k:n for n,k in enumerate(own)}
        return dict(poles=[out["poles"][k] for k in own],wires=[[new[a],new[b]] for a,b in out["wires"] if a in new and b in new],drops=[[new[k],*q] for k,*q in out["drops"] if k in new])

    def unplanted(self, x, z):
        """No planted roadside row on these streets."""
        return bool(self.keep(x,z)) and bool(self._to_lane([(x,z)])[0]<16.)

    def _planted(self):
        out = super()._planted()
        n = len(self.plants)
        if not self.open_:return self._best(out,n)
        axis = next(iter(self.lines))
        def bare(x,z):
            fx,fz,s = self._foot(axis,x,z)
            _,u = self.lines[axis].frame(float(s))
            d = -(x-fx)*u[1]+(z-fz)*u[0]
            return any(a<s<b and c<d<e for a,b,c,e in self.open_)
        return self._best(out[:n]+[p for p in out[n:] if not bare(*p[:2])],n)

    def _best(self, out, n):
        """The biggest crowns within the limit, every fourth place goes to the small ones."""
        if self.cap is None or len(out)<=self.cap:return out
        rest = sorted(out[n:],key=lambda p:-p[3])
        big = (self.cap-n)*3//4
        small = rest[big:]
        few = self.cap-n-big
        return out[:n]+rest[:big]+[small[k*len(small)//few] for k in range(few)]

    def plot_set(self):
        out = super().plot_set()
        if self.dust:
            lane = next(iter(self.lines.values()))
            s0,s1 = self.dust
            out["dust"] = dict(strips=[[[list(lane.at(float(s),0.)) for s in np.linspace(s0,s1,round((s1-s0)/3.2)+1)],(-3.3,-2.1,0.,2.1,3.3),self.wear,.85],*(self._blot(lane,*b) for b in self.blots)],yards=[])
        return out

    @staticmethod
    def _blot(lane, s, d, along, across, sandy, tone):
        """Hole or mended place on the dust strip: a short strip of its own, a little higher."""
        n = max(6,round(along/.3))
        line = [list(lane.at(s+along*(k/n-.5),d)) for k in range(n+1)]
        half = across*.5
        return [line,(-half,-half*.75,0.,half*.75,half),[sandy]*5,tone,.034 if sandy>.5 else .022]

    def zone(self, points, reach=34.):
        """Trees of the general planting on the lawns of the crossings serve this street too."""
        from shapely import Polygon,contains_xy
        q = np.asarray(points,float)
        out = super().zone(q,reach)
        for p in self.lawns:out |= contains_xy(Polygon(p),q[:,0],q[:,1])
        return out

    def lane_tree(self, spare=0.):
        """Lanes without asphalt; a paved street gives one point far away."""
        from scipy.spatial import cKDTree
        foot = np.vstack(list(self.foot.values()))
        foot = foot[(foot[:,2]>self.earth[0])&(foot[:,2]<self.earth[1])] if self.earth else np.full((1,3),-9e5)
        return cKDTree(foot[:,:2])

    def lanes(self, layers, x0, z0, pixel):
        """Grass verges without pavement, trodden earth where the lane has no asphalt."""
        from scipy.spatial import cKDTree
        paved,stone,dirt = layers
        a = self.fade
        i0,j0,i1,j1 = int((a[0]-x0)//pixel),int((a[1]-z0)//pixel),int((a[2]-x0)//pixel)+1,int((a[3]-z0)//pixel)+1
        cut = np.s_[j0:j1,i0:i1]
        zz,xx = np.mgrid[cut]
        x,z = xx*pixel+x0+pixel*.5,zz*pixel+z0+pixel*.5
        foot = np.vstack(list(self.foot.values()))
        d,n = cKDTree(foot[:,:2]).query(np.stack((x,z),-1))
        v = np.clip((d-3.6)/1.2,0,1)*np.clip((11.-d)/2.,0,1)*self.keep(x,z)
        stone[cut] = (stone[cut]*(1-v)).astype(stone.dtype)
        if self.earth:
            s = foot[n,2]
            k = np.clip((4.4-d)/1.6,0,1)*np.clip((s-self.earth[0])/8.,0,1)*np.clip((self.earth[1]-s)/4.,0,1)*.4
            paved[cut] = (paved[cut]*(1-k)).astype(paved.dtype)
            stone[cut] = (stone[cut]*(1-k)).astype(stone.dtype)
            dirt[cut] = np.maximum(dirt[cut],(k*235).astype(dirt.dtype))
        self.soil(layers,x0,z0,pixel)
