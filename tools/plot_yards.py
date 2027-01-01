"""Close residual yards against visible walls, existing fence lines and neighbouring lots.

All geometry lives in metres. Only commit whole perimeters with a closed patch
of free ground alongside the house. Never extend a divider through a garage,
an access route or another house to reach the nominal corner.
"""
from collections import Counter
from itertools import product
from math import atan2

import numpy as np
import shapely as S
from shapely import Point, Polygon, STRtree

if __package__:
    from . import plot_boundaries as pb
else:
    import plot_boundaries as pb

pt, xy, seg, dot, unit = pb.pt, pb.xy, pb.seg, pb.dot, pb.unit
FRONT, RIGHT, BACK, LEFT = range(4)


def landing(a, b, depth=2.39):
    centre = (a + b) * .5
    normal = unit(b - a) * depth * 1j
    return seg(centre - normal, centre + normal).buffer(abs(b - a) * .435, cap_style="flat")


def obstructed(m, p, q, area):
    if pb.hit(area, m.solid) or pb.hit(area, m.parking):
        return True
    # A wicket can open onto a porch. A car needs a level space beyond the gate.
    steps = area if abs(q - p) > 1.65 else landing(p, q, .89)
    if pb.hit(steps, m.landings):
        return True
    trees = m.stems.query(area, predicate="dwithin", distance=.93)
    if not len(trees):
        return False
    points = m.stems.geometries[trees]
    return (any(S.distance(area, points) < m.radius[trees] + .02)
            or any(S.distance(seg(p, q), points) < m.radius[trees] + .105))


def extras(m):
    """Retain the rails of the older individually built streets as well."""
    rails = m.rails
    u, v = S.get_point(rails, 0), S.get_point(rails, 1)
    i, j = m.segments.query(rails, predicate="dwithin", distance=.009)
    mask = (S.distance(u[i], m.segments.geometries[j]) < .009) & (S.distance(v[i], m.segments.geometries[j]) < .009)
    keep = S.length(rails) > .21
    keep[i[mask]] = False
    return rails[keep]


def border(inner, blocks, distance=.135, keep=None):
    """Parts of an accessible apron that the surrounding walls isolate from the street."""
    nearby = S.union_all(S.buffer(blocks, distance, quad_segs=2))
    rings, parent = S.get_rings(S.get_parts(nearby), return_index=True)
    ids = np.flatnonzero(parent[1:] == parent[:-1]) + 1
    if not len(ids):
        return 0.
    rooms = S.polygons(rings[ids])
    rooms = rooms[S.area(rooms) > 8.]
    if not len(rooms):
        return 0.
    areas = S.area(S.intersection(inner, rooms))
    if keep is not None:
        keep.extend(rooms[areas > 5.])
    return float(areas.sum())


def footprint(p, coords):
    return tuple(complex(x, z) - p for x, z in coords)


def pick(items, cap):
    # A long frontage often consists of many short nearly collinear timbers.
    chosen = []
    for score, value in sorted(items):
        if all(abs(value - q[1]) > .24 for q in chosen):
            chosen.append((score, value))
        if len(chosen) == cap:
            break
    return chosen


class Field:
    def __init__(self, repair):
        self.r = repair
        self.n = n = repair.n
        self.m = m = repair.m
        self.other = extras(m)
        self.bars = STRtree([*m.ways, *self.other])
        self.base = len(repair.built)
        self.home = n.homes.geometries
        self.centres = S.centroid(self.home)
        self.aprons = S.difference(
            S.buffer(self.home, 2.4, join_style="mitre"),
            S.buffer(self.home, .38, join_style="mitre"))
        # Lanes shorter than one typical frontage are usually driveways.
        self.roads = STRtree([line for line, width, role in n.roads
                              if role == "street" or role == "lane" and line.length > 33.])
        self.nearest = self.roads.nearest(self.centres)
        self.drives = STRtree([line for line, width, role in n.roads if role == "drive"])
        self.driving = self.drives.nearest(self.centres)
        self.stats = Counter()
        self.retry = []

    def street(self, i, p):
        road = self.roads.geometries[self.nearest[i]]
        distance = road.distance(self.centres[i])
        if distance > 25.:
            route = self.drives.geometries[self.driving[i]]
            if route.distance(self.centres[i]) < distance:
                road = route
            if road.distance(self.centres[i]) > 29.:
                stroke = self.paved(i, p)
                if stroke:
                    return stroke
        sample = S.line_locate_point(road, self.centres[i])
        before, after = max(0., sample - 6.), min(road.length, sample + 6.)
        a, c, b = [xy(road.interpolate(w).coords[0]) for w in (before, sample, after)]
        u = unit(b - a)
        if dot(u * 1j, p - c) < 0:
            u = -u
        return u, c

    def paved(self, i, p):
        # A few older streets are painted directly on the terrain, without
        # vehicle paths. Require a continuous road-width stripe across the
        # whole house, not a gravel pad or an isolated garage approach.
        house, rect = self.n.home_info[i]
        direction = pb.angle(rect[4])
        scores = []
        for j in range(4):
            u = direction * (1j ** j)
            first = max(4., rect[3 - j % 2] * .5)
            samples = p + u * (np.arange(-10., 10.1, 2.) - 1j * np.arange(first, 31., 1.)[:, None])
            x, z = samples.real, samples.imag
            floor = self.n.floor
            if (x >= -1100).all() and (x < 1500).all() and (z >= -1250).all() and (z < 950).all():
                asphalt = floor.inner[(z + 1250).astype(int), (x + 1100).astype(int), 0]
            elif (x >= -3100).all() and (x < 5300).all() and (z >= -1850).all() and (z < 5150).all():
                asphalt = floor.outer[((z + 1850) * .5).astype(int), ((x + 3100) * .5).astype(int), 0]
            else:
                continue
            strength = (asphalt >= 154).mean(axis=1)
            for k in range(len(strength) - 2):
                score = strength[k:k + 3].mean()
                if score > .83:
                    scores.append((first + k - 8. * score, u, first + k + 1.))
        if scores:
            _, u, d = min(scores, key=lambda x: x[0])
            return u, p - u * 1j * d

    def nearby(self, centre):
        x, y = centre.real, centre.imag
        area = S.box(x - 34., y - 34., x + 34., y + 34.)
        panels = self.bars.geometries[self.bars.query(area)].tolist()
        unique = {}
        for cell in pb.cell_ids(area):
            for g in self.r.added.get(cell, ()):
                unique[id(g)] = g
        panels.extend(unique.values())
        buildings = self.m.blocks.geometries[self.m.blocks.query(area)]
        return panels, buildings

    def complete(self, done, independent=False):
        target = []
        for i, (h, rect) in enumerate(self.n.home_info):
            if i in done or h.get("name") or h.get("lv", 1) > 3 or max(rect[2:4]) > 25.:
                continue
            close = len(self.m.segments.query(self.home[i], predicate="dwithin", distance=9.))
            if independent == bool(close):
                continue
            if independent and h.get("survey", {}).get("boundary") == "none":
                continue
            target.append((-min(close, 15), i))
        for _, i in sorted(target):
            area = Site(self, i)
            result = area.finish()
            if result in ("miss", "blocked", "narrow", "street"):
                self.retry.append(i)
            self.stats[result] += 1
        print("Plots traced", len(target), self.stats, len(self.r.built) - self.base, "new lengths")

    def corners(self):
        # Walls on a cross street and the party wall of a neighbouring yard
        # can become useful anchors only after both frontages have been seen.
        counts = Counter()
        for i in self.retry:
            site = Site(self, i)
            counts[site.finish(revisit=True)] += 1
        print("Second approach", counts)

    def remaining(self):
        # The courtyard pass uses a broad tolerance. Check with the actual
        # footprint of the posts before finishing corners at ground level.
        done = self.r.enclosed(.135, self.other)
        counts = Counter()
        for i, (house, rect) in enumerate(self.n.home_info):
            if i in done or house.get("name") or house.get("lv", 1) > 3 or max(rect[2:4]) > 25.:
                continue
            if house.get("survey", {}).get("boundary") == "none":
                if not len(self.m.segments.query(self.home[i], predicate="dwithin", distance=9.)):
                    continue
            result = CornerSite(self, i).finish(True)
            if result not in ("built", "finished"):
                result = CornerSite(self, i).finish()
            counts[result] += 1
        print("Final returns", counts)


class Site:
    def __init__(self, field, i):
        self.f = field
        self.i = i
        self.r, self.m, self.n = field.r, field.m, field.n
        self.house, self.rect = self.n.home_info[i]
        self.origin = xy(self.rect)
        self.centre = field.centres[i]
        self.land = field.home[i]
        self.street, self.centreline = field.street(i, self.origin)
        self.distance = abs(self.origin - self.centreline)
        self.panels, self.walls = field.nearby(self.origin)
        self.barriers = [*self.walls, *self.panels]
        self.lines = []
        for line in self.panels:
            points = footprint(self.origin, line.coords)
            for a, b in zip(points, points[1:]):
                if abs(a - b) >= .055:
                    self.lines.append((a, b))
        self.others = [footprint(self.origin, field.home[k].exterior.coords)
                       for k in self.n.homes.query(self.centre, predicate="dwithin", distance=34.) if k != i]
        self.checks = {}
        self.links = {}
        self.snap = .04
        self.revisit = False

    def direction(self):
        # Prefer the surveyed street front over the orientation of a house
        # that sits at an angle to the road.
        u = self.street
        found = []
        for a, b in self.lines:
            vector = unit(b - a)
            if dot(vector, u) < 0:
                vector = -vector
            mid = .5 * (a + b)
            dist = dot(-mid, u * 1j)
            dx = abs(dot(mid, u))
            if dx > 21. or dist < 1. or dist > self.distance - 1.8 or dot(vector, u) < .903:
                continue
            score = abs(dist - self.distance + 5.6) + .22 * dx + 44. * (1. - dot(vector, u))
            score += max(0., 3.2 - abs(b - a))
            found.append((score, vector))
        return min(found, key=lambda x: x[0])[1] if found else u

    def options(self, side):
        axis = self.axes[side]
        normal = axis * -1j
        half = self.depths[side]
        reach = self.depths[(side + 1) % 4]
        front = side == FRONT
        back = side == BACK
        end = self.distance - 3.35 if front else half + (14.2 if back else 10.1)
        low = max(1.38, half - 3.2) if front else half + .58
        centre = self.distance - 5.91 if front else half + (9.1 if back else 4.68)
        # Shared dividers should lie between the two facing walls. Keep
        # both properties clear even where the houses are staggered.
        for points in self.others:
            x = [dot(p, axis) for p in points]
            if min(x) > reach + 1.7 or max(x) < -reach - 1.7:
                continue
            edge = min(dot(p, normal) for p in points)
            if edge > half - .24:
                end = min(end, edge - .48)
                centre = min(centre, (edge + half) * .5)
        if end < low - .2:
            return []
        centre = max(low, min(end, centre))
        options = [(2.25, centre)]
        for a, b in self.lines:
            la = dot(a, normal)
            lb = dot(b, normal)
            xa, xb = dot(a, axis), dot(b, axis)
            if min(xa, xb) > reach + 13. or max(xa, xb) < -reach - 13.:
                continue
            # The side at a corner or the shared divider of a neighbour.
            if abs(xa - xb) > abs(la - lb) * 4.:
                d = .5 * (la + lb)
                if d < low - .13 or d > end + .16:
                    continue
                gap = max(0., min(xa, xb) - reach, -reach - max(xa, xb))
                amount = max(.0, min(reach + 3., max(xa, xb)) - max(-reach - 3., min(xa, xb)))
                score = .194 * abs(d - centre) + .36 * gap - min(4., amount * .83)
                options.append((score, d))
            elif abs(xa - xb) < abs(la - lb) * .37:
                for d, t in ((la, xa), (lb, xb)):
                    if low <= d <= end:
                        score = .27 * abs(d - centre) + .23 * max(.0, abs(t) - reach - 6.)
                        options.append((score, d))
        for offset in (-1.6, 1.84, -3.2, 3.24, -4.87):
            if low <= centre + offset <= end:
                options.append((3. + .24 * abs(offset), centre + offset))
        options.append((4.3, low))
        if self.revisit:
            # At a corner the house wall itself may form the return.
            if front:
                options = [(s, v) for s, v in options if s < .86]
                for j, v in enumerate([half - .72, half - 2.67, half + .87, centre - 2., centre + .74, low]):
                    if low <= v <= end:
                        options.append((-.31 + j * .19, v))
            elif back:
                options.extend((.76, value) for value in (half + 1.83, half + 4.65, half + 7.61) if value <= end)
            else:
                options.extend((.84, value) for value in (half + 1.64, half + 3.46) if value <= end)
        return pick(options, 6 if front and self.revisit else 5 if front or back else 4)

    def obstacles(self, side, height):
        """Covered intervals and crossing points on the projected boundary."""
        u = self.axes[side]
        base = u * (-1j * height)
        result = []
        for a, b in self.lines:
            x, z = (a - base) / u, (b - base) / u
            if x.real > z.real:
                a, b, x, z = b, a, z, x
            if max(abs(x.imag), abs(z.imag)) < .83 and abs(x.imag - z.imag) <= .32 * (z.real - x.real):
                result.append((x.real, z.real, a, b))
            elif x.imag * z.imag <= 0. and abs(x.imag - z.imag) > 1e-8:
                t = x.real + (z.real - x.real) * x.imag / (x.imag - z.imag)
                result.append((t, t, base + t * u, base + t * u))
            else:
                for v, p in ((x, a), (z, b)):
                    if abs(v.imag) < .24:
                        result.append((v.real, v.real, p, p))
        beam = seg(self.origin + base - u * 36., self.origin + base + u * 36.)
        for part in S.get_parts(S.intersection(beam, self.walls)):
            if part.is_empty:
                continue
            points = footprint(self.origin, part.coords)
            a, b = points[0], points[-1]
            result.append((dot(a, u), dot(b, u), a, b))
        merged = []
        for t, w, a, b in sorted(result, key=lambda x: (x[0], x[1])):
            if not merged or t > merged[-1][1] + .045:
                merged.append([t, w, a, b])
            elif w > merged[-1][1]:
                merged[-1][1], merged[-1][3] = w, b
        return merged

    def valid(self, a, b):
        if (a, b) not in self.checks:
            self.checks[a, b] = self.check(a, b)
        return self.checks[a, b]

    def check(self, a, b):
        length = abs(b - a)
        u = unit(b - a)
        # Reject lines running just alongside an existing wall or sheet.
        for p, q in self.lines:
            k = (p - a) / u
            t = (q - a) / u
            if abs(k.imag - t.imag) > abs(k.real - t.real) * .28:
                continue
            if min(abs(k.imag), abs(t.imag)) > 2.45:
                continue
            overlap = min(length, max(k.real, t.real)) - max(.0, min(k.real, t.real))
            nearest = min(abs(k.imag), abs(t.imag))
            if overlap > 2.72 or overlap > .85 and nearest < 1.14 or overlap > .10 and nearest < .09:
                return "duplicate"
        return self.r.valid((a + self.origin, b + self.origin))

    def length(self, side, height, start, end):
        key = side, height, start, end
        if key not in self.links:
            self.links[key] = self.lengths(side, height, start, end)
        return self.links[key]

    def lengths(self, side, height, start, end):
        axis = self.axes[side]
        base = axis * (-1j * height)
        key = side, height
        if key not in self.scans:
            self.scans[key] = self.obstacles(side, height)
        intervals = self.scans[key]
        a = base + axis * start
        b = base + axis * end
        spans = []
        for lo, hi, p, q in intervals:
            if hi < start - self.snap or lo > end + self.snap:
                continue
            if lo > start + max(.055, self.snap) and abs(p - a) > .066:
                spans.append((a, p))
            if hi > end - max(.055, self.snap):
                start = end
                break
            a, start = q, hi
        if end > start + .055 and abs(b - a) > .066:
            spans.append((a, b))
        for p, q in spans:
            if self.valid(p, q):
                return None
        return tuple(spans)

    def style(self):
        terrain = self.house.get("survey", {})
        k = int(self.m.segments.nearest(self.centre))
        if self.m.ways[k].distance(self.centre) < 23.:
            return k
        colour = terrain.get("fence", self.m.lines[k].colour)
        kind = {"brick": "block", "rail": "bars", "picket": "picket", "board": "picket"}.get(
            terrain.get("boundary"), "sheet")
        i = len(self.m.lines)
        self.m.lines.append(pb.Fence("yard", kind, 1.5 if kind == "picket" else 1.7,
                                     colour, self.m.lines[k].post, 1, ()))
        return i

    def entrance(self, parts, sides):
        # Put a gate on a new street front with clear dry ground on
        # both sides. Retain the existing openings of hand-authored rows.
        choice = []
        side = [seg(self.origin + a, self.origin + b) for pairs in sides[1:] for a, b in pairs]
        for a, b in parts:
            u = unit(b - a)
            length = abs(b - a)
            if length < 1.52:
                continue
            for width in (min(3.43, length - .68), 1.15):
                if 1.16 < width < 2.67 or width < 1.15:
                    continue
                for x in (length * .5, width * .5 + .42, length - width * .5 - .42):
                    c = self.origin + a + u * x
                    if x - width * .5 < .15 or x + width * .5 > length - .15:
                        continue
                    p, q = c - width * u * .5, c + width * u * .5
                    corridor = landing(p, q)
                    if obstructed(self.m, p, q, corridor):
                        continue
                    if any(corridor.intersects(line) for line in (*self.panels, *side)):
                        continue
                    choice.append((width + .2 * x / length, (a, b), x, width))
        if not choice:
            return None
        return max(choice, key=lambda x: x[0])[1:]

    def install(self, sides, access):
        k = self.style()
        paint = self.m.lines[k]
        for j, parts in enumerate(sides):
            for a, b in parts:
                items = [(a, b, "yard front" if j == FRONT else "yard side")]
                if j == FRONT and access and access[0] == (a, b):
                    _, x, width = access
                    u = unit(b - a)
                    p = a + u * (x - width * .5)
                    q = p + u * width
                    c = self.origin + (p + q) * .5
                    self.r.leaves.append(dict(x=round(c.real, 5), z=round(c.imag, 5), a=round(atan2(u.imag, u.real), 8),
                                              w=round(width, 5), h=min(2., max(1.35, paint.h)),
                                              c=paint.colour, post=paint.post.split("/")[0], kind="sheet"))
                    apron = landing(p + self.origin, q + self.origin)
                    for key in pb.cell_ids(apron):
                        self.r.approaches.setdefault(key, []).append(apron)
                    items = [(a, p, "yard front"), (p, q, "gate"), (q, b, "yard front")]
                for p, q, what in items:
                    if abs(p - q) >= .055:
                        self.r.put(pb.Plan(0., -1, -1, k, what, (p + self.origin, q + self.origin)))

    def alternative(self):
        # Older hand-laid streets may have a gate with no road centreline in
        # the city table. A short unobstructed line to that gate is evidence
        # for the street side. No similar inference from a random back panel.
        options = []
        for j in self.m.gates.query(self.centre, predicate="dwithin", distance=17.):
            a, b = [xy(p) for p in self.m.gates.geometries[j].coords]
            u = unit(b - a)
            delta = .5 * (a + b) - self.origin
            off = abs(dot(delta, u))
            depth = abs(dot(delta, u * 1j))
            if depth < 3.82 or off > min(14., self.rect[2] * .61 + 5.3):
                continue
            if dot(u * -1j, delta) < 0:
                u = -u
            corridor = seg(self.origin, self.origin + delta * .98)
            if any(k != self.i for k in self.n.homes.query(corridor, predicate="intersects")):
                continue
            if any(line.intersects(corridor) for line in self.panels):
                continue
            options.append((depth + off * .51, u, depth))
        if options:
            _, u, depth = min(options, key=lambda x: x[0])
            self.street = u
            self.distance = depth + 5.75
            self.centreline = self.origin - u * 1j * self.distance
            return u
        # When a road bends, an adjacent long wall is a better datum than
        # the tangent at a point in the curve.
        axis = pb.angle(self.rect[4])
        direction = max([axis * 1j**j for j in range(4)], key=lambda u: dot(self.street, u))
        return direction if dot(direction, self.street) > .916 else self.street

    def finish(self, revisit=False):
        self.revisit = revisit
        u = self.alternative() if revisit else self.direction()
        if self.distance > 33. or self.distance < 5.2 or abs(self.street) < .99:
            return "street"
        # Pick an axis for all four sides. The opposite edge is allowed to be a
        # neighbour's fence even when a gate occupies only part of the frontage.
        self.axes = [u, 1j * u, -u, -1j * u]
        home = footprint(self.origin, self.land.exterior.coords)
        self.depths = [max(dot(p, t * -1j) for p in home) for t in self.axes]
        choices = [self.options(j) for j in range(4)]
        if any(not choice for choice in choices):
            return "narrow"
        inner = self.f.aprons[self.i]
        existing = border(inner, self.barriers)
        if existing > 19.:
            return "built"
        other_centres = [.5 * (corners[0] + corners[2]) for corners in self.others]
        proposals = sorted((sum(t[0] for t in combo), tuple(t[1] for t in combo)) for combo in product(*choices))
        self.scans = {}
        seen = set()
        tried = 0
        count = min(240 if revisit else 182, len(proposals))
        for index in range(count * 2):
            if index == count:
                self.snap = 1.64
                self.links.clear()
            _, edges = proposals[index % count]
            result = []
            for side, h in enumerate(edges):
                parts = self.length(side, h, -edges[side - 1], edges[(side + 1) % 4])
                if parts is None:
                    break
                result.append(parts)
            if len(result) != 4:
                continue
            if any(-edges[LEFT] < dot(mid, u) < edges[RIGHT]
                   and -edges[FRONT] < dot(mid, 1j * u) < edges[BACK] for mid in other_centres):
                continue
            candidate = tuple(span for side in result for span in side)
            if not candidate or candidate in seen:
                continue
            seen.add(candidate)
            # Every new tip must meet an existing object or another endpoint.
            points = Counter(p for pair in candidate for p in pair)
            dangling = [Point(pt(self.origin + p)) for p, n in points.items() if n < 2]
            if dangling and not all(S.dwithin(self.barriers, x, .082).any() for x in dangling):
                continue
            lines = [seg(self.origin + a, self.origin + b) for a, b in candidate]
            if any(g.crosses(h) for i, g in enumerate(lines) for h in lines[:i]):
                continue
            # Keep only spans alongside the room belonging to this house.
            # An oblique wall can cut a proposed rectangular corner into an
            # extra triangular pen with no connection to the yard.
            rooms = []
            if border(inner, [*self.barriers, *lines], keep=rooms) < max(24., existing + 11.):
                tried += 1
                if tried < 3:
                    continue
                break
            if len(lines) > 1:
                mids = S.line_interpolate_point(lines, .5, normalized=True)
                belongs = S.dwithin(mids[:, None], rooms, .18).any(axis=1)
                if not all(belongs):
                    required = {pair for pair, use in zip(candidate, belongs) if use}
                    if not required:
                        continue
                    result = [tuple(pair for pair in side if pair in required) for side in result]
                    lines = [g for g, use in zip(lines, belongs) if use]
                    if border(inner, [*self.barriers, *lines]) < max(24., existing + 11.):
                        continue
            front = result[FRONT]
            gate = None
            if front and sum(abs(b - a) for a, b in front) > 2.24:
                span = seg(self.origin - u * (edges[LEFT] + 1j * edges[FRONT]),
                           self.origin + u * (edges[RIGHT] - 1j * edges[FRONT]))
                if not len(self.m.gates.query(span, predicate="dwithin", distance=1.48)):
                    gate = self.entrance(front, result)
                    if not gate:
                        continue
            self.install(result, gate)
            return "finished"
        self.f.stats.update({"skip " + k: 1 for k in set(self.checks.values()) if k})
        return "miss" if tried else "blocked"


class CornerSite(Site):
    """Use a courtyard's original posts when an axis fitted to the street fails."""

    def check(self, a, b):
        value = super().check(a, b)
        if value != "surface":
            return value
        # The outer terrain uses 2 m texels. On an existing post or a
        # wall a footprint, a strip of paving or a flower bed may colour
        # even the unpaved side of the fence. Check the actual route and
        # residential structures before accepting any of these endpoints.
        p, q = self.origin + a, self.origin + b
        if abs(a - b) < 1.96:
            if any(not S.dwithin(Point(pt(x)), self.barriers, .094).any() for x in (p, q)):
                return value
        else:
            u = unit(q - p)
            for x, v in ((p, u), (q, -u)):
                if not self.n.floor.clear(x, x + v * 1.12) and not S.dwithin(Point(pt(x)), self.barriers, .14).any():
                    return value
            cut = min(1.13, abs(q - p) * .45)
            if not self.n.floor.clear(p + cut * u, q - cut * u):
                return value
        return self.r.valid((p, q), check_surface=False)

    def options(self, side):
        # Prefer actual posts along an oblique frontage when the corners
        # of the building turn more sharply than the adjacent street.
        options = super().options(side)
        u = self.axes[side]
        depth = self.depths[side]
        if side == FRONT:
            for a, b in self.lines:
                if abs(dot(unit(b - a), u)) < .88:
                    continue
                d = -dot((a + b) * .5, 1j * u)
                if d < max(1.42, depth - 3.1) or d > self.distance - 2.45:
                    continue
                if abs(dot((a + b) * .5, u)) > 16.:
                    continue
                options.append((-3.9 - abs(a - b) * .194, d))
        elif side in (LEFT, RIGHT):
            for a, b in self.lines:
                if abs(dot(unit(b - a), self.axes[0])) < .63:
                    continue
                for p in (a, b):
                    d = -dot(p, 1j * u)
                    if d < depth + .53 or d > depth + 11.:
                        continue
                    if abs(dot(p, self.axes[0] * 1j) + self.distance - 5.5) <= 4.:
                        options.append((-2.5 + .11 * (d - depth), d))
        return pick(options, 6)


# Endpoints identified on the street and overhead. Each join must
# still lead from a gatepost to a wall or fence and pass all of the
# normal tests when the street tables are regenerated.
GATE_RETURNS = (
    (414.5800, 3785.9500, 409.7000, 3785.9500),         # Uralskaya
    (486.244654, 3324.650804, 483.6467, 3323.9246),     # Sergeya Lazo
    (3016.5122, -325.719595, 3022.3800, -327.2700),     # Karla Marksa
    (454.133012, 2178.736607, 453.1500, 2183.9800),     # Khaliullina
    (-1078.048297, 1563.99888, -1082.2333, 1565.0404), # Stepnaya
    (-1135.215244, 285.549118, -1136.5978, 285.3069),   # Kamyshlinskiy
    (-1133.584756, 283.030882, -1134.5535, 281.5680),
    (-1201.906057, 388.1830, -1205.4800, 385.5034),
    (-1125.828304, 298.650934, -1123.6428, 300.0660),
    (1809.208841, 1631.937057, 1811.4000, 1632.4000),   # Devonskaya
    (-1092.392481, 1356.207356, -1094.4310, 1356.3251), # Stepnaya
)


def gate_returns(field):
    m, r = field.m, field.r
    gates = S.get_coordinates(m.gates.geometries)
    posts = STRtree(S.points(gates))
    rails = r.neighbours()
    for x, z, y, w in GATE_RETURNS:
        a, b = Point(x, z), Point(y, w)
        if not len(posts.query(a, predicate="dwithin", distance=.003)):
            continue
        if not any(len(tree.query(b, predicate="dwithin", distance=.035))
                   for tree in (rails, m.segments, m.blocks, m.rail_tree)):
            continue
        path = (complex(x, z), complex(y, w))
        if r.valid(path):
            continue
        k = int(m.segments.nearest(a))
        r.put(pb.Plan(0., -1, -1, k, "gate return", path))


def connect(field):
    """Meet a return built on the neighbouring lot, or finish a snapped end.

    New runs must still respect every approach and the pedestrian/traffic
    corridors. A sub-foot error at a post can sit on the very edge of a
    ground paint texel, as long as it does not touch an actual path.
    """
    r, n, m = field.r, field.n, field.m
    built = r.neighbours()
    added = S.distance(m.points, built.geometries[built.nearest(m.points)])
    r.gap = np.minimum(r.gap, added)
    new_gates = STRtree([seg(*pb.leaves(g)) for g in r.leaves])
    loose = r.free_points(.052)
    options = []
    for i in loose:
        k, a, direction = m.parts[i]
        p = m.points[i]
        candidates = set()
        for tree in (built, m.blocks, m.segments):
            for j in tree.query(p, predicate="dwithin", distance=4.8):
                if tree is m.segments and (j == k or m.lines[j].gate):
                    continue
                g = tree.geometries[j]
                q = pb.closest(p, g)
                candidates.add(q)
                if tree is not m.blocks:
                    candidates.add(xy(g.coords[0]))
                    candidates.add(xy(g.coords[-1]))
        axis = seg(a, a + direction * 7.8)
        for tree in (built, m.blocks):
            for j in tree.query(axis, predicate="intersects"):
                point = pb.closest(p, axis.intersection(tree.geometries[j]))
                candidates.add(point)
        for b in sorted(candidates, key=pt):
            length = abs(b - a)
            if length < .052 or length > 7.8:
                continue
            along = dot(direction, unit(b - a))
            # Stay on the same line or make a proper return at a post.
            # Do not cut diagonally across the corner of a neighbour.
            err = min(abs(along), abs(pb.cross(direction, unit(b - a))))
            if along < -.25 or err * length > max(.32, length * .149):
                continue
            if length > 1.7 and along < .89:
                continue
            if length > 2.45 and r.facing[i]:
                continue
            if length > 3.86 and r.aisle[i] < 9.:
                continue
            if length > .72 and not len(n.homes.query(p, predicate="dwithin", distance=21.5)):
                continue
            options.append((length + .65 * err + .31 * (1. - along), i, b))
    for _, i, b in sorted(options, key=lambda x: (x[0], x[1], pt(x[2]))):
        if r.gap[i] < .052:
            continue
        k, a, _ = m.parts[i]
        if r.valid((a, b), check_surface=abs(a - b) >= .31):
            continue
        # A T-junction must meet a panel or a post, never a gate leaf.
        at = Point(pt(b))
        if any(.083 < line.project(at) < line.length - .083
               for tree in (m.gates, new_gates)
               for line in tree.geometries[tree.query(at, predicate="dwithin", distance=.083)]):
            continue
        r.put(pb.Plan(0., i, -1, k, "meeting", (a, b)))
