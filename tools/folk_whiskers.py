"""Short facial hair, grown on the residents' existing skin geometry.

The dark undercoat is a continuous field in the skin shader. Only the
longest hairs need a silhouette at the closest distance. Keep their root
UVs so chin movement and asymmetric smiles carry each strand with them.
"""
import numpy as np


def unit(a):
    return a / np.maximum(1e-10, np.linalg.norm(a, axis=1, keepdims=True))


def grow(mesh, eye, kind):
    eyebrows(mesh, eye, kind)
    counts = {2: 410, 3: 570, 4: 260, 12: 2100, 13: 820, 14: 380, 16: 1170}
    if kind not in counts:
        return
    rng = np.random.default_rng(kind * 431 + 2153)
    skin = (mesh.slot == 0) & (mesh.joint[:, 0] == 4) & (mesh.weight[:, 0] == 255)
    skin &= (mesh.mat[:, 0] >= 0) & (mesh.uv[:, 0] > .32) & (mesh.uv[:, 0] < .51)
    skin &= np.abs(mesh.uv[:, 1] - .49962) < .157
    tri = mesh.tri[skin[mesh.tri].all(axis=1)]
    a, b, c = mesh.xyz[tri].astype(float).transpose(1, 0, 2)
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    # Use the same soft growth map as the distant skin. Avoid bridge
    # triangles inside the mouth, behind the jaw or below the collar.
    weight = mesh.shade[tri, 2].mean(axis=1).astype(float)
    if kind == 13:
        weight = np.maximum(0., weight - 62.)
    chance = np.minimum(.00006, area) * weight ** 1.24
    tries = counts[kind] * (9 if kind == 13 else 4)
    chosen = tri[rng.choice(len(tri), tries, p=chance/chance.sum())]
    sample = rng.dirichlet([1., 1., 1.], size=tries)

    def mix(array):
        return np.einsum('ij,ijk->ik', sample, array[chosen])

    p = mix(mesh.xyz)
    n = unit(mix(mesh.normal))
    chart = mix(mesh.uv)
    u, v = chart[:, 0], np.abs(chart[:, 1] - .49962)
    x, y, z = (p - eye).T
    whisker = (u < .418) & (v < .041)
    growth = (u > .367) & (u < .402 + .004*(v > .022))
    growth &= (v > .001) & (v < (.039 if kind == 13 else .029)) & (z > .001)
    side = (u > .350) & (v > .034) & (v < .142)
    chin = (u > .436) & (v < .036)
    if kind == 13:
        arc = .380+.015*(v/.0408)**2
        growth &= np.abs(u-arc) < .0095
        keep = growth
    else:
        keep = growth | side | chin
    keep &= (y < -.029) & (y > -.135) & (z > -.066) & (n[:, 2] > -.22)
    idx = np.flatnonzero(keep)[:counts[kind]]
    if len(idx) < .72 * counts[kind]:
        raise ValueError(f'Too few facial hair roots for {kind}')
    count = len(idx)
    p, n, chart, whisker = p[idx], n[idx], chart[idx], whisker[idx]
    sign = np.sign(x[idx])
    # Angle the moustache away from the philtrum. The sides sweep back
    # towards the ear, the central beard curls under the chin.
    direction = np.column_stack((sign*np.where(whisker, .68, .10), -np.ones(count),
                                 np.where(whisker, -.15, -.31)))
    direction += rng.normal(0., .19, direction.shape)
    tangent = unit(direction - n*np.sum(n*direction, axis=1, keepdims=True))
    across = unit(np.cross(tangent, n))
    length = {2: .0018, 3: .0029, 4: .0016, 12: .0059, 13: .0044, 14: .0021, 16: .0038}[kind]
    extent = rng.uniform(.53, 1.22, (count, 1)) * length
    extent *= np.where(whisker[:, None], .71, 1.)
    extent *= np.where((v[idx] > .079)[:, None], .79, 1.)
    root = p - n*.00012
    tip = p + extent*(tangent + n*rng.uniform(.27, .61, (count, 1)))
    width = across*rng.uniform(.000071, .000189, (count, 1))
    shade = np.column_stack((np.full(count, 195), rng.integers(16, 240, count),
                             rng.integers(0, 255, count), np.zeros(count)))
    append(mesh, root, tip, width, n, chart, shade, 1)


def eyebrows(mesh, eye, kind):
    """Sparse tapering hairs anchored directly to the brow triangles.

    The colour chart supplies the soft mass and personal arch. Only a
    few shafts rise over it. Their root UV belongs to the moving face,
    keeping the strands on the corrugator as the resident reacts.
    """
    skin = (mesh.slot == 0) & (mesh.joint[:, 0] == 4) & (mesh.weight[:, 0] == 255)
    u, v = mesh.uv.T
    skin &= (mesh.mat[:, 0] >= 0) & (u > .24) & (u < .32)
    skin &= (np.abs(v-.49962) < .113) & (mesh.normal[:, 2] > .21)
    tri = mesh.tri[skin[mesh.tri].all(axis=1)]
    rng = np.random.default_rng(kind*7409+51)
    tone = int(np.median(mesh.mat[skin, 0]))
    relaxed = tone in (1, 11, 12)
    full = tone in (0, 2, 3)
    count = 171 if tone > 10 else 231 if full else 182
    a, b, c = mesh.xyz[tri].astype(float).transpose(1, 0, 2)
    area = np.linalg.norm(np.cross(b-a, c-a), axis=1)
    chosen = tri[rng.choice(len(tri), count*72, p=area/area.sum())]
    sample = rng.dirichlet([1., 1., 1.], size=len(chosen))

    def mix(array):
        return np.einsum('ij,ijk->ik', sample, array[chosen])

    chart = mix(mesh.uv)
    u, v = chart.T
    across = (np.abs(v-.49962)-.016)/.067
    # Mean arches in the source UV chart. The outer third descends
    # in a gentler arc than the near-vertical inner hairs.
    peak = np.maximum(.0, across-.59)
    slope = .279+.0061*np.exp(-((across+.04)/.28)**2)+peak*peak*.042
    if tone in (2, 3, 6, 7, 9, 13):
        slope += .0013+.0017*across
    if tone == 0:
        slope += .0017*(1.-across)-.0011*peak
    if relaxed:
        slope += .0011*np.sin(np.pi*across)-.0013*(1.-across)
    spread = .00267 if full else .00214 if tone < 11 else .00183
    strength = np.exp(-.5*((u-slope)/spread)**2)
    strength *= np.clip(1.-np.abs(across-.53)*1.69, .0, .86)**.61
    take = np.flatnonzero((across>.086) & (across<.993) & (rng.random(len(chart)) < strength))
    if len(take) < count:
        raise ValueError(f'Too few eyebrow roots for {kind}: {len(take)}')
    chosen, sample, chart = chosen[take[:count]], sample[take[:count]], chart[take[:count]]
    x = across[take[:count]]
    n = unit(mix(mesh.normal))
    p = mix(mesh.xyz)
    side = np.sign(p[:, 0]-eye[0])
    direction = np.column_stack((side*(.29+x*.96), 1.01-1.64*x, np.zeros(count)))
    direction += rng.normal(0., .14, direction.shape)
    tangent = unit(direction-n*np.sum(n*direction, axis=1, keepdims=True))
    across = unit(np.cross(tangent, n))
    length = rng.uniform(.0021, .0043, (count, 1))*(.85 if tone > 10 else 1.)
    root = p-n*.00011
    tip = p+tangent*length+n*rng.uniform(.00031, .00083, (count, 1))
    width = across*rng.uniform(.000087, .000197, (count, 1))
    shade = np.column_stack((np.full(count, 217), rng.integers(12, 233, count),
                             rng.integers(0, 255, count), np.full(count, tone)))
    append(mesh, root, tip, width, n, chart, shade, 2)


def append(mesh, root, tip, width, n, chart, shade, marker):
    count = len(root)
    first = len(mesh.xyz)
    vertices = np.stack((root-width, root+width, tip), axis=1)
    mesh.xyz = np.vstack((mesh.xyz, vertices.reshape(-1, 3).astype('<f4')))
    mesh.tri = np.vstack((mesh.tri, np.arange(first, first+3*count, dtype='<i4').reshape(-1, 3)))
    for key, values in [('normal', n), ('uv', chart), ('mat', [[marker, 12]]*count),
                        ('joint', [[4, 0, 0, 0]]*count), ('weight', [[255, 0, 0, 0]]*count),
                        ('shade', shade)]:
        old = getattr(mesh, key)
        setattr(mesh, key, np.vstack((old, np.repeat(np.array(values, old.dtype), 3, axis=0))))
