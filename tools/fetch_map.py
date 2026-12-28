"""OpenStreetMap (ODbL) and open elevation tiles -> data/src."""
import math, urllib.request, urllib.parse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
S = Path(__file__).resolve().parent.parent / "data/src"
def get(u, d=None): return urllib.request.urlopen(urllib.request.Request(u, d, {"User-Agent": "map-tool/1.0"}), timeout=90).read()
def tile(lat, lon, z):
    n = 2 ** z; return int((lon + 180) / 360 * n), int((1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n)
def dem(a):
    z, x, y = a; p = S / f"dem_{z}_{x}_{y}.png"
    if not p.exists(): p.write_bytes(get(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"))
def osm(_):
    p = S / "osm.json"
    if p.exists(): return
    b = "(54.5975,52.4240,54.6185,52.4715)"
    q = f'[out:json][timeout:80];(way{b}[~"^(building|highway|natural|landuse|leisure|barrier|waterway)$"~"."];node{b}[~"^(name|natural|historic|tourism|amenity)$"~"."];);out tags geom;'
    p.write_bytes(get("https://overpass-api.de/api/interpreter", urllib.parse.urlencode({"data": q}).encode()))
J = []
for z, a, b, c, d in ((14, 54.6215, 52.424, 54.596, 52.4715), (11, 54.75, 52.2, 54.46, 52.7)):
    x0, y0 = tile(a, b, z); x1, y1 = tile(c, d, z)
    J += [(z, x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]
with ThreadPoolExecutor(8) as ex:
    o = ex.submit(osm, 0); list(ex.map(dem, J)); o.result()
print(len(J), "tiles", (S / "osm.json").stat().st_size)
