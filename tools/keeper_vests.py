"""Cut removable safety vests and work gloves from the dressed PED4 meshes.

Each shell keeps the original bone weights. Corresponding points on a UV
seam use the same radial allowance so the two sides remain joined in motion.
Only data/keeper_vests.bin is generated, pedestrians.bin is read-only.
"""
import argparse
import io
import struct
import numpy as np
from folk_cast import Crowd, Mesh, OUT

KINDS = (0, 2, 4, 8, 12, 13, 17, 20, 21)
TARGET = OUT.with_name('keeper_vests.bin')


def cut(m, height, layer):
    p = m.xyz / height
    arm = (np.isin(m.joint, (6, 7, 8, 14, 15, 16))*m.weight).sum(axis=1)/255.
    x, y, z = p.T
    valid = (m.slot == (2 if not layer else 6))
    torso = valid & (y > .50) & (y < .9) & (abs(x) < .16) & (arm < .65)
    selection = m.tri[torso[m.tri].any(axis=1) & valid[m.tri].all(axis=1)]
    idx, remap = np.unique(selection, return_inverse=True)
    assert len(idx) and len(selection)
    shell = Mesh(*(v[idx].copy() for v in list(vars(m).values())[:-1]),
                 remap.reshape(-1, 3).astype('<i4'))
    # Pattern coordinates are measured on the underlying fabric, in
    # fractions of the figure's height. These remain stable at every LOD.
    shell.uv = np.ascontiguousarray(p[idx,:2], dtype='<f4')
    shell.shade[:,1] = np.round(arm[idx]*255).astype('u1')
    shell.shade[:,2] = np.round(np.clip(.5+z[idx]*2., 0, 1)*255).astype('u1')
    shell.mat[:,1] = 2.
    # Vest floats over the shirt, but sits closer to a bulky winter coat.
    factor = (.055, .047, .043)[layer]
    shell.xyz[:,0] *= 1.+factor
    centre = height*.018
    shell.xyz[:,2] += (shell.xyz[:,2]-centre)*factor
    shell.xyz[:,1] += height*.0028*np.clip((y[idx]-.78)*19.,0.,1.)
    assert np.isfinite(shell.xyz).all() and (shell.weight.sum(axis=1)==255).all()
    return shell


def gloves(m, knuckle):
    # The unposed hands already have articulated fingers. Include the
    # blended part of each wrist and end below the wristwatch and sleeve.
    size = np.clip(knuckle[1]/.78,.68,1.18)
    joint = np.isin(m.joint[:,0], (7, 8, 15, 16))
    hand = joint & np.isin(m.slot,(0,7,8))
    cuff = (m.xyz[:,1]-knuckle[1])/size
    tri = m.tri[hand[m.tri].all(axis=1) & (cuff[m.tri]<.117).any(axis=1)]
    idx, remap = np.unique(tri, return_inverse=True)
    assert len(idx)>60 and len(tri)
    shell = Mesh(*(v[idx].copy() for v in list(vars(m).values())[:-1]),
                 remap.reshape(-1, 3).astype('<i4'))
    shell.uv[:] = knuckle[:2]
    shell.mat[:,0] = knuckle[2]
    shell.mat[:,1] = np.where(shell.xyz[:,0]>.0,1.,-1.)
    # Co-located vertices on opposite sides of a UV seam need identical
    # expansion normals or a gap appears as the fingers close.
    _, joined = np.unique(np.round(shell.xyz,5),axis=0,return_inverse=True)
    joined = joined.reshape(-1)
    smooth = np.zeros_like(shell.normal)
    np.add.at(smooth,joined,shell.normal)
    shell.normal[:] = smooth[joined]/np.maximum(np.linalg.norm(smooth[joined],axis=1,keepdims=True),1.e-6)
    return shell


def generate():
    data = Crowd.load(OUT)
    records = []
    for layer, season in enumerate(data.figures):
        for kind in KINDS:
            for lod, meshes in enumerate(season[kind]):
                out = io.BytesIO()
                out.write(struct.pack('<I', 2 if lod<2 else 1))
                cut(meshes[0], data.height[kind], layer).write(out)
                if lod<2:
                    gloves(meshes[0], data.poses[layer,kind,-1,0,1,:3]).write(out)
                records.append(((kind+layer*len(season))*5+lod, out.getvalue()))
    offset = 8+8*len(records)
    result = bytearray(struct.pack('<4sI', b'KPV2', len(records)))
    for slot, raw in records:
        result.extend(struct.pack('<II', slot, offset))
        offset+=len(raw)
    for _, raw in records:
        result.extend(raw)
    return bytes(result)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    raw = generate()
    if parser.parse_args().check:
        if TARGET.read_bytes()!=raw:
            raise SystemExit('Regenerate data/keeper_vests.bin with tools/keeper_vests.py')
    else:
        TARGET.write_bytes(raw)
    print(f'{len(KINDS)} safety vests with gloves, three seasons and three detail levels. {len(raw)} bytes.')


if __name__ == '__main__':
    main()
