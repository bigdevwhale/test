"""Bake the close camera surfaces from the final PED4 without MakeHuman files.

The cast file stays authoritative for rigs, base meshes and distant crowds.
The small sidecar contains extra corners and sparse edits to bind positions,
normals and triangles. It does not duplicate poses, weights or whole bodies.
"""
import argparse
from pathlib import Path
import struct
import zlib

import numpy as np

if __package__:
    from . import folk_attire as attire, folk_cast as cast, folk_hands as hands, folk_portraits as portraits
else:
    import folk_attire as attire
    import folk_cast as cast
    import folk_hands as hands
    import folk_portraits as portraits


DESTINATION = cast.OUT.with_name('portrait_meshes.bin')


def landmarks(source):
    """Report the rest-space measurements used by PortraitDetail in millimetres."""
    crowd = cast.Crowd.load(source)
    result = []
    # The centre line and UV points are shared by all PED4 skin layers.
    targets = np.array([(.350, 0.), (.402, .022), (.458, 0.), (.271, .048), (.411, .106)])
    for kind, levels in enumerate(crowd.figures[0]):
        body = levels[0][0]
        eye, _ = cast.details.eyes(body)
        pivot = crowd.poses[0, kind, -1].reshape(-1)[:3]
        mask = (body.slot == portraits.SKIN) & (body.uv[:, 0] < .525)
        chart = body.uv[mask].copy()
        chart[:, 1] = np.abs(chart[:, 1]-.49962)
        closest = [np.argmin(np.sum((chart-point)**2, axis=1)) for point in targets]
        nose, mouth, chin, brow, jaw = (body.xyz[mask][closest]-eye)*1000
        start = [round(float((eye[i]-pivot[i])*1000), 1) for i in (1, 2)]
        rest = [round(float(p)) for p in (nose[1], nose[2], mouth[1], chin[1], brow[1], jaw[1])]
        result.append(start+rest)
    return result


def delta(old, new):
    """Preserve existing vertices and material/bone channels in the base pack."""
    n, m = len(old.xyz), len(old.tri)
    if len(new.xyz) < n or len(new.tri) < m:
        raise ValueError('Close-up cannot remove existing vertices or faces')
    for key in ('uv', 'mat', 'joint', 'weight', 'shade'):
        if not np.array_equal(getattr(old, key), getattr(new, key)[:n]):
            raise ValueError('Unexpected base channel edit: ' + key)
    changed = np.flatnonzero(((old.xyz != new.xyz[:n]) | (old.normal != new.normal[:n])).any(axis=1))
    faces = np.flatnonzero((old.tri != new.tri[:m]).any(axis=1))
    parts = [changed.astype('<i4'), new.xyz[changed], new.normal[changed],
             faces.astype('<i4'), new.tri[faces]]
    parts.extend(a[n:] for a in list(vars(new).values())[:-1])
    parts.append(new.tri[m:])
    blob = b''.join(a.tobytes() for a in parts)
    block = zlib.compress(blob, 7) if blob else b''
    return struct.pack('<8I', n, m, len(changed), len(faces), len(new.xyz)-n,
                       len(new.tri)-m, len(blob), len(block)) + block


def retain_straps(source, middle, height):
    """The winter backpack needs both ends of each strap at the LOD switch.

    Reuse just the loops from the original close mesh, before adding any
    buckles. The head, body, cuffs and the rest of the pack stay simplified.
    """
    def loops(mesh):
        # Only the shoulder webbing spans the chest from front to back.
        result = []
        for ids in cast.details.parts(mesh, cast.details.TRIM):
            _, y, z = (mesh.xyz[ids] / height).T
            if np.ptp(y) > .21 and z.min() < -.04 and z.max() > .06:
                result.append(ids)
        if len(result) != 2:
            raise ValueError('Expected two shoulder loops on the padded jacket')
        ids = np.concatenate(result)
        faces = np.isin(mesh.tri, ids)
        if not np.array_equal(faces.any(1), faces.all(1)):
            raise ValueError('Backpack triangles cross a strap boundary')
        return ids, np.flatnonzero(faces.all(1))

    keep, faces = loops(source)
    _, old = loops(middle)
    indices = np.full(len(source.xyz), -1, dtype='<i4')
    indices[keep] = np.arange(len(keep)) + len(middle.xyz)
    replacement = indices[source.tri[faces]]
    if len(replacement) < len(old) or (replacement < 0).any():
        raise ValueError('Incomplete shoulder loop')
    for key in ('xyz', 'normal', 'uv', 'mat', 'joint', 'weight', 'shade'):
        setattr(middle, key, np.concatenate((getattr(middle, key), getattr(source, key)[keep])))
    middle.tri[old] = replacement[:len(old)]
    middle.tri = np.vstack((middle.tri, replacement[len(old):]))


def bake(source):
    crowd = cast.Crowd.load(source)
    figures = [levels for season in crowd.figures for levels in season]
    count = len(figures)
    # PHD2 starts with a one-byte LOD mask per figure, then visits
    # surfaces in PED4 order. A zero-length delta copies a surface as is.
    levels = bytearray([1] * count)
    strapped = (24, 26)
    for kind in strapped:
        levels[2 * len(crowd.height) + kind] |= 2
    records = [struct.pack('<4s2I', b'PHD2', source.stat().st_size, count), levels]
    meshes = [mesh for lods, mask in zip(figures, levels, strict=True)
              for lod, group in enumerate(lods) if mask & (1 << lod) for mesh in group]
    originals = [mesh.clone() for mesh in meshes]
    for kind in strapped:
        close, middle, _ = crowd.figures[2][kind]
        retain_straps(close[0], middle[0], crowd.height[kind])
    portraits.finish(crowd)
    hands.finish(crowd)
    attire.finish(crowd)
    cast.validate(crowd)
    added = []
    for old, new in zip(originals, meshes, strict=True):
        records.append(delta(old, new))
        added.append((len(new.xyz)-len(old.xyz), len(new.tri)-len(old.tri)))
    print('Extra vertices and triangles', np.sum(added, axis=0))
    return b''.join(records)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=cast.OUT)
    parser.add_argument('--out', type=Path, default=DESTINATION)
    parser.add_argument('--check', action='store_true', help='Compare the sidecar with an in-memory bake')
    parser.add_argument('--landmarks', action='store_true', help='Print the LANDMARKS rows for portrait_detail.gd')
    args = parser.parse_args()
    if args.landmarks:
        for i, row in enumerate(landmarks(args.source)):
            print(f'\t{row}, # {i}')
        return
    if args.source.resolve() == args.out.resolve():
        parser.error('Output must differ from the original cast')
    data = bake(args.source)
    if args.check:
        if data != args.out.read_bytes():
            raise SystemExit('Rebuild portrait_meshes.bin from the current cast')
    else:
        tmp = args.out.with_suffix('.bin.tmp')
        tmp.write_bytes(data)
        tmp.replace(args.out)
    print(args.out.name, len(data), 'bytes')


if __name__ == '__main__':
    main()
