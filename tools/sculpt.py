"""Bake the static bronze and gilt sculpture meshes for the central boulevard.

The model is expressed in metres at life scale. Signed distances give soft joins
between the shaped profiles, with a much finer local surface around the face.
Requires numpy, scipy and scikit-image. No scans or photographs in the meshes.
"""
from pathlib import Path
import math
import struct
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.ndimage import map_coordinates, gaussian_filter
from skimage.measure import marching_cubes

TARGET = Path(__file__).resolve().parents[1] / 'data'
D = np.float32
I = np.eye(3, dtype=D)


def rot(x=0,y=0,z=0):
    return Rotation.from_euler('xyz',[x,y,z],degrees=True).as_matrix().astype(D)


class Model:
    def __init__(self, lo, hi, step=.005):
        self.base = np.asarray(lo, dtype=D)
        self.step = step
        self.v = np.full(np.ceil((np.asarray(hi)-lo)/step).astype(int),.25,dtype=D)
        self.off = np.zeros(3,dtype=D)
        self.axes = I
        self.parts=[]

    def frame(self, off=(0,0,0), basis=I):
        self.off=np.array(off,dtype=D)
        self.axes=basis

    def xy(self, pos):
        return self.off+self.axes@np.array(pos,dtype=D)

    def cut(self, lo, hi, extra):
        margin=extra+3*self.step
        g=np.floor((np.array(lo)-margin-self.base)/self.step).astype(int).clip(0,self.v.shape)
        h=np.ceil((np.array(hi)+margin-self.base)/self.step).astype(int).clip(0,self.v.shape)
        if np.any(h<=g):raise ValueError((lo,hi))
        box=tuple(slice(x,y) for x,y in zip(g,h))
        u=np.ogrid[box]
        return self.v[box],tuple(self.base[j]+a.astype(D)*self.step for j,a in enumerate(u))

    @staticmethod
    def merge(v,d,k):
        if k<0:
            s=np.maximum(-k-np.abs(v+d),0)
            v[:]=np.maximum(v,-d)-s*s/(4*k)
        elif k==0:v[:]=np.minimum(v,d)
        else:
            s=np.maximum(k-np.abs(v-d),0)
            v[:]=np.minimum(v,d)-s*s/(4*k)

    def egg(self, pos, size, angles=(0,0,0), k=.012, power=2):
        c=self.xy(pos)
        a=self.axes@rot(*angles)
        r=np.abs(a)@np.array(size)
        v,coords=self.cut(c-r,c+r,abs(k))
        x,y,z=[q-t for q,t in zip(coords,c)]
        a=a/np.array(size,dtype=D)
        d=0
        for axis in a.T:
            u=x*axis[0]+y*axis[1]+z*axis[2]
            d=d+(u*u if power==2 else np.abs(u)**power)
        self.merge(v,(d**(1/power)-1)*min(size),k)

    def path(self, points, k=.012):
        # Capsule chain with individual radii, for tendons, folds, and hems.
        pts=[(self.xy(p[:3]),p[3]) for p in points]
        for (c,r),(b,s) in zip(pts,pts[1:]):
            v,coords=self.cut(np.minimum(c-r,b-s),np.maximum(c+r,b+s),abs(k))
            x,y,z=[q-t for q,t in zip(coords,c)]
            a=b-c
            t=((x*a[0]+y*a[1]+z*a[2])/np.dot(a,a)).clip(0,1)
            dist=np.sqrt((x-t*a[0])**2+(y-t*a[1])**2+(z-t*a[2])**2)
            self.merge(v,dist-(r+(s-r)*t),k)
            k*=.88

    def cutout(self, pos, size, angles=(0,0,0), k=-.004):
        self.egg(pos,size,angles,k)

    def surface(self,reduce=.008, sigma=.67):
        if sigma>0: gaussian_filter(self.v,sigma,output=self.v)
        p,triangles,_,_=marching_cubes(self.v,0,allow_degenerate=False)
        normals=np.column_stack([map_coordinates(np.gradient(self.v,axis=j),p.T,order=1) for j in range(3)])
        p*=self.step
        p+=self.base
        if reduce:
            # Merge only neighbours within a few millimetres. Keep source-field normals.
            cells=np.floor((p-self.base)/reduce).astype('int64')
            _,inv=np.unique((cells[:,0]*8192+cells[:,1])*8192+cells[:,2],return_inverse=True)
            count=np.bincount(inv)
            def mean(a):return np.array([np.bincount(inv,weights=b)/count for b in a.T]).T
            p=mean(p); normals=mean(normals)
            ix=inv[triangles]
            triangles=ix[(ix[:,0]!=ix[:,1])&(ix[:,1]!=ix[:,2])&(ix[:,2]!=ix[:,0])]
        normals/=np.maximum(np.linalg.norm(normals,axis=1)[:,None],1.e-9)
        self.parts.append((p,normals,triangles))
        self.v=None

    def save(self,name):
        vertices=[]; normals=[]; indices=[]; offset=0
        for p,n,i in self.parts:
            t=p[i]
            flip=np.sum(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])*n[i].sum(axis=1),axis=1)>0
            i[flip]=i[flip,::-1]
            vertices.append(p)
            normals.append(n)
            indices.append(i+offset)
            offset+=len(p)
        with (TARGET/(name+'.meshbin')).open('wb') as f:
            xy=np.vstack(vertices)
            tr=np.vstack(indices)
            print(name,len(xy),'vertices,',len(tr),'faces',xy.min(0).round(3),xy.max(0).round(3))
            f.write(struct.pack('<II',len(xy),tr.size))
            for a,dtype in [(xy,'<f4'),(np.vstack(normals),'<f4'),(tr,'<i4')]:
                f.write(np.asarray(a,dtype=dtype).tobytes())


def face(parent,pos,angles,who):
    woman=who=='ballet'
    young=who in ('tukay','gorky','soldier','uniform','bust','worker','fomin','seated','vahit','engineer')
    m=Model([-.14,-.166,-.168],[.14,.20,.153],.0023)
    # Portrait modelling, local vertical through the ear. Eyelids, cheekbones,
    # nose bridges and profile are preserved at a higher tessellation.
    m.egg((0,.027,-.01),(.078 if woman else .086,.099,.094),(7,0,0))
    m.egg((0,-.026,.018),(.067 if woman else .074,.082,.067),(15,0,0),.018)
    m.egg((0,-.085,.047),(.036,.024,.029),(8,0,0),.018)
    m.egg((0,-.012,.079),(.012,.036,.014),(-22,0,0),.007)
    m.egg((0,-.039,.094),(.012,.011,.012),(0,0,0),.003)
    for s in [-1,1]:
        m.egg((s*.011,-.042,.085),(.008,.007,.011),k=.003)
        m.egg((s*.037,-.024,.057),(.024,.022,.021),k=.018)
        m.egg((s*.039,.013,.067),(.032,.012 if woman else .015,.015),(0,14*s,-s*6),.007)
        m.cutout((s*.032,-.001,.078),(.023,.011,.015),(0,18*s,0))
        m.egg((s*.033,-.003,.068),(.015,.006,.008),(3,16*s,0),.002)
        m.path([(s*.018,-.003,.076,.0028),(s*.032,-.001,.076,.0025),(s*.047,-.002,.069,.0024)],.002)
        m.egg((s*.074,-.012,-.003),(.012,.026,.014),(13,0,8*s),.004)
        m.cutout((s*.083,-.008,-.002),(.007,.017,.007),(12,0,0))
        m.egg((s*.009,-.062,.081),(.014,.004,.006),(0,s*13,-s*8),.003)
        m.egg((s*.009,-.070,.079),(.012,.004,.006),(0,s*13,s*9),.003)
    if woman or young:
        # Combed hair, part, and the high ballet bun.
        m.egg((0,.058,-.023),(.083 if woman else .093,.084,.093),(-10,0,0),.012)
        for i in range(-8,9):
            a=i*.131
            m.path([(.074*math.sin(a),.084-.022*abs(a),.064*math.cos(a),.006),
                    (.082*math.sin(a),.136-.041*a*a,.008,.008),
                    (.069*math.sin(a),.112-.033*a*a,-.072,.009)],.005)
        if woman:
            m.egg((0,.107,-.095),(.043,.043,.049),k=.006)
            m.egg((0,.102,-.087),(.048,.028,.034),(-28,0,0),.004)
        else:
            m.egg((0,.09,.028),(.092,.055,.061),(0,20,7),.009)
    else:
        m.egg((0,-.103,.052),(.031,.029,.028),(-11,0,0),.009)
        for s in [-1,1]:
            m.path([(0,-.055,.083,.009),(s*.019,-.059,.081,.009),(s*.035,-.069,.069,.005)],.004)
            m.egg((s*.076,.029,-.035),(.016,.039,.037),(17,0,0),.005)
    if who in ('uniform','soldier'):
        if who=='uniform':
            m.egg((0,.091,-.007),(.105,.058,.118),(2,0,-6),.007,2.4)
            m.egg((0,.076,.094),(.074,.012,.046),(8,0,-4),.004,2.3)
            m.egg((0,.116,.11),(.011,.013,.007),k=.004)
        else:
            m.egg((.009,.105,-.003),(.118,.054,.11),(11,-8,-16),.006,2.5)
            m.egg((-.033,.097,.097),(.013,.014,.006),(9,-14,0),.004)
    if who=='vahit':
        m.egg((0,.091,-.025),(.097,.066,.108),(-7,0,1),.01,2.7)
        m.egg((0,.064,-.021),(.1,.022,.111),(-7,0,1),.004,2.7)
    if who=='seated':
        m.egg((0,-.045,.016),(.064,.061,.055),(15,0,0),.021,2.5)
        for s in (-1,1):
            m.egg((s*.064,-.035,.035),(.021,.028,.03),(-18,10*s,8*s),.009)
    if who=='fomin':
        m.egg((.0,-.116,.046),(.044,.045,.04),(-17,0,3),.007)
        for s in [-1,1]:
            m.path([(0,-.056,.087,.011),(s*.021,-.06,.085,.011),(s*.039,-.069,.069,.009)],.006)
            m.egg((s*.052,-.066,.022),(.018,.04,.029),(19,-9*s,-28*s),.007)
            for i in range(3):
                m.path([(s*(i*.013),-.08,.078,.01),(s*(.007+i*.008),-.14,.063,.007)],.005)
    if who=='gorky':
        m.egg((.013,.105,-.023),(.084,.035,.086),(14,9,3),.007)
        for s in [-1,1]:
            for i in range(6):
                x=s*(.008+i*.011)
                m.path([(x,.097,.072-.004*i,.008),(x+s*.011,.131-.003*i,.034,.014),
                        (x+s*.018,.14-.004*i,-.028,.009),(x+s*.018,.091,-.091,.011)],.004)
            m.path([(0,-.055,.084,.008),(s*.021,-.059,.082,.009),(s*.036,-.074,.07,.006)],.003)
            m.egg((s*.062,.031,-.059),(.035,.075,.05),(4,7*s,5*s),.007)
            for i in range(3):
                m.path([(s*(.075-.009*i),.03,-.076,.013),
                        (s*(.064-.008*i),-.049,-.093,.018),(s*(.055-.008*i),-.077,-.076,.01)],.007)
    m.surface(.0091 if who in ('bust','worker','uniform') else (.0039 if woman else .0035))
    matrix=rot(*angles)
    for p,n,i in m.parts:parent.parts.append((p@matrix.T+pos,n@matrix.T,i))

def hand(m, wrist, palm, finger, spread, bend=0.0, s=1):
    w=np.array(wrist)
    a=np.array(palm)
    b=np.array(finger)
    d=np.array(spread)
    m.path([(*w,.029),(*a,.028)],.01)
    for i in range(-2,2):
        v=d*(i+.5)
        end=b+v*.93+(b-a)*[.026,.03,-.08,-.24][i+2]+np.array([0,bend*(i+.5),0])
        m.path([(*(a*.65+w*.35+v*.5),.016),(*(a+v),.011),
                (*((end+a+v)*.5),.009),(*end,.007)],.004)
    base=a-d*s*1.82
    m.path([(*w,.017),(*base,.014),(*(base+(b-a)*.4-d*s*.86),.01)],.007)


def pleats(m):
    # A thin, turned, pleated double shell. A skirt lying slightly lower in
    # front leaves space behind for the folded leg.
    theta,u=np.meshgrid(np.linspace(0,math.tau,200,endpoint=False),np.linspace(0,1,16))
    for layer in (-1,1):
        a=theta+.19*u
        folds=np.sin(18*a)+.46*np.sin(29*a+1.6)+.28*np.cos(38*a)
        radius=.096+u*(.324+layer*.012)+(.017*np.sin(7*a)+.009*folds)*u*u
        x=radius*np.sin(theta)
        z=radius*np.cos(theta)
        y=.497-.035*u+.116*u**3+.038*folds*u**1.48-.24*z+.013*layer
        p=np.stack([x,y,z],axis=-1)
        n=np.cross(np.gradient(p,axis=0),np.roll(p,1,axis=1)-np.roll(p,-1,axis=1))
        n*=np.sign(n[:,:,1].mean())
        n/=np.linalg.norm(n,axis=-1,keepdims=True)
        tri=[]
        for j in range(len(u)-1):
            for i in range(u.shape[1]):
                k=j*200+i
                l=j*200+(i+1)%200
                tri.extend([[k,l,k+200],[l,l+200,k+200],[k,l,k+200][::-1],[l,l+200,k+200][::-1]])
        # The bronze material is two-sided. Avoid overlapping front and rear faces.
        m.parts.append((p.reshape(-1,3),n.reshape(-1,3),np.asarray(tri).reshape(-1,4,3)[:,:2,:].reshape(-1,3)))


def ballet():
    m=Model([-.94,-.06,-.80],[.72,1.58,1.2],.006)
    # Right knee and the instep support the pose. The left foot is en pointe.
    m.path([(-.086,.424,-.018,.095),(-.112,.278,.043,.083),
            (-.089,.091,.101,.060),(-.089,.065,.105,.054)],.034)
    m.path([(-.087,.058,.094,.051),(-.083,.062,-.094,.068),
            (-.064,.043,-.283,.034),(-.053,.043,-.362,.031)],.019)
    m.egg((-.056,.032,-.449),(.049,.032,.136),(4,0,2),.016)
    m.path([(.073,.428,.016,.097),(.104,.344,.188,.087),
            (.154,.211,.372,.057),(.175,.18,.427,.054)],.039)
    m.path([(.175,.179,.419,.054),(.193,.125,.549,.063),
            (.214,.092,.691,.047),(.245,.062,.805,.034)],.02)
    m.path([(.24,.062,.791,.032),(.254,.071,.876,.041),
            (.271,.04,.969,.034),(.281,.033,1.008,.026)],.009)
    m.egg((.261,.047,.916),(.049,.035,.092),(14,7,0),.009)
    # Leotard and angled trunk. Two cut shoulders and a folded waist.
    m.egg((0,.445,0),(.161,.117,.127),(-8,0,-8),.031)
    m.egg((.047,.582,.062),(.113,.184,.079),(26,4,-21),.029)
    m.egg((.109,.738,.151),(.148,.173,.108),(27,-9,-18),.034)
    m.egg((.122,.841,.204),(.18,.084,.085),(25,-7,-24),.029)
    m.path([(.13,.825,.2,.073),(.151,.928,.264,.049),(.176,.987,.301,.056)],.026)
    m.egg((.042,.536,.062),(.14,.013,.105),(16,0,-11),.002)
    face(m,(.172,1.007,.331),(41,19,-18),'ballet')
    # One hand reaches towards the toes, the other arcs up and back.
    m.path([(.266,.781,.234,.065),(.346,.688,.296,.048),
            (.422,.57,.422,.037)],.021)
    m.path([(.422,.574,.418,.037),(.437,.501,.514,.041),
            (.414,.397,.61,.030),(.382,.319,.686,.026)],.012)
    hand(m,(.382,.319,.686),(.339,.257,.733),(.274,.215,.753),[.002,.007,.013],.003,-1)
    m.path([(-.015,.914,.168,.062),(-.122,1.001,.115,.045),
            (-.218,1.114,.061,.035)],.012)
    m.path([(-.216,1.11,.059,.038),(-.293,1.18,.014,.04),
            (-.401,1.26,-.038,.029),(-.458,1.289,-.071,.024)],.012)
    hand(m,(-.458,1.289,-.071),(-.534,1.298,-.091),(-.631,1.284,-.097),[0,.001,.017],-.004,-1)
    m.surface(.0085)
    pleats(m)
    m.save('swan')


def jacket(m):
    # Axes of the bust run through the breastbone, with the collar at 1.53.
    m.egg((0,1.364,-.006),(.225,.216,.122),(-6,0,0),.026,3)
    m.egg((0,1.504,-.018),(.25,.078,.115),(-2,0,0),.024)
    m.path([(0,1.5,0,.084),(0,1.658,.025,.071)],.025)
    for s in [-1,1]:
        m.path([(s*.085,1.546,.072,.036),(s*.039,1.512,.119,.022),
                (s*.042,1.474,.123,.012)],.004)
        m.path([(s*.146,1.556,.07,.017),(s*.097,1.58,.058,.02),
                (s*.022,1.464,.122,.01)],.006)
        m.egg((s*.092,1.406,.113),(.039,.149,.018),(-2,4*s,-s*23),.003,2.5)
        m.cutout((s*.101,1.479,.137),(.04,.008,.021),(-2,0,16*s))
    m.egg((0,1.509,.127),(.022,.022,.021),k=.003,power=2.7)
    m.egg((0,1.39,.121),(.027,.109,.008),(3,0,0),k=.004,power=3.0)


def lenin():
    m=Model([-1.,-.033,-.44],[.52,2.36,.667],.006)
    # Bronze coat flares and opens to either side of the buttoned waistcoat.
    m.egg((0,1.15,0),(.191,.237,.129),(0,0,0),.022,3)
    m.egg((0,1.312,0),(.21,.17,.126),k=.025)
    for s in [-1,1]:
        m.egg((s*.197,1.095,-.024),(.068,.334,.14),(-6,s*17,-s*7),.015,3)
        m.egg((s*.211,1.27,-.036),(.051,.242,.133),(0,0,0),.023)
        m.egg((s*.114,1.098,-.122),(.164,.35,.052),(-13,-s*9,-s*5),.016,3)
        m.path([(s*.123,1.363,.1,.015),(s*.131,1.14,.122,.016),
                (s*.151,.91,.126,.014),(s*.157,.793,.092,.008)],.003)
        for k in range(3):
            m.path([(s*(.169+k*.037),.991,.088,.012),
                    (s*(.19+k*.037),.777,.068,.011)],.006)
    jacket(m)
    face(m,(0,1.704,.046),(-6,-18,-3),'lenin')
    for s in [-1,1]:
        z= .147 if s<0 else -.114
        foot_x=s*.155
        # The trousers are slightly creased over the shoe and kneecap.
        m.path([(s*.09,.972,.038*s*-1,.106),(s*.115,.763,z*.6,.098),
                (s*.129,.536,z*.79+.023,.078),(s*.136,.467,z*.87+.022,.075)],.029)
        m.path([(s*.129,.526,z*.8+.02,.076),(s*.14,.38,z*.93,.081),
                (foot_x,.122,z,.072)],.017)
        m.path([(s*.135,.461,z*.88+.09,.009),(foot_x,.133,z+.066,.008)],.005)
        for i in [0,1,2]:
            m.egg((foot_x,.113+.031*i,z),(.078,.024,.079),
                  ((i-1)*11,0,(i-1)*8*s),.007)
        m.egg((foot_x,.051,z+.054),(.067,.056,.144),(5,11*s,0),.008,2.45)
        m.egg((foot_x,.014,z+.054),(.072,.014,.15),(0,11*s,0),.004,2.65)
    for j in range(5):m.egg((-.018,1.089+.053*j,.134),(.009,.009,.006),k=.001)
    # The right arm is a fixed part of the monument casting.
    # Photographs from the square: raised well above the head, almost
    # straight, about 55 degrees from the horizon, the palm open.
    m.path([(-.181,1.495,.005,.089),(-.296,1.622,.062,.074),
            (-.396,1.752,.122,.065)],.026)
    m.path([(-.39,1.745,.119,.066),(-.458,1.843,.162,.061),
            (-.549,1.985,.219,.051)],.019)
    m.egg((-.549,1.983,.219),(.056,.026,.057),(20,0,34),.004,3)
    m.path([(-.55,1.984,.22,.033),(-.584,2.037,.243,.03)],.006)
    hand(m,(-.58,2.031,.241),(-.638,2.107,.281),(-.722,2.187,.303),
         [.012,.014,.022],-.005,1)
    m.path([(.197,1.486,.006,.085),(.259,1.364,.002,.07),
            (.288,1.196,.028,.064),(.307,1.047,.048,.061),(.312,.937,.079,.053)],.017)
    m.egg((.313,.936,.081),(.059,.026,.061),k=.004,power=3)
    m.egg((.304,.867,.091),(.049,.074,.047),(-8,0,-12),.007)
    for j in range(3):
        m.cutout((.333,.851,.088+(j-1)*.017),(.03,.036,.004),(-3,0,-9))
    m.surface(.0091)
    m.save('monument')


def tukay():
    m=Model([-.42,.99,-.311],[.42,1.82,.33],.004)
    jacket(m)
    face(m,(0,1.7,.038),(-1,15,-5),'tukay')
    for s in [-1,1]:
        m.egg((s*.213,1.414,-.023),(.086,.155,.112),
              (-4,0,20*s),.021,3)
    m.egg((0,1.211,-.014),(.219,.2,.11),k=.019)
    m.v[:]=np.maximum(m.v,(1.195-m.base[1]-np.arange(m.v.shape[1])*m.step)[None,:,None])
    m.surface(.0072)
    for p,n,i in m.parts:p[:,1]-=1.195
    m.save('tukay')


def gorky():
    """Standing park sculpture. The staff and yellow step are separate."""
    m=Model([-.433,-.034,-.417],[.441,1.92,.449],.0047)
    # The long kosovorotka is slightly bunched above the leather belt.
    m.egg((0,1.308,-.013),(.18,.245,.124),(-4,-7,4),.024,2.4)
    m.egg((-.021,1.184,-.011),(.161,.143,.115),(-2,1,-2),.016,2.84)
    m.egg((-.003,1.146,-.004),(.171,.066,.123),(3,-3,-5),.008,2.8)
    m.egg((0,.963,-.018),(.208,.124,.144),(-9,0,1),.023,3.8)
    m.path([(0,1.488,-.017,.088),(-.019,1.671,.015,.062)],.021)
    m.egg((-.009,1.524,.007),(.094,.036,.092),(7,-9,4),.009,3.)
    m.egg((-.002,1.091,-.005),(.178,.033,.138),(-4,-4,4),.003,3.2)
    m.egg((.043,1.095,.132),(.041,.024,.009),(0,11,4),.003,4.)
    m.cutout((.043,1.095,.143),(.029,.016,.005),(0,11,4),-.002)
    m.path([(-.131,1.08,.104,.012),(-.169,.978,.115,.011),(-.135,.895,.123,.007)],.004)
    m.path([(.002,1.516,.093,.009),(-.055,1.499,.103,.011),(-.049,1.304,.106,.007)],.004)
    for i in range(5):m.egg((-.048,1.329+i*.038,.103),(.005,.007,.006),k=.002)
    # Bias folds and a pair of angular creases following the shoulder strap.
    m.path([(.017,1.404,.11,.004),(.079,1.344,.097,.012),(.136,1.315,.077,.003)],.006)
    m.path([(-.101,1.399,.08,.008),(-.041,1.324,.114,.013),
            (.088,1.219,.103,.016),(.139,1.211,.079,.006)],.008)
    m.path([(-.147,1.323,.065,.008),(-.097,1.254,.096,.014),(-.022,1.188,.117,.012)],.014)
    m.path([(.151,1.042,.089,.009),(.079,.99,.125,.014),(-.041,.949,.132,.011),(-.107,.911,.112,.006)],.009)
    m.path([(.134,1.039,.091,.008),(.023,.951,.129,.007),(-.056,.909,.124,.009)],.008)
    m.path([(-.194,.879,.079,.011),(-.103,.855,.11,.009),(.0,.861,.119,.009),
            (.115,.874,.115,.012),(.182,.883,.097,.009)],.007)
    for s in [-1,1]:
        m.egg((s*.153,1.442,-.013),(.093,.095,.086),(-4,s*6,s*14),.021)
        m.path([(s*.126,1.479,.064,.007),(s*.146,1.351,.061,.012),
                (s*.137,1.301,.084,.013),(s*.104,1.219,.089,.005)],.011)
        m.path([(s*.077,1.403,-.125,.009),(s*.115,1.274,-.113,.016),
                (s*.051,1.163,-.115,.008)],.009)
        # Loose trousers tuck into the boots, with diagonals converging at the knees.
        z=-s*.18
        m.path([(s*.098,.884,z*.2,.109),(s*.112,.791,z*.342,.113),
                (s*.118,.521,z*.647+.059,.087),(s*.119,.444,z*.806+.047,.082)],.018)
        m.path([(s*.116,.431,z*.806+.047,.076),(s*.123,.37,z*.857+.036,.074),
                (s*.139,.112,z,.059)],.013)
        for k in range(3):
            m.egg((s*.14,.119+.033*k,z+.008*k),(.062,.021,.063),
                ((k-1)*11,0,s*(k-2)*7),.006)
        m.egg((s*.119,.442,z*.788+.049),(.089,.021,.092),(-19 if s<0 else 8,0,0),.006,2.4)
        m.egg((s*.137,.057,z+.047),(.065,.057,.131),(5,s*6,0),.007,2.53)
        m.egg((s*.137,.014,z+.056),(.068,.015,.142),(0,s*6,0),.004,2.93)
        m.path([(s*.198,.873,z*.23+.036,.007),(s*.19,.727,z*.39+.063,.014),
                (s*.168,.642,z*.49+.118,.012),(s*.18,.569,z*.65+.104,.008)],.009)
        m.path([(s*.199,.661,z*.48+.061,.006),(s*.174,.563,z*.65+.125,.014),
                (s*.086,.488,z*.689+.13,.009)],.007)
        m.path([(s*.05,.568,z*.62+.108,.008),(s*.144,.477,z*.73+.129,.014),
                (s*.178,.452,z*.774+.094,.009)],.009)
        for n in range(3):
            m.egg((s*.116,.515+n*.047,z*.704-.034+n*.012),(.073,.025,.018),
                  (-22,7,s*(9.-n*14.)),.008)
    # The forearm lines up with a straight walking stick in the photo.
    m.path([(-.184,1.448,-.025,.071),(-.234,1.256,-.031,.057),(-.247,1.197,-.027,.058),
            (-.273,1.06,.008,.056),(-.293,.923,.046,.041)],.018)
    m.path([(-.207,1.413,.04,.008),(-.216,1.26,.029,.012),(-.25,1.131,.046,.012)],.01)
    m.egg((-.292,.965,.037),(.048,.019,.05),(11,-9,-11),.004)
    m.egg((-.262,1.156,-.023),(.056,.026,.067),(-16,4,-21),.006)
    m.egg((-.288,.878,.061),(.04,.053,.036),(-13,-12,-12),.007)
    for i in range(4):
        y=.905-.016*i
        m.path([(-.317,y,.057,.011),(-.31,y-.003,.09,.009),(-.277,y-.008,.092,.008)],.003)
    m.path([(-.267,.901,.047,.015),(-.251,.876,.068,.011),(-.255,.854,.081,.008)],.003)
    m.path([(.178,1.469,-.037,.084),(.241,1.318,-.019,.063),(.29,1.193,.061,.066),
            (.232,1.248,.128,.059),(.169,1.362,.173,.045)],.014)
    for k in range(3):
        m.egg((.259-.023*k,1.212+.034*k,.109+.021*k),(.063,.017,.065),
              (17,12,23.+k*5),.006)
    m.egg((.224,1.29,.155),(.053,.028,.05),(-15,-6,32),.004,2.76)
    m.egg((.188,1.333,.176),(.049,.021,.048),(-15,-6,32),.004,2.48)
    m.path([(.19,1.491,-.177,.021),(.173,1.534,-.064,.023),(.139,1.503,.111,.022),
            (.133,1.356,.142,.023),(.206,1.137,.079,.023)],.012)
    # Satchel lies flat along the left side with the flap and its edge piping.
    m.egg((.168,1.212,-.174),(.122,.272,.096),(6,21,-9),.012,3.42)
    m.egg((.188,1.388,-.187),(.122,.103,.102),(6,21,-9),.01,3.45)
    m.path([(.273,1.126,-.094,.009),(.317,1.371,-.132,.011),(.278,1.44,-.199,.01)],.016)
    hand(m,(.18,1.35,.17),(.139,1.407,.156),(.117,1.427,.111),[.014,.011,-.003])
    face(m,(-.015,1.696,.021),(-11,-28,-5),'gorky')
    m.surface(.00694)
    m.save('gorky')


if __name__=='__main__':
    ballet()
    lenin()
    tukay()
    gorky()
