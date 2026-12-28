"""Ground-level links from the paint to the existing walk, and the fair kiosk.

Run by tools/drifts.py after roads, kerbs, planted trees and yards are final.
Only the walkway channel changes. The height field, legal road widths and
both slopes of each junction remain those of the original survey.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

DATA = Path(__file__).resolve().parents[1] / 'data'

# Crossings in transport.json, with survey anchors so reordering or moving a
# crossing cannot silently paint the wrong lawn. Coordinates below are metres
# in the frame of the crossing. Side -1/+1, left, right, start, end. Start/end
# count outwards from the road edge, left/right along the carriageway.
# Only extend over verge where there is another hard surface to join.
LANDINGS = {
    (229.009, 371.808): [(-1, -1.51, 1.77, -.87, 3.78)],
    (90.233, 521.55): [(-1, -1.81, 1.81, -2.95, 3.02),
                       (1, -1.58, 1.58, -.32, 1.26)],
    (202.001, 336.691): [(-1, -1.51, 1.57, -.31, 1.39),
                         (1, -1.62, 1.67, -.49, 1.54)],
    # Two footpaths end parallel to the crossing. Join their ends with a
    # short T, keeping the planted centre of the boulevard behind it.
    (187.945, 352.015): [(-1, -1.88, 1.88, -.52, 2.71),
                         (-1, -5.06, 5.18, 1.34, 3.56),
                         (1, -1.54, 1.51, -.51, 1.27)],
    (211.047, 326.944): [(-1, -1.93, 1.93, -.49, 2.18),
                         (1, -1.93, 1.93, -.86, 2.18)],
    # Close the short gap between the two facing footway slabs on the
    # refuge island between the consecutive signals at the market.
    (646.795, 752.435): [(-1, -1.78, 1.52, 1.64, 5.38)],
    (-828.624, 694.259): [(-1, -1.52, 1.52, -.48, 2.64),
                          (1, -1.51, 1.38, -.47, 2.55)],
    (-686.365, 547.541): [(-1, -1.63, 1.58, -1., 1.66),
                          (1, -1.61, 1.84, -1.3, 2.67)],
    (-669.605, 549.876): [(-1, -1.71, 1.71, .21, 3.69),
                          (1, -1.69, 1.62, -.88, 2.42)],
    (212.161, 640.174): [(-1, -1.58, 1.57, -.47, 1.31),
                         (1, -1.61, 1.53, -.71, 1.43)],
    (-111.75, 333.605): [(-1, -1.74, 1.74, -.12, 4.93),
                          (1, -1.79, 1.58, .26, 2.56)],
    (-1033.628, 675.569): [(-1, -1.57, 1.56, -.31, 2.68),
                           (1, -1.84, 1.51, -.18, 2.51)],
    (-943.3, 585.713): [(-1, -1.33, 1.58, -.21, 2.38)],
}

# Paths offset along the street. Follow the mouth of the path rather than
# paving a wide square across the lawn. Side, endpoints and strip width.
BENDS = {
    (-669.605, 549.876): (1, (.13, 1.62), (1.7, 4.18), 1.94),
    (-111.75, 333.605): (1, (-.92, 1.56), (-3.81, 3.62), 2.12),
    (-1033.628, 675.569): (1, (-.83, 1.39), (-3.61, 3.36), 2.16),
}


def links(data):
    crossings = json.loads((data / 'transport.json').read_bytes())['crossings']
    by_position = {tuple(row[:2]): row for row in crossings}
    for key, pads in LANDINGS.items():
        x, z, ux, uz, span, *_ = by_position[key]
        axis = complex(ux, uz) / math.hypot(ux, uz)

        def at(side, u, v):
            return complex(x, z) + axis * complex(u, side * (span * .5 + v))

        for side, u, r, v, b in pads:
            yield at(side, (u+r)*.5, (v+b)*.5), axis, r-u, b-v, .39
        if key in BENDS:
            side, a, b, width = BENDS[key]
            p, q = at(side, *a), at(side, *b)
            yield (p+q)*.5, (q-p)/abs(q-p), abs(q-p)+.66, width, .59


def kiosk():
    # Coordinates of the serving cart in play_grove.gd. Collect both arcs
    # of the queue, leave the tree to the west and meet the main avenue.
    axis = complex(math.cos(1.037), -math.sin(1.037))
    yield complex(22.84, -223.18) + axis*complex(1.98, .048), axis, 6.12, 3.29, .38


def paint(image, origin, scale, channel, shapes):
    """Integrate rounded corners over each cell, max-union with old slabs."""
    touched = set()
    for centre, axis, width, depth, radius in shapes:
        p = (centre-origin)*scale
        side = math.ceil(math.hypot(width, depth)*scale*.5+1.)
        x, y = math.floor(p.real), math.floor(p.imag)
        box = (x-side, y-side, x+side, y+side)
        assert 0 <= box[0] < box[2] <= image.width and 0 <= box[1] < box[3] <= image.height
        old = np.array(image.crop(box))
        dst = old[:, :, channel]
        # At 1 sample/metre the diagonals need supersampling. At the kiosk
        # the source already has eight samples/metre.
        n = 8 if scale == 1 else 4
        v, u = np.indices((side*2*n, side*2*n), dtype=float)
        q = (complex(box[0], box[1])-p+((u+.5)+1j*(v+.5))/n) / (scale*axis)
        du = np.maximum(0., np.abs(q.real)-width*.5+radius)
        dv = np.maximum(0., np.abs(q.imag)-depth*.5+radius)
        cover = np.square(du)+np.square(dv) <= radius*radius
        value = np.rint(255*cover.reshape(side*2, n, side*2, n).mean((1, 3))).astype('u1')
        j, i = np.where(value > dst)
        if i.size:
            touched.update(zip((i+box[0]).tolist(), (j+box[1]).tolist()))
            np.maximum(dst, value, out=dst)
            image.paste(Image.fromarray(old), box)
    return touched


def stamp(data, check=False):
    for name, origin, scale, channel, shapes, level in [
        ('splat1', -1100-1250j, 1, 1, links(data), 4),
        ('park_family', -52-392j, 8, 0, kiosk(), 6),
    ]:
        path = data / (name+'.bin')
        with Image.open(path) as image:
            touched = paint(image, origin, scale, channel, shapes)
            print(name, len(touched), 'updated cells')
            if touched:
                if check:
                    raise ValueError(f'{path} is missing the pedestrian landings')
                image.save(path, 'PNG', compress_level=level)


if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    stamp(DATA, parser.parse_args().check)
