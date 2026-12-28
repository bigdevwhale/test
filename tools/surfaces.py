"""Bake periodic material fields. No photographic input.

Mortar and dry aggregate have a height in metres. Convert its gradient once,
outside the render loop. The other fields survive anisotropic mip filtering.
"""
from pathlib import Path
import math
import numpy as np
from scipy import ndimage as nd
from PIL import Image

DATA = Path(__file__).resolve().parents[1] / "data"


class Surface:
    def __init__(self, size, extent, seed):
        self.w, self.h = size
        self.dx, self.dy = extent[0] / self.w, extent[1] / self.h
        self.x = (np.arange(self.w, dtype=np.float32)[None, :] + .5) * self.dx
        self.y = (np.arange(self.h, dtype=np.float32)[:, None] + .5) * self.dy
        self.rng = np.random.default_rng(seed)

    def noise(self, sx=1, sy=None):
        """Continuous noise with sx and sy sample intervals, periodic in both axes."""
        if sy is None:
            sy = sx
        nx, ny = max(3, round(self.w/sx)), max(3, round(self.h/sy))
        cols = self.rng.standard_normal((ny, nx), dtype=np.float32)
        if nx == self.w and ny == self.h:
            return cols
        return nd.zoom(cols, (self.h/ny, self.w/nx), order=3, mode='grid-wrap', grid_mode=True)

    def write(self, name, height, relief, albedo):
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * (.5/self.dx)
        dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * (.5/self.dy)
        norm = .5 / np.sqrt(1 + dx*dx + dy*dy)
        # +V goes downwards in an image, tangent-space +Y goes up.
        packed = np.stack((.5-dx*norm, .5+dy*norm, relief, albedo), axis=-1)
        assert np.isfinite(packed).all() and packed.shape == (self.h, self.w, 4)
        buf = np.rint(255*np.clip(packed, 0., 1.)).astype(np.uint8)
        out = DATA/(name+'.bin')
        Image.fromarray(buf).save(out, format="PNG", compress_level=6)
        print(name, "mean", buf.mean((0, 1)).round(2), out.stat().st_size)


def smooth(lower, upper, a):
    p = np.clip((a-lower)/(upper-lower), 0., 1.)
    return p*p*(3.-2.*p)


def masonry():
    # 10 stretchers x 12 courses. 250 x 88 mm plus 10-12 mm bedding.
    s = Surface((2048, 1024), (2.60, 1.20), 447)
    noise = s.noise
    grit = noise()
    pits = noise(2)
    medium = noise(6)
    broad = noise(29, 18)
    grain = .43*grit + .23*pits + .31*medium + .34*broad
    y = (s.y + .00155*noise(138, 82) + .00059*noise(12, 4))/.1
    row = np.floor(y).astype(int) % 12
    x = s.x/.26 + (row % 2)*.5
    x += (.012*s.rng.uniform(-1, 1, 12).astype('f')[row] +
          .006*noise(85, 22) + .002*noise(6, 8))
    col = np.floor(x).astype(int) % 10

    def per_brick():
        return s.rng.standard_normal((12, 10), dtype=np.float32)[row, col]

    # Recessed mortar. Corners are softer and more liable to break off.
    d1 = (.5 - np.abs(x % 1 - .5)) * .26
    d2 = (.5 - np.abs(y % 1 - .5)) * .10
    seam = np.minimum(d1, d2)
    corner = np.maximum(0., .0135-np.maximum(d1, d2))
    broken = np.maximum(noise(10)+.67*medium+.42*pits-1.42, 0.)
    dist = seam - .0058 - corner*.41 - .00138*grain - .0011*per_brick() - .00491*broken
    face = smooth(-.0021, .0013, dist)
    bevel = smooth(-.0027, .0043, dist)
    pore = smooth(1.3, 2.98, .51*pits-grit)
    tilt = per_brick()*(y % 1-.5) + per_brick()*(x % 1-.5)
    flaky = smooth(1.4, 2.8, .97*broad+.53*medium+.37*pits)
    depth = (.0089+.00115*per_brick()+.0021*tilt)*bevel
    depth += .00041*grain+.00034*medium+.00052*broad-.00049*pore-.00187*flaky
    depth += .000433*(pits+grit*.264)*(1.-face)
    depth = nd.gaussian_filter(depth, .49, mode="wrap")
    # The low height channel also provides contact darkening behind the bevel.
    shade = .529+.062*per_brick()+.059*grain+.039*pits-.148*flaky-.142*pore
    shade = shade*face + (.111 + .086*grain - .101*pore)*(1.-face)
    s.write("silicate", depth, (depth+.002)/.014, shade)


def aggregate():
    # Chipped stone in bitumen, 2 to 18 mm. At street scale the channels
    # are reused as a weathered paint mask and as small pores on concrete.
    s = Surface((1024, 1024), (.97, .97), 90257)
    raw = s.noise()
    small = s.noise(2)
    medium = s.noise(4)
    gravel = s.noise(8, 6)
    rock = .71*gravel+.43*medium+.316*small+.17*raw
    chips = smooth(.207, .708, rock)
    grit = .58*small+.334*raw+.47*medium
    void = smooth(.64, 1.25, -rock)
    glint = smooth(.763, 1.88, .43*small+.70*raw+.37*medium)
    base = .214*grit+.144*medium+.177*raw
    stone = (.639+.128*gravel+base*.68)*chips
    tar = (.329-.121*void+.43*base)*(1.-chips)
    value = tar+stone+.147*glint
    depth = .00032*(.53*small+.464*raw+.32*gravel)+.00067*chips-.00077*void
    depth += .00039*s.noise(21)
    depth = nd.gaussian_filter(depth, .577, mode="wrap")
    s.write("aggregate", depth, .5+.333*rock, value)



def rose():
    """Relief in pink and grey concrete on the curved part of the upper walk.

    Four 390 mm slabs. Narrow cuts alternate direction, with pairs of
    semicircular grooves and a little almond at each non-striped corner.
    The wider chamfers along real joints are independent of the ornament.
    """
    s = Surface((1024, 1024), (.78, .78), 854119)
    raw, medium = s.noise(), s.noise(4)
    worn = .53*s.noise(14)+.46*s.noise(45)+.31*medium
    x = s.x+.00028*s.noise(12)+.00013*medium
    y = s.y+.00035*s.noise(19)+.00015*medium
    fold = (np.floor(x/.39) + np.floor(y/.39)) % 2 == 0
    a = x % .39
    b = np.where(fold, y % .39, .39-y % .39)
    across = np.abs(a-b)*.707107
    along = (a+b-.39)*.707107
    # Interrupted centre cut flanked by longer, parallel scores.
    dash = np.maximum(across, np.abs(np.abs(along)-.122)-.107)
    marks = np.minimum(dash, np.maximum(np.abs(across-.0285), np.abs(along)-.227))
    # Each edge shares half a curling loop with the next slab.
    u = np.maximum(a,b)
    v = np.minimum(a,b)
    d = np.minimum(.39-u,v)
    xside = np.where(v<.39-u,u,.39-v)
    curl = np.abs(np.hypot((xside-.182)*.702, d-.004)-.066)
    curl = np.maximum(curl, .009-d)
    marks = np.minimum(marks,curl)
    # Opposed arcs of the marquise, sharing a tip.
    by = np.abs(across-.197)
    leaf = np.abs(np.hypot(np.abs(along)+.045,by)-.065)
    marks = np.minimum(marks,np.maximum(leaf,by-.047))
    rim = np.minimum.reduce((a,b,.39-a,.39-b))
    chip = smooth(.593,1.58,worn+.16*raw)
    rim -= chip*.004+.002*smooth(.0,.017,.024-(np.minimum(a,.39-a)+np.minimum(b,.39-b)))
    joint = 1.-smooth(.0014,.0082,rim)
    incise = 1.-smooth(.00051,.00267+.00023*medium,marks)
    holes = smooth(.65,1.75,-.53*medium-.58*raw)
    wear = np.clip(.889-.163*worn,.61,1.07)
    top = .000142*raw+.000273*medium+.00053*worn-.00062*holes
    height = top-.0118*joint-.00321*incise*wear
    height = nd.gaussian_filter(height,.56,mode="wrap")
    light = .526+.088*raw+.083*medium+.062*worn-.19*holes-.27*joint-.24*incise
    s.write("rose",height,.749+height/.017,light)


if __name__ == "__main__":
    masonry()
    aggregate()
    rose()
