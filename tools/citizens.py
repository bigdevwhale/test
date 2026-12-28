"""Fictional adult pedestrians, tailored around the common rig in gait.py.

Geometry is original. See portrait.py for the head surfaces and face maps.
The first colour component of the material lookup is the index in a palette.
"""
from moving_mesh import *
import gait as g
import portrait
from scipy.interpolate import PchipInterpolator

from outerwear import (Outerwear,umbrella,dye,SKIN,HAIR,TOP,SECOND,LEGS,SHOES,LACES,BAG,
                       LINING,METAL,WHITE,IRIS,LIP,GLOSS,SOCK,FACE)

def curve(xs):
    return PchipInterpolator(xs[:,0],xs[:,1:],axis=0)

# Warm and cool summer outfits. Each row is a top, a contrast layer, trousers,
# shoes, sole and a bag. A second table controls the complexion and the hair.
SETS=[
    'dcd3bd 546672 415369 6b422d dddbd3 6c4830',
    'c16c50 843833 343646 e6e6db b5afb0 423738',
    '4f7181 a3afae c6b8a0 313333 dae0de 804933',
    '384c67 d4c7b2 484347 704632 c7bbae 41352d',
    '7e8d75 efdbbe 3b4548 e6e2d5 e4dac9 323e37',
    'eccb8e d8894f 455771 8e816e eee2d2 734327',
    '853d4e e8cec0 2e3645 b8ada4 ece6d6 342f2b',
    'e1e3df 2d4861 6585a1 465265 daddd9 303f55',
    'baa8ba 765975 4b4d60 f4eee6 c2b9ae 5f4345',
    '368e92 253c46 4e4540 343237 e4e0cd 4f4938',
    '43464a c5b6a5 738697 d1cfc3 cececb 625344',
    '91b3c9 445565 425061 543d32 f3eadd 5d4838',
    '9e7657 aab4b8 475d69 52362c d7ccb6 47473f',
    'd2a19e f1dfcf 54474d c9b79d e8e4de 61352a',
    '465c50 a0976d 33343b beaa91 eee5dc 87342c',
    'd4c098 4f6c68 895844 57342b f1efe3 785e41',
]
PEOPLE=['dba78c 30251f 3e372a bd7160','c78e76 38261b 3e2e25 a3564b',
        'e5b09a 785339 39483c c47164','deaf93 553623 515f60 c76d66',
        'c38d77 261a14 472d21 ac6053','e2ae90 b49460 626453 be7363',
        'cc977c 7b6d59 3a302a ac6a56','ebbea8 30201b 5f493e c46f65']

def palettes():
    rows=[]
    for i in range(8):
        for j in range(len(SETS)):
            tone,hair,eyes,lip=PEOPLE[(j*3+i*5)%len(PEOPLE)].split()
            if i==2:hair=['96908b','60544e','b8afa2','504239'][j%4]
            shirt,extra,pants,shoe,lace,bag=SETS[j].split()
            if i==2 and j%2==0:shirt,pants=pants,shirt
            if i==6:pants=['373144','505261','282b33','334153'][j%4]
            if i==7:extra=['e9d8b8','e9e9df','1a3339','f0bb9c'][j%4]
            row=[tone,hair,shirt,extra,pants,shoe,lace,bag,'262729','c4bcb0',
                 'f8eedc',eyes,lip,'1f2b32','d3cfc5',tone]
            rows.append([[*bytes.fromhex(s),255]for s in row])
    return np.array(rows,dtype='u1')

class Citizen(Mesh,Outerwear):
    def __init__(self,index,hi,season=0):
        super().__init__()
        self.i=index
        self.cool=season>0
        self.winter=season==2
        self.female=index>=4
        self.hi=hi
        self.outfits=[TOP,SECOND,LEGS,BAG]
        self.rng=np.random.default_rng(814+index)
        self.body_scale=[1.,.959,1.108,.981,.956,.972,.86,.923][index]
        self.work=[0,3,5]
        self.sections=22 if hi else 10
        self.mapping=None
        self.profile=portrait.profile(index)
        self.head()
        if self.cool:self.coat()
        else:self.torso()
        for s in (-1,1):
            self.leg(s)
            self.arm(s)
            self.foot(s)
        if not self.cool:self.trim()
        elif index in (1,3,6):self.trim()

    def bone(self,key):
        if isinstance(key,int) or isinstance(key,np.integer):
            self.joint=(key,0)
            self.mapping=None
        else:self.mapping=np.asarray(key)

    def patch(self,points,col,out=None,seam=False,uv=None,normals=None,axis=None,flip=False):
        if self.mapping is not None:
            y=np.asarray(points)[:,:,1]
            knots=self.mapping[:,0]
            j=np.clip(np.searchsorted(knots,y)-1,0,len(knots)-2)
            blend=g.smooth((y-knots[j])/np.maximum(knots[j+1]-knots[j],.0001))
            axis=coords(self.mapping[j,1],self.mapping[j+1,1]+.997*blend)
        super().patch(points,col,out,seam,uv,normals,axis,flip)

    def form(self,rows,slot,n=None,power=1.,fold=0.,tone=1.,caps=True):
        # y, horizontal radius, depth radius, centre x, centre z, shading
        a=np.array([list(row)+[0.]*(5-len(row))+[1.]*(len(row)<6) for row in rows])
        n=n or self.sections
        theta=np.linspace(0,math.tau,n+1)[None,:]
        y,w,d,x,z,shade=[v[:,None]for v in a.T]
        def bend(r):return np.sign(r)*np.abs(r)**power
        crinkle=.56*np.cos(5*theta+3.1*y)+.31*np.cos(10*theta-16.3*y)+.13*np.sin(7*theta+y*37.)
        offset=1.+fold*crinkle
        normals=coords(bend(np.sin(theta)),np.zeros_like(y),bend(np.cos(theta)))
        points=coords(x+w*normals[...,0]*offset,y,z+d*normals[...,2]*offset)
        co=np.ones_like(points[...,:1])*dye(slot)
        co[...,:3]*=np.clip(shade*tone*(1.+crinkle*fold*.68),0.,1.02)[...,None]
        self.patch(points,co,normals,seam=True)
        if caps:
            for j,s in [(0,-1),(-1,1)]:
                ring=np.stack([points[j],np.broadcast_to(np.array([x[j,0],y[j,0],z[j,0]]),points[j].shape)])
                if s<0:ring=ring[:,::-1]
                # θ grows from +Z to +X and V points to the hub.
                self.patch(ring,dye(slot,tone*.84),normals=np.broadcast_to(s*Y,ring.shape))

    def band(self,center,dx,dz,r,col,n=20):
        theta=np.linspace(0,math.tau,n+1)[:,None]
        self.tube(center+dx*np.sin(theta)*X+dz*np.cos(theta)*Z,r,col,5,True)

    def head(self):
        self.bone([(1.428,g.CHEST),(1.513,g.NECK),(1.575,g.HEAD)])
        self.form([(1.417,.072,.063,0,-.013,.65),(1.464,.066,.055,0,-.009,.72),
                   (1.51,.049,.048,0,.003,.76),(1.559,.051,.056,0,.009,.63),
                   (1.589,.052,.054,0,.009,.61)],SKIN,14 if self.hi else 8)
        self.bone(g.HEAD)
        face,uv,normals,shade=portrait.surface(self.i,self.hi,self.profile)
        co=np.ones_like(face[...,:1])*dye(FACE)
        co[...,:3]*=shade[...,None]
        self.patch(face,co,normals,seam=True,uv=uv)
        # Seal the under-jaw. The neck bends independently while looking around.
        ring=face[0]
        self.patch(np.stack([ring,np.broadcast_to([0,1.547,.022],ring.shape)]),dye(SKIN,.745),-Y)
        for s in (-1,1):
            outer=.072*portrait.FITS[self.i][10]
            self.ellipsoid(vec(outer*s,1.618,.002),(.010,.027,.014),dye(SKIN,.88),10 if self.hi else 6,7 if self.hi else 4)
            if self.hi:
                helix=np.array([[.005,.0,.005],[.009,.013,.012],[.012,.025,.004],[.012,.026,-.008],
                                [.011,.019,-.013],[.009,.005,-.014],[.008,-.011,-.01],[.006,-.02,-.005]])
                self.tube(helix*vec(s,1.,1.)+vec(outer*s,1.617,.002),.00261,dye(SKIN,.983),7)
                self.ellipsoid(vec((outer+.0085)*s,1.619,.003),(.0023,.012,.007),dye(LIP,.734),9,7)
                self.ellipsoid(vec((outer+.010)*s,1.614,.008),(.003,.005,.004),dye(SKIN,.93),8,5)
                if self.female:
                    self.ellipsoid(vec(s*(outer+.006),1.595,.007),(.0036,)*3,dye(METAL),7,4)
        self.features()
        self.hairstyle()
        if self.winter:self.cap()

    def features(self):
        if self.i==2 or (not self.winter and self.i in (1,6)):
            # Reading glasses or sunglasses, curving towards the temples.
            for s in (-1,1):
                theta=np.linspace(0,math.tau,22 if self.hi else 10)
                shape=lambda a:np.sign(a)*np.abs(a)**.679
                ring=coords(s*(.032+.0237*shape(np.cos(theta))),1.637+.0146*shape(np.sin(theta)),.108-.009*s*s*shape(np.cos(theta)))
                self.tube(ring,.00196,dye(LINING),6 if self.hi else 4,True)
                if self.i!=2:
                    self.patch(np.stack([np.broadcast_to([s*.032,1.637,.108],ring.shape),ring]),dye(GLOSS),Z)
                self.tube([ring[0],vec(s*.072,1.644,.043),vec(s*.078,1.638,-.004)],.0024,dye(LINING),6)
            self.tube([[-.011,1.641,.118],[0,1.645,.119],[.011,1.641,.118]],.0022,dye(METAL),5)

    def hairstyle(self):
        i=self.i
        short=i in [0,1,2,3,6]
        side_part=-1. if i in (0,5,7) else 1.
        thick=[.009,.006,.0038,.012,.013,.019,.008,.017][i]
        def point(theta,frac,extra=0.):
            a=np.cos(theta)
            front=g.smooth((a-.26)/.67)
            back=g.smooth((-a-.154)/.792)
            edge=(1.649-.062*back+.047*front+.0021*np.sin(theta*5.+i*.71)*front)
            edge-=.022*np.exp(-((a-.194)/.144)**2)
            edge+=.0013*np.sin(theta*37.77)+.0023*np.cos(theta*18.15+i)
            if i==0:edge-=.004*front*(1.+.58*np.sin(theta*5.2))
            if i==5:edge+=.014*front*(1.-.29*np.cos(theta*6.2))
            if i==2:edge+=.025*front
            if i==3:edge-=front*(.013+.011*np.sin(theta*3.1))
            if not short:edge-=.007*back
            if i==4:edge+=.013*front
            if i in (5,7):edge-=.015*(1.-front)
            if i==7:edge-=.002*front+.017*front*np.cos(theta*5.36)
            if i in (5,7):
                edge-=back*(.099 if i==5 else .135)*(.91+.066*np.sin(theta*7.+i)+.051*np.sin(theta*21.))
            # Follow the part towards the crown. Never allow the nape of
            # long hair to curl inward into the neck.
            root=theta
            t=np.clip(frac,0.,1.)
            theta=theta+side_part*(.327*np.sin(t*math.pi)+.157*t)*g.smooth((a+.6)/1.6)
            y=edge+(1.759-edge)*(1.-(1.-frac)**1.39)
            w,d,c=np.moveaxis(self.profile(np.clip(y,1.593,1.759)),-1,0)
            end=g.smooth((t-.856)/.144)
            layers=(.132*np.sin(21.*root+t*7.)+.083*np.sin(root*41.-t*3.))
            side=thick*(1.+layers)
            height=(.0035+side*.651)*(1.-end)
            volume=g.smooth(np.clip((t+.015)/.189,0.,1.))
            if i in (1,6):
                height*=1.-.86*g.smooth((y-1.654)/.02)
            hair=height*(.18+.82*volume)+.002
            if self.winter:hair=np.minimum(hair,.004)
            cranium=np.cos(theta)
            exponent=2.+.42*np.exp(-((y-1.622)/.072)**2)
            curve=np.maximum(0.,1.-abs(np.sin(theta))**exponent)**(1./exponent)
            x=(w+hair)*np.sin(theta)+t**3*side_part*thick
            z=c+hair*cranium+d*np.where(cranium>0.,curve,cranium)
            if i in (5,7):
                nape=g.smooth((1.684-y)/.124)
                x+=(.011+layers*.011)*nape*np.sin(theta)
                z+=(.016+layers*.017)*nape*np.cos(theta)
            y=y+thick*(.22 if self.winter else .43 if i==1 else 1.)*(1.+layers*.32)*g.smooth((t-.237)/.62)
            return coords(x+np.sin(theta)*extra,y+extra*t,z+np.cos(theta)*extra)
        cols=104 if self.hi else 20
        a,b=uvgrid(cols,18 if self.hi else 7)
        q=point(a*math.tau,b)
        tint=np.ones_like(q[...,:1])*dye(HAIR)
        tint[...,:3]*=(.78+.046*np.sin(27*math.tau*a+b*2.7)+.043*np.cos(9*math.tau*a-b*2.18)+.14*b)[...,None]
        # Close the rim against the skull and taper the tips of long hair.
        inner=q[0]*[.914,1.,.876]-[0,.0013,.0]
        self.patch(np.stack([inner,q[0]]),dye(HAIR,.697),-Y)
        self.patch(q,tint,q-vec(0,1.67,0.),seam=True)
        if self.hi:
            strands=72 if short else 114
            for k in range(strands):
                t=np.linspace(self.rng.uniform(-.041,.039),self.rng.uniform(.39,.904),14)
                a=k*math.tau/strands+self.rng.uniform(-.029,.029)+.113*t*t*side_part
                a+=.031*np.sin(t*6.+a*2.)*t
                path=point(a,t,.00017)
                radius=.00007+(.00093+(0. if short else .0007))*np.sin(np.linspace(0.,math.pi,len(t)))**1.1
                self.tube(path,radius,dye(HAIR,self.rng.uniform(.69,1.)),3)
            if i in (0,3,5,7) and not self.winter:
                # Small wisps sweep over the forehead.
                for k in range(29):
                    theta=(k-14)*.046+self.rng.uniform(-.049,.045)
                    t=np.linspace(-.036,.49,9)
                    path=point(theta+.073*np.sin(t*6.)*side_part,t,.0011)
                    self.tube(path,[.000064,.00037,.00088,.00143,.00115,.0012,.00115,.00048,.000073],
                              dye(HAIR,self.rng.uniform(.74,.988)),3)
        if i in (1,6) and not self.winter:
            # Curved        if i in (1,6):
            # Curved cotton visor with a shallow crown and piping.
            if i==1:
                self.form([(1.668,.086,.102,0,.009,.912),(1.682,.089,.106,0,.009),
                           (1.724,.083,.099,0,.009),(1.752,.066,.08,0,.009),
                           (1.766,.022,.028,0,.006),(1.769,.004,.008,0,.006)],SECOND,20)
                self.ellipsoid(vec(0,1.771,.005),(.009,.005,.009),dye(SECOND))
            else:
                self.form([(1.663,.083,.101,0,.009),(1.687,.084,.104,0,.009)],SECOND,18,caps=False)
            a,b=uvgrid(19,5)
            x=.081*(a*2.-1.)
            z=.049+.025*(1.-(x/.081)**2)+b*.084
            y=1.681-.013*(x/.081)**2-.009*b
            p=coords(x*(1.-.12*b*b),y,z-.039*b*(x/.081)**4)
            self.patch(p,dye(SECOND),Y)
            self.patch(p-Y*.003,dye(LINING),-Y)
            self.tube(p[-1],.00266,dye(SECOND),4)
        if i==4 and not self.winter:
            self.ellipsoid([.002,1.659,-.084],[.046,.044,.061],dye(HAIR),16,10)
            self.band(vec(0,1.631,-.128),.022,.027,.0042,dye(TOP),13)
            self.form([(1.421,.006,.008,.033,-.126,.648),(1.476,.026,.016,.017,-.136),
                       (1.548,.029,.022,.0,-.141),(1.614,.025,.023,.0,-.132),
                       (1.646,.022,.026,.0,-.118)],HAIR,16 if self.hi else 8,fold=.124)
        if i==6 and not self.winter:
            self.ellipsoid([0.,1.721,-.085],[.052,.049,.048],dye(HAIR),16,10)
        if i in (5,7) and not self.winter:
            for s in [-1,1]:
                path=np.array([[s*.048,1.732,.041],[s*.066,1.702,.045],[s*.077,1.669,.038],
                               [s*.079,1.623,.027],[s*.081,1.599,.026],[s*.079,1.566,.018],
                               [s*.070,1.532,-.003],[s*.067,1.523,-.01]])
                count=14 if self.hi else 3
                for j in range(count):
                    k=j/(count-1)
                    pts=path+vec(s*self.rng.uniform(-.004,.003),-.007,-.102)*k
                    pts[:,1]+=.033*k*k-.017*self.rng.random()
                    pts[-2:,0]-=(.004+(.008 if i==7 else 0.))*s
                    pts[:,2]+=.004*np.sin(np.arange(8)*1.6+k*19.)
                    self.tube(pts,np.array([.006,.012,.013,.012,.012,.011,.007,.0008])*
                              (.741 if self.hi else 1.64),dye(HAIR,self.rng.uniform(.668,1.)),7 if self.hi else 5)

    def torso(self):
        i=self.i
        f=self.body_scale
        male=not self.female
        sleeved=i in (2,3,5,7)
        trim=.984 if male else .909
        self.bone([(0.963,g.PELVIS),(1.028,g.PELVIS),(1.154,g.LOWER),(1.282,g.LOWER),(1.413,g.CHEST)])
        w=.179*f
        rows=[(.889,.171,.124,0,-.013,.746),(.929,.179,.119,0,-.012),
              (.99,.179,.118,0,-.008),(1.041,.168,.111,0,.0),
              (1.097,.16,.111,0,.001),(1.136,.16,.112,0,.0),
              (1.226,.17,.112,0,-.004),(1.321,.187,.117,0,-.007),
              (1.366,.197,.109,0,-.013),(1.422,.206,.091,0,-.014),
              (1.454,.171,.084,0,-.016),(1.478,.086,.077,0,-.013),
              (1.489,.054,.051,0,-.003,.763)]
        if not male:
            rows=[(.9,.174,.12,0,-.011),(.963,.175,.119,0,-.009),
                  (1.029,.157,.109,0,-.01),(1.106,.138,.101,0,-.001),
                  (1.154,.131,.096,0,0.),(1.256,.15,.105,0,.001),
                  (1.309,.162,.126,0,.007),(1.358,.171,.118,0,.0),
                  (1.411,.189,.09,0,-.009),(1.445,.171,.085,0,-.016),
                  (1.477,.093,.076,0,-.014),(1.488,.056,.052,0,-.004,.787)]
        if i==0:rows=rows[2:]
        if i in (1,2,3,4,5):
            # Leave room for both moving hip joints under the shirt hem.
            rows=[(max(.954,y),w+.017,d+.015,*r) if y<1.014 else (y,w,d,*r) for y,w,d,*r in rows if y>=.929]
        elif i==7:rows=[n for n in rows if n[0]>=1.064]
        if i==6:
            rows=[(y,w*.997,d*.984,*r)for y,w,d,*r in rows[2:]]
        rows=[(y,w*f,d*f,*r)for y,w,d,*r in rows]
        self.form(rows,TOP,n=32 if self.hi else 11,power=.913,fold=.043 if i!=6 else .013)
        def line(off):
            return np.array([[off*row[1],row[0],row[4]+row[2]*np.sqrt(1.-off**2)+.0045]for row in rows])
        if i in (0,2,3,5):
            if self.hi:
                placket=line(0.)
                self.tube(placket,.007,dye(LINING if i==3 else TOP,.75),6)
                if i in (0,2,5):
                    for y in np.arange(1.015,1.44,.073):
                        z=np.interp(y,placket[:,1],placket[:,2])
                        self.ellipsoid([.002,y,z+.008],[.0058,.0058,.0032],dye(WHITE,.856),8,4)
                else:self.box(placket[-3]+Z*.015,(.012,.03,.008),dye(METAL))
            if i in [2,3,5]:
                # Front edges, contrasting shirt and lapels of a soft jacket.
                hi=1.478
                r=rows[-7:] if i!=3 else rows[-4:]
                p=np.array([[.045*(1.-max(0.,(y-hi)*5.)),y,d+z+.009]for y,_,d,_,z,*_ in r])
                if i==2 or i==5:
                    p[:,0]*=np.linspace(.025,1.33,len(p))
                    self.patch(np.stack([p*[-1,1,1],p],axis=1),dye(SECOND),Z)
                    for s in (-1,1):
                        edge=p*[s,1,1]+[0,.001,.004]
                        strip=edge+coords(s*np.linspace(.0,.034,len(p)),.0,-.002)
                        self.patch(np.stack([strip,edge],axis=1),dye(TOP,.89),Z)
                else:self.band(vec(0,1.486,-.004),.069,.074,.025,dye(SECOND),16)
            if i==0:
                for s in (-1,1):
                    a=vec(.018*s,1.452,.092)
                    b=vec(.068*s,1.482,.059)
                    c=vec(.094*s,1.432,.064)
                    d=vec(.049*s,1.4,.109)
                    self.quad(a,b,c,d,dye(TOP,.896),Z)
                if self.hi:
                    a=line(-.732)[6:]
                    a=a[a[:,1]<1.45]
                    x=np.linspace(-.123,-.048,8)
                    z=.125*np.sqrt(1.-(x/.209)**2)-.003
                    p=coords(x,1.353,z)
                    self.tube(p,.0035,dye(TOP,.813),5)
                    self.tube(np.vstack([p[0],p[0]-Y*.059,p[3]-Y*.074,p[-1]-Y*.059,p[-1]]),.002,dye(TOP,.838),5)
        if i in [1,4,6,7]:
            self.band(vec(0,1.471,-.012),.089,.091,.0072,dye(SECOND),19)
            if i==4:
                self.band(vec(0,1.488,-.013),.086,.092,.019,dye(SECOND),19)
                self.tube([[.0,1.476,.077],[.042,1.408,.098],[.061,1.306,.137]], [.017,.019,.012],dye(SECOND),7)
        if i==7:
            # Pleated skirt. At the hem the fabric follows the nearest thigh.
            v,u=uvgrid(32 if self.hi else 14,10 if self.hi else 6)
            a=v*math.tau
            level=.592+.549*u+.011*np.sin(a*4.)*(1-u)
            ripple=1.+(.039+.013*(1.-u))*np.sin(12*a-.72*u)
            x=(.233-.111*u**2.5)*np.sin(a)*ripple
            z=(.235-.134*u**1.49)*np.cos(a)*ripple
            h=coords(x,level,z)
            co=np.ones_like(h[...,:1])*dye(TOP,.981)
            co[:1]=dye(SECOND)
            self.bone(g.PELVIS)
            joint=np.where(x>0.,8.,14.)
            self.patch(h,co,coords(np.sin(a),0,np.cos(a)),seam=True,
                       axis=coords(g.PELVIS,joint+.386*(1.-g.smooth(u/.86))))
            self.band(vec(0,1.101,0),.143,.118,.016,dye(BAG),21)
            self.box([0,1.104,.126],(.04,.023,.009),dye(METAL))
        if i==3:
            self.ellipsoid(vec(.0,1.412,-.089),(.156,.089,.073),dye(TOP,.963),18,9)

    def arm(self,s):
        up,fore,hand,*_=g.joints(s)
        a,e,w,*_=g.rest(s)
        i=self.i
        self.bone([(.849,hand),(.9,fore),(1.054,fore),(1.198,up),(1.357,up),(1.451,g.CHEST)])
        long=self.cool or i in (2,3,5,6)
        f=self.body_scale*(.958 if self.female else 1.)
        width=.064*f*(1.12 if long and i!=6 else .996)
        if self.cool:width*=1.24 if self.winter else 1.116
        centre=lambda y:np.interp(y,[w[1],e[1],a[1]],[w[0],e[0],a[0]])
        pz=lambda y:np.interp(y,[w[1],e[1],a[1]],[w[2],e[2],a[2]])
        def arm(rows,slot,fold=.0):
            self.form([(y,width*dx,width*dz,centre(y),pz(y),l)for y,dx,dz,l in rows],
                      slot,n=14 if self.hi else 7,fold=fold)
        if self.winter and i not in (2,5):
            rows=[]
            for k in range(31):
                y=.898+.516*k/30.
                r=.647+.34*(1.-(1.-k/30.)**1.67)
                q=abs(math.sin(k*math.pi/5.))**.56
                rows.append((y,r*(.928+.152*q),r*(1.015+.164*q),.756+.244*q))
            rows.extend([(1.44,.817,.939,.936),(1.463,.594,.679,1.),(1.481,.115,.14,.924)])
            arm(rows if self.hi else rows[::3],TOP,.038)
            arm([(.856,.608,.694,.812),(.906,.698,.779,1.)],SECOND if i in (1,3,6) else TOP)
        elif not long:
            arm([(.848,.437,.582,.866),(.924,.486,.591,1.),(.997,.664,.736,1.),
                 (1.069,.711,.825,.94),(1.126,.651,.781,.881),
                 (1.185,.753,.876,.941),(1.241,.841,.946,1.),(1.343,.884,.953,.857)],SKIN)
            edge=1.241 if i!=7 else 1.174
            arm([(edge,1.,1.124,.895),(edge+.009,1.055,1.137,.979),
                 (1.319,1.033,1.144,1.),(1.39,1.011,1.106,1.),
                 (1.429,.884,.993,1.),(1.456,.58,.719,1.),(1.469,.217,.279,1.)],TOP,.044)
            if self.hi:
                self.band(vec(centre(edge),edge+.009,pz(edge)),width*1.019,width*1.142,.0034,dye(SECOND if i in (1,7) else TOP,.884),14)
        else:
            arm([(.874,.514,.603,.918),(.912,.566,.735,.81),
                 (.947,.683,.783,1.),(1.034,.779,.894,.917),(1.096,.821,.932,1.),
                 (1.131,.791,.88,.871),(1.172,.854,.983,1.),(1.204,.844,.929,.856),
                 (1.312,.94,1.088,1.),(1.397,.952,1.071,1.),(1.432,.847,.971,1.),
                 (1.454,.638,.723,.95),(1.469,.26,.381,.937)],TOP,.056)
            arm([(.862,.622,.731,.917),(.914,.646,.775,1.)],SECOND if i in (3,6) else TOP)
            if i==6:self.tube([vec(centre(y)+.051*s,y,pz(y))for y in (.924,1.143,1.327,1.423)],.006,dye(SECOND),6)
        self.bone(hand)
        # A relaxed palm with the fingers naturally curled toward the body.
        px=s*.236
        glove=LINING if self.winter else SKIN
        if self.winter:self.band(vec(px,.849,.012),.029,.041,.0093,dye(glove),12)
        self.form([(.744,.018,.036,px,.011,.833),(.779,.023,.044,px,.015,.984),
                   (.815,.024,.044,px,.018),( .844,.023,.037,px,.013),
                   (.892,.028,.034,px,.009)],glove,10 if self.hi else 6)
        if self.hi:
            for j in range(4):
                z=.041-j*.0195
                y=.692+[.011,.0,.004,.021][j]
                self.tube([[px,.763,z],[px-.001*s,.734,z-.002],[px-.013*s,y+.009,z-.004],
                           [px-.022*s,y,z-.009]],[.0106,.0099,.0086,.0032],dye(glove,.967-j*.027),7)
            self.tube([[px,.825,.037],[px-.009*s,.793,.062],[px-.021*s,.766,.056],
                       [px-.021*s,.757,.051]],[.014,.011,.009,.003],dye(glove,.981),8)
            if i in (0,3,4,6) and s==1 and not self.cool:
                self.band(vec(px,.9,.011),.037,.044,.0084,dye(BAG),13)
                self.disk(vec(px+.04,.9,.011),X,.021,dye(METAL),15)
                self.disk(vec(px+.041,.9,.011),X,.018,dye(GLOSS),14)
        else:self.ellipsoid([px,.749,.01],[.018,.046,.039],dye(glove,.91),7,4)

    def leg(self,s):
        *_,thigh,calf,shoe=g.joints(s)
        self.bone([(.13,calf),(.46,calf),(.596,thigh),(.875,thigh),(.997,g.PELVIS)])
        i=self.i
        jeans=self.cool or i not in (1,7)
        f=self.body_scale
        if not jeans:
            f*=1. if self.female else 1.036
            skin=[(.063,.034,.045,-.002),(.147,.033,.039,0),(.212,.04,.05,-.008),
                  (.338,.057,.067,-.02),(.406,.054,.062,-.017),(.493,.047,.052,.009),
                  (.542,.053,.063,.017),(.598,.059,.074,.016),(.701,.068,.084,.013),
                  (.796,.073,.097,.012),(.903,.076,.1,.0)]
            self.form([(y,w*f,d*f,s*.097,z)for y,w,d,z in skin],SKIN,14 if self.hi else 8)
            self.form([(.078,.039,.044,s*.097,.0),(.166,.038,.045,s*.097,-.003),
                       (.172,.04,.045,s*.097,-.002)],SOCK,12)
        if i!=7 or self.cool:
            fit=.861 if i==6 else .954 if self.female else 1.
            rows=[(.086,.048,.077,-.004,.682),(.112,.059,.079,-.004,.96),
                  (.142,.066,.081,-.003,.846),(.172,.059,.069,-.002,1.),
                  (.221,.061,.071,-.011,.947),(.352,.066,.078,-.012,1.),
                  (.459,.063,.071,-.005,1.),(.485,.067,.078,.007,.873),
                  (.52,.065,.074,.016,1.),(.571,.069,.083,.01,.94),
                  (.623,.073,.081,.017,1.),(.69,.078,.092,.01,1.),
                  (.793,.087,.102,.008,.913),(.865,.093,.113,.002,.876),
                  (.927,.096,.117,-.004,.948),(.993,.085,.114,-.006,.867)]
            if i==1 and not self.cool:
                rows=[(.593,.088,.096,.008,.861),(.608,.091,.097,.01,.983),
                      (.719,.083,.105,.0,.966)]+rows[-4:]
            if not self.hi:rows=rows[:1]+rows[2:-2:2]+rows[-2:]
            if self.cool:
                # The trousers are held in by the coat. Keep a little fabric
                # above the hem for a long stride, then taper to the hips.
                under=min(self.hem,.905)
                covered=[]
                for y,dx,dz,z,ao in rows:
                    narrow=g.smooth((y-under+.064)/.146)
                    shape=(1.-narrow*.42)
                    if self.winter:shape*=.62+.38*g.smooth((y-.152)/.076)
                    covered.append((y,dx*shape,dz*shape,z,ao*(1.-narrow*.13)))
                rows=covered
            def center(y):return (.097-.018*g.smooth((y-.732)/.241))*s
            self.form([(y,dx*fit,dz*fit,center(y),z,shade) for y,dx,dz,z,shade in rows],
                      LEGS,n=16 if self.hi else 8,power=.91,fold=.036)
            if self.hi:
                seam=[vec(center(y)+s*dx*fit,y,z-.013)for y,dx,dz,z,_ in rows]
                self.tube(seam,.0027 if i!=6 else .0062,dye(LEGS if i!=6 else SECOND,.86),5)
                for j in [0]:
                    y,w,d,z,_=rows[j]
                    self.band(vec(center(y),y+.008,z),w*fit,d*fit,.0036,dye(LEGS,.834),17)
        if s==1:
            self.bone([(.856,g.PELVIS),(1.044,g.PELVIS),(1.098,g.LOWER)])
            k=.893 if self.cool else 1.
            self.form([(.841,.101*k,.078*k,0,-.013,.823),(.909,.169*f*k,.124*k,0,-.015),
                       (.989,.164*f*k,.116*k,0,-.009),(1.047,.149*f*k,.103*k)],
                      LEGS if i!=7 or self.cool else TOP,20 if self.hi else 9,.88)
            if i==0 and not self.cool:
                self.band(vec(0,1.004,-.007),.168,.119,.0156,dye(BAG),22)
                self.box([0,1.005,.12],(.069,.034,.006),dye(METAL))

    def foot(self,s):
        shoe=10 if s==1 else 16
        self.bone(shoe)
        ankle=vec(s*.097,0.,0.)
        cap=.95 if self.female else 1.
        t=np.linspace(0,math.tau,24 if self.hi else 12)
        # A low rubber sole ends in two subtle rockers, at heel and toe.
        z=.055+.129*np.sign(np.cos(t))*np.abs(np.cos(t))**.744
        width=.049+.0065*np.sin((z+.004)*12.4)
        x=width*np.sign(np.sin(t))*np.abs(np.sin(t))**.741
        rise=.012*g.smooth((z-.137)/.047)+.005*g.smooth((-z-.047)/.026)
        outline=coords(x,0.,z)
        def points(scale,height):return ankle+outline*(cap*scale)+coords(0,rise+height,0)
        shoe_colour=LACES if self.i!=2 and not self.winter else LINING
        if self.winter:
            calf=g.joints(s)[4]
            self.bone([(.082,shoe),(.158,calf),(.226,calf)])
            self.form([(.068,.056,.075,s*.097,.01,.77),(.118,.062,.083,s*.097,.001),
                       (.167,.063,.078,s*.097,-.006,.912),(.204,.067,.079,s*.097,-.008)],
                      SHOES,n=16 if self.hi else 9,fold=.052)
            self.band(vec(s*.097,.201,-.009),.067,.079,.0087,dye(BAG),16)
            self.bone(shoe)
        self.patch(np.stack([points(.957,.001),points(1.,.006),points(1.,.024),points(.981,.03)]),dye(shoe_colour),coords(x,0,z-.055),True)
        self.patch(np.stack([points(.957,.001),np.broadcast_to(ankle+.049*Z,outline.shape)]),dye(LINING),-Y)
        p0=points(.981,.025)
        p1=points(.997,.039)
        p2=points(.959,.057)+coords(0.,.045*(1.-g.smooth((z-.032)/.113)),0.)
        p3=points(.862,.06)+coords(0.,.063*(1.-g.smooth((z-.052)/.099)),0.)
        p4=ankle+coords(.036*np.sin(t),.133+.008*np.cos(t),.043*np.cos(t))
        self.patch(np.stack([p0,p1,p2,p3,p4]),dye(SHOES),coords(x,.007,z-.056),True)
        self.patch(np.stack([p4,np.broadcast_to(ankle+.107*Y,p4.shape)]),dye(LINING),Y)
        if self.hi:
            for j in range(4):
                z0=.051+j*.0152
                y=.132-.011*j
                self.tube([ankle+vec(-.027,y-.006,z0),ankle+vec(0,y+.004,z0-.006),ankle+vec(.027,y-.006,z0-.011)],.0025,dye(LACES),4)
            self.tube([ankle+vec(s*.045,.073,-.026),ankle+vec(s*.05,.058,.021),
                       ankle+vec(s*.052,.063,.087)],.0042,dye(LACES),5)

    def trim(self):
        i=self.i
        self.bone([(.982,g.PELVIS),(1.124,g.LOWER),(1.26,g.LOWER),(1.416,g.CHEST)])
        if i in (0,4,7):
            # Cross-body satchel, offset forward to clear the swinging hand.
            for s in (-1,1):
                pts=[vec(.138,1.465,-.004),vec(.132,1.418,.077*s),
                     vec(.095,1.337,.122*s),vec(.016,1.245,.138*s),
                     vec(-.093,1.119,.118*s),vec(-.143,1.066,.093*s)]
                self.tube(pts,.012 if i!=7 else .006,dye(BAG,.85),7)
            f=rotation(Y,-.374)@rotation(Z,.137)
            p=vec(-.115,1.005,.117)
            self.ellipsoid(p,[.103,.092,.046],dye(BAG),16,10,f)
            self.box(p,[.177,.131,.06],dye(BAG),f)
            self.box(p+f@vec(0,.027,.035),[.176,.068,.014],dye(BAG,.792),f)
            self.box(p+f@vec(0,-.014,.045),[.024,.029,.009],dye(METAL),f)
        if i in (1,3,6):
            w=.14 if i!=6 else .117
            self.form([(1.031,w*.67,.073,0,-.152,.716),(1.081,w,.086,0,-.163),
                       (1.267,w,.096,0,-.162),(1.381,w*.9,.078,0,-.143),
                       (1.417,w*.632,.055,0,-.133)],BAG,n=16 if self.hi else 9,power=.661)
            for s in [-1,1]:
                path=[vec(.104*s,1.348,-.183),vec(.134*s,1.462,-.064),
                      vec(.137*s,1.471,.012),vec(.128*s,1.412,.081),
                      vec(.124*s,1.271,.092),vec(.155*s,1.179,.053),
                      vec(.168*s,1.111,-.024),vec(.12*s,1.063,-.172)]
                if self.cool:
                    path=[p*vec(1.06,1.,1.33)+Y*.022 for p in path]
                self.tube(path,.016,dye(BAG,.773),7)
            self.ellipsoid([.0,1.14,-.257],[w*.847,.093,.047],dye(BAG,.874),11,7)
            self.tube([vec(-.094,1.175,-.277),vec(.0,1.175,-.304),vec(.097,1.175,-.277)],.0047,dye(LINING),5)
        if i in [3,6] and self.hi and not self.cool:
            for j in range(2):
                self.tube([[-.108,1.284+j*.013,.104],[.0,1.282+j*.013,.131],[.109,1.284+j*.013,.103]],.0048,dye(SECOND),5)

def main():
    palette=palettes()
    tmp=OUT/'pedestrians.tmp'
    with tmp.open('wb') as f:
        f.write(b'PED2')
        g.bake(f)
        f.write(struct.pack('<III',palette.shape[1],palette.shape[0],8))
        f.write(palette.tobytes())
        for season in range(3):
            totals=np.zeros(2,dtype=int)
            for i in range(8):
                for high in (True,False):
                    obj=Citizen(i,high,season)
                    totals+=obj.save(f)
            print('Set',season,'vertices and triangles',totals)
        for high in (True,False):umbrella(high).save(f)
    tmp.replace(OUT/'pedestrians.bin')
    print('Pedestrians',(OUT/'pedestrians.bin').stat().st_size)

if __name__=="__main__":main()
