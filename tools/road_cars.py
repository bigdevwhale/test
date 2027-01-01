"""Original passenger cars. Smooth metalwork, wheel wells and spinning rims.

All surfaces use local +Z forward. UV2 on the wheels stores the axle and
its height so one shader can turn individual wheel sets during the drive.
"""
from moving_mesh import *
import cabins as cab
from city_bus import ScheduledBus
from scipy.interpolate import PchipInterpolator

PAINT=colour("ffffff",.1)
LIP=colour("c8c8c5",.1)
TYRE=colour("232322",.962)
INNER=colour("121313")
SEAL=colour("15191c")
GASKET=colour("343537")
DECOR=colour("414243")
GLASS=colour("182831",.3)
SKY=colour("26323a",.32)
CHROME=colour("ced1cd",.5)
BRIGHT=colour("e3e3df",.49)
STEEL=colour("616765",.52)
ALLOY=colour("9c9b9b",.48)
FLASH=colour("e7edff",.71)
BRAKE=colour("db1911",.824)
RUBY=colour("751010",.805)
AMBER=colour("d88a34",.7)
PLATE=colour("e8e5db",.913)
DASH=colour("9b9b96",.51)
WHITE=colour("e3e5e3")
IVORY=colour("efe6d6",.674)
DARK=colour("0d0e0e")
# overall half-length and half-width, wheelbase half, tyre, roof, base and top
# of the cabin. The estate is relatively upright compared to the saloon.
SPECS=[
    (2.168,.887,1.323,.309,1.464,-1.596,1.067,-.928,.371,.641,False),
    (2.177,.884,1.298,.313,1.536,-2.015,1.057,-1.799,.335,.656,True),
    (2.156,.907,1.338,.341,1.633,-1.982,1.164,-1.506,.403,.674,True),
    (2.046,.874,1.278,.302,1.458,-1.903,1.056,-1.421,.348,.615,False)
]

class Body(Mesh):
    def __init__(self,index,hi=True):
        super().__init__()
        self.i=index
        self.hi=hi
        self.length,self.width,self.axle,self.r,self.h,self.rear,self.front,self.start,self.end,self.roof_w,self.rack=SPECS[index]
        self.rise=[0.,.04,.102,-.017][index]
        self.skirt=.188+self.rise*.59
        self.top=PchipInterpolator([-self.length,-self.length+.108,-1.738,-1.25,-.32,.93,1.361,1.876,self.length],
            np.array([.88,.944,.968,.965,.923,.892,.874,.801,.699])+self.rise)
        self.flare=PchipInterpolator([-self.length,-self.length+.11,-1.444,-.622,.53,1.371,self.length-.084,self.length],
            self.width*np.array([.912,.964,1.,.992,.991,1.,.96,.901]))
        self.inset=PchipInterpolator([0.,.088,.239,.55,.762,.82,.914,.973,1.],[.929,.948,.972,.994,1.,.997,.989,.965,.934])
        self.hood=.041
        self.glass_w=self.width*.905
        self.scuff=.044 if self.i==2 else .025
        self.inside=cab.Cabin()
        self.glazing=Mesh()
        self.bodywork()
        if self.hi:cab.car_glass(self)
        else:self.cab()
        self.front_end()
        self.rear_end()
        self.details()
        for side in (-1,1):
            for z in (-self.axle,self.axle):self.wheel(side,z)

    def rounding(self,z,x):
        return z-.207*(z/self.length)**9*np.abs(x)**3.57

    def side(self,s,z,h,offset=0):
        ratio=(h-self.skirt)/(self.top(z)-self.skirt)
        return coords(s*(self.flare(z)*self.inset(ratio)+offset),h,self.rounding(z,1))

    def lid(self,z,a):
        return coords(self.flare(z)*a*.934,self.top(z)+self.hood*(1.-a*a),self.rounding(z,a))

    def face(self,s,a,h,extra=.0):
        z=self.length*s
        ratio=(h-self.skirt)/(self.top(z)-self.skirt)
        return coords(self.flare(z)*a*self.inset(ratio),h,self.rounding(z,a)+s*extra)

    def deck(self,z0,z1,a):
        self.patch(self.lid(np.linspace(z0,z1,21)[:,None],a),PAINT,Y)

    def bodywork(self,continuous=False):
        zlist=np.linspace(-self.length,self.length,35 if self.hi else 20)
        n=22 if self.hi else 10
        cuts=[]
        for s in (-1,1):
            rad=self.r+.055
            peak=s*self.axle
            zlist=zlist[np.abs(zlist-peak)>rad+.031]
            angles=np.linspace(0,math.pi,n+1)
            zarc=peak-rad*np.cos(angles)
            yarc=self.r+rad*np.sin(angles)
            zarc=np.r_[zarc[0]-.009,zarc,zarc[-1]+.009]
            yarc=np.r_[self.skirt,yarc,self.skirt]
            cuts.append((zarc,yarc))
        allz=np.r_[zlist,cuts[0][0],cuts[1][0]]
        ally=np.r_[zlist*0.+self.skirt,cuts[0][1],cuts[1][1]]
        sort=np.argsort(allz)
        z,y=allz[sort][None,:],ally[sort][None,:]
        for s in (-1,1):
            t=np.array([0.,.088,.224,.566,.779,.826,.947,1.] if self.hi else [0.,.33,.81,1.])[:,None]
            q=self.side(s,z,y+(self.top(z)-y)*t)
            self.patch(q,PAINT,s*X)
            inner=q[0]-s*X*.236
            self.patch(np.stack([q[0],inner]),INNER,-Y)
            for az,ay in cuts:
                p=self.side(s,az,ay,.006)
                r=self.scuff
                edge=np.stack([-(ay*0),ay-self.r,az-az.mean()],axis=-1)
                edge[[0,-1],1]=0.
                difference=normal(edge)
                lifted=self.side(s,az+difference[:,2]*r,ay+difference[:,1]*r,.014)
                self.patch(np.stack([p,lifted]),DECOR if self.i==2 else PAINT,s*X)
                self.patch(np.stack([lifted,lifted-s*X*.016+difference*.014]),LIP,s*X)
                self.patch(np.stack([np.broadcast_to([s*.594,self.r,az.mean()],p.shape),p-s*X*.251]),INNER,s*X)
        a=np.linspace(-1,1,13 if self.hi else 7)[None,:]
        if self.hi:
            for z0,z1 in ((-self.length,self.rear),(self.front,self.length)):
                self.deck(z0,z1,a)
            for s in (-1,1):
                band=np.linspace(self.rear,self.front,36)[:,None]
                strip=s*np.linspace(.946,1.,3)[None,:]
                self.patch(self.lid(band,strip),PAINT,Y)
        else:self.patch(self.lid(z.T,a),PAINT,Y)
        self.box((0,self.skirt-.029,0),(1.263,.084,2*self.length-.419),INNER)
        for end in (-1,1):
            x=np.linspace(-1,1,25 if self.hi else 13)[None,:]
            v=t if continuous else np.linspace(0,1,8)[:,None]
            elevation=self.top(end*self.length)
            h=self.skirt+(elevation-self.skirt)*v
            face=self.face(end,x,h)
            self.patch(face,PAINT,end*Z)
            self.patch(np.stack([face[-1],self.lid(self.length*end,x[0])]),PAINT,end*Z)
            self.patch(np.stack([face[0],face[0]-.061*Y-.069*end*Z]),GASKET,end*Z)
        if self.hi:
            for s in (-1,1):
                line=np.linspace(self.front+.047,self.length-.027,17)
                for k,r,c in [(.771,.0032,GASKET),(.579,.0041,LIP)]:
                    self.tube(self.lid(line,s*(k+.053*(line-1.11)))+Y*.002,r,c,5)
                ll=np.linspace(-self.length+.042,self.rear,11)
                self.tube(self.lid(ll,s*(.725+.12*(ll+self.length))),.006,SEAL,5)

    def canopy(self,u,t,a):
        # u runs from the rear pillar to the windscreen. t rises from the
        # shoulder to the edge of the roof. a varies from left to right.
        zz=(1.-u)*self.rear+u*self.front
        high=(1.-u)*self.start+u*self.end
        z=zz*(1.-t)+t*high
        rounding=(1.-a*a)*(.083-.048*t)*(u*2.-1)
        w=(self.glass_w*(1.-t)+self.roof_w*t+.015*np.sin(t*math.pi))
        x=w*a*(.962+.038*np.sin(u*math.pi))
        y=((self.top(zz)-.029)*(1.-t)+(self.h-.039+.048*np.sin(math.pi*u))*t+
             (.044+.023*t)*(1-a*a))
        return coords(x,y,z+rounding)

    def cab(self):
        # Single opaque shell beyond the near detail range.
        u,v=uvgrid(19 if self.hi else 9,8 if self.hi else 3)
        a=u*2.-1
        self.patch(self.canopy(v,1.,a),PAINT,Y)
        for sign in (-1,1):
            # Curved side glazing and B pillars.
            side=lambda x,t:self.canopy(x,t,sign)
            self.patch(side(u,v),PAINT,X*sign)
            rim=side(u,0.)[0]
            seam=self.lid((1.-u[0])*self.rear+u[0]*self.front,np.ones(u.shape[1])*sign)
            self.patch(np.stack([seam,rim]),PAINT,X*sign)
            border=lambda x,t,ex=.007:side(x,t)+X*sign*ex
            a0=[.109,.044,.088,.09][self.i]
            division=.485 if self.i==0 else .533
            sections=[(a0,division-.022),(division+.019,.954)]
            if self.rack or self.i==3:
                sections=[(a0,.215),(.24,division-.02),(division+.02,.954)]
            lower=.143 if self.i!=2 else .119
            # Recessed edge, rubber surround and narrow bright lower strip.
            for lo,hi in sections:
                for width,c,offset in [(.015,SEAL,.006),(.0,GLASS,.011)]:
                    x=lo-width+u*(hi-lo+2*width)
                    t=lower-.054-1.72*width+v*(.817+2.55*width)
                    x=x+(.0015+.026*v**4)*(1.-u*2.)
                    if lo==a0:x=x+np.power(v,2)*.028*(1.-u)
                    if hi==.954:x=x-.018*v**4*u
                    self.patch(border(x,t,offset),c,X*sign)
            bxs=[division]+([.226] if len(sections)==3 else [])
            for k in bxs:
                self.patch(border(k-.025+u*.05,.059+.855*v,.012),SEAL,X*sign)
            if self.hi:
                uu=np.linspace(a0-.017,.96,27)
                self.tube(border(uu,.047,.012),.0095,CHROME if self.i!=3 else GASKET,6)
                self.tube(border(uu,.933,.008),.006,GASKET,5)
                if self.rack:
                    x=np.linspace(.029,.964,12)
                    ridge=self.canopy(x,1.,sign*.847)
                    self.tube(ridge+.054*Y,.021,ALLOY,7)
                    for k in (0,-1,6):self.tube([ridge[k],ridge[k]+.057*Y],.028,DECOR,7)
        for s in (-1,1):
            edge=1. if s==1 else 0.
            pane=lambda a,t:self.canopy(edge,t,a)
            self.patch(pane(a,v),PAINT,Z*s)
            bottom=pane(a[0],0.)
            other=self.lid((self.front if s==1 else self.rear)*np.ones_like(a[0]),a[0])
            self.patch(np.stack([other,bottom]),PAINT,Z*s)
            for limit,low,top,col,offset in [(.97,.054,.966,SEAL,.009),(.932,.123,.928,SKY,.016)]:
                q=pane(a*(limit-.026*v**4),low+(top-low)*v)
                self.patch(q+s*Z*offset+Y*(offset*.61),col,Z*s)
            if self.hi:
                x=np.linspace(.1,.98,14)
                for k in [-1,1]:
                    self.tube(pane(.957*k,x)+s*Z*.011,.009,SEAL,6)
                for left,right in ([(-.882,-.12),(-.088,.77)] if s>0 else [(-.14,.59)]):
                    x=np.linspace(left,right,8)
                    self.tube(pane(x,.174+.053*x)+s*Z*.031+Y*.013,.012,SEAL,5)
                    self.tube([pane(left+.122,.084)+s*Z*.02,pane((left+right)*.5,.169)+s*Z*.04+Y*.019],.01,GASKET,6)
                if s<0 and self.i:
                    self.box((0,self.h+.014,self.start-.052),(1.226,.044,.187),PAINT)
                    self.box((0,self.h-.001,self.start-.152),(.491,.026,.021),BRAKE)

    def valance(self,s,lo,hi,y0,y1,c,extra=.007,m=8):
        u,v=uvgrid(m,3 if self.hi else 1)
        if callable(lo):lo=lo(v)
        if callable(hi):hi=hi(v)
        if callable(y0):y0=y0(u)
        if callable(y1):y1=y1(u)
        q=self.face(s,lo*(1.-u)+hi*u,y0*(1.-v)+y1*v,extra)
        self.patch(q,c,s*Z)
        return q

    def number_plate(self,s,h):
        p=Z*s*(self.length+.032)+Y*h
        self.box(p,[.557,.139,.028],SEAL)
        a,b=X*s*.26,Y*.055
        q=p+Z*s*.015
        self.quad(q-a-b,q+a-b,q+a+b,q-a+b,PLATE,s*Z)
        if self.hi:
            for k in (-1,1):
                self.disk(q+X*(k*.247)+Z*s*.002,s*Z,.0075,STEEL,7)

    def optic(self,p,d,r):
        ax,ay,az=frame(d)
        t=np.linspace(0,math.tau,25)[:,None]
        out=np.sin(t)*ax+np.cos(t)*ay
        v=np.stack([p+out*(r*k)+.009*d*y for k,y in [(.41,-.16),(.637,.0),(.93,.504),(1.142,1.),(1.201,.73)]])
        co=np.ones_like(v[...,:1])*CHROME
        co[...,:3]*=np.array([.469,.538,.851,1.,.747])[:,None,None]
        self.patch(v,co,d,True)
        self.disk(p+d*.005,d,r*.751,GASKET,18)
        self.disk(p+d*.007,d,r*.578,FLASH,16)
        self.tube(p+out*r*.985+d*.012,.0034,BRIGHT,5,True)
        self.glazing.ellipsoid(p+d*.009,[r*.686,r*.693,r*.229],cab.LENS,16,6)

    def front_end(self):
        ht=self.rise
        # The clear cover is bent around the corners of the nose.
        for s in (-1,1):
            start=.463 if self.i!=2 else .496
            lo=lambda v:s*(start-.052*v)
            hi=lambda v:s*(.907+.071*v)
            a=lambda u:.514+ht+.04*u+.047*u**3
            b=lambda u:.672+ht+.031*u-.024*u**3
            self.valance(1,lo,hi,a,b,SEAL,.012)
            self.valance(1,lambda v:lo(v)+s*.021,lambda v:hi(v)-s*.016,
                         lambda u:a(u)+.016,lambda u:b(u)-.013,STEEL,.015)
            if self.hi:
                for f,r in [(.575,.051),(.735,.041)]:
                    p=self.face(1,s*f,.592+ht+(f-.5)*.136,.025)
                    d=normal(Z+s*X*.247)
                    self.optic(p,d,r)
                a0,b0=uvgrid(20,7)
                shell=self.face(1,(1.-a0)*lo(b0)+a0*hi(b0),a(a0)*(1.-b0)+b(a0)*b0,.024)
                shell[...,2]+=.047*np.sin(math.pi*a0)**.46*np.sin(math.pi*b0)**.41
                self.glazing.patch(shell,cab.LENS,Z)
                self.valance(1,s*.842,s*.919,.635+ht,.669+ht,AMBER,.021,3)
            self.valance(1,s*(start+.02),s*.918,lambda u:a(u)+.003,lambda u:a(u)+.019,IVORY,.027)
            # Fog lamp recess and bumper sweeps.
            self.valance(1,s*.574,s*.904,.271+ht*.7,.433+ht*.75,GASKET,.011)
            if self.hi:
                p=self.face(1,s*.76,.341+ht*.67,.02)
                self.disk(p,Z,.055,SEAL,14)
                self.disk(p+Z*.004,Z,.039,BRIGHT,13)
                self.disk(p+Z*.008,Z,.026,STEEL,13)
                self.glazing.ellipsoid(p+Z*.011,[.035,.035,.012],cab.LENS,12,6)
            self.valance(1,s*.586,s*.865,.409+ht*.754,.427+ht*.751,CHROME,.019)
        wide=[.44,.401,.483,.362][self.i]
        narrow=wide-[.1,.04,.055,.162][self.i]
        y0=.497+ht*.89 if self.i!=2 else .436+ht
        y1=.682+ht
        self.valance(1,lambda v:-narrow*(1.-v)-wide*v,lambda v:narrow*(1.-v)+wide*v,y0,y1,INNER,.014)
        if self.hi:
            for j in range(1,4):
                t=j*.222
                width=narrow*(1-t)+wide*t
                self.valance(1,-width,width,y0+(y1-y0)*t-.009,y0+(y1-y0)*t+.009,STEEL,.019,5)
            self.valance(1,-wide-.014,wide+.014,y1-.031,y1,CHROME,.027)
        self.valance(1,lambda v:-.529+.11*v,lambda v:.529-.11*v,.253+ht*.63,.455+ht*.61,INNER,.012)
        for y in (.287,.323,.357):
            self.valance(1,-.483,.483,y+ht*.636,y+ht*.636+.012,DECOR,.019,5)
        self.valance(1,-.918,.918,self.skirt,self.skirt+.059,SEAL,.012,21)
        self.number_plate(1,.441+ht*.691)
        if self.hi:
            p=Y*(y1-.066)+Z*(self.length+.035)
            self.ellipsoid(p,[.072,.048,.013],CHROME,12,6)
            self.ellipsoid(p+Z*.007,[.053,.035,.01],DARK,11,5)
            self.tube([p-X*.046+Y*.018+Z*.012,p-Y*.012+Z*.021,p+X*.041+Y*.024+Z*.012],.0078,BRIGHT,6)

    def rear_end(self):
        ht=self.rise
        self.number_plate(-1,.567+ht)
        self.valance(-1,-.678,.678,.711+ht,.747+ht,CHROME if self.i<2 else GASKET,.013)
        for s in (-1,1):
            bump=self.skirt
            x0=.482 if self.i!=1 else .635
            lower=.59+ht
            upper=.807+ht
            self.valance(-1,lambda v:s*(x0-.076*v),s*.984,lower,upper,RUBY,.021)
            self.valance(-1,lambda v:s*(x0-.045*v),s*.942,lower+.107,upper-.023,BRAKE,.028,5)
            self.valance(-1,s*(x0+.025),s*.859,lower+.057,lower+.088,BRIGHT,.032)
            self.valance(-1,s*.777,s*.936,lower+.057,lower+.092,AMBER,.033,4)
            self.valance(-1,s*.643,s*.891,.31+ht*.67,.352+ht*.73,BRAKE,.013,4)
            # Quarter panel extension and boot lid shut line.
            zz=np.linspace(-self.length,-self.length+.293,9)[None,:]
            v=np.linspace(0,1,5)[:,None]
            self.patch(self.side(s,zz,lower+v*(upper-lower)+.053*(zz+self.length),.005),RUBY,s*X)
            self.patch(self.side(s,zz,lower+.143+.051*v+.053*(zz+self.length),.009),BRAKE,s*X)
            if self.hi:
                uu,vv=uvgrid(14,6)
                glass=self.face(-1,s*(.528+.458*uu),lower+vv*(upper-lower),.046)
                self.glazing.patch(glass,cab.LENS,-Z)
                for k in range(11):
                    x0=.553+.0338*k
                    self.valance(-1,s*x0,s*(x0+.018),lower+.124,upper-.027,RUBY,.037,2)
                seam=[self.face(-1,s*x,h+ht,.018) for x,h in [(.383,.87),(.383,.724),(.525,.563),(.493,.453),(.476,.45),(0,.45)]]
                self.tube(seam,.0034,DECOR,5)
                tip=self.face(-1,s*.704,bump+.042,.005)
                if s==-1 or self.i==2:
                    self.tube([tip+Z*.044,tip-Z*.063],.047,CHROME,16)
                    self.disk(tip-Z*.064,-Z,.041,INNER,16)
        self.valance(-1,-.984,.984,self.skirt,self.skirt+.107,SEAL,.016,23)
        if self.hi:
            self.ellipsoid([0,.813+ht,-self.length-.021],[.055,.046,.017],CHROME)
            for s in (-1,1):
                for i in range(4):
                    self.valance(-1,s*(.184+.06*i),s*(.22+.06*i),.787+ht,.811+ht,CHROME,.012,1)

    def details(self):
        for s in (-1,1):
            for z0,z1 in [(-self.axle+.372,self.axle-.372),(-self.length,-self.axle-.374),
                          (self.axle+.374,self.length)]:
                z=np.linspace(z0,z1,12)[None,:]
                y=(self.skirt+np.array([.0,.047,.061,.084])[:,None])
                self.patch(self.side(s,z,y,.018),DECOR if self.i==2 else LIP,s*X)
            # Mirrors stand out on a narrow angled stalk at the base of each A pillar.
            p=self.canopy(.879,.159,s)
            m=p+vec(.171*s,.041,-.027)
            self.tube([p,m-X*.06*s],.021,SEAL,7)
            self.ellipsoid(m,[.117,.063,.071],PAINT,13,7)
            self.ellipsoid(m-Z*.049,[.103,.054,.034],SEAL,12,6)
            self.ellipsoid(m-Z*.067,[.092,.043,.023],STEEL,12,5)
            if not self.hi:continue
            self.tube([m+vec(0,-.013,.071),m+vec(s*.071,-.011,.052),m+vec(s*.114,-.01,.018)],.008,BRIGHT,5)
            cut=-.34 if self.i==0 else -.363
            for top,bottom in ((.943,.873),(cut,cut-.067),(-1.253,-.821)):
                edge=np.linspace(0,1,19)
                seamz=bottom+(top-bottom)*edge
                seam=self.side(s,seamz,self.skirt+.071+edge*(self.top(seamz)-self.skirt-.07),.004)
                self.tube(seam,.0032,GASKET,5)
            for cz in (-1.038,-.135):
                h=self.top(cz)-.155
                self.ellipsoid(self.side(s,cz,h,.001),[.012,.045,.112],GASKET,12,5)
                self.ellipsoid(self.side(s,cz,h,.017),[.022,.025,.107],PAINT if self.i in (0,3) else ALLOY,12,5)
            if s==-1:
                az=np.linspace(0,math.tau,24)
                self.tube(self.side(s,-1.676+.096*np.sin(az),.798+self.rise+.094*np.cos(az),.004),.0023,GASKET,4,True)
            long=np.linspace(-self.length*.956,self.length*.861,69)
            self.tube(self.side(s,long,self.top(long)-.069,.004),.004,LIP,4)
            # A discrete window washer and the rear antenna.
            self.ellipsoid(self.lid(self.front+.087,s*.511),(.017,.017,.024),DECOR,8,4)
        if self.hi:
            p=self.canopy(.162,1.,0.)
            self.ellipsoid(p,[.031,.055,.084],LIP,9,5)
            self.tube([p,p+vec(0,.177,-.15)],.0052,SEAL,5)

    def wheel(self,s,z):
        self.joint=(z,self.r)
        m=vec(s*(self.width-.119),self.r,z)
        outward=X*s
        r=self.r
        n=42 if self.hi else 14
        a=np.linspace(0,math.tau,n+1)[None,:,None]
        rad=Y*np.cos(a)+Z*np.sin(a)
        def spin(profile,col):
            x,h=np.asarray(profile,float).T
            surf=m+outward*x[:,None,None]+r*h[:,None,None]*rad
            self.patch(surf,col,rad if np.ptp(x)>.02 else outward,seam=True)
        spin([(-.116,.731),(-.115,.86),(-.104,.945),(-.084,.99),(-.063,1.),
              (.064,1.),(.082,.99),(.103,.953),(.113,.89),(.114,.768),(.104,.661)],TYRE)
        self.disk(m-outward*.115,-outward,r*.769,SEAL,14)
        if self.hi:
            spin([(.111,.856),(.116,.85),(.115,.84)],DECOR)
            spin([(.113,.812),(.115,.806)],GASKET)
            for x in (-.059,-.012,.042):
                spin([(x,.999),(x,1.002),(x+.009,1.002)],INNER)
        spin([(.105,.676),(.117,.666),(.119,.631),(.104,.604),(.061,.59)],CHROME)
        self.disk(m+outward*.053,outward,r*.596,INNER,n)
        if self.hi:
            self.disk(m+outward*.061,outward,r*.507,STEEL,n)
            self.disk(m+outward*.066,outward,r*.483,ALLOY,n)
            self.disk(m+outward*.071,outward,r*.298,GASKET,23)
            spin([(.065,.364),(.071,.369),(.071,.374)],STEEL)
            for k in range(21):
                a0=math.tau*k/21.
                q=m+(Y*math.cos(a0)+Z*math.sin(a0))*r*.435+outward*.068
                self.disk(q,outward,.0044,DECOR,6)
            # Caliper belongs to the upright, not to the spinning hub.
            self.joint=(z,-self.r)
            self.box(m+outward*.079-Z*r*.418,[.041,.124,.054],GASKET)
            self.box(m+outward*.093-Z*r*.418,[.016,.089,.059],colour("894436",.521))
            self.joint=(z,self.r)
            if self.width>1.:
                self.disk(m+outward*.105,outward,r*.622,ALLOY,36)
                self.disk(m+outward*.111,outward,r*.39,STEEL,24)
                self.disk(m+outward*.118,outward,r*.229,CHROME,18)
                for k in range(12):
                    t0=k*math.tau/12.
                    spot=m+(Y*math.cos(t0)+Z*math.sin(t0))*.162+outward*.109
                    self.disk(spot,outward,.0222,STEEL,8)
                    self.disk(spot+outward*.004,outward,.0167,SEAL,8)
                for k in range(6):
                    angle=k*math.pi/3.
                    spot=m+(Y*math.cos(angle)+Z*math.sin(angle))*.102+outward*.115
                    self.tube([spot,spot+.012*outward],.0137,ALLOY,6,caps=True)
                self.joint=(.0,.0)
                return
        spokes=[7,12,5,6][self.i] if self.hi else 6
        for j in range(spokes):
            angle=math.tau*j/spokes
            u=Y*math.cos(angle)+Z*math.sin(angle)
            v=np.cross(outward,u)
            pt=lambda x,y,h:m+outward*h+r*(u*x+v*y)
            w=.074 if self.i!=1 else .043
            a,b,c,d=pt(.129,-w,.107),pt(.615,-w-.02,.11),pt(.63,w,.11),pt(.15,w,.112)
            self.quad(a,b,c,d,ALLOY,outward)
            if self.hi:
                self.quad(a,b,b+.016*v-outward*.014,a+.014*v-outward*.018,STEEL,-v)
                self.quad(d,c,c-.009*v-outward*.006,d-.009*v-outward*.006,BRIGHT,v)
                if self.i==2:
                    self.quad(pt(.194,-.026,.111),pt(.618,.162,.109),pt(.593,.214,.113),pt(.223,.063,.109),CHROME,outward)
        self.disk(m+outward*.116,outward,r*.205,ALLOY,n)
        self.disk(m+outward*.117,outward,r*.106,DECOR,16)
        if self.hi:
            for j in range(5):
                phi=j*math.tau/5
                q=m+(Y*math.cos(phi)+Z*math.sin(phi))*.046+outward*.119
                self.disk(q,outward,.0105,GASKET,10)
                self.tube([q,q+outward*.007],.0079,ALLOY,6,caps=True)
            self.tube([m+Y*.173+outward*.082,m+Y*.171+outward*.12],.005,GASKET,6,caps=True)
        self.joint=(0,0)

class Approach(Body):
    """Same shoulder line and roof, fewer rings once a car is 38 m away.

    Keep the four independent wheels, painted pillars, lamps and rear
    indicators. A distant parked car uses no interior or tread geometry.
    """
    def bodywork(self,continuous=False):
        dz=np.linspace(-self.length,self.length,11)
        length=self.length
        r=self.r+.042
        psi=np.linspace(0,math.pi,7)
        zarc=-r*np.cos(psi)
        yarc=self.r+r*np.sin(psi)
        zv=np.r_[-length,-length+.111,-length+.27,-self.axle+np.r_[-r-.009,zarc,r+.009],
                 -.54,.0,.61,self.axle+np.r_[-r-.009,zarc,r+.009],length-.265,length-.12,length]
        yv=np.r_[[self.skirt]*4,yarc,[self.skirt]*5,yarc,[self.skirt]*4]
        z=zv[None,:]
        v=yv[None,:]
        for s in (-1,1):
            t=np.array([0.,.367,.862,1.])[:,None]
            q=self.side(s,z,v+(self.top(z)-v)*t)
            self.patch(q,PAINT,s*X)
            self.patch(np.stack([q[0],q[0]-s*X*.236]),INNER,-Y)
            for az in (-self.axle,self.axle):
                strip=self.side(s,zarc+az,yarc)
                self.patch(np.stack([strip-.001*s*X,strip-.239*s*X]),INNER,s*X)
        a=np.linspace(-1,1,7)[None,:]
        self.patch(self.lid(z.T if continuous else dz[:,None],a),PAINT,Y)
        for end in (-1,1):
            levels=t if continuous else np.array([.0,.735,1.])[:,None]
            y=(self.top(end*self.length)-self.skirt)*levels+self.skirt
            face=self.face(end,a,y)
            self.patch(face,PAINT,end*Z)
            if continuous:
                self.patch(np.stack([face[-1],self.lid(self.length*end,a[0])]),PAINT,end*Z)
            self.valance(end,-.724,.724,self.skirt+.021,self.skirt+.122,GASKET,.011,4)
        self.quad(vec(-.66,self.skirt,-1.92),vec(.66,self.skirt,-1.92),
                  vec(.66,self.skirt,1.92),vec(-.66,self.skirt,1.92),INNER,-Y)

    def cab(self):
        a,b=uvgrid(5,5)
        self.patch(self.canopy(b,1.,2.*a-1.),PAINT,Y)
        for s in (-1,1):
            def wall(u,t):return self.canopy(u,t,s)
            # Glazing and pillars share boundaries. Coplanar decals shimmer
            # when the actual window is only a few dozen pixels wide.
            cuts=[0.,.104,.458,.493,.941,1.] if self.i==0 else [0.,.067,.226,.261,.493,.533,.94,1.]
            bounds=[0.,.143,.94,1.]
            for i,(l,r) in enumerate(zip(cuts,cuts[1:])):
                count=3 if i%2 else 1
                u=np.linspace(l,r,count+1)[None,:]
                for n,(h,j)in enumerate(zip(bounds,bounds[1:])):
                    t=np.linspace(h,j,3 if n==1 else 2)[:,None]
                    self.patch(wall(u,t),SKY if i%2 and n==1 else PAINT,X*s)
                sill=self.lid((1.-u[0])*self.rear+u[0]*self.front,np.ones(u.shape[1])*s)
                self.patch(np.stack([sill,wall(u,0.)[0]]),PAINT,s*X)
            u=0. if s<0 else 1.
            ext=[-1.,-.922,.922,1.]
            for i,(l,r) in enumerate(zip(ext,ext[1:])):
                x=np.linspace(l,r,7 if i==1 else 2)[None,:]
                for j,(low,high)in enumerate(((0.,.08),(.08,.967),(.967,1.))):
                    b=np.linspace(low,high,3 if j==1 else 2)[:,None]
                    self.patch(self.canopy(u,b,x),GLASS if i==1 and j==1 else PAINT,Z*s)

    def front_end(self):
        self.valance(1,-.494,.494,.32+self.rise,.513+self.rise,SEAL,.029,5)
        self.valance(1,-.51,.51,.553+self.rise,.711+self.rise,GASKET,.032,5)
        for s in (-1,1):
            self.valance(1,.527*s,.932*s,.524+self.rise,.704+self.rise,FLASH,.038,3)
            self.valance(1,.855*s,.969*s,.544+self.rise,.703+self.rise,AMBER,.045,2)
        self.valance(1,-.292,.292,.391+self.rise,.488+self.rise,WHITE,.046,3)

    def rear_end(self):
        for s in (-1,1):
            self.valance(-1,.506*s,.96*s,.584+self.rise,.806+self.rise,BRAKE,.032,3)
            self.valance(-1,.67*s,.95*s,.645+self.rise,.696+self.rise,RUBY,.041,2)
        self.valance(-1,-.293,.293,.48+self.rise,.584+self.rise,WHITE,.038,3)

    def details(self):
        for s in (-1,1):
            self.box(vec(s*(self.width+.052),self.top(.784)+.109,.749),(.198,.09,.13),PAINT)
        if self.rack:
            for s in (-1,1):
                self.box(vec(s*.483,self.h+.004,(self.start+self.end)*.5),(.052,.073,(self.end-self.start)*.91),DECOR)

    def wheel(self,s,z):
        self.joint=(z,self.r)
        m=vec(s*(self.width-.119),self.r,z)
        outward=X*s
        r=self.r
        n=12
        a=np.linspace(0,math.tau,n+1)[None,:,None]
        ray=Y*np.cos(a)+Z*np.sin(a)
        lane=np.array([-.087,.078,.099,.099])
        radius=np.array([.976,1.,.876,.63])
        v=m+outward*lane[:,None,None]+r*radius[:,None,None]*ray
        self.patch(v,TYRE,ray,seam=True)
        self.disk(m+outward*.101,outward,r*.648,STEEL,n)
        for k in range(5):
            phi=k*math.tau/5
            dir_=Y*math.cos(phi)+Z*math.sin(phi)
            tan=Z*math.cos(phi)-Y*math.sin(phi)
            center=m+outward*.104
            self.quad(center-tan*.042,center+dir_*r*.584-tan*.027,
                      center+dir_*r*.584+tan*.027,center+tan*.042,ALLOY,outward)
        self.joint=(0,0)


class Transit(ScheduledBus,Body):
    """Combine the full-size service bus with the common wheel builder."""
    pass

def main():
    stream=OUT/'cars.tmp'
    with stream.open('wb') as f:
        f.write(b'CAR5')
        f.write(struct.pack('<I',len(SPECS)))
        def write_vehicle(m):
            print(m.i,m.hi,m.save(f))
            if m.hi:
                print("Interior",m.inside.save(f),"Glass",m.glazing.save(f))
        for index,spec in enumerate(SPECS):
            f.write(struct.pack('<f',spec[3]))
            write_vehicle(Body(index,True))
            write_vehicle(Approach(index,False))
        write_vehicle(Transit())
        write_vehicle(Transit(False))
    print('Road cars',stream.stat().st_size)
    stream.replace(OUT/'cars.bin')

if __name__=='__main__':main()
