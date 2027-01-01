"""Walking cycles fitted to the actual shoes, joints and gait length of PED4.

The centre and period are shared by the footprints, gait phase, shoulders and
the two planted shoes. The flat footprint moves backwards at walking speed
even while an ankle rolls around the heel or the ball of the foot.
"""
from functools import lru_cache
from pathlib import Path
import math
import numpy as np
from scipy.interpolate import CubicHermiteSpline, PchipInterpolator, CubicSpline

from folk_gait import X, Y, Z, CENTRE, rot, smooth, align
from folk_source import ID


TAU = math.tau
OFF = 29/48
OLDER = (4, 9, 10, 14, 21)
ATHLETIC = (1, 5, 11, 15, 17)


# Names of CMU Graphics Lab cycles reduced by walk_samples.py. The phase
# clock, shoe geometry and step length belong to the simulation.
TAKE = ('07_01','08_01','02_01','08_04','35_01','07_01','08_04',
        '07_04','02_01','82_11','35_01','08_01','08_04','07_01',
        '07_04','07_01','02_01','08_01','08_04','35_01','07_04',
        '82_11','07_01','08_01','07_01','08_04','02_01','07_01')


@lru_cache(maxsize=1)
def trials():
    with np.load(Path(__file__).with_name('stride_library.npz'),allow_pickle=False) as data:
        return {name:values.astype(float) for name,values in data.items()}


def sample_cycle(index, slow, brisk):
    data = trials()
    name = TAKE[index]
    neutral = data['35_01'] if slow else data['08_01'] if brisk else data['07_01']
    mix = .176+.126*math.sin(1.7*index)
    values = data[name]*(1.-mix)+neutral*mix
    # The shoulders are asymmetric. Keep this, but regularise large marker
    # offsets on just one elbow and uneven heights of the two foot markers.
    sides = values[:,10:].reshape(48,2,9)
    mirror = np.roll(sides[:,::-1],24,axis=0)
    weight = np.array([.213,.119,.342,.237,.268,.287,.285,.307,.277])
    sides += (mirror-sides)*weight
    # Blend out camera-relative drift. Preserve double support rather than
    # forcing a vertical sinusoid on the whole body.
    other = np.roll(values[:,:10],24,axis=0)
    values[:,:10] += (other*[ -1,1,1,-1,-1,-1,-1,1,1,-1]-values[:,:10])*.276
    # A heavy coat or a different body must not change the path to the hips.
    return CubicSpline(np.arange(49)/48,np.vstack((values,values[:1])),bc_type='periodic')


def limb_direction(pitch, out, sign):
    return np.array([sign*math.sin(out), -math.cos(pitch)*math.cos(out),
                     -math.sin(pitch)*math.cos(out)])


class Walk:
    def __init__(self, rig, index, stride):
        self.rig = r = rig
        self.cycle = c = float(stride)
        self.scale = h = r.scale
        self.sole = r.support_height(0., 0.)
        self.heel = min(r.heel, .061*h)
        self.ball = r.ball
        self.old = old = float(index in OLDER)
        self.child = kid = float(index >= 23)
        brisk = float(index in ATHLETIC)
        self.curve = sample_cycle(index,old,brisk)
        self.amplitude = max(.013, .5*np.ptp(self.curve(np.arange(48)/48)[:,1]))
        # A long step wants more shoulder travel. Two people of the same
        # height still vary in their arm carriage and weight transfer.
        self.drive = .94+.12*brisk-.226*old+.135*kid+.108*math.cos(5.35*index)
        self.turn = .991-.19*old+.171*math.cos(2.71*index)
        self.asymmetry = .104*math.sin(1.74*index+.44)
        self.lag = .223+.104*math.cos(1.74*index)
        self.stoop = .034+.068*old+.017*math.sin(2.19*index)+.016*brisk
        self.width = r.j['legL'][0]*(.688+.118*old+.107*kid+.063*math.sin(2.56*index))
        self.yaw = .088+.049*old+.024*math.cos(1.73*index)
        self.roll = .051+.009*math.cos(index*1.16)-.012*old
        self.sway = (.034+.004*old+.004*kid-.004*brisk+.003*math.sin(3.9*index))*h
        self.lift = .958-.223*old+.216*kid+.172*brisk+.102*math.sin(index*1.99)
        raised_heel = smooth((self.sole-r.support_height(-.2, 0.)-.005)/.012)
        self.contact = .25-.059*old+.022*math.cos(2.73*index)+.097*raised_heel
        self.takeoff = .871-.173*old+.089*kid+.041*math.sin(index*1.81)
        self.raise_at = .319+.032*old+.015*math.sin(4.7*index)
        # Swing ends with the sole travelling at exactly the speed of the
        # ground. The heel starts down before the shin comes fully forward.
        edge = self.strike(OFF)
        heel = self.strike(0.)
        first = (edge-self.strike(OFF-1.e-5))*1.e5
        self.swing = CubicHermiteSpline(
            [OFF, .69, .784, .872, .946, 1.],
            [edge, [-.244*c, 1.061*self.takeoff], [-.043*c, .535*self.takeoff],
             [.174*c, .008], [heel[0]+.031*c, -self.contact*.935], heel],
            [first, [1.01*c, -1.773*self.takeoff], [2.876*c, -7.337*self.takeoff],
             [1.985*c, -2.884*self.takeoff], [-.1*c, -.784], [-c, .0]])
        self.air = PchipInterpolator([OFF, .716, .824, .927, 1.],
            [0., .045*self.lift, .019*self.lift, .032*(.47+.53*self.lift), .0])
        # Keep a softly bent knee at full extension. A smooth double step
        # makes one vertical arc per support instead of following the hard
        # minimum of the two leg lengths, which jolts the head at heel strike.
        self.crest = (.0203+.0023*brisk-.0042*old+.0017*kid+.0037*raised_heel)*h
        self.base = min(self.limit(i/192.) for i in range(192))-(.0015+.0019*old)*h

    def roll_distance(self, t, a):
        radius = -self.heel if t < .2 else self.ball
        return self.sole*math.sin(a)+radius*(1.-math.cos(a))

    def strike(self, t):
        a = -self.contact*(1.-smooth(t/.101))
        # A delayed heel rise: most of the pitch develops during push-off.
        a += self.takeoff*smooth((t-self.raise_at)/(.675-self.raise_at))**1.41
        d = self.roll_distance(t, a)
        return np.array([self.cycle*(CENTRE-t)+math.cos(self.yaw)*d, a])

    def foot(self, sign, t):
        t %= 1.
        u = max(0., (t-OFF)/(1.-OFF))
        yaw = self.yaw
        offset = 0.
        if t <= OFF:
            z, a = self.strike(t)
            d = self.roll_distance(t, a)
            gap = 0.
        else:
            z, a = self.swing(t)
            d = self.roll_distance(OFF, self.strike(OFF)[1])*(1.-smooth(u/.403))
            d += self.roll_distance(0., -self.contact)*smooth((u-.608)/.392)
            offset = (.009+.007*self.old)*self.scale*math.sin(math.pi*u)**2
            yaw -= .046*math.sin(math.pi*u)**2
            gap = float(self.air(t))*self.scale
            # Shape the unweighted leg from the captured foot path. Blend
            # only in flight. This preserves heel, toe, and launch velocity.
            start = 10 if sign>0 else 19
            row = self.curve(t if sign>0 else (t+.5)%1.)
            stride,rise,pitch,delta = row[start+4:start+8]
            load = smooth(u/.241)*smooth((1.-u)/.223)
            z += .622*load*(self.cycle*stride-z)
            pitch = np.clip(pitch,-.369,1.117)
            a += .593*load*(pitch-a)
            offset += load*(.432*delta*self.scale-.59*offset)
        toe = -max(0.,a)*(1.-smooth(u/.387))
        level = self.rig.support_height(a,toe)+gap
        if t>OFF:
            airborne = self.sole+rise*self.scale*(.623+.377*self.lift)
            level += .692*load*(max(airborne,level-gap*.58)-level)
        x = sign*(self.width+offset+math.sin(yaw)*d)
        return np.array([x, level, z]), rot(Y, sign*yaw)@rot(X, a), toe

    def pelvis(self, t):
        x,y,z,yaw,roll = self.curve(t)[:5]
        w = TAU*t
        load = math.sin(w-.087)
        twist = self.turn*(.76*yaw-.027*math.cos(w-.046))
        bank = .52*roll+.016*load
        r = rot(Y,twist)@rot(Z,bank)@rot(X,.04+.24*self.stoop)
        sway = .784*x*self.scale+.208*self.sway*load
        vertical = self.crest*(.552*y/self.amplitude-.448*math.cos(2.*w-.161))
        brake = .55*z*self.scale-.002*self.scale*math.sin(2.*w-.41)
        return np.array([sway,vertical,brake]),r

    def limit(self, t):
        p, r = self.pelvis(t)
        result = math.inf
        for s, q in ((1., 'L'), (-1., 'R')):
            hip = p+r@(self.rig.j['leg'+q]-self.rig.j['hips'])
            local = t if s > 0 else (t+.5)%1.
            foot = self.foot(s, local)[0]
            gap = foot-hip
            # A small bend as weight arrives avoids snapping the knee back.
            flex = .011*math.exp(-((local-.123)/.066)**2)
            span = self.rig.leg*(.9994-flex)
            y = gap[1]+math.sqrt(max(.01,span**2-gap[0]**2-gap[2]**2))
            result = min(result,y)
        return result

    def frame(self, t):
        r = self.rig
        w = t*TAU
        hips,pelvis = self.pelvis(t)
        r.place('hips',hips+Y*self.base,pelvis)
        yaw,roll,twist,shoulder,pitch,nod,bank = self.curve(t)[3:10]
        lean = self.stoop+.546*pitch+.003*math.sin(2.*w+.55)
        turn = self.turn*(.695*twist+.042*math.cos(w-.147))
        torso = .546*shoulder-.011*math.sin(w-.245)
        r.attach('waist','hips',rot(Y,.436*yaw+.258*turn)@rot(Z,.422*roll+.245*torso)@rot(X,.715*lean))
        chest = rot(Y,turn)@rot(Z,torso)@rot(X,lean)
        r.attach('chest','waist',chest)
        r.attach('neck','chest',rot(Y,.38*turn)@rot(Z,.27*torso)@rot(X,.024+.64*lean+.144*nod))
        r.attach('head','neck',rot(Y,.17*turn)@rot(Z,.176*bank)@rot(X,.022+.167*lean+.213*nod-.006*math.cos(2.*w-.55)))
        for s,q in ((1.,'L'),(-1.,'R')):
            step = t if s>0 else (t+.5)%1.
            r.leg_pose(q,*self.foot(s,step))
            self.arms(s,q,t,chest,shoulder)
        return r.m.copy()

    def arms(self, s, q, t, chest, shoulder):
        r = self.rig
        # Target segment directions in the moving reference frame. The
        # MakeHuman bind elbows are already out and slightly flexed, so
        # applying actor angles as extra rotations would bend each arm twice.
        raw = self.curve(t)
        start = 10 if s>0 else 19
        pitch, fore, side, lower = raw[start:start+4]
        swing = s*math.cos(TAU*t-self.lag)
        drive = self.drive*(1.+s*self.asymmetry*.63)
        upper = .083+drive*(.636*(pitch-.079)+.047*swing)
        bend = max(.096,pitch-fore)
        # A stroll keeps the forearm low. More flexion at the front of the
        # swing reads as reaching out for something. The short swing of the
        # elderly comes mostly from the elbow, so they retain it.
        flex = .150+(.430+.175*self.old+.061*drive)*bend-.008*drive*swing
        fore = upper-min(1.04,flex)
        if self.child:
            fore -= .059
        # The wrist brushes the seam when passing the hip, then comes
        # slightly across the body. The hand lags the elbow at reversal.
        outward = .096+.353*side-.029*abs(swing)+.019*self.old
        out_wrist = .014+.408*lower+.057*math.sin(TAU*t-.753)*s
        out_wrist += .092*min(.0,swing)+.015*self.old
        out_wrist = max(.135-outward-.08*abs(swing),out_wrist)
        delta = r.j['fore'+q]-r.j['arm'+q]
        bicep = align(delta, limb_direction(upper,outward,s))@rot(delta,-s*.074)
        delta = r.j['hand'+q]-r.j['fore'+q]
        radius = align(delta, limb_direction(fore,out_wrist,s))@rot(delta,s*(.062+.134*swing))
        lag = math.cos(TAU*t-.828)*s
        # The reference point is on the outside of the knuckle. Use
        # the middle of the pad so that the wrist follows the radius
        # instead of flicking backwards as the hand passes the pocket.
        pad = r.hands*np.array([-s,1.,1.])-np.array([.014*s,0.,0.])*self.scale
        palm = pad-r.j['hand'+q]
        roll = radius@rot(Y,-s*(.172+.049*lag))
        angle = fore-.066-.047*lag+.061*s*math.sin(TAU*t-.283)
        direction = limb_direction(angle,out_wrist-.066-.018*lag,s)
        wrist = align(roll@palm,direction)@roll
        r.attach('clav'+q, 'chest', chest@rot(Y,.011*drive*swing*s)@rot(Z,.204*shoulder))
        r.attach('arm'+q, 'clav'+q, bicep)
        r.attach('fore'+q, 'arm'+q, radius)
        r.attach('hand'+q, 'fore'+q, wrist)

    def measure(self, frames):
        """Check contact on the shoe mesh, not just at the ankle joint."""
        p = self.rig.j['footL']
        sole = self.rig.sole_vertices
        a, b = frames[:, ID['footL']], frames[:, ID['toeL']]
        v = np.column_stack((sole[:, :3], np.ones(len(sole))))
        y = (a[:, 1]@v.T)*(1.-sole[:, 3])+(b[:, 1]@v.T)*sole[:, 3]
        contact = np.max(abs(y.min(axis=1)[:round(OFF*(len(frames)-1))+1]))
        ankle = a@np.r_[p, 1.]
        calf = frames[:, ID['shinL']]@np.r_[self.rig.j['shinL'], 1.]
        length = max(abs(np.linalg.norm(ankle-calf, axis=1)-self.rig.calf))
        ball = a@np.r_[p+[0., -self.sole, self.ball], 1.]
        times = np.arange(len(a))/(len(a)-1)
        ball[:, 2] += times*self.cycle
        slide = np.ptp(ball[(times>.102) & (times<=OFF), :][:, [0, 2]], axis=0).max()
        head = frames[:, ID['head']]@np.r_[self.rig.j['head'], 1.]
        return np.array([contact, slide, length, np.ptp(head[:, 1]),
                         np.max(abs(np.diff(head[:, 1], 2)))])*1000.

    def ground_table(self):
        # A shoe rolling over its toes becomes shorter and changes the
        # lowest vertex. At intermediate walk/run speeds neither skeleton
        # has the final pitch, so retain that surface for the runtime IK.
        return np.array([[self.rig.support_height(a, -max(0., a)*flex)
                          for a in np.arange(-8, 25)*.06]
                         for flex in np.arange(6)*.2])
