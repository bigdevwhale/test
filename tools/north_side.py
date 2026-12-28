"""Streets north of the centre: F. Engelsa, Goncharova, Mendeleeva.

Station s grows along the mapped line, d is positive to its right. Kerbs,
paths and the first row of trunks were read off a ground mosaic of the
panoramas of May 2025 and are good to about half a metre. Trees deeper in the
groves repeat the density seen in the pictures, not single trunks.
"""
from math import atan2
import numpy as np
from scipy import ndimage as nd


class Street:
    def __init__(self, name, ways, line, start, stop, left, right, drive, **more):
        self.name, self.ways, self.start, self.stop = name, ways, start, stop
        self.line = np.array([complex(*p) for p in line])
        self.len = abs(np.diff(self.line))
        self.dir = np.diff(self.line)/self.len
        self.sum = np.r_[0., np.cumsum(self.len)]
        self.left, self.right, self.axis = left, right, drive
        self.gaps = more.get("gaps", ([], []))
        self.asphalt, self.tiles = more.get("asphalt", []), more.get("tiles", [])
        self.lawns, self.paths = more.get("lawns", []), more.get("paths", [])
        self.kerbs, self.lights = more.get("kerbs", []), more.get("lamps", [])
        self.rows, self.clear = more.get("trees", []), more.get("clear", [])
        self.white = more.get("white", [])
        self.across = more.get("across", [])
        self.bare = more.get("bare", [])
        self.apron = more.get("apron", [])
        self.walks, self.shelf, self.pads = more.get("walks", []), more.get("shelf", []), more.get("pads", [])
        self.box = (self.line.real.min()-60., self.line.real.max()+60., self.line.imag.min()-60., self.line.imag.max()+60.)

    def near(self, x, z):
        a, b, c, d = self.box
        return (x > a) & (x < b) & (z > c) & (z < d)

    def seg(self, s):
        return int(np.clip(np.searchsorted(self.sum, s, side="right")-1, 0, len(self.len)-1))

    def point(self, s, d=0.):
        i = self.seg(s)
        return complex(self.line[i]+self.dir[i]*(s-self.sum[i]+1j*d))

    def along(self, s):
        return complex(self.dir[self.seg(s)])

    def local(self, x, z):
        q = np.asarray(x)+1j*np.asarray(z)
        best = np.full(q.shape, 1e9)
        s, d = np.zeros(q.shape), np.zeros(q.shape)
        for a, u, l, start in zip(self.line, self.dir, self.len, self.sum):
            r = (q-a)/u
            t = np.clip(r.real, 0., l)
            e = abs(r-t)
            k = e < best
            best = np.where(k, e, best)
            s = np.where(k, start+t, s)
            d = np.where(k, np.where(r.imag < 0., -e, e), d)
        return s, d, best

    def one(self, q):
        return (float(v) for v in self.local(q.real, q.imag))

    def edges(self, s):
        return _at(self.left, s), _at(self.right, s)

    def pairs(self, line):
        return [(q.real, q.imag) for q in (self.point(*p) for p in dense(line))]

    def surface(self):
        s = np.unique(np.r_[np.arange(self.start-5., self.stop+3.1, 2.), [p[0] for p in self.left+self.right]])
        o, e = self.edges(s)
        return self.pairs(list(zip(s, e))+list(zip(s[::-1], o[::-1])))

    def grade(self, hgt, gx, gz, stone, paved, dirt, mask, X0, Z0):
        st = np.arange(0., self.sum[-1], 1.)
        line = np.zeros(len(st))
        for off in (-1.5, 0., 1.5):
            q = np.array([self.point(a, off+float(_at(self.axis, a))) for a in st])
            line += nd.map_coordinates(hgt, [(q.imag-Z0)/2., (q.real-X0)/2.], order=1, mode="nearest")/3.
        line = nd.gaussian_filter1d(line, 3., mode="nearest")
        near = self.near(gx, gz)
        s, d, e = self.local(gx[near], gz[near])
        o, v = self.edges(s)
        side = np.full(np.shape(s), 3.)
        for a, b, w in self.apron:
            side = np.where((s > a) & (s < b) & (d > v), w, side)
        out = np.maximum(np.maximum(o-d, d-v), 0.)/side
        end = np.maximum(np.maximum(self.start-s, s-self.stop), 0.)/8.
        k = np.clip(1.-np.hypot(out, end), 0., 1.)*(e < 20.)
        k = k*k*(3.-2.*k)
        old = hgt[near]
        goal = np.interp(s, st, line)
        print(self.name+": largest cut or fill", round(float(abs(goal-old)[k > .5].max()), 2))
        hgt[near] = old+(goal-old)*k
        # The left bank lies level with the road up to its footpath.
        for a, b, reach, fade in self.shelf:
            k = np.clip((s-a)/12., 0., 1.)*np.clip((b-s)/12., 0., 1.)*np.clip(1.-(-d-reach)/fade, 0., 1.)*(d < o)*(e < 45.)
            k = k*k*(3.-2.*k)
            hgt[near] += (goal-.03*(o-d)-hgt[near])*k
        # Level ground round a building: station, offset, height, fade to the road and elsewhere.
        for a, b, c, f, y, front, rest in self.pads:
            out = np.hypot(np.maximum(np.maximum(a-s, s-b), 0.)/rest, np.maximum(c-d, 0.)/front+np.maximum(d-f, 0.)/rest)
            k = np.clip(1.-out, 0., 1.)*(d > 0.)*(e < 60.)
            k = k*k*(3.-2.*k)
            hgt[near] += (y-hgt[near])*k
        free = mask([self.pairs(p) for p in self.lawns])
        for m in (paved, stone, dirt):
            m *= 1.-free
        asphalt = mask([self.surface()]+[self.pairs(p) for p in self.asphalt])
        tiles = mask([self.pairs(p) for p in self.tiles])*(1.-asphalt) if self.tiles else 0.*asphalt
        if self.walks:
            asphalt = np.maximum(asphalt, mask([], [(self.pairs(p), w) for w, p in self.walks]))
        paved[:] = np.maximum(paved*(1.-tiles), asphalt)
        stone[:] = np.maximum(stone*(1.-asphalt), tiles)
        path = mask([], [(self.pairs(p), w) for w, p in self.paths]) if self.paths else 0.*asphalt
        dirt[:] = np.maximum(dirt, path)*(1.-np.maximum(stone, paved))

    def kerbless(self, eid, q):
        if not self.near(q.real, q.imag):
            return False
        s, d, e = self.one(q)
        if any(a < s < b for a, b in self.bare) and e < 9.:
            return True
        if not self.start-.5 < s < self.stop+.5 or e > 14.:
            return False
        if eid in self.ways:
            return True
        o, v = self.edges(s)
        return o-.5 < d < v+.5

    def owns(self, q):
        if not self.near(q.real, q.imag):
            return False
        s, d, _ = self.one(q)
        o, v = self.edges(s)
        return self.start < s < self.stop and o-6. < d < v+6.

    def drive(self, q):
        if not self.near(q.real, q.imag):
            return None
        s, d, e = self.one(q)
        # The ends belong to the crossing streets.
        if 1. < s < self.sum[-1]-1. and e < 2.5:
            return self.point(s, float(_at(self.axis, s)))
        return None

    def leg(self, a, b):
        s0, s1 = next(self.one(a)), next(self.one(b))
        own = sorted((p[0] for p in self.axis if min(s0, s1)+6. < p[0] < max(s0, s1)-6.), reverse=s1 < s0)
        return [self.drive(a) or a]+[self.point(s, float(_at(self.axis, s))) for s in own]

    def furnish(self, d):
        zebra = [self.point(a, b+k*w*.5) for a, b, w in self.across for k in (-1, 1)]

        def run(line):
            line = dense(line)
            q = [self.point(*p) for p in line]
            for a, b, (s0, _), (s1, _) in zip(q, q[1:], line, line[1:]):
                n = max(1, int(np.ceil(abs(b-a)/1.7)))
                u = (b-a)/abs(b-a)
                for i in range(n):
                    t = (i+.5)/n
                    yield a+(b-a)*t, u, abs(b-a)/n, s0+(s1-s0)*t
        for table, gaps in zip((self.left, self.right), self.gaps):
            s = np.unique(np.r_[self.start, self.stop, [p[0] for p in table if self.start < p[0] < self.stop],
                                [v for v in self.sum if self.start < v < self.stop]])
            for q, u, ln, v in run([(float(v), float(_at(table, v))) for v in s]):
                if not any(a < v < b for a, b in gaps) and not any(abs(q-z) < 1.9 for z in zebra):
                    d.add(16, q, d.height(q), u, ln+.009, 1., .174)
        for line in self.kerbs:
            for q, u, ln, _ in run(line):
                d.add(16, q, d.height(q), u, ln+.009, 1., .174)

    def lamps(self, rows):
        keep = []
        for row in rows:
            if self.near(row[0], row[1]):
                s, d, _ = self.one(complex(row[0], row[1]))
                if self.start < s < self.stop and -9. < d < 9.:
                    continue
            keep.append(row)
        for s, d in self.lights:
            q, u = self.point(s, d), self.along(s)*(-1j if d > 0 else 1j)
            keep.append([round(q.real, 2), round(q.imag, 2), round(atan2(u.imag, -u.real), 3), 1])
        return keep

    def trees(self):
        return [(q.real, q.imag, k, c) for q, k, c in ((self.point(s, d), k, c) for s, d, k, c in self.rows)]

    def planted(self, x, z):
        if not self.near(x, z):
            return False
        s, d, e = self.one(complex(x, z))
        return self.start-2. < s < self.stop+2. and e < 13.

    def cleared(self, x, z):
        s, d, e = self.local(x, z)
        gone = np.zeros(np.shape(s), bool)
        for a, b, c, f in self.clear:
            gone |= (s > a) & (s < b) & (d > c) & (d < f)
        return gone & (e < 52.) & self.near(x, z)

    def limewash(self, x, z):
        s, d, e = self.local(x, z)
        hit = np.zeros(np.shape(s))
        for a, b, c, f in self.white:
            hit = np.maximum(hit, ((s > a) & (s < b) & (d > c) & (d < f) & (e < 20.))*.9)
        return hit


def _at(table, s):
    return np.interp(s, [p[0] for p in table], [p[1] for p in table])


def dense(line):
    out = [line[0]]
    for (a, b), (c, d) in zip(line, line[1:]):
        n = max(1, int(np.ceil(abs(c-a)/6.)))
        out += [(a+(c-a)*i/n, b+(d-b)*i/n) for i in range(1, n+1)]
    return out


def grove(seed, s0, s1, d0, d1, step, kinds, holes=()):
    """Trunks of a wood at an even but irregular spacing."""
    rng = np.random.default_rng(seed)
    out = []
    for i, s in enumerate(np.arange(s0, s1, step)):
        for j, d in enumerate(np.arange(d0, d1+.01, step)):
            a, b = s+(j % 2)*step*.5+rng.uniform(-.28, .28)*step, d+rng.uniform(-.26, .26)*step
            k, c = kinds[int(rng.integers(len(kinds)))], round(float(rng.uniform(.86, 1.1)), 2)
            if any(p < a < q and u < b < v for p, q, u, v in holes):
                continue
            out.append((round(float(a), 2), round(float(b), 2), k, c))
    return out


ENGELSA = Street(
    "Engelsa", (258858125,),
    ((-184.84, 183.3), (-155.32, 212.35), (-130.74, 236.54), (-118.03, 249.05), (-85.64, 280.94)), 13., 128.,
    [(13, -4.), (26, -3.7), (43, -3.7), (72, -3.8), (92, -4.4), (104, -3.4), (128, -2.8)],
    [(13, 6.5), (43, 6.5), (54, 6.3), (72, 5.8), (90, 4.2), (128, 3.6)],
    [(0, 0.), (12, 1.1), (30, 1.4), (70, 1.1), (100, .2), (130, .3), (141, 0.)],
    # The forecourt of no. 5, the drive behind it and both arms round the bush.
    gaps=([(13., 26.), (43.4, 50.6), (72.6, 81.6), (91.6, 97.6)], [(42.6, 52.4), (72.4, 128.)]),
    asphalt=[[(-1., -10.4), (24.6, -10.4), (26., -4.), (26., 1.), (-1., 1.)], [(-3., -1.), (26., -1.), (13., 6.4), (10., 7.6), (7.6, 9.9), (6., 14.), (-3., 14.)],
             [(43.4, -3.), (50.6, -3.), (50.2, -30.), (43.2, -30.)],
             [(73., -3.), (81.4, -3.), (80.6, -13.4), (97.6, -13.6), (97.2, -3.), (91.8, -3.), (91., -9.4), (82.4, -9.4), (81., -16.), (74.2, -16.)],
             [(72.4, 5.), (128., 3.), (128., 10.6), (118.6, 10.6), (118.6, 9.4), (113.8, 9.4), (113.8, 10.6), (74., 10.6)]],
    # Reddish tiles along the glazed front of the shop at Shashina 6A.
    tiles=[[(114.2, 9.6), (118.4, 9.6), (118.4, 35.), (114.2, 35.)]],
    pads=[(86., 117.6, 7.7, 40.5, 4.6, 3.6, 9.)],
    lawns=[[(26., -3.7), (43.4, -3.7), (43.2, -11.4), (26., -11.4)],
           [(50.6, -3.7), (73., -3.7), (74., -10.), (50.4, -10.)],
           [(81.8, -3.8), (91.4, -4.4), (90.8, -9.2), (82.6, -9.2)],
           [(97.6, -4.), (128., -2.8), (128., -9.), (98., -9.)],
           [(6., 13.), (13., 6.5), (72., 5.8), (73., 36.), (6., 36.)]],
    paths=[(4.4, [(42.8, 8.6), (52.4, 8.6)]), (2.2, [(52., 8.), (57.6, 8.6)])],
    kerbs=[[(6., 14.), (7.6, 10.), (10., 7.7), (13., 6.5)], [(26., -3.7), (25.4, -5.), (25.4, -11.)],
           [(43.4, -3.7), (43.1, -5.), (43.1, -11.)], [(50.6, -3.7), (50.7, -5.), (50.4, -12.)],
           [(72.4, 5.8), (73.4, 7.6), (73.6, 14.)],
           [(81.6, -4.), (81.4, -6.6), (82.6, -9.2), (90.8, -9.2), (92., -6.8), (91.6, -4.4)],
           [(114.2, 9.5), (118.5, 9.5), (118.5, 35.)]],
    lamps=[(22.6, 8.2), (60., 7.8), (88., -5.6)],
    trees=[(28.6, -5.6, 4, 1.05), (34.6, -5.4, 4, .92), (40.2, -5.2, 4, .95), (30.6, -13., 0, .9),
           (52.8, -14.6, 0, 1.1), (53., -19.4, 0, 1.05),
           (56.8, 7.6, 4, 1.), (64., 7.4, 4, 1.05), (69.6, 7.8, 3, .95), (20.4, 8.1, 4, 1.08), (25.4, 7.8, 3, 1.), (28.2, 8., 4, 1.02),
           (34., 8.2, 3, 1.05), (39., 7.8, 4, 1.), (15.4, 8.8, 3, 1.05), (11.4, 11.2, 4, 1.),
           (100.4, -6.6, 4, 1.05), (106., -6.4, 4, 1.), (112., -7.6, 3, 1.)]
          + grove(25885, 9., 72., 12., 32., 5.4, (3, 4, 4, 3, 0), [(40., 55., 0., 14.), (0., 10., 0., 14.)]),
    clear=[(-2., 26., -11., 9.), (4., 74., 0., 36.), (26., 73., -11.5, 7.), (72., 130., -10., 11.)],
    white=[(26., 42., -7., -4.), (12., 72., 6., 11.)],
    apron=[(74., 126., 7.5)])


def _alley():
    """Limes and maples of the odd-numbered side of Goncharova."""
    front = [(23., -6.1), (29., -6.9), (33.2, -6.5), (37., -6.3), (42.4, -6.5), (48., -6.2), (77., -6.1), (81.2, -6.4), (85.4, -6.), (90.6, -6.), (95.4, -6.1),
             (101., -6.3), (106., -6.), (111., -6.2), (116.3, -6.1), (125., -6.6), (130.6, -6.2), (136.4, -6.), (141., -6.1), (145.8, -5.7), (158.8, -6.), (164.6, -5.8),
             (171., -5.9), (178.5, -5.4), (187., -5.9), (193., -5.6), (199.4, -5.7), (205.6, -5.4)]
    rng = np.random.default_rng(31132766)
    return [(s, d, int(rng.choice((3, 3, 4))), round(float(rng.uniform(.95, 1.12)), 2)) for s, d in front]


GONCHAROVA = Street(
    "Goncharova", (31132766,),
    ((-341.9, 188.8), (-282.89, 245.04), (-254.93, 272.08), (-232.38, 293.02), (-159.48, 359.44)), 14., 208.,
    [(14, -4.), (42, -3.8), (100, -3.4), (130, -3.1), (160, -2.6), (200, -2.), (208, -1.8)],
    [(14, 2.7), (60, 2.7), (110, 3.), (140, 3.5), (151, 3.9), (208, 4.6)],
    [(0, 0.), (14, -.6), (60, -.5), (110, -.2), (150, .4), (208, 1.3), (247, 0.)],
    gaps=([(64.4, 70.6)], [(74.4, 83.8), (117.6, 122.6), (151., 207.)]),
    asphalt=[[(74.6, 2.), (83.6, 2.), (81.6, 9.), (81., 30.), (75., 30.), (75.2, 9.)],
             [(117.8, 2.), (122.4, 2.), (122.2, 26.), (117.8, 26.)],
             [(151., 3.), (207., 3.6), (207., 13.6), (151., 11.6)]],
    lawns=[[(14., -3.9), (64.6, -3.7), (64.6, -12.), (14., -12.)], [(70.4, -3.6), (208., -1.8), (208., -11.), (70.4, -12.)],
           [(14., 2.7), (74.8, 2.8), (75.4, 11.), (14., 11.)], [(83.6, 2.9), (117.8, 3.), (117.8, 9.6), (82., 9.6)],
           [(122.4, 3.2), (151., 3.9), (151., 10.4), (122.4, 9.8)]],
    paths=[(1.7, [(12., -9.4), (56., -9.1), (72., -9.), (110., -9.4), (150., -8.8), (190., -8.4), (214., -8.2)]),
           (5.4, [(67.4, -3.6), (67.2, -9.4), (65.6, -14.)]), (1.3, [(152., -2.8), (149.4, -8.6), (148.6, -16.)]),
           (1.2, [(86.6, 7.6), (100., 8.8), (117., 9.)])],
    kerbs=[[(14., -4.), (10., -5.2), (6.2, -8.4), (4.4, -13.)], [(74.4, 2.8), (75., 4.4), (75.2, 9.)],
           [(83.8, 2.9), (82.6, 4.8), (81.8, 9.)], [(117.6, 3.), (117.5, 10.)], [(122.6, 3.2), (122.6, 10.)]],
    lamps=[(54.6, -5.1), (90.6, -4.9), (124., -4.8), (152., -4.4), (181., -3.7), (214.6, -3.4)],
    trees=_alley()
          + grove(311327, 16., 60., -23., -12., 5.2, (3, 4, 3, 4), [(48., 62., -30., -10.)])
          + grove(661327, 74., 206., -27., -12., 5.8, (3, 4, 3, 3, 4), [(146.4, 151., -30., -10.)])
          + [(9.6, 9.2, 2, 1.02), (19.4, 7.8, 2, .8), (26.4, 8.4, 2, .86), (33.4, 7.8, 2, .78), (40.2, 8.4, 2, .85),
             (47., 7.9, 2, .8), (53.6, 8.4, 2, .86), (60., 8., 2, .8), (66.4, 8.4, 2, .84),
             (89.2, 6.8, 2, 1.04), (95.4, 8., 2, .9), (102.6, 7.4, 4, .85), (109.8, 6.8, 4, .9), (114.8, 7.2, 2, 1.05),
             (125.4, 7.4, 1, .9), (129.4, 7., 4, .8), (134., 6.4, 4, .72), (138.4, 7.2, 3, .75), (142.6, 6.6, 4, .8), (147., 7.4, 4, .85)],
    clear=[(12., 210., -12., 11.), (14., 60., -28., -11.), (74., 206., -30., -11.), (150., 207., 0., 14.)],
    white=[(14., 208., -8., -3.)])

def _bank():
    """Belt of maples and elms on the slope below no. 35."""
    return (grove(138102, 22., 104., 6.2, 14., 4.6, (4, 4, 3, 10, 4), [(38., 42.5, 0., 15.), (100., 106., 9., 15.)])
            + grove(138103, 236., 266., 9., 20., 5.4, (0, 0, 0, 4)))


# The ground on the pond side beyond station 225 belongs to the embankment.
MENDELEEVA = Street(
    "Mendeleeva", (138102204,),
    ((-1117.55, 757.67), (-1084.32, 730.08), (-968.29, 612.16), (-955.95, 599.6), (-945.08, 589.06), (-788.4, 431.73)), 14., 441.,
    [(14, -4.6), (60, -4.3), (110, -5.), (150, -5.3), (205, -5.1), (230, -4.3), (270, -3.9), (285, -2.6), (312, -1.6), (345, -1.2), (370, -.8),
     (393, -.1), (405, .8), (432, 1.6), (441, 1.6)],
    [(14, 3.6), (28, 1.7), (110, 1.2), (125, .7), (184, .5), (214, 1.2), (240, 1.8), (270, 2.5), (285, 3.1), (312, 4.2), (345, 4.6), (370, 4.9),
     (393, 5.6), (405, 6.5), (432, 7.7), (441, 7.9)],
    [(0, 0.), (14, -.4), (28, -1.3), (60, -1.5), (110, -1.9), (150, -2.3), (205, -2.), (230, -1.2), (270, -.7), (290, .3), (312, 1.3), (345, 1.7),
     (393, 2.8), (432, 4.6), (450, 3.8), (472, 0.)],
    # Bare shoulders up to the bridge of the yard road, kerbs beyond it.
    gaps=([(0., 206.), (437.6, 442.)], [(0., 240.), (436., 442.)]),
    asphalt=[[(73., -4.), (76.6, -7.2), (80., -11.4), (90., -11.4), (97., -8.), (101., -4.)],
             [(107., 0.), (114.4, 0.), (115., 5.), (116., 26.), (107.4, 26.), (107., 6.)],
             [(207., 0.), (238., 0.), (232.6, 5.), (231., 16.), (212., 16.), (210.6, 5.)]],
    lawns=[[(14., -4.5), (74., -4.3), (81., -11.8), (90., -11.8), (102., -5.), (206., -5.1), (206., -8.6), (170., -9.4), (137., -10.2), (112., -13.6), (80., -14.2),
            (44., -13.6), (20., -11.2), (14., -9.)],
           [(20., 3.), (106.6, 1.2), (106.6, 13.), (20., 13.)], [(116., 1.1), (199., .7), (207., 4.), (207., 7.2), (116., 7.2)],
           [(240., 1.8), (300., 3.6), (300., 11.), (232., 11.), (233.6, 5.)], [(332., 4.4), (436., 7.7), (436., 13.), (332., 12.)],
           # Old wide asphalt beyond the real kerbs.
           [(300., 3.6), (332., 4.5), (332., 8.6), (300., 8.)],
           [(249., -4.1), (270., -3.9), (285., -2.6), (312., -1.6), (345., -1.2), (393., -.1), (405., .8), (436., 1.6), (436., -1.), (405., -1.8), (393., -2.7),
            (345., -3.8), (312., -4.2), (285., -5.2), (270., -6.5), (249., -6.7)]],
    tiles=[],
    # Footpath along the pond, read off the ground mosaic, with its branch to the crossing.
    walks=[(1.8, [(-2., -9.3), (10., -12.), (20., -14.), (50., -14.6), (90., -14.4), (108., -12.6), (125., -10.8), (150., -10.8), (175., -10.5), (205., -10.4),
                  (214., -8.2), (219., -7.2), (228., -9.8), (238., -12.)]),
           (1.8, [(110., -12.4), (114.6, -9.6), (117.4, -5.6)])],
    shelf=[(24., 226., 21., 9.)],
    paths=[(1.1, [(16., -5.2), (72., -5.)]), (1.1, [(102., -5.5), (204., -5.8)]), (1.1, [(24., 2.6), (106., 1.7)]), (1.2, [(38.6, 2.4), (41.6, 13.)])],
    kerbs=[[(114.6, 1.4), (115.4, 5.), (116.2, 14.)], [(240., 1.8), (234.4, 4.), (231.8, 8.6), (231.4, 15.)],
           [(74., -4.8), (80., -11.4)]],
    lamps=[],
    trees=_bank()
          + [(119.4, 5.8, 4, .8), (123., 6.2, 10, .8), (133.6, 4.8, 4, 1.05), (142., 5., 4, .95), (189., 5.4, 4, .85), (193.4, 5.8, 10, .9), (197.6, 5.2, 4, .8),
             (272., 9.4, 4, .72), (283.4, 10., 4, .55), (297.6, 9., 4, .6), (303., 9.6, 4, .72), (341.6, 9., 4, .4), (349., 10., 4, .42)]
          + [(s, 11.6+.02*(s-370.), 4, c) for s, c in ((364., .3), (372.6, .36), (381., .45), (389.4, .33), (398., .37), (406.6, .36), (414., .48), (422.4, .39), (430.4, .4))]
          + [(s, -5.4+.045*(s-352.), 3, c) for s, c in ((351., .5), (358., .36), (366., .45), (373., .4), (379.4, .55), (388., .6), (395.6, .4), (404., .38))],
    clear=[(-4., 226., -48., 4.), (20., 108., 0., 15.), (114., 208., 0., 7.), (206., 300., -7., 8.), (232., 300., 0., 21.), (300., 442., -7., 10.),
           (355., 436., 0., 16.)],
    white=[(22., 104., 3., 6.4), (116., 200., 3., 6.4)],
    across=[(117.6, -2.1, 5.9), (245., -1.1, 6.)])


def _from(shift, *lines):
    """Stations of tools/lesoparkovaya.py, which start at the first bend."""
    return [[(round(s+shift, 2), d) for s, d in line] for line in lines]


# Two legs of one mapped way: down between the houses and east along the wood.
_L, _R = _from(30.89, [(-26., -4.4), (0., -2.4), (20., -3.6), (54., -5.2), (82., -5.2), (95., -4.7), (111., -4.4), (138., -4.8), (160., -4.2), (172., -3.4),
                       (190., -3.), (202., -3.8), (240., -3.3)],
               [(-26., .8), (0., 2.4), (20., 1.5), (54., .7), (80., .8), (90., 2.), (111., 2.), (138., 1.4), (160., 1.4), (172., 2.4), (190., 2.1), (202., 2.4), (240., 2.5)])


def _turn(table, s, way, d1):
    """Rounded return of a kerb into a drive: way 1 when the kerb arrives from smaller stations."""
    s, g, o = s+30.89, 1. if d1 > 0 else -1., _at(table, s+30.89)
    return [(s-1.8*way, float(o)), (s-.95*way, float(o)+.2*g), (s-.3*way, float(o)+.8*g), (s, float(o)+1.9*g), (s, d1)]


LESOPARK = Street(
    "Lesoparkovaya", (246030859,), ((-920.69, -361.5), (-915.06, -331.13), (-928.69, -94.55), (-929.04, -88.56)), 5., 268., _L, _R,
    _from(30.89, [(-30.89, 0.), (-22., -1.7), (0., 0.), (20., -1.), (54., -2.2), (82., -2.2), (111., -1.2), (138., -1.7), (172., -.5), (240., -.4)])[0],
    gaps=([(s+30.89, e+30.89) for s, e in ((36.8, 51.2), (82.8, 101.2), (103., 118.2), (151., 200.2), (224., 240.))],
          [(s+30.89, e+30.89) for s, e in ((20., 35.), (47., 62.), (70.6, 88.4), (99., 112.4), (150.4, 157.6), (177., 193.6), (203.2, 218.2), (220.4, 229.8))]),
    lawns=_from(30.89, [(-3., -2.2), (20., -3.6), (54., -5.2), (111., -4.4), (160., -4.2), (190., -3.), (240., -3.3), (240., -9.), (190., -9.4), (110., -9.8), (-3., -10.4)],
                [(-3., 2.4), (20., 1.5), (54., .7), (80., .8), (111., 2.), (160., 1.4), (172., 2.4), (240., 2.5), (240., 9.), (150., 10.), (110., 8.6), (-3., 7.9)]),
    asphalt=_from(30.89, [(38.6, -3.), (49.4, -3.), (47., -10.2), (40.4, -10.2)], [(84.6, -3.), (99.4, -3.), (99.6, -9.4), (91.4, -9.4)],
                  [(104.8, -3.), (116.4, -3.), (115., -8.8), (106.4, -8.8)], [(159.6, -3.), (171.6, -2.4), (171.6, -10.2), (159.6, -10.4)],
                  [(187.4, -2.), (198.4, -2.), (194.4, -8.8), (188., -8.8)], [(225.8, -2.), (240., -2.), (240., -7.2), (226., -8.2)],
                  [(21.8, 0.), (33.2, 0.), (31., 8.), (24.4, 8.)], [(48.8, 0.), (60.2, 0.), (57.8, 7.8), (50.2, 7.8)],
                  [(150.4, 0.), (155.8, 0.), (155., 8.8), (150.6, 8.8)], [(220.4, 1.), (229.8, 1.), (228.8, 9.), (223., 9.)],
                  # The open ground where the street turns the corner.
                  [(232., -4.), (240., -3.4), (247., -2.), (256., -1.), (256., 5.), (240., 3.), (232., 2.)]),
    tiles=_from(30.89, [(72.4, .4), (86.6, .8), (85., 9.2), (73.4, 9.2)], [(100.8, 1.8), (110.6, 1.8), (109.8, 8.6), (101.6, 8.6)],
                [(119., 1.4), (150.4, 1.3), (150.4, 10.), (119., 10.)], [(177., 2.), (193.6, 2.), (193.4, 8.2), (177., 8.4)],
                [(203.2, 2.), (218.2, 2.), (217., 9.4), (204.6, 9.4)], [(131., -4.4), (142.4, -4.4), (144., -11.), (131., -11.)],
                [(152.8, -4.), (158.4, -4.), (157.8, -10.4), (153., -10.4)], [(171.6, -3.), (187.4, -2.6), (187.4, -9.2), (171.6, -9.4)]),
    kerbs=[_turn(_L, *v) for v in ((38.6, 1, -9.8), (49.4, -1, -9.8), (84.6, 1, -9.4), (99.4, -1, -9.), (104.8, 1, -8.6), (116.4, -1, -8.8), (152.8, 1, -10.2), (198.4, -1, -8.2), (225.8, 1, -8.))]
          + [_turn(_R, *v) for v in ((21.8, 1, 7.6), (33.2, -1, 7.6), (48.8, 1, 7.4), (60.2, -1, 7.4), (72.4, 1, 7.6), (86.6, -1, 8.2), (100.8, 1, 8.2), (110.6, -1, 8.2), (155.8, -1, 8.4))]
          + _from(30.89, [(142.6, -5.), (143.6, -8.4), (144.2, -10.4)], [(193.8, 2.4), (193.9, 4.8), (194.6, 6.2), (196., 6.8), (201., 6.6), (202.4, 5.8), (203., 4.4), (203., 2.4)],
                  [(229.8, 2.8), (229.4, 4.2), (229.6, 6.), (231., 7.4)]),
    lamps=[(s+30.89, d) for s, d in ((-14., 4.6), (40., 5.2), (100.4, 6.4), (141.2, -7.4), (191.6, 6.4), (208., -5.4))],
    clear=[(s+30.89, e+30.89, a, b) for s, e, a, b in ((-4., 262., -10.2, 8.8), (240., 262., -8., 12.))],
    apron=[(100., 268., 3.)],
    # The terrace of no. 14: a lawn climbs to the fence, the garages stand in its edge.
    pads=[(195.9, 208.6, 10., 26., 28.05, 7., 3.), (211.9, 222.2, 10.4, 26., 28.05, 1.4, 2.4)])
FOREST_LEG = Street(
    "Lesoparkovaya, east", (), ((-921.7, -86.52), (-826.07, -133.51)), -6., 28.,
    [(-6., 0.), (0., 1.), (6., 1.9), (12., 2.), (24., 2.2), (28., 2.4), (104., .6)], [(-6., 9.4), (0., 8.8), (12., 8.), (24., 7.2), (28., 7.), (104., 5.)],
    [(0., 3.), (12., 4.6), (28., 4.7), (60., 3.4), (106., 0.)],
    gaps=([(-7., -2.)], [(-7., -4.), (8.6, 15.)]),
    asphalt=[[(26.4, -2.6), (47., -2.6), (47., 2.), (26.4, 2.4)]],
    lawns=[[(-2.4, .6), (0., 1.), (6., 1.9), (12., 2.), (26., 2.3), (26., -2.4), (-2.4, -2.8)]],
    lamps=[(15., 1.2), (62., -1.5)],
    clear=[(-10., 58., -2.6, 9.), (12., 48., 8., 28.)], white=[(-4., 26., -2., 1.)], bare=[(28., 104.)])
STREETS = (ENGELSA, GONCHAROVA, MENDELEEVA, LESOPARK, FOREST_LEG)


def crossings():
    return [(v.point(s, d), v.along(s), w) for v in STREETS for s, d, w in v.across]


def way(eid):
    return next((v for v in STREETS if eid in v.ways), None)


def grade(*a):
    for v in STREETS:
        v.grade(*a)


def kerbless(eid, q):
    return any(v.kerbless(eid, q) for v in STREETS)


def owns(q):
    return any(v.owns(q) for v in STREETS)


def drive(q):
    return next((p for p in (v.drive(q) for v in STREETS) if p is not None), None)


def furnish(d):
    for v in STREETS:
        v.furnish(d)


def lamps(rows):
    for v in STREETS:
        rows = v.lamps(rows)
    return rows


def trees():
    return [p for v in STREETS for p in v.trees()]


def planted(x, z):
    return any(v.planted(x, z) for v in STREETS)


def cleared(x, z):
    out = np.zeros(np.shape(x), bool)
    for v in STREETS:
        out |= v.cleared(x, z)
    return out


def limewash(x, z):
    return np.maximum.reduce([v.limewash(x, z) for v in STREETS])


def finish(houses):
    """The old row by no. 29 of Mendeleeva would stand on the real kerb."""
    for b in houses:
        if b["id"] == 28988847:
            b.get("kutuzova", {}).pop("pollards", None)


def uncut(xx, zz):
    """Verges of Mendeleeva that are not mown."""
    s, d, e = MENDELEEVA.local(xx, zz)
    o, v = MENDELEEVA.edges(s)
    left = (s > -2.) & (s < 226.) & (d > -46.) & (d < o)
    return (e < 47.) & (left | (s > 20.) & (s < 436.) & (d > v) & (d < 11.) | (s > 249.) & (s < 436.) & (d > o-3.) & (d < o))


def outer(entries, x0, z0, pixel=2.):
    """Start of the footpath, west of the detailed map. The layer has 2 m cells."""
    entries.append(([(q.real, q.imag) for q in (MENDELEEVA.point(*p) for p in MENDELEEVA.walks[0][1][:4])], 2.3))


def wild(urban, x0, z0, pixel=1., full=1.):
    """Herbs without beds of flowers on the outer part of the same bank."""
    h, w = urban.shape
    a, b, c, f = [int(v) for v in ((-1190.-x0)/pixel, (-1095.-x0)/pixel, (690.-z0)/pixel, (775.-z0)/pixel)]
    zz, xx = np.mgrid[c:f, a:b]
    k = uncut((xx+.5)*pixel+x0, (zz+.5)*pixel+z0)
    urban[c:f, a:b] = np.where(k, np.array(.36*full).astype(urban.dtype), urban[c:f, a:b])


def golden(p):
    """Crossings painted white and yellow."""
    return any(abs(p-MENDELEEVA.point(s, d)) < 1. for s, d, _ in MENDELEEVA.across)


def open_bank(x, z):
    """Grass between Mendeleeva and the pond."""
    s, d, e = (float(v) for v in MENDELEEVA.local(x, z))
    return 14. < s < 226. and -24. < d < 0. and e < 24.
