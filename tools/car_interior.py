"""Build the player's cabin for the first road saloon.

The shell and blades come from cars.bin in the game. Use the same parametric
glass surfaces as road_cars.py, turning them to face the camera's local -Z.
Distances are metres. Run from the project root with python tools/car_interior.py.
"""
import argparse
from contextlib import contextmanager
import math
import struct
import zlib
import numpy as np
from moving_mesh import Mesh, OUT, X, Y, Z, coords, colour, normal, rotation, uvgrid, vec
from road_cars import Body

EYE = vec(-.378, 1.231, -.023)
WHEEL = vec(-.378, .926, -.427)
PANEL = vec(-.378, .912, -.653)
WHEEL_TILT = -.324
PANEL_TILT = -.323
SPACING = .099
EXTENT = math.radians(132.)
ZERO = np.zeros(3)
FACING = np.array([-1., 1., -1.])


def tone(hexcode, material=0):
    return colour(hexcode, (material+.5)/32.)


# Material selectors are packed into the alpha byte by the Godot mesh reader.
SOFT = tone('383c41')
DASH = tone('272c30')
SHADE = tone('121519')
CARPET = tone('202228', 1)
CLOTH = tone('3e4449', 1)
LINING = tone('8e9092', 1)
SEAT = tone('2b3136', 1)
RIM = tone('2a2a2b', 2)
LEATHER = tone('38393a', 2)
GRIP = tone('232426', 3)
TIN = tone('a4a8aa', 4)
SATIN = tone('757b82', 4)
CHROME = tone('cfd1ce', 5)
RUBBER = tone('1d1e20', 6)
ABS = tone('27292e', 7)
CAP = tone('313438', 7)
PIANO = tone('181d22', 8)
FACE = tone('11161b', 9)
PAPER = tone('e9fcff', 10)
MILD = tone('91a9b5', 10)
RED = tone('fa4830', 11)
AMBER = tone('f58139', 11)
ACTIVE = tone('9de7ef', 12)
SCREEN = tone('0a181d', 13)
LAMP = tone('5ecf83', 12)
STITCH = tone('989392', 14)
THREAD = tone('7c7368', 14)
DULL = tone('56616b', 15)


def ring(radius, n=48, start=0., end=math.tau):
    t = np.linspace(start, end, n+1)
    return radius*coords(np.sin(t), np.cos(t), 0.)


def sides(value):
    return (-value, value)


def outline(width, height, radius, count=4):
    radius = min(width*.498, height*.498, radius)
    corners = np.array([[1, 1], [-1, 1], [-1, -1], [1, -1]])
    centres = corners*([width*.5-radius, height*.5-radius])
    angles = np.arange(4)[:, None]*(math.pi/2)+np.linspace(0., math.pi/2, count+1)
    xy = centres[:, None, :]+radius*np.stack((np.cos(angles), np.sin(angles)), axis=2)
    p = xy.reshape(-1, 2)
    return np.column_stack((p, np.zeros(len(p))))


class Interior(Mesh):
    """The small components are built on local work planes, then batched."""
    def __init__(self):
        super().__init__()
        self.basis = np.eye(3)
        self.origin = ZERO

    @contextmanager
    def at(self, point, axes=np.eye(3)):
        before = self.basis, self.origin
        self.origin = self.origin+self.basis@point
        self.basis = self.basis@axes
        try:
            yield
        finally:
            self.basis, self.origin = before

    def patch(self, points, col, out=None, seam=False, uv=None, normals=None, axis=None, flip=False):
        frame = self.basis.T
        p = self.origin+np.asarray(points)@frame
        if out is not None:
            out = np.asarray(out)@frame
        if normals is not None:
            normals = np.asarray(normals)@frame
        super().patch(p, col, out, seam, uv, normals, axis, flip)

    def wrap(self, rows, col, back=True):
        """Close a stack of XY outlines running from back to front."""
        a = np.asarray(rows)
        q = np.concatenate((a, a[:, :1]), axis=1)
        self.patch(q, col, q-q.mean(axis=1, keepdims=True), seam=True)
        for i, d in ((-1, Z), (0, -Z)):
            if not back and i==0:
                continue
            centre = np.broadcast_to(a[i].mean(0), q[i].shape)
            self.patch(np.stack([q[i], centre]), col, d)

    def pad(self, p, size, radius, col, bevel=.002, steps=3, back=False):
        """Rounded rectangular panel with a flat face and two chamfers."""
        width, height, depth = size
        b = min(bevel, depth*.39, width*.29, height*.29, radius*.77)
        edge = outline(width, height, radius, steps)
        inset = outline(width-2*b, height-2*b, radius-b, steps)
        rows = [inset-Z*(depth*.5), edge-Z*(depth*.5-b),
                edge+Z*(depth*.5-b), inset+Z*(depth*.5)]
        self.wrap(np.asarray(rows)+p, col, back)

    def cylinder(self, p, radius, thickness, col, n=28, bevel=.0008):
        b = min(thickness*.46, radius*.48, bevel)
        around = ring(1., n)[:-1]
        rows = [around*radius-Z*thickness, around*radius-Z*b, around*(radius-b)]
        self.wrap(np.asarray(rows)+p, col, False)

    def line(self, points, width, col):
        """Flat ink stroke in the local XY plane, for gauge and button legends."""
        p = np.array(points, float)
        d = normal(np.gradient(p, axis=0))
        v = normal(np.cross(d, Z))*width*.5
        self.patch(np.stack([p-v, p+v]), col, Z)


# Single-stroke lettering for small engraved markings. The origin is at the
# lower left in a 6 x 10 unit cell, avoiding font assets or screen-space labels.
GLYPHS = {
    '0':['105061685919080110'], '1':['173930','1050'], '2':['071959686655010060'],
    '3':['08195968665525','25556461501001'], '4':['50590464'], '5':['690905556461501001'],
    '6':['59190801105061645505'], '7':['09696520'], '8':['155566685919080615','155564615010010415'],
    '9':['10616859190806155565'],
    'A':['003960','1353'], 'D':['00094968614000'], 'E':['69090060','0555'],
    'F':['690900','0555'], 'G':['681908011050646434'], 'H':['0009','0565','6069'],
    'I':['3039'], 'K':['0009','690460'], 'L':['090060'], 'M':['0009356960'],
    'N':['00096069'], 'O':['105061685919080110'], 'P':['00095968655505'],
    'R':['00095968655505','3560'], 'S':['69190806155461501001'], 'T':['0969','3930'],
    'U':['090110506169'], 'V':['093069'], 'X':['0960','0069'],
    '/':['0069'], '+':['3138','0565'], '-':['0565'], '.':['3031'], ' ':[],
}


def text(mesh, label, p, height, col, spacing=.94, thickness=.105):
    step = height*spacing
    start = np.asarray(p)-X*(.5*(len(label)-1)*step+.3333*height)-Y*(.5*height)
    for i, letter in enumerate(label):
        for line in GLYPHS[letter]:
            q = np.array([int(x) for x in line]).reshape(-1, 2)/9.
            points = start+X*(step*i)+height*(q[:, :1]*X+q[:, 1:]*Y)
            mesh.line(points, height*thickness, col)


def segment(mesh, p, h, place, col=ACTIVE):
    """Seven independently switched strokes share a single body draw call."""
    coords = [(0.,1.,0.),(.291,.75,1.),(.291,.25,1.),(0.,0.,0.),
              (-.291,.25,1.),(-.291,.75,1.),(0.,.5,0.)]
    for i, (x, y, vertical) in enumerate(coords):
        mesh.joint = (place, i)
        offset = (Y if vertical else X)*h*(.193 if vertical else .227)
        centre = p+(X*x+Y*(y-.5))*h
        mesh.line([centre-offset, centre+offset], .123*h, col)
    mesh.joint = (0, 0)


def dial(m, rev):
    m.cylinder(Z*.004, .077, .012, ABS, 76)
    m.cylinder(Z*.005, .0738, .005, SATIN, 76)
    m.cylinder(Z*.0055, .071, .003, SHADE, 76)
    m.cylinder(Z*.006, .0682, .002, FACE, 76)
    m.tube(ring(.0731, 80)+Z*.0058, .00086, CHROME, 5, True)
    m.tube(ring(.0677, 80)+Z*.0066, .00078, SATIN, 5, True)
    ink = Z*.00642
    count, every = (70,10) if rev else (45,5)
    for i, t in enumerate(np.linspace(-EXTENT, EXTENT, count+1)):
        marker = vec(math.sin(t), math.cos(t), 0.)
        col = RED if rev and i>=52 else PAPER
        large = i%every==0
        length = .010 if large else .0067 if rev and i%5==0 else .0045
        m.line([ink+marker*.0651, ink+marker*(.0651-length)], .00174 if large else .00093, col)
        if large:
            value = i//every if rev else 20*(i//every)
            size = .0098 if rev else .0082
            text(m, str(value), ink+marker*.0456, size, col, .88, .164)
    if rev:
        a = -EXTENT+2*EXTENT*5.2/7.
        band = np.stack([ring(r, 24, a, EXTENT)+ink for r in (.0656,.067)])
        m.patch(band, RED, Z)
        text(m, 'X1000', ink-Y*.0315, .0053, MILD)
        text(m, 'RPM', ink-Y*.0419, .0044, MILD)
    else:
        text(m, 'KM/H', ink-Y*.035, .006, MILD)
    m.tube(ring(.0204, 48, -EXTENT, EXTENT)+ink, .00047, DULL, 4)
    m.cylinder(Z*.0113, .0113, .005, RUBBER, 32)
    m.cylinder(Z*.0118, .0084, .003, SATIN, 28)


def cluster(m):
    # A deep overhang shields the dials. The low edge leaves room for the
    # bonnet and the first few metres of road at the normal driving FOV.
    with m.at(PANEL, rotation(X, PANEL_TILT)):
        m.pad((0.,.002,-.044), (.420,.187,.085), .073, DASH, .014, 8)
        m.pad((0.,0.,-.001), (.399,.169,.028), .076, SHADE, .006, 9)
        m.pad((0.,0.,.012), (.386,.161,.006), .071, PIANO, .002, 9)
        a = np.linspace(-1.,1.,45)
        hood = coords(a*.213, .104-.026*a*a-.062*a**10, .016-.036*a**4)
        m.patch(np.stack([hood-Z*.094,hood,hood+Z*.019-Y*.003,hood+Z*.022-Y*.008,
                          hood+Z*.017-Y*.014,hood-Z*.035-Y*.018]), DASH, Y)
        m.tube(hood+Z*.018-Y*.011,.0022,SOFT,6)
        for side in (-1, 1):
            with m.at(X*side*SPACING+Z*.016, np.diag([.917,.917,1.])):
                dial(m, side<0)
        m.pad((0.,.003,.016),(.058,.114,.008),.006, ABS)
        m.pad((0.,.003,.020),(.052,.106,.005),.003, SCREEN)
        front = Z*.0233
        for i in range(3):
            segment(m, front+Y*.021+X*((i-1)*.0148), .019, i+1)
        text(m, 'KM/H', front-Y*.028, .0046, MILD)
        m.line([front+vec(-.022,.006,0.),front+vec(.022,.006,0.)],.00081,DULL)
        segment(m, front+vec(.0075,-.007,0.), .015, 4)
        m.joint = (5,0)
        text(m,'D',front+vec(-.0095,-.007,0.),.013,LAMP,thickness=.161)
        m.joint = (6,0)
        text(m,'N',front+vec(-.0095,-.007,0.),.013,LAMP,thickness=.161)
        m.joint = (7,0)
        text(m,'R',front+vec(-.0095,-.007,0.),.013,AMBER,thickness=.161)
        for s in (-1,1):
            m.joint = (8 if s<0 else 9,0)
            q = vec(s*.017,.043,.0236)
            m.line([q-s*X*.0058,q+s*X*.005],.0023,LAMP)
            m.line([q-Y*.005,q+s*X*.005,q+Y*.005],.0022,LAMP)
        m.joint = (10,0)
        m.line([vec(-.004,.04,.0237),vec(-.004,.047,.0237),vec(.0002,.046,.0237),
                vec(.002,.043,.0237),vec(.0002,.04,.0237),vec(-.004,.04,.0237)],.001,LAMP)
        for i in (-1,0,1):
            m.line([front+vec(.003,.043+.0027*i,0.),front+vec(.007,.042+.0027*i,0.)],.00095,LAMP)
        m.joint = (0,0)


def needle():
    # A shared mesh, independently pivoted by the speedometer and tachometer.
    m = Interior()
    m.patch([[[-.0034,-.014,.0],[.0034,-.014,.0]],
             [[-.0014,.061,.0],[.0014,.061,.0]]], RED, Z)
    m.line([Y*.003+Z*.00023,Y*.058+Z*.00023], .00119, AMBER)
    m.cylinder(Z*.002, .0088, .004, PIANO, 24)
    m.cylinder(Z*.0026, .0054, .001, SATIN, 20)
    m.cylinder(Z*.003, .0041, .001, CAP, 20)
    return m


def steering():
    m = Interior()
    # Rim thickness, leather palm swell and an inset thumb rest.
    u,v = uvgrid(16, 136)
    theta, arc = u*math.tau, v*math.tau
    x,y = np.sin(arc),np.cos(arc)
    radial = coords(x, y, .0)
    centre = radial*.172
    centring = np.exp(-((y-.24)/.208)**2)
    width = (.0182+.0054*centring+.0015*np.sin(arc*12.)**2)[...,None]
    ridge = np.cos(theta)[...,None]*radial+np.sin(theta)[...,None]*Z
    material = np.where((abs(y)<.546)[...,None], GRIP, RIM)
    m.patch(centre+ridge*width, material, ridge, True, coords(u,v*8.))
    # Raised saddle stitch on the inner front edge of the steering rim.
    m.tube(ring(.1581,124)+Z*.0118, .00113, RUBBER, 5, True)
    for i in range(118):
        a = math.tau*i/118.
        path=ring(1.,1,a,a+.034)
        thick=.0182+.0054*np.exp(-((path[:,1]-.24)/.208)**2)+.0015*np.sin(a*12.)**2
        q=.172*path+(-.61*path+Z*.794)*(thick[:,None]+.00082)
        m.line(q,.00121,THREAD)
    for angle in (-2.228,-.934,.934,2.228):
        aim = X*math.sin(angle)+Y*math.cos(angle)
        a = np.linspace(0.,math.tau,16)
        m.tube(.172*aim+.0196*(aim*np.cos(a[:,None])+Z*np.sin(a[:,None])),
               .00112, SHADE, 4, True)
    m.tube(ring(.173,12,-.041,.041)+Z*.0195,.00165,STITCH,5)
    boot = np.array([[-.094,.027,.014],[-.086,.047,.015],[-.049,.057,.020],
                     [.049,.057,.020],[.086,.047,.015],[.094,.027,.014],
                     [.058,-.043,.011],[.036,-.069,.012],[-.036,-.069,.012],[-.058,-.043,.011]])
    for side in (-1,1):
        m.pad((.116*side,.0,-.004),(.102,.058,.032),.019, ABS,.008,5,True)
        path=np.array([[.15,.020,.013],[.126,.023,.014],[.086,.024,.016],
                       [.068,-.044,.009],[.046,-.091,.002],[.034,-.149,.003]])
        m.tube(path*[side,1.,1.], [.009,.014,.017,.024,.017,.013], ABS,9)
        edge=np.array([[.159,-.008,.016],[.132,-.016,.018],[.094,-.016,.022],
                       [.083,-.028,.024],[.054,-.082,.019],[.032,-.147,.017]])
        trim=edge*[side,1.,1.]
        m.tube(trim,[.0029,.0038,.0038,.004,.0047,.0049],TIN,7)
        m.tube(trim-Z*.002+X*.005*side,.0028,SATIN,6)
        with m.at(vec(.121*side,.000,.017),rotation(Y,-.16*side)):
            m.pad(Z*.0,(.054,.031,.011),.009, PIANO)
            for i in (-1,1):
                m.pad(X*i*.0125+Z*.005,(.0217,.022,.006),.005,CAP)
                p=X*i*.0125+Z*.0085
                if side<0:
                    text(m,'+' if i<0 else '-',p,.010,MILD)
                else:
                    m.line([p-X*.003*i-Y*.004,p+X*.002*i,p-X*.003*i+Y*.004],.0014,MILD)
    m.wrap([boot*.96-Z*.063,boot*1.04-Z*.021,boot*1.04,boot+Z*.005,boot*.93+Z*.012],RIM)
    m.wrap([boot*.951+Z*.012,boot*.914+Z*.021,boot*.827+Z*.027],LEATHER)
    m.tube(boot*.921+Z*.018,.0014,RUBBER,5,True)
    p=Z*.048
    m.ellipsoid(p,[.029,.021,.005],TIN,32,8)
    m.ellipsoid(p+Z*.0018,[.025,.017,.0048],PIANO,28,8)
    # The same abstract swept emblem as the front grille on the road model.
    m.tube([p+vec(-.016,.007,.006),p+vec(.0,-.006,.007),p+vec(.016,.008,.006)],
           [.002,.0028,.002],CHROME,7)
    text(m,'SRS',vec(0.,-.041,.0476),.007,DULL)
    return m


def vent(m, width=.116):
    m.pad(Z*.0, (width+.012,.084,.026),.019, ABS,.003)
    m.pad(Z*.012,(width,.074,.011),.013, SATIN,.002)
    m.pad(Z*.017,(width-.006,.067,.006),.010, SHADE,.002)
    for k in (-1,0,1):
        m.box(X*(width*.263*k)+Z*.021,(.0024,.058,.004),DASH)
    for k in range(5):
        m.box(Y*(.0117*(k-2))+Z*.023,(width-.016,.0039,.013),CAP,rotation(X,.17))
    m.pad(vec(-.010,0.,.031),(.027,.010,.009),.003,ABS)
    m.pad(vec(-.010,.0005,.036),(.022,.003,.003),.0014,TIN)


def knob(m, centre, radius, value, marking):
    with m.at(centre):
        m.cylinder(Z*.002, radius*1.25, .006, SHADE, 32)
        m.cylinder(Z*.006, radius*1.09, .006, SATIN, 32)
        m.cylinder(Z*.018, radius, .017, RUBBER, 32)
        m.cylinder(Z*.019, radius*.86, .002, ABS, 32)
        for t in np.linspace(.0,math.tau,24,endpoint=False):
            q = vec(math.sin(t),math.cos(t),0.)
            m.line([q*radius*.92+Z*.0181,q*radius+Z*.0181],.0012,CAP)
        m.tube(ring(radius*.83,24)+Z*.019,.00095,TIN,4,True)
        d=vec(math.sin(value),math.cos(value),0.)
        m.line([Z*.0195+d*radius*.48,Z*.0195+d*radius*.86],.00184,PAPER)
        if marking:
            m.line(ring(radius*1.36,20,-2.14,-.27)+Z*.0014,.0029,tone('4b94c5',10))
            m.line(ring(radius*1.36,20,.27,2.14)+Z*.0014,.0029,RED)
        else:
            for t in np.linspace(-2.2,2.2,6):
                d=vec(math.sin(t),math.cos(t),0.)
                m.line([Z*.0015+d*radius*1.27,Z*.0015+d*radius*1.48],.001,MILD)


def console(m):
    # The trip display faces the driver above the vents so that the
    # distance stays legible at a narrow driving field of view.
    with m.at(vec(.0,.825,-.552), rotation(Y,-.068)@rotation(X,-.166)):
        m.pad(Z*-.025,(.324,.301,.122),.038, SOFT,.011,5)
        m.pad(Z*.035,(.304,.286,.018),.023, SATIN,.004,5)
        m.pad(Z*.044,(.293,.278,.006),.018, ABS,.002,5)
        for side in (-1,1):
            with m.at(vec(.078*side,.0,.047)):
                vent(m,.105)
        p=vec(.0,.0,.054)
        m.pad(p,(.031,.057,.014),.006,CAP)
        m.line([p+vec(-.010,-.006,.0074),p+vec(.0,.011,.0074),
                p+vec(.010,-.006,.0074),p+vec(-.010,-.006,.0074)],.0024,RED)
        m.pad(vec(.0,.090,.051),(.268,.086,.011),.008,PIANO)
        m.pad(vec(.0,.092,.058),(.158,.059,.009),.004,SCREEN)
        # A true trip counter, integrated from velocity by car_interior.gd.
        start=Z*.064+Y*.090
        text(m,'TRIP',start+vec(-.048,.002,.0),.0076,MILD)
        for k in range(4):
            segment(m,start+X*(.017*k-.013)+(X*.008 if k==3 else ZERO)+Y*.003,.019,11+k)
        text(m,'.',start+vec(.034,-.006,0.),.010,ACTIVE,thickness=.183)
        text(m,'KM',start+vec(.063,.002,.0),.0058,MILD)
        for s in (-1,1):
            knob(m,vec(.107*s,.090,.058),.0165,s*.4,False)
        m.line([vec(-.138,-.049,.048),vec(.138,-.049,.048)],.0018,SATIN)
        for x in (-1,0,1):
            knob(m,vec(x*.082,-.095,.049),.024,x*1.12,x==-1)


def dashboard(m):
    # Broad injection-moulded dash sweeps back towards the doors, with a
    # separate shelf down behind the instrument binnacle to meet the cowl.
    x = np.linspace(-.786,.786,43)
    k = (x/.786)**2
    levels = [(.56,-1.082),(.891,-1.082),(.933,-.978),(.946,-.865),(.946,-.765),
              (.934,-.690),(.917,-.622),(.887,-.560),(.866,-.538),(.817,-.523),
              (.743,-.541),(.685,-.585),(.641,-.604),(.587,-.687),(.52,-1.012)]
    profile=[]
    for y,z in levels:
        crest=.017*np.exp(-((x+.378)/.27)**2)*(.5+.5*math.tanh((y-.858)*29.))
        upper=y>.817
        profile.append(coords(x,y+crest-(.032*k if upper else .014*k),z+.061*k))
    profile=np.array(profile)
    # Recess for the twin dials. They sit closer to the windscreen than the
    # steering column so the upper rim naturally frames them from the seat.
    region=np.clip((.249-abs(x+.378))/.034,0.,1.)
    for j in range(6,13):
        profile[j,:,2]-=region*max(0.,levels[j][1]+.702)
        profile[j,:,1]-=.028*region
    profile[6:12,:,2]-=.05*np.clip((.181-abs(x))/.032,0.,1.)
    m.patch(profile,DASH,Z)
    for side in (-1,1):
        edge=profile[:,0 if side==-1 else -1]
        m.patch(np.stack([edge,np.broadcast_to(edge.mean(0),edge.shape)]),DASH,side*X)
    for i in (-1,1):
        with m.at(vec(.308*i,.945,-.904), rotation(X,-1.50)):
            m.pad((0.,.0,.0),(.476,.043,.009),.014,SHADE)
            for k in range(28):
                m.box(vec((k-13.5)*.016,.0,.005),(.0038,.033,.004),CAP)
    # Door vents and seam stitching on the passenger side.
    for sign in (-1,1):
        with m.at(vec(sign*.686,.818,-.486), rotation(Y,-.12*sign)@rotation(X,-.16)):
            vent(m,.103)
    for z in (-.548,-.541):
        a=np.linspace(.15,.633,24)
        y=.785-.027*(a/.64)**2
        m.tube(coords(a,y,z+.065*(a/.786)**2), .00134, THREAD, 5)
    m.pad(vec(.386,.714,-.516),(.456,.138,.059),.017,SOFT,.005,4)
    m.pad(vec(.386,.739,-.483),(.131,.031,.013),.009,ABS)
    m.pad(vec(.386,.742,-.475),(.112,.007,.006),.003,SATIN)
    m.tube([vec(.124,.811,-.515),vec(.274,.811,-.506),vec(.626,.797,-.473),
            vec(.753,.783,-.442)],.009, SATIN,7)
    for s in (-1,1):
        m.pad(vec(.692*s,.698,-.488),(.165,.113,.075),.024,DASH)
    with m.at(WHEEL,rotation(X,WHEEL_TILT)):
        m.tube([Z*-.015,Z*-.10,Z*-.244],[.032,.037,.044],RUBBER,20)
        m.pad(Z*-.119-Y*.034,(.152,.073,.159),.027,DASH,.009)
        for side in (-1,1):
            q=vec(side*.157,-.012,-.066)
            m.tube([vec(side*.052,-.013,-.089),q,q+side*X*.067],
                   [.010,.012,.014],ABS,12,False,True)
            m.tube([q,q+side*X*.018,q+side*X*.063],
                   [.016,.018,.018],RUBBER,12,False,True)
            p=q+X*.017*side+Z*.018
            m.line([p-Y*.007,p+Y*.007],.0015,MILD)
            text(m,'I',p+side*X*.013,.010,MILD)
            text(m,'O',p+side*X*.026,.008,MILD)
    cluster(m)
    console(m)


def doors(m):
    for side in (-1,1):
        face = rotation(Y, -side*math.pi*.5)
        with m.at(X*side*.755,face):
            for centre,w in ((-.267,1.083),(.812,1.014)):
                p=vec(side*centre,.646,.0)
                m.pad(p,(w,.562,.104),.082,SOFT,.019,5,True)
                m.pad(p+vec(.0,.024,.044),(w*.898,.304,.044),.057,SEAT,.012,5)
                m.pad(p+vec(.0,.139,.064),(w*.858,.022,.015),.008,SATIN,.003)
                m.pad(p+vec(.0,.143,.070),(w*.849,.008,.008),.003,TIN)
                m.pad(p+vec(-.016,.025,.077),(w*.681,.072,.089),.022,LEATHER,.009)
                m.pad(p+vec(-.016,.050,.109),(w*.647,.016,.018),.006,SOFT)
                m.tube([p+vec(-.256,.055,.121),p+vec(.227,.055,.121)],.00153,THREAD,5)
                handle=p+vec(-side*.213,.167,.089)
                m.pad(handle,(.188,.058,.045),.018,RUBBER)
                m.tube([handle+vec(-side*.061,-.008,.021),handle+vec(side*.044,.008,.032),
                        handle+vec(side*.063,.007,.023)],.0103,TIN,9)
                m.pad(p+vec(.0,-.157,.066),(w*.791,.102,.056),.022,DASH)
                if centre<0.:
                    for j in range(2 if side<0 else 1):
                        for k in range(2):
                            with m.at(p+vec(side*(-.133+j*.060),.068,.064+.026*k),rotation(X,-1.25)):
                                m.pad(Z*.0,(.046,.026,.008),.004,ABS)
                                m.line([vec(-.008,.0,.005),vec(.008,.0,.005)],.0012,MILD)


def seats(m):
    m.box((0.,.309,.145),(1.54,.132,2.70), CARPET)
    m.pad((.0,.495,-.084),(.311,.223,1.332),.037,DASH,.013,5,True)
    with m.at(vec(.0,.644,-.120),rotation(X,-math.pi*.5)):
        m.pad(Z*-.012,(.226,.716,.058),.03,CAP,.009)
        m.pad(Y*.133,(.174,.306,.031),.041,SATIN,.009)
        m.pad(Y*.133+Z*.011,(.133,.263,.026),.029,LEATHER)
        m.pad(Y*-.15+Z*.082,(.197,.312,.124),.048,LEATHER,.016,5,True)
        q=Y*.140+Z*.13
        m.tube([Y*.165,q],[.042,.016],ABS,16)
        m.ellipsoid(q,(.038,.052,.044),LEATHER,20,10)
        m.ellipsoid(q+Z*.024,(.034,.044,.023),SATIN,20,10)
        text(m,'P R N D',q+Z*.0475,.008,MILD)
    for rear in (False,True):
        for side in (-1,1):
            base=vec(.378*side,.464 if not rear else .393,.148 if not rear else 1.013)
            with m.at(base,rotation(Y,math.pi)):
                with m.at(vec(.0,.137,.205),rotation(X,-math.pi*.5)):
                    m.pad(Z*.0,(.464,.466,.145),.069,LEATHER,.023,6,True)
                    m.pad(Z*.059,(.312,.413,.047),.041,CLOTH,.015)
                with m.at(vec(.0,.498,.017),rotation(X,-.14)):
                    m.pad(Z*.0,(.475,.602,.126),.071,SEAT,.022,6,True)
                    m.pad(Z*.054,(.336,.541,.067),.047,CLOTH,.019,5)
                    for sign in (-1,1):
                        m.ellipsoid(vec(.186*sign,.0,.054),(.051,.254,.079),LEATHER,14,10)
                        m.tube([vec(sign*.129,-.248,.088),vec(sign*.134,.252,.088)],.0019,THREAD,6)
                        m.tube([vec(sign*.076,.263,.0),vec(sign*.076,.372,.0)],.008,TIN,8)
                    for y in (-.164,-.102,.045,.112):
                        m.tube([vec(-.129,y,.087),vec(.0,y,.090),vec(.129,y,.087)],.0016,SEAT,6)
                    m.pad(vec(.0,.356,-.008),(.253,.181,.126),.045,LEATHER,.024,6,True)
                    m.tube([vec(-.11,.397,.05),vec(.0,.402,.055),vec(.11,.397,.05)],.00156,THREAD,6)
    m.pad(vec(.0,.961,1.198),(1.468,.067,.417),.024,SEAT,.008,4,True)


def roof(m, car):
    # The windshield edge, side apertures, roof arcs and B pillar share the
    # shell's own analytic surface, including its non-linear cross sections.
    def canopy(u,t,a):
        return car.canopy(u,t,-a)*FACING
    u,v=uvgrid(32,14)
    roofline=canopy(v,1.,2.*u-1.)-Y*.023
    m.patch(roofline, LINING,-Y)
    for side in (-1,1):
        inside=-X*side
        def rail(x,t,depth=.0):
            return canopy(x,t,side)+inside*depth
        for above in (False,True):
            t=.895+.105*v if above else .080*v
            q=rail(u,t,.034)
            rim=rail(u[0],.898 if above else .078)
            m.patch(q, LINING if above else DASH,inside)
            if above:
                m.patch([q[-1],rail(u[0],1.)-Y*.022],LINING,-Y)
                m.patch([q[0],rim], RUBBER,-Y)
                m.tube(q[0],.0057,SOFT,6)
            else:
                wall=rail(u[0],.078,.101)-Y*.046
                m.patch([rim,q[-1],wall],SOFT,Y)
                m.patch([wall,wall-Y*.255],DASH,inside)
                m.tube(q[-1],.0057,SHADE,6)
        for lo,hi in ((.0,.119),(.463,.505)):
            u0=lo
            u1=hi+.034*v*v if hi==.119 else hi
            x=u0*(1.-u)+u1*u
            inner=rail(x,v,.045)
            pad=inner+inside*(.006+.012*np.sin(u*math.pi))[...,None]-Y*.013
            m.patch(pad, LINING if lo!=.463 else SOFT,inside)
            for k,sign in ((0,-1),(-1,1)):
                m.patch([pad[:,k],rail(x,v)[:,k]], RUBBER,-Z*sign)
                m.tube(pad[:,k],.0042,SOFT,6)
            if lo==.463:
                belt=rail(.48,np.linspace(.0,.73,12),.071)
                m.patch([belt-.026*Z,belt+.026*Z],SEAT,inside)
                with m.at(belt[-1],rotation(Y,-side*math.pi*.5)):
                    m.pad(Z*.0,(.063,.092,.032),.019,CAP)
                    m.pad(Z*.017,(.043,.011,.006),.004,SHADE)
        with m.at(canopy(.853,1.,side*.54)-Y*.048,rotation(X,1.52)):
            m.pad(Z*.0,(.345,.146,.026),.019,LINING,.008,4,True)
            m.tube([vec(-.149,.024,-.016),vec(-.149,.050,-.016),vec(.153,.050,-.016)],
                   .0046,SOFT,6)
        q=rail(np.linspace(.569,.770,14),.949,.092)-Y*.021
        q+=side*X*(np.linspace(-1.,1.,14)**4*.052)[:,None]
        m.tube(q,.0137,LINING,9,False,True)
    for side in (-1,1):
        end=1. if side==1 else 0.
        width=.916 if side==1 else .904
        def pane(a,t,offset=.0):
            return canopy(end,t,a)+(Z*side-Y*.45)*offset
        t=.101+v*.828
        for sign in (-1,1):
            bound=width-.026*t**4
            x=sign*(bound+u*(1.-bound))
            if side==1:
                # One moulded A pillar, meeting both aperture seals without
                # intersecting separately extruded side and front strips.
                width_at=width-.026*v**4
                front=pane(sign*width_at,v,.043)-sign*X*.017
                rear=canopy(.95-.024*v**4,v,sign)-sign*X*.045-Y*.013
                d=np.linspace(.0,1.,9)[None,:,None]
                line=front*(1.-d)+rear*d
                line+=np.sin(d*math.pi)*(-sign*X*.026+Z*.033)
                m.patch(line,LINING,-sign*X+Z)
                m.patch([line[:,0],pane(sign*width_at,v)[:,0]],RUBBER,-sign*X)
                m.patch([line[:,-1],canopy(.95-.024*v**4,v,sign)[:,0]],RUBBER,Z)
                m.tube(line[:,0],.0078,SOFT,6)
                m.tube(line[:,-1],.0053,DASH,6)
                continue
            lining=pane(x,t,.039)
            lining+=X*(-sign*.012)+Z*(side*.002)
            m.patch(lining,LINING,Z*side)
            m.patch([lining[:,0],pane(x,t)[:,0]],RUBBER,-sign*X)
            m.tube(lining[:,0],.0068,SOFT,7)
            m.patch([lining[:,-1],pane(x,t)[:,-1]-X*.037*sign],LINING,Z*side)
            m.tube(lining[:,-1],.013,LINING,8)
        m.patch(pane(2.*u-1.,v*.111,.015),DASH,Z*side)
        upper=pane(2.*u-1.,.923+v*.077,.026)
        m.patch(upper,LINING,Z*side)
        m.tube(upper[0],.0057,RUBBER,7)
        m.patch([upper[-1],roofline[-1 if side==1 else 0]],LINING,-Y)
    p=canopy(.811,1.,.0)-Y*.039
    with m.at(p, rotation(X,math.pi*.5)):
        m.pad(Z*.0,(.188,.204,.029),.043,LINING,.006)
        m.pad(Z*.013,(.157,.081,.008),.024,DULL)
        for s in (-1,1):
            m.pad(X*s*.031+Z*.019,(.051,.032,.011),.008,SOFT)


def mirror_set(m, lenses, car):
    anchor=car.canopy(1.,.906,.0)*FACING
    centre=vec(-.080,1.342,-.452)
    m.pad(anchor+Z*.022,(.089,.061,.041),.021,RUBBER)
    m.tube([anchor+Z*.02,anchor+Z*.064-Y*.029,centre-Z*.013],.013,ABS,9)
    axes=rotation(Y,-.352)@rotation(X,.081)
    with m.at(centre,axes):
        m.pad(Z*.0,(.241,.079,.036),.022,RUBBER,.009,5,True)
        m.pad(Z*.016,(.231,.069,.009),.018,ABS,.003,5)
        m.pad(-Y*.041,(.032,.013,.024),.003,CAP,.002,3,True)
    with lenses.at(centre,axes):
        rim=outline(.222,.060,.014,6)
        rim=np.vstack([rim,rim[:1]])
        plane=np.stack([rim,rim*0.])+Z*.0214
        lenses.patch(plane, PAPER, Z, uv=plane[:,:,:2]/[.222,.060]+.5)
    for side in (-1,1):
        stem=car.canopy(.879,.159,-side)*FACING
        # The stock mirror glass is a metal ellipse. Sit just in front of it.
        p=stem+vec(.171*side,.041,.027)
        u,v=uvgrid(38,7)
        a=math.tau*u
        d=coords(np.sin(a)*v,np.cos(a)*v,1.)
        q=p+d*vec(.092,.044,.067)
        q[...,2]+=.0027+.023*np.sqrt(1.-v*v)
        lenses.patch(q, PAPER,Z,uv=.5+d[:,:,:2]*.5,axis=(side,0.))
        m.tube(q[-1],.0032,ABS,6,True)
        # A triangular interior sail panel conceals the outer mirror stem.
        with m.at(stem-X*.035*side-Y*.023,rotation(Y,-side*math.pi*.5)):
            sail=np.array([[-side*.144,-.056,.0],[side*.048,-.056,.0],
                           [side*.044,.063,.0],[side*.031,.084,.0],[-side*.023,.068,.0]])
            m.wrap([sail-Z*.012,sail,sail*.944+Z*.005],DASH,True)
            m.cylinder(vec(.0,.012,.008),.031,.006,RUBBER,28)
            for x in range(-4,5):
                d=.0054*x
                h=math.sqrt(.025**2-d*d)
                m.line([vec(-h,.012+d,.009),vec(h,.012+d,.009)],.0024,CAP)


def window_mesh(car):
    # Blades stay on the original exterior mesh. Lamp covers are skipped.
    v,t=car.glazing.arrays()
    ids=t[(v[t,13]<.76).all(1)]
    active,indices=np.unique(ids,return_inverse=True)
    data=v[active].copy()
    data[:,:3]*=FACING
    data[:,3:6]*=-FACING
    data[:,8]=np.where(data[:,13]>.45,1.,np.where(data[:,13]>.26,2.,0.))
    glass=Interior()
    glass.v.append(data)
    glass.t.append(indices.reshape(-1,3)[:,::-1])
    glass.n=len(data)
    return glass


def roadside_index():
    """Index the actual road markings in 10 m cells for the three mirrors.

    Districts use the large street kit in game/districts.gd. Keep the 2D
    footprint of each kerb and painted rectangle. Half precision is enough
    inside one cell, even at the edge of town. The first map stores a
    one-based address as two bytes. Each stamp in the second map uses two
    RGBAH pixels, with a run length in the last channel of the first stamp.
    """
    raw=(OUT/'districts.bin').read_bytes()
    data=zlib.decompress(raw[4:])
    magic,_,meshes=struct.unpack_from('<4sII',data)
    if magic not in (b'LGR2',b'LGR3'):
        raise ValueError('Unknown district mesh format')
    pos=12
    for _ in range(meshes):
        verts,indices=struct.unpack_from('<II',data,pos)
        pos+=8+56*verts+4*indices
    groups,=struct.unpack_from('<I',data,pos)
    pos+=4
    records=[]
    for _ in range(groups):
        kind,count=struct.unpack_from('<II',data,pos)
        pos+=8
        stride=16 if magic==b'LGR3' and kind in (10,11,12,13,21,22) else 12
        if kind in (16,18,19,23):
            matrix=np.frombuffer(data,'<f4',count*stride,pos).reshape(-1,stride)
            records.append(np.c_[matrix,np.full(count,kind)])
        pos+=4*count*stride
    parts=np.concatenate(records)
    origin=np.array([-3100.,-1850.])
    size=np.array([840,700])
    centre=parts[:,[3,11]]-origin
    x_axis=parts[:,[0,8]]
    z_axis=parts[:,[2,10]]
    padded=.5*(np.abs(x_axis)+np.abs(z_axis))+.32
    lo=np.floor((centre-padded)*.1).astype(int)
    hi=np.floor((centre+padded)*.1).astype(int)
    if np.any(hi-lo>1):
        raise ValueError('Roadside part is longer than the indexing cell')
    # Duplicate stamps at tile borders to cover the full anti-aliasing band.
    entries=[]
    for dx,dz in ((0,0),(1,0),(0,1),(1,1)):
        cell=lo+[dx,dz]
        keep=((cell<=hi)&(cell>=0)&(cell<size)).all(1)
        entries.append(np.c_[cell[keep],np.flatnonzero(keep)])
    x,z,idx=np.concatenate(entries).T
    key=z*size[0]+x
    order=key.argsort(kind='stable')
    cells,starts,counts=np.unique(key[order],return_index=True,return_counts=True)
    if len(idx)>65535 or counts.max()>64:
        raise ValueError('Mirror lookup now exceeds packed index limits')
    lookup=np.zeros(size[::-1],'<u2')
    lookup.flat[cells]=starts+1
    w=np.linalg.norm(x_axis,axis=1)
    h=np.linalg.norm(z_axis,axis=1)
    stamps=np.zeros(((len(idx)+511)//512*512,8),'<f2')
    stamps[:len(idx),:7]=np.c_[centre[idx]-np.c_[x,z]*10.,
        normal(x_axis)[idx],w[idx]*.5,h[idx]*.5,parts[idx,12]][order]
    stamps[starts,7]=counts
    print(len(parts),'mirrored parts,',len(cells),'populated road cells')
    return lookup,stamps.reshape(-1,1024,4)


def validate(path):
    with path.open('rb') as f:
        magic,*pivots=struct.unpack('<4s13f',f.read(56))
        assert magic==b'CAB2' and np.allclose(pivots,[*EYE,*WHEEL,*PANEL,
            WHEEL_TILT,PANEL_TILT,SPACING,EXTENT]),'cabin pivots out of date'
        for part in ('cabin','wheel','needle','mirrors','windows'):
            nv,ni=struct.unpack('<II',f.read(8))
            assert 0<nv<1000000 and 0<ni<6000000 and ni%3==0,part
            vertices=np.frombuffer(f.read(nv*56),'<f4')
            indices=np.frombuffer(f.read(ni*4),'<u4')
            assert len(vertices)==nv*14 and np.isfinite(vertices).all(),part
            assert len(indices)==ni and indices.max()<nv,part
            assert np.abs(vertices[:nv*3]).max()<3.,part
            if part=='mirrors':
                assert set(vertices[nv*8:nv*10:2])=={-1.,0.,1.}
            if part=='cabin':
                materials=(vertices[nv*10+3::4]*32.).astype(int)
                assert materials.min()>=0 and materials.max()<=15
        maps=[]
        for dtype,stride in (('<u2',1),('<f2',4)):
            w,h,n=struct.unpack('<III',f.read(12))
            data=zlib.decompress(f.read(n))
            maps.append(np.frombuffer(data,dtype).reshape(h,w,stride))
        assert f.read()==b''
    lookup,rows=maps
    assert lookup.shape==(700,840,1) and rows.shape[1:]==(1024,4)
    assert np.isfinite(rows).all()
    stamps=rows.reshape(-1,8)
    starts=np.sort(lookup[lookup>0].astype(int)-1)
    counts=stamps[starts,7].astype(int)
    stop=starts[-1]+counts[-1]
    assert 0<counts.min()<=counts.max()<=64 and stop<=len(stamps)
    assert np.array_equal(starts[1:],(starts+counts)[:-1])
    assert np.allclose(np.linalg.norm(stamps[:stop,2:4],axis=1),1.,atol=.002)
    assert set(stamps[:stop,6])=={16.,18.,19.,23.}
    print('CAB2 verified,',len(starts),'occupied cells,',stop,'stamps')


def build():
    shell=Body(0)
    interior=Interior()
    mirrors=Interior()
    dashboard(interior)
    seats(interior)
    doors(interior)
    roof(interior,shell)
    mirror_set(interior,mirrors,shell)
    parts=[interior,steering(),needle(),mirrors,window_mesh(shell)]
    target=OUT/'car_interior.bin'
    temporary=target.with_suffix('.tmp')
    with temporary.open('wb') as f:
        f.write(struct.pack('<4s13f',b'CAB2',*EYE,*WHEEL,*PANEL,WHEEL_TILT,PANEL_TILT,SPACING,EXTENT))
        for name,part in zip(('cabin','wheel','needle','mirrors','windows'),parts):
            print(name,part.save(f))
        for texture in roadside_index():
            frame=texture.tobytes()
            packed=zlib.compress(frame,6)
            f.write(struct.pack('<III',texture.shape[1],texture.shape[0],len(packed)))
            f.write(packed)
    validate(temporary)
    temporary.replace(target)
    print(target.stat().st_size,'bytes')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Check existing meshes, pivots and mirror data')
    if parser.parse_args().check:
        validate(OUT/'car_interior.bin')
    else:
        build()

