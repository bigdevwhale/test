"""Audit the installed private boundaries against their unmodified collision survey.

Run python -B tools/check_plot_plan.py after regenerating the plan. This only
replays the installed revisions in memory. It does not rebuild or write a plan.
"""

import sys
from collections import Counter
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path

import numpy as np
import shapely as S

if __package__:
    from . import plot_boundaries as pb, plot_conflicts as pc
else:
    import plot_boundaries as pb
    import plot_conflicts as pc


def replay(world, city, data):
    plots = dict(pb.groups(world, city))
    source = [
        pb.seg(a, b)
        for name, plot in plots.items()
        for f in pb.runs(name, plot)
        for a, b in zip(f.line, f.line[1:])
    ]
    changed = set()
    for path, role, changes in data["revisions"]:
        table = (world, city)
        for key in path:
            table = table[key]
        if role not in ("fences", "gates") or not any(table is p for p in plots.values()):
            raise ValueError(f"Unknown plot at {path} {role}")
        rows = table[role]
        limit = len(rows)
        for start, old, new in reversed(changes):
            if start < 0 or start + len(old) > limit or rows[start : start + len(old)] != old:
                raise ValueError(f"Stale revision at {path} {role}[{start}]")
            rows[start : start + len(old)] = new
            changed.update(map(id, new))
            limit = start

    # PrivatePlots.run applies the endpoint changes after the table splices.
    adjust = {tuple(r[:4]): r[4] for r in data["adjust"]}
    if len(adjust) != len(data["adjust"]):
        raise ValueError("Duplicate endpoint adjustment")
    for plot in plots.values():
        rows = []
        for r in plot["fences"]:
            if isinstance(r, list) and len(r) == 6:
                v = r[-1]
                target = adjust.pop(tuple(v[:2] + v[-2:]), None)
                if target is not None:
                    if not target:
                        continue
                    r = [*r[:-1], target + v[2:]]
                    changed.add(id(r))
            rows.append(r)
        plot["fences"][:] = rows
    if adjust or not changed or not data["fences"] or not data["gates"]:
        raise ValueError("Missing or unmatched boundary data")
    plots["joins"] = data
    for area, plot in plots.items():
        for i, row in enumerate(plot.get("gates", ())):
            if row["w"] <= 0 or not np.isfinite([row[x] for x in ("w", "a", "x", "z")]).all():
                raise ValueError(f"Invalid {area}.gates[{i}]")
        for i, row in enumerate(plot["fences"]):
            if len(pc._path(row)) < 2 or (isinstance(row, list) and len(row[-1]) % 2):
                raise ValueError(f"Invalid {area}.fences[{i}]")
    return plots, changed, S.STRtree(source)


class Audit:
    def __init__(self, m, changed):
        self.m = m
        self.failures = Counter()
        self.observations = Counter()
        self.extra = np.array([area == "joins" for area, _, _ in m.owners])[m.src]
        self.changed = (
            self.extra | np.array([id(m.plots[a][role][k]) in changed for a, role, k in m.owners])[m.src]
        )

    def error(self, kind, i, review=False):
        if review:
            self.observations[kind] += 1
            return
        self.failures[kind] += 1
        if self.failures[kind] <= 3:
            area, role, k = self.m.owner(i)
            p = self.m.mid[i]
            print(f"  {kind}  {area}.{role}[{k}] at ({p.real:.2f}, {p.imag:.2f})")

    def boundaries(self):
        m = self.m
        for key, items in (
            ("overlap", m.stack),
            ("gate crossing", m.cross),
            ("buried", m.solid),
            ("gate on wall", m.rim),
            ("porch", m.steps),
        ):
            for i, _ in items:
                self.error(key, i)
        for i in np.flatnonzero((m.length < 0.04995) | ~np.isfinite(m.length)):
            self.error("invalid span", i)
        # The overlap threshold is 25 cm. Reject exact duplicates of
        # shorter posts and returns too, including a reversed copy.
        seen = set()
        for i in np.flatnonzero(m.length <= 0.25001):
            pair = frozenset([m.p[i].round(5), m.q[i].round(5)])
            if pair in seen:
                self.error("duplicate return", i)
            seen.add(pair)
        # Some old dividers meet at T junctions. No new fence should cut
        # through a panel more than ten centimetres past either end.
        idx = np.flatnonzero(self.extra)
        a, b = m.tree.query(m.lines[idx], predicate="crosses")
        for i, j in zip(idx[a], b):
            if self.extra[j] and i >= j:
                continue
            cut = pb.xy(m.lines[i].intersection(m.lines[j]).coords[0])
            if min(abs(cut - p) for p in (m.p[i], m.q[i], m.p[j], m.q[j])) > 0.1:
                self.error("new crossing", i)

    def entrances(self, parking):
        m = self.m
        trees = m.place.trees
        parked = S.STRtree([S.Polygon(p) for p in parking])
        n_walls = len(m.place.obstacles.geometries) - len(m.place.decks.geometries)
        for i in np.flatnonzero(m.gate):
            c, u, w = m.mid[i], m.unit[i], m.length[i]
            # A wicket can lead to steps. Older gateways sometimes open on
            # a turn and get a warning rather than a failed clearance test.
            depth = 0.85 if w <= 1.65001 else 2.35
            if m.place.decks.query(pc._box(c, u, w * 0.43, -depth, depth), predicate="intersects").size:
                self.error("steps in approach", i, review=not self.extra[i])
            if w > 1.65001:
                for j in m.tree.query(pc._box(c, u, w * 0.38, -5.1, 5.1), predicate="intersects"):
                    if j <= i or not m.gate[j] or m.length[j] <= 1.65001 or abs(pb.dot(u, m.unit[j])) < 0.88:
                        continue
                    if abs(pb.dot(m.mid[j] - c, u)) <= (m.length[j] + w) * 0.5 - 1.9:
                        self.error("successive gates", i, review=True)
            if not self.changed[i]:
                continue
            opening = pc._box(c, u, w * 0.5 - 0.105, -0.14, 0.14)
            apron = pc._box(c, u, w * 0.43, -2.35, 2.35)
            zone = S.union(opening, apron) if self.extra[i] else opening
            if any(j != i for j in m.tree.query(zone, predicate="intersects")):
                self.error("blocked gate", i)
            if (m.place.obstacles.query(zone, predicate="intersects") < n_walls).any():
                self.error("blocked by building", i)
            if parked.query(apron, predicate="intersects").size:
                self.error("blocked by parking", i)
            ids = trees.query(zone, predicate="dwithin", distance=1.0)
            radius = m.place.radius[ids]
            if (S.distance(m.lines[i], trees.geometries[ids]) < radius + 0.075).any():
                self.error("tree in gate", i)
            if self.extra[i]:
                if (S.distance(apron, trees.geometries[ids]) < radius - 0.03).any():
                    self.error("tree in approach", i)
                for anchor in (m.p[i], m.q[i]):
                    near = m.tree.query(S.Point(pb.pt(anchor)), predicate="dwithin", distance=0.01)
                    if not any(j != i for j in near):
                        self.error("missing side panel", i)

        doors = list(pc._doors(m.plots))
        for c, u, w in doors:
            throat = pb.seg(c, c + 4.4j * u)
            opening = pc._box(c, u, w * 0.5 + 0.20, -0.04, 4.4)
            sill = pc._box(c, u, w * 0.5, 0.0, 0.85)
            for i in m.tree.query(opening, predicate="intersects"):
                if m.gate[i]:
                    if m.lines[i].intersection(sill).length > w * 0.68:
                        self.error("duplicate garage gate", i)
                    elif (
                        abs(pb.dot(m.unit[i], u)) >= 0.88
                        and abs(pb.dot(m.mid[i] - c, u)) <= (m.length[i] + w) * 0.5 - 1.9
                    ):
                        self.error("short garage apron", i, review=True)
                elif (
                    m.lines[i].distance(throat) < min(0.72, w * 0.32)
                    and m.lines[i].intersection(opening).length > 0.08
                ):
                    self.error("blocked garage", i)
        print(f"Checked {len(doors)} garage bays and {len(m.place.decks.geometries)} porch landings")

    def roads(self, world, city, source):
        m = self.m
        # Include the draped lanes, pedestrian strips, bus paths and the
        # original driveway widths used by the street builders.
        axes = list(pb.corridors(world, city))
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        try:
            # Importing the street tables also prints generation statistics.
            with redirect_stdout(StringIO()):
                axes.extend((S.LineString([a, b]), w * 0.84, "driveway") for a, b, w in pb.entries())
        finally:
            sys.path.pop(0)
        network = S.STRtree([road for road, _, _ in axes])
        widths = np.array([w for _, w, _ in axes])
        ids = np.flatnonzero(self.changed)
        a, b = network.query(m.lines[ids], predicate="dwithin", distance=float(widths.max()))
        a = ids[a]
        depth = widths[b] - S.distance(m.lines[a], network.geometries[b])
        for i, j in zip(a[depth > 0.015], b[depth > 0.015]):
            line, w, kind = axes[j]
            clip = m.lines[i].intersection(line.buffer(w - 0.015, quad_segs=5))
            if clip.length < 0.05:
                continue
            # A gate may replace part of the existing frontage. Only a
            # newly occupied length counts as a regression here.
            near = source.query(clip, predicate="dwithin", distance=0.025)
            baseline = S.union_all(S.buffer(source.geometries[near], 0.025, quad_segs=1))
            if clip.difference(baseline).length > 0.05:
                self.error("encroachment on " + kind, i)
        roads = [pb.seg(a, b) for a, b, _ in (*pc._CROSSINGS, *pc._STRAYS, *pc._VERGES)]
        # Keep both mouths of the lane on Stroitelnaya clear as well.
        d = 2.35 * pb.unit(0.653 - 0.757j)
        for p in (2368.658 + 134.759j, 2346.422 + 160.474j):
            roads.append(pb.seg(p - d, p + d))
        for road in roads:
            for i in m.tree.query(road, predicate="dwithin", distance=1.5):
                self.error("closed road", i)
        print(f"Checked {len(axes)} route and access lines")


def check(world, city, shapes, data):
    plots, changed, source = replay(world, city, data)
    m = pc._Survey(plots, pc._Place(shapes, pc.landings(world, city)))
    audit = Audit(m, changed)
    print(f"Checking {m.gate.sum()} gates and {(~m.gate).sum()} fence spans")
    audit.boundaries()
    audit.entrances(shapes["parking"])
    audit.roads(world, city, source)
    if audit.observations:
        print("Review only", dict(audit.observations))
    if audit.failures:
        print("Conflicts", dict(audit.failures))
        return 1
    print("No conflicts")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(
            check(
                pb.read(pb.DATA / "world.json"),
                pb.read(pb.DATA / "city.json"),
                pb.read(pb.INFO / "plot_survey.json"),
                pb.read(pb.DATA / "plot_boundaries.json"),
            )
        )
    except (ValueError, TypeError, KeyError, IndexError, OSError, S.errors.GEOSException) as exc:
        sys.exit(f"Invalid boundary inputs: {exc}")
