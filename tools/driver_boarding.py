"""Bake the reversible step over the sill and reach for each car's door.

The attachment points come from the hinged left door and the player's
steering column. Poses are in the body frame (-Z forward, -X on the left).
Run after motorists.py or changes to the doors or occupants.
"""
import argparse
import math
import struct
import zlib

import numpy as np
from scipy.interpolate import PchipInterpolator

from motorists import DATA, Crowd, Occupant, IDENTITY, place, hinge, unit
from motion import ID, SIDES, X, Y, Z, transform, rot, align, rotate_between
from driver_doors import Door, Body, Variant, ORIGINAL, SHAPES
from car_interior import WHEEL, WHEEL_TILT

# Wrist position in the physical gloves used once the driver is seated.
GLOVE = np.array(struct.unpack_from('<3f',(DATA/'car_hands.bin').read_bytes(),4))

GROUPS = (*ORIGINAL, *SHAPES)
ROOMS = np.linspace(.67, 1., 4)
TIMES = np.linspace(.0, 1., 101)
FACING = np.diag([-1., 1., -1.])
PI = math.pi


def ease(t, a, b):
    x = min(1., max(.0, (t-a)/(b-a)))
    return x*x*(3.-2.*x)


def mix(a, b, weight):
    return a+(b-a)*weight


def curve(points):
    values = np.asarray(points, float)
    return PchipInterpolator(values[:, 0], values[:, 1:])


# Transfer weight to the outside heel, bring the right foot in first,
# then turn the pelvis on the seat before pulling in the trailing shoe.
# Each knot specifies time, hips x/y/z, pelvis yaw, chest yaw, forward
# bend, side bend, gaze yaw and downwards gaze pitch in radians.
TORSO = curve([
    [.00,-1.272,.955,.424,2.14,2.04,.15,.04,1.98,.40],
    [.08,-1.258,.904,.422,2.12,2.00,.31,.05,1.97,.45],
    [.16,-1.341,.922,.469,2.27,2.22,.25,.02,2.20,.36],
    [.225,-1.406,.924,.499,2.64,2.53,.28,.05,2.43,.30],
    [.286,-1.372,.857,.349,2.94,2.81,.39,.09,2.52,.38],
    [.33,-1.242,.795,.195,3.10,2.92,.52,.17,2.49,.43],
    [.37,-1.092,.739,.095,3.22,2.99,.64,.31,2.62,.49],
    [.411,-.893,.664,.033,3.33,3.04,.71,.45,2.85,.54],
    [.456,-.643,.573,.034,3.41,3.16,.52,.37,3.09,.39],
    [.50,-.467,.541,.041,3.30,3.22,.32,.16,3.18,.21],
    [.555,-.390,.537,.038,3.19,3.17,.10,.045,3.16,.08],
    [.615,-.378,.538,.037,PI,PI,.0,.0,PI,.0],
    [.62,-.378,.538,.037,PI,PI,.0,.0,PI,.0]])

# Shoe placements are ankle centres. Flat sections keep the sole planted.
SHOES = {
    'L':curve([
        [.0,-1.407,.095,.252,2.39,.0],[.093,-1.407,.095,.252,2.39,.0],
        [.16,-1.477,.173,.322,2.76,.18],[.227,-1.56,.095,.365,3.12,.0],
        [.351,-1.56,.095,.365,3.12,.0],[.392,-1.425,.175,.273,3.21,.34],
        [.443,-1.17,.419,.042,3.28,.14],[.485,-.934,.518,-.121,3.34,-.16],
        [.532,-.651,.445,-.371,3.29,-.21],[.60,-.495,.321,-.563,PI+.065,-.32],
        [.62,-.495,.321,-.563,PI+.065,-.32]]),
    'R':curve([
        [.0,-1.156,.095,.535,2.16,.0],[.213,-1.156,.095,.535,2.16,.0],
        [.245,-1.146,.167,.424,2.31,.25],[.286,-1.086,.366,.170,2.62,.17],
        [.332,-.849,.512,-.158,2.91,-.12],[.377,-.569,.447,-.373,3.05,-.28],
        [.44,-.296,.33,-.573,3.07,-.41],[.49,-.261,.321,-.60,PI-.065,-.45],
        [.62,-.261,.321,-.60,PI-.065,-.45]])}

# The free hand draws past the right hip and braces against the wheel.
RIGHT = curve([
    [.00,-1.036,.864,.593],[.115,-1.082,.827,.656],[.21,-1.164,.832,.491],
    [.252,-1.177,.826,.278],[.28,-1.093,.866,.049],[.306,-.992,.912,-.183],
    [.337,-.834,.987,-.365],[.383,-.548,1.06,-.495],[.446,-.321,.991,-.462],
    [.51,-.202,.967,-.416],[.62,-.202,.967,-.416]])


class Boarding:
    def __init__(self, person, group, room):
        self.person = person
        self.j = person.s
        self.seat = person.reference
        self.room = room
        self.group = group
        car = Body(group) if group in ORIGINAL else Variant(group)
        self.door = Door(group,car)
        self.wide = car.width-.887
        self.high = self.door.lift
        self.long = .15 if group==37 else .0
        # A long or partly opened door leaves less room by the pillar.
        # Step round its trailing edge before turning into the aperture.
        self.tight = (1.-room)/.33
        self.back = .161+.213*self.tight+.70*self.long
        self.origin = np.array([-.378,self.high,-.023])
        self.finish = self.origin+FACING@transform(self.seat,'hips',self.j['hips'])
        self.metrics = {}

    def limb(self, frame, names, base, tip, bias, yaw):
        # Solve in the turning torso frame so the twist of the sleeve
        # follows the shoulder even while the elbow reaches sideways.
        basis = rot(Y,yaw)
        link, reach = hinge(frame,*names,self.j,basis.T@base,basis.T@tip,bias)
        for part in names[:2]:
            frame[ID[part]] = basis@frame[ID[part]]
        return basis@link, reach

    def hand(self, frame, side, suffix, t, chest_yaw, swing):
        s = self.j
        arm, fore, hand = 'arm'+suffix, 'fore'+suffix, 'hand'+suffix
        clav = 'clav'+suffix
        # Same hub, rim tilt and rest angles as car_hands.gd.
        angle = .144*side-.026
        rim = rot(X,WHEEL_TILT)@rot(Z,-angle)@FACING
        wheel = WHEEL+self.high*Y+rim@(side*.172*X)
        palm = self.person.knuckle*np.array([-side,1.,1.])
        if side>0:
            # Release the outer pull and follow the trailing edge around
            # to the inside handle as the door swings past the shoulder.
            edge = self.door.hinge+swing@(self.door.handle-self.door.hinge)
            rail = self.door.hinge+swing@(self.door.grab-self.door.hinge)+.012*Y
            aim = edge+swing@np.array([-.011,.012,.0])
            aim += np.array([-.106,.087,.085])*(1.-ease(t,.0,.083))
            end = ease(t,.225,.418)
            outside = self.door.handle.copy()
            outside[1] += .108
            outside[2] = -self.door.rear+.16
            outside[0] += .304*ease(t,.289,.353)
            corner = self.door.hinge+swing@(outside-self.door.hinge)
            aim = mix(aim,corner,ease(t,.191,.302))
            aim = mix(aim,rail,ease(t,.332,.43))
            # Match the wrist direction to the glove pulling the door
            # closed. Keep the left hand on the rail through handover.
            up,axis = unit((swing@X)*.74+Y*.67), swing@Z
            grip = np.column_stack((-np.cross(axis,up),axis,up))
            base = swing@FACING@rot(X,-.92)
            catch = align(base@(palm-s[hand]),-grip@GLOVE)@base
            basis = rotate_between(swing@FACING@rot(Z,-.42),catch,end)
            # After .62 the player uses the cabin's gloves. A former
            # driver keeps their own sleeves, reaching for this same
            # rail as they push the door open to hand over the car.
            wheel_time = ease(t,.795,.98)
            aim += np.array([.007,.077,.055])*4.*wheel_time
        else:
            reach_over = ease(t,.22,.313)*(1.-ease(t,.372,.444))
            aim = RIGHT(min(t,.62))+np.array([.077,.104,-.046])*reach_over
            aim[1] += self.high*ease(t,.23,.49)
            aim[2] += self.back*ease(t,.135,.26)*(1.-ease(t,.268,.407))
            basis = rot(Y,chest_yaw)@rot(X,ease(t,.18,.42)*-1.12)
            wheel_time = ease(t,.451,.535)
        aim = mix(aim,wheel,wheel_time)
        # Fingers curl over the rim. A seated driver's physical gloves
        # replace these hands on the same frame as the seat belt appears.
        basis = rotate_between(basis,rim@rot(X,-1.55),wheel_time)
        # Bring both wrists onto the shared first-person rig before the
        # exterior occupant gives way at .62. Their palm and wrist spans
        # differ, so shorten only the axis from the wrist to the grip.
        settle = ease(t,.47,.603)
        if settle>.0:
            flat = rot(X,WHEEL_TILT)@rot(Z,-angle)@np.diag([-side,1.,1.])
            steering = flat@rot(Y,-.353)@GLOVE
            target = mix(grip@GLOVE,steering,wheel_time) if side>0 else steering
            source = s[hand]-palm
            fit = align(basis@source,target)@basis
            fit += np.outer(target-fit@source,source)/(source@source)
            basis = mix(basis,fit,settle)
        wrist = aim-basis@(palm-s[hand])
        start = transform(frame,clav,s[arm])
        axis = unit(wrist-start)
        reach = np.linalg.norm(s[arm]-s[fore])+np.linalg.norm(s[fore]-s[hand])
        limit = .068+.098*ease(t,.455,.543) if side>0 else .068
        protract = min(limit,max(.0,np.linalg.norm(wrist-start)-reach+.011))
        if protract>.0:
            root = transform(frame,clav,s[clav])
            start += protract*axis
            original = s[arm]-s[clav]
            direction = frame[ID[clav],:,:3]@original
            turn = align(direction,start-root)@frame[ID[clav],:,:3]
            turn += np.outer(start-root-turn@original,original)/(original@original)
            place(frame,clav,s[clav],root,turn)
        excess = max(.0,np.linalg.norm(wrist-start)-reach*.998)
        wrist -= axis*excess
        # Bring the forearm outside the knee as the foot clears the sill.
        bias = np.array([side*.47,-1.,-.53])
        if side<0:
            bias += reach_over*np.array([-1.07,.69,.08])
        else:
            bias += ease(t,.393,.46)*(1.-ease(t,.543,.594))*np.array([.8,.89,.794])
        elbow, _ = self.limb(frame,(arm,fore,hand),start,wrist,bias,chest_yaw)
        # Transport the cuff down the upper arm. Aligning straight to
        # the bind pose flips a rolled sleeve when the wrist comes up.
        upper = frame[ID[arm],:,:3]
        sleeve = align(upper@(s[hand]-s[fore]),wrist-elbow)@upper
        place(frame,fore,s[fore],elbow,sleeve)
        place(frame,hand,s[hand],wrist,basis)
        self.metrics['hand'+suffix] = excess
        self.metrics['protract'+suffix] = protract
        self.metrics['elbow'+suffix] = elbow
        self.metrics['wrist'+suffix] = wrist

    def pose(self,t):
        elapsed = t
        t = min(t,.62)
        s, j = self.seat, self.j
        frame = np.zeros_like(s[:21])
        x,y,z,yaw,twist,lean,roll,look,dip = TORSO(t)
        x -= self.wide*(1.-ease(t,.33,.51))
        y += self.high*ease(t,.17,.46)
        y -= .027*self.tight*ease(t,.162,.204)*(1.-ease(t,.221,.302))
        z += self.long*(1.-ease(t,.21,.37))
        z += self.back*ease(t,.2,.274)*(1.-ease(t,.293,.443))
        x += (.142*self.tight+.27*self.long)*ease(t,.23,.326)*(1.-ease(t,.352,.439))
        hips = mix(np.array([x,y,z]),self.finish,ease(t,.543,.615))
        settling = ease(t,.409,.61)
        pelvis = rot(Y,yaw)@mix(IDENTITY,s[ID['hips'],:,:3],settling)
        place(frame,'hips',j['hips'],hips,pelvis)
        chest = rot(Y,twist)@rot(Z,roll)@rot(X,lean)@mix(IDENTITY,s[ID['chest'],:,:3],settling)
        for part in ['waist','chest','clavL','clavR']:
            place(frame,part,j['hips'],hips,chest)
        neck = transform(frame,'chest',j['neck'])
        gaze = rot(Y,look)@rot(X,dip)@rot(Z,.39*roll)
        place(frame,'neck',j['neck'],neck,mix(gaze,FACING@s[ID['neck'],:,:3],settling))
        head = transform(frame,'neck',j['head'])
        place(frame,'head',j['head'],head,gaze)
        swing = rot(Y,-self.room*self.door.angle*ease(t,.08,.42)*(1.-ease(elapsed,.64,.94)))
        for side,suffix in SIDES:
            leg, shin, foot, toe = ('leg'+suffix,'shin'+suffix,'foot'+suffix,'toe'+suffix)
            anchor = transform(frame,'hips',j[leg])
            px,py,pz,angle,pitch = SHOES[suffix](t)
            lift = ease(t,.35,.47) if side>0 else ease(t,.21,.32)
            px -= self.wide*(1.-lift)
            py += self.high*lift
            pz += self.long*(1.-lift)
            if side>0:
                pz += self.back*ease(t,.09,.22)*(1.-ease(t,.354,.466))
                px += (.022+.247*self.tight)*ease(t,.09,.22)*(1.-ease(t,.427,.496))
                px += .165*self.tight*ease(t,.352,.418)*(1.-ease(t,.429,.484))
            else:
                pz += (.075+.45*self.long+.093*self.tight)*(1.-ease(t,.25,.344))
                px += .052*self.tight*ease(t,.213,.268)*(1.-ease(t,.296,.36))
            tip = np.array([px,py,pz])
            knee,reach = self.limb(frame,(leg,shin,foot),anchor,tip,np.array([side*.136,lift,1.-.58*lift]),yaw)
            bend = mix(rot(Y,angle)@rot(X,pitch),FACING@s[ID[foot],:,:3],settling)
            for part in (foot,toe):
                place(frame,part,j[foot],tip,bend)
            self.metrics[leg] = reach
            self.metrics['knee'+suffix] = knee
            self.hand(frame,side,suffix,elapsed,twist,swing)
        self.metrics['head'] = head
        return frame


def compile_boarding():
    crowd = Crowd.load(DATA/'pedestrians.bin')
    drivers = [Occupant(crowd,0,k) for k in range(len(crowd.figures))]
    # Each resident's knuckles in bind pose allow the runtime to keep
    # their grip on the same handle when scaling from the player's rig.
    palms = crowd.poses[:, :, -1, 0, 1, :3].astype('<f4')
    result = struct.pack('<4s5I',b'BRD2',len(GROUPS),len(drivers),len(ROOMS),len(TIMES),palms.shape[1])
    result += palms.tobytes()
    for group in GROUPS:
        blocks = []
        reach, miss, rail_miss = .0, .0, .0
        for person in drivers:
            for room in ROOMS:
                sequence = Boarding(person,group,room)
                for t in TIMES:
                    frame = sequence.pose(t)
                    blocks.append(frame)
                    for _,end in SIDES:
                        reach = max(reach,sequence.metrics['leg'+end])
                    if .08<=t<=.22:
                        miss = max(miss,sequence.metrics['handL'])
                    if t>=.43:
                        rail_miss = max(rail_miss,sequence.metrics['handL'])
                # Avoid a discontinuity when the standard driver takes
                # over the pose and the visible gloves grasp the door.
                eye = transform(frame,'head',person.eye)
                assert np.linalg.norm(eye-sequence.origin-[.0,1.231,.0])<.0001
        data = np.asarray(blocks,dtype='<f4')
        assert np.isfinite(data).all()
        assert reach<1.001 and miss<.024 and rail_miss<.02, (group,reach,miss,rail_miss)
        packed = zlib.compress(data.tobytes(),6)
        result += struct.pack('<II',group,len(packed))+packed
        print(group, 'leg reach %.4f, handle error %.1f mm, rail error %.1f mm'%
              (reach,miss*1000,rail_miss*1000),flush=True)
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check',action='store_true',help='verify the installed table')
    args = parser.parse_args()
    file = DATA/'driver_boarding.bin'
    encoded = compile_boarding()
    if args.check:
        assert file.read_bytes()==encoded
    else:
        file.with_suffix('.tmp').write_bytes(encoded)
        file.with_suffix('.tmp').replace(file)
    print(file.name,len(encoded))
