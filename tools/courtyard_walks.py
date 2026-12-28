"""Find unused walks in paved courtyards, parks and along local streets.

This is an offline source of *guides*, never a paint operation. The final
survey in paved_walks.py checks each guide against live geometry, terrain,
housing, traffic, planted beds and every previously selected lane.
"""
from collections import defaultdict
import cv2
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
import shapely
from shapely import LineString, STRtree
from skimage.morphology import skeletonize
import footpaths as foot

X0, Z0 = -2170, -728
X1, Z1 = 3140, 4260
PPM = 2


def pixels(xy):
    return np.round((np.asarray(xy)-[X0, Z0])*PPM-.5).astype(np.int32)


def atlas(survey, reserved):
    # Half-metre sheet for finding potential centrelines. Narrow streets,
    # house aprons, lawns and garages must still pass the full-size survey.
    sheet = np.zeros(((Z1-Z0)*PPM, (X1-X0)*PPM), np.uint8)

    def paste(image, left, top, res, layer, alpha=None):
        shape = np.array([image.shape[1], image.shape[0]])
        corner = np.array([left-X0, top-Z0])
        lo = np.maximum(0, -corner*res).astype(int)
        hi = np.minimum(shape, (np.array([X1-X0, Z1-Z0])-corner)*res).astype(int)
        if (hi<=lo).any():
            return
        x, y = ((corner+lo/res)*PPM).astype(int).tolist()
        u, v = ((corner+hi/res)*PPM).astype(int).tolist()
        dest = sheet[y:v, x:u]
        src = image[lo[1]:hi[1], lo[0]:hi[0]]
        values = cv2.resize(layer(src), (u-x, v-y), interpolation=cv2.INTER_LINEAR)
        if alpha is None:
            dest[:] = values
        else:
            local = cv2.resize(alpha(src), (u-x, v-y), interpolation=cv2.INTER_LINEAR)
            np.copyto(dest, values, where=(local>115))

    def footway(rgb):
        return np.maximum(rgb[:, :, 1], rgb[:, :, 2])

    def tiles(rgb):
        return rgb[:, :, 0]

    def channel(rgb):
        return rgb[:, :, 1]

    paste(survey.rim, -3100, -1850, .5, footway)
    paste(survey.base, -1100, -1250, 1, footway)
    for page, l, t, scale, name in survey.patches:
        paste(page, l, t, scale, footway if name=="court" else tiles, channel if name=="shore" else None)
    for i, j in survey.pages:
        if i*48+48<X0 or j*48+48<Z0 or i*48>=X1 or j*48>=Z1:
            continue
        page = survey.plot(i, j)[2:-2, 2:-2]
        paste(page, i*48, j*48, 6, footway, lambda p:p[:, :, 3])
    corner = np.array([[-.5, -.5], [.5, -.5], [.5, .5], [-.5, .5]])
    slabs = survey.p[:, None, :]+np.einsum('ijk,nk->inj', np.linalg.inv(survey.tf), corner)
    for poly in pixels(slabs):
        cv2.fillConvexPoly(sheet, poly, 255)
    for _, geom in survey.squares:
        for poly in shapely.get_parts(geom):
            if not isinstance(poly, shapely.Polygon):
                continue
            rings = [pixels(poly.exterior.coords)]+[pixels(ring.coords) for ring in poly.interiors]
            cv2.fillPoly(sheet, rings, 255)
    for rec in foot.city["streets"]:
        cv2.polylines(sheet, [pixels(rec["p"])], False, 0, max(1, round(float(rec["w"])*PPM)-1))
    for water in foot.land["water"]:
        cv2.fillPoly(sheet, [pixels(water["poly"])], 0)
    # Reserve open space beside existing routes. No parallel replicas and
    # no accidental meetings at the ends of two neighbouring walks.
    for path in reserved:
        cv2.polylines(sheet, [pixels(path["p"])], False, 0, 6*PPM)
    return sheet


def centre_points(sheet):
    # Tiled thinning with overlapping margins prevents false bends where
    # long walks cross a tile boundary. A candidate is refined below.
    chunks = []
    size, overlap = 1270, 55
    for j in range(0, sheet.shape[0], size):
        for i in range(0, sheet.shape[1], size):
            x0, y0 = max(i-overlap, 0), max(j-overlap, 0)
            a = sheet[y0:j+size+overlap, x0:i+size+overlap]
            if not np.any(a>127):
                continue
            center = skeletonize(a>127)
            y, x = np.where(center[(j-y0):(j-y0+size), (i-x0):(i-x0+size)])
            chunks.append(np.column_stack([x+i, y+j]))
    return np.vstack(chunks)


def paths(points):
    """Trace through junctions in the straightest direction available."""
    graph = defaultdict(list)
    for i, j in cKDTree(points).query_pairs(1.43, output_type="ndarray"):
        graph[i].append(j)
        graph[j].append(i)
    used = set()

    def extend(run):
        while True:
            here = run[-1]
            options = [j for j in graph[here] if j not in used]
            if not options:
                return
            if len(options)>1 and len(run)>1:
                last = points[here]-points[run[-min(len(run), 7)]]
                ahead = points[options]-points[here]
                score = (ahead@last)/np.linalg.norm(ahead, axis=1)
                best = options[int(score.argmax())]
            else:
                best = options[0]
            used.add(best)
            run.append(best)

    for k in sorted(graph, key=lambda a:(len(graph[a]), a)):
        if k in used:
            continue
        chain = [k]
        used.add(k)
        extend(chain)
        chain.reverse()
        extend(chain)
        if len(chain)>43:
            yield np.array(chain)


def guides(survey, reserved):
    nearest = STRtree([LineString(r['p']) for r in reserved])
    sheet = atlas(survey, reserved)
    xy = centre_points(sheet)
    del sheet
    result = []
    for chain in paths(xy):
        pts = (xy[chain]+.5)/PPM+[X0, Z0]
        xy0 = gaussian_filter1d(pts, 2.71, axis=0, mode="nearest")
        # A skeleton sometimes turns a tight corner around a tree pit.
        # Split these, leaving room for the shoulders and any pram.
        t = foot.unit(np.gradient(xy0, axis=0))
        safe = np.ones(len(xy0), bool)
        safe[3:-3] = (t[:-6]*t[6:]).sum(axis=1)>.689
        for a, b in foot.runs(safe):
            if b-a<52:
                continue
            line = LineString(xy0[a:b]).simplify(.11)
            if line.length<34.:
                continue
            if line.distance(nearest.geometries[nearest.nearest(line)])<1.46:
                continue
            result.append(dict(p=np.round(line.coords, 3).tolist(), side=True, street=True))
    return sorted(result, key=lambda r:(r["p"][0], r["p"][-1]))
