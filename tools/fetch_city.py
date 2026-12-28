"""Download only open cartography and terrain. Keep personal OSM metadata out of the game.
Sources and licences in docs/locations.md. Cached files make builds reproducible offline.
"""
import json
import math
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "data/src"
BBOX = '52.36,54.552,52.54,54.64'
API = 'https://api.openstreetmap.org/api/0.6/map.json?bbox=' + BBOX
DEM = 'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/14/{}/{}.png'


def get(url):
    with urlopen(Request(url, headers={"User-Agent": "Leninogorsk-Walk/1.0 urban research"}), timeout=90) as r:
        return r.read()


def prepare(data):
    keep = ('type', 'id', 'lon', 'lat', 'nodes', 'members', 'tags')
    src = json.loads(data)
    for i, element in enumerate(src['elements']):
        src['elements'][i] = {k: element[k] for k in keep if k in element}
    (CACHE / 'city.json').write_text(json.dumps(src, ensure_ascii=False, separators=(',', ':')), encoding='utf8')


def tile(xy):
    p = CACHE / 'dem_14_{}_{}.png'.format(*xy)
    if p.exists():
        return
    b = get(DEM.format(*xy))
    if not b.startswith(b'\x89PNG'):
        raise ValueError(f'Bad terrain tile {xy}')
    p.write_bytes(b)


def indices(lat, lon):
    return int((lon + 180) / 360 * 16384), int((1 - math.asinh(math.tan(math.radians(lat))) / math.pi) * 8192)


if __name__ == '__main__':
    if not (CACHE / 'city.json').exists():
        prepare(get(API))
    x0, y0 = indices(54.625, 52.393)
    x1, y1 = indices(54.559, 52.53)
    tiles = [(x, y) for x in range(x0, x1+1) for y in range(y0, y1+1)]
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(tile, tiles))
    print(len(tiles), 'elevation tiles available')
