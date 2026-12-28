"""Expand the original PED4 crowd using its rig, skinned meshes and UVs.

Run on the unmodified output of tools/folk.py. No external files or internet
connection are needed for this pass. World units are metres, Z points forward.
"""
from __future__ import annotations

import argparse
from dataclasses import dataclass
from pathlib import Path
import struct
import numpy as np

if __package__:
    from . import folk_details as details, folk_tailoring as tailoring, folk_distance as distance
    from . import folk_relief as relief
else:
    import folk_details as details
    import folk_tailoring as tailoring
    import folk_distance as distance
    import folk_relief as relief

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'data/pedestrians.bin'
SKIN, HAIR, TOP, SECOND, LEGS, SHOES, EXTRA, INNER, TRIM, EYE, METAL, LEATHER = range(12)


@dataclass
class Mesh:
    xyz: np.ndarray
    normal: np.ndarray
    uv: np.ndarray
    mat: np.ndarray
    joint: np.ndarray
    weight: np.ndarray
    shade: np.ndarray
    tri: np.ndarray

    @property
    def slot(self):
        return self.mat[:, 1].astype(int)

    def clone(self):
        return Mesh(*(a.copy() for a in vars(self).values()))

    def write(self, file):
        file.write(struct.pack('<II', len(self.xyz), self.tri.size))
        for a in vars(self).values():
            file.write(a.tobytes())


@dataclass
class Crowd:
    stride: np.ndarray
    height: np.ndarray
    poses: np.ndarray
    dyes: np.ndarray
    figures: list
    umbrellas: bytes

    @classmethod
    def load(cls, path):
        with Path(path).open('rb') as f:
            def read(shape, dtype='<f4'):
                size = int(np.prod(shape))
                return np.fromfile(f, dtype, size).reshape(shape)

            def lod():
                surfaces = []
                for _ in range(int(read((1,), '<u4')[0])):
                    n, m = struct.unpack('<II', f.read(8))
                    groups = [read((n, k)) for k in (3, 3, 2, 2)]
                    groups.extend(read((n, 4), 'u1') for _ in range(3))
                    surfaces.append(Mesh(*groups, read((m//3, 3), '<i4')))
                return surfaces

            magic, n, w, a, b, count, seasons = struct.unpack('<4s6I', f.read(28))
            if (magic, n, w, a, b, seasons) != (b'PED4', 25, 48, 32, 16, 3):
                raise ValueError('Expected PED4 with 25 bones and three seasons')
            stride, height = read((2, count))
            poses = read((seasons, count, w+a+b+4, n, 3, 4))
            cols, rows = struct.unpack('<II', f.read(8))
            if (cols, rows) != (16, count*16):
                raise ValueError('Expecting 16 palettes of 16 colours per character')
            dyes = read((count, 16, 16, 4), 'u1')
            figures = [[[lod() for _ in range(3)] for _ in range(count)] for _ in range(seasons)]
            return cls(stride, height, poses, dyes, figures, f.read())

    def write(self, target):
        tmp = target.with_suffix('.ped.tmp')
        with tmp.open('wb') as f:
            f.write(struct.pack('<4s6I', b'PED4', 25, 48, 32, 16, len(self.height), 3))
            for a in self.stride, self.height, self.poses:
                f.write(a.astype('<f4', copy=False).tobytes())
            f.write(struct.pack('<II', 16, len(self.dyes)*16))
            f.write(self.dyes.tobytes())
            for season in self.figures:
                for person in season:
                    for level in person:
                        f.write(struct.pack('<I', len(level)))
                        for mesh in level:
                            mesh.write(f)
            f.write(self.umbrellas)
        validate(Crowd.load(tmp))
        tmp.replace(target)


# The order is part of the gameplay contract. Readers and runners select their
# matching outfits by ID. The last five members always have an adult companion.
BASES = (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 0, 3, 2, 4, 1, 0, 5, 6, 7, 8, 10, 5, 11, 12, 13, 12, 13)
HEIGHTS = {**dict(enumerate((1.77, 1.815, 1.71, 1.75, 1.791, 1.677,
                             1.655, 1.77, 1.70, 1.63, 1.538, 1.726), 11)),
           26: 1.276, 27: 1.454}


def expand(src):
    if len(src.stride) != 14:
        raise ValueError('Expand the original 14-character PED4 once')
    bases = np.asarray(BASES)
    height = np.array([HEIGHTS.get(i, src.height[k]) for i, k in enumerate(BASES)], '<f4')
    scale = height/src.height[bases]
    stride = src.stride[bases]*scale
    poses = src.poses[:, bases].copy()
    # Rigid bones, uniformly scaled rest positions, plant the shoes on Y=0.
    poses[:, :, :-1, :, :, 3] *= scale[None, :, None, None, None]
    poses[:, :, -1] *= scale[None, :, None, None, None]
    # The bench remains 45 cm above ground whatever the wearer's stature.
    poses[:, :, 82:99, :, 1, 3] += (.45*(1.-scale))[None, :, None, None]
    figures = []
    for season in src.figures:
        people = []
        for i, k in enumerate(BASES):
            person = []
            for level in season[k]:
                parts = [mesh.clone() for mesh in level]
                for mesh in parts:
                    mesh.xyz *= scale[i]
                person.append(parts)
            people.append(person)
        figures.append(people)
    return Crowd(stride, height, poses, src.dyes[bases].copy(), figures, src.umbrellas)



# Dimensions for each face are offsets in millimetres. They act in the
# character's own eye frame, so all three haircuts and LODs stay registered.
# Columns are cheek, mandible, chin down, nose projection, nostril width,
# brow height, half eye spacing, mouth width, left corner elevation, ears out.
FEATURES = np.array([
    ( 1,  1,  0,  1,  0,  1, -.6,  .4,  .7,   0),
    ( 2,  1, -3, -1, .6,  1,   0, -.5, -.8, -.7),
    ( 0, -2,  1,  0,  0,  2, -.5,  .4,  .6, -.4),
    ( 0, -1,  1, .4,  0, .8,   0,  .6, -.7,  .5),
    ( 1,  1, -1,  0, .5,  1,   0,  .5,  .3,   0),
    ( 1, .5,  2, .5,  0,  1, -.7, 1.0,  .8, -.5),
    ( 0,  1,  0, -.3, 0,  1,  .5,  .2, -.5, -.4),
    ( 1, -.5, 1, -.5, 0,  1,  .3, -.7,  .4,   0),
    ( 0, -1,  1,  0,  0, .5,  .3,  .3, -.8,  .3),
    ( 1, .5,  1,  1,  1, .5,   0,  .8,  .2, -.3),
    ( 1,  1,  0, .5,  0, .5,  .8, -.5, -.2,   0),
    (-3,  4,  3,  4,  2,  3, 1.4, 1.5, 1.5, 2.0),
    ( 3, -2, -4,  1, -1, .2,-1.2,-1.5,-1.7,-1.5),
    (-4, -2,  5,  3, -2, -1, 1.3, 2.0,  .9, 1.0),
    ( 4,  5,  2, -2, -1,  3, 1.7, 1.0,  .8, -.5),
    (-1,  5, -5, -4,  1, -2,-1.6, 1.5, -1., 2.5),
    ( 4, -3, -2, -1,  1,-.8,  .3,-1.3, -.7, 2.0),
    (-2,  3,  1,  3,  1, .8, 1.9,-1.5, -.8,  .6),
    ( 3, -2, -2,  3,  1,  2,-1.1, 1.8, 1.0,  .5),
    (-4,  3,  2, -2, -1, -1, 1.4, 1.8, -.9, 1.4),
    ( 1,  3,  3,  2, -1,  2,-1.2,-1.1, 1.4, -.6),
    ( 2, -2, -2,  3, 1.5, 2,  .8, 1.2,  .5, 1.0),
    ( 3,  4,  2, -1,  2,  1,-1.4, 2.0,  .6,-1.1),
    ( 0,  1,  1,  1,  0,  1, -.6, -.5,  .7, -.5),
    ( 1,  1, -1,  0,  0,  1,-1.3,  .7, -.5, -.3),
    ( 0, .5,  2,  1,  1,  1,-1.4,  .5,  .4,  .5),
    ( 2, -1, -2,  0,  1,  2,  .7,  .7, -.3, 1.3),
    (-2,  1,  3,  2, -1,  2, -.7, 1.3, -.8, 1.0),
], float)

# Relative changes to shoulders, waist, hips, profile, shin widths for each
# addition. Clothes, hidden surfaces, backpacks and the wearer move together.
SHAPES = {
    11: (.074, -.073, -.032, -.041, -.28),
    12: (.055, -.038, -.008,  .040, -.08),
    13: (-.03, -.078, -.030, -.073,  .04),
    14: (.023,  .065,  .032,  .062,  .02),
    15: (-.02,  .103,  .045,  .071, -.14),
    16: (.009,  .084,  .071,  .097,  .02),
    17: (.052, -.055, -.035, -.010, -.33),
    18: (-.024, .061,  .045,  .021, 0.),
    19: (.022, -.080, -.035, -.036, 0.),
    20: (-.04, -.060, -.050, -.035, -.15),
    21: (.026,  .075,  .044,  .039, -.04),
    22: (.030,  .100,  .067,  .050, -.10),
    26: (-.01,  .063,  .026,  .056, -.02),
    27: (.024, -.015, -.005,  .031, -.05)
}
RUNNERS = {11, 17}
SENIORS = {4, 9, 10, 14, 21}
MALE = {0, 1, 2, 3, 4, 11, 12, 13, 14, 15, 16, 23, 24, 26}


def smooth(x, start, end):
    t = np.clip((x-start)/(end-start), 0., 1.)
    return t*t*(3.-2.*t)


def unit(x):
    return x/np.maximum(np.linalg.norm(x, axis=-1, keepdims=True), 1.e-10)


def warp(mesh, mask, fn):
    """Update authored smooth normals with the cofactor of the deformation."""
    if not mask.any():
        return
    p = mesh.xyz[mask].astype('f8')
    v = fn(p)
    x, y, z = (fn(p+delta)-v for delta in np.eye(3)*.00008)
    nx, ny, nz = mesh.normal[mask].T
    n = np.cross(y, z)*nx[:, None] + np.cross(z, x)*ny[:, None] + np.cross(x, y)*nz[:, None]
    mesh.xyz[mask] = v
    mesh.normal[mask] = unit(n*1.e8)


def face_shape(mesh, kind, eye, scale):
    cheek, jaw, chin, bridge, width, brow, gap, mouth, smile, ear = FEATURES[kind]
    age = .76 if kind >= 24 else .9 if kind == 23 else 1.
    unit_mm = scale*.001

    def sculpt(points):
        x, y, z = ((points-eye)/unit_mm).T
        a, sign = abs(x), np.sign(x)
        front = smooth(z, -77., -24.)
        def patch(cx, cy, rx, ry):
            return np.exp(-((a-cx)/rx)**2-((y-cy)/ry)**2)*front
        cheekbone = patch(43., -27., 29., 29.)
        mandible = patch(49., -77., 36., 31.)
        tip = patch(0., -40., 15., 19.)
        nose = patch(12., -43., 10., 12.)
        eyes = patch(31., .5, 25., 20.)*smooth(a, 2., 17.)
        lower = patch(0., -103., 41., 31.)
        brow_line = patch(32., 22., 28., 12.)
        corner = patch(23., -72., 13., 11.)
        auricle = smooth(a, 68., 88.)*smooth(-z, 44., 85.)*smooth(y, -79., -35.)*smooth(y, 30., 5.)
        dx = sign*(cheek*cheekbone + jaw*mandible + width*nose + gap*eyes + ear*auricle +
                   (mouth+.17*jaw)*corner)*smooth(a, 0., 15.)
        dy = (-chin*lower + brow*brow_line + (sign*smile-1.10)*corner - .22*bridge*tip
              + (.17*gap+.38*sign)*eyes)
        dz = (.56*cheek*cheekbone + .22*jaw*mandible + .40*chin*lower + bridge*tip
              + .29*bridge*patch(0., -14., 11., 18.) + .65*brow_line)
        # Uniformly narrow the eye opening on the smaller heads. Eyelids and
        # corneas move together, so no holes appear at the outer corners.
        vertical = (.15 if kind in (24, 25, 26, 27) else .08 if kind in (5, 13, 17, 22) else .035)
        dy -= vertical*y*eyes
        # The nose bridge and cheek of an actual face are slightly asymmetric.
        dx += smile*.43*tip
        dz += .44*sign*cheekbone
        return points+np.column_stack((dx, dy, dz))*unit_mm*age
    warp(mesh, mesh.xyz[:, 1] > eye[1]-.175*scale, sculpt)


def body_shape(mesh, kind, height):
    if kind not in SHAPES:
        return
    shoulder, waist, hip, profile, calf = SHAPES[kind]
    def shape(points):
        x, y, z = (points/height).T
        chest = np.exp(-((y-.787)/.102)**2)
        mid = np.exp(-((y-.627)/.077)**2)
        hips = np.exp(-((y-.503)/.079)**2)
        trunk = smooth(y, .883, .810)
        k = (.78*chest+.43*mid+.32*hips)*trunk
        dx = x*(shoulder*chest*trunk+waist*mid+hip*hips)
        dz = (z-.008)*profile*k
        leg = smooth(y, .045, .093)*smooth(y, .395, .224)
        dx += calf*leg*(x-.066*np.sign(x))
        dz += calf*leg*(z-.007)
        return points+np.column_stack((dx, np.zeros_like(y), dz))*height
    warp(mesh, mesh.xyz[:, 1] < height*.89, shape)


def relax_hands(mesh, kind, knuckle):
    # The source mesh has almost horizontal fingers. Rotate only the fingers
    # below the metacarpals, retaining the thumb's opposition and the wrist.
    affected = np.isin(mesh.joint, (8, 16))
    selected = (mesh.weight*affected).sum(1) > 160
    scale = abs(knuckle[0])/.24
    hand = abs(knuckle[0])
    def loosen(points):
        x, y, z = points.T
        u = (hand-abs(x))/scale
        v = (knuckle[1]-y)/scale
        w = (z-knuckle[2])/scale
        # Re-parameterise the four curved phalange chains. Project onto the
        # centre of each original finger, then carry its cross section along
        # a new resting arc. The thumb and the webbing near the palm stay put.
        index = smooth(w,.015,.038)
        outer = smooth(-w,.006,.029)
        little = smooth(-w,.029,.049)
        step = smooth(u,.034,.077)
        centre = .024-.006*index-.006*outer-.014*little
        centre += .002*np.sin(75.*u-1.6)-step*(.003+.005*outer+.007*little)
        thickness = v-centre
        t = np.clip(u/.077,0.,1.16)
        bend = (.171+.043*outer-.045*index+.072*np.sin(kind*3.3+np.sign(x)*1.3))
        slope = .10 + 2.*bend*t
        across = .010+(.10+bend*t)*u
        length = .010+.96*u-.006*little-.004*outer
        side = 1./np.sqrt(slope*slope+1.)
        straight = across-thickness*side
        # The fifth digit's distal joint bends back furthest in the source.
        straight += .002*little*smooth(u,.032,.069)
        down = length+thickness*side*slope
        # Fingers slightly converge toward the tips instead of fanning out.
        forward = w*(1.-.24*t)-.004*t
        hinge = smooth(u+.29*v,.003,.031)*smooth(v,-.052,-.019)
        left = u+hinge*(straight-u)
        down = v+hinge*(down-v)
        forward = w+hinge*(forward-w)
        return np.column_stack((np.sign(x)*(hand-left*scale),
                                knuckle[1]-down*scale,knuckle[2]+forward*scale))
    warp(mesh, selected, loosen)


def drape(mesh, height, short):
    """Round sharp textile corners while preserving the collar and cuffs."""
    from scipy.sparse import coo_matrix
    area = mesh.slot==TOP
    faces = mesh.tri[area[mesh.tri].all(1)]
    # Join geometric duplicates along UV seams for smoothing only.
    indices = np.flatnonzero(area)
    if len(indices)<800:
        return
    q, lookup = np.unique(mesh.xyz[area].round(6), axis=0, return_inverse=True)
    faces = lookup[np.searchsorted(indices,faces)]
    a, b = faces.ravel(), np.roll(faces,1,1).ravel()
    graph = coo_matrix((np.ones(len(a)),(a,b)),shape=(len(q),len(q))).tocsr()
    graph += graph.T
    degree = np.maximum(1.,np.asarray(graph.sum(axis=1)))
    x,y,z = (q/height).T
    across = smooth(y,.61,.702)*smooth(y,.82,.755)
    chest = across*smooth(abs(x),.111,.079)*smooth(z,.032,.064)
    sleeve = smooth(y,.707,.746)*smooth(abs(x),.064,.108)
    v = q.astype(float)
    for i in range(9):
        correction = (graph@v)/degree-v
        v += correction*(.61*chest+.15*sleeve)[:,None]
    # The outer sleeve follows the upper arm. Preserve its cross-section.
    change = v-q
    change[:,0] *= .55
    change[:,1] *= .52
    delta = change[lookup]
    mesh.xyz[area] += delta
    # Similar seam treatment for normals reduces facets along tight curves.
    norms = np.zeros_like(q)
    np.add.at(norms,lookup,mesh.normal[area])
    norms = unit(norms)
    for _ in range(3):
        norms = unit(.4*norms+.6*(graph@norms)/degree)
    k = np.clip(.94*chest+.63*sleeve,0.,1.)[lookup,None]
    mesh.normal[area] = unit(mesh.normal[area]*(1.-k)+k*norms[lookup])
    if short:
        # The sleeve has an inner layer with inward-facing normals. A single
        # soft cylindrical edge keeps it rolled inside through shoulder bends.
        x,y,z = (mesh.xyz[area]/height).T
        cuff = smooth(abs(x),.078,.095)*smooth(y,.688,.716)*smooth(y,.778,.730)
        radial = np.column_stack((x-np.sign(x)*.102,y*0,z+.0017))
        outward = unit(radial)
        facing = (outward*mesh.normal[area]).sum(1)
        radius = .0268+np.clip(y-.721,-.011,.036)*.082
        radius -= smooth(facing,.45,-.58)*.0023
        mesh.xyz[area] += (outward*radius[:,None]-radial)*height*(.84*cuff[:,None])
        side = (cuff*.66*smooth(facing,-.02,.70))[:,None]
        mesh.normal[area] = unit(mesh.normal[area]*(1.-side)+outward*side)
        mesh.shade[area,0] = np.maximum(mesh.shade[area,0],182*cuff*smooth(facing,.04,.47))


def tailor(mesh, kind, season, height):
    # Cotton skirt: take in the hip line and let the hem fall in broad,
    # asymmetric hanging folds. The change is continuous across the UV seam.
    if season == 0 and BASES[kind] in (6, 7, 9):
        skirt = mesh.slot == LEGS
        if skirt.any():
            lo, hi = mesh.xyz[skirt, 1].min(), mesh.xyz[skirt, 1].max()
            def bell(points):
                x, y, z = points.T
                t = np.clip((hi-y)/(hi-lo), 0., 1.)
                a = np.arctan2(x, (z-.012)*1.31)
                fold = (np.cos(a*11+kind*.3+t*.32)+.33*np.cos(a*16-t*.7))
                amt = t**1.45*(.050 if kind in (6, 18) else .036)*fold
                band = .833+.154*smooth(t, .14, .95)+amt
                if kind in (7, 19):
                    band -= .039*t
                x2 = x*band
                z2 = .016+(z-.016)*(.832+.106*t+amt)
                # Fewer razor-straight hems, especially at the mid stride.
                # The short skirts now drape over the bent thigh. The
                # lower centre falls a little further than its two sides.
                drop = (.077 if kind in (7,19) else .056) if kind != 9 else .012
                y2 = y - drop*t**1.5 + .0031*t**2*np.sin(a*4+.57)
                fold_in = smooth(t,.62,.94)*smooth(abs(x),.120,.031)*smooth(z,.025,.113)
                z2 -= fold_in*(.054 if kind != 9 else .017)
                # Allow a few millimetres over the bent knees at the front
                # of the dark skirt, including the edges between vertices.
                if kind==19:
                    z2 += .007*smooth(t,.56,.84)*smooth(z,.035,.126)*smooth(abs(x),.137,.062)
                return np.column_stack((x2, y2, z2))
            warp(mesh, skirt, bell)
            # Tuck the shirt under the narrow band. Otherwise the shirt and
            # skirt trade places on alternating triangles at the waist.
            def tucked(points):
                x, y, z = points.T
                influence = smooth(y, hi+.043, hi-.004)
                r = np.sqrt((x/(height*.085))**2+((z-.012)/(height*.059))**2)
                k = 1.-influence*np.clip(1.-.932/np.maximum(r,.1),0.,.33)
                return np.column_stack((x*k,y,.012+(z-.012)*k))
            arms = (mesh.weight*np.isin(mesh.joint,(5,6,7,8,13,14,15,16))).sum(1)
            warp(mesh, (mesh.slot==TOP)&(arms<112), tucked)
    if season==0 and BASES[kind] in (5,6,7,8,9,10):
        drape(mesh, height, BASES[kind] in (5,6))
    # Gentle compression folds follow the elbows and trousers. Position in
    # metres keeps the amplitude consistent between unrelated UV islands.
    cloth = np.isin(mesh.slot, (TOP, SECOND, EXTRA, LEGS))
    if cloth.any():
        def ripple(points):
            x, y, z = (points/height).T
            legs = smooth(y, .435, .35)*smooth(y, .067, .153)
            arm = smooth(abs(x), .077, .124)*smooth(y, .53, .62)*smooth(y, .83, .77)
            body = smooth(abs(x), .12, .07)*smooth(y, .48, .57)*smooth(y, .73, .63)
            ring = np.sin(y*135+x*23-z*46+kind*.26)
            fall = (.0026*ring+.0015*np.sin(y*267+z*85+x*29))
            folds = fall*(arm+body*.65+legs*.83)
            delta = np.stack((.46*np.tanh(32.*x)*folds, folds*.155, np.tanh(z*37)*folds), 1)
            return points+delta
        warp(mesh, cloth, ripple)


def fringe_depth(x, y):
    """Slightly convex over the forehead, tucked in at both temples."""
    return .031-.0059*(y/.060)**2-.017*(x/.055)**2


def fringe_tips(bob, eye, scale, detail):
    """Split the cut edge into overlapping wisps on the same hair surface."""
    trim = details.Trim(bob)
    rng = np.random.default_rng(7427)
    n = 5 if detail else 9
    t = np.linspace(0.,1.,n)
    edge = np.arange(n-1)[:,None]*2
    # Clockwise winding points the ribbon's lit side out of the head.
    faces = np.vstack((edge+[0,2,1],edge+[2,3,1]))

    def lock(x, y, z, width, lateral=False):
        tangent = unit(np.column_stack((np.gradient(x),np.gradient(y),np.gradient(z))))
        normal = unit(np.column_stack((x*5.5,y*3.,np.ones(n))))
        cross = unit(np.cross(tangent,normal))
        radius = width*(.74+.26*np.sin(np.pi*t))*np.sqrt(1.-t*.999)
        delta = (cross*radius[:,None])[:,None,:]*np.array([[-1.,1.]])[:,:,None]
        p = np.column_stack((x,y,z))[:,None,:]+delta
        u = rng.uniform(.392,.423)
        v = np.linspace(.467,.558,n)
        uv = np.column_stack((np.tile([u-.003,u+.003],n),np.repeat(v,2)))
        trim.put(eye+p.reshape(-1,3)*scale,np.repeat(normal,2,axis=0),faces,
                 HAIR,4,uv,shade=221 if lateral else 242)
        trim.parts[-1][3][:,0] = bob.mat[0,0]

    for end in np.linspace(-.073,-.006,6 if detail else 16):
        x0 = rng.uniform(.018,.035)
        x = x0+(end-x0)*t
        y = .032+.031*smooth(x,-.034,.046)-.011*smooth(-x,.024,.070)
        y += .020*(1.-t)**2-rng.uniform(.003,.010)*t**2
        y += rng.uniform(-.002,.002)*np.sin(t*5.)
        z = fringe_depth(x,y)-.005*(1.-t)**4+rng.uniform(-.0009,.0015)
        lock(x,y,z,rng.uniform(.0012,.0038))
    # A couple of tapering pieces soften the seam where the side hair
    # changes direction at the cheekbone.
    for side in (-1,1):
        for j in range(6 if detail else 12):
            wave = np.sin(t*np.pi)
            x = side*(.078+.003*t-rng.uniform(.005,.015)*wave+rng.uniform(-.004,.003))
            y = .066-(.118+rng.uniform(-.015,.026))*t
            z = -.031+.024*wave+rng.uniform(-.009,.006)
            lock(x,y,z,rng.uniform(.0011,.0038),True)
    trim.flush()


def fit_bob(src, surfaces, season, detail, eye, scale):
    """Refit the existing jaw-length haircut in the child's eye frame.

    The warm cap starts in autumn for children. Use the covered crown in
    both cold outfits and keep the compact silhouette on the distant mesh.
    """
    donor = src.figures[2 if season else 0][7]
    origin, span = details.eyes(donor[0][0])
    if detail < 2:
        bob = donor[detail][1].clone()
        surfaces[1] = bob
    else:
        bob = details.subset(donor[detail][0], donor[detail][0].slot==HAIR)
    fit = np.array([1.064,1.017,1.039]) if not season else np.array([1.051,.916,1.014])
    q = (bob.xyz-origin)*(.033/span)
    q *= fit
    q[:,2] += .0031*smooth(q[:,2],-.112,-.013)
    # Let the fringe sweep to the child's right. Ends turn in gently
    # beneath each ear and stay clear of the collar on a head turn.
    fringe = smooth(q[:,2],-.067,-.006)*smooth(q[:,1],.008,.051)
    q[:,0] -= fringe*.007
    q[:,1] -= .009*fringe*smooth(q[:,0],-.058,.043)
    q[:,0] *= 1.-.07*smooth(-q[:,1],.044,.112)
    x,y,z = q.T
    if not season:
        y += .0045*smooth(y,.081,.123)
    edge = smooth(z,-.032,.005)*smooth(y,.003,.026)*smooth(y,.096,.058)
    y += edge*(.030*smooth(x,-.034,.046)-.009*smooth(-x,.024,.065))
    z -= edge*np.maximum(0.,z-fringe_depth(x,y))*.93
    temple = smooth(abs(x),.055,.084)*smooth(abs(x),.104,.081)
    z += temple*.007*smooth(z,-.054,-.012)*smooth(y,.054,.005)
    if season:
        # The source adult scarf is much wider than the child's collar.
        # Tuck in the back of the cut so it falls above the hood.
        z += smooth(-y,.003,.078)*smooth(-z,.141,.231)*.050
    bob.xyz[:] = eye + scale*q
    bob.normal[:] = unit(bob.normal/fit)
    if detail<2:
        fringe_tips(bob,eye,scale,detail)
    if detail==2:
        prune(surfaces[0],surfaces[0].slot==HAIR)
        trim = details.Trim(surfaces[0])
        trim.append(bob)
        trim.flush()


def hair_style(mesh, kind, season, eye, scale):
    if not np.any(mesh.slot == HAIR):
        return
    # Hair combed differently on the two sides. A hat keeps the crown flat.
    width, lift, part, length = {
        11: (-.05, -.06,  .003, 0.), 12: (.08,.11,-.013, .008),
        13: (-.06,-.05, -.009, .0),  14: (.01,.01, .003, .0),
        15: (.08,.09,.013,.012),      16: (.09,.16,-.015,.009),
        17: (.02,.07,.006,-.043),     18: (.028,.046,-.009,-.092),
        19: (.068,.042,.005,.041),    20: (.01,.018,-.008,-.020),
        21: (.015,.07,.012,-.025),    22: (.075,.115,-.012,.045),
        26: (.04,.09,.013,.008),      27: (.006,.019,-.003,-.012)
    }.get(kind, (.018, .035, .003*np.cos(kind*4.3), .0))
    covered = season == 2 or (season == 1 and BASES[kind] in (4, 9, 10, 12, 13)) or BASES[kind] == 4 or kind==26
    def groom(points):
        x, y, z = ((points-eye)/scale).T
        locks = smooth(-y, .015, .116)*smooth(-z, .008, .053)
        if kind==18:
            # Shorten over the full lengths, never across a narrow band
            # around an ear. The vertical derivative must stay positive.
            locks = smooth(-y, .026, .412)*smooth(-z, .021, .131)
        side = smooth(abs(x), .052, .096)
        top = smooth(y, .039, .107)
        fringe = smooth(z, -.044, .014)*smooth(y,.024,.070)
        wave = np.sin(y*57+z*33+kind)*np.sin(x*55+z*49+kind*.87)
        free = 1.-smooth(y,-.032,.008) if covered else 1.
        dx = (width*x*(.25+.75*side)+top*part+wave*.0021*(top+locks))*free
        dy = ((np.maximum(y,0.)*lift*top+.002*wave*fringe)*free - length*locks)
        dz = ((wave*.0025+width*.029)*fringe+.002*wave*locks)*free
        if kind==18 and not covered:
            # At the left temple the original crown meets the scalp around
            # 9 cm above the eyes. Allow for the flatter medium detail faces.
            lift_side = np.exp(-((y-.089)/.029)**2-((z+.064)/.055)**2)
            dx += .006*lift_side*smooth(x,.021,.051)
            dy += .002*lift_side*smooth(x,.021,.051)
        if kind==18 and season:
            # The gathered section follows the upper back over the bulky
            # jacket on a head turn and during the seated lean.
            back = smooth(-z,.140,.204)*smooth(-y,.120,.226)*smooth(-y,.49,.365)
            dz -= .026*back
        if kind in (11,13):
            # Leave clearance over the temple where the close-cut layers
            # used to cross the scalp, visible with light hair in profile.
            temple=side*smooth(y,.004,.046)*free
            dx+=np.sign(x)*.006*temple
            dy+=.0041*top*free
        if kind==26 and season==0:
            # Keep the boy's fringe visible below the peak.
            under_cap = smooth(y,.023,.079)
            dx -= x*.050*under_cap
            dy -= .011*under_cap
            dz -= (z+.087)*.041*under_cap
        if BASES[kind] in (5,13) and kind!=27:
            # Rejoin the outlying ends of long locks below a ponytail tie.
            tail = smooth(-y,.070,.145)*smooth(-z,.162,.204)
            dx -= tail*np.sign(x)*np.maximum(0.,abs(x)-.019)*.98
        return points+np.column_stack((dx, dy, dz))*scale
    warp(mesh, mesh.slot==HAIR, groom)



# Twenty-eight related but not identical wardrobes. Values are sRGB, matching
# the source palette. Dressers still choose from sixteen combinations each.
IRIS = ('61432c 557069 544234 745139 49667b 63432c 4d736a 646f7b 80623a 55748c 694c32 '
        '4e6655 543523 777359 4b6759 7a5530 57442f 4d6c78 775839 604331 597067 697579 '
        '4d5c6e 5b7586 516a4d 725437 5e402b 547357').split()
HAIRS = ('33241d 49372b 302824 493320 5b432f 281c18 56392c 674834 433026 70503a 6a472d 3e2e25 '
         '352822 513626 5d452f 493024').split()
GREY = '595453 6f6862 8a8176 756b62 57514b 968f8c 7a706b 655852'.split()
ACCENTS = 'e7e1d6 d9bc8d a7c5ad c8d4d7 b3c1cf f0d79d e1b19b e2d7cd'.split()
FRAME = '403733 493329 262625 725a43 35272d 43342f 565454 2f3035'.split()
COLOURS = 'c2a885 d5b48d dcb58b 496565 8295a1 9f665d 644247 3b526c'.split()


def rgb(code):
    return np.frombuffer(bytes.fromhex(code), dtype=np.uint8)


def wardrobe(cast):
    for i, dyes in enumerate(cast.dyes):
        rng = np.random.default_rng(94247+i)
        # Retain the source leather and trim colours in different combinations.
        if i in HEIGHTS:
            for j in (SHOES, TRIM, LEATHER):
                dyes[:, j] = rng.permutation(dyes[:, j])
        for j, swatch in enumerate(dyes):
            swatch[HAIR,:3] = rgb((GREY if i in SENIORS else HAIRS)[(i*7+j*3) % (len(GREY) if i in SENIORS else len(HAIRS))])
            if i in (0, 5, 6, 10, 15, 18, 19, 23, 24, 25, 27) and j in (2, 8, 11):
                swatch[HAIR,:3] = rgb(('95714b','816048','8c7557')[j%3])
            swatch[12,:3] = rgb('2a211e')
            swatch[13,:3] = rgb(FRAME[(3*i+j)%len(FRAME)])
            swatch[14,:3] = rgb(ACCENTS[(i+j)%len(ACCENTS)])
            swatch[15,:3] = rgb(COLOURS[(i+j)%len(COLOURS)])


def finish(mesh, kind, season, height, detail, eye, scale):
    if detail==2:
        return
    slot = mesh.slot
    # Character-specific iris colour at each eye, independent of hair dye.
    mesh.shade[slot == EYE, 1:4] = rgb(IRIS[kind])
    # Woven trims and cloth codes. The tailoring pass adds exact cut distances.
    threads = np.isin(slot, (TOP, SECOND, LEGS, EXTRA, INNER, TRIM, LEATHER))
    if threads.any():
        code = np.zeros(len(slot), np.uint8)
        code[slot==LEGS] = 7
        code[slot==TOP] = 2
        code[slot==SECOND] = 4
        if kind in (2,4,13,14,19,21):
            code[slot==TOP] = 3
        if kind in RUNNERS:
            code[np.isin(slot, (LEGS, TOP, EXTRA))] = 1
        if kind in (15, 16, 22, 23, 26, 27):
            code[slot==TOP] = 8
        if kind in (6,7,9,18,19) and season == 0:
            code[slot==LEGS] = 5
        if kind not in RUNNERS:
            code[slot==EXTRA] = 6
        code[slot==INNER] = 9
        mesh.shade[threads,1] = code[threads]
    skin = slot == SKIN
    if skin.any():
        # A soft beard field is independent of skin tone and eyebrow texture.
        u,v,w = ((mesh.xyz[skin]-eye)/scale).T
        a = abs(u)
        upper = smooth(-v,.043,.055)*smooth(-v,.077,.067)*smooth(a,.035,.025)
        chin = smooth(-v,.085,.106)*smooth(a,.059,.036)
        cheeks = smooth(-v+a*.45,.072,.097)*smooth(a,.018,.036)
        jaw = smooth(-v,.144,.103)*smooth(w,-.101,-.038)*smooth(a,.081,.052)
        skin_depth = smooth(w,-.031,.0)
        moustache = upper*skin_depth
        beard = (chin+cheeks)*jaw
        stubble = {0:.085,1:.14,2:.28,3:.24,4:.20,11:.12,12:.95,13:.19,14:.15,15:.115,16:.28}.get(kind, 0.)
        growth = np.maximum(moustache*(1.13 if kind == 13 else stubble),beard*stubble)
        mesh.shade[skin,2] = np.clip(growth*255+.5, 0, 255)
        if kind==18:
            # Do not keep baked hair roots on the cheek where a longer
            # lock touched it before the cut was moved away from the face.
            jawline = smooth(-v,.015,.050)*smooth(-v,.114,.082)*smooth(a,.042,.063)*smooth(w,-.103,-.063)
            mesh.shade[skin,1] = np.rint(mesh.shade[skin,1]*(1.-.94*jawline))
            mesh.shade[skin,0] = np.maximum(mesh.shade[skin,0],159.*jawline)
        # Skin maturity, used for pore and brow detail, never a face texture ID.
        mesh.shade[skin,3] = 233 if kind in SENIORS else 55 if kind>=23 else 166 if kind in MALE else 115


def prune(mesh, mask):
    """Remove an entire accessory without disturbing neighbouring surfaces."""
    triangles = mesh.tri[~mask[mesh.tri].any(axis=1)]
    active, remap = np.unique(triangles, return_inverse=True)
    mesh.tri = remap.reshape((-1,3)).astype('<i4')
    for key in ('xyz','normal','uv','mat','joint','weight','shade'):
        setattr(mesh,key,getattr(mesh,key)[active])


def fit_gloves(cast):
    """Refit the winter gloves that have a folded index in the bind pose.

    The intact gloves of the first adult are separate from its sleeves.
    Anchor both to the same knuckles as the bare hand and scale by the
    wrist-to-knuckle length at each level. The existing weights, material
    and colour slots are shared across outfits.
    """
    def glove(mesh):
        return (mesh.slot == TRIM) & np.isin(mesh.joint[:, 0], (7, 8, 15, 16))

    def hand(kind):
        poses = cast.poses[2, kind]
        knuckle = poses[-1, 0, 1, :3]
        return knuckle, np.linalg.norm(details.joint(poses, 16) - knuckle)

    origin, span = hand(0)
    for kind, base in enumerate(BASES):
        if base in (0, 11):  # These two original glove patterns are intact.
            continue
        target, length = hand(kind)
        for donor, lod in zip(cast.figures[2][0], cast.figures[2][kind]):
            pair = details.subset(donor[0], glove(donor[0]))
            side = np.where(pair.joint[:, 0, None] <= 8, (-1, 1, 1), (1, 1, 1))
            pair.xyz[:] = (pair.xyz - origin*side)*(length/span) + target*side
            prune(lod[0], glove(lod[0]))
            trim = details.Trim(lod[0])
            trim.append(pair)
            trim.flush()


def oral_coordinates(cast):
    """Measure each face's oral cavity relative to the upper lip.

    The inner wall already has a separate UV island and a full set of skin
    weights. On this otherwise unused island U carries signed height.
    Split vertices on the rim follow the exact same expression as their
    neighbour on the textured lip. V stores the lip's U as its fractional
    part, and its distance to the centre line as a 1/8192 unit integer.
    """
    for people in cast.figures:
        for lods in people:
            head = lods[0][0]
            seam = np.argmin(((head.uv-[.40198,.49963])**2).sum(axis=1))
            level = head.xyz[seam,1]
            if abs(head.xyz[seam,0]) > .01 or head.joint[seam,0] != 4:
                raise ValueError('Missing upper lip seam')
            # The original mesh has no teeth. Fit a small curved surface
            # just inside the rim. It occludes the rear of the head even at
            # maximum opening and when seen from an oblique angle.
            top = (head.uv[:,0] > .398) & (head.uv[:,0] <= .4054)
            top &= (head.slot == SKIN) & (abs(head.uv[:,1]-.49962) < .024)
            span = np.linspace(-.032, .032, 13)
            tissue = head.xyz[top]
            curve = np.polyfit(tissue[:,0].astype(float),tissue[:,2].astype(float),2)
            inside = np.polyval(curve,span)-.0058
            for surfaces in lods[:2]:
                m = surfaces[0]
                u,v = m.uv.T
                cavity = (m.slot == SKIN) & (m.joint[:,0] == 4) & (u > .94)
                cavity &= (v > .61) & (v < .76) & (m.xyz[:,2] > .077)
                cavity &= (abs(m.xyz[:,0]) < .05) & (abs(m.xyz[:,1]-level) < .053)
                if cavity.sum() < 14:
                    raise ValueError('Missing oral cavity')
                rim = (m.slot == SKIN) & (m.joint[:,0] == 4) & (u > .38)
                rim &= (u < .43) & (abs(v-.49962) < .05)
                edges = {tuple(m.xyz[k]): k for k in np.flatnonzero(rim)}
                m.uv[cavity,0] = 2.+4.*(m.xyz[cavity,1]-level)
                m.uv[cavity,1] = -1.
                for k in np.flatnonzero(cavity):
                    edge = edges.get(tuple(m.xyz[k]))
                    if edge is None:
                        continue
                    x,y = m.uv[edge]
                    m.uv[k,1] = 1+round(abs(float(y)-.49962)*8192)+float(x)
                trim = details.Trim(m)
                vertices = [[x,level+y,z] for x,z in zip(span,inside) for y in (-.016,.009)]
                coords = [[2.+y*4.,-1.] for x in span for y in (-.016,.009)]
                tri = [[j,j+1,j+2] for j in range(0,24,2)]
                tri += [[j+2,j+1,j+3] for j in range(0,24,2)]
                trim.put(vertices, np.tile((0,0,1.),(26,1)), tri, SKIN, 4, coords, 138)
                trim.flush()


def build(src):
    cast = expand(src)
    fit_gloves(cast)
    wardrobe(cast)
    for season, people in enumerate(cast.figures):
        for kind, lods in enumerate(people):
            near = lods[0][0]
            cornea = near.xyz[near.slot==EYE].astype(float)
            eye = cornea.mean(0)
            eye[0] = 0.
            scale = np.abs(cornea[:,0]).mean()/.033
            height = float(cast.height[kind])
            knuckle = cast.poses[season, kind, -1, 0, 1, :3].copy()
            for detail, surfaces in enumerate(lods):
                if kind==27:
                    fit_bob(src,surfaces,season,detail,eye,scale)
                for part, mesh in enumerate(surfaces):
                    if part==0 and kind in (17,22) and season<2:
                        prune(mesh, mesh.slot==INNER)
                    face_shape(mesh, kind, eye, scale)
                    hair_style(mesh, kind, season, eye, scale)
                    if part == 0:
                        relax_hands(mesh,kind,knuckle)
                        tailor(mesh,kind,season,height)
                        body_shape(mesh,kind,height)
                        finish(mesh,kind,season,height,detail,eye,scale)
                details.features(cast,src,kind,BASES[kind],season,detail,height)
                details.seal_palms(surfaces[0])
            if kind<23:
                details.feet(lods[0][0],cast.poses[season,kind])
            details.lap(lods[0][0],cast.poses[season,kind])
    tailoring.finish(cast,MALE,RUNNERS,SENIORS)
    distance.finish(cast,prune)
    oral_coordinates(cast)
    relief.finish(cast,warp,smooth)
    return cast


def validate(cast):
    if len(cast.height)!=len(BASES) or not np.isfinite(cast.poses).all():
        raise ValueError('Bad PED4 pose data')
    if not np.all((cast.height>1.2)&(cast.height<2.)) or not np.all(cast.stride>0.):
        raise ValueError('Bad PED4 body dimensions')
    if not cast.umbrellas or cast.dyes.shape!=(len(BASES),16,16,4):
        raise ValueError('Missing PED4 umbrella data or incorrect palette dimensions')
    sets = cast.dyes[:,:,[TOP,LEGS],:3].reshape(-1,6)
    if len(np.unique(sets,axis=0))!=len(sets):
        raise ValueError('Duplicate upper/lower clothing set')
    for slot in (TOP,LEGS,EXTRA):
        if any(len(np.unique(row[:,slot,:3],axis=0))!=16 for row in cast.dyes):
            raise ValueError('Expected sixteen distinct colours per garment')
    counts = np.zeros((3, len(BASES), 3), int)
    sole_bounds = np.zeros(3)
    for s, people in enumerate(cast.figures):
        for i, lods in enumerate(people):
            near = lods[0][0]
            distance.check_shell(lods[2][0],near)
            relief.folk_shoes.check(near,s==2)
            if not ((near.slot==EYE).any() and (near.slot==details.LASH).any()):
                raise ValueError(f'Check eyes of character {i} in season {s}')
            for d, surfaces in enumerate(lods):
                if next(details.palm_gaps(surfaces[0]),None) is not None:
                    raise ValueError(f'Open palm surface for {i}, season {s}, LOD {d}')
                if i<23:
                    m = surfaces[0]
                    for sign in (-1,1):
                        shoe = details.shoe_vertices(m,sign)
                        # Match the four skin weights of the vertex shader on
                        # the two soles for every frame of the idle sit cycle.
                        rows = cast.poses[s,i,82:99,:,1][:,m.joint[shoe]]
                        y = (m.xyz[shoe][None,:,None,:]*rows[:,:,:,:3]).sum(3)+rows[:,:,:,3]
                        contact = ((y*m.weight[shoe]).sum(2)/255.).min(1)
                        if contact.min()<-.001 or contact.max()>.009:
                            raise ValueError(f'Seated sole check failed for {i}, season {s}, LOD {d}')
                        sole_bounds[d] = max(sole_bounds[d],contact.max())
                for mesh in surfaces:
                    n = len(mesh.xyz)
                    assert n and mesh.tri.min()>=0 and mesh.tri.max()<n
                    assert [a.dtype for a in vars(mesh).values()]==[np.dtype(x) for x in
                            ('<f4','<f4','<f4','<f4','u1','u1','u1','<i4')]
                    assert mesh.weight.sum(1).min()==mesh.weight.sum(1).max()==255
                    assert mesh.joint.max() < 25
                    assert np.isfinite(mesh.xyz).all() and np.isfinite(mesh.normal).all()
                    assert np.isfinite(mesh.uv).all() and np.isfinite(mesh.mat).all()
                    assert mesh.xyz[:,1].min()>-.035 and mesh.xyz[:,1].max()<2.3
                    assert (abs(mesh.xyz[:,[0,2]])<.64).all()
                    counts[s,i,d]+=len(mesh.tri)
    print('Maximum seated adult sole clearance in mm',np.round(1000*sole_bounds,2))
    if not (np.diff(counts,axis=2)<0).all():
        raise ValueError('Each successive detail level must reduce the triangle count')
    print('Triangles per LOD, median',np.median(counts,axis=(0,1)).astype(int),
          'max',counts.max(axis=(0,1)),flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path,nargs='?',help='Original PED4 produced by tools/folk.py')
    parser.add_argument('--check',action='store_true',help='Validate an expanded PED4 without rewriting it')
    parser.add_argument('--out',type=Path,default=OUT)
    options = parser.parse_args()
    if options.check:
        source = options.source or options.out
        validate(Crowd.load(source))
        print(len(BASES),'residents,',source.stat().st_size,'bytes')
        return
    if options.source is None:
        parser.error('Specify the path to the unmodified 14-character PED4.')
    if options.source.resolve()==options.out.resolve():
        parser.error('Please keep the 14-character input separately from the result.')
    data = build(Crowd.load(options.source))
    validate(data)
    data.write(options.out)
    print(len(BASES),'residents,',options.out.stat().st_size,'bytes')


if __name__ == '__main__':
    main()

