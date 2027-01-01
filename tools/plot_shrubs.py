"""Move lilac and hazel clear of courtyard gates without removing any plants.

Run after plot_boundaries.py. The optional survey is the same input used
to build that file. --check compares the deterministic list of root moves.
"""
import argparse
import json
from pathlib import Path

import numpy as np
import shapely as S

if __package__:
    from . import plot_boundaries as pb, plot_conflicts as pc, check_plot_plan as audit
else:
    import plot_boundaries as pb
    import plot_conflicts as pc
    import check_plot_plan as audit


def entrances(world, city, plots):
    for plot in plots.values():
        for gate in plot.get("gates", []):
            a, b = pb.leaves(gate)
            width = abs(a - b)
            depth = 1.12 if width <= 1.65 else 4.25
            yield pc._box((a + b) * .5, pb.unit(b - a), width * .49, -depth, depth)
    yield from pb.doors(world, city)


def offsets():
    # A spiral avoids bias toward one compass direction. Quantise the final
    # planting site to a centimetre before testing it against the ground.
    points = np.arange(1, 1501)
    return np.sqrt(points) * .365 * np.exp(2.399963229728653j * points)


def grow(plan, survey):
    world = pb.read(pb.DATA / "world.json")
    city = pb.read(pb.DATA / "city.json")
    plots, _, _ = audit.replay(world, city, pb.read(plan))
    forms = pb.read(survey)
    trees = np.concatenate([np.fromfile(pb.DATA / (name + ".bin"), dtype="<f4").reshape(-1, 6)
                            for name in ("trees", "city_trees", "avenue_trees")]).astype(float)
    roots = trees[:, 0] + trees[:, 2] * 1j
    shrubs = np.flatnonzero(np.isin(trees[:, 3], (7, 9)))
    # Short trees have a trunk in the collision survey. These two species
    # are absent, allowing a full shrub to stand in front of a gate.
    crowns = np.clip(np.where(trees[:, 3] == 7, .85, 1.) * trees[:, 4], .35, 1.55)
    clear = S.STRtree(list(entrances(world, city, plots)))
    pts = S.points(trees[shrubs][:, [0, 2]])
    margin = .62 * crowns[shrubs]
    selected = clear.query(pts, predicate="dwithin", distance=margin)[0]
    targets = shrubs[np.unique(selected)]
    other = S.STRtree(S.points(np.delete(trees[:, [0, 2]], targets, axis=0)))
    fixed = S.STRtree([S.Polygon(p) for key in ("solid", "parking") for p in forms[key]])
    lines = S.STRtree([pb.as_shape(f.line) for name, row in plots.items() for f in pb.runs(name, row)])
    roads = S.STRtree([road for path, w, _ in pb.corridors(world, city) for road in pb.chopped(path, w)]
                      + [S.LineString([a, b]).buffer(w * .85) for a, b, w in pb.entries()])
    land = pb.Surface()
    radial = offsets()
    planted = np.zeros(len(targets), dtype=complex)
    result = []
    for k, i in enumerate(targets):
        old = roots[i]
        radius = crowns[i]
        site = None
        for start, end in ((0, 120), (120, 400), (400, len(radial))):
            q = np.round(old + radial[start:end], 2)
            points = S.points(q.real, q.imag)
            allowed = np.ones(len(q), dtype=bool)
            for tree, space in ((clear, radius + .2), (roads, radius + .1), (fixed, radius + .075),
                                (lines, .36 + .45 * radius), (other, .65 + radius)):
                allowed[tree.query(points, predicate="dwithin", distance=space)[0]] = False
            for j in np.flatnonzero(allowed):
                pos = q[j]
                if not land.check(pos) or (k and np.min(abs(planted[:k] - pos)) < .83 + radius):
                    continue
                route = pb.seg(old, pos)
                if start < 400 and (pb.hit(route, lines) or pb.hit(route, fixed)):
                    continue
                site = pos
                break
            if site is not None:
                break
        if site is None:
            raise ValueError(f"No planting site for {i} near {old}")
        planted[k] = site
        result.append([int(i), round(old.real, 4), round(old.imag, 4), int(trees[i, 3]),
                       float(site.real), float(site.imag)])
    shifts = np.abs(planted - roots[targets])
    print("Moved", len(result), "shrubs, median and max distances", np.percentile(shifts, [50, 100]).round(2))
    roots[targets] = planted
    updated = S.points(roots[shrubs].real, roots[shrubs].imag)
    if clear.query(updated, predicate="dwithin", distance=margin).size:
        raise ValueError("An entrance is still obstructed by shrubs")
    return result


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--check", action="store_true")
    cli.add_argument("--survey", type=Path, default=pb.INFO / "plot_survey.json")
    cli.add_argument("--plan", type=Path, default=pb.DATA / "plot_boundaries.json")
    cli.add_argument("--output", type=Path, default=pb.DATA / "plot_shrubs.json")
    args = cli.parse_args()
    buf = json.dumps(grow(args.plan, args.survey), separators=(",", ":")).encode("utf-8")
    if args.check:
        if buf != args.output.read_bytes():
            raise SystemExit("Regenerate " + str(args.output))
        print("Matched", args.output)
    else:
        args.output.write_bytes(buf)
        print("Wrote", args.output)
