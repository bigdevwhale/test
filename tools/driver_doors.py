"""Bake separable front-left doors for the driver's copy of each passenger car.

Run python tools/driver_doors.py after road_cars.py, car_interior.py or
car_variants.py. Only new polygons and ranges into the existing triangles
are stored. The parked fleet continues to share its original meshes.
"""
from io import BytesIO
import math
import struct
import zlib
import numpy as np
from moving_mesh import Mesh, OUT, X, Y, Z, vec, normal, rotation, uvgrid, colour
import car_interior as ci
import driver_trims as trims
import road_cars as rc
from car_variants import Variant, SHAPES

FACE = ci.FACING
ORIGINAL = (0, 1, 3, 4)
LIFTS = (0., .024, .052, -.015)
MAT = colour("1d2022")
STOP = colour("ad281d")
BRUSH = colour("939492", .49)


def cells(stream, v, tri, offset=0):
    """Same layout as moving_mesh, including empty additions."""
    if len(tri)==0:
        stream.write(struct.pack("<II", 0, 0))
        return
    live, ids = np.unique(tri, return_inverse=True)
    data = np.asarray(v[live], dtype="<f4")
    stream.write(struct.pack("<II", len(data), ids.size))
    for lo,hi in [(0,3),(3,6),(6,8),(8,10),(10,14)]:
        stream.write(data[:,lo:hi].tobytes())
    stream.write((ids+offset).astype("<i4").tobytes())


def ranges(stream, mask):
    """Start and exclusive end of each run, in individual indices."""
    boundaries=np.flatnonzero(np.diff(np.r_[False,mask,False]))
    stream.write(struct.pack("<I", len(boundaries)))
    stream.write((3*boundaries).astype("<i4").tobytes())


def faces(mesh, patches):
    v,t=mesh.arrays()
    ids=np.repeat(patches,[len(p) for p in mesh.v])
    return v,t,ids[t[:,0]]


def add(mesh,p,t):
    if not len(t):return
    live,ids=np.unique(t,return_inverse=True)
    mesh.v.append(p[live])
    mesh.t.append(ids.reshape(-1,3)+mesh.n)
    mesh.n+=len(live)


def contour(mesh, p):
    if len(p)<3:return
    q=np.array(p)
    q[:,3:6]=normal(q[:,3:6])
    mesh.v.append(q)
    mesh.t.append(np.array([[0,k,k+1] for k in range(1,len(q)-1)])+mesh.n)
    mesh.n+=len(q)


def clip(p,planes,fixed,moving):
    # Split the actual stamped metal along the shut lines. Both cut edges
    # share the very same interpolated position, normal, UVs and paint.
    for plane in planes:
        if len(p)<3:return
        a,b=[],[]
        prev=p[-1]
        f=prev[:3]@plane[:3]+plane[3]
        for q in p:
            g=q[:3]@plane[:3]+plane[3]
            if (f<0)!=(g<0):
                edge=prev+(q-prev)*(f/(f-g))
                a.append(edge)
                b.append(edge)
            (b if g<0 else a).append(q)
            prev,f=q,g
        contour(fixed,b)
        p=a
    contour(moving,p)


class Door:
    def __init__(self,group,b):
        self.b=b
        self.group=group
        if group in SHAPES:
            self.sections=SHAPES[group].openings
            self.lift=b.lift
        else:
            division=.486 if group==0 else .533
            a0=[.119,.053,.098,.089][b.i]
            extra=[(a0,.209)] if b.rack or b.i==3 else []
            self.sections=extra+[(.232 if extra else a0,division-.023),(division+.019,.95)]
            self.lift=LIFTS[b.i]
        self.rear=-.55 if group==37 else -.363 if group in (1,3,4) else -.34
        self.front=.943
        self.bottom=b.skirt+.095
        self.seam=self.rear+.195 if group>=35 else -.135
        self.handle=b.side(1,self.seam,b.top(self.seam)-.155,.031)*FACE
        self.hinge=vec(-b.width+.079,self.bottom+.269,-.875)
        self.mirror=b.canopy(.879,.159,1.)+vec(.171,.041,-.027)
        self.angle=.857 if group==37 else .956
        self.grab=vec(-max(b.width-.31,.577),.771+self.lift,-.443)
        self.planes=[np.array([.0,1.,.0,-self.bottom])]
        for z,h,sign in [(self.rear,.067,1.),(self.front,.07,-1.)]:
            slope=h/(float(b.top(z))-self.bottom)
            self.planes.append(np.array([.0,-slope,1.,-z+slope*float(b.top(z))])*sign)
        self.sill=.066 if b.i==2 else .078
        # The inset glass is sewn to ten perimeter strips by car_glass().
        # Move the matching seals with it, including the small quarter pane.
        self.seals=set()
        for q in b.glazing.v:
            if self.classify(2,q)!=1:continue
            base=next(i for i,p in enumerate(b.v) if len(p)==50 and
                      np.max(np.abs(p[25:,:3]-q[:25,:3]))<1.e-6)
            self.seals.update(range(base,base+10))

    def classify(self,part,p):
        """Keep, move rigidly, split along the door lines, or replace with trim."""
        b=self.b
        x,y,z=p[:,:3].min(0)
        u,v,w=p[:,:3].max(0)
        if x<.44 or v<self.bottom or w<self.rear-.09 or z>1.051:return 0
        if part==2:
            if p[0,13]<.24:return 1
            if self.group==35 and p[0,13]<.45 and z>-.5:return 1
            return 0
        if np.any(p[:,8:10]):return 0
        if part==0:
            centre=(p[:,:3].max(0)+p[:,:3].min(0))*.5
            if np.linalg.norm((centre-self.mirror)/vec(.137,.079,.119))<1.17 and w-z<.156 and v-y<.14:
                return 1
            if x>b.width-.08 and abs(centre[2]-self.seam)<.045 and w-z>.166 and v-y<.115:
                return 1
            # Wheel arches stay stationary. Split the main sides, door
            # mouldings, shoulder and the small strip below the aperture.
            if x>b.width-.185 and w-z>1.36 and v<1.085+b.rise and v>self.bottom+.005:
                return 2
            if self.group==35 and x>.6 and v>1.11 and y<1.19 and z>0. and w<.89:
                return 1
            return 0
        # The long lower trim and the interior liner cross the opening.
        if x>b.width-.274 and w-z>1.41 and y>.289 and v<1.163+b.rise:return 2
        if x>.606 and z>-.135 and w<.439 and y>.631+self.lift and v<.854+max(self.lift,b.rise):
            return 3
        return 0

    def jamb(self,fixed,moving):
        b=self.b
        # Fold the stamped outer skin to a return, rubber seal and a dark
        # inner carcass, then cap the exposed sill and both jambs.
        depth=b.width-.157
        y0=self.bottom
        y1=.891+self.lift
        for z,h,s in [(self.rear,.067,1.),(self.front,.07,-1.)]:
            t=np.linspace(0.,1.,13)
            line=b.side(1,z-h*(1.-t),y0+(b.top(z)-y0)*t)
            mid=line-X*.038+Z*.009*s
            inner=mid.copy()
            inner[:,0]=depth
            inner[:,2]+=s*.018
            moving.patch([line,mid,inner],rc.PAINT,-s*Z)
            moving.tube(inner,.008,MAT,6)
            fixedline=line-X*.008-Z*.011*s
            fixedinner=inner-Z*.049*s
            fixed.patch([fixedline,fixedinner],rc.PAINT,s*Z)
            fixed.tube(fixedinner,.012,MAT,7)
            fixed.patch([fixedinner,fixedinner-X*.088-Z*.03*s],MAT,s*Z)
        bottom=b.side(1,np.linspace(self.rear-.067,self.front-.07,15),y0)
        rim=bottom.copy()
        rim[:,0]=depth
        moving.patch([bottom,rim],rc.PAINT,-Y)
        fixed.patch([bottom-Y*.011,rim-X*.07-Y*.022],rc.PAINT,Y)
        fixed.box((depth-.018,y0-.012,.216),(.105,.014,.923),MAT)
        fixed.box((depth-.018,y0-.003,.216),(.082,.007,.847),BRUSH)
        fixed.tube([vec(depth-.049,y0+.008,z) for z in (self.rear-.122,.895)],.011,MAT,7)
        fixed.box((depth-.013,(y0+.164)*.5,.199),(.218,y0-.164,1.411),MAT)
        fixed.box((.0,.485+self.lift*.5,.809),(1.481,.49,.063),MAT)
        for side in (-1,1):
            fixed.box((side*.667,.275+self.lift*.5,.0),(.163,.19,1.85),MAT)
        # A latch cutout and striker, two hinges and the door check.
        moving.box((depth+.055,.611+self.lift,self.rear-.044),(.059,.069,.021),MAT)
        moving.box((depth+.055,.609+self.lift,self.rear-.056),(.041,.041,.013),BRUSH)
        fixed.box((depth+.031,.61+self.lift,self.rear-.098),(.067,.097,.022),BRUSH)
        for h in (.434,.719):
            fixed.box((depth+.014,h+self.lift,.934),(.067,.054,.084),MAT)
            moving.box((depth+.014,h+self.lift,.875),(.049,.041,.061),BRUSH)
        moving.box((depth-.01,.433+self.lift,self.rear+.12),(.018,.031,.13),STOP)
        # The inner panel meets the sill at the top even with the glass up.
        moving.box((depth-.004,(y0+y1)*.5,.5*(.852+self.rear)),(.044,y1-y0,.792-self.rear),MAT)
        grip=self.grab*FACE+Y*.012
        moving.box((depth-.049,grip[1]-.041,grip[2]-.051),(.083,.047,.31),MAT)
        joint=grip+X*.063
        for sign in (-1,1):
            moving.tube([grip+sign*Z*.066,joint-Y*.024+sign*Z*.086],
                        .017,MAT,8,False,True)
        moving.tube([grip-Z*.077,grip+Z*.077],.018,BRUSH,10,False,True)

    def adjustments(self,stream,layer,v):
        # Record sparse overrides once, instead of scanning all wheel,
        # dashboard and grille vertices every time the player takes a car.
        b=self.b
        x,y,z=v[:,:3].T
        changes={}
        if layer==0:
            # Weld the 9 mm gap between each arch lip and its liner. The
            # seam is visible during suspension travel on the driven car.
            edge={}
            candidates=(y<b.r*2+.06)&(abs(abs(x)-b.width+.277)<.055)&(abs(abs(z)-b.axle)<b.r+.071)
            for i in np.flatnonzero(candidates):
                j=edge.setdefault((np.sign(x[i]),y[i],z[i]),i)
                if abs(abs(x[i]-x[j])-.009)<1.e-5:
                    if abs(x[i])>abs(x[j]):changes[j]=v[i,:3]
                    else:changes[i]=v[j,:3]
        elif layer==1:
            # The stock saloon's wide floor clips the tyre at full lock.
            # Narrow floors on the newer models already clear the wheels.
            floor=(y<.242)&(abs(abs(z)-1.405)<.001)&(abs(abs(x)-.762)<.001)
            for i in np.flatnonzero(floor):
                changes[i]=[x[i],y[i],np.sign(z[i])*(b.axle-b.r-.058)]
        stream.write(struct.pack("<I",len(changes)))
        stream.write(np.asarray(list(changes),dtype="<i4").tobytes())
        stream.write(np.asarray(list(changes.values()),dtype="<f4").tobytes())

    def cut(self,stream):
        b=self.b
        mesh=[b,b.inside,b.glazing]
        for k,m in enumerate(mesh):
            tags=[1 if k==0 and i in self.seals else self.classify(k,p) for i,p in enumerate(m.v)]
            v,t,mode=faces(m,tags)
            # The detailed wheel follows the column in both camera views.
            if k==1:mode[v[t[:,0],9]>.25]=3
            moving=Mesh()
            fixed=Mesh()
            if k==0:self.jamb(fixed,moving)
            add(moving,v,t[mode==1])
            for tri in t[mode==2]:clip(v[tri],self.planes,fixed,moving)
            # Window edges share the cut. In the closed position their black
            # bonded rim nestles inside the seals already on the pillars.
            if k==2:
                for p,tag in zip(m.v,tags):
                    if tag!=1:continue
                    assert len(p)==325
                    q=p[:,:3].reshape(13,25,3)
                    for line in (q[0],q[-1],q[:,0],q[:,-1]):
                        self.rail.tube(line,.012 if self.group!=37 else .006,MAT,7)
            stream.write(struct.pack("<II",len(v),t.size))
            self.adjustments(stream,k,v)
            ranges(stream,mode!=0)
            for section,offset in ((fixed,len(v)),(moving,0)):
                if not section.n:stream.write(struct.pack("<II",0,0))
                else:cells(stream,*section.arrays(),offset)
            assert k!=0 or moving.n>1300
            assert k!=2 or moving.n>=325

    def cockpit(self,stream):
        b=self.b
        pad=ci.Interior()
        glass=ci.window_mesh(b)
        silver=ci.Interior()
        # The exact outer canopy is also used to upholster the A and B
        # pillars. Its door trims are common, the upper moulds are not.
        u,v=uvgrid(24,7)
        pad.patch(b.canopy(v,1.,2.*u-1.)*FACE-.023*Y,ci.LINING,-Y)
        for side in (-1,1):
            outward=-X*side
            def sidepane(u,t,depth=.0):
                return b.canopy(u,t,side)*FACE-outward*depth
            start=self.sections[0][0]
            rear=self.sections[-1][0] if self.group!=35 else self.sections[-2][0]
            if self.group!=36:
                borders=[(.0,start)]
                borders.extend((a[1],b_[0]) for a,b_ in zip(self.sections,self.sections[1:]))
            else:borders=[(.0,start)]
            for lo,hi in borders:
                if self.group==35 and lo>.7:continue
                q=sidepane(lo+(hi-lo)*u,v,.046)
                pad.patch(q,ci.SOFT,-outward)
                for edge in (q[:,0],q[:,-1]):pad.tube(edge,.006,ci.RUBBER,7)
            low=sidepane(u[0],.896,.035)
            top=sidepane(u[0],1.,.017)
            pad.patch([low,top],ci.LINING,-outward)
            pad.patch([low,sidepane(u[0],.9)],ci.RUBBER,-Y)
            pad.patch([top,sidepane(u[0],1.)-Y*.023],ci.LINING,-Y)
            q=sidepane(np.linspace(.0,rear if side==1 else 1.,32),self.sill)
            wall=q-outward*.097-Y*.024
            pad.patch([q,wall],ci.SOFT,Y)
            pad.patch([wall,wall-Y*.226],ci.DASH,-outward)
            q=sidepane(np.linspace(.566,.78,11),.95,.091)-Y*.011
            pad.tube(q,.0137,ci.LINING,8,False,True)
            with pad.at(b.canopy(.85,1.,side*.54)*FACE-Y*.045,rotation(X,1.52)):
                pad.pad(Z*.0,(.345,.146,.026),.019,ci.LINING,.008,4,True)
            # Moulded A pillar between windshield frit and door aperture.
            t=v[:,0]
            front=b.canopy(1.,t,side*(.916-.026*t**4))*FACE-outward*.017+Z*.046-Y*.021
            aft=sidepane(.95-.024*t**4,t,.048)-Y*.013
            d=np.linspace(.0,1.,9)[None,:,None]
            q=front[:,None]*(1.-d)+aft[:,None]*d
            q+=np.sin(d*math.pi)*(-outward*.026+Z*.033)
            pad.patch(q,ci.LINING,-outward+Z)
            pad.tube(front,.008,ci.SOFT,7)
            pad.tube(aft,.005,ci.DASH,6)
            pad.patch([aft,sidepane(.95-.024*t**4,t)],ci.RUBBER,Z)
            pocket=sidepane(rear-.012,np.linspace(.0,.768,9),.064)
            pad.patch([pocket-Z*.026,pocket+Z*.026],ci.SEAT,-outward)
        for end in (0.,1.):
            direction=Y if end==0. else Z
            q=b.canopy(end,v*.113,u*2-1)*FACE+direction*.019
            pad.patch(q,ci.DASH,direction)
            band=b.canopy(end,.918+.082*v,u*2-1)*FACE+direction*.023
            pad.patch(band,ci.LINING,direction)
            pad.tube(band[0],.009,ci.SOFT,6)
            if end==1.:
                x=np.linspace(-.769,.769,len(u[0]))
                cowl=np.stack([x,.889+0.*x+self.lift,-.936+0.*x],axis=-1)
                pad.patch([q[-1],cowl],ci.DASH,Y)
        if self.group==36:
            pad.box((0.,.741,-b.rear-.06),(1.498,.693,.054),ci.SEAT)
        # Use the same gaze direction as the standard interior. A shorter
        # mirror arm and a compact housing fit the coupe's raked glass.
        begin=len(pad.v)
        ci.mirror_set(pad,silver,b)
        scale=.87 if self.group==37 else 1.
        centre=ci.EYE+(vec(-.080,1.342,-.452)-ci.EYE)*scale+self.lift*Y
        anchor=b.canopy(1.,.801 if self.group==37 else .906,.0)*FACE
        mount=ci.Interior()
        mount.pad(anchor+Z*.022,(.089,.061,.041),.021,ci.RUBBER)
        mount.tube([anchor+Z*.02,anchor+Z*.064-Y*.029,centre-Z*.013],.013,ci.ABS,9)
        for i,p in enumerate(mount.v):
            assert p.shape==pad.v[begin+i].shape
            pad.v[begin+i]=p
        for mesh,kind in [(pad,'trim'),(silver,'lens'),(glass,'pane')]:
            if kind=='pane':
                masks=[(p[:,0]<-.51)&(p[:,13]<.245) for p in mesh.v]
                verts,indices=mesh.arrays()
                tag=np.concatenate(masks)
                if self.group==35:tag|=(verts[:,0]<-.55)&(verts[:,2]<.48)&(verts[:,13]<.44)
                moving=tag[indices].all(1)
            else:
                start=begin+len(mount.v) if kind=='trim' else 0
                masks=[False]*start
                for p in mesh.v[start:]:
                    x=p[:,0].mean()
                    masks.append(x<-.5)
                    if abs(x)<.5:
                        p[:,:3]=ci.EYE+(p[:,:3]-ci.EYE)*scale+self.lift*Y
                verts,indices,moving=faces(mesh,masks)
            for carried in (False,True):
                part=indices[moving==carried]
                cells(stream,verts,part)

    def lights(self,stream):
        # Use the model's actual optical surfaces. In particular the
        # pickup's lenses are stacked and the coupe uses circular ones.
        b=self.b
        reverse=Mesh()
        amber=Mesh()
        for i,p in enumerate(b.v):
            x,y,z=p[:,:3].mean(0)
            if abs(z)<b.length-.224:continue
            col=p[0,10:]
            light=None
            if np.allclose(col,rc.AMBER):
                light=amber
            elif z<0:
                if self.group in ORIGINAL+(36,38) and np.allclose(col,rc.BRIGHT) and .625<y<.85 and .29<abs(x)<.834:
                    light=reverse
                elif self.group==35 and .552<y<.632 and np.allclose(col,rc.RUBY):
                    light=reverse
                elif self.group==37 and np.allclose(col,rc.BRAKE) and .033<np.ptp(p[:,1])<.054 and abs(x)>.372:
                    light=reverse
            if light:
                pos=p.copy()
                pos[:,2]+=np.sign(z)*.006
                ids=b.t[i]-b.t[i].min()
                add(light,pos,ids)
        if self.group==39:
            for side in (-1,1):
                u,t=uvgrid(11,1)
                reverse.patch(b.face(-1,side*(.644+.235*u),.769+.028*u+.019*t,.038),rc.BRIGHT,-Z)
        assert reverse.n>0 and amber.n>0,(self.group,reverse.n,amber.n)
        for light in (reverse,amber):cells(stream,*light.arrays())

    def save(self):
        data=BytesIO()
        data.write(struct.pack("<10f",*self.hinge,*self.handle,*self.grab,self.angle))
        self.rail=Mesh()
        self.cut(data)
        cells(data,*self.rail.arrays())
        self.cockpit(data)
        self.lights(data)
        boss=trims.wheel(self.group)
        if boss.n:cells(data,*boss.arrays())
        else:data.write(bytes(8))
        plate=ci.Interior()
        trims.console(plate,self.group,self.lift)
        if plate.n:cells(data,*plate.arrays())
        else:data.write(bytes(8))
        return data.getvalue()


def common(stream):
    # Reuse the dashboard, switchgear, seats and door inserts of CAB2. Only
    # index spans change. The pickup has a bulkhead behind the front row.
    main=ci.Interior()
    ci.dashboard(main)
    start=len(main.v)
    ci.seats(main)
    doors=len(main.v)
    ci.doors(main)
    masks=[]
    for i,p in enumerate(main.v):
        x,y,z=p[:,:3].mean(0)
        if i>=doors and x<0 and z<.29:masks.append(2)
        elif i>=start and z>.55:masks.append(1)
        else:masks.append(0)
    _,t,mode=faces(main,masks)
    ranges(stream,mode!=2)
    ranges(stream,mode==0)
    ranges(stream,mode==2)
    steering=ci.steering()
    end=next(i for i,v in enumerate(steering.v)
             if np.min(np.linalg.norm(v[:,:2],axis=1))<.125)
    _,_,rim=faces(steering,np.arange(len(steering.v))<end)
    ranges(stream,rim)


def main():
    groups=list(ORIGINAL)+list(SHAPES)
    target=OUT/'driver_doors.bin'
    with target.with_suffix('.tmp').open('wb') as out:
        out.write(struct.pack('<4sI',b'DOR4',len(groups)))
        common(out)
        items=out.tell()
        out.write(bytes(8*len(groups)))
        for i,group in enumerate(groups):
            pos=out.tell()
            b=Body(group) if group in ORIGINAL else Variant(group)
            raw=Door(group,b).save()
            packed=zlib.compress(raw,6)
            out.write(struct.pack('<II',len(raw),len(packed)))
            out.write(packed)
            end=out.tell()
            out.seek(items+8*i)
            out.write(struct.pack('<II',group,pos))
            out.seek(end)
            print(group,'door and canopy',len(raw),'bytes, compressed',len(packed),flush=True)
    target.with_suffix('.tmp').replace(target)
    print(target.name,target.stat().st_size)


def Body(group):
    return rc.Body(ORIGINAL.index(group))


if __name__=='__main__':main()
