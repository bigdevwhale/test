"""Audit enclosed residential ground and fit missing entrances to existing frontages.

Every new gate replaces just the same length of a straight run. Its two sides
and both approaches stay free of buildings, other panels, cars and tree trunks.
Hand-built streets with their own gate systems retain those entrances.
"""
from collections import defaultdict
from math import atan2

import numpy as np
import shapely as S
from shapely import Point, STRtree

if __package__:
    from . import plot_boundaries as pb, plot_conflicts as pc, plot_yards as py
else:
    import plot_boundaries as pb, plot_conflicts as pc, plot_yards as py

pt, xy, seg, dot, unit = pb.pt, pb.xy, pb.seg, pb.dot, pb.unit


def yards(m, n, barriers, distance=.135):
    """Match closed rooms to actual dwellings by the apron around each house.

    The frontage of a house can itself form part of a fence. Testing the
    centre point against a ring would miss most of the older terraces.
    """
    volumes = S.buffer(np.concatenate((m.blocks.geometries, barriers)), distance, quad_segs=2)
    merged = S.disjoint_subset_union_all(volumes)
    rings, parent = S.get_rings(S.get_parts(merged), return_index=True)
    rooms = S.polygons(rings[np.flatnonzero(parent[1:] == parent[:-1]) + 1])
    rooms = rooms[(S.area(rooms) > 16.) & (S.area(rooms) < 8000.)]
    homes = n.homes.geometries
    probes = S.difference(S.buffer(homes, 2.4, join_style="mitre"), S.buffer(homes, .4, join_style="mitre"))
    i, j = STRtree(rooms).query(probes, predicate="intersects")
    area = S.area(S.intersection(probes[i], rooms[j]))
    return rooms, {int(k): int(r) for a, k, r in sorted(zip(area, i, j)) if a > 15.}


def wires(m, data):
    for name, plot in [*pb.groups(m.world, m.city), ("new", data)]:
        for index, row in enumerate(plot["fences"]):
            line = pc._path(row)
            if len(line) < 2:
                continue
            if pb.key(line[0], line[-1]) in (pb.EDGE, pb.FRONT):
                continue
            yield name, index, line


# Four original gates already enclose the front garden when its side returns
# are in place. Keep their street frontage and remove the redundant cross
# fence inserted between the same two walls. Match both gates by position,
# since other edits can shift the row numbers.
# Values are the outer and inner centres, followed by the two ends of the
# inner line. If the lot is re-surveyed leave it intact for another review.
COMMON_FRONTS = {
    ("stadionnaya", 5): (-981.24 + 252.72j, -977.8638 + 254.6377j, -980.1442 + 257.8955j, -976.6395 + 252.8886j),
    ("stadionny", 0): (-986.75 + 62.98j, -984.27196 + 59.54947j, -982.255 + 62.7432j, -985.412 + 57.7443j),
    ("plots27", 3): (3844.11 + 1824.98j, 3844.51432 + 1821.00906j, 3865.7146 + 1825.6991j, 3842.4297 + 1820.5479j),
    ("plots13", 51): (-428.57 + 2552.82j, -432.79066 + 2555.4482j, -444.032 + 2540.9545j, -431.4822 + 2557.1352j),
}


def frontages(m, data):
    """Keep the original street gates at the four surveyed returns."""
    plots = dict(pb.groups(m.world, m.city))
    spans = {tuple(r[-1]): i for i, r in enumerate(data["fences"]) if len(r[-1]) == 4}

    def span(a, b):
        return spans.get(tuple(round(c, 4) for c in (*pt(a), *pt(b))))

    links, cut, gates = {}, set(), set()
    for key, (outside, inside, left, right) in COMMON_FRONTS.items():
        name, _ = key
        old = [g for g in plots.get(name, {}).get("gates", [])
               if abs(complex(g["x"], g["z"]) - outside) < .003]
        new = [i for i, g in enumerate(data["gates"]) if abs(complex(g["x"], g["z"]) - inside) < .003]
        if len(old) != 1 or len(new) != 1:
            continue
        row = data["gates"][new[0]]
        u = pb.angle(row["a"])
        if dot(u, pb.angle(old[0]["a"])) > -.999 or abs(row["w"] - 3.43) > .001:
            continue
        a, b = pb.leaves(row)
        pair = span(left, a), span(b, right)
        if None not in pair:
            links[key] = tuple(data["fences"][i] for i in pair)
            cut.update(pair)
            gates.update(new)
    data["fences"] = [row for i, row in enumerate(data["fences"]) if i not in cut]
    data["gates"] = [row for i, row in enumerate(data["gates"]) if i not in gates]
    return links


def entrance(a, b, clear):
    length = abs(b - a)
    if length < 1.66:
        return
    u = unit(b - a)
    for width in (3.4, 1.22):
        if width + .43 > length:
            continue
        off = min(.73, (length - width) * .5)
        for t in (length * .5, off + width * .5, length - off - width * .5):
            c = a + t * u
            p, q = c - width * u * .5, c + width * u * .5
            if clear(p, q):
                return p, q


def partition(line, pos, p, q, row):
    first = pc._panel(row, [*line[:pos + 1], p])
    last = pc._panel(row, [q, *line[pos + 1:]])
    c = (p + q) * .5
    u = unit(q - p)
    f = next(pb.runs("gate", {"fences": [row]}))
    gate = dict(x=round(c.real, 5), z=round(c.imag, 5), a=round(atan2(u.imag, u.real), 8),
                w=round(abs(q - p), 5), h=min(1.95, max(1.35, f.h)),
                c=f.colour, post=f.post.split("/")[0], kind="sheet")
    return first, last, gate


class Entrances:
    def __init__(self, field, data):
        self.f = field
        self.n, self.m = field.n, field.m
        self.data = data
        self.plots = dict(pb.groups(self.m.world, self.m.city), new=data)
        self.rows = list(wires(self.m, data))
        self.rails = STRtree([pb.as_shape(line) for _, _, line in self.rows])
        self.gates = [*self.m.gates.geometries, *(seg(*pb.leaves(g)) for g in data["gates"])]
        self.gates.append(pb.stair_gate(self.m.world))
        self.gate_points = STRtree(S.centroid(self.gates))
        self.gate_lines = STRtree(self.gates)
        self.others = STRtree(field.other)
        all_rails = [*self.m.ways, *field.other, *field.r.neighbours().geometries]
        self.rooms, self.sites = yards(self.m, self.n, all_rails)
        self.handled = set()
        self.pending = defaultdict(dict)

    def options(self, i, room):
        pos = xy(self.n.home_info[i][1])
        tangent, street = self.f.street(i, pos)
        forward = unit(street - pos)
        if abs(street - pos) > 31.:
            return []
        choice = []
        for j in self.rails.query(room, predicate="dwithin", distance=.28):
            if j in self.handled:
                continue
            name, index, line = self.rows[j]
            if name != "new" and not self.plots[name].get("gates"):
                continue
            for k, (a, b) in enumerate(zip(line, line[1:])):
                middle = .5 * (a + b)
                if abs(a - b) < 1.66 or abs(middle - pos) > 24.:
                    continue
                axis = unit(b - a)
                along = dot(middle - pos, forward)
                if abs(dot(axis, tangent)) < .88 or along < 2.7:
                    continue
                setback = dot(street - middle, forward)
                if setback < 2.48 or setback > 13.:
                    continue
                miss = abs(dot(middle - pos, tangent))
                if miss > 16. or Point(pt(middle)).distance(room) > .27:
                    continue
                cost = abs(setback - 5.85) + .21 * miss - min(abs(a - b), 4.) + abs(dot(axis, forward))
                choice.append((cost, j, k))
        return sorted(choice)

    def available(self, p, q, j, room):
        c = .5 * (p + q)
        u = unit(q - p)
        approach = py.landing(p, q)
        # A long run parallel to a road can sit just within the shoulder.
        # Keep a car door and its end posts off the traffic surface.
        if pb.hit(seg(p, q), self.n.path):
            return False
        if Point(pt(c)).distance(room) > .24 or py.obstructed(self.m, p, q, approach):
            return False
        for tree in (self.others, self.gate_lines):
            if pb.hit(approach, tree):
                return False
        width = seg(p + u * .035, q - u * .035).buffer(.19, cap_style="flat")
        if any(other != j for other in self.rails.query(width, predicate="intersects")):
            return False
        if any(other != j for other in self.rails.query(approach, predicate="intersects")):
            return False
        return not len(self.gate_lines.query(width, predicate='dwithin', distance=.02))

    def apply(self):
        served = set()
        homes = self.n.home_info
        for i, rid in sorted(self.sites.items()):
            if rid in served or homes[i][0].get("name"):
                continue
            room = self.rooms[rid]
            if len(self.gate_points.query(room, predicate="dwithin", distance=.32)):
                served.add(rid)
                continue
            for _, j, k in self.options(i, room):
                name, index, line = self.rows[j]
                match = entrance(line[k], line[k + 1], lambda p, q: self.available(p, q, j, room))
                if not match:
                    continue
                first, last, gate = partition(line, k, *match, self.plots[name]["fences"][index])
                self.pending[name][index] = [first, last]
                self.data["gates"].append(gate)
                self.handled.add(j)
                served.add(rid)
                break
        for name, changes in self.pending.items():
            items = self.plots[name]["fences"]
            items[:] = [out for k, row in enumerate(items) for out in changes.get(k, [row])]
        if self.handled:
            self.data["revisions"] = pb.splices(self.m.sources)[0]
        print("Closed lots", len(self.sites), "shared", len(self.sites) - len(set(self.sites.values())),
              "additional gates", len(self.handled), "in new panels", len(self.pending["new"]))
