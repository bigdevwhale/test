"""Interiors, curved framed car windows, instrument clusters and steering joints.

Everything shares the body axes with tools/road_cars.py. The clear panes are
batched separately so no exterior sheet ends up behind the window glass.
"""
from moving_mesh import *
from scipy.interpolate import PchipInterpolator

SHELL=colour("ffffff",.1)
MATTE=colour("17191b")
RUBBER=colour("202328")
BRIGHT=colour("c8c9ca",.512)
GLAZE=colour("a5c1c6",.141)
SMOKE=colour("677e8b",.341)
FRONT=colour("b4d2d3",.578)
LENS=colour("c4d2df",.822)
BUSBODY=colour("e4e6ed",.245)

def swatch(rgb,part=0):
    return colour(rgb,(part+.5)/32.)
TRIM=swatch("29272a")
MAT=swatch("191a1c")
PAD=swatch("3d3f41",1)
PIPING=swatch("646568",1)
SILVER=swatch("adaeaf",2)
INDICATOR=swatch("a0d4ef",3)
DISPLAY=swatch("467ba4",4)
DIAL=swatch("17171a",5)
SIGNAL=swatch("fff6df",6)
HANDLE=swatch("e8b042",1)
RECLINE=rotation(X,-.162)

class Cabin(Mesh):
    def padded(self,p,w,d,h,c,sides=12,rot=RECLINE):
        # Rounded cross-sections and rolled edges of injection moulded seats.
        a=np.linspace(0.,math.tau,sides+1)[None,:]
        y=np.array([-.5,-.415,.378,.469,.5])[:,None]
        sizes=np.array([.819,.998,1.,.945,.799])[:,None]
        def bend(x):return np.sign(x)*abs(x)**.495
        local=coords(.5*w*bend(np.sin(a))*sizes,h*y,.5*d*bend(np.cos(a))*sizes)
        q=p+local@rot.T
        self.patch(q,c,local@rot.T,True)
        for side,j in [(-1,0),(1,-1)]:
            center=p+rot@(Y*side*.5*h)
            self.patch(np.stack([q[j],np.broadcast_to(center,q[j].shape)]),c,rot@Y*side)

    def seat(self,base,dy,shade,at_back=False):
        # A low front seat leaves room to bend the knees and sit on
        # the cushion. Retain the height and bolster of the headrest.
        sink=.0 if at_back else .203
        self.padded(base+vec(0.,.144-sink,.249),.454,.474,.132,PAD,12,np.eye(3))
        self.padded(base+vec(0.,.474-sink*.5,.018),.443,.12,.622+sink,shade)
        self.padded(base+vec(.0,.498-sink*.5,.054),.286,.106,.521+sink,PAD)
        for s in (-1,1):
            self.ellipsoid(base+vec(.166*s,.476,.066),[.048,.272,.072],shade,9,6,RECLINE)
            self.tube([base+vec(.062*s,.713,-.013),base+vec(.062*s,.756+dy,-.023)],.0072,SILVER,6)
            if not at_back:
                self.tube([base+vec(s*.107,.633,.085),base+vec(s*.116,.523,.104),base+vec(s*.119,.367,.129)],.0024,PIPING,4)
        head=base+vec(0.,.826+dy,-.024)
        self.padded(head,.257,.131,.189,shade)
        self.tube([head+vec(-.111,.05,.058),head+vec(.0,.061,.067),head+vec(.111,.05,.058)],.0037,PIPING,4)
        if not at_back:
            for y1 in [.328,.454,.538,.627]:
                self.tube([base+vec(k,y1,.104-(y1-.48)*.14)for k in [-.129,.0,.129]],.0022,TRIM,4)

    def wheel(self,p):
        pivot=len(self.v)
        a=np.linspace(0,math.tau,39)
        up=normal(Y+Z*.304)
        self.tube(p+.167*(np.sin(a)[:,None]*up+np.cos(a)[:,None]*X),.0175,MAT,8,True)
        self.tube([p,p+.328*Z-.123*Y],[.029,.056],TRIM,9)
        self.padded(p,.182,.047,.099,TRIM,12,rotation(X,.294))
        for s in (-1,1):
            self.tube([p+.047*X*s,p+.162*X*s],[.027,.017],TRIM,7)
            self.tube([p+vec(s*.048,-.019,-.016),p+vec(s*.147,-.014,-.019)],.0031,SILVER,5)
            self.tube([p+vec(s*.028,-.012,.0),p-up*.159+X*(s*.029)],.012,MAT,6)
        self.disk(p-Z*.028,-Z,.018,SILVER,12)
        self.disk(p-Z*.029,-Z,.012,MAT,12)
        for part in self.v[pivot:]:
            part[:,8:10]=p[1:3]

    def dashboard(self,p,side=.379):
        # Instruments sit in a recessed binnacle, the display is angled up.
        self.padded(p,.426,.211,.174,TRIM,14)
        for s in (-1,1):
            q=p+vec(.073*s,.017,-.116)
            self.disk(q,-Z,.067,SILVER,18)
            self.disk(q-Z*.002,-Z,.058,DIAL,16)
            self.tube([q-Z*.003,q+vec(.029*s,.034,-.004)],.0032,swatch("e5603c",3),4)
            for a in np.linspace(-2.2,2.2,13):
                m=q+vec(.0,.0,-.004)+.046*(X*math.sin(a)+Y*math.cos(a))
                self.disk(m,-Z,.00244,INDICATOR,4)
        face=p-X*side
        self.padded(face,.263,.083,.194,MAT,8)
        self.box(face-.047*Z,[.224,.139,.009],DISPLAY,rotation(X,-.167))
        for k in (-1,0,1):
            q=face+vec(k*.064,-.139,-.04)
            self.disk(q,-Z,.023,SILVER,12)
            self.disk(q-Z*.002,-Z,.019,PAD,12)
        for x in (-.69,-.221,.221,.69):
            pos=face+vec(x,-.036,-.032)
            self.box(pos,[.118,.074,.056],TRIM)
            for k in range(4):self.box(pos+vec(.0,.014*k-.019,-.031),[.097,.004,.007],PIPING)

    def car(self,car):
        ht=car.rise
        extra=[.0,.024,.052,-.015][car.i]
        base=.441+.78*ht
        shade=[swatch("37373a",1),swatch("43332b",1),swatch("282d33",1),swatch("41444a",1)][car.i]
        # Floor, sill liners, dashboard and upholstered door armrests.
        self.box((.0,.194,.0),(1.524,.093,2.81),TRIM)
        self.padded(vec(.0,.832+ht,.818),1.517,.553,.226,PAD,14,np.eye(3))
        self.padded(vec(.0,.858+ht,.7),1.474,.314,.18,TRIM,18,rotation(X,-.078))
        for s in (-1,1):
            self.box([.785*s,.648+ht*.5,-.155],[.064,.608,2.522],PAD)
            for z in (-.851,.175):
                self.box([.729*s,.725+ht,z],[.07,.062,.469],TRIM)
                self.box([.7*s,.827+ht,z+.136],[.046,.022,.107],SILVER)
                self.tube([vec(.72*s,.77+ht,z+.061),vec(.691*s,.77+ht,z-.084)],.011,SILVER,6)
            self.seat(vec(.378*s,base,-.286),-.011,shade)
            self.seat(vec(.367*s,base-.068,-1.003),-.027+extra*.68,shade,True)
        self.padded(vec(.0,.674+extra,-.063),.226,.518,.13,PAD,12,np.eye(3))
        self.padded(vec(.0,.666+extra,.217),.222,.302,.084,SILVER,12,np.eye(3))
        self.tube([vec(0,.676+extra,.252),vec(.0,.789+extra,.224)],.018,TRIM,8)
        self.ellipsoid(vec(.0,.792+extra,.218),[.032,.04,.034],MAT,10,6)
        # rear shelf and low rear brake repeater
        self.box([0,.956+ht,-1.217],[1.468,.054,.357],PAD)
        self.padded(vec(.0,1.005+ht,-1.265),.264,.177,.066,TRIM)
        self.dashboard(vec(.378,.941+ht,.553))
        wheel=vec(.378,.941+ht*.78,.418)
        self.wheel(wheel)
        # Mirror and visor pair mounted under the roof.
        pivot=car.canopy(1.,.907,0.)
        self.tube([pivot-Z*.028,pivot-.089*Y-.137*Z],.0145,TRIM,7)
        mirror=pivot-.092*Y-.136*Z
        self.padded(mirror,.223,.037,.069,MAT,10)
        self.box(mirror-Z*.023,[.207,.056,.009],swatch("73818b",2))
        for s in (-1,1):
            self.padded(car.canopy(.851,1.,s*.54)-Y*.04,.332,.143,.019,PIPING,10)

def strip(mesh,a,b,shade,normal_):
    mesh.patch(np.stack([a,b]),shade,normal_)

def wiper(b,anchor,top,q):
    # The joint stores the exact pivot and slope of this windscreen. The
    # renderer can then sweep both the arm and rubber blade in that plane.
    delta=top-anchor
    slope=math.atan2(delta[1],-delta[2])
    start=len(b.v)
    b.joint=(4.+slope,anchor[2])
    b.tube(q,.009,RUBBER,6)
    b.tube(q+Y*.006+Z*.004,.005,MATTE,5)
    b.tube([anchor,q[len(q)//2-1]+Z*.015,q[len(q)//2]],.0083,RUBBER,6)
    for patch in b.v[start:]:patch[:,6:8]=anchor[:2]
    b.joint=(0,0)
    b.ellipsoid(anchor,[.016,.016,.018],RUBBER,9,6)

def car_glass(b,openings=None):
    # Side openings share their boundary curves with the pillars and seals.
    u,v=uvgrid(24,12)
    b.patch(b.canopy(v,1.,2.*u-1.),SHELL,Y)
    roof=b.canopy(v,1.,2.*u-1.)-.017*Y
    b.inside.patch(roof,PAD,-Y)
    for s in (-1,1):
        right=s*X
        # A/C pillars follow the curved rear panel, including the small
        # extra quarter light on an estate.
        a0=[.119,.053,.098,.089][b.i]
        division=.486 if b.i==0 else .533
        sections=[(a0,division-.023),(division+.019,.95)]
        if b.rack or b.i==3:
            sections=[(a0,.209),(.232,division-.023),(division+.019,.95)]
        if openings is not None:
            sections=openings
            a0=sections[0][0]
        def edge(x,t):
            back=np.maximum(.0,1.-(x-a0)/.091)
            front=np.maximum(.0,1.-(.95-x)/.195)
            return x+.034*back*t*t-.024*front*t**4
        low=.078 if b.i!=2 else .066
        high=.898
        def rail(x,t,extra=.0):return b.canopy(x,t,s)+extra*right
        q=np.unique(np.r_[np.linspace(.0,1.,21),np.asarray(sections).ravel()])
        b.patch(rail(q[None,:],v*low),SHELL,right)
        b.patch(rail(q[None,:],high+v*(1.-high)),SHELL,right)
        rim=rail(q,.0)
        seam=b.lid((1.-q)*b.rear+q*b.front,np.full(len(q),s))
        strip(b,seam,rim,SHELL,right)
        lower=rail(q,low)
        b.inside.patch(np.stack([lower,lower-right*.087-Y*.025]),PAD,Y)
        b.inside.patch(np.stack([lower-right*.087-Y*.025,lower-right*.085-Y*.287]),PAD,-right)
        for k,(lo,hi) in enumerate(sections):
            t=low+(high-low)*v
            x0=edge(lo,t)
            x1=edge(hi,t)
            if k==0:b.patch(rail(x0*u,t),SHELL,right)
            if k==len(sections)-1:b.patch(rail(x1+(1.-x1)*u,t),SHELL,right)
            else:
                x2=edge(sections[k+1][0],t)
                pillar=rail(x1+(x2-x1)*u,t)
                b.patch(pillar,MATTE,right)
                b.inside.patch(pillar-right*.046,TRIM,-right)
            def window(u,t,offset=.0):
                return rail(edge(lo,t)*(1.-u)+edge(hi,t)*u,t,offset)
            outer=window(u,t,.0011)
            inner=window(.019+u*.962,low+.028+(high-low-.056)*v,-.0056)
            for a,r in [(outer[0],inner[0]),(outer[-1],inner[-1]),(outer[:,0],inner[:,0]),(outer[:,-1],inner[:,-1])]:
                strip(b,a,r,MATTE,right)
                strip(b,r,r-right*.047,RUBBER,np.mean(inner.reshape(-1,3),axis=0)-r[len(r)//2])
            b.glazing.patch(inner,GLAZE if k+1==len(sections) else SMOKE,right)
            b.tube(inner[0],.0067,MATTE,5)
            b.tube(inner[-1],.0082,MATTE,5)
        uu=np.linspace(a0-.017,.96,27)
        b.tube(rail(uu,.068,.011),.0087,BRIGHT if b.i!=3 else RUBBER,6)
        b.tube(rail(uu,.926,.006),.0087,RUBBER,6)
        if b.rack:
            x=np.linspace(.029,.964,12)
            ridge=b.canopy(x,1.,s*.847)
            b.tube(ridge+.054*Y,.021,colour("9c9b9b",.48),7)
            for k in (0,-1,6):b.tube([ridge[k],ridge[k]+.057*Y],.028,RUBBER,7)
    for s in (-1,1):
        f=s>0
        edge=1. if f else .0
        # Angle-measured ceramic border and rubber gasket on the windscreen.
        def pane(a,t,extra=.0):
            return b.canopy(edge,t,a)+(s*Z+.5*Y)*extra
        low,top=.102,.925
        width=.916 if f else .904
        t=low+(top-low)*v
        def width_at(v):return width-.026*v**4
        b.patch(pane(2.*u-1.,v*low),SHELL,Z*s)
        b.patch(pane(2.*u-1.,top+v*(1.-top)),SHELL,Z*s)
        for side in (-1,1):
            t0=width_at(t)
            q=pane(side*(t0+u*(1.-t0)),t)
            b.patch(q,SHELL,Z*s)
            b.inside.patch(q-Z*.029*s-Y*.022,PAD,-s*Z)
            strip(b,q[:,0],q[:,0]-Z*.047*s-Y*.036,RUBBER,-side*X)
        wind=pane((2.*u-1.)*width_at(t),t)
        inner_t=low+.039+v*(top-low-.077)
        inside=pane((2.*u-1.)*(width_at(inner_t)-.032),inner_t,.001)
        for a,r in [(wind[0],inside[0]),(wind[-1],inside[-1]),(wind[:,0],inside[:,0]),(wind[:,-1],inside[:,-1])]:
            strip(b,a,r,MATTE,Z*s)
            b.tube(a,.0071,RUBBER,6)
        b.glazing.patch(inside,FRONT if f else SMOKE,Z*s)
        bottom=pane(u[0]*2.-1.,0.)
        other=b.lid((b.front if f else b.rear)*np.ones_like(u[0]),u[0]*2.-1.)
        strip(b,other,bottom,SHELL,Z*s)
        if f:
            # Marker values in joint.x identify left and right linked wiper arms.
            for left,right in [(-.893,-.132),(-.071,.747)]:
                anchor=pane(left+.025,.081,.021)
                x=np.linspace(left,right,13)
                q=pane(x,.143+.086*(x-left),.024)
                wiper(b,anchor,pane(left+.025,1.,.026),q)
        elif b.i:
            x=np.linspace(-.24,.441,14)
            b.tube(pane(x,.169+.061*x,.024),.011,MATTE,5)
            b.box((0,b.h+.014,b.start-.052),(1.226,.044,.187),SHELL)
            b.box((0,b.h-.001,b.start-.152),(.491,.026,.021),colour("db1911",.824))
    b.inside.car(b)
