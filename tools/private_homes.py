"""Quarters of private houses described by a table of roofs.

One class serves every quarter: tools/private_quarter.py is the first of them.
A row of the table is id, street, x, z, width, depth, angle, floors, colour of
the roof in the sun, ridge along local x or z. Outbuildings, crowns and dug
ground come from tools/private_yards.json, measured on the overhead picture.
Walls, windows, porches and fences without a panorama are estimates.
"""
import base64
import json
import math
import zlib
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
import agadullina as north
from agadullina import _inside,corners,MAPLE,LINDEN,BIRCH,ROWAN,LILAC,HAZEL
from private_street import Street

APPLE,CHERRY = 6,7
LANES = None        # axes of all quarters, filled by the first plot_set
YARDS = json.loads((Path(__file__).parent/"private_yards.json").read_text())

WALLS = (("bdb8ab","brickw"),("c9c4b6","brickw"),("a5674f","brickw"),("d8d2c2","plaster"),("b7b1a4","brickw"),("d9cfae","siding_wall"),("9a7a5c","planks"),
         ("c4bfb0","brickw"),("aeb7b4","siding_wall"),("94604a","brickw"),("5f8f8c","planks"),("cfc3a2","plaster"),("b9a88c","siding_wall"))
SHEETS = (("5b3a30","4a332c"),("1f5a4a","2a4a40"),("6f777c","5a5f62"),("2f4f86","33476a"),("4a3430","3c2f2c"),("35685a","33524a"),("8c9396","6a6f71"),("6e2f2c","4f2f2c"))



SOCLES = ("8d877c","7a756c","96604a","6d7378","a39c8e")
TRIMS = ("e4e4df","e4e4df","dfe4e8","3f6f9a","5a8f7a","efe6c8","6a4a36")
PORCH = ("5f8f8c","d9d5c6","8a6a4c","b9c2c2","4f6f8e","a9b38c")

# Lanes where the panoramas show concrete poles, wood elsewhere.
CONCRETE = {"BY","B","SU","A","RE","GZ","GF","NX"}


class Quarter:
    """`seen` and `fence` hold what the panoramas show, by house."""

    def __init__(self, name, seed, lines, roofs, seen=None, fence=None, asphalt=(), bounds=None, fade=None, own=(), short=(), sheds=(), posts=(), weeds=(), plants=(), clear=(), garages=None, pipes=(), face=None, doors=None, wires=None, bald=(), stand=None, verges=False, area=None, holes=(), plain=False, low=False):
        self.name,self.seed,self.lines,self.seen,self.fence = name,seed,lines,seen or {},fence or {}
        # Corner houses that look at another lane, and fences standing before the house.
        self.face = face or {}
        self.roofs = [[r[0],self.face.get(r[0],(r[1],))[0],*r[2:]] for r in roofs]
        self.ahead = {i:v[1] for i,v in self.face.items() if len(v)>1}
        self.data = YARDS[name]
        # Gates seen at their place: metres to the viewer's right, width, height, colour, posts, style.
        self.doors = doors or {}
        # Open ground of the panoramas inside the yards: no trees, the fences stay.
        self.bald = list(bald)
        self.holes = holes      # plots inside the outline that another module draws
        self.area = area        # outline of the quarter where another module draws the next lane
        self.guard = []         # axes of lanes of other modules, fences keep off them
        self.extra = []         # fences seen on panoramas outside the plots: points, kind, height, colour, post, front
        self.leaves = []        # gates beside them: x, z, angle, width, height, colour, post, kind
        self.worn = {}          # broad lanes with two faint worn bands over the ground map
        self.earth = []         # line and half width: trodden earth in place of old asphalt
        self.lawn = []          # polygons without any paving stones or gravel
        self.ruts = {}          # lanes with a drape of wheel tracks: pieces from and to, redness of the earth
        self.masts = []         # lattice masts: x, z, height
        self.trails = []        # narrow trodden ways: points, width, redness
        self.plain = plain      # back fences in longer pieces, far sheds as bare boxes
        self.pads = []          # trodden earth on the ground map: polygons
        self.paving = []        # broad mouths of old asphalt: polygons
        self.sweep = []         # open ground of the pictures where rows of other modules would stand: polygons
        self.green = set()      # lanes that are mown grass between the fences
        self.kiosks = []        # transformer boxes: x, z, turn, foot of the strut pole that feeds it
        self.low = low          # no picture shows two storeys: unseen houses have one and an attic
        self.kerbless = set()   # asphalt lanes with earth shoulders instead of kerbs and walks
        self.stands = []        # more poles: x, z, direction of the lane, kind, foot of a strut or None
        self.ladders = []       # four-legged steel poles: x, z, direction
        self.verges = verges    # no pavement along any lane
        # Poles whose place a panorama shows: from the even spacing to the seen place.
        self.stand = stand or {}
        # Wire to a corner of the front instead of its middle, metres to the right.
        self.hook = {i:look["hook"] for i,look in (seen or {}).items() if "hook" in look}
        self.wires = [k for k in lines if k not in asphalt] if wires is None else list(wires)
        self.asphalt,self.bounds,self.fade,self.own = set(asphalt),bounds,fade or bounds,set(own)
        self.short = short if isinstance(short,dict) else {q:27. for q in short}
        self.posts,self.weeds,self.plants,self.clear = list(posts),list(weeds),list(plants),list(clear)
        self._trees = {}
        self.foot = {k:np.array([(*r.at(float(s),0),s) for s in np.arange(0,r.cum[-1],.5)]) for k,r in lines.items()}
        self.sites = self._houses()
        self.boxes = [g for r in lines.values() for g in r.furniture()["garages"]]
        self.pipes = [q for r in lines.values() for q in r.furniture()["pipes"]]
        self.pipes += [[list(q) for q in p] if isinstance(p[0],tuple) else [p[0],[list(q) for q in p[1]]] for p in pipes]
        self._garages(garages or {})
        self.sheds = [list(q) for q in self.data["sheds"]]+[list(q) for q in sheds]
        from shapely import Polygon
        # The roof of a house moved to its seen place may stand in the list of sheds.
        homes = [Polygon(corners(v["rect"])) for g in self.sites.values() for v in g]
        boxes = [Polygon(corners(q[:5])) for q in self.sheds]
        self.sheds = [q for q,p in zip(self.sheds,boxes) if max(p.intersection(h).area for h in homes)<.3*p.area and self._to_lane(list(p.exterior.coords)).min()>4.4]
        self._area()
        self._fronts()
        self._yards()
        self._porches()

    # ---------------------------------------------------------------- frames
    def keep(self, x, z):
        a = self.bounds
        ok = (x>a[0])&(x<a[2])&(z>a[1])&(z<a[3])
        if self.area is None:return ok
        u,v = np.broadcast_arrays(np.asarray(x,float),np.asarray(z,float))
        points = np.column_stack((u.ravel(),v.ravel()))
        part = _inside(points,self.area)
        for q in self.holes:part &= ~_inside(points,q)
        ok = ok&part.reshape(u.shape)
        return ok if u.ndim else bool(ok)

    def _foot(self, key, x, z):
        p = self.foot[key]
        return p[int(np.hypot(p[:,0]-x,p[:,1]-z).argmin())]

    def _to_lane(self, points, but=None):
        q = np.asarray(points,float)
        if but is None and self.foot:
            if not hasattr(self,"_all_lanes"):
                p = np.vstack([p[:,:2] for p in self.foot.values()])
                self._all_lanes = p,cKDTree(p)
            near = self._all_lanes[0][self._all_lanes[1].query(q)[1]]
            return np.hypot(q[:,0]-near[:,0],q[:,1]-near[:,1])
        return np.min([self._from(k,q) for k in self.foot if k!=but] or [np.full(len(q),1e3)],axis=0)

    def _from(self, key, q):
        """Distances to the axis of one lane."""
        p = self.foot[key]
        if key not in self._trees or self._trees[key][0] is not p:self._trees[key] = p,cKDTree(p[:,:2])
        near = p[self._trees[key][1].query(q)[1]]
        return np.hypot(q[:,0]-near[:,0],q[:,1]-near[:,1])

    # ---------------------------------------------------------------- houses
    def _houses(self):
        out = {}
        for i,key,x,z,w,d,a,floors,top,ridge in self.roofs:
            look = self.seen.get(i,{})
            rng = np.random.default_rng(abs(i))
            q = self._foot(key,x,z)
            to = np.array(look.get("front",(q[0]-x,q[1]-z)),float)
            to /= np.hypot(*to)
            # Turn the frame so that its front looks at the street.
            best = max(range(4),key=lambda k:-math.sin(a+k*math.pi/2)*to[0]+math.cos(a+k*math.pi/2)*to[1])
            b = a+best*math.pi/2
            if best%2:
                w,d = d,w
                ridge = {"x":"z","z":"x"}.get(ridge,ridge)
            b = round((b+math.pi)%(2*math.pi)-math.pi,4)
            wall,fabric = WALLS[int(rng.integers(len(WALLS)))]
            wall,fabric = look.get("wall",wall),look.get("fabric",fabric)
            if self.low and i not in self.seen:floors = 1
            roof = look.get("roof",{"x":"gable","z":"gableend"}.get(ridge,"hip"))
            eaves = look.get("eaves",round((5.3 if floors>1 else 2.85)+rng.uniform(-.3,.45),2))
            span = w if roof=="gableend" else d
            rise = look.get("rise",round(min(span*(.36 if roof!="hip" else .3),4.4)*rng.uniform(.74,1.1),2))
            inset = look.get("inset",0.)
            if "rect" in look:x,z,w,d,b = look["rect"]
            if "cut" in look:
                # The right part of the outline is the garage, drawn on its own.
                k = look["cut"]
                x,z,w = x-math.cos(b)*k*.5,z-math.sin(b)*k*.5,w-k
            if inset:
                # The survey outline takes in the yard or garage before the house.
                x,z,d = x+math.sin(b)*inset*.5,z-math.cos(b)*inset*.5,d-inset
            trim = look.get("trim",TRIMS[int(rng.integers(len(TRIMS)))] if fabric in ("planks","siding_wall") or rng.random()<.3 else "e4e4df")
            rows = [1.05]+([3.75] if eaves>4.6 else [])
            back = d*.5
            # Long outlines are a house and its later, lower half behind or beside.
            wing = look.get("wing")
            if wing is None and i not in self.seen and roof!="hip" and max(w,d)>12.2:
                other = WALLS[int(rng.integers(len(WALLS)))]
                wing = ["right" if roof=="gable" else "back",round(float(rng.uniform(.3,.42)),2),round(max(eaves-rng.uniform(.35,.7) if eaves<4. else rng.uniform(2.7,3.4),2.4),2),*other,"lean" if rng.random()<.4 else roof]
            left,right,rear = -w*.5,w*.5,-d*.5
            if wing and wing[0]=="right":right -= wing[1]*w
            if wing and wing[0]=="left":left += wing[1]*w
            if wing and wing[0]=="back":rear += wing[1]*d
            span = right-left
            n = look.get("n",max(2,min(5,round(span/(2.7+rng.uniform(0,.5))))))
            wide,high = round(float(rng.uniform(1.15,1.5)),2),round(float(rng.uniform(1.4,1.62)),2)
            opening = [[0,round(left+span*(.5+(k+.5-n*.5)/n*.94),2),y,wide,high] for k in range(n) for y in rows]
            deep = back-rear
            m = max(1,min(4,round(deep/3.7)))
            for side in (1,3):
                if wing and wing[0]==("right" if side==1 else "left"):continue
                # Local x of a side wall runs away from the front on the right and towards it on the left.
                for k in range(m):
                    u = -(rear+deep*(k+.5)/m)*(1 if side==1 else -1)
                    if side==1 and k==0 and m>1:continue
                    opening += [[side,round(u,2),y,1.15,1.42] for y in rows]
            opening += [[2,round(-(left+span*(k+.5)/2),2),y,1.15,1.35] for k in range(2) for y in rows] if not (wing and wing[0]=="back") else []
            middle = round((left+right)*.5,2)
            if roof in ("gableend","gambrel") and rise>1.9:
                y = round(eaves+.35,2)
                high_ = min(1.25,rise*.42)
                if span>10.5 and rise>3. and "attic" not in look and rng.random()<.6:opening += [[0,round(middle+u,2),y,1.,high_] for u in (-1.15,1.15)]
                else:opening.append([0,middle,y,look.get("attic",1.15 if span<11 else 1.5),high_])
            if "win" in look:opening = [o for o in opening if o[0]]+[[0,*q] for q in look["win"]]
            if look.get("blank"):opening = []
            # Casings stay under the eaves, the crown board takes 0.3 m above the sash.
            for o in opening:
                if o[2]<eaves-.3 and o[2]+o[4]>eaves-.42:
                    top_ = round(eaves-.42,2)
                    o[4] = max(min(o[4],1.35),.9)
                    o[2] = round(min(o[2],top_-o[4]),2)
            door = [1,round(-(rear+deep*.25),2),look.get("door",("5b3b2e","6b5a4b","dfe2e1","3f5a52")[int(rng.integers(4))])]
            flues = look.get("flues")
            if flues is None:
                flues = [[round(middle+span*float(rng.uniform(-.22,.22)),2),round(-d*float(rng.uniform(.02,.2)),2),.62,.95,("9c5a45","a9a49a","8a4a38","77736c")[int(rng.integers(4))]]] if rng.random()<.72 else []
            v = dict(rect=[x,z,w,d,b],eaves=eaves,wall=wall,fabric=fabric,roof=roof,rise=rise,top=look.get("top",top),verge=look.get("verge","d5d3ca" if rng.random()<.45 else "6a645c"),
                     socle=[round(float(rng.uniform(.3,.6)),2),look.get("socle",SOCLES[int(rng.integers(len(SOCLES)))])],open=[],win=opening,door=door,trim=trim,plots=1,flues=flues)
            if wing:v["wing"] = list(wing)
            for key in ("quoin","annex","band","ridge","bays","coping","gable","stripes","courses","arches","dormer","shop","veranda","broken","panels","own"):
                if key in look:v[key] = look[key]
            if i not in self.seen:v["aerial"] = 1
            out[i] = [v]
        return out

    def rects(self):
        return [v["rect"] for g in self.sites.values() for v in g]

    def _garages(self, rows):
        """Garages of the panoramas, at the fence of their house."""
        for i,(shift,w,depth,h,wall,fabric,door,top,kind,bays,*more) in (q for i,v in rows.items() for q in ((i,g) for g in (v if isinstance(v,list) else [v]))):
            key = next(r[1] for r in self.roofs if r[0]==i)
            x,z,_,d,_ = self.sites[i][0]["rect"]
            q = self._foot(key,x,z)
            right = self._side_of(key,x,z)
            off = max(math.dist(q[:2],(x,z))-d*.5+.5,4.8) if math.dist(q[:2],(x,z))-d*.5<9.6 else 6.
            off = more[0].get("off",off) if more else off
            rect = self.lines[key].rect(float(q[2])-(shift if right else -shift),math.copysign(off+depth*.5,1 if right else -1),w,depth)
            self.boxes.append(dict(rect=rect,h=h,wall=wall,fabric=fabric,door=door,top=top,kind=kind,bays=bays,**(more[0] if more else {})))

    def _area(self):
        from shapely import Polygon,unary_union
        # Outbuildings that a drawn garage or house replaces are left out.
        own = [Polygon(corners(q["rect"])).buffer(.4) for q in self.boxes]
        self.sheds = [q for q in self.sheds if not any(Polygon(corners(q[:5])).intersects(g) for g in own)]
        self.homes_area = unary_union([Polygon(corners(r)) for r in self.rects()]+own)
        self.sheds_area = unary_union([Polygon(corners(q[:5])) for q in self.sheds]+[Polygon()])
        self.built = self.homes_area.union(self.sheds_area)

    def _free(self, points, gap=.25):
        from shapely import contains_xy
        q = np.asarray(points,float)
        if not hasattr(self,"grown"):self.grown = {}
        if gap not in self.grown:self.grown[gap] = self.built.buffer(gap)
        return ~contains_xy(self.grown[gap],q[:,0],q[:,1])

    # ---------------------------------------------------------------- fences
    def _style(self, i):
        rng = np.random.default_rng(abs(i)+7)
        c,post = SHEETS[int(rng.integers(len(SHEETS)))]
        kind,h = ("sheet",1.8) if rng.random()<.72 else ("picket",1.25)
        return self.fence.get(i) or (c,post,kind,h)

    def _fronts(self):
        """Fence and gate of every plot, flush with the house or at the lane."""
        from collections import defaultdict
        sides = defaultdict(list)
        for i,key,*_ in self.roofs:
            x,z,w,d,b = self.sites[i][0]["rect"]
            q = self._foot(key,x,z)
            _,u = self.lines[key].frame(float(q[2]))
            off = (x-q[0])*-u[1]+(z-q[1])*u[0]
            sides[key,bool(off>0)].append((float(q[2]),abs(off)-d*.5,w,i))
        self.plots = []
        for (key,right),plots in sides.items():
            street,sign = self.lines[key],1 if right else -1
            end = float(street.cum[-1])
            plots.sort()
            offs = [max(near+.5,4.6) if 4.2<near<9.6 else 6. for _,near,_,_ in plots]
            offs = [self.ahead.get(q[3],o) for q,o in zip(plots,offs)]
            for k,(s,near,w,i) in enumerate(plots):
                a = max((s+plots[k-1][0])/2,s-19) if k else s-w*.5-6
                b = min((s+plots[k+1][0])/2,s+19) if k+1<len(plots) else s+w*.5+6
                a,b = max(a,1.),min(b,end-1.)
                flush,off,gate_w = 4.2<near<9.6 and i not in self.ahead,offs[k],3.4
                parts = [(a,s-w*.5-.1),(s+w*.5+.1,b)] if flush else [(a,b)]
                parts = [q for q in parts if q[1]-q[0]>1.2]
                if i in self.fence and self.fence[i] is None:continue
                c,post,kind,h = self._style(i)
                joint = lambda s:self._to_lane([street.at(float(s),sign*off)],key)[0]>(4.4 if i in self.face else 6.)
                if parts:
                    big = max(parts,key=lambda q:q[1]-q[0])
                    own = self.doors.get(i)
                    if own:
                        shift,gate_w,gate_h,gate_c,gate_post,style = own
                        m = s-(shift if right else -shift)
                        parts = [(a,b)] if not flush else parts
                        cuts = [r for f,g in parts for r in ((f,min(g,m-gate_w*.5)),(max(f,m+gate_w*.5),g)) if r[1]-r[0]>.7]
                        street.gates.append((m,sign*off,gate_w,gate_h,gate_c,gate_post,style))
                        parts = cuts
                        big = None
                    for q in parts:
                        cut = [q]
                        if q is big and q[1]-q[0]>5.2:
                            m = q[0]+2.6 if q[0]>s else q[1]-2.6
                            cut = [(q[0],m-gate_w*.5),(m+gate_w*.5,q[1])]
                            if i not in self.doors and joint(m) and not self._slope([street.at(float(m),sign*off)])[0]:street.gates.append((m,sign*off,gate_w,h if kind=="sheet" else 1.4,c,post.split("/")[0],"sheet"))
                        for f,g in cut:
                            run = [t for t in np.arange(f,g,.5)]+[g]
                            ok = self._free([street.at(float(t),sign*off) for t in run])
                            open_ = self._slope([street.at(float(t),sign*off) for t in run])
                            # A lane, a house or an open slope ends the piece: it goes on behind it.
                            pieces = [[]]
                            for t,free,o in zip(run,ok,open_):
                                if free and not o and joint(t):pieces[-1].append(t)
                                elif pieces[-1]:pieces.append([])
                            for run in pieces:
                                if len(run)<2 or run[-1]-run[0]<=.7:continue
                                street.fences.append((round(run[0],2),round(run[-1],2),sign*off,sign*off,kind,h,c,post,2.5))
                # Boundaries of the plot: where the next one begins, or the open end.
                last = k+1==len(plots) or plots[k+1][0]-s>=38
                first = k==0 or s-plots[k-1][0]>=38
                self.plots.append(dict(key=key,sign=sign,a=a,b=b,off=off,front=min(off,offs[k+1]) if not last else off,first=first,last=last,i=i))

    def _side_of(self, key, x, z):
        q = self._foot(key,x,z)
        _,u = self.lines[key].frame(float(q[2]))
        return bool((x-q[0])*-u[1]+(z-q[1])*u[0]>0)

    def _depth(self, key, sign, s):
        """Metres to the back line, half way to the next lane."""
        street = self.lines[key]
        if (key,sign) in self.short:
            v = self.short[key,sign]
            return (v(s) if callable(v) else v),None
        t = np.arange(12.,95.,.5)
        p = [street.at(float(s),sign*float(v)) for v in t]
        d = [self._from(k,np.array(p)) for k in self.foot]
        sides = {}
        order = list(self.foot)
        for n,v in enumerate(t):
            for k,row in enumerate(d):
                side = order[k]
                # Plots without neighbours behind them reach the verge of the road.
                if side==key or row[n]>v:continue
                if row[n]<=6.5:return float(v),side
                facing = self._side_of(side,*p[n])
                if side not in sides:sides[side] = [(r[2:4],self._side_of(side,*r[2:4])) for r in self.roofs if r[1]==side]
                lone = not any(h==facing and math.dist(p[n],c)<30. for c,h in sides[side])
                if row[n]<=(6.5 if lone else v):return float(v),side
        return 27.,None

    def _runs(self, points, step=2.6):
        """Pieces of a line that touch neither a house nor a lane."""
        p,q = np.array(points[0],float),[]
        for a,b in zip(points,points[1:]):
            n = max(1,round(math.dist(a,b)/step))
            q += [(a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n) for k in range(n)]
        q.append(points[-1])
        ok = np.ones(len(q),bool)
        lane = (self._to_lane(q)>5.2)&~self._slope(q)
        out,run = [],[]
        for k,p in enumerate(q):
            link = k and all(self._free([(q[k-1][0]+(p[0]-q[k-1][0])*t,q[k-1][1]+(p[1]-q[k-1][1])*t) for t in (.0,.25,.5,.75,1.)]))
            if run and (not link or not lane[k] or not self.keep(*p)):
                if len(run)>1:out.append(run)
                run = []
            if lane[k] and self.keep(*p) and self._free([p])[0]:run.append((round(p[0],2),round(p[1],2)))
        if len(run)>1:out.append(run)
        return out

    def _yards(self):
        """Sides and backs of the plots, closed round their corners."""
        order = list(self.foot)
        self.front_runs = {k:len(v.fences) for k,v in self.lines.items()}
        for q in self.plots:
            street,sign = self.lines[q["key"]],q["sign"]
            c,post,kind,h = self._style(q["i"])
            back = "picket" if kind=="picket" else "sheet"
            low = 1.2 if kind=="picket" else 1.6
            da,other = self._depth(q["key"],sign,q["a"])
            db,_ = self._depth(q["key"],sign,q["b"])
            q["deep"] = (da+db)*.5
            ends = [q["b"]]+([q["a"]] if q["first"] else [])
            for s in ends:
                front,deep = (q["front"],db) if s==q["b"] else (q["off"],da)
                line = [street.at(float(s),sign*(front+.1)),street.at(float(s),sign*deep)]
                for run in self._runs(line,5.2 if self.plain else 2.6):street.lines.append((run,back,low,c,post,2.6))
            # The back line belongs to both neighbours: drawn once.
            if (q["key"],sign) in self.own:continue
            if other is None or other in self.asphalt or order.index(q["key"])<order.index(other):
                line = [street.at(float(q["a"]),sign*da),street.at(float((q["a"]+q["b"])*.5),sign*(da+db)*.5),street.at(float(q["b"]),sign*db)]
                for run in self._runs(line,5.2 if self.plain else 2.6):street.lines.append((run,back,low,c,post,2.6))

    # --------------------------------------------------------------- porches
    def _porches(self):
        """Glazed porch or canopy with steps at the side door, where the plot has room."""
        from shapely import Polygon
        for i,(v,) in self.sites.items():
            x,z,w,d,b = v["rect"]
            rng = np.random.default_rng(abs(i)+19)
            tint = PORCH[int(rng.integers(len(PORCH)))]
            done = False
            for deep,long_ in ((2.3,min(d*.62,5.)),(1.7,min(d*.45,3.2))):
                if rng.random()<.24 or i in self.seen and self.seen[i].get("porch")==0:break
                shift = -d*.5+long_*.5+.3
                c,s = math.cos(b),math.sin(b)
                # Local z of the side wall runs along the depth of the house.
                u,q = w*.5+deep*.5,-shift
                p = Polygon(corners([x+u*c-q*s,z+u*s+q*c,deep+.5,long_+.5,b]))
                own = p.intersection(Polygon(corners(v["rect"]))).area
                if p.intersection(self.homes_area).area-own>.2 or p.intersection(self.sheds_area).area>.2:continue
                if self._to_lane([(x+u*c-q*s,z+u*s+q*c)])[0]<5.6:continue
                v["porch"] = [1,deep,round(long_,2),round(shift,2),"6f777c" if rng.random()<.5 else v["top"],tint]
                v["win"] = [o for o in v["win"] if not (o[0]==1 and abs(o[1]+shift)<long_*.5+.7 and o[2]<2.4)]
                self.homes_area = self.homes_area.union(p.buffer(-.2))
                done = True
                break
            v["stairs"] = 0 if done or not v["win"] else 1
        self.built = self.homes_area.union(self.sheds_area)
        self.grown = {}

    # -------------------------------------------------------------- greenery
    def _planted(self):
        """Crowns where the overhead picture has them, sized by their radius."""
        fences = self._posts_tree()
        out = [tuple(p) for p in self.plants]
        q = np.array(self.data["crowns"],float)
        free = self._free(q[:,:2],.9)&(self._to_lane(q[:,:2])>5.)&(fences.query(q[:,:2])[0]>.8)&~self._slope(q[:,:2])&~self._bald(q[:,:2])
        for (x,z,r),ok in zip(q,free):
            if not ok or not self.keep(x,z) or any(math.dist((x,z),p[:2])<2. for p in out[:len(self.plants)]):continue
            n = int(abs(x*7.3+z*3.1)*10)
            if r>=3.6:kind,size = (MAPLE,LINDEN,BIRCH,MAPLE)[n%4],min(.8+(r-3.6)*.12,1.25)
            elif r>=2.3:kind,size = (APPLE,ROWAN,APPLE,MAPLE)[n%4],.95+(r-2.3)*.2
            elif r>=1.5:kind,size = (APPLE,APPLE,CHERRY,ROWAN)[n%4],.72+(r-1.5)*.28
            else:kind,size = (LILAC,HAZEL,APPLE,LILAC)[n%4],.55+(r-.95)*.35
            if kind==MAPLE and r<3.6:size *= .62
            if kind==ROWAN:size *= .8
            if r<2.3:size *= 1.3
            out.append((x,z,kind,round(size,2)))
        return self._garden(out,fences)

    def _posts_tree(self):
        from scipy.spatial import cKDTree
        rows = []
        for f in self.furniture()["fences"]:
            for a,b in zip(f["p"],f["p"][1:]):
                n = max(1,math.ceil(math.dist(a,b)/.6))
                rows += [(a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n) for k in range(n+1)]
        return cKDTree(np.array(rows or [(1e6,1e6)]))

    def _open(self, points):
        out = np.zeros(len(points),bool)
        for poly in self.clear:out |= _inside(points,poly)
        return out

    def _bald(self, points):
        out = np.zeros(len(points),bool)
        for poly in self.bald:out |= _inside(points,poly)
        return out

    def _slope(self, points):
        """Open weedy ground of the panoramas: no plots there."""
        q = np.asarray(points,float)
        out = self._open(q)
        for poly in self.weeds:out |= _inside(q,poly)
        return out

    def _garden(self, out, fences):
        """Fruit trees and bushes along the fences, four to eight in a yard.
        The green of the gardens is seen from above, single bushes are not."""
        g = self.data["soil"]
        dug = np.unpackbits(np.frombuffer(zlib.decompress(base64.b85decode(g["bits"])),np.uint8))[:g["nx"]*g["nz"]].reshape(g["nz"],g["nx"])
        placed = [p[:2] for p in out]
        for q in self.plots:
            rng = np.random.default_rng(abs(q["i"])+41)
            street,want = self.lines[q["key"]],int(rng.integers(5,9))
            deep = q.get("deep",27.)
            if deep-q["off"]<5. or q["b"]-q["a"]<4.:continue
            mid = street.at((q["a"]+q["b"])*.5,q["sign"]*(q["off"]+deep)*.5)
            reach = math.hypot(q["b"]-q["a"],deep-q["off"])*.5
            here = sum(math.dist(p,mid)<reach*.86 for p in placed)
            for _ in range(90):
                if here>=want:break
                s,v = rng.uniform(q["a"]+1.2,q["b"]-1.2),rng.uniform(q["off"]+1.4,deep-1.2)
                # Along the sides and the back, the beds in the middle stay open.
                edge = min(s-q["a"],q["b"]-s,deep-v,(v-q["off"])*1.3)
                if edge>3.4:continue
                x,z = street.at(float(s),q["sign"]*float(v))
                i,j = int((x-g["x0"])/2),int((z-g["z0"])/2)
                if not (0<=i<g["nx"] and 0<=j<g["nz"]) or dug[j,i] or not self.keep(x,z):continue
                if self._slope([(x,z)])[0] or self._bald([(x,z)])[0] or not self._free([(x,z)],1.1)[0] or self._to_lane([(x,z)])[0]<5.6 or fences.query((x,z))[0]<.9:continue
                if any(math.dist((x,z),p)<2.6 for p in placed):continue
                kind,size = [(APPLE,1.1),(CHERRY,.95),(APPLE,.95),(LILAC,1.05),(HAZEL,.9),(CHERRY,.8)][int(rng.integers(6))]
                out.append((x,z,kind,round(size*rng.uniform(.85,1.2),2)))
                placed.append((x,z));here += 1
        return out

    def zone(self, points, reach=34.):
        q = np.asarray(points,float)
        out = np.zeros(len(q),bool)
        x0,z0,x1,z1 = (min(p[:,0].min() for p in self.foot.values()),min(p[:,1].min() for p in self.foot.values()),max(p[:,0].max() for p in self.foot.values()),max(p[:,1].max() for p in self.foot.values()))
        near = (q[:,0]>x0-reach)&(q[:,0]<x1+reach)&(q[:,1]>z0-reach)&(q[:,1]<z1+reach)
        idx = np.flatnonzero(near)
        for part in np.array_split(idx,max(1,len(idx)//4000+1)):
            if len(part):out[part] = self._to_lane(q[part])<reach
        for poly in self.weeds:out[idx] |= _inside(q[idx],poly)
        return out&self.keep(q[:,0],q[:,1])

    def trees(self, tr, height):
        """Trees of the general planting take the places of the real crowns, rows
        keep their order. Crowns without a tree are added at the end."""
        spots = self._planted()
        spots = spots[:len(self.plants)]+sorted(spots[len(self.plants):],key=lambda p:-p[3])
        rng = np.random.default_rng(self.seed)
        idx = np.flatnonzero(self.zone(tr[:,[0,2]]))
        for i,(x,z,k,size) in zip(idx,spots):
            tr[i] = x,height(x,z)-.12,z,k,size,rng.uniform(0,6.283)
        # More trees than crowns: the rest become bushes beside the others.
        for n,i in enumerate(idx[len(spots):]):
            x,z,*_ = spots[n%len(spots)]
            for _ in range(200):
                p = x+rng.uniform(-3,3),z+rng.uniform(-3,3)
                if self._free([p],.9)[0] and self._to_lane([p])[0]>5.4:break
            tr[i] = p[0],height(*p)-.12,p[1],LILAC,.55,rng.uniform(0,6.283)
        rows = [(x,height(x,z)-.12,z,k,size,rng.uniform(0,6.283)) for x,z,k,size in spots[len(idx):]]
        if self.sweep:
            out = np.zeros(len(tr),bool)
            for poly in self.sweep:out |= _inside(tr[:,[0,2]].astype(float),poly)
            for x,z,*_ in self.plants:out &= np.hypot(tr[:,0]-x,tr[:,2]-z)>.7
            homes = [q for q in spots if not any(_inside(np.array([q[:2]],float),p)[0] for p in self.sweep)]
            for n,i in enumerate(np.flatnonzero(out)):
                x,z,*_ = homes[(n*7+3)%len(homes)]
                p = x+rng.uniform(-2.5,2.5),z+rng.uniform(-2.5,2.5)
                tr[i] = p[0],height(*p)-.12,p[1],LILAC,.55,rng.uniform(0,6.283)
            print("Private quarter",self.name+":",int(out.sum()),"trees left the open ground",flush=True)
        print("Private quarter",self.name+":",len(idx),"trees placed,",len(rows),"added",flush=True)
        return np.vstack((tr,np.array(rows))).astype("<f4") if rows else tr

    # ----------------------------------------------------------------- tufts
    def tufts(self):
        """Weeds along the lane fences and over the open slopes, x and z in turn."""
        rng = np.random.default_rng(self.seed+5)
        rows = []
        for street in self.lines.values():
            for s0,s1,d0,_,*_ in street.fences:
                for s in np.arange(s0,s1,.62):
                    if rng.random()<.16:continue
                    rows.append(street.at(float(s)+rng.uniform(-.2,.2),d0-math.copysign(rng.uniform(.3,1.1),d0)))
        for street in self.lines.values():
            for run,*_ in street.lines:
                for a,b in zip(run,run[1:]):
                    n = max(1,round(math.dist(a,b)/1.5))
                    u = (b[0]-a[0])/math.dist(a,b),(b[1]-a[1])/math.dist(a,b)
                    for k in range(n):
                        t,o = (k+rng.random())/n,(.4 if rng.random()<.5 else -.4)*rng.uniform(.8,1.8)
                        rows.append((a[0]+(b[0]-a[0])*t-u[1]*o,a[1]+(b[1]-a[1])*t+u[0]*o))
        for poly in self.weeds:
            from shapely import Polygon
            x0,x1,z0,z1 = min(p[0] for p in poly),max(p[0] for p in poly),min(p[1] for p in poly),max(p[1] for p in poly)
            n = int((x1-x0)*(z1-z0)*1.9)
            p = np.column_stack((rng.uniform(x0,x1,n),rng.uniform(z0,z1,n)))
            # In drifts, not evenly.
            m = .62+.5*Street._grain(p[:,0]*.35,p[:,1]*.35)
            p = p[_inside(p,poly)&(rng.random(n)<m*1.1)]
            rows += list(map(tuple,p))
        q = np.array(rows,float).reshape(-1,2)
        q = q[self._free(q,.2)&(self._to_lane(q)>3.6)]
        return [round(float(v),1) for p in q for v in p]

    # --------------------------------------------------------------- outputs
    def furniture(self):
        """Fences, gates, garages and pipes in the form of private_street."""
        out = {k:[] for k in ("fences","gates")}
        for key,r in self.lines.items():
            f = r.furniture()
            for n,row in enumerate(f["fences"]):row["front"] = int(n<len(r.fences))
            for k in out:out[k] += f[k]
        return dict(out,garages=self.boxes,pipes=self.pipes)

    def poles(self):
        """Wooden and concrete poles on the side without lamps, wires along the lane
        and a drop to the houses. The line is on nearly every panorama, the place
        of single poles between the panoramas is an estimate."""
        from shapely import LineString,Polygon,Point
        # Places of the lamps in the finished map, build_city.py sets them later.
        lamps = json.loads((Path(__file__).parent/"private_lamps.json").read_text())
        lamps = np.array([q[:2] for q in lamps if self.keep(q[0],q[1])])
        stop = [Polygon(corners(g["rect"])).buffer(.5) for g in self.boxes]
        gates = np.array([(g["x"],g["z"]) for r in self.lines.values() for g in r.furniture()["gates"]])
        posts,lines,drops = [],[],[]
        homes = {i:(Polygon(corners(v["rect"])),v) for i,(v,) in self.sites.items()}
        taken = set()
        for key in self.wires:
            key,given = key if isinstance(key,tuple) else (key,0)
            street,rng = self.lines[key],np.random.default_rng(self.seed+sum(map(ord,key)))
            near = [q for q in lamps if self._to_lane([q])[0]<9. and np.hypot(self.foot[key][:,0]-q[0],self.foot[key][:,1]-q[1]).min()<9.]
            sign = -1 if sum(1 if self._side_of(key,*q) else -1 for q in near)>=0 else 1
            sign = given or sign
            off = 5. if key in self.asphalt else 4.3
            end,kind,row = float(street.cum[-1]),int(key in CONCRETE),[]
            for s0 in np.arange(9.,end-4.,35.):
                for ds in (0,2,-2,4,-4,6,-6,8,-8):
                    s = float(np.clip(s0+ds,4.,end-4.))
                    x,z = street.at(s,sign*off)
                    if not self.keep(x,z) or self._slope([(x,z)])[0] or not self._free([(x,z)],.4)[0]:continue
                    if self._to_lane([(x,z)],key)[0]<5.2 or any(g.contains(Point(x,z)) for g in stop):continue
                    if len(gates) and np.hypot(gates[:,0]-x,gates[:,1]-z).min()<2.6 or len(lamps) and np.hypot(lamps[:,0]-x,lamps[:,1]-z).min()<2.4:continue
                    if any(math.dist((x,z),p[:2])<9. for p in posts):continue
                    q = street.frame(s)[1]
                    row.append(len(posts))
                    posts.append([round(x,2),round(z,2),round(math.atan2(q[1],q[0]),3),kind if rng.random()<.82 else 1-kind])
                    break
            lines += [[a,b] for a,b in zip(row,row[1:]) if math.dist(posts[a][:2],posts[b][:2])<58.]
        for a,b in self.stand.items():
            k = min(range(len(posts)),key=lambda k:math.dist(posts[k][:2],a))
            if math.dist(posts[k][:2],a)>9.:raise ValueError(("no pole to move",self.name,a,posts[k]))
            posts[k][:2] = b[:2]
            if len(b)>2:posts[k][3] = b[2]
        # One wire from the nearest pole to the front of a house.
        for i,(poly,v) in homes.items():
            if not posts:break
            x,z,w,d,b = v["rect"]
            f = x-math.sin(b)*d*.5,z+math.cos(b)*d*.5
            if i in self.hook:f = f[0]+math.cos(b)*self.hook[i],f[1]+math.sin(b)*self.hook[i]
            k = min(range(len(posts)),key=lambda k:math.dist(posts[k][:2],f))
            if not 4.<math.dist(posts[k][:2],f)<27.:continue
            line = LineString((posts[k][:2],f))
            if line.intersection(poly).length>.8 or any(line.crosses(p) for j,(p,_) in homes.items() if j!=i):continue
            drops.append([k,round(f[0],2),round(f[1],2),round(min(v["eaves"]+.1,5.4),2)])
        print("Private quarter",self.name+":",len(posts),"poles,",len(drops),"drops",flush=True)
        first = len(posts)
        for n,(x,z,a,kind,*_) in enumerate(self.stands):
            posts.append([x,z,a,kind])
            if n and math.dist(posts[-2][:2],(x,z))<58.:lines.append([first+n-1,first+n])
        return dict(poles=posts,wires=lines,drops=drops,struts=[[q[0],q[1],*q[4]] for q in self.stands if len(q)>4 and q[4]],ladders=[list(q) for q in self.ladders])

    def _barn(self, q):
        far = self.plain and q[6]=="shed" and q[2]*q[3]<40. and self._to_lane([q[:2]])[0]>23.
        return [*q[:6],"hut" if far else q[6]]

    def plot_set(self):
        """Everything drawn by game/streets/private_plots.gd."""
        f = self.furniture()
        rows = [[r["kind"],r["h"],r["c"],r["post"],r["front"],[round(float(v),2) for p in run for v in p]] for r in f["fences"] for run in self._apart(r["p"])]
        rows += [[k,h,c,q,int(bool(front)),[round(float(v),2) for p in line for v in p]] for line,k,h,c,q,*front in self.extra]
        leaves = [dict(zip(("x","z","a","w","h","c","post","kind"),q)) for q in self.leaves]
        strips = []
        for key,pieces,faint in [(k,v,0) for k,v in self.ruts.items()]+[(k,v,1) for k,v in self.worn.items()]:
            for a,b,red,*wide in pieces:
                n = max(2,round((b-a)/(4. if faint else 2.5)))
                strips.append([[[round(float(v),2) for v in self.lines[key].at(float(s),0.)] for s in np.linspace(a,b,n+1)],wide[0] if wide else 6.2,red]+[1]*faint)
        strips += [[[list(p) for p in line],w,red] for line,w,red in self.trails]
        return dict(ruts=strips,masts=[list(q) for q in self.masts],kiosks=[list(q) for q in self.kiosks],fences=rows,gates=f["gates"]+leaves,garages=f["garages"],pipes=f["pipes"],barns=[self._barn(q) for q in self.sheds],**self.poles())

    def tracks(self, red, room=3.4, faint=False):
        """Drapes along every lane of `red`, broken where an earlier one crosses."""
        from scipy.spatial import cKDTree
        done = [self.foot[k][:,:2] for k in self.ruts]
        for key,tone in red.items():
            p = self.foot[key]
            ok = np.array([bool(self.keep(*q)) for q in p[:,:2]])
            if done:ok &= cKDTree(np.vstack(done)).query(p[:,:2])[0]>room
            for name in self.asphalt:ok &= cKDTree(self.foot[name][:,:2]).query(p[:,:2])[0]>5.4
            edge = np.flatnonzero(np.diff(np.r_[0,ok.astype(int),0]))
            (self.worn if faint else self.ruts)[key] = [(float(p[a,2])+(2. if a==0 else 0.),float(p[b-1,2])-(2. if b==len(p) else 0.),tone) for a,b in zip(edge[::2],edge[1::2]) if b-a>14]
            done.append(p[:,:2])

    def _apart(self, line, gap=3.4):
        """Pieces of a fence that keep off the lanes of every quarter: a back line
        may reach a lane that this quarter does not know."""
        from scipy.spatial import cKDTree
        global LANES
        if LANES is None:
            LANES = cKDTree(np.concatenate([p[:,:2] for q in north.quarters() for p in (*q.foot.values(),*q.guard)]))
        points = [tuple(line[0])]
        for a,b in zip(line,line[1:]):
            n = max(1,math.ceil(math.dist(a,b)/1.3))
            points += [(a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n) for k in range(1,n+1)]
        free = LANES.query(np.array(points))[0]>gap
        if free.all():return [line]
        runs = [[]]
        for p,ok in zip(points,free):
            if ok:runs[-1].append(p)
            elif runs[-1]:runs.append([])
        return [r for r in runs if len(r)>1 and math.dist(r[0],r[-1])>.7]

    def works(self):
        return dict(grass=self.tufts(),posts=[list(p) for p in self.posts])

    def seen_open(self, x, z):
        """Ground of `sight` that the panoramas show without street trees."""
        return any(_inside(np.array([(x,z)],float),poly)[0] for poly in getattr(self,"sight",()))

    def lane_tree(self, spare=0.):
        from scipy.spatial import cKDTree
        # A quarter with asphalt only has no earthen lane, a far point stands in.
        return cKDTree(np.vstack([r._path(spare).data for k,r in self.lines.items() if k not in self.asphalt] or [[[1e6,1e6]]]))

    def bare(self, q):
        """Earthen lanes without kerbs on the overhead picture."""
        if not hasattr(self,"index"):
            from scipy.spatial import cKDTree
            self.index = cKDTree(np.vstack([p[:,:2] for p in self.foot.values()]))
        if self.kerbless and min(np.hypot(self.foot[k][:,0]-q.real,self.foot[k][:,1]-q.imag).min() for k in self.kerbless)<8.:return True
        return bool(self.keep(q.real,q.imag)) and bool(self.index.query((q.real,q.imag))[0]<6.)

    def lanes(self, layers, x0, z0, pixel):
        """Trodden earth instead of asphalt, greener between the wheel tracks."""
        paved,stone,dirt = layers
        a = self.fade
        i0,j0,i1,j1 = int((a[0]-x0)//pixel),int((a[1]-z0)//pixel),int((a[2]-x0)//pixel)+1,int((a[3]-z0)//pixel)+1
        cut = np.s_[j0:j1,i0:i1]
        zz,xx = np.mgrid[cut]
        x,z = xx*pixel+x0+pixel*.5,zz*pixel+z0+pixel*.5
        d = self.lane_tree().query(np.stack((x,z),-1))[0]
        k = np.clip((4.4-d)/1.6,0,1)
        if self.ruts:
            # The drape draws these lanes, the map under it stays inside its edge.
            from scipy.spatial import cKDTree
            near = cKDTree(np.vstack([self.foot[q][:,:2] for q in self.ruts])).query(np.stack((x,z),-1))[0]
            rest = [self.foot[q][:,:2] for q in self.lines if q not in self.ruts and q not in self.asphalt]
            other = cKDTree(np.vstack(rest)).query(np.stack((x,z),-1))[0] if rest else near+99.
            bare = np.where(near<other,np.clip((3.2-d)/1.6,0,1),1.)
        else:bare = 1.
        if self.green:
            from scipy.spatial import cKDTree
            here = np.stack((x,z),-1)
            grass = cKDTree(np.vstack([self.foot[q][:,:2] for q in self.green])).query(here)[0]
            road = cKDTree(np.vstack([self.foot[q][:,:2] for q in self.lines if q not in self.green])).query(here)[0]
            grass = np.where((grass<road)&(road>3.4),np.clip((4.4-grass)/1.2,0,1),0.)
            dirt[cut] = (dirt[cut]*(1-.85*grass)).astype(dirt.dtype)
            bare = bare*(1-.8*grass)
        for v in ((x-a[0])/8.,(a[2]-x)/8.,(z-a[1])/8.,(a[3]-z)/8.):k *= np.clip(v,0,1)
        for name in self.asphalt:
            p = self.foot[name]
            from scipy.spatial import cKDTree
            far = cKDTree(p[:,:2]).query(np.stack((x,z),-1))[0]
            k *= np.clip((far-4.6)/3.,0,1)
            # Grass verges, no pavement along the asphalt either.
            v = np.clip((far-3.6)/1.2,0,1)*np.clip((11.-far)/2.,0,1)*self.keep(x,z)
            stone[cut] = (stone[cut]*(1-v)).astype(stone.dtype)
            if name in self.kerbless:
                # Earth shoulders on both sides, beyond the outline of the quarter too.
                side = np.clip((far-3.6)/.8,0,1)*np.clip((6.6-far)/1.6,0,1)
                stone[cut] = (stone[cut]*(1-np.clip((11.-far)/2.,0,1))).astype(stone.dtype)
                dirt[cut] = np.maximum(dirt[cut],(side*200).astype(dirt.dtype))
        if self.pads:
            from shapely import Polygon,distance,points as dots,unary_union
            ground = unary_union([Polygon(p) for p in self.pads])
            v = np.clip(1-distance(dots(x.ravel(),z.ravel()),ground)/1.4,0,1).reshape(x.shape)
            stone[cut] = (stone[cut]*(1-v)).astype(stone.dtype)
            dirt[cut] = np.maximum(dirt[cut],(v*225).astype(dirt.dtype))
        if self.paving:
            from shapely import Polygon,distance,points as dots,unary_union
            v = np.clip(1-distance(dots(x.ravel(),z.ravel()),unary_union([Polygon(p) for p in self.paving]))/.9,0,1).reshape(x.shape)
            paved[cut] = np.maximum(paved[cut],(v*255).astype(paved.dtype))
            stone[cut] = (stone[cut]*(1-v)).astype(stone.dtype)
            dirt[cut] = (dirt[cut]*(1-v)).astype(dirt.dtype)
        if self.earth or self.lawn:
            from shapely import LineString,Polygon,distance,points as dots,unary_union
            spot = dots(x.ravel(),z.ravel())
            for shapes,mud in (([LineString(p).buffer(w) for p,w in self.earth],235),([Polygon(p) for p in self.lawn],0)):
                if not shapes:continue
                v = np.clip(1-distance(spot,unary_union(shapes))/1.2,0,1).reshape(x.shape)
                if mud:paved[cut] = (paved[cut]*(1-v)).astype(paved.dtype)
                stone[cut] = (stone[cut]*(1-v)).astype(stone.dtype)
                dirt[cut] = np.maximum(dirt[cut],(v*mud).astype(dirt.dtype))
        if self.verges:
            v = np.clip((d-3.2)/1.2,0,1)*np.clip((11.-d)/2.,0,1)*self.keep(x,z)
            stone[cut] = (stone[cut]*(1-v)).astype(stone.dtype)
            # Neither the tarmac of the earlier axis nor drives of its houses.
            if self.verges=="grass":
                v = np.clip((d-3.2)/1.2,0,1)*np.clip((17.-d)/2.,0,1)*self.keep(x,z)
                for name in self.asphalt:  # the tarmac of a street that they meet stays
                    v = v*np.clip((cKDTree(self.foot[name][:,:2]).query(np.stack((x,z),-1))[0]-4.6)/1.2,0,1)
                paved[cut] = (paved[cut]*(1-v)).astype(paved.dtype)
        # Lawns of the panoramas that house drives of the plan would cross.
        for poly in getattr(self,"turf",()):
            v = _inside(np.column_stack((x.ravel(),z.ravel())),poly).reshape(x.shape)
            for m in (paved,stone):m[cut] = np.where(v,0,m[cut]).astype(m.dtype)
        if self.area is not None:k = k*self.keep(x,z)
        paved[cut] = (paved[cut]*(1-k)).astype(paved.dtype)
        stone[cut] = (stone[cut]*(1-k)).astype(stone.dtype)
        dirt[cut] = np.maximum(dirt[cut],(k*bare*235).astype(dirt.dtype))
        self.soil(layers,x0,z0,pixel)

    def soil(self, layers, x0, z0, pixel):
        """Dug beds, 2 m cells of the overhead picture."""
        g = self.data["soil"]
        bits = np.unpackbits(np.frombuffer(zlib.decompress(base64.b85decode(g["bits"])),np.uint8))[:g["nx"]*g["nz"]].reshape(g["nz"],g["nx"])
        i,j = round((g["x0"]-x0)/pixel),round((g["z0"]-z0)/pixel)
        cut = np.s_[j:j+g["nz"],i:i+g["nx"]]
        paved,stone,dirt = layers
        free = 1-np.maximum(paved[cut],stone[cut]).astype(float)/255.
        dirt[cut] = np.maximum(dirt[cut],(bits*free*172).astype(dirt.dtype))

    def mown(self, near, x0, z0, pixel):
        """No meadow flowers in the yards and on the weedy slopes."""
        h,w = near.shape
        p = np.vstack(list(self.foot.values()))
        i0,i1 = int((p[:,0].min()-60-x0)//pixel),int((p[:,0].max()+60-x0)//pixel)
        j0,j1 = int((p[:,1].min()-60-z0)//pixel),int((p[:,1].max()+60-z0)//pixel)
        zz,xx = np.mgrid[j0:j1,i0:i1]
        q = np.column_stack((xx.ravel()*pixel+x0+1.,zz.ravel()*pixel+z0+1.))
        m = self.zone(q,40.).reshape(xx.shape)
        cut = np.s_[j0:j1,i0:i1]
        near[cut] = np.where(m,np.maximum(near[cut],158),near[cut]).astype(near.dtype)
