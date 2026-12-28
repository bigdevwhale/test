"""Streets of private houses laid out in the frame of the carriageway.

s - metres along the axis, d - offset from it, positive to the right of the
direction of travel. Same records as tools/shkolnaya.py, drawn by
game/streets/private_row.gd. All output is in world metres.
"""
import bisect
import math
import numpy as np
from scipy.spatial import cKDTree
from near import Near,draw


class Street:
    def __init__(self, axis, seed):
        self.axis = np.array(axis,float)
        self.cum = np.r_[0,np.cumsum(np.linalg.norm(np.diff(self.axis,axis=0),axis=1))]
        self.seed = seed
        self.homes,self.extra,self.world = {},[],{}
        self.fences,self.sides,self.gates,self.garages = [],[],[],[]
        self.pipes,self.plants,self.drives,self.lines = [],[],[],[]
        self.awnings,self.boxes_world,self.pipes_world = [],[],[]
        self.plants_world,self.drives_world,self.clear_lines = [],[],[]
        self.clear_areas,self.plots,self.tunnels = [],[],[]
        self.lanes = []
        self.blocks = []
        self.open = []
        self.orchard = []
        self.verge_width = 8.5
        self.dropped = 0
        self.bare = []  # boxes x0, x1, z0, z1 left without automatic shrubs
        self.guard = 22.  # shrubs nearer to the axis need a fence before them

    def frame(self, s):
        i = min(max(bisect.bisect_left(self._knots()[0],s)-1,0),len(self.axis)-2)
        u = (self.axis[i+1]-self.axis[i])/(self.cum[i+1]-self.cum[i])
        return self.axis[i]+u*(s-self.cum[i]), u

    def _knots(self):
        """The axis as plain lists, single points are found faster in them."""
        k = getattr(self,"_plain",None)
        if k is None or k[2] is not self.axis or k[3] is not self.cum:
            k = self._plain = self.cum.tolist(),self.axis.tolist(),self.axis,self.cum
        return k

    def at(self, s, d):
        cum,axis,*_ = self._knots()
        s,d = float(s),float(d)
        i = min(max(bisect.bisect_left(cum,s)-1,0),len(axis)-2)
        a,b,n,t = axis[i],axis[i+1],cum[i+1]-cum[i],s-cum[i]
        u0,u1 = (b[0]-a[0])/n,(b[1]-a[1])/n
        return round(a[0]+u0*t-u1*d,2),round(a[1]+u1*t+u0*d,2)

    def rect(self, s, d, w, depth):
        """Local z looks at the carriageway, local x to the viewer's right."""
        _,u = self.frame(s)
        a = math.atan2(u[1],u[0])
        if d>0:
            a += math.pi if a<=0 else -math.pi
        return [*self.at(s,d),w,depth,round(a,4)]

    @staticmethod
    def spec(row):
        _,_,_,_,eaves,roof,rise,wall,fabric,top,more = row
        return dict(eaves=eaves,roof=roof,rise=rise,wall=wall,fabric=fabric,top=top,**more)

    def outlines(self):
        """Houses given by the street frame and those given as x, z, w, depth, angle."""
        out = {i:(self.rect(*r[:4]),self.spec(r)) for i,r in self.homes.items()}
        for i,(rect,*r) in self.world.items():
            out[i] = (list(rect),self.spec((0,0,0,0,*r)))
        return out

    def revise(self, bl):
        left = self.outlines()
        for b in bl:
            if b["id"] not in left:
                continue
            rect,spec = left.pop(b["id"])
            tall = spec["eaves"]>4.8
            hip = spec["roof"]=="hip"
            b["rect"] = rect
            b.update(poly=[],kind="cottage" if tall else "house",lv=2 if tall else 1,roof=spec["top"],hip=hip,row=spec)
            b.setdefault("survey",{}).update(wall=spec["wall"],roof=spec["top"],shape="hip" if hip else "gable")
        if left:
            raise ValueError(("Outlines missing",sorted(left)))

    def _line(self, s0, s1, d0, d1):
        n = max(1,math.ceil(abs(s1-s0)/6.))
        bends = [float(c) for c in self.cum if min(s0,s1)<c<max(s0,s1)]
        k = sorted({*np.linspace(s0,s1,n+1).round(2).tolist(),*[round(c,2) for c in bends]},reverse=s1<s0)
        return [self.at(s,d0+(d1-d0)*(s-s0)/(s1-s0)) for s in k]

    def furniture(self):
        fences = [dict(p=self._line(a,b,d0,d1),kind=k,h=h,c=c,post=q,gap=g) for a,b,d0,d1,k,h,c,q,g in self.fences]
        for s,d0,d1,k,h,c,q,g in self.sides:
            n = math.ceil(abs(d1-d0)/6.)
            fences.append(dict(p=[self.at(s,d) for d in np.linspace(d0,d1,n+1)],kind=k,h=h,c=c,post=q,gap=g))
        for p,k,h,c,q,g in self.lines:
            fences.append(dict(p=[list(v) for v in p],kind=k,h=h,c=c,post=q,gap=g))
        gates = []
        for s,d,w,h,c,q,style in self.gates:
            r = self.rect(s,d,w,0.)
            gates.append(dict(x=r[0],z=r[1],a=r[4],w=w,h=h,c=c,post=q,kind=style))
        boxes = []
        for s,d,w,depth,h,wall,fabric,door,top,kind,bays in self.garages:
            r = self.rect(s,d+math.copysign(depth*.5,d),w,depth)
            boxes.append(dict(rect=r,h=h,wall=wall,fabric=fabric,door=door,top=top,kind=kind,bays=bays))
        for rect,h,wall,fabric,door,top,kind,bays in self.boxes_world:
            boxes.append(dict(rect=list(rect),h=h,wall=wall,fabric=fabric,door=door,top=top,kind=kind,bays=bays))
        return dict(fences=fences,gates=gates,garages=boxes,
                    awnings=[dict(rect=self.rect(s,d,w,q),h=h,c=c) for s,d,w,q,h,c in self.awnings],
                    tunnels=[self.rect(*r) for r in self.tunnels],
                    pipes=[[[*self.at(s,d),h] for s,d,h in row] for row in self.pipes]+[[list(v) for v in row] for row in self.pipes_world],
                    extra=[dict(rect=self.rect(*r[:4]),row=self.spec(r)) for r in self.extra])

    @staticmethod
    def _grain(x, z):
        """Smooth pattern of about -1...1 for ragged edges, 1 to 6 m across."""
        return (.42*np.sin(x*1.31+z*.47)+.33*np.sin(z*1.73-x*.62+1.9)+.25*np.sin(x*.53+z*.81+.7))

    def _lane(self, paved, stone, dirt, x0, z0, line, half, kind):
        p = np.array(line,float)
        lo,hi = p.min(0)-half-6,p.max(0)+half+6
        cut = np.s_[max(int(lo[1]-z0),0):max(int(hi[1]-z0),0),max(int(lo[0]-x0),0):max(int(hi[0]-x0),0)]
        zz,xx = np.mgrid[cut]
        q = np.stack((xx+x0+.5,zz+z0+.5),-1)
        away = np.full(xx.shape,1e3)
        for a,b in zip(p,p[1:]):
            v = b-a
            t = ((q-a)@v)/(v@v)
            r = np.hypot(*np.moveaxis(q-a-v*np.clip(t,0,1)[...,None],-1,0))
            # Flat ends, so that the crossing road keeps its own surface.
            first,last = np.array_equal(a,p[0]),np.array_equal(b,p[-1])
            r = np.where((first&(t<0))|(last&(t>1)),1e3,r)
            away = np.minimum(away,r)
        rag = self._grain(q[...,0],q[...,1])
        if kind=="ground":
            k = np.clip(half+.35+.75*rag-away+.5,0,1)
            old = np.clip(half+2.2-away,0,1)
            paved[cut] *= 1-old
            stone[cut] *= 1-k
            dirt[cut] = np.maximum(dirt[cut]*(1-old*.4),k*.96)
        elif kind=="track":
            # Two gravel ruts, grass comes up between them and at the edges.
            k = np.clip(half+.2+.4*rag-away+.5,0,1)
            middle = np.clip(1.15-away,0,1)*np.clip(.8+.5*rag,.35,.95)
            old = np.clip(half+3.6-away,0,1)
            paved[cut] *= 1-old
            stone[cut] *= 1-old
            dirt[cut] = np.maximum(dirt[cut]*(1-old*.4),k*.94*(1-middle))
        else:
            # Worn asphalt: broken edge, a strip of gravel, then grass.
            keep = np.clip(half-.25+.45*rag-away+.5,0,1)
            near = np.clip(half+2.-away,0,1)
            paved[cut] = np.where(near>0,np.minimum(paved[cut],np.maximum(keep,1-near)),paved[cut])
            band = np.clip(half+.75+.8*rag-away+.5,0,1)*(1-keep)
            dirt[cut] = np.maximum(dirt[cut],band*.85*(1-stone[cut]))

    def loose(self, x, z):
        """Whether a kerb stone at this place would lie along one of the unkerbed lanes."""
        for line,half,_ in self.lanes:
            for a,b in zip(line,line[1:]):
                v = (b[0]-a[0],b[1]-a[1])
                t = ((x-a[0])*v[0]+(z-a[1])*v[1])/(v[0]**2+v[1]**2)
                if -.02<=t<=1.02 and math.hypot(x-a[0]-v[0]*t,z-a[1]-v[1]*t)<half+2.4:
                    return True
        return False

    def surfaces(self, paved, stone, dirt, x0, z0):
        for line,half,kind in self.lanes:
            self._lane(paved,stone,dirt,x0,z0,line,half,kind)
        layer = dict(paved=paved,stone=stone,dirt=dirt)
        for s0,s1,d0,d1 in self.plots:
            # Dug beds in the gardens, uneven at the edge.
            c = self.at((s0+s1)*.5,(d0+d1)*.5)
            _,u = self.frame((s0+s1)*.5)
            r = int(math.hypot(s1-s0,d1-d0)*.5+3)
            i,j = int(c[0]-x0),int(c[1]-z0)
            cut = np.s_[max(j-r,0):j+r,max(i-r,0):i+r]
            zz,xx = np.mgrid[cut]
            a,b = (xx+x0+.5-c[0])*u[0]+(zz+z0+.5-c[1])*u[1],(zz+z0+.5-c[1])*u[0]-(xx+x0+.5-c[0])*u[1]
            edge = .5*np.sin(xx*.9)+.5*np.sin(zz*1.1)
            k = np.clip((s1-s0)*.5-abs(a)+.3*edge,0,1)*np.clip(abs(d1-d0)*.5-abs(b)+.3*edge,0,1)
            dirt[cut] = np.maximum(dirt[cut],k*(.55+.13*np.sin(b*4.2))*(1-paved[cut])*(1-stone[cut]))
        runs = []
        for s,d,half,name in self.drives:
            p,u = self.frame(s)
            runs.append((p,np.array([-u[1],u[0]])*math.copysign(1.,d),abs(d),half,name))
        for a,b,half,name in self.drives_world:
            v = np.array(b,float)-a
            length = float(np.linalg.norm(v))
            runs.append((np.array(a,float),v/length,length,half,name))
        for p,n,length,half,name in runs:
            u = np.array([n[1],-n[0]])
            c = p+n*length*.5
            r = int(length+half+4)
            i,j = int(c[0]-x0),int(c[1]-z0)
            cut = np.s_[max(j-r,0):j+r,max(i-r,0):i+r]
            zz,xx = np.mgrid[cut]
            q = np.stack((xx+x0+.5-p[0],zz+z0+.5-p[1]),-1)
            along,across = q@n,abs(q@u)
            value = np.clip(half+.5-across,0,1)*np.clip(length+.4-along,0,1)*np.clip(along-2.,0,1)
            value *= {"dirt":.86,"stone":.93,"paved":1.}[name]
            for key,m in layer.items():
                if key!=name:
                    m[cut] *= 1-value*(1. if name!="dirt" else .55)
            layer[name][cut] = np.maximum(layer[name][cut],value)

    def solid(self):
        """Points no trunk may stand on, each with its own radius."""
        rows = []
        def path(points,r):
            for a,b in zip(points,points[1:]):
                n = max(1,math.ceil(math.dist(a[:2],b[:2])/.7))
                rows.extend((a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n,r) for i in range(n+1))
        f = self.furniture()
        for item in f["fences"]:
            path(item["p"],.85)
        for item in f["pipes"]:
            path(item,.75)
        for g in f["gates"]:
            c,q = math.cos(g["a"])*g["w"]*.5,math.sin(g["a"])*g["w"]*.5
            path([(g["x"]-c,g["z"]-q),(g["x"]+c,g["z"]+q)],1.2)
        for s,d,half,_ in self.drives:
            for v in np.arange(-half,half+.1,.8):
                path([self.at(s+v,0),self.at(s+v,d+math.copysign(1.5,d))],1.1)
        for a,b,half,_ in self.drives_world:
            path([a,b],half+.9)
        for x,z,w,d,a in [r for r,_ in self.outlines().values()]+[g["rect"] for g in f["garages"]]+[e["rect"] for e in f["extra"]]+self.blocks:
            c,q = math.cos(a),math.sin(a)
            for u in np.linspace(-w/2,w/2,max(2,int(w/1.4))):
                for v in np.linspace(-d/2,d/2,max(2,int(d/1.4))):
                    rows.append((x+u*c-v*q,z+u*q+v*c,1.9))
        # Views that the pictures show without a trunk: x, z, radius.
        rows.extend(self.open)
        return np.array(rows)

    def _open(self, points):
        """Plots that the pictures show without tall trees."""
        out = np.zeros(len(points),bool)
        for s0,s1,d0,d1 in self.clear_areas:
            c = np.array(self.at((s0+s1)*.5,(d0+d1)*.5))
            _,u = self.frame((s0+s1)*.5)
            q = np.asarray(points,float)-c
            out |= (abs(q@u)<(s1-s0)*.5)&(abs(q[:,1]*u[0]-q[:,0]*u[1])<abs(d1-d0)*.5)
        return out

    def _path(self, spare):
        lines = list(self.clear_lines)
        key = float(spare),self.axis,self.cum,lines,[len(v) for v in lines]
        kept = self.__dict__.setdefault("_paths",{}).get(key[0])
        if kept and kept[0][1] is self.axis and kept[0][2] is self.cum and len(kept[0][3])==len(lines) and all(a is b for a,b in zip(kept[0][3],lines)) and kept[0][4]==key[4]:
            return kept[1]
        rows = [self.at(s,0) for s in np.arange(self.cum[0]+spare,self.cum[-1]-spare,1.)]
        for line in self.clear_lines:
            for a,b in zip(line,line[1:]):
                n = max(1,math.ceil(math.dist(a,b)))
                rows.extend((a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n) for i in range(n+1))
        tree = cKDTree(np.array(rows))
        self._paths[key[0]] = key,tree
        return tree

    def planted(self):
        return [(*self.at(s,d),k,size) for s,d,k,size in self.plants]+list(self.plants_world)+self._gardens()

    def _gardens(self):
        """Shrubs and fruit trees along the inner side of the fences and behind the houses."""
        rng = np.random.default_rng(self.seed+7)
        solid = self.solid()
        centres = np.array([r[:2] for r,_ in self.outlines().values()]+[self.at(*e[:2]) for e in self.extra])
        if not len(centres):
            return []
        homes = cKDTree(centres)
        fixed = [(*self.at(s,d),k,q) for s,d,k,q in self.plants]+list(self.plants_world)
        taken,out = Near(4.,fixed),[]
        axis = self._path(0.)
        def put(x,z,kind,size,gap,clear):
            if (np.hypot(solid[:,0]-x,solid[:,1]-z)-solid[:,2]).min()<clear or taken.near((x,z),gap):
                return
            taken.add((x,z))
            out.append((round(x,2),round(z,2),kind,round(size,2)))
        for item in self.furniture()["fences"]:
            for a,b in zip(item["p"],item["p"][1:]):
                n = max(1,round(math.dist(a,b)/3.1))
                u = ((b[0]-a[0])/math.dist(a,b),(b[1]-a[1])/math.dist(a,b))
                for i in range(n):
                    if rng.random()<.2:continue
                    t = (i+rng.uniform(.25,.75))/n
                    x,z = a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t
                    off = rng.uniform(1.25,2.1)
                    sides = [(x-u[1]*off*s,z+u[0]*off*s) for s in (1,-1)]
                    p = min(sides,key=lambda q:homes.query(q)[0])
                    if homes.query(p)[0]>26.:continue
                    kind = int(rng.choice([7,9,6,5],p=[.34,.26,.32,.08]))
                    put(*p,kind,{7:.8,9:.85,6:.72,5:.5}[kind]*rng.uniform(.8,1.2),2.1,.3)
        for c in centres:
            for _ in range(26):
                a,r = rng.uniform(0,2*math.pi),rng.uniform(8.,17.)
                x,z = c[0]+r*math.cos(a),c[1]+r*math.sin(a)
                if axis.query((x,z))[0]<9.:continue
                if any(math.hypot(x-q[0],z-q[1])<9. for line,_,_ in self.lanes for q in self._dots(line)):continue
                if self.orchard and not self._own((x,z)):continue
                kind = int(rng.choice([6,7,9],p=[.62,.2,.18]))
                put(x,z,kind,{6:.85,7:.8,9:.85}[kind]*rng.uniform(.8,1.2),3.9,.4)
        kept = [row for row,keep in zip(out,self._behind(out)) if keep]
        self.dropped = len(out)-len(kept)
        return [r for r in kept if not any(a<r[0]<b and c<r[1]<d for a,b,c,d in self.bare)]

    def _behind(self, rows):
        """Whether a fence, a gate or a wall parts each plant from the street.

        Those without one would stand on the verge or in a side lane. Farther
        than self.guard from the axis only the listed lanes count."""
        f = self.furniture()
        lines = [(a,b) for item in f["fences"] for a,b in zip(item["p"],item["p"][1:])]
        for g in f["gates"]:
            c,q = math.cos(g["a"])*g["w"]*.5,math.sin(g["a"])*g["w"]*.5
            lines.append(((g["x"]-c,g["z"]-q),(g["x"]+c,g["z"]+q)))
        for x,z,w,d,a in [r for r,_ in self.outlines().values()]+[g["rect"] for g in f["garages"]]+[e["rect"] for e in f["extra"]]:
            c,q = math.cos(a),math.sin(a)
            r = [(x+u*c-v*q,z+u*q+v*c) for u,v in ((-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2))]
            lines += zip(r,r[1:]+r[:1])
        lines = np.array(lines,float)
        a,b = lines[:,0],lines[:,1]
        axis = np.array([self.at(s,0) for s in np.arange(0,self.cum[-1],1.)])
        turn = lambda p,q,r:(q[...,0]-p[...,0])*(r[...,1]-p[...,1])-(q[...,1]-p[...,1])*(r[...,0]-p[...,0])
        for row in rows:
            p = np.array(row[:2],float)
            away = np.hypot(*(axis-p).T)
            lane = any(math.dist(p,q)<half+4. for line,half,_ in self.lanes for q in self._dots(line,2.))
            if away.min()>self.guard and not lane:
                yield True
                continue
            o = axis[away.argmin()]
            yield ((turn(o,p,a)*turn(o,p,b)<0)&(turn(a,b,o)*turn(a,b,p)<0)).any()

    def tufts(self, step=.42):
        """Uncut grass along the outer side of the fences and round the posts."""
        rng = np.random.default_rng(self.seed+31)
        f = self.furniture()
        axis = np.array([self.at(s,0) for s in np.arange(0,self.cum[-1],1.)])
        bare = [((g["x"],g["z"]),g["w"]*.5+.3) for g in f["gates"]]
        paths = [(self.at(s,0),self.at(s,d),half+.25) for s,d,half,_ in self.drives]+[(a,b,half+.25) for a,b,half,_ in self.drives_world]
        lines = np.array([(*a,*b) for a,b,_ in paths],float).reshape(-1,4)
        half = np.array([r for *_,r in paths],float)
        out = []
        for item in f["fences"]:
            for a,b in zip(item["p"],item["p"][1:]):
                a,b = np.array(a,float),np.array(b,float)
                length = float(np.linalg.norm(b-a))
                if length<.3:continue
                u = (b-a)/length
                m = (a+b)*.5
                n = np.array([-u[1],u[0]])
                o = axis[np.hypot(*(axis-m).T).argmin()]
                if (o-m)@n<0:n = -n
                for t in np.arange(rng.uniform(0,step),length,step):
                    if rng.random()<.16:continue
                    p = a+u*(t+rng.uniform(-.15,.15))+n*(.14+.5*rng.random()**2)
                    if any(math.dist(p,q)<r for q,r in bare):continue
                    if len(lines):
                        v = lines[:,2:]-lines[:,:2]
                        k = np.clip(((p-lines[:,:2])*v).sum(1)/(v*v).sum(1),0,1)
                        if (np.hypot(*(p-lines[:,:2]-v*k[:,None]).T)<half).any():continue
                    out += [round(float(p[0]),2),round(float(p[1]),2)]
        return out

    @staticmethod
    def _dots(line, step=6.):
        for a,b in zip(line,line[1:]):
            n = max(1,math.ceil(math.dist(a,b)/step))
            for i in range(n+1):
                yield a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n

    def _own(self, p):
        """Inside one of the garden rectangles s0, s1, d0, d1."""
        for s0,s1,d0,d1 in self.orchard:
            c = self.at((s0+s1)*.5,(d0+d1)*.5)
            _,u = self.frame((s0+s1)*.5)
            x,z = p[0]-c[0],p[1]-c[1]
            if abs(x*u[0]+z*u[1])<(s1-s0)*.5 and abs(z*u[0]-x*u[1])<abs(d1-d0)*.5:
                return True
        return False

    def trees(self, tr, ht, way, bm, x0, z0):
        """Rows keep their place. Trunks on the verge or in a wall go to the gardens."""
        solid = self.solid()
        index = cKDTree(solid[:,:2])
        discs = solid.tolist()
        reach = float(solid[:,2].max())+1.3
        def blocked(x,z,slack=0.):
            return any(math.hypot(discs[k][0]-x,discs[k][1]-z)<discs[k][2]+slack for k in index.query_ball_point((x,z),reach))
        rng = np.random.default_rng(self.seed)
        axis = self._path(3.)
        dist = axis.query(tr[:,[0,2]])[0]
        plants = self.planted()
        spots = cKDTree(np.array([p[:2] for p in plants]))
        taken = cKDTree(tr[:,[0,2]])
        fresh = Near(3.)
        moved = 0
        near = index.query(tr[:,[0,2]])[0]
        bare = self._open(tr[:,[0,2]])
        reach_ = 14.+np.arange(6000)*.008
        def off_street(points):
            d = axis.query(points)[0]
            return (d>15.)&(d<58.)
        def lawn(p, gap=3.):
            u,v = p
            if blocked(u,v,1.2) or fresh.near(p,gap) or taken.query(p)[0]<gap:return False
            j,k = int(v-z0),int(u-x0)
            if way[j,k]>.12 or bm[max(j-3,0):j+4,max(k-3,0):k+4].max()>.1:return False
            return not self._open([p])[0]
        for i in np.flatnonzero((dist<36.)|(near<2.)|bare):
            x,z = tr[i,0],tr[i,2]
            if not (bare[i] or dist[i]<self.verge_width or blocked(x,z) or spots.query((x,z))[0]<2.2):
                continue
            p = draw(rng,(x,z),reach_,off_street,lawn,single=tr.dtype=="f4")
            if p is None:
                # A dense grove all around: look farther and stand a little closer.
                p = draw(rng,(x,z),14.+np.arange(12000)*.008,lambda q:axis.query(q)[0]>15.,lambda q:lawn(q,1.9),single=tr.dtype=="f4")
            if p is None:
                raise ValueError(("no garden for a tree",x,z))
            u,v = p
            tr[i,0],tr[i,2],tr[i,1] = u,v,float(ht(u,v))-.12
            fresh.add((u,v))
            moved += 1
        rows = [(x,float(ht(x,z))-.1,z,k,size,rng.uniform(0,6.283)) for x,z,k,size in plants]
        print("Private street",self.seed,":",moved,"trees moved,",len(rows),"planted,",self.dropped,"shrubs kept off the verge",flush=True)
        return np.vstack((tr,np.array(rows))).astype("<f4")

    def verge(self, rows, clear, near):
        """Regular roadside trees do not grow here. Same rows, moved to gardens.

        clear(q) tells a free lawn, near(q) the distance to the nearest house."""
        axis = self._path(3.)
        solid = self.solid()
        index = cKDTree(solid[:,:2])
        rng = np.random.default_rng(self.seed+1)
        fresh,out = [],[]
        points = np.array([(row[0],row[2]) for row in rows],float).reshape(-1,2)
        stays = (axis.query(points)[0]>13.)&(index.query(points)[0]>2.4)
        for row,stay in zip(rows,stays):
            x,z = row[0],row[2]
            if stay and not self._open([(x,z)])[0]:
                out.append(row)
                continue
            for _ in range(6000):
                q = x+rng.uniform(-46,46),z+rng.uniform(-46,46)
                if not 16.<axis.query(q)[0]<52. or index.query(q)[0]<3.4 or self._open([q])[0]:continue
                if not clear(complex(*q)) or near(q)<3.6:continue
                if any(math.dist(q,o)<4.2 for o in fresh):continue
                fresh.append(q)
                out.append((q[0],q[1],*row[3:]))
                break
            else:
                raise ValueError(("no garden for a roadside tree",x,z))
        print("Private street",self.seed,": roadside trees moved",len(fresh),flush=True)
        return out
