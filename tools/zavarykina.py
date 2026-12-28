"""Zavarykina from Kutuzova over the dam to Stadionnaya, as it lies in reality.

Read off street panoramas of May 2025 every thirty metres and an aerial view
unrolled along the street. The mapped ribbon is eight metres wide and lies
almost three metres too far to the north-east. The real asphalt is about
seven metres wide with worn walks behind the lawns, a walk along the red
panel fence of no. 6 and a raised one on the pond side of the dam. Station s
starts at Kutuzova, d is positive to the right walking to the north-west.
Called from gorky_carriageway.py, which owns the junction with Gorkogo.
"""
from math import atan2
import numpy as np
from scipy import ndimage as nd

WAY = 24966070
LINE = np.array([complex(*p) for p in (
    (-493.9,715.0),(-528.6,682.1),(-557.5,654.7),(-584.4,628.8),(-677.2,539.1),(-754.4,461.0),(-788.4,431.7),
    (-872.5,350.2),(-895.2,322.6),(-917.2,292.2),(-944.8,255.2),(-949.2,240.9),(-950.8,228.4))])
_LEN = abs(np.diff(LINE))
_DIR = np.diff(LINE)/_LEN
_SUM = np.r_[0., np.cumsum(_LEN)]
START, STOP = 12., 655.
# The cafe lies below the road, as the steps in the panorama show.
# The last one is the shop at Shashina 6A, on its level apron.
FLOORS = {89137686: 4.6, 304627628: 13.25, 304627645: 12.75, 304627646: 12.9}
# Junction with Gorkogo: its kerb returns end at these stations.
GAP_ODD, GAP_EVEN = (245.6, 263.2), (240.4, 262.3)
EVEN = [(12,3.9),(24,.6),(262,.6),(345,.8),(400,1.),(416,1.3),(570,1.3),(592,.7),(640,.7),(655,3.9)]
ODD = [(12,-3.9),(24,-6.2),(345,-6.2),(405,-6.6),(416,-6.9),(576,-6.9),(640,-6.5),(655,-3.9)]
# Middle of the asphalt, where the traffic drives.
DRIVE = [(0,0.),(36,-2.8),(400,-2.8),(630,-2.9),(664,0.),(673,0.)]
# The dam walk lies on the level of the kerb.
SHELF = [(395,-6.6),(410,-9.4),(632,-9.2),(645,-6.2)]
EVEN_GAPS = [(43.8,52.6),(88.8,94.6),(122.6,131.4),(305.8,311.2),(331.8,337.4),(400.,417.6),(648.,656.)]
ODD_GAPS = [(43.6,50.4),(96.,132.),(185.2,194.4),(346.2,417.4),(583.5,599.),(606.5,613.)]
ASPHALT = [
    # Approaches to the yard of no. 2 and the lane between nos. 2 and 4.
    [(43.8,.4),(52.6,.4),(54.4,5.8),(74.8,6.2),(74.8,14.8),(43.,14.8)],
    [(88.8,.4),(94.6,.4),(94.6,8.),(93.6,14.8),(88.4,14.8)],
    [(122.6,.4),(131.4,.4),(129.8,4.6),(129.4,30.),(122.8,30.),(122.8,4.6)],
    # Drive towards the yard of no. 1A, open front of the shop at no. 5.
    [(43.6,-6.),(50.4,-6.),(49.4,-9.),(49.4,-14.),(45.,-14.),(45.,-9.)],
    [(96.,-6.),(132.,-6.),(134.6,-9.),(134.6,-18.6),(99.6,-18.6),(97.4,-10.)],
    [(185.2,-6.),(194.4,-6.),(196.4,-15.),(189.4,-15.)],
    # Service yard of no. 6: the open gate and the closed one.
    [(305.8,.4),(311.2,.4),(312.4,21.),(281.,21.),(281.,14.6),(306.,14.6)],
    [(331.8,.4),(337.4,.4),(345.6,6.4),(345.6,11.8),(333.,20.)],
    # Unmarked parking by the end wall of Mendeleeva 29.
    [(346.2,-6.),(417.4,-6.4),(408.4,-9.),(407.6,-24.),(391.,-24.),(388.4,-16.2),(370.6,-16.2),(369.6,-24.),(359.6,-24.),(352.6,-12.)],
    # In front of the cafe and its parking.
    [(583.5,-6.7),(613.,-6.7),(613.4,-17.4),(600.,-17.),(598.6,-9.2),(583.5,-8.9)],
    [(606.,-16.),(614.4,-16.),(613.,-42.),(612.2,-42.)],
    [(648.,.6),(656.,.6),(657.,8.),(650.,8.)],
]
TILES = [
    [(74.8,2.4),(88.4,2.4),(88.4,14.8),(74.8,14.8)],                # forecourt of the main entrance of no. 2
    [(400.,1.),(417.6,1.),(418.,13.),(414.,16.),(412.,24.),(402.4,24.)],  # reddish square at the promenade
    [(408.4,-9.),(417.4,-6.9),(417.2,-20.),(410.,-20.)],            # pale walk to the lower pond
]
# Worn asphalt: width, line.
WALKS = [
    (1.9,[(50.6,-10.4),(94.6,-10.3),(97.,-9.6)]),
    (1.9,[(134.6,-10.),(141.,-10.5),(184.,-10.7),(188.4,-10.6)]),
    (1.8,[(195.4,-10.7),(222.,-10.5),(240.,-10.4),(246.,-9.4)]),
    (1.5,[(270.,-13.4),(344.,-14.4),(351.,-14.4)]),
    (2.,[(263.4,1.75),(305.4,1.75)]),(2.,[(311.6,1.8),(331.4,1.85)]),(2.,[(337.8,1.85),(372.,1.95),(399.4,2.1)]),
]
RAISED = [(2.,[(418.4,-8.05),(583.2,-8.05)]),(2.,[(599.4,-7.95),(606.2,-7.95)]),(2.,[(613.4,-7.9),(641.,-7.6)])]
# Trodden earth between the double rows of trees on the even side.
TRACKS = [(1.7,[(12.,6.4),(20.,4.),(43.,3.6)]),(1.6,[(95.,3.8),(122.4,3.9)]),
          (1.8,[(131.8,3.9),(150.,3.4),(200.,3.3),(236.,3.4),(241.,3.)]),
          # Bare ground before the spruces at the cafe.
          (5.4,[(585.,-11.4),(597.4,-12.)])]
# Street lights: station, offset.
LAMPS = [(28.,-7.4),(61.,-7.5),(141.,-7.5),(171.,-7.6),(204.,-7.5),(232.,-7.5),(281.,-7.3),(312.5,-7.3),(343.6,-7.6),
         (381.,3.3),(433.,2.5),(467.,2.6),(501.,2.6),(535.,2.6),(569.,2.6),(601.,2.),(632.,2.)]
TREES = [
    # Lawn at Kutuzova: old limes and one birch.
    (19.,-8.6,3,.95),(26.,-8.2,3,1.),(33.5,-8.7,4,.95),(41.,-8.4,3,.95),
    (17.,1.9,0,.95),(23.,2.1,3,.95),(30.,1.8,3,1.),(36.5,2.2,3,.95),(41.5,1.9,4,.9),
    (20.,8.5,2,.95),(26.5,9.4,2,1.02),(33.,8.6,2,.98),(39.6,9.6,2,.92),
    # Kerb side of nos. 3 and 7, with whitewashed trunks.
    (54.,-8.,3,.95),(60.5,-7.9,3,1.),(67.,-8.1,4,.95),(74.,-7.9,3,1.),(81.5,-8.1,3,1.05),(88.,-7.9,3,.95),(93.,-8.2,3,.9),
    (137.6,-7.9,3,.9),(144.,-8.,3,1.),(151.,-7.8,3,1.05),(158.,-8.1,3,.95),(165.,-7.9,3,1.),(175.,-8.,3,1.05),(181.6,-7.9,3,.95),
    (198.5,-8.,3,1.),(209.5,-7.9,3,.95),(217.,-8.1,3,1.),(224.5,-7.9,3,1.05),(234.5,-8.2,0,.95),(236.2,-8.9,0,.9),
    # Spruces and a lime between the yard of no. 2 and the road.
    (56.,3.6,2,.78),(63.2,3.4,2,.84),(70.6,3.5,2,.8),(75.6,1.6,2,.62),
    (97.5,7.6,2,.9),(103.,8.8,2,.85),(108.4,7.0,2,1.),(112.6,8.4,4,.95),(118.,7.2,3,1.),(99.,1.9,3,.9),(106.,1.7,3,1.),(114.,1.9,4,1.),(119.8,1.8,3,.95),
    # Two rows by no. 4.
    (135.,1.9,3,1.),(142.,1.7,3,1.05),(149.5,1.9,4,.95),(157.,1.8,3,1.),(164.5,1.7,3,1.05),(172.,1.9,3,1.1),(179.5,1.8,0,1.),(187.,1.8,3,1.),
    (194.5,1.7,4,1.05),(202.,2.,3,1.1),(210.,1.8,3,1.),(218.,1.9,3,1.05),(226.,1.8,3,1.1),(234.,2.,4,1.),
    (138.,7.2,0,.95),(146.5,8.,0,1.),(154.,7.,0,.9),(162.,8.4,3,.95),(169.5,7.2,0,1.),(177.,8.2,0,.95),(184.5,7.,4,.95),(192.,8.,0,1.),
    (200.,7.2,3,1.),(208.,8.2,0,.95),(216.,7.,3,.95),(223.5,8.,0,1.),(231.,7.2,4,1.),
    (142.,12.8,0,.9),(158.,13.,3,.95),(174.,12.6,0,.95),(190.,12.8,3,.9),(206.,12.4,0,.95),(222.,12.2,3,.95),
    # Young limes on the long verge of no. 13, an elm-like tree by the corner.
    (266.8,-9.6,4,.95),(279.,-9.8,3,.55),(287.,-11.2,3,.72),(293.4,-11.,3,.74),(299.8,-11.3,3,.78),(306.2,-11.1,3,.82),(312.6,-11.2,3,.8),
    (319.,-11.,3,.82),(325.4,-11.3,3,.86),(331.8,-11.1,3,.84),(338.,-11.2,3,.8),(344.,-9.4,3,.56),(348.6,-12.6,3,.5),
    # Behind the fence of no. 6.
    (276.,7.,3,1.02),(283.4,8.2,3,1.1),(291.,6.2,4,1.08),(297.,8.4,3,1.),(302.4,5.6,3,.98),(314.6,6.,3,1.),(326.4,11.4,3,.95),(329.6,9.,2,.72),(322.,7.4,2,.66),
    # Seedlings and spruces at the far end of the dam.
    (560.,8.,0,.62),(565.6,12.,0,.7),(572.,9.4,0,.6),(577.,13.6,3,.72),(584.,10.4,7,.9),(596.6,8.6,7,.8),(609.,8.4,7,.75),(621.,8.8,5,.75),
    (629.,10.,5,.7),(637.,9.6,5,.7),
    (583.2,-13.4,2,.4),(586.2,-13.9,2,.34),(589.,-13.9,2,.34),(591.8,-14.,2,.31),
    # Willow and bird cherry scrub on the slopes near the cafe.
    (543.,9.4,9,1.),(547.5,12.6,8,.4),(551.,8.6,9,1.15),(554.6,11.6,9,1.2),(558.,13.4,8,.45),(562.6,9.8,9,1.1),(568.8,14.4,8,.42),
    (570.,6.6,9,.95),(575.,8.4,9,1.2),(580.6,12.6,5,.9),(588.,13.2,5,.95),(590.4,9.8,9,1.2),(593.6,12.4,3,.9),(600.6,11.4,9,1.2),(604.6,13.,4,.85),
    (546.,-17.6,9,1.),(551.4,-19.2,8,.36),(557.6,-17.8,9,1.1),(563.,-19.6,9,1.),(568.6,-18.4,9,.9),
    (606.,9.6,7,.8),
]


def _at(table, s):
    return np.interp(s, [p[0] for p in table], [p[1] for p in table])


def point(s, d=0.):
    i = int(np.clip(np.searchsorted(_SUM, s, side="right")-1, 0, len(_LEN)-1))
    return complex(LINE[i]+_DIR[i]*(s-_SUM[i]+1j*d))


def along(s):
    return complex(_DIR[int(np.clip(np.searchsorted(_SUM, s, side="right")-1, 0, len(_LEN)-1))])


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


def edges(s):
    return _at(ODD, s), _at(EVEN, s)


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


def _runs():
    """Kerb polylines with the openings and the pieces along the dam."""
    out = []
    for table, gap, gaps in ((ODD, GAP_ODD, ODD_GAPS), (EVEN, GAP_EVEN, EVEN_GAPS)):
        for a, b in ((START, gap[0]), (gap[1], STOP)):
            s = np.unique(np.r_[a, b, [p[0] for p in table if a < p[0] < b], [v for v in _SUM if a < v < b]])
            out.append(([(float(v), float(_at(table, v))) for v in s], gaps, table is ODD))
    return out


def _far(x, z):
    return not (-985. < x < -470. and 200. < z < 740.)


def surface():
    s = np.unique(np.r_[np.arange(START-3., STOP+3.1, 2.), [p[0] for p in EVEN+ODD]])
    s = s[(s >= START-3.) & (s <= STOP+3.)]
    out = []
    for a, b in ((0., 256.), (254., 700.)):
        v = s[(s >= a) & (s <= b)]
        o, e = edges(v)
        out.append(pairs(list(zip(v, e))+list(zip(v[::-1], o[::-1]))))
    return out


def grade(hgt, gx, gz, stone, paved, dirt, mask, X0, Z0, junction):
    """Level cross-section and the ground map. Runs after the Gorkogo part."""
    st = np.arange(0., 673., 1.)
    line = np.zeros(len(st))
    for off in (-1.6, 0., 1.6):
        q = np.array([point(a, off+float(_at(DRIVE, a))*.5) for a in st])
        line += nd.map_coordinates(hgt, [(q.imag-Z0)/2., (q.real-X0)/2.], order=1, mode="nearest")/3.
    line = nd.gaussian_filter1d(line, 3., mode="nearest")
    near = (gx > -985.) & (gx < -470.) & (gz > 200.) & (gz < 740.)
    s, d, e = local(gx[near], gz[near])
    o = np.minimum(_at(ODD, s), np.where((s > 400.) & (s < 645.), _at(SHELF, s), 9.))
    v = np.where((s > 262.) & (s < 399.), 2.9, _at(EVEN, s))
    out = np.maximum(np.maximum(o-d, d-v), 0.)/3.
    end = np.maximum(np.maximum(START-s, s-STOP), 0.)/9.
    k = np.clip(1.-np.hypot(out, end), 0., 1.)*(e < 25.)
    k = k*k*(3.-2.*k)
    goal = np.interp(s, st, line)
    # Gorkogo sets the height at the junction.
    k *= np.clip((abs(s-254.)-7.)/7., 0., 1.)
    old = hgt[near]
    print("Zavarykina: largest cut or fill", round(float(abs(goal-old)[k > .5].max()), 2))
    hgt[near] = old+(goal-old)*k
    road = mask(surface())
    lawns = [pairs(p) for p in (
        [(11.,3.),(24.,.6),(121.,.6),(121.,14.6),(16.6,14.6),(16.6,9.),(12.,9.)],
        [(131.,.6),(241.4,.6),(241.4,5.),(232.,13.4),(137.4,14.6),(131.,14.6)],
        [(241.,.6),(247.,.6),(247.,4.6),(241.,4.6)],
        [(262.,.6),(399.6,.9),(399.6,11.4),(346.,11.4),(346.,20.),(313.,21.4),(281.,21.),(264.5,8.2),(262.,8.)],
        [(418.,1.2),(646.,.7),(646.,5.),(418.,5.)],
        [(12.,-4.),(24.,-6.2),(51.,-6.2),(51.,-9.),(12.,-7.6)],
        [(50.,-6.2),(143.,-6.2),(143.,-12.4),(107.,-12.4),(107.,-13.6),(100.,-13.6),(94.,-12.4),(50.,-12.2)],
        [(137.,-6.2),(205.,-6.2),(247.,-6.2),(247.,-7.),(240.,-13.2),(196.,-13.2),(143.,-13.2)],
        [(262.,-6.2),(346.,-6.2),(346.,-15.),(275.,-14.4),(268.,-12.),(262.,-7.)],
        [(418.,-6.9),(646.,-5.),(646.,-9.6),(418.,-9.6)])]
    free = mask(lawns)*(1.-mask(junction))
    for m in (paved, stone, dirt):
        m *= 1.-free
    # Yards of no. 6 had four paths across the fence and the carriageway.
    asphalt = np.maximum(road, mask([pairs(p) for p in ASPHALT]))
    tiles = mask([pairs(p) for p in TILES])*(1.-road)
    paved[:] = np.maximum(paved*(1.-tiles), asphalt*(1.-tiles))
    stone *= 1.-np.maximum(road, asphalt*(1.-mask([pairs([(106.6,-13.8),(127.4,-13.8),(127.4,-19.4),(106.6,-19.4)])])))
    walk = np.maximum(tiles, mask([], [(pairs(p), w) for w, p in WALKS+RAISED]))
    stone[:] = np.maximum(stone, walk*(1.-paved))
    earth = mask([], [(pairs(p), w) for w, p in TRACKS])
    dirt[:] = np.maximum(dirt*(1.-road), earth)*(1.-np.maximum(stone, paved))


def kerbless(eid, q):
    """Kerbs and walks of the mapped ribbon that this module lays itself."""
    if _far(q.real, q.imag):
        return False
    s, d, e = (float(v) for v in local(q.real, q.imag))
    if not START-.5 < s < STOP+.5:
        return False
    if eid == WAY:
        return True
    o, v = edges(s)
    return o-.5 < d < v+.5 or (346. < s < 410. and -9. < d < 0.)


def owns(q):
    if _far(q.real, q.imag):
        return False
    s, d, e = (float(v) for v in local(q.real, q.imag))
    return START < s < STOP and -14. < d < 14. and e < 16.


def furnish(d):
    """Kerb stones and the asphalt top of the walks. The dam walk is raised."""
    from gorky_carriageway import crossings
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
    for line, gaps, odd in _runs():
        def kerb(q, u, ln, s):
            if any(a < s < b for a, b in gaps) or any(abs(q-z) < 1.9 for z in zebra):
                return
            high = odd and 418. < s < 642.
            d.add(16, q, d.height(q), u, ln+.009, 1.75 if high else 1., .2 if high else .174)
        run(line, 1.1, kerb)
    for w, line in WALKS:
        run(line, 3.2, lambda q, u, ln, s: d.add(17, q, d.height(q), u, ln+.05, 1., w-.05))
    for w, line in RAISED:
        run(line, 3.2, lambda q, u, ln, s: d.add(17, q, d.height(q)+.075, u, ln+.05, 1., w-.05))


def lamps(rows):
    keep = []
    for row in rows:
        s, d, e = (float(v) for v in local(row[0], row[1]))
        if START < s < STOP and -9.6 < d < 6.4 and not 238. < s < 268.:
            continue
        keep.append(row)
    for s, d in LAMPS:
        q, u = point(s, d), along(s)*(-1j if d > 0. else 1j)  # towards the road
        keep.append([round(q.real, 2), round(q.imag, 2), round(atan2(u.imag, -u.real), 3), 1])
    return keep


def trees():
    return [(q.real, q.imag, k, c) for q, k, c in ((point(s, d), k, c) for s, d, k, c in TREES)]


def planted(x, z):
    """No generated roadside planting here, every tree is in TREES."""
    if _far(x, z):
        return False
    s, d, e = (float(v) for v in local(x, z))
    return START < s < STOP and -13. < d < 14.8 and e < 15.


def cleared(x, z):
    """Trees of the earlier plan on the road, the verges, walks and the dam."""
    s, d, e = local(x, z)
    gone = (s > 13.) & (s < 243.) & (d > -12.4) & (d < 15.6)
    gone |= (s > 243.) & (s < 266.) & (d > -6.8) & (d < 1.6)
    gone |= (s > 266.) & (s < 346.) & (d > -14.4) & (d < 21.)
    gone |= (s >= 346.) & (s < 400.) & (d > -24.) & (d < 12.6)
    gone |= (s >= 400.) & (s < 420.) & (d > -21.) & (d < 24.)
    # Open slopes of the dam, shrubs only.
    gone |= (s >= 420.) & (s < 556.) & (d > -16.5) & (d < 15.)
    gone |= (s >= 556.) & (s < 655.) & (d > -17.) & (d < 11.5)
    # The bank below Stadionnaya 4 is planted by tools/stadionnaya.py.
    gone &= ~((s > 612.) & (s < 655.) & (d < -8.6))
    return gone & (e < 26.)


def limewash(x, z):
    """Chance of a whitewashed trunk: the kerb rows as far as no. 4."""
    s, d, e = local(x, z)
    return ((s > 13.) & (s < 238.) & (d > -9.5) & (d < 4.5) & (e < 26.))*.92


def uncut(k, xx, zz):
    """Tall grass on the verges, added to the mask of Gorkogo."""
    s, d, e = local(xx, zz)
    o, v = edges(s)
    near = e < 26.
    k |= near & (s > 133) & (s < 236) & (d > 4.8) & (d < 13.4)
    k |= near & (s > 13) & (s < 236) & ((d > -10.) & (d < o) | (d > v) & (d < 3.1))
    k |= near & (s > 270) & (s < 345) & (d > -12.5) & (d < o)
    k |= near & (s > 419) & (s < 645) & (d > v) & (d < 13.)
    k |= near & (s > 419) & (s < 582) & (d > -16.) & (d < -9.1)
    k |= near & (s > 614) & (s < 648) & (d > -22.) & (d < -9.1)
    return k
