"""Fit the residents in PED4 to car and bus interiors.

Work in the seat frame, looking along local +Z, with the eye of the
playable driver at (0,1.231,0). Bake 17 samples of the steering rack and
let the existing pedestrian shader interpolate between adjacent poses.
Run after folk_cast.py. No external skeletons or actors are required.
"""
import argparse
import hashlib
from pathlib import Path
import math
import struct
import zlib

import numpy as np
from scipy.ndimage import gaussian_filter1d, maximum_filter1d
from folk_cast import Crowd, details
from motion import ID, SIDES, X, Y, Z, joints, transform, rot, align

DATA = Path(__file__).resolve().parents[1]/'data'
RIM = np.array([0., .941, .395])
ATTITUDE = math.atan(.304)
UP = rot(X, ATTITUDE) @ Y
SHAFT = rot(X, ATTITUDE) @ Z
SAMPLES = 16
STRAP_ROWS = 28
PASSENGERS = {4, 6, 8, 9, 10, 11, 16, 17, 18, 21, 22, 23, 24, 25, 26, 27}
IDENTITY = np.eye(3)


def unit(v):
    return v / max(np.linalg.norm(v), 1.e-7)


def place(frame, bone, anchor, point, turn):
    frame[ID[bone]] = np.column_stack((turn, point-turn@anchor))


def hinge(frame, a, b, c, skeleton, root, tip, bias):
    """Two rigid links, with the elbow / knee in its natural half space."""
    j, m, k = skeleton[a], skeleton[b], skeleton[c]
    axis = unit(tip-root)
    length = max(np.linalg.norm(tip-root), .027)
    lengths = np.linalg.norm(m-j), np.linalg.norm(k-m)
    along = np.clip((lengths[0]**2-lengths[1]**2+length**2)/(2.*length), .0, lengths[0])
    offset = math.sqrt(max(.0, lengths[0]**2-along**2))
    link = root + axis*along + unit(bias - axis*(bias@axis))*offset
    for name, anchor, source, start, target in [(a, j, m-j, root, link-root), (b, m, k-m, link, tip-link)]:
        bend = align(source, target)
        # A few millimetres of stretch may be needed at full lock. Scale
        # along the bone alone, so the sleeve retains its real diameter.
        u = unit(source)
        bend = bend@(IDENTITY+np.outer(u, u)*(np.linalg.norm(target)/np.linalg.norm(source)-1.))
        place(frame, name, anchor, start, bend)
    return link, length/sum(lengths)


class Occupant:
    def __init__(self, crowd, kind, season):
        self.body = crowd.figures[season][kind][0][0]
        self.kind = kind
        self.layer = season
        self.player = kind == 0
        self.passenger = kind in PASSENGERS
        self.poses = poses = crowd.poses[season, kind].astype(float)
        self.s = j = joints(poses, 82)
        self.reference = poses[82].copy()
        self.eye = details.eyes(self.body)[0]
        self.height = crowd.height[kind]
        self.knuckle = poses[-1, 0, 1, :3]
        self.reach = .0
        self.error = .0
        self.seat()

    def seat(self):
        j, pose = self.s, self.reference
        # Preserve the residents' heights. Adjust the reach of the seat
        # for shorter drivers but keep the lap on its cushion.
        if self.passenger:
            return
        shoulder = j['armL']
        hip = transform(pose, 'hips', j['hips'])
        desired = np.array([.188 if self.player else shoulder[0],
                            1.045 if self.player else 1.004+(self.height-1.715)*.259,
                            -.097 if self.player else -.071+np.clip((1.785-self.height)*.361, -.025, .09)])
        scale = np.diag([desired[0]/shoulder[0], (desired[1]-hip[1])/(shoulder[1]-j['hips'][1]), 1.])
        scale[2,1] = (desired[2]-hip[2]-(shoulder[2]-j['hips'][2]))/(shoulder[1]-j['hips'][1])
        for name in ['waist', 'chest', 'clavL', 'clavR']:
            place(pose, name, j['hips'], hip, scale)
        eye = np.array([0., 1.231, .0]) if self.player else desired + np.array(
            [-desired[0], .191+(self.height-1.715)*.115, .101])
        head = eye+j['head']-self.eye
        neck = transform(pose, 'chest', j['neck'])
        adjust = align(j['head']-j['neck'], head-neck)
        v = j['head']-j['neck']
        adjust = adjust@(IDENTITY+np.outer(unit(v),unit(v))*(np.linalg.norm(head-neck)/np.linalg.norm(v)-1.))
        place(pose, 'neck', j['neck'], neck, adjust)
        place(pose, 'head', j['head'], head, IDENTITY)
        # Extend the lower leg towards the pedals with the heel on the
        # floor. The front edge of the seat supports the thigh.
        for side, suffix in SIDES:
            root = transform(pose, 'hips', j['leg'+suffix])
            ankle = np.array([side*.117, .321, .54+(.037 if side<0 else .0)])
            bend = rot(X, -.32 if side>0. else -.45)@rot(Y, .065*side)
            hinge(pose, 'leg'+suffix, 'shin'+suffix, 'foot'+suffix,
                  j, root, ankle, np.array([side*.136, 1., .42]))
            for name in ['foot'+suffix, 'toe'+suffix]:
                place(pose, name, j['foot'+suffix], ankle, bend)

    def steering(self, phase):
        frame = self.reference.copy()
        for side, end in SIDES:
            arm, fore, hand = 'arm'+end, 'fore'+end, 'hand'+end
            p = transform(frame, 'clav'+end, self.s[arm])
            if self.player:
                # The physical steering arms, watch and gloves of the
                # playable cabin are shared with the view from the street.
                # Tuck their PED4 counterparts inside the shoulder seam.
                for part in (arm,fore,hand):
                    place(frame, part, self.s[arm], p-np.array([.053*side,.025,.0]), IDENTITY*.009)
                continue
            angle = (.193 if side>0 else math.pi-.193)-1.35*phase*.46
            radial = math.cos(angle)*X+math.sin(angle)*UP
            grip = RIM+.167*radial
            basis = np.column_stack((side*radial, -SHAFT, np.cross(side*radial,-SHAFT)))
            palm = self.knuckle*np.array([-side,1.,1.])
            touch = grip + (.023*np.clip(palm[1]/.78,.68,1.18))*radial+.0021*SHAFT
            wrist = touch-basis@(palm-self.s[hand])
            _, distance = hinge(frame, arm, fore, hand, self.s, p, wrist, np.array([side*.351,-1.,-.387]))
            self.reach = max(self.reach, distance)
            place(frame, hand, palm, touch, basis)
            self.error = max(self.error, np.linalg.norm(transform(frame,hand,palm)-touch))
        return frame

    def listening(self, phase):
        # Passengers settle back, shift one wrist on the lap or turn their
        # open hand towards a neighbour in the course of a conversation.
        frame = self.reference.copy()
        which = 'R' if self.kind%2 else 'L'
        shoulder = transform(frame,'arm'+which,self.s['arm'+which])
        palm = transform(frame,'hand'+which,self.s['hand'+which])
        ease = .5+.5*phase
        lift = (.052 if self.kind in (4,8,9,10,21) else .111)*ease*ease
        palm += np.array([.039*phase,lift,.033*ease])
        tip = self.s['hand'+which]
        hinge(frame,'arm'+which,'fore'+which,'hand'+which,self.s,
              shoulder,palm,np.array([-.57 if which=='R' else .57,-1.,-.352]))
        hand = frame[ID['hand'+which],:,:3].copy()
        place(frame, 'hand'+which, tip, palm, rot(X,-lift*4.9)@hand)
        return frame

    def frames(self):
        action = self.listening if self.passenger else self.steering
        frames = [action(t) for t in np.linspace(-1.,1.,SAMPLES+1)]
        return np.array(frames + [frames[-1],frames[-1],self.poses[-1]],'<f4')

    def strap(self, frame):
        """Conform the restraint to this shirt or coat, clear of the arms."""
        body = self.body
        vertices = details.pose_vertices(body, frame)
        keep = (body.joint[:,0]<=5)|(body.joint[:,0]==13)|(body.joint[:,0]==9)|(body.joint[:,0]==17)
        skin = vertices[keep]
        edge = transform(frame, 'clavL', self.s['armL'])
        side = -1. if self.passenger else 1.
        t = np.linspace(.0,1.,STRAP_ROWS-3)
        x = side*(.182-t*.349)
        y = edge[1]+.044-t*(edge[1]-.541)
        q = np.column_stack((x, y))
        def front(xy):
            near = skin[np.sum((skin[:,:2]-xy)**2,axis=1)<.038**2,2]
            if not len(near):
                return -.019
            return min(.174,float(near.max()))+.008
        z = np.array([front(point) for point in q])
        z = np.maximum(gaussian_filter1d(maximum_filter1d(z, 3),1.25), z)
        z[0] = min(z[0],edge[2]+.057)
        strip = np.column_stack((q,z))
        return np.vstack(([x[0]+side*.071,y[0]+.018,-.226],
                          [x[0]+side*.015,y[0]+.014,edge[2]-.044],
                          strip,[x[-1]-.03*side,.522,.065])).astype('<f4')


def compile_cabin(crowd):
    rows, belts = [], []
    counts = [0,0]
    reach = .0
    worst = .0
    for season in range(len(crowd.figures)):
        for kind in range(len(crowd.height)):
            person = Occupant(crowd,kind,season)
            frames = person.frames()
            assert np.isfinite(frames).all()
            centre = frames[SAMPLES//2]
            eye = transform(centre,'head',person.eye)
            if person.player:
                assert np.linalg.norm(eye-[0.,1.231,.0]) < .00015
            if not person.passenger:
                assert 1.073<eye[1]<1.263
            rows.append(frames)
            belts.append(person.strap(centre))
            counts[int(person.passenger)] += 1
            reach = max(reach,person.reach)
            worst = max(worst,person.error)
    print("Fits (driver / passenger)",counts,"bones",crowd.poses.shape[3],"max reach",round(reach,4),
          "grip error",round(worst*1000.,5),"mm")
    assert reach<1.064 and worst<.0001
    actions = np.stack(rows).astype('<f4')
    belt = np.stack(belts).astype('<f4')
    signature = np.array([i in PASSENGERS for i in range(len(crowd.height))],np.uint8).tobytes()
    data = actions.tobytes()+belt.tobytes()
    return struct.pack('<4s6I',b'DRV1',len(crowd.height),len(crowd.figures),crowd.poses.shape[3],
                       SAMPLES, STRAP_ROWS, len(data))+signature+zlib.compress(data,9)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check',action='store_true',help='compare the poses and straps with the installed data')
    options = parser.parse_args()
    file = DATA/'motorists.bin'
    crowd = Crowd.load(DATA/'pedestrians.bin')
    encoded = compile_cabin(crowd)
    if options.check:
        assert file.read_bytes()==encoded
    else:
        file.write_bytes(encoded)
    print(file.name,len(encoded),hashlib.sha256(encoded).hexdigest())


if __name__ == '__main__':
    main()
