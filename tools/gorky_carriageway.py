"""Gorkogo from Tukaya to Kutuzova: the carriageway as it lies in reality.

The mapped road is a 5.8 m ribbon with its own pair of kerbside walks. In the
street panoramas of May 2025 the asphalt is ten to twelve metres wide, with a
parking pocket by the clinic, and the walks run behind the lawns. Traffic
follows DRIVE, the middle of the asphalt. Everything here is in the (s, d) frame of
photo_gorky_street; edges were read off panoramas every thirty metres and are
good to about half a metre.
"""
from math import atan2, cos, pi, sin
import numpy as np
import moryakova
import north_side
import zavarykina
from scipy import ndimage as nd

WAYS = (1063172449, 254907678, 24966069)
START, STOP = 409., 957.
# Mapped centre line, kerb of the even side (+d) and of the odd side (-d).
AXIS = [(400,-2.7),(440,-2.55),(492,-2.2),(535,-.9),(582,.6),(663,2.8),(715,4.7),(757,5.7),(897,7.),(951,7.6),(965,7.8)]
EVEN = [(400,3.3),(626,3.3),(631,8.6),(640,9.2),(655,8.6),(713,8.5),(716,6.2),(731,7.6),(750,8.4),(800,9.8),(860,10.9),(900,11.5),(957,12.2)]
ODD = [(400,-7.),(488,-7.2),(524,-7.2),(545,-7.),(583,-7.),(590,-6.2),(700,-6.2),(712,-7.5),(718,-7.5),(731,-2.2),
       (750,-1.2),(782,-.5),(811,.4),(842,1.6),(873,2.5),(903,3.5),(935,4.6),(957,5.2)]
# Middle of the driven asphalt, without the parking pocket. Meets the mapped
# line again at Tukaya and at Kutuzova.
DRIVE = [(400,-2.7),(404,-2.7),(418,-1.85),(488,-1.85),(530,-1.35),(583,-1.75),(626,-1.45),(690,-1.2),(712,.2),(727.4,2.2),(742,3.3),(770,4.3),
         (800,4.9),(860,6.3),(900,7.4),(930,8.),(950,8.),(965,7.8)]
# Kerb gaps at drives, then the drives themselves.
EVEN_GAPS = [(446.6,452.6),(490.6,497.4),(535.4,544.2),(660.2,665.2),(754.2,760.8),(854.6,861.2),(893.6,900.4)]
ODD_GAPS = [(439.6,444.8),(501.4,507.6),(524.2,576.),(854.6,861.2),(893.6,900.4)]
DRIVES = [(4.6,[(449.6,2.5),(449.6,11.)]),(5.2,[(494.,2.5),(494.,13.)]),(5.,[(539.8,2.5),(539.8,10.4)]),(4.4,[(662.7,8.),(662.7,17.)]),
          (3.6,[(442.2,-6.),(442.2,-13.)]),(5.6,[(540.2,-6.),(540.2,-30.),(539.6,-46.)]),
          (5.,[(757.5,7.8),(757.5,15.)]),(5.,[(857.9,10.),(857.9,16.)]),(5.,[(897.,11.),(897.,16.)]),
          (5.,[(857.9,2.6),(857.9,-7.)]),(5.,[(897.,3.8),(897.,-7.)])]
# Worn asphalt walks, width and line.
WALKS = [
    (1.75,[(412.,8.9),(422.,9.6),(590.,9.7),(602.,12.4),(650.,13.6),(664.,14.5),(712.,14.9)]),
    (1.8,[(446.,-10.4),(486.,-10.5),(500.,-10.8),(533.,-10.6),(546.,-10.6),(572.,-10.6),(578.,-8.8),(586.,-8.8),(592.,-10.4),(690.,-10.4),(712.,-10.4)]),
    (1.8,[(736.,-7.6),(742.,-8.6),(771.,-8.3),(782.,-9.9),(806.,-9.9),(828.,-9.3),(845.,-9.3),(865.,-7.9),(892.,-7.9),(904.,-7.4),(941.,-7.4),(951.,-6.)]),
    (1.6,[(737.4,8.2),(741.,14.4),(748.,17.6),(772.,18.6)]),
    (1.5,[(712.,14.9),(720.4,11.),(721.7,6.)]),
    (1.5,[(712.,-10.4),(720.,-9.),(721.7,-6.6)]),
    (1.6,[(941.5,-7.4),(941.5,4.4)]),
    (1.6,[(941.5,12.2),(941.5,17.6)]),
]
# Zebras: station, d from, d to across Gorkogo; then d, s from, s to.
ACROSS = [(721.7,-6.2,5.8),(941.5,4.8,11.9)]
BESIDE = [(13.4,724.1,730.3),(-10.6,724.4,730.7)]
ZEBRA_2 = (737.2,-2.2,8.8)
# Poles of the street lights: station, side.
LAMPS = [(455.,1),(481.,1),(511.5,1),(545.,1),(573.,1),(604.,1),(640.,1),(669.,1),(696.,1),
         (748.,-1),(777.,-1),(812.,-1),(841.,-1),(880.,-1),(910.,-1),(940.,-1)]


def _at(table, s):
    return np.interp(s, [p[0] for p in table], [p[1] for p in table])


def edges(s):
    return _at(ODD, s), _at(EVEN, s)


def _local(x, z):
    from photo_gorky_street import ORIGIN, ALONG
    return (np.asarray(x)+1j*np.asarray(z)-ORIGIN)/ALONG


def _corner(s, d, ds, dd, r=4., n=5):
    """Kerb return: from (s, d) on Gorkogo round to the side street."""
    out = []
    for i in range(n+1):
        a = .5*pi*i/n
        out.append((s+ds*r*sin(a), d+dd*r*(1.-cos(a))))
    return out


def _side(table, a, b):
    own = [p[0] for p in table if a < p[0] < b]
    return [(s, float(_at(table, s))) for s in [a]+own+[b]]


def kerb_lines():
    """Polylines walked with the pavement on the left hand of the map frame."""
    e, o = lambda s: float(_at(EVEN, s)), lambda s: float(_at(ODD, s))
    even1 = _corner(412., e(412), -1, 1, 2.6)[::-1]+_side(EVEN, 412., 720.)[1:]+_corner(720., e(720.), 1, 1)[1:]
    even2 = _corner(734.6, e(734.6), -1, 1)[::-1]+_side(EVEN, 734.6, 951.8)[1:]+_corner(951.8, e(951.8), 1, 1, 3.4)[1:]
    odd1 = _corner(412., o(412), -1, -1, 2.6)[::-1]+_side(ODD, 412., 720.)[1:]+_corner(720., o(720.), 1, -1)[1:]
    odd2 = _corner(734.6, o(734.6), -1, -1)[::-1]+_side(ODD, 734.6, 951.8)[1:]+_corner(951.8, o(951.8), 1, -1, 3.4)[1:]
    return [(even1, EVEN_GAPS), (even2, EVEN_GAPS), (odd1[::-1], ODD_GAPS), (odd2[::-1], ODD_GAPS)]


def surface():
    """Polygon of the asphalt including the fillets at Zavarykina."""
    s = np.unique(np.r_[np.arange(START, STOP+.1, 2.), [p[0] for p in EVEN+ODD if START < p[0] < STOP]])
    o, e = edges(s)
    polys = [list(zip(s, e))+list(zip(s[::-1], o[::-1]))]
    for at, ds in ((720., 1), (734.6, -1)):
        for table, dd in ((EVEN, 1), (ODD, -1)):
            d = float(_at(table, at))
            polys.append(_corner(at, d, ds, dd)+[(at+ds*4.2, d-dd*.3), (at, d-dd*.3)])
    return polys


def grade(hgt, gx, gz, stone, paved, dirt, mask, X0, Z0, point):
    """Flat cross-section at the height of the mapped line, asphalt masks."""
    st = np.arange(400., 966., 1.)
    c = _at(AXIS, st)
    line = np.zeros(len(st))
    for off in (-1.6, 0., 1.6):
        q = np.array([point(a, b+off) for a, b in zip(st, c)])
        line += nd.map_coordinates(hgt, [(q.imag-Z0)/2., (q.real-X0)/2.], order=1)/3.
    line = nd.gaussian_filter1d(line, 4., mode="nearest")
    r = _local(gx, gz)
    s, d = r.real, r.imag
    near = (s > START-9.) & (s < STOP+9.) & (abs(d) < 22.)
    s, d = s[near], d[near]
    o, e = edges(s)
    out = np.maximum(np.maximum(o-d, d-e), 0.)/3.4
    end = np.maximum(np.maximum(START-s, s-STOP), 0.)/8.
    k = np.clip(1.-np.hypot(out, end), 0., 1.)
    k = k*k*(3.-2.*k)
    goal = np.interp(s, st, line)
    print("Gorkogo carriageway: largest cut or fill", round(float(abs(goal-hgt[near])[k > .5].max()), 2))
    hgt[near] += (goal-hgt[near])*k
    # The footing of nos. 31 and 33 was a bank a metre high. In the panoramas
    # the walk rises gently and the difference shows as a tall plinth.
    s, d = _local(gx, gz).real, _local(gx, gz).imag
    o = _at(ODD, s)
    ramp = lambda v, a, b: np.clip((v-a)/(b-a), 0., 1.)
    level = np.interp(s, st, line)
    k = ramp(s, 583., 588.)*(1.-ramp(s, 612., 620.))*ramp(d, -13.6, -12.2)*(d < o)
    hgt += (np.minimum(hgt, level+.03*(o-d))-hgt)*k
    k = ramp(s, 730., 733.)*(1.-ramp(s, 771., 777.))*np.where(s < 739.6, ramp(d, -19., -13.), ramp(d, -11.4, -10.2))*(d < o)
    hgt += (np.minimum(hgt, level+.14*np.minimum(o-d, np.maximum(s-728.5, 0.)))-hgt)*k
    # The generated kerbside walks lie in the new carriageway or on the lawn.
    pairs = lambda line: [(q.real, q.imag) for q in (point(*p) for p in line)]
    band = []
    for a, b in ((410., 717.), (732., 955.)):
        u = np.arange(a, b+.1, 3.)
        m = _at(AXIS, u)
        low = np.minimum(m-7., _at(ODD, u)-2.4)
        band.append(pairs(list(zip(u, m+7.))+list(zip(u[::-1], low[::-1]))))
    clean = np.maximum(mask(band), mask([pairs(p) for p in surface()]))
    stone *= 1.-clean
    dirt *= 1.-clean
    # Lawn again where the mapped drive to no. 19 lay west of the real one.
    lawn = mask([pairs([(531.8,-12.2),(535.6,-20.),(536.6,-44.),(533.,-44.),(533.,-22.6),(530.6,-22.6)])])
    paved *= 1.-lawn
    # The mouth of Pobedy and the frontage of no. 19 are one worn apron without a kerb.
    paved[:] = np.maximum(paved, mask([pairs([(524.2,-6.8),(525.,-11.4),(532.2,-11.8),(536.6,-20.),(537.2,-29.),(543.,-29.),(543.,-12.2),(573.,-12.2),(576.,-6.8)])]))
    # Lawn with trodden earth between the kerb and the walk by no. 33.
    corner = mask([pairs([(730.4,-14.),(730.4,-6.),(734.6,-1.9),(752.,-1.),(752.,-8.),(740.,-8.6),(738.6,-14.)])])
    for m in (paved, stone, dirt):
        m *= 1.-corner
    asphalt = mask([pairs(p) for p in surface()], [(pairs(p), w) for w, p in DRIVES])
    paved[:] = np.maximum(paved, asphalt)
    earth = mask([pairs([(731.6,-8.2),(731.9,-5.4),(735.,-2.5),(739.,-2.),(739.8,-5.),(738.6,-7.4),(735.2,-9.6)])])
    dirt[:] = np.maximum(dirt, earth*(1.-np.maximum(paved, stone)))
    walk = mask([], [(pairs(p), w) for w, p in WALKS])
    stone[:] = np.maximum(stone, walk*(1.-paved))
    dirt *= 1.-stone
    zavarykina.grade(hgt, gx, gz, stone, paved, dirt, mask, X0, Z0,
                     [pairs(p) for p in surface()]+[pairs([(705.,-13.),(721.6,-13.),(721.6,17.),(705.,17.)])])
    moryakova.grade(hgt, gx, gz, stone, paved, dirt, mask, X0, Z0)
    north_side.grade(hgt, gx, gz, stone, paved, dirt, mask, X0, Z0)


def kerbless(eid, q):
    """Drop generated kerbs and walks that this module lays itself."""
    if zavarykina.kerbless(eid, q) or moryakova.kerbless(eid, q) or north_side.kerbless(eid, q):
        return True
    r = _local(q.real, q.imag)
    s, d = float(r.real), float(r.imag)
    if not 405. < s < 960. or not -14. < d < 18.:
        return False
    if eid in WAYS:
        return s > 408.
    o, e = edges(s)
    # Returns at Zavarykina replace the straight ends of its own kerbs.
    if 713. < s < 737.:
        return o-4.2 < d < e+4.2
    return o-.3 < d < e+.3


def crossings():
    """Centre, direction of travel, width of the carriageway."""
    from photo_gorky_street import point, ALONG
    rows = [(point(s, .5*(a+b)), ALONG, b-a) for s, a, b in ACROSS+[ZEBRA_2]]
    rows += [(point(.5*(a+b), d), ALONG*1j, b-a) for d, a, b in BESIDE]
    return rows+moryakova.crossings()+north_side.crossings()


def signals():
    """Lights at Zavarykina, a pole on each corner with a head either way.

    Centre of the approach, direction away from the junction, width, phase,
    then the pole and whether the approach has to give way.
    """
    from photo_gorky_street import point, ALONG
    rows = []
    for s, d, u, w, pole in ((728.9, 1.6, -1., 13.6, (719.6, 7.4)), (733.6, 2.9, 1., 9.8, (741.9, -3.1))):
        q, p = point(s, d), point(*pole)
        rows.append([q, ALONG*u, w, 0, p, 0])
    for s, u, pole in ((248.4, -1., (235.7, 2.4)), (257., 1., (272.6, -9.2))):
        q, p = zavarykina.point(s, -2.8), zavarykina.point(*pole)
        rows.append([q, zavarykina.along(s)*u, 6.8, 1, p, 1])
    r = lambda v: round(float(v), 3)
    return [[r(q.real), r(q.imag), round(u.real, 6), round(u.imag, 6), w, phase, r(p.real), r(p.imag), yields]
            for q, u, w, phase, p, yields in rows]+moryakova.signals()


def drive(q):
    """Middle of the real asphalt for a point of the mapped line."""
    from photo_gorky_street import point
    r = _local(q.real, q.imag)
    s, d = float(r.real), float(r.imag)
    if 404. < s < 965. and abs(d-float(_at(AXIS, s))) < 2.5:
        return point(s, float(_at(DRIVE, s)))
    s, d, e = (float(v) for v in zavarykina.local(q.real, q.imag))
    if 0. < s < 672.5 and e < 2.5:
        return zavarykina.point(s, float(_at(zavarykina.DRIVE, s)))
    return moryakova.drive(q) or north_side.drive(q) or q


def leg(way, a, b):
    """Points from a up to but not including b, along the driven line."""
    if way in moryakova.WAYS:
        return moryakova.leg(a, b)
    if north_side.way(way):
        return north_side.way(way).leg(a, b)
    if way not in WAYS and way != zavarykina.WAY:
        return [drive(a)]
    if way == zavarykina.WAY:
        at = lambda q: float(zavarykina.local(q.real, q.imag)[0])
        table, put = zavarykina.DRIVE, lambda s: zavarykina.point(s, float(_at(zavarykina.DRIVE, s)))
    else:
        from photo_gorky_street import point
        at = lambda q: float(_local(q.real, q.imag).real)
        table, put = DRIVE, lambda s: point(s, float(_at(DRIVE, s)))
    s0, s1 = at(a), at(b)
    own = sorted((p[0] for p in table if min(s0, s1)+6. < p[0] < max(s0, s1)-6.), reverse=s1 < s0)
    return [drive(a)]+[put(s) for s in own]


def owns(q):
    r = _local(q.real, q.imag)
    return 408. < r.real < 960. and -16. < r.imag < 18. or zavarykina.owns(q) or moryakova.owns(q) or north_side.owns(q)


def furnish(d):
    """Kerb stones and the asphalt top of the walks."""
    from photo_gorky_street import point
    zebra = [(p+u*1j*w*.5*k) for p, u, w in crossings() for k in (-1, 1)]

    def run(line, step, put):
        q = [point(*p) for p in line]
        for (a, b), (ra, rb) in zip(zip(q, q[1:]), zip(line, line[1:])):
            n = max(1, int(np.ceil(abs(b-a)/step)))
            u = (b-a)/abs(b-a)
            for i in range(n):
                t = (i+.5)/n
                put(a+(b-a)*t, u, abs(b-a)/n, ra[0]+(rb[0]-ra[0])*t)
    for line, gaps in kerb_lines():
        def kerb(q, u, ln, s):
            if any(a < s < b for a, b in gaps) or any(abs(q-z) < 1.9 for z in zebra):
                return
            d.add(16, q, d.height(q), u, ln+.009, 1., .174)
        run(line, 1.7, kerb)
    for w, line in WALKS:
        run(line, 3.2, lambda q, u, ln, s: d.add(17, q, d.height(q), u, ln+.05, 1., w-.05))
    zavarykina.furnish(d)
    moryakova.furnish(d)
    north_side.furnish(d)


def lamps(rows):
    from photo_gorky_street import point, ALONG
    keep = []
    for row in rows:
        r = _local(row[0], row[1])
        s, d = float(r.real), float(r.imag)
        o, e = edges(s)
        if START < s < STOP and o-3. < d < e+3.:
            continue
        keep.append(row)
    for s, side in LAMPS:
        o, e = edges(s)
        q = point(s, float(e+1. if side > 0 else o-1.8))
        keep.append([round(q.real, 2), round(q.imag, 2), round(atan2(-ALONG.real*side, -ALONG.imag*side), 3), 1])
    return north_side.lamps(moryakova.lamps(zavarykina.lamps(keep)))


# Set by hand from the panoramas: station, offset, species, scale.
TREES = [
    # Lawn and wood edge of the even side.
    (521.8,-12.75,2,1.08),(516.,14.4,4,.9),(523.5,15.6,0,1.05),(577.,14.6,3,.95),(584.,13.2,4,.9),(592.,15.4,4,1.),(640.5,16.2,3,.9),(657.,16.6,3,.95),
    (672.,16.8,4,.95),(677.5,17.,3,1.),(683.,16.7,4,.9),(688.5,17.1,3,.95),(706.,16.9,3,.9),
    # Odd side before Zavarykina: a small grove behind the fence.
    (692.,-13.4,4,1.),(697.,-9.0,4,1.05),(701.5,-15.5,3,.95),(705.,-11.8,0,1.),(709.,-14.8,3,1.),(716.4,-13.8,3,.9),
    (602.5,-6.75,3,.9),(606.,15.4,4,1.05),(612.,17.,3,1.),(600.5,17.6,0,.95),(619.,16.2,3,1.05),(626.,18.,0,1.),(633.,16.4,4,1.),
    (690.5,-8.4,3,.95),(702.6,-8.5,3,1.),(707.6,-8.6,4,1.),(709.4,-18.6,0,1.05),(713.8,-17.8,4,1.),(714.2,-22.6,3,.95),(710.,-23.4,0,.95),(706.4,-17.4,3,.9),
    # Odd side beyond Zavarykina, between the kerb and the walk.
    (745.6,-4.9,0,.95),(757.,-4.2,0,1.),(776.,-5.2,4,.85),(789.,-4.,0,1.),(794.6,-6.6,3,.85),(805.,-4.2,4,.95),(824.,-3.4,3,.9),(831.5,-5.8,4,1.),
    (838.,-3.2,0,1.02),(847.5,-4.6,3,.95),(852.,-6.,4,.85),(866.,-3.,4,.95),(907.,-2.2,0,.95),(915.,-3.8,0,1.),(921.5,-1.2,0,.95),
    (934.,-3.,0,1.),(945.,-1.6,0,1.02),(949.,-4.2,3,.9),
    # Tall limes and maples along nos. 54 and 56.
    (766.,14.2,0,.95),(774.5,14.6,3,.9),(789.,14.3,4,1.1),(799.,15.,5,.9),(806.,14.8,3,.85),(819.,14.5,4,1.05),(828.,15.1,3,.95),
    (836.5,14.8,4,1.),(845.,15.2,3,.9),(782.,14.4,3,.95),(784.6,16.4,3,.9),(794.4,16.5,0,.85),(812.4,16.3,3,.95),(823.6,16.4,4,.9),(832.,16.5,3,.8),
    (770.4,16.3,3,.9),(850.6,16.3,3,.85),(872.2,14.2,3,.95),(880.6,14.4,3,1.),(909.4,14.2,3,1.),(917.6,14.4,3,1.),(868.,15.6,3,1.05),(876.5,15.9,4,1.1),(885.,15.7,3,1.1),(905.,15.9,4,1.1),(913.5,16.1,3,1.12),(922.,16.,4,1.05),
    (930.5,16.2,3,.8),(938.,16.1,3,.8),(946.5,16.3,3,1.),
]


# Growth too dense to list one by one. Strip along the street, depth, spacing,
# species, scale. Even side before Zavarykina: scrub behind the walk, then the
# lime wood at No 48. Beyond it: birches, limes and maples on both verges.
FILL = [
    (452.,489.,11.6,16.4,2.7,(7,9,5,7,6),(1.,1.45)),
    (498.5,537.,11.6,16.6,2.8,(7,5,9,7,6),(1.05,1.5)),
    (574.,597.5,12.6,18.,4.6,(3,4,3),(.85,1.05)),
    (573.,597.,12.,14.,3.,(7,9,5),(.9,1.3)),
    (623.,637.,15.2,18.5,2.9,(7,9,6),(1.,1.4)),
    (668.,692.,18.8,22.4,4.6,(3,4,3),(.85,1.05)),
    (744.,776.,-6.6,-3.,6.6,(0,4,3),(.85,1.)),
    (786.,853.,-7.2,-1.6,5.1,(3,4,0,3),(.85,1.05)),
    (903.,951.,-5.2,1.6,5.4,(0,0,3),(.9,1.05)),
    (800.,852.,12.1,13.2,6.8,(3,4),(.8,.92)),
    (902.,950.,13.7,16.6,5.2,(3,4,3),(.85,1.05)),
]


def _filled():
    """Scatter of FILL, the same on every run."""
    rng = np.random.default_rng(24966)
    rows = []
    lamps_ = [complex(s, _at(ODD if k < 0 else EVEN, s)+k*.8) for s, k in LAMPS]
    lines = [(w, l) for w, l in WALKS+DRIVES]
    for a, b, c, f, gap, kinds, (lo, hi) in FILL:
        fresh = []
        for _ in range(int((b-a)*(f-c)/gap**2*40)):
            r = complex(rng.uniform(a, b), rng.uniform(c, f))
            o, e = edges(r.real)
            if o-1.4 < r.imag < e+1.4 or any(abs(r-q) < gap for q in fresh):
                continue
            if any(abs(r-complex(*t[:2])) < min(gap, 3.6)*.85 for t in TREES) or any(abs(r-q) < 2.2 for q in lamps_):
                continue
            near = 9.
            for w, line in lines:
                for p, q in zip(line, line[1:]):
                    p, q = complex(*p), complex(*q)
                    t = min(1., max(0., ((r-p)/(q-p)).real))
                    near = min(near, abs(r-p-(q-p)*t)-w/2)
            if near > .75:
                fresh.append(r)
        rows += [(round(r.real, 2), round(r.imag, 2), kinds[i % len(kinds)], round(float(rng.uniform(lo, hi)), 2))
                 for i, r in enumerate(fresh)]
    return rows


def trees():
    from photo_gorky_street import point
    return [(q.real, q.imag, k, c) for q, k, c in ((point(s, d), k, c) for s, d, k, c in TREES+_filled())]+zavarykina.trees()+moryakova.trees()+north_side.trees()


def planted(s, d):
    return START < s < STOP and -13. < d < 19.


def cleared(x, z, kind):
    """Trees of the earlier plan on the road, its verges or the new walks."""
    r = _local(x, z)
    s, d = r.real, r.imag
    o, e = edges(s)
    gone = (s > START) & (s < STOP) & (d > o-2.6) & (d < e+2.6)
    gone |= (s > 745.) & (s < STOP) & (d > e) & (d < 17.8)
    gone |= (s > 640.) & (s < 716.) & (d > e) & (d < 18.6)
    for w, line in WALKS:
        for (a, b), (c, f) in zip(line, line[1:]):
            u = complex(c-a, f-b)
            t = (r-complex(a, b))/u
            gone |= (t.real > -.02) & (t.real < 1.02) & (abs(t.imag)*abs(u) < 1.7)
    return gone | zavarykina.cleared(x, z) | moryakova.cleared(x, z) | north_side.cleared(x, z)


def uncut(hm, X0, Z0):
    """Verges left unmown: taller grass without beds of flowers."""
    h, w = hm.shape
    s0 = slice(max(0, int(-1100-X0)), int(-100-X0))
    s1 = slice(max(0, int(0-Z0)), int(760-Z0))
    zz, xx = np.mgrid[s1, s0]
    r = _local(xx+X0+.5, zz+Z0+.5)
    s, d = r.real, r.imag
    o, e = edges(s)
    # The private side from Osipenko, the odd side up to Tukaya, then lawns.
    k = (s > -6) & (s < 333) & (d > -4.6) & (d < -.3)
    k |= (s > 20) & (s < 352) & (d > -10.4) & (d < -8.4)
    k |= (s > 412) & (s < 506) & (d > e) & (d < 9.)
    k |= (s > 486) & (s < 531) & (d > -13.) & (d < o)
    k |= (s > 742) & (s < 955) & (d > -8.) & (d < o)
    k |= (s > 762) & (s < 955) & (d > e) & (d < 17.4)
    # Scrub floor of the even side, the fenced strip under nos. 23 to 33.
    k |= (s > 452) & (s < 640) & (d > 11.2) & (d < 18.)
    k |= (s > 548) & (s < 708) & (d > -9.4) & (d < o)
    k = zavarykina.uncut(k, xx+X0+.5, zz+Z0+.5)
    k |= north_side.uncut(xx+X0+.5, zz+Z0+.5)
    # Above .3 of the scale the shader plants no wild flowers.
    soft = nd.gaussian_filter(k.astype(np.float32), .8)
    hm[s1, s0] += (.36-hm[s1, s0])*soft
    return hm
