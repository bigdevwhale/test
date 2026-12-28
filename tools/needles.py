"""Short shoots on the exact conifer branches used by canopy.py.

Each shoot shows a whole photographed spray at its natural size, so needles
stay 1.5-5 cm long right up to the eye. Reuse the geometry at thousands of
real positions. The local +Y axis goes from bud to tip. Local +Z points
towards the sky on a bough.
"""
from pathlib import Path
from math import sin, cos, pi, tau, sqrt
from collections import defaultdict
from random import Random
import struct
import numpy as np
from canopy import Plant, Surface, X,Y,Z, unit,cross,mix,GOLDEN,VARIANTS

HERE=Path(__file__).resolve().parents[1]
OUT=HERE/'data'/'sprigs.bin'


class Sprays(Plant):
    def __init__(self,kind,variant):
        self.boughs=[]
        super().__init__(kind,variant,True)

    def spray(self,origin,aim,side,size,width,cell,strength,shade,**kw):
        first=len(self.leaves.pos)
        super().spray(origin,aim,side,size,width,cell,strength,shade,**kw)
        self.boughs.append((first,origin,aim,side,size,width,kw.get("curl")))


class Shoot:
    """One internode as three creased cards of a photographed spray.

    The shader picks one of four sprays per instance. The close layer adds
    separate fine needles around the axis, the snow layer a shallow grid
    which the shader raises over the dense parts of the same picture.
    """
    CARD, WOOD, NEEDLE, SNOW = .25, .52, .66, .9

    def __init__(self,pine,close,snow=False):
        self.pine=pine
        self.r=Random(8923 if pine else 76125)
        self.data=Surface()
        self.close=close
        if close:
            self.twig()
            self.needles()
        else:
            # A flat bough for spruce, an open brush for pine.
            if pine:turns=((.0,1.),(1.05,.97),(-1.05,.93))
            else:turns=((.0,1.09),(.71,.83),(-.71,.79))
            for angle,size in turns:self.card(angle,size)
        if snow:self.pad()

    def point(self,p,normal,mode,tone,uv):
        self.data.pos.append(p)
        self.data.normal.append(unit(normal))
        self.data.uv.append(uv)
        self.data.color.append((mode,tone,0.,1.))

    def card(self,angle,size):
        side=X*cos(angle)+Z*sin(angle)
        face=Z*cos(angle)-X*sin(angle)
        if face[2]<0:face=-face
        start=len(self.data.pos)
        droop=.05 if self.pine else .17
        for t in (0.,.52,1.):
            for s in (-.5,0.,.5):
                p=side*(s*size*1.13)+Y*(-.06+t*(.31+size))
                p=p-Z*(droop*abs(s)*2.*(.35+.65*t))+face*(.045*sin(pi*t))
                self.point(p,face+side*s*.9+Y*.19,self.CARD,.5,(.012+.976*(s+.5),.988-.976*t))
        for j in range(2):
            for i in range(2):
                a=start+j*3+i
                self.data.index.extend((a,a+3,a+1,a+1,a+3,a+4))

    def pad(self):
        nx,ny=4,5
        size=1.09
        start=len(self.data.pos)
        for j in range(ny+1):
            t=j/ny
            for i in range(nx+1):
                s=i/nx-.5
                p=X*(s*size*1.13)+Y*(-.06+t*(.31+size))
                p=p-Z*((.05 if self.pine else .17)*abs(s)*2.*(.35+.65*t))+Z*(.045*sin(pi*t))
                self.point(p,Z,self.SNOW,.5,(.012+.976*(s+.5),.988-.976*t))
        for j in range(ny):
            for i in range(nx):
                a=start+j*(nx+1)+i
                self.data.index.extend((a,a+nx+1,a+1,a+1,a+nx+1,a+nx+2))

    def twig(self):
        start=len(self.data.pos)
        for t in (0.,1.):
            for i in range(4):
                a=tau*i/3
                ray=X*cos(a)+Z*sin(a)
                self.point(Y*(-.03+1.06*t)+ray*mix(.0088,.0041,t),ray,self.WOOD,.35,(.5,t))
        self.data.join(start,3)

    def needles(self):
        # Slim blades, about 1.7 cm long on spruce and 5 cm in pairs on pine.
        rng=self.r
        count=62 if self.pine else 104
        for i in range(count):
            u=(i+rng.random())/count
            a=i*GOLDEN+rng.uniform(-.4,.4)
            ray=X*cos(a)+Z*sin(a)
            if not self.pine:ray=unit(ray+Z*.31)
            blade=unit(ray+Y*(rng.uniform(.5,1.1) if self.pine else rng.uniform(.31,.84)))
            length=(rng.uniform(.125,.19) if self.pine else rng.uniform(.042,.066))
            root=Y*(u*1.03)+ray*.005
            broad=unit(cross(blade,ray+Y*rng.uniform(-.6,.6)+X*rng.uniform(-.5,.5)))
            half=.0021 if self.pine else .0024
            hue=rng.uniform(.22,.9)
            start=len(self.data.pos)
            for q in (root-broad*half,root+broad*half):
                self.point(q,ray+Z*.4,self.NEEDLE,hue,(0.,0.))
            self.point(root+blade*length,ray+Z*.4,self.NEEDLE,hue,(1.,1.))
            self.data.index.extend((start,start+1,start+2))


def transforms(tree):
    bins=defaultdict(list)
    r=Random(91772+tree.seed)
    pine=tree.kind==1
    def add(a,b,mass,shelter,shade,tip):
        delta=b-a
        length=np.linalg.norm(delta)
        if length<.038:return
        aim=delta/length
        side=unit(cross(aim,Y if abs(aim[1])<.999 else X))
        up=cross(side,aim)
        if up[1]<0:
            up=-up
            side=-side
        # The width of a short tip does not shrink with internode length.
        width=mass*r.uniform(.889,1.164)*max(.48,min(1.22,length/.316))
        x=side*width
        z=up*width*r.uniform(.764,1.174)
        mid=(a+b)*.5
        # Group by actual shoot position. A high camera under the canopy
        # never submits an entire half tree of fine needles to the GPU.
        key=tuple(np.floor(mid/[1.32,1.23,1.32]).astype(int))
        snow=min(1.,max(.016,(shelter+.16)*(1.-.52*abs(aim[1]))+r.uniform(-.253,.183)))
        tint=min(.973,max(.12,shade+r.uniform(-.093,.138)))
        bins[key].append((x[0],delta[0],z[0],a[0],x[1],delta[1],z[1],a[1],x[2],delta[2],z[2],a[2],
                          tint,r.random(),snow,tip))
    for k,(first,root,aim,side,length,width,curl) in enumerate(tree.boughs):
        glow=tree.leaves.color[first,0]*.806
        side=unit(side-aim*side.dot(aim))
        splitting=curl is not None
        if not splitting:curl=np.zeros(3)
        mass=(.388 if pine else .319)*r.uniform(.843,1.108)
        def where(t):
            return root+aim*(length*t)+curl*(length*t*(1.-t))
        steps=max(2,round(length/(.366 if pine else .325)))
        for j in range(steps):
            a=where(j/steps)
            b=where((j+1)/steps)
            tip=(j+.52)/steps
            add(a,b,mass,.521+tip*.29,glow+.118*tip,tip)
        # Long stems feed alternating branchlets in three dimensions.
        # Secondary sprays originate on the same curved rachis as in canopy.py.
        branches=max(2,round(length/(.186 if splitting else .258)))
        for j in range(branches):
            t=(j+r.uniform(.33,.86))/(branches+.62)
            a=where(t)
            q=unit(aim+curl*(1.-2.*t))
            out=side*(1. if (k+j)%2==0 else -1.)
            lift=r.uniform(-.82,.32)+.463*t if not pine else r.uniform(-.22,.93)
            if not pine and j%5==1:lift-=.49
            span=min(.848,width*(.279+.157*sin(t*pi)))*r.uniform(.758,1.166)
            axis=unit(out+q*(.364+.66*t)+Y*lift)
            b=a+axis*span
            segs=2 if span>.453 else 1
            prev=a
            for m in range(1,segs+1):
                u=m/segs
                nxt=mix(a,b,u)-Y*(span*.417*u*(1-u))
                add(prev,nxt,.934*mass,.38+.246*t,glow+.11*t+.047*u,t)
                prev=nxt
    return bins


def bake():
    count=0
    with (HERE/'build'/'sprigs.tmp').open('wb') as f:
        f.write(b'BUD2')
        for k in (1,2):
            for fine,snow in ((False,False),(False,True),(True,False)):
                mesh=Shoot(k==1,fine,snow).data
                f.write(mesh.data())
                print(k,'fine' if fine else 'snow' if snow else 'main',len(mesh.index)//3,'triangles per twig')
            for v in range(VARIANTS):
                plant=Sprays(k,v)
                groups=transforms(plant)
                f.write(struct.pack('<I',len(groups)))
                for group in groups.values():
                    data=np.asarray(group,'<f')
                    assert data.shape[1]==16 and np.isfinite(data).all()
                    origin=data[:,3:12:4]
                    # Include both ends, lateral needles, bowed tips and sway.
                    end=origin+data[:,1:10:4]
                    wings=.71*np.linalg.norm(data[:,0:9:4],axis=1,keepdims=True)+.41*np.linalg.norm(data[:,1:10:4],axis=1,keepdims=True)+.031
                    a=(np.minimum(origin,end)-wings).min(axis=0)
                    b=(np.maximum(origin,end)+wings).max(axis=0)
                    f.write(struct.pack('<I6f',len(data),*a,*(b-a)))
                    f.write(data.tobytes())
                    count+=len(data)
                print('Kind',k,'form',v,'groups',len(groups),'shoots',sum(map(len,groups.values())))
    (HERE/'build'/'sprigs.tmp').replace(OUT)
    print('Shoots',count,'bytes',OUT.stat().st_size)


if __name__=='__main__':bake()
