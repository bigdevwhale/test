"""Walking cycles fitted to the actual shoes, joints and gait length of PED4.

The centre and period are shared by the footprints, gait phase, shoulders and
the two planted shoes. The flat footprint moves backwards at walking speed
even while an ankle rolls around the heel or the ball of the foot.
"""
import math
import numpy as np
from scipy.interpolate import CubicHermiteSpline, PchipInterpolator

from folk_gait import X, Y, Z, CENTRE, rot, smooth
from folk_source import ID


TAU = math.tau
OFF = 29/48
OLDER = (4, 9, 10, 14, 21)
ATHLETIC = (1, 5, 11, 15, 17)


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
        # A long step wants more shoulder travel. Two people of the same
        # height still vary in their arm carriage and weight transfer.
        self.drive = .94+.12*brisk-.226*old+.135*kid+.108*math.cos(5.35*index)
        self.turn = .991-.19*old+.171*math.cos(2.71*index)
        self.shoulder = .113+.023*math.sin(1.47*index)+.013*kid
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
        self.crest = (.0231+.0033*brisk-.005*old+.003*kid+.004*raised_heel)*h
        self.base = min(self.limit(i/192.) for i in range(96))-(.0017+.0023*old)*h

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
        toe = -max(0., a)*(1.-smooth(u/.436))
        level = self.rig.support_height(a, toe)+gap
        x = sign*(self.width+offset+math.sin(yaw)*d)
        return np.array([x, level, z]), rot(Y, sign*yaw)@rot(X, a), toe

    def pelvis(self, t):
        w = TAU*t
        # The unweighted side of the pelvis drops. The shoulders counter it
        # a little later while the trunk travels over the supporting shoe.
        load = math.sin(w-.087)
        r = rot(Y, -.102*self.turn*math.cos(w-.046))@rot(Z, self.roll*load)@rot(X, .047+.29*self.stoop)
        sway = self.sway*(load+.069*math.sin(3.*w-.47))
        vertical = self.crest*(-math.cos(2.*w-.162)-.052*math.sin(4.*w))
        brake = -.009*self.scale*math.sin(2.*w-.41)
        return np.array([sway, vertical, brake]), r

    def limit(self, t):
        p, r = self.pelvis(t)
        result = math.inf
        for s, q in ((1., 'L'), (-1., 'R')):
            hip = p+r@(self.rig.j['leg'+q]-self.rig.j['hips'])
            foot = self.foot(s, t if s > 0 else t+.5)[0]
            gap = foot-hip
            y = gap[1]+math.sqrt(max(.01, self.rig.leg**2-gap[0]**2-gap[2]**2))
            result = min(result, y)
        return result

    def frame(self, t):
        r = self.rig
        w = t*TAU
        hips, pelvis = self.pelvis(t)
        r.place('hips', hips+Y*self.base, pelvis)
        lean = self.stoop+.009*math.sin(2.*w+.55)
        rotate = self.turn*math.cos(w-.192)
        shoulder = math.sin(w-.27)
        r.attach('waist', 'hips', rot(Y, -.021*rotate)@rot(Z, -.011*shoulder)@rot(X, lean*.78))
        chest = rot(Y, self.shoulder*rotate)@rot(Z, -.032*shoulder)@rot(X, lean)
        r.attach('chest', 'waist', chest)
        r.attach('neck', 'chest', rot(Y, .046*rotate)@rot(Z, -.014*shoulder)@rot(X, .034+.72*lean))
        r.attach('head', 'neck', rot(Y, .024*rotate)@rot(Z, -.009*shoulder)@rot(X, .022+.199*lean-.011*math.cos(2.*w-.55)))
        for s, q in ((1., 'L'), (-1., 'R')):
            r.leg_pose(q, *self.foot(s, t if s > 0 else t+.5))
            # A pendulum at the shoulder, then a later bend at the elbow.
            # One arm leads slightly and has a larger arc than its partner.
            drive = self.drive*(1.+s*self.asymmetry)
            wave = w-self.lag-.39*s*self.asymmetry
            swing = s*math.cos(wave)
            lag = s*math.cos(wave-.429)
            clav = chest@rot(Y, .041*drive*math.cos(wave+.11))@rot(Z, -.016*shoulder)
            flex = .207+.037*s*math.sin(1.37*self.turn+.149)+(.155-.052*s*self.asymmetry)*(1.-lag)*drive
            upper = rot(Y, -.092*s)@rot(Z, s*(.061+.028*swing*swing-.011*swing))@rot(X, .163+.282*drive*swing)
            fore = upper@rot(X, -flex)
            hand = fore@rot(Y, -.231*s)@rot(X, .127+.067*s*math.cos(wave-.674))
            for name, parent, basis in [('clav'+q, 'chest', clav), ('arm'+q, 'clav'+q, upper),
                                        ('fore'+q, 'arm'+q, fore), ('hand'+q, 'fore'+q, hand)]:
                r.attach(name, parent, basis)
        return r.m.copy()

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
