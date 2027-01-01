"""Set original private entrances back from porches and garage doors."""

from collections import defaultdict
from math import atan2, ceil

import numpy as np
import shapely as S

if __package__:
    from . import plot_boundaries as pb, plot_conflicts as pc
else:
    import plot_boundaries as pb
    import plot_conflicts as pc


def _side(m, i, s):
    """Stop at a junction, a turn, a different yard or the end of one panel."""
    u = m.unit[i] * s
    edge = m.mid[i] + u * m.length[i] * 0.5
    near = m.tree.query(S.Point(pb.pt(edge)), predicate="dwithin", distance=0.028)
    if len(near) != 2:
        return None
    j = next(j for j in near if j != i)
    if pc._straight(m, i, j) is None:
        return None
    p, q = sorted((m.p[j], m.q[j]), key=lambda a: pb.dot(a - edge, u))
    if abs(p - edge) > 0.028 or abs(pb.cross(q - edge, u)) > 0.035:
        return None
    return j, p, pb.unit(q - p)


def _shift(m, i, bays):
    """Slide to the nearest clear position, keeping the width if possible."""
    c, u, r = m.mid[i], m.unit[i], m.length[i] * 0.5
    sides = {s: _side(m, i, s) for s in (-1, 1)}
    for w in (r * 2, 3.05, 2.7, 1.35):
        if w > 2 * r + 0.0001:
            continue
        h = w * 0.5
        d = 2.40 if w > 1.65 else 0.90
        for k in range(ceil((r + h) / 0.08)):
            for s in (-1, 1):
                a, b = k * 0.08 - h, k * 0.08 + h
                if 0.001 < min(abs(r + a), abs(r - b)) < 0.17:
                    continue
                p, q = c + s * u * a, c + s * u * b
                j, cut = None, None
                if b > r + 0.001:
                    if not sides[s]:
                        continue
                    j, start, v = sides[s]
                    take = pb.dot(q - start, v)
                    if take < 0.04 or take > m.length[j] - 0.15:
                        continue
                    q = start + v * take
                    cut = (0.0, take) if m.p[j] == start else (m.length[j] - take, m.length[j])
                x, v = (p + q) * 0.5, pb.unit(q - p) * s
                segment = pb.seg(p, q)
                room = pc._box(x, v, w * 0.43, -d, d)
                if m.place.obstacles.query(room, predicate="intersects").size:
                    continue
                if m.place.obstacles.query(segment, predicate="dwithin", distance=0.14).size:
                    continue
                if bays.query(segment, predicate="intersects").size:
                    continue
                if any(t not in (i, j) for t in m.tree.query(room, predicate="intersects")):
                    continue
                ids = m.place.trees.query(room, predicate="dwithin", distance=1.0)
                tree = m.place.trees.geometries[ids]
                if (S.distance(room, tree) < m.place.radius[ids] + 0.05).any():
                    continue
                if (S.distance(segment, tree) < m.place.radius[ids] + 0.12).any():
                    continue
                gate = dict(
                    m.row(i),
                    x=round(float(x.real), 6),
                    z=round(float(x.imag), 6),
                    a=round(atan2(v.imag, v.real), 8),
                    w=round(float(w), 6),
                )
                fills = [(c - s * u * r, p)]
                if b < r - 0.06:
                    fills.append((q, c + s * u * r))
                return gate, j, cut, fills
    return None


def _filler(m, i, p, q):
    name = m.owner(i)[0]
    rows = m.plots[name]["fences"]
    k = m.row(i)
    if abs(q - p) < 0.08 or not rows:
        return
    if isinstance(rows[0], dict):
        sample = dict(kind="sheet", h=k["h"], c=k["c"], post=k["post"], gap=2.5)
    else:
        sample = ["sheet", k["h"], k["c"], k["post"]] + ([1, []] if len(rows[0]) == 6 else [[]])
    rows.append(pc._panel(sample, [p, q]))


def _returns(m, doors, bays, rows, report):
    """Use the garage door itself where a yard gate opens almost against it.

    Cover all bays on the same facade. Keep the two outside posts, remove
    short transverse stubs inside the apron, and return the side fences to
    the masonry. Do not invent a fence opposite an open side road.
    """
    drop = set()
    for c, u, w in doors:
        if w < 2.4:
            continue
        for i in m.tree.query(pc._box(c, u, w * 0.5, 0.0, 2.35), predicate="intersects"):
            if not m.gate[i] or abs(pb.dot(m.unit[i], u)) < 0.98:
                continue
            name, role, index = m.owner(i)
            if name == "joins" or index in rows[name, role]:
                continue
            z = (m.mid[i] - c) / u
            if abs(z.real) > (w + m.length[i]) * 0.5 - 1.9 or z.imag < 0.84 or z.imag > 2.35:
                continue
            wall = m.place.walls.geometries[m.place.walls.nearest(S.Point(pb.pt(c)))]
            if wall.distance(S.Point(pb.pt(c))) > 0.035:
                continue
            contour = [pb.dot(pb.xy(p) - c, u) for p in wall.exterior.coords]
            side = {-1: -min(contour), 1: max(contour)}
            group = [
                (pb.dot(v - c, u), width)
                for v, axis, width in doors
                if abs(v - c) < 16
                and abs(u - axis) < 0.01
                and abs(pb.cross(u, v - c)) < 0.06
                and wall.distance(S.Point(pb.pt(v))) < 0.035
            ]
            span = {s: max(s * x + 0.5 * width for x, width in group) for s in (-1, 1)}
            if any(side[s] - span[s] < 0.30 for s in span):
                continue
            near = m.tree.query(
                pc._box(c, u, max(side.values()) + 1.25, z.imag - 0.23, z.imag + 0.23), predicate="intersects"
            )
            outside = defaultdict(list)
            stubs = set()
            for j in sorted(near):
                if m.gate[j] or m.owner(j)[0] != name or abs(pb.dot(m.unit[j], u)) < 0.98:
                    continue
                ends = [(p - c) / u for p in (m.p[j], m.q[j])]
                if max(abs(x.imag - z.imag) for x in ends) > 0.32:
                    continue
                if (
                    m.length[j] < 1.25
                    and len(m.paths[m.src[j]]) == 2
                    and all(-span[-1] - 0.1 < x.real < span[1] + 0.1 for x in ends)
                ):
                    stubs.add(j)
                    continue
                for s in (-1, 1):
                    a = min((m.p[j], m.q[j]), key=lambda p: s * pb.dot(p - c, u))
                    x = s * pb.dot(a - c, u)
                    if span[s] + 0.13 <= x < span[s] + 1.25:
                        outside[s].append((x, j, a))
                    elif (
                        span[s] - 1.0 < x < span[s] + 0.13
                        and m.length[j] < 1.25
                        and len(m.paths[m.src[j]]) == 2
                    ):
                        stubs.add(j)
            additions = []
            for s, posts in outside.items():
                x, j, p = min(posts)
                target = min(side[s] - 0.18, max(span[s] + 0.30, x))
                q = c + u * complex(s * target, 0.018)
                rail = pb.seg(p, q)
                if any(
                    bays.geometries[k].buffer(-0.07).intersects(rail)
                    for k in bays.query(rail, predicate="intersects")
                ):
                    continue
                if m.place.obstacles.query(rail, predicate="intersects").size:
                    continue
                if any(
                    k not in stubs and k not in (i, j) and m.lines[k].distance(S.Point(pb.pt(p))) > 0.035
                    for k in m.tree.query(rail, predicate="dwithin", distance=0.09)
                ):
                    continue
                additions.append(pc._panel(m.row(j), [p, q]))
            if not additions:
                continue
            rows[name, role][index] = []
            drop.update(id(m.row(j)) for j in stubs)
            m.plots[name]["fences"].extend(additions)
            report["garage_returns"] += len(additions)
            report["garage_stubs"] += len(stubs)
            report["garage_setbacks"] += 1
    return drop


def access(m, report):
    """Make the smallest local adjustment to an otherwise clear entrance.

    Run after the overlap and road repairs. New links and new gates are
    generated afterwards, so their access tests see the final frontage.
    """
    doors = list(pc._doors(m.plots))
    bays = S.STRtree([pc._box(c, u, w * 0.5 + 0.2, -0.04, 4.4) for c, u, w in doors])
    rows = defaultdict(dict)
    cuts = defaultdict(list)
    for i in np.flatnonzero(m.gate):
        a, b, k = m.owner(i)
        if a == "joins":
            continue
        c, u, w = m.mid[i], m.unit[i], m.length[i]
        if w <= 1.65:
            continue
        apron = pc._box(c, u, w * 0.43, -2.35, 2.35)
        if not m.place.decks.query(apron, predicate="intersects").size:
            continue
        solution = _shift(m, i, bays)
        if solution is None:
            continue
        gate, j, t, fills = solution
        if j in cuts:
            continue
        rows[a, b][k] = [gate]
        if j is not None:
            cuts[j].append(t)
        for p, q in fills:
            _filler(m, i, p, q)
        report["wickets" if gate["w"] < 2.0 else "stairs_moved"] += 1
    drop = _returns(m, doors, bays, rows, report)
    pc._trim(m, cuts, report)
    if drop:
        for plot in m.plots.values():
            plot["fences"][:] = [f for f in plot["fences"] if id(f) not in drop]
    pc._install(m.plots, rows)
    return any(rows.values())


def _front_corner(m):
    """Keep the original gatepost and taper the fence back from the kerb."""
    fences = dict(pb.groups(m.world, m.city))["plots27"]["fences"]
    key = (3873.54, 1831.53, 3845.77, 1825.35)
    target = next((k for k, row in enumerate(fences) if tuple(row[-1][:2] + row[-1][-2:]) == key), None)
    if target is None:
        raise ValueError("Check the plots27 street frontage against its survey")
    row = fences[target]
    line = pc._path(row)
    u = pb.unit(line[-1] - line[0])
    shift = 1.03j * u / abs(line[-1] - line[0])
    fixed = [p + shift * pb.dot(line[-1] - p, u) for p in line]
    fences[target] = pc._panel(row, fixed)
    panel = pb.as_shape(pc._path(fences[target]))
    end = S.Point(3865.7146, 1825.6991)
    return pb.xy(panel.interpolate(panel.project(end)).coords[0])


def finish(data, links, m):
    """Continue party walls to existing street gates after removing a second frontage.

    Outside coordinates are surveyed gateposts and wall corners. Use
    the inside endpoints and materials chosen by the generator.
    """

    def extend(key, outer, *returns):
        if key not in links:
            return
        left, _ = links[key]
        anchor = pb.xy(left[5][:2])
        for p, q in ((anchor, outer), *returns):
            points = [round(v, 5) for v in (*pb.pt(p), *pb.pt(q))]
            data["fences"].append([*left[:4], int(abs(q - p) > 2.35), points])

    # The wicket on Stadionny is half a metre closer to the street than
    # the main gate. Tie both to the stone fence and the corner of the house.
    axis = pb.angle(1.0075)
    gate = -986.75 + 62.98j
    wicket = -988.93 + 60.46j
    turn = -989.58 + 59.80j
    corner = -987.703308 + 59.191406j
    wall = corner + axis * pb.dot(turn - corner, axis)
    extend(
        ("stadionny", 0),
        gate + axis * 2.2,
        (gate - axis * 2.2, wicket + axis * 0.6),
        (wicket - axis * 0.6, turn),
        (turn, wall),
    )

    # One divider meets the middle of a panel, the other picks up the
    # adjacent lot's existing corner.
    if ("plots27", 3) in links:
        foot = _front_corner(m)
        extend(("plots27", 3), foot, (3842.0892 + 1822.0815j, 3841.57 + 1824.42j))
        data["revisions"] = pb.splices(m.sources)[0]

    # The garage wall already closes the other end.
    extend(("plots13", 51), -440.30 + 2538.06j)
