"""Audit actual simulated positions against the renderer's paving masks.

Run Godot with -- shots=routes, then python tools/paved_audit.py. Counts
park play and observation stops separately from through pedestrians.
"""
from pathlib import Path
import json
import numpy as np
from pedestrian_ground import Pavement, street_sections

BUILD = Path(__file__).resolve().parents[1] / 'build'
# Ball games, picnic lawns, shore anglers and pond ice are deliberate.
RECREATION = {'angler', 'ball', 'feed', 'fetch', 'painter', 'play', 'skate',
              'guitarist', 'audience', 'chess', 'exercise', 'rest', 'read', 'keeper'}


def zebra_hits(xy):
    # The white strips are real raised mesh surfaces. Only a crossing
    # pedestrian may count one as a walkway. They do not widen paths.
    slab = np.vstack(list(street_sections((19, 23)))).astype(float)
    centers = slab[:, [3, 11]]
    transforms = np.linalg.inv(slab[:, [0, 2, 8, 10]].reshape(-1, 2, 2))
    hits = np.zeros(len(xy), bool)
    for i, point in enumerate(xy):
        near = np.linalg.norm(point - centers, axis=1) < 9
        local = np.einsum("ijk,ik->ij", transforms[near], point - centers[near])
        hits[i] = np.any(np.max(np.abs(local), axis=1) <= .50005)
    return hits


def main():
    key = json.loads((BUILD/'flow_samples.json').read_text(encoding="utf-8"))
    samples = np.fromfile(BUILD/'flow_samples.bin', '<f4').reshape(-1, 3)
    assert np.isfinite(samples).all() and len(samples), 'Missing field observations'
    role, uid = np.divmod(samples[:, 2].astype(int), 100000)
    assert set(role) == set(key.values())
    cover = Pavement().cover(samples[:, :2].astype(float))
    report = {}
    audited, failures = 0, 0
    for name in sorted(key):
        ids = np.flatnonzero(role == key[name])
        low = ids[cover[ids] < .5]
        if name == 'site/cross' and len(low):
            low = low[~zebra_hits(samples[low, :2].astype(float))]
        outside = name.startswith('bench/') or (
            name.startswith('site/') and name.split('/')[1] in RECREATION)
        if not outside:
            audited += len(ids)
            failures += len(low)
        # One worst sample per person, including the coordinates to reproduce it.
        examples = []
        for person in np.unique(uid[low]):
            track = low[uid[low] == person]
            i = track[np.argmin(cover[track])]
            examples.append((int(person), len(track), round(float(cover[i]), 4),
                             np.round(samples[i, :2].astype(float), 3).tolist()))
        report[name] = dict(total=len(ids), off_path=len(low), leisure=outside, examples=examples)
        if len(low):
            print(name, 'leisure' if outside else 'pedestrian',
                  len(low), '/', len(ids), 'points', examples[:3])
    print(f'{len(samples)} samples, {audited} pavement checks, {failures} outside')
    (BUILD/'flow_coverage.json').write_text(json.dumps(report, indent=2), encoding="utf-8")
    return int(failures != 0)


if __name__ == '__main__':
    raise SystemExit(main())
