"""Walking, standing and holding an umbrella, solved for each body.

The planted foot rolls over heel and ball without sliding: the ankle moves
back at exactly the speed of the body. The knee closes a two bone chain. The
pelvis follows a smooth curve below the reach of both legs. Units are metres.
"""
import math
import numpy as np
from scipy.interpolate import CubicHermiteSpline
from folk_source import BONES, ID

X, Y, Z = np.eye(3)
WALK, STAND, SIT = 48, 32, 16          # samples of a cycle, each followed by a copy of the first
HOLD = ['holdarm', 'holdfore', 'holdhand', 'ferrule']
ALL = BONES+HOLD
OFF = .61
CENTRE = .246                 # phase at which the planted ankle passes under the hips; also in citizens.gd
PARENT = {'waist': 'hips', 'chest': 'waist', 'neck': 'chest', 'head': 'neck'}


def rot(axis, a):
    x, y, z = axis/np.linalg.norm(axis)
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3)+math.sin(a)*k+(1-math.cos(a))*(k@k)


def align(a, b):
    a = a/np.linalg.norm(a)
    b = b/np.linalg.norm(b)
    v = np.cross(a, b)
    s = np.linalg.norm(v)
    return np.eye(3) if s < 1.e-9 else rot(v, math.atan2(s, a@b))


def smooth(x):
    t = min(1., max(0., x))
    return t*t*(3-2*t)


class Gait:
    """style: stride, sway, twist, arms, stoop, width, lift, bend."""
    def __init__(self, joints, foot, style):
        self.j = joints
        self.heel, self.ball, self.toe = foot      # z distance from the ankle, both on the ground
        self.st = dict(sway=1., twist=1., arms=1., stoop=0., width=1., lift=1., bend=0., turnout=.09)
        self.st.update(style)
        h, k, a = joints['legL'], joints['shinL'], joints['footL']
        self.l1, self.l2 = np.linalg.norm(h-k), np.linalg.norm(k-a)
        self.leg = self.l1+self.l2
        self.ankle = a[1]
        self.scale = self.leg/.873
        self.cycle = self.st.get('stride', 1.)*1.36*self.scale
        self.x = abs(h[0])*.80*self.st['width']
        s, c = self.scale, self.cycle
        k = c/1.354
        e = 1.e-5
        end = (self.contact(OFF+e)-self.contact(OFF-e))/(2*e)
        lift = self.st['lift']*s
        up = self.ankle
        self.flight = CubicHermiteSpline(
            [OFF, .715, .82, .935, 1.],
            [self.contact(OFF), [up+.148*lift, -.20*k, .86], [up+.050*lift, .165*k, .13], [up+.021*lift, .405*k, -.20], self.contact(0.)],
            [end, [-.35*lift, 3.15*k, -3.6], [-.80*lift, 3.30*k, -5.3], [.02, .35*k, -1.6], [0., -c, 0.]])
        self.heights = None
        limit = np.array([self.reach(i/96.) for i in range(96)])
        # Smooth curve that hugs the reach of the legs from below.
        curve = limit.copy()
        for _ in range(200):
            f = np.fft.rfft(np.minimum(curve, limit))
            f[9:] = 0
            f[1::2] = 0
            curve = np.fft.irfft(f, 96)
            curve += .25*(np.minimum(curve, limit)-curve)
        curve = np.fft.irfft(f, 96)
        self.drop = max(0., (curve-limit).max())
        self.mean = curve-self.drop-.003-self.st['bend']*self.leg
        self.heights = lambda t: np.interp((t % 1.)*96., np.arange(97), np.r_[self.mean, self.mean[:1]])

    def contact(self, t):
        pitch = -.30*(1-smooth(t/.10))+.92*smooth((t-.40)/.24)**1.3
        c = self.cycle
        p = np.array([0, self.ankle, c*(CENTRE-t)])
        r = np.array([0, -self.ankle, -self.heel if t < .25 else self.ball])
        p = p+r-rot(X, pitch)@r
        return np.array([p[1], p[2], pitch])

    def foot(self, side, t):
        t %= 1.
        y, z, a = self.contact(t) if t <= OFF else self.flight(t)
        swing = math.sin(math.pi*np.clip((t-OFF)/(1-OFF), 0, 1))**2
        x = side*(self.x-.012*swing*self.scale)
        toe = 0.
        if t <= OFF and a > 0:
            toe = -a
        elif t > OFF:
            toe = -.92*(1-smooth((t-OFF)/.17))
        if t > OFF:
            # Neither the ball nor the tip of the shoe may cut the ground.
            tip = self.toe
            low = -self.ankle*math.cos(a)-self.ball*math.sin(a)
            low = min(low, low-tip*math.sin(a+toe))
            y = max(y, -low+.012*self.scale*math.sin(math.pi*(t-OFF)/(1-OFF)))
        yaw = self.st['turnout']*side
        # The heel leaves the ground along the axis of the foot.
        d = z-self.cycle*(CENTRE-t) if t <= OFF else 0.
        return np.array([x+math.sin(yaw)*d, y, z]), rot(Y, yaw)@rot(X, a), toe

    def trunk(self, t):
        w = t*math.tau
        st = self.st
        adv = math.cos(w-.10)       # left leg in front
        load = math.sin(w-.12)      # weight on the left leg
        pelvis = rot(Y, -.085*st['twist']*adv)@rot(Z, -.062*st['sway']*math.sin(w+.35))@rot(X, .05+st['stoop']*.25)
        shift = .021*st['sway']*self.scale*load
        return pelvis, shift, adv, load

    def reach(self, t):
        pelvis, shift, _, _ = self.trunk(t)
        h0 = self.j['hips']
        best = 9.
        for s, q in ((1, 'L'), (-1, 'R')):
            hip = pelvis@(self.j['leg'+q]-h0)+[shift, 0, 0]
            p, _, _ = self.foot(s, t if s == 1 else t+.5)
            d = (hip-p)*[1, 0, 1]
            tt = t if s == 1 else (t+.5) % 1.
            soft = .9965-.018*math.exp(-((tt-.13)/.07)**2)
            best = min(best, p[1]+math.sqrt(max(.01, (self.leg*soft)**2-d@d))-hip[1])
        return best

    def frame(self, t, mode='walk'):
        j = self.j
        st = self.st
        R, P = {}, {}

        def place(b, at, r):
            R[b], P[b] = r, at

        def at(b, point):
            return P[b]+R[b]@(point-j[b])
        w = t*math.tau
        if mode == 'walk':
            pelvis, shift, adv, load = self.trunk(t)
            place('hips', np.array([shift, self.heights(t), 0.]), pelvis)
            bob = math.cos(2*w-.5)
            waist = rot(Y, -.02*st['twist']*adv)@rot(Z, .02*st['sway']*load)@rot(X, .035+st['stoop']*.6)
            chest = rot(Y, .088*st['twist']*adv)@rot(Z, .026*st['sway']*math.sin(w+.2))@rot(X, .045+st['stoop']+.010*bob)
            neck = rot(Y, .035*adv)@rot(X, .06+st['stoop']*.8)
            head = rot(Y, .012*adv)@rot(X, .03+st['stoop']*.15-.008*bob)
        else:
            sway = math.sin(w)
            breath = math.sin(3*w)
            place('hips', np.array([.020*self.scale+.006*sway, self.stand_height(sway), .004*sway]), rot(Z, .035+.008*sway)@rot(Y, .05)@rot(X, .02))
            waist = rot(Z, -.012)@rot(X, .015+st['stoop']*.6)
            chest = rot(Z, -.030-.006*sway)@rot(X, .02+st['stoop']-.007*breath)
            neck = rot(X, .05+st['stoop']*.8)@rot(Y, .05*math.sin(w+1.))
            head = rot(X, .02+st['stoop']*.15)@rot(Y, .07*math.sin(w+1.))
            adv = 0.
        if mode == 'sit':
            # Origin: the middle of the seat, 45 cm above the ground.
            place('hips', np.array([0., .45+.085*self.scale, -.06]), rot(X, -.16))
            waist = rot(X, -.05+st['stoop']*.6)
            chest = rot(X, .07+st['stoop']-.008*math.sin(2*w))
            neck = rot(X, .09+st['stoop']*.8)@rot(Y, .10*math.sin(w))
            head = rot(X, .05+st['stoop']*.15)@rot(Y, .17*math.sin(w))
        place('waist', at('hips', j['waist']), waist)
        place('chest', at('waist', j['chest']), chest)
        place('neck', at('chest', j['neck']), neck)
        place('head', at('neck', j['head']), head)
        for s, q in ((1, 'L'), (-1, 'R')):
            if mode == 'walk':
                swing = s*math.cos(w-.18)          # positive is backwards
                fore = max(0., -swing)
                sh = rot(Y, .5*(.088*adv))@rot(Z, s*(.03+.02*fore))@rot(X, .05+st['stoop']*.4+(.25 if swing > 0 else .17)*st['arms']*swing)
                lag = s*math.cos(w-.52)
                elbow = sh@rot(X, -(.19+.095*st['arms']*(1-lag)))
                wrist = elbow@rot(X, .10+.04*math.cos(w-.9)*s)
                clav = chest@rot(Y, -.05*swing*st['arms'])
            elif mode == 'sit':
                sh = rot(Z, s*.07)@rot(X, -.27+.008*math.sin(2*w))
                elbow = rot(Z, -s*.02)@rot(Y, -s*.34)@rot(X, -1.00)
                wrist = rot(Y, -s*.34)@rot(X, -1.33)
                clav = chest
            else:
                sh = rot(Z, s*.045-.03)@rot(X, .02+.012*math.sin(w+s))
                elbow = sh@rot(X, -.20-.03*s)
                wrist = elbow@rot(X, .11)
                clav = chest
            place('clav'+q, at('chest', j['clav'+q]), clav)
            place('arm'+q, at('clav'+q, j['arm'+q]), sh)
            place('fore'+q, at('arm'+q, j['fore'+q]), elbow)
            place('hand'+q, at('fore'+q, j['hand'+q]), wrist)
            hip = at('hips', j['leg'+q])
            if mode == 'walk':
                p, fr, toe = self.foot(s, t if s == 1 else t+.5)
            elif mode == 'sit':
                fr, toe = rot(Y, s*.13), 0.
                p = np.array([s*self.x*1.35, self.ankle, hip[2]+self.l1*.985+(.05 if s > 0 else -.03)])
                p[1] = max(p[1], hip[1]-self.l2*.999-.02)
            else:
                p, fr, toe = self.planted(s)
            axis = p-hip
            d = min(np.linalg.norm(axis), self.leg*.9995)
            axis = axis/np.linalg.norm(axis)
            along = (d*d+self.l1**2-self.l2**2)/(2*d)
            pole = np.array([s*.10, 0., 1.]) if mode != 'sit' else np.array([s*.10, 1., .55])
            pole = pole-axis*(axis@pole)
            pole /= np.linalg.norm(pole)
            knee = hip+axis*along+pole*math.sqrt(max(0., self.l1**2-along**2))
            # The kneecap keeps to the pole: twist follows the plane of the leg.
            place('leg'+q, hip, self.limb(j['shin'+q]-j['leg'+q], knee-hip, pole))
            place('shin'+q, knee, self.limb(j['foot'+q]-j['shin'+q], p-knee, pole))
            place('foot'+q, p, fr)
            place('toe'+q, at('foot'+q, j['toe'+q]), fr@rot(X, toe))
        if mode == 'sit':
            for s, q in ((1, 'L'), (-1, 'R')):
                self.lap(s, q, R, P, place, at)
        # Alternative right arm for the umbrella, bound to the same rest pose.
        q = 'R'
        up = rot(Y, .02*adv)@rot(Z, -.10)@rot(X, -.38)
        a, e, h = j['arm'+q], j['fore'+q], j['hand'+q]
        place('holdarm', at('clav'+q, a), up)
        elbow = P['holdarm']+up@(e-a)
        fore = align(h-e, np.array([.22, .40, .84]))
        place('holdfore', elbow, fore)
        wrist = elbow+fore@(h-e)
        # The shaft crosses the palm, so the thumb side of the hand points up.
        shaft = rot(Z, -.06)@rot(X, -.10+.02*adv)
        u = shaft@Y
        f = np.array([.42, .05, .90])
        f = f-u*(u@f)
        f /= np.linalg.norm(f)
        hand = np.stack([np.cross(-f, u), -f, u], 1)
        place('holdhand', wrist, hand)
        place('ferrule', wrist+hand@(self.grip-h), shaft)
        out = np.zeros((len(ALL), 3, 4))
        rest = dict(j, holdarm=a, holdfore=e, holdhand=h, ferrule=np.zeros(3))
        for i, b in enumerate(ALL):
            out[i, :, :3] = R[b]
            out[i, :, 3] = P[b]-R[b]@rest[b]
        return out

    def lap(self, s, q, R, P, place, at):
        """Palms rest on the thighs."""
        j = self.j
        hip, knee = P['leg'+q], P['shin'+q]
        along = (knee-hip)/np.linalg.norm(knee-hip)
        up = Y-along*(along@Y)
        up /= np.linalg.norm(up)
        goal = hip+(knee-hip)*(.60 if s > 0 else .54)+up*(.112*self.scale)+[-s*.012, 0, 0]
        a = P['arm'+q]
        l1 = np.linalg.norm(j['fore'+q]-j['arm'+q])
        l2 = np.linalg.norm(j['hand'+q]-j['fore'+q])
        axis = goal-a
        d = min(np.linalg.norm(axis), (l1+l2)*.995)
        axis = axis/np.linalg.norm(axis)
        c = (d*d+l1*l1-l2*l2)/(2*d)
        pole = np.array([s*.45, -.2, -1.])
        pole -= axis*(axis@pole)
        pole /= np.linalg.norm(pole)
        elbow = a+axis*c+pole*math.sqrt(max(0., l1*l1-c*c))
        place('arm'+q, a, align(j['fore'+q]-j['arm'+q], elbow-a))
        f = goal-elbow
        # The palm turns down, half of it in the forearm.
        fore = align(j['hand'+q]-j['fore'+q], f)
        f = f/np.linalg.norm(f)
        place('fore'+q, elbow, rot(f, s*.62)@fore)
        aim = along-up*.10+np.array([-s*.20, 0., 0.])
        hand = rot(Z, s*1.30)@rot(X, -math.pi/2+.17)
        place('hand'+q, elbow+f*l2, align(hand@np.array([0., -.985, .17]), aim)@hand)

    @staticmethod
    def limb(rest, now, pole):
        def basis(d, f):
            y = d/np.linalg.norm(d)
            z = f-y*(f@y)
            z /= np.linalg.norm(z)
            return np.stack([np.cross(y, z), y, z], 1)
        return basis(now, pole)@basis(rest, Z).T

    def planted(self, s):
        yaw = s*.16
        return np.array([s*self.x*1.18, self.ankle, .035*s*self.scale]), rot(Y, yaw), 0.

    def stand_height(self, sway):
        best = 9.
        for s, q in ((1, 'L'), (-1, 'R')):
            hip = rot(Z, .035+.008*sway)@(self.j['leg'+q]-self.j['hips'])+[.020*self.scale+.006*sway, 0, .004*sway]
            p, _, _ = self.planted(s)
            d = (hip-p)*[1, 0, 1]
            best = min(best, p[1]+math.sqrt((self.leg*.9985)**2-d@d)-hip[1])
        return best

    def bake(self):
        rows = [self.frame(i/WALK) for i in range(WALK)]
        rows.append(rows[0])
        still = [self.frame(i/STAND, 'stand') for i in range(STAND)]
        info = np.zeros_like(still[0])
        info[0, 0, :3] = self.j['head']
        info[0, 1, :3] = self.knuckle
        rest = [self.frame(i/SIT, 'sit') for i in range(SIT)]
        return np.stack(rows+still+[still[0]]+rest+[rest[0], info])

    def slide(self):
        """Largest horizontal drift of the planted sole, in millimetres."""
        worst = 0.
        for s, q in ((1, 'L'), (-1, 'R')):
            for zone, name in (((.10, .35), 'heel'), ((.10, .60), 'ball')):
                track = []
                for t in np.linspace(*zone, 30):
                    m = self.frame(t if s == 1 else t+.5)[ID['foot'+q]]
                    a = self.j['foot'+q]
                    p = np.array([a[0], 0., a[2]+(self.ball if name == 'ball' else -self.heel), 1.])
                    track.append(m@p+[0, 0, self.cycle*t])
                track = np.array(track)
                worst = max(worst, np.ptp(track, 0).max())
        return worst*1000
