"""Bake the extra pedestrian poses from a PED4 crowd, without MakeHuman sources.

Run after folk.py or a change to the rig. The matrices in PED4 are world-space
skin transforms. Parent and child carry their common joint to the same point
in every frame. Fitting that point recovers the *real* shoulders, knees, etc.,
so gestures and shoe contact follow each person's proportions and footwear.
"""
import argparse
import hashlib
import math
from pathlib import Path
import struct
import numpy as np
from scipy.interpolate import CubicHermiteSpline, PchipInterpolator
from scipy.spatial.transform import Rotation

from folk_source import BONES, ID
from folk_gait import X, Y, Z, Gait, rot, smooth, align
from motion_walk import Walk

BASE = Path(__file__).resolve().parents[1] / 'data'
RUN, LOWER, CYCLE, PLAY = 48, 24, 32, 40
OFF = .355
CENTRE = .129
PI = math.pi
SIDES = ((1., 'L'), (-1., 'R'))


def mix(a, b, t):
    return a+(b-a)*t


def rotate_between(a, b, t):
    return a @ Rotation.from_rotvec(Rotation.from_matrix(a.T @ b).as_rotvec()*t).as_matrix()


def transform(frame, name, p):
    b = frame[ID[name]]
    return b[:, :3]@p+b[:, 3]


def joints(poses, stand_end):
    j = {}
    parents = (0, 1, 2, 3, 2, 5, 6, 7, 0, 9, 10, 11, 2, 13, 14, 15, 0, 17, 18, 19)
    for child, parent in enumerate(parents, 1):
        rows = poses[:stand_end]
        a = (rows[:, parent]-rows[:, child]).reshape(-1, 4)
        if child in (7, 8, 15, 16):
            # Folding the umbrella arm supplies the angle about the long axis
            # that straight walks cannot constrain. Mirror it for left limbs.
            k = 21 if child in (7, 15) else 22
            grip = (rows[:, k]-rows[:, k+1]).reshape(-1, 4)
            if child < 9:
                grip[:, 0] *= -1
            a = np.vstack((a, grip))
        p, _, rank, _ = np.linalg.lstsq(a[:, :3], -a[:, 3], rcond=1e-4)
        if rank < 3 and child not in (5, 12, 13, 20):
            raise ValueError(f'Cannot reconstruct {BONES[child]}')
        # A hinge yields a line of possible joints. Use the anatomical point.
        if child in (12, 20):
            p[0] = j[BONES[child-1]][0]
        if child in (5, 13):
            p[1] = j['neck'][1] - .07
        j[BONES[child]] = p
    j['hips'] = .5*(j['legL']+j['legR'])
    return j


def read_soles(stream, count):
    """Retain the bottom of the detailed left shoe, including toe weights."""
    width, rows = struct.unpack('<2I', stream.read(8))
    stream.seek(width*rows*4, 1)
    soles = []
    for _ in range(count):
        for level in range(3):
            surfaces = struct.unpack('<I', stream.read(4))[0]
            for part in range(surfaces):
                n, indices = struct.unpack('<2I', stream.read(8))
                if level or part:
                    stream.seek(n*52+indices*4, 1)
                    continue
                vertices = np.fromfile(stream, '<f4', n*3).reshape(n, 3)
                stream.seek(n*28, 1)  # normals and both UV pairs
                joints = np.fromfile(stream, 'u1', n*4).reshape(n, 4)
                loads = np.fromfile(stream, 'u1', n*4).reshape(n, 4)
                stream.seek(n*4+indices*4, 1)
                low = (vertices[:, 0] > 0) & (vertices[:, 1] < .039)
                toe = (loads*(joints == ID['toeL'])).sum(axis=1)/255.
                if not low.any():
                    raise ValueError('Missing soles')
                soles.append(np.column_stack((vertices[low], toe[low])))
    return soles


class Skeleton:
    def __init__(self, poses, step, index, walk, stand, sole):
        self.j = j = joints(poses, walk+stand+2)
        self.stand = poses[walk+1]
        self.sit = poses[walk+stand+2]
        self.hands = poses[-1, 0, 1, :3]
        hip, knee, foot = (j[x+'L'] for x in ('leg', 'shin', 'foot'))
        self.thigh = np.linalg.norm(hip-knee)
        self.calf = np.linalg.norm(knee-foot)
        self.leg = self.thigh+self.calf
        self.scale = self.leg/.832
        self.ankle = foot[1]
        self.sole_vertices = sole
        self.tread = np.vstack(((sole[:, 1:3]-foot[1:3]).T,
                               ((sole[:, 1:3]-j['toeL'][1:3])*sole[:, 3:4]).T))
        self.heel = max(.035*self.scale, (transform(poses[0], 'footL', foot)[1]-foot[1]*math.cos(.30))/math.sin(.30))
        self.ball = j['toeL'][2]-foot[2]+.004
        # Some residents walk more briskly than others of the same height.
        self.stride = self.leg*(2.49+.12*min(1.25, step/self.leg-.79))
        self.twist = .99+.116*math.sin(1.73*index)
        self.swing = .98+.145*math.cos(4.21*index)
        self.lift = .96+.096*math.sin(2.39*index)
        self.step_width = hip[0]*(.52+.08*math.cos(5.28*index))
        self.toe_out = .064+.032*math.sin(1.64*index)
        self.m = np.empty((len(BONES), 3, 4))
        self.flight = self.swing_foot()
        self.play_curve = self.play_spline()
        self.base = min(self.limit(i/96.) for i in range(48))-.003*self.scale

    def support_height(self, angle, bend):
        # The heel and toe of a trainer are rounded. A flat box around this
        # shoe can float by two centimetres. Evaluate the very same two bone
        # influences as the vertex shader on the bottom contour instead.
        y, z, dy, dz = self.tread
        c, s = math.cos(angle), math.sin(angle)
        level = y*c-z*s+dy*(math.cos(angle+bend)-c)-dz*(math.sin(angle+bend)-s)
        return -level.min()

    def sole(self, t):
        a = -.19*(1-smooth(t/.080))+.974*smooth((t-.155)/.224)**1.37
        # Roll about the heel then the ball of the foot without horizontal slip.
        anchor = np.array([0., -self.ankle, self.ball if t>.137 else -self.heel])
        d = anchor-rot(X, a)@anchor
        return np.array([self.support_height(a, -max(0., a)), self.stride*(CENTRE-t)+d[2], a])

    def swing_foot(self):
        d = .00001
        s, lift, h = self.scale, self.lift, self.ankle
        # Heel comes up behind, folds under the thigh, then reaches forward.
        # The incoming foot already moves backwards at running speed at impact.
        return CubicHermiteSpline(
            [OFF, .488, .638, .782, .918, 1.],
            [self.sole(OFF), [h+.293*s*lift, -.513*s, 1.14],
             [h+.297*s*lift, -.160*s, .87], [h+.169*s, .211*s, .245],
             [h+.092*s, .331*s, -.20], self.sole(0.)],
            [(self.sole(OFF+d)-self.sole(OFF-d))/(d*2),
             [1.71*s, .71*s, -.36], [-.91*s, 2.67*s, -2.86],
             [-.80*s, 1.94*s, -5.3], [-.94*s, -.17*s, -.05], [0., -self.stride, 0.]])

    def foot(self, side, t):
        t %= 1.
        y, z, a = self.sole(t) if t <= OFF else self.flight(t)
        phase = max(0., (t-OFF)/(1.-OFF))
        yaw = self.toe_out*side
        x = side*(self.step_width+.027*self.scale*math.sin(PI*phase)**2)
        step = z-self.stride*(CENTRE-t)
        toe = -max(0., a)*(1.-smooth(phase/.20))
        if t > OFF:
            step = (self.sole(OFF)[1]-self.stride*(CENTRE-OFF))*(1-smooth(phase/.28))
            step += (self.sole(0.)[1]-self.stride*CENTRE)*smooth((phase-.82)/.18)
            low = self.support_height(a, toe)
            y = max(y, low+.014*self.scale*math.sin(PI*phase))
        p = np.array([x+math.sin(yaw)*step, y, z+(math.cos(yaw)-1.)*step])
        return p, rot(Y, yaw)@rot(X, a), toe

    def pelvis(self, t):
        w = t*math.tau
        swing = math.cos(w+.27)
        load = math.sin(w+.41)
        r = rot(Y, -.134*self.twist*swing)@rot(Z, -.055*load)@rot(X, .117)
        # One flight phase per half cycle, the low point is at full support.
        y = -.033*self.scale*math.cos(2.*(w-1.026))
        return np.array([.017*self.scale*load, y, 0.]), r

    def limit(self, t):
        p, r = self.pelvis(t)
        limit = math.inf
        for sign, q in SIDES:
            hip = p+r@(self.j['leg'+q]-self.j['hips'])
            foot, _, _ = self.foot(sign, t if sign==1. else t+.5)
            d = (hip-foot)*[1., 0., 1.]
            limit = min(limit, foot[1]-hip[1]+math.sqrt(max(.01, self.leg**2-d@d)))
        return limit

    def place(self, b, p, r):
        self.m[ID[b]] = np.column_stack((r, p-r@self.j[b]))

    def attach(self, b, parent, r):
        self.place(b, transform(self.m, parent, self.j[b]), r)

    def leg_pose(self, q, p, r, toe, seated=.0):
        j = self.j
        h = transform(self.m, 'hips', j['leg'+q])
        e = p-h
        d = min(np.linalg.norm(e), self.leg*.99995)
        axis = e/np.linalg.norm(e)
        c = (d*d+self.thigh**2-self.calf**2)/(2*d)
        pole = np.array([.094 if q=='L' else -.094, seated, 1.-.45*seated])
        pole -= axis*np.dot(axis, pole)
        pole /= np.linalg.norm(pole)
        k = h+axis*c+pole*math.sqrt(max(0., self.thigh**2-c*c))
        for bone, end, pos, direction in [('leg', 'shin', h, k-h), ('shin', 'foot', k, p-k)]:
            self.place(bone+q, pos, Gait.limb(j[end+q]-j[bone+q], direction, pole))
        self.place('foot'+q, p, r)
        self.attach('toe'+q, 'foot'+q, r@rot(X, toe))

    def jog(self, t):
        w = t*math.tau
        p, r = self.pelvis(t)
        self.place('hips', p+Y*self.base, r)
        swing = math.cos(w+.30)*self.twist
        lean = .142+.028*math.sin(w*2.+1.2)
        self.attach('waist', 'hips', rot(Y, -.028*swing)@rot(X, lean*.88))
        chest = rot(Y, .136*swing)@rot(X, lean)@rot(Z, .035*math.sin(w-.23))
        self.attach('chest', 'waist', chest)
        self.attach('neck', 'chest', rot(Y, .061*swing)@rot(X, .146))
        self.attach('head', 'neck', rot(Y, .024*swing)@rot(X, .053+.019*math.sin(w*2.-.54)))
        for s, q in SIDES:
            self.leg_pose(q, *self.foot(s, t if s==1. else t+.5))
            drive = s*math.cos(w+.466)*self.swing
            self.attach('clav'+q, 'chest', chest@rot(Y, .048*math.cos(w+.395)))
            upper = rot(Y, -.163*s)@rot(Z, .088*s)@rot(X, .207+.729*drive)
            fore = upper@rot(X, -1.256+.142*s*math.cos(w+.241))
            self.attach('arm'+q, 'clav'+q, upper)
            self.attach('fore'+q, 'arm'+q, fore)
            self.attach('hand'+q, 'fore'+q, fore@rot(X, .033+.046*s*math.sin(w)))
        return self.m.copy()

    def instep(self):
        # The instep meets a 214 mm playground ball. Fit different shoe lengths
        # on the actual curved surface, not a bounding box around the toe.
        s = self.scale
        v = self.sole_vertices[:, :3]*[-1., 1., 1.]
        ankle = np.array([-.137*s, self.support_height(0., 0.)+.048*s, 0.])
        r = rot(Y, -.102)@rot(X, .157)
        shoe = (v-self.j['footR'])@r.T+ankle
        d2 = (shoe[:, 0]+.151*s)**2+(shoe[:, 1]+.006-.107)**2
        front = (shoe[:, 2]+np.sqrt(np.maximum(0., .107**2-d2))).max()
        return (.347*s+.107-front)/s

    def play_spline(self):
        h = self.instep()
        # ankle x / lift / reach / pitch / yaw, load, torso drive, hip level
        return PchipInterpolator(
            [0, 3, 5, 9, 12, 14, 16, 19, 22, 24, 27, 31, 35, 38, PLAY],
            [[.138, .0, -.107, .0, -.135, .0, -.024, .881],
             [.141, .0, -.107, .0, -.135, .47, -.269, .857],
             [.149, .063, -.216, .351, -.161, .72, -.44, .848],
             [.173, .198, -.467, .964, -.21, 1., -.919, .859],
             [.159, .118, -.247, .652, -.114, .98, -.221, .847],
             [.137, .048, h, .157, -.102, .86, .42, .863],
             [.131, .175, .387, -.101, -.042, .74, .93, .884],
             [.127, .12, .261, -.049, -.082, .54, .61, .874],
             [.137, .018, -.072, .031, -.131, .233, .071, .856],
             [.138, .0, -.107, .0, -.135, .0, -.024, .881],
             [.151, .099, .072, -.048, -.142, .46, .051, .847],
             [.137, .048, h+.101, .157, -.102, .72, .258, .848],
             [.137, .048, h, .157, -.102, .66, .127, .831],
             [.14, .061, -.018, .073, -.139, .399, .048, .848],
             [.138, .0, -.107, .0, -.135, .0, -.024, .881]])

    def play(self, t):
        s = self.scale
        x, lift, z, angle, yaw, load, drive, height = self.play_curve(t)
        roll = -.048*load
        hips = np.array([.073*load, height, .037*drive])*s
        self.place('hips', hips, rot(Y, .188*drive)@rot(Z, roll)@rot(X, .093))
        lean = .162+.091*load-.064*drive
        self.attach('waist', 'hips', rot(Y, .041*drive)@rot(X, lean*.88))
        chest = rot(X, lean)@rot(Z, roll*.63)@rot(Y, -.202*drive)
        self.attach('chest', 'waist', chest)
        self.attach('neck', 'chest', rot(Y, -.093*drive)@rot(X, .172))
        self.attach('head', 'neck', rot(X, .107+.042*load))
        base = self.support_height(0., 0.)
        self.leg_pose('L', np.array([.14*s, base, .066*s]), rot(Y, .163), 0.)
        y = max(base+lift*s, self.support_height(angle, 0.))
        self.leg_pose('R', np.array([-x*s, y, z*s]), rot(Y, yaw)@rot(X, angle), 0.)
        for sign, q in SIDES:
            self.attach('clav'+q, 'chest', chest@rot(Y, -.051*drive))
            reach = drive*sign
            upper = rot(Y, -sign*.12)@rot(Z, sign*(.109+load*.368))@rot(X, .104-.51*reach)
            fore = upper@rot(X, -.383-.236*load-.106*reach)
            self.attach('arm'+q, 'clav'+q, upper)
            self.attach('fore'+q, 'arm'+q, fore)
            self.attach('hand'+q, 'fore'+q, fore@rot(X, -.036))
        return self.m.copy()

    def bike_foot(self, side, w):
        # Shared with Props.CRANK. The shoe rests on the wide part of the sole,
        # so the heel lifts behind the ball of the foot without leaving a gap.
        s = self.scale
        pedal = np.array([side*.137, .276+.169*math.cos(w), -.078+.169*math.sin(w)])*s
        a = .061-.136*math.cos(w-.92)
        r = rot(X, a)
        under = np.array([.0, -self.ankle-.012*s, self.ball*.802])
        return pedal-r@under, r, .0

    def ride(self, t, stopped=False):
        w = math.tau*t
        s = self.scale
        swing = math.sin(w)
        # Keep the pelvis over the saddle and carry the leg drive into the
        # opposite shoulder. The forearms are aimed at the moving bars in game.
        hip = np.array([0., .959, -.224])*s
        self.place('hips', hip, rot(X, .254))
        self.attach('waist', 'hips', rot(Y, -.026*swing)@rot(X, .443))
        chest = rot(X, .57+.013*math.cos(2.*w))@rot(Z, .024*swing)@rot(Y, -.041*math.cos(w))
        self.attach('chest', 'waist', chest)
        self.attach('neck', 'chest', rot(Y, .027*swing)@rot(X, .279))
        self.attach('head', 'neck', rot(X, .089+.017*math.cos(2.*w-1.08)))
        for sign, q in SIDES:
            if stopped and sign>0:
                # The left shoe reaches out past the crank and balances on
                # its forefoot. The right shoe remains on its own pedal.
                bend = .652
                level = self.support_height(bend, -bend)
                foot = np.array([.248*s, level, -.217*s])
                self.leg_pose(q, foot, rot(Y, .18)@rot(X, bend), -bend)
            else:
                self.leg_pose(q, *self.bike_foot(sign, w if sign>0 else w+PI))
            self.attach('clav'+q, 'chest', chest)
            self.attach('arm'+q, 'clav'+q, rot(X, -.511))
            self.attach('fore'+q, 'arm'+q, rot(X, -.882))
            self.attach('hand'+q, 'fore'+q, rot(X, -.784))
        return self.m.copy()

    def lower(self, t):
        # The origin travels back 36 cm in the engine. Knees remain over the
        # toes as the torso first leans forward and then settles against the seat.
        j = self.j
        def start(b):
            return transform(self.stand, b, j[b])+Z*.36
        def finish(b):
            return transform(self.sit, b, j[b])
        def rotation(b, v):
            return rotate_between(self.stand[ID[b], :, :3], self.sit[ID[b], :, :3], v)
        v = smooth((t-.10)/.77)
        lean = math.sin(PI*t)**2
        hip = mix(start('hips'), finish('hips'), v)
        hip[2] += .046*lean*self.scale
        self.place('hips', hip, rot(X, .202*lean)@rotation('hips', v))
        for b, parent, factor in [('waist', 'hips', .32), ('chest', 'waist', .473),
                                   ('neck', 'chest', .31), ('head', 'neck', .123)]:
            self.attach(b, parent, rot(X, factor*lean)@rotation(b, v))
        for s, q in SIDES:
            foot = 'foot'+q
            p = mix(start(foot), finish(foot), smooth((t-.11)/.66))
            p[1] = mix(start(foot)[1], finish(foot)[1], smooth((t-.53)/.39))
            self.leg_pose(q, p, rotation(foot, v), 0., v)
            wrist = 'hand'+q
            # The hands come forward to counterbalance the hips.
            self.attach('clav'+q, 'chest', self.m[ID['chest'], :, :3])
            shoulder = 'arm'+q
            fore = 'fore'+q
            a = transform(self.m, 'clav'+q, j[shoulder])
            d1, d2 = j[fore]-j[shoulder], j[wrist]-j[fore]
            l1, l2 = np.linalg.norm(d1), np.linalg.norm(d2)
            move = smooth(t)
            goal = mix(start(wrist), finish(wrist), move)+lean*self.scale*np.array([s*.048, .008, .245])
            direction = goal-a
            direction /= np.linalg.norm(direction)
            d = min((l1+l2)*.995, np.linalg.norm(goal-a))
            c = (d*d+l1*l1-l2*l2)/(d*2)
            pole = np.array([s*.42, -.23, -1.])
            pole -= direction*np.dot(direction, pole)
            pole /= np.linalg.norm(pole)
            elbow = a+c*direction+pole*math.sqrt(max(0., l1*l1-c*c))
            self.place(shoulder, a, align(d1, elbow-a))
            fwd = direction*d+a-elbow
            self.place(fore, elbow, rot(fwd, s*.62*move)@align(d2, fwd))
            self.place(wrist, elbow+fwd, rot(X, -.33*lean)@rotation(wrist, move))
        self.m[:, 2, 3] -= .36*(1.-t)
        # Exact end poses eliminate a small arm twitch at the handoff.
        edge = smooth((.11-t)/.11)*self.stand[:len(BONES)]+smooth((t-.89)/.11)*self.sit[:len(BONES)]
        return self.m*min(1., smooth(t/.11), smooth((1-t)/.11))+edge

    def step_bind(self):
        # The ankle is behind the centre of the shoe. For pitched swing
        # phases also retain the exact floor height at the lowest vertex.
        sole = self.sole_vertices[:, 2]
        centre = .5*(sole.min()+sole.max())-self.j['footL'][2]
        half = .5*np.ptp(sole)
        return np.stack([self.j[k+q] for q in 'LR' for k in ('leg', 'shin', 'foot', 'toe')]
                        + [np.array([self.support_height(0., 0.), centre, half])])

    def binder(self):
        return np.stack([self.j[k+q] for q in 'LR' for k in ('arm', 'fore', 'hand')]+[self.hands, self.j['head']])


def grounded(pose, rig):
    v = rig.sole_vertices
    def y(bone):
        a = pose[ID[bone], 1]
        return v[:, :3]@a[:3]+a[3]
    return mix(y('footL'), y('toeL'), v[:, 3]).min()


def measure(poses, rig):
    # Check the pose that GPU interpolation produces, not just the keyframes.
    frame = lambda x: mix(poses[int(x*RUN)], poses[int(x*RUN)+1], x*RUN % 1.)
    def point(b, t):
        return transform(frame(t), b, rig.j[b])
    ankle = rig.j['footL']
    ball = ankle+[0., -rig.ankle, rig.ball]
    stance = [transform(frame(t), 'footL', ball)+Z*t*rig.stride for t in np.linspace(.09, OFF-.005, 26)]
    stroke = np.ptp(stance, axis=0)[[0, 2]].max()
    # Both feet are off the ground in the two flight windows. The paired
    # right shoe runs the same curve exactly half a cycle later.
    clearance = min(grounded(frame(t), rig) for t in (.435, .935))
    contact = max(abs(grounded(poses[k], rig)) for k in range(int(OFF*RUN)+1))
    length = max(abs(np.linalg.norm(point('shinL', t)-point('footL', t))-rig.calf)
                 for t in np.linspace(0., .999, RUN*4))
    return np.array([stroke, clearance, length, contact])*1000.


def measure_football(poses, rig):
    s = rig.scale
    v = rig.sole_vertices[:, :3]*[-1., 1., 1.]
    worst = length = 0.
    for i, pose in enumerate(poses):
        if i in (14, 31, 35):
            reach = (.347+(.101 if i == 31 else 0.))*s
            ball = np.array([-.151*s, .107-.006, reach+.107])
            b = pose[ID['footR']]
            toe = v@b[:, :3].T+b[:, 3]
            worst = max(worst, abs(np.linalg.norm(toe-ball, axis=1).min()-.107))
        for _, q in SIDES:
            ankle = transform(pose, 'foot'+q, rig.j['foot'+q])
            knee = transform(pose, 'shin'+q, rig.j['shin'+q])
            length = max(length, abs(np.linalg.norm(ankle-knee)-rig.calf))
    return np.array([worst, length])*1000.


def measure_bicycle(poses, rig):
    separation = length = 0.
    for sign, q in SIDES:
        shin, foot = 'shin'+q, 'foot'+q
        sole = rig.j[foot]+[0., -rig.ankle-.012*rig.scale, rig.ball*.802]
        for i in range(CYCLE*3):
            t = i/3
            pose = mix(poses[int(t)], poses[int(t)+1], t%1.)
            target = rig.bike_foot(sign, t/CYCLE*math.tau+(PI if sign<0 else 0.))
            pedal = target[0]+target[1]@(sole-rig.j[foot])
            contact = transform(pose, foot, sole)
            separation = max(separation, np.linalg.norm(contact-pedal))
            ankle = transform(pose, foot, rig.j[foot])
            knee = transform(pose, shin, rig.j[shin])
            length = max(length, abs(np.linalg.norm(ankle-knee)-rig.calf))
        ankle = transform(poses[-1], foot, rig.j[foot])
        knee = transform(poses[-1], shin, rig.j[shin])
        length = max(length, abs(np.linalg.norm(ankle-knee)-rig.calf))
    return np.array([separation, length, abs(grounded(poses[-1], rig))])*1000.


def bake(source, destination):
    with open(source, 'rb') as f:
        signature, bones, walk, stand, sit, count, seasons = struct.unpack('<4s6I', f.read(28))
        if signature != b'PED4' or bones!=25:
            raise ValueError('Expected PED4 and 25 bones')
        steps, heights = np.fromfile(f, '<f4', 2*count).reshape(2, count)
        raw = f.read(count*seasons*(walk+stand+sit+4)*bones*48)
        soles = read_soles(f, seasons*count)
    frames = np.frombuffer(raw, '<f4').reshape(seasons, count, -1, bones, 3, 4)
    strides, binders, clips, quality, done = [], [], [], [], {}
    sizes, bike_quality, play_quality = [], [], []
    step_binds, step_levels, walking, walk_quality, ground = [], [], [], [], []
    for season in range(seasons):
        for i in range(count):
            poses = frames[season, i]
            shoe = soles[season*count+i]
            key = i, poses.tobytes(), shoe.tobytes()
            if key not in done:
                rig = Skeleton(poses.astype(float), steps[i], i, walk, stand, shoe)
                jog = [rig.jog(t/RUN) for t in range(RUN)]
                jog.append(jog[0])
                down = [rig.lower(t/LOWER) for t in range(LOWER+1)]
                ride = [rig.ride(t/CYCLE) for t in range(CYCLE)]
                ride.extend([ride[0], rig.ride(0., True)])
                kicks = [rig.play(t) for t in range(PLAY+1)]
                gait = Walk(rig, i, steps[i])
                stroll = [gait.frame(t/walk) for t in range(walk)]
                stroll = np.stack(stroll+stroll[:1])
                walk_quality.append(gait.measure(stroll))
                done[key] = rig, np.stack(jog+down+ride+kicks), stroll, gait.ground_table()
                play_quality.append(measure_football(kicks, rig))
                bike_quality.append(measure_bicycle(ride, rig))
                quality.append(measure(jog, rig))
            rig, clip, stroll, table = done[key]
            walking.append(stroll)
            ground.append(table)
            if not season:
                strides.append(rig.stride)
            binders.append(rig.binder())
            step_binds.append(rig.step_bind())
            step_levels.append([rig.support_height(a, 0.) for a in np.linspace(-.72, .72, 25)])
            sizes.append(rig.scale)
            clips.append(clip)
    quality = np.array(quality)
    walk_quality = np.array(walk_quality)
    bike_quality = np.array(bike_quality)
    play_quality = np.array(play_quality)
    print(f'{seasons} seasons, {count} residents, {len(done)} unique fits')
    print('Walking: worst contact %.3f mm, slip %.3f mm, shin length error %.3f mm, head travel %.2f mm, second difference %.2f mm' %
          tuple(walk_quality.max(axis=0)))
    if not np.isfinite(walking).all() or walk_quality[:, :3].max() > .5 or walk_quality[:, 4].max() > 3.:
        raise ValueError('Check walking gait')
    print('Running strides (m)', np.round(strides, 3))
    print('Worst support slip %.2f mm, airborne clearance %.2f mm, interpolation length error %.2f mm' %
          (quality[:, 0].max(), quality[:, 1].min(), quality[:, 2].max()))
    if (not np.isfinite(clips).all() or quality[:, 0].max()>3 or
            quality[:, 1].min()<10 or quality[:, 2].max()>5 or quality[:, 3].max()>1.):
        raise ValueError('Check running gait')
    print('Worst shoe-to-pedal gap %.2f mm, interpolation length error %.2f mm' %
          (bike_quality[:, 0].max(), bike_quality[:, 1].max()))
    print('Worst sole contact error, running %.2f mm, stopped bicycle %.2f mm' %
          (quality[:, 3].max(), bike_quality[:, 2].max()))
    if bike_quality.max() > 5.:
        raise ValueError('Check bicycle geometry')
    print('Worst football contact gap %.2f mm, leg length error %.2f mm' %
          (play_quality[:, 0].max(), play_quality[:, 1].max()))
    if play_quality.max() > 5.:
        raise ValueError('Check strike and reception')
    temp = destination.with_suffix('.tmp')
    with temp.open('wb') as f:
        f.write(struct.pack('<4s7I', b'MOT3', count, seasons, len(BONES), RUN, LOWER, CYCLE, PLAY))
        f.write(hashlib.sha256(raw).digest())
        f.write(np.asarray(strides, '<f4').tobytes())
        f.write(np.asarray(binders, '<f4').tobytes())
        f.write(np.asarray(sizes, '<f4').tobytes())
        f.write(np.asarray(clips, '<f4').tobytes())
        f.write(b'STP1')
        f.write(np.asarray(step_binds, '<f4').tobytes())
        f.write(np.asarray(step_levels, '<f4').tobytes())
        f.write(b'WLK2')
        f.write(np.asarray(walking, '<f4').tobytes())
        f.write(np.asarray(ground, '<f4').tobytes())
    temp.replace(destination)
    print(destination, destination.stat().st_size, 'bytes')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=BASE/'pedestrians.bin')
    parser.add_argument('--output', type=Path, default=BASE/'resident_motion.bin')
    args = parser.parse_args()
    bake(args.source, args.output)

