"""Bake car guidance from the same local survey, road corrections and terrain as the game.

Run python tools/car_route.py from the project. Nothing fetched at build time or at runtime.
A crossing connects only when both roads share a source node. Clipping a blocked stretch
creates dead ends, never a link across a courtyard, railway, pond or other obstacle.
"""
from pathlib import Path
from math import cos, sin
from struct import pack
import argparse
import ast
import json
import zlib

import networkx as nx
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
import shapely as shp

from geodesy import KX, KZ, LAT, LON
import lane_axes
import osipenko
import photo_tolstogo
import photo_vahitova
import road_grade
import gorky_carriageway

ROOT = Path(__file__).resolve().parents[1]
D = ROOT / 'data'
WIDTH = dict(secondary=9.5, tertiary=8.5, residential=5.8, service=4.8,
             unclassified=7, living_street=5.4, road=5)
ONE, LOCAL, CIRCLE, NO_RETURN = 1, 2, 4, 8
ORIGIN = complex(-3100, -1850)
SIZE = complex(8400, 7000)
CLEARANCE = 1.069  # CarContacts.WIDTH plus clearance from either edge


def read(name):
    return json.loads((D / (name + '.json')).read_bytes())


def surveyed(city, world):
    """Use broad road meshes where the ground map is cleared under them.

    Keep the survey from the shipped scene. The start of each strip identifies
    it independently of JSON ordering. Thin footpaths and wheel tracks are not
    road surfaces. These strips can confirm an existing way, never add one.
    """
    asphalt = [rows for _, _, rows, *_ in city['yanitskogo']['lanes']]
    gravel = [rows for _, rows in world['market_lanes']['surfaces']]
    plots = world['rows']['agadullina']['works']['plots']
    drapes = [q for block in plots for q in block['ruts']]
    strips = []

    def mesh(rows, anchor):
        lane, = [np.asarray(r) for r in rows if abs(complex(*r[0][:2])-anchor) < .6]
        half = lane[:, 4:6].min()
        assert half > 2.25
        line = shp.LineString(lane[:, :2])
        strips.append(line.buffer(half-CLEARANCE))
        return line

    # Solnechnaya and Kolkhoznaya were moved up to six metres by the street survey.
    sun = mesh(asphalt, 4217.14+1931.03j)
    farm = mesh(asphalt, 3069.94+372.96j)
    broad = mesh(asphalt, 3044.77+341.42j)  # cross street at the bus stop
    # The splayed pole at (3075.4, 370.9) reaches into the southern edge
    # of the flared mouth. Set the first eight metres 1.15 m towards the
    # north edge, inside the drawn asphalt, then regain the painted axis.
    flare = np.asarray(farm.coords)
    direction = (flare[4]-flare[0])/np.linalg.norm(flare[4]-flare[0])
    offset = np.array([direction[1], -direction[0]])*1.15
    mouth = shp.LineString([flare[0]+offset-direction*6., flare[4]+offset])
    junction = mouth.intersection(broad)
    assert junction.geom_type == 'Point' and not junction.is_empty
    farm = shp.LineString([junction.coords[0], flare[4]+offset, *flare[6:]])
    # Klyonovaya and the gravel approach to Dubovaya share their first point.
    mesh([row for row in gravel if abs(complex(*row[-1][:2])-(4392+1678j)) < 2.], 4220+1932j)
    # Ovrazhnaya's worn bands begin just outside the intersection. Its surveyed
    # axis starts at (4218, 1932) in private_ovrazhnaya.LINES_OV.
    rut, = [q for q in drapes if abs(complex(*q[0][0])-(4216.13+1936.09j)) < .6]
    assert rut[1] > 4.5
    approach = shp.LineString([(4218., 1932.), *rut[0][:10]])
    strips.append(approach.buffer(rut[1]*.5-CLEARANCE))
    # The gas arch and Podgorye asphalt are separate sets in the scene.
    pipe, = [q[1] for block in plots for q in block['pipes'] if isinstance(q[0], str)
             and abs(complex(*q[1][0][:2])-(3632.3-17.2j)) < .2]
    road, = [rows for rows in asphalt if abs(complex(*rows[0][:2])-(3616.31-5.58j)) < .5]
    pole = complex(*pipe[2][:2])*.99 + complex(*pipe[3][:2])*.01
    half = min(row[5] for row in road)
    return (sun, farm, approach, pole, half), shp.STRtree(strips)


def corrected_legs(nodes, sun, farm, approach, pole, half):
    """Align the same source nodes and their bends to the draped centre lines."""
    from shapely.ops import substring

    legs = {}
    for axis, keys in (
            (sun, [347294476, 1025553077, 347294477, 347294479, 1025553565]),
            (farm, [1025553612, 318908170, 351666800, 351666813])):
        if axis is farm:
            nodes[keys[0]] = axis.coords[0]
        along = [axis.project(shp.Point(nodes[i])) for i in keys]
        for key, s in zip(keys[1:-1], along[1:-1]):
            point = axis.interpolate(s)
            assert point.distance(shp.Point(nodes[key])) < 7.
            nodes[key] = (point.x, point.y)
        for a, b, x, y in zip(keys, keys[1:], along, along[1:]):
            assert y > x
            line = substring(axis, x, y).simplify(.22)
            bends = [complex(*q) for q in line.coords[1:-1]]
            legs[a, b] = bends
            legs[b, a] = bends[::-1]
    # Blend from the shared intersection into the centre of Ovrazhnaya's
    # actual wheel tracks, west of the straight chord in the source.
    i = 347294485
    # The next node's synthetic ID depends on lane_axes insertion order.
    j, = [key for key, q in nodes.items() if abs(complex(*q)-(4201.5+1968j)) < .1]
    legs[i, j] = legs[j, i] = [complex(*approach.coords[4])]

    # The gas arch at Podgorye has a foot on the road, not at the verge.
    # private_plots.gd puts the support 1% along the raised pipe span.
    # Hold a straight course between the post and the far asphalt edge
    # for longer than a wheelbase before merging back to the mapped line.
    i, j = 351666839, 3874274484
    a, b = complex(*nodes[i]), complex(*nodes[j])
    d = (b-a)/abs(b-a)
    local = (pole-a)/d
    assert 8. < local.real < abs(b-a)-8. and -1. < local.imag < -.5
    offset = (half+local.imag+.06)*.5
    bends = [a+d*(local.real+delta+offset*1j) for delta in (-5., 5.)]
    legs[i, j] = bends
    legs[j, i] = bends[::-1]
    return legs


def roads(axes):
    elements = read('src/city')['elements']
    lane_axes.fix(elements)
    nodes = {e['id']: ((e['lon'] - LON) * KX, (LAT - e['lat']) * KZ)
             for e in elements if e['type'] == 'node'}
    osipenko.move_road(nodes)
    photo_tolstogo.move_road(nodes)
    bends = corrected_legs(nodes, *axes)
    gates = {e['id'] for e in elements if e['type'] == 'node' and
             e.get('tags', {}).get('barrier') in ('gate', 'lift_gate', 'bollard')}
    for e in elements:
        if e['type'] != 'way':
            continue
        t = e.get('tags', {})
        kind = t.get('highway')
        if kind not in WIDTH or t.get('surface') == 'sand':
            continue
        if any(t.get(key) in ('no', 'private') for key in ('motor_vehicle', 'vehicle', 'access')):
            continue
        circle = t.get('junction') == 'roundabout'
        direction = t.get('oneway', 'yes' if circle else 'no')
        flags = ONE * (direction in ('yes', '1', '-1')) | LOCAL * (kind in ('service', 'living_street')) | CIRCLE * circle
        width = road_grade.road_width(t, WIDTH[kind])
        ids = e['nodes']
        if not all(i in nodes for i in ids):
            raise ValueError(f"Incomplete source way {e['id']}")
        pts = [nodes[i] for i in ids]
        if kind == 'service':
            pts = photo_vahitova.align_services(e['id'], pts)
            # Two surveyed driveways gain bends before their second original node.
            ids = [ids[0]] + [None] * (len(pts) - len(ids)) + ids[1:]
        if direction == '-1':
            pts, ids = pts[::-1], ids[::-1]
        for j in range(len(pts) - 1):
            a, b = [complex(*v) for v in pts[j:j+2]]
            if (ids[j], ids[j+1]) in bends:
                line = [a, *bends[ids[j], ids[j+1]], b]
            else:
                line = gorky_carriageway.leg(e['id'], a, b) + [gorky_carriageway.drive(b)]
            # Keep source node identities even for different roads crossing in plan.
            keys = [ids[j] or (e['id'], j)] + [(e['id'], j, n) for n in range(len(line)-2)] + [ids[j+1] or (e['id'], j+1)]
            for k, (p, q) in enumerate(zip(line, line[1:])):
                if abs(q - p) < .05:
                    continue
                x, z = (p - ORIGIN).real, (p - ORIGIN).imag
                if not (-abs(q-p) < x < SIZE.real+abs(q-p) and -abs(q-p) < z < SIZE.imag+abs(q-p)):
                    continue
                yield (keys[k], keys[k+1], p, q, flags, width, keys[k] in gates, keys[k+1] in gates)


def box(x, z, u, v, length, width):
    p, d = complex(x, z), complex(u, v)
    corners = [p + d * complex(i*length, j*width) for i, j in ((1,1), (1,-1), (-1,-1), (-1,1))]
    return shp.Polygon([(v.real, v.imag) for v in corners])


def obstacles(city, world):
    houses = []
    for h in world['houses'] + city['houses']:
        x, z, a, b, angle = h['rect']
        outline = shp.Polygon(h['poly']) if len(h['poly']) >= 3 else box(x, z, cos(angle), sin(angle), a*.5, b*.5)
        houses.append(outline if outline.is_valid else outline.buffer(0))
    water = [shp.Polygon(w['poly']).buffer(0) for w in world['water']]
    yards = read('yards')
    rails = [shp.LineString(points) for key in ('fences','mid_fences','low_fences','hedges')
             for points in yards[key] if len(points) > 1]
    cars = (read('transport')['parked'] + world['osipenko']['parking']
            + world['lyzhnaya']['cars'] + world['market_lanes']['cars'])
    stalls = [box(*row[:4], 2.13, .88) for row in cars]
    return houses, water, rails, stalls


class Surface:
    def __init__(self, city, world):
        self.city, self.world = city, world
        self.axes, self.strips = surveyed(city, world)
        self.height = [np.fromfile(D/(name+'.bin'), dtype='<f4').reshape(data['nz'], data['nx'])
                       for name, data in [('city_h', city), ('height', world)]]
        # Some photo-surveyed outer streets are unpaved. The blue channel is usable
        # only along a mapped motor road, never as an independent connection.
        self.mask = []
        for name in ('city_splat1', 'splat1'):
            data = np.asarray(Image.open(D/(name+'.bin')))
            self.mask.append(np.maximum(data[:, :, 0], data[:, :, 2]))

    def read(self, p, mask=False):
        w = self.world
        x, z = p.real - w['x0'], p.imag - w['z0']
        core = (x >= 0) & (x < w['w']) & (z >= 0) & (z < w['h'])
        out = np.empty(len(p), dtype=np.float32)
        for i, data in enumerate((self.city, self.world)):
            use = core if i else ~core
            step = (1 if i else 2) if mask else data['step']
            x, z = (p[use].real-data['x0'])/step, (p[use].imag-data['z0'])/step
            if mask:
                image = self.mask[i]
                out[use] = image[z.astype(int).clip(0, image.shape[0]-1), x.astype(int).clip(0, image.shape[1]-1)]
            else:
                out[use] = map_coordinates(self.height[i], [z, x], order=1, mode='nearest')
        return out

    def valid(self, p, d, widths):
        # Same wheelbase, track width and grade limits as CarContacts.
        q = p - ORIGIN
        bounds = (q.real > 33) & (q.real < SIZE.real-33) & (q.imag > 33) & (q.imag < SIZE.imag-33)
        marked = self.read(p, True) >= 92
        # The station forecourt has a gap in its ground paint. Use the actual bus
        # or traffic lane as a second witness only within the surveyed carriageway.
        traffic = shp.STRtree([shp.LineString(r['path']) for r in read('transport')['routes']])
        unknown = np.flatnonzero(bounds & ~marked)
        locations = shp.points(p[unknown].real, p[unknown].imag)
        hits = traffic.query(locations, predicate='dwithin', distance=widths[unknown]*.5)[0]
        marked[unknown[hits]] = True
        on_mesh = self.strips.query(locations, predicate='intersects')[0]
        marked[unknown[on_mesh]] = True
        f, r = d*1.323, d*.774j
        fl, fr, rl, rr = [self.read(x) for x in (p+f-r, p+f+r, p-f-r, p-f+r)]
        hill = ((abs(fr-fl) > .426) | (abs(rr-rl) > .426) | (abs(fl-rl) > .78)
                | (abs(fr-rr) > .78) | (abs(fl+rr-fr-rl) > .292)
                | (abs(self.read(p)-(fl+fr+rl+rr)*.25) > .196))
        return bounds & marked & ~hill


def graph(surface, shapes):
    rows = list(roads(surface.axes))
    a, b = [np.array([row[i] for row in rows]) for i in (2, 3)]
    length = abs(b-a)
    n = np.ceil(length/.88).astype(int) + 1
    ends = np.cumsum(n)
    starts = ends - n
    u = (np.arange(sum(n)) - np.repeat(starts, n)) / np.repeat(n-1, n)
    p = np.repeat(a, n) + u * np.repeat(b-a, n)
    d = np.repeat((b-a)/length, n)
    valid = surface.valid(p, d, np.repeat([row[5] for row in rows], n))
    probes = shp.points(p.real, p.imag)
    print(f'{len(rows)} segments, {sum(n)} probes, {sum(valid)} on marked and graded roads', flush=True)
    for name, group in zip(('buildings','water','rails','parked'), shapes):
        hits = shp.STRtree(group).query(probes, predicate='dwithin', distance=CLEARANCE)[0]
        print(name, np.count_nonzero(valid[np.unique(hits)]))
        valid[hits] = False
    g = nx.DiGraph()
    for i, (src, dst, _, _, flags, width, gate_a, gate_b) in enumerate(rows):
        good = valid[starts[i]:ends[i]].copy()
        if gate_a:
            good[:5] = False
        if gate_b:
            good[-5:] = False
        runs = np.flatnonzero(np.diff(np.r_[False, good, False]))
        for first, last in runs.reshape(-1, 2):
            last -= 1
            if first > 0:
                first += 3
            if last < n[i]-1:
                last -= 3
            if last <= first or (last-first < 6 and (first or last != n[i]-1)):
                continue
            v, w = src if not first else ('stop', i, first), dst if last == n[i]-1 else ('stop', i, last)
            for key, index in ((v, first), (w, last)):
                loc = p[starts[i]+index]
                if key in g:
                    assert abs(g.nodes[key]['p']-loc) < .02, (key, g.nodes[key]['p'], loc)
                g.add_node(key, p=loc)
            g.add_edge(v, w, flags=flags, width=width)
            if not flags & ONE:
                g.add_edge(w, v, flags=flags, width=width)
    return g


def report(g):
    components = sorted(nx.weakly_connected_components(g), key=len, reverse=True)
    print(len(g), g.number_of_edges(), 'nodes, directed edges, components', len(components),
          [len(a) for a in components[:8]], 'strong', max(map(len, nx.strongly_connected_components(g))))
    core = max(nx.strongly_connected_components(g), key=len)
    graph = g.subgraph(core)
    lines = [shp.LineString([(z.real, z.imag) for z in [g.nodes[a]['p'], g.nodes[b]['p']]]) for a, b in graph.edges]
    tree = shp.STRtree(lines)
    atlas = (ROOT / 'game/atlas.gd').read_text(encoding='UTF8').split('const PLACES := [',1)[1].split('\n]',1)[0]
    for line in atlas.splitlines():
        if not line.strip().startswith('["'):
            continue
        label, x, y = ast.literal_eval(line.strip().rstrip(','))[:3]
        q = shp.Point(x,y)
        nearest = lines[tree.nearest(q)]
        print(f'{nearest.distance(q):6.1f} {label}')


def walking_grid(shapes):
    """Two bits per 2 m cell. Used only to estimate detours to the final pin."""
    grid = np.zeros((int(SIZE.imag)//2, int(SIZE.real)//2), dtype=np.uint8)
    # The Yunost pier and the bridge across Kamyshla are walkable in Town.
    # Include their two shore connections only in this pedestrian estimate.
    west = read('world')['western']
    dock = west['dock']
    deck = [dock[0], dock[1], [-746.,244.29], dock[4], dock[5], *west['coves']]
    paths = [shp.LineString([deck[i], deck[j]]).buffer(2.) for i,j in
             ((0,1),(1,2),(2,3),(3,4),(1,5),(3,6))]
    paths += [shp.Point(*deck[2]).buffer(4.611), box(1033,-68,sin(.26),cos(.26),9.,2.6)]
    decks = shp.union_all(paths)
    walking = shapes[0], [poly.difference(decks) for poly in shapes[1]], shapes[2]
    for group, bit, dilation in zip(walking, (1, 2, 1), (.12, 0., .86)):
        for poly in group:
            shape = poly.buffer(dilation, quad_segs=1) if dilation else poly
            if shape.is_empty:
                continue
            x0, z0, x1, z1 = shape.bounds
            left = max(0, int((x0-ORIGIN.real)//2))
            top = max(0, int((z0-ORIGIN.imag)//2))
            right = min(grid.shape[1], int((x1-ORIGIN.real)//2)+1)
            bottom = min(grid.shape[0], int((z1-ORIGIN.imag)//2)+1)
            if left >= right or top >= bottom:
                continue
            x = np.arange(left, right)*2 + ORIGIN.real + 1
            z = np.arange(top, bottom)*2 + ORIGIN.imag + 1
            grid[top:bottom,left:right] |= shp.intersects_xy(shape, x, z[:,None]).astype(np.uint8)*bit
    packed = grid[:,::4] | grid[:,1::4]<<2 | grid[:,2::4]<<4 | grid[:,3::4]<<6
    return zlib.compress(packed.tobytes(), 9)


def bake(g, shapes):
    nodes = {key:i for i,key in enumerate(g)}
    assert len(nodes) < 65535
    components = sorted(nx.weakly_connected_components(g), key=len, reverse=True)
    label = {key:i for i,comp in enumerate(components) for key in comp}
    main = max(nx.strongly_connected_components(g), key=len)
    edges = bytearray()
    for a,b,meta in g.edges(data=True):
        if not (meta['flags'] & ONE) and nodes[a] > nodes[b]:
            continue
        # A clipped one-way street can lead in without any legal way out.
        # Keep such a road for matching the driver, never as a drop-off from town.
        flags = meta['flags'] | (NO_RETURN if label[a] == 0 and b not in main else 0)
        edges.extend(pack('<HHBB', nodes[a],nodes[b],flags,round(10*meta['width'])))
    grid = walking_grid(shapes)
    out = bytearray(pack('<4sIII', b'RTE1', len(g), len(edges)//6, len(grid)))
    for key in g:
        p = g.nodes[key]['p']
        out.extend(pack('<ffH', p.real,p.imag,label[key]))
    return out + edges + grid


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Verify the current bake without overwriting it')
    parser.add_argument('--report', action='store_true', help='List distances from the atlas to the connected network')
    args = parser.parse_args()
    city, world = read('city'), read('world')
    shapes = obstacles(city, world)
    g = graph(Surface(city, world), shapes)
    if args.report:
        report(g)
    out = bake(g, shapes)
    destination = D / 'car_route.bin'
    if args.check:
        if out != destination.read_bytes():
            raise SystemExit('Regenerate data/car_route.bin with python tools/car_route.py')
    else:
        destination.write_bytes(out)
    print(f'{len(g)} nodes, {g.number_of_edges()} directed edges, {len(out)} bytes')


if __name__ == '__main__':
    main()
