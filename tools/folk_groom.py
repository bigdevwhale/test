"""Comb continuous, layered guides over the actual PED4 scalp and hair cards.

All comb measurements are in millimetres, relative to the eyes and normalised
by the original eye spacing. The guide normals and UVs travel with the head;
the game shades their fibres, bends the tips and supplies each resident's dye.
"""
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree

if __package__:
    from .folk_details import SKIN, HAIR, Trim, unit
else:
    from folk_details import SKIN, HAIR, Trim, unit


CENTRE = np.array([0., 16., -95.])
# Last tint byte. Ordinary cap, temple and old flyaway strips have different
# markers. The gathered section must follow the tie, including under a hood.
LOCK, SPRIG, TAIL = 211, 226, 238
# Sweep across the brow, fall of the tips, and height of the roll. Positive
# fall means brushing back from the temples. The short cuts share only their
# underlying atlas, not the curl pattern or the location of their part.
SHORT = {
    0: (31., .412, 17.),  1: (-27., -.299, 11.), 2: (17., .488, 8.),
    3: (-38., .423, 16.), 11: (35., -.372, 15.), 12: (-19., .386, 12.),
    13: (-17., .522, 8.), 15: (36., -.341, 16.), 16: (-37., .321, 18.),
    23: (-24., -.284, 12.), 24: (27., -.293, 13.),
}
# Part, which ear is tucked back, how far the ends turn and bob length.
BOB = {
    7: (23., -1, 9.3, 10.), 8: (-25., 0, 7.7, -9.),
    9: (21., 1, 5.7, -7.), 10: (-13., -1, 8.9, -23.),
    19: (25., 1, 11.6, 8.), 20: (-18., -1, 9.4, -15.),
    21: (12., 1, 9.8, -9.), 27: (18., 0, 6.4, 9.),
}
TIED = (5, 17, 22, 25)


def ramp(v, low, high):
    q = np.clip((v-low)/(high-low), 0., 1.)
    return q*q*(3.-2.*q)


def cut_base(hair, body, eye, scale, kind):
    """Thin the heavy old shell first. Leave a close layer over the scalp."""
    q = (hair.xyz-eye)/scale
    x, y, z = q.T
    if kind in SHORT or kind in TIED:
        b = (body.xyz-eye)/scale
        mask = (body.slot == SKIN) & (body.joint[:, 0] == 4) & (b[:, 1] > -76.)
        scalp = b[mask]-CENTRE
        head = cKDTree(unit(scalp))
        p = q-CENTRE
        direction = unit(p)
        distance, idx = head.query(direction, k=8)
        extent = np.linalg.norm(scalp, axis=1)
        radius = np.median(extent[idx], axis=1)
        excess = np.linalg.norm(p, axis=1)-radius
        # The part of the shell above and just behind the ears should
        # carry much less volume than the crest at the parting.
        temple = ramp(abs(x), 45., 77.)*(1.-ramp(y, 41., 112.))
        rear = ramp(-z, 111., 184.)*(1.-ramp(y, 6., 78.))
        amount = .22+.46*temple+.47*rear
        if kind in (0, 12, 16, 24):
            amount += .09
        if kind in TIED:
            amount *= .54*(1.-ramp(-z, 155., 194.))
        pull = np.clip(excess-3.1, 0., 17.)*amount*(1.-ramp(distance[:, 0], .079, .31))
        if kind in SHORT:
            # PED4 does not include skin under some of the lowest hair
            # cards. Keep that strip of the backing at its original depth.
            pull *= 1.-ramp(-z, 101., 155.)*ramp(-y, 4., 47.)
        q -= direction*pull[:, None]
        if kind in TIED:
            # Lift the blunt front edge of the old cap off the forehead and
            # curve it down to the temples. The combed locks cover the seam.
            brow = ramp(z, -52., -8.)*ramp(y, 22., 40.)*(1.-ramp(y, 62., 104.))
            q[:, 1] += brow*((9. if kind == 22 else 14.)-(5. if kind == 22 else 9.)*ramp(abs(x), 20., 62.))
            q[:, 2] -= brow*(13. if kind == 22 else 8.)
        if kind in SHORT:
            # Fill the gap below a projecting forelock with softer guides.
            # The opaque base never defines the full front silhouette.
            forehead = ramp(z, -43., 4.)*ramp(y, 15., 39.)*(1.-ramp(y, 79., 134.))
            q[:, 1] += (3.7 if kind != 12 else 1.2)*forehead
            q[:, 2] -= forehead*(7.1 if kind in (1, 15, 23) else 2.4)
    elif kind in BOB:
        part, ear, curl, length = BOB[kind]
        loose = 1.-ramp(y, 8., 89.)
        cheek = ramp(z, -165., -36.)
        tuck = ramp(x*ear, 39., 87.)*loose*cheek
        ends = ramp(-y, 8., 128.)
        q[:, 0] -= np.sign(x)*ramp(abs(x), 73., 104.)*loose*(9.6+5.9*cheek)
        ear_gap = np.exp(-((y+16.)/37.)**2-((z+86.)/39.)**2)
        q[:, 0] += 4.1*np.sign(x)*ear_gap
        q[:, 2] -= 18.5*tuck
        q[:, 1] += 13.6*tuck
        # A soft diagonal at the nape, sometimes cut higher on one side.
        q[:, 1] += ends*(9.6-.41*length+3.1*np.sin(x*.066+kind)+x*.042*ear)
        q[:, 2] += 7.6*ramp(-z, 139., 201.)*loose
        # The opaque card behind the new sweeping fringe should stop
        # above the separately tapered ends.
        tip = ramp(z, -19., 18.)*ramp(y, -13., 27.)*(1.-ramp(y, 57., 113.))
        q[:, 1] += tip*5.7
        q[:, 2] -= tip*6.3
    else:
        # Keep some light between the cheek and the leading lock.
        temple = ramp(abs(x), 52., 89.)*ramp(z, -133., -67.)
        temple *= (1.-ramp(y, -21., 74.))*ramp(y, -176., -89.)
        q[:, 2] -= 12.3*temple
        q[:, 0] -= np.sign(x)*ramp(abs(x), 88., 133.)*5.3
    hair.xyz[:] = eye+q*scale


class Layer:
    """Masks are evaluated on sampled opaque texels rather than card edges."""
    def __init__(self, hair, eye, scale, kind, alpha):
        self.trim = Trim(hair)
        self.atlas = hair.mat[0, 0]
        self.eye, self.scale, self.kind = eye, scale, kind
        self.rng = np.random.default_rng(kind*2071+31531)
        tri = hair.tri[hair.shade[hair.tri[:, 0], 1] < 250]
        samples = np.array([(i, j, 4-i-j) for i in range(5) for j in range(5-i)])/4.
        uv = (samples @ hair.uv[tri]).reshape(-1, 2)
        u, v = np.clip((uv*1024.).astype(int), 0, 1023).T
        p = (samples @ ((hair.xyz[tri]-eye)/scale)).reshape(-1, 3)
        self.points = p[alpha[v, u] > 137]
        # Keep new layers with the backing when the head turns, including
        # the graded shoulder influence at the hem of the long hairstyles.
        self.shoulder = np.sum((hair.joint == 2)*hair.weight, axis=1)
        self.anchors = cKDTree((hair.xyz-eye)/scale) if self.shoulder.any() else None
        xyz = self.points-CENTRE
        if kind in TIED:
            section = abs(uv[alpha[v, u] > 137, 0]-.5)
            tied = (uv[alpha[v, u] > 137, 1] > .507) & ((section < .05) | (section > .296))
            self.tail = self.points[tied]
            xyz = xyz[~tied]
        x, y, z = xyz[xyz[:, 1] > -239.].T
        self.brow = self.chart(x, y, z)
        self.side = self.chart(y, x, z)
        self.angle = np.arctan2(x, z)
        self.height = y

    @staticmethod
    def chart(axial, transverse, z):
        angle = np.arctan2(transverse, z)
        rho = np.hypot(transverse, z)

        def xy(a, phi):
            return np.stack((a, 95.*np.sin(phi), 95.*np.cos(phi)), axis=-1)

        tree = cKDTree(xy(axial, angle))

        def trace(a, phi, rank=79.):
            dist, idx = tree.query(xy(a, phi), k=13)
            radius = np.percentile(rho[idx], rank, axis=-1)
            return gaussian_filter1d(radius, .93, axis=1, mode='nearest'), dist[:, :, 0]
        return trace

    def strips(self, centres, out, half, fine=False, tail=False, split=False):
        """A narrow convex section supports a coherent group of fibres."""
        if not fine and not split:
            # A centimetre-wide lock reads as a ribbon. Lay two narrower
            # ones side by side, at separate depths and with uneven ends.
            across = unit(np.cross(unit(np.gradient(centres, axis=1)), out))
            count, samples = centres.shape[:2]
            t = np.linspace(0., 1., samples)
            for sign in (-1., 1.):
                reach = self.rng.uniform(.84, 1., count)
                raised = self.rng.uniform(-.5, 1.1, count)[:, None, None]*np.sin(np.pi*t)[None, :, None]
                p = centres+across*(sign*.47*half)[:, :, None]+unit(out)*raised
                at = t[None]*reach[:, None]*(samples-1)
                i = np.minimum(at.astype(int), samples-2)
                f = (at-i)[:, :, None]
                row = np.arange(count)[:, None]
                p = p[row, i]*(1.-f)+p[row, i+1]*f
                self.strips(p, out, half*.60, fine, tail, split=True)
            return
        count, samples = centres.shape[:2]
        tangent = unit(np.gradient(centres, axis=1))
        across = unit(np.cross(tangent, out))
        normal = unit(.66*unit(np.cross(across, tangent))+.34*unit(out))
        u = np.linspace(-1., 1., 2 if fine else 3)
        w = len(u)
        crown = (1.-u*u)*.27
        p = centres[:, :, None]+half[:, :, None, None]*(
            across[:, :, None]*u[:, None]+normal[:, :, None]*crown[:, None])
        n = unit(normal[:, :, None]+.53*across[:, :, None]*u[:, None])
        index = np.arange(count*samples*w).reshape(count, samples, w)[:, :-1, :-1]
        quads = index.reshape(-1, 1)+np.array([0, w, w+1, 1])
        tri = quads[:, [[0, 1, 3], [3, 1, 2]]].reshape(-1, 3)
        v = np.linspace(0., 1., samples)
        uv = np.column_stack((np.tile((u+1.)*.5, samples), np.repeat(v, w)))
        self.trim.put(self.eye+self.scale*p.reshape(-1, 3), n.reshape(-1, 3),
                      tri, HAIR, 4, np.tile(uv, (count, 1)), 234)
        data = self.trim.parts[-1]
        data[3][:, 0] = self.atlas
        if self.anchors is not None:
            pos = centres.reshape(-1, 3)
            lower = pos[:, 1] < -34.
            if lower.any():
                d, i = self.anchors.query(pos[lower], k=18)
                weight = np.average(self.shoulder[i], weights=1./(4.+d*d), axis=1)
                sleeve = np.zeros(len(pos), dtype=np.uint8)
                sleeve[lower] = np.rint(weight)
                sleeve = np.repeat(sleeve, w)
                data[4][sleeve > 0, 1] = 2
                data[5][:, 0] = 255-sleeve
                data[5][:, 1] = sleeve
        shade = data[6]
        shade[:, 0] = np.tile(164+77*ramp(uv[:, 1], .037, .59), count)
        shade[:, 1] = 255
        shade[:, 2] = np.repeat(self.rng.integers(0, 256, count), samples*w)
        shade[:, 3] = TAIL if tail else SPRIG if fine else LOCK

    def variation(self, count, steps):
        self.n = count
        self.t = np.linspace(0., 1., steps)[None]
        return self.t, np.sin(self.t*np.pi)

    def jitter(self, lo, hi):
        return self.rng.uniform(lo, hi, (self.n, 1))

    def wrap(self, axis, theta, lift, width, vertical=False, thin=False, limit=17., rank=53.):
        trace = self.side if vertical else self.brow
        radius, dist = trace(axis, theta, 68. if vertical else rank)
        # A guide should not span a hole, the ear or an uncovered temple.
        # Reject the entire lock instead of stretching it across the gap.
        ok = (dist[:, 1:-2].max(axis=1) < limit) & (np.abs(np.diff(radius, axis=1)).max(axis=1) < 27.)
        if not ok.any():
            return
        radius += lift
        sin, cos = np.sin(theta), np.cos(theta)
        ax, az = radius*sin, radius*cos
        p = np.stack((ax, axis, az) if vertical else (axis, ax, az), axis=-1)
        p = gaussian_filter1d(p, .63, axis=1, mode='nearest')
        out = np.stack((sin, axis*.0021, cos) if vertical else (axis*.0036, sin, cos), axis=-1)
        self.strips(CENTRE+p[ok], out[ok], width[ok], thin)

    def cropped(self):
        sweep, fall, height = SHORT[self.kind]
        back = fall > 0.
        receding = self.kind in (2, 13)
        for thin in (False, True):
            n = 56 if thin else 39
            t, wave = self.variation(n, 12 if thin else 15)
            rand = self.jitter
            span = np.linspace(-65., 65., n)[:, None]+rand(-2.2, 2.2)
            offset = abs(span)/65.
            point = .043*np.sin(.132*span+self.kind)+.019*np.sin(.231*span)
            edge = abs(fall)+point+rand(-.059, .037)
            edge += (.224 if receding else .119)*offset**2
            edge += .041*np.sign(sweep)*span/65.
            if thin:
                edge -= rand(.027, .126)
            f = t if back else 1.-t
            start = span if back else .83*span-sweep*.63
            end = .77*span+sweep*.65 if back else span
            drift = sweep*(.42-.26*offset)+rand(-3.9, 3.9)
            x = start*(1.-t)+end*t+drift*wave
            x += wave*(rand(1.7, 5.2)*np.sin(t*7.8+span*.126+self.kind))
            theta = edge*(1.-f)+rand(1.58, 2.25)*f
            theta += wave*rand(-.13, .154)
            arch = np.sin(np.pi*t**(.73 if back else 1.31))
            roll = height*(.69+.29*np.cos(.097*span+self.kind))
            arch = arch*rand(.26, .736)*roll
            arch += 2.1*wave*np.sin(span*.22+9.4*t)
            if thin:
                arch += .158*height*wave
            lift = arch-9.5*(1.-t)**4-(4.8 if back else 1.2)*t**5
            width = rand(.63, 2.43) if thin else rand(2.1, 5.9)
            width = width*(.74+.36*wave)*(1.-.91*t**3)
            self.wrap(x, theta, lift, width, thin=thin, limit=17.)
        if back and not receding:
            # Several shorter ends come off the front edge of the roll.
            t, wave = self.variation(19, 9)
            x = np.linspace(-57., 57., self.n)[:, None]+self.jitter(-4., 4.)
            theta = self.jitter(1.14, 1.56)*(1.-t)+(fall+self.jitter(-.122, .007))*t
            x = x+sweep*(.49-.55*t)+wave*self.jitter(-4., 6.)
            lift = wave*self.jitter(3.1, 7.7)-6.*(1.-t)**3
            width = self.jitter(1.3, 5.2)*(.97-.89*t**3)
            self.wrap(x, theta, lift, width, thin=True)

    def cutline(self, phi):
        # The ears make a single linear lower edge unsuitable even on
        # men's cuts. Trace each side and blend bins only a few degrees.
        n = 256
        index = (self.angle+np.pi)*(n/(2.*np.pi))
        lowest = np.full(n, 138.)
        np.minimum.at(lowest, index.astype(int) % n, self.height)
        lowest = gaussian_filter1d(lowest, 1.56, mode='wrap')
        return np.interp((phi+np.pi)*n/(2.*np.pi), np.arange(n), lowest, period=n)

    def brushed(self):
        # The tied cuts and the two receding cuts comb horizontally past
        # the ear. Guides meet just above the nape, not below the ear.
        tied = self.kind in TIED
        for sign in (-1., 1.):
            for thin in (False, True):
                n = 36 if thin else 27
                t, wave = self.variation(n, 14)
                rand = self.jitter
                row = np.linspace(.0, 1., n)[:, None]+rand(-.014, .014)
                start = 1.261-.556*row+rand(-.063, .063)
                stop = rand(2.74, 3.18)
                theta = start+(stop-start)*t+.051*wave*sign
                y0 = -12.7+117.*row+rand(-3.7, 3.2)
                if tied:
                    y1 = 11.+55.*row+rand(-6.3, 5.3)
                    lift = rand(1.7, 4.7)
                else:
                    y1 = -63.+128.*row+rand(-7.3, 6.1)
                    lift = rand(1.4, 5.1)
                y = y0+(y1-y0)*t+rand(-17., -4.)*wave
                margin = self.cutline(sign*theta)+2.4
                y = gaussian_filter1d(np.maximum(y, margin), .81, axis=1)
                lift = lift*wave-5.8*(1.-t)**4-5.4*t**5
                if thin:
                    lift += rand(.4, 2.8)*wave
                width = rand(.67, 2.12) if thin else rand(2.4, 6.1)
                width = width*(.36+.79*wave)*(1.-.88*t**3)
                self.wrap(y, theta*sign, lift, width, vertical=True, thin=thin)

    def feathers(self):
        # Break up the cut edge behind the ears. A soft inward curl
        # follows the neck below the original opaque silhouette.
        bob = self.kind in BOB
        for side in (-1., 1.):
            t, wave = self.variation(46, 7)
            rand = self.jitter
            start = .843 if bob else 1.879
            row = np.linspace(start, 3.151, self.n)[:, None]+rand(-.021, .021)
            turn = rand(-.079, .062)+.096*np.sin(row*7.1+self.kind)
            phi = side*(row+turn*(1.-t))
            if bob:
                low = self.cutline(side*row)-rand(6., 23.)
                low += 4.*np.sin(row*13.7+self.kind)
                width = rand(1.64, 4.6)
                lift = 4.9*wave-6.2*(1.-t)**4-rand(1.1, 7.6)*t**3
            else:
                low = self.cutline(side*row)-rand(7., 18.)
                low += 3.*np.sin(row*15.3+self.kind)
                width = rand(1.29, 3.7)
                lift = 3.4*wave-5.6*(1.-t)**4-rand(1., 6.)*t**3
            y = low+rand(32., 58.)*(1.-t)
            width = width*(.78+.23*wave)*(1.-.938*t**3)
            self.wrap(y, phi, lift, width, vertical=True, thin=True, limit=23.)

    def sides(self):
        bob = self.kind in BOB
        long = self.kind in (6, 18)
        for sign in (-1., 1.):
            for thin in (False, True):
                n = (34 if thin else 26) if bob or long else (29 if thin else 24)
                t, wave = self.variation(n, 14 if bob or long else 10)
                rand = self.jitter
                start = .703 if bob or long else .772
                stop = 2.39 if long else 3.179
                rows = np.linspace(start, stop, n)[:, None]+rand(-.029, .029)
                rear = ramp(rows, 1.62, 2.81)
                edge = self.cutline(sign*rows)
                edge += rand(-26., -.0) if thin else rand(-13., 5.)
                origin = rand(49., 112.) if bob or long else rand(44., 87.)
                if bob:
                    part, _, curl, length = BOB[self.kind]
                    edge -= length*.92+rand(2., 19.)
                    edge += 9.7*np.sin(rows*6.37+part*.063)
                    edge = edge.clip(-190., -44.)
                elif long:
                    edge = edge.clip(-192., -47.)
                    curl = 11.6 if self.kind == 18 else 7.7
                else:
                    edge = edge.clip(-108., 56.)
                if bob or long:
                    # Flatter on the temple, then turn away from the face.
                    bend = np.sin(6.7*t+rows*6.7+sign)
                    curl_angle = .01*curl*wave*bend
                    theta = rows+curl_angle+.071*t**3+rand(-.13, .093)*(1.-t)
                    yaw = (BOB[self.kind][0] if bob else (.0 if self.kind == 6 else -13.))*.003
                    theta += yaw*(1.-t)*sign
                    lift = rand(-1.4, 3.1)+(1.97+.39*curl)*wave
                    lift += rand(1.3, 3.7)*bend*wave
                    broad = rand(3.2, 8.3)
                else:
                    sweep = rand(.06, .25)
                    theta = rows+sweep*(1.-t)**1.71*(1.-.64*rear)
                    theta += rand(-.052, .017)*wave
                    lift = rand(-.21, 1.33)+4.2*wave*(.47+rand(.0, .61))
                    broad = rand(1.94, 4.11)
                y = origin+(edge-origin)*t
                lift -= 7.3*(1.-t)**2
                if thin:
                    lift += rand(.92, 3.5)*wave
                    broad = rand(.72, 2.44)
                width = broad*(.36+.83*wave)*(1.-.91*t**(3.8 if bob else 2.7))
                self.wrap(y, sign*theta, lift, width, vertical=True, thin=thin,
                          limit=24. if bob or long else 16.)

    def parting(self):
        kind = self.kind
        bob = kind in BOB
        tied = kind in TIED
        part = BOB[kind][0] if bob else {6: 4., 18: -13., 5: -7., 17: 8., 22: -15., 25: 9.}[kind]
        # The locks from the crown thin out a third short of the brow and left
        # the old fringe card bare. A second tier starts under their ends.
        for thin, tier in ((False, 0), (True, 0), (False, 1), (True, 1)):
            if tier and not bob:
                continue
            n = 52 if thin else 31
            t, wave = self.variation(n, 12)
            rand = self.jitter
            if tier:
                self.t = t = .40+rand(-.07, .07)+(.66+rand(-.05, .03))*t
            row = np.linspace(-65., 65., n)[:, None]+rand(-2.2, 2.2)
            side = np.sign(row-part)
            if tied:
                f = t
                x = row*(1.-.52*t)+part*wave+wave*rand(-4., 5.)
                low = rand(.60, .72)-.20*(row/65.)**2
                high = rand(1.79, 2.47)
                volume = 4.7 if kind in (5, 25) else 2.6 if kind == 22 else 4.2
            else:
                f = 1.-t
                start = part+(.36 if bob else .29)*(row-part)
                offset = 9.2*np.sign(part) if bob else 17.*side
                x = start+(row-start)*(1.-np.maximum(.0, 1.-t)**1.36)+offset*wave+rand(-4., 5.)*t
                if bob:
                    # The fringe sweeps from the part in overlapping
                    # sections. Stagger the short ends to clear the brow.
                    low = .209+.244*ramp(abs(row+part), 2., 71.)
                    low += .061*np.sin(.069*row+kind)+rand(-.041, .063)
                    if kind in (8, 9, 20):
                        low += .117
                    volume = 8.1
                else:
                    low = .524+.05*np.cos(.038*row)+rand(-.036, .081)
                    x += side*6.7*wave
                    volume = 3.9
                high = rand(1.61, 2.22)
            theta = (low-(.02 if thin else .0))*(1.-f)+high*f
            if tier:
                # From here on t runs along the shorter lock itself.
                t = np.linspace(0., 1., 12)[None]
            lift = rand(.63, 1.27)*wave*volume*(.45 if tier else 1.)-6.1*(1.-t)**4
            lift += rand(-.8, 2.9)*t
            if thin:
                lift += 2.71*wave
            width = rand(.79, 2.43) if thin else rand(2.9, 6.32)
            width = width*(.73+.39*wave)*(1.-.9*t**4)
            # The backing of a bob has several cards over the brow. Locks
            # laid at their median depth vanished under the outermost one.
            self.wrap(x, theta, lift, width, thin=thin, limit=23. if bob else 17., rank=88. if bob else 53.)


    def temple(self):
        # A few sections split away from the part. They follow the leading
        # edge of the hair over the cheekbone, then turn behind the jaw.
        # Sampling on the head's frontal projection keeps a strand from
        # cutting through the face where the cylindrical charts meet.
        bob = self.kind in BOB
        part = BOB[self.kind][0] if bob else (.0 if self.kind == 6 else -14.)
        front = self.points[self.points[:, 2] > -76.]
        tree = cKDTree(front[:, :2])
        for sign in (-1., 1.):
            for thin in (False, True):
                n = (12 if thin else 8) if bob else (17 if thin else 13)
                t, wave = self.variation(n, 16)
                rand = self.jitter
                row = np.linspace(.0, 1., n)[:, None]+rand(-.08, .08)
                x0 = part+sign*(4.+24.*row)
                x1 = sign*(71.+19.*row+rand(-2.2, 2.2))
                y0 = rand(93., 113.)
                y1 = rand(-64., -27.)-21.*row if bob else rand(-101., -51.)-35.*row
                x = x0+(x1-x0)*np.sin(.57*np.pi*t)
                x += sign*(2.9*np.sin(t*7.7+row*3.1)+3.6)*wave
                y = y0+(y1-y0)*t**1.97
                # A hollow above the outer corner of the eye prevents the
                # leading edges covering the brow on the shorter side.
                y += 14.*wave*ramp(64.-abs(x), .0, 21.)
                _, idx = tree.query(np.stack((x, y), axis=-1), k=18)
                z = gaussian_filter1d(np.percentile(front[idx, 2], 83., axis=-1), 1.07, axis=1)
                z += rand(3.1, 7.7)*wave-10.4*(1.-t)**4+rand(-2.7, 7.3)*t
                z += 5.7*np.sin(t*7.1+row*.88+sign)*wave
                if thin:
                    z += 3.2*wave
                p = np.stack((x, y, z), axis=-1)
                out = np.stack((x/106., y/168., np.ones_like(x)), axis=-1)
                width = rand(.74, 2.3) if thin else rand(2.6, 6.7)
                width = width*(.36+.82*wave)*(1.-.84*t**3)
                self.strips(p, unit(out), width, thin)

    def long_hair(self):
        # Trace the outside of the loose hair against the actual collar.
        # At the back blend neighbouring samples, preserving the horizontal
        # motion of the clumps over the shoulders and the hollows of the back.
        rear = self.points[(self.points[:, 2] < -119.) & (self.points[:, 1] < 69.)]
        tree = cKDTree(rear[:, :2])
        for thin in (False, True):
            n = 36 if thin else 27
            t, wave = self.variation(n, 21 if thin else 24)
            rand = self.jitter
            start = rand(-19., 49.)
            stop = (-567. if self.kind == 6 else -479.)+rand(-27., 39.)
            y = start+(stop-start)*t
            row = np.linspace(-119., 119., n)[:, None]+rand(-3., 3.)
            sway = rand(5.1, 13.)*np.sin(.041*row+.0222*y+self.kind*.69)
            x = row*(.66+.36*ramp(t, .0, .38))+sway*wave+rand(-11., 11.)*t
            _, idx = tree.query(np.stack((x, y), axis=-1), k=22)
            z = gaussian_filter1d(np.percentile(rear[idx, 2], 14., axis=-1), .78, axis=1)
            phase = row*.093+13.4*t+rand(.0, 1.8)
            shingle = np.sin(phase)
            z -= rand(2.7, 9.1)+shingle*rand(4., 7.)+rand(1.2, 4.1)*wave
            z += 13.6*(1.-t)**4
            if thin:
                z -= 4.2*wave
            width = rand(1.4, 4.1) if thin else rand(5.1, 11.2)
            width = width*(.74+.39*wave)*(1.-.91*t**4)
            p = np.stack((x, y, z), axis=-1)
            out = np.stack((x/194., -.122*shingle, -np.ones_like(x)), axis=-1)
            self.strips(p, unit(out), width, thin)

    def ponytail(self):
        # The tips and the knot share a centreline. Use a separate chart
        # for the tail so no strips can jump between nape and ponytail.
        point = self.tail
        height = np.percentile(point[:, 1], [.12, 98.])
        lower, upper = height[0], min(height[1], 68.)
        ref = np.linspace(lower, upper, 18)
        _, order = cKDTree(point[:, 1:2]).query(ref[:, None], k=93)
        axis = gaussian_filter1d(np.median(point[order], axis=1), 1.05, axis=0)

        def centre(y):
            return np.interp(y, ref, axis[:, 0]), np.interp(y, ref, axis[:, 2])

        def polar(phi, y):
            return np.stack((26.*np.sin(phi), y, 26.*np.cos(phi)), axis=-1)

        dx, dz = centre(point[:, 1])
        theta = np.arctan2(point[:, 0]-dx, point[:, 2]-dz)
        radius = np.hypot(point[:, 0]-dx, point[:, 2]-dz).clip(4., 42.)
        tree = cKDTree(polar(theta, point[:, 1]))
        for thin in (False, True):
            n = 27 if thin else 22
            t, wave = self.variation(n, 16)
            rand = self.jitter
            rows = np.linspace(-np.pi, np.pi, n, endpoint=False)[:, None]
            phi = rows+.218*np.sin(8.7*t+rows*2.)*wave+rand(-.31, .51)*t
            y = (upper+rand(-12., 1.))*(1.-t)+(lower+rand(-15., 16.))*t
            x, z = centre(y)
            _, idx = tree.query(polar(phi, y), k=18)
            r = gaussian_filter1d(np.percentile(radius[idx], 79., axis=-1), .93, axis=1)
            r += rand(-.91, 4.7)+rand(2.6, 8.6)*wave-7.7*(1.-t)**3
            if thin:
                r += 5.2*wave
            sx, sz = np.sin(phi), np.cos(phi)
            p = np.stack((x+r*sx, y, z+r*sz), axis=-1)
            out = np.stack((sx, .0*y, sz), axis=-1)
            width = rand(1.1, 2.9) if thin else rand(3.9, 7.7)
            width = width*(.62+.49*wave)*(1.-.94*t**3)
            self.strips(p, out, width, thin, tail=True)


def arrange(hair, body, eye, scale, kind, season, alpha, fringe):
    """Fit the layered cut on uncovered heads, preserving the winter bands."""
    if season == 2 or kind in (4, 14, 26) or (season == 1 and kind in (9, 10, 21, 24, 25, 27)):
        return False
    cut_base(hair, body, eye, scale, kind)
    style = Layer(hair, eye, scale, kind, alpha)
    if kind in SHORT:
        style.cropped()
    else:
        style.parting()
    if kind in TIED or kind in (2, 13):
        style.brushed()
    else:
        style.sides()
    if kind in SHORT or kind in BOB:
        style.feathers()
    if kind in BOB or kind in (6, 18):
        style.temple()
    if kind in TIED:
        style.ponytail()
    elif kind in (6, 18):
        style.long_hair()
    style.trim.flush()
    # Tied hair is combed back from the brow. A blunt fringe on top of it
    # read as a man's crop from the front.
    if kind not in BOB and kind not in TIED:
        fringe(hair, body, eye, scale, kind, style.points)
    return True
