"""Measured church, UTT gatehouse and the two volumes facing Krupskoy.

Local +x runs east on the church and Kosmos. +z points into the UTT
forecourt, towards the bend in Belinskogo.  Units are metres.
"""

from math import cos, sin, pi
import numpy as np
import photo_stepnaya
import photo_sadrieva

CHURCH, ADMIN = 377422567, 298502683
CINEMA, SHOP = 28994831, 28994832
SITES = {CHURCH: "nik", ADMIN: "utt", CINEMA: "kos", SHOP: "shop"}
DESIGNED = set(SITES) | photo_stepnaya.DESIGNED | set(photo_sadrieva.SITES) | set(photo_sadrieva.ANNEX)

# Store the same placement in city.json and use it to shape the ground.
# The two cadastral outlines on Krupskoy meet at slightly different angles.
# The shared masonry wall and exterior steps are on the axis of the hall.
_FRAMES = {
    "nik": (-160.6882, 2822.3726, .0119),
    "utt": (-217.3261, 3537.1587, .2146 + pi),
    "kos": (-226.8912, 993.4552, -.025793),
}
_FRAMES["shop"] = _FRAMES["kos"]


def revise(buildings, footprints=None):
    photo_stepnaya.revise(buildings, footprints)
    photo_sadrieva.revise(buildings, footprints)
    ids = {int(b["id"]) for b in buildings}
    for b in buildings:
        key = SITES.get(b["id"])
        if key is None:
            continue
        if key in ("kos", "shop") and not {CINEMA, SHOP}.issubset(ids):
            continue
        b["bel"] = key
        b["bel_frame"] = list(_FRAMES[key])
        b["kind"] = "public"
        b["lv"] = {"nik": 4, "utt": 2, "kos": 3, "shop": 2}[key]
        b["roof"] = {"nik": "675854", "utt": "335987", "kos": "66656b", "shop": "a0a6a8"}[key]
        if key == "nik":
            b["name"] = "Храм святителя Николая Чудотворца (строится)"
        if key == "utt":
            b["name"] = "Лениногорское УТТ"


def _at(site, u, v):
    x, z, a = _FRAMES[site]
    return (x + cos(a)*u - sin(a)*v, z + sin(a)*u + cos(a)*v)


def _local(site, x, z):
    x0, z0, a = _FRAMES[site]
    return (x-x0)*cos(a) + (z-z0)*sin(a), (z-z0)*cos(a) - (x-x0)*sin(a)


def _ease(value):
    t = np.clip(value, 0., 1.)
    return t*t*(3.-2.*t)


def foundations(terrain, X, Z, DX, buildings):
    photo_stepnaya.foundations(terrain, X, Z, DX)
    photo_sadrieva.foundations(terrain, X, Z, DX, buildings)
    sites = {b["bel"]: b for b in buildings if b.get("bel") in _FRAMES}
    for key in ("nik", "utt", "kos"):
        if key not in sites:
            continue
        x, z, _ = _FRAMES[key]
        i, j = int((x-X)/DX), int((z-Z)/DX)
        r = int(74/DX) + 1
        patch = terrain[j-r:j+r+1, i-r:i+r+1]
        jj, ii = np.ogrid[j-r:j+r+1, i-r:i+r+1]
        u, v = _local(key, X+ii*DX, Z+jj*DX)
        target = sites[key]["y"]
        if key == "nik":
            # Room for the unfinished west steps and a level walk around
            # the sanctuary. The outer fence follows the natural slope.
            dist = np.hypot(np.maximum(abs(u+1.)-27., 0.), np.maximum(abs(v)-13.2, 0.))
            amount = _ease(1.-dist/14.)
        elif key == "utt":
            # The tracked tractor and lorry are on the same broad apron.
            dist = np.hypot(np.maximum(abs(u-4.1)-23.1, 0.), np.maximum(abs(v-8.)-18.8, 0.))
            amount = _ease(1.-dist/9.3)
        else:
            # There is a 1.5 m drop to the grocery, then another metre
            # down to the footpath behind it. Keep the 950 m tile seam.
            sites[key]["y"] = target = 16.91
            sites["shop"]["y"] = 15.58
            dist = np.hypot(np.maximum(abs(u-2.)-29.1, 0.), np.maximum(abs(v+9.)-24.7, 0.))
            amount = _ease(1.-dist/14.) * _ease((Z+jj*DX-951.)/18.)
            target = target - 1.33*_ease((-v-7.5)/13.4) + .038*np.maximum(u-24., 0.)
        patch += (target-patch)*amount


def outer_walks(buildings, road, walk, trail, mask, X, Z, PIXEL):
    photo_stepnaya.outer_walks(road, walk, trail, mask)
    sites = {b["bel"] for b in buildings if b.get("bel") in _FRAMES}
    forecourts, footpaths, dirt, loading = [], [], [], []

    def shape(group, site, points):
        group.append([_at(site, a, b) for a, b in points])

    if "nik" in sites:
        # Keep the southern verge open as in the two views from the road.
        for points, width in (
            ([(-23.3, .2), (-30., .6), (-42., -9.), (-55., -18.), (-80., -25.)], 4.3),
            ([(-28., 0.), (-25., 14.8), (-7., 16.7), (10., 15.5), (24., 9.)], 2.45),
            ([(-60.,38.), (-59.,32.), (-54.,22.), (-37.,6.), (-32.,.4)],3.8),
            ([(-27., 8.), (-33.,11.), (-39., 7.), (-46.,1.), (-44.,-10.)], 2.85),
            ([(23., 9.), (26.1, 1.), (18., -11.), (3., -15.1), (-22., -15.6), (-30., .4)], 2.9),
            ([(25., -18.), (45., -18.), (64., -23.), (79., -32.)], 3.4),
            ([(-25., -15.5), (4., -25.), (26., -18.)], 3.2),
        ):
            dirt.append(([_at("nik", *p) for p in points], width))
    if "utt" in sites:
        shape(loading, "utt", [(-19., 12.6), (-4., 23.), (6., 39.), (8., 48.),
                                (27., 45.), (37., 14.), (44., 9.4), (25., 9.5),
                                (25., -12.), (14., -11.), (12., 11.6)])
        shape(forecourts, "utt", [(-17., 11.4), (10., 11.4), (10., 14.5), (-17., 14.5)])
        shape(forecourts, "utt", [(11., 13.), (22.5, 13.), (22.5, 25.7), (11., 25.7)])
        footpaths.append(([_at("utt", -2., 13.2), _at("utt", -14., 12.9), _at("utt", -27., 9.3)], 2.5))
    if "kos" in sites:
        shape(forecourts, "kos", [(24., -34.3), (35.7, -34.), (39.2, 14.8),
                                   (34.7, 21.), (24.5, 15.6)])
        shape(forecourts, "kos", [(-26., 11.5), (26.2, 11.5), (32., 19.3), (-26., 18.)])
        for points, width in (
            ([(35., -27.), (36., -18.), (36., 6.), (40., 7.)], 3.4),
            ([(26., -32.), (10., -37.), (-22., -36.), (-23., -22.)], 2.35),
            ([(-20., -18.), (-29.2, -15.3), (-29.5, 8.), (-25., 15.)], 2.9),
            ([(31.3, 17.), (24.5, 24.), (14., 33.2)], 3.3),
        ):
            footpaths.append(([_at("kos", *p) for p in points], width))

    photo_sadrieva.access(forecourts, footpaths, loading)
    m = mask(loading, [])
    np.maximum(road, m, out=road)
    np.minimum(walk, 255-m, out=walk)
    np.minimum(trail, 255-m, out=trail)
    m = mask(forecourts, footpaths)
    np.minimum(m, 255-road, out=m)
    np.maximum(walk, m, out=walk)
    np.minimum(trail, 255-m, out=trail)
    m = mask([], dirt)
    np.minimum(m, 255-np.maximum(road, walk), out=m)
    np.maximum(trail, m, out=trail)


def outer_trees(trees, road, walk, X, Z, PIXEL, sample):
    trees = photo_stepnaya.outer_trees(trees, road, walk, X, Z, PIXEL, sample)
    trees = photo_sadrieva.outer_trees(trees, road, walk, X, Z, PIXEL, sample)
    x, z = trees[:, 0], trees[:, 2]
    u, v = _local("nik", x, z)
    keep = ~((u > -92.) & (u < 64.) & (v > -38.) & (v < 52.+u*.246))
    keep &= ~((u > -69.) & (u < -11.) & (v > 29.) & (v < 64.))
    u, v = _local("utt", x, z)
    keep &= ~((u > -21.) & (u < 33.) & (v > -11.) & (v < 34.))
    u, v = _local("kos", x, z)
    keep &= ~((u > -31.4) & (u < 37.7) & (v > -36.8) & (v < 19.8))
    # Clear the sightlines from each entrance, preserve the trees at
    # either end of the square and just inside the UTT fence.
    keep &= ~((u > 30.) & (u < 46.) & ((abs(v+23.) < 4.) | (abs(v) < 8.)))
    new = []
    rng = np.random.default_rng(19640809)
    for site, a, b, kind, size in (
        ("utt", -15.93, 10.83, 4, .87), ("utt", -19.58, 8.3, 2, .92),
        ("utt", -23.11, 6.7, 7, .79), ("utt", -15.7, -8.7, 4, .78),
        ("kos", -33.2, -23.8, 4, 1.14), ("kos", -32.9, -15.4, 3, 1.25),
        ("kos", -34.8, 1.1, 3, 1.18), ("kos", -34.4, 11.9, 3, 1.13),
        ("kos", -24.2, 23.8, 3, 1.16), ("kos", -18.1, 24.7, 3, 1.09),
        ("kos", 7.6, 22.8, 4, 1.15), ("kos", 16.5, 22.6, 3, 1.08),
    ):
        px, pz = _at(site, a, b)
        i, j = int((px-X)/PIXEL), int((pz-Z)/PIXEL)
        if road[j, i] > 72 or walk[j, i] > 88:
            continue
        if np.any(keep & ((x-px)**2+(z-pz)**2 < 7.8)):
            continue
        new.append((px, 0., pz, kind, size, rng.uniform(0., 2.*pi)))
    if not new:
        return trees[keep]
    out = np.asarray(new, dtype="<f4")
    out[:, 1] = sample(out[:, 0], out[:, 2])-.135
    return np.vstack((trees[keep], out))
