"""Fold the real open edges of the summer clothing back over themselves.

Work in the rest pose so the shirt, ribbing and turned edge inherit the
same bone weights at every stitch, including split UV charts.
"""
import numpy as np

if __package__:
    from . import folk_details as geo, folk_shoes as shoes
else:
    import folk_details as geo
    import folk_shoes as shoes

SHIRT_HEM, COLLAR, SHORT_SLEEVE, STAND = range(2, 6)
TURNUP, ELASTIC, SKIRT_HEM = range(13, 16)
SHOE_LIP = 154


def rings(edges, vertices, m):
    """Order a connected row around its opening, including split UVs."""
    graph = {}
    for a, b in edges:
        graph.setdefault(a, []).append(b)
        graph.setdefault(b, []).append(a)
    pending = set(graph)
    while pending:
        start = min(pending)
        ring = []
        i = start
        while i in pending:
            pending.remove(i)
            ring.append(i)
            if len(graph[i]) != 2:
                break
            a, b = graph[i]
            i = a if len(ring) < 2 or ring[-2] != a else b
        if i != start or len(ring) < 10:
            continue
        loop = vertices[ring]
        x, _, z = m.xyz[loop].T
        if np.sum(z*np.roll(x, -1)-x*np.roll(z, -1)) < .0:
            loop = loop[::-1]
        yield loop


def openings(m, mask):
    """Find both the inside edge and the outer lip of an existing fold.

    The open boundary of a rolled edge is hidden inside the garment. Walk
    along the mesh across the return and the underside to find the raised
    outer edge. Row sizes vary, particularly at the side of the shirt.
    """
    tri = m.tri[mask[m.tri].all(1)]
    ids, index = np.unique(tri, return_inverse=True)
    _, rep, chart = np.unique(m.xyz[ids].round(5), axis=0, return_index=True, return_inverse=True)
    vertices = ids[rep]
    faces = chart[index.reshape(-1, 3)]
    pairs = np.stack((faces, np.roll(faces, -1, 1)), axis=2).reshape(-1, 2)
    edges, count = np.unique(np.sort(pairs, axis=1), axis=0, return_counts=True)
    for loop in rings(edges[count == 1], vertices, m):
        def outside(rows, loop=loop):
            step = chart[np.searchsorted(ids, loop)]
            visited = np.zeros(len(vertices), bool)
            for _ in range(rows):
                visited[step] = True
                neighbours = np.unique(faces[np.isin(faces, step).any(1)])
                step = neighbours[~visited[neighbours]]
            rim = edges[np.isin(edges, step).all(1)]
            return next(rings(rim, vertices, m))
        yield loop, outside


def fold(trim, ids, slot, kind, height, profile, length=1.):
    """Loft a small rolled section along the existing edge, in mm."""
    m = trim.base
    p = m.xyz[ids].astype(float)
    if kind == SHOE_LIP:
        p = .72*p+.14*(np.roll(p, 1, 0)+np.roll(p, -1, 0))
    if kind == SKIRT_HEM:
        # A few pleats double back across the rim. Ease only the outer
        # row, including duplicate UV corners, before turning the cloth.
        original = p.copy()
        for _ in range(2):
            p = .5*p+.25*(np.roll(p, 1, 0)+np.roll(p, -1, 0))
        skirt = np.flatnonzero(m.slot == geo.LEGS)
        i, j = np.nonzero(np.max(abs(m.xyz[skirt, None]-original), axis=2) < 1.e-6)
        m.xyz[skirt[i]] = p[j]
    centre = (p.min(0)+p.max(0))*.5
    radial = geo.unit((p-centre)*[1., .0, 1.])
    r, y = np.asarray(profile, float).T*height/1720.
    rows, cols = len(y), len(p)
    points = p[None, :, :]+r[:, None, None]*radial[None, :, :]
    points[:, :, 1] += y[:, None]*length
    around = np.roll(points, -1, 1)-np.roll(points, 1, 1)
    normals = geo.unit(np.cross(around, np.gradient(points, axis=0)))
    seam = np.r_[0., np.linalg.norm(np.diff(p, axis=0), axis=1).cumsum()]
    seam /= seam[-1]+np.linalg.norm(p[-1]-p[0])
    uv = np.c_[np.tile(seam, rows), np.linspace(.0, 1., rows).repeat(cols)]
    trim.put(points.reshape(-1, 3), normals.reshape(-1, 3), shoes.bands(rows, cols), slot, 0, uv)
    _, _, _, _, joint, load, shade, _ = trim.parts[-1]
    joint[:] = np.tile(m.joint[ids], (rows, 1))
    load[:] = np.tile(m.weight[ids], (rows, 1))
    shade[:, 0] = np.tile(np.maximum(m.shade[ids, 0], 165), rows)
    if slot == geo.SHOES:
        shade[:, 3] = kind
    else:
        shade[:, 1] = kind
        shade[:, 2] = round((height-1.1)*255)


def summer(trim, kind, height, layer):
    m = trim.base
    if layer in (0, 1, 4, 5):
        for loop, outside in openings(m, m.slot == geo.TOP):
            p = m.xyz[loop]/height
            x, y, _ = p.mean(0)
            if y > .79 and abs(x) < .02:
                stand = layer == 1
                fold(trim, outside(3), geo.TOP, STAND if stand else COLLAR, height,
                     [(9, -10), (10, -6), (7, -1), (3, 2), (-1, 3), (-4, 2), (-7, -3)],
                     1.98 if stand else 1.)
            elif .675 < y < .78 and abs(x) > .073:
                fold(trim, outside(3), geo.TOP, SHORT_SLEEVE, height,
                     [(-3, 4), (-2, -1), (1, -2), (3, 0), (4, 11), (3, 13), (-2, 14)])
            elif y < .59 and abs(x) < .02 and kind not in (6, 18):
                fold(trim, outside(3 if layer == 4 else 2), geo.TOP, SHIRT_HEM, height,
                     [(-3, 4), (-1, -1), (2, 0), (2, 9), (-4, 11)])

    for loop, outside in openings(m, m.slot == geo.LEGS):
        y = m.xyz[loop, 1].mean()/height
        if .21 < y < .373:
            fold(trim, outside(2), geo.LEGS, SKIRT_HEM, height,
                 [(-3, 6), (-2, -1), (2, -2), (3, 10), (-3, 14)])
        elif y < .11 and kind in (0, 1, 5, 11, 12, 16, 17, 20, 23, 25, 27):
            sport = kind in (11, 17, 23)
            fold(trim, outside(2), geo.LEGS, ELASTIC if sport else TURNUP, height,
                 [(-4, 6), (-1, 0), (4, 2), (5, 24), (4, 27), (-6, 29)],
                 1.24 if sport else .94)


def shoe_lips(trim, height):
    m = trim.base
    for loop, outside in openings(m, (m.slot == geo.SHOES) & (m.shade[:, 3] == 32)):
        p = m.xyz[loop]
        if np.ptp(p[:, 2]) > .061 and np.min(p[:, 1]) > .026:
            # Low shoes have a single turned row, high vamps have three.
            low = len(loop) < 16
            profile = [(1, -7), (3, -1), (1, 3), (-6, 5), (-13, 1), (-14, -9)]
            if low:
                profile = [(r+6, y) for r, y in profile]
            fold(trim, outside(1 if low else 3), geo.SHOES, SHOE_LIP, height, profile)
