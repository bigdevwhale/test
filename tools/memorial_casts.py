"""Two public sculptures of the alley on Prospekt Lenina, modelled by hand
from photographs of 2023 and later: the soldier of the memorial to the
internationalists and the bust of V. F. Margelov. General build, clothing and
equipment follow the photographs. The faces are studies, not portraits.

Run after castings.py, then run casting_finish.py. The casts have their own
names, because the older ones stand at several other places in the town.
"""
import sys
import numpy as np
from scipy.ndimage import gaussian_filter
from sculpt import Model,rot,D


class Cast(Model):
    def box(self,pos,size,angles=(0,0,0),k=.004,edge=.006):
        """Block with rounded edges, half extents in size."""
        c=self.xy(pos)
        a=self.axes@rot(*angles)
        s=np.array(size,dtype=D)
        r=np.abs(a)@s
        v,coords=self.cut(c-r,c+r,abs(k)+edge)
        q=[t-u for t,u in zip(coords,c)]
        d=[np.abs(q[0]*a[0,i]+q[1]*a[1,i]+q[2]*a[2,i])-(s[i]-edge) for i in range(3)]
        out=np.sqrt(sum(np.maximum(t,0)**2 for t in d))
        inner=np.minimum(np.maximum(np.maximum(d[0],d[1]),d[2]),0)
        self.merge(v,out+inner-edge,k)

    def groove(self,points,k=.004):
        self.path(points,-k)

    def seam(self,points,depth=.002,k=.004):
        self.path([(*p,depth) for p in points],-k)

    def folds(self,a,b,ra,rb,rows,size=.008,k=.012):
        """Cloth gathered round a limb. Rows give the position along it, the
        middle and half width of the arc, the climb and the strength."""
        a=np.array(a,float);b=np.array(b,float)
        axis=(b-a)/np.linalg.norm(b-a)
        u=np.cross(axis,(0,0,1.));u/=np.linalg.norm(u)
        w=np.cross(axis,u)
        if w[2]<0:w=-w
        for t,mid,half,climb,force in rows:
            pts=[]
            for i in range(7):
                e=i/3-1
                ang=np.radians(mid+half*e)
                r=ra+(rb-ra)*t
                p=a+(b-a)*t+axis*(climb*e+.006*np.cos(e*4))+(w*np.cos(ang)+u*np.sin(ang))*(r-size*.62)
                pts.append((*p,size*force*(1.05-.62*abs(e)**1.5)))
            self.path(pts,k)

    def sheet(self,rows,thick=.004,k=.003):
        """Cloth of even thickness spanned over a grid of 3D points."""
        g=np.array([[self.xy(p) for p in row] for row in rows],float)
        for i in range(g.shape[0]-1):
            for j in range(g.shape[1]-1):
                q=[g[i,j],g[i+1,j],g[i+1,j+1],g[i,j+1]]
                for t in ((0,1,2),(0,2,3)):self.tri([q[x] for x in t],thick,k)

    def tri(self,t,thick,k):
        a,b,c=t
        n=np.cross(b-a,c-a)
        if np.dot(n,n)<1e-12:return
        v,co=self.cut(np.min(t,axis=0)-thick,np.max(t,axis=0)+thick,k)
        x=np.stack(np.broadcast_arrays(*co),axis=-1)
        def edge(p,q):
            e=q-p;w=x-p
            u=np.clip(w@e/np.dot(e,e),0,1)[...,None]
            return ((w-u*e)**2).sum(-1)
        d=np.minimum(np.minimum(edge(a,b),edge(b,c)),edge(c,a))
        inside=np.ones(d.shape,bool)
        for p,q in ((a,b),(b,c),(c,a)):inside&=(x-p)@np.cross(n,q-p)>=0
        d=np.where(inside,((x-a)@n)**2/np.dot(n,n),d)
        self.merge(v,(np.sqrt(d)-thick).astype(D),k)

    def cone(self,pos,low,high,k=.01,wave=0.,edge=.004):
        """Upright elliptic frustum: (y,rx,rz) below and above."""
        c=self.xy(pos)
        r=max(low[1],low[2],high[1],high[2])+abs(wave)
        v,(x,y,z)=self.cut(c+[-r,low[0],-r],c+[r,high[0],r],k+edge)
        x=x-c[0];y=y-c[1];z=z-c[2]
        t=np.clip((y-low[0])/(high[0]-low[0]),0,1)
        ang=np.arctan2(x,z)
        f=1+wave*(1-t)*(np.sin(5*ang+.6)+.7*np.sin(9*ang+2.))/r
        rx=(low[1]+(high[1]-low[1])*t)*f;rz=(low[2]+(high[2]-low[2])*t)*f
        d=(np.sqrt((x/rx)**2+(z/rz)**2)-1)*np.minimum(rx,rz)
        self.merge(v,np.maximum(d,np.maximum(low[0]-y,y-high[0])).astype(D),k)

    def melt(self,radius):
        """Round the joins of the large forms before the fine work."""
        gaussian_filter(self.v,radius/self.step,output=self.v)

    def slab(self,normal,offset):
        """Remove everything beyond a plane."""
        n=np.array(normal,float);n/=np.linalg.norm(n)
        g=np.ogrid[tuple(slice(0,x) for x in self.v.shape)]
        d=sum((self.base[i]+g[i]*self.step)*n[i] for i in range(3))-offset
        np.maximum(self.v,d.astype(D),out=self.v)

    def cloth(self,amount,scale,seed,low=-9.,high=9.):
        rng=np.random.default_rng(seed)
        n=gaussian_filter(rng.standard_normal(self.v.shape).astype(D),scale/self.step)
        n/=n.std()
        y=self.base[1]+np.arange(self.v.shape[1])*self.step
        self.v+=(n*amount*((y>low)&(y<high))[None,:,None]).astype(D)


def head(parent,pos,angles,who,step=.0021,reduce=.0031):
    old=who=='margelov'
    m=Cast([-.155,-.17,-.16],[.155,.205,.165],step)
    m.egg((0,.034,-.014),(.076,.084,.094),(4,0,0),0)
    m.egg((0,-.03,.018),(.0585,.082,.064),(9,0,0),.026,2.1)
    m.path([(0,-.06,-.03,.052),(0,-.155,-.03,.057)],.02)
    wide=1.05 if old else .97
    for s in (-1,1):
        m.path([(s*.056*wide,-.03,-.012,.013),(s*.0515*wide,-.07,.002,.0125),
                (s*.03*wide,-.0975,.042,.012),(0,-.103,.06,.013)],.02)
        m.egg((s*.046*wide,-.016,.05),(.02,.013 if old else .015,.02),(0,28*s,-12*s),.014)
        m.egg((s*(.034 if old else .038),-.052,.043),(.0195,.03,.0215),k=.024)
    m.egg((0,-.098,.0655),(.0215 if old else .019,.0165,.0155),k=.016)
    m.egg((0,.05,.06),(.056,.036,.026),(-12,0,0),.02,2.3)
    ridge=.0095 if old else .0065
    m.path([(-.054,.013,.052,.006),(-.036,.021,.071,ridge),(-.013,.0175,.081,ridge),
            (.013,.0175,.081,ridge),(.036,.021,.071,ridge),(.054,.013,.052,.006)],.011)
    m.melt(.0052)
    for s in (-1,1):
        m.cutout((s*.031,-.001,.086),(.019,.0105,.0165),(0,14*s,-4*s),-.011)
        m.egg((s*.031,-.0015,.0635),(.0135,.0118,.0128),k=.0012)
        lid=.0034 if old else .0026
        m.path([(s*.0155,-.0035,.0715,.0018),(s*.024,.0045,.0762,lid),(s*.034,.0052,.0752,lid),
                (s*.0475,-.0025,.0655,.0022)],.0022)
        m.path([(s*.0165,-.0055,.0712,.0014),(s*.026,-.0098,.0738,.0021),(s*.037,-.0092,.0722,.002),
                (s*.047,-.0045,.0655,.0015)],.003)
        m.cutout((s*.031,-.0012,.0772),(.0036,.0036,.0022),k=-.001)
        # The eyebrow is a raised band with a slight arch.
        m.path([(s*.013,.0195,.0885,.0036),(s*.028,.0265,.0835,.0042),(s*.044,.0235,.0705,.0034),
                (s*.054,.0155,.058,.002)],.003)
    m.path([(0,.018,.0825,.0078),(0,.0,.09,.0084),(0,-.018,.0985,.0092),(0,-.031,.1045,.0098)],.011)
    m.egg((0,-.0345,.1065),(.0108 if old else .0098,.0085,.0098),k=.004)
    for s in (-1,1):
        m.egg((s*.0115,-.0362,.0935),(.0068,.0072,.0105),(0,10*s,0),.007)
        m.cutout((s*.0063,-.0425,.0995),(.0038,.0028,.0058),(0,12*s,0),-.0015)
    m.egg((0,-.0585,.0755),(.031,.024,.0178),k=.018)
    w=.0255 if old else .0225
    for s in (-1,1):
        m.path([(0,-.0578,.0958,.0027),(s*.008,-.0568,.095,.0029),(s*w,-.0625,.083,.0016)],.0034)
        m.path([(0,-.0668,.0944,.0033),(s*.01,-.0664,.0924,.0031),(s*w*.93,-.063,.083,.0015)],.0034)
    m.groove([(-w,-.0632,.0852,.0012),(-.01,-.0615,.0964,.0014),(0,-.0622,.0978,.0014),
              (.01,-.0615,.0964,.0014),(w,-.0632,.0852,.0012)],.0018)
    m.cutout((0,-.0815,.0905),(.018,.005,.0045),k=-.01)
    m.cutout((0,-.049,.1005),(.0028,.006,.003),k=-.003)
    for s in (-1,1):
        deep=.0022 if old else .001
        m.groove([(s*.0195,-.034,.0905,deep),(s*.0275,-.048,.0845,deep),(s*.0335,-.066,.0755,deep*.6)],.006)
        if old:
            m.groove([(s*.045,-.058,.066,.0014),(s*.042,-.08,.0645,.0014)],.006)
            m.groove([(s*.007,.022,.0925,.0011),(s*.0085,.032,.0885,.001)],.004)
        m.egg((s*.077,-.01,-.012),(.0085,.031,.0185),(10,-24*s,9*s),.004)
        m.cutout((s*.0845,-.005,-.0075),(.0062,.0195,.0105),(10,-24*s,9*s),-.003)
        m.path([(s*.078,.0085,.0035,.0032),(s*.085,.0195,-.007,.0036),(s*.0895,.012,-.0225,.0038),(s*.0855,-.012,-.0235,.0036),
                (s*.0775,-.0335,-.009,.0042)],.002)
        m.egg((s*.0765,-.0125,.0035),(.0035,.0065,.0035),k=.002)
        m.path([(s*.052,-.075,-.012,.012),(s*.022,-.15,.02,.0125)],.016)
    if old:
        # Short hair below the band, then the band, the crown and the peak.
        for s in (-1,1):m.egg((s*.066,.018,-.03),(.014,.04,.05),(8,0,0),.006)
        m.egg((0,.0,-.072),(.058,.052,.034),k=.012)
        m.frame((0,.057,-.006),rot(-7,0,2))
        yy=.0
        for y,rx,rz,h in [(.0,.0835,.1,.021)]:
            tube(m,(0,y,0),rx,rz,h,.0045)
        tube(m,(0,.0215,0),.0855,.102,.0026,.002)
        tube(m,(0,-.017,0),.0852,.1018,.0024,.002)
        # Crown flares widely over the band and sits a little higher in front.
        crown(m)
        peak(m)
        m.egg((0,.0035,.1015),(.0112,.0112,.0035),k=.0015)
        starlet(m,(0,.0035,.1045),.0088,.0022)
        m.path([(-.081,-.015,.025,.0026),(-.06,-.0125,.0745,.0028),(-.03,-.0115,.096,.0028),(0,-.011,.1025,.0028),
                (.03,-.0115,.096,.0028),(.06,-.0125,.0745,.0028),(.081,-.015,.025,.0026)],.0014)
        m.frame()
    else:
        # Short hair, parted on his left and combed over the forehead.
        g=np.ogrid[tuple(slice(0,n) for n in m.v.shape)]
        x,y,z=[m.base[i]+g[i].astype(D)*m.step for i in range(3)]
        top=np.where(x>.034,(x-.034)*.22,(.034-x)*.055)
        shell=np.sqrt((x/.0835)**2+((y-.036)/.0925)**2+((z+.02)/.1035)**2)
        comb=np.sin((z+.34*x+.0035*np.sin(x*90))*620)*.00075+np.sin((z+.2*x)*233)*.0009
        d=(shell-1)*.088+comb*np.clip((y-.05)/.03,0,1)+top*.06
        # The hairline rises over the temples and falls in front of the ear.
        front=.066-.012*np.cos(x*34)+.006*np.sin(x*41+.5)
        t=np.clip((z+.03)/.066,0,1);t=t*t*(3-2*t)
        low=(-.036)*(1-t)+(front-.3*np.maximum(np.abs(x)-.058,0))*t
        d=np.maximum(d,(low-y)*.8)
        m.merge(m.v,d.astype(D),.0035)
        on=lambda x,z,r,o=.0:(x,.036+.0925*np.sqrt(max(.02,1-(x/.0835)**2-((z+.02)/.1035)**2))-r*.45+o,z,r)
        for i in range(7):
            m.path([on(.043-.002*i,.05-.013*i,.0042),on(.018-.003*i,.063-.0145*i,.0074,.0022),on(-.012-.003*i,.066-.0155*i,.0082,.0022),
                    on(-.038-.002*i,.054-.0155*i,.007),on(-.06,.034-.0155*i,.0045)],.006)
    m.surface(reduce,.72)
    matrix=rot(*angles)
    for p,n,i in m.parts:parent.parts.append((p@matrix.T+pos,n@matrix.T,i))


def tube(m,pos,rx,rz,h,k):
    """Solid elliptic band around the head, half height h."""
    c=m.xy(pos)
    v,(x,y,z)=m.cut(c-.115,c+.115,.01)
    q=[x-c[0],y-c[1],z-c[2]]
    a=m.axes
    u=[q[0]*a[0,i]+q[1]*a[1,i]+q[2]*a[2,i] for i in range(3)]
    ring=(np.sqrt((u[0]/rx)**2+(u[2]/rz)**2)-1)*min(rx,rz)
    m.merge(v,np.maximum(ring,np.abs(u[1])-h),k)


def crown(m):
    c=m.xy((0,.038,-.004))
    v,(x,y,z)=m.cut(c-.15,c+.15,.01)
    v,(x,y,z)=m.v,np.ogrid[tuple(slice(0,n) for n in m.v.shape)]
    q=[m.base[i]+t.astype(D)*m.step-c[i] for i,t in enumerate((x,y,z))]
    a=m.axes
    u=[q[0]*a[0,i]+q[1]*a[1,i]+q[2]*a[2,i] for i in range(3)]
    lift=u[1]-.13*u[2]
    # From the band outwards to a soft rolled edge, then a flat top.
    t=np.clip((lift+.024)/.046,0,1)
    rx=.0845+.0265*t**.8
    rz=.1+.0215*t**.8
    side=(np.sqrt((u[0]/rx)**2+(u[2]/rz)**2)-1)*.088
    top=lift-.0235-.007*(1-(u[0]/.12)**2-(u[2]/.13)**2)
    under=-.026-lift
    d=np.maximum(np.maximum(side,top),under)
    s=np.maximum(.016-np.abs(side-top),0)
    d=np.where(under<0,np.maximum(d,np.maximum(side,top)+s*s/.064),d)
    # Slight tension folds in the cloth between the wire and the band.
    ang=np.arctan2(u[0],u[2])
    d=d+.0011*np.sin(ang*13+1.3*np.sin(ang*4))*np.exp(-((lift+.004)/.016)**2)
    m.merge(v,d.astype(D),.002)
    for i in range(48):
        p=[(i+j)*np.pi/24 for j in (0,1)]
        m.path([(.1105*np.sin(e),.0545+.13*.1205*np.cos(e),-.004+.1205*np.cos(e),.0026) for e in p],.0015)


def peak(m):
    rows=[]
    for r in (0.,.33,.67,1.):
        row=[]
        for i in range(19):
            t=(i/9-1)*1.16
            out=.041*r*max(.0,np.cos(t*1.3))**.7
            row.append((np.sin(t)*(.0835+out*.42),-.0155-.031*r*max(.0,np.cos(t*1.3))**.8,np.cos(t)*(.0995+out)))
        rows.append(row)
    m.sheet(rows,.0022,.0025)
    m.path([(*p,.0029) for p in rows[-1]],.0015)


def far(m,name,cell):
    """A light copy for the distance, merged on a coarser grid."""
    out=Cast([0,0,0],[.02,.02,.02],.01)
    for p,n,i in m.parts:
        q=np.floor(p/cell).astype('int64')+4096
        _,inv=np.unique((q[:,0]*8192+q[:,1])*8192+q[:,2],return_inverse=True)
        count=np.bincount(inv)
        mean=lambda a:np.array([np.bincount(inv,weights=b)/count for b in a.T]).T
        a,b=mean(p),mean(n);b/=np.maximum(np.linalg.norm(b,axis=1)[:,None],1e-9)
        f=inv[i];f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,2]!=f[:,0])]
        out.parts.append((a,b,f))
    out.save(name)


def starlet(m,pos,r,h):
    for i in range(5):
        a=i*np.pi*.4
        m.path([(*pos,h),(pos[0]+r*np.sin(a),pos[1]+r*np.cos(a),pos[2]-.0008,h*.35)],.0008)


def palm(m,wrist,knuckles,tips,across,r=.0088,thumb=None,k=.004):
    """Hand with four separate fingers that bend at both joints."""
    w,c,e,d=[np.array(q,float) for q in (wrist,knuckles,tips,across)]
    m.path([(*w,.026),(*(w*.45+c*.55),.026)],.01)
    for i in range(4):
        o=d*(i-1.5)
        ln=[.93,1.04,1.,.8][i]
        a=c+o
        b=a+(e-c)*.52*ln+(m.bulge if hasattr(m,'bulge') else 0)
        f=a+(e-c)*ln+o*.12
        m.path([(*(w+o*.55),.013),(*a,.0112)],.008)
        m.path([(*a,r*1.16),(*b,r*1.06),(*f,r*.78)],k)
        m.egg(tuple(a),(.0112,.0112,.0112),k=.004)
    if thumb:
        m.path([(*(w+(c-w)*.2+d*thumb[1]),.0145),(*(w+(c-w)*.62+d*thumb[1]*1.9),.012),(*thumb[0],.0088)],.006)


def soldier():
    m=Cast([-.63,-.03,-.24],[.47,1.67,.36],.0049)
    # Trunk under a field jacket. It hangs straight to the middle of the thigh.
    m.egg((0,1.33,-.012),(.196,.215,.118),(-3,0,0),0,2.6)
    m.egg((0,1.13,-.004),(.176,.2,.116),k=.03,power=2.7)
    m.path([(-.02,1.5,-.012,.066),(-.02,1.6,.0,.058)],.022)
    m.path([(-.02,1.585,.004,.062),(-.02,1.625,.004,.058)],.01)
    for s in (-1,1):
        m.egg((s*.155,1.445,-.014),(.095,.062,.08),(0,0,-24*s),.03)
        m.egg((s*.095,1.37,.062),(.075,.075,.045),k=.03)
    m.cone((0,0,0),(.838,.194,.133),(1.12,.17,.112),.014,.0045)
    m.path([(np.sin(e)*.1925,.842+.004*np.sin(3*e),np.cos(e)*.1315,.0052) for e in np.linspace(0,2*np.pi,49)],.005)

    # Trousers. His right leg stands straight, the left one is set forward
    # on the higher stone.
    right=[(-.092,.86,-.005,.098),(-.125,.66,.008,.09),(-.158,.47,.014,.074),(-.172,.31,-.004,.069),(-.177,.255,-.008,.07)]
    left=[(.1,.86,.004,.098),(.143,.67,.045,.089),(.18,.485,.085,.073),(.19,.405,.074,.069),(.194,.372,.07,.071)]
    m.path(right,.02)
    m.path(left,.02)
    for leg in (right,left):
        x,y,z,r=leg[-1]
        # Bloused over the top of the boot, with a rolled edge.
        m.egg((x,y+.012,z),(r*1.09,.034,r*1.12),k=.012,power=2.4)
        for j in range(11):
            a=j*np.pi*2/11
            m.path([(x+np.sin(a)*r*.93,y+.085,z+np.cos(a)*r*.95,.006),
                    (x+np.sin(a+.12)*r*1.05,y+.03,z+np.cos(a+.12)*r*1.07,.0125),
                    (x+np.sin(a+.05)*r*.86,y-.02,z+np.cos(a+.05)*r*.88,.009)],.008)
    for leg,sgn in ((right,-1),(left,1)):
        # Ironed crease at the front and the pull of the cloth at the knee.
        pts=[(x+.004*sgn,y,z+r*.965,.0042) for x,y,z,r in leg[:-1]]
        m.path(pts,.012)
        a,b=leg[1],leg[2]
        c=leg[3]
        m.folds(a[:3],b[:3],a[3],b[3],[(.1,-50*sgn,60,.03*sgn,1.1),(.42,35*sgn,58,-.03*sgn,1.),(.68,-20*sgn,62,.026*sgn,1.25),(.9,30*sgn,64,.02*sgn,1.1)],.0165,.024)
        m.folds(b[:3],c[:3],b[3],c[3],[(.14,-18*sgn,60,-.022*sgn,1.2),(.42,24*sgn,66,.024*sgn,1.15),(.72,-30*sgn,62,-.016*sgn,1.2),(.9,140*sgn,66,.02,1.2)],.0165,.022)
        m.folds(a[:3],b[:3],a[3],b[3],[(.55,150,70,.02,1.2),(.9,190,80,-.02,1.4)],.0165,.022)
    m.seam([(-.19,.8,.045),(-.215,.62,.03)],.0022)
    m.box((.19,.665,.062),(.03,.062,.052),(-8,20,-10),.01,.014)
    m.path([(.142,.722,.122,.004),(.196,.735,.116,.0045),(.232,.715,.075,.004)],.003)

    # Laced boots with a separate sole and heel.
    for x,y,z,sgn,h,turn in ((-.183,.0,.0,-1,.235,-9),(.205,.036,.092,1,.335,16)):
        m.frame((x,y,z),rot(0,turn,0))
        m.path([(0,h,-.012,.0555),(0,.15 if h<.3 else .19,-.018,.051),(0,.083,-.012,.0515)],.012)
        m.path([(0,.062,-.03,.049),(0,.055,.03,.046),(0,.045,.092,.043),(0,.04,.118,.038)],.022)
        m.egg((0,.047,.115),(.046,.034,.045),k=.01,power=2.3)
        m.box((0,.011,.045),(.0465,.0115,.114),(0,0,0),.002,.009)
        m.box((0,.009,-.05),(.041,.013,.029),(0,0,0),.002,.006)
        m.egg((0,.012,.115),(.05,.012,.051),k=.004,power=2.8)
        n=8 if h>.3 else 5
        for i in range(n):
            t=i/(n-1)
            yy=.093+t*(h-.115)
            zz=.0405+.055*(1-t)**3.2
            for s in (-1,1):
                m.path([(s*.021,yy,zz-.002,.0034),(-s*.021,yy+.021,zz-.004*(1-t)-.001,.0034)],.0015)
                m.egg((s*.0235,yy,zz-.004),(.005,.005,.005),k=.001)
        for s in (-1,1):
            m.path([(s*.0285,.08,.078,.0032),(s*.0265,.13,.043,.0034),(s*.027,h-.01,.0375,.0034)],.003)
            m.groove([(s*.046,.04,.09,.0016),(s*.0505,.06,.02,.0016),(s*.045,.085,-.035,.0016)],.003)
        for j in range(3):m.path([(-.05,.1+.022*j,-.02,.004),(0,.092+.022*j,.047+.005*(2-j),.0045),(.05,.1+.022*j,-.02,.004)],.007)
        m.frame()

    # Shirt with stripes in the open collar and broad revers.
    for i in range(7):
        y=1.565-.023*i
        w=.05-.0055*i
        m.path([(-.02-w,y,.05+.0065*i,.0038),(-.02,y-.008,.072+.0065*i,.0044),(-.02+w,y,.05+.0065*i,.0038)],.004)
    for s in (-1,1):
        x=-.02
        # Stand of the collar and the wide fall over it.
        m.sheet([[(x+s*.068,1.6,-.045),(x+s*.074,1.592,.0),(x+s*.06,1.571,.052),(x+s*.043,1.541,.084)],
                 [(x+s*.099,1.553,-.05),(x+s*.106,1.541,.005),(x+s*.1,1.52,.062),(x+s*.108,1.487,.096)]],.005,.004)
        m.sheet([[(x+s*.044,1.543,.084),(x+s*.028,1.47,.112),(x+s*.0,1.388,.127)],
                 [(x+s*.106,1.487,.098),(x+s*.079,1.45,.121),(x+s*.006,1.388,.131)]],.0048,.004)
        m.groove([(x+s*.108,1.481,.104,.002),(x+s*.07,1.489,.116,.0022),(x+s*.043,1.499,.112,.002)],.0025)
        # Shoulder straps and breast pockets with pointed flaps.
        m.path([(s*.105,1.529,-.008,.012),(s*.165,1.512,-.013,.0135),(s*.224,1.476,-.016,.0135)],.004)
        m.egg((s*.112,1.533,-.002),(.0065,.006,.0065),k=.001)
        m.box((s*.12,1.392,.1),(.05,.019,.008),(-5,20*s,0),.0025,.004)
        m.path([(s*.071,1.374,.119,.0035),(s*.12,1.3635,.1115,.0042),(s*.163,1.376,.083,.0035)],.003)
        m.egg((s*.119,1.377,.116),(.0062,.0062,.004),k=.001)
        # Sleeve set into the armhole.
        m.seam([(s*.166,1.525,.03),(s*.188,1.45,.071),(s*.174,1.35,.076)],.0026,.006)
        for j in range(3):
            m.path([(s*(.178-.008*j),1.41-.035*j,.078,.0035),(s*(.142-.012*j),1.375-.035*j,.1,.0075),(s*(.105-.012*j),1.352-.032*j,.108,.003)],.01)

    # Chest rig: three tall magazine pouches with flaps, straps and buttons.
    m.path([(-.187,1.29,.055,.011),(-.02,1.297,.122,.011),(.165,1.29,.066,.011)],.004)
    m.path([(-.187,1.095,.052,.011),(-.02,1.086,.119,.011),(.165,1.095,.063,.011)],.004)
    for s in (-1,1):
        m.box((s*.098-.014,1.375,.112),(.0145,.092,.0052),(-9,14*s,3*s),.002,.003)
        m.box((s*.098-.014,1.418,.119),(.021,.0095,.0068),(-9,14*s,3*s),.001,.003)
        m.path([(s*.115,1.455,.09,.011),(s*.13,1.525,.0,.0115),(s*.11,1.45,-.11,.011),(s*.06,1.25,-.125,.011)],.004)
    for x,z,a in ((-.139,.119,-23),(-.03,.147,0),(.079,.127,19)):
        m.frame((x,1.192,z),rot(-2,a,0))
        m.box((0,-.004,0),(.042,.112,.0245),k=.003,edge=.009)
        m.box((0,.078,.008),(.0445,.0345,.0245),k=.0015,edge=.009)
        m.groove([(-.043,.044,.03,.002),(0,.039,.0335,.0022),(.043,.044,.03,.002)],.0025)
        m.path([(-.041,.0475,.0285,.0026),(0,.0425,.0325,.003),(.041,.0475,.0285,.0026)],.002)
        m.box((0,.028,.0285),(.0068,.03,.0032),k=.0015,edge=.002)
        m.egg((0,.012,.032),(.0062,.0062,.0042),k=.001)
        m.path([(-.024,-.035,.0245,.003),(.004,-.055,.0265,.0055),(.027,-.082,.0235,.003)],.007)
        m.path([(.024,-.02,.0245,.003),(-.006,-.09,.0255,.0045)],.007)
        m.frame()
    # Skirt of the jacket: large pocket, button line and drag folds.
    m.box((-.127,.93,.1),(.044,.054,.0085),(0,-24,2),.003,.005)
    m.box((-.126,.98,.107),(.0485,.0185,.0085),(0,-24,8),.0015,.004)
    m.seam([(-.012,1.07,.129),(-.01,.95,.133),(-.012,.846,.141)],.0024)
    m.path([(-.019,1.07,.125,.0036),(-.017,.95,.13,.0036),(-.019,.846,.137,.0036)],.004)
    for y in (1.03,.95,.88):m.egg((-.031,y,.134),(.0062,.0062,.0045),k=.001)
    for line in ([(-.075,1.055,.115),(-.02,1.018,.128),(.052,1.036,.122)],[(.13,1.06,.098),(.08,.985,.12),(.022,.968,.13)],
                 [(.155,.99,.09),(.1,.92,.119),(.035,.905,.133)],[(-.06,.965,.123),(-.045,.915,.13),(.012,.885,.137)],
                 [(.165,.92,.09),(.12,.868,.12),(.06,.86,.133)],[(-.165,1.06,.06),(-.18,1.01,.04),(-.175,.96,.045)]):
        m.path([(*(np.array(line[0])*[1,1,.95]),.005),(*(np.array(line[1])*[1,1,.93]),.0135),(*(np.array(line[2])*[1,1,.95]),.005)],.022)

    # His right arm hangs to the rifle, the sleeve is full and creased.
    A=(-.21,1.425,-.018);B=(-.338,1.17,-.004);C=(-.268,.952,.098)
    m.path([(*A,.07),(-.278,1.3,-.015,.0655),(*B,.063)],.024)
    m.path([(*B,.063),(-.313,1.06,.043,.057),(*C,.045)],.016)
    m.folds(A,B,.07,.063,[(.2,40,60,.03,1.),(.46,-35,62,-.03,1.1),(.66,30,64,.026,1.2),(.8,-10,70,-.02,1.35),(.93,20,70,.018,1.4),(.6,170,60,.03,1.2)],.0165,.022)
    m.folds(B,C,.063,.045,[(.08,-20,70,.018,1.35),(.24,30,66,-.02,1.3),(.45,-25,62,.02,1.1),(.66,35,60,-.016,1.),(.8,-20,60,.014,.9)],.0145,.018)
    m.path([(-.277,.977,.086,.0465),(-.265,.944,.103,.0465)],.003)
    m.groove([(-.316,.985,.105,.002),(-.27,.99,.135,.002),(-.228,.975,.115,.002)],.003)
    # His left arm bends round the helmet carried on the hip.
    A=(.214,1.425,-.012);B=(.366,1.205,-.004);C=(.327,1.055,.112)
    m.path([(*A,.07),(.294,1.32,-.012,.0655),(*B,.063)],.024)
    m.path([(*B,.063),(.362,1.125,.052,.056),(*C,.045)],.016)
    m.folds(A,B,.07,.063,[(.18,-40,60,-.03,1.),(.42,30,62,.03,1.1),(.62,-30,64,-.026,1.2),(.8,15,70,.02,1.35),(.93,-25,70,-.018,1.4),(.6,185,60,.03,1.2)],.0165,.022)
    m.folds(B,C,.063,.045,[(.1,20,70,-.018,1.3),(.32,-30,66,.02,1.2),(.58,25,62,-.018,1.05),(.8,-10,60,.012,.9)],.0145,.018)
    m.path([(.334,1.074,.1,.0465),(.322,1.048,.122,.0465)],.003)
    m.box((.281,1.36,.052),(.026,.033,.007),(0,38,-22),.002,.004)
    # Canteen or pouch behind the elbow, on the belt.
    m.egg((.186,1.19,.076),(.047,.046,.043),(0,0,-18),.004,2.6)
    m.path([(.158,1.215,.112,.004),(.19,1.2,.12,.004),(.222,1.18,.104,.004)],.002)
    m.egg((.165,1.075,.09),(.02,.04,.02),k=.003,power=3)

    # Helmet with a cloth cover, the open side against the body.
    m.frame((.262,.985,.098),rot(6,12,-10))
    m.egg((0,.0,.0),(.116,.137,.108),(0,0,0),.002,2.25)
    m.path([(-.052,.112,.066,.003),(-.012,.098,.096,.0055),(.045,.088,.09,.003)],.006)
    m.path([(-.1,.02,.055,.0035),(-.07,-.045,.085,.006),(-.02,-.1,.078,.0035)],.007)
    m.path([(-.075,.075,.075,.003),(-.066,.02,.0945,.0055),(-.04,-.03,.104,.003)],.006)
    m.path([(.03,-.02,.104,.003),(.062,-.07,.08,.005),(.035,-.115,.05,.003)],.007)
    m.groove([(-.092,.075,.04,.003),(-.114,.0,.02,.003),(-.09,-.085,.03,.003)],.003)
    m.frame()
    m.bulge=np.array([.0,.0,.016])
    palm(m,(.318,1.043,.132),(.262,1.004,.217),(.18,.95,.212),(.0095,-.0185,.004),.0095,((.215,1.047,.195),-1.4))

    # Right hand closes over the receiver.
    m.bulge=np.array([.0,-.006,.014])
    palm(m,(-.262,.93,.112),(-.258,.865,.163),(-.249,.772,.166),(.0205,.001,.0015),.0098,((-.2,.835,.16),1.5))
    del m.bulge
    m.cloth(.0007,.022,5,.1,1.5)
    m.surface(.0066,.62)

    # The rifle has straight edges and is cut from a finer grid.
    g=Cast([-.66,.5,.02],[.24,.99,.25],.0031)
    a=np.array([-.585,.918,.128]);b=np.array([.196,.628,.146])
    axis=(b-a)/np.linalg.norm(b-a)
    up=np.array([-axis[1],axis[0],0.]);up/=np.linalg.norm(up)
    basis=np.stack([axis,up,np.cross(axis,up)],axis=1).astype(D)
    g.frame(a,basis)
    # Local axes: x to the muzzle, y up, z to the viewer.
    g.path([(.02,-.018,0,.026),(.1,-.004,0,.022),(.2,.003,0,.019)],.008)
    g.path([(.02,-.05,0,.022),(.1,-.018,0,.019),(.19,-.006,0,.017)],.01)
    g.box((.31,.002,0),(.118,.0265,.0165),k=.003,edge=.004)
    g.box((.3,.031,0),(.09,.0085,.0135),k=.002,edge=.006)
    g.box((.305,.006,.0165),(.035,.004,.0024),(0,0,-4),.001,.001)
    g.box((.395,.006,.0165),(.02,.0085,.0018),k=.001,edge=.001)
    g.path([(.222,-.02,0,.0155),(.205,-.066,0,.0165),(.19,-.108,0,.0145)],.004)
    g.path([(.245,-.03,0,.0035),(.262,-.052,0,.0035),(.3,-.05,0,.0035),(.306,-.028,0,.0035)],.002)
    mag=[(.332,-.018),(.338,-.066),(.352,-.112),(.375,-.156),(.404,-.196)]
    for i,(q,r) in enumerate(zip(mag,mag[1:])):
        mid=((q[0]+r[0])/2,(q[1]+r[1])/2,0)
        ang=np.degrees(np.arctan2(r[0]-q[0],-(r[1]-q[1])))
        g.box(mid,(.0265,.0285,.0125),(0,0,ang),.003,.003)
    for o in (-.012,.0,.012):
        g.path([(x+o,y,.0125,.0018) for x,y in mag[1:]],.0015)
    g.box((.412,-.2,0),(.0305,.0055,.0155),(0,0,38),.001,.002)
    g.box((.49,-.002,0),(.066,.0225,.018),k=.003,edge=.008)
    g.box((.488,.027,0),(.05,.0105,.0145),k=.002,edge=.006)
    for i in range(2):g.groove([(.45,-.007+.013*i,.02,.0022),(.53,-.007+.013*i,.02,.0022)],.0015)
    g.path([(.55,.027,0,.0095),(.615,.027,0,.0095)],.002)
    g.path([(.55,.001,0,.0078),(.812,.001,0,.0074)],.002)
    g.box((.625,.015,0),(.011,.021,.0105),k=.002,edge=.003)
    g.box((.775,.022,0),(.0085,.024,.0085),k=.002,edge=.003)
    g.path([(.775,.045,-.008,.003),(.775,.054,-.008,.0025)],.001)
    g.path([(.775,.045,.008,.003),(.775,.054,.008,.0025)],.001)
    g.path([(.806,.001,0,.0105),(.833,.001,0,.0105)],.001)
    g.path([(.585,-.013,0,.003),(.8,-.012,0,.003)],.001)
    g.box((.415,.043,0),(.021,.007,.008),(0,0,3),.002,.002)
    g.surface(.0042,.5)
    m.parts+=g.parts
    face=Cast([0,0,0],[.02,.02,.02],.01)
    head(face,(0,0,0),(3,-4,2),'soldier',.0021,.0027)
    for p,n,i in face.parts:m.parts.append((p*1.1+np.array([-.021,1.715,.017]),n,i))
    m.save('afghan')
    far(m,'afghan_far',.021)


def rocks():
    """Split stone blocks. Both soles are carried by flat upper faces."""
    m=Cast([-.62,-.145,-.37],[.62,.16,.41],.0062)
    rng=np.random.default_rng(1988)
    blocks=[(-.42,-.07,.13,.15,.115,.1,14),(-.3,.0,.17,.115,.125,.075,-8),(-.5,-.1,-.02,.1,.06,.12,30),
            (-.183,-.075,.025,.115,.075,.17,0),(-.035,-.045,.16,.075,.09,.07,24),(.075,-.05,.175,.055,.1,.06,-18),
            (.205,-.055,.12,.125,.091,.19,8),(.385,-.075,.16,.13,.085,.095,-14),(.33,-.08,-.06,.16,.07,.13,20),
            (.02,-.09,-.08,.17,.065,.15,6),(-.34,-.08,-.12,.17,.07,.13,-22),(.13,-.09,-.2,.18,.06,.1,12),(-.12,-.09,-.21,.17,.06,.1,-8)]
    for n,(x,y,z,a,b,c,turn) in enumerate(blocks):
        bs=rot(0,turn,0)
        v,co=m.cut(np.array([x,y,z])-.24,np.array([x,y,z])+.24,.004)
        q=np.stack(np.broadcast_arrays(*[u-t for u,t in zip(co,(x,y,z))]),axis=-1)@bs
        q=q/np.array([a,b,c],dtype=D)
        d=-np.ones(q.shape[:-1],D)*9
        dirs=rng.normal(size=(15,3))
        dirs/=np.linalg.norm(dirs,axis=1)[:,None]
        for w in dirs:
            limit=rng.uniform(.72,1.)
            if n in (3,6):
                # Stones that carry a boot keep a level bed for the sole.
                w[1]=min(w[1],.25);limit=1.02
            d=np.maximum(d,q@w.astype(D)-limit)
        if n in (3,6):d=np.maximum(d,q[...,1]-((.004 if n==3 else .04)-y)/b)
        m.merge(v,(d*min(a,b,c)).astype(D),.0)
    rough=gaussian_filter(rng.standard_normal(m.v.shape).astype(D),1.7);rough/=rough.std()
    wide=gaussian_filter(rng.standard_normal(m.v.shape).astype(D),6);wide/=wide.std()
    m.v+=.0009*rough+.0022*wide
    m.slab((0,-1,0),.115)
    m.surface(.0098,.45)
    m.save('afghan_rocks')
    far(m,'afghan_rocks_far',.034)


def margelov():
    m=Cast([-.275,-.375,-.17],[.275,-.045,.17],.0027)
    m.path([(0,-.08,-.022,.055),(0,-.17,-.028,.064)],.0)
    m.path([(0,-.14,-.024,.06),(0,-.2,-.02,.078)],.03)
    m.egg((0,-.29,-.012),(.178,.125,.105),k=.03,power=2.5)
    for s in (-1,1):
        m.path([(s*.05,-.158,-.03,.042),(s*.12,-.19,-.028,.05),(s*.178,-.234,-.02,.058)],.035)
        m.egg((s*.197,-.281,-.016),(.063,.1,.077),(0,0,9*s),.03,2.2)
        m.egg((s*.085,-.265,.05),(.078,.07,.045),k=.03)
        m.egg((s*.1,-.24,-.085),(.09,.08,.04),k=.03)
    for s in (-1,1):
        # Sleeve seam and the folds drawn from it.
        for a,b,c in (((.15,-.2,.056),(.118,-.226,.085),(.085,-.236,.094)),((.155,-.25,.066),(.125,-.291,.088),(.082,-.318,.096)),
                      ((.159,-.286,.066),(.14,-.325,.076),(.112,-.35,.079)),((.175,-.19,.036),(.2,-.24,.055),(.206,-.3,.052)),
                      ((.226,-.21,.02),(.238,-.255,.034),(.232,-.31,.036)),((.186,-.262,.058),(.214,-.29,.051),(.24,-.302,.03)),
                      ((.11,-.146,.017),(.145,-.166,.028),(.178,-.176,.022))):
            m.path([(s*a[0],a[1],a[2]-.006,.006),(s*b[0],b[1],b[2]-.0065,.0125),(s*c[0],c[1],c[2]-.006,.006)],.018)
        for a,b in (((.14,-.17,-.1),(.06,-.24,-.125)),((.15,-.24,-.1),(.07,-.31,-.122)),((.2,-.2,-.075),(.17,-.3,-.09))):
            m.path([(s*a[0],a[1],a[2],.003),(s*(a[0]+b[0])/2,(a[1]+b[1])/2,(a[2]+b[2])/2-.004,.0075),(s*b[0],b[1],b[2],.003)],.014)
    # The set-in sleeve pulls a soft valley down from the shoulder.
    for s in (-1,1):
        m.groove([(s*.142,-.13,-.04,.004),(s*.158,-.17,.036,.0045),(s*.168,-.235,.0665,.0045),(s*.163,-.34,.07,.004)],.012)
    m.melt(.0042)
    # Knitted vest below the open shirt.
    m.egg((0,-.185,.026),(.045,.075,.05),(24,0,0),.012)
    for i in range(12):
        y=-.133-.0085*i
        z=.0585+.0033*i
        w=.036-.0018*i
        m.path([(-w,y+.003,z-.013,.0014),(0,y-.002,z+.0045,.0017),(w,y+.003,z-.013,.0014)],.0012)
    for s in (-1,1):
        # Shirt collar, standing at the neck and with points folded down.
        m.sheet([[(s*.062,-.112,-.05),(s*.0655,-.116,-.005),(s*.054,-.126,.037),(s*.036,-.152,.066),(s*.017,-.19,.087)],
                 [(s*.074,-.14,-.055),(s*.078,-.144,.0),(s*.074,-.153,.044),(s*.069,-.172,.071),(s*.055,-.2,.089)]],.0038,.003)
        # Jacket collar lies outside it, widely spread.
        m.sheet([[(s*.075,-.128,-.055),(s*.08,-.132,.0),(s*.077,-.144,.044),(s*.074,-.17,.074)],
                 [(s*.103,-.16,-.055),(s*.108,-.166,.004),(s*.112,-.181,.046),(s*.115,-.212,.0755)]],.0042,.0035)
        # Long revers with a zip, meeting low on the breast.
        m.sheet([[(s*.05,-.186,.082),(s*.036,-.24,.1015),(s*.016,-.31,.11),(.0,-.352,.108)],
                 [(s*.1,-.214,.082),(s*.083,-.25,.098),(s*.036,-.318,.11),(.002*s,-.354,.108)]],.0036,.004)
        m.groove([(s*.113,-.216,.079,.0016),(s*.084,-.2085,.0845,.002),(s*.057,-.204,.091,.0014)],.0022)
    # Shirt opening with buttons, zip teeth down one side.
    m.path([(.001,-.2,.0905,.0026),(.002,-.26,.107,.0028),(.001,-.338,.108,.0026)],.003)
    m.groove([(.0055,-.2,.0935,.0012),(.0065,-.26,.1095,.0012),(.0055,-.338,.1105,.0012)],.0015)
    for y,z in ((-.214,.0965),(-.25,.1075),(-.287,.1115)):m.egg((-.004,y,z),(.0046,.0046,.003),k=.0008)
    for i in range(21):
        t=i/20
        x,y,z=np.array((.05,-.247,.1055))*(1-t)+np.array((.004,-.345,.1095))*t
        m.egg((x-.004,y,z+.0008+.002*np.sin(t*3.1)),(.0026,.0014,.0024),(0,0,30),.0005)
    m.egg((.0,-.351,.108),(.0036,.0085,.003),k=.0008)
    # Star of the Hero of the Soviet Union on his left, welt pocket below it.
    m.box((.088,-.2335,.0975),(.0115,.0052,.0016),(-6,20,0),.0008,.001)
    starlet(m,(.0885,-.255,.0985),.0135,.003)
    m.path([(.078,-.286,.0975,.0026),(.102,-.2895,.094,.0036),(.128,-.294,.083,.0026)],.0025)
    m.groove([(.079,-.2815,.1005,.0014),(.102,-.2845,.0965,.0018),(.127,-.289,.0855,.0014)],.0018)
    m.box((-.056,-.236,.1035),(.013,.0055,.0014),(-6,-14,4),.0008,.001)
    m.cloth(.00042,.013,17)
    # The bust is cut by a rising curve below and by a plane at either arm.
    g=np.ogrid[tuple(slice(0,x) for x in m.v.shape)]
    x,y,z=[m.base[i]+g[i].astype(D)*m.step for i in range(3)]
    m.v[:]=np.maximum(m.v,(-.357+.98*x*x+.9*np.maximum(np.abs(x)-.15,0)**2*6-y).astype(D)*.93)
    m.v[:]=np.maximum(m.v,(np.abs(x)+.16*(y+.3)-.236).astype(D))
    m.surface(.0039,.62)
    head(m,(0,0,0),(2,3,0),'margelov',.0021,.0029)
    for p,n,i in m.parts:p[:,1]+=.357
    m.save('margelov')
    far(m,'margelov_far',.0125)


if __name__=='__main__':
    jobs=dict(afghan=soldier,rocks=rocks,margelov=margelov)
    for name in sys.argv[1:] or jobs:jobs[name]()
