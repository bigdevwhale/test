"""Sample the visible walking surface in local X/Z metres.

Unlike world.on, this includes filtered 1/2 m terrain masks, fine maps of
the shores, alleys and grounds, the frontages on Lenina, and *meshed*
roadside walks. The building and traffic clearance tests live in footpaths.
"""
from functools import lru_cache
from pathlib import Path
import struct
import zlib

import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree

DATA = Path(__file__).resolve().parents[1] / "data"


def smooth(a, b, t):
    x = ((t - a)/(b - a)).clip(0, 1)
    return x*x*(3. - 2.*x)


def street_sections(tags=(17, 20)):
    """Instance extents in game/districts.gd (shared orientation, unit planes)."""
    source = (DATA/"districts.bin").read_bytes()
    buf = zlib.decompress(source[4:])
    magic, _, tiles = struct.unpack_from("<4sII", buf)
    assert magic in (b"LGR2", b"LGR3")
    off = 12
    for _ in range(tiles):
        n, m = struct.unpack_from("<II", buf, off)
        off += 8 + n*56 + m*4
    chunks, = struct.unpack_from("<I", buf, off)
    off += 4
    for _ in range(chunks):
        tag, n = struct.unpack_from("<II", buf, off)
        off += 8
        stride = 16 if magic == b"LGR3" and tag in (10, 11, 12, 13, 21, 22) else 12
        if tag in tags:
            yield np.frombuffer(buf, '<f4', n*12, off).reshape(-1, 12)
        off += n*stride*4
    assert off + 4 + 16*struct.unpack_from("<I", buf, off)[0] == len(buf)


def lenina(main):
    # game/streets/avenues_footways.gd. Omit 1.5 m strips at road openings.
    c, s = np.cos(.8172), np.sin(.8172)
    for sign in (-1, 1):
        for i in range(-138, 251):
            u = (i+.5)*1.5
            if sign > 0:
                inner = 49.1
                edge = 53.95 if 284 < u < 320 else 53.05 if u > 340 else 52.35
            elif 281 < u < 322 or u > 334:
                inner, edge = 49.1, 54.3 if u < 322 else 52.35
            else:
                inner, edge = 47.7 if u < 70 else 48.6, 51.55

            def point(d, v):
                y = v*sign - 133
                return 41.03+c*d+s*y, 768.33-s*d+c*y
            if any(main[int(z+1250), int(x+1100), 0] > .42*255 for x, z in
                   (point(d, v) for d in (u-.75, u, u+.75) for v in (inner+.6, edge-.8))):
                continue
            x, z = point(u, (inner+edge)*.5)
            yield c*1.5, 0, s*(edge-inner), x, 0, 1, 0, 0, -s*1.5, 0, c*(edge-inner), z


def tex(image, u, v, count=3):
    return np.column_stack([map_coordinates(image[:, :, ch], (v-.5, u-.5),
                            order=1, output=np.float32, mode="nearest")
                            for ch in range(count)])/255.


class Pavement:
    def __init__(self):
        def read(name):
            return np.asarray(Image.open(DATA/(name+".bin")))
        self.base = read("splat1")
        self.rim = read("city_splat1")
        self.patches = [
            (read("shore_surface"), 316, -180, 4, "shore"),
            (read("linden"), -164, -66, 8, "court"),
            (read("park_family"), -52, -392, 8, "family"),
            (read("park_surface"), 126, -240, 8, "park")]
        self.file = (DATA/"grounds.bin").read_bytes()
        magic, span, scale, n = struct.unpack_from("<4sHHI", self.file)
        assert magic == b"YRD1" and (span, scale) == (48, 6)
        self.pages = {(i, j):(offset, count) for i, j, offset, count in
                      struct.iter_unpack("<hhII", self.file[12:12+12*n])}
        slab = np.vstack([*street_sections(), list(lenina(self.base))]).astype(float)
        self.p = slab[:, [3, 11]]
        self.tree = cKDTree(self.p)
        m = slab[:, [0, 2, 8, 10]].reshape(-1, 2, 2)
        self.tf = np.linalg.inv(m)
        self.radius = np.linalg.norm(m.reshape(-1, 4), axis=1)*.5+.002
        self.max_radius = max(self.radius)

        # The hand-built precincts use individual sloping meshes. Compute
        # actual polygons in small islands: off-terrain stairs, or the other
        # storey of a bridge, are not a garden walk.
        self.squares = []
        path = DATA.parent/"build"/"walk_floor.bin"
        if path.exists():
            import shapely
            from scipy.ndimage import map_coordinates
            tri = np.fromfile(path, '<f4').reshape(-1, 3, 3)
            x, y, z = tri.mean(axis=1).T
            terrain = np.fromfile(DATA/"height.bin", "<f4").reshape(1101, 1301)
            h = map_coordinates(terrain, ((z+1250)*.5, (x+1100)*.5), order=1)
            select = (x > -1100)&(x < 1500)&(z > -1250)&(z < 950)&(y > h-.048)&(y < h+.331)
            floors = tri[select][:, :, [0, 2]]
            labels = np.floor(floors.mean(axis=1)/144).astype(np.int32)
            ids = labels[:, 0]*1000+labels[:, 1]
            for k in np.unique(ids):
                parts = shapely.polygons(floors[ids == k])
                shape = shapely.union_all(parts, grid_size=.002)
                shapely.prepare(shape)
                self.squares.append((shape.bounds, shape))

    def squares_at(self, xy):
        import shapely
        x, z = xy.T
        hit = np.zeros(len(x), bool)
        for (u, v, r, b), geom in self.squares:
            candidates = (x>=u)&(x<=r)&(z>=v)&(z<=b)
            if np.any(candidates):
                hit[candidates] |= shapely.intersects_xy(geom, x[candidates], z[candidates])
        return hit

    @lru_cache(maxsize=94)
    def plot(self, i, j):
        off, size = self.pages[(i, j)]
        raw = zlib.decompress(self.file[off:off+size])
        return np.frombuffer(raw, np.uint8).reshape(292, 292, 4)

    def mesh(self, xy):
        # Check both sides of joints, including the last millimetres of two
        # adjacent panels. A nearest-centre test misses the bends.
        distance, indices = self.tree.query(xy, k=6, distance_upper_bound=self.max_radius)
        ii, jj = np.nonzero(np.isfinite(distance))
        tags = indices[ii, jj]
        local = np.einsum("ijk,ik->ij", self.tf[tags], xy[ii] - self.p[tags])
        hit = np.zeros(len(xy), bool)
        hit[ii[(np.abs(local) <= .50005).all(axis=1)]] = True
        return hit

    def court(self, xy, rgb):
        ij = np.floor(xy/48).astype(np.int32)
        ids = ij[:, 0]*1024 + ij[:, 1]
        order = np.argsort(ids, kind="stable")
        ends = np.flatnonzero(np.diff(ids[order]))+1
        for group in np.split(order, ends):
            i, j = ij[group[0]]
            if (i, j) not in self.pages:
                continue
            u, v = ((xy[group]-[i*48, j*48])*6+2).T
            value = tex(self.plot(i, j), u, v, 4)
            # Premultiplied RGBA. Bright green is a sealed passage, while
            # gravel and rubber occupy multiple channels.
            mix = smooth(.40, .60, value[:, 3:])
            rgb[group] = rgb[group]*(1.-mix)+mix*value[:, :3]/value[:, 3:].clip(.001)

    def mask(self, xy):
        if not len(xy):
            return np.empty((0, 4), np.float32)
        if len(xy) > 180000:
            return np.vstack([self.mask(xy[i:i+180000]) for i in range(0, len(xy), 180000)])
        x, z = xy.T
        core = (x >= -1100)&(x < 1500)&(z >= -1250)&(z < 950)
        rgb = np.empty((len(xy), 3), np.float32)
        rgb[core] = tex(self.base, x[core]+1100, z[core]+1250)
        rgb[~core] = tex(self.rim, (x[~core]+3100)*.5, (z[~core]+1850)*.5)
        for img, left, top, res, name in self.patches:
            u, v = (x-left)*res, (z-top)*res
            inside = (u>0)&(v>0)&(u<img.shape[1])&(v<img.shape[0])
            if not np.any(inside):
                continue
            u, v = u[inside], v[inside]
            patch = tex(img, u, v)
            w = smooth(.5, 4., np.minimum.reduce([u, v, img.shape[1]-u, img.shape[0]-v])/res)
            if name == "shore":
                w = patch[:, 1]
            elif name == "park":
                w *= 1.-smooth(-133., -104., z[inside])*smooth(291., 319., x[inside])
            if name == "court":
                rgb[inside] = rgb[inside]*(1.-w[:, None])+patch*w[:, None]
            else:
                rgb[inside, 1] = rgb[inside, 1]*(1.-w)+patch[:, 0]*w
        self.court(xy, rgb)
        # Exact straight edges at the flowerbeds along the starting alley.
        a = (x-394.1)*.731 + (z-198.1)*.682
        b = (z-198.1)*.731 - (x-394.1)*.682
        lane = np.abs(np.abs(a)-7.50)
        w = smooth(25., 29., b)*(1.-smooth(211., 216., b))*(1.-smooth(3.35, 4., lane))
        rgb[:, 1] = np.maximum(rgb[:, 1]*(1.-w)+(1.-smooth(1.95, 2.01, lane))*w,
                              1.-smooth(7.10, 7.22, np.hypot(x-593., z-66.)))
        return np.column_stack([rgb, self.mesh(xy) | self.squares_at(xy)])

    def cover(self, xy):
        return self.mask(xy).max(axis=1)
