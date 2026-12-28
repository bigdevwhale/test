"""Measure public Tatarstan courtyard plans in game coordinates.

Research utility only. The game reads the derived, metre-based layouts and
never loads PDF files. Use the plan's own legend for each yard. A colour or
mark often has different meanings in drawings from different contractors.
The map frame is +x east, +z south. A positive angle turns +x towards +z.
"""
from pathlib import Path
import math
import collections
import json

import numpy as np
import shapely as sh
from shapely import affinity as af


def hexcolour(col):
    if not col:
        return ""
    if len(col) == 1:
        col = col * 3
    return "".join("%02x" % min(255, max(0, round(c * 255))) for c in col)


def split_parts(geom):
    if geom.is_empty:
        return
    if geom.geom_type == "Polygon":
        yield geom
    elif hasattr(geom, "geoms"):
        for member in geom.geoms:
            yield from split_parts(member)


def no_holes(geom):
    """Split courtyards across a hole. Keep solid edges intact where possible."""
    for poly in split_parts(geom):
        if not poly.interiors:
            yield poly
            continue
        hole = sh.Polygon(poly.interiors[0]).representative_point()
        x0, y0, x1, y1 = poly.bounds
        a, b = sh.box(x0-1, y0-1, hole.x, y1+1), sh.box(hole.x, y0-1, x1+1, y1+1)
        for side in (a, b):
            for part in split_parts(poly.intersection(side)):
                yield from no_holes(part)


def polygons(geom, tolerance=.075, minarea=.11):
    if not geom.is_valid:
        geom = sh.make_valid(geom)
    geom = sh.set_precision(geom.simplify(tolerance), .01)
    out = []
    for poly in no_holes(geom):
        if poly.area < minarea:
            continue
        vertices = np.round(np.array(poly.exterior.coords[:-1]), 2).tolist()
        if len(vertices) < 3:
            continue
        out.append(vertices)
    return out


def bounds(poly):
    """Centre, long side, short side and long side angle of a rotated rectangle."""
    p = np.asarray(poly.minimum_rotated_rectangle.exterior.coords)[:4]
    axis = np.diff(p, axis=0)
    lengths = np.linalg.norm(axis, axis=1)
    j = int(lengths[1] > lengths[0])
    theta = (math.atan2(axis[j,1], axis[j,0]) + math.pi/2) % math.pi - math.pi/2
    return [*p.mean(axis=0), lengths[j], lengths[1-j], theta]


def frame(rect):
    x, z, w, d, angle = rect
    return af.rotate(sh.box(x-w*.5,z-d*.5,x+w*.5,z+d*.5), angle,
                     origin=(x,z), use_radians=True)


class Warp:
    """Least squares similarity or full affine. Coordinates are page points."""
    def __init__(self, source, target, affine=False):
        a = np.array(source, dtype=float)
        b = np.array(target, dtype=float)
        if len(a) < (3 if affine else 2) or a.shape != b.shape:
            raise ValueError("Provide two reference points, or three for an affine fit")
        ax = a - a.mean(axis=0)
        bx = b - b.mean(axis=0)
        if affine:
            self.matrix = np.linalg.lstsq(ax, bx, rcond=None)[0]
        else:
            c = float(np.sum(ax*bx) / np.sum(ax*ax))
            s = float((ax[:,0]@bx[:,1] - ax[:,1]@bx[:,0]) / np.sum(ax*ax))
            self.matrix = np.array([[c,s],[-s,c]])
        self.offset = b.mean(axis=0) - a.mean(axis=0) @ self.matrix
        self.scale = math.sqrt(abs(np.linalg.det(self.matrix)))
        self.residual = b - (a @ self.matrix + self.offset)
        self.rms = math.sqrt(float(np.sum(self.residual**2) / len(a)))

    def point(self, x, z):
        return (np.array((x,z)) @ self.matrix + self.offset).tolist()

    def vector(self, dx, dz):
        return (np.array((dx,dz)) @ self.matrix).tolist()

    def inverse(self, x, z):
        return ((np.array((x,z)) - self.offset) @ np.linalg.inv(self.matrix)).tolist()

    def angle(self, a):
        x,z = self.vector(math.cos(a), math.sin(a))
        return math.atan2(z,x)

    def geometry(self, shape):
        return af.affine_transform(shape, [*self.matrix.T.ravel(), *self.offset])


def _curve(p, q, r, s):
    t = np.linspace(.0, 1., 9).reshape((-1,1))
    m = np.stack([(1-t)**3, 3*t*(1-t)**2, 3*t*t*(1-t), t**3], axis=1)
    return np.sum(m * np.array([p,q,r,s]), axis=1).tolist()


def rings(paths):
    """Recover subpaths, including the paired triangles of AutoCAD PDF fills."""
    line = []
    for op in paths:
        verb = op[0]
        if verb == "re":
            a,b,c,d = op[1]
            yield [(a,b),(c,b),(c,d),(a,d),(a,b)]
            continue
        if verb == "qu":
            a,b,c,d = op[1]
            yield [a,b,d,c,a]
            continue
        if verb not in ("l","c"):
            continue
        first = op[1]
        if not line or line[-1] != first:
            if len(line) > 1:
                yield line
            line = [first]
        if verb == "c":
            line.extend([tuple(x) for x in _curve(*op[1:])[1:-1]])
        line.append(op[-1])
        if line[0] == line[-1] and len(line)>2:
            yield line
            line = []
    if len(line) > 1:
        yield line


class Drawing:
    def __init__(self, path, page=0, area=None, upright=False):
        import pymupdf
        with pymupdf.open(path) as doc:
            p = doc[page]
            self.size = (p.rect.width, p.rect.height)
            self.ops = p.get_cdrawings()
            self.rotation = p.rotation
            if upright and p.rotation:
                # Match get_pixmap() coordinates after the PDF page rotation.
                a,b,c,d,e,f = p.rotation_matrix
                def rotate(point):
                    x,y = point
                    return (a*x + c*y + e, b*x + d*y + f)
                def rect(r):
                    x,y = rotate(r[:2])
                    u,v = rotate(r[2:])
                    return min(x,u),min(y,v),max(x,u),max(y,v)
                def transform(op):
                    verb = op[0]
                    if verb=="re":
                        return (verb,rect(op[1]),*op[2:])
                    if verb=="qu":
                        return (verb,tuple(map(rotate,op[1])))
                    return (verb,*map(rotate,op[1:]))
                for op in self.ops:
                    op['rect'] = rect(op['rect'])
                    op['items'] = list(map(transform,op['items']))
        self.crop = sh.box(*area) if area else None
        self.colours = collections.defaultdict(list)
        self.lines = collections.defaultdict(list)
        for op in self.ops:
            fill = hexcolour(op.get("fill"))
            if fill:
                self.colours[fill].append(op)
            line = hexcolour(op.get("color"))
            if line:
                self.lines[line].append(op)

    def geom(self, colour, minarea=0., join=.08):
        pieces = []
        for op in self.colours[colour]:
            rings_in_op = []
            for path in rings(op["items"]):
                if len(path) < 3:
                    continue
                poly = sh.Polygon(path)
                if not poly.is_valid:
                    poly = sh.make_valid(poly)
                if poly.area > .0001:
                    rings_in_op.extend(split_parts(poly))
            # The even-odd rule applies to *one fill command*. This matters
            # for ring roads and planted islands whose outlines are nested.
            if op.get("even_odd") and len(rings_in_op)>1:
                geom = rings_in_op[0]
                for part in rings_in_op[1:]:
                    geom = sh.symmetric_difference(geom,part)
                pieces.extend(split_parts(geom))
            else:
                pieces.extend(rings_in_op)
        if not pieces:
            return sh.Polygon()
        obj = sh.union_all(pieces)
        if join:
            obj = obj.buffer(join, join_style=2).buffer(-join, join_style=2)
        if self.crop is not None:
            obj = obj.intersection(self.crop)
        if minarea:
            obj = sh.union_all([p for p in split_parts(obj) if p.area >= minarea])
        return obj

    def pieces(self, colour, minarea=0., join=.08):
        return sorted(split_parts(self.geom(colour,minarea,join)),key=lambda p:p.centroid.x)

    def linestrings(self, colour, width=None):
        for op in self.lines[colour]:
            if width is not None and abs((op.get("width") or 0.)-width)>.001:
                continue
            for path in rings(op["items"]):
                if len(path)<2:
                    continue
                line = sh.LineString(path)
                if self.crop is None or self.crop.covers(line.centroid):
                    yield line

    def centres(self, colour, width=None, count=None):
        for op in self.lines[colour]:
            if width is not None and abs((op.get("width") or 0.)-width)>.001:
                continue
            if count is not None and len(op["items"])!=count:
                continue
            x0,y0,x1,y1=op["rect"]
            p = ((x0+x1)*.5, (y0+y1)*.5)
            if self.crop is None or self.crop.covers(sh.Point(*p)):
                yield p


class LocalWarp:
    """Align the page to the game footprints, retaining local rotations.

    Fit all centres first, then match the corners of the enclosing rectangles.
    The spline handles small differences between the plotted survey and OSM.
    Set scale on drawings with a single building to use real page dimensions.
    """
    def __init__(self, blocks, rects, smooth=9., rotation=None, scale=None):
        from scipy.interpolate import RBFInterpolator
        src = np.array([bounds(b)[:2]for b in blocks])
        dst = np.array([r[:2]for r in rects])
        if rotation is None:
            reg = Warp(src, dst)
            rotation = reg.angle(0.)
        points, targets = [], []
        c,s = math.cos(rotation),math.sin(rotation)
        for block,rect in zip(blocks, rects):
            first = block.minimum_rotated_rectangle
            second = frame(rect)
            a = np.asarray(sh.orient_polygons(first).exterior.coords)[:4]
            b = np.asarray(sh.orient_polygons(second).exterior.coords)[:4]
            u = (a - a.mean(axis=0)) @ np.array([[c,s],[-s,c]])
            v = b - b.mean(axis=0)
            j = min(range(4),key=lambda j:float(np.sum((u-np.roll(v,j,0))**2)))
            aligned = np.roll(b, j, 0)
            if scale is not None:
                aligned = u*scale + b.mean(axis=0)
            # Corners alone allow a nearby building to distort the centre
            # of a much longer facade. Add controls along both elevations.
            for k in range(4):
                stop = (k+1)%4
                count = max(1,math.ceil(np.linalg.norm(aligned[stop]-aligned[k])/13.))
                for q in range(count):
                    t = q/count
                    points.append(a[k]*(1-t)+a[stop]*t)
                    targets.append(aligned[k]*(1-t)+aligned[stop]*t)
        self.base = Warp(points, targets)
        self.rms = self.base.rms
        self.scale = self.base.scale
        self.delta = RBFInterpolator(np.array(points), self.base.residual, smoothing=smooth)
        self.errors = np.array(targets)-self.transform(np.array(points))

    def transform(self, points):
        return points @ self.base.matrix + self.base.offset + self.delta(points)

    def geometry(self, shape, step=4.8):
        if shape.is_empty:
            return shape
        return sh.transform(sh.segmentize(shape,step/self.scale), self.transform)

    def point(self, x, z):
        return self.transform(np.array([[x,z]]))[0].tolist()

    def angle(self, a, point=None):
        if point is None:
            return self.base.angle(a)
        u = np.array([math.cos(a),math.sin(a)])
        b,c = self.transform(np.array([point-u,point+u]))
        return math.atan2(c[1]-b[1],c[0]-b[0])


def game_houses(root=Path("data")):
    """Keep resource use small while reading large worlds."""
    result = {}
    for filename in ("world.json","city.json"):
        houses = json.loads((root / filename).read_bytes())["houses"]
        for b in houses:
            result[b["id"]] = b
    return result


def page_rectangles(drawing, colour, long, short, width=None):
    """Identify outlines in page units, useful for bay and bench symbols."""
    for line in drawing.linestrings(colour,width):
        if not line.is_ring or not 4 <= len(line.coords) <= 7:
            continue
        if not 1.8*sum([long[0],short[0]]) < line.length < 2.2*sum([long[1],short[1]]):
            continue
        poly = sh.Polygon(line.coords)
        if not poly.is_valid or poly.area < .1:
            continue
        u,v,w,d,a = bounds(poly)
        if long[0] <= w <= long[1] and short[0] <= d <= short[1] and poly.area>.9*w*d:
            yield poly
