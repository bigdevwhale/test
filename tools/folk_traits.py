"""Anatomical detail of the close PED4 face, in its shared skin chart.

Fit the secondary planes after subdivision and before rebuilding normals.
Distances here are millimetres. The animated mouth lining, the rims of the
eyelids, the outer ear and UV cuts are fixed boundaries.
"""
import numpy as np


def ease(x, a, b):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def detail_edges(u, v, xyz, a, b, length):
    x = abs(v-.49962)
    patch = ((u > .318) & (u < .444) & (x < .078)) | (
        (u > .254) & (u < .324) & (x < .086))
    patch &= xyz[:, 2] > -.044
    # Extra curvature around the nostril, lower lid and nasolabial fold.
    return patch[a] & patch[b] & (length > .00342)


def carve(mesh, eye, kind, ids):
    q = (mesh.xyz[ids].astype(float)-eye)*1000.
    h, v = mesh.uv[ids].astype(float).T
    x = np.abs(v-.49962)
    side = np.tanh(q[:, 0]*.23)
    male = kind in (0, 1, 2, 3, 4, 11, 12, 13, 14, 15, 16, 23, 24, 26)
    old = kind in (4, 9, 10, 14, 21)
    young = kind >= 23
    offset = np.sin((kind+.61)*np.array([2.371, 5.414, 14.19, 9.137]))
    fold, width, tilt, rake = offset
    strength = .58 if young else 1.18 if old else .92 if male else .83

    def oval(cx, cy, rx, ry):
        return np.exp(-((x-cx)/rx)**2-((h-cy)/ry)**2)

    # Above the orbit the medial ridge turns into the glabella. The
    # outer half of the brow is higher, flatter and carries less mass.
    along = ease(x, .014, .085)
    ledge = .281-.0075*np.sin(np.pi*along/1.26)+.002*tilt*side
    arch = oval(.043, ledge, .036, .010)
    root = oval(0., .279, .018, .014)
    bridge = oval(0., .32, .010, .025)
    corner = oval(.029, .305, .011, .012)
    temple = oval(.107, .283, .023, .044)
    dz = (1.39 if male else .73)*arch+.71*root-.44*temple
    dz -= .71*corner+.44*oval(.009, .298, .006, .012)
    dz += (.62+.43*width)*bridge
    # The upper fold is already in the head. Under it the plane turns
    # forward again before receding into the lower edge of the socket.
    lower = .309-.0024*((x-.047)/.021)**2
    arc = np.exp(-((x-.046)/.018)**4)
    dz += arc*(.38*np.exp(-((h-lower)/.0027)**2)
               -.41*np.exp(-((h-lower-.0042)/.0031)**2))
    apple = oval(.061, .343-.29*(x-.063), .027, .019)
    dz += (.47+.27*rake+.34*side*tilt)*apple
    dz -= (.49+.36*fold)*oval(.095, .377-.18*(x-.083), .038, .025)
    # Wing and rim of the nose, with a shallower groove at the root of
    # the wing. Remain outside the lower nostril boundary.
    wing = oval(.0168, .351, .0065, .0096)
    wing_root = oval(.021+.22*(h-.351), .354, .0037, .011)
    dz += .83*wing-.78*wing_root+.47*oval(.004, .345, .009, .006)
    line = ease(h, .347, .409)
    track = .0208+(.022+.0029*fold)*line+.0017*side*rake
    w = .0037+.0026*line
    course = (x-track)/w
    mass = (.72+.59*old+.19*tilt*side)*(1.-ease(h, .383, .416))*ease(h, .346, .361)
    dz += mass*(.67*np.exp(-.32*(course-1.92)**2)-.69*np.exp(-course**2))
    # Paired ridges above the lip, Cupid's bow, two soft lower-lip pads
    # and a central depression between the mouth and point of the chin.
    peak = .0062+.0013*width
    pillars = oval(peak-.092*(.39-h), .378, .0032, .0109)
    dz += .69*pillars-.53*oval(.0, .379, .0032, .012)
    dz += .49*oval(peak, .394, .0057, .0058)-.25*oval(.018, .394, .008, .004)
    dz += .62*oval(.0061, .418, .0076, .0056)-.28*oval(.0, .416, .0028, .0039)
    dz -= .82*oval(.024, .405-.0011*side*tilt, .0065, .0062)
    dz -= (.96+.36*fold)*oval(.0, .436, .018, .0062)
    dz += 1.12*oval(.009, .456, .021, .014)
    dz -= max(0., rake)*.87*oval(.0, .459, .0044, .0085)
    delta = np.stack((.44*side*(wing-wing_root*.27)+.28*rake*bridge,
                      .32*side*tilt*apple+.31*arch-.23*root, dz), 1)
    # Protect the separately UV-mapped wet mouth and the cornea/lash line.
    lips = ease(x, .018, .031)
    contact = 1.-(1.-lips)*(1.-ease(abs(h-.406), .0038, .0086))
    contact *= 1.-arc*(1.-ease(abs(h-.299), .0045, .0092))
    contact *= ease(q[:, 2], -44., -12.)*ease(x, .157, .105)
    contact *= ease(h, .221, .26)*ease(h, .487, .469)
    # Few of the original fans, particularly along one ear and the
    # crease of the eye, have almost collinear intermediate vertices.
    # Limit the relief locally rather than folding a narrow face over.
    result = np.zeros_like(mesh.xyz, dtype=float)
    result[ids] = delta*(contact*strength*.001)[:, None]
    tri = mesh.tri[(result[mesh.tri] != 0.).any(axis=(1, 2))]
    a, b, c = mesh.xyz[tri.T].astype(float)
    ref = np.cross(b-a, c-a)
    sq = np.maximum(1.e-30, np.sum(ref*ref, 1))
    for _ in range(18):
        x, y, z = result[tri.T]
        changed = np.cross((b-a)+(y-x), (c-a)+(z-x))
        signed = np.sum(changed*ref, 1)/sq
        bad = ((signed < .41) | (signed > 1.84)) & (sq > 1.e-22)
        if not bad.any():
            break
        result[np.unique(tri[bad])] *= .47
    else:
        raise ValueError(f'Cannot resolve facial relief on head {kind}')
    return result[ids]
