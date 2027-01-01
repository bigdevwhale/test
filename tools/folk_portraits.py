"""Close-camera portrait geometry. Input and output are existing PED4 meshes."""
from pathlib import Path

import numpy as np
from PIL import Image

if __package__:
    from .folk_details import SKIN, EYE, HAIR, LASH, Trim, unit
    from .folk_whiskers import grow as facial_hair
    from .folk_groom import arrange
    from .folk_traits import carve, detail_edges
else:
    from folk_details import SKIN, EYE, HAIR, LASH, Trim, unit
    from folk_whiskers import grow as facial_hair
    from folk_groom import arrange
    from folk_traits import carve, detail_edges


def dot(a, b):
    return np.einsum('ij,ij->i', a, b)


def barycentric(points, triangles, epsilon):
    """Interpolate on a 2D chart, excluding triangles seen exactly edge-on."""
    axes = triangles[:, 1:]-triangles[:, :1]
    keep = np.abs(np.linalg.det(axes)) > epsilon
    offset = points[:, None]-triangles[keep, 0]
    d = np.einsum('ijk,jkl->ijl', offset, np.linalg.inv(axes[keep]))
    return np.dstack((1.-d.sum(axis=2), d)), keep


def divide(verts, tri, mid):
    """Split only selected edges, with identical midpoints on both neighbours.

    Keep the old triangle numbers for the first child, so the file only has
    to record changed triangles. Choose the shorter diagonal in a split quad.
    """
    extra = []
    count = (mid >= 0).sum(axis=1)
    for k in range(3):
        v = np.roll(tri, -k, axis=1)
        w = np.roll(mid, -k, axis=1)
        take = (count == 1) & (w[:, 0] >= 0)
        a, b, c = v[take].T
        u = w[take, 0]
        tri[take] = np.column_stack((a, u, c))
        extra.append(np.column_stack((u, b, c)))

        take = (count == 2) & (w[:, 2] < 0)
        a, b, c = v[take].T
        u, t = w[take, :2].T
        tri[take] = np.column_stack((u, b, t))
        one, two = verts[a]-verts[t], verts[u]-verts[c]
        short = dot(one, one) < dot(two, two)
        extra.append(np.column_stack((a, u, np.where(short, t, c))))
        extra.append(np.column_stack((np.where(short, a, u), t, c)))

    full = count == 3
    a, b, c = tri[full].T
    u, v, w = mid[full].T
    tri[full] = np.column_stack((a, u, w))
    extra.extend((np.column_stack((u, b, v)), np.column_stack((w, v, c)), mid[full]))
    return np.vstack(extra).astype('<i4')


def face(mesh, eye, kind):
    # Boundaries stay attached to the original mouth lining, neck and eyes.
    # Limit refinement to the rigid skull patch. Every new vertex inherits
    # the same exact weights, so expressions and all poses still line up.
    q = mesh.xyz-eye
    u, v = mesh.uv.T
    mask = (mesh.slot == SKIN) & (u > .18) & (u < .53) & (q[:, 1] > -.145)
    mask &= (mesh.joint[:, 0] == 4) & (mesh.weight[:, 0] == 255) & (mesh.mat[:, 0] >= 0)
    face_ids = np.flatnonzero(mask[mesh.tri].all(axis=1))
    tri = mesh.tri[face_ids].copy()
    edges = np.stack((tri, np.roll(tri, -1, axis=1)), axis=2)
    pairs, order, count = np.unique(np.sort(edges.reshape(-1, 2), axis=1), axis=0,
                                    return_inverse=True, return_counts=True)
    boundary = np.zeros(len(mesh.xyz), bool)
    boundary[pairs[count != 2].ravel()] = True
    a, b = pairs.T
    length = np.linalg.norm(mesh.xyz[a]-mesh.xyz[b], axis=1)
    bend = np.clip(1.-dot(mesh.normal[a], mesh.normal[b]), 0., 1.)
    ear = (np.abs(v-.49962) > .154) & (np.abs(v-.49962) < .262)
    ear &= (np.abs(q[:, 0]) > .063) & (u > .248) & (u < .365)
    helix = ear[a] & ear[b]
    # Densify long silhouette edges and curved regions around lips, nose,
    # helix and eyelids. Flat regions away from these keep the old topology.
    refine = (length > .0031) & (length*(.34+np.sqrt(bend)) > .0049)
    refine |= helix & (length > .00265)
    # Reserve extra edges for the illuminated lower orbital pad and the
    # fold of the mobile lid. Their curves run across long flat triangles.
    orbit = (np.abs(u-.301) < .029) & (np.abs(np.abs(v-.49962)-.048) < .031)
    orbit &= q[:, 2] > -.021
    refine |= orbit[a] & orbit[b] & (length > .00364)
    refine |= detail_edges(u, v, q, a, b, length)
    refine &= count == 2
    refine &= (mesh.mat[a, 0] == mesh.mat[b, 0]) & (np.abs(v[a]-v[b]) < .16)
    if refine.sum() < 450:
        raise ValueError('Missing high-resolution face chart')
    ids = np.full(len(a), -1, dtype='<i4')
    ids[refine] = np.arange(refine.sum())+len(mesh.xyz)
    mid = ids[order.reshape(-1, 3)]

    # Round sharp ridges in the original decimation without retracting the
    # lash line or flattening the nostrils. Short edges carry more weight.
    points = mesh.xyz.astype(float)
    ring = np.zeros_like(points)
    totals = np.zeros(len(points))
    weight = 1./np.maximum(length, .0025)
    for i, j in [(a, b), (b, a)]:
        np.add.at(ring, i, (points[j]-points[i])*weight[:, None])
        np.add.at(totals, i, weight)
    ring /= np.maximum(totals[:, None], 1.)
    amount = np.where(mask & ~boundary & (totals > 0), .32, 0.)
    amount[ear] *= 1.76
    lid = (np.abs(u-.301) < .016) & (np.abs(np.abs(v-.49962)-.046) < .032)
    amount[lid] *= .25
    amount[(np.abs(u-.405) < .018) & (np.abs(v-.49962) < .042)] *= .41
    step = np.clip(dot(ring, mesh.normal)*amount, -.00125, .00115)
    points += step[:, None]*mesh.normal
    # Even out very short edges at the earlobe without changing the
    # connection of the ear to the cheek or closing the concha.
    points[ear] += ring[ear]*amount[ear, None]*.29
    mesh.xyz[:] = points

    # Cubic point-normal edge at t = 1/2. Bound its distance from the
    # segment to keep narrow folds and the tips of the ears well behaved.
    i, j = pairs[refine].T
    left, right = mesh.normal[i], mesh.normal[j]
    edge = points[j]-points[i]
    sag = (right*dot(edge, right)[:, None]-left*dot(edge, left)[:, None])*.107
    # A thin triangle at a lip corner can otherwise turn inside out.
    p, q, r = points[tri.T]
    area = np.linalg.norm(np.cross(q-p, r-p), axis=1)
    incident = np.full(len(a), np.inf)
    np.minimum.at(incident, order.ravel(), np.repeat(area, 3))
    altitude = incident[refine]/length[refine]
    cap = np.minimum(np.minimum(.00186, length[refine]*.132), .18*altitude)
    sag *= np.minimum(1., cap/np.maximum(np.linalg.norm(sag, axis=1), 1.e-9))[:, None]
    midpoint = (points[i]+points[j])*.5+sag
    normal = unit(left+right)
    uv = (mesh.uv[i]+mesh.uv[j])*.5
    shade = np.rint((mesh.shade[i].astype(float)+mesh.shade[j])*.5)
    for key, extra in [('xyz', midpoint), ('normal', normal), ('uv', uv), ('shade', shade),
                       ('mat', mesh.mat[i]), ('joint', mesh.joint[i]), ('weight', mesh.weight[i])]:
        base = getattr(mesh, key)
        setattr(mesh, key, np.concatenate((base, extra.astype(base.dtype))))
    children = divide(mesh.xyz, tri, mid)
    mesh.tri[face_ids] = tri
    mesh.tri = np.vstack((mesh.tri, children))

    # Angle-weighted normals prevent the longest triangle of a fan from
    # flattening the entire local highlight. Godot uses clockwise winding.
    patch = np.vstack((tri, children))
    # The upper fold is a shelf under the brow. The lower lid rolls into
    # the cheek through a shallower trough. Work in the face chart so
    # lashes, blink and smile stay attached.
    ids = np.unique(patch)
    across = np.abs(mesh.uv[ids, 1]-.49962)
    along = np.clip((across-.024)*19.82, 0., 1.)
    arc = np.clip((across-.046)*51., -2., 2.)
    height = mesh.uv[ids, 0]
    upper = .2884+.0057*arc*arc-.0015*arc
    lower = .3065+along*(.047-.031*along)
    shape = np.exp(-arc**4*.69)
    front = smooth(mesh.normal[ids, 2], .16, .64)
    senior = kind in (4, 9, 10, 14, 21)
    soften = .73 if kind >= 23 else 1.
    crease = np.exp(-((height-upper)/.0028)**2)
    shelf = np.exp(-((height-upper+.0045)/.0042)**2)
    pad = np.exp(-((height-lower+.0054)/.0041)**2)
    trough = np.exp(-((height-lower)/.004)**2)
    volume = (.00066*shelf-.00063*crease)*shape
    age = 1.28 if senior else .86
    volume += (.00045*pad-.00034*trough)*age*smooth(across, .023, .034)*smooth(across, .08, .056)
    mesh.xyz[ids, 2] += volume*soften*front
    mesh.xyz[ids] += carve(mesh, eye, kind, ids)
    total = np.zeros_like(mesh.xyz)
    for k in range(3):
        a, b, c = np.roll(patch, k, axis=1).T
        d, e = unit(mesh.xyz[c]-mesh.xyz[a]), unit(mesh.xyz[b]-mesh.xyz[a])
        n = unit(np.cross(d, e))
        angle = np.arccos(np.clip(dot(d, e), -1., 1.))
        np.add.at(total, a, n*angle[:, None])
    total = unit(total)
    blend = np.concatenate((np.minimum(.75, amount*1.95), np.full(len(i), .55)))
    planes = (height > .249) & (height < .475) & (across < .112)
    planes &= (front > .04) & (blend[ids] > .01)
    blend[ids[planes]] = np.maximum(blend[ids[planes]], .886)
    good = (blend > 0) & (dot(mesh.normal, total) > .40)
    mesh.normal[good] = unit(mesh.normal[good]+blend[good, None]*(total[good]-mesh.normal[good]))
    ear = np.r_[ear & ~boundary, helix[refine]]
    local = patch[ear[patch].any(axis=1)]
    shell = mesh.normal.copy()
    for k in (1, 2):
        x, y = local.ravel(), np.roll(local, k, axis=1).ravel()
        weight = np.clip(.32+dot(mesh.normal[x], mesh.normal[y]), 0., 1.)*.22
        np.add.at(shell, x, weight[:, None]*mesh.normal[y])
    mesh.normal[ear] = unit(shell[ear])

    # Lids overlap the iris. Some rigs have a markedly larger opening,
    # so measure the upper arch on this head before lowering the lid.
    u, v = mesh.uv.T
    orbit = (np.abs(v-.49962)-.046)/.020
    lid = np.exp(-np.clip(orbit, -3., 3.)**4-.5*((u-.299)/.006)**2)
    lid *= (mesh.slot == SKIN) & (mesh.xyz[:, 1] > eye[1]-.041)
    lid *= np.clip((mesh.normal[:, 2]+.32)*1.6, 0., 1.)
    arch = (np.abs(orbit) < .24) & (u > .290) & (u < .296) & (lid > .16)
    opening = mesh.xyz[arch, 1].max()-eye[1]
    extra = np.clip((opening-.0047)*.49, .0, .0023)
    # Keep both corners attached when widening the shortest openings.
    widen = {1: .00059, 2: .00147, 4: .00027, 13: .00096, 16: .00074}.get(kind, 0.)
    shift = np.tanh((u-.302)*510.)
    mesh.xyz[:, 1] += ((.00087-.58*widen)*shift+(widen*.42-extra*.5)*(1.-shift))*lid
    mesh.xyz[:, 2] += .00026*lid


def eyelashes(mesh, eye, kind):
    """Seat each curved lash on the newly smoothed surface of the upper lid."""
    rng = np.random.default_rng(kind*353+19)
    faces = np.flatnonzero((mesh.slot[mesh.tri] == LASH).all(axis=1))
    a, b, tip = mesh.tri[faces].T
    uv = mesh.uv[a]
    # The uv chart folds back inside the eye. Interpolate the outermost
    # intersection to avoid detached roots or a row buried under the skin.
    mask = (mesh.slot == SKIN) & (np.abs(mesh.uv[:, 0]-.298) < .026)
    mask &= (mesh.xyz[:, 2] > eye[2]-.028)
    lids = mesh.tri[mask[mesh.tri].all(axis=1)]
    tex = mesh.uv[lids].astype(float)
    w, keep = barycentric(uv+[.0011, 0.], tex, 1.e-10)
    p = np.einsum('ijk,jkl->ijl', w, mesh.xyz[lids[keep]])
    front = p[:, :, 2] + np.minimum(.0, w.min(axis=2))*.2
    root = p[np.arange(len(a)), front.argmax(axis=1)]
    side = np.sign(root[:, 0])
    t = np.clip((np.abs(uv[:, 1]-.49962)-.034)/.0265, 0., 1.)
    extent = .00669 if len(a) > 40 else .0049
    length = extent*rng.uniform(.72, 1.22, len(a))*(.42+.58*np.sin(2.69*t))
    fan = side*(t*.94-.09+rng.uniform(-.082, .082, len(a)))
    lift = .36+.29*t+rng.uniform(-.13, .12, len(a))
    root[:, 2] -= .00018
    middle = root+length[:, None]*np.column_stack((.44*fan, .19*lift, .54-.13*t))
    end = root+length[:, None]*np.column_stack((fan, lift, .95-.36*t))
    width = rng.uniform(.00018, .00031, (len(a), 1))*np.array([1., .0, .0])
    mesh.xyz[a], mesh.xyz[b], mesh.xyz[tip] = root-width, root+width, end
    points = np.vstack((middle-.54*width, middle+.54*width))
    indices = len(mesh.xyz)+np.arange(len(a))
    other = indices+len(a)
    mesh.tri[faces] = np.column_stack((a, b, indices))
    tri = np.vstack((np.column_stack((indices, b, other)), np.column_stack((indices, other, tip))))
    for key in ('xyz', 'normal', 'uv', 'shade', 'mat', 'joint', 'weight'):
        values = getattr(mesh, key)
        more = points.astype(values.dtype) if key == 'xyz' else values[np.r_[a, b]]
        setattr(mesh, key, np.concatenate((values, more)))
    mesh.tri = np.vstack((mesh.tri, tri)).astype('<i4')

    # Shorter lower lashes start on the outside of the wet rim.
    # Seat each one in the same UV chart as the animated lid, keeping
    # the medial corner clear. A single tapered triangle is sufficient.
    count = 15 if len(a) > 40 else 11
    t = np.tile(np.linspace(.0, 1., count), 2)+rng.uniform(-.027, .027, 2*count)
    across = .035+.024*t
    arc = (across-.046)*51.
    side = np.repeat([-1., 1.], count)
    chart = np.column_stack((.30884-.0026*arc*arc-.0013*arc, .49962+side*across))
    w, keep = barycentric(chart, tex, 1.e-10)
    p = np.einsum('ijk,jkl->ijl', w, mesh.xyz[lids[keep]])
    front = p[:, :, 2]+np.minimum(.0, w.min(axis=2))*.2
    root = p[np.arange(len(t)), front.argmax(axis=1)]
    if not np.all(np.isfinite(root)) or np.max(np.abs(root[:, 1]-eye[1])) > .016:
        raise ValueError(f'Lower lash missed the eyelid of face {kind}')
    extent = rng.uniform(.00148, .00279, len(t))*(.53+.47*np.sin(2.39*t))
    width = rng.uniform(.000064, .000125, (len(t), 1))*np.array([1., 0., 0.])
    sweep = np.sign(root[:, 0])*(.12+.74*t+rng.uniform(-.08, .09, len(t)))
    tangent = np.column_stack((sweep, -.73+.18*t, .73-.33*t))
    points = np.stack((root-width, root+width, root+extent[:, None]*tangent), axis=1)
    normal = np.tile([0., .62, .785], (points.size//3, 1))
    tri = np.arange(points.size//3).reshape(-1, 3)
    trim = Trim(mesh)
    trim.put(points.reshape(-1, 3), normal, tri, LASH, 4, np.repeat(chart, 3, axis=0), 210)
    trim.flush()


def ribbons(hair, paths, width, normal, rng, bundle=False, fringe=False, veil=False):
    """Share the hair surface, with one continuous fibre coordinate per wisp."""
    count, samples = paths.shape[:2]
    points = np.stack((paths-width, paths+width), axis=2).reshape(-1, 3)
    normals = np.repeat(np.broadcast_to(normal, paths.shape).reshape(-1, 3), 2, axis=0)
    strip = (np.arange(count)[:, None]*samples*2+np.arange(samples-1)[None, :]*2).ravel()
    triangles = np.vstack([strip[:, None]+[0, 2, 1], strip[:, None]+[2, 3, 1]])
    v = np.repeat(np.linspace(0., 1., samples), 2)
    coords = np.column_stack((np.tile([0., 1.], count*samples), np.tile(v, count)))
    trim = Trim(hair)
    trim.put(points, normals, triangles, HAIR, 4, coords, 234)
    part = trim.parts[-1]
    part[3][:, 0] = hair.mat[0, 0]
    part[6][:, 1] = 255
    part[6][:, 2] = np.repeat(rng.integers(0, 256, count), samples*2)
    part[6][:, 3] = 160 if fringe else 255 if bundle else 92 if veil else 0
    trim.flush()


def smooth(a, lo, hi):
    t = np.clip((a-lo)/(hi-lo), 0., 1.)
    return t*t*(3.-2.*t)


def gather_tail(hair, eye, scale, group):
    """Keep the original free tips and their individual shoulder weights.

    A few sheets folded toward the neck near the collar, leaving angular
    corners halfway down the tail. Ease them into a common curved envelope.
    Find whole sheets by connectivity, so the adjacent nape stays in place.
    """
    q = (hair.xyz-eye)/scale
    front = np.full(group.max()+1, -np.inf)
    np.maximum.at(front, group, q[:, 2])
    tail = front[group] < -150.
    x, y, z = q[tail].T
    t = np.clip((65.-y)/(65.-y.min()), 0., 1.)
    bow = np.sin(np.pi*t)
    middle = -213.-22.*bow-3.*t
    width = 17.+15.*bow-11.*t
    desired = middle+width*np.tanh((z-middle)/width)
    z += smooth(t, .08, .37)*.84*(desired-z)
    x *= 1.-.39*smooth(t, .61, .98)
    # The nape and main volume curve in opposing directions. Blend
    # towards radial normals through the tie, including back-facing cards.
    radial = unit(np.column_stack((x, .21*(y+64.), z-middle)))
    influence = smooth(t, .11, .33)*.62
    normal = hair.normal[tail]
    normal *= np.where(dot(normal, radial) < 0., -1., 1.)[:, None]
    hair.normal[tail] = unit(normal+(radial-normal)*influence[:, None])
    hair.xyz[tail] = eye+np.column_stack((x, y, z))*scale


def comb_collar(hair, eye, scale, edges):
    """Round the bends of loose hair where it falls over the collar."""
    i, j = edges.T
    a, b = np.r_[i, j], np.r_[j, i]
    q = (hair.xyz-eye)/scale
    # Average along the length of a card. Side edges stay far enough
    # apart to retain the volume of each lock at the shoulder.
    direction = np.abs(unit(q[a]-q[b])[:, 1])
    w = (.22+.78*direction**2)/np.maximum(8., np.linalg.norm(q[a]-q[b], axis=1))
    divisor = np.bincount(a, weights=w, minlength=len(q))
    fade = smooth(-q[:, 1], 29., 88.)*smooth(-q[:, 1], 320., 212.)
    fade *= smooth(np.abs(q[:, 0]), 26., 58.)
    for _ in range(3):
        mean = np.zeros_like(q)
        np.add.at(mean, a, (q[b]-q[a])*w[:, None])
        q += .53*fade[:, None]*mean/np.maximum(1.e-6, divisor[:, None])
    # Tuck the two cheek wisps behind the curve of the jaw.
    front = smooth(q[:, 2], -144., -52.)*smooth(-q[:, 1], 30., 95.)
    q[:, 2] -= 14.*front
    q[:, 1] += 7.*front
    hair.xyz[:] = eye+q*scale


def round_cards(hair, eye, scale):
    """Round the longest turns over the crown, retaining card seams and UVs."""
    from scipy.sparse import coo_matrix
    from scipy.spatial import cKDTree
    from scipy.sparse.csgraph import connected_components

    tri = hair.tri
    pair = np.stack((tri, np.roll(tri, -1, axis=1)), axis=2).reshape(-1, 2)
    if hair.mat[0, 0] in (7, 13):
        # A few short cards stick straight out of the brushed cap. Sink
        # them toward the two main shells before sampling any new guides.
        n = len(hair.xyz)
        links = coo_matrix((np.ones(len(pair)), pair.T), shape=(n, n))
        _, group = connected_components(links, directed=False)
    if hair.mat[0, 0] == 13:
        gather_tail(hair, eye, scale, group)
    if hair.mat[0, 0] == 7:
        base = np.bincount(group)[group] > 300
        points = hair.xyz[~base]
        _, idx = cKDTree(hair.xyz[base]).query(points, k=5)
        surface = hair.xyz[base][idx]
        normals = hair.normal[base][idx]
        separation = np.median(((points[:, None]-surface)*normals).sum(axis=2), axis=1)
        pull = np.maximum(0., separation-.00017)*.97
        hair.xyz[~base] -= hair.normal[~base]*pull[:, None]
    edges, order = np.unique(np.sort(pair, axis=1), axis=0, return_inverse=True)
    if hair.mat[0, 0] == 12:
        comb_collar(hair, eye, scale, edges)
    a, b = edges.T
    rigid = (hair.joint[:, 0] == 4) & (hair.weight[:, 0] == 255)
    turn = np.linalg.norm(hair.normal[a]-hair.normal[b], axis=1)
    length = np.linalg.norm(hair.xyz[a]-hair.xyz[b], axis=1)
    take = rigid[a] & rigid[b] & (length > .024) & (length*turn > .0069)
    if not take.any():
        return
    i, j = edges[take].T
    v = hair.xyz[j]-hair.xyz[i]
    left, right = hair.normal[i], hair.normal[j]
    sag = (right*dot(v, right)[:, None]-left*dot(v, left)[:, None])*.119
    sag *= np.minimum(1., .0018/np.maximum(np.linalg.norm(sag, axis=1), 1.e-9))[:, None]
    mid = np.full(len(a), -1, dtype='<i4')
    mid[take] = np.arange(len(i))+len(hair.xyz)
    def avg(p):
        return (p[i]+p[j])*.5
    hair.xyz = np.vstack((hair.xyz, avg(hair.xyz)+sag))
    hair.normal = np.vstack((hair.normal, unit(left+right)))
    hair.uv = np.vstack((hair.uv, avg(hair.uv)))
    hair.mat = np.vstack((hair.mat, hair.mat[i]))
    hair.joint = np.vstack((hair.joint, hair.joint[i]))
    hair.weight = np.vstack((hair.weight, hair.weight[i]))
    hair.shade = np.vstack((hair.shade, np.rint(avg(hair.shade.astype(float))).astype('u1')))
    extra = divide(hair.xyz, tri, mid[order].reshape(-1, 3))
    hair.tri = np.vstack((tri, extra))


def fringe(hair, body, eye, scale, kind, shell):
    """Trace a part, a forelock and a few fine tips over the actual haircut.

    The opaque crown and the bare forehead are not concentric, particularly
    on a raised forelock. Trace both from the front so the top of a guide
    sits on the existing hair and the tips curve down against the skin.
    """
    from scipy.ndimage import gaussian_filter1d
    from scipy.spatial import cKDTree

    # Part, lowest tip (x/y), rise to opposite side, lift and half-span.
    cuts = {
        0: (-24.,  23., 58., 23., 15., 66.),
        1: (-22.,  31., 31., 27., 17., 66.),
        2: ( 31.,  -8., 63., 18., 10., 67.),
        3: (-34., -17., 57., 16., 11., 65.),
        5: ( -1.,  -8., 64.,  7.,  5., 68.),
        6: (-23.,  13., 61.,  4.,  6., 67.),
        11:( 23., -21., 47., 19., 14., 66.),
        12:( 16., -10., 57., 12., 12., 64.),
        13:(-28.,  19., 68., 12.,  8., 65.),
        15:( 18., -31., 34., 25., 19., 65.),
        16:( 24., -19., 41., 20., 12., 66.),
        17:(-11.,  21., 67., 14.,  7., 64.),
        18:( 23., -22., 62.,  5.,  7., 67.),
        22:(-13.,  18., 47., 21., 12., 68.),
        23:(-24.,   6., 34., 14., 18., 64.),
        24:( 15., -23., 42., 24., 12., 65.),
        25:(  4., -24., 52., 19.,  7., 62.),
    }
    part, centre, length, rise, height, span = cuts[kind]
    tied = kind in (2, 5, 6, 13, 17, 18, 22, 25)
    loose = kind in (6, 18)
    rng = np.random.default_rng(kind*97+53)
    wisps = 3
    groups = 19 if loose else 31 if tied else 26

    def jitter(lo, hi, grouped=False):
        if grouped:
            return np.repeat(rng.uniform(lo, hi, (groups, 1)), wisps, axis=0)
        return rng.uniform(lo, hi, (groups*wisps, 1))

    t = np.linspace(0., 1., 14)[None, :]
    wisp = np.tile([0., .39, 1.], groups)[:, None]
    wave = np.sin(np.pi*t)
    edge = np.repeat(np.linspace(-span, span, groups), wisps)[:, None]+jitter(-1.3, 1.7)
    edge += jitter(-2.2, 1.6, True)
    side = smooth(np.abs(edge), 41., span+3.)
    drop = length+rise*smooth(np.abs(edge-centre), .0, 76.)
    low = 46. if loose else 3. if kind == 5 else 14. if tied else 13.
    drop -= side*low
    # Longer fibres separate near the tips. Their silhouette should not
    # be merely a scaled copy of the thick lock supporting them.
    drop += 3.1*np.sin(.107*edge+kind)+jitter(-2.2, 2.4, True)+jitter(-2.7, 2.)
    drop -= wisp*jitter(1., 11.)+side*wisp*(21. if loose else 9.)
    drop = np.maximum(6. if tied else 21., drop)
    x0 = part*.36+.828*edge if tied and not loose else part+.56*edge
    if kind == 5:
        x0 = .72*edge+5.
    x0 = np.clip(x0+jitter(-3., 3., True), -54., 54.)
    x = x0+(edge-x0)*(1.-(1.-t)**1.39)
    x += wave*(np.sign(part)*(2. if tied else 8.)+jitter(-3., 3., True)+wisp*jitter(-3., 3.))
    x -= np.sign(edge)*side*wave**2*(1.9+1.6*wisp)
    start = jitter(106., 115.)-.003*x0*x0
    y = start+(drop-start)*t**1.26+wave*jitter(-3., 3., True)
    p = (body.xyz-eye)/scale
    take = (body.slot == SKIN) & (p[:, 1] > 4.) & (p[:, 2] > -58.) & (body.normal[:, 2] > .21)
    skull = p[take]
    points = np.stack((x, y), axis=2)
    d, i = cKDTree(skull[:, :2]).query(points, k=5)
    normals = body.normal[take][i]
    projected = skull[i][..., :2]
    offset = np.sum((projected-points[:, :, None])*normals[..., :2], axis=-1)
    weights = 1./(4.+d*d)
    surface = np.average(skull[i, 2]+offset/normals[..., 2], axis=2, weights=weights)
    surface = gaussian_filter1d(surface, .66, axis=1, mode='nearest')
    front = shell[(shell[:, 1] > 7.) & (shell[:, 2] > -43.)]
    d, i = cKDTree(front[:, :2]).query(points, k=23)
    # A short overhang is enough to continue the roll past the hairline
    # without following the sparse ends all the way down to the brow.
    outer = np.percentile(front[i, 2]-.82*d, 91., axis=2)-surface
    arch = height*(.31+.64*wave)+wave**2*jitter(-1.5, 3.3, True)
    if kind in (12, 16):
        arch += 6.*wave**2
    z = np.maximum(arch, outer+wave*3.2)
    z = gaussian_filter1d(z, .93, axis=1, mode='nearest')
    z += wave*(wisp*2.9+jitter(-.93, .93))+.86*np.sin(edge*.29+2.7*t)
    z -= (z[:, :1]+3.2)*(1.-t)**5
    z += (1.3+wisp*2.2-z[:, -1:])*t**4
    z = surface+z
    centres = np.stack((x, y, z), axis=2)
    tangent = unit(np.gradient(centres, axis=1))
    radial = centres+[0., -8., 101.]
    across = unit(np.cross(tangent, radial))
    # Keep narrow ends from flashing bright as they turn across the skin.
    normal = unit(np.sum(normals*weights[:, :, :, None], axis=2))
    normal = unit(normal*.47+unit(radial)*.33+unit(np.cross(across, tangent))*.20)
    radius = np.tile([5.4, 2.92, .96], groups)[:, None]*jitter(.88, 1.19)
    radius *= .87 if loose else 1.
    radius = radius*(.71+.51*np.sin(t*2.55))*(1.-.925*t**4)
    ribbons(hair, eye+centres*scale, across*radius[:, :, None]*scale, normal, rng, True, True)

    # A thin set of fibres continues past each clump, tracing the
    # silhouette without another dense layer of opaque comb cards.
    tip = np.arange(2, len(centres), 3)
    trail = centres[tip].copy()
    fan = jitter(-4.3, 4.3)[tip]*t**2
    lift = jitter(2.1, 4.7)[tip]*wave-3.1*(1.-t)**3
    trail += across[tip]*fan[:, :, None]+normal[tip]*lift[:, :, None]
    trail[:, :, 1] -= t**3*jitter(1.7, 7.1)[tip]
    width = jitter(2.8, 6.1)[tip]*(.35+.63*t)
    ribbons(hair, eye+trail*scale, across[tip]*width[:, :, None]*scale, normal[tip], rng, veil=True)


def under_band(hair, eye, scale, kind, alpha):
    """Continue the lower edge of a bob underneath the knitted winter band."""
    from scipy.ndimage import gaussian_filter1d
    from scipy.spatial import cKDTree

    layer = int(hair.mat[0, 0])
    if layer not in (10, 11):
        return
    rng = np.random.default_rng(kind*347+731)
    tri = hair.tri[hair.shade[hair.tri[:, 0], 1] < 250]
    samples = np.array([(i, j, 4-i-j) for i in range(5) for j in range(5-i)])/4.
    uv = (samples @ hair.uv[tri]).reshape(-1, 2)
    u, v = np.clip((uv*1024.).astype(int), 0, 1023).T
    p = (samples @ ((hair.xyz[tri]-eye)/scale)).reshape(-1, 3)
    p = p[(alpha[v, u] > 128) & (p[:, 1] > -187.)]
    x, y, z = (p-[0., 16., -95.]).T
    radius = np.hypot(x, z)
    azimuth = np.arctan2(x, z)

    def coords(axis, phi):
        return np.stack((axis, 105.*np.cos(phi), 105.*np.sin(phi)), axis=-1)

    tree = cKDTree(coords(y, azimuth))
    n = 57
    t = np.linspace(0., 1., 14)[None, :]

    def random(lo, hi):
        return rng.uniform(lo, hi, (n, 1))

    for sign in (-1, 1):
        # Split each group into three softly staggered tips.
        begin = 1.18 if layer == 10 and sign > 0 else .89
        centre = np.linspace(begin, 3.14, n//3)[:, None]
        angle = np.repeat(centre, 3, axis=0)
        curl = {7: .11, 8: .14, 9: .07, 10: .06, 19: .18, 20: .09, 21: .16}.get(kind, .083)
        high = random(14., 27.)
        bins = np.full(181, -44.)
        np.minimum.at(bins, np.clip(np.rint(sign*azimuth*57.).astype(int), 0, 180), y)
        low = np.interp(angle*57., np.arange(181), gaussian_filter1d(bins, 1.65)).clip(-182., -44.)
        low += random(-19., 2.)
        axis = high+(low-high)*t
        wave = np.sin(2.*np.pi*t+angle*5.+kind)
        angles = angle+curl*wave*np.sin(np.pi*t)+random(-.051, .051)*t
        angles += random(-.27, .23)*(1.-t)**2
        angles += .084*t**3
        phi = sign*angles
        flare = random(1.8, 5.8)*np.sin(.84*np.pi*t)-9.*(1.-t)**4
        flare += 1.24*wave-random(.4, 4.)*t**6
        width = random(.89, 4.1)*(.59+.53*np.sin(np.pi*t))*(1.-.84*t**5)
        dist, idx = tree.query(coords(axis, phi), k=14)
        r = np.percentile(radius[idx], 78., axis=2)
        r = gaussian_filter1d(r, .85, axis=1, mode='nearest')+flare
        centres = np.stack((r*np.sin(phi), axis, r*np.cos(phi)), axis=2)
        tangent = unit(np.gradient(centres, axis=1))
        radial = centres.copy()
        radial[:, :, 1] = 0.
        across = unit(np.cross(tangent, radial))
        normals = unit(np.cross(across, tangent))
        keep = (dist[:, 1:-1, 0].max(axis=1) < 20.) & (np.abs(np.diff(r, axis=1)).max(axis=1) < 26.)
        if keep.any():
            centres += [0., 16., -95.]
            ribbons(hair, eye+scale*centres[keep], (across*width[:, :, None])[keep]*scale,
                    normals[keep], rng, True)


def temples(hair, eye, scale, kind):
    """Keep the cropped cuts clear of the scalp above and behind each ear."""
    q = (hair.xyz-eye)/scale
    x, y, z = q.T
    side = smooth(np.abs(x), 42., 74.)*smooth(-z, 6., 36.)*smooth(-z, 191., 147.)
    side *= smooth(y, -52., -14.)*smooth(y, 63., 12.)
    x += np.sign(x)*side*(5.8 if kind == 13 else 4.4)
    hair.xyz[:] = eye+q*scale


def bob(hair, eye, scale, kind, season):
    """Turn in the two cut edges, then lay curved locks over the fringe.

    All guides are in millimetres in a common eye frame. The cuts differ
    in length and one of them exposes the right ear.
    """
    rng = np.random.default_rng(kind*401+57)
    short = hair.mat[0, 0] == 10
    child = kind == 27
    cap = season == 2 or (season == 1 and kind in (9, 10, 21, 27))
    q = (hair.xyz-eye)/scale
    x, y, z = q.T
    front = smooth(z, -18., 19.)*smooth(y, 3., 25.)*smooth(y, 89., 40.)
    if cap:
        # Do not let the fringe poke through the knit band when the hat
        # and hair are animated with a tilted head.
        z -= front*(17. if short else 9.)
        y -= front*2.
    elif short:
        # Roll the heavy, flat shelf of hair back against the forehead.
        z -= front*(7.+11.*smooth(z, 22., 46.))
        y += front*(4.+12.*smooth(x, -25., 49.)-15.*smooth(-x, 24., 68.)+2.6*np.sin(x*.067))
    elif not child:
        y += front*(2.+10.*smooth(x, -23., 29.)+2.5*np.sin(.062*x))
        z -= 4.3*front
    side = smooth(np.abs(x), 55., 85.)*smooth(y, 26., -23.)
    x *= 1.-side*(.04+.019*np.sin(.078*y+.032*z+kind))
    if child:
        # This haircut already includes wider flyaways above the temples.
        # Gather them back into the crown near their roots.
        rooted = smooth(y, -31., 50.)*(hair.shade[:, 0] == 221)
        x *= 1.+rooted*.107
        z -= rooted*14.
    # Perturb the hem unevenly, leaving the roots and crown undisturbed.
    y += side*smooth(y, -31., -85.)*(3.3*np.sin(.18*z)+1.4*np.cos(.21*x))
    hair.xyz[:] = eye+q*scale

    samples = 12
    t = np.linspace(0., 1., samples)[None, :]
    wave = np.sin(np.pi*t)

    def sample(a, b):
        return rng.uniform(a, b, (n, 1))

    def locks(px, py, pz, radius):
        centres = np.stack((px, py, pz), axis=2)
        tangent = unit(np.gradient(centres, axis=1))
        guide = centres*np.array([.008, .0036, .004])+[.0, .0, .88]
        across = unit(np.cross(tangent, guide))
        normal = unit(np.cross(across, tangent))
        width = radius*(.14+.92*wave)*(1.-.81*t**3)
        ribbons(hair, eye+centres*scale, across*width[:, :, None]*scale, normal, rng, True)

    if not cap:
        # Start underneath the part and roll forward before curling towards
        # the cheek. Several thinner tips separate from each larger lock.
        n = 25 if child else 47
        edge = np.linspace(-76., 37. if short else 12., n)[:, None]+sample(-2., 2.)
        start = (29. if short else 25.)+.39*edge+sample(-18., 6.)
        px = start+(edge-start)*t+wave*sample(-3., 9.)
        if short:
            edge_y = 34.+21.*smooth(edge, -25., 44.)-18.*smooth(-edge, 28., 70.)
        elif child:
            edge_y = 24.+30.*smooth(edge, -27., 14.)-8.*smooth(-edge, 29., 69.)
        else:
            edge_y = 30.+16.*smooth(edge, -28., 16.)-9.*smooth(-edge, 29., 65.)
        target = edge_y+sample(-6., 4.)
        py = target+(sample(71., 95.)-target)*(1.-t)**1.54+sample(-3., 3.)*wave
        pz = 36.-.00495*px*px-.00565*np.maximum(py-16., 0.)**2
        pz += sample(-2.2, 1.2)-3.*child
        pz += wave*sample(.0, 2.)-12.*(1.-t)**3-sample(6., 12.)*t**5
        locks(px, py, pz, sample(.55, 3.62))

    # Draw out the blunt corners of the bob into overlapping, inward
    # curling tips. Anchor the guides to the local length of this haircut.
    heights = [-140., -114., -90., -66., -43., -23., .0, 23., 46., 74.]
    for sign in (-1, 1):
        n = 19
        length = -np.percentile(y[(x*sign > 52.) & (z > -79.)], 2.)
        start = sample(31., 49.) if cap else sample(52., 83.)
        py = start-(start+length+sample(-14., 7.))*t
        spread = np.linspace(-5., 12., n)[:, None]
        if short and sign < 0:
            outline = [61., 71., 79., 82., 83., 80., 76., 67., 60., 55.]
            depth = [-33., -24., -15., -5., 4., 13., 16., 19., 19., 1.]
        elif short:
            outline = [46., 54., 63., 74., 82., 85., 82., 74., 68., 55.]
            depth = [-65., -61., -58., -56., -53., -48., -39., -27., -9., 2.]
        else:
            outline = [52., 60., 70., 77., 78., 76., 71., 69., 65., 55.]
            depth = [-22., -17., -13., -7., -2., 4., 5., 11., 8., -18.] if sign < 0 else [
                     -25., -19., -15., -12., -10., -5., -6., -10., -6., -9.]
        px = np.interp(py, heights, outline)+spread
        pz = np.interp(py, heights, depth)
        if sign > 0 and not short:
            # Hide the roots beneath the part, including the wider child's cut.
            rooted = smooth(py, -47., 24.)
            px += 7.*rooted
            pz -= 4.*rooted
            if kind == 7:
                # Stroke the temple over the cheekbone, covering the sharp
                # inner seam between the fringe and the side of the bob.
                corner = smooth(py, -91., -29.)*smooth(py, 46., 14.)
                px -= 7.3*corner
                pz += 12.6*corner
        if child:
            px += 5.
            pz += 4.
        px += sample(-4., 5.)*np.sin(2.*np.pi*t)+sample(-2., 4.)
        pz += sample(-3., 5.)-.77*spread-24.*(1.-t)**3
        locks(sign*px, py, pz, sample(.54, 3.74))


def flyaways(hair, eye, kind, season, alpha):
    """Follow the grain of the actual haircut, with ends clear of the cards."""
    rng = np.random.default_rng(8149+kind*43)
    tri = hair.tri
    p = hair.xyz[tri].astype(float)
    uv = hair.uv[tri]
    middle = p.mean(axis=1)
    q = middle-eye
    q[:, 1] -= .015
    q[:, 2] += .086
    d, e = p[:, 1]-p[:, 0], p[:, 2]-p[:, 0]
    du = uv[:, 1, 0]-uv[:, 0, 0]
    dv = uv[:, 2, 0]-uv[:, 0, 0]
    tangent = unit(du[:, None]*e-dv[:, None]*d)
    side = unit(np.cross(tangent, unit(q)))
    normal = unit(np.cross(side, tangent))
    # Keep roots on opaque, outward-facing cards. Avoid the underside of
    # caps and the area where the long locks meet the coat collar.
    area = np.linalg.norm(np.cross(d, e), axis=1)
    mean_uv = np.clip((uv.mean(axis=1)*1024.).astype(int), 0, 1023)
    opaque = alpha[mean_uv[:, 1], mean_uv[:, 0]] > 142
    away = np.linalg.norm(q/np.array([.084, .105, .112]), axis=1)
    ok = opaque & (area > 1.e-6) & (away > .9) & (q[:, 1] > -.205)
    ok &= hair.shade[tri[:, 0], 1] < 250
    if hair.mat[0, 0] in (9, 13):
        ok &= (q[:, 1] > -.006) | (q[:, 2] < .018) | (np.abs(q[:, 0]) < .043)
    ok &= (np.abs(dot(hair.normal[tri].mean(axis=1), normal)) > .35)
    ok &= (hair.weight[tri, 0].min(axis=1) == 255) & (hair.joint[tri, 0] == 4).all(axis=1)
    cap = season == 2 or kind in (4, 14, 26) or (season == 1 and kind in (9, 10, 21, 24, 25, 27))
    if cap:
        ok &= q[:, 1] < -.025
    density = np.clip(area, 0., .00016)*ok*(1.+1.45*(q[:, 2] > .033))
    count = min(int(ok.sum()), 31 if cap else 124)
    if count < 4:
        return
    take = rng.choice(len(tri), count, replace=False, p=density/density.sum())
    tangent, side, normal = tangent[take], side[take], normal[take]
    # Direct locks down at the temples and back across the crown.
    flip = tangent[:, 1]+tangent[:, 2]*np.clip(q[take, 1]*9., .0, 1.) > 0.
    tangent[flip] *= -1.
    side[flip] *= -1.
    length = rng.uniform(.011, .033, (count, 1, 1))
    radius = rng.uniform(.00022, .00086, (count, 1, 1))
    arch = rng.uniform(.0018, .0064, (count, 1, 1))
    # Keep these fine hairs especially short along the temple, where the
    # rising fringe leaves the skin exposed in profile.
    temple = ((q[take, 2] > .028) & (q[take, 1] < .066))[:, None, None]
    length *= 1.-.56*temple
    radius *= 1.-.47*temple
    arch *= 1.-.51*temple
    if cap:
        length *= .65
    t = np.linspace(.0, 1., 5)[None, :, None]
    wave = np.sin(np.pi*t)
    root = middle[take, None]
    paths = root + tangent[:, None]*length*t
    paths += normal[:, None]*(-.00085+arch*wave+.0016*t-(length*t)**2*3.86)
    paths += side[:, None]*rng.uniform(-.0029, .0029, (count, 1, 1))*wave*t
    width = side[:, None]*radius*(1.-.91*t*t)
    spread = 0 if cap else count//2
    ribbons(hair, paths[spread:], width[spread:], normal[spread:, None], rng)
    if spread:
        # Keep a visible but soft envelope even if the original chart
        # contains just a handful of broad, planar cards.
        fan = side[:spread, None]*rng.uniform(.0027, .0064, (spread, 1, 1))
        fan *= 1.-.53*temple[:spread]
        ribbons(hair, paths[:spread], fan*(.53+.47*t), normal[:spread, None], rng, veil=True)


def finish(cast):
    atlas = Path(__file__).resolve().parents[1]/'tex/folk_cloth.png'
    opacity = np.asarray(Image.open(atlas).getchannel('A'))
    for season, people in enumerate(cast.figures):
        for kind, levels in enumerate(people):
            surfaces = levels[0]
            body = surfaces[0]
            eye = body.xyz[body.slot == EYE].mean(axis=0)
            face(body, eye, kind)
            eyelashes(body, eye, kind)
            facial_hair(body, eye, kind)
            if len(surfaces) == 2:
                hair = surfaces[1]
                row, col = divmod(int(hair.mat[0, 0]), 4)
                alpha = opacity[row*1024:row*1024+1024, col*1024:col*1024+1024]
                scale = np.abs(body.xyz[body.slot == EYE, 0]).mean()/33.
                round_cards(hair, eye, scale)
                if hair.mat[0, 0] in (10, 11):
                    bob(hair, eye, scale, kind, season)
                elif kind in (11, 13) and season != 2:
                    temples(hair, eye, scale, kind)
                if not arrange(hair, body, eye, scale, kind, season, alpha, fringe):
                    under_band(hair, eye, scale, kind, alpha)
                flyaways(hair, eye, kind, season, alpha)
