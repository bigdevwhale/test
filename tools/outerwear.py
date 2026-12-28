"""Outerwear and weather accessories for the rigged pedestrians."""
from moving_mesh import *
import gait as g
from scipy.interpolate import PchipInterpolator

SKIN,HAIR,TOP,SECOND,LEGS,SHOES,LACES,BAG,LINING,METAL,WHITE,IRIS,LIP,GLOSS,SOCK,FACE=range(16)
def dye(slot,rgb=1.):
    return np.array([*np.broadcast_to(rgb,(3,)),(slot+.5)/16.])

def umbrella(hi):
    m=Mesh()
    m.joint=(g.FERRULE,0.)
    # World origin of the ferrule joint lies in the centre of the gripping palm.
    m.tube([-.099*Y,.932*Y],.0053,dye(METAL,.778),8 if hi else 5)
    m.tube([-.123*Y,.065*Y],.0152,dye(LINING),8 if hi else 5)
    arc=np.linspace(0.,math.pi,15 if hi else 7)
    m.tube(coords(-.044+.044*np.cos(arc),-.117-.041*np.sin(arc),0.),.0136,dye(BAG),7)
    m.ellipsoid(-.088*X-.117*Y,[.0137,.017,.0137],dye(BAG),7,4)
    if hi:
        m.tube([.425*Y,.477*Y],.0172,dye(LINING),9)
        m.tube([.865*Y,.888*Y],.031,dye(LINING),9)
    for k in range(8):
        angle=k*math.tau/8.
        a,b=uvgrid(8 if hi else 3,8 if hi else 4)
        w=angle+a*math.tau/8.
        curve=np.sin(a*math.pi)**2
        radius=b*.538*(1.-curve*b*.046)
        h=.875-.263*b**2.21-.019*curve*b**1.36
        canopy=coords(radius*np.sin(w),h,radius*np.cos(w))
        tint=np.ones_like(canopy[...,:1])*dye(SECOND)
        tint[...,:3]*=(.78+.092*b+.119*curve)[...,None]
        m.patch(canopy,tint,Y)
        if hi:
            m.tube(canopy[-1],.0042,dye(TOP,.818),5)
            seam=canopy[:,0]
            m.tube(seam,.0027,dye(SECOND,.64),4)
            m.tube(seam-Y*.009,.0023,dye(METAL,.621),4)
            m.tube([.454*Y,seam[4]-Y*.014],.0032,dye(LINING),4)
            m.ellipsoid(seam[-1],(.0084,)*3,dye(LINING),6,4)
    return m

class Outerwear:
    def cap(self):
        i=self.i
        self.bone(g.HEAD)
        knit=SECOND if i in (0,1,3,7) else BAG
        # The lower band slopes towards the ears and covers the occiput.
        n=47 if self.hi else 14
        a=np.linspace(0.,math.tau,n+1)[None,:]
        cover=np.array([[.0,.085,.102,.81],[.004,.088,.106,.977],[.032,.089,.107,1.],
                        [.039,.087,.104,.969],[.041,.083,.101,.764],
                        [.059,.085,.102,1.],[.077,.083,.099,.986],
                        [.094,.079,.089,.966],[.11,.064,.076,.914],
                        [.122,.046,.054,.904],[.129,.026,.032,.811],[.133,.002,.003,.690]])
        if i==2:cover[7:,0]-=np.linspace(.0,.015,5)
        if i==4:cover[6:,0]+=np.linspace(.0,.027,6)
        height,w,d,shade=[v[:,None]for v in cover.T]
        r=1.+.014*np.cos(17*a+height*36.)
        x=(w+.0058)*np.sin(a)*r+.006*(height/.123)**3
        z=(d+.006)*np.cos(a)*r+.006
        y=1.663+height-.055*(1.-np.cos(a))*.5*np.clip(1.-height/.104,0.,1.)
        p=coords(x,y,z)
        col=np.ones_like(p[...,:1])*dye(knit)
        col[...,:3]*=shade[...,None]
        self.patch(p,col,p-vec(0.,1.66,0.),True)
        rim_slot=TOP if i in (1,5,6) else knit
        self.tube(p[1],.0026,dye(knit,.746),4,True)
        if i in (0,3,4,6):self.tube(p[2],.0042,dye(rim_slot,.907),5,True)
        if i in (4,6):
            po=vec(.006,p[-1,0,1]+.016,.005)
            self.ellipsoid(po,[.033,.036,.035],dye(SECOND),13,10)
            if self.hi:
                for k in range(16):
                    self.ellipsoid(po+normal(self.rng.normal(size=3))*.0295,[.007,.009,.007],dye(SECOND,.938),6,4)
        if i in (0,2,7):
            self.box([.023,1.681,.108],[.025,.018,.004],dye(BAG),rotation(Y,.217))
        elif self.hi:
            self.tube(p[2]-Y*.009,.00144,dye(LACES,.812),4,True)

    def coat(self):
        i=self.i
        f=self.body_scale
        cold=self.winter
        puff=cold and i not in (2,5)
        hem=([.905,.865,.758,.817,.716,.755,.855,.688] if cold else
             [.932,.938,.836,.929,.874,.785,.948,.767])[i]
        self.hem=hem
        fitted=i in (4,5,7)
        w=(1.03 if cold else .988)*f
        d=(1.113 if cold else 1.014)*f
        shape=np.array([[.671,.226,.231,-.022],[.758,.218,.193,-.018],[.847,.208,.164,-.016],
                        [.928,.201,.147,-.011],[.971,.194,.141,-.009],[1.028,.187,.134,-.005],
                        [1.124,.164 if fitted else .184,.122 if fitted else .129,-.006],
                        [1.21,.172 if fitted else .183,.132,-.004],[1.31,.187 if fitted else .201,.146 if fitted else .135,-.001],
                        [1.382,.201 if fitted else .21,.128,-.016],[1.433,.2 if fitted else .21,.112,-.014],
                        [1.466,.166,.095,-.011],[1.489,.117,.088,-.008],[1.51,.068,.071,-.006]])
        # Quantities used on the sides of each section and on pockets.
        curve=PchipInterpolator(shape[:,0],shape[:,1:],axis=0)
        def layer(y,theta):
            h=np.clip((y-hem)/(1.46-hem),.0,1.)
            roll=6. if hem>.8 else 8.
            waves=(1.-np.cos(roll*h*math.tau))*.5
            bulge=waves**.36 if puff else .0
            pleat=.038*np.cos(5*theta-2.2*y)+.017*np.cos(11*theta-15.42*y)
            pleat+=.022*np.sin(4*theta+44*y+np.cos(theta*7.+y*4.))
            pleat*=.76+.24*np.sin(y*17.)
            off=1.+pleat*.68+.071*bulge
            power=.929
            def signed(x):return np.sign(x)*abs(x)**power
            rw,rd,z=np.moveaxis(curve(y),-1,0)
            x=rw*signed(np.sin(theta))*w*off
            length=g.smooth((1.014-y)/.183)
            forward=rd*d*off+length*.007
            front=forward*np.sign(np.cos(theta))*abs(np.cos(theta))**(power-.35*length)+z+.017*length
            return coords(x,y,front)
        def bones(p):
            x,y,z=np.moveaxis(p,-1,0)
            bottom=y<1.014
            arm=np.where(x>0.,8.,14.)
            first=np.where(bottom,g.PELVIS,g.LOWER)
            second=np.where(bottom,arm,g.CHEST)
            v=np.where(bottom,.792*g.smooth((1.014-y)/.157),g.smooth((y-1.153)/.289))
            v*=np.where(bottom,g.smooth(abs(x)/.098),1.)
            return coords(first,second+.997*v)
        self.bone(g.PELVIS)
        rolls=6 if hem>.8 else 8
        intervals=rolls*(6 if puff else 3) if self.hi else 9
        levels=np.r_[np.linspace(hem,1.46,intervals+1),1.481,1.494,1.509]
        y=levels[:,None]
        angle=np.linspace(0,math.tau,34 if self.hi else 12)[None,:]
        p=layer(y,angle)
        col=np.ones_like(p[...,:1])*dye(TOP)
        if puff:col[:intervals+1,:,:3]*=(.774+.226*np.abs(np.sin(np.arange(intervals+1)*math.pi*rolls/intervals))**.486)[:,None,None]
        col[0,:,:3]*=.767
        self.patch(p,col,coords(np.sin(angle),0,np.cos(angle)),True,axis=bones(p))
        # Fold the lower edge back into the lining.
        inside=p[0]*[.956,1.,.959]+[0,.021,0]
        border=np.stack([inside,p[0]])
        self.patch(border,dye(LINING),-Y,True,axis=bones(border))
        if self.hi:
            # Raised zipper with metal slider, or two rows of horn buttons.
            def strip(start,end,z0,z1,colour,stripes):
                yy=np.linspace(start,end,stripes+1)[:,None]
                line=layer(yy,np.linspace(z0,z1,4)[None,:])+vec(0,0,.007 if z1>.02 else .009)
                self.patch(line,colour,Z,axis=bones(line))
            button=i in (2,5,7)
            if button:
                strip(hem,1.492,-.181,.184,dye(TOP,.898),32)
                for yy in np.arange(.984,1.455,.093):
                    for angle0 in ([-.181,.175] if i in (2,5) else [.0]):
                        point=layer(yy,angle0)+Z*.008
                        j=g.CHEST if yy>1.29 else g.LOWER
                        self.bone(j)
                        self.ellipsoid(point,[.011,.011,.0067],dye(BAG,.809),9,5)
                        self.ellipsoid(point+Z*.005,[.004,.004,.0021],dye(METAL,.781),7,4)
            else:
                strip(hem,1.46,-.064,.064,dye(LINING),intervals)
                strip(hem,1.46,-.016,.015,dye(METAL,.888),intervals)
                self.bone(g.CHEST)
                self.box(layer(1.401,.0)+Z*.014,(.014,.04,.011),dye(METAL))
            # Welt pockets are integrated into the surface, even on a quilted shell.
            self.bone(g.LOWER)
            for s in (-1,1):
                yy=np.linspace(.984,1.124,16)[:,None]
                aa=s*(np.linspace(.889,.616,16)[:,None]+np.linspace(-.073,.071,4))
                p=layer(yy,aa)+vec(s*.004,0,.005)
                self.patch(p,dye(TOP,.782),vec(s,0,1),axis=bones(p))
                self.tube(p[:,1],.0032,dye(BAG,.613),4)
            if fitted:
                self.band(vec(0,1.136,-.004),w*.178,d*.139,.011,dye(TOP,.826),27)
        self.bone(g.CHEST)
        # Lined folds of a hood or an upright collar.
        if i not in (2,5):
            self.ellipsoid(vec(.0,1.422,-.124),(.166*f,.108,.088),dye(TOP,.809),18,10)
            a=np.linspace(0,math.tau,27)
            self.tube(coords(.144*f*np.cos(a),1.46+.052*np.sin(a),-.114+.059*np.sin(a)),.015,dye(TOP,.924),7,True)
        self.band(vec(0.,1.484,-.01),.104,.094,.024,dye(TOP,.834),20)
        if cold or i in (2,4,5):
            # Two overlapping knitted scarf loops and a hanging end.
            slot=SECOND if i in (1,2,3,6) else BAG
            for j in range(2):
                a=np.linspace(.0,math.tau,31 if self.hi else 15)
                points=coords((.098-j*.014)*np.sin(a),1.49+.029*j+.017*np.sin(a*2.+j),
                              -.006+(.094-.013*j)*np.cos(a))
                self.tube(points,.024 if j else .028,dye(slot,.944 if j else .847),9,True)
            if i in (2,4,5,7):
                path=coords(np.linspace(.047,.075,10),np.linspace(1.491,1.23,10),.121+np.sin(np.linspace(-.54,2.4,10))*.049)
                self.tube(path,np.linspace(.026,.031,10),dye(slot),8)
                if self.hi:
                    for k in range(9):
                        a=path[-1]+vec((k-4)*.006,0.,0.)
                        self.tube([a,a-.034*Y+.004*Z],.00242,dye(slot,.884),4)
        for s in [-1,1]:
            if i in (0,3,4,6):
                self.tube([[.062*s,1.478,.098],[.049*s,1.412,.119],[.051*s,1.368,.146]],
                          .00258,dye(LACES,.892),5)
                self.tube([[.051*s,1.368,.145],[.051*s,1.34,.152]],.0033,dye(METAL),5)
