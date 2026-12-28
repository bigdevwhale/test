"""Everyday pedestrians on the CC0 MakeHuman base. Writes data/pedestrians.bin.

usage: LN_FOLK=<sources> python tools/folk.py
Faces are invented mixtures of shape sliders. Run folk_paint.py first.
"""
import math
import struct
import sys
import numpy as np
from PIL import Image
import folk_gait as gait
import folk_lod as lod
import folk_paint as paint
import folk_source as s
import folk_wear as wear
from folk_source import BONES, ID

OUT = s.Path(__file__).resolve().parents[1]/'data'
DATA = s.Path(s.os.environ.get('LN_FOLK_OUT', OUT/'pedestrians.bin'))
SKIN, HAIR, TOP, SECOND, LEGS, SHOES, EXTRA, INNER, TRIM, EYE, METAL, LEATHER = range(12)
PLAIN = -1.                          # no texture, only the dye
CLOTH = {n: i for i, n in enumerate(paint.CLOTH)}
_cache = {}


def once(key, make):
    if key not in _cache:
        _cache[key] = make()
    return _cache[key]


def normals(p, t):
    f = np.cross(p[t[:, 1]]-p[t[:, 0]], p[t[:, 2]]-p[t[:, 0]])
    n = np.zeros_like(p)
    for j in range(3):
        np.add.at(n, t[:, j], f)
    return n/np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1.e-12)


def hemmed(p, w, q, uv, thick=.035, deep=.11):
    """Fold every open edge of a garment inwards: cloth has a thickness."""
    t = np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    n = normals(p, t)
    edge = np.stack([q, np.roll(q, -1, 1)], -1).reshape(-1, 2)
    euv = np.stack([uv, np.roll(uv, -1, 1)], 2).reshape(-1, 2, 2)
    centre = np.repeat(p[q].mean(1), 4, 0)
    _, inv, cnt = np.unique(np.sort(edge, 1), axis=0, return_inverse=True, return_counts=True)
    rim = cnt[inv.ravel()] == 1
    edge, euv, centre = edge[rim], euv[rim], centre[rim]
    ids, inv = np.unique(edge, return_inverse=True)
    inv = inv.reshape(-1, 2)
    back = np.zeros((len(ids), 3))
    for j in range(2):
        np.add.at(back, inv[:, j], centre-p[edge].mean(1))
    back /= np.maximum(np.linalg.norm(back, axis=1, keepdims=True), 1.e-9)
    first = len(p)
    k = len(ids)
    one = p[ids]-n[ids]*thick
    two = one+back*deep-n[ids]*.05
    pts = np.concatenate([p, one, two])
    ww = np.concatenate([w, w[ids], w[ids]])
    a, b = edge[:, 0], edge[:, 1]
    c, d = inv[:, 0]+first, inv[:, 1]+first
    s1 = np.stack([b, a, c, d], 1)
    s2 = np.stack([d, c, c+k, d+k], 1)
    u = np.stack([euv[:, 1], euv[:, 0], euv[:, 0], euv[:, 1]], 1)
    return pts, ww, np.vstack([q, s1, s2]), np.concatenate([uv, u, u]), first


class Part:
    """Points with weights, and corners (point, u, v) of its triangles."""
    def __init__(self, p, w, quads, uv, layer, slot, kind):
        self.p, self.w = p, w
        self.layer, self.slot, self.kind = float(layer), float(slot), kind
        corner = np.concatenate([quads.reshape(-1, 1).astype(float), np.round(uv.reshape(-1, 2), 5)], 1)
        u, inv = np.unique(corner, axis=0, return_inverse=True)
        inv = inv.reshape(quads.shape)
        self.wedge = u[:, 0].astype(int)
        self.uv = u[:, 1:]
        self.t = np.vstack([inv[:, [0, 1, 2]], inv[:, [0, 2, 3]]]) if quads.shape[1] == 4 else inv
        a, b, c = (self.wedge[self.t[:, j]] for j in range(3))
        self.t = self.t[(a != b) & (b != c) & (a != c)]
        self.n = None
        self.lining = None
        self.loose = False                   # hangs clear of the legs, see walk_clear
        self.any = np.zeros(len(p), int)          # some corner of every point
        self.any[self.wedge] = np.arange(len(self.wedge))


# A rested expression: the plain macro shapes frown and press the lips.
U = 'expression/units/caucasian/'
CALM = {U+'eyebrows-left-inner-up': .12, U+'eyebrows-right-inner-up': .12, U+'mouth-corner-puller': .20,
        'mouth/mouth-angles-up': .55, 'eyebrows/eyebrows-trans-up': .25, 'mouth/mouth-lowerlip-volume-incr': .2}


# Softer bones of the face for all women and children.
SOFT = {'chin/chin-bones-decr': .8, 'chin/chin-width-decr': .55, 'chin/chin-prominent-decr': .25, 'chin/chin-height-decr': .25,
        'eyebrows/eyebrows-trans-up': .45, 'eyebrows/eyebrows-trans-backward': .30, 'eyes/*-eye-scale-incr': .25,
        'mouth/mouth-lowerlip-volume-incr': .35, 'nose/nose-scale-horiz-decr': .25, 'nose/nose-volume-decr': .20}
CHILD = {'head/head-age-decr': .45, 'head/head-round': .45, 'cheek/*-cheek-volume-incr': .55, 'cheek/*-cheek-bones-decr': .35,
         'nose/nose-scale-vert-decr': .45, 'nose/nose-scale-depth-decr': .45, 'nose/nose-point-up': .35, 'nose/nose-hump-decr': .4,
         'eyes/*-eye-scale-incr': .45, 'chin/chin-height-decr': .40, 'forehead/forehead-trans-forward': .2}


class Body:
    def __init__(self, spec):
        self.spec = spec
        self.base = once('base', s.base)
        self.sk, self.raw = once('rig', s.rig)
        shape = s.macro(*spec['macro'], cup=spec.get('cup', .5), asian=spec.get('asian', .1))
        soft = {**(SOFT if spec['macro'][0] < .5 or spec.get('child') else {}), **(CHILD if spec.get('child') else {})}
        for k, a in {**CALM, **soft, **spec.get('face', {})}.items():
            for side in (('l-', 'r-') if k.split('/')[1][:2] == '*-' else ('',)):
                shape[k.replace('*-', side)] = a
        self.v, self.missing = s.shape(self.base['coord'], shape)
        self.W = once('raw', self.raw_weights)
        self.names = list(self.sk['bones'])
        self.proportions(spec.get('heads', 7.4), spec.get('span', .200 if spec['macro'][0] > .5 else .184))
        self.pose()

    def proportions(self, heads, span):
        """Height in heads, and the distance of the shoulder joints as a share of the height."""
        v = self.v
        body = np.unique(self.base['fvert'][self.base['names'] == 'body'])
        k = self.collect(self.W)
        head = k[:, ID['head']]
        at = lambda n: s.joint(self.sk, v, self.sk['bones'][n]['head'])
        # Shoulders come in with everything that hangs on them.
        tall = np.ptp(v[body, 1])
        a, low = at('upperarm01.L'), at('spine02')
        side = max(0., a[0]-span*tall/2)
        arm = np.clip(sum(k[:, ID[n]] for n in ('clavL', 'armL', 'foreL', 'handL', 'clavR', 'armR', 'foreR', 'handR')), 0, 1)
        x = np.abs(v[:, 0])
        chest = wear.ramp(v[:, 1], low[1]-1., a[1]-.6)*wear.ramp(x, .35, a[0])*(v[:, 1] < a[1]+1.2)*(1-head)
        v[:, 0] -= np.sign(v[:, 0])*side*np.maximum(np.where(x > a[0]*.8, arm, 0.), chest)
        # The head grows from the top of the neck.
        skull = body[head[body] > .6]
        front = skull[v[skull, 2] > np.percentile(v[skull, 2], 70)]
        size = v[body, 1].max()-v[front, 1].min()
        k2 = (tall-size)/(size*(heads-1.))
        pivot = at('neck03')
        grow = np.clip(head+.5*k[:, ID['neck']], 0, 1)*(k2-1.)
        v += (v-pivot)*grow[:, None]

    def raw_weights(self):
        names = list(self.sk['bones'])
        w = np.zeros((len(self.base['coord']), len(names)), np.float32)
        for i, k in enumerate(names):
            a = np.array(self.raw.get(k, []))
            if len(a):
                w[a[:, 0].astype(int), i] = a[:, 1]
        # Helper geometry inherits the nearest skin, so any garment can use it.
        have = w.sum(1) > 1.e-6
        from scipy.spatial import cKDTree
        c = self.base['coord']
        src = np.nonzero(have)[0]
        _, j = cKDTree(c[src]).query(c[~have])
        w[~have] = w[src[j]]
        return w/w.sum(1, keepdims=True)

    def pose(self):
        """Lower the arms and bring the feet under the hips once, offline."""
        sk, v = self.sk, self.v
        head = {n: s.joint(sk, v, b['head']) for n, b in sk['bones'].items()}
        tail = {n: s.joint(sk, v, b['tail']) for n, b in sk['bones'].items()}
        M = {}
        extra = {}

        def solve(n):
            if n in M:
                return M[n]
            par = sk['bones'][n]['parent']
            R, t = solve(par) if par else (np.eye(3), np.zeros(3))
            at = R@head[n]+t
            if n in extra:
                R = extra[n](R, at)@R
            M[n] = (R, at-R@head[n])
            return M[n]

        def side(e, q):
            def toward(n, end, goal, share=1.):
                goal = np.array(goal, float)
                goal /= np.linalg.norm(goal)

                def f(R, at, a=head[n], b=end):
                    d = R@(b-a)
                    d /= np.linalg.norm(d)
                    g = goal if share == 1. else d+(goal-d)*share
                    return gait.align(d, g)
                extra[n] = f
            toward('shoulder01'+q, head['upperarm01'+q], (e*.90, -.42, -.02), .5)
            toward('upperarm01'+q, head['lowerarm01'+q], (e*.150, -.985, -.05))
            toward('lowerarm01'+q, head['wrist'+q], (e*.060, -.970, .235))
            wrist, knuckle = head['wrist'+q], head['finger3-1'+q]
            thumb = head['finger1-2'+q]

            def twist(part):
                def f(R, at):
                    axis = R@(wrist-head['lowerarm01'+q])
                    axis /= np.linalg.norm(axis)
                    d = R@(thumb-wrist)
                    d -= axis*(axis@d)
                    g = np.array([-e*.42, 0., 1.])
                    g -= axis*(axis@g)
                    a = math.atan2(axis@np.cross(d, g), d@g)
                    return gait.rot(axis, a*part)
                return f
            first = extra['lowerarm01'+q]

            def fore(R, at, first=first, tw=twist(.35)):
                r = first(R, at)
                return tw(r@R, at)@r
            extra['lowerarm01'+q] = fore
            extra['lowerarm02'+q] = twist(.6)

            def palm(R, at, tw=twist(1.)):
                r = tw(R, at)
                d = r@R@(knuckle-wrist)
                return gait.align(d, np.array([e*.02, -.985, .17]))@r
            extra['wrist'+q] = palm
            across = head['finger2-1'+q]-head['finger5-1'+q]
            for k in range(2, 6):
                for j, a in enumerate((.38, .62, .40)):
                    n = f'finger{k}-{j+1}'+q

                    def curl(R, at, a=-a*(.78+.11*k)*e, fan=(k-3.2)*.022*e if j == 0 else 0., n=n):
                        ax = R@across
                        out = np.cross(ax, R@(tail[n]-head[n]))
                        return gait.rot(ax, a)@gait.rot(out, fan)
                    extra[n] = curl
            toward('finger1-1'+q, head['finger1-2'+q], (-e*.16, -.95, .30), .75)
            toward('upperleg01'+q, head['lowerleg01'+q], (-e*.030, -1., .012))
            toward('lowerleg01'+q, head['foot'+q], (-e*.004, -1., -.035))
            toe = head['toe3-1'+q]

            def sole(R, at, n='foot'+q):
                d = R@(toe-head[n])
                yaw = math.atan2(d[0], d[2])
                goal = toe-head[n]
                flat = np.array([math.sin(e*.0)*np.hypot(goal[0], goal[2]), goal[1], np.hypot(goal[0], goal[2])])
                up = R@np.array([0., 1., 0.])

                def basis(f, u):
                    x = np.cross(u, f)
                    x /= np.linalg.norm(x)
                    return np.stack([x, np.cross(f/np.linalg.norm(f), x), f/np.linalg.norm(f)], 1)
                return basis(flat, np.array([0., 1., 0.]))@basis(d, up).T
            extra['foot'+q] = sole
        side(1., '.L')
        side(-1., '.R')
        for n in sk['bones']:
            solve(n)
        self.RA = np.stack([M[n][0] for n in self.names])
        self.TA = np.stack([M[n][1] for n in self.names])
        at = {n: M[n][0]@head[n]+M[n][1] for n in self.names}
        end = {n: M[n][0]@tail[n]+M[n][1] for n in self.names}
        j = {}
        j['hips'] = np.array([0., (at['upperleg01.L'][1]+at['upperleg01.R'][1])/2, at['upperleg01.L'][2]])
        j['waist'] = at['spine04']
        j['chest'] = at['spine02']
        j['neck'] = at['neck01']
        j['head'] = at['neck03']
        for q in 'LR':
            for a, b in (('clav', 'clavicle'), ('arm', 'upperarm01'), ('fore', 'lowerarm01'), ('hand', 'wrist'),
                         ('leg', 'upperleg01'), ('shin', 'lowerleg01'), ('foot', 'foot'), ('toe', 'toe3-1')):
                j[a+q] = at[f'{b}.{q}']
        self.joints = j
        self.tip = end['head']
        self.knuckle = {q: (at[f'finger2-1.{q}']+at[f'finger4-1.{q}'])/2 for q in 'LR'}
        # A handle lies across the palm below the knuckles.
        self.grip = {q: self.knuckle[q]+[(-.30 if q == 'L' else .30), .05, 0.] for q in 'LR'}

    def skin(self, p, w):
        a = np.einsum('nb,bij->nij', w, self.RA)
        return np.einsum('nij,nj->ni', a, p)+w@self.TA

    def collect(self, w):
        out = np.zeros((len(w), len(BONES)))
        for i, n in enumerate(self.names):
            out[:, ID[s.collect(n)]] += w[:, i]
        return out

    def fitted(self, kind, name, file=None):
        m = once((kind, name), lambda: s.cloth(kind, name, file))
        p = s.fit(m, self.v)
        w = np.einsum('ij,ijk->ik', np.clip(m['bary'], 0, None), self.W[m['ref']])
        w /= np.maximum(w.sum(1, keepdims=True), 1.e-9)
        return m, p, w


def flip(uv):
    uv = uv.copy()
    uv[..., 1] = 1.-uv[..., 1]
    return uv


def skin_uv(uv):
    """Source sheet coordinates (v down) to the packed layer."""
    q = uv*2048.
    out = np.empty_like(q)
    head = (q[..., 0].min(1) >= 1300) & (q[..., 1].max(1) < 1756)
    hand = ~head & (q[..., 1].min(1) >= 1640) & (q[..., 0].min(1) > 734)
    for sel, (x, y, w, h, sx, sy, sw, sh) in ((head, paint.HEAD), (hand, paint.HANDS), (~head & ~hand, paint.BODY)):
        lo = np.array([sx, sy])
        size = np.array([sw, sh])
        out[sel] = ((np.clip(q[sel], lo+1, lo+size-2)-lo)/size*[w, h]+[x, y])/paint.SIZE
    return out


class Figure:
    def __init__(self, spec, season=0):
        self.spec = spec
        self.body = b = Body(spec)
        self.parts = []
        self.dead = np.zeros(len(b.v), bool)
        self.hull = []                       # outer surface in the source pose: points, normals
        self.above = None                    # trousers stay below this height
        self.bald = False                    # hair is tucked away under a kerchief
        self.rim = None                      # headwear: hair stays below this plane
        look = {**spec, **spec['looks'][season]} if 'looks' in spec else spec
        self.look = look
        # Outer garments first: they tell how much of the inner ones is seen.
        for item in look['wear']:
            if callable(getattr(wear, item[0], None)):
                getattr(wear, item[0])(self, **item[1])
            else:
                self.dress(*item)
        self.shoe(look['shoes'])
        self.flesh()
        self.eyes()
        self.hair(spec['hair'])
        self.settle()

    def add(self, p, w, quads, uv, layer, slot, kind):
        b = self.body
        self.parts.append(Part(b.skin(p, w), b.collect(w), quads, uv, layer, slot, kind))
        return self.parts[-1]

    def dress(self, suit, piece, slot, ease=0.):
        """One connected piece of a suit, by its size order or 'low'/'high'."""
        b = self.body
        m, p, w = b.fitted('clothes', suit)
        lab = once(('lab', suit), lambda: paint.components(m))
        ids = [k for k in np.unique(lab) if (lab == k).sum() > 40]
        ids.sort(key=lambda k: p[m['fvert'][lab == k]][..., 1].mean())
        want = {'low': ids[:1], 'high': ids[-1:], 'all': ids}.get(piece) or [ids[int(piece)]]
        for k in want:
            f = lab == k
            q = m['fvert'][f]
            if ease:
                t = np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
                p = p+normals(p, t)*ease
            uv = flip(m['texco'][m['fuvs'][f]])
            if slot == LEGS and self.above is not None:
                near = p[q][..., 1].min(1) < self.above
                q, uv = q[near], uv[near]
            t = np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
            used = np.unique(q)
            self.hull.append((p[used], normals(p, t)[used]))
            p2, w2, q2, uv2, first = hemmed(p, w, q, uv)
            part = self.add(p2, w2, q2, uv2, CLOTH[suit], slot, 'cloth')
            part.lining = np.arange(first, len(p2))
            if slot in (TOP, SECOND, EXTRA):
                self.relax(part)
            y = p[np.unique(q), 1]
            dead = m['dead']
            yy = b.v[dead, 1]
            self.dead[dead[(yy > y.min()-.02) & (yy < y.max()+.02)]] = True
            part.span = (y.min(), y.max())

    def relax(self, part, rounds=14, reach=1.35):
        """Sleeves cut for raised arms leave a corner on the shoulder. Let the cloth settle."""
        j = self.body.joints
        t = part.wedge[part.t]
        e = np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
        e = np.vstack([e, e[:, ::-1]])
        n = np.maximum(np.bincount(e[:, 0], minlength=len(part.p)), 1)
        mask = np.zeros(len(part.p))
        for q in 'LR':
            c = j['arm'+q]+[0., .10, 0.]
            d = np.linalg.norm((part.p-c)*[1., .85, 1.], axis=1)
            mask = np.maximum(mask, np.clip((reach-d)/.7, 0, 1))
        rim = np.bincount(e[:, 0], minlength=len(part.p)) < 7
        mask[rim] *= .35
        for i in range(rounds):
            mean = np.stack([np.bincount(e[:, 0], part.p[e[:, 1], k], len(part.p)) for k in range(3)], 1)/n[:, None]
            part.p = part.p+(mean-part.p)*(mask*(.62 if i % 2 == 0 else -.38))[:, None]
        # Never under the skin of the shoulder.
        from scipy.spatial import cKDTree
        b = self.body
        q = b.base['fvert'][b.base['names'] == 'body']
        used = np.unique(q)
        v = b.skin(b.v, b.W)
        nn = normals(v, np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))[used]
        # The collar stays as it was cut.
        near = mask > .2
        near[part.lining] = False
        d, i = cKDTree(v[used]).query(part.p[near])
        high = ((part.p[near]-v[used][i])*nn[i]).sum(1)
        want = np.clip(high, .045, None)
        want = np.minimum(want, .08+.25*np.maximum(want-.08, 0.))
        # Pulling in stops short of the collar, keeping clear of the skin does not.
        side = np.clip((np.abs(part.p[near, 0])-j['armL'][0]*.62)/(j['armL'][0]*.22), 0, 1)
        move = np.clip(want-high, -.3, .3)
        part.p[near] += nn[i]*(np.where(move > 0, move, move*side)*np.clip((mask[near]-.2)/.3, 0, 1))[:, None]

    def shoe(self, name):
        b = self.body
        m, p, w = b.fitted('clothes', name)
        i = paint.SHOES.index(name)
        uv = flip(m['texco'][m['fuvs']])
        uv = np.clip(uv, .004, .996)*.5+np.array([i % 2, i//2])*.5
        q = m['fvert']
        lab = once(('lab', name), lambda: paint.components(m))
        keep = np.ones(len(q), bool)
        floor = p[:, 1].min()
        top = -99.
        for k in np.unique(lab):
            f = lab == k
            y = p[q[f]][..., 1]
            if y.min() > floor+.2 and y.max() > floor+1.3:
                keep[f] = False              # no separate socks
            else:
                top = max(top, y.max())
        w2 = np.zeros_like(w)
        for side, tag in ((1, '.L'), (-1, '.R')):
            sel = p[:, 0]*side > 0
            ball = s.joint(b.sk, b.v, b.sk['bones']['toe3-1'+tag]['head'])
            t = np.clip((p[:, 2]-ball[2]+.10)/.34, 0, 1)
            t = t*t*(3-2*t)
            up = np.clip((p[:, 1]-s.joint(b.sk, b.v, b.sk['bones']['foot'+tag]['head'])[1]-.05)/.5, 0, 1)
            w2[sel, b.names.index('foot'+tag)] = ((1-t)*(1-up))[sel]
            w2[sel, b.names.index('toe3-1'+tag)] = (t*(1-up))[sel]
            w2[sel, b.names.index('lowerleg02'+tag)] = up[sel]
        part = self.add(p, w2, q[keep], uv[keep], len(paint.SKINS), SHOES, 'shoe')
        hidden = m['dead']
        self.dead[hidden[b.v[hidden, 1] < top-.22]] = True
        self.sole = part

    def flesh(self):
        b = self.body
        base = b.base
        # Faces that straddle a neckline stay. Their hidden points sink a little.
        body = base['names'] == 'body'
        keep = body & ~self.dead[base['fvert']].all(1)
        q = base['fvert'][keep]
        t = base['fvert'][body]
        n = normals(b.v, np.vstack([t[:, [0, 1, 2]], t[:, [0, 2, 3]]]))
        flesh = b.v-n*np.where(self.dead, .05, 0.)[:, None]
        uv = skin_uv(flip(base['texco'][base['fuvs'][keep]]))
        self.face = self.add(flesh, b.W, q, uv, self.spec['skin'], SKIN, 'skin')

    def eyes(self):
        m, p, w = self.body.fitted('eyes', 'high-poly')
        uv = flip(m['texco'][m['fuvs']])
        art = once('eyeart', lambda: np.asarray(Image.open(s.ROOT/'mh/eyes/materials/brown_eye.png'))[..., 3])
        c = uv.mean(1)
        keep = art[(c[:, 1]*1023).astype(int) % 1024, (c[:, 0]*1023).astype(int) % 1024] > 128
        q = m['fvert'][keep]
        z = p[q][..., 2].mean(1)
        front = z > p[:, 2].max()-.16
        x, y, w0, h0 = paint.EYE
        uv = (uv[keep]*[w0-2, h0-2]+[x+1, y+1])/paint.SIZE
        head = np.zeros_like(w)
        head[:, self.body.names.index('head')] = 1.
        self.add(p, head, q[front], uv[front], self.spec['skin'], EYE, 'eye')

    def hair(self, name):
        b = self.body
        self.scalp = 0.
        if not name or self.bald:
            return
        m, p, w = b.fitted('hair', name)
        p = self.trim(p, name)
        # Long hair follows the shoulders a little, short hair only the head.
        k = np.clip((s.joint(b.sk, b.v, b.sk['bones']['neck03']['head'])[1]-p[:, 1])/1.6, 0, 1)
        w2 = np.zeros_like(w)
        w2[:, b.names.index('head')] = 1-k*.6
        w2[:, b.names.index('spine01')] = k*.6
        q, uv = m['fvert'], flip(m['texco'][m['fuvs']])
        if self.rim is not None:
            # Under a hat the hair lies flat on the head.
            from scipy.spatial import cKDTree
            skull = b.v[self.near_id]
            _, i = cKDTree(skull).query(p)
            k = self.rim(p)*np.clip((p[:, 1]-s.joint(b.sk, b.v, b.sk['bones']['neck03']['head'])[1]+.4)/.3, 0, 1)
            n = p-skull[i]
            p = p-n*(k*np.clip(1-.055/np.maximum(np.linalg.norm(n, axis=1), .055), 0, 1))[:, None]
        if self.hull and name in ('long01', 'ponytail01', 'bob01', 'bob02'):
            hull = wear.Hull(self)
            low = np.clip((s.joint(b.sk, b.v, b.sk['bones']['neck03']['head'])[1]-.25-p[:, 1])/.4, 0, 1)
            for _ in range(3):
                p = p+(hull.clear(p, .17, 14)-p)*low[:, None]
                p = p+(wear.smooth(p, q, 1, amount=.35)-p)*low[:, None]
            # Over a scarf the lock lies on its outer side.
            for _ in range(3):
                p = p+(hull.clear(p, .15, 40)-p)*low[:, None]
            for centre, y0, y1, far in getattr(self, 'wraps', ()):
                r = p-centre
                t = np.arctan2(r[:, 0], r[:, 2])
                size = np.hypot(r[:, 0], r[:, 2])
                out = np.interp(t % math.tau, np.linspace(0, math.tau, len(far)+1), np.r_[far, far[0]])+.06
                k = wear.ramp(p[:, 1], y0-.55, y0)*wear.ramp(-p[:, 1], -y1-.45, -y1)*wear.ramp(np.abs(t), 1.5, 2.1)
                k = k*np.maximum(out-size, 0)/np.maximum(size, .05)
                p = p+r*[1, 0, 1]*k[:, None]
        self.add(p, w2, q, uv, CLOTH[name], HAIR, 'hair')

    def trim(self, p, name):
        """Bring the hair closer to the skull and lift a fringe off the eyes."""
        from scipy.spatial import cKDTree
        b = self.body
        eye = s.joint(b.sk, b.v, b.sk['bones']['eye.L']['head'])
        skull = b.v[np.unique(b.base['fvert'][b.base['names'] == 'body'])]
        skull = skull[skull[:, 1] > eye[1]-1.4]
        flat = self.spec.get('flat', {'short01': .20, 'short02': .42, 'short03': .34, 'bob01': .25, 'bob02': .22}.get(name, .12))
        d, i = cKDTree(skull).query(p)
        k = flat*np.clip((d-.10)/.25, 0, 1)*np.clip((p[:, 1]-eye[1]+.5)/.6, 0, 1)
        p = p+(skull[i]-p)*k[:, None]
        # Everything in front of the face and below the brows moves up.
        line = eye[1]+self.spec.get('fringe', .40)
        front = np.clip((p[:, 2]-eye[2]+.12)/.22, 0, 1)*np.clip((.80-np.abs(p[:, 0]))/.16, 0, 1)
        low = np.minimum(p[:, 1]-line, 0)
        p[:, 1] -= low*front*.86
        return p

    def settle(self):
        """Metres, sole on the ground, hips above the origin."""
        b = self.body
        low = self.sole.p[self.sole.wedge, 1].min()
        o = self.origin = np.array([0., low, b.joints['hips'][2]])
        for x in self.parts:
            x.p = (x.p-o)/10.
            x.n = normals(x.p, x.wedge[x.t])
        self.joints = {k: (a-o)/10. for k, a in b.joints.items()}
        self.grip = {k: (a-o)/10. for k, a in b.grip.items()}
        self.knuckle = {k: (a-o)/10. for k, a in b.knuckle.items()}
        self.height = (b.tip-o)[1]/10.
        head = self.joints['head']+[0, .06, .012]
        for x in self.parts:
            if x.kind == 'hair':
                r = x.p-head
                r[:, 1] *= .8
                # Long strands face sideways, not the ground.
                r[:, 1] = np.maximum(r[:, 1], -.1*np.hypot(r[:, 0], r[:, 2]))
                r /= np.linalg.norm(r, axis=1, keepdims=True)
                n = x.n*np.where((x.n*r).sum(1) < 0, -1, 1)[:, None]
                n = .35*n+.65*r
                x.n = n/np.linalg.norm(n, axis=1, keepdims=True)
        p = self.sole.p[self.sole.wedge]
        p = p[(p[:, 0] > 0) & (p[:, 1] < .02)]
        a = self.joints['footL']
        self.foot = (a[2]-p[:, 2].min()-.012, self.joints['toeL'][2]-a[2]+.004,
                     p[:, 2].max()-self.joints['toeL'][2]-.022)

    # Levels of detail -------------------------------------------------------
    def level(self, goals, small=0, flat=False):
        out = []
        for x in self.parts:
            t, wedge = x.t, x.wedge
            if small and x.lining is not None:
                # The turned hem is for close views only.
                inner = np.zeros(len(x.p), bool)
                inner[x.lining] = True
                t = t[~inner[wedge[t]].any(1)]
            if x.kind == 'hair' and small:
                t = self.big_cards(x, small)
            goal = goals.get(x.kind, 10**9)
            if x.kind == 'cloth':
                share = len(x.t)/sum(len(y.t) for y in self.parts if y.kind == 'cloth')
                goal = int(goal*share)
            if len(t) > goal:
                w = None
                if x.kind == 'cloth' and (flat or small):
                    # Round shoulders carry the outline of a distant figure.
                    w = np.ones(len(x.p))
                    for q in 'LR':
                        w = np.maximum(w, 9.*(np.linalg.norm(x.p-self.joints['arm'+q], axis=1) < .13))
                if x.kind == 'skin':
                    # Faces keep more of their shape than arms and hands.
                    h = self.joints['head']
                    w = np.where((x.p[:, 1] > h[1]-.03) & (x.p[:, 2] > h[2]+.02), 16., 1.)
                    if flat:
                        # The neck keeps its outline down to the collar.
                        w[x.p[:, 1] > self.joints['neck'][1]-.02] = 12.
                if flat:
                    # Without textures the seams may close.
                    t, wedge = x.wedge[t], np.arange(len(x.p))
                t = lod.simplify(x.p, wedge, t, goal, w)
                if flat:
                    t = x.any[t]
            out.append((x, t))
        return out

    @staticmethod
    def big_cards(x, small):
        from scipy.sparse import coo_matrix
        from scipy.sparse.csgraph import connected_components
        a = x.wedge[x.t]
        g = coo_matrix((np.ones(len(a)*3), (a.ravel(), np.roll(a, 1, 1).ravel())), (len(x.p),)*2)
        _, lab = connected_components(g, False)
        l = lab[a[:, 0]]
        area = np.linalg.norm(np.cross(x.p[a[:, 1]]-x.p[a[:, 0]], x.p[a[:, 2]]-x.p[a[:, 0]]), axis=1)
        total = np.bincount(l, area)
        return x.t[total[l] > small*total.max()]

    def roots(self):
        """Share of hair on the skin close to the edge of the hairstyle."""
        from scipy.spatial import cKDTree
        hair = [x for x in self.parts if x.kind == 'hair']
        for x in self.parts:
            x.fuzz = np.zeros(len(x.p))
            if x.kind == 'skin' and hair:
                h = hair[0]
                # Only strands count, not the transparent rest of a card.
                a = once('strands', lambda: np.asarray(Image.open(__import__('pathlib').Path(__file__).resolve().parents[1]/'tex/folk_cloth.png').getchannel('A')))
                n = a.shape[1]//4
                y0, x0 = divmod(int(h.layer), 4)
                uv = h.uv[h.t].mean(1) % 1.
                full = a[(y0*n+uv[:, 1]*n).astype(int), (x0*n+uv[:, 0]*n).astype(int)] > 110
                mid = h.p[h.wedge[h.t]].mean(1)[full]
                d, _ = cKDTree(mid).query(x.p)
                above = np.clip((x.p[:, 1]-self.joints['neck'][1]-.03)/.03, 0, 1)
                x.fuzz = np.clip((.015-d)/.011, 0, 1)*above*.8

    def shade(self):
        """Occlusion by the own body, baked in the standing pose."""
        mid = self.level({'skin': 1500, 'cloth': 2200, 'hair': 700, 'shoe': 240, 'eye': 20}, .2)
        tri = np.concatenate([x.p[x.wedge[t]] for x, t in mid if x.kind != 'eye'])
        # Long strands reach into the coat and would leave a stain on it.
        firm = np.concatenate([x.p[x.wedge[t]] for x, t in mid if x.kind not in ('eye', 'hair')])
        k = np.arange(40)+.5
        r = np.sqrt(k/40)
        a = k*2.399963
        rays = np.stack([r*np.cos(a), r*np.sin(a), np.sqrt(1-r*r)], 1)
        self.roots()
        for x in self.parts:
            a = firm if x.kind == 'cloth' else tri
            x.ao = lod.occlusion(x.p.astype(float), x.n.astype(float), a[:, 0], a[:, 1], a[:, 2], rays, .30)
            if x.kind == 'skin':
                # Mouth and nose cavities see nothing outside.
                # The forehead under a tight fringe stays: hair is not opaque.
                q = x.wedge[x.t]
                x.t = x.t[(x.ao[q].max(1) > .035) | (x.p[q, 1].max(1) > self.height-.155)]
                x.ao = np.maximum(x.ao, .30)
            # Even out the samples along the surface.
            e = x.wedge[x.t]
            e = np.vstack([e[:, [0, 1]], e[:, [1, 2]], e[:, [2, 0]]])
            e = np.vstack([e, e[:, ::-1]])
            for _ in range(2):
                k = np.bincount(e[:, 0], minlength=len(x.p))
                x.ao = .4*x.ao+.6*np.where(k > 0, np.bincount(e[:, 0], x.ao[e[:, 1]], len(x.p))/np.maximum(k, 1), x.ao)
            if x.kind == 'eye':
                # The upper lid shades the ball.
                y = x.p[:, 1]
                r = np.ptp(y)/2
                k = (y-y.mean())/r
                x.ao = np.clip(.88-1.25*np.clip(k+.12, 0, 1), .28, .88)
            if x.lining is not None:
                x.ao[x.lining] *= .80 if x.loose else .45

    def arrays(self, level, flat=False):
        """[(opaque arrays), (hair arrays)] ready for the engine."""
        out = []
        for hairy in ((False, True) if not flat else (None,)):
            P, N, U, L, B, C, T = [], [], [], [], [], [], []
            off = 0
            for x, t in level:
                if hairy is not None and (x.kind == 'hair') != hairy:
                    continue
                used, inv = np.unique(t, return_inverse=True)
                inv = inv.reshape(t.shape)
                q = x.wedge[used]
                w = x.w[q]
                order = np.argsort(-w, 1)[:, :4]
                val = np.take_along_axis(w, order, 1)
                val[val < .02] = 0
                val /= val.sum(1, keepdims=True)
                k = np.floor(val*255+.5).astype(int)
                k[:, 0] += 255-k.sum(1)
                order[k == 0] = 0
                P.append(x.p[q])
                N.append(x.n[q])
                U.append(x.uv[used])
                L.append(np.tile([-2. if flat else x.layer, x.slot], (len(q), 1)))
                B.append(np.concatenate([order, k], 1).astype(np.uint8))
                c = np.zeros((len(q), 4))
                c[:, 0] = x.ao[q]
                if flat:
                    c[:, 1:] = self.flat_colour(x, used)
                else:
                    c[:, 1] = x.fuzz[q]
                C.append(np.clip(c*255+.5, 0, 255).astype(np.uint8))
                T.append(inv[:, ::-1]+off)          # clockwise for Godot
                off += len(q)
            if P:
                out.append([np.concatenate(a) for a in (P, N, U, L, B, C, T)])
        return out

    def flat_colour(self, x, used):
        """Texture average around a vertex, for the level without textures."""
        cloth = x.kind in ('cloth', 'hair')
        sheet = once('small'+str(cloth), lambda: small_layers('folk_cloth' if cloth else 'folk_skin'))
        a = sheet[int(x.layer)]
        n = a.shape[0]
        i = np.clip((x.uv[used] % 1.)*n, 0, n-1).astype(int)
        c = a[i[:, 1], i[:, 0]]
        if x.kind == 'hair':
            c = np.tile(np.median(a[a[..., 3] > .8], 0), (len(used), 1))
        if cloth:
            return np.stack([c[:, 0], c[:, 3] if x.kind == 'cloth' else c[:, 0]*0, c[:, 0]*0], 1)
        return c[:, :3]*(1-c[:, 3:]*.55)


def walk_clear(f, rows, margin=.016):
    """Widen coats, skirts and jackets where a leg would come through."""
    from scipy.spatial import cKDTree
    hip = f.joints['hips'][1]
    pose = [rows[i][:len(BONES)] for i in range(0, gait.WALK, 4)]+[rows[i][:len(BONES)] for i in (gait.WALK+1, gait.WALK+gait.STAND+2)]
    under = []
    for x in f.parts:
        if x.kind in ('skin', 'cloth') and not x.loose:
            used = np.unique(x.wedge[x.t])
            used = used[(x.p[used, 1] < hip+.10) & (x.p[used, 1] > .25) & (np.abs(x.p[used, 0]) < .24)]
            hand = x.w[used][:, [ID[k] for k in ('handL', 'handR', 'foreL', 'foreR')]].sum(1) if len(used) else np.zeros(0)
            used = used[hand < .3]
            legs = x.w[used][:, [ID[k] for k in ('legL', 'legR', 'shinL', 'shinR')]].sum(1) if len(used) else np.zeros(0)
            used = used[legs > .15]
            under.append((x.p[used], x.n[used], x.w[used]))
    # The whole leg pushes, also where it is never drawn, or the hem alone gives way.
    b = f.body
    q = b.base['fvert'][b.base['names'] == 'body']
    v = (b.skin(b.v, b.W)-f.origin)/10.
    nn = normals(v, np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))
    w = b.collect(b.W)
    used = np.unique(q)
    legs = w[used][:, [ID[k] for k in ('legL', 'legR', 'shinL', 'shinR')]].sum(1)
    used = used[(legs > .3) & (v[used, 1] < hip+.05) & (v[used, 1] > .25)]
    under.append((v[used]+nn[used]*.010, nn[used], w[used]))
    P, N, W = (np.concatenate([u[k] for u in under]) for k in range(3))
    for x in f.parts:
        if not x.loose:
            continue
        start = x.p.copy()
        reach = np.clip((hip+.08-x.p[:, 1])/.10, 0, 1)
        t = x.wedge[x.t]
        e = np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
        e = np.vstack([e, e[:, ::-1]])
        n = np.maximum(np.bincount(e[:, 0], minlength=len(x.p)), 1)
        for last in range(5):
            for m in pose:
                a = np.einsum('nb,bij->nij', W, m)
                Q = np.einsum('nij,nj->ni', a[..., :3], P)+a[..., 3]
                q = np.einsum('nij,nj->ni', a[..., :3], N)
                b = np.einsum('nb,bij->nij', x.w, m)
                p = np.einsum('nij,nj->ni', b[..., :3], x.p)+b[..., 3]
                d, i = cKDTree(Q).query(p, distance_upper_bound=.09)
                hit = np.isfinite(d)
                push = np.zeros_like(p)
                j = i[hit]
                deep = margin-((p[hit]-Q[j])*q[j]).sum(1)
                push[hit] = q[j]*np.clip(deep, 0, .05)[:, None]
                x.p = x.p+np.einsum('nij,ni->nj', b[..., :3], push)*reach[:, None]
            move = x.p-start
            for _ in range(16 if last < 4 else 5):
                mean = np.stack([np.bincount(e[:, 0], move[e[:, 1], k], len(move)) for k in range(3)], 1)/n[:, None]
                move = .4*move+.6*mean
            x.p = start+move
        moved = x.p-start
        if x.lining is not None:
            face = np.setdiff1d(np.arange(len(start)), x.lining)
            _, i = cKDTree(start[face]).query(start[x.lining])
            moved[x.lining] = moved[face[i]]
            x.p = start+moved
        x.n = normals(x.p, x.wedge[x.t])
        # Buttons and flaps follow the cloth below them.
        tree = cKDTree(start)
        for y in f.parts:
            if y.kind == 'cloth' and not y.loose and y.slot == TRIM or y.kind == 'cloth' and y.slot == EXTRA and not y.loose:
                d, i = tree.query(y.p)
                y.p = y.p+moved[i]*np.clip((.05-d)/.02, 0, 1)[:, None]*(y.w[:, [ID['legL'], ID['legR']]].sum(1) < .99)[:, None]


def small_layers(name):
    im = np.asarray(Image.open(paint.TEX/f'{name}.png'))
    rows, cols = im.shape[0]//1024, im.shape[1]//1024
    out = []
    for r in range(rows):
        for c in range(cols):
            a = im[r*1024:(r+1)*1024, c*1024:(c+1)*1024].astype(np.float32)/255.
            out.append(a.reshape(64, 16, 64, 16, 4).mean((1, 3)))
    return out


NEAR = {'skin': 6400, 'cloth': 7600, 'hair': 4200, 'shoe': 1500, 'eye': 260}
MID = {'skin': 1750, 'cloth': 1900, 'hair': 750, 'shoe': 300, 'eye': 24}
FAR = {'skin': 296, 'cloth': 284, 'hair': 116, 'shoe': 90, 'eye': 0}


def levels(f):
    f.shade()
    far = [(x, t) for x, t in f.level(FAR, .34, True) if x.kind != 'eye']
    return [f.arrays(f.level(NEAR)), f.arrays(f.level(MID, .10)), f.arrays(far, True)]


def write_mesh(f, groups):
    f.write(struct.pack('<I', len(groups)))
    for P, N, U, L, B, C, T in groups:
        f.write(struct.pack('<II', len(P), T.size))
        for a in (P, N, U, L):
            f.write(a.astype('<f4').tobytes())
        f.write(B[:, :4].tobytes())
        f.write(B[:, 4:].tobytes())
        f.write(C.tobytes())
        f.write(T.astype('<i4').tobytes())


# Every person: macro = gender, age, muscle, weight, height, proportions.
def tee(name, ease=0.):
    return (name, 'high', TOP, ease)


def trousers(name='male_casualsuit04', ease=0.):
    return (name, 'low', LEGS, ease)


HAT = dict(front=.42, back=-.32, gap=.075, fabric='wool', slot=INNER, cuff=.42)
CAP = dict(front=.55, back=.02, gap=.10, fabric=None, slot=INNER, visor=.62)
FLAT = dict(front=.46, back=.0, gap=.12, fabric='wool', slot=INNER, visor=.40, flat=.13)      # tweed cap
WARM = ('gloves', dict(slot=TRIM))
TIGHTS = ('leg', dict(low=0., high=.95, gap=.025, slot=TRIM))
BLACK, BROWN, WHITE, SPORT = 'shoes03', 'shoes01', 'shoes05', 'shoes06'


def look(shoes, *wear):
    return dict(shoes=shoes, wear=list(wear))


# Order inside a look: closed outer garments first, trousers after them.
PUFF = dict(gap=.33, straight=0.)                                  # short, gathered at the hem
PARKA = dict(hem=-1.0, gap=.27, fabric=None, box=.9, straight=1.)
OVERCOAT = dict(length=1.9, gap=.22, box=.8, straight=1., flare=.10)
SHAFT = ('leg', dict(low=.30, high=.95, gap=.025, slot=TRIM))      # tights above boots


def boot(high, **more):
    return ('boots', dict(high=high, **more))


ANKLE = boot(.24, gap=.06)

PEOPLE = [
    dict(name='Молодой мужчина', macro=(1., .54, .52, .46, .55, .62), asian=.10, skin=0, hair='short01', gait=dict(stride=1.),
         face={'head/head-oval': .55, 'nose/nose-scale-depth-decr': .55, 'nose/nose-point-up': .45, 'nose/nose-scale-vert-decr': .35,
               'nose/nose-width2-decr': .3, 'chin/chin-width-decr': .35, 'mouth/mouth-scale-horiz-incr': .25, 'eyes/*-eye-scale-incr': .25},
         looks=[look(SPORT, tee('male_casualsuit06'), trousers()),
                look(SPORT, ('shell', dict(hem=.25, gap=.15, fabric=None, box=.6)), ('hood', dict(fabric=None)), trousers()),
                look(BROWN, ('shell', dict(PUFF, hem=.45)), ('hood', {}), ('dome', HAT), WARM, trousers())]),
    dict(name='Худощавый парень', macro=(1., .47, .38, .28, .60, .60), asian=.02, skin=1, hair='short02', gait=dict(stride=1.04, arms=1.1),
         face={'head/head-rectangular': .75, 'head/head-fat-decr': .6, 'nose/nose-hump-incr': .60, 'nose/nose-scale-vert-incr': .45,
               'nose/nose-scale-depth-incr': .35, 'nose/nose-scale-horiz-decr': .4, 'chin/chin-height-incr': .5, 'chin/chin-width-decr': .5,
               'ears/*-ear-wing-incr': .6, 'cheek/*-cheek-volume-decr': .5, 'mouth/mouth-upperlip-volume-decr': .3},
         looks=[look(WHITE, tee('male_casualsuit04', .05), trousers()),
                look(WHITE, ('male_casualsuit05', '2', EXTRA), ('male_casualsuit05', '1', SECOND), trousers()),
                look(BLACK, ('shell', PARKA), ('hood', dict(up=True, fur=True, fabric=None)), ('pockets', dict(y=.75)), WARM, trousers())]),
    dict(name='Мужчина средних лет', macro=(1., .74, .46, .88, .50, .42), asian=.05, skin=2, hair='short04', gait=dict(stride=.96, sway=1.15, width=1.12),
         face={'head/head-round': .7, 'head/head-fat-incr': .65, 'cheek/*-cheek-volume-incr': .8, 'nose/nose-volume-incr': .55,
               'nose/nose-point-width-incr': .6, 'nose/nose-scale-horiz-incr': .5, 'chin/chin-prominent-decr': .4, 'chin/chin-height-decr': .3,
               'eyes/*-eye-bag-incr': .4, 'eyes/*-eye-scale-decr': .25},
         looks=[look(BROWN, tee('male_casualsuit03'), trousers()),
                look(BROWN, ('shell', dict(hem=.0, gap=.16, fabric=None, box=.8)), trousers()),
                look(BLACK, ('coat', OVERCOAT), ('scarf', dict(end=0)), ('dome', FLAT), WARM, trousers())]),
    dict(name='Крепкий мужчина', macro=(1., .63, .80, .64, .46, .5), asian=.55, skin=3, hair='short01', gait=dict(stride=.99, width=1.1, sway=1.1),
         face={'head/head-square': .8, 'chin/chin-bones-incr': .6, 'chin/chin-width-incr': .6, 'chin/chin-prominent-incr': .35, 'nose/nose-width1-incr': .4,
               'nose/nose-width3-incr': .6, 'nose/nose-flaring-incr': .4, 'nose/nose-curve-concave': .3, 'cheek/*-cheek-bones-incr': .65,
               'forehead/forehead-scale-vert-decr': .4, 'eyebrows/eyebrows-trans-down': .3},
         looks=[look(SPORT, tee('male_casualsuit02'), trousers()),
                look(BLACK, ('shell', dict(hem=-.45, gap=.24, fabric='wool', box=.55, zipper=TRIM)), trousers()),
                look(BLACK, ('shell', dict(PUFF, hem=-.15, straight=.8)), ('scarf', dict(end=0)), ('dome', dict(HAT, cuff=.5)), WARM, trousers())]),
    dict(name='Пожилой мужчина', macro=(1., .88, .40, .50, .42, .45), asian=.2, skin=4, hair='short04', gait=dict(stride=.80, stoop=.09, arms=.7, sway=1.2, lift=.75, bend=.006),
         face={'nose/nose-scale-vert-incr': .5, 'nose/nose-point-down': .5, 'nose/nose-volume-incr': .35, 'ears/*-ear-scale-incr': .6,
               'ears/*-ear-lobe-incr': .6, 'eyes/*-eye-bag-incr': .6, 'mouth/mouth-upperlip-volume-decr': .5, 'cheek/*-cheek-volume-decr': .4},
         looks=[look(BROWN, ('dome', FLAT), tee('male_casualsuit03'), trousers()),
                look(BLACK, ('dome', FLAT), ('shell', dict(hem=-.35, gap=.18, fabric='wool', box=.6, zipper=TRIM)), trousers()),
                look(BLACK, ('dome', dict(HAT, back=-.42, cuff=.5)), ('coat', dict(OVERCOAT, length=2.1, hem=.55, fabric=None, gap=.26)), ('scarf', dict(end=0)), WARM, trousers())]),
    dict(name='Девушка с хвостом', macro=(0., .52, .5, .46, .55, .58), asian=.12, skin=5, hair='ponytail01', gait=dict(stride=1.0, sway=1.25), cup=.45,
         face={'head/head-oval': .4, 'nose/nose-point-up': .35, 'nose/nose-scale-horiz-decr': .3},
         looks=[look(WHITE, tee('female_casualsuit01'), trousers('female_casualsuit01'), ('bag', {})),
                look(WHITE, ('shell', dict(hem=.25, gap=.14, fabric=None, box=.45)), ('hood', dict(fabric=None)), trousers('female_casualsuit01'), ('bag', {})),
                look(BLACK, ('shell', dict(PUFF, hem=.35, gap=.27, box=.5)), ('scarf', dict(end=0)), ('dome', dict(HAT, pompon=.26)), WARM, trousers('female_casualsuit01'), ANKLE)]),
    dict(name='Женщина с длинными волосами', macro=(0., .56, .48, .52, .58, .55), asian=.35, skin=6, hair='long01', gait=dict(stride=.97, sway=1.3), cup=.5,
         face={'cheek/*-cheek-bones-incr': .35, 'mouth/mouth-lowerlip-volume-incr': .4},
         looks=[look(WHITE, ('bell', dict(length=2.3, gap=.12, flare=.45, folds=.055)), tee('female_casualsuit01')),
                look(BLACK, ('coat', dict(length=2.2, gap=.17)), boot(.50), SHAFT, ('scarf', {})),
                look(BLACK, ('coat', dict(length=2.3, gap=.24, box=.7, straight=1., flare=.12)), boot(.55), SHAFT, ('scarf', dict(end=0)), ('dome', dict(HAT, cuff=0.)), WARM)]),
    dict(name='Женщина с каре', macro=(0., .66, .48, .62, .50, .5), asian=.1, skin=7, hair='bob02', gait=dict(stride=.94, sway=1.3), cup=.55,
         face={'nose/nose-scale-depth-incr': .15, 'head/head-oval': .4, 'cheek/*-cheek-volume-incr': .2},
         looks=[look(BLACK, ('bell', dict(length=1.7, gap=.10, flare=.14, folds=.0)), tee('female_elegantsuit01'), ('bag', {})),
                look(BLACK, ('coat', dict(length=1.5, gap=.18)), TIGHTS, ('scarf', dict(end=0)), ('bag', {})),
                look(BLACK, ('coat', dict(length=1.7, gap=.28, fabric='quilt', straight=.9, box=.6)), boot(.42, trim=TRIM), SHAFT, ('dome', dict(HAT, cuff=0., slouch=.12)), ('scarf', dict(end=0)), WARM)]),
    dict(name='Полная женщина', macro=(0., .70, .42, .88, .46, .45), asian=.25, skin=8, hair='bob01', gait=dict(stride=.88, sway=1.35, width=1.15), cup=.6,
         face={'head/head-round': .5, 'cheek/*-cheek-volume-incr': .4, 'nose/nose-point-width-incr': .35},
         looks=[look(WHITE, tee('female_casualsuit01', .05), trousers('female_casualsuit01')),
                look(BLACK, ('shell', dict(hem=-.2, gap=.17, fabric=None, box=.6)), ('scarf', {}), trousers('female_casualsuit01'), ANKLE),
                look(BLACK, ('shell', dict(PARKA, gap=.25)), ('hood', dict(fur=True, fabric=None)), ('pockets', dict(y=.75)), ('dome', dict(HAT, cuff=.3)), WARM, trousers('female_casualsuit01'), ANKLE)]),
    dict(name='Бабушка в платке', macro=(0., .87, .42, .72, .36, .40), asian=.3, skin=9, hair='bob01', gait=dict(stride=.74, stoop=.10, arms=.55, sway=1.3, lift=.7, bend=.008), cup=.55,
         face={'head/head-round': .5, 'cheek/*-cheek-volume-incr': .4, 'chin/chin-bones-decr': .8, 'eyes/*-eye-bag-incr': .15},
         looks=[look(BLACK, ('bell', dict(length=2.9, gap=.14, flare=.30, folds=.03)), tee('female_elegantsuit01')),
                look(BLACK, ('coat', dict(length=2.4, gap=.19)), TIGHTS, ('kerchief', {})),
                look(BLACK, ('coat', dict(length=2.9, gap=.28, straight=.9)), boot(.36, gap=.12), TIGHTS, ('kerchief', dict(fabric='wool', gap=.20)), WARM)]),
    dict(name='Пожилая женщина', macro=(0., .82, .45, .55, .46, .45), asian=.1, skin=10, hair='bob02', gait=dict(stride=.84, stoop=.05, arms=.7, sway=1.2, lift=.8), cup=.5,
         face={'head/head-oval': .5, 'cheek/*-cheek-volume-incr': .3, 'chin/chin-bones-decr': .8, 'nose/nose-scale-vert-decr': .2},
         looks=[look(WHITE, tee('female_elegantsuit01'), trousers('female_casualsuit01', .04), ('bag', {})),
                look(BLACK, ('shell', dict(hem=-.6, gap=.18, fabric='wool', box=.45, zipper=TRIM)), ('dome', dict(HAT, cuff=0., gap=.12)), trousers('female_casualsuit01', .04), ANKLE),
                look(BLACK, ('coat', dict(length=1.4, gap=.28, fabric='quilt', straight=.9, box=.6)), boot(.38, trim=TRIM), SHAFT, ('dome', dict(HAT, cuff=.3)), ('scarf', dict(end=0)), WARM)]),
    dict(name='Подросток', child=True, macro=(1., .345, .38, .42, .5, .5), asian=.2, heads=6.9, span=.194, skin=11, hair='short02', gait=dict(stride=1.02, stoop=.03),
         face={'head/head-round': .2, 'head/head-age-decr': .2, 'cheek/*-cheek-volume-incr': .3, 'nose/nose-scale-vert-decr': .2, 'nose/nose-scale-depth-decr': .2, 'chin/chin-height-decr': .15, 'ears/*-ear-wing-incr': .3},
         looks=[look(WHITE, tee('male_casualsuit04', .10), trousers(ease=.05), ('backpack', dict(size=.84))),
                look(WHITE, ('shell', dict(hem=.2, gap=.20, fabric='wool', box=.8)), ('hood', dict(fabric='wool')), trousers(ease=.05), ('backpack', dict(size=.84))),
                look(BLACK, ('shell', dict(PUFF, hem=.30, gap=.31)), ('dome', HAT), WARM, trousers(ease=.05), ('backpack', dict(size=.84)))]),
    dict(name='Школьник', child=True, macro=(1., .235, .40, .50, .5, .5), asian=.15, heads=6.4, span=.190, skin=12, hair='short01', gait=dict(stride=1.02, arms=1.15),
         face={'nose/nose-point-up': .45, 'ears/*-ear-wing-incr': .2},
         looks=[look(SPORT, tee('male_casualsuit02', .08), trousers(ease=.06)),
                look(SPORT, ('shell', dict(hem=.15, gap=.18, fabric=None, box=.8)), ('dome', dict(HAT, gap=.12)), trousers(ease=.06), ('backpack', dict(size=.74))),
                look(BLACK, ('shell', dict(hem=.05, gap=.32)), ('scarf', dict(end=0)), ('dome', dict(HAT, pompon=.24)), WARM, trousers(ease=.06), ('backpack', dict(size=.74)))]),
    dict(name='Школьница', child=True, macro=(0., .22, .40, .48, .5, .5), asian=.1, heads=6.3, span=.182, skin=13, hair='ponytail01', gait=dict(stride=1.02, sway=.9), cup=0.,
         face={'head/head-round': .35, 'head/head-oval': .2},
         looks=[look(WHITE, tee('male_casualsuit04', .12), trousers(ease=.06)),
                look(WHITE, ('shell', dict(hem=-.1, gap=.18, fabric=None, box=.8)), ('dome', dict(HAT, gap=.12, cuff=0.)), trousers(ease=.06), ('backpack', dict(size=.70))),
                look(BLACK, ('shell', dict(PARKA, hem=-.55, gap=.27)), ('hood', dict(fabric=None, fur=True)), ('dome', dict(HAT, pompon=.26)), WARM, trousers(ease=.06), ('backpack', dict(size=.70)))]),
]


# Everyday colours. Each person draws sixteen combinations from the lists.
# Mostly dark blond and brown. One in twenty is reddish.
HAIRS = dict(young='2c2622 3b322b 4b3f34 5e4f40 6f5c49 41362d 56473a 82705a 332a25 967f63', old='7d756b 6a6662 8c867c 5a5550 9a958c')
TOPS = dict(m='3f5a6b 8c8f8d 7c3b38 d9d6cd 35473f 2f3440 a89a7e 5c6f86', f='a8b59c c48a8f d8d2c6 6d8794 8a5560 c9a86a 7c93ad b7a3bb',
            k='c0572e 3a7a9c d0a23c 5c8a55 a8434a d9d6cd 6a5c96 3c6a8a')
SHIRTS = dict(m='6f87a5 7d5c56 5f7360 6b6b74', f='8a5a62 5c6a86 7c6a58 6b7c6e', k='4a5866 6b4a3a 3f5a3c 5a5a62')
COATS = dict(m='2e3642 3b4238 4a3a34 23262b 4b5560 5a5446 37465c', f='7b3f45 b09a80 4b5563 6b5a70 3f5a55 8f8578 34404f a5736a',
             k='2f5d86 b5472f 4d7a4a c08a2c 7a4a7c 38597a')
WOOLS = dict(m='3a3f47 55504a 6b3a36 2f4a55 7a7468', f='8a3f42 c9bfae 5d6f80 a07a50 7d5a78 d7cfc2', k='c0572e 3f7a8c d0b03c 8a3f5a e0dcd0')
PANTS = dict(m='46586f 39465a 4a4c50 5a5548 2f3338 5f7487', f='39465a 56708a 3c3f49 6b6358 2f3338 5a4650', k='46586f 39465a 5a5548 56708a')
TRIMS = dict(m='26272a 33302c 2b2f36', f='26262a 3a3230 2d2a33', k='26272a 2b3440 3a3a3e')
SHOE = '8f8f8f a89c90 c9c9c9 7c7672'
BOOTS = '1a191a 201c1b 1c1b1f 1e1b1a'


def shades(i):
    p = PEOPLE[i]
    rng = np.random.default_rng(1000+i)
    k = 'k' if p.get('child') else 'm' if p['macro'][0] > .5 else 'f'
    old = p['macro'][1] > .78

    def deal(text):
        a = text.split()
        out = []
        while len(out) < 16:
            out += list(rng.permutation(a))
        return out[:16]
    skin = deal('ffffff fbf1ea fff8f2 f3e6da f8eee4')
    hair = deal(HAIRS['old' if old else 'young'])
    if i in (6, 12):
        hair[5] = '6e4630'
    cols = [skin, hair, deal(TOPS[k]), deal(SHIRTS[k]), deal(PANTS[k]), deal(SHOE),
            deal(COATS[k]), deal(WOOLS[k]), deal(TRIMS[k]), ['ffffff']*16, ['b9b9b4']*16, deal(BOOTS)]
    return [' '.join(c[j] for c in cols) for j in range(16)]


def hexes(text):
    return [[*bytes.fromhex(k), 255] for k in text.split()]


# Columns: skin tint, hair, top, second, trousers, shoe tint, coat, wool, trim, eye, metal, boots.
DYES = None


def palette():
    rows = []
    for i in range(len(PEOPLE)):
        own = DYES[i] if DYES else shades(i)
        for j in range(16):
            r = hexes(own[j % len(own)])
            rows.append(r+[[255]*4]*(16-len(r)))
    return np.array(rows, 'u1')


def main():
    import folk_umbrella
    pal = palette()
    tmp = DATA.with_suffix('.tmp')
    seasons = 3 if 'looks' in PEOPLE[0] else 1
    strides, heights = [], []
    poses, blocks = ([[None]*len(PEOPLE) for _ in range(seasons)] for _ in range(2))
    for i, p in enumerate(PEOPLE):
        for season in range(seasons):
            f = Figure(p, season)
            g = gait.Gait(f.joints, f.foot, p['gait'])
            g.grip = f.grip['R']
            g.knuckle = f.knuckle['R']
            poses[season][i] = g.bake()
            if not season:
                strides.append(g.cycle)
                heights.append(f.height)
                print(p['name'], 'рост %.2f шаг %.2f скольжение %.2f мм' % (f.height, g.cycle, g.slide()), flush=True)
            walk_clear(f, poses[season][i])
            lod = levels(f)
            for k, groups in enumerate(lod):
                n = sum(len(a[-1]) for a in groups)
                if n > (25000, 5000, 800)[k]:
                    print('  много треугольников', p['name'], season, k, n)
            blocks[season][i] = lod
            print('  ', season, [[len(a[-1]) for a in g] for g in lod], flush=True)
    rows = np.concatenate([r for season in poses for r in season])
    with tmp.open('wb') as o:
        o.write(b'PED4')
        o.write(struct.pack('<IIIIII', len(gait.ALL), gait.WALK, gait.STAND, gait.SIT, len(PEOPLE), seasons))
        o.write(np.array(strides, '<f4').tobytes())
        o.write(np.array(heights, '<f4').tobytes())
        o.write(rows.astype('<f4').tobytes())
        o.write(struct.pack('<II', pal.shape[1], pal.shape[0]))
        o.write(pal.tobytes())
        for season in blocks:
            for lod in season:
                for groups in lod:
                    write_mesh(o, groups)
        for hi in (True, False):
            write_mesh(o, folk_umbrella.umbrella(hi))
    tmp.replace(DATA)
    print(DATA.name, DATA.stat().st_size//1000, 'KB')


if __name__ == '__main__':
    main()
