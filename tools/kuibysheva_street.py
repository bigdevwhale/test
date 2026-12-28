"""Kuybysheva between Osipenko and Shashina, from the 2025 street panoramas.

Shared by every map builder: the surveyed centre line, the corner pavilion,
the limes on both verges and the low wall with a flight by Shashina 6.
Metres, x to the east, z to the south. Estimates are marked as such.
"""
from math import cos, sin, hypot

import numpy as np

# OSM draws the first block about 3.5 m too close to No. 7. Four checks agree:
# the distance to No. 10 and its walk, the end of No. 7, the end of Shashina 4,
# and a car seen between the crowns on the aerial view.
NODES = {
    8957174013: ((3.80, 160.94), (3.11, 161.67)),
    2135031078: ((-13.18, 144.84), (-14.96, 146.73)),
    5100022618: ((-18.92, 139.43), (-21.12, 141.76)),
    2135025955: ((-24.81, 133.91), (-27.28, 136.53)),
    5100022614: ((-85.46, 76.83), (-87.93, 79.45)),
    # Gafiatullina and Krasnokamskaya, by panoramas of May 2025 and the aerial
    # picture. A deep strip of birches lies between the road and No. 5.
    927827657: ((291.52, 786.6), (287.72, 790.72)),
    927947079: ((417.26, 746.02), (496.2, 828.6)),
    927947085: ((378.64, 708.44), (408.6, 746.6)),
}
WAY = 154977019
WIDTH = 8.5
# Yellow and white bars on the arms of the Shashina junction.
JUNCTION = (16.47, 172.95)


def move_road(nodes):
    for key, (_, new) in NODES.items():
        if key in nodes:
            nodes[key] = complex(*new) if isinstance(nodes[key], complex) else new


def realign(roads):
    """The central map keeps geometry per way, so match the shared points."""
    for r in roads:
        pts = r["pts"]
        for i, p in enumerate(pts):
            for old, new in NODES.values():
                if hypot(p[0]-old[0], p[1]-old[1]) < .15:
                    pts[i] = new


def no_kerb_walk(road):
    # Both verges are grass with limes right up to the kerb.
    return road["id"] == WAY or road["id"] in REST


LINE = [(-166.33, -2.4), (-87.93, 79.45), (-27.28, 136.53), (-14.96, 146.73), (3.11, 161.67)]


def offset(x, z):
    """Distance along the block and across it, south-west side positive."""
    best = (1e9, 0., 0.)
    along = 0.
    for (a, b), (c, d) in zip(LINE, LINE[1:]):
        dx, dz = c-a, d-b
        n = hypot(dx, dz)
        t = min(1., max(0., ((x-a)*dx+(z-b)*dz)/n/n))
        far = hypot(x-a-t*dx, z-b-t*dz)
        side = ((z-b)*dx-(x-a)*dz)/n
        if far < best[0]:
            best = far, along+t*n, side
        along += n
    return best[1], best[2], best[0]


def bare_trunks(x, z):
    """No whitewash before the pollards by the far end of No. 10."""
    s, _, far = offset(x, z)
    return far < 15. and 12. < s < 172.


# Brick pavilion on the corner in front of Shashina 4. The panoramas from both
# streets and the aerial view fix it within about a metre.
PAVILION = (24.9, 148.75, 14.6, 5.6, -.8156)


def outlines():
    x, z, w, d, a = PAVILION
    c, s = cos(a), sin(a)
    return [[(x+u*c-v*s, z+u*s+v*c) for u, v in
             ((-w/2, -d/2), (w/2, -d/2), (w/2, d/2), (-w/2, d/2))]]


# Lawn held by the low wall by Shashina 6, clockwise from the flight.
LAWN = [(-13.6, 155.4), (-3.1, 164.6), (-13.3, 171.6), (-23.2, 162.4), (-19.6, 158.2)]
FLIGHT = (-15.94, 152.75)


def grade(gx, gz, hgt):
    """Raise the lawn to the wall top, and the ground at the head of the steps."""
    from shapely import Polygon, contains_xy, distance, points
    lawn = Polygon(LAWN)
    box = (gx > -26) & (gx < 0) & (gz > 150) & (gz < 174)
    q = points(gx[box], gz[box])
    d = distance(lawn, q)
    inner = distance(lawn.boundary, q)*contains_xy(lawn, gx[box], gz[box])
    s = np.clip((gx[box]+gz[box]-141.8)/19.7, 0., 1.)
    level = 1.08*(1.-s)+.28*s
    # Follow the wall for a metre, then climb to the walls of the house.
    level = level+np.clip(inner-1., 0., 6.)*.13
    k = np.clip(1.-d/.9, 0., 1.)
    old = hgt[box]
    hgt[box] = old+(np.maximum(old, level)-old)*k
    grade_stairs(gx, gz, hgt)


def limes():
    """Trunks on both verges: x, z, kind, scale. The rhythm is read off the
    photographs; single trunks may be out by a metre or two."""
    out = []
    rng = np.random.default_rng(1156)
    cut = np.r_[0., np.cumsum([hypot(c-a, d-b) for (a, b), (c, d) in zip(LINE, LINE[1:])])]

    def at(s, v):
        i = int(np.clip(np.searchsorted(cut, s)-1, 0, len(LINE)-2))
        (a, b), (c, d) = LINE[i:i+2]
        n = cut[i+1]-cut[i]
        ux, uz = (c-a)/n, (d-b)/n
        t = s-cut[i]
        return a+ux*t-uz*v, b+uz*t+ux*v

    west = [(26, 6.4), (31, 7.6), (35.5, 6.3), (40, 8.1), (44.5, 6.2), (49, 7.), (54.5, 6.3),
            (60., 6.9), (66., 6.1), (72., 7.4), (79., 6.2), (86., 6.7),
            (117., 6.2), (122.5, 6.6), (128.6, 6.1), (134., 6.5), (140.7, 6.2), (147., 6.6),
            (153.5, 6.2), (160., 6.7), (167., 6.3)]
    east = [(24, -6.8), (29.5, -6.2), (35, -7.1), (41, -6.2), (47, -6.9), (53, -6.1), (59, -6.4),
            (65, -7.2), (77., -6.3), (90., -6.6), (101., -6.4), (106., -7.3), (112., -6.2),
            (118., -6.8), (124., -6.1), (130., -7.), (136., -6.3), (142.5, -6.6), (149., -6.2),
            (155., -7.1), (162., -6.4), (169., -6.6),
            (175.5, -6.2), (182., -6.9), (188.5, -6.4)]
    for s, v in west+east:
        x, z = at(s, v)
        kind = 4 if rng.random() < .27 else 3
        out.append((x, z, kind, rng.uniform(.93, 1.13)))
    # The lawn above the wall, and the trunk growing through the steps.
    for x, z in ((-9.7, 160.8), (-6.2, 164.1), (-13.4, 158.6), (-10.8, 166.2)):
        out.append((x, z, 3, rng.uniform(.95, 1.08)))
    out.append((-17.05, 153.95, 3, 1.05))
    return out


def clear(tr):
    """Remove earlier planting from the verges, the pavilion and the steps."""
    keep = np.ones(len(tr), bool)
    for i in np.flatnonzero((tr[:, 0] > -160) & (tr[:, 0] < 40) & (tr[:, 1] > 0) & (tr[:, 1] < 176)):
        x, z = tr[i, :2]
        s, v, far = offset(x, z)
        if far < 9.6 and 14. < s < 236.:
            keep[i] = False
        if hypot(x+15.9, z-153.4) < 4.6:
            keep[i] = False
        a, b, w, d, ang = PAVILION
        c, n = cos(ang), sin(ang)
        u, r = (x-a)*c+(z-b)*n, (z-b)*c-(x-a)*n
        if abs(u) < w/2+7. and abs(r) < d/2+3.4:
            keep[i] = False
    return tr[keep]


# ---------------------------------------------------------------- blocks 2-4
# From Shashina to Leningradskaya the axis is straight: s runs along it from
# the Shashina junction, v is the offset, positive on the even side.
_N = hypot(435.4-JUNCTION[0], 572.4-JUNCTION[1])
_DX, _DZ = (435.4-JUNCTION[0])/_N, (572.4-JUNCTION[1])/_N
# The part by the alley of Lenina (1551317207) belongs to the central square.
REST = (1551317208, 1551317210, 48271832)


def at_street(s, v):
    return JUNCTION[0]+_DX*s-_DZ*v, JUNCTION[1]+_DZ*s+_DX*v


def street_offset(x, z):
    a, b = x-JUNCTION[0], z-JUNCTION[1]
    return a*_DX+b*_DZ, b*_DX-a*_DZ


# Tiled walks follow the houses. A lawn with limes parts them from the kerb.
FOOTWAYS = [
    [(14.4, 183.99), (29.9, 198.43), (52.5, 220.), (68.97, 236.2), (79.33, 246.97), (87.18, 254.69)],
    [at_street(104, 9.6), at_street(136, 9.6)],
    [(129.3, 293.13), (145.32, 307.19), (169.34, 331.88)],
    [at_street(355, 8.6), at_street(446, 8.6)],
    [at_street(474, 7.9), at_street(571, 7.9)],
    [at_street(8, -9.), at_street(44, -9.), at_street(118, -8.9), at_street(131, -6.1),
     at_street(171, -6.1), at_street(237, -6.3)],
    [(280.02, 409.43), (304.91, 432.24), (318.11, 444.83), at_street(412, -8.2),
     at_street(498, -8.2), at_street(560, -8.4)],
]


def footways():
    return [dict(id=f"sw_kuib_{i}", kind="footway", surf="stone", w=2.35, name="",
                 pts=[(float(a), float(b)) for a, b in p]) for i, p in enumerate(FOOTWAYS)]


# The stretch along the alley: tiled walks in the panoramas of May 2025, no
# asphalt and no yellow tactile slabs at the crossings.
ALLEY_WAY = 1551317207
CROSSROADS = ((195., 343.), (229., 371.8))


def tiled(x, z):
    return any(hypot(x-a, z-b) < 34. for a, b in CROSSROADS)


# Square in front of the alley with two steles, parapets and a pergola, in
# (s, v). Must agree with game/streets/kuibysheva_alley_gate.gd.
SQUARE = [(274.6, -6.9), (307.4, -6.9), (307.4, -13.9), (301., -16.2), (301., -29.),
          (281., -29.), (281., -16.2), (274.6, -13.9)]


def square():
    return [at_street(*p) for p in SQUARE]


# Tiles across the verge at each end of a crossing: centre, half-widths of the
# carriageway, road direction as baked in transport.json.
CROSSINGS = (
    (202.001, 336.691, -.680262, .732969, 8.5), (190.608, 337.247, -.722687, -.691176, 9.5),
    (187.945, 352.015, -.673378, .739298, 8.5), (229.009, 371.808, -.747017, -.664805, 9.5),
)


def aprons():
    out = []
    for x, z, a, b, w in CROSSINGS:
        for k in (-1., 1.):
            p = [(x-b*k*r, z+a*k*r) for r in (w/2+.1, w/2+3.7)]
            out.append((3.5, p))
    return out


# Three spruces between the kerb and No. 10 of Lenina, each in its own pit.
PITS = [(*at_street(183.6, -5.7), 2, .34), (*at_street(192.8, -5.7), 2, .28),
        (*at_street(202.8, -5.7), 2, .31)]


def pits():
    out = []
    for x, z, *_ in PITS:
        s, v = street_offset(x, z)
        out.append([at_street(s+a, v+b) for a, b in ((-.75, -.65), (.75, -.65), (.75, .8), (-.75, .8))])
    return out


def planted_by_hand(x, z):
    if offset(x, z)[2] < 16.:
        return True
    s, v = street_offset(x, z)
    if 279. < s < 303. and -30. < v < -5.:
        return True
    return 0. < s < 578. and abs(v) < 12.5 and not 239. < s < 341.


def later_limes():
    rng = np.random.default_rng(20250524)
    out = []

    def row(s0, s1, v, pitch, skip=()):
        s = s0
        while s < s1:
            q = s+rng.uniform(-.9, .9)
            w = v+rng.uniform(-.35, .35)
            if not any(a < q < b for a, b in skip):
                x, z = at_street(q, w)
                out.append((x, z, 4 if rng.random() < .2 else 3, rng.uniform(.95, 1.14)))
            s += pitch
    row(33, 99, 6.7, 6.2)
    row(144, 226, 6.2, 6.1)
    row(358, 438, 6., 6.2, ((371, 374),))
    row(480, 563, 5.75, 5.6)
    row(38, 122, -6.8, 7.1, ((74, 82),))
    row(402, 496, -6.6, 6.6)
    return out


# Candidates of the 10.5 m scatter that the edited roads (Gorkogo included) would add or remove:
# those formerly planted, then those formerly rejected.
SEEDS = ([32953, 32957, 36615, 36862, 39575, 41044, 41635, 41784, 42028, 45476],
         [31961, 33202, 33417, 35186, 36178, 37846, 39322, 39902, 41636, 42767, 43012, 43753, 43999,
          45227, 45229, 45473])


# Behind the parapets at the alley the panoramas show a closed wall of birches
# and limes, and the aerial view closed crowns. Positions in depth are estimates.
GATE_TREES = [
    (310.5,-19.6,3,1.),(315.4,-17.2,0,1.05),(320.6,-19.8,3,1.02),(326.,-17.6,4,.95),(331.6,-20.2,0,1.),
    (308.6,-26.2,3,.95),(314.,-27.6,0,1.02),(319.8,-28.4,0,.98),(326.4,-27.2,3,1.),(333.,-29.,0,.95),
    (314.6,-34.2,0,1.),(318.4,-38.,3,.98),(325.2,-36.6,0,1.04),(332.,-39.2,3,.95),
    (276.,-17.8,0,1.),(271.4,-20.4,3,1.),(266.,-18.,0,.98),(260.6,-20.6,3,.95),
    (275.6,-26.2,0,1.02),(267.2,-28.8,3,1.),(260.8,-28.,0,.95),(270.,-37.2,3,.98),(263.6,-38.6,0,1.),
]


def gate_trees():
    return [(*at_street(s, v), k, c) for s, v, k, c in GATE_TREES]


# Outdoor stairs: head, direction down, width, treads, tread depth, foot and
# head levels. Must agree with STAIRS in kuibysheva_corner.gd.
STAIRS = {
    "s6": ((-18.4, 155.4), (.686, -.728), 4.0, 9, .45, .47, 1.65),
    "k14": ((22.95, 192.5), (.690, -.724), 5.2, 5, .45, -.47, .16),
    "s6b": ((1.25, 179.45), (.980, -.199), 3.0, 4, .45, -.22, .30),
}


def grade_stairs(gx, gz, hgt):
    """Lay an even bank under each flight, wide enough for the 2 m grid."""
    for (x, z), (dx, dz), w, n, tread, low, top in STAIRS.values():
        a = (gx-x)*dx+(gz-z)*dz
        b = (gz-z)*dx-(gx-x)*dz
        run = n*tread
        line = top-(top-low)*np.clip(a/run, 0., 1.)-.12
        side = np.maximum(abs(b)-w*.5-1.1, 0.)/2.4
        # Level ground at the head for three metres, then back to the lawn.
        back = np.maximum(-a-2.6, 0.)/5.
        front = np.maximum(a-run-.3, 0.)/1.1
        k = np.clip(1.-np.maximum(np.maximum(side, back), front), 0., 1.)
        k = k*k*(3.-2.*k)
        # The bank only climbs behind the head: higher ground stays.
        goal = np.where(a < -.5, np.maximum(line, hgt), line)
        hgt[:] = hgt+(goal-hgt)*k


def off_stairs(folder, height):
    """Step scattered trunks off the flights. They keep their index, the paint
    list and the shadow data refer to it."""
    for name in ("trees.bin", "city_trees.bin"):
        t = np.fromfile(folder/name, "<f4").reshape(-1, 6)
        moved = 0
        for (x, z), (dx, dz), w, n, tread, *_ in STAIRS.values():
            a = (t[:, 0]-x)*dx+(t[:, 2]-z)*dz
            b = (t[:, 2]-z)*dx-(t[:, 0]-x)*dz
            for i in np.where((a > -1.) & (a < n*tread+1.) & (abs(b) < w*.5+.7))[0]:
                side = w*.5+1.7
                q = complex(x+dx*a[i]-dz*side, z+dz*a[i]+dx*side)
                t[i, :3] = q.real, float(height(q))-.122, q.imag
                moved += 1
        if moved:
            t.tofile(folder/name)
            print("Trees moved off the stairs", moved, flush=True)


def stair_paths():
    out = []
    for (x, z), (dx, dz), w, n, tread, *_ in STAIRS.values():
        r = n*tread
        out.append((w-.3, [(x-dx*1.2, z-dz*1.2), (x+dx*r, z+dz*r)]))
    # Red tiles from the road to the shops in No. 7.
    for u in (11.9, 49.5, -5.34):
        c, s = cos(.752), sin(.752)
        out.append((1.5, [(-63.82+c*u-s*v, 75.31+s*u+c*v) for v in (7.3, 15.2)]))
    return out
