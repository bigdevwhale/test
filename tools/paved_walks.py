"""Adapt the original footway guides to what is drawn on the ground.

After a street or land change run the game with -- shots=walkways, then
run this script. Only the baked routes and lateral limits ship to the player.
"""
from collections import Counter
from scipy.spatial import cKDTree
import argparse
import ast
import math
import struct
import zlib
import numpy as np
from scipy.ndimage import gaussian_filter1d, minimum_filter1d
import shapely
from shapely import LineString, STRtree

import footpaths as foot
from pedestrian_ground import DATA, Pavement

BUILD = DATA.parent / "build"
STEP = .435
PITCH = .23
LATERAL = np.arange(-26, 27)*PITCH
DELTAS = np.arange(-1, 2)
SAMPLE = .154
EDGE = .133
SWATH = 16


def crown(line, step):
    pts = np.asarray(line)
    length = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
    dist = np.linspace(0, length[-1], int(np.ceil(length[-1]/step))+1)

    def at(metres):
        return np.column_stack([np.interp(metres, length, part) for part in pts.T])
    tangent = foot.unit(at(dist+.83)-at(dist-.83))
    return at(dist), np.column_stack([-tangent[:, 1], tangent[:, 0]]), dist


class Roads:
    """Reject the unmarked centre of an active carriageway.

    A road-coloured sample often denotes an asphalt sidewalk, short drive,
    garage or square. Only reserve it as a road near a driving centreline.
    """
    def __init__(self):
        sections = [LineString(r["p"]) for r in foot.city["streets"]]
        self.axes = STRtree(sections)
        self.width = np.asarray([float(r['w'])*.5 for r in foot.city["streets"]])

    def verge(self, points):
        result = np.full(len(points), 30., np.float32)
        idx, dist = self.axes.query_nearest(shapely.points(points), max_distance=10.,
                                            all_matches=False, return_distance=True)
        result[idx[0]] = dist-self.width[idx[1]]
        return result


def survey(pavement, roads, q):
    """Cover, safe walking space and clearance from the kerb."""
    result = np.zeros((len(q), 4), np.float32)
    for start in range(0, len(q), 140000):
        stop = start+140000
        xy = q[start:stop]
        mat = pavement.mask(xy)
        cover = mat.max(axis=1)
        finish = mat[:, 1:].max(axis=1)
        good = cover>.48
        edge = np.zeros_like(cover)-20
        clear = np.zeros_like(cover, bool)
        if good.any():
            edge[good] = roads.verge(xy[good])
            # The central lanes and water are already excluded by clearance.
            # Do not let a wide roadside gap attract someone onto the asphalt.
            allow = good & ((edge>-.23)|(finish>.57))
            if allow.any():
                clear[allow] = foot.clearance(xy[allow], -.168)
        result[start:stop] = np.column_stack([cover, finish, clear, edge])
    return result


def columns(guides, pavement, roads, cache=None):
    if cache and cache.exists():
        pages = np.load(cache)
        return [pages[str(i)] for i in range(len(guides))]
    processed, todo, out = [], [], []

    def flush():
        data = survey(pavement, roads, np.vstack(todo))
        for segment in np.split(data, np.cumsum(processed)[:-1]):
            out.append(segment.reshape(-1, len(LATERAL), 4))
        todo.clear()
        processed.clear()

    for i, guide in enumerate(guides):
        q, normal, _ = crown(guide['p'], STEP)
        strip = (q[:, None]+normal[:, None]*LATERAL[None, :, None]).reshape(-1, 2)
        todo.append(strip)
        processed.append(len(strip))
        if sum(processed) >= 210000 or i==len(guides)-1:
            flush()
            if i>=len(guides)-1 or i%55<13:
                print("Probed", i+1, "of", len(guides), flush=True)
    if cache:
        np.savez_compressed(cache, **{str(i):p for i, p in enumerate(out)})
    return out


def runs(b):
    changes = np.diff(np.r_[False, b, False].astype(int))
    return zip(np.flatnonzero(changes>0), np.flatnonzero(changes<0))


def score(data, urban):
    cover, preferred, clear, edge = np.moveaxis(data, -1, 0)
    # Aim for the centre of a walk two people can share. A verge or lawn
    # remains a hard break, however long the detour would be.
    valid = (cover>.54)&(clear>.5)
    if urban:
        valid &= (edge>-.115)|(preferred>.55)
    border = np.where(valid, 1.-np.minimum(cover, .92), 1.18)
    penalty = (LATERAL[None, :]**2)*.049 + border*1.6
    penalty += (1.-preferred)*.173
    penalty += np.maximum(.0, .88-edge).clip(0, 1.89)*.33
    for radius, weight in [(1, 1.26), (2, .94), (3, .406), (4, .11), (5, .033)]:
        penalty += (np.roll(border, radius, axis=1)+np.roll(border, -radius, axis=1))*weight
    penalty[~valid] = np.inf
    return penalty


def fit(rows, guide):
    costs = score(rows, guide["street"])
    # A walker can take at most one lateral step in 43 cm of progress.
    # Moving from an outer to an inner sidewalk on opposite sides of a
    # hedge, or jumping a narrow island between columns, is impossible.
    n, m = costs.shape
    link = np.zeros((n, m), np.int8)
    dist = costs.copy()
    k = np.arange(m)
    to = (k[None, :]+DELTAS[:, None]).clip(0, m-1)
    cuts = [0]
    change = np.array([3.06, 0., 3.06])[:, None]
    for i in range(1, n):
        choices = dist[i-1, to]+change
        best = choices.argmin(axis=0)
        step_cost = choices[best, k]+costs[i]
        if np.isfinite(step_cost).any():
            dist[i] = step_cost
            link[i] = to[best, k]
        elif not np.isfinite(costs[i]).any() and not np.isfinite(costs[i-1]).any():
            continue
        else:
            cuts.append(i)
    xyz, normal, _ = crown(guide["p"], STEP)
    for start, stop in zip(cuts, cuts[1:]+[n]):
        if stop-start<24 or not np.isfinite(dist[stop-1]).any():
            continue
        offsets = np.zeros(stop-start)
        j = dist[stop-1].argmin()
        for i in range(stop-1, start-1, -1):
            offsets[i-start] = LATERAL[j]
            j = link[i, j]
        shift = gaussian_filter1d(offsets, 2.26, mode="nearest")
        settled = xyz[start:stop]+normal[start:stop]*shift[:, None]
        if np.abs(shift).max()>.03:
            settled = gaussian_filter1d(settled, .91, axis=0, mode="nearest")
        path = LineString(settled).simplify(.034)
        yield np.asarray(path.coords)


def candidates(guides, probes, retain_proven=False):
    result = []
    for i, (row, guide) in enumerate(zip(probes, guides)):
        if retain_proven:
            # Original centre and both lanes have already passed the full
            # game collision test. Use them unchanged on a continuous path.
            k = len(LATERAL)//2
            lanes = row[:, k-2:k+3] if guide["side"] else row[:, k:k+1]
            if np.all(lanes[:, :, 0]>.695) and np.all((lanes[:, :, 3]>-.10)|(lanes[:, :, 1]>.6)):
                origin = dict(guide, verified=True)
                result.append((i, origin, np.asarray(guide["p"])))
                continue
        for path in fit(row, guide):
            if len(path)>1:
                result.append((i, guide, path))
    return result

def collision_clear(points, radius=.435):
    near = foot.trunks.query(points, distance_upper_bound=1.)[0]
    free = near > (.721+radius-.408)
    hits = foot.obstacles.query(shapely.points(points), predicate='dwithin', distance=radius)[0]
    free[hits] = False
    return free


def stretches(rows, surface, roads, with_sides=True):
    """Probe the centre and extend outwards in 13 cm steps.

    A missed sample ends the strip. Isolated pixels on the next path
    therefore cannot be used to step across a flower bed when overtaking.
    """
    profiles, limits = [], []
    offsets = np.r_[0., np.arange(1, SWATH+1)*EDGE, -np.arange(1, SWATH+1)*EDGE]
    if not with_sides:
        offsets = np.array([0., .312, -.312, .518, -.518])
    qx, nx = [], []
    for key, guide, line in rows:
        center, normal, s = crown(line, SAMPLE)
        qx.append(center)
        nx.append(normal)
        limits.append(len(center))
        profiles.append((key, guide, line, s))
    packed = np.vstack(qx)
    normal = np.vstack(nx)
    # Stream cross-sections to keep the planner below a gigabyte, including
    # shapely's index of houses in the city and the terrain textures.
    width = np.zeros((len(packed), 2), np.float32)
    for begin in range(0, len(packed), 6000):
        end = begin+6000
        xy = (packed[begin:end, None, :]+normal[begin:end, None, :]*offsets[None, :, None]).reshape(-1, 2)
        mat = surface.mask(xy)
        cover = np.maximum(mat[:, 3], (mat[:, :3]/[1.16, 1., 1.17]).max(axis=1))
        valid = cover>.542
        good = valid.reshape(-1, len(offsets))
        # Reserve traffic along named streets. Do not select a lane of the
        # next road just because the material also resembles stone.
        idx = np.nonzero(valid & (mat[:, 1:].max(axis=1)<.54))[0]
        if len(idx):
            valid[idx] &= roads.verge(xy[idx])>-.13
        h, _ = foot.surface(xy)
        h = h.reshape(good.shape)
        good &= (np.abs(offsets)<.595) | (np.abs(h-h[:, :1]) <= np.maximum(.159, np.abs(offsets)*.28))
        if with_sides:
            left = np.logical_and.accumulate(good[:, 1:SWATH+1], axis=1).sum(axis=1)*EDGE
            right = np.logical_and.accumulate(good[:, SWATH+1:], axis=1).sum(axis=1)*EDGE
            width[begin:end] = np.maximum(.0, np.column_stack((left, right))-.123)
        else:
            width[begin:end] = np.where(good[:, 1:3], np.where(good[:, 3:5], .46, .22), .0)
        width[begin:end][~good[:, 0]] = -1.
    validated = np.ones((len(packed), 3), bool)
    for i, d in enumerate([0., .397, -.397]):
        xy = packed + normal*d
        validated[:, i] = foot.clearance(xy, -.196 if d else -.151)
        # Keep a proven alignment even beside street furniture when the
        # exact collision models are clear. A new wall or rail always wins.
        pos = 0
        for index, (_, guide, _, _) in enumerate(profiles):
            end = pos+limits[index]
            if guide.get('verified') and (not d or guide['side']):
                validated[pos:end, i] = collision_clear(xy[pos:end], .408)
            pos = end
        validated[:, i] &= surface.cover(xy)>.583
    split = np.cumsum(limits)[:-1]
    result = []
    for (key, guide, line, dist), center, n, edges, free in zip(
            profiles, qx, nx, np.split(width, split), np.split(validated, split)):
        for lane, d in enumerate([0., .397, -.397]):
            points = center+n*d
            y, _ = foot.surface(points)
            run = np.maximum(.07, np.linalg.norm(np.diff(points, axis=0), axis=1))
            safe = (np.abs(np.diff(y)) < .322*run) & (run > .069)
            free[1:, lane] &= safe
            free[:-1, lane] &= safe
        clear = free[:, 0] & (edges.min(axis=1)>=.0)
        # Keep a generous shoulder including both feet, but allow a very
        # short narrowing along a clean centre line.
        restrict = (edges.max(axis=1)<.125) | (edges.min(axis=1)<.005)
        for a, b in runs(restrict):
            if b-a>4:
                clear[a:b] = False
        for a, b in runs(clear):
            # Leave turning room near parked vehicles and unmarked roads.
            lo, hi = a+(5 if a else 0), b-(5 if b<len(center) else 0)
            if hi-lo<65:
                continue
            wide = free[lo:hi, 1:].all(axis=1)&(edges[lo:hi].min(axis=1)>.398)
            # Do not let a single brief narrowing make a long walk single
            # file. The lanes are still clear and meet the footprint test.
            wide |= free[lo:hi, 1:].all(axis=1)&(edges[lo:hi].min(axis=1)>.265)
            share = bool(wide.all())
            source_length = dist[hi-1]-dist[lo]
            minimum = 32. if guide['street'] else 18.5
            if source_length < minimum:
                continue
            shape = shapely.ops.substring(LineString(line), float(dist[lo]), float(dist[hi-1]))
            coords = np.round(shape.coords, 3)
            # Limit changes of available width to 47 cm per metre of
            # progress, using a conservative lower envelope in both directions.
            limits = edges[lo:hi].copy()
            if share:
                limits = np.maximum(.401, limits)
            limits = minimum_filter1d(limits, 5, mode="nearest", axis=0)
            t = np.arange(len(limits))[:, None]*(SAMPLE*.47)
            limits = np.minimum.accumulate(limits-t, axis=0)+t
            limits = np.minimum.accumulate((limits+t)[::-1], axis=0)[::-1]-t
            # The game's Curve2D is linear. Quantise conservatively at
            # four samples per metre, interpolating both margins at runtime.
            meters = np.linspace(.0, source_length, int(np.ceil(source_length/.26))+1)
            tab = np.column_stack([np.interp(meters, dist[lo:hi]-dist[lo], part) for part in limits.T])
            field = np.maximum(.0, np.floor(tab*100.)).astype(np.uint8)
            result.append(dict(guide=key, p=coords.tolist(), side=share,
                               street=bool(guide["street"]), edge=field))
    return result


def pack(records):
    buf = bytearray()
    buf.extend(struct.pack("<I", len(records)))
    for row in records:
        points = np.array(row['p'], '<f4')
        margin = row['edge']
        buf.extend(struct.pack('<HBBII', row['guide'], row['side'], row['street'], len(points), len(margin)))
        buf.extend(points.tobytes())
        buf.extend(margin.tobytes())
    return struct.pack('<4sI', b'PAV1', len(buf))+zlib.compress(buf, 9)


def stats(routes):
    lengths = [LineString(r['p']).length for r in routes]
    print("Baked", len(routes), "walks,", round(sum(lengths)), "metres,",
          sum(r['side'] for r in routes), "two way,",
          len({r['guide'] for r in routes}), "original guides")
    sizes = [round(s/(88. if r["side"] else 136.)) if r['street'] else
             round(s/(24. if r["side"] else 73.)) for r, s in zip(routes, lengths)]
    print("Seats for at least", sum(max(1, s) for s in sizes), "residents")


def extend(base, extra, original_count, surface):
    """Fill holes in the inhabited neighbourhoods, leaving lawns intact.

    Discard isolated rail sidings, long industrial drives and paths over
    the boundary of the town, even when their material is entirely gravel.
    """
    originals = [LineString(row["p"]) for row in base]
    keep = STRtree(originals)
    roads = Roads()
    houses = [h["rect"][:2] for h in foot.land["houses"]+foot.city["houses"] if h.get("rect")]
    dwellings = cKDTree(houses)
    lines = [LineString(row["p"]) for row in extra]
    candidates = []
    for i, line in enumerate(lines):
        if line.length<39. or line.length>482.:
            continue
        coords = np.array(line.coords)
        if np.linalg.norm(coords[0]-coords[-1])<min(21., line.length*.27):
            continue
        # The same yard should not acquire a second line beside the first
        # just because it had a broad paved entrance.
        if len(keep.query(line, predicate="dwithin", distance=2.57)):
            continue
        pts = foot.samples(line, 5.)
        curb = roads.verge(pts)
        if np.count_nonzero(curb < -.175):
            continue
        near = dwellings.query(pts)[0]
        if np.median(curb)>69. or np.median(near)>86. or np.max(np.minimum(near,curb))>86.:
            continue
        if np.median(curb)>31. and np.median(near)>39.:
            continue
        # A workshop yard or a broad gravel parking strip is not the
        # centre of a pedestrian route. Keep real narrow tracks near homes.
        cover = surface.mask(pts)
        paved = cover[:, [1,3]].max(axis=1)
        if (paved>.5).mean()<.36 and np.median(near)>31.:
            continue
        gentle = line.length/max(1.,np.linalg.norm(coords[0]-coords[-1]))
        if gentle>1.82:
            continue
        rank = (1.+.21*extra[i]["side"]+.37*paved.mean())*math.sqrt(min(198.,line.length))/gentle
        candidates.append((rank,i))

    # Prefer long, clear routes over short spurs into buildings. Keep
    # every district populated while reserving space near the busiest sights.
    already = STRtree(lines)
    taken = set()
    routes = list(base)
    traffic = Counter()

    def charge(line):
        return Counter((math.floor((x+50.)/112.),math.floor((y+50.)/112.))
                       for x,y in foot.samples(line, 14.))

    for line in originals:
        traffic.update(charge(line))
    for _, i in sorted(candidates, reverse=True):
        line = lines[i]
        if any(j in taken for j in already.query(line, predicate="dwithin", distance=4.82)):
            continue
        cost = charge(line)
        if any(traffic[cell]+value>24 for cell,value in cost.items()):
            continue
        taken.add(i)
        traffic.update(cost)
    for i in sorted(taken):
        row = dict(extra[i])
        row["guide"] += original_count
        routes.append(row)
    print("Selected", len(taken), "of", len(candidates), "secondary walks close to homes")
    return routes


def unpack(path):
    source = path.read_bytes()
    signature, size = struct.unpack_from('<4sI', source)
    assert signature == b'PAV1'
    raw = zlib.decompress(source[8:])
    assert len(raw) == size
    offset = 4
    walks = []
    for _ in range(struct.unpack_from('<I', raw)[0]):
        k, side, street, n, length = struct.unpack_from('<HBBII', raw, offset)
        offset += 12
        pts = np.frombuffer(raw, '<f4', n*2, offset).reshape(-1,2).astype(float)
        offset += 8*n
        margin = np.frombuffer(raw, np.uint8, length*2, offset).reshape(-1,2).copy()
        offset += 2*length
        walks.append(dict(guide=k, p=np.round(pts,3).tolist(), edge=margin,
                          side=bool(side), street=bool(street)))
    assert offset==size
    return walks


def plazas(surface):
    """16 m bitmaps for short, unscripted approaches next to shop windows
    and landmarks. These characters don't own a continuous walking route.
    Check a square metre around every stationary position as well.
    """
    pages = set()

    def zone(x, z, radius):
        for i in range(math.floor((x-radius)/16.), math.floor((x+radius)/16.)+1):
            for j in range(math.floor((z-radius)/16.), math.floor((z+radius)/16.)+1):
                pages.add((i, j))
    for a in foot.read(DATA/"places.json"):
        if len(a)>=5:
            zone(a[1], a[2], 11.)
    gd = (DATA.parent/"game/residents/places.gd").read_text(encoding="utf-8")
    for a in ast.literal_eval(gd.split('const PARK:=')[1].split(']]',1)[0]+']]'):
        zone(a[1], a[2], 11.)
    for a in foot.read(DATA/"yards.json")['items']:
        if a[0] in ('gazebo','workout'):
            zone(a[1], a[2], 11.+float(a[5])*.52)
    for a in foot.transport['stops']:
        zone(a[0], a[1], 10.)
    for a in foot.transport['crossings']:
        zone(a[0], a[1], 25.)
    tiles = np.asarray(sorted(pages))
    records = bytearray()
    grid = np.column_stack([np.tile(np.arange(64),64),np.repeat(np.arange(64),64)])*.25+.125
    for start in range(0,len(tiles),40):
        batch = tiles[start:start+40]
        points = (grid[None, :, :]+16*batch[:, None, :]).reshape(-1,2)
        hit = surface.mask(points)
        paved = (hit/[1.16,1.,1.17,1.]).max(axis=1)>.55
        for (u, v), bits in zip(batch, np.packbits(paved.reshape(len(batch),-1), axis=1, bitorder='little')):
            if not bits.any():
                continue
            records.extend(struct.pack('<hh',u,v))
            records.extend(bits.tobytes())
    return struct.pack('<4sI', b'PLZ1',len(records))+zlib.compress(records,9)


def check_margins(routes, pavement):
    """Sweep both lanes, their interior and both available passing margins.
    Protect against a tiny diagonal joint fitting between two cross-sections
    while the character moves forward. Keep an interpolated retreat."""
    total = 0
    for start in range(0,len(routes), 32):
        probes, data = [], []
        batch = routes[start:start+32]
        for row in batch:
            points, normals, s = crown(row['p'], .107)
            tab = row['edge']
            limits = np.column_stack([np.interp(s,np.linspace(0,s[-1],len(tab)),a*.01) for a in tab.T])
            # The maximum lateral excursion is 1.7 m (two friends talking).
            # Partial widths at slab junctions are handled the same way.
            parts = np.array([0., .195, .397, .634, .864, 1.094, 1.327, 1.551, 1.717])
            widths = np.minimum(limits[:, :, None],parts[None, None, :])
            useful = np.cumsum(widths>=parts[None,None,:],axis=2)
            steps = (np.arange(len(parts))[None,None,:] <= useful[:, :, -1:])
            steps[:, 1, 0] = False
            point, side, k = np.nonzero(steps)
            lane = widths[point, side, k]
            probes.append(points[point]+normals[point]*((1-2*side)*lane)[:,None])
            data.append((s, point, side, lane))
        whole = np.vstack(probes)
        mask = pavement.cover(whole).copy()
        # Collision geometry may reach across a clearly painted sidewalk
        # (cafe railings, parked cars, new construction). Protect the
        # complete walking area, including a companion's inner shoulder.
        mask[~collision_clear(whole, .389)] = .0
        for row, fields, coverage in zip(batch, data, np.split(mask,np.cumsum([len(x) for x in probes])[:-1])):
            s, point, side, lane = fields
            tab = row['edge']
            for trouble in np.flatnonzero(coverage<.539):
                am = lane[trouble]
                if am<=.001:
                    if coverage[trouble]<.5:
                        row['unsafe']=True
                    continue
                total += 1
                col = int(side[trouble])
                cap = max(.0,am-.154)
                off = s[point[trouble]]
                limits = cap+.423*np.maximum(.0,np.abs(np.linspace(0,s[-1],len(tab))-off)-.38)
                tab[:,col] = np.minimum(tab[:,col], np.floor(limits*100.))
                if cap<.4:
                    row["side"]=False
    print("Trimmed the edges at",total,"probes,",sum(r.get("unsafe",False) for r in routes),"unsafe routes")
    return [r for r in routes if not r.get("unsafe",False)]


def refine_joins(routes, surface):
    """Catch narrow seams between slabs on the outer lane of two-way
    paths. Recheck both lanes and margins before accepting a small bend."""
    fixed = 0
    lanes = np.array([0., .397, -.397])
    for row in routes:
        if not row['side']:
            continue
        centre, normal, s = crown(row['p'], .038)
        xy = centre[:, None] + normal[:, None]*lanes[None, :, None]
        hit = surface.mask(xy.reshape(-1, 2))
        # Two hard materials can each be below 50% at a painted joint.
        risk = hit.sum(axis=1).reshape(len(s),3).min(axis=1)
        if risk.min()>=.5:
            continue
        joint = s[np.argmin(risk)]
        pts = np.asarray(row['p'])
        knots = np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
        half = min(3.,joint,s[-1]-joint)
        if half<1.8:
            continue
        support = joint+np.linspace(-half,half,13)
        d = np.sort(np.r_[knots,support[np.abs(knots[:,None]-support).min(axis=0)>.022]])
        matches = np.column_stack([np.interp(d,knots,k) for k in pts.T])
        across = normal[np.argmin(risk)]
        weight = (1.+np.cos(np.minimum(1.,np.abs(d-joint)/half)*np.pi))*.5
        side = np.linspace(.0,s[-1],len(row['edge']))
        caps = np.floor(40.+38.*np.maximum(.0,np.abs(side-joint)-.9))
        edge = np.minimum(row['edge'],caps[:,None]).astype(np.uint8)
        for shift in [-.12,.12,-.20,.20,-.28,.28,-.35,.35]:
            adjusted = np.round(matches+shift*weight[:,None]*across,3).astype('<f4')
            trial = dict(row,p=adjusted.astype(float).tolist(),edge=edge)
            axis, right, dist = crown(trial['p'], .005)
            near = np.abs(dist-joint)<half+1.6
            spans = np.linspace(0, dist[-1],len(edge))
            limits = [np.interp(dist[near], spans, e*.01) for e in edge.T]
            offsets = np.column_stack([np.tile(lanes,(int(near.sum()),1)),limits[0],-limits[1]])
            queries = (axis[near,None]+right[near,None]*offsets[:,:,None]).reshape(-1,2)
            if surface.cover(queries).min()>=.504 and collision_clear(queries,.39).all():
                row.update(trial)
                fixed+=1
                break
    print("Adjustments at narrow pavement joints:", fixed)


def build(recompute=True, audit=False):
    import courtyard_walks
    if not (BUILD/"walk_floor.bin").is_file():
        raise SystemExit("Run -- shots=walkways to extract the actual paved meshes")
    root = BUILD/"pavements"
    root.mkdir(exist_ok=True)
    survey = Pavement()
    axes = Roads()
    old = foot.read(DATA/"footways.json")

    def lane_set(guides, stem, trusted):
        # The temporary probes are optional during development. A normal
        # invocation works from the source fixtures alone and always rebakes.
        file = root/(stem+".bin")
        if not recompute and file.exists():
            return unpack(file)
        readings = columns(guides, survey, axes)
        plans = candidates(guides, readings, trusted)
        del readings
        walks = stretches(plans, survey, axes)
        file.write_bytes(pack(walks))
        stats(walks)
        return unpack(file)

    base = lane_set(old, "main", True)
    options = courtyard_walks.guides(survey, base)
    local = lane_set(options, "local", False)
    merged = extend(base, local, len(old), survey)
    merged = check_margins(merged, survey)
    refine_joins(merged, survey)
    stats(merged)
    (root/"walk_sites.bin").write_bytes(plazas(survey))
    (root/"paved_walks.bin").write_bytes(pack(merged))
    if not audit:
        for name in ("paved_walks.bin","walk_sites.bin"):
            (DATA/name).write_bytes((root/name).read_bytes())


if __name__=="__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--resume", action="store_true", help="reuse the last complete route sets if the ground and guides are unchanged")
    cli.add_argument("--preview", action="store_true", help="write only into build/pavements")
    args = cli.parse_args()
    build(not args.resume, args.preview)
