"""Directional index for the real evening sky over Leninogorsk.

Derived from David Nash's HYG v4.0 database (CC BY-SA 4.0).  Each pixel
stores a nearby stellar position, not a resampled dot.  An analytic spot
can roll across pixel edges smoothly even on a small screen.
"""
import csv
import gzip
from pathlib import Path
import struct
from urllib.request import Request, urlopen
import zlib

import numpy as np


ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "build" / "atmos_hyg_v40.csv.gz"
TARGET = ROOT / "data" / "starlight.bin"
SOURCE = "https://raw.githubusercontent.com/astronexus/HYG-Database/main/hyg/CURRENT/hygdata_v40.csv.gz"
CREDIT = b"""
Starlight index derived from HYG v4.0 by David Nash (Astronexus).
https://github.com/astronexus/HYG-Database/tree/main/hyg/CURRENT
Selected bright stars, stereographic projection, quantized positions, V and B-V.
The original and this adapted data file are licensed under CC BY-SA 4.0.
https://creativecommons.org/licenses/by-sa/4.0/
"""
SIDE = 768
RADIUS = SIDE * .5 - 12
SPAN = 4


def catalogue():
    if not CACHE.exists():
        req = Request(SOURCE, headers={"User-Agent": "Leninogorsk-Walk/1.0"})
        with urlopen(req, timeout=60) as reply:
            source = reply.read()
        if not source.startswith(b"\x1f\x8b"):
            raise RuntimeError("The HYG catalogue download failed")
        CACHE.parent.mkdir(parents=True, exist_ok=True)
        CACHE.write_bytes(source)

    values = []
    with gzip.open(CACHE, 'rt', encoding="utf-8-sig") as file:
        for record in csv.DictReader(file):
            # Entry zero is the Sun. Right ascension is in hours.
            if record['id']=='0' or not record['mag'] or float(record['mag'])>6.1:
                continue
            values.append((15.*float(record['ra']), float(record['dec']),
                           float(record['mag']), float(record['ci'] or .54)))
    stars = np.array(values, dtype=[('ra','f8'), ('dec','f8'), ('v','f4'), ('bv','f4')])
    assert len(stars)==5630 and np.abs(np.min(stars["v"])+1.44)<.02
    return stars


def hemisphere(stars, side):
    # Stereographic charts share a 0.9 degree band about the equator.  In
    # either chart, resolution and point radii remain bounded at the poles.
    radius = RADIUS * np.tan(.5*np.deg2rad(90. - side*stars['dec']))
    ra = np.deg2rad(stars['ra'])
    x = radius*np.cos(ra)+SIDE*.5
    y = radius*np.sin(ra)+SIDE*.5
    bv = stars['bv']
    score = np.full((SIDE,SIDE), np.inf)
    result = np.zeros((SIDE,SIDE,4), np.uint8)
    result[...,2] = 255
    v = np.arange(2*SPAN + 1)-SPAN
    for i in np.flatnonzero(radius < RADIUS + 6):
        x0, y0 = int(x[i]), int(y[i])
        dx = x[i] - (x0 + v[None,:] + .5)
        dy = y[i] - (y0 + v[:,None] + .5)
        section = np.s_[y0-SPAN:y0+SPAN+1, x0-SPAN:x0+SPAN+1]
        d2 = dx*dx+dy*dy
        cost = d2 + .071*stars['v'][i]
        update = (d2 < 16.) & (cost < score[section])
        score[section][update] = cost[update]
        out = result[section]
        out[...,0][update] = np.broadcast_to(np.rint(dx*31+128),d2.shape)[update]
        out[...,1][update] = np.broadcast_to(np.rint(dy*31+128),d2.shape)[update]
        out[...,2][update] = np.uint8(np.clip(np.rint(32*(stars['v'][i]+1.5)),0,254))
        out[...,3][update] = np.uint8(np.clip(np.rint(96*(bv[i]+.41)),0,255))
    return result


def build():
    stars = catalogue()
    field = np.concatenate((hemisphere(stars, 1), hemisphere(stars,-1)),axis=1)
    packed = struct.pack("<4sHH", b"SKY1", 2*SIDE, SIDE) + zlib.compress(field.tobytes(), 8)
    TARGET.write_bytes(packed + CREDIT)
    print(f"{len(stars)} HYG rows, {len(packed + CREDIT)} bytes")
    # Polaris should lie about 0.74 degrees away from the pole.
    px = int(SIDE*.5)
    patch = field[px-5:px+6,px-5:px+6,2]
    assert np.abs(np.min(patch)/32.-1.5-1.97)<.05


if __name__ == "__main__":
    build()
