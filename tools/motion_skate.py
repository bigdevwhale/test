"""Fit skateboarding clips to the active cast in pedestrians.bin.

Run after tools/motion.py. This optional set appends to the same texture at
load time. A fixed number of riders leaves the texture below 16K rows.
All lengths in metres, pose times in frames. +Z points towards the nose.
"""
import argparse
import hashlib
from pathlib import Path
import math
import struct
import numpy as np
from scipy.interpolate import CubicHermiteSpline, PchipInterpolator
from motion import (BASE, BONES, ID, Skeleton, Gait, X, Y, Z, SIDES, mix,
                    rot, smooth, transform, read_soles)

RIDERS = [0, 1, 3, 5, 11, 15, 17, 22]
FRAMES = 131
DECK = .092
TRUCK = .213
RADIUS = .029
# Neutral balance, hips (xz, height), forward stance, bank, shoulders,
# arms in counter-swing and spread. All transitions have shared endpoints.
GLIDE = [.042, .014, .944, .0, .152, -.17, .37]
STILL = [-.087, .035, .891, 1., .086, 0., .102]
BRACE = [.025, .097, .855, 1., .287, .917, .312]


def curve(points):
    return PchipInterpolator([k for k, _ in points], [x for _, x in points])


pushing = curve([
    (0, GLIDE), (6, [.02, .087, .941, .78, .215, .28, .421]),
    (12, BRACE), (17, [-.029, .104, .837, 1., .328, -.014, .29]),
    (22, [-.039, .107, .845, 1., .418, -.956, .337]),
    (26, [.017, .123, .913, 1., .325, -.91, .374]),
    (31, [.037, .106, .957, .511, .214, -.38, .434]), (36, GLIDE)])
stopping = curve([
    (0, GLIDE), (7, [.022, .041, .914, .54, .15, .12, .454]),
    (14, [-.044, .079, .852, .986, .118, .41, .383]), (20, STILL)])
starting = curve([
    (0, STILL), (5, [-.019, .089, .914, 1., .197, .374, .32]),
    (12, BRACE)])
hopping = curve([
    (0, GLIDE), (8, [.093, -.018, .755, .01, .441, .28, .206]),
    (12, [.064, -.021, .855, .0, .255, .09, .613]),
    (14, [.043, -.022, .957, .0, .149, .023, .941]),
    (20, [.071, .032, .902, .06, .293, -.019, 1.194]),
    (23, [.074, .043, .897, .04, .34, -.046, 1.067]),
    (27, [.044, .022, .942, .0, .208, .11, .863]),
    (31, [.086, .004, .748, .01, .454, .18, .618]), (40, GLIDE)])
# Ankle x, height above ground contact, z, toe-down pitch and shoe yaw.
DEPART = [0., DECK, -.178, .0, -1.32]
CHECK = [-.219, .0, -.095, .0, -.106]
PLANT = [-.228, .0, .132, .0, .0]
free = curve([
    (0, DEPART), (4, [-.158, .175, -.095, .115, -.71]),
    (8, [-.232, .127, .207, .047, -.132]), (12, PLANT)])
brake = curve([
    (0, DEPART), (5, [-.126, .141, -.21, .134, -.843]),
    (10, [-.223, .096, -.208, .066, -.227]), (14, [-.226, 0., -.167, 0., -.076]),
    (20, CHECK)])
start = curve([
    (0, CHECK), (4, [-.247, .077, .012, .13, -.079]),
    (9, [-.239, .064, .209, .047, -.007]), (12, PLANT)])
launch = curve([(0, [0.]), (10, [0.]), (14, [-.194]), (19, [-.129]),
                (23, [.004]), (25, [.031]), (27, [.0]), (40, [.0])])


def board(frame):
    # The tail pops about the rear wheels. When airborne the lower axle
    # follows a 13/40 second ballistic arc. The front truck levels first.
    if frame < 90:
        return np.zeros(3)
    t = frame-90
    angle = launch(t)[0]
    air = max(0., 4.905*(t-14)*(27-t)/1600.)
    axis = Y*RADIUS+Z*math.copysign(TRUCK, angle)
    travel = axis-rot(X, angle)@axis
    return np.array([travel[1]+air, travel[2], angle])


def instruction(rig, frame):
    if frame < 19:
        wave = math.sin(math.tau*frame/18.)
        return np.array(GLIDE)+wave*np.array([.008, .016, .009, .0, .028, .081, .058]), DEPART
    if frame < 56:
        f = frame-19
        if f < 12:
            return pushing(f), free(f)
        angle = .62*smooth((f-16)/8)
        # Exact ground contact at the ball of the foot, including the turn
        # of the shoe as the heel rolls up. The board travels 585 mm here.
        toe = np.array([.0, -rig.ankle, rig.ball])/rig.scale
        dz = ((np.eye(3)-rot(X, angle))@toe)[2]
        if f <= 22:
            return pushing(f), [-.228, 0., .132-.0585*(f-12)+dz, angle, .0]
        a = .62*smooth(6/8.)
        z = -.453+((np.eye(3)-rot(X, a))@toe)[2]
        back = curve([
            (22, [-.228, 0., z, a, .0]), (25, [-.218, .178, -.557, .902, -.087]),
            (29, [-.195, .226, -.447, .662, -.454]),
            (33, [-.139, .154, -.233, .181, -1.067]), (36, DEPART)])
        return pushing(f), back(f)
    if frame < 77:
        return stopping(frame-56), brake(frame-56)
    if frame < 90:
        return starting(frame-77), start(frame-77)
    t = frame-90
    tail = smooth((t-1)/7.)*(1.-smooth((t-15)/9.))
    return hopping(t), [.0, DECK, -.178-.079*tail, .0, -1.32]


def leg(rig, q, ankle, orientation, toe, yaw):
    j = rig.j
    hip = transform(rig.m, 'hips', j['leg'+q])
    v = ankle-hip
    d = np.linalg.norm(v)
    axis = v/d
    pole = rot(Y, yaw)@Z
    pole -= axis*(axis@pole)
    pole /= np.linalg.norm(pole)
    along = (d*d+rig.thigh**2-rig.calf**2)/(2*d)
    knee = hip+axis*along+pole*math.sqrt(max(.0, rig.thigh**2-along**2))
    for bone, end, pos, direction in [('leg', 'shin', hip, knee-hip), ('shin', 'foot', knee, ankle-knee)]:
        rig.place(bone+q, pos, Gait.limb(j[end+q]-j[bone+q], direction, pole))
    rig.place('foot'+q, ankle, orientation)
    rig.attach('toe'+q, 'foot'+q, orientation@rot(X, toe))


def deck_delta(sole):
    """Contact with the actual grip tape, including the tail and concavity."""
    x, y, z = sole.T
    nose = np.maximum(0., np.abs(z)-.319)
    half = (.104-.003*np.cos(12.*z))*np.sqrt(np.maximum(.003, 1.-(nose/.096)**2))
    edge = np.abs(x)/half
    lower = y-DECK-2.081*np.maximum(0., np.abs(z)-.269)**2-.0023*edge**2
    return lower[(edge <= 1.) & (np.abs(z) <= .414)].min()


def pose(rig, frame):
    s = rig.scale
    j = rig.j
    (dx, dz, level, forward, lean, drive, spread), rear = instruction(rig, frame)
    ty, tz, pitch = board(frame)
    deck = rot(X, pitch)
    origin = (Y*ty+Z*tz)*s
    hips = rot(X, .055+lean*.17)@rot(Y, mix(-1.145, -.118, forward))
    pelvis = origin+np.array([dx, level, dz])*s
    feet = []
    for side, q in SIDES:
        if q == 'L':
            # Turn about the ball of the front shoe when pushing.
            nose = smooth((frame-102)/7.)*(1.-smooth((frame-114)/10.))
            x, elevation, z, toe, yaw = .0, DECK, .175+.058*nose, .0, -1.02+.885*forward
        else:
            x, elevation, z, toe, yaw = rear
        # The shoe centre lies a little forward of the ankle.
        if q == 'L' or yaw < -.107:
            centre = rot(Y, yaw)@Z*.045*smooth((-yaw-.107)/.74 if q == 'R' else 1.)
            x, z = x-centre[0], z-centre[2]
        # Extend the toes after the push. They only flex against the
        # ground while carrying weight.
        bend_toe = 0.
        if q == 'R' and 31 <= frame <= 45:
            bend_toe = -toe*(1.-smooth((frame-41)/4.))
        ankle = np.array([x, elevation, z])*s+Y*rig.support_height(toe, bend_toe)
        if abs(elevation-DECK) < 1e-6 and abs(toe) < 1e-6:
            rest = rig.sole_vertices[:, :3]*[side, 1., 1.]
            sole = (rest-j['foot'+q])@rot(Y, yaw).T+ankle
            ankle[1] -= s*deck_delta(sole/s)
        ankle = origin+deck@ankle
        aim = deck@rot(Y, yaw)@rot(X, toe)
        rel = hips@(j['leg'+q]-j['hips'])
        flat = (pelvis+rel-ankle)*[1., .0, 1.]
        limit = ankle[1]-rel[1]+math.sqrt(max(.001, (rig.leg*.994)**2-flat@flat))
        pelvis[1] = min(pelvis[1], limit)
        bend = yaw*(.87 if q == 'L' else .966)+side*.144
        feet.append((q, ankle, aim, bend_toe, bend))
    rig.place('hips', pelvis, hips)
    turn = mix(-.813, -.014, forward)+drive*.122
    chest = rot(X, lean*.758)@rot(Y, turn)@rot(X, lean*.572)
    rig.attach('waist', 'hips', rot(Y, turn*1.14)@rot(X, lean*.681))
    rig.attach('chest', 'waist', chest)
    rig.attach('neck', 'chest', rot(Y, turn*.478)@rot(X, lean*.668))
    rig.attach('head', 'neck', rot(Y, turn*.173)@rot(X, .064+lean*.22))
    for args in feet:
        leg(rig, *args)
    for side, q in SIDES:
        # Keep the trailing arm open while the balance arm leads the deck.
        shoulder = chest@rot(Y, -.076*drive)
        rig.attach('clav'+q, 'chest', shoulder)
        swing = -.65*side*drive
        lift = spread*(1.+.093*side)+.042*side
        upper = rot(Y, turn)@rot(X, .079+swing)@rot(Z, side*lift)
        fore = upper@rot(X, -.282-.24*abs(drive)-.049*side)
        rig.attach('arm'+q, 'clav'+q, upper)
        rig.attach('fore'+q, 'arm'+q, fore)
        rig.attach('hand'+q, 'fore'+q, fore@rot(Z, side*.05)@rot(X, .056))
    return rig.m.copy()


def check(rig, poses):
    worst, touch, plant = 0., 0., []
    for i, current in enumerate(poses):
        for _, suffix in SIDES:
            def at(k):
                return transform(current, k+suffix, rig.j[k+suffix])
            start = transform(current, 'hips', rig.j['leg'+suffix])
            worst = max(worst, abs(np.linalg.norm(at('shin')-start)-rig.thigh),
                        abs(np.linalg.norm(at('foot')-at('shin'))-rig.calf))
            if suffix == 'L' or i < 20 or i in (55, 56) or i >= 90:
                ty, tz, pitch = board(i)
                plane = rot(X, pitch)
                shoe = rig.sole_vertices[:, :3]*[1. if suffix == 'L' else -1., 1., 1.]
                bone = current[ID['foot'+suffix]]
                vertex = (shoe@bone[:, :3].T+bone[:, 3])/rig.scale
                gap = deck_delta((vertex-[0., ty, tz])@plane)*rig.scale
                touch = max(touch, abs(gap))
        if 31 <= i <= 41:
            ball = rig.j['footR']+[.0, -rig.ankle, rig.ball]
            pt = transform(current, 'footR', ball)
            plant.append(pt[[0, 2]]+[0., (i-31)*.0585*rig.scale])
    slip = np.ptp(plant, axis=0).max()
    # Glide starts and ends, recapture of the tail, stop and push-off.
    for i, j in [(0, 18), (0, 19), (0, 55), (0, 56), (76, 77), (89, 31), (0, 90), (0, 130)]:
        if not np.allclose(poses[i], poses[j], atol=1e-5):
            raise ValueError(f'Skate clip discontinuity at {i}/{j}')
    return 1000*np.array([worst, slip, touch])


def bake(source, destination):
    with open(source, 'rb') as f:
        signature, bones, walk, stand, sit, count, seasons = struct.unpack('<4s6I', f.read(28))
        if signature != b'PED4' or bones != 25:
            raise ValueError('Expected PED4')
        steps, heights = np.fromfile(f, '<f4', 2*count).reshape(2, count)
        raw = f.read(count*seasons*(walk+stand+sit+4)*bones*48)
        soles = read_soles(f, seasons*count)
    frames = np.frombuffer(raw, '<f4').reshape(seasons, count, -1, bones, 3, 4)
    riders = [i for i in RIDERS if i < count-5]
    clips, quality, done = [], [], {}
    for season in range(seasons):
        for i in riders:
            poses = frames[season, i]
            shoe = soles[season*count+i]
            key = i, poses.tobytes(), shoe.tobytes()
            if key not in done:
                rig = Skeleton(poses.astype(float), steps[i], i, walk, stand, shoe)
                clip = np.stack([pose(rig, t) for t in range(FRAMES)])
                quality.append(check(rig, clip))
                done[key] = clip
            clips.append(done[key])
    maximum = np.max(quality, axis=0)
    print(f'{len(riders)} riders, {len(done)} fits, {FRAMES} frames')
    print('Worst leg error %.3f mm, push foot slide %.3f mm, grip tape gap %.3f mm' % tuple(maximum))
    if maximum.max()>.25 or not np.isfinite(clips).all():
        raise ValueError('Skate motion out of tolerance')
    temp = destination.with_suffix('.tmp')
    with temp.open('wb') as f:
        f.write(struct.pack('<4s5I', b'SKT1', count, seasons, len(BONES), len(riders), FRAMES))
        f.write(hashlib.sha256(raw).digest())
        f.write(np.asarray(riders, '<u4').tobytes())
        f.write(np.asarray([board(t) for t in range(FRAMES)], '<f4').tobytes())
        f.write(np.asarray(clips, '<f4').tobytes())
    temp.replace(destination)
    print(destination, destination.stat().st_size, 'bytes')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=BASE/'pedestrians.bin')
    parser.add_argument('--output', type=Path, default=BASE/'resident_skate.bin')
    args = parser.parse_args()
    bake(args.source, args.output)

