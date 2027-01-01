"""Finish the private yards from their original street tables and in-game collision geometry.

First run tests/plot_boundaries.gd with -- --survey. The survey deliberately leaves
out these additions. Run this file once to generate the game data, or --check for
a byte-for-byte comparison. Units are metres in the city's east / south frame.
Requires NumPy, Pillow and Shapely >= 2.1, plus the street table dependencies.
"""

import argparse
import json
from collections import Counter, defaultdict
from dataclasses import dataclass
from math import cos, floor, sin
from pathlib import Path

import numpy as np
import shapely as S
from shapely import LineString, Point, Polygon, STRtree

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
INFO = ROOT / "build"


def read(path):
    return json.loads(Path(path).read_bytes())


def xy(p):
    return complex(p[0], p[1])


def angle(a):
    return complex(cos(a), sin(a))


def pt(p):
    return p.real, p.imag


def unit(u):
    return u / max(0.000001, abs(u))


def dot(a, b):
    return (a * b.conjugate()).real


def cross(a, b):
    return (a.conjugate() * b).imag


def seg(a, b):
    return LineString((pt(a), pt(b)))


def rect(r):
    a = angle(r[4])
    c = xy(r)
    return Polygon(
        [pt(c + a * complex(i * r[2], j * r[3]) * 0.5) for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]]
    )


def leaves(row):
    c = complex(row["x"], row["z"])
    d = angle(row["a"]) * (row["w"] * 0.5)
    return c - d, c + d


def key(a, b):
    return tuple(round(v, 2) for v in (a.real, a.imag, b.real, b.imag))


@dataclass(frozen=True)
class Fence:
    area: str
    kind: str
    h: float
    colour: str
    post: str
    front: int
    line: tuple
    gate: bool = False


def addresses(world, city):
    works = world["rows"]["agadullina"]["works"]
    for i, plot in enumerate(works["plots"]):
        yield f"plots{i}", plot, [0, "rows", "agadullina", "works", "plots", i]

    def rows(src, path):
        for name, value in src.items():
            if isinstance(value, dict):
                if "fences" in value:
                    yield name, value, [*path, name]
                yield from rows(value, [*path, name])

    yield from rows(world, [0])
    for i, plot in enumerate(world["market_lanes"]["rows"]):
        if "fences" in plot:
            yield f"market{i}", plot, [0, "market_lanes", "rows", i]
    y = city["yanitskogo"]
    yield "yanitskogo", y["plots"], [1, "yanitskogo", "plots"]
    for name in ("yasnaya", "kommunalnikov"):
        yield name, y[name]["plots"], [1, "yanitskogo", name, "plots"]


def groups(world, city):
    for name, plot, _ in addresses(world, city):
        yield name, plot


def setback(world, city):
    """The fence of the corner lot ran 10–20 cm inside Komsomolskaya.
    Preserve the wall on Sovetskaya and move the post shared by both runs.
    """
    plot = dict(groups(world, city))["sovetskaya"]
    rows = plot["fences"]
    corner = [943.45, -203.28]
    through = next(i for i, row in enumerate(rows) if row["p"][0] == corner and row["p"][-1] == [932.92, -223.72])
    short = next(i for i, row in enumerate(rows) if row["p"][0] == corner and row["p"][-1] == [922.12, -192.29])
    change = .88 * unit(xy(rows[short]["p"][1]) - xy(corner))
    points = [[round(k, 4) for k in pt(xy(p) + change)] for p in rows[through]["p"]]
    rows[through] = dict(rows[through], p=points)
    rows[short] = dict(rows[short], p=[points[0], *rows[short]["p"][1:]])


def stair_gate(world):
    """On Lesoparkovaya a custom steel gate sits on top of a flight of stairs."""
    r = world["lesoparkovaya"]["works"]["stair"]
    u = angle(r[4])
    middle = xy(r) - 1j * u * (r[3] * .5 - .20)
    end = u * (r[2] * .5 + .12)
    return seg(middle - end, middle + end)


def revise(world, city, shapes):
    """Keep edits in the plan so all street renderers see identical fence and collision lists."""
    if __package__:
        from .plot_conflicts import correct
    else:
        from plot_conflicts import correct

    tables = [(path, plot, role, plot.get(role, [])[:]) for _, plot, path in addresses(world, city)
              for role in ("fences", "gates")]
    print("Source repairs", correct(world, city, shapes))
    setback(world, city)
    revisions, removed = splices(tables)
    return revisions, removed, tables


def splices(tables):
    from difflib import SequenceMatcher
    revisions, removed = [], []
    for path, plot, role, before in tables:
        after = plot.get(role, [])
        if before == after:
            continue
        # The correction pass retains unaffected rows in the same order.
        # Save both sides of each splice. A changed input can then be rejected
        # before any houses or fences are built from the wrong table.
        diff = SequenceMatcher(None, list(map(id, before)), list(map(id, after)), autojunk=False)
        changes = []
        for tag, a, b, x, y in diff.get_opcodes():
            if tag == "equal":
                continue
            changes.append([a, before[a:b], after[x:y]])
            for f in runs("old", {"fences": [], role: before[a:b]}):
                removed.extend(seg(p, q) for p, q in zip(f.line, f.line[1:]))
        revisions.append([path, role, changes])
    return revisions, removed


def fixed_rails(raw, removed):
    # The survey contains the original barriers. Drop only the lengths
    # replaced by a correction. Unrelated railings and posts remain obstacles.
    rails = S.linestrings(np.asarray(raw).reshape(-1, 2, 2))
    if not removed:
        return rails
    old = STRtree(removed)
    rows, cols = old.query(rails, predicate="dwithin", distance=.008)
    ends = S.get_point(rails[rows], 0), S.get_point(rails[rows], -1)
    same = (S.distance(old.geometries[cols], ends[0]) < .008) & (S.distance(old.geometries[cols], ends[1]) < .008)
    keep = np.ones(len(rails), dtype=bool)
    keep[rows[same]] = False
    return rails[keep]


def runs(name, plot):
    for row in plot["fences"]:
        if isinstance(row, dict):
            coords = [xy(p) for p in row["p"]]
            style = row["kind"], row["h"], row["c"], row["post"], 1
        else:
            coords = [xy(p) for p in zip(row[-1][::2], row[-1][1::2])]
            style = (*row[:4], row[4] if len(row) > 5 else 0)
        coords = tuple(v for k, v in enumerate(coords) if k == 0 or abs(v - coords[k - 1]) > 0.024)
        if len(coords) > 1:
            yield Fence(name, *style, coords)
    for row in plot.get("gates", []):
        yield Fence(name, "sheet", row["h"], row["c"], row["post"], 1, leaves(row), True)


# At the junction on Khalikova the old divider ran along the road, 1.5 m from
# the road centre. Pull back the front, then tie the new return into the house.
EDGE = (2055.96, 1473.08, 2077.77, 1485.31)
FRONT = (2055.06, 1474.29, 2047.38, 1487.98)
CORNER = (2054.179327, 1475.859846)
EDITS = [[*EDGE, []], [*FRONT, list(CORNER)]]


def records(world, city):
    from dataclasses import replace

    found = set()
    lines = []
    for area, plot in groups(world, city):
        for f in runs(area, plot):
            k = key(f.line[0], f.line[-1])
            if k in (FRONT, EDGE):
                found.add(k)
                if k == EDGE:
                    continue
                f = replace(f, line=(xy(CORNER), *f.line[1:]))
            lines.append(f)
    if found != {FRONT, EDGE}:
        raise ValueError("Check Khalikova corner against the new survey")
    return lines


def ends(lines):
    for i, f in enumerate(lines):
        for a, b in [(f.line[0], f.line[1]), (f.line[-1], f.line[-2])]:
            yield i, a, unit(a - b)


class BoundaryMap:
    def __init__(self, shapes):
        self.world = read(DATA / "world.json")
        self.city = read(DATA / "city.json")
        self.revisions, removed, self.sources = revise(self.world, self.city, shapes)
        self.lines = records(self.world, self.city)
        self.ways = [LineString([pt(p) for p in b.line]) for b in self.lines]
        self.segments = STRtree(self.ways)
        self.parts = [*ends(self.lines)]
        self.pos = [p for _, p, _ in self.parts]
        self.endpoints = STRtree(S.points([pt(p) for p in self.pos]))
        self.points = self.endpoints.geometries
        self.gates = STRtree([g for g, f in zip(self.ways, self.lines) if f.gate])
        self.rails = fixed_rails(shapes["rails"], removed)
        # Match the custom high landing even when rebuilding from an older
        # survey. Replace its single-precision collision line by the exact span.
        stair = stair_gate(self.world)
        nearby = S.dwithin(self.rails, stair.centroid, .015)
        mask = np.ones(len(self.rails), dtype=bool)
        mask[nearby] = S.hausdorff_distance(self.rails[nearby], stair) > .015
        self.rails = np.append(self.rails[mask], stair)
        parking = {tuple(x) for p in shapes["parking"] for x in p[:1]}
        walls = [Polygon(p) for p in shapes["solid"] if len(p) >= 3 and tuple(p[0]) not in parking]
        self.blocks = STRtree([x for x in walls if x.area > 1.0 and x.length > 4.0])
        self.solid = STRtree(walls)
        trees = np.asarray(shapes["trees"])
        self.stems = STRtree(S.points(trees[:, :2]))
        self.radius = trees[:, 2]
        self.parking = STRtree([Polygon(p) for p in shapes["parking"]])
        self.landings = STRtree([*porches(self.world, self.city)])
        self.rail_tree = STRtree(self.rails)

    def adjacent(self):
        tree = self.segments
        ends = self.points
        ii, jj = tree.query(ends, predicate="dwithin", distance=13.0)
        mask = ii // 2 != jj
        ii, jj = ii[mask], jj[mask]
        near = np.full(len(ends), np.inf)
        np.minimum.at(near, ii, S.distance(ends[ii], tree.geometries[jj]))
        close = self.blocks.nearest(ends)
        space = S.distance(ends, self.blocks.geometries[close])
        self.gap = np.minimum(near, space)
        return near, space


def buildings(world, city):
    for d in (world, city):
        for h in d["houses"]:
            if h.get("kind") not in ("house", "cottage"):
                continue
            yield h, next((r["rect"] for r in h.get("agd", []) if "plots" in r), h["rect"])


def corridors(world, city):
    """Continuous pedestrian and vehicle clearances. Chop long axes to keep the spatial index local."""
    import struct
    import zlib

    for s in city["streets"]:
        if len(s["p"]) > 1:
            yield LineString(s["p"]), s["w"] * 0.5, "street"
    for i, plot in groups(world, city):
        for p, w, *_ in plot.get("ruts", []):
            yield LineString(p), w * 0.5, "lane"
        if i in ("upper", "lower"):
            for p, w, *_ in plot["strips"]:
                yield LineString(p), w * 0.5, "lane"
    for m in city["yanitskogo"]["lanes"]:
        yield (
            LineString([v[:2] for v in m[2]]),
            max(2.0, float(np.percentile([min(v[4:6]) for v in m[2]], 30))),
            "lane",
        )
    for key, points, *_ in world["market_lanes"]["surfaces"]:
        yield (
            LineString([v[:2] for v in points]),
            max(2.0, float(np.percentile([min(v[4:6]) for v in points], 30))),
            "lane",
        )
    data = (DATA / "car_route.bin").read_bytes()
    sig, n, edges, grid = struct.unpack_from("<4sIII", data)
    assert sig == b"RTE1"
    nodes = [struct.unpack_from("<ffH", data, 16 + i * 10)[:2] for i in range(n)]
    for i in range(edges):
        a, b, _, w = struct.unpack_from("<HHBB", data, 16 + 10 * n + i * 6)
        yield LineString((nodes[a], nodes[b])), max(2.15, w * 0.05), "drive"
    for s in read(DATA / "transport.json")["routes"]:
        yield LineString(s["path"]), 2.25, "bus"
    for s in read(DATA / "footways.json"):
        yield LineString(s["p"]), 0.76, "foot"
    data = (DATA / "paved_walks.bin").read_bytes()
    assert data[:4] == b"PAV1"
    raw = zlib.decompress(data[8:])
    p = 4
    for _ in range(struct.unpack_from("<I", raw)[0]):
        k, side, street, n, l = struct.unpack_from("<HBBII", raw, p)
        yield LineString(np.frombuffer(raw, "<f4", n * 2, p + 12).reshape(-1, 2)), 0.66, "walk"
        p += 12 + 8 * n + 2 * l
    assert p == len(raw)


def chopped(line, w):
    coords = line.coords
    for k in range(0, len(coords) - 1, 12):
        yield LineString(coords[k : k + 13]).buffer(w, quad_segs=5)


def porches(world, city):
    if __package__:
        from .plot_conflicts import landings
    else:
        from plot_conflicts import landings

    yield from landings(world, city)
    yield rect(world["lesoparkovaya"]["works"]["stair"])


def doors(world, city):
    yield from porches(world, city)
    for _, plot in groups(world, city):
        for g in plot.get("garages", []):
            if type(g) != dict or "rect" not in g:
                continue
            r = g["rect"]
            p = xy(r)
            u = angle(r[4])
            v = 1j * u
            c = p + v * (r[3] * 0.5)
            # Single three-metre bays have a real door as well.
            if r[2] > 1.1:
                a = (r[2] * 0.5 - min(.55, r[2] * .13)) * u
                yield Polygon(
                    [pt(c - a - 0.17 * v), pt(c - a + 4.4 * v), pt(c + a + 4.4 * v), pt(c + a - 0.17 * v)]
                )


class Network:
    def __init__(self, m):
        self.home_info = [*buildings(m.world, m.city)]
        self.homes = STRtree([rect(r) for h, r in self.home_info])
        self.doors = STRtree([*doors(m.world, m.city)])
        self.roads = list(corridors(m.world, m.city))
        self.path = STRtree([g for line, w, k in self.roads for g in chopped(line, w)])
        self.driveways = STRtree([LineString((a, b)).buffer(w * 0.84, quad_segs=5) for a, b, w in entries()])
        self.floor = Surface()
        self.main = STRtree([line for line, w, k in self.roads if k == "street"])


def entries():
    """Axes of the driveways drawn by the artists on top of the road maps."""
    import importlib

    from private_street import Street

    seen = set()
    for name in (
        "bondarenko druzhby_homes kamyshlinskaya kamyshlinsky lesoparkovaya "
        "lyzhnaya_homes market_lanes murzina_yards northeast_lanes profsoyuz_homes "
        "sovetskaya_homes sportivnaya_homes stadionnaya stadionny stadionny2 "
        "stepnaya_yards zemlyanichnaya shkolnaya"
    ).split():
        source = importlib.import_module(name)
        for r in vars(source).values():
            if isinstance(r, Street) and r not in seen:
                seen.add(r)
                for q, d, w, _ in r.drives:
                    yield r.at(q, 0.0), r.at(q, d), w
                for a, b, w, _ in r.drives_world:
                    yield a, b, w
        if name == "shkolnaya":
            for q, d, w, _ in source.DRIVES:
                yield source.at(q, 0.0), source.at(q, d), w


class Surface:
    def __init__(self):
        from PIL import Image

        self.inner = np.asarray(Image.open(DATA / "splat1.bin"))
        self.outer = np.asarray(Image.open(DATA / "city_splat1.bin"))

    def check(self, p):
        x, z = pt(p)
        if -1100.0 <= x < 1500 and -1250.0 <= z < 950:
            row = self.inner[int(z + 1250.0), int(x + 1100.0)]
        elif -3100.0 <= x < 5300.0 and -1850.0 <= z < 5150.0:
            row = self.outer[int((z + 1850) * 0.5), int((x + 3100) * 0.5)]
        else:
            return False
        return row[0] < 154 and row[1] < 154 and row[2] < 188  # 172 marks the garden beds in private_homes.soil.

    def clear(self, a, b):
        n = max(1, int(abs(a - b) * 2.5))
        return all(self.check(a + (b - a) * ((k + 0.5) / n)) for k in range(n))


def cell_ids(shape):
    a, b, c, d = shape.bounds
    for x in range(floor((a - 0.08) / 12), 1 + floor((c + 0.08) / 12)):
        for y in range(floor((b - 0.08) / 12), 1 + floor((d + 0.08) / 12)):
            yield x, y


def as_shape(path):
    return LineString([pt(p) for p in path])


def gap_line(a, b, epsilon=0.012):
    v = unit(b - a) * min(epsilon, abs(b - a) * 0.15)
    return seg(a + v, b - v)


def closest(p, g):
    return xy(S.shortest_line(p, g).coords[-1])


def hit(p, g):
    return len(g.query(p, predicate="intersects")) > 0


@dataclass(order=True)
class Plan:
    score: float
    index: int
    end: int
    style: int
    purpose: str
    path: tuple


def same_run(a, b, g):
    d = unit(b - a)
    for p, q in zip(g.coords, g.coords[1:]):
        p, q = xy(p), xy(q)
        e = unit(q - p)
        if abs(dot(d, e)) < 0.962:
            continue
        lo, hi = sorted((dot(p - a, d), dot(q - a, d)))
        lo = max(0.0, lo)
        hi = min(abs(b - a), hi)
        if hi - lo > 0.12:
            distance = [abs(cross(a + d * t - p, e)) for t in (lo, hi)]
            if max(distance) < .091 or abs(dot(d, e)) > .9988 and min(distance) < .06:
                return True
    return False


class Repairs:
    def __init__(self, m, n):
        self.m = m
        self.n = n
        m.adjacent()
        self.gap = m.gap.copy()
        self.scheduled = []
        self.built = []
        self.added = defaultdict(list)
        self.approaches = {}
        self.count = Counter()
        self.veto = Counter()
        self.types = Counter()
        self.cores = S.buffer(m.solid.geometries, -0.009, quad_segs=1)
        self.bodies = STRtree(self.cores)
        clear = []
        for f in m.lines:
            if not f.gate:
                continue
            u, v = f.line
            c = (u + v) * 0.5
            axis = unit(v - u)
            clear.append(seg(u + axis * 0.14, v - axis * 0.14).buffer(0.052, quad_segs=3))
            for side in (-1j, 1j):
                dir_ = side * axis
                clear.append(
                    seg(c + dir_ * 0.18, c + dir_ * 3.2).buffer(min(0.51, 0.28 * abs(v - u)), quad_segs=3)
                )
        self.reserved = STRtree(
            np.concatenate([clear, n.doors.geometries, n.path.geometries, n.driveways.geometries])
        )
        self.facing = []
        self.aisle = []
        self.categories()

    def categories(self):
        m, n = self.m, self.n
        lanes = n.main.geometries[n.main.nearest(m.points)]
        ends = S.get_point(S.shortest_line(m.points, lanes), -1)
        for (i, p, d), q in zip(m.parts, ends):
            f = m.lines[i]
            offset = xy(q.coords[0]) - p
            self.aisle.append(abs(offset))
            front = abs(offset) < 11.8 and abs(dot(d, unit(offset))) < 0.54
            if f.area.startswith("plots") or f.area in ("yasnaya", "yanitskogo", "kommunalnikov"):
                front = bool(f.front)
            self.facing.append(f.gate or front)

    def free_points(self, minimum=0.0498):
        return np.flatnonzero(self.gap >= minimum)

    def propose(self, i, path, kind, score, end=-1, style=-1):
        m = self.m
        if style < 0:
            style = i // 2
        path = tuple(path)
        # Repeated points or microscopic zigzags create empty draw batches.
        lengths = [abs(b - a) for a, b in zip(path, path[1:])]
        if min(lengths) < 0.0505:
            return
        if len(path) == 2 and i >= 0:
            length = lengths[0]
            a, b = path
            if self.facing[i] and not m.lines[i // 2].gate:
                # A break in an otherwise continuous front is often the only entrance.
                if (
                    length > 2.24
                    and kind not in ("corner", "side", "back")
                    and (end < 0 or self.facing[end] and not m.lines[end // 2].gate)
                ):
                    return
        self.scheduled.append(Plan(score, int(i), int(end), int(style), kind, path))

    def candidates(self):
        """Follow actual end directions first. If their rays miss, try the nearest corner."""
        m = self.m
        ends = self.free_points()
        starts = np.array(m.pos)[ends]
        directions = np.array([p[2] for p in m.parts])[ends]
        rays = S.linestrings(
            np.stack(
                (
                    S.get_coordinates(m.points[ends]),
                    np.column_stack(((starts + directions * 10).real, (starts + directions * 10).imag)),
                ),
                axis=1,
            )
        )
        for kind, index, limit in [("wall", m.blocks, 6.35), ("join", m.segments, 9.25)]:
            # Vectorised intersections keep the city-wide pass inexpensive.
            ii, jj = index.query(rays, predicate="intersects")
            if kind == "join":
                use = ends[ii] // 2 != jj
                ii, jj = ii[use], jj[use]
            hit = S.intersection(rays[ii], index.geometries[jj])
            land = S.get_coordinates(S.get_point(S.shortest_line(m.points[ends[ii]], hit), -1))
            for i, j, point in zip(ends[ii], jj, land):
                k, a, d = m.parts[i]
                b = xy(point)
                length = abs(b - a)
                if length > limit:
                    continue
                if kind == "join" and m.lines[j].gate:
                    continue
                style = k if not m.lines[k].gate or kind == "wall" else j
                self.propose(i, (a, b), kind, length, style=style)
            ii, jj = index.query(m.points[ends], predicate="dwithin", distance=4.35)
            if kind == "join":
                use = ends[ii] // 2 != jj
                ii, jj = ii[use], jj[use]
            land = S.get_coordinates(S.get_point(S.shortest_line(m.points[ends[ii]], index.geometries[jj]), -1))
            for i, j, point in zip(ends[ii], jj, land):
                k, a, d = m.parts[i]
                b = xy(point)
                length = abs(b - a)
                align = dot(unit(b - a), d)
                if align < -0.18 or (align < 0.51 and length > 1.3) or (align < 0.84 and length > 2.65):
                    continue
                if kind == "join" and m.lines[j].gate:
                    continue
                style = k if not m.lines[k].gate or kind == "wall" else j
                self.propose(i, (a, b), kind, length * (1.0 + (1.0 - align) * 1.3) + 0.075, style=style)
        # Two fronts at different offsets, the break between two panels, or a right angle.
        ii, jj = m.endpoints.query(m.points[ends], predicate="dwithin", distance=15.0)
        for i, j in zip(ends[ii], jj):
            if i >= j or i // 2 == j // 2 or self.gap[j] < 0.049:
                continue
            k, a, d = m.parts[i]
            h, b, e = m.parts[j]
            delta = b - a
            l = abs(delta)
            u = unit(delta)
            ad, be = dot(d, u), -dot(e, u)
            style = h if m.lines[k].gate else k
            if (
                l < 0.83
                and min(ad, be) >= -0.27
                or l < 2.35
                and min(ad, be) > -0.09
                and max(ad, be) > 0.42
                or min(ad, be) > 0.91
                and abs(cross(d, u)) * l < 2.5
            ):
                self.propose(i, (a, b), "end", l * (0.92 + 0.59 * (2 - ad - be)), j, style)
            delta_angle = cross(d, e)
            if abs(delta_angle) < 0.51 or l > 11:
                continue
            left = cross(delta, e) / delta_angle
            right = cross(delta, d) / delta_angle
            if min(left, right) < -0.02 or max(left, right) > 8.6:
                continue
            mid = a + d * left
            poly = [a, mid, b] if min(left, right) > 0.10 else [a, b]
            self.propose(i, poly, "corner", left + right - 0.14, j, style)

    def valid(self, path, check_surface=True):
        m, n = self.m, self.n
        g = as_shape(path)
        if hit(g, self.reserved):
            return "route or entrance"
        if len(m.parking.query(g, predicate="dwithin", distance=1.36)):
            return "parking"
        if hit(g, self.bodies):
            return "building"
        tips = m.stems.query(g, predicate="dwithin", distance=0.49)
        if len(tips) and any(S.distance(g, m.stems.geometries[tips]) < m.radius[tips] + 0.026):
            return "tree"
        if check_surface and not all(n.floor.clear(a, b) for a, b in zip(path, path[1:])):
            return "surface"
        for a, b in zip(path, path[1:]):
            middle = gap_line(a, b)
            if hit(middle, m.rail_tree):
                return "rail"
            if hit(middle, m.segments):
                return "fence"
            if abs(a - b) > 0.16:
                for tree in (m.rail_tree, m.segments):
                    for i in tree.query(middle, predicate="dwithin", distance=.091):
                        if same_run(a, b, tree.geometries[i]):
                            return "overlap"
            for key in cell_ids(middle):
                if any(middle.intersects(door) for door in self.approaches.get(key, ())):
                    return "gate approach"
                for e in self.added[key]:
                    if middle.intersects(e):
                        return "intersects"
                    if abs(a - b) > 0.16 and e.distance(middle) < .091 and same_run(a, b, e):
                        return "overlap"
        return ""

    def put(self, plan):
        m = self.m
        g = as_shape(plan.path)
        self.built.append(plan)
        self.count[plan.purpose] += 1
        self.types[plan.purpose] += g.length
        for key in cell_ids(g):
            self.added[key].append(g)
        ids = m.endpoints.query(g, predicate="dwithin", distance=0.054)
        self.gap[ids] = 0.0

    def install(self):
        for plan in sorted(self.scheduled, key=lambda v: (v.score, v.index, v.end, v.style, v.purpose)):
            if self.gap[plan.index] < 0.0498:
                continue
            err = self.valid(plan.path)
            if err:
                self.veto[err] += 1
                continue
            self.put(plan)
        self.scheduled = []

    def report(self):
        m = self.m
        print("Repaired", len(self.built), self.count, round(sum(self.types.values()), 1), "metres")
        print("Skipped", self.veto)
        print(
            "Remaining",
            np.histogram(self.gap[self.gap >= 0.05], [0.05, 0.13, 0.34, 0.68, 1.5, 3.5, 6, 13, np.inf])[0],
        )
        print(
            "Loose",
            sum(self.gap > 0.68),
            "of",
            sum(m.gap > 0.68),
            "facing street",
            sum((self.gap > 0.68) & np.array(self.facing)),
        )

    def data(self):
        result = {"adjust": EDITS, "revisions": self.m.revisions,
                  "fences": [], "gates": list(getattr(self, "leaves", []))}
        for plan in self.built:
            if plan.purpose == "gate":
                continue
            f = self.m.lines[plan.style]
            kind = {
                "wire": "mesh",
                "bars": "bars",
                "slats": "picket",
                "stave": "picket",
                "lath": "picket",
                "rail": "bars",
                "rails": "bars",
            }.get(f.kind, f.kind)
            if kind not in {"sheet", "slab", "bars", "picket", "mesh", "ornate", "panel", "block"}:
                kind = "sheet"
            p = [round(x, 4) for v in plan.path for x in pt(v)]
            front = int(any(abs(a - b) > 2.35 for a, b in zip(plan.path, plan.path[1:])))
            result["fences"].append([kind, f.h, f.colour, f.post, front, p])
        return result

    def neighbours(self):
        return STRtree([as_shape(p.path) for p in self.built])

    def extend(self, limit=15.6):
        """Continue a party fence until it meets the next wall, including the new corners."""
        m = self.m
        ends = self.free_points(0.052)
        if not len(ends):
            return
        for tree, kind in ((self.neighbours(), "branch"), (m.segments, "side"), (m.blocks, "sidewall")):
            # Only a missing partition can use the second, longer reach.
            ids = [i for i in ends if kind == "branch" or not self.facing[i]]
            if not ids:
                continue
            rays = np.array([seg(a, a + d * limit) for _, a, d in (m.parts[i] for i in ids)])
            ii, jj = tree.query(rays, predicate="intersects")
            selected = np.asarray(ids)[ii]
            mask = selected // 2 != jj if kind == "side" else np.ones(len(ii), bool)
            ii, jj = ii[mask], jj[mask]
            land = S.intersection(rays[ii], tree.geometries[jj])
            points = S.get_coordinates(S.get_point(S.shortest_line(m.points[np.asarray(ids)[ii]], land), -1))
            for i, j, point in zip(np.asarray(ids)[ii], jj, points):
                k, a, d = m.parts[i]
                length = abs(xy(point) - a)
                if self.facing[i] and length > 2.24:
                    continue
                if kind == "sidewall" and (length > 9.6 or self.aisle[i] < 10):
                    continue
                if kind == "side" and m.lines[j].gate:
                    continue
                if length > 6.35 and (self.aisle[i] < 9.0 or m.ways[k].length < 4.2):
                    continue
                self.propose(i, (a, xy(point)), kind, length)
        self.install()

    def backs(self):
        """Supply a shared rear boundary between parallel dividers. Require a real house
        on the plot side and no other parcel, lane or path crossing the new line."""
        m, n = self.m, self.n
        ends = self.free_points(0.50)
        rank = []
        for i in ends:
            k, a, d = m.parts[i]
            if m.lines[k].gate or self.facing[i]:
                continue
            length = abs(a - m.pos[i ^ 1])
            if self.aisle[i] < 8.5 or length < 3.86:
                continue
            if self.aisle[i] < 11.0 and self.aisle[i ^ 1] > 14:
                continue
            rank.append(i)
        if not rank:
            return
        tree = STRtree(m.points[rank])
        ii, jj = tree.query(tree.geometries, predicate="dwithin", distance=42)
        scored = []
        for u, v in zip(ii, jj):
            if u >= v:
                continue
            i, j = rank[u], rank[v]
            k, a, d = m.parts[i]
            l, b, e = m.parts[j]
            span = abs(b - a)
            if k == l or span < 6.35:
                continue
            align = dot(d, e)
            if align < 0.882:
                continue
            axis = unit(d + e)
            slope = abs(dot(axis, b - a))
            if slope > min(9.2, span * 0.38):
                continue
            mid = (a + b) * 0.5
            back = max(abs(a - m.pos[i ^ 1]), abs(b - m.pos[j ^ 1]))
            depth = min(52, max(20, back + 6))
            shape = Polygon([pt(a), pt(b), pt(b - axis * depth), pt(a - axis * depth)])
            count = 0
            for index in n.homes.query(shape, predicate="intersects"):
                h, r = n.home_info[index]
                p = xy(r)
                y = dot(mid - p, axis)
                if 1.8 < y < depth and abs(cross(axis, p - mid)) < span * 0.5 + 1.0:
                    count += 1
            if count != 1:
                continue
            left = cross(b - a, d) > 0
            cost = span + slope * 1.3 + 30 * (1 - align)
            scored.append((cost, i, left, j, not left))
        used = set()
        for cost, i, li, j, lj in sorted(scored):
            if (i, li) in used or (j, lj) in used:
                continue
            k, a, d = m.parts[i]
            h, b, e = m.parts[j]
            if self.valid((a, b)):
                continue
            self.put(Plan(cost, i, j, k, "back", (a, b)))
            used.add((i, li))
            used.add((j, lj))

    def corners(self):
        """A missing return from the tip of a side fence to the street or back.
        Match both sides of the house. Leave the frontage itself open for access."""
        m, n = self.m, self.n
        ends = self.free_points(0.40)
        ii, jj = m.endpoints.query(m.points[ends], predicate="dwithin", distance=38.5)
        for i, j in zip(ends[ii], jj):
            if i >= j or i // 2 == j // 2 or self.gap[j] < 0.40:
                continue
            k, a, d = m.parts[i]
            l, b, e = m.parts[j]
            if m.lines[k].gate or m.lines[l].gate:
                continue
            if self.facing[i] and self.facing[j]:
                continue
            if abs(cross(d, e)) < 0.86:
                continue
            left = cross(b - a, e) / cross(d, e)
            right = cross(b - a, d) / cross(d, e)
            if min(left, right) < -0.1 or max(left, right) > 30.5 or max(left, right) < 6.0:
                continue
            if self.facing[i] and left > 2.28 or self.facing[j] and right > 2.28:
                continue
            mid = a + left * d
            # The same property must front the two legs of the corner.
            ca = mid - d * max(14.0, left) - e * max(14.0, right)
            shape = Polygon([pt(mid), pt(mid - d * max(14.0, left)), pt(ca), pt(mid - e * max(14.0, right))])
            homes = [
                index
                for index in n.homes.query(shape, predicate="intersects")
                if shape.contains(n.homes.geometries[index].centroid)
            ]
            if len(homes) != 1:
                continue
            path = (a, mid, b) if min(left, right) > 0.22 else (a, b)
            cost = left + right
            self.propose(i, path, "return", cost, j)
        self.install()

    def enclosed(self, distance=.34, others=()):
        # Exclude finished yards before tracing missing returns in the older hand-drawn rows.
        m = self.m
        shapes = np.concatenate((m.blocks.geometries, m.ways, self.neighbours().geometries, others))
        merged = S.disjoint_subset_union_all(S.buffer(shapes, distance, quad_segs=3))
        rings, ids = S.get_rings(S.get_parts(merged), return_index=True)
        rooms = S.polygons(rings[np.flatnonzero(ids[1:] == ids[:-1]) + 1])
        rooms = rooms[(S.area(rooms) > 18.0) & (S.area(rooms) < 8000.0)]
        houses = self.n.homes.geometries
        probes = S.difference(
            S.buffer(houses, 2.4, join_style="mitre"), S.buffer(houses, 0.36, join_style="mitre")
        )
        i, j = STRtree(rooms).query(probes, predicate="intersects")
        mask = S.area(S.intersection(probes[i], rooms[j])) > 15.0
        return set(i[mask])

    def facade(self, i, road):
        m, n = self.m, self.n
        h, r = n.home_info[i]
        q = xy(r)
        p = Point(pt(q))
        road_point = closest(p, road)
        forward = unit(road_point - q)
        plots = []
        nearby = m.segments.query(p, predicate="dwithin", distance=25.0)
        for k in nearby:
            f = m.lines[k]
            if not f.front and f.area not in ("lower", "upper"):
                continue
            u = unit(f.line[-1] - f.line[0])
            on = closest(p, m.ways[k])
            normal = unit(on - q)
            # A surveyed facade separates this house from this street.
            if dot(normal, forward) < 0.56 or abs(dot(u, forward)) > 0.60:
                continue
            if dot(road_point - on, forward) < 2.0:
                continue
            cost = abs(on - q) * (1.75 - dot(normal, forward) * 0.75) + 4 * abs(dot(forward, u)) + 2 * f.gate
            plots.append((cost, k))
        if not plots:
            return
        _, k = min(plots)
        f = m.lines[k]
        a, b = f.line[0], f.line[-1]
        u = unit(b - a)
        if cross(u, q - a) < 0:
            u = -u
        v = 1j * u
        o = q - v * dot(v, q - a)
        land = n.homes.geometries[i]
        x = [dot(xy(p) - o, u) for p in land.exterior.coords]
        y = [dot(xy(p) - o, v) for p in land.exterior.coords]
        if min(y) < -2.7 or max(y) > 27.0:
            return
        # Trace each side from a street post or the end of an existing divider.
        pair = [[], []]
        for j in m.segments.query(p, predicate="dwithin", distance=37.0):
            g = m.lines[j]
            if g.gate:
                continue
            for z in [2 * j, 2 * j + 1]:
                _, c, d = m.parts[z]
                base = m.pos[z ^ 1]
                width = dot(c - o, u)
                depth = dot(c - o, v)
                side = 0 if width < 0 else 1
                sign = side * 2 - 1
                slack = abs(width) - max(x)
                if slack < 0.65 or slack > 13.7:
                    continue
                dx = sign * dot(d, u)
                dy = dot(d, v)
                if abs(depth) < 3.15 and dx > 0.76:
                    cost = abs(slack - 4.1) + 0.72 * abs(depth) + (0 if self.gap[z] > 0.12 else 3.2)
                    pair[side].append((cost, z, c, c))
                elif self.gap[z] > 0.12 and 3.5 < depth < 40.0 and dy > 0.90 and abs(dot(base - o, v)) < 4.2:
                    if dot(base - o, u) * sign < max(x) + 0.27:
                        continue
                    pair[side].append((abs(slack - 4.0) * 0.52 - 8.0, z, base, c))
        if not pair[0] or not pair[1]:
            return
        return k, o, u, max(y), [min(side) for side in pair]

    def courtyard(self, i, args):
        m, n = self.m, self.n
        k, o, u, far, sides = args
        v = u * 1j
        left, right = sides
        anchors = [a[2] for a in sides]
        tips = [a[3] for a in sides]
        a, b = anchors
        # Reject a line across a second property.
        A = dot(a - o, u)
        B = dot(b - o, u)
        if B - A > 39.8:
            return
        if not any(self.gap[s[1]] > 0.12 for s in sides):
            return
        heights = [dot(t - o, v) for t in tips]
        front = seg(a, b)
        sides_shape = Polygon([pt(a), pt(b), pt(b + v * (far + 5)), pt(a + v * (far + 5))])
        for h in n.homes.query(sides_shape, predicate="intersects"):
            if h != i and sides_shape.contains(n.homes.geometries[h].centroid):
                return
        # A detached row and a front break belonging to an entrance are distinct cases.
        spans = []
        for j in m.segments.query(front, predicate="dwithin", distance=3.55):
            f = m.lines[j]
            if abs(dot(unit(f.line[-1] - f.line[0]), u)) < 0.78:
                continue
            x0, x1 = sorted((dot(p - o, u) for p in (f.line[0], f.line[-1])))
            spans.append((x0, x1))
        for index in m.blocks.query(front, predicate="dwithin", distance=0.4):
            x = [dot(xy(p) - o, u) for p in m.blocks.geometries[index].exterior.coords]
            spans.append((min(x), max(x)))
        top = A
        breaks = []
        for x0, x1 in sorted(spans):
            if x1 <= top or x0 > B:
                continue
            if x0 > top:
                breaks.append(x0 - top)
            top = max(x1, top)
        if B > top:
            breaks.append(B - top)
        if max(breaks, default=0.0) > 2.0 or sum(breaks) > (B - A) * 0.2:
            return
        low = max(far + 2.55, *heights)
        if low > 38.5:
            return
        goal = max(low, far + 9.4, 21.6)
        options = [max(heights), goal, goal - 2.2, goal + 2.6, goal - 4.4, goal + 4.4, low, low + 0.9]
        for depth in options:
            if depth < low - 0.03:
                continue
            path = [tips[0]]
            for p, y in zip(tips, heights):
                path.append(p + v * max(0.0, depth - y))
            path.append(tips[1])
            path = [p for j, p in enumerate(path) if j == 0 or abs(p - path[j - 1]) > 0.13]
            if min(heights) < 2.0 and max(heights) < 2.0:
                zone = Polygon([pt(p) for p in path])
                if hit(zone.buffer(-1.0), m.segments):
                    return
            # Keep a generous passage along the house. Never duplicate a neighbour's divider.
            if as_shape(path).distance(n.homes.geometries[i]) < 0.50:
                continue
            err = self.valid(path)
            if err:
                if err == "building":
                    if self.split_return(path, k):
                        return
                continue
            self.put(Plan(depth, left[1], right[1], k, "plot", tuple(path)))
            return

    def split_return(self, path, style):
        """Pass behind a shed, using its wall as part of the fence."""
        g = as_shape(path)
        bodies = self.m.blocks
        hits = bodies.query(g, predicate="intersects")
        if not len(hits) or len(hits) > 3:
            return False
        for j in hits:
            b = bodies.geometries[j]
            if b.area > 102.0 or hit(b.centroid, self.n.homes):
                return False
        spans = S.get_parts(S.difference(g, S.union_all(bodies.geometries[hits])))
        if not len(spans):
            return False
        valid = []
        for edge in spans:
            if edge.geom_type != "LineString":
                return False
            if edge.length < 0.05:
                continue
            branch = tuple(xy(q) for q in edge.coords)
            if any(abs(a - b) < 0.053 for a, b in zip(branch, branch[1:])) or self.valid(branch):
                return False
            valid.append(branch)
        for branch in valid:
            self.put(Plan(g.length, -1, -1, style, "along shed", branch))
        return True

    def front_rows(self):
        n = self.n
        covered = self.enclosed()
        ids = n.main.nearest(S.centroid(n.homes.geometries))
        options = []
        for i, j in enumerate(ids):
            if i in covered:
                continue
            args = self.facade(i, n.main.geometries[j])
            if not args:
                continue
            options.append((sum(row[0] for row in args[-1]), i, args))
        print(len(covered), "finished, tracing", len(options), "fronts")
        for cost, i, args in sorted(options):
            self.courtyard(i, args)

    def handwork(self, additions=None):
        m = self.m
        a = xy(CORNER)
        b = 2073.65 + 1486.76j
        index = m.blocks.nearest(Point(2059.5, 1481.9))
        x, y = S.intersection(seg(a, b), m.blocks.geometries[index]).coords
        h = next(i for i, f in enumerate(m.lines) if f.line[0] == a)

        def add(f, kind):
            # Reject an obsolete hand edit if a building, surveyed entrance or lane changes.
            err = self.valid(f.line, check_surface=kind != "corner repair")
            if err:
                raise ValueError((f.area, kind, f.line, err))
            style = len(m.lines)
            m.lines.append(f)
            self.put(Plan(0, -1, -1, style, kind, f.line))

        for path in [(a, xy(x)), (xy(y), b)]:
            add(Fence("Khalikova", "sheet", 1.8, m.lines[h].colour, m.lines[h].post, 1, path), "corner repair")
        # On Shirokaya the road bends around the corner of the house.
        # Keep the existing mesh returns at both ends, step back from the
        # bend, and stop at the two original posts either side of the tree.
        outside = (2203.54 - 200.78j, 2205.39 - 205.68j, 2227.48 - 199.274j,
                   2225.88 - 178.42j, 2203.14 - 178.42j)
        start = 2202.21 - 192.89j
        post = Point(pt(start))
        wall = m.blocks.geometries[m.blocks.nearest(post)]
        style = m.lines[m.segments.nearest(post)]
        if wall.distance(post) > 1. or style.area != "market9":
            raise ValueError("Check Shirokaya corner against the new survey")
        for path in [*zip(outside, outside[1:]), (start, closest(post, wall))]:
            add(Fence("Shirokaya", style.kind, style.h, style.colour, style.post, 1, path), "corner repair")
        if not additions:
            return
        self.leaves = additions.get("gates", [])
        for f in runs("Lesoparkovaya", additions):
            add(f, "gate" if f.gate else "garden")


def generate(survey):
    if __package__:
        from . import plot_access, plot_entrances, plot_yards
    else:
        import plot_access, plot_entrances, plot_yards

    city = BoundaryMap(read(survey))
    repair = Repairs(city, Network(city))
    repair.candidates()
    repair.install()
    repair.handwork(read(ROOT / "tools/lesoparkovaya_plots.json"))
    repair.extend()
    repair.backs()
    repair.extend(21.0)
    repair.corners()
    repair.extend()
    repair.front_rows()
    repair.extend()

    done = repair.enclosed()
    field = plot_yards.Field(repair)
    field.complete(done)
    field.complete(done, independent=True)
    field.corners()
    plot_yards.connect(field)
    plot_yards.gate_returns(field)
    field.remaining()
    repair.report()
    data = repair.data()
    plot_access.Entrances(field, data).apply()
    links = plot_access.frontages(city, data)
    plot_entrances.finish(data, links, city)
    return data


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--survey", type=Path, default=INFO / "plot_survey.json")
    parser.add_argument("--output", type=Path, default=DATA / "plot_boundaries.json")
    args = parser.parse_args()
    if not args.survey.is_file():
        parser.error("Export the current city with tests/plot_boundaries.gd -- --survey")
    target = args.output
    payload = json.dumps(generate(args.survey), ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    if args.check:
        if target.read_bytes() != payload:
            raise SystemExit("Regenerate " + str(target))
        print("Matched", target.name, len(payload), "bytes")
    else:
        target.write_bytes(payload)
        print("Wrote", target.name, len(payload), "bytes")
