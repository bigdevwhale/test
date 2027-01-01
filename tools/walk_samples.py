"""Reduce selected CMU walks to periodic local direction and joint curves.

Data from the CMU Graphics Lab Motion Capture Database, NSF EIA-0196217.
BVH conversion by Bruce Hahne (2010), mirrored at github.com/una-dinosauria/cmu-mocap.
The game ships retargeted poses, not the database, the reference skeleton or a BVH reader.
"""
import math
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.ndimage import gaussian_filter1d
import hashlib
from scipy.interpolate import CubicSpline
import argparse

X, Y, Z = np.eye(3)


def unit(v):
    return v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True))


def read_bvh(path):
    head, body = path.read_text('ascii').split('MOTION')
    stack = []
    order = []
    bones = {}
    for line in head.splitlines():
        tags = line.strip().split()
        if not tags:
            continue
        if tags[0] in ('ROOT', 'JOINT', 'End'):
            current = tags[1] if tags[0] != 'End' else stack[-1]+'End'
        if tags[0] == '{':
            stack.append(current)
        if tags[0] == '}':
            stack.pop()
        if tags[0] == 'OFFSET':
            bones[current] = (stack[-2] if len(stack)>1 else None, np.array(tags[1:],float))
        if tags[0] == 'CHANNELS':
            if tags[2:5] not in (['Xposition','Yposition','Zposition'], ['Zrotation','Yrotation','Xrotation']):
                raise ValueError(f'Unsupported BVH channels in {path}')
            order.append(current)
    lines = body.strip().splitlines()
    frames = int(lines[0].split()[-1])
    hz = round(1./float(lines[1].split()[-1]))
    data = np.fromstring(' '.join(lines[2:]), float, sep=' ').reshape(frames,len(order)*3+3)
    # First frame is the reference T-pose, not part of the take.
    values = data[1:,3:].reshape(-1,3)
    rotations = Rotation.from_euler('ZYX', values, degrees=True).as_matrix().reshape(-1,len(order),3,3)
    global_r, pos = {}, {}
    for name,(parent,offset) in bones.items():
        local = rotations[:,order.index(name)] if name in order else np.eye(3)
        if parent:
            pos[name] = pos[parent]+global_r[parent]@offset
            global_r[name] = global_r[parent]@local
        else:
            pos[name] = data[1:,:3].copy()
            global_r[name] = local
    # Studio coordinates to metres. The legs in this conversion have the
    # same scaling as the root, but different operators used different units.
    length = sum(np.linalg.norm(bones[b][1]) for b in ('LeftLeg', 'LeftFoot'))
    scale = .832/length
    hips = pos['Hips']
    direction = unit((hips[-1]-hips[0]) * [1,0,1])
    to_local = np.stack((np.cross(Y,direction),Y,direction),axis=1)
    return {k:v@to_local*scale for k,v in pos.items()}, hz


def take_positions(path):
    pos, hz=read_bvh(path)
    return {k:gaussian_filter1d(v,.019*hz,axis=0) for k,v in pos.items()},hz

# A complete left heel to left heel, ignoring the artificial T pose.
# Conversion tag 09a07f54f3bbb58797325f009282d0b2048a2871.
TAKES = {
    '02_01': (138, 270, 'cf56db43157acc3d200b3d4215523f54d354a8926bea67e1f6c8031bd335ba7e'),
    '07_01': (60, 191, 'f8d82ea6ed1aab0cb7d9ee680f476b65471e2322e1da84add8a8527a2cb0b9a2'),
    '07_04': (53, 231, '320fceb9f8269b8d44f5142385e98e236eccc24cee3728d8227a4933abb82564'),
    '08_01': (83, 204, '4e6cc1e0aa8b6b112be25b6aab5db8f176094181280b2c8ebcf903ede66e6e98'),
    '08_04': (198, 357, '1acf07634f97a864cb764f4adf22e5ef950ccff32748ea2f62b772bd81010176'),
    '35_01': (149, 284, '91d947f840845d00054dd331cb7e5c6a0195ee56406dc43273dbdc26467bc066'),
    '82_11': (214, 367, '2eeda4ec8b41046fee50721189e8f2fbc2b11ca3d8de0b8ba2907b977cb877a1'),
}


def angle(v, a, b):
    return np.unwrap(np.arctan2(v@a,v@b))


def extract(pos, start, end):
    # Estimate heading and detrend drift per take. Keep asymmetric arm arcs,
    # pelvic roll and the ripple of each heel strike through the shoulders.
    def centre(name):
        return (pos['Left'+name]+pos['Right'+name])*.5
    def across(name):
        return pos['Left'+name]-pos['Right'+name]
    hips, shoulders = centre('UpLeg'), centre('Arm')
    movement = hips[end]-hips[start]
    heading = unit(movement*[1,0,1])
    local = np.stack((np.cross(Y, heading),Y,heading),axis=1)
    elapsed = (np.arange(len(hips))-start)/(end-start)
    travelling = (hips-hips[start]-elapsed[:,None]*movement)@local
    hipline = across('UpLeg')@local
    blazer = across('Arm')@local
    spine = (shoulders-hips)@local
    head = (pos['HeadEnd']-pos['Head'])@local
    values = [
        *travelling.T, angle(hipline,-Z,X), angle(hipline,Y,X),
        angle(blazer,-Z,X), angle(blazer,Y,X), angle(spine,Z,Y),
        angle(head,Z,Y), angle(head,-X,Y)]
    for sign, side in ((1,'Left'),(-1,'Right')):
        shoulder = pos[side+'Arm']
        elbow = pos[side+'ForeArm']
        wrist = pos[side+'Hand']
        leg = pos[side+'UpLeg']
        knee = pos[side+'Leg']
        ankle = pos[side+'Foot']
        upper, lower = unit((elbow-shoulder)@local),unit((wrist-elbow)@local)
        sole = (pos[side+'ToeBase']-ankle)@local
        # The ankle-to-toe segment has an anatomical rest pitch.
        t0 = int(start+(.5 if sign<0 else 0.)*(end-start))
        mid = slice(t0+round(.15*(end-start)),t0+round(.27*(end-start)))
        pitch = angle(sole,-Y,Z)
        lateral = ((ankle-hips)@local)[:,0]*sign
        knee_roll = (((knee-.5*(ankle+leg))@local)[:,0]*sign)
        values.extend([angle(upper,-Z,-Y),angle(lower,-Z,-Y),
                       sign*upper[:,0],sign*lower[:,0],
                       ((ankle-hips)@local)[:,2]/np.linalg.norm(movement),
                       ankle[:,1]-np.median(ankle[mid,1]),pitch-np.median(pitch[mid]),
                       lateral-np.median(lateral[mid]),knee_roll])
    # Make the loop periodic before resampling. A few quiet harmonics per
    # channel retain the passing wrist motion without copying marker jitter.
    raw = np.stack(values, axis=1)
    n = end-start
    taper = np.clip((np.arange(n)+.5)/(.11*n),0.,1.)
    taper = .5-.5*np.cos(math.pi*taper)
    pre,post = 1.-taper,1.-taper[::-1]
    loop = raw[start:end].copy()
    overlap = max(1,min(round(.11*n),start,len(raw)-end))
    loop[:overlap] += .5*pre[:overlap,None]*(raw[end:end+overlap]-loop[:overlap])
    loop[-overlap:] += .5*post[-overlap:,None]*(raw[start-overlap:start]-loop[-overlap:])
    spectrum = np.fft.rfft(loop,axis=0)
    spectrum[7:] = 0.
    spectrum[6] *= .44
    spectrum[5] *= .79
    spectrum[0,:10] = 0.
    # No absolute world-space position or vertex data is kept.
    curve = np.fft.irfft(spectrum,n,axis=0)
    spline = CubicSpline(np.arange(n+1)/n,np.vstack([curve,curve[:1]]),bc_type='periodic')
    return spline(np.arange(48)/48).round(6).astype('<f4')


def build(directory, output):
    data = {}
    for clip,(first,last,checksum) in TAKES.items():
        path = directory/(clip+'.bvh')
        if hashlib.sha256(path.read_bytes()).hexdigest()!=checksum:
            raise ValueError(f'Unexpected conversion for {clip}')
        positions,rate = take_positions(path)
        if rate!=120:
            raise ValueError('Retiming requires new heel markers')
        data[clip] = extract(positions,first,last)
    np.savez_compressed(output,**data)
    print(f'{len(data)} periodic traces, {output.stat().st_size} bytes')


if __name__=='__main__':
    command = argparse.ArgumentParser(description=__doc__)
    command.add_argument('directory',type=Path,help='Folder with the seven local BVH files')
    command.add_argument('--output',type=Path,default=Path(__file__).with_name('stride_library.npz'))
    args = command.parse_args()
    build(args.directory,args.output)
