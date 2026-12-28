"""Moryakova from Shashina to Leningradskaya, measured on panoramas of May 2025.

Station s grows from Shashina towards the market, d is positive on the odd
side. The mapped line runs over the northern lawn: the asphalt lies about two
and a half metres off it. Kerbs, walks and trunks come from a ground mosaic of
the panoramas (projection checked on overlapping frames) and are good to
about half a metre.
"""
from math import atan2
import numpy as np
from scipy import ndimage as nd

WAYS = (24966059, 1551317213, 1551317216)
LINE = np.array([complex(*p) for p in (
    (-122.1, 319.8), (-94.4, 345.9), (-30.5, 406.7), (8.1, 443.4), (31.3, 465.5), (58.8, 491.7),
    (90.2, 521.6), (119.4, 549.4), (144.8, 573.5), (207.7, 633.3), (273.2, 695.7), (299.5, 720.7))])
_LEN = abs(np.diff(LINE))
_DIR = np.diff(LINE)/_LEN
_SUM = np.r_[0., np.cumsum(_LEN)]
START, STOP = 13., 563.
# Kerbs: north side, then the odd side.
NORTH = [(13,-4.),(18,-1.1),(132,-1.2),(155,-1.8),(194,-1.9),(196.5,-8.8),(213.5,-8.8),(216,-1.9),(237,-2.),(258,-2.7),(322,-2.7),
         (343,-.6),(398,-.4),(404,-1.),(410,-3.7),(444,-3.8),(457,-4.7),(458.5,-2.5),(467.5,-2.5),(469,-4.8),(511,-4.8),(513,-2.6),(523,-2.2),
         (556,-2.2),(563,-4.)]
SOUTH = [(13,9.),(20,7.),(48,6.4),(110,6.5),(124,6.5),(150,5.7),(196,5.7),(240,5.8),(256,5.4),(324,4.4),(340,5.6),(355,6.6),(368,6.2),
         (376,5.7),(430,5.7),(440,6.7),(462,6.3),(478,5.2),(536,4.9),(556,5.2),(563,8.)]
# Middle of the driven asphalt, back to the mapped line at the crossings.
DRIVE = [(0,1.2),(16,2.8),(100,2.6),(150,2.),(228,1.8),(249.6,0.),(270,1.),(316,.9),(334,0.),(356,2.6),(430,2.4),(520,1.5),(552,1.3),(582,0.)]
NORTH_GAPS = [(101.5,109.),(132.6,138.),(147.6,154.6),(177.4,183.6),(238.,258.),(324.,343.),(404.8,409.6),(517.4,523.4)]
SOUTH_GAPS = [(36.4,46.),(124.,133.),(206.4,221.4),(238.,257.),(325.,342.),(359.4,366.6),(536.4,544.4)]
ASPHALT = [
    [(148.,-1.),(154.4,-1.),(154.,-8.),(153.,-30.),(148.6,-30.),(148.,-8.)],             # to the yard of the school
    [(177.6,-1.),(183.4,-1.),(185.2,-5.),(185.2,-30.),(178.6,-30.),(178.6,-5.)],          # yard of Lenina 18
    [(36.6,6.),(45.8,6.),(46.4,24.),(35.4,24.),(35.4,9.)],
    [(124.2,6.),(132.8,6.),(131.6,28.),(125.,28.)],
    [(206.6,5.),(221.2,5.),(222.6,14.),(222.,30.),(215.,30.),(213.4,12.)],
    [(359.6,5.6),(366.4,5.6),(367.4,22.),(360.4,22.)],
    [(536.6,4.6),(544.2,4.6),(545.4,26.),(539.4,26.)],
    [(330.,-9.5),(337.,-9.5),(337.,10.5),(330.,10.5)],[(244.5,-9.5),(253.,-9.5),(253.,10.),(244.5,10.)],
]
# Paving blocks: outline, then centre lines with a width.
TILES = [
    [(102.,-1.4),(108.6,-1.4),(108.6,-8.8),(102.,-8.8)],
    [(213.4,-2.),(226.,-2.),(226.,-9.),(213.4,-9.)],
    [(196.4,-8.8),(213.6,-8.8),(213.6,-11.9),(196.4,-11.9)],
    [(237.,-2.2),(243.4,-5.5),(243.4,-14.),(238.,-14.),(237.6,-9.)],
    [(343.,-.8),(345.6,-.6),(345.6,-7.),(343.4,-14.),(338.6,-14.),(339.,-5.)],
    [(457.6,-2.7),(468.4,-2.7),(469.6,-5.),(456.4,-5.)],
    [(405.,-1.3),(410.2,-4.),(511.,-5.),(513.4,-2.9),(523.4,-2.4),(523.4,-8.6),(405.,-8.4)],
    [(556.,-2.4),(563.,-4.4),(571.6,-9.),(571.6,-14.),(566.8,-14.),(560.,-8.6)],
    [(458.8,6.4),(467.2,6.2),(467.2,8.6),(458.8,8.8)],
    [(107.8,10.2),(124.4,10.2),(124.4,29.4),(111.,29.4),(107.8,24.)],
    [(456.4,-8.4),(462.2,-8.4),(466.,-23.),(466.,-26.6),(452.6,-26.6),(452.6,-23.)],
]
PAVED = [
    (3.1,[(14.,-6.6),(101.6,-6.6),(132.6,-6.9),(147.6,-6.9)]),
    (3.,[(154.2,-7.),(178.,-7.)]),(1.8,[(185.,-9.4),(196.6,-10.6)]),(2.4,[(226.,-7.8),(238.4,-7.8)]),
    (2.6,[(257.,-8.4),(287.,-8.4),(297.,-8.4),(326.,-8.4)]),
    (2.8,[(345.,-6.),(398.,-6.),(405.,-6.6)]),
    (2.8,[(523.,-7.1),(561.,-7.3)]),
    (2.6,[(257.,9.6),(289.,9.6)]),(2.6,[(301.,9.4),(327.,9.)]),
    (2.,[(133.4,9.8),(149.,9.4)]),
]
# Worn asphalt strips between the lawn and the railings of the odd side.
WALKS = [
    (1.5,[(46.4,9.7),(54.,9.6),(107.,8.7),(124.2,8.8)]),
    (1.5,[(149.,8.9),(204.,9.5),(207.6,9.6)]),
]
LAWNS = [
    [(14.,-1.),(101.4,-1.),(101.4,-12.6),(68.,-12.6),(55.,-12.),(14.,-12.)],
    [(109.,-1.),(147.6,-1.),(147.6,-9.),(109.,-9.)],
    [(154.6,-1.6),(177.6,-1.8),(177.6,-20.),(154.6,-20.)],
    [(183.6,-1.8),(195.8,-1.8),(195.8,-12.2),(183.6,-12.2)],
    [(216.,-1.9),(238.,-2.),(238.,-12.4),(216.,-12.4)],
    [(257.,-2.6),(325.,-2.6),(325.,-10.),(257.,-10.)],
    [(344.,-.5),(404.6,-.5),(404.6,-10.),(344.,-10.)],
    [(523.6,-2.),(560.,-2.),(560.,-14.),(523.6,-14.)],
    [(14.,7.),(36.6,7.),(36.6,13.),(14.,13.)],
    [(46.,6.2),(124.,6.2),(124.,12.2),(107.,10.4),(54.,12.),(46.,12.)],
    [(133.,6.),(206.6,5.6),(206.6,11.6),(204.,12.1),(150.,11.1),(133.,11.1)],
    [(221.6,5.6),(238.,5.6),(238.,11.),(221.6,11.)],
    [(257.,5.2),(325.,4.4),(325.,11.),(257.,11.)],
    [(366.8,6.),(478.,5.6),(478.,6.6),(481.,6.4),(536.,4.8),(536.,5.8),(482.,6.4),(478.,6.8),(432.8,7.1),(378.2,7.4),(366.8,8.4)],
    [(433.,6.),(478.,5.6),(478.,16.),(464.,16.),(433.,16.)],
]
LAMPS = [(48.,1),(98.,1),(140.,1),(190.,1),(229.,1),(268.,1),(314.,1),(392.,1),(437.,1),(486.,1),(530.,1)]
# Station, offset, species, scale. The clipped limes are models of their own.
TREES = [
    # Garden behind the red fence and in front of the school.
    (58.,-15.,3,.8),(62.5,-20.,4,.95),(66.,-14.6,4,.95),(70.6,-18.6,3,1.05),(74.,-13.6,3,1.),(78.6,-16.6,4,1.05),(82.,-13.8,3,1.),(86.6,-17.6,4,1.1),
    (90.4,-13.6,3,.95),(94.,-16.8,3,1.05),(98.6,-13.8,4,1.),(73.,-23.,4,1.),(83.,-22.6,3,1.),(92.,-22.,0,.95),
    (109.4,-14.4,3,1.05),(112.6,-12.6,4,1.05),(116.,-15.,3,1.1),(118.6,-12.8,2,.8),(137.4,-13.,3,.95),(140.,-16.,4,1.),(143.6,-13.,3,.95),(145.,-17.,2,.7),
    (157.,-12.6,4,1.),(161.,-16.,3,.95),(164.6,-12.4,2,.85),(168.4,-15.4,3,1.),(172.,-12.4,4,.95),(175.,-17.,2,.8),(159.4,-22.,2,.8),(170.,-22.6,0,.9),
    # Lawns of the north side.
    (133.8,-3.6,3,.72),(186.4,-4.6,3,.82),(191.4,-4.8,3,.78),(401.4,-2.6,4,1.),(515.6,-4.6,4,.92),(519.6,-12.,3,.8),(514.,-13.,4,.9),
    (521.,-4.2,3,.66),(569.,-19.,4,1.),(570.,-25.,3,1.),
    # Limes along the alley.
    (260.,-5.6,3,1.05),(268.,-5.2,4,1.05),(276.,-5.6,3,1.1),(284.,-5.2,3,1.),(300.4,-5.4,3,1.05),(309.,-5.2,3,1.1),(318.,-5.6,4,1.05),
    (270.6,7.,6,1.05),(277.6,7.2,4,1.),(284.,7.,3,.95),(302.6,14.4,2,1.),(307.4,7.,6,1.05),(313.6,6.8,3,1.),(320.,7.,4,.95),
    (274.,12.8,6,1.1),(281.,13.,4,1.),(305.,12.8,2,1.05),(312.,13.,4,1.05),(319.,12.6,6,1.1),
    # Old limes and maples of the odd side, whitewashed.
    (15.6,11.4,3,1.05),(21.4,10.,3,1.1),(26.6,10.6,4,1.),(32.6,9.4,3,1.05),
    (48.6,8.,3,1.),(54.6,7.9,4,1.05),(61.,8.,3,1.05),(67.6,7.8,3,1.),(74.,7.9,4,1.05),(80.6,7.7,3,1.05),(87.,7.8,3,1.),(94.,7.6,4,1.05),(100.6,7.7,3,1.),
    (108.,7.8,3,1.),(114.6,7.9,4,1.1),(121.4,7.8,3,1.),(135.4,7.6,3,1.),(142.,7.5,4,1.05),(148.4,7.4,3,1.),
    (155.,7.4,3,1.05),(161.4,7.5,3,.95),(168.,7.3,4,1.05),(174.4,7.4,3,1.),(181.,7.5,3,1.05),(187.4,7.4,4,1.),(194.,7.6,3,1.),(200.6,7.7,3,1.05),
    (226.6,7.,0,1.),(350.,8.8,3,1.05),(356.,8.4,4,1.),(370.,7.4,3,1.05),(374.4,9.,4,1.),
    (381.4,6.55,3,1.),(388.,6.55,4,1.05),(395.,6.55,3,1.),(402.,6.55,3,1.05),(409.,6.55,4,1.),(416.,6.55,3,1.05),(423.,6.55,3,1.),(429.6,6.55,4,1.),
    (436.,8.,3,1.05),(441.4,8.2,3,1.),(446.6,8.,4,1.05),(452.,8.4,3,1.),(457.,10.6,3,1.),(470.,8.,3,1.05),(473.6,8.,3,1.),
    (483.6,5.65,3,1.05),(488.4,5.65,4,1.),(493.,5.65,3,1.),(499.,5.65,3,1.05),(505.,5.65,4,1.),(511.,5.65,3,1.05),(517.,5.65,3,1.),(523.,5.65,4,1.05),(529.4,5.65,3,1.),
    (548.6,7.2,3,1.05),
    (439.,13.,3,1.),(446.,14.,4,1.),(452.6,14.4,0,1.),(472.,13.,3,.95),
]


def _at(table, s):
    return np.interp(s, [p[0] for p in table], [p[1] for p in table])


def _seg(s):
    return int(np.clip(np.searchsorted(_SUM, s, side="right")-1, 0, len(_LEN)-1))


def point(s, d=0.):
    i = _seg(s)
    return complex(LINE[i]+_DIR[i]*(s-_SUM[i]+1j*d))


def along(s):
    return complex(_DIR[_seg(s)])


def local(x, z):
    """Station and offset of the nearest place on the line, and its distance."""
    q = np.asarray(x)+1j*np.asarray(z)
    best = np.full(q.shape, 1e9)
    s, d = np.zeros(q.shape), np.zeros(q.shape)
    for a, u, l, start in zip(LINE, _DIR, _LEN, _SUM):
        r = (q-a)/u
        t = np.clip(r.real, 0., l)
        e = abs(r-t)
        k = e < best
        best = np.where(k, e, best)
        s = np.where(k, start+t, s)
        d = np.where(k, np.where(r.imag < 0., -e, e), d)
    return s, d, best


def _one(q):
    return (float(v) for v in local(q.real, q.imag))


def edges(s):
    return _at(NORTH, s), _at(SOUTH, s)


def dense(line):
    """Long spans follow the bends of the street."""
    out = [line[0]]
    for (a, b), (c, d) in zip(line, line[1:]):
        n = max(1, int(np.ceil(abs(c-a)/6.)))
        out += [(a+(c-a)*i/n, b+(d-b)*i/n) for i in range(1, n+1)]
    return out


def pairs(line):
    line = dense(line)
    return [(q.real, q.imag) for q in (point(*p) for p in line)]


def _box(x, z):
    return (x > -170.) & (x < 340.) & (z > 270.) & (z < 760.)


def surface():
    s = np.unique(np.r_[np.arange(START-5., STOP+5.1, 2.), [p[0] for p in NORTH+SOUTH]])
    o, e = edges(s)
    return pairs(list(zip(s, e))+list(zip(s[::-1], o[::-1])))


def revise(houses):
    """No 11 of Shashina is shorter than its outline, trunks stand by the kerb."""
    for b in houses:
        if b["id"] == 28943883:
            # Its end wall and the red fence meet at station 54.6.
            cut = 12.2
            u = along(40.)
            for q in b["poly"]:
                if float(local(q[0], q[1])[0]) > 60.:
                    q[0], q[1] = round(q[0]-u.real*cut, 2), round(q[1]-u.imag*cut, 2)
            for key in ("rect", "ks_frame"):
                r = b[key]
                r[0], r[1], r[2] = r[0]-u.real*cut/2, r[1]-u.imag*cut/2, r[2]-cut


def finish(houses):
    """The clipped limes of the whole street stand in moryakova.gd."""
    for b in houses:
        if b["id"] in (28943895, 31127519, 28943883):
            b.pop("ks_limes", None)
        elif b["id"] == 28943659:
            rows = b["avenue"].get("pollards", [])
            rows[:] = [q for q in rows if float(local(q[0], q[1])[1]) < -10.]


def grade(hgt, gx, gz, stone, paved, dirt, mask, X0, Z0):
    """Level cross-section and the ground map between Shashina and the market."""
    st = np.arange(0., 581., 1.)
    line = np.zeros(len(st))
    for off in (-1.6, 0., 1.6):
        q = np.array([point(a, off+float(_at(DRIVE, a))) for a in st])
        line += nd.map_coordinates(hgt, [(q.imag-Z0)/2., (q.real-X0)/2.], order=1, mode="nearest")/3.
    line = nd.gaussian_filter1d(line, 3., mode="nearest")
    near = _box(gx, gz)
    s, d, e = local(gx[near], gz[near])
    o, v = edges(s)
    out = np.maximum(np.maximum(o-d, d-v), 0.)/3.
    end = np.maximum(np.maximum(START-s, s-STOP), 0.)/9.
    k = np.clip(1.-np.hypot(out, end), 0., 1.)*(e < 25.)
    k = k*k*(3.-2.*k)
    # Lenina keeps its own heights.
    for c in (248.7, 333.6):
        k *= np.clip((abs(s-c)-6.)/7., 0., 1.)
    goal = np.interp(s, st, line)
    old = hgt[near]
    print("Moryakova: largest cut or fill", round(float(abs(goal-old)[k > .5].max()), 2))
    hgt[near] = old+(goal-old)*k
    road = mask([surface()])
    free = mask([pairs(p) for p in LAWNS])
    for m in (paved, stone, dirt):
        m *= 1.-free
    asphalt = np.maximum(road, mask([pairs(p) for p in ASPHALT]))
    tiles = np.maximum(mask([pairs(p) for p in TILES]), mask([], [(pairs(p), w) for w, p in PAVED]))*(1.-road)
    tiles *= 1.-mask([pairs(p) for p in ASPHALT[1:]])
    paved[:] = np.maximum(paved*(1.-tiles), asphalt)*(1.-tiles)
    stone *= 1.-asphalt*(1.-tiles)
    walk = mask([], [(pairs(p), w) for w, p in WALKS])
    stone[:] = np.maximum(np.maximum(stone, tiles), walk*(1.-paved))
    # Flower bed of bare soil by the school.
    bed = mask([pairs([(110.,-1.5),(131.6,-1.5),(131.6,-4.9),(110.,-4.9)])])
    dirt[:] = np.maximum(dirt*(1.-road), bed)*(1.-np.maximum(stone, paved))


def kerbless(eid, q):
    if not _box(q.real, q.imag):
        return False
    s, d, _ = _one(q)
    if not START-.5 < s < STOP+.5 or 238. < s < 258. or 324. < s < 343.:
        return False
    if eid in WAYS:
        return True
    o, v = edges(s)
    return o-.5 < d < v+.5


def owns(q):
    if not _box(q.real, q.imag):
        return False
    s, d, _ = _one(q)
    return START < s < STOP and -10. < d < 10.4 and not (238. < s < 258. or 324. < s < 343.)


def drive(q):
    s, d, e = _one(q)
    if 0. < s < 581.8 and e < 2.5:
        return point(s, float(_at(DRIVE, s)))
    return None


def leg(a, b):
    s0, s1 = next(_one(a)), next(_one(b))
    own = sorted((p[0] for p in DRIVE if min(s0, s1)+6. < p[0] < max(s0, s1)-6.), reverse=s1 < s0)
    return [drive(a) or a]+[point(s, float(_at(DRIVE, s))) for s in own]


def crossings():
    """School crossing. The one at Shashina belongs to that junction."""
    return [(point(463., 1.9), along(463.), 8.7), (point(17., 2.95), along(17.), 7.9)]


def signals():
    """Lights at the school crossing: middle of the lane, direction away."""
    rows = []
    for s, u, pole in ((469.6, 1., (468.4, -3.3)), (456.4, -1., (457.4, 7.2))):
        q, p = point(s, 1.9), point(*pole)
        v = along(s)*u
        rows.append([round(q.real, 3), round(q.imag, 3), round(v.real, 6), round(v.imag, 6), 8.7, 0, round(p.real, 3), round(p.imag, 3), 0])
    return rows


def furnish(d):
    zebra = [(p+u*1j*w*.5*k) for p, u, w in crossings() for k in (-1, 1)]

    def run(line, step, put):
        line = dense(line)
        q = [point(*p) for p in line]
        for a, b, (s0, _), (s1, _) in zip(q, q[1:], line, line[1:]):
            n = max(1, int(np.ceil(abs(b-a)/step)))
            u = (b-a)/abs(b-a)
            for i in range(n):
                t = (i+.5)/n
                put(a+(b-a)*t, u, abs(b-a)/n, s0+(s1-s0)*t)
    for table, gaps in ((NORTH, NORTH_GAPS), (SOUTH, SOUTH_GAPS)):
        s = np.unique(np.r_[START, STOP, [p[0] for p in table], [v for v in _SUM if START < v < STOP]])

        def kerb(q, u, ln, v):
            if any(a < v < b for a, b in gaps) or any(abs(q-z) < 1.9 for z in zebra):
                return
            d.add(16, q, d.height(q), u, ln+.009, 1., .174)
        run([(float(v), float(_at(table, v))) for v in s], 1.7, kerb)
    for w, line in WALKS:
        run(line, 3.2, lambda q, u, ln, s: d.add(17, q, d.height(q), u, ln+.05, 1., w-.05))


def lamps(rows):
    keep = []
    for row in rows:
        if _box(row[0], row[1]):
            s, d, _ = _one(complex(row[0], row[1]))
            if START < s < STOP and -9. < d < 9. and not (240. < s < 262. or 324. < s < 345.):
                continue
        keep.append(row)
    for s, side in LAMPS:
        o, e = edges(s)
        q, u = point(s, float(e+.9 if side > 0 else o-.9)), along(s)*(-1j if side > 0 else 1j)
        keep.append([round(q.real, 2), round(q.imag, 2), round(atan2(u.imag, -u.real), 3), 1])
    return keep


def trees():
    return [(q.real, q.imag, k, c) for q, k, c in ((point(s, d), k, c) for s, d, k, c in TREES)]


def planted(x, z):
    """No generated roadside planting here."""
    if not _box(x, z):
        return False
    s, d, e = _one(complex(x, z))
    return START-4. < s < STOP+4. and -14. < d < 12.5 and e < 15.


def cleared(x, z):
    """Trees of the earlier plan on the road, the verges and the walks."""
    s, d, e = local(x, z)
    gone = (s > 12.) & (s < 236.) & (d > -12.2) & (d < 11.4)
    gone |= (s > 55.) & (s < 101.) & (d > -24.) & (d < 0.)
    gone |= (s > 154.) & (s < 178.) & (d > -24.) & (d < 0.)
    gone |= (s >= 236.) & (s < 345.) & (d > -7.4) & (d < 8.2)
    gone |= (s > 254.) & (s < 326.) & ((d > -10.2) & (d < -6.4) | (d > 7.6) & (d < 11.4))
    gone |= (s >= 345.) & (s < 566.) & (d > -9.) & (d < 9.4)
    gone |= (s > 405.) & (s < 512.) & (d > -19.) & (d < 0.)
    return gone & (e < 26.) & _box(x, z)


def limewash(x, z):
    s, d, e = local(x, z)
    return ((s > 13.) & (s < 566.) & (d > -7.) & (d < 10.8) & (e < 26.))*.94
