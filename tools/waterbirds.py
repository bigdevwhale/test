"""Meshes of a mute swan, drake, mallard and young mallard. Units in metres.

Each section of the plumage wraps a transverse ellipse. The skin weights
let the head turn independently, with a second hinge for the long neck.
These are original meshes, not a reconstruction of individual wild birds.
"""
from moving_mesh import Mesh, OUT, X,Y,Z,vec,normal,colour,coords,rotation,uvgrid
from scipy.interpolate import PchipInterpolator
import numpy as np
from math import pi

def color(s,mode=0):
    return colour(s,(mode+.5)/16.)

def mix(a,b,x):
    return a+(b-a)*x

def ramp(lo,hi,x):
    k=np.clip((x-lo)/(hi-lo),0.,1.)
    return k*k*(3.-2*k)

class Bird(Mesh):
    def __init__(self,kind,far):
        super().__init__()
        self.kind=kind
        self.far=far
        self.heady=[.222,.222,.241,.655][kind]
        self.headz=[.195,.191,.179,.437][kind]
        self.neckz=[.118,.118,.123,.288][kind]
        self.hd=8 if far else 20
        self.diam=12 if far else 24

    def body(self,profile,coat,n=22):
        v=np.asarray(profile,float)
        th=np.linspace(0.,2*pi,self.diam+1)[None,:]
        z=np.linspace(v[0,0],v[-1,0],(n//2 if self.far else n)+1)
        y,xr,yr=PchipInterpolator(v[:,0],v[:,1:])(z).T
        p=coords(xr[:,None]*np.sin(th),y[:,None]+yr[:,None]*np.cos(th),z[:,None])
        normal=p-coords(0,y[:,None],z[:,None])
        col=coat(p,th) if callable(coat) else coat
        self.patch(p,col,normal,seam=True)

    def neck(self,profile,coat,rows=22):
        v=np.asarray(profile,float)
        dist=np.r_[0,np.cumsum(np.linalg.norm(np.diff(v[:,:2],axis=0),axis=1))]
        knots=np.linspace(0,dist[-1],rows//2+2 if self.far else rows+1)
        y,z,w,h=PchipInterpolator(dist,v)(knots).T
        centre=coords(0,y,z)
        along=normal(np.gradient(centre,axis=0))
        side=np.cross(X,along)
        th=np.linspace(0.,pi*2,self.hd+1)[None,:,None]
        tube=X*w[:,None,None]*np.cos(th)+side[:,None,:]*h[:,None,None]*np.sin(th)
        p=centre[:,None,:]+tube
        k=knots/dist[-1]
        axis=coords(ramp(.04,.987,k),ramp(.42,.968,k))[:,None,:]
        col=coat(p,k[:,None]) if callable(coat) else coat
        self.patch(p,col,tube,seam=True,axis=axis)

    def head(self,size,crown,bill,eye):
        self.joint=(1.,1.)
        p=vec(0,self.heady,self.headz)
        w,h,l=size
        u,v=uvgrid(self.diam,7 if self.far else 17)
        lon=u*2*pi
        lat=(v-.5)*pi
        a,b,c=np.sin(lon)*np.cos(lat),np.sin(lat),np.cos(lon)*np.cos(lat)
        # Cheeks are widest below eye level. The forehead slopes down into
        # the upper mandible, leaving the broad occipital contour behind.
        q=coords(w*a*(1.-.153*b),h*(b-.227*np.maximum(c,0)*np.maximum(.0,b)),l*(c-.166*b))
        col=crown(a,b,c) if callable(crown) else crown
        self.patch(p+q,col,q,seam=True)
        for side in (-1,1):
            o=p+vec(w*side*.907,h*.156,l*.256)
            r=eye
            if not self.far:
                for scale,c0,bias in [(1.3,'4c3722',-.04),(1.06,'322219',.316)]:
                    self.ellipsoid(o+X*bias*r*side,vec(.65,scale,scale)*r,color(c0,6),10,6)
            self.ellipsoid(o+X*r*.694*side,vec(.563,1.,1.)*r,color('120f11',6),self.hd,6)
            if not self.far:
                self.ellipsoid(o+vec(1.09*side,.36,.25)*r,np.full(3,r*.247),color('f7f7e6',6),7,4)
        prof=[(p[2]+l*z,p[1]+h*y,w*rw,h*rh) for z,y,rw,rh in [
             (.511,-.235,.516,.251),(.876,-.144,.484,.256),(1.101,-.236,.419,.171),
             (1.406,-.322,.405,.112),(1.695,-.391,.458,.105),(1.836,-.445,.386,.09),
             (1.928,-.479,.014,.028)]]
        self.body(prof,color(bill,7),16)
        # Flattened lower mandible and its dark seam.
        self.body([(z,y-h*ry*.951,rx*.989,ry*.276)for z,y,rx,ry in prof],color('432e1f',7),12)
        self.body([(z,y-h*ry*1.698,rx*.952,ry*.411)for z,y,rx,ry in prof],color(bill,7)*[.908,.818,.671,1.],12)
        if not self.far:
            for s in (-1,1):
                self.ellipsoid(p+size*vec(.183*s,-.133,1.197),size*vec(.058,.034,.101),color('372416',7),8,4,rotation(X,.17))
            self.ellipsoid(p+size*vec(0,-.394,1.778),size*vec(.174,.089,.136),color('493527',7),12,5)
        self.joint=(0.,0.)

    def feather(self,base,tip,transverse,width,c,curve,rise=.0):
        u,v=uvgrid(3,5)
        d=normal(np.array(transverse))
        offset=(2.*u-1.)*width*np.maximum(.002,np.sin(v*2.886+.253))**.45
        p=np.array(base)+(np.subtract(tip,base)[None,None,:])*v[...,None]+d*offset[...,None]
        p+=4.*(v*(1.-v))[...,None]*curve
        p+=Y*(width*.226*(1.-(u*2.-1.)**2.)+rise*v)[...,None]
        light=1.-.16*(1.-v)**2.-.085*(u*2.-1.)**2.
        col=c*coords(light,light,light,1.)
        self.patch(p,col,Y if abs(d[0])>.67 else X*np.sign(base[0]))

    def mallard(self,male):
        bistre=color('514138',1)
        buff=color('b19774',2)
        def plumage(p,theta):
            z=p[:,:,2]
            if male:
                c=mix(color('c3bfad',3),color('86827a',1),ramp(.047,.132,p[:,:,1])[...,None])
                c=mix(c,color('693c2a',3),ramp(.043,.107,z)[...,None])
                c=mix(c,color('292829'),ramp(-.134,-.204,z)[...,None])
                return mix(c,color('e6dec7',0),ramp(-.192,-.238,z)[...,None])
            return mix(buff,bistre,.68*ramp(.043,.121,p[:,:,1])[...,None])
        self.body([(-.297,.113,.002,.003),(-.263,.092,.043,.016),(-.198,.054,.084,.043),
                    (-.154,.047,.097,.068),(-.079,.042,.101,.092),(.026,.046,.098,.095),
                    (.117,.051,.081,.09),(.175,.049,.043,.071),(.198,.051,.002,.004)],plumage)
        def neck(p,s):
            if not male:return mix(buff,color('957553',2),s[...,None])
            c=mix(color('653a27',3),color('f2ecdc',0),ramp(.128,.134,p[:,:,1])[...,None])
            return mix(c,color('114130',4),ramp(.145,.147,p[:,:,1])[...,None])
        self.neck([(.047,.087,.081,.084),(.087,.114,.071,.068),(.119,.135,.057,.051),
                   (.157,.137,.04,.039),(.184,.144,.041,.045),(.208,.159,.043,.051),
                   (.221,.18,.022,.028)],neck)
        def drake(a,b,c):
            return mix(color('17543c',4),color('172425',4),ramp(.032,.772,b)[...,None])
        def hen(a,b,c):
            band=ramp(.34,.629,b)+ramp(.214,.083,abs(b-.159))
            return mix(color('bf9869',2),color('49352b',1),np.minimum(1.,band)[...,None])
        self.head(vec(.0465,.055,.061),drake if male else hen,'d7a327' if male else 'a45a2d',.00652)
        for s in [-1,1]:
            wm=vec(.066*s,.091,-.057)
            self.ellipsoid(wm,vec(.0368,.059,.151),color('81786a',1) if male else color('88664c',2),self.diam,9,rotation(X,.146))
            # The blue-violet secondary feathers bordered by white.
            for j,(scale,tone) in enumerate([(1.,'dbd6bc'),(.857,'281d22'),(.69,'313872')]):
                self.ellipsoid(wm+vec((.0318+.002*j)*s,-.001,-.059),vec(.006,.019*scale,.061*scale),color(tone,5),self.hd,5,rotation(X,.27))
            if self.far:continue
            for i in range(10):
                a=i*.171
                q=vec(s*(.012+.092*np.sin(a)),.152-.048*(1.-np.cos(a)),-.05-.02*np.sin(a))
                end=q+vec(-s*.026,-.008,-.148+.048*i/9)
                self.feather(q,end,vec(s*np.cos(a),-np.sin(a),0),.014,color('8b8378' if male else '967857',1 if male else 2),vec(.008*s,.011,.0))
            for i in range(6):
                a=i*.068
                q=vec(s*(.094+.01*i/6),.082-.005*i,.068-a*.21)
                self.feather(q,q+vec(s*.002,.002,-.092),vec(s*.5,.92,.16),.012,color('aba294' if male else '937250',1 if male else 2),vec(.011*s,.008,.0))
            if male:
                c=vec(.012*s,.106,-.214)
                q=[c+vec(.0,.012+.012*np.sin(a),.017*np.cos(a)) for a in np.linspace(-1.6,2.073,9)]
                self.tube(q,.00371,color('222220'),6)

    def duckling(self):
        cream=color('d2a95b',3)
        dark=color('503623',3)
        def plumage(p,theta):
            h=p[:,:,1]
            return mix(cream,dark,ramp(.044,.109,h)[...,None])
        self.body([(-.229,.133,.003,.006),(-.176,.09,.054,.042),(-.114,.062,.083,.073),
                   (-.031,.057,.105,.094),(.071,.061,.099,.098),(.139,.063,.071,.089),(.196,.081,.002,.004)],plumage)
        self.neck([(.062,.103,.08,.08),(.127,.121,.064,.071),(.172,.127,.047,.061),
                   (.209,.133,.054,.057),(.23,.159,.024,.026)],cream,12)
        def crown(a,b,c):
            band=ramp(.361,.495,b)+ramp(.132,.076,abs(b-.15))
            return mix(cream,dark,np.minimum(1.,band)[...,None])
        self.head(vec(.068,.075,.078),crown,'534136',.0097)
        for s in [-1,1]:
            self.ellipsoid(vec(.077*s,.092,-.069),vec(.037,.053,.085),dark,self.hd,9)
            self.ellipsoid(vec(.105*s,.1,-.078),vec(.012,.024,.032),cream,self.hd,9)

    def swan(self):
        down=color('eae8df',3)
        light=color('fffdf7')
        self.body([(-.696,.191,.003,.005),(-.611,.164,.072,.036),
                   (-.478,.124,.144,.069),(-.371,.077,.196,.13),(-.19,.084,.222,.177),
                   (.042,.08,.211,.204),(.181,.082,.172,.208),(.319,.11,.14,.173),
                   (.393,.091,.092,.114),(.429,.084,.004,.006)],down,39)
        self.neck([(.119,.226,.159,.157),(.186,.271,.131,.126),
                   (.247,.286,.103,.1),(.314,.287,.078,.079),(.404,.254,.059,.068),
                   (.489,.246,.052,.059),(.573,.278,.047,.049),(.623,.334,.048,.045),
                   (.661,.397,.059,.061),(.662,.444,.025,.023)],light,37)
        def mask(a,b,c):
            # Dark loral patch joining the eye to the base of the coral bill.
            d=c+ramp(-.254,.099,b)*.148
            black=ramp(.412,.679,d)*ramp(.579,.255,b)*ramp(-.673,-.351,b)
            return mix(light,color('1a1b1d',6),black[...,None])
        self.head(vec(.068,.079,.095),mask,'cf6b37',.0087)
        self.joint=(1.,1.)
        self.ellipsoid(vec(0,.662,.522),vec(.039,.032,.037),color('1f2121',6),self.hd,9)
        for s in [-1,1]:
            self.ellipsoid(vec(.052*s,.657,.483),vec(.015,.024,.044),color('1a1c1c',6),self.hd,9,rotation(X,.25))
        self.joint=(0.,0.)
        for s in [-1,1]:
            self.ellipsoid(vec(.138*s,.178,-.121),vec(.102,.121,.338),down,self.diam,11,rotation(X,.154))
            if self.far:continue
            # Primary tips overlap obliquely from the shoulder to the
            # raised rear edge. The fan follows the folded wing section.
            for row in range(2):
                count=16 if not row else 13
                for i in range(count):
                    f=(i+.44*row)/count
                    angle=.126+1.543*f
                    r=.091+.134*np.sin(angle)
                    y=.161+.132*np.cos(angle)
                    z=.119-.118*row-.088*f+.012*np.sin(17.5*i)
                    q=vec(s*(r-.046),y-.012,z)
                    d=vec(s*np.cos(angle),-np.sin(angle),-.218)
                    col=mix(color('e9e9e7'),color('fdfdf6'),.855-.224*f+.14*np.sin(i*3.13))
                    tip=vec(s*(.055+.144*np.sin(angle)),.123+.14*np.cos(angle)-.037*f+.031*row,
                            -.262-.181*row+.197*f+.067*np.sin(4*f)+.011*np.cos(23.8*i))
                    self.feather(q,tip,d,.025+.003*row,col,vec(s*(.035+.045*np.sin(angle)),.008+.063*np.cos(angle),.0))
            for i in range(17):
                k=i/16.
                # A shallow taper down along the tips of the primaries.
                q=vec(s*(.044+.117*k),.182+.105*(1.-k*k),-.176-.064*k)
                tip=vec(s*(.024+.133*k),.23-.13*k+.009*np.sin(i*7.436),-.657+.183*k)
                d=vec(.811*s,-.17-.66*k,-.05)
                self.feather(q,tip,d,.021,light,vec(.029*s,.034-.012*k,.0))
            for j in range(8):
                p=vec(s*(.012+j*.013),.182,-.357)
                end=p+vec(-s*.045,.036-j*.003,-.327+j*.018)
                self.feather(p,end,X,.023,light,vec(.018*s,.052,.0))

def bake():
    with (OUT/'waterbirds.bin').open('wb') as file:
        file.write(b'POND')
        for k in range(4):
            for far in [False,True]:
                m=Bird(k,far)
                if k==3:m.swan()
                elif k==2:m.duckling()
                else:m.mallard(k==0)
                print(k,far,m.save(file))

def paths():
    import json
    from shapely import Point,Polygon,LineString,STRtree
    from scipy.interpolate import CubicSpline
    from scipy.ndimage import map_coordinates
    city=json.loads((OUT/'world.json').read_bytes())
    ground=np.fromfile(OUT/'height.bin','<f').reshape(city['nz'],city['nx'])
    ponds=city['water']
    raw=json.loads((OUT.parent/'build/clearance.json').read_bytes())
    structures=STRtree([Polygon(p)for p in raw['solid'] if len(p)>=3])
    flights=[]
    bad=0
    def lane(pond,vertices,birds,speed,at=0):
        nonlocal bad
        p=np.asarray([*vertices,vertices[0]],float)
        s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
        curve=CubicSpline(s,p,bc_type="periodic")
        q=curve(np.linspace(0,s[-1],1+int(s[-1]/.18)))
        line=LineString(q)
        radii=.581 if birds.startswith('s') else .323
        bank=Polygon(ponds[pond]['poly'])
        level=ponds[pond]['y']
        x,z=q.T
        y=map_coordinates(ground,[(z+1250)/2.,(x+1100)/2.],order=1,mode='nearest')
        ok=bank.buffer(-radii-.551).contains(line)
        if not ok or y.max()>level-.102:
            i=np.argmax(y)
            print('Shallow',len(flights),pond,round(y.max()-level,2),q[i].round(1))
            bad+=1
        if not line.is_simple:
            print('Looped',len(flights))
            bad+=1
        close=structures.nearest(line)
        feature=structures.geometries[close]
        if line.distance(feature)<radii+.211:
            print('Deck',len(flights),feature.centroid)
            bad+=1
        for other in flights:
            if other["id"]!=pond:continue
            if line.distance(LineString(other['xy']))<1.38:
                print('Intersecting',len(flights),flights.index(other))
                bad+=1
        flights.append(dict(id=pond,xy=q.round(4).tolist(),birds=birds,v=speed,s=at))
    # A lone white swan on the lower pond and one on the reservoir nearest
    # the medical centre were photographed independently in June.
    lane(0,[(612,53),(628,65),(642,73),(652,76),(649,62),(617,38),(606,44)],'s',.396,4.1)
    lane(4,[(-700,332),(-714,346),(-729,360),(-741,368),(-749,356),(-715,308),(-689,308)],'s',.416,3.8)
    lane(0,[(580,54),(582,47),(570,44),(556,24),(550,26),(565,48),(569,61)],'fyyyy',.283,24.)
    lane(0,[(866,4),(874,16),(876,28),(871,50),(850,57),(843,39),(854,26)],'fmmfm',.315,14.)
    lane(0,[(707,-31),(739,-30),(762,-30),(779,-11),(731,-2),(693,-11)],'ffm',.24,21.)
    lane(1,[(414,-58),(424,-46),(440,-39),(449,-47),(433,-60),(415,-66)],'fyyyyy',.231,3.47)
    lane(1,[(496,-98),(475,-96),(454,-106),(447,-101),(471,-86),(501,-84),(511,-91)],'mfmm',.331,17.4)
    lane(1,[(343,-151),(331,-151),(313,-144),(318,-130),(350,-120),(368,-130),(361,-142)],'ffm',.21,11.31)
    lane(2,[(-899,485),(-924,506),(-956,530),(-970,494),(-919,451),(-883,460)],'mffmm',.261,4.66)
    lane(4,[(-806,252),(-789,269),(-762,284),(-721,256),(-708,229),(-733,260),(-781,255)],'ffmm',.228,21.)
    lane(4,[(-620,244),(-639,271),(-654,271),(-659,246),(-643,220),(-608,218)],'fyyyy',.244,3.)
    # Kuybysheva. Use a basis along the concrete channel. The short loops
    # cannot touch the outlet wall, the silt bar or each other.
    def u(x,v):
        return [797.4+.621*x+.784*v,864.-.784*x+.621*v]
    def around(a,b,v,r,k,s):
        x=np.linspace(0,2.*pi,14,endpoint=False)
        lane(3,[u((a+b)*.5+(b-a)*.5*np.cos(t),v+r*np.sin(t)+.14*np.cos(2*t)) for t in x],
             k,.191+.013*(int(a)%8),s)
    around(3.92,8.48,-1.821,1.04,'fmf',.0)
    around(14.36,26.,-.693,1.804,'mffmm',4.)
    around(29.,49.,2.045,2.923,'ffmfm',11.)
    around(52.,67.,3.74,5.057,'fmff',21.)
    around(70.,91.,5.042,5.846,'fyyyyym',4.1)
    around(95.,121.,2.78,3.521,'fmmf',13.5)
    around(126.,155.,.26,2.12,'fmmff',18.4)
    # The three groups in the wooded pool stay clear of stumps and
    # deadfall, even when swimming in a tight line by the bank.
    lane(7,[(240.52,-118.4),(237.53,-122.96),(230.63,-128.18),
            (224.12,-130.56),(224.85,-127.6),(236.22,-116.92)],'mfmm',.269,1.3)
    lane(7,[(229.56,-116.67),(224.51,-118.64),(218.59,-117.13),(217.62,-110.9),
            (221.6,-107.62),(229.63,-111.36)],'fyyyy',.197,4.7)
    lane(7,[(214.84,-126.33),(207.42,-128.91),(197.86,-124.7),(199.04,-118.38),
            (209.64,-119.54)],'fmf',.228,2.4)
    if bad:raise ValueError(f"{bad} invalid courses")
    print(len(flights),'courses',sum(len(q['birds'])for q in flights),'birds')
    (OUT/'birdpaths.json').write_text(json.dumps(flights,separators=(',',':'))+'\n',encoding='utf8')

if __name__=='__main__':
    paths()
    bake()
