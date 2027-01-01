"""Round the close-up hand meshes, including the winter gloves."""
import numpy as np

if __package__:
    from .folk_details import SKIN, TRIM, unit
    from .folk_portraits import divide, dot
else:
    from folk_details import SKIN, TRIM, unit
    from folk_portraits import divide, dot


def islands(down, edges, start):
    """The thumb separates above the knuckles, then the four fingers.

    Follow the welded surface rather than a texture island. In particular
    the gloves have no hand UVs and the nail beds have their own seams.
    """
    a, b = edges[(down[edges] > start).all(1)].T
    component = np.arange(len(down))
    for _ in range(50):
        previous = component.copy()
        np.minimum.at(component, a, previous[b])
        np.minimum.at(component, b, previous[a])
        component = component[component]
        if np.array_equal(component, previous):
            break
    sizes = np.bincount(component, minlength=len(down))
    labels = np.flatnonzero(sizes > 16)
    return [np.flatnonzero(component == label) for label in labels[np.argsort(sizes[labels])]]


def round_pad(p, ids, scale, radius):
    # Find the axis of the last phalanx from two neighbouring sections.
    # A rounded cap restores the volume lost as the source tapers towards
    # the nail. Keep the nail bed and original differences in finger length.
    local = p[ids]/scale
    depth = local[:, 1]-local[:, 1].min()
    near = local[(depth < .011) & (depth > .002)].mean(0)
    far = local[(depth < .023) & (depth > .012)].mean(0)
    axis = unit(near-far)
    along = (local-near) @ axis
    end = along.max()-radius
    radial = local-near-np.minimum(along, end)[:, None]*axis
    distance = np.linalg.norm(radial, axis=1)
    gain = np.clip((radius-distance)/np.maximum(distance, .0001), -.34, 1.)
    blend = np.clip((along-end+.016)/.013, 0., 1.)
    p[ids] += scale*(.78*gain*blend)[:, None]*radial


def normals(points, patch):
    total = np.zeros_like(points)
    for i in range(3):
        a, b, c = np.roll(patch, i, axis=1).T
        x, y = unit(points[c]-points[a]), unit(points[b]-points[a])
        angle = np.arccos(np.clip(dot(x, y), -1., 1.))
        np.add.at(total, a, unit(np.cross(x, y))*angle[:, None])
    return unit(total)


def hands(mesh, knuckle):
    # Work in the same space as the finger rig. The hinge positions vary
    # between adults and children, as do the widths of the gloves.
    scale = abs(knuckle[0])/.24
    rigid = np.isin(mesh.joint[:, 0], (8, 16)) & (mesh.weight[:, 0] == 255)
    rigid &= np.isin(mesh.slot, (SKIN, TRIM))
    rigid &= mesh.xyz[:, 1] < knuckle[1]+.067*scale
    faces = np.flatnonzero(rigid[mesh.tri].all(1))
    tri = mesh.tri[faces].copy()
    ids, index = np.unique(tri, return_inverse=True)
    # Keep one geometric control point per position, but interpolate both
    # texture coordinates independently when splitting a seam.
    _, rep, weld = np.unique(np.rint(mesh.xyz[ids]*1.e6).astype(int), axis=0,
                             return_index=True, return_inverse=True)
    patch = weld[index.reshape(-1, 3)]
    raw = np.stack((patch, np.roll(patch, -1, axis=1)), axis=2)
    edges, order, count = np.unique(np.sort(raw.reshape(-1, 2), axis=1), axis=0,
                                    return_inverse=True, return_counts=True)
    a, b = edges.T
    p = mesh.xyz[ids[rep]].astype(float)
    down = (knuckle[1]-p[:, 1])/scale
    boundary = np.zeros(len(p), bool)
    boundary[edges[count != 2].ravel()] = True
    groups = islands(down, edges, -.025)
    if len(groups) != 4:
        raise ValueError('Missing thumb on PED4 hand')
    thumb = np.zeros(len(p), bool)
    thumb[np.concatenate(groups[:2])] = True
    # Unfold the thumb from inside the index finger. Orient the pad toward
    # the remaining fingers and preserve a continuous web at its base.
    side = -np.sign(p[:, 0])
    x = (p[:, 0]*side-knuckle[0])/scale
    z = (p[:, 2]-knuckle[2])/scale
    reach = np.clip(down+.025, 0., .059)*thumb
    tip = np.minimum(1., reach/.026)
    p[:, 0] += side*scale*(.73*reach-.23*tip*(x-.016))
    p[:, 2] += scale*(.39*reach-.10*tip*(z-.033))
    p[:, 1] += scale*tip*(.15*reach+.42*(x-.016)+.22*(z-.033))
    # Soften the reverse bend at the first joint in the underlying cast.
    # Let fingers converge towards the middle of the hand at the nails.
    ease = np.clip((down+.005)/.026, 0., 1.)*(~thumb)
    arch = .0052*np.exp(-((down-.037)/.019)**2)-.0058*np.exp(-((down-.014)/.014)**2)
    p[:, 0] += side*scale*ease*arch
    p[:, 2] -= .145*scale*ease*np.clip(down/.068, 0., 1.)*z

    # Gently relax the faceted contours. Use shorter edges more heavily,
    # especially along the finger pads. Leave forearm weights untouched.
    amount = np.clip((down+.051)/.029, 0., 1.)*(~boundary)
    for _ in range(2):
        length = np.linalg.norm(p[b]-p[a], axis=1)
        weight = 1./np.maximum(length, .002*scale)
        delta, total = np.zeros_like(p), np.zeros(len(p))
        for i, j in ((a, b), (b, a)):
            np.add.at(delta, i, weight[:, None]*(p[j]-p[i]))
            np.add.at(total, i, weight)
        step = delta/np.maximum(total[:, None], 1.)
        strength = np.minimum(.51, .0021*scale/np.maximum(np.linalg.norm(step, axis=1), 1.e-9))
        p += (strength*amount)[:, None]*step
    lining = .002 if mesh.slot[ids[0]] == TRIM else .0
    digits = [digit for digit in islands(down, edges, .027) if down[digit].max() > .04]
    if len(digits) != 8:
        raise ValueError('Missing fingertip on PED4 hand')
    for digit in digits:
        little = down[digit].max() < .064
        round_pad(p, digit, scale, (.0066 if little else .0078)+lining)
    n = normals(p, patch)
    mesh.xyz[ids] = p[weld]
    mesh.normal[ids] = unit(mesh.normal[ids]*(1.-amount[weld, None])+n[weld]*amount[weld, None])

    # Split long and curved edges. Limit the arc of each new point by
    # both adjacent triangle altitudes to protect the thin nail borders.
    line = p[b]-p[a]
    length = np.linalg.norm(line, axis=1)
    bend = np.sqrt(np.clip(1.-dot(n[a], n[b]), 0., 1.))
    split = (count == 2) & (length > .003*scale) & (length*(.38+bend) > .0058*scale)
    i, j, k = p[patch.T]
    area = np.linalg.norm(np.cross(j-i, k-i), axis=1)
    height = np.full(len(a), np.inf)
    np.minimum.at(height, order.ravel(), np.repeat(area, 3))
    cap = np.minimum(.18*height/np.maximum(length, 1.e-9), .0015*scale)
    lift = (n[b]*dot(line, n[b])[:, None]-n[a]*dot(line, n[a])[:, None])*.142
    lift *= np.minimum(1., cap/np.maximum(np.linalg.norm(lift, axis=1), 1.e-9))[:, None]
    midpoints = .5*(p[a]+p[b])+lift
    charts = np.stack((tri, np.roll(tri, -1, axis=1)), axis=2)
    pairs, first, order_uv = np.unique(np.sort(charts.reshape(-1, 2), axis=1), axis=0,
                                        return_index=True, return_inverse=True)
    ref = order.ravel()[first]
    added = split[ref]
    ids = np.full(len(ref), -1, dtype='<i4')
    ids[added] = np.arange(added.sum())+len(mesh.xyz)
    mid = ids[order_uv.reshape(-1, 3)]
    i, j = pairs[added].T
    e = ref[added]
    xyz = midpoints[e]
    normal = unit(n[a[e]]+n[b[e]])
    uv = (mesh.uv[i]+mesh.uv[j])*.5
    shade = np.rint((mesh.shade[i].astype(float)+mesh.shade[j])*.5)
    for key, extra in [('xyz', xyz), ('normal', normal), ('uv', uv), ('shade', shade),
                       ('mat', mesh.mat[i]), ('joint', mesh.joint[i]), ('weight', mesh.weight[i])]:
        base = getattr(mesh, key)
        setattr(mesh, key, np.concatenate((base, extra.astype(base.dtype))))
    children = divide(mesh.xyz, tri, mid)
    mesh.tri[faces] = tri
    mesh.tri = np.vstack((mesh.tri, children))


def finish(crowd):
    for season, people in enumerate(crowd.figures):
        for kind, levels in enumerate(people):
            hands(levels[0][0], crowd.poses[season, kind, -1, 0, 1, :3])
