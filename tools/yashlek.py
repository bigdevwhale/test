"""Яшьлек. One measured surface for pedestrians, bicycle tyres and shading.

The two outer pairs of bends share their tangents with four short lanes
and two inward hairpins. The top and bottom lanes do not have the same
roller spacing. Negative v is the Lyzhnaya bank. See docs/yashlek.md.
"""
import math
import struct

import numpy as np
from scipy import ndimage as nd

CENTER = (-524.5, 33.85)
ANGLE = -.855
CO, SI = math.cos(ANGLE), math.sin(ANGLE)
HIGH = 3.54
STEP = .15625
LONG = 15.18
SHORT = 5.94
OUTSIDE = 11.36
INSIDE = 3.17
R = (OUTSIDE - INSIDE) / 2.
ARC = (OUTSIDE + INSIDE) / 2.
W = 1.482
# Extents align with both coarser triangle grids.
UMIN, UMAX, VMIN, VMAX = -25., 24.375, -16.25, 16.25
ROLLERS = (
    ((-13.18, 2.32, .316), (-7.92, 2.69, .406), (-1.20, 2.96, .470),
     (5.85, 2.73, .428), (11.54, 2.52, .382)),
    ((-8.68, 2.49, .396), (-3.81, 2.25, .311), (1.13, 2.33, .351),
     (6.02, 2.52, .374), (11.59, 2.58, .345))
)


def project(x, z):
    x, z = x - CENTER[0], z - CENTER[1]
    return CO*x + SI*z, -SI*x + CO*z


def world(u, v):
    return CENTER[0] + CO*u - SI*v, CENTER[1] + SI*u + CO*v


def smooth(s):
    k = np.clip(s, 0., 1.)
    return k*k*(3. - 2.*k)


def line(u, v, lo, hi, centre):
    return np.hypot(u-np.clip(u, lo, hi), v-centre)


def path(u, v):
    """Signed surface mask, bed height and off-road shoulder.

    The banks are circular ridges. Their lateral slope grows smoothly
    towards the crown so that a narrow turning radius is still rideable.
    """
    u, v = np.broadcast_arrays(u, v)
    width = np.full(u.shape, 30.)
    berm = np.full(u.shape, -.3)
    worn = np.full(u.shape, 30.)

    def blend(distance, half, rise, fall=1.94):
        edge = distance-half
        h = rise*smooth(1.-np.maximum(edge, 0.)/fall)
        np.minimum(width, edge, out=width)
        np.minimum(worn, distance, out=worn)
        np.maximum(berm, h, out=berm)

    def crest(x, p, length, height):
        return height*(.5+.5*np.cos(math.pi*np.minimum(1., abs((x-p)/length))))

    def bed(x):
        return .262 + .012*np.sin(x*.48) - .009*np.cos(x*1.14)

    for sign, hills in zip((-1., 1.), ROLLERS):
        straight = line(u, v, -LONG, LONG, sign*OUTSIDE)
        h = bed(u)
        for pos, length, height in hills:
            h += crest(u, pos, length, height)
        blend(straight, W, h)
        for turn in (-1., 1.):
            x = turn*u
            inner = line(x, v, SHORT, LONG, sign*INSIDE)
            top = 9.83 + .365*turn + .233*sign
            height = .327+.051*sign*turn
            blend(inner, W, bed(x)+crest(x, top, 2.83, height))

    def half_turn(x, z, radius, wide):
        # x measures outward along the straight, z across its end.
        # Both degenerate end caps are rounded, without flat corner facets.
        rho = np.hypot(x, z)
        distance = np.where(x < 0., np.hypot(x, abs(z)-radius), abs(rho-radius))
        ramp = smooth((x+.187)/(3.91 if wide else 3.45))
        outside = np.clip((rho-radius)/1.726, -1., 1.)
        depth = (.423 + .371*outside + .089*outside**2) if wide else (
                 .374 + .314*outside + .079*outside**2)
        blend(distance, W + .209*ramp, .263 + np.where(x >= -.18, depth*ramp, .0), 2.79)

    for side in (-1., 1.):
        half_turn(side*u-LONG, v-ARC, R, True)
        half_turn(side*u-LONG, v+ARC, R, True)
        half_turn(SHORT-side*u, v, INSIDE, False)

    # The low entrance mound in the photograph joins the edge of the
    # square. There is also a short web between the two middle banks.
    apron = np.maximum(abs(v)-3.425+np.maximum(-u-20., .0)*.129, abs(u+19.2)-3.81)
    deck = smooth((-u-14.79)/2.86)*smooth((u+23.06)/2.94)
    blend(apron + W, W, .276*deck + crest(u, -18.95, 2.69, .245), 1.04)
    link = np.maximum(abs(u)-2.126, abs(v)-4.012+.18*abs(u))
    join = .752 * np.maximum(.11, 1.-(v/4.99)**2)*smooth((4.-abs(u))/2.54)
    blend(link + W, W, join, 1.16)
    return width, berm, worn


def route(ds=.477):
    """The centre of each lane in circuit order. Return world x, z."""
    result = []

    def straight(a, b, v):
        n = math.ceil(abs(b-a)/ds)
        result.extend(world(u, v) for u in np.linspace(a, b, n, endpoint=False))

    def arc(x, z, radius, side, direction):
        a = np.linspace(-math.pi*.5, math.pi*.5, math.ceil(math.pi*radius/ds), endpoint=False)
        result.extend(world(x+side*radius*math.cos(t), z+direction*radius*math.sin(t)) for t in a)

    straight(-LONG, LONG, -OUTSIDE)
    arc(LONG, -ARC, R, 1., 1.)
    straight(LONG, SHORT, -INSIDE)
    arc(SHORT, 0., INSIDE, -1., 1.)
    straight(SHORT, LONG, INSIDE)
    arc(LONG, ARC, R, 1., 1.)
    straight(LONG, -LONG, OUTSIDE)
    arc(-LONG, ARC, R, -1., -1.)
    straight(-LONG, -SHORT, INSIDE)
    arc(-SHORT, 0., INSIDE, 1., -1.)
    straight(-SHORT, -LONG, -INSIDE)
    arc(-LONG, -ARC, R, -1., -1.)
    return result + [result[0]]


def geometry():
    v, u = np.mgrid[VMIN:VMAX+.0001:STEP, UMIN:UMAX+.0001:STEP]
    edge, bed, worn = path(u, v)
    # Round off the packed shoulders. Keep both tyre probes on the same
    # differentiable profile, including when cutting a corner diagonally.
    bed = nd.gaussian_filter(bed, 2.1)
    for _ in range(13):
        a, b = np.gradient(bed, STEP, STEP)
        hard = smooth((nd.maximum_filter(np.hypot(a, b), size=7)-.337)/.088)
        bed += (nd.gaussian_filter(bed, 1.79)-bed)*hard*.786
    # A thin skirt under the terrain hides the outline of the grid.
    inset = np.minimum.reduce((u-UMIN, UMAX-u, v-VMIN, VMAX-v))
    perimeter = np.minimum(edge, np.maximum(abs(u)-12.78, abs(v)-5.113))
    bed += .026*smooth((3.48-perimeter)/.51)
    bed -= .083*(1.-smooth((inset-.15)/.36))
    bed -= .063*smooth((perimeter-2.721)/.628)
    dv, du = np.gradient(bed, STEP, STEP)
    normal = np.dstack((-du, np.ones_like(v), -dv))
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    mask = (bed > -.001)
    vertices = np.dstack((u, HIGH + bed, v))
    uv = np.dstack((edge, worn))
    return vertices, normal, uv, mask


def triangles(mask, stride):
    index = np.arange(mask.size).reshape(mask.shape)[::stride, ::stride]
    # Keep one extra ring underneath the ground so the two LOD boundaries
    # cannot leave holes.
    active = nd.maximum_filter(mask, size=stride*2+1)[::stride, ::stride]
    a, b = index[:-1, :-1], index[:-1, 1:]
    c, d = index[1:, 1:], index[1:, :-1]
    sel = active[:-1, :-1] | active[:-1, 1:] | active[1:, 1:] | active[1:, :-1]
    return np.stack((a, b, c, a, c, d), axis=-1)[sel].reshape(-1)


def save(pathname):
    xyz, normal, uv, mask = geometry()
    fine, middle, far = (triangles(mask, k) for k in (1, 2, 4))
    with pathname.open('wb') as out:
        out.write(struct.pack('<IIfIII', mask.shape[1], mask.shape[0], STEP,
                              len(fine), len(middle), len(far)))
        for arr in (xyz, normal, uv):
            out.write(arr.astype('<f4').tobytes())
        for arr in (fine, middle, far):
            out.write(arr.astype('<i4').tobytes())


def place(gx, gz, hgt, stone, paved, dirt, x0, z0, data):
    lay_plaza(gx, gz, hgt, stone, paved, dirt, x0, z0)
    save(data / 'yashlek.bin')
    i, j = int(-585-x0), int(-19-z0)
    sl = np.s_[j:j+124, i:i+118]
    sub = np.s_[j//2:(j+124)//2, i//2:(i+118)//2]
    u, v = project(gx[sub], gz[sub])
    h = hgt[sub]
    gap = np.hypot(np.maximum(abs(u+.34)-26.45, .0),
                   np.maximum(abs(v)-18.18, .0))
    k = smooth(1.-gap/np.where(v > 0., 8.67, 13.69))
    h += (HIGH-h)*k
    # A gently descending band of pavers runs outside the rollers. It
    # stops above the lower promenade, clear of the stream crossing.
    u, v = project(np.arange(i, i+118)[None, :]+x0+.5,
                   np.arange(j, j+124)[:, None]+z0+.5)
    apron = ((u > -33.) & (u < -20.51) & (v > -9.19) & (v < 13.87))
    band = ((abs(u) < 23.) & (abs(v-16.47) < 1.86))
    square = ((abs(u-19.71) < 2.52) & (v > -13.91) & (v < 15.92))
    p = apron | band | square
    stone[sl][p] = 1.
    paved[sl][p] = 0.
    dirt[sl][p] = 0.
    edge, _, _ = path(u, v)
    track = smooth((.5-edge)/1.01)
    inside = edge < 2.517
    # Mark the surface as occupied so meadow foliage stays off the
    # tarmac. The shader draws the actual verges from the signed edge.
    paved[sl][inside] = track[inside]
    stone[sl][inside] = 1.-track[inside]
    dirt[sl][inside] = 0.


def plant(trees):
    u, v = project(trees[:, 0], trees[:, 1])
    return trees[~((abs(u+2.) < 26.) & (abs(v) < 20.48))]

# The axis of the second site comes from the parallel seams of paving
# and the visible corners of the platform, not the orientation of a bend.
PLAZA = (-565., 81.)
C, S = math.cos(.81), math.sin(.81)


def plaza_xy(u, v):
    return PLAZA[0]+C*u+S*v, PLAZA[1]-S*u+C*v


def plaza_uv(x, z):
    x, z = x-PLAZA[0], z-PLAZA[1]
    return C*x-S*z, S*x+C*z


def lay_plaza(gx, gz, hgt, stone, paved, dirt, x0, z0):
    i, j = int(-628-x0), int(17-z0)
    sl = np.s_[j:j+140, i:i+146]
    sub = np.s_[j//2:(j+140)//2, i//2:(i+146)//2]
    u, v = plaza_uv(gx[sub], gz[sub])
    h = hgt[sub]
    low = 2.08
    # The upper and lower walks meet on inset steps by the
    # drinking spring. Leave a bed below the curved concrete parapet.
    west = np.maximum(-u-24.65, -u-v-18.33)
    gap = np.maximum.reduce((west, u-38.8, -v-14.26, v-16.21))
    k = smooth(1.-gap/np.where(u < -.5, 5.86, 11.6))
    h += (HIGH-h)*k
    outer = smooth((u+38.5)/10.88)*smooth((49.7-u)/10.88)
    reach = smooth((38.39-v)/3.41)
    depth = smooth((v-10.23)/4.21)
    # Narrow toes of the earth bank on both exits slope down away from
    # the railings. The stream and both old bridges keep their levels.
    side = smooth((u+30.86)/8.41)*smooth((44.41-u)/7.28)
    ramp = smooth((v-10.15)/15.23)
    drop = depth*side + (1.-side)*ramp
    h += (low-h)*drop*outer*reach
    # Stay flush with the 3.81 m edge of the concrete bowl. It runs
    # across the far west wing at an angle to the square, then curves
    # round to the opening towards the short flight of timber steps.
    rim_z = np.interp(u, [-42., -35., -31., -29., -27., -25., -23., -21., -19., -17., -15., -13.],
                      [13.35, 13.66, 12.95, 10.77, 9.18, 8.82, 6.26, 2.03, .04, -3.86, -7.33, -11.2])
    edge = smooth((u+46.)/7.43)*smooth((-u-12.14)/4.21)*smooth((v+23.)/6.)
    front = smooth((rim_z+4.41-v)/4.41)
    h += (3.81-h)*front*edge
    # Room to read the small memorial above the benches on Lyzhnaya.
    dx, dz = gx[sub]+629.73, gz[sub]-95.32
    ledge = smooth(1.-np.hypot(np.maximum(abs(dx)-1.21, 0.), np.maximum(abs(dz)-.95, 0.))/4.41)
    h += (12.74-h)*ledge
    u, v = plaza_uv(np.arange(i, i+146)[None, :]+x0+.5,
                    np.arange(j, j+140)[:, None]+z0+.5)
    upper = (u+v > -18.64) & (v >= -13.72) & (u < 38.41) & (u > -24.84) & (v < 19.56)
    lower = (abs(u) < 39.57) & (v > 19.52) & (v < 27.96)
    tongues = (abs(u) < 39.42) & (abs(u)-34.1 > v-31.83) & (v > 25.) & (v < 34.18)
    paving = upper | lower | tongues
    stone[sl][paving] = 1.
    paved[sl][paving] = 0.
    dirt[sl][paving] = 0.
    # The two narrow service columns stand in a round soil opening.
    island = np.hypot(u-28.68, v+5.33) < 2.526
    stone[sl][island] = 0.
    dirt[sl][island] = .981
