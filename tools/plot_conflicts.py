"""Repair surveyed private fences and entrances before adding the closing runs.

correct(world, city, shapes) works entirely in memory. Geometry is in metres,
x east and z south. Each changed boundary retains the source renderer and row
format. Existing gates can only move onto an existing, connected frontage.
"""

from collections import Counter, defaultdict
from math import atan2, ceil

import numpy as np
import shapely as S

if __package__:
    from . import plot_boundaries as pb
else:
    import plot_boundaries as pb


def landings(world, city):
    """Footprints of the flights below the end doors of Agadullina verandas."""
    for table in (world, city):
        for house in table.get("houses", ()):
            for building in house.get("agd", ()):
                if "porch" not in building:
                    continue
                side, deep, span, z = building["porch"][:4]
                if not side:
                    continue
                r = building["rect"]
                u = pb.angle(r[4])
                entrance = pb.xy(r) + u * complex(side * (r[2] + deep) / 2, z + span / 2)
                # The deck starts two centimetres past the end wall, with
                # a 90 cm landing and two 32.8 cm treads (commercial.flight).
                center = entrance + u * complex(0, 0.02 + (0.9 + 2 * 0.328) / 2)
                yield pb.rect([*pb.pt(center), 1.535, 1.601, r[4]])


def _path(row):
    if isinstance(row, dict):
        return [pb.xy(v) for v in row["p"]]
    return [complex(a, b) for a, b in zip(row[-1][::2], row[-1][1::2])]


def _panel(row, points):
    verts = [[round(float(v.real), 6), round(float(v.imag), 6)] for v in points]
    if isinstance(row, dict):
        return dict(row, p=verts)
    return [*row[:-1], [c for p in verts for c in p]]


def _front(row):
    return isinstance(row, dict) or len(row) == 5 or row[4]


def _colour(row):
    return row["c"] if isinstance(row, dict) else row[2]


def _install(plots, edits):
    for (area, role), changes in edits.items():
        rows = plots[area][role]
        rows[:] = [out for k, old in enumerate(rows) for out in changes.get(k, [old])]


class _Place:
    """Static survey. The test uses an inset, but a post belongs on the outer face."""

    def __init__(self, shapes, decks=()):
        parking = {tuple(p[0]) for p in shapes.get("parking", ())}
        polys = [S.Polygon(p) for p in shapes["solid"] if len(p) > 2 and tuple(p[0]) not in parking]
        polys = np.asarray(polys, dtype=object)
        self.decks = S.STRtree(list(decks))
        self.obstacles = S.STRtree(np.concatenate((polys, self.decks.geometries)))
        area = S.area(polys)
        self.blocks = polys[(area > 4.5) & (area < 650) & S.is_valid(polys)]
        self.annex = S.area(self.blocks) <= 20.0
        self.inside = S.STRtree(S.buffer(self.blocks, -0.15, quad_segs=1))
        self.walls = S.STRtree(self.blocks)
        trees = np.asarray(shapes.get("trees", ())).reshape(-1, 3)
        self.trees = S.STRtree(S.points(trees[:, :2]))
        self.radius = trees[:, 2]


class _Survey:
    """Keep row and individual span indices separate for multi-segment runs."""

    def __init__(self, plots, place):
        owners, src, paths, offsets, leaves = [], [], [], [], []
        for name, plot in plots.items():
            for role in ("fences", "gates"):
                for k, row in enumerate(plot.get(role, ())):
                    gate = role == "gates"
                    path = pb.leaves(row) if gate else _path(row)
                    owners.append((name, role, k))
                    paths.append(path)
                    for n in range(len(path) - 1):
                        src.append(len(owners) - 1)
                        offsets.append(n)
                        leaves.append(gate)
        self.plots = plots
        self.place = place
        self.owners = owners
        self.src = np.asarray(src, dtype=int)
        self.paths = paths
        self.offset = offsets
        self.gate = np.asarray(leaves, dtype=bool)
        self.p = np.asarray([paths[i][k] for i, k in zip(src, offsets)], complex)
        self.q = np.asarray([paths[i][k + 1] for i, k in zip(src, offsets)], complex)
        self.length = abs(self.q - self.p)
        self.unit = (self.q - self.p) / np.maximum(self.length, 1.0e-6)
        self.mid = (self.p + self.q) * 0.5
        endpoints = np.stack((self.p, self.q), axis=1)
        self.lines = S.linestrings(np.stack((endpoints.real, endpoints.imag), axis=2))
        self.tree = S.STRtree(self.lines)
        self.overlaps()

    def owner(self, i):
        return self.owners[self.src[i]]

    def row(self, i):
        area, role, k = self.owner(i)
        return self.plots[area][role][k]

    def overlaps(self):
        # Keep the same thresholds as the survey. A crossing at a post is
        # intentional, and a fence ending in the wall plaster should stay put.
        a, b = self.tree.query(self.lines, predicate="dwithin", distance=0.075)
        valid = (a < b) & (self.src[a] != self.src[b])
        a, b = a[valid], b[valid]

        # A long leaf can diverge from the end of a much shorter panel.
        # Project in both directions so the answer is independent of row order.
        def doubles(i, j):
            frame = self.unit[i].conjugate()
            u = (self.p[j] - self.p[i]) * frame
            v = (self.q[j] - self.p[i]) * frame
            across = np.maximum(abs(u.imag), abs(v.imag))
            depth = np.minimum(self.length[i], np.maximum(u.real, v.real)) - np.maximum(
                0.0, np.minimum(u.real, v.real)
            )
            return (depth > 0.25) & (across < 0.065)

        hit = doubles(a, b) | doubles(b, a)
        self.stack = sorted(zip(a[hit].tolist(), b[hit].tolist()))
        gates = self.gate[a] | self.gate[b]
        a, b = a[gates], b[gates]
        hit = S.crosses(self.lines[a], self.lines[b])
        a, b = a[hit], b[hit]
        xy = S.get_coordinates(S.intersection(self.lines[a], self.lines[b]))
        cuts = xy[:, 0] + 1j * xy[:, 1]
        hit = (
            np.minimum(
                self.length[a] / 2 - abs(cuts - self.mid[a]), self.length[b] / 2 - abs(cuts - self.mid[b])
            )
            > 0.10
        )
        self.cross = sorted(zip(a[hit].tolist(), b[hit].tolist()))
        m = self.place.inside
        a, b = m.query(self.lines, predicate="intersects")
        depth = S.length(S.intersection(self.lines[a], m.geometries[b]))
        small = self.place.annex[b]
        hits = depth > np.where(small & self.gate[a], 0.10, 0.32)
        self.solid = sorted(zip(a[hits].tolist(), b[hits].tolist()))
        self.small = int((hits & small).sum())
        self.small_gates = len(set(a[hits & small & self.gate[a]].tolist()))

        # A long leaf can sit entirely on the wall face and evade the inset
        # test. Unlike a panel end, it must have clearance along both leaves.
        ids = np.flatnonzero(self.gate)
        rows, walls = self.place.walls.query(self.lines[ids], predicate="dwithin", distance=0.008)
        edge = S.buffer(self.place.blocks[walls], 0.008, quad_segs=1)
        extent = S.length(S.intersection(self.lines[ids[rows]], edge))
        touches = {(int(ids[i]), int(j)) for i, j in zip(rows[extent > 0.075], walls[extent > 0.075])}
        self.rim = sorted(touches.difference(self.solid))

        # Keep a return running against the side of a step. Only a section
        # crossing the landing itself obstructs the door.
        a, b = self.place.decks.query(self.lines, predicate="intersects")
        stairs = self.place.decks.geometries[b]
        crossing = S.length(S.intersection(self.lines[a], S.buffer(stairs, -0.075))) > 0.12
        leaves = self.gate[a] & (S.length(S.intersection(self.lines[a], stairs)) > 0.04)
        hit = crossing | leaves
        self.steps = sorted(zip(a[hit].tolist(), b[hit].tolist()))
        self.short = np.flatnonzero(~self.gate & (self.length < 0.0499))

    def counts(self):
        return dict(
            stacked=len(self.stack),
            crossing=len(self.cross),
            solid=len(self.solid) - self.small,
            annex=self.small,
            annex_gates=self.small_gates,
            flush_gates=len({i for i, _ in self.rim}),
            step_panels=sum(1 for i, _ in self.steps if not self.gate[i]),
            step_gates=sum(1 for i, _ in self.steps if self.gate[i]),
            short=len(self.short),
            buried_gates=len({i for i, k in self.solid if self.gate[i] and not self.place.annex[k]}),
        )


def _straight(m, i, j):
    """Extent of a frontage in the local frame of the original entrance."""
    if m.gate[j] or m.owner(j)[0] != m.owner(i)[0] or not _front(m.row(j)):
        return None
    d = m.unit[i]
    if abs(pb.dot(d, m.unit[j])) < 0.996:
        return None
    a, b = ((x - m.mid[i]) / d for x in (m.p[j], m.q[j]))
    if a.real > b.real:
        a, b = b, a
    if max(abs(a.imag), abs(b.imag)) > 0.10 + 0.045 * max(abs(a.real), abs(b.real)):
        return None
    return a, b


def _clear(m, j, segment, axis, centre, nearby, ignored, changes):
    """No new gatepost in a trunk, and leave a path on both sides of the latch."""
    wall = m.place.obstacles
    # A stone pillar occupies the outer edge of the opening. Use the same
    # value threshold as the street renderers, including the edge of the cap.
    row = m.row(j)
    post = row["post"] if isinstance(row, dict) else row[3]
    stout = max(bytes.fromhex(post[:6])) > 140
    private = m.plots[m.owner(j)[0]]["fences"]
    thick = private and isinstance(private[0], list) and len(private[0]) == 6
    margin = (0.37 if thick else 0.26) if stout else 0.14
    if wall.query(segment, predicate="dwithin", distance=margin).size:
        return False
    throat = pb.seg(centre - 2.45j * axis, centre + 2.45j * axis)
    # Some entrances are in a narrow strip between the street and a house.
    # Require a full landing on at least one side and a clear turn along the
    # facade on the other. Do not trade a buried gate for a dead-end slot.
    if wall.query(throat, predicate="dwithin", distance=0.66).size:
        options = []
        for sign in (-1, 1):
            p = centre + sign * 0.98j * axis
            for turn in (-1, 1):
                walk = pb.as_shape([centre - sign * 2.45j * axis, p, p + turn * axis * 2.8])
                if not wall.query(walk, predicate="dwithin", distance=0.55).size:
                    options.append(walk)
        if not options:
            return False
        return any(_route(m, j, segment, walk, nearby, ignored, changes) for walk in options)
    return _route(m, j, segment, throat, nearby, ignored, changes)


def _route(m, j, segment, throat, nearby, ignored, changes):
    trees = m.place.trees
    t = trees.query(segment, predicate="dwithin", distance=3.4)
    if t.size:
        reach = m.place.radius[t]
        if (S.distance(trees.geometries[t], segment) < reach + 0.16).any():
            return False
        if (S.distance(trees.geometries[t], throat) < reach + 0.60).any():
            return False
    for k in nearby:
        if k == j or k in ignored:
            continue
        other = changes.get(k, m.lines[k])
        if other is None:
            continue
        if throat.distance(other) < 0.60:
            return False
        if segment.distance(other) < 0.20:
            # Meeting a straight panel at its actual post is legitimate.
            if m.gate[k] or not any(
                abs(pb.xy(p) - pb.xy(q)) < 0.025 for p in segment.coords for q in other.coords
            ):
                return False
    return True


def _relocate(m, i, changes):
    """Slide along the same facade. Do not bridge a break between plots."""
    gate = m.row(i)
    width = gate["w"]
    c, d = m.mid[i], m.unit[i]
    nearby = sorted(m.tree.query(S.Point(pb.pt(c)), predicate="dwithin", distance=15.0).tolist())
    strips = {j: p for j in nearby if (p := _straight(m, i, j))}
    # A narrow wicket is preferable to a wall when a small, accessible
    # piece of an original entrance is all that survives between two houses.
    # First try all viable vehicle widths, including on adjacent panels.
    widths = sorted({min(width, w) for w in (width, 3.05, 2.70, 2.35, 1.35)}, reverse=True)
    options = []
    for w in widths[1:]:
        span = width - w
        for x in np.linspace(-span / 2, span / 2, ceil(span / 0.14) + 1).tolist():
            p, q = c + d * (x - w / 2), c + d * (x + w / 2)
            options.append((abs(x) + span * 4 + (12 if w < 2 else 0), p, q, set(), w))
    for j, (a, b) in strips.items():
        start, stop = a.real, b.real
        matching = _colour(m.row(j)) == gate["c"]
        # Adjacent spans of one polyline and the original opening can be
        # combined. Never jump over a divider into a neighbour's frontage.
        spans = {j}
        changed = True
        while changed:
            changed = False
            for k, (p, q) in strips.items():
                if k in spans or m.src[k] != m.src[j]:
                    continue
                if p.real <= stop + 0.025 and q.real >= start - 0.025:
                    start, stop = min(start, p.real), max(stop, q.real)
                    spans.add(k)
                    changed = True
        abuts = start <= width / 2 + 0.12 and stop >= -width / 2 - 0.12
        if abuts:
            start, stop = min(start, -width / 2), max(stop, width / 2)
        elif not matching:
            continue
        start, stop = max(start, -12.0), min(stop, 12.0)
        for w in widths:
            start_x, stop_x = start + w * 0.5, stop - w * 0.5
            if stop_x < start_x:
                continue
            n = max(1, ceil((stop_x - start_x) / 0.16))
            for x in np.linspace(start_x, stop_x, n + 1).tolist():
                if abs(x) < 0.05 or x < a.real - w / 2 or x > b.real + w / 2 or (w < 2 and abs(x) > 5):
                    continue
                if 0.025 < min(x - start_x, stop_x - x) < 0.145:
                    continue

                # A shallow bend belongs to the actual fence, not the fitted
                # survey angle on the original gate. Interpolate both posts.
                def post(u):
                    closest = min(spans, key=lambda k: max(strips[k][0].real - u, u - strips[k][1].real, 0.0))
                    p, q = strips[closest]
                    y = p.imag + (q.imag - p.imag) * (u - p.real) / (q.real - p.real)
                    return c + d * complex(u, y)

                p, q = post(x - w / 2), post(x + w / 2)
                score = abs(x) + (width - w) * 4 + (0 if matching else 3.0) + (0 if abuts else 1.0)
                options.append((score + (12 if w < 2 else 0), p, q, spans, w))
    tested = set()
    for _, p, q, spans, w in sorted(options, key=lambda t: t[0]):
        pt = (round(p.real, 2), round(p.imag, 2), w, bool(spans))
        if pt in tested:
            continue
        tested.add(pt)
        x, v = (p + q) / 2, pb.unit(q - p)
        line = pb.seg(x - v * w / 2, x + v * w / 2)
        if _clear(m, i, line, v, x, nearby, spans, changes):
            return dict(
                gate,
                x=round(float(x.real), 6),
                z=round(float(x.imag), 6),
                a=round(atan2(v.imag, v.real), 8),
                w=w,
            ), line
    return None, None


def _location(m, k):
    gate = m.row(k)
    return complex(gate["x"], gate["z"])


def _apertures(m):
    """Keep the original sites in later passes, even after an overlapping
    interval was shortened. Backing panels can be a whole post width away."""
    return {_location(m, k) for a, b in m.cross + m.stack for k in (a, b) if m.gate[k]}


def _anchors(m, i):
    return sum(
        1
        for p in (m.p[i], m.q[i])
        if any(not m.gate[j] for j in m.tree.query(S.Point(pb.pt(p)), predicate="dwithin", distance=0.10))
    )


def _hinges(m, affected, report):
    """Tie an exposed end to a post, not the middle of a moving leaf."""
    edits = defaultdict(dict)
    for j in np.flatnonzero(m.gate):
        c = m.mid[j]
        if _location(m, j) not in affected:
            continue
        d, h = m.unit[j], m.length[j] / 2
        mouth = _box(c, d, h - 0.025, -0.64, 0.64)
        ids = sorted(m.tree.query(mouth, predicate="intersects"))
        for owner in sorted({m.src[i] for i in ids if not m.gate[i]}):
            name, role, index = m.owners[owner]
            path = list(m.paths[owner])
            for side in range(2):
                path.reverse()
                if len(path) < 2:
                    continue
                z = (path[-1] - c) / d
                if abs(z.real) > h - 0.025 or abs(z.imag) > 0.64:
                    continue
                while len(path) > 1:
                    p = (path[-1] - c) / d
                    if abs(p.real) >= h - 0.025 or abs(p.imag) > 0.64:
                        break
                    last = path.pop()
                prev = (path[-1] - c) / d
                if abs(prev.real) <= h - 0.025 and abs(prev.imag) <= 0.64:
                    path = []
                    break
                x = prev.real if abs(prev.real) >= h else z.real
                target = m.p[j] if x < 0 else m.q[j]
                if abs(path[-1] - target) < 0.085:
                    path[-1] = target
                else:
                    # Avoid pulling a whole transverse run across another
                    # boundary when correcting just its first half metre.
                    if abs(prev.imag) > 1.25 and abs(prev.real) < h - 0.15:
                        old = (last - c) / d
                        t = ((0.70 if prev.imag > 0 else -0.70) - old.imag) / (prev.imag - old.imag)
                        elbow = last + t * (path[-1] - last)
                        path.append(elbow)
                    path.append(target)
            if path != list(m.paths[owner]):
                old = m.plots[name][role][index]
                edits[name, role][index] = [_panel(old, path)] if len(path) > 1 else []
                report["posts_realigned"] += 1
    _install(m.plots, edits)
    return bool(edits)


def _entrances(m, report, affected):
    changes, edits = {}, defaultdict(dict)
    targets = {i for i, _ in m.solid + m.rim + m.steps if m.gate[i]}
    # There is no reason to replace both leaves if moving one pair suffices.
    for a, b in m.stack + m.cross:
        if m.gate[a] and m.gate[b]:
            targets.add(min((a, b), key=lambda k: _anchors(m, k)))
    for i in sorted(targets):
        name, role, index = m.owner(i)
        gate = m.row(i)
        # A stray pair of leaves laid across a working entrance has no
        # supporting frontage of its own. Do not invent a free-standing gate.
        orphan = not _anchors(m, i) and any(i in pair for pair in m.cross)
        new, line = (None, None) if orphan else _relocate(m, i, changes)
        changes[i] = line
        if new:
            edits[name, role][index] = [new]
            report["gates_moved"] += 1
            affected.add(complex(new["x"], new["z"]))
            if new["w"] < gate["w"]:
                report["gates_narrowed"] += 1
                if new["w"] < 2.0:
                    report["pedestrian_gates"] += 1
        else:
            edits[name, role][index] = []
            report["gates_retired"] += 1
        if orphan:
            continue
        # The old aperture still has an outer edge wherever there isn't a
        # building. Use the same materials, then trim to the actual wall.
        rows = m.plots[name]["fences"]
        if not rows:
            continue
        sample = rows[0]
        if isinstance(sample, dict):
            blank = dict(kind="sheet", h=gate["h"], c=gate["c"], post=gate["post"], gap=2.5)
        else:
            blank = ["sheet", gate["h"], gate["c"], gate["post"]]
            blank.extend([1, []] if len(sample) == 6 else [[]])
        remnant = m.lines[i]
        for j, k in m.solid + m.rim:
            if j == i:
                offset = 0.014 if (j, k) in m.rim else -0.014
                remnant = remnant.difference(m.place.blocks[k].buffer(offset, quad_segs=1))
        for j, k in m.steps:
            if j == i:
                remnant = remnant.difference(m.place.decks.geometries[k].buffer(0.015, quad_segs=1))
        for piece in S.get_parts(remnant):
            if piece.length > 0.065:
                rows.append(_panel(blank, [pb.xy(q) for q in piece.coords]))
    _install(m.plots, edits)


def _unfold(m, report):
    """Undo V-shaped drafting errors, with the original opening as an anchor."""
    edits = defaultdict(dict)
    for i, j in m.cross:
        if m.gate[i]:
            i, j = j, i
        if m.gate[i]:
            continue
        name, role, index = m.owner(i)
        path = list(m.paths[m.src[i]])
        near, far = m.p[j], m.q[j]
        c, v, h = m.mid[j], m.unit[j], m.length[j] * 0.5
        a, b = m.p[i], m.q[i]
        # Orient from the unaffected side towards the gate. The terminal
        # vertex may be a post with a folded-back segment in front of it.
        reverse = abs(a - c) < abs(b - c)
        if reverse:
            path.reverse()
            a, b = b, a
        k = len(path) - 2 - m.offset[i] if reverse else m.offset[i]
        if k < len(path) - 3:
            continue
        post = near if pb.dot(a - c, v) < 0 else far
        if k == len(path) - 3 and abs(path[-1] - post) > 0.16:
            continue
        if k == 0 and abs(pb.dot(a - c, v)) < h + 0.13 and abs(pb.cross(a - c, v)) < 0.5:
            path = []
        else:
            path = path[: k + 1]
            if abs(a - post) < 0.20:
                path[-1] = post
            else:
                path.append(post)
        if reverse:
            path.reverse()
        edits[name, role][index] = [_panel(m.row(i), path)] if len(path) > 1 else []
        report["corners_realigned"] += 1
    _install(m.plots, edits)


def _merge(intervals):
    start, stop = None, None
    for a, b in sorted(intervals):
        if b <= a:
            continue
        if start is None:
            start, stop = a, b
        elif a <= stop + 0.065:
            stop = max(stop, b)
        else:
            yield start, stop
            start, stop = a, b
    if start is not None:
        yield start, stop


def _trim(m, cuts, report):
    """Remove only nominated intervals. Keep original vertices and row order."""
    rows = defaultdict(dict)
    for i, intervals in cuts.items():
        rows[m.src[i]][m.offset[i]] = list(_merge(intervals))
    edits = defaultdict(dict)
    for owner, intervals in rows.items():
        name, role, k = m.owners[owner]
        old = m.plots[name][role][k]
        path = m.paths[owner]
        parts = []
        for n, (a, b) in enumerate(zip(path, path[1:])):
            d = pb.unit(b - a)
            t = 0.0
            length = abs(b - a)
            for x, y in [*intervals.get(n, []), (length, length)]:
                if x - t > 0.065:
                    p = a if t == 0.0 else a + d * t
                    q = b if x == length else a + d * x
                    if parts and abs(parts[-1][-1] - p) < 0.001:
                        parts[-1].append(q)
                    else:
                        parts.append([p, q])
                t = y
        edits[name, role][k] = [_panel(old, path) for path in parts]
        report["panels_edited"] += 1
    _install(m.plots, edits)


def _cut(m, report, affected):
    cuts = defaultdict(list)
    for i, wall in [
        *((i, m.place.blocks[k].buffer(-0.014, quad_segs=1)) for i, k in m.solid),
        *((i, m.place.decks.geometries[k].buffer(0.015, quad_segs=1)) for i, k in m.steps),
    ]:
        if m.gate[i]:
            continue
        for part in S.get_parts(wall.intersection(m.lines[i])):
            if part.length < 0.001:
                continue
            t = [pb.dot(pb.xy(v) - m.p[i], m.unit[i]) for v in part.coords]
            cuts[i].append((max(0.0, min(t)), min(m.length[i], max(t))))
    for i, j in m.stack:
        # Keep the gate, then the frontage. For duplicate back fences the
        # earlier run wins along its full length so colours do not alternate.
        if m.gate[i] or (not m.gate[j] and (_front(m.row(i)) or not _front(m.row(j)))):
            i, j = j, i
        if m.gate[i]:
            continue
        a, b = sorted(pb.dot(p - m.p[i], m.unit[i]) for p in (m.p[j], m.q[j]))
        cuts[i].append((max(a, 0.0), min(b, m.length[i])))
    # A skew panel crossing both leaves may have its nearest vertices
    # several metres away. Never leave a second section behind the opening.
    gates = {i for i in np.flatnonzero(m.gate) if _location(m, i) in affected}
    for j in sorted(gates):
        door = _box(m.mid[j], m.unit[j], m.length[j] / 2 - 0.012, -0.54, 0.54)
        for i in m.tree.query(door, predicate="intersects"):
            if not m.gate[i]:
                hinge = min(abs(p - q) for p in (m.p[i], m.q[i]) for q in (m.p[j], m.q[j]))
                if hinge < 0.025 and abs(pb.dot(m.unit[i], m.unit[j])) < 0.83:
                    continue
                inside = m.lines[i].intersection(door)
                if inside.length > 0.075:
                    t = [pb.dot(pb.xy(v) - m.p[i], m.unit[i]) for v in inside.coords]
                    cuts[i].append((max(0.0, min(t)), min(m.length[i], max(t))))
    _trim(m, cuts, report)


def _doors(plots):
    """Match the two door layouts in private_plots.lock_box and shkolnaya.lockup."""
    for name, plot in plots.items():
        rows = plot["fences"]
        plain = rows and isinstance(rows[0], list) and len(rows[0]) == 6
        for g in plot.get("garages", ()):
            if not isinstance(g, dict) or "rect" not in g:
                continue
            r = g["rect"]
            w, depth = r[2:4]
            u = pb.angle(r[4])
            c = pb.xy(r) + 1j * u * depth / 2
            kind, n = g["kind"], int(g["bays"])
            if plain and kind == "port":
                yield c - u * 0.29 * w, u, min(2.7, w * 0.42 - 0.4)
                yield c + u * (0.21 * w - 0.2), u, w * 0.58 - 1.4
                continue
            if plain and kind == "wicket":
                yield c + u * 0.14 * w, u, 0.46 * w
                yield c - u * 0.34 * w, u, 0.95
                continue
            if not plain and w > 7.5 and kind != "barrel":
                n = 2
            if not plain and w > 6 and kind == "pediment":
                yield c + u * 0.17 * w, u, min(2.95, w / n - 0.75)
                continue
            for i in range(n):
                width = min(3.1, w / n - 0.70) if plain else min(2.95, w / n - 0.75)
                yield c + u * w * ((i + 0.5) / n - 0.5), u, width


def _box(c, u, half, start, end):
    return S.Polygon(
        [pb.pt(c + u * complex(a, b)) for a, b in ((-half, start), (-half, end), (half, end), (half, start))]
    )


def _lane_blocks(m):
    """Confirm blockage across the centre of an actual door, not a side wall."""
    for c, u, width in _doors(m.plots):
        mouth = _box(c, u, width / 2 + 0.20, -0.04, 4.4)
        along = pb.seg(c, c + u * 4.4j)
        ids = sorted(m.tree.query(mouth, predicate="intersects").tolist())
        cuts, blocked = [], False
        for i in ids:
            if m.gate[i]:
                continue
            edge = m.lines[i]
            overlap = edge.intersection(mouth)
            if overlap.length < 0.08:
                continue
            if along.distance(edge) < min(0.72, width * 0.32):
                blocked = True
            s = [pb.dot(pb.xy(v) - m.p[i], m.unit[i]) for v in overlap.coords]
            cuts.append((i, max(0.0, min(s)), min(m.length[i], max(s))))
        if blocked:
            yield c, u, width, cuts


def _lane_gate(m, c, u, width, cuts, pending):
    """A second gate fits only if there is enough landing before the garage."""
    if width < 2.40 or not cuts:
        return None
    ids = {i for i, _, _ in cuts}
    i = max(cuts, key=lambda x: x[2] - x[1])[0]
    v = m.unit[i]
    if abs(pb.dot(u, v)) < 0.98:
        return None
    if pb.dot(v, u) < 0:
        v = -v
    # Adjacent spans of one continuous panel may share a post right in
    # front of a double garage. Fit the opening across that seam as a unit.
    points = [m.p[k] + m.unit[k] * t for k, a, b in cuts if m.src[k] == m.src[i] for t in (a, b)]
    ordered = sorted(points, key=lambda p: pb.dot(p - c, v))
    p, q = ordered[0], ordered[-1]
    if abs(q - p) > width + 0.53:
        return None
    x, v, span = (p + q) / 2, pb.unit(q - p), abs(q - p)
    if span < 2.70 or pb.cross(x - c, -u) < 2.90 or abs(pb.dot(x - c, u)) > 0.24:
        return None
    line = pb.seg(x - v * span / 2, x + v * span / 2)
    if any(line.distance(other) < 0.20 for other in pending):
        return None
    near = m.tree.query(line, predicate="dwithin", distance=3.5)
    if not _clear(m, i, line, v, x, near, ids, {}):
        return None
    row = m.row(i)
    name = m.owner(i)[0]
    if "gates" not in m.plots[name]:
        return None
    h, col, post = (row["h"], row["c"], row["post"]) if isinstance(row, dict) else row[1:4]
    gate = dict(
        x=round(float(x.real), 6),
        z=round(float(x.imag), 6),
        a=round(atan2(v.imag, v.real), 8),
        w=round(float(span), 6),
        h=max(1.50, h),
        c=col,
        post=post,
    )
    if isinstance(row, dict):
        gate["kind"] = "flat"
    elif len(row) == 6:
        gate["kind"] = "sheet"
    pending.append(line)
    return name, gate


def _garages(m, report):
    cuts, pending = defaultdict(list), []
    for c, u, width, spans in _lane_blocks(m):
        report["garage_approaches"] += 1
        for i, a, b in spans:
            cuts[i].append((a, b))
        replacement = _lane_gate(m, c, u, width, spans, pending)
        if replacement:
            report["garage_gates"] += 1
            name, gate = replacement
            m.plots[name]["gates"].append(gate)
    _trim(m, cuts, report)
    return bool(cuts)


def _coalesce(m, report):
    """Two centres closer than the width of one post share a single post."""
    for src in sorted(set(m.src[m.short])):
        area, role, index = m.owners[src]
        fence = m.plots[area][role]
        path = list(m.paths[src])
        for k in range(len(path) - 2, -1, -1):
            if abs(path[k + 1] - path[k]) >= 0.0499 or len(path) < 3:
                continue
            # Keep the outer point at a corner or wall. Inside the row,
            # split the centimetre discrepancy between adjacent sections.
            if k and k + 2 < len(path):
                path[k] = (path[k] + path[k + 1]) * 0.5
            del path[k if k + 2 == len(path) else k + 1]
            report["shared_posts"] += 1
        if path != list(m.paths[src]):
            fence[index] = _panel(fence[index], path)


# Verified crossings in the streets and in the baked road graph. Work within
# each observed strip (start, end, half-width). Some public axes continue
# behind private entrance gates in the graph, notably at Suvorova 8. Those
# entrances and any driveways ending at a courtyard keep their gates.
_CROSSINGS = (
    # Kirzavodskaya
    (3699.335 - 52.811j, 3703.995 - 46.357j, 2.95),
    # Oktyabrskaya
    (2977.895 + 42.87j, 2973.989 + 49.806j, 2.88),
    (2996.68 + 16.577j, 2990.982 + 22.135j, 2.94),
    # Kirova
    (2586.96 + 420.882j, 2594.458 + 423.554j, 3.54),
    (2561.499 + 411.81j, 2568.997 + 414.482j, 3.54),
    # Between Oktyabrskaya and Podlesnaya
    (2165.319 - 503.364j, 2160.333 - 497.16j, 2.9),
    (2264.215 - 631.889j, 2259.749 - 625.301j, 2.9),
    # Kooperativnaya and both sides of Proletarsky
    (2859.752 + 403.981j, 2866.018 + 408.889j, 2.83),
    (2792.039 + 350.968j, 2785.709 + 346.142j, 2.9),
    (2795.237 + 353.441j, 2801.503 + 358.349j, 2.62),
    # Through lane linking Kooperativnaya and Kolkhoznaya
    (2611.245 + 703.714j, 2604.409 + 699.638j, 2.47),
    (2681.146 + 745.398j, 2674.31 + 741.322j, 2.47),
    # Selkhoztekhnika
    (3553.24 + 451.255j, 3552.392 + 443.341j, 2.88),
    (3802.932 + 848.434j, 3795.712 + 845.084j, 2.62),
    # Shirokaya
    (2151.336 - 122.404j, 2143.776 - 119.912j, 2.55),
    # Kamala
    (178.804 + 3185.507j, 180.294 + 3177.687j, 2.79),
    # Yakovleva
    (272.13 + 4281.364j, 277.08 + 4275.13j, 2.88),
    # Kolkhoznaya
    (3557.013 + 81.181j, 3562.887 + 86.551j, 2.86),
)

_STRAYS = (
    # Isolated sections running down the middle of Sportivny Posyolok,
    # Kuznechnaya and the service lane at Yasnaya.
    (-862.86 - 451.691j, -878.513 - 427.279j, 3.64),
    (2451.516 - 297.159j, 2449.594 - 293.651j, 2.92),
    (-1366.501 + 613.534j, -1358.951 + 618.433j, 2.42),
)

# A longitudinal divider has to return to the same side of the road at both
# ends. Keep it along the verge and use the house itself where the wall meets
# that alignment. A positive offset is to the right (east, south coordinates).
_VERGES = (
    (2309.1991 + 829.2955j, 2333.6201 + 802.4384j, 3.39),  # Vysokovoltnaya
    (3216.3213 + 552.5068j, 3241.1948 + 577.8358j, -4.58),  # 2-ya Sovkhoznaya
    (-129.1389 + 4073.5202j, -110.0812 + 4029.9018j, 3.30),  # Yakovleva
)


def _verge(m, a, b, offset, report):
    axis = pb.unit(b - a)
    kerb = pb.seg(a + 1j * axis * offset, b + 1j * axis * offset)
    hits = sorted(m.tree.query(kerb, predicate="crosses").tolist())
    if len(hits) != 2 or any(m.gate[k] for k in hits):
        return
    i, j = hits
    ends = [pb.xy(m.lines[k].intersection(kerb).coords[0]) for k in (i, j)]
    face = pb.seg(*ends)
    walls = m.place.obstacles
    for wall in walls.query(face, predicate="intersects"):
        face = face.difference(walls.geometries[wall])
    area = m.owner(i)[0]
    for part in S.get_parts(face):
        if part.length < 0.1:
            continue
        p, q = map(pb.xy, part.coords)
        n = ceil(abs(q - p) / 2.7)
        path = [p + (q - p) * (k / n) for k in range(n + 1)]
        m.plots[area]["fences"].append(_panel(m.row(i), path))
        report["verge_returns"] += 1


def _threshold_gates(m, edits, report):
    # A separate pair of garage leaves already closes the building. A
    # second gate on the concrete threshold would swing into that door.
    for centre, u, width in _doors(m.plots):
        sill = _box(centre, u, width * 0.5, 0.0, 0.85)
        for i in m.tree.query(sill, predicate="intersects"):
            if not m.gate[i] or abs(pb.dot(u, m.unit[i])) < 0.98:
                continue
            if m.lines[i].intersection(sill).length < width * 0.68:
                continue
            area, kind, idx = m.owner(i)
            edits[area, kind][idx] = []
            report["garage_duplicates"] += 1


def _carriageways(m, report):
    cuts, edits = defaultdict(list), defaultdict(dict)
    for a, b, w in (*_CROSSINGS, *_STRAYS, *_VERGES):
        u = pb.unit(b - a)
        road = _box((a + b) * 0.5, u, abs(b - a) * 0.5, -abs(w), abs(w))
        interior = road.buffer(-0.002)
        axis = pb.seg(a, b)
        conflict = False
        for i in sorted(m.tree.query(road, predicate="intersects").tolist()):
            if m.lines[i].intersection(interior).length < 0.002:
                continue
            inside = m.lines[i].intersection(road)
            if m.gate[i]:
                # A latch only comes out if the leaf itself obstructs the
                # travel lane. A post brushing the shoulder stays in place.
                if axis.distance(m.lines[i]) < 1.10:
                    area, kind, idx = m.owner(i)
                    edits[area, kind][idx] = []
                    report["street_gates_removed"] += 1
                continue
            if (
                (a, b, w) in _CROSSINGS
                and abs(pb.dot(m.unit[i], u)) > 0.88
                and axis.distance(m.lines[i]) > 1.92
            ):
                continue
            t = [pb.dot(pb.xy(v) - m.p[i], m.unit[i]) for v in inside.coords]
            lo = max(0.0, min(t))
            hi = min(m.length[i], max(t))
            cuts[i].append((lo if lo > 0.11 else 0.0, hi if hi < m.length[i] - 0.11 else m.length[i]))
            conflict = True
        if conflict and (a, b, w) in _VERGES:
            _verge(m, a, b, w, report)
    # The paved access along Stroitelnaya passes between a kerb fence
    # and the entrance steps. Keep the kerb, remove its two cross pieces.
    u = pb.unit(1.309 - 1.513j)
    for c in (2368.658 + 134.759j, 2346.422 + 160.474j):
        strip = _box(c, u, 0.15, -5.24, 1.66)
        for i in m.tree.query(strip, predicate="intersects"):
            if m.gate[i] or abs(pb.dot(u, m.unit[i])) > 0.10:
                continue
            hit = m.lines[i].intersection(strip)
            if hit.length < 0.02:
                continue
            t = [pb.dot(pb.xy(v) - m.p[i], m.unit[i]) for v in hit.coords]
            cuts[i].append((max(0.0, min(t)), min(m.length[i], max(t))))
    _threshold_gates(m, edits, report)
    _install(m.plots, edits)
    _trim(m, cuts, report)
    if cuts:
        report["street_spans_cut"] += len(cuts)
    return bool(cuts or edits)


def correct(world, city, shapes):
    """Change only the fence and gate lists. Return a JSON-safe audit."""
    if __package__:
        from .plot_entrances import access
    else:
        from plot_entrances import access

    plots = dict(pb.groups(world, city))
    place = _Place(shapes, landings(world, city))
    m = _Survey(plots, place)
    before, changes = m.counts(), Counter()
    if len(m.short):
        _coalesce(m, changes)
        m = _Survey(plots, place)
    if m.solid or m.cross or m.stack or m.rim or m.steps:
        affected = _apertures(m)
        _entrances(m, changes, affected)
        m = _Survey(plots, place)
        if m.cross:
            _unfold(m, changes)
            m = _Survey(plots, place)
        if _hinges(m, affected, changes):
            m = _Survey(plots, place)
        if m.solid or m.steps or m.stack or affected:
            _cut(m, changes, affected)
            m = _Survey(plots, place)
    if _garages(m, changes):
        m = _Survey(plots, place)
    if _carriageways(m, changes):
        m = _Survey(plots, place)
    if access(m, changes):
        m = _Survey(plots, place)
    return dict(before=before, after=m.counts(), **changes)
