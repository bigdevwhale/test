"""Cut extra garments to the animated bodies in pedestrians.bin.

Run python -B tools/folk_layers.py after rebuilding PED4. No source OBJ files
or external assets are needed. Slot 14 is reserved for these pieces. Distances
in a pattern are fractions of the person's actual stature. Output retains the
ordinary 4 joints and opaque surface. Distant variants omit fine hardware.
"""
import argparse
from pathlib import Path
from math import pi
import struct
import zlib

import numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

if __package__:
    from .folk_cast import Crowd, OUT
    from .folk_prints import stencils
else:
    from folk_cast import Crowd, OUT
    from folk_prints import stencils

RESULT = Path(OUT).with_name('wardrobe.bin')
# Match summer_cut() in walker_drape.gdshaderinc. The base garments are still
# worn alone on some of the colourways.
OVERSHIRT = (1, 8, 15, 20)
KNIT = (2, 4, 7, 9, 10, 13, 14, 19, 21)
HOOD = (3, 12, 24, 26)
POLO = (0, 5, 6, 16, 18)
SKIRT = (6, 7, 9, 18, 19)
SLING = (5, 7, 10, 16, 19, 21)
CARGO = (0, 1, 3, 8, 12, 15, 20, 22, 23, 24, 25, 26, 27)


def norm(x):
    return x / np.maximum(1e-8, np.linalg.norm(x, axis=-1, keepdims=True))


def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3-2*t)


def pack_w(w):
    # Stable sort so ties (both sides at the centre of the shirt) give
    # identical results across platforms.
    joint = np.argsort(-w, axis=1, kind='stable')[:, :4]
    rel = np.take_along_axis(w, joint, axis=1)
    assert np.min(rel[:, 0]) > 0
    q = np.rint(rel*255/rel.sum(axis=1, keepdims=True)).astype(int)
    q[:, 0] += 255-q.sum(axis=1)
    return joint.astype('u1'), q.astype('u1')


class Pattern:
    def __init__(self, base, person, height, pivot, lod):
        self.k, self.h, self.lod = person, float(height), lod
        self.base = base
        self.neck = pivot/height
        self.offset = 0
        self.pieces, self.indices = [], []
        self.xyz = base.xyz.astype(float)/height
        self.normal = norm(base.normal.astype(float))
        self.base_ao = base.shade[:, 0]/255.
        self.weights = np.zeros((len(base.slot), 24))
        for j, w in zip(base.joint.T, base.weight.T):
            np.add.at(self.weights, (np.arange(len(base.slot)), j), w/255.)
        self.arm = self.weights[:, [6, 7, 8, 14, 15, 16]].sum(axis=1)
        shirt = (base.slot == 2) & (base.mat[:, 0] >= 0)
        self.tri = base.tri[shirt[base.tri].all(axis=1)].astype(int)
        leg = (base.slot == 4) & (base.mat[:, 0] >= 0)
        self.legs = base.tri[leg[base.tri].all(axis=1)].astype(int)
        # The button strip and rolled shirt collar should emerge over the
        # edge of the knit. Exclude these separate UV islands from the cut.
        if self.k in KNIT+OVERSHIRT:
            graph = coo_matrix((np.ones(self.tri.size), (self.tri.ravel(),
                               self.tri[:, [1, 2, 0]].ravel())),
                               shape=(len(shirt), len(shirt)))
            islands = connected_components(graph, directed=False)[1]
            bodies = []
            for island in np.unique(islands[shirt]):
                xyz = self.xyz[islands == island]
                if np.min(np.abs(xyz[:, 0])) < .059 and np.ptp(xyz[:, 1]) > .12:
                    bodies.append(island)
            self.tri = self.tri[np.isin(islands[self.tri[:, 0]], bodies)]
        # 2D texture-space projection of the FRONT of the actual shirt. Avoid
        # hitting the far side of the sleeve or the rolled inside of the collar.
        self.set_front(self.xyz, self.weights, self.tri)

    def set_front(self, xyz, weights, faces):
        self.rest, self.skin = xyz, weights
        top = xyz[:, 2] > .006
        faces = np.asarray(faces)
        faces = faces[top[faces].all(axis=1)]
        self.lookup = np.unique(faces)
        self.tree = cKDTree(xyz[self.lookup, :2])
        polys = xyz[faces]
        bases = polys[:, :2, :2]-polys[:, 2:, :2]
        valid = np.abs(np.linalg.det(bases)) > 1e-10
        self.inv = np.linalg.inv(bases[valid])
        self.origin = polys[valid, 2, :2]
        self.front_faces = faces[valid]

    def project(self, xy):
        delta = xy[:, None, :]-self.origin[None, :, :]
        uv = np.einsum('nli,lij->nlj', delta, self.inv)
        bary = np.concatenate((uv, 1.-uv.sum(axis=2, keepdims=True)), axis=2)
        depth = np.einsum('nli,li->nl', bary, self.rest[self.front_faces, 2])
        depth[bary.min(axis=2) < -1e-7] = -1.
        best = depth.argmax(axis=1)
        rows = np.arange(len(xy))
        ids = self.front_faces[best]
        w = bary[rows, best]
        misses = depth[rows, best] < 0
        if misses.any():
            d, j = self.tree.query(xy[misses], k=3)
            ids[misses] = self.lookup[j]
            a = 1./np.maximum(1e-7, d*d)
            w[misses] = a/a.sum(axis=1, keepdims=True)
        z = (self.rest[ids, 2]*w).sum(axis=1)
        skin = np.einsum('ni,nij->nj', w, self.skin[ids])
        return np.column_stack((xy, z)), skin

    def piece(self, tag, pts, normal, weights, uv, tri, ao=.95, prop=0, edge=0):
        n = len(pts)
        if not n:
            return
        tri = np.asarray(tri).reshape(-1, 3)
        p0, p1, p2 = pts[tri].transpose((1, 0, 2))
        area = np.cross(p1-p0, p2-p0)
        flip = ((normal[tri].sum(axis=1)*area).sum(axis=1) > 0)
        tri[flip] = tri[flip, ::-1]
        tri = tri[np.linalg.norm(area, axis=1) > 1e-11]
        assert np.isfinite(pts).all() and np.min(np.linalg.norm(normal, axis=1)) > .9
        joint, weight = pack_w(weights)
        params = np.full((n, 4), self.h-1.1)
        params[:, 0], params[:, 1], params[:, 3] = ao, prop, edge
        params = np.rint(np.clip(params, 0., 1.)*255.).astype('u1')
        arrays = (pts*self.h, normal, uv, np.tile((tag, 14.), (n, 1)), joint, weight, params)
        self.pieces.append(arrays)
        self.indices.append(tri+self.offset)
        self.offset += n

    def surface(self, tag, nu, nv, shape, out=(0, 0, 1), loop=False):
        """Rectangular patches, tubes and bends. shape returns rest positions,
        rig weights, contact shade and an optional edge coordinate."""
        u, v = np.meshgrid(np.linspace(0, 1, nu+1), np.linspace(0, 1, nv+1))
        uv = np.column_stack((u.ravel(), v.ravel()))
        pts, weights, ao, prop, edge = shape(*uv.T)
        grid = pts.reshape(nv+1, nu+1, 3)
        if loop:
            grid[:, -1] = grid[:, 0]
            joints = weights.reshape(nv+1, nu+1, -1)
            joints[:, -1] = joints[:, 0]
        dv, du = np.gradient(grid, axis=(0, 1))
        if loop:
            du[:, 0] = du[:, -1] = (grid[:, 1]-grid[:, -2])*.5
        normals = norm(np.cross(du, dv).reshape(-1, 3))
        if isinstance(out, str):
            # For a full roll the average normal vanishes. Orient from
            # each point's own radius, not the almost-zero vector sum.
            if out == 'braid':
                ray = (grid-grid[:, :-1].mean(axis=1, keepdims=True)).reshape(-1, 3)
            else:
                ray = pts.copy()
                ray[:, 1] = 0.
                ray[:, 2] -= self.neck[2]
                if out == 'lining':
                    ray *= -1
            facing = np.sum(normals*norm(ray), axis=1).mean()
            assert abs(facing) > .21
        else:
            facing = np.dot(normals.mean(axis=0), out)
        if facing < 0:
            normals *= -1.
        idx = np.arange(len(pts)).reshape(nv+1, nu+1)[:-1, :-1].ravel()
        tri = np.array([[0, 1, nu+2], [nu+2, nu+1, 0]])+idx[:, None, None]
        self.piece(tag, pts, normals, weights, uv, tri, ao, prop, edge)

    def settle(self, x, y, relief):
        pts, weights = self.project(np.column_stack((x, y)))
        pts[:, 2] += relief
        return pts, weights

    def tab(self, x, y, relief, radius=.0041, tag=6):
        """Pressed metal fastener. The button and its shank share a skin."""
        if self.lod:
            return
        p, w = self.settle([x], [y], relief)
        def cap(u, v):
            angle = 2*pi*u
            r = radius*(1.-.91*v*v)
            delta = np.stack((r*np.sin(angle), r*np.cos(angle), .0015*v), axis=1)
            return p+delta, np.repeat(w, len(u), axis=0), .58+.42*v, v, 0
        self.surface(tag, 7, 2, cap, loop=True)

    def front_edges(self, open_front):
        """Two separate facings on a light overshirt or a ribbed cardigan.
        The back and the entire sleeve now share the main panel of the shirt.
        Use the same opening as layer_under() on both detail levels."""
        woman = self.k in (8, 20)
        if open_front:
            low = .538 if woman else .555
            high = .803 if woman else .815
        else:
            low = .585 if self.k in SKIRT else .552 if self.k in (10, 21) else .523
            high = .791

        def edge(y, side):
            if open_front:
                curve = .012+.011*smooth(.718, .793, y)+.005*smooth(.619, .54, y)
                curve += side*.0024*np.sin(y*42.+self.k)
                return curve
            # The curved ends meet at the button stand. The two sides lie
            # one over the other along the closed part of the cardigan.
            apex = .722 if self.k in (4, 9, 14) else .695
            return -.001-.005*smooth(apex+.013, apex-.009, y)+.383*np.maximum(0., y-apex)

        width = .013 if open_front else .018
        for side in (-1, 1):
            def turn(u, v):
                y = low+v*(high-low)
                x = side*(edge(y, side)+width*u)
                # Round the inside edge and stitch down the outer one.
                depth = .002+.0032*np.sin(pi*u)+.0033*(1.-u)**2
                if not open_front:
                    depth += (.0027 if side == 1 else .0003)+.0023*smooth(.73, .79, y)
                p, w = self.settle(x, y, depth)
                return p, w, .71+.25*smooth(.0, .42, u), u, v
            self.surface(1 if open_front else 10, 3 if self.lod else 6,
                         12 if self.lod else 24, turn)
            if open_front:
                def inside(u, v):
                    y = low+v*(high-low)
                    x = side*(edge(y, side)+.0018*(u-1.))
                    return (*self.settle(x, y, -.0015+.0068*u), .4+.45*u, u, v)
                self.surface(9, 1, 12 if self.lod else 24, inside, out=(-side, 0, 0))
        cap_y = .774 if open_front else .692
        for y in np.arange(low+.021, cap_y, .043):
            x = -edge(y, -1)-.0065 if open_front else .0012
            self.tab(x, y, .0067 if open_front else .0092, .0032 if open_front else .0041)

    def boundary(self, slot):
        """Open edges after welding coincident UV islands. Map each corner
        back to its original vertex to preserve its exact animation weights."""
        base = self.base
        valid = (base.slot == slot) & (base.mat[:, 0] >= 0)
        t = base.tri[valid[base.tri].all(axis=1)]
        _, first, remap = np.unique(base.xyz.round(5), axis=0, return_index=True, return_inverse=True)
        edges = np.vstack((t[:, :2], t[:, 1:], t[:, ::2]))
        edges = np.sort(remap.ravel()[edges], axis=1)
        edges, use = np.unique(edges, axis=0, return_counts=True)
        return first[edges[use == 1]]

    def turned_cuffs(self):
        """Roll the original short-sleeve turnback over its outside surface.
        In cross-section it curves away from the cotton and then folds in."""
        edges = self.boundary(2)
        x, y, _ = self.xyz.T
        woman = self.k in (8, 20)
        for side in (-1, 1):
            mask = (side*x > .047) & (self.arm > .34) & (y < (.748 if woman else .791))
            rim = edges[mask[edges].all(axis=1)]
            ids, inverse = np.unique(rim, return_inverse=True)
            n = len(ids)
            if n < 4:
                continue
            pts = self.xyz[ids]
            centre = (pts.max(axis=0)+pts.min(axis=0))*.5
            out = pts-centre
            out[:, 1] = 0.
            out = norm(out)
            section = ((-.0064, -.004), (-.0082, .001), (-.0068, .0048),
                       (-.001, .0053), (.008, .0051), (.011, .0058), (.012, -.0011))
            if self.lod:
                section = (section[0], section[2], section[4], section[6])
            rings, normals = [], []
            for s, d in section:
                turn = pts+out*d
                turn[:, 1] += s
                turn[:, 0] -= side*.096*s
                rings.append(turn)
                normals.append(norm(out+(0., -.69 if s < -.0069 else .67 if s > .010 else .0, .0)))
            a, b = inverse.reshape(-1, 2).T
            faces = np.vstack((np.stack((a, b, a+n), axis=1), np.stack((a+n, b, b+n), axis=1)))
            tris = np.vstack([faces+j*n for j in range(len(rings)-1)])
            u = (np.arctan2(out[:, 0], out[:, 2])/(2*pi)) % 1.
            v = np.linspace(0., 1., len(rings))
            uv = np.column_stack((np.tile(u, len(v)), np.repeat(v, n)))
            w = np.tile(self.weights[ids], (len(rings), 1))
            self.piece(2, np.vstack(rings), np.vstack(normals), w, uv, tris, .67+.28*uv[:, 1])

    def forearms(self):
        """The old long-sleeve cast ends at the wrist. Extend each actual
        open wrist loop into the shirt, joining the exact boundary vertices
        to a new oval cross-section. The sleeve can now slide up over it."""
        edges = self.boundary(0)
        woman = self.k in (7, 9, 10, 19, 21)
        x, y, z = self.xyz.T
        for side in (-1, 1):
            valid = (side*x > .066) & (y > .484) & (y < .602) & (self.arm > .78)
            rim = edges[valid[edges].all(axis=1)]
            ids, inverse = np.unique(rim, return_inverse=True)
            assert len(ids) >= 3, (self.k, self.lod, side, len(ids))
            wrist = self.xyz[ids]
            centre = (wrist.min(axis=0)+wrist.max(axis=0))*.5
            v = np.maximum(.532, wrist[:, 1])
            wrist_y = np.median(v)
            centre[2] += .18*(centre[1]-wrist_y)
            # Find this particular elbow, allowing for different limb lengths,
            # posture, stature and left/right asymmetry.
            under = (self.base.slot == 2) & (side*x > .078) & (self.arm > .64)
            under &= np.abs(y-.63) < (.039 if self.lod else .021)
            sleeve = self.xyz[under]
            shoulder = .5*(sleeve.max(axis=0)+sleeve.min(axis=0))
            count = 10 if self.lod else 18
            theta = np.arange(count)*(2.*pi/count)
            start_y = max(wrist[:, 1])+.007
            reach = np.linspace(start_y, .662, 4 if self.lod else 8)
            ring_normals = np.stack((np.sin(theta), np.zeros(count), np.cos(theta)), axis=1)
            rings, rigging, normals = [wrist], [self.weights[ids]], [self.normal[ids]]
            offset = len(wrist)
            radius = [np.zeros((offset, 2))]
            for level in reach:
                t = (level-wrist_y)/(.63-wrist_y)
                axis = centre+(shoulder-centre)*t
                axis[1] = level
                # Radius and ulna run alongside one another at the wrist.
                # The belly of the forearm sits a little below the elbow.
                bulk = smooth(.0, .977, t)
                ascent = smooth(.72, 1.37, t)
                rx = .0136+(.0054 if woman else .0067)*bulk-.0011*ascent
                rz = .0156+(.0041 if woman else .0057)*bulk-.0013*ascent
                ring = axis+ring_normals*(rx, 0., rz)
                ring[:, 2] += .0007*np.cos(2.*theta+.23)
                rings.append(ring)
                radius.append((ring-axis)[:, [0, 2]])
                normals.append(norm(ring_normals+(0., -.088*(1.-bulk), 0.)))
                w = np.zeros((count, 24))
                upper = 6 if side > 0 else 14
                w[:, upper] = .72*smooth(.611, .674, level)
                w[:, upper+1] = 1.-w[:, upper]
                rigging.append(w)
            # A wrist loop can have 5–16 vertices at different levels. Bridge
            # every free edge once, even when its endpoints share an angle.
            faces = []
            turn = np.arctan2(wrist[:, 0]-centre[0], wrist[:, 2]-centre[2])
            nearest = np.rint(turn*count/(2*pi)).astype(int) % count
            for i, j in inverse.reshape(-1, 2):
                start, end = nearest[i], nearest[j]
                delta = (end-start+count//2) % count-count//2
                faces.append((i, j, offset+end))
                step = 1 if delta >= 0 else -1
                for a in range(start, start+delta, step):
                    faces.append((i, offset+a % count, offset+(a+step) % count))
            for layer in range(len(reach)-1):
                for a in range(count):
                    i = offset+layer*count+a
                    j = offset+layer*count+(a+1) % count
                    faces.extend(((i, j, i+count), (i+count, j, j+count)))
            pts = np.vstack(rings)
            # The neutral skin atlas patch can also store the local section
            # radius. Use it to tuck the hidden end under each raised cuff.
            texcoord = .875+np.vstack(radius)
            age = self.base.shade[ids[0], 3]/255.
            layer = self.base.mat[ids[0], 0]/255.
            ao = .981-.32*smooth(.596, .652, pts[:, 1])
            ao[:offset] = self.base_ao[ids]
            self.piece(18, pts, np.vstack(normals), np.vstack(rigging),
                       texcoord, faces, ao, layer, age)

    def collar(self, open_front):
        """A shaped stand and its two folded points. Lift the roll away
        from the shoulder and allow the two leaves to lie differently."""
        woman = self.k in (5, 6, 8, 18, 20)
        cy, cz = self.neck[1]-(.058 if woman else .046), self.neck[2]
        rise = .019 if woman else .021
        r = .038 if woman else .043
        top = .153 if open_front else .022
        def rail(angle, v):
            front = .5+.5*np.cos(angle)
            x = np.sin(angle)*(r+.0081*(1.-v)+.0032*np.sin(v*pi))
            z = cz+(.046-.0036*v)*np.cos(angle)
            # A buttoned collar parts in a shallow V above the top button.
            notch = 0. if open_front else .010*front**24*(.35+.65*v)
            y = cy+.001-.025*front+v*rise+.005*np.cos(angle*2.)-notch
            p = np.column_stack((x, y, z))
            w = np.zeros((len(v), 24))
            w[:, 3] = .45+.40*v
            w[:, 5] = .28*(1.-v)*(x > 0)
            w[:, 13] = .28*(1.-v)*(x < 0)
            w[:, 2] = 1.-w.sum(axis=1)
            return p, w
        # The leaves start on the same rail as the upper edge of the
        # stand, then fold out and down to two asymmetric points.
        def stand(u, v):
            angle = (top+(2.-2*top)*u)*pi
            p, w = rail(angle, v)
            return p, w, .71+.26*v, v, 0
        self.surface(3, 10 if self.lod else 20, 2 if self.lod else 4, stand, out='neck')
        for side in (-1, 1):
            def leaf(u, v):
                start, sw = rail(side*(top+(.557-top)*u)*pi, np.ones_like(v))
                x = side*((.032 if open_front else .019)+(.029 if open_front else .034)*u)
                y = cy-(.059 if open_front else .053)+.041*u+.0025*side
                p, w = self.settle(x, y, .012 if open_front else .0057)
                p = (1.-v[:, None])*start+v[:, None]*p
                p[:, 0] += .0057*side*np.sin(pi*v)
                p[:, 1] += .0057*np.sin(pi*v)*u
                p[:, 2] += (.018 if open_front else .012)*np.sin(pi*v)
                skin = (1.-v[:, None])*sw+v[:, None]*w
                return p, skin, .82+.154*u-.074*v, u, v
            self.surface(4, 4 if self.lod else 7, 4 if self.lod else 8, leaf)
        if not open_front:
            def placket(u, v):
                x = (u-.5)*.0145
                y = cy-.113+.104*v
                return (*self.settle(x, y, .004+.0016*np.sin(pi*u)), .81+.17*u, u, v)
            self.surface(5, 2 if self.lod else 4, 6 if self.lod else 10, placket)
            for i in range(3):
                self.tab(.0006, cy-.094+.031*i, .006, .00345)

    def overshirt(self):
        woman = self.k in (8, 20)
        self.collar(True)
        self.front_edges(True)
        self.turned_cuffs()
        for side in (-1, 1):
            if self.k in (15, 20) and side < 0:
                continue
            # Two pockets, box pleats, flap with a pointed end, central
            # button. Their upper edges sit parallel to the yoke.
            xc, yc = (.049 if woman else .052), (.741 if woman else .746)
            width = .037 if woman else .044
            def pocket(u, v):
                x = side*(xc+width*(u-.5)*(1.-.089*smooth(.125, .0, v)))
                y = yc-.061*(1.-v)-.0038*(1.-2.*np.abs(u-.5))*(1.-v)
                bulge = np.sin(u*pi)*np.sin(v*pi)
                return (*self.settle(x, y, .0038+.0026*bulge), .74+.24*bulge, u, v)
            self.surface(7, 4 if self.lod else 8, 4 if self.lod else 8, pocket)
            def flap(u, v):
                x = side*(xc+width*1.034*(u-.5))
                y = yc+.003-v*(.016+.009*(1.-2.*np.abs(u-.5)))
                return (*self.settle(x, y, .0067+.004*v), .83+.14*v, u, v)
            if self.k in (1, 8):
                self.surface(8, 4 if self.lod else 6, 2 if self.lod else 3, flap)
                self.tab(xc*side, yc-.0105, .0102, .0036)

    def hoodie(self):
        # The hood has an open rolled mouth above the nape, two cloth folds
        # and a hollow lining, then falls down the shoulder blades. The fold
        # is parametrised across each shoulder for a clean centre-back dart.
        y0, z0 = self.neck[1]-.024, self.neck[2]-.003
        def cowl(u, v):
            angle = (.015+u*1.97)*pi
            front = .5+.5*np.cos(angle)
            back = 1.-front
            # The neck roll is compact. A second, broader curve arches
            # over the shoulders, with its point resting on the back.
            pleat = np.sin(12.*v+3.1*angle)
            lift = np.sin(pi*v)
            edge = np.sin(2.44*pi*v)*np.exp(-2.*v)
            radius = .047+.0255*lift+.0142*v+.0053*edge
            radius += .005*lift*pleat
            x = np.sin(angle)*radius
            x += np.sign(x)*.0008*front**6*(.96-.19*v)
            z = z0+(.051+.019*v+.025*lift+.0078*edge)*np.cos(angle)
            z += lift*(.004*pleat*np.cos(angle)-.0083*front**2)
            z -= .014*back**3+(.012+.0104*v)*front**4
            y = y0-.037*front**2+.0054*np.sin(angle*2.7+.3)*back
            y += .0135*edge+.008*lift-v*(.019+.127*back**3+.003*front)
            y += .0047*lift*np.cos(angle*5.2)
            y += .006*back**2*smooth(.87, 1., v)
            z += .006*smooth(.88, 1., v)*back
            pts = np.column_stack((x, y, z))
            w = np.zeros((len(u), 24))
            w[:, 3] = .34*(1.-v)
            w[:, 5] = .32*(x > 0)*np.sin(angle)**2
            w[:, 13] = .32*(x < 0)*np.sin(angle)**2
            w[:, 2] = 1.-w.sum(axis=1)
            ao = .51+.42*smooth(.0, .28, v)-.29*smooth(.73, 1., v)
            return pts, w, ao, v, back
        self.surface(11, 17 if self.lod else 38, 6 if self.lod else 13, cowl,
                     out='neck')
        def lining(u, v):
            a, w, _, _, back = cowl(u, np.ones_like(v))
            b, *_ = cowl(u, np.zeros_like(v))
            p = a*(1.-v[:, None])+b*v[:, None]
            p[:, 2] += .023*np.sin(v*pi)*back
            p[:, 1] -= .018*np.sin(v*pi)
            return p, w, .42-.16*np.sin(v*pi), v, back
        self.surface(12, 17 if self.lod else 38, 2 if self.lod else 5, lining, out='lining')
        def patch(u, v):
            sides = smooth(.18, .86, v)
            x = (u-.5)*(.145-.053*sides)
            y = .550+.089*v-.004*np.cos(u*2.*pi)
            z = .0045+.005*np.sin(u*pi)*np.sin(v*pi)+.0023*sides
            return (*self.settle(x, y, z), .80+.16*np.sin(u*pi), u, v)
        self.surface(13, 7 if self.lod else 14, 5 if self.lod else 9, patch)
        for side in (-1, 1):
            # Two cords of unequal length. Distance from the eyelet becomes
            # the pendulum weight in the vertex shader.
            def draw(u, v, tip=False):
                t = 2*pi*u
                progress = .925+.075*v if tip else .926*v
                x = side*(.017+.003*progress+.0027*np.sin(progress*4.8+side))
                y = y0-.047-(.098+.009*side)*progress
                depth = .0123-.003*progress+.0037*np.sin(progress*pi)+.011*(1.-smooth(.0,.32,progress))
                pts, w = self.settle(x, y, depth)
                r = .00196 if tip else .00156
                pts[:, 0] += r*np.sin(t)
                pts[:, 2] += r*np.cos(t)
                return pts, w, .88+.10*progress, progress, v
            if not self.lod:
                self.surface(14, 6, 12, draw, out='braid', loop=True)
                self.surface(15, 6, 2, lambda u,v:draw(u, v, True), out='braid', loop=True)
                self.tab(side*.017, y0-.047, .0225, .0045, 6)

    def waistband(self):
        """Tailor the belt on the skirt, before posing. Unwrap the region
        around the waist in polar coordinates and raycast from the spine
        through the outer layer. The buckle and keeper have their own rims."""
        base = self.base
        elevation = .574
        centre_z = .012
        angle = np.arctan2(self.xyz[:, 0], self.xyz[:, 2]-centre_z)
        radius = np.hypot(self.xyz[:, 0], self.xyz[:, 2]-centre_z)
        chart = np.column_stack((angle, self.xyz[:, 1], radius))
        valid = (base.slot == 4) & (self.xyz[:, 1] > .441)
        faces = base.tri[valid[base.tri].all(axis=1)]
        # Split the chart on the back by unwrapping any crossing faces
        # and duplicating just enough of each edge to meet its neighbour.
        flip = np.ptp(angle[faces], axis=1) > pi
        seam = faces[flip]
        faces = faces[~flip]
        right, left = chart.copy(), chart.copy()
        right[angle < 0, 0] += 2*pi
        left[angle > 0, 0] -= 2*pi
        charts = np.vstack((chart, right, left))
        # Match arc length and height in the fallback near the top edge.
        # One radian there spans roughly 7.5 percent of a person's height.
        charts[:, 0] *= .075
        all_faces = np.vstack((faces, seam+len(chart), seam+len(chart)*2))
        self.set_front(charts, np.tile(self.weights, (3, 1)), all_faces)

        def at(a, y, d):
            p, w = self.settle(a*.075, y, d)
            r = p[:, 2]
            return np.column_stack((np.sin(a)*r, y, np.cos(a)*r+centre_z)), w

        def band(u, v):
            a = pi*(2*u-1.)
            y = elevation+.020*(v-.5)+.0010*np.sin(2*a+.5)
            d = .0036+.0010*np.sin(v*pi)
            if self.k in SLING:
                d -= .0016*smooth(-.065, -.62, a)*smooth(-2., -1., a)
            return (*at(a, y, d), .78+.18*np.sin(v*pi), u, v)

        def buckle(u, v):
            angle = 2*pi*u
            sx, sy = np.cos(angle), np.sin(angle)
            x = np.sign(sx)*np.abs(sx)**.37*(.013-.0034*v)
            y = np.sign(sy)*np.abs(sy)**.37*(.0118-.0032*v)
            return (*at(x*13.8, y+elevation, .0068+.0012*np.sin(pi*v)),
                    .84+.12*np.sin(pi*v), u, v)

        def keeper(u, v):
            theta = -.318+.064*(u-.5)
            y = elevation+.0235*(v-.5)
            relief = .0024+.0036*smooth(.0, .146, np.minimum(v, 1.-v))
            return (*at(theta, y, relief), .81+.11*np.sin(pi*u), u, v)

        self.surface(19, 26 if self.lod else 52, 2 if self.lod else 5,
                     band, out='neck', loop=True)
        self.surface(20, 12 if self.lod else 24, 1 if self.lod else 3,
                     buckle, loop=True)
        self.surface(21, 2 if self.lod else 4, 4 if self.lod else 8, keeper)

    def skirt_panels(self):
        """Close the old pleat openings across the underside of the skirt.
        The waistband still follows its original fit. Below the hip use
        smooth flared gores with a rolled lower edge, all in one chart.
        Reuse the material of the PED4 skirt, including its seated pose."""
        n = 34 if self.lod else 64
        m = 12 if self.lod else 23
        low = .245 if self.k == 9 else .305 if self.k in (7, 19) else .296
        centre = .012

        def skirt(u, v):
            angle = pi*(2*u-1.)
            sx, cz = np.sin(angle), np.cos(angle)
            # Sample only the upper part of the existing panel. The split
            # seam below it is precisely the part we are replacing.
            row = np.rint(v*m)
            t = np.maximum(0., row-2)/(m-2)
            y = low+(.578-low)*t
            ref_y = np.maximum(y, .491)
            ring = np.stack((angle*.075, ref_y), axis=1)
            points, weights = [], []
            for start in range(0, len(ring), 64):
                point, rig = self.project(ring[start:start+64])
                points.append(point)
                weights.append(rig)
            r = np.vstack(points)[:, 2]
            w = np.vstack(weights)
            # Use a periodic stencil so the last point on the back has
            # exactly the same normal, position and weights as the first.
            radius = r.reshape(m+1, n+1)[:, :-1]
            for _ in range(2 if self.lod else 4):
                radius = .6*radius+.2*(np.roll(radius, -1, 1)+np.roll(radius, 1, 1))
            radius = np.hstack((radius, radius[:, :1])).ravel()
            wide = self.k in (6, 9, 18)
            rx = (.133 if self.k == 9 else .126 if wide else .116)
            rz = .089 if self.k == 9 else .083 if wide else .079
            # Less fabric in front than over the seat. The lower edge
            # hangs in a gentle oval instead of reproducing the hips.
            base = 1./np.sqrt((sx/rx)**2+(cz/rz)**2)
            room = smooth(.495, low, y)
            radius = radius*(1.-room)+room*base
            radius += .0017+.00088*np.sin(angle*5.+3.*y)
            radius += .0046*smooth(.298, .371, y)*smooth(.487, .436, y)
            radius += room*(.0042*np.sin(7.*angle+y*4.8)+.0023*np.sin(11.*angle-y*3.1))
            radius -= .0016*(row == 0)+.0004*(row == 1)
            radius -= .0025*smooth(.533, .565, y)
            y += room*(.0028*np.sin(5.*angle+.7)+.0021*np.sin(7.*angle+y))
            # Bevel only the lower edge so the two sides can still slide
            # around a bent calf without turning an internal strip out.
            y -= .0047*(row == 0)+.0032*(row == 1)
            p = np.column_stack((sx*radius, y, centre+cz*radius))
            # The seat and outer panels turn with the thighs. The fabric
            # spanning the two knees is a continuous blend down the middle.
            direct = smooth(.544, .455, y)
            carried = .926+.034*cz*cz
            left = smooth(-.566, .566, sx)
            blend = np.zeros_like(w)
            blend[:, 0] = 1.-carried
            blend[:, 9] = carried*left
            blend[:, 17] = carried*(1.-left)
            w = w*(1.-direct[:, None])+blend*direct[:, None]
            shade = .989-.144*smooth(.544, .582, y)-.205*(row < 2)
            return p, w, shade, 5./255., smooth(low, low+.041, y)

        self.surface(22, n, m, skirt, out='neck', loop=True)
        self.pieces[-1][3][:] = (-1., 4.)

    def cargo(self):
        # A bellows patch over each outer thigh. Sample the actual side
        # of the pant leg and store the local seam coordinates separately.
        for side in (-1, 1):
            yz = self.xyz[:, [2, 1, 0]].copy()
            yz[:, 2] *= side
            self.set_front(yz, self.weights, self.legs)

            def pressed(z, y, depth):
                p, w = self.settle(z, y, depth)
                p = p[:, [2, 1, 0]]
                p[:, 0] *= side
                return p, w

            def bellows(u, v):
                z = .014+.070*(u-.5)*(1.-.089*smooth(.104, .0, v))
                y = .330+.081*v+.003*(u-.5)
                lip = smooth(.0, .13, np.minimum.reduce([u, 1.-u, v]))
                dart = smooth(.034, .154, np.abs(u-.5))
                d = .0018+lip*(.0063+.0056*dart)
                p, w = pressed(z, y, d)
                return p, w, .58+.25*lip+.13*dart, u, v

            def flap(u, v):
                z = .014+.073*(u-.5)
                y = .417+.003*(u-.5)-(.018+.006*(1.-abs(u*2.-1.)))*v
                d = -.0012+.0195*smooth(.0, .5, v)
                p, w = pressed(z, y, d)
                return p, w, .88+.10*v, u, v
            self.surface(16, 4 if self.lod else 8, 5 if self.lod else 8, bellows, out=(side, 0, 0))
            self.surface(17, 4 if self.lod else 8, 3 if self.lod else 5, flap, out=(side, 0, 0))

    def bake(self):
        if self.k in OVERSHIRT:
            self.overshirt()
        elif self.k in KNIT:
            self.front_edges(False)
            self.forearms()
        elif self.k in POLO:
            self.collar(False)
        elif self.k in HOOD:
            self.hoodie()
        if self.k in SKIRT:
            self.waistband()
        if self.k in CARGO:
            self.cargo()
        if self.k in SKIRT:
            # Last in the block. The loader replaces the old skirt faces
            # only when there is a complete new shell at this level.
            self.skirt_panels()
        if self.offset == 0:
            return bytes(12)
        arrays = [np.vstack(rows) for rows in zip(*self.pieces)]
        raw = b''.join(x.astype('<f4' if i < 4 else 'u1').tobytes() for i, x in enumerate(arrays))
        idx = np.vstack(self.indices).astype('<i4')
        assert len(raw) == 52*self.offset and idx.max() < self.offset
        payload = zlib.compress(raw+idx.tobytes(), 7)
        return struct.pack('<3I', self.offset, idx.size, len(payload))+payload


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true',
                        help='compare the new garment data to WRD3 without writing files')
    args = parser.parse_args()
    crowd = Crowd.load(OUT)
    artwork = stencils()
    content = [struct.pack('<4sIII', b'WRD3', len(crowd.height), 2, len(artwork)), artwork]
    for k, height in enumerate(crowd.height):
        pivot = crowd.poses[0, k, -1].reshape(-1)[:3]
        counts = []
        for lod in (0, 1):
            # Cuffs and wrists are cut directly from each level's boundary.
            base = crowd.figures[0][k][lod][0]
            cut = Pattern(base, k, height, pivot, lod)
            content.append(cut.bake())
            counts.append(cut.offset)
        print('%2d  %5d + %5d vertices' % (k, *counts))
    data = b''.join(content)
    if args.check:
        if not RESULT.is_file() or RESULT.read_bytes() != data:
            parser.error('wardrobe.bin has changed. Run tools/folk_layers.py to rebuild.')
        print(RESULT, len(data), 'bytes verified')
        return
    tmp = RESULT.with_suffix('.part')
    tmp.write_bytes(data)
    tmp.replace(RESULT)
    print(RESULT, RESULT.stat().st_size)


if __name__ == '__main__':
    main()
