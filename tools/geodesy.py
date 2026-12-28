"""Common coordinates, minimum-area building boxes and Terrarium height sampler."""
import math
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

S = Path(__file__).resolve().parents[1] / "data/src"
LAT, LON = 54.6066, 52.4459
KX, KZ = 111320 * math.cos(math.radians(LAT)), 111200


def sampler(z, core=True):
    t = {}
    for f in S.glob(f"dem_{z}_*.png"):
        x, y = map(int, f.stem.split("_")[2:])
        # The core height field has its own border conditions and shares the cached city DEM.
        if core and z == 14 and not (10577 <= x <= 10580 and 5212 <= y <= 5214):
            continue
        a = np.asarray(Image.open(f).convert("RGB")).astype(float)
        t[x, y] = a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768
    xs, ys = sorted({k[0] for k in t}), sorted({k[1] for k in t})
    big = np.block([[t[x, y] for x in xs] for y in ys])
    n = 2 ** z * 256
    big = nd.gaussian_filter(big, 1.6 if z == 14 else 1.0)
    def f(x, z_):
        la = np.radians(LAT - z_ / KZ)
        px = (LON + x / KX + 180) / 360 * n - xs[0] * 256
        py = (1 - np.arcsinh(np.tan(la)) / math.pi) / 2 * n - ys[0] * 256
        return nd.map_coordinates(big, [py - .5, px - .5], order=3, mode="nearest")
    return f


def rect(p):
    """Smallest rectangle around a footprint: cx, cz, width (long), depth, angle."""
    p = np.array(p)
    best = None
    for a, b in zip(p, np.roll(p, -1, 0)):
        an = math.atan2(b[1] - a[1], b[0] - a[0])
        c, s = math.cos(an), math.sin(an)
        u = p @ np.array([[c, -s], [s, c]])
        lo, hi = u.min(0), u.max(0)
        ar = np.prod(hi - lo)
        if best is None or ar < best[0] - .01:
            best = (ar, an, lo, hi, c, s)
    _, an, lo, hi, c, s = best
    m_ = (lo + hi) / 2
    w_, d_ = hi - lo
    x, z = m_[0] * c - m_[1] * s, m_[0] * s + m_[1] * c
    if d_ > w_:
        w_, d_, an = d_, w_, an + math.pi / 2
    return [float(v) for v in (x, z, w_, d_, an)]


