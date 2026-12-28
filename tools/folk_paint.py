"""Texture arrays for the pedestrians.

folk_skin: RGB colour, A share of hair (scalp and eyebrows, dyed at runtime).
   Each layer packs the head, the body, the hands with the feet and one eye.
   The last layer holds four pairs of shoes in their own colours.
folk_cloth: R lightness of the fabric (128 is the plain dye), GB normal map,
   A opacity of hair cards, or the share of the second dye on a garment.
"""
import math
import sys
import cv2
import numpy as np
from PIL import Image
import folk_source as s

SIZE = 1024
TEX = s.Path(__file__).resolve().parents[1]/'tex'
# target x0,y0,w,h in a layer <- source rectangle x0,y0,w,h of the 2048 sheet
HEAD = (0, 0, 552, 1024, 1302, 364, 744, 1390)
BODY = (554, 0, 470, 524, 0, 40, 1560, 1740)
HANDS = (554, 526, 470, 220, 735, 1640, 835, 392)
EYE = (554, 748, 200, 200)

# Sheets that the CC0 list of the authors names one by one (docs/people.md).
YM, YM2, MM, OM = [f'{a}_lightskinned_male_diffuse{b}' for a, b in (('young', ''), ('young', '2'), ('middleage', ''), ('old', ''))]
YF, YF2, MF, OF = [f'{a}_lightskinned_female_diffuse{b}' for a, b in (('young', ''), ('young', '2'), ('middleage', ''), ('old', ''))]
# One layer for every person of folk.py:
# sheet, eyebrow, its density, eye colour, stubble, freckles, redness
FACES = [(YM, 4, .72, 'brown', .0, .0, 1.), (YM2, 5, .50, 'grey', .40, .15, .95), (MM, 12, .62, 'brown', .75, .1, 1.25),
         (MM, 9, .66, 'grey', 1., .0, 1.1), (OM, 10, .42, 'blue', .5, .5, 1.3),
         (YF, 5, .48, 'brown', 0., .0, 1.), (YF2, 1, .45, 'bluegreen', 0., .3, .9), (MF, 1, .45, 'grey', 0., .1, 1.),
         (MF, 5, .42, 'brownlight', 0., .1, 1.2), (OF, 1, .38, 'blue', 0., .45, 1.1), (OF, 5, .36, 'brown', 0., .25, 1.),
         (YM, 4, .42, 'blue', 0., .3, 1.1), (YM2, 5, .42, 'green', 0., .6, 1.05), (YM2, 1, .42, 'brownlight', 0., .3, 1.05)]
SKINS = [f[0] for f in FACES]
SHOES = ['shoes01', 'shoes03', 'shoes05', 'shoes06']
SUITS = ['male_casualsuit04', 'male_casualsuit02', 'male_casualsuit03', 'male_casualsuit05', 'male_casualsuit06',
         'female_casualsuit01', 'female_elegantsuit01']
HAIR = ['short01', 'short02', 'short04', 'bob01', 'bob02', 'long01', 'ponytail01']
CLOTH = SUITS+HAIR+['quilt', 'wool']


def picture(path, mode='RGB', size=None):
    im = Image.open(path).convert(mode)
    if size and im.size != (size, size):
        im = im.resize((size, size), Image.LANCZOS)
    return np.asarray(im).astype(np.float32)/255.


def coverage(m, size, faces=None):
    """Area of the UV islands, one texel fatter than the polygons."""
    q = m['texco'][m['fuvs'] if faces is None else m['fuvs'][faces]].copy()
    q[..., 1] = 1.-q[..., 1]
    mask = np.zeros((size, size), np.uint8)
    for f in np.round(q*size).astype(np.int32):
        cv2.fillConvexPoly(mask, f, 1)
    return cv2.dilate(mask, np.ones((3, 3), np.uint8))


def bleed(img, mask):
    """Continue the islands outwards. Mip levels then never pick up a border."""
    _, lab = cv2.distanceTransformWithLabels(1-mask, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.nonzero(mask)
    table = np.zeros(lab.max()+1, int)
    table[lab[ys, xs]] = np.arange(len(ys))
    k = table[lab]
    return img[ys[k], xs[k]]


def components(m):
    q = m['fvert']
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    g = coo_matrix((np.ones(q.size), (q.ravel(), np.roll(q, 1, 1).ravel())), (len(m['coord']),)*2)
    _, lab = connected_components(g, False)
    return lab[q[:, 0]]


def neutral():
    b = s.base()
    v, _ = s.shape(b['coord'], s.macro(1., .5, .5, .5, .5, .5))
    return b, v


def position_map(b, v, size):
    """Object position of every head texel."""
    out = np.full((size, size, 3), np.nan, np.float32)
    keep = b['names'] == 'body'
    for f, u in zip(b['fvert'][keep], b['fuvs'][keep]):
        q = b['texco'][u]
        if q[:, 0].min() < .625:
            continue
        p = np.stack([q[:, 0]*size, (1.-q[:, 1])*size], 1)
        for t in ((0, 1, 2), (0, 2, 3)):
            a, c, d = p[list(t)]
            lo = np.maximum(np.floor(np.minimum(np.minimum(a, c), d)).astype(int)-1, 0)
            hi = np.minimum(np.ceil(np.maximum(np.maximum(a, c), d)).astype(int)+2, size)
            y, x = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]]
            e = (c[0]-a[0])*(d[1]-a[1])-(c[1]-a[1])*(d[0]-a[0])
            if abs(e) < 1.e-6:
                continue
            w1 = ((x-a[0])*(d[1]-a[1])-(y-a[1])*(d[0]-a[0]))/e
            w2 = ((c[0]-a[0])*(y-a[1])-(c[1]-a[1])*(x-a[0]))/e
            ok = (w1 > -.06) & (w2 > -.06) & (w1+w2 < 1.06)
            pos = v[f[t[0]]]*(1-w1-w2)[..., None]+v[f[t[1]]]*w1[..., None]+v[f[t[2]]]*w2[..., None]
            out[y[ok], x[ok]] = pos[ok]
    return out


def raster(quads, uvs, values, size):
    """Interpolate vertex values over UV islands."""
    out = np.full((size, size, values.shape[1]), np.nan, np.float32)
    sure = np.zeros((size, size), bool)
    for f, q in zip(quads, uvs):
        p = np.stack([q[:, 0]*size, (1.-q[:, 1])*size], 1)
        for t in ([0, 1, 2], [0, 2, 3]):
            a, c, d = p[t]
            lo = np.maximum(np.floor(np.minimum(np.minimum(a, c), d)).astype(int)-1, 0)
            hi = np.minimum(np.ceil(np.maximum(np.maximum(a, c), d)).astype(int)+2, size)
            y, x = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]]
            e = (c[0]-a[0])*(d[1]-a[1])-(c[1]-a[1])*(d[0]-a[0])
            if abs(e) < 1.e-6:
                continue
            w1 = ((x-a[0])*(d[1]-a[1])-(y-a[1])*(d[0]-a[0]))/e
            w2 = ((c[0]-a[0])*(y-a[1])-(c[1]-a[1])*(x-a[0]))/e
            ok = (w1 > -.08) & (w2 > -.08) & (w1+w2 < 1.08)
            v = values[f[t[0]]]*(1-w1-w2)[..., None]+values[f[t[1]]]*w1[..., None]+values[f[t[2]]]*w2[..., None]
            # The margin around a polygon is a guess: its neighbour knows better.
            firm = (w1 > -.002) & (w2 > -.002) & (w1+w2 < 1.002)
            ok &= firm | ~sure[y, x]
            out[y[ok], x[ok]] = v[ok]
            sure[y[firm], x[firm]] = True
    return out


def waves(p, rng, length, stretch, count=26):
    """Creases across the given axis: wavelength in decimetres."""
    h = np.zeros(p.shape[:2], np.float32)
    axis = stretch/np.linalg.norm(stretch)
    for _ in range(count):
        d = axis+rng.normal(size=3)*.42
        d /= np.linalg.norm(d)
        k = d*math.tau/(length*rng.uniform(.7, 1.6))
        h += np.cos(p @ k.astype(np.float32)+rng.uniform(0, math.tau))
    h /= math.sqrt(count/2.)
    return np.tanh(h*1.1)


def drape(name, m, faces, size):
    """Creases of a soft garment and the stitching along its hems."""
    b, _ = neutral()
    v, _ = s.shape(b['coord'], s.macro(0. if name.startswith('female') else 1., .5, .5, .5, .5, .5))
    p3 = s.fit(m, v)
    q, u = m['fvert'][faces], m['texco'][m['fuvs'][faces]]
    pos = raster(q, u, p3, size)
    rng = np.random.default_rng(len(name)+int(q[0, 0]))
    P = np.nan_to_num(pos)
    x, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
    top, low = np.nanmax(pos[..., 1]), np.nanmin(pos[..., 1])
    ramp = lambda a, lo, hi: np.clip((a-lo)/(hi-lo), 0, 1)
    sleeve = ramp(x, 1.9, 2.5)*ramp(y, 1.5, 2.6)
    pit = np.array([1.75, top-2.15, -.1])
    r = np.sqrt((x-pit[0])**2+(y-pit[1])**2+.35*(z-pit[2])**2)
    Q = P.copy()
    Q[..., 0] = x
    h = waves(Q, rng, .82, np.array([.25, 1., .1]))*(.25+.75*ramp(y, top-2.3, top-3.8))*(1-sleeve)*.9
    h += waves(P, rng, 1.25, np.array([1., .12, .5]))*ramp(y, low+2.2, low+.3)*(1-sleeve)*.8
    h += np.sin(np.arctan2(y-pit[1], pit[0]-x)*9.+1.6*np.sin(r*2.1+1.))*np.exp(-((r-.75)/.75)**2)*.9
    h += waves(P, rng, .62, np.array([.7, .7, -.35]))*sleeve*1.05
    # Stitching: open edges of the mesh drawn into the sheet.
    e = np.sort(np.stack([q, np.roll(q, -1, 1)], -1).reshape(-1, 2), 1)
    eu = np.stack([u, np.roll(u, -1, 1)], 2).reshape(-1, 2, 2)
    _, inv, cnt = np.unique(e, axis=0, return_inverse=True, return_counts=True)
    rim = np.ones((size, size), np.uint8)
    for a, c in eu[cnt[inv.ravel()] == 1]:
        cv2.line(rim, (int(a[0]*size), int((1-a[1])*size)), (int(c[0]*size), int((1-c[1])*size)), 0, 1)
    gx = np.linalg.norm(np.nan_to_num(np.gradient(pos, axis=1)), axis=2)
    gy = np.linalg.norm(np.nan_to_num(np.gradient(pos, axis=0)), axis=2)
    metric = max(1.e-4, float(np.median(gx[(gx > 0) & (gx < .1)])))
    dist = cv2.distanceTransform(rim, cv2.DIST_L2, 5)*metric
    calm = np.clip(dist/.25, .15, 1)
    h = cv2.GaussianBlur((h*calm).astype(np.float32), (0, 0), .035/metric*.5)*.024
    groove = np.exp(-((dist-.21)/.022)**2)
    h = h-.010*groove+.005*(dist < .21)
    sx = cv2.GaussianBlur(np.gradient(h, axis=1)/np.maximum(gx, metric*.4), (0, 0), .8)
    sy = cv2.GaussianBlur(np.gradient(h, axis=0)/np.maximum(gy, metric*.4), (0, 0), .8)
    k = 1./np.sqrt(1+sx*sx+sy*sy)
    bad = np.isnan(pos[..., 0])
    nx, ny = np.clip(.5-.5*sx*k, 0, 1), np.clip(.5+.5*sy*k, 0, 1)
    light = np.clip(1+h*7.-.16*groove, .6, 1.2)
    for a, d in ((nx, .5), (ny, .5), (light, 1.)):
        a[bad] = d
    return nx, ny, light


def project(pos, m, p, art):
    """Paint a card on the face, looking along Z."""
    lo, hi = p[:, :2].min(0), p[:, :2].max(0)
    k = 1500./(hi[0]-lo[0])
    w, h = (np.ceil((hi-lo)*k).astype(int)+2)
    sheet = np.zeros((h, w, 4), np.float32)
    size = art.shape[0]
    order = np.argsort(p[m['fvert']][:, :, 2].mean(1))
    for i in order:
        dst = ((p[m['fvert'][i]][:, :2]-lo)*k).astype(np.float32)
        q = m['texco'][m['fuvs'][i]]
        src = np.stack([q[:, 0]*size, (1.-q[:, 1])*size], 1).astype(np.float32)
        for t in ([0, 1, 2], [0, 2, 3]):
            a = cv2.getAffineTransform(src[t], dst[t])
            x0, y0 = np.maximum(np.floor(dst[t].min(0)).astype(int)-1, 0)
            x1, y1 = np.minimum(np.ceil(dst[t].max(0)).astype(int)+2, [w, h])
            if x1 <= x0 or y1 <= y0 or not np.isfinite(a).all():
                continue
            a[:, 2] -= [x0, y0]
            part = cv2.warpAffine(art, a, (int(x1-x0), int(y1-y0)), flags=cv2.INTER_AREA)
            mask = np.zeros(part.shape[:2], np.uint8)
            cv2.fillConvexPoly(mask, np.round(dst[t]-[x0, y0]).astype(np.int32), 1)
            here = sheet[y0:y1, x0:x1]
            here[mask > 0] = np.maximum(here[mask > 0], part[mask > 0])
    x = np.nan_to_num((pos[..., 0]-lo[0])*k, nan=-9.).astype(np.float32)
    y = np.nan_to_num((pos[..., 1]-lo[1])*k, nan=-9.).astype(np.float32)
    got = cv2.remap(sheet, x, y, cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
    front = pos[..., 2] > p[:, 2].min()-.12
    return got*front[..., None]


def skins():
    b, v = neutral()
    pos = position_map(b, v, 2048)
    body = dict(b)
    keep = b['names'] == 'body'
    mask = coverage(body, 2048, keep)
    top = np.nanmax(pos[..., 1])
    eye = s.cloth('eyes', 'high-poly')
    ey = s.fit(eye, v)
    brow_y = ey[:, 1].mean()+.16
    y, z = pos[..., 1], pos[..., 2]
    ear = ey[:, 2].max()-.95
    hairline = np.clip((y-(top-.62))/.18, 0, 1)
    side = np.clip((ear+.42-z)/.22, 0, 1)*np.clip((y-(ey[:, 1].mean()-.42))/.3, 0, 1)
    region = np.nan_to_num(np.maximum(hairline, side))
    out = []
    P = np.nan_to_num(pos, nan=-40.)
    x = np.abs(pos[..., 0])
    ex, ey0, ez = float(np.abs(ey[:, 0]).mean()), float(ey[:, 1].mean()), float(ey[:, 2].max())
    blob = lambda cx, cy, rx, ry, back: np.nan_to_num(np.exp(-((x-cx)/rx)**2-((y-ey0-cy)/ry)**2)*np.clip((z-ez+back)/.25, 0, 1))
    cheek, tip, chin = blob(.47, -.47, .30, .30, .9), blob(0., -.46, .16, .16, .1), blob(0., -1.24, .25, .15, .5)
    under, lid, brow = blob(ex, -.19, .20, .075, .5), blob(ex, .115, .24, .06, .5), blob(0., .60, .75, .30, .6)
    ears = np.nan_to_num(np.clip((x-.70)/.10, 0, 1)*np.clip((ez-.55-z)/.2, 0, 1)*np.exp(-((y-ey0+.15)/.42)**2))
    # The hollow beside the lips and the crease under the lower lip.
    lips = blob(0., -.86, .30, .11, .35)
    jaw = np.nan_to_num(np.clip((ey0-.52-y)/.22, 0, 1)*np.clip((y-ey0+1.72)/.25, 0, 1)*np.clip((z-ez+1.35)/.4, 0, 1))*(1-lips)
    band = []
    rng = np.random.default_rng(21)
    for length in (.75, .26, .085, .034):
        h = np.zeros(P.shape[:2], np.float32)
        for _ in range(26):
            d = rng.normal(size=3)
            k = (d/np.linalg.norm(d)*math.tau/(length*rng.uniform(.7, 1.5))).astype(np.float32)
            h += np.cos(P @ k+rng.uniform(0, math.tau))
        band.append(h/math.sqrt(13.))
    for i, (name, brows, dense, iris, stubble, freckles, flush) in enumerate(FACES):
        c = picture(s.ROOT/'mh/skins/textures'/f'{name}.png')
        c = bleed(c, mask)
        face = (x < .62) & (x > .28) & (np.abs(y-ey0) < .75) & (np.abs(y-ey0) > .2) & (z > ez-.55)
        mean = np.median(c[face], 0)
        # Even out the exposure of the sources, keep their own undertone.
        goal = np.array([.735, .560, .462])
        c = np.clip(c*(goal/mean)**.80, 0, 1)
        mean = np.median(c[face], 0)
        nose = np.nan_to_num(np.exp(-(pos[..., 0]/.26)**2-((y-ey0+.42)/.34)**2)*(z > ez-.1))[..., None]
        l0 = (c @ [.3, .55, .15])[..., None]
        c = c*(1-.55*nose)+.55*nose*l0*mean/float(mean @ [.3, .55, .15])
        lum = c @ [.3, .55, .15]
        base = float(mean @ [.3, .55, .15])
        a = region*np.clip((base*.97-lum)/(base*.34), 0, 1)
        a = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 1.2)
        # Pores, small veins and wrinkles of the source, a little stronger.
        fine = lum-cv2.GaussianBlur(lum.astype(np.float32), (0, 0), 3.)
        wide = lum-cv2.GaussianBlur(lum.astype(np.float32), (0, 0), 14.)
        n0, n1, n2, n3 = band
        gain = 1.+1.3*fine/base+.45*wide/base+.012*n0+.012*n1+.013*n2*(.6+.4*n1)+.016*n3
        c = c*gain[..., None]
        # Blood under the skin: uneven, strongest on cheeks, nose and ears.
        red = flush*(.30*cheek*(1+.20*n0+.10*n2)+.26*tip+.34*ears+.12*chin+.12*blob(0., -.60, .30, .10, .2))+.030*(n0+.6*n1)
        red = np.clip(red, -.12, 1.)[..., None]
        c = c*(1-red*np.array([.045, .235, .225]))
        sallow = np.clip(.34*under+.08*brow*(.5+.5*n0), 0, 1)[..., None]
        c = c*(1-sallow*np.array([.17, .15, .06]))
        c = c*(1-.34*lid)[..., None]
        if stubble:
            hairs = np.clip(.66+.26*n3+.08*n2, 0, 1)
            m = (stubble*jaw*hairs)[..., None]
            c = c*(1-m*np.array([.25, .235, .205]))
        if freckles:
            spots = np.clip((n2*.35+n3*.95+.25*n1)-1.30, 0, .8)/.8
            m = np.clip(freckles*spots*(.35+cheek+tip+.4*brow), 0, .8)[..., None]
            c = c*(1-m*np.array([.20, .27, .31]))
        c = np.clip(c, 0, 1)
        n = f'eyebrow{brows:03d}'
        m = s.cloth('eyebrows', n)
        art = picture(s.ROOT/'mh/eyebrows'/n/f'{n}.png', 'RGBA')
        # Raise the inner ends: the plain card frowns.
        calm = pos.copy()
        calm[..., 1] += .006-(.010 if name in (YM, YM2, MM, OM) else .030)*np.clip(1-(x-.10)/.42, 0, 1)
        got = project(calm, m, s.fit(m, v), art)[..., 3]
        soft = cv2.GaussianBlur(got, (0, 0), 2.2)
        got = np.clip(got*.95+soft*.55, 0, 1.)*dense
        a = np.maximum(a, got)
        n = 'eyelashes01' if name in (YM, YM2, MM, OM) else 'eyelashes02'
        m = s.cloth('eyelashes', n)
        art = picture(s.ROOT/'mh/eyelashes'/n/f'{n}.png', 'RGBA')
        lash = cv2.GaussianBlur(project(pos, m, s.fit(m, v), art)[..., 3], (0, 0), 1.3)
        c = c*(1.-(.70 if n[-1] == '1' else .84)*np.clip(lash*1.4, 0, 1)[..., None])
        full = np.dstack([c, a])
        layer = np.zeros((SIZE, SIZE, 4), np.float32)
        layer[...] = [*mean, 0.]
        for x0, y0, w, h, sx, sy, sw, sh in (HEAD, BODY, HANDS):
            layer[y0:y0+h, x0:x0+w] = cv2.resize(full[sy:sy+sh, sx:sx+sw], (w, h), interpolation=cv2.INTER_AREA)
        e = picture(s.ROOT/'mh/eyes/materials'/f'{iris}_eye.png', 'RGB', 1024)
        x0, y0, w, h = EYE
        # The iris is the saturated or dark part. A dark ring closes it.
        hsv = cv2.cvtColor(e.astype(np.float32), cv2.COLOR_RGB2HSV)
        share = np.clip(cv2.GaussianBlur(((hsv[..., 1] > .30) | (hsv[..., 2] < .45)).astype(np.float32), (0, 0), 7.), 0, 1)
        ring = np.clip(4*share*(1-share), 0, 1)
        e = e*(1-share*.42)[..., None]*(1-.40*ring)[..., None]*np.array([.93, .90, .87])
        layer[y0:y0+h, x0:x0+w, :3] = cv2.resize(e, (w, h), interpolation=cv2.INTER_AREA)
        layer[y0:y0+h, x0:x0+w, 3] = 0.
        out.append(layer)
    layer = np.zeros((SIZE, SIZE, 4), np.float32)
    for i, n in enumerate(SHOES):
        c = picture(s.ROOT/'mh/clothes'/n/f'{n}_diffuse.png', 'RGB', 512)
        c = plain_shoe(bleed(c, coverage(s.cloth('clothes', n), 512)), n)
        layer[i//2*512:i//2*512+512, i % 2*512:i % 2*512+512, :3] = c
    out.append(layer)
    return out


def plain_shoe(c, name):
    """Sports shoes without any maker's marks."""
    dark = c.max(2) < .42
    green = c[..., 1]-c[..., 0] > .1
    zone = np.zeros(c.shape[:2], np.uint8)
    boxes = {'shoes05': [(96, 262, 204, 378, dark), (284, 262, 402, 378, dark), (180, 250, 312, 372, green),
                         (132, 78, 168, 112, None)],
             'shoes06': [(228, 398, 266, 428, None), (232, 196, 290, 236, None)]}.get(name, [])
    for x0, y0, x1, y1, m in boxes:
        zone[y0:y1, x0:x1] |= 1 if m is None else m[y0:y1, x0:x1].astype(np.uint8)
    if not boxes:
        return c
    zone = cv2.dilate(zone, np.ones((5, 5), np.uint8))
    return cv2.inpaint((c*255).astype(np.uint8), zone, 5, cv2.INPAINT_TELEA).astype(np.float32)/255.


def wear_ramp(x, a, b):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def stripes(name, m, faces, size, step=.34):
    """Straight woven stripes that follow the cut, not the sheet of the source."""
    b, _ = neutral()
    v, _ = s.shape(b['coord'], s.macro(0. if name.startswith('female') else 1., .5, .5, .5, .5, .5))
    p3 = s.fit(m, v)
    # Lines run over the folds, not along them.
    q = m['fvert'][faces]
    e = np.vstack([q[:, [i, (i+1) % 4]] for i in range(4)])
    e = np.vstack([e, e[:, ::-1]])
    n = np.bincount(e[:, 0], minlength=len(p3))
    rim = (n % 2 == 1) | (n < 7)
    for _ in range(14):
        mean = np.stack([np.bincount(e[:, 0], p3[e[:, 1], k], len(p3)) for k in range(3)], 1)/np.maximum(n, 1)[:, None]
        p3 = np.where((n > 0)[:, None], p3+(mean-p3)*np.where(rim, .1, .6)[:, None], p3)
    pos = np.nan_to_num(raster(m['fvert'][faces], m['texco'][m['fuvs'][faces]], p3, size))
    x, y = np.abs(pos[..., 0]), pos[..., 1]
    rig = once_rig()
    j = {n: s.joint(rig, v, rig['bones'][n]['head']) for n in ('upperarm01.L', 'lowerarm01.L', 'wrist.L', 'neck01')}
    P = np.stack([x, y, pos[..., 2]], -1)

    def around(a, e):
        """Distance around a sleeve, stripes along its axis."""
        d = (e-a)/np.linalg.norm(e-a)
        side = np.cross(d, [0, 0, 1.])
        side /= np.linalg.norm(side)
        r = P-a
        along = r @ d
        near = (np.abs(along-np.linalg.norm(e-a)/2) < .8*np.linalg.norm(e-a)) & (x > 1.7)
        # The sleeve hangs below the bone: measure from its own middle.
        mid = [np.median((r @ w)[near]) if near.any() else 0. for w in (side, np.cross(d, side))]
        far = np.hypot(r @ side-mid[0], r @ np.cross(d, side)-mid[1])
        return np.arctan2(r @ side-mid[0], r @ np.cross(d, side)-mid[1])*.62, along, far
    upper, along, far = around(j['upperarm01.L'], j['lowerarm01.L'])
    lower, past, far2 = around(j['lowerarm01.L'], j['wrist.L'])
    sleeve = np.where(past > 0, lower, upper)
    arm = (along > .12) & (np.where(past > 0, far2, far) < 1.05) & (x > 1.6)
    u = np.where(arm, sleeve, pos[..., 0])
    k = .5+.5*np.cos(u/step*math.tau)
    out = wear_ramp(k, .72, .93)
    collar = y > j['neck01'][1]-.12
    flank = ~arm & (x > 1.5) & (y < j['upperarm01.L'][1]-.5)
    return np.where(collar | flank, 0., out).astype(np.float32)


_rig = []


def once_rig():
    if not _rig:
        _rig.append(s.rig()[0])
    return _rig[0]


def garment(name):
    n = 1024
    m = s.cloth('clothes', name)
    root = s.ROOT/'mh/clothes'/name
    c = picture(root/f'{name}_diffuse.png', 'RGB', 2048)
    lab = components(m)
    whole = coverage(m, 2048)
    light = np.full((2048, 2048), .5, np.float32)
    second = np.zeros((2048, 2048), np.float32)
    for k in np.unique(lab):
        area = coverage(m, 2048, lab == k) > 0
        if area.sum() < 9000:
            continue
        px = c[area]
        hsv = cv2.cvtColor(c, cv2.COLOR_RGB2HSV)
        lum = c @ np.array([.3, .55, .15], np.float32)
        blue = np.median(px, 0)
        plain = name in ('male_casualsuit04', 'male_casualsuit02', 'female_casualsuit01', 'female_casualsuit02')
        if plain and blue[2] > .5 and blue[2]-blue[0] > .33:
            # Remove the emblem, keep the contrast piping of the collar and hem.
            marks = area & ((hsv[..., 0] < 60) & (hsv[..., 1] > .4) | (hsv[..., 1] < .42))
            grown = cv2.dilate(marks.astype(np.uint8), np.ones((7, 7), np.uint8))
            lum = cv2.inpaint((lum*255).astype(np.uint8), grown, 5, cv2.INPAINT_TELEA).astype(np.float32)/255.
            count, lb, stats, _ = cv2.connectedComponentsWithStats(cv2.dilate(marks.astype(np.uint8), np.ones((25, 25), np.uint8)))
            for j in range(1, count):
                x, y0, w, h, _ = stats[j]
                if max(w, h) < 470:
                    marks[lb == j] = False
            second[area] = cv2.GaussianBlur(marks.astype(np.float32), (0, 0), .8)[area]
        elif name == 'male_casualsuit06' and np.median(hsv[area][:, 1]) < .1:
            marks = area & (hsv[..., 1] > .1) | area & (lum < .66)
            grown = cv2.dilate(marks.astype(np.uint8), np.ones((9, 9), np.uint8))
            lum = cv2.inpaint((lum*255).astype(np.uint8), grown, 7, cv2.INPAINT_TELEA).astype(np.float32)/255.
        elif name in ('male_casualsuit03', 'male_casualsuit05', 'female_elegantsuit01') and np.percentile(px[:, 0]-px[:, 1], 80) > .08:
            second[area] = stripes(name, m, lab == k, 2048)[area]
            lum = np.full_like(lum, .5)
        ref = np.median(lum[area])
        # Lift only a part of the contrast of worn denim.
        r = np.clip(lum/max(ref, .02), .2, 1.9)
        light[area] = np.clip(.5*r**(.72 if ref < .5 else .9), .1, .98)[area]
    f = root/f'{name}_ao.png'
    if f.exists():
        ao = picture(f, 'L', 2048)
        light *= .42+.58*np.clip(ao, .28, 1.)/max(.6, np.percentile(ao[whole > 0], 70))
    f = root/f'{name}_normal.png'
    if f.exists():
        nm = picture(f, 'RGB', 2048)
        nm = cv2.GaussianBlur(nm, (0, 0), .8)
    else:
        nm = np.dstack([np.full((2048, 2048), .5, np.float32)]*2+[np.ones((2048, 2048), np.float32)])
    for k in np.unique(lab):
        area = coverage(m, 2048, lab == k) > 0
        if area.sum() < 60000 or nm[..., 0][area].std() > .022:
            continue
        nx, ny, shade = drape(name, m, lab == k, 2048)
        amount = .45 if name.startswith('male_elegant') else 1.
        nm[..., 0] = np.where(area, nm[..., 0]+(nx-.5)*amount, nm[..., 0])
        nm[..., 1] = np.where(area, nm[..., 1]+(ny-.5)*amount, nm[..., 1])
        light = np.where(area, light*(1+(shade-1)*amount), light)
    full = np.dstack([light, nm[..., 0], nm[..., 1], second]).astype(np.float32)
    return cv2.resize(bleed(full, whole), (n, n), interpolation=cv2.INTER_AREA)


def hair(name):
    root = s.ROOT/'mh/hair'/name
    c = picture(next(root.glob('*_diffuse.png')), 'RGBA', 2048)
    lum = c[..., :3] @ np.array([.3, .55, .15], np.float32)
    a = c[..., 3]
    solid = a > .5
    ref = np.median(lum[solid])
    low = cv2.GaussianBlur(lum*a, (0, 0), 60)/np.maximum(cv2.GaussianBlur(a, (0, 0), 60), .01)
    # Even out the broad tone and keep strands and roots.
    r = np.clip((lum+.02)/(low**.55*ref**.45+.02), .2, 2.4)**1.35
    light = np.clip(.5*r, .1, 1.)
    light = bleed(light[..., None], solid.astype(np.uint8))[..., 0]*(1-np.clip(a*2, 0, 1))+light*np.clip(a*2, 0, 1)
    dy, dx = np.gradient(cv2.GaussianBlur(lum/max(ref, .05), (0, 0), 1.3))
    # Fine strands along the locks, and ends that thin out one by one.
    gx, gy = cv2.GaussianBlur(dx, (0, 0), 9.), cv2.GaussianBlur(dy, (0, 0), 9.)
    rng = np.random.default_rng(5)
    strand = cv2.GaussianBlur(rng.normal(size=(2048, 2048)).astype(np.float32), (0, 0), sigmaX=1.1, sigmaY=16.)
    strand /= strand.std()
    light = np.clip(light*(1+.10*strand), .05, 1.)
    inside = cv2.distanceTransform((a > .35).astype(np.uint8), cv2.DIST_L2, 5)
    thin = np.clip((inside+7.*strand)/22., 0, 1)
    a = a*(.25+.75*thin)
    full = np.dstack([light, np.clip(.5-dx*1.6, 0, 1), np.clip(.5+dy*1.6, 0, 1), a]).astype(np.float32)
    small = cv2.resize(full, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    return small


def height_layer(h, strength, light, second=None):
    dy = (np.roll(h, -1, 0)-np.roll(h, 1, 0))*strength
    dx = (np.roll(h, -1, 1)-np.roll(h, 1, 1))*strength
    k = 1./np.sqrt(1+dx*dx+dy*dy)
    return np.dstack([light, .5-.5*dx*k, .5+.5*dy*k, np.zeros_like(h) if second is None else second]).astype(np.float32)


def noise(rng, scale, n=SIZE):
    """Seamless band of noise."""
    f = np.fft.fftfreq(n)*n
    r = np.hypot(*np.meshgrid(f*scale[0], f*scale[1]))
    w = np.exp(-(np.log(np.maximum(r, .01)))**2/.6)
    x = np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n)))*w).real
    return (x/x.std()).astype(np.float32)


def quilt():
    rng = np.random.default_rng(4)
    y, x = np.mgrid[0:SIZE, 0:SIZE]/SIZE
    # One tile is 48 cm: six horizontal tubes with gathered stitching.
    t = (y*6.+.012*noise(rng, (.06, .3))) % 1.
    tube = np.abs(np.sin(np.pi*t))**.55
    pull = np.exp(-(np.minimum(t, 1-t)/.17)**2)
    folds = noise(rng, (.028, .2))*(.25+pull)+.4*noise(rng, (.06, .09))
    h = tube+.13*folds
    light = np.clip(.5*(.62+.4*tube+.05*folds), 0, 1)
    return height_layer(h.astype(np.float32), 7.5, light)


def wool():
    rng = np.random.default_rng(9)
    f = noise(rng, (.012, .012))*.5+noise(rng, (.03, .02))*.35
    broad = noise(rng, (.3, .16))
    return height_layer((.12*f+.55*broad*.4).astype(np.float32), 2.4, np.clip(.5+.034*f+.012*broad, 0, 1))


def grid(layers, name, columns=5, preview=None):
    rows = -(-len(layers)//columns)
    sheet = np.zeros((rows*SIZE, columns*SIZE, 4), np.uint8)
    for i, a in enumerate(layers):
        y, x = divmod(i, columns)
        sheet[y*SIZE:(y+1)*SIZE, x*SIZE:(x+1)*SIZE] = np.clip(a*255.+.5, 0, 255).astype(np.uint8)
    Image.fromarray(sheet).save(TEX/f'{name}.png', compress_level=6)
    print(name, len(layers), 'layers', columns, 'x', rows, (TEX/f'{name}.png').stat().st_size//1000, 'KB')
    if preview:
        Image.fromarray(sheet[..., :3]).resize((columns*400, rows*400)).save(f'{preview}_{name}.jpg')
        Image.fromarray(sheet[..., 3]).resize((columns*400, rows*400)).save(f'{preview}_{name}_a.jpg')


if __name__ == '__main__':
    # usage: folk_paint.py [skin|cloth] [preview prefix]
    what = next((a for a in sys.argv[1:] if a in ('skin', 'cloth')), 'both')
    preview = next((a for a in sys.argv[1:] if a not in ('skin', 'cloth')), None)
    if what != 'cloth':
        grid(skins(), 'folk_skin', 4, preview)
    if what == 'skin':
        sys.exit()
    layers = [garment(n) for n in SUITS]+[hair(n) for n in HAIR]+[quilt(), wool()]
    grid(layers, 'folk_cloth', 4, preview)
