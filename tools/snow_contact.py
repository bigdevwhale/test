"""Page the city's winter contact channels for pedestrian foot placement.

Run python tools/snow_contact.py after generating the exposure, skylight or
district meshes. No map data is inferred: each page contains exact RGBA8
and sky B texels, with a one-texel halo for bilinear samples, and the same
MultiMesh transforms that districts.gd sends to roadside.gdshader.
"""
from collections import defaultdict
from pathlib import Path
import math
import struct
import zlib

from PIL import Image

DATA = Path(__file__).resolve().parents[1] / "data"
PAGE = 64
CELL = 8
GRID = PAGE // CELL
# Survey origin, footprint in metres, layout resolution, sky resolution.
FIELDS = (
    ("exposure", "skylight", -1100, -1250, 2600, 2200, 2, 1),
    ("city_exposure", "city_light", -3100, -1850, 8400, 7000, .5, .5),
)
HEADER = struct.Struct("<4sHHI")
ENTRY = struct.Struct("<III")
INSTANCE = struct.Struct("<9f")


def roads():
    """Read the actual street rectangles, including short curved kerb pieces."""
    district = (DATA / "districts.bin").read_bytes()
    blob = zlib.decompress(district[4:])
    assert len(blob) == struct.unpack_from("<I", district)[0]
    version, _, tiles = struct.unpack_from("<4sII", blob)
    assert version in (b"LGR2", b"LGR3")
    pos = 12
    for _ in range(tiles):
        vertices, indices = struct.unpack_from("<II", blob, pos)
        pos += 8 + 56 * vertices + 4 * indices
    groups, = struct.unpack_from("<I", blob, pos)
    pos += 4
    for _ in range(groups):
        kind, count = struct.unpack_from("<II", blob, pos)
        pos += 8
        stride = 64 if version == b"LGR3" and kind in (10, 11, 12, 13, 21, 22) else 48
        if kind in (16, 17, 18, 19, 20, 23):
            for i in range(count):
                m = struct.unpack_from("<12f", blob, pos + stride * i)
                assert m[4] == m[6] == m[1] == m[9] == 0.
                yield (m[3], m[11], m[0], m[8], m[2], m[10], m[7], m[5], 3 if kind == 23 else kind - 16)
        pos += count * stride
    fences, = struct.unpack_from("<I", blob, pos)
    assert pos + 4 + 16 * fences == len(blob)


def roadside(origin_x, origin_z, width, height, transforms):
    by_cell = defaultdict(bytearray)
    for x, z, ax, az, bx, bz, y, sy, layer in transforms:
        rx = (abs(ax) + abs(bx)) * .5 + .003
        rz = (abs(az) + abs(bz)) * .5 + .003
        x0 = max(0, math.floor((x - rx - origin_x) / CELL))
        z0 = max(0, math.floor((z - rz - origin_z) / CELL))
        x1 = min(width // CELL, math.floor((x + rx - origin_x) / CELL))
        z1 = min(height // CELL, math.floor((z + rz - origin_z) / CELL))
        data = INSTANCE.pack(x, z, ax, az, bx, bz, y, sy, layer)
        for j in range(z0, z1 + 1):
            for i in range(x0, x1 + 1):
                by_cell[i, j] += data
    return by_cell


def pixels(source, i, j, side):
    # Extend the survey's edges by clamping, as repeat_disable does on GPU.
    x, y = i * side - 1, j * side - 1
    n = side + 2
    w, h = source.size
    if 0 <= x and x + n <= w and 0 <= y and y + n <= h:
        return source.crop((x, y, x + n, y + n)).tobytes()
    x0, y0 = max(x, 0), max(y, 0)
    x1, y1 = min(x + n, w), min(y + n, h)
    p = source.crop((x0, y0, x1, y1))
    out = Image.new(source.mode, (n, n))
    out.paste(p, (x0 - x, y0 - y))
    if x0 > x:
        out.paste(p.crop((0, 0, 1, p.height)), (0, y0 - y))
    if x1 < x + n:
        last = p.crop((p.width - 1, 0, p.width, p.height))
        out.paste(last.resize((x + n - x1, p.height)), (x1 - x, y0 - y))
    if y0 > y:
        out.paste(out.crop((0, 1, n, 2)), (0, 0))
    if y1 < y + n:
        last = out.crop((0, y1 - y - 1, n, y1 - y))
        out.paste(last.resize((n, y + n - y1)), (0, y1 - y))
    return out.tobytes()


def pages(field, transforms):
    layout, light, x, z, w, h, ppm, sky_ppm = field
    streets = roadside(x, z, w, h, transforms)
    with Image.open(DATA / (light + ".bin")) as low:
        sky = low.getchannel("B")
    with Image.open(DATA / (layout + ".bin")) as rgba:
        assert rgba.mode == "RGBA" and rgba.size == (w * ppm, h * ppm)
        assert sky.size == (w * sky_ppm, h * sky_ppm)
        print(layout, "pages", math.ceil(w / PAGE), "by", math.ceil(h / PAGE), flush=True)
        for j in range(math.ceil(h / PAGE)):
            for i in range(math.ceil(w / PAGE)):
                tile = pixels(rgba, i, j, int(PAGE * ppm))
                shade = pixels(sky, i, j, int(PAGE * sky_ppm))
                instances = bytearray()
                offsets = [0]
                for k in range(GRID * GRID):
                    cell = (i * GRID + k % GRID, j * GRID + k // GRID)
                    instances.extend(streets.get(cell, b""))
                    offsets.append(len(instances) // 4)
                # Independent channels have much longer exact runs than
                # interleaved road, sky and snow samples.
                planes = b"".join(tile[k::4] for k in range(4))
                yield planes + shade + struct.pack("<65I", *offsets) + instances


def build(path):
    transforms = list(roads())
    print("Road instances", len(transforms), flush=True)
    total = sum(math.ceil(f[4] / PAGE) * math.ceil(f[5] / PAGE) for f in FIELDS)
    table = []
    with path.open("wb") as target:
        target.write(HEADER.pack(b"SNC2", PAGE, CELL, total))
        target.seek(ENTRY.size * total, 1)
        for field in FIELDS:
            for tile in pages(field, transforms):
                packed = zlib.compress(tile, 7)
                table.append((target.tell(), len(packed), len(tile)))
                target.write(packed)
        assert len(table) == total
        target.seek(HEADER.size)
        for block in table:
            target.write(ENTRY.pack(*block))
    with path.open("rb") as source:
        source.seek(HEADER.size + ENTRY.size * total)
        for offset, size, unpacked in table:
            assert source.tell() == offset
            assert len(zlib.decompress(source.read(size))) == unpacked
        assert not source.read(1)


if __name__ == "__main__":
    output = DATA / "snow_contact.bin"
    staging = output.with_suffix(".tmp")
    build(staging)
    staging.replace(output)
    print(output, output.stat().st_size, "bytes")

