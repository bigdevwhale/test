"""Rebuild local map data apart from play, validate the result, then publish on request."""
import argparse
import filecmp
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import zlib

ROOT = Path(__file__).resolve().parents[1]
JOBS = ('build_world', 'build_city', 'district_mesh', 'map_index', 'skylight')
GENERATED = {
    'data': '''addresses.json avenue_trees.bin city.json city_h.bin city_light.bin
    city_splat1.bin city_splat2.bin city_trees.bin districts.bin far.bin grounds.bin
    height.bin linden.bin painted_trunks.bin park_family.bin park_surface.bin
    places.json skylight.bin splat1.bin splat2.bin streets.json transport.json
    trees.bin world.json yards.json yashlek.bin shore_surface.bin'''.split(),
    'tex': ['city.png', 'map.png'],
}


def inputs():
    for folder in ('tools', 'data/src'):
        for src in (ROOT / folder).iterdir():
            if src.is_file() and (folder != 'tools' or src.suffix in ('.py', '.json')):
                if src.name not in ('stage_world.py', 'survey_report.py', 'yard_report.py'):
                    yield src.relative_to(ROOT)


def slot(wait=7200):
    """One of four places for a map build, shared by all copies of the project.
    Waits for a place and for 2.5 GB of free memory. Freed when the process ends."""
    if os.name != 'nt':
        return None
    import ctypes
    import msvcrt
    import time
    home = next((p for p in ROOT.parents if (p / 'build/vis_queue.py').is_file()), ROOT) / 'build'
    home.mkdir(exist_ok=True)

    class Memory(ctypes.Structure):
        _fields_ = [('size', ctypes.c_ulong), ('load', ctypes.c_ulong)] + [
            (n, ctypes.c_ulonglong) for n in ('total', 'free', 'pt', 'pf', 'vt', 'vf', 'ex')]
    start = time.monotonic()
    while True:
        m = Memory()
        m.size = ctypes.sizeof(m)
        ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m))
        for name in ('map_a.lock', 'map_b.lock', 'map_c.lock', 'map_d.lock') if m.free > 2.5 * 2**30 else ():
            handle = (home / name).open('a+b')
            try:
                handle.seek(0)
                msvcrt.locking(handle.fileno(), msvcrt.LK_NBLCK, 1)
                return handle
            except OSError:
                handle.close()
        if time.monotonic() - start > wait:
            raise TimeoutError('no place or memory for a map build')
        time.sleep(3)


def rebuild(stage):
    place = slot()  # keep the reference until the build is over
    stage.mkdir(exist_ok=False, parents=True)
    for folder in ('tools', 'data/src', 'tex', 'build'):
        (stage / folder).mkdir(parents=True)
    for name in inputs():
        shutil.copyfile(ROOT / name, stage / name)
    env = dict(os.environ, PYTHONUTF8='1', OPENBLAS_NUM_THREADS='1', OMP_NUM_THREADS='1',
               MKL_NUM_THREADS='1')
    for job in JOBS:
        print('Building', job, flush=True)
        subprocess.run([sys.executable, '-u', *([str(ROOT / 'build/sample_job.py'), str(stage / f'{job}.sample.txt')] if os.environ.get('LN_SAMPLE') else []),
                        str(stage / 'tools' / (job + '.py'))],
                       check=True, env=env, cwd=stage)


def check(stage):
    from survey_report import audit
    from street_survey import profiles
    stale = [p for p in inputs() if not (stage / p).is_file()
             or not filecmp.cmp(ROOT / p, stage / p, shallow=False)]
    if stale:
        raise ValueError(f'Inputs changed since build, rebuild first: {stale[:8]}')
    data = stage / 'data'
    for folder, names in GENERATED.items():
        for name in names:
            if (stage / folder / name).stat().st_size == 0:
                raise ValueError(f'{name} is empty')
    city = json.loads((data / 'city.json').read_bytes())['houses']
    whole = city + json.loads((data / 'world.json').read_bytes())['houses']
    audit(whole)
    infill = {k for k in profiles()[1] if k < 0}
    missing = infill.difference(h['id'] for h in whole)
    if missing:
        raise ValueError(f'Missing building indices: {sorted(missing)[:10]}')
    trees = sum((data / n).stat().st_size // 24 for n in
                ('trees.bin', 'city_trees.bin', 'avenue_trees.bin'))
    if trees != (data / 'painted_trunks.bin').stat().st_size:
        raise ValueError('Tree and bark indices are inconsistent')
    buf = (data / 'districts.bin').read_bytes()
    raw = zlib.decompress(buf[4:])
    if len(raw) != struct.unpack('<I', buf[:4])[0] or struct.unpack('<4sI', raw[:8]) != (b'LGR3', len(city)):
        raise ValueError('Outer districts failed validation')
    print(f'Validated {stage.name}, {trees} trees, {len(city)} outer buildings')


def publish(stage):
    # Copy the validated outputs only. Keep the previous set for recovery
    # if a file is locked by a running instance of the game.
    changes = []
    for folder, names in GENERATED.items():
        for name in names:
            rel = Path(folder) / name
            dst = ROOT / rel
            if not dst.exists() or not filecmp.cmp(stage / rel, dst, shallow=False):
                changes.append(rel)
    if not changes:
        print('Already current')
        return
    backup = stage / 'previous'
    pending = stage / 'pending'
    pending.mkdir()
    backup.mkdir()
    for rel in changes:
        dst = ROOT / rel
        (pending / rel).parent.mkdir(exist_ok=True)
        (backup / rel).parent.mkdir(exist_ok=True)
        if dst.exists():
            shutil.copyfile(dst, backup / rel)
        shutil.copyfile(stage / rel, pending / rel)
    done = []
    try:
        for rel in changes:
            (pending / rel).replace(ROOT / rel)
            done.append(rel)
    except OSError:
        for rel in reversed(done):
            if (backup / rel).exists():
                (backup / rel).replace(ROOT / rel)
            else:
                (ROOT / rel).replace(pending / rel)
        raise
    print(f'Published {len(done)} changed files. Previous files: {backup}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('stage', help='New subfolder name within build, for example survey55a')
    parser.add_argument('operation', choices=('build', 'check', 'publish'))
    args = parser.parse_args()
    if not re.fullmatch(r'survey[A-Za-z0-9_-]+', args.stage):
        parser.error('Use a name such as survey55a')
    target = ROOT / 'build' / args.stage
    if target.resolve().parent != (ROOT / 'build').resolve():
        parser.error('Stage must be directly under build/')
    if args.operation == 'build':
        rebuild(target)
    check(target)
    if args.operation == 'publish':
        publish(target)
