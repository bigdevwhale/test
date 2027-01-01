"""Move obstructing street lights along their verges after the plot and planting passes."""

import argparse
import cmath
from functools import lru_cache
import json
import numpy as np
import shapely as S

if __package__:
    from . import check_plot_plan as review
else:
    import check_plot_plan as review
pb, pc = review.pb, review.pc


def foliage():
    f = np.concatenate(
        [
            np.fromfile(pb.DATA / name, "<f4").reshape(-1, 6)
            for name in ("trees.bin", "city_trees.bin", "avenue_trees.bin")
        ]
    )
    for i, x, z, k, nx, nz in pb.read(pb.DATA / "plot_shrubs.json"):
        if f[i, 3] != k or abs(complex(f[i, 0] - x, f[i, 2] - z)) > 0.001:
            raise ValueError("rebuild plot_shrubs")
        f[i, 0], f[i, 2] = nx, nz
    # Match the roadside trees from plot_plan.gd in single precision.
    for x, z, k, nx, nz in (
        (3797.80, 846.20, 4, 3796.91, 841.75),
        (2260.72, -627.91, 5, 2257.51, -630.19),
        (2141.89, -117.97, 6, 2141.71, -115.19),
        (3228.11, 562.61, 6, 3234.19, 557.71),
    ):
        (i,) = np.flatnonzero((f[:, 0] == x) & (f[:, 2] == z) & (f[:, 3] == k))
        f[i, 0], f[i, 2] = nx, nz
    return S.STRtree(S.points(f[:, [0, 2]]))


@lru_cache(maxsize=1)
def terrain():
    return (
        (-3100, -1850, 4, np.fromfile(pb.DATA / "city_h.bin", "<f4").reshape(1751, 2101)),
        (-1100, -1250, 2, np.fromfile(pb.DATA / "height.bin", "<f4").reshape(1101, 1301)),
    )


def surfaces(points):
    """Bilinear height on the two grids used by World.ground."""
    out = np.full(len(points), np.nan)
    for x, z, unit, heights in terrain():
        nx = (points.real - x) / unit
        nz = (points.imag - z) / unit
        valid = (nx >= 0) & (nz >= 0) & (nx <= heights.shape[1] - 1) & (nz <= heights.shape[0] - 1)
        ix = np.minimum(nx[valid].astype(int), heights.shape[1] - 2)
        iz = np.minimum(nz[valid].astype(int), heights.shape[0] - 2)
        u = nx[valid] - ix
        v = nz[valid] - iz
        out[valid] = (1 - v) * (heights[iz, ix] * (1 - u) + heights[iz, ix + 1] * u) + v * (
            heights[iz + 1, ix] * (1 - u) + heights[iz + 1, ix + 1] * u
        )
    return out


def relocate(world, city, shape, data):
    tables = [world["lamps"], city["lamps"]]
    plots, _, _ = review.replay(world, city, data)
    m = pc._Survey(plots, pc._Place(shape, pc.landings(world, city)))
    pinch = []
    keep = []
    for i in np.flatnonzero(m.gate):
        p, u, w = m.mid[i], m.unit[i], m.length[i]
        narrow = w < 1.65
        d = 2.1 if narrow else 4.75
        pinch.append(pc._box(p, u, 0.65 if narrow else 1.17, -d, d))
        keep.append(pc._box(p, u, w * 0.5 + 0.53, -d - 0.6, d + 0.6))
    for p, u, w in pc._doors(plots):
        pinch.append(pc._box(p, u, 1.17, -0.1, 5.75))
        keep.append(pc._box(p, u, w * 0.5 + 0.55, -0.3, 6.35))
    keys = [(table, i) for table, lamps in enumerate(tables) for i in range(len(lamps))]
    points = np.array([complex(*tables[t][i][:2]) for t, i in keys])
    lamps = S.STRtree(S.points(np.c_[points.real, points.imag]))
    hits = np.unique(lamps.query(pinch, predicate="intersects")[1])
    print(
        "Screened",
        len(points),
        "lamps at",
        int(m.gate.sum()),
        "gates and",
        len(pinch) - int(m.gate.sum()),
        "garage bays;",
        len(hits),
        "obstacles",
    )
    trees = foliage()
    barriers = [
        (S.STRtree(keep), 0.01),
        (m.tree, 0.44),
        (m.place.obstacles, 0.8),
        (trees, 1.46),
        (S.STRtree([S.Polygon(p) for p in shape["parking"]]), 0.82),
    ]
    roads = list(pb.corridors(world, city))
    ways = S.STRtree([line for line, w, k in roads])
    margins = np.array([w + 0.24 for _, w, _kind in roads])
    # Positive x points away from the lampshade, across the shoulder.
    # Prefer sliding along the verge to a transverse change.
    grid = np.array(
        [
            complex(x, s * y)
            for y in np.arange(0.75, 7.6, 0.25)
            for s in (-1, 1)
            for x in (0.0, 0.20, 0.42, 0.67, 0.95, -0.20, -0.42)
        ]
    )
    moves = []
    failed = []
    trial = []
    for j in hits:
        a, b = keys[j]
        x, z, angle, _ = tables[a][b]
        p = points[j]
        new = np.round(p + cmath.exp(-1j * angle) * grid, 2)
        pts = S.points(np.c_[new.real, new.imag])
        costs = abs(grid) + abs(grid.real) * 3.0
        # Apply all tests in local order to avoid depending on index traversal.
        for blockers, clear in barriers:
            costs[blockers.query(pts, predicate="dwithin", distance=clear)[0]] = np.inf
        ia, ib = lamps.query(pts, predicate="dwithin", distance=9.0)
        costs[ia[ib != j]] = np.inf
        if trial:
            costs[np.min(abs(new[:, None] - np.array(trial)), axis=1) < 9.0] = np.inf
        ii = ways.query(lamps.geometries[j], predicate="dwithin", distance=22.0)
        for k in sorted(ii):
            line = ways.geometries[k]
            old = line.distance(lamps.geometries[j])
            # Keep the new centre 21–24 cm outside the lane or walk.
            target = np.clip(old - 0.03, margins[k] - 0.03, margins[k])
            distances = S.distance(pts, line)
            costs[distances < target] = np.inf
            if old < 6.5:
                costs += 0.22 * abs(distances - old)
        dz = abs(surfaces(new) - surfaces(np.array([p]))[0])
        costs[(dz > 0.18 * abs(grid) + 0.07) | ~np.isfinite(dz)] = np.inf
        costs += np.nan_to_num(dz) * 2.0
        if not np.any(np.isfinite(costs)):
            failed.append((a, b, x, z))
            continue
        dest = new[np.argmin(costs)]
        trial.append(dest)
        moves.append([a, b, x, z, float(dest.real), float(dest.imag)])
    if failed:
        raise ValueError(f"No clear verge for {failed}")
    print("Moved", len(moves), "on the same roadside")
    return moves


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    destination = pb.DATA / "plot_lamps.json"
    moves = relocate(
        pb.read(pb.DATA / "world.json"),
        pb.read(pb.DATA / "city.json"),
        pb.read(pb.INFO / "plot_survey.json"),
        pb.read(pb.DATA / "plot_boundaries.json"),
    )
    if args.check:
        if moves != pb.read(destination):
            raise SystemExit("plot_lamps is out of date")
    else:
        destination.write_text(json.dumps(moves, separators=(",", ":")) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
