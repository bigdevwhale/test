"""Garments built on the body itself: jackets, coats, hoods, hats, scarves.

Everything is made in the source pose of the base mesh (decimetres, arms
spread) and follows the skin weights of the nearest points of the body.
The helper surfaces of the base mesh serve as sewing patterns.
"""
import math
import numpy as np
from scipy.spatial import cKDTree

SKIN, HAIR, TOP, SECOND, LEGS, SHOES, EXTRA, INNER, TRIM, EYE, METAL, LEATHER = range(12)
QUILT, WOOL, PLAIN = 'quilt', 'wool', None
TILE = 4.8


def tris(q):
    return np.vstack([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])


def normals(p, q):
    t = tris(q)
    f = np.cross(p[t[:, 1]]-p[t[:, 0]], p[t[:, 2]]-p[t[:, 0]])
    n = np.zeros_like(p)
    for j in range(3):
        np.add.at(n, t[:, j], f)
    return n/np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1.e-12)


def ramp(x, a, b):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def edges(q):
    e = np.stack([q, np.roll(q, -1, 1)], -1).reshape(-1, 2)
    _, inv, n = np.unique(np.sort(e, 1), axis=0, return_inverse=True, return_counts=True)
    return e, n[inv.ravel()] == 1


def compact(q):
    used, inv = np.unique(q, return_inverse=True)
    return used, inv.reshape(q.shape)


def smooth(p, q, rounds, hold=None, amount=.5):
    e, _ = edges(q)
    e = np.vstack([e, e[:, ::-1]])
    n = np.maximum(np.bincount(e[:, 0], minlength=len(p)), 1)
    k = amount*(np.ones(len(p)) if hold is None else 1-hold)
    for _ in range(rounds):
        m = np.stack([np.bincount(e[:, 0], p[e[:, 1], i], len(p)) for i in range(3)], 1)/n[:, None]
        p = p+(m-p)*k[:, None]
    return p


class Hull:
    """What a new garment has to stay clear of."""
    def __init__(self, fig, bare=False):
        b = fig.body
        q = b.base['fvert'][b.base['names'] == 'body']
        used = np.unique(q)
        p, n = [b.v[used]], [normals(b.v, q)[used]]
        if not bare:
            p += [h[0] for h in fig.hull]
            n += [h[1] for h in fig.hull]
        self.p, self.n = np.vstack(p), np.vstack(n)
        self.tree = cKDTree(self.p)

    def clear(self, p, gap, k=10):
        """Push points out until each is `gap` above its nearest surface."""
        _, i = self.tree.query(p, k=k)
        d = np.einsum('nkj,nkj->nk', p[:, None]-self.p[i], self.n[i])
        side = np.linalg.norm(p[:, None]-self.p[i]-d[..., None]*self.n[i], axis=2)
        lack = np.where(side < .42, np.reshape(gap, (-1, 1))-d, -1.)
        j = lack.argmax(1)
        r = np.arange(len(p))
        return p+self.n[i[r, j]]*np.maximum(lack[r, j], 0)[:, None]


def weights(fig, p, only=None):
    b = fig.body
    if only:
        w = np.zeros((len(p), len(b.names)))
        w[:, b.names.index(only)] = 1.
        return w
    d, i = fig.near.query(p, k=8)
    k = 1./(d+.15)**2
    return np.einsum('nk,nkb->nb', k/k.sum(1, keepdims=True), b.W[fig.near_id[i]])


def anchor(fig):
    if not hasattr(fig, 'near'):
        b = fig.body
        fig.near_id = np.unique(b.base['fvert'][b.base['names'] == 'body'])
        fig.near = cKDTree(b.v[fig.near_id])
    b = fig.body
    import folk_source as s
    return lambda n, end='head': s.joint(b.sk, b.v, b.sk['bones'][n][end])


def layer(name):
    import folk
    return folk.PLAIN if name is None else folk.CLOTH[name]


def sew(fig, p, q, uv, fabric, slot, w=None, hem=True, thick=.045):
    """Add a surface, with turned edges when it is cloth."""
    import folk
    w = weights(fig, p) if w is None else w
    c = p[q].mean(1)
    n = np.cross(p[q[:, 1]]-p[q[:, 0]], p[q[:, 2]]-p[q[:, 0]])
    _, i = fig.near.query(c)
    if (n*(c-fig.near.data[i])).sum() < 0:
        q, uv = q[:, ::-1], uv[:, ::-1]
    n = normals(p, q)
    fig.hull.append((p, n))
    if hem:
        p, w, q, uv, first = folk.hemmed(p, w, q, uv, thick, .20)
    part = fig.add(p, w, q, uv, layer(fabric), slot, 'cloth')
    if hem:
        part.lining = np.arange(first, len(p))
    return part


def chart(p, q, centre, repeats, along, scale=TILE):
    """Wrap texture coordinates around a tube. `along` is measured in decimetres."""
    a = np.arctan2(p[:, 0]-centre[0], p[:, 2]-centre[1])/math.tau if np.ndim(centre) == 1 else centre
    u = a[q]
    u = u[:, :1]+(u-u[:, :1]+.5) % 1.-.5
    return np.stack([u*repeats, along[q]/scale], -1)


def pattern(fig, group):
    b = fig.body
    return b.base['fvert'][b.base['names'] == group]


def follow(fig, p):
    """Weights of the coat below a trim, so that both move together."""
    q, w = fig.outer
    d, i = cKDTree(q).query(p, k=4)
    k = 1./(d+.02)**2
    return np.einsum('nk,nkb->nb', k/k.sum(1, keepdims=True), w[i])


def shell(fig, hem, gap, loose=1., fabric=QUILT, slot=EXTRA, sleeve=1.07, collar=.55, zipper=TRIM, rounds=26, box=.75, skirt=None, flare=.2, straight=.5):
    """Jacket on the body pattern: from the neck to `hem` (dm above the crotch)."""
    at = anchor(fig)
    b = fig.body
    crotch = at('upperleg01.L')[1]-.95
    low = crotch+hem
    q = pattern(fig, 'helper-tights')
    wrist = {e: at('wrist'+t) for e, t in ((1, '.L'), (-1, '.R'))}
    elbow = {e: at('lowerarm01'+t) for e, t in ((1, '.L'), (-1, '.R'))}
    v = b.v
    c = v[q].mean(1)
    keep = c[:, 1] > low-.12
    for e in (1, -1):
        d = wrist[e]-elbow[e]
        t = ((c-elbow[e])@d)/(d@d)
        keep &= ~((c[:, 0]*e > 1.2) & (t > sleeve+.02) & (c[:, 1] > low+1.2))
    used, q = compact(q[keep])
    p0 = v[used].copy()
    n0 = normals(p0, q)
    e, rim = edges(q)
    edge = np.zeros(len(p0), bool)
    edge[np.unique(e[rim])] = True
    cuff = {}
    for e in (1, -1):
        d = wrist[e]-elbow[e]
        end = elbow[e]+d*sleeve
        d = d/np.linalg.norm(d)
        k = edge & (np.linalg.norm(p0-end, axis=1) < 1.) & (p0[:, 0]*e > 1.4)
        cuff[e] = (k, d, end)
        p0[k] -= ((p0[k]-end)@d)[:, None]*d
    bottom = edge & (p0[:, 1] < low+1.) & (np.abs(p0[:, 0]) < 2.2)
    top = edge & (p0[:, 1] > at('neck01')[1]-.6) & (np.abs(p0[:, 0]) < 1.2)
    arm = b.collect(b.W[used])
    from folk_source import ID
    sleeveness = sum(arm[:, ID[k]] for k in ('armL', 'foreL', 'handL', 'armR', 'foreR', 'handR'))
    # Thick cloth, but no pads: thin on the shoulder and along the sleeve.
    joint = np.min([np.linalg.norm(p0-at('upperarm01'+t), axis=1) for t in ('.L', '.R')], 0)
    want = gap*(1-.5*sleeveness)*(1-.55*np.exp(-(joint/1.15)**2))*(1-.55*ramp(p0[:, 1], at('neck01')[1]-.9, at('neck01')[1]-.1))
    want = want*(1+.35*loose*ramp(-p0[:, 1], -at('spine02')[1], -low)*(1-sleeveness))
    p = p0+n0*want[:, None]
    p[bottom, 1] = low
    for i in range(rounds):
        p = smooth(p, q, 1, hold=np.where(edge, .8, 0.), amount=.55)
        d = ((p-p0)*n0).sum(1)
        p = p+n0*np.maximum(want-d, 0)[:, None]
        p[bottom, 1] = low
    trunk = sleeveness < .35
    p = hang(p, trunk, low, at('spine02')[1]+.5, box, hip=at('upperleg01.L')[1]+.35, straight=straight)
    p[bottom, 1] = low
    ring = p[loop(q, bottom)]
    for _ in range(4):
        ring = .5*ring+.25*(np.roll(ring, 1, 0)+np.roll(ring, -1, 0))
    p[loop(q, bottom)] = ring
    # No ledge between the hanging trunk and the sleeve.
    hold = np.where(edge, 1., 1-np.exp(-(joint/1.2)**4))
    for _ in range(10):
        p = smooth(p, q, 1, hold=hold, amount=.5)
    hull = Hull(fig)
    p = hull.clear(p, .05)
    n = normals(p, q)
    limb = sleeveness[q].mean(1) > .5
    torso = np.array([0., np.median(p[~(sleeveness > .5), 2])])
    uv = chart(p, q, torso, 2., -p[:, 1])
    for e, t in ((1, '.L'), (-1, '.R')):
        s0, w0 = at('upperarm01'+t), wrist[e]
        d = (w0-s0)/np.linalg.norm(w0-s0)
        side = np.cross(d, [0, 0, 1.])
        side /= np.linalg.norm(side)
        other = np.cross(d, side)
        r = p-s0
        a = np.arctan2(r@side, r@other)/math.tau
        f = limb & (p[q][..., 0].mean(1)*e > 0)
        uv[f] = tube_uv(a, r@d, q)[f]
    if collar:
        p, q, uv = stand(p, q, uv, top, collar, at)
    if skirt is not None:
        m = np.zeros(len(p), bool)
        m[:len(bottom)] = bottom
        p, q, uv = drop(fig, p, q, uv, m, torso, skirt, gap, flare)
    # Below the belt a jacket moves with the pelvis more than with the thighs.
    w = weights(fig, p)
    k = ramp(-p[:, 1], -at('upperleg01.L')[1]-1.1, -at('upperleg01.L')[1]+.2)*(np.abs(p[:, 0]) < 2.7)
    w = w*(1-k)[:, None]+hanging(fig, p, .55 if skirt is None else .9)*k[:, None]
    part = sew(fig, p, q, uv, fabric, slot, w)
    part.loose = True
    fig.outer = p, w
    fig.above = max(fig.above or -99., low+.75)
    cover(fig, used, edge)
    if zipper is not None:
        placket(fig, low+.16, at('neck01')[1]+collar*.72, slot=zipper)
    return part


def rounded(r):
    """Radius of the convex outline around a closed polar section."""
    a = np.arange(len(r))/len(r)*math.tau
    p = np.stack([np.sin(a), np.cos(a)], 1)*r[:, None]
    from scipy.spatial import ConvexHull
    h = ConvexHull(p).equations                  # n.x+c <= 0
    d = np.stack([np.sin(a), np.cos(a)], 1) @ h[:, :2].T
    return np.where(d > 1.e-6, -h[:, 2]/np.maximum(d, 1.e-6), np.inf).min(1)


def hang(p, trunk, low, high, amount, bins=40, levels=26, hip=None, straight=0.):
    """Loose cloth bridges the hollows of the figure between chest and hem.

    Below the hips it spans both legs, and with `straight` it falls plumb."""
    c = p[trunk]
    axis = (c[:, 2].max()+c[:, 2].min())/2
    a = np.arctan2(c[:, 0], c[:, 2]-axis)/math.tau % 1.*bins
    r = np.hypot(c[:, 0], c[:, 2]-axis)
    y = (c[:, 1]-low)/(high-low)*(levels-1)
    R = np.zeros((levels, bins))
    for da in (-1, 0, 1):
        ok = (y > -.5) & (y < levels-.5)
        np.maximum.at(R, (np.round(y[ok]).astype(int), (np.floor(a[ok]).astype(int)+da) % bins), r[ok])
    full = R.copy()
    for j in range(bins):
        k = np.nonzero(R[:, j] > 0)[0]
        if len(k) < 2:
            continue
        best = np.interp(np.arange(levels), k, R[k, j])
        for i0 in k:
            for i1 in k[k > i0+1]:
                t = np.arange(i0, i1+1)
                best[t] = np.maximum(best[t], np.interp(t, [i0, i1], [R[i0, j], R[i1, j]]))
        full[:, j] = best
    one = np.full(levels, amount)
    if hip is not None:
        ys = low+(high-low)*np.arange(levels)/(levels-1)
        for i in range(levels-1, -1, -1):
            if ys[i] > hip+1.2:
                continue
            k = float(ramp(-ys[i], -hip-1.2, -hip-.2))
            full[i] += (np.maximum(rounded(full[i]), full[i])-full[i])*k
            if ys[i] < hip and i+1 < levels:
                full[i] = np.maximum(full[i], full[i]+(full[i+1]-full[i])*straight)
            one[i] = amount+(1-amount)*k
    from scipy.ndimage import gaussian_filter, map_coordinates
    full = gaussian_filter(full, (1.2, 1.2), mode=('nearest', 'wrap'))
    goal = map_coordinates(full, [np.clip(y, 0, levels-1), a-.5], order=1, mode='grid-wrap')
    inside = ramp(y, levels+1.5, levels-3.)
    k = 1+np.maximum(goal/np.maximum(r, .1)-1, 0)*np.interp(y, np.arange(levels), one)*inside
    out = p.copy()
    out[trunk, 0] = c[:, 0]*k
    out[trunk, 2] = axis+(c[:, 2]-axis)*k
    return out


def hanging(fig, p, share=.9):
    """Weights of one piece of cloth around both legs."""
    b = fig.body
    at = anchor(fig)
    hip, knee = at('upperleg01.L')[1], at('lowerleg01.L')[1]
    w = np.zeros((len(p), len(b.names)))
    down = ramp(-p[:, 1], -hip-.45, -hip+1.7)*share
    x = np.clip(p[:, 0]/1.35, -1, 1)
    side = .5+.5*x*(1.5-.5*x*x)
    shin = ramp(-p[:, 1], -knee-.6, -knee+1.8)*.45
    w[:, b.names.index('root')] = 1-down
    for k, m in (('.L', side), ('.R', 1-side)):
        w[:, b.names.index('upperleg01'+k)] = down*m*(1-shin)
        w[:, b.names.index('lowerleg01'+k)] = down*m*shin
    return w


def drop(fig, p, q, uv, bottom, torso, length, gap, flare, rows=16):
    """Continue the hem of a jacket down to a coat."""
    at = anchor(fig)
    b = fig.body
    r = loop(q, bottom)
    assert len(r) == bottom.sum(), 'The hem of the jacket is below the crotch: raise it'
    ring = p[r]
    d = ring[:, [0, 2]]-torso
    h0 = np.linalg.norm(d, axis=1)
    d = d/h0[:, None]
    y0, y1 = ring[:, 1].mean(), at('upperleg01.L')[1]-.95-length
    c = b.v[np.unique(pattern(fig, 'helper-tights'))]
    c = c[(np.abs(c[:, 0]) < 2.6) & (c[:, 1] < y0+.5)]
    n = len(p)
    pts, rr = [p], [r]
    h = h0
    for i in range(1, rows):
        t = i/(rows-1)
        y = y0+(y1-y0)*t
        s = c[np.abs(c[:, 1]-y) < .35][:, [0, 2]]
        a = ((s-torso)@d.T).max(0)+gap*.8
        h = np.maximum(h*.985, a)
        h = .5*h+.25*(np.roll(h, 1)+np.roll(h, -1))
        g = np.maximum(h, h0*.96)+flare*t
        pts.append(np.stack([torso[0]+d[:, 0]*g, np.full(len(r), y), torso[1]+d[:, 1]*g], 1))
        rr.append(np.arange(n, n+len(r)))
        n += len(r)
    P = np.vstack(pts)
    first = uv.reshape(-1, 2)[np.array([np.nonzero(q.ravel() == k)[0][0] for k in r])]
    u = np.unwrap(first[:, 0]*math.pi)/math.pi
    u = np.r_[u, u[0]+np.round(u[-1]+(u[-1]-u[-2])-u[0])]
    j = np.arange(len(r))
    k = (j+1) % len(r)
    qs, us = [q], [uv]
    for i in range(rows-1):
        a, bb = rr[i], rr[i+1]
        qs.append(np.stack([a[k], a[j], bb[j], bb[k]], 1))
        ya, yb = -P[a[0], 1]/TILE, -P[bb[0], 1]/TILE
        us.append(np.stack([np.stack([u[j+1], u[j], u[j], u[j+1]], 1), np.tile([ya, ya, yb, yb], (len(r), 1))], -1))
    fig.above = max(fig.above or -99., y1+.8)
    v = b.v[fig.near_id]
    fig.dead[fig.near_id[(v[:, 1] < y0+.2) & (v[:, 1] > y1+.55) & (np.abs(v[:, 0]) < 2.9)]] = True
    return P, np.vstack(qs), np.concatenate(us)


def tube_uv(a, along, q, repeats=1.):
    u = a[q]
    u = u[:, :1]+(u-u[:, :1]+.5) % 1.-.5
    return np.stack([u*repeats, along[q]/TILE], -1)


def cover(fig, used, edge):
    """Skin under a closed garment is never drawn."""
    b = fig.body
    tree = cKDTree(b.v[used])
    d, i = tree.query(b.v[fig.near_id])
    d2, _ = cKDTree(b.v[used][edge]).query(b.v[fig.near_id])
    fig.dead[fig.near_id[(d < .5) & ~edge[i] & (d2 > .22)]] = True


def loop(q, mask):
    """Closed boundary through the masked points, in order."""
    e, rim = edges(q)
    nxt = {a: b for a, b in e[rim] if mask[a] and mask[b]}
    a = next(iter(nxt))
    out = [a]
    while nxt.get(out[-1], a) != a and len(out) < 4000:
        out.append(nxt[out[-1]])
    return np.array(out)


def stand(p, q, uv, top, height, at):
    """Standing collar on the neck line."""
    r = loop(q, top)
    c = p[r].mean(0)
    out = p[r]-c
    out[:, 1] = 0
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    lift = np.array([0., 1., .22])/np.linalg.norm([0., 1., .22])
    level = p[r]+(c-p[r])*[0, .55, 0]
    rows = [r]
    pts = [p]
    n = len(p)
    for h, o in ((.45, .05), (1., .11)):
        # The front is lower than the nape.
        k = height*h*(1-.22*np.clip(out[:, 2], 0, 1))
        pts.append(level+lift*k[:, None]+out*(o-.02))
        rows.append(np.arange(n, n+len(r)))
        n += len(r)
    s = np.r_[0., np.cumsum(np.linalg.norm(np.diff(p[np.r_[r, r[:1]]], axis=0), axis=1))]
    qs, us = [q], [uv]
    for i in range(2):
        a, b = rows[i], rows[i+1]
        j = np.arange(len(r))
        k = (j+1) % len(r)
        qs.append(np.stack([a[k], a[j], b[j], b[k]], 1))
        u = np.stack([s[j+1], s[j], s[j], s[j+1]], 1)/TILE
        v = np.tile([-i*.35, -i*.35, -(i+1)*.35, -(i+1)*.35], (len(r), 1))/TILE
        us.append(np.stack([u, v], -1))
    return np.vstack(pts), np.vstack(qs), np.concatenate(us)


def profile(fig, x, y, front=1):
    """Outer surface at the given points, looking along Z."""
    p = np.vstack([h[0] for h in fig.hull])
    n = np.vstack([h[1] for h in fig.hull])
    s = n[:, 2]*front > .05
    d, i = cKDTree(p[s][:, :2]).query(np.stack(np.broadcast_arrays(x, y), -1), k=16)
    z = p[s][i, 2]*front
    # Only the outermost layer counts.
    k = 1/(d+.02)**2*(z > z.max(-1, keepdims=True)-.16)
    return (z*k).sum(-1)/k.sum(-1)*front


def grid(rows, cols, close=False):
    i, j = np.mgrid[0:rows-1, 0:cols if close else cols-1]
    k = (j+1) % cols
    return np.stack([i*cols+j, i*cols+k, (i+1)*cols+k, (i+1)*cols+j], -1).reshape(-1, 4)


def box_uv(rows, cols, w, h):
    u, v = np.meshgrid(np.linspace(0, w, cols), np.linspace(0, h, rows))
    return np.stack([u, v], -1).reshape(-1, 2)/TILE


def placket(fig, low, high, slot=TRIM, x=0., half=.065, lift=.055, fabric=PLAIN):
    y = np.linspace(high, low, 26)
    z = profile(fig, x, y)
    z = np.convolve(np.pad(z, 2, 'edge'), np.ones(5)/5, 'valid')
    pts = np.stack([np.stack([np.full_like(y, x+o), y, z+l], 1) for o, l in ((-half, -.03), (-half*.8, lift), (half*.8, lift), (half, -.03))], 1).reshape(-1, 3)
    q = grid(len(y), 4)[:, ::-1]
    sew(fig, pts, q, box_uv(len(y), 4, .2, high-low)[q], fabric, slot, follow(fig, pts), hem=False)


def bell(fig, length, gap=.35, flare=.25, folds=0., fabric=PLAIN, slot=LEGS, top=.9, slit=0.):
    """Skirt, or the lower half of a coat, in one piece. `length` below the crotch."""
    at = anchor(fig)
    b = fig.body
    hip = at('upperleg01.L')
    knee = at('lowerleg01.L')
    y1, y0 = hip[1]+top, hip[1]-.95-length
    rows, cols = 22, 56
    used = np.unique(pattern(fig, 'helper-tights'))
    c = b.v[used]
    legs = c[(np.abs(c[:, 0]) < 2.6)]
    a = np.linspace(-math.pi, math.pi, cols, endpoint=False)
    ys = np.linspace(y1, y0, rows)
    ring = []
    for i, y in enumerate(ys):
        s = legs[np.abs(legs[:, 1]-y) < .35]
        d = np.stack([np.sin(a), np.cos(a)], 1)
        cz = (s[:, 2].max()+s[:, 2].min())/2
        # Support function: a taut cloth around both legs.
        h = ((s[:, [0, 2]]-[0, cz])@d.T).max(0)
        ring.append((h, cz))
    h = np.array([r[0] for r in ring])
    # The cloth never comes back in under the widest place.
    h = np.maximum.accumulate(h, 0)*.55+h*.45
    cz = np.array([r[1] for r in ring])
    cz = cz[0]+(cz-cz[0])*.5
    t = np.linspace(0, 1, rows)[:, None]
    h = h+gap*(.80+.20*ramp(t, 0, .25))+.05+flare*t**1.2
    h = h+folds*t**1.3*(np.cos(a*11+.6*np.sin(a*2))*.7+.3*np.cos(a*16+1.5*t))
    dh = (np.roll(h, -1, 1)-np.roll(h, 1, 1))/(2*math.tau/cols)
    x = h*np.sin(a)+dh*np.cos(a)*.85
    z = h*np.cos(a)-dh*np.sin(a)*.85+cz[:, None]
    p = np.stack([x, np.repeat(ys[:, None], cols, 1), z], -1).reshape(-1, 3)
    q = grid(rows, cols, True)[:, ::-1]
    p = Hull(fig).clear(p, .06*np.ones(len(p)))
    p = smooth(p, q, 2, hold=np.r_[np.ones(cols), np.zeros(len(p)-cols)])
    w = hanging(fig, p)
    part = sew(fig, p, q, tube_uv(a[None].repeat(rows, 0).ravel()/math.tau, -p[:, 1], q, 2.), fabric, slot, w)
    part.loose = True
    fig.above = max(fig.above or -99., y0+.8)
    yy = b.v[fig.near_id]
    # Legs stay bare from a hand above the hem.
    fig.dead[fig.near_id[(yy[:, 1] < y1-.1) & (yy[:, 1] > y0+.55) & (np.abs(yy[:, 0]) < 2.9)]] = True
    return part


def coat(fig, length, gap=.3, flare=.22, fabric=WOOL, slot=EXTRA, zipper=EXTRA, collar=.55, box=.35, straight=.5, hem=.35):
    """Long coat in one piece with a flap over the buttons."""
    shell(fig, hem, gap, .6, fabric, slot, collar=collar, zipper=None, skirt=length, flare=flare, box=box, straight=straight)
    at = anchor(fig)
    low = at('upperleg01.L')[1]-.95-length
    placket(fig, max(low+.05, at('upperleg01.L')[1]-.25), at('neck01')[1]+collar*.7, zipper, .16, .13, .05, fabric)
    for y in np.linspace(at('upperleg01.L')[1]-.2, at('spine01')[1]+.2, 4):
        z = profile(fig, np.array([.16]), np.array([y]))[0]
        ball(fig, [.16, y, z+.03], [.055, .055, .03], PLAIN, TRIM, 'outer', rows=5, cols=8)


def leg(fig, low, high, gap, fabric=PLAIN, slot=INNER):
    """Tights or the shaft of a boot. Heights in shares of the leg below the crotch."""
    at = anchor(fig)
    b = fig.body
    crotch, foot = at('upperleg01.L')[1]-.95, at('foot.L')[1]
    y = lambda k: foot+(crotch-foot)*k
    q = pattern(fig, 'helper-tights')
    c = b.v[q].mean(1)
    keep = (c[:, 1] > y(low)) & (c[:, 1] < min(y(high), 99. if fig.above is None else fig.above)) & (np.abs(c[:, 0]) < 2.9)
    used, q = compact(q[keep])
    p = b.v[used]+normals(b.v[used], q)*gap
    p = smooth(p, q, 3 if gap > .05 else 0)
    e, rim = edges(q)
    edge = np.zeros(len(p), bool)
    edge[np.unique(e[rim])] = True
    sew(fig, p, q, np.zeros((len(q), 4, 2)), fabric, slot, b.W[used], hem=gap > .05)
    cover(fig, used, edge)


def gloves(fig, gap=.05, slot=TRIM, fabric=PLAIN):
    from folk_source import ID
    at = anchor(fig)
    b = fig.body
    q = pattern(fig, 'body')
    k = b.collect(b.W)
    hand = k[:, ID['handL']]+k[:, ID['handR']]
    used, q = compact(q[hand[q].mean(1) > .30])
    p = b.v[used]+normals(b.v[used], q)*gap
    e, rim = edges(q)
    edge = np.zeros(len(p), bool)
    edge[np.unique(e[rim])] = True
    sew(fig, p, q, np.zeros((len(q), 4, 2)), fabric, slot, b.W[used], hem=False)
    fig.dead[used[~edge]] = True


# Head ----------------------------------------------------------------------

def skull(fig):
    b = fig.body
    at = anchor(fig)
    eye = (at('eye.L')+at('eye.R'))/2
    v = b.v[fig.near_id]
    v = v[(v[:, 1] > eye[1]) & (np.abs(v[:, 0]) < .84)]
    top = v[:, 1].max()
    c = np.array([0., eye[1]+.05, (v[:, 2].max()+v[:, 2].min())/2-.02])
    r = np.array([np.abs(v[:, 0]).max(), top-c[1], np.ptp(v[:, 2])/2])
    return eye, c, r


def dome(fig, front, back, gap, fabric, slot, cuff=0., slouch=0., pompon=0., visor=0., rows=15, cols=40, visor_slot=None, flat=0.):
    """Knitted hat, or a cap with a visor. Heights of the rim above the eyes."""
    eye, c, r = skull(fig)
    hull = Hull(fig, True)
    z1, z0 = c[2]+r[2], c[2]-r[2]
    plane = lambda p: p[:, 1]-eye[1]-(back+(front-back)*(p[:, 2]-z0)/(z1-z0))
    a = np.linspace(0, math.tau, cols, endpoint=False)

    def ray(polar):
        d = np.stack([np.sin(polar)*np.sin(a), np.cos(polar), np.sin(polar)*np.cos(a)], 1)
        return c+d*(r+gap)
    lo, hi = np.full(cols, .3), np.full(cols, 2.4)
    for _ in range(30):
        mid = (lo+hi)/2
        up = plane(ray(mid)) > 0
        lo, hi = np.where(up, mid, lo), np.where(up, hi, mid)
    last = rows
    p = np.vstack([ray(.10+(lo-.10)*(i/(rows-1))) for i in range(rows)])
    q = grid(rows, cols, True)
    rim = np.arange(len(p)) >= (rows-1)*cols
    for _ in range(3):
        p = hull.clear(p, gap)
        m = smooth(p, q, 1, amount=.4)
        # The last row only slides along the rim.
        ring = p[rim]
        ring = .5*ring+.25*(np.roll(ring, 1, 0)+np.roll(ring, -1, 0))
        m[rim] = ring
        p = m
        p[rim, 1] -= plane(p[rim])
    for _ in range(8):
        ring = p[rim]
        p[rim] = .5*ring+.25*(np.roll(ring, 1, 0)+np.roll(ring, -1, 0))
    p[rim, 1] -= plane(p[rim])
    if flat:
        # Tweed cap: a low crown leaning over the visor.
        h = plane(p)
        k = ramp(h, .05, .5)[:, None]
        p = p+(p-c)*[.08, 0., .05]*k
        p[:, 1] -= flat*h*(.55+.45*ramp(p[:, 2], z0, z1))
        p[:, 2] += .16*ramp(h, .1, .6)
    top = np.clip((p[:, 1]-c[1]-r[1]*.55)/(r[1]*.5), 0, 1)
    p[:, 1] += slouch*top
    p[:, 2] -= slouch*.7*top
    if cuff:
        n = p-c
        n[:, 1] = 0
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1.e-6)
        p = p+n*(.035*ramp(-plane(p), -cuff, -cuff+.05))[:, None]
    lid = len(p)
    p = np.vstack([p, p[:cols].mean(0)+[0, .012, 0]])
    j = np.arange(0, cols, 2)
    q = np.vstack([q, np.stack([np.full(len(j), lid), (j+2) % cols, (j+1) % cols, j], 1)])
    s = np.arange(last).repeat(cols)*.17
    uv = tube_uv(np.r_[np.tile(a/math.tau, last), 0.], np.r_[s, 0.], q, 2.)
    w = weights(fig, p, 'head')
    sew(fig, p, q, uv, fabric, slot, w)
    fig.rim = lambda x: ramp(plane(x), -.16, .02)
    # Neither the scalp nor the tips of the ears show through.
    scalp = fig.body.v[fig.near_id]
    fig.dead[fig.near_id[(plane(scalp) > np.where((np.abs(scalp[:, 0]) > r[0]*.85) & (scalp[:, 2] < eye[2]-.4), -.03, .12)) & (scalp[:, 1] > eye[1]-.6)]] = True
    if pompon:
        ball(fig, p[lid]+[0, pompon*.75, -.02], [pompon]*3, WOOL, TRIM)
    if visor:
        # The peak grows out of the rim itself and tapers to nothing at the temples.
        ring = p[(last-1)*cols:last*cols]
        around = np.arctan2(ring[:, 0], ring[:, 2]-c[2])
        order = np.argsort(around)
        n = 25
        t = np.linspace(-1, 1, n)
        ang = t*1.02
        root = np.stack([np.interp(ang, around[order], ring[order, i]) for i in range(3)], 1)
        out = np.stack([np.sin(ang)*.35, np.zeros(n), np.cos(ang)], 1)
        long = visor*np.clip(1-np.abs(t)**2.4, 0, 1)
        rr = np.linspace(0, 1, 7)
        pts = np.stack([root-out*.05*(1-k)+out*(long*k)[:, None]+np.stack([np.zeros(n), .03*(1-k)-(.10*k+.13*k*k)*long/visor, np.zeros(n)], 1) for k in rr])
        m = 7*n
        thick = .04*np.clip(long/visor*3, .1, 1)
        both = np.vstack([pts.reshape(-1, 3), pts.reshape(-1, 3)-np.stack([np.zeros(m), np.tile(thick, 7), np.zeros(m)], 1)])
        g = grid(7, n)
        q = np.vstack([g[:, ::-1], g+m])
        e = np.arange(m-n, m)
        q = np.vstack([q, np.stack([e[:-1], e[1:], e[1:]+m, e[:-1]+m], 1)[:, ::-1]])
        sew(fig, both, q, both[q][..., [0, 2]]/TILE*2, fabric, slot if visor_slot is None else visor_slot, weights(fig, both, 'head'), hem=False)


def ball(fig, c, r, fabric, slot, bone='head', power=2., rows=12, cols=20, uvs=1.):
    a = np.linspace(0, math.tau, cols, endpoint=False)
    b = np.linspace(.12, math.pi-.12, rows)
    f = lambda x: np.sign(x)*np.abs(x)**(2/power)
    d = np.stack([f(np.sin(b))[:, None]*f(np.sin(a)), np.repeat(f(np.cos(b))[:, None], cols, 1), f(np.sin(b))[:, None]*f(np.cos(a))], -1).reshape(-1, 3)
    p = np.asarray(c)+d*np.asarray(r)
    q = grid(rows, cols, True)
    m = len(p)
    p = np.vstack([p, p[:cols].mean(0), p[-cols:].mean(0)])
    j = np.arange(0, cols, 2)
    q = np.vstack([q, np.stack([np.full(len(j), m), (j+2) % cols, (j+1) % cols, j], 1),
                   np.stack([np.full(len(j), m+1), m-cols+j, m-cols+(j+1) % cols, m-cols+(j+2) % cols], 1)])
    uv = tube_uv(np.r_[np.tile(a/math.tau, rows), 0, 0], np.r_[np.repeat(b, cols)*np.max(r), 0, 3.]*uvs, q, uvs)
    return sew(fig, p, q, uv, fabric, slot, follow(fig, p) if bone == 'outer' else weights(fig, p, bone) if bone else None, hem=False)


def tube(fig, path, rx, ry, up, fabric, slot, w=None, closed=False, cols=10):
    """Bent tube. rx along the outward direction, ry along `up`."""
    path = np.asarray(path, float)
    n = len(path)
    if closed:
        d = np.roll(path, -1, 0)-np.roll(path, 1, 0)
    else:
        d = np.gradient(path, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    up = np.broadcast_to(up, path.shape)
    u = up-d*(up*d).sum(1, keepdims=True)
    u /= np.linalg.norm(u, axis=1, keepdims=True)
    o = np.cross(d, u)
    a = np.linspace(0, math.tau, cols, endpoint=False)
    rx, ry = np.broadcast_to(rx, n), np.broadcast_to(ry, n)
    p = (path[:, None]+o[:, None]*(np.cos(a)[None, :, None]*rx[:, None, None])+u[:, None]*(np.sin(a)[None, :, None]*ry[:, None, None])).reshape(-1, 3)
    q = grid(n, cols, True)
    if closed:
        j = np.arange(cols)
        k = (j+1) % cols
        q = np.vstack([q, np.stack([(n-1)*cols+j, (n-1)*cols+k, k, j], 1)])
    s = np.r_[0., np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    t = normals(p, q)
    if ((p-np.repeat(path, cols, 0))*t).sum() < 0:
        q = q[:, ::-1]
    return sew(fig, p, q, tube_uv(np.tile(a/math.tau, n), np.repeat(s, cols), q, .5), fabric, slot, w, hem=False)


def neckline(fig, y, gap, n=36, k=8):
    """Ring around the neck and collar at height y."""
    at = anchor(fig)
    c = at('neck02')
    a = np.linspace(0, math.tau, n, endpoint=False)
    p = np.stack([np.sin(a)*.62, np.full(n, y), np.cos(a)*.62+c[2]], 1)
    hull = Hull(fig)
    for _ in range(5):
        p = hull.clear(p, gap, k)
        p = p+(.5*(np.roll(p, 1, 0)+np.roll(p, -1, 0))-p)*.6
    p = hull.clear(p, gap*.8, k)
    return p, a


def scarf(fig, slot=INNER, fabric=WOOL, thick=.17, tall=.36, end=2.3, y=.42):
    at = anchor(fig)
    base = at('neck01')[1]+y
    eye, _, _ = skull(fig)
    v = fig.body.v[fig.near_id]
    chin = v[(np.abs(v[:, 0]) < .15) & (v[:, 1] > eye[1]-1.8) & (v[:, 1] < eye[1]-.9)]
    chin = chin[chin[:, 2] > chin[:, 2].max()-.12, 1].min()
    base = min(base, chin-tall*.72)
    cloth = Hull(fig).p
    centre = at('neck02')

    def wrap(y, gap, wave, rx, ry, lean):
        """A ring of its own, round and even: it lies on the collar and stays below the chin."""
        a = np.linspace(0, math.tau, 64, endpoint=False)
        near = cloth[(np.abs(cloth[:, 1]-y) < ry*.7) & (cloth[:, 1] < chin-.04) & (np.abs(cloth[:, 0]) < 1.1)]
        d = near-centre
        r, t = np.hypot(d[:, 0], d[:, 2]), np.arctan2(d[:, 0], d[:, 2])
        r, t = r[r < .95], t[r < .95]
        far = np.array([np.max(np.r_[.45, r[np.abs((t-x+math.pi) % math.tau-math.pi) < .16]]) for x in a])
        for _ in range(14):
            far = .5*far+.25*(np.roll(far, 1)+np.roll(far, -1))
        far = np.minimum(far, .80)+gap*.6+rx*.45
        p = np.stack([np.sin(a)*far, y+wave(a), np.cos(a)*far+centre[2]], 1)
        # Long hair falls over it.
        fig.wraps = getattr(fig, 'wraps', [])+[(centre, y-ry, y+ry+abs(wave(math.pi)), far+rx*1.1)]
        # Folds run along the scarf and wander a little.
        k = 1+.07*np.sin(3*a+lean)+.05*np.sin(7*a+2.*lean)
        tube(fig, p, rx*k, ry*(1+.06*np.sin(4*a+lean)), [0, 1., 0], fabric, slot, closed=True, cols=14)
    wrap(base, thick*.85, lambda a: -.16*np.cos(a)+.02*np.sin(2*a), thick, tall, .4)
    wrap(base-.20, thick*.95, lambda a: -.20*np.cos(a)+.03*np.sin(a+1.), thick*.9, tall*.72, 1.7)
    if end:
        top = base-.35
        ys = np.linspace(top, top-end, 14)
        x = .22+.10*np.linspace(0, 1, 14)
        z = np.convolve(np.pad(profile(fig, x, ys), 2, 'edge'), np.ones(5)/5, 'valid')
        z[1:] = np.minimum.accumulate(np.maximum(z[1:], profile(fig, x[1:], ys[1:])))*.5+z[1:]*.5
        path = np.stack([x, ys, z+.15+.04*np.linspace(0, 1, 14)], 1)
        tube(fig, path, np.full(14, .07), np.full(14, .33), [1., 0, 0], fabric, slot, cols=8)


def hood(fig, up=False, fur=False, fabric=QUILT, slot=EXTRA, gap=.30, lining=TRIM, lean=.52):
    """Hood of a jacket, on the head or lying on the back."""
    at = anchor(fig)
    if up:
        eye, c, r = skull(fig)
        neck = at('neck01')
        rows, cols = 13, 34
        c = np.array([0., eye[1]-.12, c[2]-.05])
        rx, ry, rz = r[0]+gap, r[1]+gap+.12, r[2]+gap
        a = np.linspace(0, math.tau, cols, endpoint=False)
        first = math.acos(np.clip(lean, -1, 1))
        pts = []
        for t in np.linspace(first, math.pi-.16, rows):
            x, y = math.sin(t)*np.sin(a), math.sin(t)*np.cos(a)
            down = np.clip(-y, 0, 1)
            pts.append(np.stack([x*rx*(1-.10*down), c[1]+y*np.where(y > 0, ry, ry+.42), c[2]+math.cos(t)*rz+.05*np.where(y > 0, y, 0)-.10*down], 1))
        p = np.vstack(pts)
        q = grid(rows, cols, True)
        m = len(p)
        p = np.vstack([p, p[-cols:].mean(0)-[0, 0, .05]])
        j = np.arange(0, cols, 2)
        q = np.vstack([q, np.stack([np.full(len(j), m), m-cols+j, m-cols+(j+1) % cols, m-cols+(j+2) % cols], 1)])
        if ((p[q].mean(1)-c)*np.cross(p[q[:, 1]]-p[q[:, 0]], p[q[:, 2]]-p[q[:, 0]])).sum() < 0:
            q = q[:, ::-1]
        head = weights(fig, p, 'head')
        k = ramp(-p[:, 1], -c[1]+.9, -c[1]+1.7)[:, None]
        w = head*(1-k)+weights(fig, p)*k
        uv = tube_uv(np.r_[np.tile(a/math.tau, rows), 0], np.r_[p[:m, 2], p[m, 2]], q, 1.)
        sew(fig, p, q, uv, fabric, slot, w)
        rim = p[:cols]
        if fur:
            tube(fig, rim+[0, 0, .02], .15, .17, [0, 0, 1.], WOOL, lining, w[:cols].repeat(10, 0), closed=True)
        fig.rim = lambda x: np.ones(len(x))
        return
    y = at('neck01')[1]+.10
    ring, a = neckline(fig, y, .10, 40)
    # Angles run from the front (0). Keep the part behind the shoulders.
    k = np.abs((a-math.pi))/2.0
    keep = np.nonzero(k < 1)[0]
    path, k = ring[keep], k[keep]
    s = np.sqrt(np.clip(1-k**2, 0, 1))
    back = path-ring.mean(0)
    back[:, 1] = 0
    back /= np.linalg.norm(back, axis=1, keepdims=True)
    big = .03+.36*s**1.3
    path = path+back*(big*.75)[:, None]+[0, 1., 0]*(.10-.16*s)[:, None]
    path = Hull(fig).clear(path, big*.72, 14)
    tube(fig, path, big, big*1.12, np.array([0, 1., 0])+back*.45, fabric, slot, cols=14)
    if fur:
        inner = path+[0, 1., 0]*(big*.95)[:, None]-back*(big*.35)[:, None]
        tube(fig, inner, .13, .13, [0, 1., 0], WOOL, lining, cols=8)


def kerchief(fig, slot=INNER, fabric=PLAIN, gap=.17):
    """Headscarf tied under the chin."""
    hood(fig, True, False, fabric, slot, gap, lean=.66)
    fig.bald = True
    eye, c, r = skull(fig)
    b = fig.body
    v = b.v[fig.near_id]
    chin = v[(np.abs(v[:, 0]) < .15) & (v[:, 1] > eye[1]-1.6) & (v[:, 1] < eye[1]-.9)]
    z = chin[:, 2].max()
    y = min(eye[1]-1.42, chin[:, 1].min()-.12)
    z -= .34
    ball(fig, [0, y, z-.10], [.17, .13, .13], fabric, slot)
    for e in (1, -1):
        t = np.linspace(0, 1, 6)
        tube(fig, np.stack([e*(.05+.26*t), y-.12-.42*t, z-.06+.10*t], 1), .035, .06+.10*t, [1., 0, 0], fabric, slot, weights(fig, np.zeros((48, 3)), 'neck02'), cols=8)


# Things to carry -------------------------------------------------------------

def strap(fig, pts, slot, half=.17, gap=.05, thick=.035, chest=None):
    """Flat band over the outer surface through the given points."""
    from scipy.interpolate import CubicSpline
    pts = np.asarray(pts, float)
    t = np.linspace(0, 1, 30)
    path = CubicSpline(np.linspace(0, 1, len(pts)), pts)(t)
    hull = Hull(fig)
    for _ in range(6):
        path = hull.clear(path, gap, 12)
        path[1:-1] += (.5*(path[:-2]+path[2:])-path[1:-1])*.5
    path = hull.clear(path, gap+.02, 12)
    for _ in range(10):
        path[1:-1] += (.5*(path[:-2]+path[2:])-path[1:-1])*.6
    if chest is None:
        path = hull.clear(path, gap*.6, 24)
    else:
        # Across the front the band keeps its line and only rises over the cloth.
        k = (ramp(t, .02, .10)*ramp(-t, -.47, -.38))[:, None]
        way = CubicSpline(np.linspace(0, 1, len(pts)), pts)(t)
        way[:, 2] = profile(fig, way[:, 0], way[:, 1])+gap
        for _ in range(3):
            up = .5*way[1:-1, 2]+.25*(way[:-2, 2]+way[2:, 2])
            way[1:-1, 2] = np.maximum(way[1:-1, 2], up)
        path = hull.clear(path, gap*.6, 24)*(1-k)+way*k
        for _ in range(4):
            path[1:-1] += (.5*(path[:-2]+path[2:])-path[1:-1])*.5*(t[1:-1, None] < .6)
        path[:, 2] += .03*k[:, 0]
        for _ in range(3):
            # Lift whole stretches of the band, not single points.
            lift = hull.clear(path, gap, 16)-path
            size = np.linalg.norm(lift, axis=1)
            for i in np.nonzero(size > .004)[0]:
                near = np.exp(-((np.arange(len(path))-i)/1.6)**2)[:, None]
                part = lift[i]*near
                more = (part*lift[i]).sum(1) > (lift*lift[i]).sum(1)
                lift[more] = part[more]
            path = path+lift*.8
    _, i = hull.tree.query(path, k=6)
    n = hull.n[i].mean(1)
    tube(fig, path, half, thick, n, PLAIN, slot, cols=8)


def backpack(fig, size=1., slot=INNER, straps=TRIM):
    at = anchor(fig)
    y = at('spine02')[1]+.25
    hull = Hull(fig)
    z = hull.p[(np.abs(hull.p[:, 0]) < .8) & (np.abs(hull.p[:, 1]-y) < 1.) & (hull.n[:, 2] < -.3), 2].min()
    body = [1.22*size, 1.72*size, .62*size]
    ball(fig, [0, y-.1, z-body[2]*.86], body, WOOL, slot, None, 4.2, 14, 28)
    ball(fig, [0, y-.75*size, z-body[2]*1.72], [.98*size, .82*size, .30*size], WOOL, slot, None, 4.2, 10, 24)
    sh = at('upperarm01.L')
    for e in (1, -1):
        x = e*abs(sh[0])*.52
        strap(fig, [[x*.9, y+1.0, z-.1], [x*.96, sh[1]+.45, sh[2]-.45], [x, sh[1]+.62, sh[2]+.15], [x*1.06, sh[1]-.05, sh[2]+1.],
                    [x*1.16, y+.15, sh[2]+1.2], [x*1.32, y-.75, sh[2]+.75], [x*1.12, y-1.15, z-.1]], straps)


def bag(fig, slot=INNER, side=-1, size=1., low=0.):
    """Small bag on a long strap across the chest."""
    at = anchor(fig)
    hip = at('upperleg01.L')
    hull = Hull(fig)
    y = hip[1]+.15-low
    m = (np.abs(hull.p[:, 1]-y) < .5) & (np.abs(hull.p[:, 0]) < 2.6)
    x = side*np.abs(hull.p[m, 0]).max()
    c = [x+side*.24*size, y, hip[2]+.15]
    ball(fig, c, [.30*size, .78*size, 1.0*size], PLAIN, slot, 'pelvis.'+('L' if side > 0 else 'R'), 4.5, 12, 24)
    sh = at('upperarm01.L')
    o = -side*abs(sh[0])*.50
    chest = at('spine02')[1]
    strap(fig, [[x, y+.72*size, c[2]+.25], [x*.55, chest-.3, sh[2]+1.35], [o*.55, sh[1]-.45, sh[2]+1.15], [o, sh[1]+.55, sh[2]+.1],
                [o*.6, sh[1]-.35, sh[2]-.9], [x*.45, chest-.4, sh[2]-1.1], [x, y+.72*size, c[2]-.25]], slot, .09, chest=sh)


def boots(fig, high, gap=.075, slot=LEATHER, fabric=PLAIN, trim=None):
    """Shafts over the ankles, `high` in shares of the leg below the crotch."""
    at = anchor(fig)
    b = fig.body
    crotch, foot = at('upperleg01.L')[1]-.95, at('foot.L')[1]
    y1 = foot+(crotch-foot)*high
    q = pattern(fig, 'helper-tights')
    c = b.v[q].mean(1)
    keep = (c[:, 1] > foot-.30) & (c[:, 1] < y1) & (np.abs(c[:, 0]) < 2.9)
    used, q = compact(q[keep])
    p0 = b.v[used]
    e, rim = edges(q)
    edge = np.zeros(len(p0), bool)
    edge[np.unique(e[rim])] = True
    p = p0+normals(p0, q)*(gap+.05*ramp(p0[:, 1], y1-1., y1))[:, None]
    p = smooth(p, q, 6, hold=np.where(edge, .7, 0.))
    p[edge & (p[:, 1] > y1-.4), 1] = y1-.05
    p = Hull(fig, high > .3).clear(p, .045)
    w = b.W[used]
    sew(fig, p, q, np.zeros((len(q), 4, 2)), fabric, slot, w)
    if trim is not None:
        for k in (1, -1):
            top = edge & (p[:, 1] > y1-.4) & (p[:, 0]*k > 0)
            r = p[loop(q, top)]
            mid = r.mean(0)
            out = (r-mid)*[1, 0, 1]
            out /= np.linalg.norm(out, axis=1, keepdims=True)
            b0 = np.arange(len(r))/len(r)*math.tau
            fuzz = 1+.22*np.sin(b0*5+k)+.16*np.sin(b0*9+2.)
            ring = np.stack([r+out*(o*fuzz)[:, None]+np.stack([0*b0, h+.03*np.sin(b0*7+o*20), 0*b0], 1) if 0 < i < 7 else r+out*o+[0, h, 0]
                             for i, (o, h) in enumerate(((-.05, .04), (.02, .10), (.07, .07), (.095, -.05), (.09, -.20), (.07, -.33), (.035, -.43), (-.03, -.47)))])
            n = ring.shape[1]
            pts = ring.reshape(-1, 3)
            g = grid(8, n, True)
            _, i = cKDTree(p).query(pts)
            sew(fig, pts, g, np.zeros((len(g), 4, 2)), 'wool', trim, w[i], hem=False)
    cover(fig, used, edge)


def pockets(fig, y, x=.80, half=.34, high=.62, slot=EXTRA, fabric=PLAIN, lift=.15):
    """Patch pockets with a flap on the front of a parka, height above the crotch."""
    at = anchor(fig)
    y = at('upperleg01.L')[1]-.95+y
    for s in (1, -1):
        for w, y0, y1, up in ((half, y-high/2, y+high/2, lift), (half+.03, y+high/2-.18, y+high/2+.03, lift+.045)):
            u, v = np.linspace(-1, 1, 7), np.linspace(1, -1, 6)
            U, V = np.meshgrid(u, v)
            X, Y = s*x+U*w, (y0+y1)/2+V*(y1-y0)/2
            Z = profile(fig, X, Y)
            rim = np.maximum(np.abs(U), np.abs(V)) > .99
            p = np.stack([X, Y, Z+np.where(rim, -.03, up)], -1).reshape(-1, 3)
            q = grid(6, 7)[:, ::-1]
            part = sew(fig, p, q, box_uv(6, 7, w*2, y1-y0)[q], fabric, slot, follow(fig, p), hem=False)
            fig.hull.pop()
