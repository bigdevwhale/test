"""Build the rock dove meshes used by pigeon_rig.gd. Run python tools/pigeon_mesh.py.

Original model. Dimensions in millimetres. Closed and open wings share topology
but have separate rest shapes, normals and feather shafts. Skin weights bend
the neck, hock, foot and outer wing between the anatomical landmarks.
"""
import struct
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
from folk_lod import simplify

OUTPUT = Path(__file__).resolve().parents[1] / 'data' / 'pigeon.bin'
X, Y, Z = np.eye(3)
BODY, LID, IRIS, PUPIL, GLINT, BILL, MOUTH, CERE, LEG, TOE, CLAW, TAIL, WING, PRIMARY, SECONDARY, COVERT = range(16)


def vec(*args):
    return np.stack(np.broadcast_arrays(*args), -1)


def unit(x):
    return x / np.maximum(1.e-10, np.linalg.norm(x, axis=-1, keepdims=True))


def ramp(a, b, x):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def mix(a, b, x):
    return a+(b-a)*x


def grid(m, n):
    return np.meshgrid(np.linspace(0., 1., m+1), np.linspace(0., 1., n+1), indexing='ij')


def skin():
    """A continuous silhouette at the nape, the crop and the lower breast."""
    axes = [np.arange(a, b, 1.64, dtype=np.float32) for a, b in ((-53, 54), (25, 226), (-135, 113))]
    x, y, z = np.ix_(*axes)

    def oval(cy, cz, rx, ry, rz, tilt=0., cheek=.0):
        c, s = np.float32(np.cos(tilt)), np.float32(np.sin(tilt))
        u = (y-cy)*c-(z-cz)*s
        v = (y-cy)*s+(z-cz)*c
        w = rx*(1.-cheek*np.clip(u/ry,-1.,1.))
        return (np.sqrt((x/w)**2+(u/ry)**2+(v/rz)**2)-1.)*min(rx, ry, rz)

    def blend(a, b, d):
        k = (.5+.5*(a-b)/d).clip(.0, 1.)
        return mix(a, b, k)-k*(1.-k)*d

    volume = blend(oval(106., -18., 46., 51., 105., .297),
                   oval(122., 35., 43., 49., 54., .213), 21.)
    volume = blend(volume, oval(88., -77., 32., 26., 52., .294), 10.)
    volume = blend(volume, oval(122., 12., 39., 54., 63., .04), 9.)
    # Do not let a spherical joint show through the feathers as the bird pecks.
    u = (((y-141.)*54.+(z-39.)*30.)/(54.**2+30.**2)).clip(0.,1.)
    radius = 21.3+13.*(1.-u)**1.39
    tube = np.sqrt(x*x+(y-141.-u*54.)**2+((z-39.-u*30.)*.911)**2)-radius
    volume = blend(volume, tube, 15.)
    volume = blend(volume, oval(199., 73., 22.53, 22.7, 28., -.061, .082), 10.)
    volume = blend(volume, oval(191., 79., 20., 15., 22., .098), 5.)
    p, t, n, _ = marching_cubes(volume, 0., allow_degenerate=False)
    p = p.astype(float)*1.64+[a[0] for a in axes]
    n = -n.astype(float)
    y, z = p[:, 1], p[:, 2]
    region = (y-145.)*.841+(z-42.)*.495
    # Two-weight skinning along the neck centreline, retaining a rigid skull.
    ids = np.where(region<17., 0, 1)
    weights = np.where(ids<1, ramp(-19., 17., region), ramp(17., 44., region))
    return p, t, n, ids, weights


class Dove:
    def __init__(self, lod, base):
        self.lod = lod
        self.data = []
        self.tri = []
        self.start = 0
        p, t, n, ids, weights = base
        self.skin = cKDTree(p)
        self.normals = n
        importance = 1.+1.9*ramp(158., 193., p[:, 1])
        tris = simplify(p, np.arange(len(p)), t, (2690, 727, 224)[lod], importance)
        idx, inverse = np.unique(tris, return_inverse=True)
        self.append(p[idx], n[idx], inverse.reshape(-1,3), BODY, ids[idx], ids[idx]+1, weights[idx])

    def append(self, p, n, faces, slot, a, b=0, weight=.0, uv=None, rest=None, normal=None, variation=.5):
        shape = p.shape[:-1]
        marks = vec(slot, a, b, weight*255.)+np.zeros((*shape,4))
        uv = np.zeros((*shape,2)) if uv is None else uv
        normal = n if normal is None else normal
        alternate = vec(*np.moveaxis(normal*.5+.5, -1, 0), variation)
        rest = p if rest is None else rest
        arrays = (p*.001, unit(n), uv, marks, rest*.001, alternate*255.)
        payload = [x.reshape(-1,x.shape[-1]) for x in arrays]
        if not all(np.isfinite(v).all() for v in payload):
            raise ValueError(f'Bad rest frame {slot}')
        self.data.append(payload)
        self.tri.append(self.start+faces)
        self.start += len(payload[0])

    def patch(self, p, n, *args, **kwargs):
        m, k = p.shape[:2]
        i = np.arange(m*k).reshape(m,k)[:-1,:-1].ravel()
        t = np.vstack((vec(i,i+1,i+k),vec(i+1,i+1+k,i+k)))
        self.append(p, unit(n), t, *args, **kwargs)

    def tube(self, centres, widths, depth, width_axis, count, slot, bone):
        path = np.asarray(centres)
        forward = unit(np.gradient(path, axis=0))
        v = unit(np.cross(forward, width_axis))
        u = unit(np.cross(v,forward))
        angle = np.linspace(0.,np.pi*2,count+1)[None,:,None]
        s = np.sin(angle)*u[:,None,:]
        c = np.cos(angle)*v[:,None,:]
        w, d = (np.array(r)[:,None,None] for r in (widths,depth))
        p = path[:,None,:]+s*w+c*d
        norm = unit(s/w+c/d)
        # Tilt the normals at each tapered end, e.g. the horn tip.
        tangent = np.gradient(p,axis=0)
        norm = unit(norm-unit(tangent)*(norm*unit(tangent)).sum(-1,keepdims=True))
        self.patch(p,norm,slot,bone,uv=vec(*grid(len(path)-1,count)))

    def bead(self, centre, radii, slot, bone, width=X, height=Y, depth=Z, count=12, rings=6):
        u, v = grid(rings,count)
        a = np.pi*(u-.5)*.995
        b = np.pi*2*v
        p = vec(np.cos(a)*np.sin(b),np.sin(a),np.cos(a)*np.cos(b))
        rotation = np.array([width,height,depth])
        self.patch(centre+(p*radii)@rotation, (p/radii)@rotation,slot,bone,uv=vec(u,v))

    def face(self):
        lod = self.lod
        levels = (12,8,4)[lod]
        # Two mandibles share the dark parting line, with a recurved ridge.
        self.tube([(0.,192.,92.),(0.,192.5,102.),(0.,192.8,107.),
                   (0.,191.9,114.),(0.,189.6,119.),(0.,186.8,122.),(0.,184.9,122.4)],
                  [8.,7.53,6.1,4.35,2.7,1.12,.17],[6.,5.46,4.65,3.8,2.64,1.16,.22],X,levels,BILL,2)
        if lod<2:
            self.tube([(0,187.,92.),(0,186.,105.),(0,186.2,113.),(0,185.6,119.),(0,185.25,121.1)],
                      [7.6,6.47,4.6,2.8,.22],[4.12,2.6,1.89,1.05,.17],X,levels,BILL,3)
            self.tube([(0,188.6,93.),(0,188.42,104.),(0,188.3,112.),(0,187.31,118.),(0,185.9,121.)],
                      [7.7,6.54,4.88,2.93,.34],[1.5,1.06,.754,.6,.28],X,levels,MOUTH,2)
        for side in (-1.,1.):
            a = np.array([side*.959,.143,.249])
            b = unit(np.cross(Y,a))
            c = unit(np.cross(a,b))
            o = np.array([21.68*side,202.7,81.97])
            # The iris and pupil form one convex cornea. Radial UVs keep
            # the iris striations centred on the pupil from either side.
            count = (24,12,6)[lod]
            for slot, profile in [(LID,[(5.52,-.72),(5.4,.07),(4.87,.93),(4.4,.81),(4.12,.68)]),
                                  (IRIS,[(4.33,.68),(3.8,1.22),(2.3,1.79),(.03,1.95)])]:
                if lod==2 and slot==LID:continue
                if lod==2:profile=[(4.7,.45),(2.45,1.23),(.02,1.68)]
                if lod==1:profile=[profile[0],profile[len(profile)//2],profile[-1]]
                angle = np.linspace(0,2*np.pi,count+1)[None,:,None]
                ri = np.asarray(profile)[:,0,None,None]
                off = np.asarray(profile)[:,1,None,None]
                ring = b*np.sin(angle)+c*np.cos(angle)
                norm = (a+ring*np.linspace(.84,.07,len(ri))[:,None,None]) if slot==IRIS else (
                    a+ring*np.linspace(1.7,-1.,len(ri))[:,None,None])
                self.patch(o+ri*ring+off*a,norm,slot,2,
                           uv=vec((ri*np.sin(angle))[...,0]/4.33,(ri*np.cos(angle))[...,0]/4.33))
            if lod==0:
                self.bead(o+a*1.89+c*1.31+Z*.78,(.61,.64,.18),GLINT,2,b,c,a,8,4)
            self.bead(np.array([3.11*side,196.7,102.7]),(3.42,3.34,6.13),CERE,2,count=(14,8,5)[lod],rings=(7,5,3)[lod])
            if lod==0:
                self.bead(np.array([5.67*side,196.52,105.57]),(.37,.84,2.37),MOUTH,2,count=9,rings=4)

    def feet(self, sign, bone):
        lod = self.lod
        hip = np.array([16.*sign,83.,3.])
        hock = np.array([19.*sign,43.,-21.])
        ankle = np.array([20.*sign,6.,3.])
        count = (10,6,4)[lod]
        # Feather trousers finish above a short, scaled pink hock.
        self.tube([hip, mix(hip,hock,.53),mix(hip,hock,.88), hock],
                  [14.,13.,8.,3.95],[16.4,14.,8.26,4.],X,count,BODY,bone)
        self.tube([hock+Y*1.1,mix(hock,ankle,.18),mix(hock,ankle,.78),
                   mix(hock,ankle,.94),ankle-Y],
                  [3.67,2.87,2.62,3.06,2.83],[3.58,2.85,2.57,3.11,2.79],
                  X,count,LEG,bone+1)
        if lod==0:
            self.bead(hock,(4.41,4.95,4.16),LEG,bone+1,count=10,rings=6)
        if lod<2:
            self.bead(ankle-Y,(3.91,3.85,4.46),TOE,bone+2,count=count,rings=5)
        for k, (end, width) in enumerate([((.5,29.),1.84),((-14.,18.),1.58),
                                           ((19.,15.),1.6),((1.,-13.),1.83)]):
            if k>0 and lod==2:continue
            direction = sign*end[0]*X+end[1]*Z
            shaft = lambda t, h: ankle+direction*t+(h-6.)*Y
            if lod==0:
                seg = [ankle-Y,shaft(.22,2.2),shaft(.36,2.73),shaft(.58,2.1),
                       shaft(.78,2.46),shaft(.9,2.04),shaft(1.,2.2)]
                thick = width*np.array([1.37,1.08,1.19,1.,1.06,.81,.82])
                self.tube([seg[-1],shaft(1.11,2.5),shaft(1.18,.5)],
                          [1.32,.81,.16],[1.3,.83,.14],Y,6,CLAW,bone+2)
            else:
                seg = [ankle-Y,shaft(.23,2.2),shaft(1.1,2.1)]
                thick = np.array([2.35,1.9,1.4])
            self.tube(seg,thick,thick,Y,(7,4,3)[lod],TOE,bone+2)

    def tail(self):
        lod = self.lod
        count = (12,8,4)[lod]
        for j,k in enumerate(np.linspace(-1,1,count)):
            s, q = grid((10,4,2)[lod], (6,2,1)[lod])
            t = q*2.-1.
            z = -72.-(130.-11.*k*k)*s
            width = (9.,12.,16.)[lod]*(.66+.43*np.sin(np.pi*s*.832))
            width *= 1.-.24*ramp(.86,1.,s)
            x = k*(14.+18.*s)+t*width
            y = 93.-s*39.+4.*np.sin(s*np.pi)-3.36*(x/(16.+19.*s))**2-.558*t*t
            z += (2.18*t*t+.92*t**4)*ramp(.82,1.,s)
            p = vec(x,y,z)
            norm = vec(x*.008+t*.128,1.,-.317)
            self.patch(p,norm,TAIL,4,uv=vec(s,t),variation=.5+k*.46)

        # A continuous layer of shorter under-tail coverts fills the spaces
        # between the overlapping vanes in profile and during braking.
        s,v = grid((7,4,3)[lod],(14,8,4)[lod])
        k = v*2.-1.
        x = k*(16.+17.*s)
        z = -72.-(125.-9.86*k*k)*s
        y = 91.8-39.*s+3.46*np.sin(s*np.pi)-3.36*k*k
        self.patch(vec(x,y,z),vec(-k*.18,-1.,.303),TAIL,4,uv=vec(.966*s,k),variation=.5+k*.46)

    # Homologous skin coordinates. The scapulars wrap around the back at
    # rest, then unfold across the arm to form a shallow cambered airfoil.
    shoulder = PchipInterpolator([0.,.17,.42,.68,.85,1.],[
        [41.,35.,146.,97.,23.,32.,15.6],
        [22.,13.,159.,85.,17.,39.,18.5],
        [-13.,-14.,158.,77.,16.,40.,20.],
        [-50.,-42.,150.,75.,13.,38.,18.3],
        [-77.,-65.,134.,75.,10.,32.,15.1],
        [-102.,-95.,118.,77.,8.,26.,13.]])
    elbow = PchipInterpolator([0.,.18,.40,.65,.82,1.],[
        [28.,34.,-75.,141.], [53.,48.,-64.,144.],
        [86.,43.,-48.,151.], [128.,50.,-31.,148.],
        [151.,58.,-16.,144.], [180.,53.,19.,143.]])

    def wing_surface(self, u, v, side, lift=0.):
        za, zb, ya, yb, xa, xb, bulge = np.moveaxis(self.shoulder(u),-1,0)
        z = mix(za,zb,v)
        x = mix(xa,xb,v)+bulge*np.sin(np.pi*v)**.717
        y = mix(ya,yb,v)-2.*v*v
        slope = (v-.54)*2.97
        normal = unit(vec(side,-slope, .47-u*.86))
        p = vec(x*side,y,z)+normal*np.asarray(lift)[...,None]
        span, fa, fb, h = np.moveaxis(self.elbow(u),-1,0)
        z = mix(fa,fb,v)
        y = h+13.*np.sin(np.pi*v)**.66-4.*v
        open_norm = unit(vec((u-.39)*.3*side,1.,(.48-v)*1.1))
        opened = vec((span-8.*v)*side,y,z)+open_norm*np.asarray(lift)[...,None]
        return p, normal, opened, open_norm

    def wing_patch(self, p, n, opened, normal, side, slot, uv, variation):
        bone = 11 if side<0. else 13
        flex = ramp(91.,178.,np.abs(opened[...,0]))
        # In a folded wing the short scapulars and the longer coverts
        # describe one rounded envelope around the body. Align the roots
        # to its gradient so disconnected vanes cast no false hard edge.
        x,y,z = np.moveaxis(p,-1,0)
        rear = ramp(50.,136.,-z)
        h = y-110.-.281*(z+12.)
        u = h*(1.+rear*1.17)
        shape = unit(vec(x,u,.238*(z+12.)-.281*u))
        gradient = np.where(np.sum(n*shape,axis=-1,keepdims=True)<0.,-shape,shape)
        n = unit(mix(n,gradient,(.87-.442*rear)[...,None]))
        # Blend toward the local mantle normal within one feather of the
        # body surface. This only influences the closed wing bind shape.
        d, indices = self.skin.query(p,k=8)
        mantle = unit(np.sum(self.normals[indices]/(.43+d[...,None]),axis=-2))
        mantle = np.where(np.sum(n*mantle,axis=-1,keepdims=True)<0.,-mantle,mantle)
        strength = 1.-ramp(.3,11.,d[...,0])
        n = unit(mix(n,mantle,strength[...,None]))
        self.patch(p,n,slot,bone,bone+1,flex,uv,opened,normal,variation)

    def wing(self, side):
        lod = self.lod
        u,v = grid((18,10,5)[lod],(14,7,4)[lod])
        self.wing_patch(*self.wing_surface(u,v,side),side,WING,vec(u,v),.52)
        # A rounded leading edge is visible on the front of a banking bird.
        # The return skin tapers into the vanes on the trailing side.
        t,m = grid((13,7,4)[lod],(6,4,2)[lod])
        p,n,o,on = self.wing_surface(t,m,side)
        volume = np.sin(m*np.pi)*np.sin(.14+t*2.85)
        o[...,1] -= 18.7*volume
        p[...,0] -= 9.*side*volume
        self.wing_patch(p,-n,o,-on,side,WING,vec(t,m),.34)
        # Smooth secondary layer under the hand feathers. The folded edge
        # curls around the rump and closes the contour behind the bars.
        s,v = grid((12,8,4)[lod],(10,6,3)[lod])
        y = mix(124.-46.*v,78.-14.*v,s)
        z = -57.-s*(113.-26.*v*v)
        x = 14.-6.*s+(21.*v+17.*np.sin(v*np.pi))*(1.-.34*s)
        p = vec(x*side,y,z)
        n = unit(vec(side,1.-1.74*v,-.23))
        a = vec(146.-75.*v,144.+3.*v, 35.-61.*v)
        b = vec(284.-154.*v**1.4,124.+10.*v, 23.-137.*v)
        o = a+(b-a)*s[...,None]
        o[...,0] *= side
        self.wing_patch(p,n,o,unit(vec(s*.092,1.,-.14)),side,PRIMARY,vec(s,v),.53)
        for j in range((10,8,4)[lod]):
            k = j/((10,8,4)[lod]-1.)
            self.plume(k,side,True,j)
        for j in range((11,7,3)[lod]):
            k = j/((11,7,3)[lod]-1.)
            self.plume(k,side,False,j)
        # Scalloped overlapping coverts with individual rounded trailing tips.
        if lod==2:return
        for line in range(3 if lod==0 else 1):
            count = [11,10,8][line] if lod==0 else 8
            for j in range(count):
                at = j/(count-1)
                s,v = grid(5 if lod==0 else 3, 4 if lod==0 else 2)
                q = v*2.-1.
                width = .661/count*(1.-.093*ramp(.78,1.,s))
                k = (.076+at*.824)+width*q+.056*(s-.5)
                r = np.clip(.573-.184*line+s*.396-.054*at-(.026*q*q+.013*q**4)*s**2,.004,.994)
                lift = .764+.643*line+1.57*s-.492*q*q
                value = ((j*31+line*55+45)%83)/83.
                self.wing_patch(*self.wing_surface(k,r,side,lift),
                                side,COVERT,vec(s,q),value)

    def plume(self,k,side,primary,j):
        lod = self.lod
        s,q = grid((10,5,3)[lod],(6,2,1)[lod])
        t = q*2.-1.
        s = 1.-(1.-s)**1.33
        thick = np.sin(s*np.pi)
        tip = 1.-.091*ramp(.78,1.,s)
        widen = (.76+.41*np.sin(s*np.pi*.8))*tip
        value = ((j*33+7)%71)/71.
        if primary:
            # At rest the pointed hand feathers stack over the tail. The
            # longest tips project just past the closed secondary feathers.
            root = np.array([35.+3.*k,107.-27.*k,-58.+8.*k])
            end = np.array([13.+19.*k,76.-12.*k,-178.+41.*k*k-7.*np.sin(k*np.pi)])
            a = np.array([172.-54.*k,146.,40.-46.*k])
            b = np.array([312.-144.*k**1.74,126.+9.*k,43.-174.*k**1.23])
            width = (23.,28.,56.)[lod]
            z_curve = -9.
            bow = 5.2
        else:
            root = np.array([27.+15.*k,111.-12.*k,19.-62.*k])
            end = np.array([41.-13.*k,76.-7.*k,-40.-91.*k])
            a = np.array([27.+88.*k,140.,-38.+41.*k])
            b = np.array([37.+126.*k,143.-8.*k,-96.-34.*k-7.*np.sin(k*np.pi)])
            width = (11.4,18.,38.)[lod]
            z_curve = -3.
            bow = 7.3
        rounded = (.052*t**2+.023*t**6)*ramp(.68,1.,s)
        p = root+(end-root)*(s-.58*rounded)[...,None]
        p[...,0] += bow*thick+.29*k
        p[...,1] += 4.*thick-.72*s
        p[...,0] *= side
        across = np.array([side*.23,-1.,-.18]) if primary else np.array([-.31*side,-.58,-.91])
        p += (widen*t*(6.35 if primary else 10.)*(1.+.27*lod))[...,None]*across
        p[...,0] -= (.63*t*t+.81*s)*side
        n = unit(vec(side,(.39 if primary else -.44)-.16*t,-.26))
        opened = a+(b-a)*(s-rounded)[...,None]
        lateral = unit(np.cross(unit(b-a),Y))
        opened += (t*width*widen)[...,None]*lateral
        opened[...,1] += 6.*thick-1.11*t*t-.76*k
        opened[...,0] *= side
        opened[...,2] += z_curve*thick
        normal = unit(vec(.043*side+t*.08,1.,-.071+.28*(s-.5)))
        self.wing_patch(p,n,opened,normal,side,PRIMARY if primary else SECONDARY,vec(s,t),value)

    def write(self, f):
        self.face()
        for side, bone in ((-1.,5),(1.,8)):
            self.feet(side,bone)
            self.wing(side)
        self.tail()
        arrays = [np.concatenate(a) for a in zip(*self.data)]
        faces = np.vstack(self.tri)
        n = len(arrays[0])
        # Clockwise front faces in Godot. Mirroring the wing flips its
        # winding. The positions supplied by marching cubes also need to be
        # reconciled with the smooth outward normals before export.
        v, normal = arrays[:2]
        x, y, z = np.swapaxes(v[faces],0,1)
        reverse = np.sum(np.cross(y-x,z-x)*normal[faces].sum(axis=1),axis=1) > 0.
        faces[reverse] = faces[reverse,::-1]
        assert faces.min()==0 and faces.max()==n-1
        assert np.min(arrays[3])>=0 and np.max(arrays[3])<=255.01
        f.write(struct.pack('<II',n,faces.size))
        for a, kind in zip(arrays,['<f4','<f4','<f4','u1','<f4','u1']):
            if kind=='u1':a = np.rint(a).clip(0,255)
            f.write(np.ascontiguousarray(a,dtype=kind).tobytes())
        f.write(faces.astype('<i4').tobytes())
        print('Pigeon',self.lod,n,'vertices',len(faces),'triangles')


if __name__ == '__main__':
    base = skin()
    target = OUTPUT.with_suffix('.tmp')
    with target.open('wb') as out:
        out.write(b'PIG1')
        for detail in range(3):
            Dove(detail,base).write(out)
    target.replace(OUTPUT)
    print(OUTPUT,OUTPUT.stat().st_size)

