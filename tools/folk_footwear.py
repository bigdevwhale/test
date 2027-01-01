"""Fit outsoles, bindings and fastenings to the skinned shoes in PED4.

The base shell and ground contacts are retained. The shoe cut also drives
the two lower detail levels in walker_drape.gdshaderinc.
"""
import numpy as np
from scipy.spatial import cKDTree

if __package__:
    from . import folk_details as geo, folk_shoes as shoes
else:
    import folk_details as geo
    import folk_shoes as shoes


CANVAS, RUNNER, LOAFER, DERBY, STRAP, BOOT, HIKER = range(7)
WELT, SADDLE, TAB = 140, 151, 152
CORD = 73


def cut(kind, season):
    if season == 2:
        return HIKER if kind in (0, 11, 16, 23, 24, 26) else BOOT
    if kind >= 24:
        return STRAP
    if kind in (11, 16, 17, 23):
        return RUNNER
    if season == 0 and kind in (6, 7, 9, 18, 19, 21):
        return LOAFER
    if kind in (2, 3, 4, 10, 12, 13, 14) or (season == 1 and kind in (6, 7, 8, 9, 18, 19, 20, 21)):
        return DERBY
    return CANVAS


def add(trim, vamp, tag, xyz, normal, tri, uv, joint, load):
    """Untextured shoe parts have their own material code in CUSTOM2.a."""
    p = xyz.reshape(-1, 3)
    trim.put(p, normal.reshape(-1, 3), tri, geo.SHOES, 0, uv)
    _, _, _, _, bone, weight, shade, _ = trim.parts[-1]
    bone[:] = joint
    weight[:] = load
    shade[:, 1:3] = np.clip(np.rint(((p-vamp.lo)/vamp.span)[:, [0, 2]]*255.), 0, 255)
    shade[:, 3] = tag


def support(points, z):
    """Lower envelope of the existing shoe as it rolls from heel to toe.

    The children's bind poses have the heel up to 27 mm above the toe.
    A flat outsole changes the first ground contact on those poses. Keep
    the new tread behind every original contact plane instead, including
    the steeper angles of the running and stair animations.
    """
    slope = np.linspace(-1., 1.5, 151)
    intercept = (points[:, 1, None]-points[:, 2, None]*slope).min(axis=0)
    return (intercept+z[:, None]*slope).max(axis=1)


def sole(trim, vamp, shell, style, skin):
    """Trace the footprint of this shoe, preserving its arch and toe spring."""
    m = trim.base
    scale = vamp.scale
    low = shell & (m.xyz[:, 1] < .057*scale)
    tri = m.tri[low[m.tri].all(1)]
    # Intersect radial lines with the projected outsole edges. The outer
    # hit retains the indentation at the waist, unlike a convex hull.
    centre = (vamp.lo+vamp.hi)[[0, 2]]*.5
    a = m.xyz[tri.ravel()][:, [0, 2]]-centre
    b = m.xyz[np.roll(tri, -1, 1).ravel()][:, [0, 2]]-centre
    arcs = 40
    angle = np.arange(arcs)*2.*np.pi/arcs-np.pi
    rays = geo.unit(np.c_[np.sin(angle), np.cos(angle)]*vamp.span[[0, 2]])
    dx, dz = rays.T[:, :, None]
    x, z = a.T
    vx, vz = (b-a).T
    det = dx*vz-dz*vx
    inv = 1./np.where(abs(det) < 1.e-10, 1., det)
    u = (x*vz-z*vx)*inv
    v = (dz*x-dx*z)*inv
    hit = (abs(det) > 1.e-10) & (v >= -1.e-5) & (v <= 1.00001)
    length = np.where(hit, u, .0).max(1)
    if length.min() < .019*scale:
        raise ValueError('Missing edge of shoe outsole')
    mean = .5*(np.roll(length, 1)+np.roll(length, -1))
    length += np.clip(.34*(mean-length), -.0009*scale, .0015*scale)
    line = centre+length[:, None]*rays
    s = np.clip((line[:, 1]-vamp.lo[2])/vamp.span[2], .0, 1.)
    # Ground contact stays on the PED4 sole. Both toe and waist lift,
    # while the heel flares for a running shoe and narrows on a loafer.
    sport = style in (RUNNER, HIKER)
    leather = style in (LOAFER, DERBY, BOOT)
    heel = 1.-np.clip((s-.14)/.52, .0, 1.)
    toe = np.maximum(.0, (s-.68)/.32)**2
    arch = np.exp(-((s-.371)/.132)**2)
    rise = (.009 if leather else .007)*toe
    bottom = .0018+rise+(.0065 if leather else .002)*arch
    depth = (.026, .031, .028, .028, .029, .031, .034)[style]
    top = depth+rise+(.011 if sport else .002)*heel+.002*arch
    width = (.0038 if leather else .0055)+(.0052 if sport else .0007)*heel
    # The widest point of the lower lip is one half-width beyond the
    # traced footprint. Raise the top with it to retain a padded midsole.
    floor = support(m.xyz[shell], line[:, 1]+.52*width*scale*rays[:, 1])/scale
    bottom = np.maximum(bottom, floor+.0012)
    top = np.maximum(top, bottom+.78*depth)
    # The turned upper edge slides inside the vamp. Keep the two lowest
    # rows close together for a distinct, rounded rubber contact edge.
    t = np.array([.0, .079, .303, .82, .965, 1.])
    profile = width*np.array([-.61, .52, .95, 1., .46, -1.96])[:, None]
    radius = length+profile*scale
    points = np.zeros((len(t), arcs, 3))
    points[:, :, 0] = centre[0]+radius*dx.T
    points[:, :, 2] = centre[1]+radius*dz.T
    points[:, :, 1] = scale*(bottom+(top-bottom)*t[:, None])
    along = np.roll(points, -1, 1)-np.roll(points, 1, 1)
    normals = geo.unit(np.cross(along, np.gradient(points, axis=0)))
    # Four nearest corners yield a continuous load across the toe hinge.
    ids = np.flatnonzero(low)
    d, idx = cKDTree(m.xyz[ids][:, [0, 2]]).query(line, k=4)
    coeff = 1./(.002+d)**2
    joint, load = skin(m, ids[idx], coeff/coeff.sum(1, keepdims=True))
    path = np.r_[0., np.linalg.norm(np.diff(line, axis=0), axis=1).cumsum()]
    uv = np.c_[np.tile(path, len(t)), t.repeat(arcs)]
    add(trim, vamp, WELT+style, points, normals, shoes.bands(len(t), arcs), uv,
        np.tile(joint, (len(t), 1)), np.tile(load, (len(t), 1)))


def band(trim, vamp, centre, side, style):
    """A saddle over the loafer or one of two hook-and-loop straps."""
    loafer = style == LOAFER
    half = .047 if loafer else .035
    u = np.linspace(-1., 1., 11)
    v = np.array([-1., -.83, .0, .83, 1.])
    across, along = np.meshgrid(u, v)
    a, b = across.ravel(), along.ravel()
    s = centre+half*b+.019*side*a+.033*a*a
    for width in (.343, .31, .274, .245):
        try:
            p, _, joint, load = vamp.sample(vamp.offset+width*a*vamp.span[0],
                                              vamp.lo[2]+s*vamp.span[2])
            break
        except ValueError:
            continue
    else:
        raise ValueError('Missing vamp below shoe strap')
    p[:, 1] += vamp.scale*(.0013+.0038*(1.-b**8)-.006*a**8)
    p = p.reshape(len(v), len(u), 3)
    normal = geo.unit(np.cross(np.gradient(p, axis=0), np.gradient(p, axis=1)))
    base = np.arange(len(a)).reshape(across.shape)[:-1, :-1].ravel()
    tri = base[:, None]+np.array([0, 1, 1+len(u), 0, 1+len(u), len(u)])
    add(trim, vamp, SADDLE if loafer else TAB, p, normal, tri.reshape(-1, 3),
        np.c_[.5+.5*side*a, .5+.5*b], joint, load)


def binding(trim, vamp, style):
    """An apron seam following the toe, or piping below the straps."""
    a = np.linspace(-np.pi*.54, np.pi*.54, 18)
    for width in (.292, .258, .221):
        x = vamp.offset+width*np.sin(a)*vamp.span[0]
        reach = .217 if style == LOAFER else .15
        z = vamp.lo[2]+(.666+reach*np.cos(a))*vamp.span[2]
        try:
            p, _, joint, load = vamp.sample(x, z)
            break
        except ValueError:
            continue
    else:
        raise ValueError('Missing toe below apron seam')
    p[:, 1] += .00071*vamp.scale
    p[[0, -1], 1] -= .004*vamp.scale
    trim.tube(p, (.00186 if style == LOAFER else .00138)*vamp.scale,
              geo.SHOES, normal=(0., 1., 0.), count=5)
    _, _, _, _, bone, weight, shade, _ = trim.parts[-1]
    bone[:] = joint.repeat(5, 0)
    weight[:] = load.repeat(5, 0)
    shade[:, 3] = CORD


def eyelets(trim, vamp):
    """Seat small punched rings around the four rows of woven laces."""
    widths = vamp.span[0]*np.linspace(.205, .178, 4)
    x = vamp.offset+widths[:, None]*np.array([-1., 1.])
    z = vamp.lo[2]+vamp.span[2]*np.linspace(.528, .714, 4)
    p, n, joint, load = vamp.sample(x.ravel(), z.repeat(2))
    u = geo.unit(np.cross(n, (1., 0., 0.)))
    v = np.cross(n, u)
    a = np.arange(6)*2.*np.pi/6.
    radial = np.cos(a)[:, None]*u[:, None]+np.sin(a)[:, None]*v[:, None]
    size = np.array([.0021, .00392])[None, :, None, None]
    xyz = p[:, None, None]+vamp.scale*(radial[:, None]*size+n[:, None, None]*.00096)
    normal = geo.unit(n[:, None, None]+np.array([-.31, .31])[None, :, None, None]*radial[:, None])
    tri = shoes.bands(2, 6)[None, :, ::-1]+np.arange(8)[:, None, None]*12
    uv = np.tile(np.c_[np.repeat([0., 1.], 6), np.tile(a/(2*np.pi), 2)], (8, 1))
    shoes.attach(trim, xyz.reshape(-1, 3), normal.reshape(-1, 3), tri.reshape(-1, 3), uv,
                 joint.repeat(12, 0), load.repeat(12, 0), 192)


def original_strips(m):
    # One leather shoe includes four separate low-poly strips on the tongue.
    # These are independent of the PED4 woven laces and need retiring too.
    u, v = m.uv.T
    return (m.slot == geo.SHOES) & (m.shade[:, 3] == 32) & (u > .51) & (u < .55) & (v > .44) & (v < .47)


def shoe(trim, side, style, skin):
    m = trim.base
    shell = (m.slot == geo.SHOES) & (m.xyz[:, 0]*side > 0) & np.isin(m.shade[:, 3], (32, 128))
    shell &= ~original_strips(m)
    vamp = shoes.Vamp(m, shell)
    sole(trim, vamp, shell, style, skin)
    if style == LOAFER:
        binding(trim, vamp, style)
        band(trim, vamp, .60, side, style)
    elif style == STRAP:
        binding(trim, vamp, style)
        for centre in (.537, .634):
            band(trim, vamp, centre, side, style)
    elif style in (DERBY, RUNNER, CANVAS):
        eyelets(trim, vamp)
    return vamp
