"""Build tree geometry in metres for game/flora.gd. No pictures are baked in.
Use the same skeleton at both resolutions, so tips, branch junctions, trunk
position and width stay put during the transition to distant silhouettes.
"""
from pathlib import Path
from math import sin, cos, pi, tau, sqrt
from random import Random
import struct
import numpy as np

HERE = Path(__file__).resolve().parents[1]
HEIGHT = (15, 19, 17, 14, 13, 7, 4.5, 3, 9.2, 2.64, 10.96)
VARIANTS = 4
X = np.array([1., 0., 0.])
Y = np.array([0., 1., 0.])
Z = np.array([0., 0., 1.])
GOLDEN = pi * (3 - sqrt(5))

def radial(a):
    return np.array([cos(a), 0., sin(a)])

def unit(v):
    return v / max(1.e-7, sqrt(v.dot(v)))

def cross(a, b):
    return np.array([a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]])

def tilted(up, a):
    p = unit(cross(up, Y if abs(up[1])<.985 else X))
    return p*cos(a)+cross(up, p)*sin(a)

def mix(a, b, t):
    return a+(b-a)*t

def curve(root, bow, tip, k):
    return mix(mix(root, bow, k), mix(bow, tip, k), k)


def limb(pts, radii):
    """Round the knees of a bough. The line still passes through every fork."""
    p = [pts[0]*2-pts[1], *pts, pts[-1]*2-pts[-2]]
    out, rad = [], []
    for j in range(1, len(p)-2):
        a, b, c, d = p[j-1:j+3]
        for t in ((0., .5) if j<3 else (0., .5, 1.)):
            out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
            rad.append(mix(radii[j-1], radii[j], t))
    return out, rad


class Surface:
    def __init__(self):
        self.pos, self.normal, self.uv, self.color, self.tan, self.index = [], [], [], [], [], []

    def data(self):
        n = len(self.pos)
        count = len(self.index)
        if not n:
            return bytes(8)
        raw = [struct.pack('<2I', n, count)]
        for field in [self.pos, self.normal, self.uv, self.color, self.tan]:
            if len(field):
                assert len(field)==n
                arr = np.asarray(field, '<f4')
                assert np.isfinite(arr).all()
                raw.append(arr.tobytes())
        assert count%3==0 and 0<=min(self.index)<=max(self.index)<n
        raw.append(np.asarray(self.index,'<u4').tobytes())
        return b''.join(raw)

    def join(self, start, sides):
        for i in range(start, start+sides):
            j = i+sides+1
            self.index.extend([i, j, i+1, i+1, j, j+1])


class Plant:
    def __init__(self, species, variant, detail):
        seed = 3921+species*1877+51*variant
        self.r = Random(seed)
        self.art = Random(seed+8907)
        self.roll = Random(seed+37112)
        self.shoots = []
        self.near = detail
        self.kind = species
        self.variation = variant
        self.bark = Surface()
        self.leaves = Surface()
        self.height = h = HEIGHT[species]*self.r.uniform(.949,1.052)
        self.width = h * (.196,.182,.205,.287,.308,.287,.401,.557,.443,.592,.295)[species]
        self.radius = h * (.0091,.012,.0135,.0157,.014,.013,.022,.021,.022,.013,.012)[species]
        self.az = self.r.uniform(0,tau)
        self.splay = radial(self.az)*h*(.049,.021,.011,.029,.047,.034,.057,0,.097,.083,.162)[species]
        self.tone = np.array(((.99,.98,.95),(.94,.82,.681),(.778,.71,.64),(.756,.746,.663),
                              (.66,.714,.663),(.76,.71,.67),(.799,.745,.68),(.68,.68,.67),
                              (.675,.695,.673),(.612,.596,.526),(.675,.686,.619))[species])
        self.seed=seed
        if species == 2:
            self.spruce()
        elif species == 7:
            self.lilac()
        elif species in (9,10):
            self.coppice()
        elif species == 8:
            self.willow()
        elif species == 1:
            self.scots_pine()
        else:
            self.broadleaf()
        self.canopy_light()

    def sway(self, y):
        return min(1.,max(0.,y/self.height))**1.73

    def axis(self, t):
        k = (.011, .008, .0031, .018, .023, .017, .029, .028, .019, .032, .027)[self.kind]
        u = (radial(self.az+t*7.8)-radial(self.az))*(self.height*k*(.28+.72*t))
        return u+self.splay*t**1.48+Y*(self.height*t)

    def wood(self, pts, radii, sides, shade=1., trunk=False):
        if self.near and not trunk and self.kind and len(pts)==4 and radii[0]>.0205:
            pts, radii = limb(pts, radii)
        buf = self.bark
        uvlen = max(.427, radii[0]*5.32)
        d = 0.
        for j, p in enumerate(pts):
            up = unit(pts[min(j+1,len(pts)-1)]-pts[max(0,j-1)])
            if j:
                x = unit(x-up*up.dot(x))
                d += np.linalg.norm(p-pts[j-1])
            else:
                x = tilted(up,self.az*.71)
            y = cross(up,x)
            c = self.tone*shade
            t = max(0.,p[1]/self.height)
            if self.kind==0:
                c = mix(c,np.array([.461,.392,.336]),max(0.,1-t*6.7))
                c *= (1.-.49*min(1.,max(0.,(t-.427)*2.1))) if trunk else .685
            elif self.kind==1:
                c = mix(c,np.array([1.,.693,.419]),min(1.,max(0.,(t-.28)*3.1)))
            if trunk:
                c *= min(.96,.53+max(p[1],0)*.726)
            start = len(buf.pos)
            for s in range(sides+1):
                a = s*tau/sides
                n = x*cos(a)+y*sin(a)
                tangent = y*cos(a)-x*sin(a)
                flare = 1.+(.05 + .12*max(0,1-t*8))*cos(5*a+2.936*t+self.az) if trunk else 1.
                buf.pos.append(p+n*(radii[j]*flare))
                buf.normal.append(n)
                buf.tan.append((*tangent,1.))
                buf.uv.append((s/sides,d/uvlen))
                buf.color.append((*c,self.sway(p[1])))
            if j:
                buf.join(start-sides-1,sides)

    def stem(self, end=.97, fork=.79):
        r, h = self.radius, self.height
        if not self.near:
            points = [self.axis(0.)-.44*Y,self.axis(.019)]
            points += [self.axis(end*(k+1)/5) for k in range(5)]
            radii = [r*1.52]+[r*(.035+.965*max(0.,1.-max(0.,p[1]/h/end))**fork) *
                      (1.+.32*max(0,1.-p[1]/(h*.046))) for p in points[1:]]
            self.wood(points, radii, 6, trunk=True)
            return
        # The buttresses are lobes of the trunk itself. Normals follow the
        # undulations around the base and up the narrowing bole. Roots emerge
        # close to grade, curling laterally before disappearing into the soil.
        rng = Random(self.seed+8372)
        lobes = [(self.az+i*tau/6+self.art.uniform(-.25,.25),
                  self.art.uniform(2.1,4.6),rng.uniform(.74,1.32)) for i in range(6)]
        sides = 26
        ys = [-.52, -.077, .0, .057, .123, .246, .446, .674]
        ys += [float(y) for y in np.linspace(.848,h*end,16) if .73<y<h*end]
        ys.append(h*end)
        buf = self.bark
        grid = []
        for y in ys:
            t=max(.0,y/h)
            point=self.axis(t)+min(y,0.)*Y
            radius=r*(.034+.966*max(0.,1.-t/end)**fork)
            base=max(.0,1.-max(y,.0)/(r*3.1))
            ring=[]
            for j in range(sides):
                a=tau*j/sides
                flare=1.+.046*sin(5.*a+5.543*t+self.az)+.029*sin(9.*a-18.*t+self.az)
                flare+=.025*sin(2.*a+self.az*3.017+3.53*t)
                flare+=.169*base**1.5
                for direction,toe,strength in lobes:
                    angle=a-direction+.078*sin(t*28.+direction)
                    weight=np.exp(-(1.-cos(angle))*(13.+19.*base))
                    extent=max(.0,1.-max(.0,y)/(r*3.92*strength))
                    flare+=weight*extent**3.8*(toe-1.11)*.549
                ring.append(point+radial(a)*flare*radius)
            grid.append(ring)
        for k,y in enumerate(ys):
            start=len(buf.pos)
            tint=self.tone
            if self.kind==1:
                tint=mix(tint,np.array([1.,.693,.419]),min(1.,max(0.,(y/h-.28)*3.1)))
            for j in range(sides+1):
                i=j%sides
                tangent=unit(grid[k][(i+1)%sides]-grid[k][(i-1)%sides])
                rise=unit(grid[min(k+1,len(grid)-1)][i]-grid[max(0,k-1)][i])
                normal=unit(cross(rise,tangent))
                p=grid[k][i]
                shade=.847+.13*min(1.,max(y,0.)*1.52)
                buf.pos.append(p)
                buf.normal.append(normal)
                buf.tan.append((*tangent,-1.))
                buf.uv.append((j/sides+.021*sin(y*1.382+self.az),y/(tau*r)+self.az))
                buf.color.append((*(tint*shade),self.sway(y)))
            if k:
                # The radial function turns from +X towards +Z, the opposite
                # of the rotational frame used in wood().
                a=start-sides-1
                for i in range(a,a+sides):
                    j=i+sides+1
                    buf.index.extend([i,i+1,j, i+1,j+1,j])
        for angle,toe,strength in lobes:
            bend=rng.uniform(-.397,.394)
            xyz=[radial(angle)*r*.788+Y*.089, radial(angle+.21*bend)*r*1.427+Y*.037,
                 radial(angle+.63*bend)*r*min(2.437,toe*.774)-Y*.021,
                 radial(angle+bend)*r*toe-Y*.133]
            self.wood(xyz,[r*q*strength for q in (.467,.369,.239,.062)],7,.761)

    def canopy_light(self):
        """Approximate sky visibility by integrating local leaf area above
        each shoot. The gradient bends normals toward clearings in the crown."""
        b = self.leaves
        if not b.pos:
            return
        from scipy.ndimage import gaussian_filter, map_coordinates
        v = np.asarray(b.pos)
        n = np.asarray(b.normal)
        rgba = np.asarray(b.color)
        cell = self.height/37.
        lo = v.min(axis=0) - 5.*cell
        grid = np.ceil((v.max(axis=0)-lo)/cell).astype(int) + 6
        # The quadrature weights correspond to projected opaque leaf area,
        # independent of the number of folds in a branch.
        points = np.asarray(self.shoots)
        at = np.floor((points[:,:3]-lo)/cell).astype(int)
        cover = np.zeros(grid,dtype='f')
        np.add.at(cover,tuple(at.T),points[:,3]/cell**2)
        cover = gaussian_filter(cover,1.426)
        vertical = np.cumsum(cover[:,::-1,:],axis=1)[:,::-1,:]
        shade = gaussian_filter(vertical,(.943,.5,.943))
        sky = np.exp(-.483*shade)
        edge = np.exp(-2.31*cover)
        xyz = ((v-lo)/cell-.5).T
        def at_vertex(m):
            return map_coordinates(m,xyz,order=1,mode='nearest')
        grad = np.stack([at_vertex(g) for g in np.gradient(cover)],axis=1)
        grad /= np.maximum(.048,np.linalg.norm(grad,axis=1))[:,None]
        # Retain oblique normals on upper shoots and shade the lower forks.
        visibility = .528*at_vertex(sky)+.472*at_vertex(edge)
        # Broad crowns are lit as a heap of soft clumps, not as single cards.
        puff = self.near and self.kind in (0,3,4,5,6,10)
        bent = n*(.62 if puff else 1.) - grad*(1.15 if puff else .644) + Y*(.16 if puff else .08)
        bent /= np.maximum(.00001,np.linalg.norm(bent,axis=1))[:,None]
        b.normal = bent
        tone = rgba[:,0]
        specific = .296 if self.kind in (1,2) else .18
        rgba[:,0] = np.clip(tone*.421+.42*visibility+specific,.18,1.)
        b.color = rgba

    def spray(self, origin, aim, side, size, width, cell, strength, shade, *,
              curl=None, down=False, slope=.22, grid=(2,2), arch=0., motion=1.):
        """Attach a flexible foliate shoot. The root follows the wood,
        the edges roll around its spine and the tip bends under gravity."""
        buf = self.leaves
        gx,gy = grid
        u,v = cell%gx, cell//gx
        mid = self.axis(.548)
        g = self.art.random()
        sign = -1. if g<.5 else 1.
        # The actual centre of each stem differs slightly between cutouts.
        # Align the base of each shoot to its wooden support.
        stem = .5
        if self.kind==8:stem=(.499,.609,.481,.499)[cell]
        elif self.kind==0:stem=(.529,.52,.49,.478)[cell]
        elif self.kind in (3,4,5,9,10):stem=(.52,.493,.511,.458)[cell]
        side = sign*unit(side-aim*side.dot(aim))
        face = cross(aim,side)
        af = .12+.21*self.art.random()
        tint = self.art.uniform(.906,1.043)
        rng = self.roll
        outer = self.kind in (0,8)
        needle = self.kind in (1,2)
        bent = curl is not None
        folded = self.near and not bent and rng.random()<(.291 if needle else .64)
        # Each CPU sample models the same area regardless of the LOD.
        mass = (.283 if outer else .337 if needle else .377)*width*size
        for t in (.26,.58,.856):
            p = origin+aim*(size*t)
            if bent:p += curl*(size*t*(1.-t))
            self.shoots.append((*p,mass/3.))
        # Close by, a broad-leaved shoot is a shallow dome: the spine stands
        # proud, both edges fall away and the tip sags under its own weight.
        cupped = self.near and not needle
        bow = rng.uniform(-.17,.169)
        pitch = rng.uniform(-.19,.157)
        twist = rng.uniform(-.563,.563)
        lean = rng.uniform(.071,.274)
        edge_roll = rng.uniform(.057,.161)*sign
        base_n = unit(origin-mid)
        orient = face if face.dot(base_n)>.0 else -face
        # Every fourth card of a tree crown is left out, and every third one
        # of a birch close by: with small shoots on each card the rest closes
        # well, and the sky shows between boughs. Its mass stays in the
        # shading above. Shrubs keep all their cards.
        if self.kind in (0,3,4,5,6,8,10) and g*57.31%1.<(.35 if self.near and self.kind==0 else .25):
            return
        # The lowest row of small shoots is one narrower, see leaf.gdshader.
        # Taper the card so that the empty corners are never rasterized.
        taper = .4 if self.kind in (0,3,4,5,6,10) else 0.
        dome = .17+.17*(g*31.7%1.)
        sag = 0. if down else .09+.13*(g*17.3%1.)
        def point(s,t):
            s0 = s
            s = .5+(s-.5)*(1.-taper*(1.-t))
            p = origin+aim*(size*t)
            if bent:p += curl*(size*t*(1.-t))
            w = (s-.5-(stem-.5)*(1.-t))*width
            ramp = .76+.24*t if down else .79+.21*t
            a = p+side*(w*ramp)
            a += face*((s-.5)*t*arch+w*(twist*t+pitch))
            a += aim*(w*bow*(t+.14))
            a -= Y*(abs(w)*lean*t*.53)
            if cupped:
                x = 2.*s0-1.
                a -= orient*(dome*width*x*x*(.45+.55*t))
                a -= Y*(sag*size*t*t)
                a -= aim*(.06*size*x*x*t)
            elif s==.5:a += face*(edge_roll*width)
            local = a-mid
            local[1] *= self.width/self.height*1.41
            n = unit(unit(local)*.54+aim*strength+Y*slope+side*((s-.5)*(1.55 if cupped else .466))
                     +aim*((t-.4)*.42 if cupped else 0.)
                     +orient*af+Y*((.5-t)*.212))
            buf.pos.append(a)
            buf.normal.append(n)
            buf.uv.append(((u+.008+.984*s)/gx,(v+.009+.982*(t if down else 1.-t))/gy))
            ao = shade*tint*(.761+.239*t)
            buf.color.append((min(1.,max(.14,ao)),g,self.sway(a[1]),min(1.,motion*t)))
        start = len(buf.pos)
        if cupped and self.kind in (0,3,4,5,6,10):
            # Every shoot is a surface of its own, turned out of the plane of
            # its card. Seen from any side, some of them face the camera.
            pick = Random(int(g*2**30)+self.seed)
            for row in range(2):
                for col in range(2 if row==0 else 3):
                    n = 2 if row==0 else 3
                    s = (col+.5)/n+pick.uniform(-.07,.07)
                    t = row*.44+pick.uniform(-.02,.09)
                    w = (s-.5)*width*(1.-taper*(1.-t))
                    p = origin+aim*(size*t)+side*w
                    if bent:p = p+curl*(size*t*(1.-t))
                    p = p-orient*(dome*w*w*4./max(.01,width))-Y*(sag*size*t*t)
                    turn = 1. if (row+col)%2 else -1.
                    lift = turn*pick.uniform(.38,1.02)
                    if down:
                        grow = unit(aim+side*(s-.5)*.45+face*lift*.3)
                    else:
                        grow = unit(aim+side*((s-.5)*1.5)+face*lift*.8-Y*.14)
                    flat = unit(side-grow*side.dot(grow))
                    up = cross(grow,flat)
                    roll = pick.uniform(-1.05,1.05)
                    flat = flat*cos(roll)+up*sin(roll)
                    up = cross(grow,flat)
                    if up.dot(orient)<0.:up = -up
                    long = size*(.5 if n==2 else .47)*pick.uniform(.93,1.24)
                    wide = width*(.52 if n==2 else .47)*pick.uniform(.93,1.2)
                    # A narrow hanging card must not stretch its leaves.
                    if down:wide = max(wide,long*pick.uniform(.62,.78))
                    mirror = pick.random()<.5
                    own = pick.random()
                    tone = pick.uniform(.9,1.06)
                    first = len(buf.pos)
                    warp = pick.uniform(-.2,.2)
                    for i,(a,q) in enumerate(((0.,0.),(1.,0.),(0.,1.),(1.,1.))):
                        x = 1.-a if mirror else a
                        v0 = p+grow*(long*q)+flat*((a-stem if not mirror else a-1.+stem)*wide)
                        v0 = v0+up*(wide*warp*(1. if a==q else -1.))-Y*(0. if down else .12*long*q*q)
                        local = v0-mid
                        local[1] *= self.width/self.height*1.41
                        normal = unit(unit(local)*.62+up*.4+aim*strength*.5+Y*slope)
                        buf.pos.append(v0)
                        buf.normal.append(normal)
                        buf.uv.append(((u+.008+.984*x)/gx,(v+.009+.982*(q if down else 1.-q))/gy))
                        depth = t+.45*q
                        ao = shade*tint*tone*(.7+.3*depth)
                        buf.color.append((min(1.,max(.14,ao)),own,self.sway(v0[1]),min(1.,motion*depth)))
                    buf.index.extend([first+i for i in (0,2,1,1,2,3)])
        elif cupped:
            rows = 3 if bent and size>1.6 else 2
            for k in range(rows+1):
                for s in (0.,.5,1.):
                    point(s,k/rows)
                if k:
                    a = start+3*(k-1)
                    for i in (a,a+1):
                        buf.index.extend([i,i+3,i+1, i+1,i+3,i+4])
        elif folded:
            for s,t in ((0,0),(1,0),(0,1),(1,1),(.5,.53)):
                point(s,t)
            buf.index.extend([start+i for i in (0,4,1,1,4,3,3,4,2,2,4,0)])
        else:
            segments = 3 if bent and self.kind==8 and size>1.414 else 2 if bent else 1
            for k in range(segments+1):
                point(0.,k/segments)
                point(1.,k/segments)
                if k:buf.join(start+2*(k-1),1)

    def spruce(self):
        self.stem(.995,.99)
        r, art = self.r, self.art
        h = self.height
        whole = (32,36,35,33)[self.variation]
        first = (.148,.174,.136,.185)[self.variation]
        width = self.width*(1.021,.934,1.128,1.057)[self.variation]
        power = (.81,.96,.723,.662)[self.variation]
        # An asymmetric windward side and an old, sparser lower skirt.
        for k in range(whole):
            t = max(0.,(k+r.uniform(-.28,.28))/whole)
            top = k>=whole-4
            y = mix(first,.998,t)
            az = self.az+GOLDEN*k+r.uniform(-.31,.31)
            number = r.randint(5,9) if not top else r.randint(4,6)
            span = width * ((1.-t)**power)*r.uniform(.917,1.099)
            for i in range(number):
                a = az+tau*i/number+r.uniform(-.26,.26)
                out = radial(a)
                across = radial(a+pi/2)
                root = self.axis(y+r.uniform(-.009,.009))
                length = span*r.uniform(.783,1.193)*(1.+.119*sin(a-self.az+2*t))
                up = mix(-.174,.61,t**2.21)+r.uniform(-.14,.167)
                drape = r.uniform(.48,1.29)*(1.-.33*t)
                if self.variation==2:up-=.081
                tip = root + out*length + Y*min(.68,max(-1.,up*length))
                tip += across*length*r.uniform(-.125,.125)
                aim = unit(tip-root)
                cm = max(.058,min(1.,t))
                glow = .744+.219*t+art.uniform(-.065,.044)
                size = sqrt((tip-root).dot(tip-root))
                curl = (-Y*drape+across*r.uniform(-.188,.188))
                a = r.uniform(-.48,.48)
                side = unit(across + a*Y)
                # Same internodes and the same outer silhouette at both levels.
                if not self.near and (k%4==1 and k<whole-3):continue
                # A woody rachis carries a fan of narrower sprays. The older
                # branches droop and their youngest tips still turn upwards.
                spread = min(1.581,length*.541+.143)*(1. if self.near else 1.193)
                def rachis(u):
                    return mix(root,tip,u)+curl*(size*u*(1-u))
                if self.near and (length>2.077 or (length>1.521 and i%2==0)):
                    radius = .036*(1-t)+.011
                    n=max(4,round(size/.325))
                    us=[j/n for j in range(n+1)]
                    self.wood([rachis(u) for u in us],
                        [.0047+(radius-.0047)*(1.-u)**1.39 for u in us],4,.67)
                cell = art.randrange(4)
                self.spray(root,aim,side,size,spread,cell,.251,glow,
                           curl=curl,arch=art.uniform(-.17,.23),slope=.178,motion=.55)
                if self.near:
                    for part in range(3 if length>1.67 else 2):
                        sign = 1 if (part+i)%2 else -1
                        pos = .29+part*.208+art.uniform(-.123,.149)
                        bud = rachis(pos)
                        length2 = size*art.uniform(.273,.454)*(1.-.139*part)
                        aim2 = unit(aim*.634+across*(sign*art.uniform(.44,.82))
                                    +Y*art.uniform(-.89,-.061)+Y*cm*.32)
                        side2 = unit(across*.376-Y*(.72*sign))
                        if part==0 and length>2.42:
                            self.wood([bud,bud+aim2*(length2*.547)],[.018,.006],3,.673)
                        self.spray(bud,aim2,side2,length2,length2*.792,
                                   art.randrange(4),.214,glow*.953,arch=.062,slope=.16,motion=.57)
                    if length>1.42:
                        bud = rachis(.768)
                        aim2 = unit(out*1.14+Y*art.uniform(.062,1.139))
                        self.spray(bud,aim2,unit(across+Y*.23),length*.331,length*.247,
                                   art.randrange(4),.276,glow+.067,motion=.56)
                elif (k+i)%2==0:
                    self.spray(mix(root,tip,.11),aim,unit(across*.32-Y),size*.893,
                               spread*.733,cell,.216,glow*.948,slope=.19,motion=.47)
        # One central leader, shorter new shoots at its sides.
        for k in range(8):
            out = radial(self.az+k*GOLDEN)
            t = k/8
            aim = unit(out*(1.-.91*t)+Y*(1.13+1.9*t))
            self.spray(self.axis(.943+.053*t),aim,tilted(aim,self.az+k),
                       h*(.041-.017*t),h*(.025-.016*t),k%4,.21,.984,motion=.31)

    def scots_pine(self):
        r, art = self.r,self.art
        self.stem(.965,.741)
        h = self.height
        bottom = (.651,.486,.523,.602)[self.variation]
        # Irregular broken branches under the living crown, visible up close.
        if self.near:
            for j in range(23):
                t = art.uniform(.17,bottom)
                root = self.axis(t)
                out = radial(art.random()*tau)
                rad = self.radius*art.uniform(.083,.247)
                size = art.uniform(.19,.62)*(1.+1.68*t)
                stub=out+Y*art.uniform(-.144,.434)
                off=cross(out,Y)*art.uniform(-.167,.167)
                self.wood([root,root+(out-Y*.129)*size*.264,root+(stub*.68+off-Y*.129)*size,
                           root+(stub+off*.624)*size],[rad,rad*.659,rad*.41,rad*.098],4,.528)
        for k in range(24):
            t = k/24
            az = k*GOLDEN+r.uniform(-.33,.33)
            q = radial(self.az+az)
            y = mix(bottom,.944,t)
            root = self.axis(y)
            span = self.width*(.177+sin(.89*pi*t+.38)**.536)*r.uniform(.76,1.06)
            tip = root+q*span+Y*r.uniform(.016,.11)*h*(1.13-.62*t)
            # The descending, heavy older wood turns up towards several
            # sunlit tips. Keep the end knots and twigs on the same spline.
            lateral=cross(q,Y)
            bow=mix(root,tip,.534)-Y*span*r.uniform(.167,.44)
            bow+=lateral*span*(.073*sin(az*2.514)+.038*sin(t*16.36))
            rad=self.radius*(.326-.212*t)
            def pine_arc(u):
                sway=sin(pi*u)*sin(11.4*u+az)*.0215*span
                return curve(root,bow,tip,u)+(lateral+Y*.402)*sway
            if self.near or k%2==0:
                along=(0.,.157,.343,.509,.664,.823,1.) if self.near else (0.,.509,1.)
                self.wood([pine_arc(u)for u in along],
                          [rad*(1.021-.906*u)**.788 for u in along],5 if self.near else 3,.842)
            for j in range(4):
                bud=pine_arc(.352+j*.188+.021*cos(1.47*az+j))
                out = radial(az+self.az+r.uniform(.516,1.471)*(-1 if j%2 else 1))
                growth=unit(out+q*.315)
                p=bud+growth*span*r.uniform(.19,.412)+Y*r.uniform(.22,.75)
                bow2=mix(bud,p,.556)+q*.096-Y*(.123+.051*cos(j-az))
                arc=(0.,.34,.677,1.)
                if self.near:
                    self.wood([curve(bud,bow2,p,u)for u in arc],
                              [min(.034,rad*.562)*(.963-.714*u) for u in arc],4,.734)
                shoots = 6 if self.near else 2
                for m in range(shoots):
                    # A ragged fan threaded along the branch, with separate
                    # shoots reaching up to catch the light at the end.
                    a = (m+.619)/shoots
                    start=curve(bud,bow2,p,a)
                    growth=out*(.649+.371*a)+radial(az+GOLDEN*m)*.873
                    axis = unit(growth+Y*art.uniform(.127,1.206))
                    size = art.uniform(.684,1.316)*(1. if self.near else 1.527)
                    self.spray(start-axis*size*.059,axis,tilted(axis,art.uniform(-1.41,1.41)),size,size*.916,
                               art.randrange(4),.334,.741+.211*t,arch=.172,motion=.65)

    def broadleaf(self):
        r,art=self.r,self.art
        h=self.height
        birch=self.kind==0
        rowan=self.kind==5
        limbs=(27,0,0,24,22,18,16)[self.kind]
        lo=(.209,0.,0.,.143,.161,.212,.231)[self.kind]
        lo+=r.uniform(-.041,.051)
        end=(.928 if birch else .846)
        self.stem(end,.94 if birch else .803)
        # Crown eccentricity and lean are correlated within a single tree.
        extent=self.width*(.972,1.126,.95,.854)[self.variation]
        shift=r.uniform(.069,.333)
        shape=r.uniform(.51,.91)
        for k in range(limbs):
            t=(k+.54)/limbs
            y=mix(lo,end,t)
            az=self.az+k*GOLDEN+r.uniform(-.372,.371)
            out=radial(az)
            side=radial(az+pi*.5)
            wide=sin(pi*(.084+(.861*t**.783 if birch else .89*t)))**shape
            span=extent*wide*r.uniform(.814,1.067)*(1.+shift*cos(az-self.az))
            root=self.axis(y)
            rise=(.041 if birch else .123)+r.uniform(-.072,.106)
            tip=root+span*out+Y*h*rise*(1.-t*.584)
            bow=mix(root,tip,.493)+Y*span*(.33 if birch else r.uniform(-.233,.212))
            bow+=side*r.uniform(-.21,.21)*span
            knee=mix(root,bow,.483)-out*span*.158
            rad=self.radius*mix(.396,.137,t)
            shade=.779+.094*t
            if self.near:
                self.wood([root,knee,bow,tip],[rad,rad*.824,rad*.52,.007],5,shade)
            elif k%2==0:
                self.wood([root,tip],[rad*.895,.015],3,shade)
            sec=5 if not rowan else 4
            for m in range(sec):
                k1=m/(sec-1)
                u=mix(.24,.987,k1)
                p=mix(knee,bow,u/.47) if u<.47 else mix(bow,tip,(u-.47)/.53)
                side_sign=-1 if m%2 else 1
                a=r.uniform(.35,1.726 if m<sec-1 else .691)*side_sign
                v=radial(az+a)
                lead=span*r.uniform(.196,.483)*(.91-.33*k1)
                up=h*r.uniform(.011,.142)*(.756 if birch else 1.)
                q=p+v*lead*1.095+Y*up
                if self.near:
                    self.wood([p,q],[min(rad*.527,.0321),.006],3 if self.kind==0 else 4,.628)
                cluster=(.72+.57*min(1.,np.linalg.norm(q[[0,2]])/extent))
                tone=min(1.,(.576+.213*(m/sec)+.192*t)*cluster)
                # Terminal shoots branch from different positions along the
                # same piece of wood. The far tier follows their common span.
                drape=birch and m>=1
                size=(1.376,.0,.0,1.372,1.327,.996,.886)[self.kind]*r.uniform(.819,1.163)
                young=r.uniform(.75,1.26)
                n=(4 if drape else 6) if self.near else (1 if drape else 2)
                spread=.812 if birch else .907
                aim=unit(q-p)
                for j in range(n):
                    local=radial(az+GOLDEN*j+art.uniform(-.347,.347))
                    lower=art.uniform(-.96,.513)+.73*t-.281*k1
                    grow=unit(local*.916+v*.538+aim*.168+Y*lower)
                    if j==0:grow=unit(aim+v*.51+local*.219-Y*.34)
                    side2=tilted(grow,art.uniform(-1.06,1.06))
                    size2=size*art.uniform(.714,1.227)*spread*(1.047 if self.near else 1.724)
                    cell=art.randrange(2)
                    if birch:cell+=2
                    elif self.kind==4:cell=2
                    elif rowan:cell=3
                    root=mix(p,q,.996 if j==0 or not self.near else art.uniform(.321,.983))
                    inset=.007 if self.near else .206
                    self.spray(root-grow*size2*inset,grow,side2,size2,size2*.927,cell,.287,tone,
                               slope=.268,arch=.055)
                if drape:
                    n=3 if self.near else 1
                    for j in range(n):
                        hang=unit(v*art.uniform(.074,.529)-Y+side*art.uniform(-.303,.314))
                        size2=size*art.uniform(.986,1.685)*young
                        side2=tilted(hang,j*2.169+az+.74)
                        start=mix(p,q,.988-.18*j)
                        self.spray(start,hang,side2,size2,size2*(.497 if self.near else .984),
                                   art.randrange(2),.107,tone+.023,down=True,
                                   curl=v*.596+Y*.172 if self.near else None,motion=1.27)

    def willow(self):
        r,art=self.r,self.art
        self.stem(.543,.742)
        h=self.height
        # The central forks spread while still low. Each curved upper shoot
        # carries a family of pendants at intervals, not a single large fan.
        for j in range(14):
            az=self.az+j*GOLDEN+r.uniform(-.267,.267)
            out=radial(az)
            t=(j+.26)/14
            root=self.axis(.106+t*.371)
            span=self.width*r.uniform(.693,1.147)*(1.-.618*t)
            high=h*(.386+.583*t)+r.uniform(-.593,.359)
            bend=root+out*span*.44+Y*(high-root[1])*.694
            fork=mix(root,bend,.334)+radial(az+.956)*.395
            tip=root+out*span
            tip[1]=high
            rad=self.radius*mix(.45,.295,t)
            self.wood([root,fork,bend,tip] if self.near else [root,bend,tip],
                      [rad,rad*.833,rad*.436,.014] if self.near else [rad,rad*.416,.021],
                      5 if self.near else 3,.694)
            for k in range(7):
                a=az+(1 if k%2 else -1)*r.uniform(.388,1.783)
                axis=radial(a)
                start=mix(bend,tip,(k+.1)/7)
                height=r.uniform(.263,1.371)
                span2=r.uniform(.648,1.759)
                bud=start+axis*span2+Y*height
                back=mix(start,bud,.543)+Y*span2*.38
                if self.near:
                    self.wood([start,back,bud],[.039,.02,.006],3,.624)
                size=r.uniform(1.243,2.082)
                amount=7 if self.near else 2
                for i in range(amount):
                    u=1.-i/amount
                    p=mix(back,bud,u) if self.near else bud
                    fan=radial(a+1.93*i)
                    drop=unit(-Y+fan*art.uniform(.013,.433)+out*art.uniform(.097,.284))
                    width=size*art.uniform(.362,.532)*(1 if self.near else 1.641)
                    length=size*art.uniform(.954,1.426)*(1. if i%4 else 1.784)
                    length=min(length,p[1]-art.uniform(.26,.65))
                    side=tilted(drop,a+1.17*i)
                    curl=fan*.217+out*.314+Y*.518 if self.near else None
                    self.spray(p,drop,side,length,width,art.randrange(4),.137,.74+.193*t,
                               down=True,curl=curl,arch=.079,motion=1.267)
                # A shallow arch at the junction softens the transition
                # from sunlit upper leaves to the loose veils below.
                if self.near:
                    drop=unit(axis-Y*.683)
                    self.spray(back,drop,tilted(drop,.364),size*.927,size*.627,k%4,.21,
                               .799+.167*t,down=True,curl=Y*1.396,motion=.846)
                    side=radial(a+.815)
                    tip2=unit(side*.842-Y*.992)
                    self.spray(mix(start,back,.764),tip2,tilted(tip2,a),size*.891,size*.511,
                               (k+1)%4,.214,.783+.167*t,down=True,curl=Y*1.047,motion=.864)
            for k in range(4 if self.near else 2):
                aim=unit(out*.386+radial(az+2.42*k)-Y*1.382)
                self.spray(tip,aim,tilted(aim,az+k),2.3,1.287,k%4,.142,.961,down=True,
                           curl=Y*.968 if self.near else None,motion=1.19)

    def coppice(self):
        # Common hazel understory and a group of slimmer alder stems on wet
        # banks. New shoots emerge from a single stool, then turn upwards.
        shrub=self.kind==9
        r=self.r
        h=self.height
        n=8 if shrub else 3+self.variation%2
        for k in range(n):
            angle=self.az+k*GOLDEN+r.uniform(-.27,.27)
            strength=(.112 if k==0 else r.uniform(.48,1.12))
            width=self.width*strength*(.59 if shrub else .51)
            height=h*r.uniform(.747,.992)*(1.07-.286*strength)
            out=radial(angle)
            root=out*(.08 if shrub else .208)-Y*.14
            tip=out*width+height*Y+self.splay*.47
            bend=out*width*.464+Y*height*.294
            knee=out*width*.9+Y*height*.62+self.splay*.36
            rad=self.radius*r.uniform(.741,1.264)
            if self.near or not shrub:
                self.wood([root,bend,knee,tip],[rad,rad*.81,rad*.517,.008],
                          (5 if shrub else 7) if self.near else 3,.76,True)
            forks=(4 if shrub else 10)
            for i in range(forks):
                t=i/(forks-1)
                p=(mix(bend,knee,t/.483) if t<.483 else mix(knee,tip,(t-.483)/.517))
                k1=radial(angle+(-1 if i%2 else 1)*r.uniform(.52,1.817))
                length=self.width*r.uniform(.233,.616)*(.976-.554*t)
                end=p+length*k1+Y*height*r.uniform(.026,.132)
                if self.near:self.wood([p,end],[rad*.42,.009 if not shrub else .005],4,.714)
                size=r.uniform(.576,.877) if shrub else r.uniform(1.12,1.57)
                tone=(.522+.332*t+.07*strength)*r.uniform(.841,1.11)
                if not self.near and shrub and i==1:continue
                for j in range((5 if shrub else 7) if self.near else (2 if shrub else 3)):
                    aim=unit(k1*.47+radial(angle+GOLDEN*j)+Y*self.art.uniform(-.8,1.24))
                    side=tilted(aim,self.art.uniform(-1.39,1.49))
                    sz=size*self.art.uniform(.78,1.185)*(1 if self.near else 1.544)
                    cell=self.art.choice([0,1,1,2]) if shrub else self.art.randrange(2)
                    root=mix(p,end,self.art.uniform(.491,.997)) if self.near else end-aim*sz*.256
                    self.spray(root,aim,side,sz,sz*.943,cell,.344,tone,
                               slope=.214,arch=.154,motion=1.162,
                               curl=-Y*.368 if self.near and j%2==0 else None)

    def lilac(self):
        r,art=self.r,self.art
        h=self.height
        for k in range(9):
            az=self.az+GOLDEN*k+r.uniform(-.277,.277)
            out=radial(az)
            span=.736+.141*k/8
            radius=r.uniform(.216,.987)
            height=h*r.uniform(.76,.977)*(1.-.418*radius)
            root=out*.092-Y*.163
            bow=out*(radius*.476)+Y*(height*.37)
            tip=out*radius+Y*height
            if self.near:self.wood([root,bow,tip],[.031,.02,.005],4,.714)
            for j in range(4):
                t=(j+r.uniform(.167,.778))/4
                p=mix(root,bow,t/.37) if t<.37 else mix(bow,tip,(t-.37)/.63)
                aim=unit(out+radial(az+j*GOLDEN)*.827+Y*r.uniform(.41,1.27))
                length=span*r.uniform(.537,.91)
                bud=p+aim*length
                if self.near:self.wood([p,bud],[.017,.006],3,.62)
                for i in range(5 if self.near else 2):
                    axis=unit(aim*.692+radial(az+i*GOLDEN)+Y*art.uniform(-.473,1.274))
                    growth=unit(axis*.769+Y*.718)
                    bloom=i==0 or (j>0 and i==2)
                    side=tilted(growth if bloom else axis,art.uniform(-1.28,1.28))
                    size=art.uniform(.48,.723)*(1. if self.near else 1.461)
                    attach=mix(p,bud,.91 if bloom else art.uniform(.147,.954))
                    self.spray(attach,growth if bloom else axis,side,size,size*.891,3 if bloom else 7,
                               .173,.673+.217*t,grid=(4,2),motion=.591)

def bake():
    path=HERE/'data'/'canopy.bin'
    tmp=HERE/'build'/'canopy.tmp'
    tmp.parent.mkdir(exist_ok=True)
    with tmp.open('wb') as f:
        f.write(struct.pack('<4s2I',b'TRE2',len(HEIGHT),VARIANTS))
        for kind in range(len(HEIGHT)):
            sizes=[]
            for variant in range(VARIANTS):
                totals=[]
                for near in (True,False):
                    tree=Plant(kind,variant,near)
                    n=0
                    for surface in (tree.bark,tree.leaves):
                        f.write(surface.data())
                        n+=len(surface.index)//3
                    totals.append(n)
                    xyz=np.array(tree.leaves.pos)
                    s=np.amax(abs(xyz[:,0]))*2
                    sizes.append([s,np.amax(xyz[:,1])])
            ext=np.amax(sizes,axis=0)*[1.13,1.084]
            print(kind,totals,'frame',ext.round(2))
            f.write(struct.pack('<2f',*ext))
    tmp.replace(path)
    print(path.name,path.stat().st_size)

if __name__=='__main__':
    bake()
