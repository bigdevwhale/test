"""Close-camera garment details in the final PED4 bind pose.

The mesh extension and the player use the original bone indices and the
existing opaque draw call. All distances in this file are in metres.
"""
import numpy as np

if __package__:
    from . import folk_bindings as bindings, folk_details as geo, folk_shoes as shoes, folk_footwear as feet
    from .folk_portraits import divide, dot
else:
    import folk_details as geo
    import folk_shoes as shoes
    import folk_footwear as feet
    import folk_bindings as bindings
    from folk_portraits import divide, dot

# CUSTOM2.g identifies hardware within the trim material. The sleeves use
# TOP with layer -1, so their knit bindings follow the same drape as the cuff.
ZIP_TAPE = 12
SLIDER, EYELET, BRAID, TOGGLE, BUCKLE = range(201, 206)


def skin(m, faces, coeff):
    """Interpolate, merge shared bones and quantise back to four weights."""
    weights = np.zeros((len(faces), 25))
    np.add.at(weights, (np.arange(len(faces))[:, None, None], m.joint[faces]),
              np.asarray(coeff)[..., None]*m.weight[faces])
    joint = np.argsort(-weights, axis=1)[:, :4]
    load = np.maximum(0., np.rint(np.take_along_axis(weights, joint, axis=1)))
    load[:, 0] += 255.-load.sum(1)
    return joint, load


def quilt(mesh, scale):
    """Give the padded rows room to expand on the close coat silhouettes."""
    mask = (mesh.slot == geo.EXTRA) & (mesh.mat[:, 0] == 14.)
    if not mask.any():
        return
    faces = np.flatnonzero(mask[mesh.tri].all(1))
    tri = mesh.tri[faces]
    pairs = np.stack((tri, np.roll(tri, -1, axis=1)), axis=2)
    edges, index, count = np.unique(np.sort(pairs.reshape(-1, 2), axis=1), axis=0,
                                    return_inverse=True, return_counts=True)
    a, b = edges.T
    delta = mesh.xyz[b]-mesh.xyz[a]
    length = np.linalg.norm(delta, axis=1)
    # One row is 9-12 cm high. Long vertical edges miss the stitch or
    # cross an entire baffle. Keep the wide triangles inside the lining.
    split = ((abs(delta[:, 1]) > .029*scale) | (length > .064*scale)) & (length < .167*scale)
    mid = np.full(len(edges), -1, dtype='<i4')
    mid[split] = len(mesh.xyz)+np.arange(split.sum())
    i, j = edges[split].T
    xyz = (mesh.xyz[i]+mesh.xyz[j])*.5
    normal = geo.unit(mesh.normal[i]+mesh.normal[j])
    # Cap the arc by the smaller of the neighbouring triangle altitudes.
    a, b, c = mesh.xyz[tri.T]
    area = np.linalg.norm(np.cross(b-a, c-a), axis=1)
    limit = np.full(len(edges), np.inf)
    np.minimum.at(limit, index.ravel(), area.repeat(3))
    cap = np.minimum(.0029*scale, .12*limit[split]/length[split])
    # Keep both copies of a split UV seam exactly on the same line.
    curve = .125*dot(delta[split], mesh.normal[j]-mesh.normal[i])
    arc = np.clip(curve, .0, cap)*np.clip((abs(xyz[:, 0])-.018)/.026, .0, 1.)
    xyz += normal*(arc*(count[split] == 2))[:, None]
    joints, weights = skin(mesh, edges[split], .5)
    uv = (mesh.uv[i]+mesh.uv[j])*.5
    shade = np.rint((mesh.shade[i].astype(float)+mesh.shade[j])*.5)
    for key, extra in [('xyz', xyz), ('normal', normal), ('uv', uv), ('shade', shade),
                       ('mat', mesh.mat[i]), ('joint', joints), ('weight', weights)]:
        base = getattr(mesh, key)
        setattr(mesh, key, np.concatenate((base, extra.astype(base.dtype))))
    children = divide(mesh.xyz, tri, mid[index.reshape(-1, 3)])
    a, b, c = mesh.xyz[np.vstack((tri, children)).T]
    if np.min(np.linalg.norm(np.cross(b-a, c-a), axis=1)) < 1.e-9:
        raise ValueError('Collapsed quilting')
    mesh.tri[faces] = tri
    mesh.tri = np.vstack((mesh.tri, children))


def project(m, mask, starts, rays):
    """Outermost intersection of each ray, and the same four influences as the cloth."""
    start = np.asarray(starts, float)[:, None, :]
    aim = np.broadcast_to(rays, (len(start), 3))[:, None, :]
    tri = m.tri[mask[m.tri].all(1)]
    # A zipper is only millimetres wide. Reject distant triangles before
    # expanding the ray-by-triangle arrays on the finer winter garments.
    for axis in np.flatnonzero((aim == 0.).all((0, 1))):
        bounds = m.xyz[tri, axis]
        tri = tri[(bounds.max(1) >= start[:, 0, axis].min()-1.e-6)
                  & (bounds.min(1) <= start[:, 0, axis].max()+1.e-6)]
    a, b, c = m.xyz[tri.T].astype(float)
    e, f = b-a, c-a
    cross = np.cross(aim, f)
    det = (e*cross).sum(2)
    inv = 1. / np.where(abs(det) < 1.e-10, 1., det)
    d = start-a
    u = (d*cross).sum(2)*inv
    other = np.cross(d, e)
    v = (aim*other).sum(2)*inv
    hit = (u >= -1.e-6) & (v >= -1.e-6) & (u+v <= 1.000001) & (abs(det) > 1.e-10)
    if not hit.any(1).all():
        return None
    depth = np.where(hit, (f*other).sum(2)*inv, -np.inf)
    i, j = np.arange(len(start)), np.argmax(depth, axis=1)
    faces = tri[j]
    point = start[:, 0] + aim[:, 0]*depth[i, j, None]
    coeff = np.stack((1.-u[i, j]-v[i, j], u[i, j], v[i, j]), 1)
    joint, load = skin(m, faces, coeff)
    return point, joint, load


def cord(trim, path, radius, joint, weight, tag, loop=False, normal=(0., 0., 1.), count=5, slot=geo.TRIM):
    trim.tube(path, radius, slot, normal=normal, count=count, loop=loop)
    _, _, _, mat, bone, load, shade, _ = trim.parts[-1]
    bone[:] = np.broadcast_to(joint, (len(path), 4)).repeat(count, 0)
    load[:] = np.broadcast_to(weight, (len(path), 4)).repeat(count, 0)
    if slot == geo.SHOES:
        mat[:, 0] = 14.
        shade[:, 3] = tag
    else:
        shade[:, 1] = tag


def bow(trim, vamp, side, winter):
    """Tie both loops and falling ends into the last row of the laces."""
    tag = 235 if winter else 80
    centre = .568
    # A smooth teardrop on each side of the knot. The two loops overlap
    # at different heights and their free ends rest on the instep.
    angle = np.linspace(0., np.pi, 14)
    span = np.sin(angle)
    for sign in (-1, 1):
        # Leave the top eyelet, clear the trouser hem and rise into the knot.
        t = np.linspace(0., 1., 5)
        x = vamp.offset+.205*(1.-t)*sign*side*vamp.span[0]
        z = vamp.lo[2]+(.528+(centre-.528)*t)*vamp.span[2]
        path, _, joint, weight = vamp.sample(x, z)
        path[:, 1] += vamp.scale*(.0095*t+.003*np.sin(np.pi*t)-.001)
        cord(trim, path, vamp.scale*.00194, joint, weight, tag, normal=(0., 1., 0.), count=4, slot=geo.SHOES)
        across = (.245+.021*sign)*span
        along = centre+.005*sign*span-.024*np.sin(2.*angle)*(.54+.46*span)
        x = vamp.offset + across*sign*side*vamp.span[0]
        z = vamp.lo[2] + along*vamp.span[2]
        path, _, joint, weight = vamp.sample(x, z)
        path[:, 1] += vamp.scale*(.0085+.0045*span+.0025*np.cos(angle))
        cord(trim, path, vamp.scale*.00193, joint, weight, tag, normal=(0., 1., 0.), slot=geo.SHOES)
        t = np.linspace(0., 1., 7)
        x = vamp.offset + sign*side*(.205*t+.034*np.sin(t*np.pi))*vamp.span[0]
        z = vamp.lo[2] + (centre+(.117-.021*sign)*t)*vamp.span[2]
        path, _, joint, weight = vamp.sample(x, z)
        path[:, 1] += vamp.scale*(.009+.003*np.sin(np.pi*t)-.006*t*t)
        cord(trim, path, vamp.scale*.00172, joint, weight, tag, normal=(0., 1., 0.), count=4, slot=geo.SHOES)
    # A short roll of cord cinches the loops against the tongue.
    x = vamp.offset+vamp.scale*np.array([-.0065, -.003, .003, .0065])
    path, _, joint, weight = vamp.sample(x, np.full_like(x, vamp.lo[2]+centre*vamp.span[2]))
    path[:, 1] += vamp.scale*.0085
    cord(trim, path, vamp.scale*np.array([.0018, .0046, .0046, .0018]), joint, weight,
         tag, normal=(0., 1., 0.), count=7, slot=geo.SHOES)


def sleeve(trim, height, side, layer):
    """Fit a folded band around the actual section of a long shirt sleeve."""
    m = trim.base
    mask = (m.slot == geo.TOP) & (m.xyz[:, 0]*side > .076*height)
    arm = mask & np.isin(m.joint[:, 0], (7, 15))
    pts = m.xyz[arm]
    if len(pts) < 24:
        return
    low = np.min(pts[:, 1])
    wide = layer == 1
    # The long sweater has a deeper ribbed welt than the poplin shirt.
    scale = height / 1.74
    length = (.045 if wide else .034)*scale
    middle = pts[pts[:, 1] < low + .072*scale][:, [0, 2]]
    centre = (middle.min(0) + middle.max(0))*.5
    arcs = 18
    phi = np.arange(arcs)*2.*np.pi/arcs
    rays = np.column_stack((np.sin(phi), np.zeros(arcs), np.cos(phi)))
    rings = 5
    directions = np.tile(rays, (rings, 1))
    # A very low cross-section can pass through an oblique sleeve opening.
    # Move up just enough to find a closed ring on the shortest side.
    section = mask & np.isin(m.joint[:, 0], (6, 7, 8, 14, 15, 16)) & (m.xyz[:, 1] < low+.141*scale)
    for distance in (.008, .015, .022, .030, .039):
        y = low+distance*scale + length*np.array([0., .059, .16, .91, 1.])
        starts = np.tile([centre[0], 0., centre[1]], (rings*arcs, 1))
        starts[:, 1] = y.repeat(arcs)
        sample = project(m, section, starts, directions)
        if sample is None:
            continue
        points, joint, load = sample
        radius = ((points-starts)*directions).sum(1)
        if radius.min() > .009*scale and radius.max() < .069*scale:
            break
    else:
        raise ValueError(f'No closed sleeve section for {height:g} m, side {side}')
    profile = scale*np.array([-.002, .0031, .0043, .0034, -.0017])
    ring = points + profile.repeat(arcs)[:, None]*directions
    normal = directions.copy()
    normal[:, 1] = np.repeat([-.94, -.48, .0, .29, .89], arcs)
    uv = np.column_stack((np.tile(phi/(2.*np.pi), rings), ((y-y[0])/length).repeat(arcs)))
    trim.put(ring, geo.unit(normal), shoes.bands(rings, arcs), geo.TOP, 0, uv)
    _, _, _, _, bones, weights, shade, _ = trim.parts[-1]
    bones[:] = joint
    weights[:] = load
    shade[:, 1] = int(wide)
    shade[:, 2] = round((height-1.1)*255)


def zip_tape(trim, coat, low, high, scale):
    """Re-cut the coarse placket on the final, simplified coat surface."""
    # Turn both edges back under the cloth. Sample the centre separately
    # so a fold across the chest cannot cover the teeth at the next row.
    across = np.array([-.0074, -.0056, .0, .0056, .0074])*scale
    rows = int(np.ceil((high-low)/(.011*scale)))+1
    cols = len(across)
    for inset in (.0, .004, .009, .014):
        x, y = np.meshgrid(across, np.linspace(low+inset, high-inset, rows))
        starts = np.column_stack((x.ravel(), y.ravel(), np.zeros(x.size)))
        sample = project(trim.base, coat, starts, (0., 0., 1.))
        if sample is not None:
            break
    else:
        raise ValueError('Missing jacket below zip tape')
    p, joint, load = sample
    p = p.reshape(rows, cols, 3)
    p[:, :, 2] += np.array([-.0012, .0022, .0031, .0022, -.0012])*scale
    normal = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0))
    a = np.arange(x.size).reshape(rows, cols)[:-1, :-1].ravel()
    tri = a[:, None]+np.array([0, cols+1, 1, 0, cols, cols+1])
    trim.put(p.reshape(-1, 3), geo.unit(normal.reshape(-1, 3)), tri.reshape(-1, 3), geo.TRIM, 0)
    _, _, _, _, bones, weights, shade, _ = trim.parts[-1]
    bones[:] = joint
    weights[:] = load
    shade[:, 1] = ZIP_TAPE


def zipper(trim, idx, height, hood):
    """Keep the collar of a zipped coat below the scarf, and add its pull."""
    m = trim.base
    scale = height/1.72
    coat = (m.slot == geo.EXTRA) & (np.abs(m.xyz[:, 0]) < .151) & (m.xyz[:, 2] > 0.)
    scarf = (m.slot == geo.INNER) & (m.xyz[:, 1] > .744*height) & (m.xyz[:, 1] < .887*height)
    scarf &= (m.xyz[:, 2] > .052) & (abs(m.xyz[:, 0]) < .079)
    high = min(m.xyz[idx, 1].max()-.004, .866*height)
    top = min(high-.014, .825*height)
    if scarf.any():
        low = np.min(m.xyz[scarf, 1])
        if low > height*.776:
            top = min(top, low-.021)
            high = min(high, low+.006)
    zip_tape(trim, coat, m.xyz[idx, 1].min(), high, scale)
    # The tab rests at a slight angle below a metal bail on the carriage.
    for x, y, z, width, tag in [
            ([0, 0], [9, -9], [0, 2], [6.9, 6.1], SLIDER),
            ([-2, 0, 3], [1, 2, 0], [3, 10, 3], [2, 2, 2], EYELET),
            ([-4, -5, -2, 3, 7, 9, 7, 4], [1, -3, -23, -27, -26, -21, -4, 1],
             [8.2, 9, 8, 8, 8, 8.5, 9, 8.2], 1.64, EYELET)]:
        starts = np.column_stack([x, y, np.zeros(len(x))])*(scale*.001)
        starts[:, 1] += top
        sample = project(m, coat, starts, (0., 0., 1.))
        if sample is None:
            raise ValueError('Missing jacket just below zip')
        path, joint, load = sample
        path[:, 2] += (.005+np.array(z)*.001)*scale
        cord(trim, path, np.array(width)*.001*scale, joint, load, tag,
             loop=len(x)>3, count=7 if tag==SLIDER else 5)
    if hood:
        for side in (-1, 1):
            t = np.insert(np.linspace(.0, 1., 10), 1, .014)
            shift = side*.004
            span = (.124 + shift + .018*np.sin(height*23.)) * scale
            x = side*scale*(.048-.022*t+.006*np.sin(t*7.+side))
            y = top + scale*.006-span*t
            # The string emerges through a small ring pressed into the coat.
            a = np.arange(10)*np.pi*.2
            ring = np.c_[x[0]+.005*scale*np.cos(a), y[0]+.005*scale*np.sin(a), a*0.]
            sample = project(m, coat, ring, (0., 0., 1.))
            if sample is None:
                raise ValueError('Missing jacket below eyelet')
            path, joint, load = sample
            path[:, 2] += .002*scale
            cord(trim, path, .00148*scale, joint, load, EYELET, loop=True)
            sample = project(m, coat, np.c_[x, y, t*0.], (0., 0., 1.))
            if sample is None:
                raise ValueError('Missing front below drawstring')
            path, joint, load = sample
            path[:, 2] += scale*(.008 + .008*np.sin(t*2.7))
            path[0, 2] -= .011*scale
            cord(trim, path, scale*.00265, joint, load, BRAID, count=6)
            # CUSTOM2.b drives bend from the fixed eyelet to the free tip.
            trim.parts[-1][6][:, 2] = np.rint(t.repeat(6)*255.)
            tip = np.array([path[-2], path[-2]*.94+path[-1]*.06, path[-1],
                            path[-1]+(path[-1]-path[-2])*.06])
            cord(trim, tip, np.array([.002, .0037, .0034, .001])*scale,
                 joint[-2:].repeat(2, 0), load[-2:].repeat(2, 0), TOGGLE, count=7)
            trim.parts[-1][6][:, 2] = np.rint(t[-2:].repeat(14)*255.)


def buckle(trim, ids, height):
    """Fit the slider over a measured cross-section of a bag strap."""
    m = trim.base
    uv = m.uv[ids]
    p = m.xyz[ids]
    if np.ptp(uv[:, 1]) < 1.53 or np.ptp(p[:, 1]) < .23:
        return
    row = np.argmin(abs(p[:, 1]-.711*height)+np.maximum(.0, .056-p[:, 2]))
    strip = p[uv[:, 1] == uv[row, 1]]
    if len(strip) < 3 or strip[:, 2].min() < .04 or abs(p[row, 1]/height-.711) > .035:
        return
    _, _, basis = np.linalg.svd(strip-strip.mean(0), full_matrices=False)
    axis, outward, tangent = basis
    if outward[2] < 0:
        outward = -outward
    if tangent[1] < 0:
        tangent = -tangent
    across = strip@axis
    centre = strip[np.argmin(across)]*.5 + strip[np.argmax(across)]*.5
    width = np.ptp(across)*.5+.003
    if not .008 < width < .031:
        return
    scale = height / 1.72
    front = centre + outward*.0048*scale
    x = np.array([-.82, .82, 1., 1., .82, -.82, -1., -1.])
    y = np.array([1., 1., .74, -.74, -1., -1., -.74, .74])
    frame = front + (x*width)[:, None]*axis + (y*.012*scale)[:, None]*tangent
    brace = front + np.array([-1., 1.])[:, None]*width*axis
    for ring in (frame, brace):
        cord(trim, ring, .00196*scale, m.joint[ids[row]], m.weight[ids[row]],
             BUCKLE, loop=len(ring)>2, normal=outward)


def hood_ends(trim, part, height):
    """Close the two open ends of a rolled hood, including its fleece cord."""
    m = trim.base
    points = m.xyz[part]
    if not (.77*height < points[:, 1].min() and points[:, 1].max() < .95*height
            and np.ptp(points[:, 0]) > .16 and points[:, 2].min() < -.06):
        return
    # Weld the UV seam only for the boundary search.
    tri = m.tri[np.isin(m.tri, part).all(1)]
    _, rep, chart = np.unique(points.round(5), axis=0, return_index=True, return_inverse=True)
    faces = chart[np.searchsorted(part, tri)]
    edges = np.stack((faces, np.roll(faces, -1, 1)), axis=2).reshape(-1, 2)
    pairs, count = np.unique(np.sort(edges, 1), axis=0, return_counts=True)
    boundary = part[rep[pairs[count == 1]]]
    for sign in (-1, 1):
        ring = boundary[(m.xyz[boundary, 0]*sign > .04).all(1)]
        if len(ring) < 3:
            continue
        ids, order = np.unique(ring, return_inverse=True)
        edge = m.xyz[ids]
        centre = edge.mean(0)
        centre[2] += .004
        xyz = np.vstack((centre, edge))
        normal = np.zeros_like(xyz)
        normal[:, 2] = 1.
        normal[1:, :2] = (edge[:, :2]-centre[:2])*26.
        tri = np.column_stack((np.zeros(len(ring), int), order.reshape(-1, 2)+1))
        a, b, c = xyz[tri.T]
        reverse = np.cross(b-a, c-a)[:, 2] > 0.
        tri[reverse] = tri[reverse, ::-1]
        trim.put(xyz, geo.unit(normal), tri, 0, 0, (xyz[:, :2]-centre[:2])*2.)
        _, _, _, mat, joint, weight, shade, _ = trim.parts[-1]
        source = np.r_[ids[0], ids]
        mat[:] = m.mat[source]
        joint[:] = m.joint[source]
        weight[:] = m.weight[source]
        shade[:] = m.shade[source]


def check(mesh, first):
    """Reject collapsed fittings and inverted strips before packing."""
    tri = mesh.tri[first:]
    a, b, d = mesh.xyz[tri.T]
    normal = np.cross(b-a, d-a)
    if np.min(np.linalg.norm(normal, axis=1)) < 1.e-9:
        raise ValueError('Flat garment detail')
    if ((normal*mesh.normal[tri].mean(1)).sum(1) >= .0).any():
        raise ValueError('Inverted garment detail')


def finish(cast):
    for season, people in enumerate(cast.figures):
        for kind, lods in enumerate(people):
            mesh = lods[0][0]
            height = float(cast.height[kind])
            if season == 2:
                # The simplified inner lining on the shorter padded jackets
                # hangs below the outer hem. Fold it back into the jacket.
                if kind in (3, 12, 24, 26):
                    edge = height*(.476 if kind < 23 else .479)
                    lining = (mesh.slot == geo.EXTRA) & (mesh.xyz[:, 1] < edge)
                    mesh.xyz[lining, 1] += .83*(edge-mesh.xyz[lining, 1])
                quilt(mesh, height/1.72)
            trim = geo.Trim(mesh)
            first = len(mesh.tri)
            replaced = []
            for slot in (geo.INNER, geo.TRIM):
                for part in geo.parts(mesh, slot):
                    buckle(trim, part, height)
            if season:
                for slot in (geo.EXTRA, geo.TRIM):
                    for part in geo.parts(mesh, slot):
                        hood_ends(trim, part, height)
                for idx in geo.parts(mesh, geo.TRIM):
                    p = mesh.xyz[idx]
                    if np.ptp(p[:, 1]) > .26 and abs(p[:, 0]).max() < .018 and p[:, 2].min() > .0:
                        hood = kind in ((0, 5, 11, 16, 17) if season == 1 else (1, 8, 15, 20, 25, 27))
                        zipper(trim, idx, height, hood)
                        replaced.append(idx)
            style = feet.cut(kind, season)
            slip_on = style in (feet.LOAFER, feet.STRAP)
            strips = feet.original_strips(mesh)
            if strips.any():
                replaced.append(np.flatnonzero(strips))
            if slip_on:
                # The apron seam replaces the original criss-cross laces.
                replaced.append(np.flatnonzero((mesh.slot == geo.SHOES) & (mesh.shade[:, 3] == feet.CORD)))
            if season == 0:
                layer = int(mesh.mat[mesh.slot == geo.TOP, 0][0])
                bindings.summer(trim, kind, height, layer)
                if style == feet.LOAFER:
                    bindings.shoe_lips(trim, height)
            for side in (-1, 1):
                vamp = feet.shoe(trim, side, style, skin)
                if not slip_on:
                    bow(trim, vamp, side, season == 2)
                if season == 0 and layer in (1, 2, 6):
                    sleeve(trim, height, side, layer)
            trim.flush()
            check(mesh, first)
            if replaced:
                # The sidecar can patch face indices but cannot remove old
                # vertices or alter their skin weights. Reuse the old face
                # slots and keep the rest of the original order untouched.
                old = np.flatnonzero(np.isin(mesh.tri[:first], np.concatenate(replaced)).all(1))
                if not 0 < len(old) <= len(mesh.tri)-first:
                    raise ValueError('Missing triangles for replacement fastener')
                mesh.tri[old] = mesh.tri[-len(old):]
                mesh.tri = mesh.tri[:-len(old)]
