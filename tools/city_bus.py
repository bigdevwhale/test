"""One full-size two-door bus for the Lyzhnaia to station duty.

Dimensions and proportions follow the white 5299-11-56 photographed in
Leninogorsk, together with the manufacturer's four views. The local livery
and seat colours are approximations. The timetable is handled in streets.gd.
"""
from moving_mesh import *
import cabins as cab
from scipy.interpolate import PchipInterpolator

PAINT=cab.SHELL
FRAME=cab.MATTE
TRIM=cab.RUBBER
GLASS=colour("212f39",.312)
POLISHED=cab.BRIGHT
MIRROR=colour("738089",.471)
SHADE=colour("292f34",.1)
DRL=colour("f8efdf",.664)
HEAD=colour("e7edff",.71)
RED=colour("b70b09",.825)
TAIL=colour("7d1711",.804)
AMBER=colour("f08525",.7)
BLACK=colour("101315")
WHITE=colour("e1e4e6")
GREY=colour("65676c",.517)
BELL=colour("9e7b26")
NUMBER=colour("e8e5db",.913)
WHEEL_LINES=(-2.632,3.194)
WELL=.562
ENTRIES=((-4.674,-3.353),(4.081,5.496))

class ScheduledBus:
    def __init__(self,hi=True):
        Mesh.__init__(self)
        self.width=1.25
        self.length=5.9425
        self.end=self.length-.168
        self.axle=2.913
        self.r=.478
        self.i=1
        self.hi=hi
        self.h=3.067
        self.skirt=.316
        self.inside=cab.Cabin()
        self.glazing=Mesh()
        self.width_y=PchipInterpolator([.316,.432,1.14,1.79,2.786,2.925,3.005,3.067],
                                       [1.209,1.24,1.248,1.25,1.231,1.209,1.149,1.056])
        self.ends()
        self.roof()
        for s in (-1,1):
            self.wall(s)
            for z in WHEEL_LINES:self.wheel(s,z)
        if hi:self.cabin()

    def side(self,s,z,h,offset=.0):
        return coords(s*(self.width_y(h)+offset),h,z)

    def face(self,s,a,h,extra=.0):
        return coords(a*(self.width_y(h)-.168),h,s*(self.length+extra))

    def window(self,p,normal_,shade,opaque=GLASS):
        if self.hi:self.glazing.patch(p,shade,normal_)
        else:self.patch(p,opaque,normal_)

    def seal(self,p,mat=FRAME,radius=.022):
        if not self.hi:return
        for line in (p[0],p[-1],p[:,0],p[:,-1]):self.tube(line,radius,mat,6)

    def entry(self,z0,z1):
        # Split inward-opening leaves. The rotation axis sits on the jamb.
        side=-X
        mid=(z0+z1)*.5
        for sign,outer in ((1,z0),(-1,z1)):
            dz=mid-outer
            self.joint=(8.*sign,outer)
            self.glazing.joint=self.joint
            for z in [mid-sign*.028,outer+sign*.044]:
                self.box([-1.242,1.56,z],[.082,2.48,.078],FRAME)
            for y,h in [(.415,.141),(2.681,.147)]:
                self.box([-1.238,y,(mid+outer)*.5],[.082,h,abs(dz)],FRAME)
            u,v=uvgrid(3,3)
            z=outer+dz*(.096+u*.851)
            p=coords(-1.238,.467+v*2.159,z)
            self.window(p,side,cab.SMOKE)
            if self.hi:
                self.box([-1.241,1.203,(mid+outer)*.5],[.047,.048,abs(dz)],TRIM)
                self.box([-1.221,.369,(mid+outer)*.5],[.102,.031,abs(dz)],BELL)
                self.tube([[-1.207,1.334,outer+dz*.839],[-1.169,1.407,outer+dz*.773],
                           [-1.17,1.906,outer+dz*.773],[-1.207,1.943,outer+dz*.839]],.0134,BELL,7)
                self.disk(vec(-1.274,1.133,outer+dz*.792),-X,.0326,TRIM,14)
            self.joint=(0.,0.)
            self.glazing.joint=(0.,0.)
        for z in (z0,z1):self.box([-1.217,1.544,z],[.094,2.456,.098],FRAME)
        self.box([-1.231,.318,mid],[.079,.054,z1-z0],TRIM)
        self.box([-1.234,.324,mid],[.085,.024,z1-z0],DRL)
        if self.hi:
            for j in range(3):
                x=-1.146+.192*j
                y=.345+j*.214
                self.inside.box([x,y,mid],[.21,.059,z1-z0],cab.MAT)
                self.inside.box([x-.093,y+.029,mid],[.031,.016,z1-z0],cab.HANDLE)
                self.inside.box([x+.081,y+.091,mid],[.021,.18,z1-z0],cab.PAD)
            for z in (z0+.094,z1-.091):
                self.inside.tube([[-.666,.874,z],[-.655,1.151,z],[-.912,1.26,z],
                                  [-.921,1.673,z],[-.659,1.827,z],[-.659,2.774,z]],.0181,cab.HANDLE,7)
                self.inside.box([-.783,1.15,z],[.741,.669,.052],cab.PAD)

    def wall(self,s):
        u,v=uvgrid(11 if self.hi else 4,6 if self.hi else 2)
        n=s*X
        sill=1.462
        top=2.785
        spans=[(-self.end,self.end)] if s>0 else [(-self.end,ENTRIES[0][0]),(ENTRIES[0][1],ENTRIES[1][0]),(ENTRIES[1][1],self.end)]
        for lo,hi in spans:
            bounds=[lo]
            for z in WHEEL_LINES:
                if z-WELL<=lo or z+WELL>=hi:continue
                bounds.extend([z-WELL,z+WELL])
                phi=np.linspace(0.,math.pi,28 if self.hi else 11)
                curve=z-WELL*np.cos(phi)
                y=self.r+WELL*np.sin(phi)
                q=self.side(s,curve,y+(sill-y)*v)
                self.patch(q,PAINT,n)
                self.patch(np.stack([q[0],q[0]-n*.346]),BLACK,-Y)
                self.patch(np.stack([q[0]-n*.346,np.broadcast_to(vec(s*.871,self.r,z),q[0].shape)]),FRAME,n)
                if self.hi:self.tube(q[0]+n*.002,.019,TRIM,7)
                for x in (z-WELL,z+WELL):
                    self.box([s*1.092,.408,x],[.304,.164,.017],FRAME)
            bounds.append(hi)
            for x1,x2 in zip(bounds[::2],bounds[1::2]):
                self.patch(self.side(s,x1+(x2-x1)*u,self.skirt+(sill-self.skirt)*v),PAINT,n)
                if not self.hi:continue
                for frac in [0.,1.]:
                    self.tube(self.side(s,x1+(x2-x1)*u[0],self.skirt+.059+frac*(sill-self.skirt-.071),.004),.0072,TRIM,5)
                for z in np.arange(x1+.741,x2-.275,1.149):
                    self.tube(self.side(s,z,np.linspace(.333,sill,10)),.0038,TRIM,5)
                    a=vec(s*1.247,.772,z-.192)
                    self.box(a,[.015,.034,.136],FRAME)
                    self.box(a+n*.008,[.012,.013,.094],POLISHED)
            h=sill+(top-sill)*v
            if s>0:
                cut=[lo,-5.012,-3.579,-2.085,-.618,.866,2.319,3.871,hi]
            elif lo==ENTRIES[0][1]:
                cut=[lo,-1.859,-.379,1.103,2.578,hi]
            else:cut=[lo,hi]
            for j,(a,b) in enumerate(zip(cut,cut[1:])):
                if b-a<.394:
                    self.patch(self.side(s,a+u*(b-a),h),PAINT,n)
                    continue
                # Black ceramic margins surround the sliding top lights.
                for h0,h1 in ((sill,sill+.081),(top-.081,top)):
                    self.patch(self.side(s,a+(b-a)*u,h0+(h1-h0)*v),FRAME,n)
                for z in (a+.031,b-.031):
                    self.patch(self.side(s,z+(u-.5)*.064,h),FRAME,n)
                z=a+.059+(b-a-.118)*u
                q=self.side(s,z,sill+.079+(top-sill-.156)*v)
                self.window(q,n,cab.GLAZE if a>=3.7 else cab.SMOKE)
                if self.hi and (j%2==1 or b>3.74):
                    self.tube(self.side(s,z[0],2.332,.007),.021,FRAME,6)
                    self.tube(self.side(s,.5*(a+b),np.linspace(2.33,2.731,7),.007),.019,FRAME,6)
                if self.hi:
                    self.inside.box([1.197*s,2.116,a+.043],[.073,1.401,.092],cab.TRIM)
                    self.box([1.252*s,1.492,(a+b)*.5],[.022,.032,b-a],FRAME)
            if self.hi:
                q=self.side(s,lo+u[0]*(hi-lo),sill)
                self.inside.patch(np.stack([q,q-n*.132]),cab.PAD,Y)
                self.inside.box([1.149*s,1.109,(lo+hi)*.5],[.088,.69,hi-lo],cab.TRIM)
        if s<0:
            for z in ENTRIES:self.entry(*z)
        else:
            self.box([1.248,.936,-4.858],[.044,.762,1.277],TRIM)
            if self.hi:
                for j in range(14):self.box([1.277,.623+j*.044,-4.859],[.033,.013,1.257],FRAME)
        x=np.linspace(-self.end,self.end,8)[None,:]
        y=np.array([top,2.853,2.921,2.987,3.027,3.067])[:,None]
        self.patch(self.side(s,x,y),PAINT,n)
        if self.hi:
            self.tube(self.side(s,x[0],top-.004),.021,TRIM,6)
            for z in (-5.542,-2.02,.919,2.518,3.946):
                self.ellipsoid(self.side(s,z,.598,.008),[.019,.031,.072],AMBER,8,5)
            if s>0:
                self.tube(self.side(s,np.linspace(-2.,2.,11),.639,.0),.009,POLISHED,4)
        stalk=vec(1.214*s,2.697,5.605)
        mirror=vec(1.364*s,2.438,6.011)
        self.tube([stalk,stalk+vec(.149*s,.0,.138),mirror+Y*.236,mirror+Y*.167],.023,FRAME,7)
        self.ellipsoid(mirror,[.126,.223,.094],TRIM,12,8)
        self.ellipsoid(mirror-Z*.056,[.111,.199,.051],MIRROR,12,8)


    def roof(self):
        self.box([0,3.051,0],[2.116,.032,11.58],PAINT)
        self.box([0,.517,.0],[1.624,.311,11.528],FRAME)
        # Roof fairing follows the long, low three-part profile of the CNG cover.
        if self.hi:
            profile=np.array([[-4.266,3.078,.945],[-3.837,3.247,1.027],[-3.519,3.445,1.039],
                              [-3.264,3.488,1.041],[-3.1,3.495,1.041],[1.422,3.495,1.041],
                              [1.617,3.453,1.041],[1.866,3.343,1.027],[2.452,3.089,.935]])
        else:profile=np.array([[-4.21,3.073,.942],[-3.21,3.492,1.04],[1.577,3.492,1.04],[2.4,3.076,.937]])
        q=[]
        for z,y,width in profile:
            x=np.array([-1.,-.976,-.883,0.,.883,.976,1.])
            level=np.array([.0,.752,.984,1.,.984,.752,.0])
            q.append(coords(width*x,3.064+(y-3.064)*level,z))
        self.patch(np.stack(q),PAINT,Y)
        if self.hi:
            for z in (-3.38,-1.92,-.445,1.022):
                self.box([0,3.463,z],[1.46,.079,.047],SHADE)
            for s in (-1,1):
                for z in (-4.414,3.019):
                    self.box([.092*s,3.122,z],[.688,.041,.818],PAINT)
                for j in range(13):
                    self.box([1.028*s,3.212,-2.14+j*.039],[.021,.18,.018],GREY)
                for z in (-5.645,3.486,5.691):
                    self.ellipsoid(vec(s*1.215,2.966,z),(.032,.026,.076),AMBER,8,5)

    def number_plate(self,s,h):
        p=vec(.0,h,s*(self.length+.067))
        self.box(p,[.557,.139,.028],FRAME)
        a,b=X*s*.26,Y*.055
        q=p+Z*s*.015
        self.quad(q-a-b,q+a-b,q+a+b,q-a+b,NUMBER,s*Z)

    def ends(self):
        u,v=uvgrid(18 if self.hi else 8,14 if self.hi else 6)
        levels=np.array([.316,.432,1.14,1.79,2.786,2.925,3.005,3.067])[:,None]
        for s in (-1,1):
            # Rounded returns run continuously from the skirt to the roof.
            for k in (-1,1):
                a=np.linspace(0,math.pi*.5,9 if self.hi else 4)[None,:]
                rim=coords(k*(self.width_y(levels)-.168+.168*np.cos(a)),levels,s*(self.end+.168*np.sin(a)))
                self.patch(rim,PAINT,(Z*s+X*k))
            low,high,wide=(1.146,2.82,.991) if s>0 else (1.66,2.758,.954)
            h=np.r_[.316,.409,.5,.702,.84,np.linspace(.951,low,5)][:,None]
            self.patch(self.face(s,u*2.-1.,h),PAINT,s*Z)
            h=np.array([high,2.859,2.93,2.982,3.006,3.049,3.067])[:,None]
            self.patch(self.face(s,u*2.-1.,h),PAINT,s*Z)
            h=low+v*(high-low)
            def glass(a,t):
                y=low+t*(high-low)
                width=wide-.041*(abs(t-.5)*2.)**12
                return self.face(s,a*width,y,.004)
            for k in (-1,1):
                q=glass(k,v[:,0])
                self.patch(np.stack([q,self.face(s,k,h[:,0])]),PAINT,X*k+Z*s)
            pane=glass(u*2.-1.,v)
            self.window(pane,Z*s,cab.FRONT if s>0 else cab.SMOKE)
            self.seal(pane,FRAME,.042)
            if s>0:
                self.tube(glass(.0,v[:,0])+Z*.023,.017,TRIM,7)
                for k in (-1,1):
                    q=glass(np.linspace(.07,.92,18)*k,np.linspace(.083,.108,18))+Z*.038
                    if self.hi:
                        # Both arms rise towards the centre of the windscreen.
                        cab.wiper(self,glass(k*.024,.012)+Z*.051,glass(k*.024,.962)+Z*.051,q)
                    else:self.tube(q,.018,FRAME,4)
                self.box([.0,1.08,self.length+.018],[2.182,.13,.045],TRIM)
            for k in (-1,1):
                self.ellipsoid(vec(k*.976,2.926,s*5.965),(.045,.044,.023),AMBER if s>0 else TAIL,9,6)
            self.number_plate(s,.424 if s<0 else .444)
        # Radiator access and fluted bumper at the back, insets at the front.
        for s in (-1,1):
            if s<0:
                self.box([0,1.086,-5.956],[1.839,.884,.04],SHADE)
                self.box([0,1.097,-5.991],[1.797,.808,.045],PAINT)
                self.box([0,1.089,-6.019],[1.521,.321,.031],TRIM)
                self.box([0,.513,-5.96],[2.198,.309,.035],PAINT)
                self.disk(vec(.891,.465,-5.986),-Z,.104,FRAME,18)
                self.disk(vec(.891,.465,-5.992),-Z,.078,BLACK,16)
                if self.hi:
                    for j in range(7):
                        self.box([0,.972+j*.038,-6.042],[1.479,.013,.024],BLACK)
                    self.box([-.566,1.521,-5.971],[.276,.116,.029],BELL)
            else:
                self.box([0.,.787,5.953],[1.514,.457,.051],SHADE)
                self.box([0.,.801,5.971],[1.491,.426,.041],PAINT)
                self.box([0.,.592,5.996],[1.389,.041,.022],FRAME)
                self.ellipsoid([.0,.827,5.995],[.067,.084,.013],TRIM,14,7)
                self.ellipsoid([.0,.836,6.007],[.052,.049,.012],POLISHED,11,6)
            for k in (-1,1):
                q=vec(.969*k,.82,5.966*s)
                self.box(q,[.216,.651,.044],PAINT if s>0 else SHADE)
                optics=[(.255,AMBER),(.099,HEAD),(-.057,DRL),(-.268,HEAD)] if s>0 else [(.41,TAIL),(.229,AMBER),(.051,WHITE),(-.131,RED)]
                for dy,mat in optics:
                    p=q+dy*Y+.033*s*Z
                    self.disk(p,Z*s,.079,FRAME,18 if self.hi else 8)
                    self.disk(p+Z*s*.006,Z*s,.067,mat,18 if self.hi else 8)
                    if self.hi:
                        self.tube([p,p+.009*s*Z],.081,POLISHED,15)
                        self.glazing.ellipsoid(p+Z*s*.011,[.067,.067,.018],cab.LENS,12,6)
                if s>0:
                    for i in range(3):
                        center=vec(-.681+i*.136,.921,5.997)
                        self.box(center,[.109,.112,.006],colour("296dae" if i<2 else "239269"))
                        self.disk(center+Z*.005,Z,.034,WHITE,12)
                    if self.hi:self.tube([[k*.743,.987,5.997],[k*.679,.578,6.001],[k*.504,.481,5.956]],.007,GREY,6)
        if self.hi:
            for k in (-1,1):
                base=vec(1.09*k,1.194,5.935)
                self.tube([base,base-Y*.391,base-Y*.526-X*.096*k],.006,TRIM,6)

    def cabin(self):
        m=self.inside
        m.box([.024,.918,.0],[1.499,.082,11.457],cab.TRIM)
        m.box([.85,.918,.0],[.603,.079,11.457],cab.TRIM)
        m.box([-.88,.918,.38],[.614,.082,7.239],cab.TRIM)
        m.box([0,2.953,.0],[2.351,.072,11.816],cab.PIPING)
        m.padded(vec(.0,1.189,5.594),2.127,.357,.553,cab.PAD,16,np.eye(3))
        m.dashboard(vec(.598,1.458,5.481),.551)
        wheel=vec(.598,1.561,5.259)
        m.wheel(wheel)
        m.seat(vec(.598,1.021,4.633),.0,cab.PAD)
        m.person(3,vec(.598,1.882,4.837),"40536f",wheel)
        m.box([.5,1.467,4.336],[1.398,1.011,.092],cab.TRIM)
        m.box([.118,1.418,4.944],[.061,.751,.91],cab.PAD)
        m.box([.118,2.053,5.344],[.043,.624,.044],cab.PAD)
        m.box([.118,2.354,4.944],[.061,.08,.91],cab.PAD)
        self.glazing.quad(vec(.119,1.762,4.489),vec(.119,1.762,5.336),vec(.119,2.346,5.336),vec(.119,2.346,4.489),cab.GLAZE,-X)
        m.tube([[-.17,.944,4.384],[-.17,2.926,4.384]],.024,cab.HANDLE,7)
        m.tube([[-.17,1.846,4.384],[.199,2.186,4.384],[1.106,2.179,4.384]],.017,cab.HANDLE,7)
        blue=cab.swatch("30456c",1)
        def pair(x,z):
            # Space behind the slim metal frame and a blue inset cushion.
            p=vec(x,1.651,z)
            m.padded(p,.409,.089,.709,cab.PAD,8)
            m.padded(p+Z*.047,.374,.087,.649,blue,8)
            m.box(p+vec(.0,-.335,.211),[.414,.103,.415],blue)
            m.tube([p+vec(-.103,.297,-.077),p+vec(-.09,.421,-.072),
                    p+vec(.09,.421,-.072),p+vec(.113,.292,-.083)],.017,cab.TRIM,6)
        for k in (-1,1):
            for j in range(10):
                z=3.331-.734*j
                for d in (.523,.972):pair(k*d,z)
                m.box([k*.716,1.156,z+.134],[.093,.372,.139],cab.TRIM)
            for z in [-4.939,-3.117,-.979,1.231,3.887]:
                x=k*.379
                m.tube([[x,.979,z],[x,2.232,z],[x*.808,2.549,z],[x*.808,2.876,z]],.018,cab.HANDLE,8)
                for y in [1.417,2.32]:
                    m.tube([vec(x,y,z),vec(x,y+.051,z)],.025,cab.TRIM,6)
            m.tube([[k*.31,2.574,-4.91],[k*.31,2.574,4.027]],.022,cab.HANDLE,7)
            m.box([k*.674,2.897,-.564],[.115,.034,9.611],cab.SIGNAL)
            m.tube([[k*.392,2.169,-3.67],[k*1.163,2.169,-3.67]],.02,cab.HANDLE,6)
            for j in range(11):
                x=k*.31
                z=3.417-j*.737
                m.tube([[x,2.574,z],[x,2.391,z]],.011,cab.TRIM,4)
                m.tube([[x,2.392,z],[x,2.308,z-.071],[x,2.287,z+.066],[x,2.392,z]],.012,cab.TRIM,5)
        for i in range(-2,3):pair(.443*i,-5.516)
        for i,x,j,tone in [(4,-.967,1,"855654"),(2,.961,5,"797469"),(0,.965,2,"284871"),
                            (7,-.964,8,"387577"),(1,.54,4,"854941"),(5,-.511,6,"96696a")]:
            m.person(i,vec(x,1.955,3.331-.734*j+.141),tone)
