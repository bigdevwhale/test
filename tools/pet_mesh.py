"""Build the town's companion animals from anatomical sections.

Usage: python tools/pet_mesh.py
No external models or images. Coordinates are in units of shoulder height.
The file contains the bind positions for pet_rig.gd followed by three
indexed meshes per build, all sharing a skeleton and a coat-mask layout.
"""
from pathlib import Path
import struct
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.sparse import csr_matrix
from skimage.measure import marching_cubes
from folk_lod import simplify

OUTPUT = Path(__file__).resolve().parents[1] / 'data' / 'pets.bin'
# Shoulder unit (metres), lower leg, torso height, length and girth.
SHAPES = [
    ('retriever', .559, .918, 1.00, 1.04, 1.04),
    ('shepherd', .621, .958, .972, 1.007, .979),
    ('corgi', .422, .55, .87, 1.01, 1.04),
    ('beagle', .397, .88, 1.02, 1.03, 1.00),
    ('shorthair', .259, .98, .94, 1.08, .93),
    ('fluffy', .274, .89, 1.00, 1.04, 1.02),
]
X, Y, Z = np.eye(3)
FUR, EAR, FOLD, INSIDE, NOSE, MOUTH, IRIS, PUPIL, GLINT, RIM, CLAW, COLLAR, METAL, TONGUE, HAIR, JAW, TAIL = range(17)
BONES = 32


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1.e-9)


def ramp(a, b, x):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def mix(a, b, x):
    return a+(b-a)*x


def weigh(n, a, b=None, x=0.):
    w = np.zeros((n, BONES), np.float32)
    w[:, a] = 1.
    if b is not None:
        w[:, a] -= x
        w[:, b] = x
    return w


class Field:
    """Smooth union of signed distances, including matching bone weights."""
    def __init__(self, p, paint=False):
        self.p = p
        self.d = np.full(len(p[0]), 8., np.float32)
        self.w = np.zeros((len(p[0]), BONES), np.float32) if paint else None

    def append(self, value, bone, soft):
        v = (0.5+(self.d-value)*(.5/soft)).clip(0., 1.)
        self.d = self.d+(value-self.d)*v-soft*v*(1.-v)
        if self.w is not None:
            self.w *= (1.-v[:, None])
            if isinstance(bone, tuple):
                a, b, mix_ = bone
                self.w[:, a] += (1.-mix_)*v
                self.w[:, b] += mix_*v
            else:
                self.w[:, bone] += v

    def oval(self, bone, centre, radii, soft=.04, rot=.0):
        x, y, z = (p-np.float32(c) for p, c in zip(self.p, centre))
        if rot:
            c, s = np.float32(np.cos(rot)), np.float32(np.sin(rot))
            y, z = c*y-s*z, s*y+c*z
        norm = (x/radii[0])**2+(y/radii[1])**2+(z/radii[2])**2
        self.append((np.sqrt(norm)-1.)*min(radii), bone, soft)

    def wedge(self, bone, start, end, r0, r1, soft=.04, width=1., swell=0.):
        x, y, z = (p-np.float32(c) for p, c in zip(self.p, start))
        a, b, c = np.asarray(end, np.float32)-np.asarray(start, np.float32)
        t = ((a*x+b*y+c*z)/(a*a+b*b+c*c)).clip(0., 1.)
        d = np.sqrt(((x-t*a)/width)**2+(y-t*b)**2+(z-t*c)**2)
        r = mix(r0, r1, t)+swell*t*(1.-t)*4.
        self.append(d-r, bone, soft)


class Animal:
    def __init__(self, spec):
        self.name, self.unit, self.leg, self.rise, self.span, self.width = spec
        self.cat = self.name in ('shorthair', 'fluffy')
        self.long = self.name in ('fluffy', 'shepherd', 'corgi')
        self.drop = self.name in ('beagle', 'retriever')
        self.thick = self.name == 'fluffy'
        self.anchors = np.zeros((BONES, 3))
        self.anchors[0] = [0., .807, -.421]
        self.anchors[1] = [0., .774, .355]
        self.anchors[2] = [0., .814, .434]  # throat
        self.anchors[3] = [0., 1.064 if self.cat else 1.099, .654]
        self.skull = np.array([0., 1.085 if self.cat else 1.133, .728])
        self.anchors[4] = self.skull+[-.108, .081, -.051]
        self.anchors[5] = self.skull+[.108, .081, -.051]
        self.anchors[6] = self.skull+[.0, -.081, .045]
        self.anchors[31] = [0., .982, .578]   # collar
        self.muzzle = dict(corgi=.952, shepherd=1.049, beagle=.975, retriever=1.017).get(self.name, .907)
        self.details = []
        self.eye_x, self.eye_z, self.eye_rx, self.eye_ry, self.slope = (
            (.088, .886, .0418, .0339, .438) if self.cat else (.092, .876, .0299, .0217, .621))
        for i, side in enumerate((-1, 1)):
            k = 7+4*i
            self.anchors[k:k+4] = [[side*.131, .77, .401], [side*.132, .43, .309],
                                   [side*.123, .148, .393], [side*.123, .057, .408]]
            self.anchors[k+8:k+12] = [[side*.131, .804, -.436], [side*.132, .531, -.279],
                                       [side*.123, .265, -.552], [side*.123, .057, -.526]]
        span = {'corgi': .559, 'shepherd': .829, 'beagle': .714, 'retriever': .807}.get(self.name, 1.149)
        self.anchors[23:31] = [(0., .848, -.593-span*k/8.) for k in range(8)]
        self.tail_length = span

    def scale(self, points):
        p = points.copy()
        p[:, 0] *= self.width
        y = p[:, 1]
        p[:, 1] = y*self.leg+np.maximum(0., y-.48)*(self.rise-self.leg)
        p[:, 2] *= self.span
        return p

    def field(self, f):
        cat = self.cat
        bulk = 1.11 if self.thick else .94 if cat else 1.
        thick = 1.10 if self.long else 1.
        # Tucked belly, barrel, breast and haunches.
        blend = (0, 1, ramp(-.43, .32, f.p[2]) if f.w is not None else .5)
        f.oval(blend, (.0, .731, .215), (.181*bulk, .241*bulk, .38), .073, .098)
        f.oval(blend, (.0, .774, -.039), (.155*bulk, .196*bulk, .405), .083, -.074)
        f.oval(blend, (.0, .792, -.363), (.163*bulk, .187*bulk, .257), .061, .031)
        f.oval(1, (.0, .704, .418), (.125*thick, .186, .154), .071, -.354)
        f.oval(0, (.0, .764, -.483), (.167*bulk, .199, .168), .053)
        f.wedge(2, self.anchors[2], self.anchors[3], .197*thick, .123*thick, .071, width=.86)
        f.oval(2, (0., .857, .508), (.131*thick, .205, .142*thick), .093, -.145)
        # Zygomatic arch and jaw taper forward, the eye sits just below the brow.
        head = self.skull
        f.oval(3, head, (.198 if cat else .158, .175 if cat else .167, .171), .052, -.108)
        f.oval(3, head+[0., -.061, .013], (.175 if cat else .149, .111, .126), .041)
        for side in (-1, 1):
            f.oval(3, head+[side*(.142 if cat else .102), -.034, .032],
                   (.071*thick, .098, .103), .038)
            f.oval(3, head+[side*(.084 if cat else .076), .052, .114],
                   (.064, .041, .051), .031)
        if cat:
            f.oval(3, head+[0., -.01, .127], (.092, .081, .063), .037)
            for s in (-1, 1):
                f.oval(3, head+[s*.048, -.063, .138], (.064, .052, .063), .026)
            f.oval(6, head+[0., -.107, .112], (.071, .044, .066), .026)
        else:
            width = .91 if self.name == 'shepherd' else 1.
            f.wedge(3, head+[0., -.047, .079], [0., head[1]-.065, self.muzzle-.024],
                    .078, .060*width, .048, width=1.10)
            for s in (-1, 1):
                f.oval(3, [s*.042*width, head[1]-.093, self.muzzle-.052],
                       (.046*width, .049, .096), .027)
        # Recessed orbital socket. Keep the medial corner of a dog's eye
        # on the brow even when its long muzzle passes below it.
        x, y, z = f.p
        dx = np.abs(x)-self.eye_x
        u = dx/self.eye_rx
        v = (y-(head[1]+.014)-.004*u)/self.eye_ry
        edge = np.sqrt(u*u+v*v)
        phi = z-self.eye_z+self.slope*dx
        orbital = ramp(1.864, .91, edge)*ramp(.722, .806, z)
        f.d = mix(f.d, phi, orbital)
        for side, sign in enumerate((-1., 1.)):
            # Bent elbow and stifle face in opposite directions.
            a = 7+4*side
            A, B, C, D = self.anchors[a:a+4]
            f.oval(a, A+[0., .025, -.041], (.082*bulk, .164, .119), .069, .301)
            f.wedge(a, A, B, .091*bulk, .062, .067, .855, .013)
            f.wedge(a+1, B, C, .059, .039, .035, .934, -.002)
            f.wedge(a+2, C, D, .041, .045, .024, .936)
            a += 8
            A, B, C, D = self.anchors[a:a+4]
            f.oval(a, A-[0., .076, .008], (.091*bulk, .172, .156), .046, .17)
            f.wedge(a, A, B, .123*bulk, .076, .049, .73, .004)
            f.oval(a, (sign*.123, .638, -.467), (.081, .147, .126), .051, .153)
            f.wedge(a+1, B, C, .086, .044, .052, .857, .005)
            f.wedge(a+2, C, D, .042, .04, .024, .94, -.003)
            for foot in (a-5, a+3):
                d = self.anchors[foot]
                f.oval(foot, d+[0., -.005, .029], (.053, .049, .067), .019, -.14)
                for toe in range(4):
                    i = toe-1.5
                    f.oval(foot, d+[i*.025, -.024, .077-.012*i*i], (.019, .032, .034), .006)

    def body(self):
        # Field inside the animal is negative. Marching cubes is only used
        # on the torso and legs, preserving the narrow eye rims and whiskers.
        step = .014
        axes = [np.arange(-.323, .325, step, dtype='f'), np.arange(-.067, 1.38, step, dtype='f'),
                np.arange(-.747, 1.154, step, dtype='f')]
        shape = tuple(len(a) for a in axes)
        field = Field([a.ravel() for a in np.meshgrid(*axes, indexing='ij')])
        self.field(field)
        v, tri, normal, _ = marching_cubes(field.d.reshape(shape), 0., allow_degenerate=False)
        v = v.astype(float)*step+[a[0] for a in axes]
        norm = -normal.astype(float)
        # Preserve the shape of the soles and the nose during simplification.
        v[:, 1] = np.maximum(.001, v[:, 1])
        q = Field(v.T, True)
        self.field(q)
        # Weights diffuse over geodesic neighbours, so a moving shoulder
        # carries the skin on the rib cage without catching the other leg.
        e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
        mat = csr_matrix((np.ones(len(e), dtype='f'), e.T), shape=(len(v), len(v)))
        mat = (mat + mat.T).tocsr()
        norm_sum = np.asarray(mat.sum(1)).reshape(-1, 1)
        w = q.w
        hold = (.004+.09*ramp(.478, .212, v[:, 1]))[:, None].astype('f')
        for _ in range(65):
            w = ((mat @ w)/norm_sum)*(1.-hold)+q.w*hold
        # Broad transition over the scapula and haunch. Retain the joint
        # definition below the elbow and along the short pastern.
        transfer = ramp(.41, .787, v[:, 1])
        for torso, bone in [(1, 7), (1, 11), (0, 15), (0, 19)]:
            carry = w[:, bone]*transfer*.854
            w[:, torso] += carry
            w[:, bone] -= carry
        self.skin = v, tri, norm, w
        assert np.isfinite(v).all() and np.min(q.w.sum(1)) > .999

    def coat(self, p, normal):
        ax, y, z = p.T
        x = np.abs(ax)
        h = self.skull[1]
        o = self.skull[2]
        brim = .72+.031*np.sin(z*12.)-.012*np.sin(ax*34.+z*8.)
        edge = ramp(-.027, .035, y-brim)*ramp(.543, .353, z)
        light = np.maximum.reduce([
            ramp(.208, .083, y-.023*np.cos(z*17.+ax*7.)),
            ramp(.562, .446, y)*ramp(.328, .093, x)*ramp(.25, .48, y),
            ramp(.145, .043, x)*ramp(.206, .524, z)*ramp(.476, .715, y)*ramp(1.025, .852, y)])
        mask = ramp(h-.283, h-.057, y)*ramp(.472, .619, z)
        # Tear line, small pale brows and muzzle.
        bridge = ramp(.060, .023, x+.012*np.sin(y*17.))*ramp(o+.01, o+.127, z)
        dark = ramp(h-.01, h+.166, y)*ramp(.49, .653, z)
        earline = ramp(.058, .139, x)*ramp(.62, .70, z)*ramp(h-.12, h+.022, y)
        light = np.maximum(light, mask*ramp(h-.026, h-.102, y)*ramp(o, o+.112, z))
        if self.name == 'shepherd':
            edge = np.maximum(edge, ramp(o+.062, self.muzzle-.048, z))
            light *= .634
        else:
            light = np.maximum(light, bridge*.97)
        eye_dist = ((x-(.089 if self.cat else .083))/.056)**2 + ((y-h-.016)/.048)**2 + ((z-o-.136)/.09)**2
        socket = ramp(1.8, .26, eye_dist)
        shade = np.maximum.reduce([edge, dark*.847, earline*.70, socket*.83])*(1.-light*.85)
        if self.cat:
            light = np.maximum(light, ramp(.20, .09, y)*ramp(.3, .65, z))
        # Underfur and the inside face of each leg are shaded.
        inward = ramp(.137, .063, x)*ramp(.671, .465, y)*ramp(.0, -.7, normal[:, 0]*np.sign(ax))
        ao = .944+.056*normal[:, 1]-.286*inward-.359*socket
        ao -= .29*ramp(.043, .0, y)
        return np.stack([np.full(len(y), FUR), shade, light, ao], 1)

    def emit(self, p, norm, t, bone, data):
        p = np.asarray(p, float).reshape(-1, 3)
        t = np.asarray(t, int).reshape(-1, 3)
        if isinstance(bone, int):
            bone = weigh(len(p), bone)
        if isinstance(data, int):
            data = [data, .0, .0, 1.]
        if np.ndim(data) == 1:
            data = np.tile(data, (len(p), 1))
        n = unit(np.asarray(norm, float).reshape(-1, 3))
        self.details.append((p, n, t, bone, np.asarray(data, float)))

    def rings(self, vertices, normal, weights, data):
        n = vertices.shape[1]
        a = np.arange((len(vertices)-1)*n)
        b = a//n*n+(a+1) % n
        triangles = np.vstack([np.column_stack([a, b, b+n]), np.column_stack([a, b+n, a+n])])
        self.emit(vertices, normal, triangles, weights, data)

    def oval(self, centre, radius, bone, data, yaw=0., resolution=None, triangular=False):
        if resolution is None:
            resolution = self.circle
        u = np.linspace(.001, np.pi-.001, resolution//2+2)[:, None]
        w = np.linspace(.0, 2.*np.pi, resolution, endpoint=False)[None, :]
        a = np.cos(yaw)*X-np.sin(yaw)*Z
        b = np.sin(yaw)*X+np.cos(yaw)*Z
        h = np.cos(u)
        x = (np.sin(u)*np.cos(w))[..., None]*a
        y = h[..., None]*Y
        z = (np.sin(u)*np.sin(w))[..., None]*b
        p = centre+radius[0]*x+radius[1]*y+radius[2]*z
        if triangular:
            p[:, :, 0] *= 1.+.403*h
        normal = x/radius[0]+y/radius[1]+z/radius[2]
        if isinstance(data, int) and data == NOSE:
            # Curl the two outer wings of the nose around recessed nostrils.
            lx, ly = x[..., 0], np.broadcast_to(h, p.shape[:2])
            d = ((np.abs(lx)-.474)/.232)**2+((ly-.17*np.abs(lx)+.125)/.269)**2
            nostril = ramp(1.05, .228, d)*ramp(.0, .261, z[:, :, 2])
            crease = np.exp(-(lx/.065)**2)*ramp(.3, -.35, ly)
            p[:, :, 2] -= radius[2]*(.126*crease+.216*nostril)
            data = np.column_stack([np.full(lx.size,NOSE),nostril.ravel(),crease.ravel(),np.ones(lx.size)])
            normal = np.cross(np.roll(p,-1,1)-np.roll(p,1,1),np.gradient(p,axis=0))
            normal *= np.sign((normal*(p-centre)).sum(axis=2))[...,None]
        self.rings(p, normal, bone, data)

    def cord(self, points, width, bone, data, resolution=5):
        path = np.array(points, float)
        d = unit(np.gradient(path, axis=0))
        up = Y if np.abs(d[:, 1]).max() < .9 else X
        axis = unit(np.cross(d, up))
        ortho = np.cross(d, axis)
        a = np.arange(resolution)*2.*np.pi/resolution
        n = np.cos(a)[None, :, None]*axis[:, None, :]+np.sin(a)[None, :, None]*ortho[:, None, :]
        rad = np.asarray(width).reshape(-1, 1, 1)
        self.rings(path[:, None, :]+n*rad, n, bone, data)

    def ears(self):
        for i, sign in enumerate((-1, 1)):
            hinge = self.anchors[4+i]
            # Sections define a continuous pinna including the rolled lip.
            if self.drop:
                length = 1.15 if self.name == 'beagle' else .94
                sections = [[-.044, -.067, .026, .089, .028],
                            [.0, .004, .003, .088, .045],
                            [.046, .016, -.014, .093, .045],
                            [.077, -.016, -.031, .096, .035],
                            [.089, -.105, -.056, .103, .023],
                            [.081, -.198, -.066, .086, .022],
                            [.066, -.251, -.057, .044, .017],
                            [.061, -.266, -.046, .004, .003]]
                points = PchipInterpolator(np.arange(len(sections)), sections)(
                    np.linspace(0, len(sections)-1, self.seg))
                x, y, z, width, thick = [a[:, None] for a in points.T]
                u = np.arange(self.circle)*2.*np.pi/self.circle
                xx = x+thick*np.cos(u)-width*np.sin(u)*.15
                yy = y*length-.014*np.sin(2.*u)
                zz = z+width*np.sin(u)
                pos = np.stack([sign*xx, yy, zz], -1)+hinge
                mode = FOLD
                face = np.full(xx.shape, .0)
            else:
                height = .181 if self.cat else .219 if self.name == 'corgi' else .241
                slant = .049 if self.cat else .082 if self.name == 'corgi' else .025
                sections = [[-.37, -.055, .0, .101, .057],
                            [.0, .0, -.006, .093, .049],
                            [.24, .24*slant, -.016, .083, .041],
                            [.58, .54*slant, -.022, .059, .033],
                            [.84, .83*slant, -.018, .03, .019],
                            [1., slant, -.008, .003, .003]]
                q = np.linspace(-.37, 1., self.seg)
                key = np.array(sections)
                x, z, width, deep = [a[:, None] for a in PchipInterpolator(key[:, 0], key[:, 1:])(q).T]
                u = np.arange(self.circle)*2.*np.pi/self.circle
                lateral = np.cos(u)
                xx = x+width*lateral
                yy = q[:, None]*height-.027*lateral
                face = ramp(.57, .93, np.sin(u)[None, :])*ramp(.0, .211, q[:, None])*ramp(.99, .67, q[:, None])
                zz = z+deep*(np.sin(u)-1.37*face)-.30*width*lateral
                pos = np.stack([sign*xx, yy, zz], -1)+hinge
                mode = EAR
            u_tan = np.roll(pos, -1, 1)-np.roll(pos, 1, 1)
            norm = np.cross(u_tan, np.gradient(pos, axis=0))*sign
            if self.drop:
                norm *= -1.
            payload = np.stack([np.full_like(xx, mode), face, ramp(-.24, .16, yy), .896+.087*ramp(.0, .07, xx)-.27*face], -1)
            free = np.tile(ramp(.03, .51, np.linspace(.0, 1., self.seg))[:, None], (1, self.circle))
            self.rings(pos, norm, weigh(xx.size, 3, 4+i, free.ravel()), payload.reshape(-1, 4))

    def front(self, x, y):
        # Front surface of the muzzle and forehead, just below the eyelid.
        z0, z1 = np.full_like(x, .737), np.full_like(x, 1.12)
        for _ in range(13):
            mid = (z0+z1)*.5
            field = Field([x, y, mid])
            self.field(field)
            z0 = np.where(field.d < 0., mid, z0)
            z1 = np.where(field.d < 0., z1, mid)
        return z1

    def eyes(self, side):
        # An almond-shaped corneal cap. Its edge lies on the cheek, not
        # floating in front of it. The eye-space coordinates drive the iris.
        count = self.circle*2
        a = np.arange(count)*np.pi*2./count
        t = np.linspace(.001, 1., self.circle//2+2)[:, None]
        u, v = t*np.cos(a), t*np.sin(a)
        h = self.skull[1]+.014
        x = side*(self.eye_x+u*self.eye_rx)
        y = h+self.eye_ry*v*(1.-u*u*.338)*(1.-.142*v)+.004*u
        z = self.eye_z-self.slope*self.eye_rx*u+.0038
        z += (.016 if self.cat else .011)*(1.-t*t)
        p = np.stack([x,y,z], -1)
        tx = np.gradient(p, axis=0)
        ty = np.roll(p,-1,1)-np.roll(p,1,1)
        n = np.cross(tx,ty)*side
        data = np.column_stack([np.full(x.size, IRIS), .5+.5*side*u.ravel(),
                                .5+.5*v.ravel(), np.ones(x.size)])
        self.rings(p,n,3,data)

    def face(self):
        cat = self.cat
        head = self.skull
        muzzle = self.muzzle
        height = head[1]
        nose = np.array([.0, height-(.039 if cat else .053), muzzle+.012])
        self.oval(nose, (.031, .019, .019) if cat else (.052, .034, .043), 3, NOSE, resolution=(40,16,8)[self.detail], triangular=True)
        for side in (-1, 1):
            self.eyes(side)
            if cat:
                # The upper lip splits below the nose. Three small whisker pads
                # on each side sit in front of the whiskers' tapered filaments.
                lip = nose+np.array([[.0,-.013,.0], [.0,-.029,.0], [.0,-.043,.0],
                                     [.024*side,-.053,.0], [.044*side,-.049,.0], [.069*side,-.037,.0]])
                lip = PchipInterpolator(np.arange(len(lip)), lip)(np.linspace(0.,5.,14))
                lip[:,2] = self.front(lip[:,0],lip[:,1])+.0014
                self.cord(lip, np.linspace(.0036,.0012,len(lip)), 3, MOUTH)
                if self.detail == 0:
                    for k in range(7):
                        b = nose+[side*(.037+.008*(k % 3)), -.009-.004*k, .004-.005*(k % 2)]
                        rng = np.random.default_rng(k+int(50+side*13))
                        d = np.array([side*rng.uniform(.134,.216), .036-k*.018, rng.uniform(.011,.083)])
                        curve = np.linspace(.0, 1., 10)[:, None]
                        lift = Y*rng.uniform(.067,.141)
                        sweep = Z*rng.uniform(.082,.147)
                        path = b+curve*d+curve*(1.-curve)*(lift+sweep)
                        self.cord(path, .00136*(1.-.978*curve.ravel()), 3, HAIR, 4)
                        self.oval(b, [.004, .0035, .003], 3, [MOUTH, .0, .0, .61], 0., 4)
        if not cat:
            # Independent mandible, broad at its hinge and tapered at the chin.
            u = np.linspace(.0, 1., self.seg)
            jaw = [[.0, -.081, .016, .01], [.182, -.09, .084, .049],
                   [.321, -.116, .079, .044], [.689, -.131, .069, .037],
                   [.88, -.141, .059, .029], [.963, -.139, .037, .02],
                   [1., -.135, .001, .001]]
            prof = np.asarray(jaw)
            dy, wide, deep = PchipInterpolator(prof[:, 0],prof[:, 1:])(u).T
            q = np.arange(self.circle)*2.*np.pi/self.circle
            normal = np.cos(q)[:, None]*X+np.sin(q)[:, None]*Y
            path = np.column_stack([np.zeros_like(u),height+dy,mix(.733,muzzle+.012,u)])
            shape = path[:,None,:]+wide[:,None,None]*np.cos(q)[None,:,None]*X+deep[:,None,None]*np.sin(q)[None,:,None]*Y
            normal = np.cross(np.roll(shape,-1,1)-np.roll(shape,1,1),np.gradient(shape,axis=0))
            lip = ramp(-.06,.394,np.sin(q))[None,:]*ramp(.157,.285,u[:,None])
            data = np.column_stack([np.full(lip.size,JAW),lip.ravel(),np.zeros(lip.size),np.full(lip.size,.91)])
            self.rings(shape,normal,6,data)
            if self.detail < 2:
                self.oval([0., height-.107, muzzle-.059], [.043, .014, .093], 6, TONGUE)
                for foot in (10, 14, 18, 22):
                    for i in (-1.5, -.5, .5, 1.5):
                        self.oval(self.anchors[foot]+[i*.025, -.031, .109-.012*i*i], [.007, .01, .012], foot, CLAW, .06*i, 5)

    def collar(self):
        if self.cat:
            return
        a, b = self.anchors[2:4]
        axis = unit(b-a)
        n = np.cross(axis, X)
        v = a+.672*(b-a)
        y = .173 if self.long else .156
        x = .149 if self.long else .139
        self.anchors[31] = v+n*(y+.017)
        th = np.linspace(.0, 2.*np.pi, self.circle*2, endpoint=False)
        ring = n*np.cos(th)[:, None]*y+X*np.sin(th)[:, None]*x
        bands = np.array([[-.034, .963], [-.029, 1.], [.026, 1.], [.032, .969]])
        p = v+ring[None, :, :]*bands[:, 1, None, None]+axis*bands[:, 0, None, None]
        norm = unit(ring)[None, :, :]+np.array([-.91, -.17, .17, .93])[:, None, None]*axis
        self.rings(p, norm, 2, COLLAR)
        if self.detail < 2:
            for k in (-1., 1.):
                self.cord([v+r+k*.019*axis for r in np.vstack([ring, ring[:1]])], .0016, 2, [COLLAR, .0, 1., 1.], 4)
            self.oval(self.anchors[31]-n*.01, [.029, .019, .024], 2, METAL, resolution=8)
            tag = v-y*n-Y*.063
            self.cord([v-y*n-axis*.014, tag], .005, 2, METAL)
            self.oval(tag, [.027, .027, .006], 2, METAL, resolution=9)

    def tail(self):
        n = self.circle
        t = np.linspace(-.084, 1., self.seg*2)[:, None]
        q = np.arange(n)*np.pi*2./n
        k = t.ravel()*8.
        if self.cat:
            profile = [.063, .056, .051, .043, .033, .002]
        elif self.name == 'corgi':
            profile = [.066, .068, .081, .059, .027, .001]
        elif self.long:
            profile = [.077, .089, .096, .081, .036, .003]
        else:
            profile = [.066, .055, .044, .031, .021, .002]
        if self.thick:
            profile = [.103, .137, .139, .129, .077, .003]
        radius = PchipInterpolator([-.084, .0, .265, .662, .943, 1.], profile)(t)
        radius[-1] = .0002
        path = self.anchors[23]-Z*t[:, :, None]*self.tail_length
        norm = np.cos(q)[:, None]*X+np.sin(q)[:, None]*Y
        p = path+radius[..., None]*norm[None, :, :]
        if self.long:
            p[:, :, 1] -= .334*radius
        idx = np.clip(np.floor(k-.5).astype(int), -1, 7)
        w = np.clip(k-.5-idx, 0., 1.)
        weights = np.zeros((len(k), BONES))
        for i, base in enumerate(idx):
            weights[i, 23+base if base >= 0 else 0] = 1.-w[i]
            weights[i, 23+min(base+1, 7)] += w[i]
        payload = np.stack([np.full_like(k, TAIL), np.clip(k*.125, .0, 1.), radius.ravel(), np.full_like(k, .983)], -1)
        self.rings(p, norm[None, :, :]-np.gradient(radius, axis=0)[..., None]*Z*len(t),
                   np.repeat(weights, n, axis=0), np.repeat(payload, n, axis=0))

    def feathering(self, vertex, norm, weights, colours):
        # Tapered slips break the otherwise uniformly smooth silhouette in
        # the long ruff, abdomen and breeches. Each inherits its root weights.
        rand = np.random.default_rng(11621+self.detail)
        x, y, z = vertex.T
        belly = ramp(.676, .463, y)*ramp(.233, .535, y)
        ruff = ramp(.248, .492, z)*ramp(.471, .763, y)*ramp(1.134, .938, y)
        hips = ramp(.373, .506, -z)*ramp(.265, .613, y)*ramp(.96, .711, y)
        cheek = ramp(.12, .17, abs(x))*ramp(.99, 1.139, y)*ramp(.648, .695, z)
        region = np.maximum.reduce([belly*.743, ruff, hips, cheek])*ramp(.791, .651, z)
        count = (1380 if self.detail == 0 else 235) if self.long else (326 if self.detail == 0 else 75)
        region *= np.where(norm[:, 1] > .61, .061, 1.)
        sel = rand.choice(len(vertex), count, replace=False, p=region/region.sum())
        v, n = vertex[sel], norm[sel]
        whisk = unit(-Y-np.clip(3.*(.164+v[:, 2]), .0, .951)[:, None]*Z+n*.235+
                     rand.normal(0., .18, (count, 3)))
        axis = unit(np.cross(whisk, n))
        length = ((.026 if self.long else .014)+(.044 if self.thick else .014)*region[sel, None])*rand.uniform(.34, 1.05, (count, 1))
        width = length*rand.uniform(.059, .143, (count, 1))
        base = v-n*.004
        p = np.stack([base-axis*width, base+axis*width, v+whisk*length+n*length*.18], 1)
        payload = colours[sel].copy()
        payload[:, 3] *= rand.uniform(.85, 1.06, count)
        self.emit(p, np.repeat(n, 3, 0), np.arange(len(p)*3).reshape(-1, 3), np.repeat(weights[sel], 3, 0), np.repeat(payload, 3, 0))

    def level(self, file, detail):
        self.detail = detail
        self.details = []
        self.circle = (16, 10, 6)[detail]
        self.seg = (15, 9, 6)[detail]
        v, _, norm, weights = self.skin
        x, y, z = v.T
        importance = 1.+(z > .634)*3.+(y < .054)*1.6
        goal = (11400, 3280, 964)[detail]
        self.tri = simplify(v, np.arange(len(v)), self.tri, goal, importance)
        idx, inverse = np.unique(self.tri, return_inverse=True)
        tri = inverse.reshape(-1, 3)
        v, norm, weights = v[idx], norm[idx], weights[idx]
        colours = self.coat(v, norm)
        self.emit(v, norm, tri, weights, colours)
        self.ears()
        self.face()
        self.tail()
        self.collar()
        if detail < 2:
            self.feathering(v, norm, weights, colours)
        faces = []
        first = 0
        for p, n, t, w, c in self.details:
            assert len(p) == len(n) == len(w) == len(c)
            faces.append(t+first)
            first += len(p)
        p, n, _, w, c = (np.vstack(k) for k in zip(*self.details))
        t = np.vstack(faces)
        n[:, 0] /= self.width
        n[:, 1] /= np.where(p[:, 1] < .48, self.leg, self.rise)
        n[:, 2] /= self.span
        n = unit(n)
        p = self.scale(p)
        a, b, d = [p[t[:, j]] for j in range(3)]
        reverse = (np.cross(b-a, d-a)*n[t].sum(1)).sum(1) > .0
        t[reverse] = t[reverse, ::-1]
        joints = np.argsort(-w, axis=1)[:, :4]
        amount = np.take_along_axis(w, joints, axis=1)
        amount = np.rint(amount/amount.sum(1, keepdims=True)*255.).astype(int)
        amount[:, 0] += 255-amount.sum(1)
        c[:, 1:] *= 255.
        assert np.isfinite(p).all() and np.isfinite(n).all() and np.isfinite(c).all()
        file.write(struct.pack('<II', len(p), t.size))
        for array, code in ((p, '<f4'), (n, '<f4'), (joints, 'u1'), (amount, 'u1'), (np.clip(np.rint(c), 0, 255), 'u1'), (t, '<i4')):
            file.write(np.ascontiguousarray(array, dtype=code).tobytes())
        print('%s level %d: %d vertices, %d triangles' % (self.name, detail, len(p), len(t)), flush=True)

    def write(self, file):
        self.body()
        self.tri = self.skin[1]
        self.circle, self.detail = 16, 0
        self.collar()
        file.write(struct.pack('<ff', self.unit, self.scale(np.array([self.skull+[0., .014, .0]]))[0, 1]))
        file.write(self.scale(self.anchors).astype('<f4').tobytes())
        for detail in range(3):
            self.level(file, detail)


if __name__ == '__main__':
    temporary = OUTPUT.with_suffix('.tmp')
    with temporary.open('wb') as out:
        out.write(struct.pack('<4sI', b'PET1', len(SHAPES)))
        for shape in SHAPES:
            Animal(shape).write(out)
    temporary.replace(OUTPUT)
    print(OUTPUT.name, OUTPUT.stat().st_size, 'bytes')

