"""Reader for the CC0 MakeHuman base mesh, shape targets, weights and garments.

The downloaded sources live outside the project, in the folder named by the
LN_FOLK environment variable. See docs/people.md for origins and licences.
Everything is text or plain arrays: nothing from that folder is executed.
"""
import json
import os
from pathlib import Path
import numpy as np

ROOT = Path(os.environ.get('LN_FOLK', '.'))
_targets = {}


def _load(rel):
    z = np.load(ROOT/'npz'/f'{rel}.npz', allow_pickle=False)
    return {k: z[k] for k in ('coord', 'texco', 'fvert', 'fuvs', 'group', 'fgidx', 'fgstr')}


def base():
    b = _load('3dobjs/base')
    text = b''.join(bytes(x) or b'\0' for x in b['fgstr'])
    at = [*b['fgidx'], len(text)]
    names = [text[i:j].strip(b'\0').decode() for i, j in zip(at, at[1:])]
    b['names'] = np.array(names)[b['group']]
    return b


def target(rel):
    if rel not in _targets:
        p = ROOT/'mh'/'targets'/f'{rel}.target'
        rows = [r.split() for r in open(p, encoding='utf-8') if r[:1].isdigit()]
        a = np.array(rows, float).reshape(-1, 4)
        _targets[rel] = (a[:, 0].astype(int), a[:, 1:4])
    return _targets[rel]


def blend(value, low, high):
    """Weights of a slider whose middle position has its own target."""
    a = max(0., 1.-2.*value)
    b = max(0., 2.*value-1.)
    return {low: a, 'average': 1.-a-b, high: b}


def macro(gender, age, muscle, weight, height, proportions, cup=.5, firm=.5, asian=0.):
    """The macro details of the original character generator."""
    out = {}
    genders = {'male': gender, 'female': 1.-gender}
    if age < .5:
        young = max(0., (age-.1875)*3.2)
        baby = max(0., 1.-age*5.333)
        ages = {'baby': baby, 'child': max(0., min(1., 5.333*age)-young), 'young': young}
    else:
        old = max(0., age*2.-1.)
        ages = {'young': 1.-old, 'old': old}
    muscles = {k+'muscle': v for k, v in blend(muscle, 'min', 'max').items()}
    weights = {k+'weight': v for k, v in blend(weight, 'min', 'max').items()}
    tall = blend(height, 'min', 'max')
    prop = {'uncommonproportions': max(0., 1.-2.*proportions), 'idealproportions': max(0., 2.*proportions-1.)}

    def add(name, w):
        if w > 1.e-5:
            out[name] = out.get(name, 0.)+w
    for g, a in genders.items():
        for y, b in ages.items():
            add(f'macrodetails/caucasian-{g}-{y}', a*b*(1.-asian))
            add(f'macrodetails/asian-{g}-{y}', a*b*asian)
            for m, c in muscles.items():
                for w, d in weights.items():
                    k = a*b*c*d
                    add(f'macrodetails/universal-{g}-{y}-{m}-{w}', k)
                    for h in ('min', 'max'):
                        add(f'macrodetails/height/{g}-{y}-{m}-{w}-{h}height', k*tall[h])
                    for q, e in prop.items():
                        add(f'macrodetails/proportions/{g}-{y}-{m}-{w}-{q}', k*e)
                    if g == 'female':
                        for u, e in blend(cup, 'min', 'max').items():
                            for f, r in blend(firm, 'min', 'max').items():
                                add(f'breast/female-{y}-{m}-{w}-{u}cup-{f}firmness', k*e*r)
    return out


def shape(coord, weights):
    v = coord.astype(float).copy()
    missing = []
    for name, w in weights.items():
        if not (ROOT/'mh'/'targets'/f'{name}.target').exists():
            missing.append(name)
            continue
        i, d = target(name)
        v[i] += d*w
    return v, missing


def cloth(kind, name, file=None):
    """A garment or hair piece fitted by barycentric references to the body."""
    file = file or name
    m = _load(f'{kind}/{name}/{file}')
    rows, scale, dead = [], {}, []
    mode = ''
    for line in open(ROOT/'npz'/kind/name/f'{file}.mhclo', encoding='utf-8', errors='ignore'):
        t = line.split()
        if not t or t[0][0] == '#':
            continue
        if t[0] in ('x_scale', 'y_scale', 'z_scale'):
            scale['xyz'.index(t[0][0])] = (int(t[1]), int(t[2]), float(t[3]))
        elif t[0] == 'verts':
            mode = 'v'
        elif t[0] == 'delete_verts':
            mode = 'd'
        elif mode == 'v' and t[0].isdigit():
            if len(t) == 1:
                rows.append([int(t[0])]*3+[1., 0., 0., 0., 0., 0.])
            elif len(t) < 6:
                raise ValueError((name, line))
            else:
                rows.append(([float(x) for x in t]+[0.]*9)[:9])
        elif mode == 'd':
            line = line.replace('-', ' - ').split()
            j = 0
            while j < len(line):
                if j+2 < len(line) and line[j+1] == '-':
                    dead.extend(range(int(line[j]), int(line[j+2])+1))
                    j += 3
                else:
                    dead.append(int(line[j]))
                    j += 1
        elif t[0] in ('weights', 'material', 'vertexboneweights_file'):
            mode = mode if t[0] != 'weights' else ''
    a = np.array(rows)
    m['ref'] = a[:, :3].astype(int)
    m['bary'] = a[:, 3:6]
    m['offset'] = a[:, 6:9]
    m['scale'] = scale
    m['dead'] = np.array(sorted(set(dead)), int)
    assert len(a) == len(m['coord']), (name, len(a), len(m['coord']))
    return m


def fit(m, v):
    s = np.ones(3)
    for k, (i, j, d) in m['scale'].items():
        s[k] = abs(v[i, k]-v[j, k])/d
    return np.einsum('ij,ijk->ik', m['bary'], v[m['ref']])+m['offset']*s


# Bones of the runtime rig, and which source bones each of them collects.
BONES = ['hips', 'waist', 'chest', 'neck', 'head',
         'clavL', 'armL', 'foreL', 'handL', 'legL', 'shinL', 'footL', 'toeL',
         'clavR', 'armR', 'foreR', 'handR', 'legR', 'shinR', 'footR', 'toeR']
ID = {k: i for i, k in enumerate(BONES)}


def collect(name):
    s = name[-1] if name[-2:] in ('.L', '.R') else ''
    n = name[:-2] if s else name
    if n in ('root', 'spine05'):
        return 'hips'
    if n == 'pelvis':
        return 'hips'
    if n in ('spine04', 'spine03'):
        return 'waist'
    if n in ('spine02', 'spine01', 'breast'):
        return 'chest'
    if n in ('neck01', 'neck02'):
        return 'neck'
    for a, b in [('clavicle', 'clav'), ('shoulder01', 'clav'), ('upperarm', 'arm'), ('lowerarm', 'fore'),
                 ('wrist', 'hand'), ('finger', 'hand'), ('metacarpal', 'hand'), ('upperleg', 'leg'),
                 ('lowerleg', 'shin'), ('foot', 'foot'), ('toe', 'toe')]:
        if n.startswith(a):
            return b+s
    return 'head'


def rig():
    sk = json.load(open(ROOT/'mh/rigs/default.mhskel', encoding='utf-8'))
    raw = json.load(open(ROOT/'mh/rigs/default_weights.mhw', encoding='utf-8'))['weights']
    return sk, raw


def weights(raw, n):
    w = np.zeros((n, len(BONES)))
    for k, rows in raw.items():
        a = np.array(rows, float).reshape(-1, 2)
        np.add.at(w[:, ID[collect(k)]], a[:, 0].astype(int), a[:, 1])
    s = w.sum(1, keepdims=True)
    w[s[:, 0] < 1.e-6, 0] = 1.
    return w/w.sum(1, keepdims=True)


def joint(sk, v, name):
    return v[sk['joints'][name]].mean(0)
