"""Anatomical grip shared by the summer and winter first-person driver.

Coordinates are local millimetres. Y runs along the rim towards the index
finger. +X faces the back of the hand. The wrist lies behind the wheel (+Z).
The surface is sculpted around joints, then sampled as a single skin so the
thumb web and knuckle valleys survive animation and close inspection.
"""
import math
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from skimage.measure import marching_cubes
from folk_lod import simplify
from moving_mesh import X, Y, Z, coords, normal, uvgrid, vec


def ramp(v, low, high):
    q=np.clip((v-low)/(high-low),0.,1.)
    return q*q*(3.-2.*q)


def blend(a,b,amount):
    delta=np.maximum(0.,amount-abs(a-b))
    return np.minimum(a,b)-.25*delta*delta/amount


def check_grip(vertices,triangles):
    """Keep the skin closed and each of the five nail plates independent."""
    for kind,expected in ((0,1),(1,5)):
        cells=triangles[vertices[triangles[:,0],8]==kind]
        assert np.all(vertices[cells,8]==kind)
        used,ids=np.unique(cells,return_inverse=True)
        a,b,c=ids.reshape(-1,3).T
        x,y=np.r_[a,b,c],np.r_[b,c,a]
        graph=coo_matrix((np.ones(len(x)),(x,y)),shape=(len(used),len(used)))
        assert connected_components(graph,directed=False,return_labels=False)==expected
        edges=np.sort(np.column_stack((x,y)),axis=1)
        counts=np.unique(edges,axis=0,return_counts=True)[1]
        assert counts.max()<=2 and (kind==1 or counts.min()==2)


class Palm:
    STEP=1.04
    START=np.array([-47.,-55.,-48.])
    END=np.array([61.,60.,115.])

    def __init__(self,wrist):
        self.wrist=wrist
        self.axes=[np.arange(lo,hi,self.STEP,dtype=np.float32)
                   for lo,hi in zip(self.START,self.END)]
        self.field=np.full(tuple(map(len,self.axes)),80.,np.float32)
        self.nails=[]

    def region(self,lo,hi):
        slices=tuple(slice(axis.searchsorted(a-14.),axis.searchsorted(b+14.))
                     for a,b,axis in zip(lo,hi,self.axes))
        return slices,np.ix_(*(v[s] for v,s in zip(self.axes,slices)))

    def oval(self,p,r,amount=3.,angle=.0):
        p,r=np.asarray(p),np.asarray(r)
        area,grid=self.region(p-max(r),p+max(r))
        x,y,z=[axis-float(c) for axis,c in zip(grid,p)]
        c,s=math.cos(angle),math.sin(angle)
        d=((c*x-s*z)/r[0])**2+(y/r[1])**2+((s*x+c*z)/r[2])**2
        self.field[area]=blend(self.field[area],min(r)*(np.sqrt(d)-1.),amount)

    def phalanx(self,a,b,r0,r1,amount,flatten=1.):
        # Flattened pads touch the leather. A slight narrowing between
        # phalanges keeps the profile distinct from a bent cylinder.
        area,grid=self.region(np.minimum(a,b)-max(r0,r1),np.maximum(a,b)+max(r0,r1))
        x,y,z=[axis-float(c) for axis,c in zip(grid,a)]
        u,v,w=map(float,np.subtract(b,a))
        t=np.clip((x*u+y*v+z*w)/(u*u+v*v+w*w),0.,1.)
        d=np.sqrt((x-t*u)**2+((y-t*v)/flatten)**2+(z-t*w)**2)
        self.field[area]=blend(self.field[area],d-r0-t*(r1-r0),amount)

    def carpus(self,width,length):
        # A palm is nearly flat over the metacarpals and becomes oval at
        # the wrist. The pisiform and the styloid are separate landmarks.
        x,y,z=np.ix_(*self.axes)
        hand=1.+.46*(width-1.)
        length=1.+.49*(length-1.)
        wx,wy,wz=self.wrist
        sections=np.array([
            [  1.,32.,  3.,  .8, 4.],
            [  8.,32.,  2.,12.6,32.],
            [ 18.,32.,   .5,14.4,39.6],
            [ 29.,30., -1.,15.4,39.7],
            [ 44.,26., -5.,16.8,36.1],
            [ 57.,25., -9.,17.4,31.8],
            [ 68.*length,26.8,-13.6,17.7,28.5],
            [ 80.,28.4,-16.,18.5,27.1],
            [wz+1.,wx,wy,19.5,27.6],
            [wz+6.,wx,wy,19.7,27.6],
            [wz+13.,wx,wy,16.5,24.],
            [wz+18.,wx,wy,.6,1.]])
        xx,yy,rx,ry=PchipInterpolator(sections[:,0],sections[:,1:],axis=0)(
            np.clip(z,1.,wz+18.)).astype(np.float32).transpose(3,0,1,2)
        ry=ry*(1.+(hand-1.)*ramp(-z,-76.,-40.))
        # Metacarpal V rolls inward at the ulnar edge in a closed grip.
        dx=x-xx+3.1*ramp(-y,13.,34.)*ramp(-z,-66.,-21.)
        dy=y-yy
        power=2.+.53*ramp(-z,-77.,-23.)
        self.field=(np.power(abs(dx/rx)**power+abs(dy/ry)**power,1./power)-1.)*rx
        self.field=np.maximum(self.field,np.maximum(1.-z,z-(wz+18.)))
        self.oval([23.2,-23.8,43.],[9.5,12.,29.],6.,.165)
        self.oval([26.,-39.5,74.],[8.,5.9,11.],3.1,.12)
        self.oval([28.,7.6,74.],[7.,5.5,10.],3.3,.12)
        self.oval([20.9,-28.,58.],[6.8,7.3,13.],4.6,.17)
        self.oval([15.7,8.,45.],[14.5,17.1,28.5],7.2,.38)
        self.oval([14.,-10.5,45.],[8.6,15.2,22.],5.4,.15)
        self.oval([19.4,19.,31.],[14.,13.,20.],5.4,.48)

    def thumb(self):
        # Opposition starts at the carpal saddle, followed by two short
        # lever arms. The distal pad turns back over the inner rim.
        cmc=vec(15.7,12.,47.)
        mcp=vec(3.8,23.5,38.8)
        ip=vec(-8.8,31.8,29.4)
        tip=vec(-23.1,26.1,17.5)
        self.phalanx(cmc,mcp,13.2,12.4,6.1)
        self.phalanx(mcp,vec(-4.,28.4,34.7),12.,10.65,3.8,.96)
        self.phalanx(vec(-4.,28.4,34.7),ip,10.65,10.4,2.1,.96)
        self.oval([1.2,29.,42.6],[9.1,8.,9.],2.7,.16)
        self.oval([-9.,35.6,30.4],[8.45,7.1,7.9],1.6,.13)
        self.phalanx(ip,vec(-17.7,28.2,22.2),10.4,9.7,1.54)
        self.phalanx(vec(-17.7,28.2,22.2),tip,9.7,9.15,1.55)
        self.oval([-17.9,22.9,19.4],[8.4,6.5,8.],1.7,-.38)
        self.thumb_tip=tip
        self.thumb_ip=ip

    def fingers(self,digits,width):
        self.levels=np.array([30.,9.,-11.35,-30.])*np.clip(width,.98,1.025)
        for i,((size,thick),level) in enumerate(zip(digits,self.levels)):
            # Give each digit its own MCP head, two interphalangeal joints,
            # fleshy pad and distal taper. The little finger starts further
            # back and curls less tightly than the long middle finger.
            core=[10.05,10.25,9.74,8.58][i]
            radius=core*.85+np.clip(thick*.468,core*.86,core*1.14)*.15
            end=np.clip((size+2.7)/30.8-.37,1.61,2.29)
            end=.39*end+.61*np.array([2.07,2.29,2.18,1.76])[i]
            theta=np.array([-.397,-.024,.314,.675,.96,1.238,1.538,1.838,2.13])
            theta=np.interp(theta,[-.397,.675,1.538,2.13],
                            [-.39-.06*i,.688-.057*i,.71*end,end])
            widths=np.array([1.088,1.02,.958,1.01,.916,.862,.914,.854,.79])*radius
            rise=np.array([4.3,1.8,.24,1.01,-.44,-.2,.43,.01,-.04])
            path=[]
            for j,(a,r) in enumerate(zip(theta,widths)):
                slide=j/8.
                rho=20.04+r+rise[j]
                y=level+[-.6,-1.2,-1.58,-.38][i]*slide+.86*np.sin(slide*math.pi+i*.77)
                path.append(vec(rho*math.cos(a),y,-rho*math.sin(a)))
            base=vec([34.8,35.,33.2,30.6][i],level*.95-1.4,30.+i*1.37)
            self.phalanx(base,path[0],radius*1.05,widths[0],4.6)
            # Pronounced apex and a shallow dimple on each side of the
            # tendon. The peaks do not line up across a closed fist.
            h=vec([38.6,39.3,38.1,35.6][i],level*.977,14.4+i*.99)
            self.oval(h,[9.,radius*.90,12.75],2.34,-.16)
            for k,(a,b) in enumerate(zip(path,path[1:])):
                self.phalanx(a,b,widths[k],widths[k+1],2.3 if k==0 else .92,.952)
            self.nails.append((path[-1],path[-2],widths[-1],theta[-1]))

    def shape(self,digits,width,length):
        self.carpus(width,length)
        self.thumb()
        self.fingers(digits,width)
        x,y,z=np.ix_(*self.axes)
        # Tendons rise at the knuckles and converge into the wrist.
        relief=.0
        for i,level in enumerate(self.levels):
            path=level*(.978-.52*ramp(z,18.,81.))-14.*ramp(z,21.,85.)
            t=(y-path)
            relief+=.94*np.exp(-(t/3.)**2)-.82*np.exp(-((t-8.6)/3.62)**2)
        self.field-=relief*ramp(x,35.,44.)*ramp(z,7.,19.)*ramp(-z,-88.,-63.)
        # The extensor tendons diverge around the thumb's triangular hollow.
        route=x-11.+.84*(54.-z)
        snuff=.59*np.exp(-((route-5.8)/2.9)**2)+.45*np.exp(-((route+5.)/3.2)**2)
        snuff-=.52*np.exp(-(route/4.7)**2)
        self.field-=snuff*ramp(z,30.,42.)*ramp(-z,-75.,-62.)*ramp(y,7.,20.)
        # Indentations at the IP joint and the wrist's transverse crease.
        joint=z-29.1+.61*(x+9.)-.263*(y-33.)
        jointfold=.38*np.exp(-(joint/.81)**2)+.24*np.exp(-((joint-2.37)/1.)**2)
        self.field+=jointfold*ramp(-x,-2.,8.)*ramp(y,28.,36.)
        line=z-74.+.38*(y+16.)+.016*(x-13.)**2
        self.field+=.26*np.exp(-(line/1.26)**2)*ramp(-x,-23.,-11.)*ramp(-y,-16.,6.)
        # A pair of subtly raised, branching superficial veins.
        branch=y+4.4+.201*(z-42.)-2.43*np.sin(z*.109)
        vein=.57*np.exp(-(branch/1.82)**2)
        vein+=.43*np.exp(-((branch+.014*(z-67.)**2)/1.58)**2)*ramp(-z,-73.,-55.)
        self.field-=vein*ramp(x,38.,45.)*ramp(z,17.,42.)*ramp(-z,-90.,-76.)
        # A shallow groove at the finger joints, interrupted on the pads.
        angle=np.arctan2(-z,x)
        digit=np.clip((30.-y)/20.3,0.,3.)
        dy=20.3*(digit-np.round(digit))
        line=angle-.688+.057*digit+.0011*dy**2
        folds=.35*np.exp(-(line/.042)**2)+.24*np.exp(-((line-.076)/.036)**2)
        self.field+=folds*ramp(-z,2.,13.)*ramp(np.hypot(x,z),27.,39.)
        socket=19.55-np.hypot(x,z)
        self.field=-blend(-self.field,-socket,1.51)
        self.field=gaussian_filter(self.field,.493)
        assert all(self.field.take([0,-1],axis=axis).min()>0. for axis in range(3))

    def sample(self,p):
        index=(p-self.START)/self.STEP
        return map_coordinates(self.field,np.moveaxis(index,-1,0),order=1,mode='nearest')

    def surface(self,mesh,tint):
        p,tri,_,_=marching_cubes(self.field,.0,spacing=(self.STEP,)*3,allow_degenerate=False)
        p=p+self.START
        # Resolve the visible knuckle contour and the nail beds first.
        x,y,z=p.T
        importance=1.+1.8*ramp(y,19.,37.)+1.1*ramp(x,31.,45.)+.53*ramp(-z,8.,24.)
        tri=simplify(p,np.arange(len(p)),tri,17700,importance=importance)
        used,ids=np.unique(tri,return_inverse=True)
        tri=ids.reshape(-1,3)
        p=p[used]
        n=normal(np.stack([self.sample(p+v*.78)-self.sample(p-v*.78) for v in (X,Y,Z)],axis=1))
        a,b,c=p[tri].transpose((1,0,2))
        if (np.cross(c-a,b-a)*n[tri].mean(1)).sum()<.0:tri=tri[:,::-1]
        x,y,z=p.T
        bend=np.arctan2(-z,x)
        flex=ramp(bend,.1,2.13)*ramp(-z,.0,9.)
        thumb=ramp(-x,-10.,10.)*ramp(z,-5.,8.)*ramp(y,6.,19.)
        flex-=thumb
        edge=ramp(np.hypot(x,z),19.6,33.)
        # Colour the actual bony landmarks. The base skin comes from the
        # rider's outdoor model. Compressing a pad blanches its centre.
        knuckles=.0
        for i,level in enumerate(self.levels):
            joint=np.exp(-((y-level)/8.3)**2)
            knuckles+=joint*np.exp(-((z-13.-1.1*i)/9.3)**2-((x-45.)/7.6)**2)
            knuckles+=joint*.62*np.exp(-((bend-.688+.057*i)/.27)**2)*ramp(x,10.,27.)
        ip=np.exp(-((z-29.)/7.2)**2-((x+9.)/9.3)**2-((y-36.)/9.8)**2)
        mcp=np.exp(-((y-32.)/8.1)**2-((x-2.)/10.2)**2-((z-43.)/9.4)**2)
        warm=np.clip(.88*knuckles+.84*ip+.78*mcp+.47*ramp(-z,12.,32.),.0,1.)
        skin=tint*(.985+.019*np.sin(x*.183+y*.101)*np.sin(z*.194-y*.087))[:,None]
        skin+=warm[:,None]*[.073,-.044,-.035]
        pink=ramp(-x,-4.,11.)*ramp(-z,-43.,-1.)
        skin+=pink[:,None]*[.039,-.013,.018]
        top=ramp(x,37.,44.)*ramp(z,19.,41.)*ramp(-z,-86.,-73.)
        path=y+4.4+.201*(z-42.)-2.43*np.sin(z*.109)
        branch=np.exp(-(path/2.42)**2)
        branch+=np.exp(-((path+.014*(z-67.)**2)/1.93)**2)*ramp(-z,-73.,-55.)
        skin+=(branch*top)[:,None]*[-.066,-.006,.019]
        # Ambient visibility over a hemisphere at two distances. The small
        # radius catches webbing, the long one catches the heel and thumb.
        up=np.where((abs(n[:,1])<.9)[:,None],Y,Z)
        u=normal(np.cross(n,up))
        v=np.cross(n,u)
        dark=np.zeros(len(p))
        for theta in np.arange(10)*math.tau/10.:
            tangent=u*math.cos(theta)+v*math.sin(theta)
            probe=p+1.37*n+4.8*tangent
            dark+=.051*ramp(2.-self.sample(probe),.33,2.9)
            probe=p+4.1*n+13.8*tangent
            dark+=.049*ramp(4.9-self.sample(probe),1.,7.2)
        occlusion=(.55+.45*edge)*np.clip(1.-dark,.24,1.)
        skin*=np.clip(1.-.22*dark,.68,1.)[:,None]
        data=np.column_stack((p*.001,n,warm,edge,np.zeros(len(p)),flex,skin,occlusion))
        mesh.v.append(data)
        mesh.t.append(tri+mesh.n)
        mesh.n+=len(p)

    def nail_plate(self,mesh,colour,tip,tangent,out,r,flex,large=False):
        tangent=normal(tangent)
        across=normal(np.cross(tangent,out))
        out=normal(np.cross(across,tangent))
        # A rounded free edge and a longer crescent-shaped cuticle. Fit
        # every point to the digit using the sculpt's distance field.
        u,v=uvgrid(15,18) if large else uvgrid(9,11)
        side=2.*u-1.
        length=(v-.5)*r*(1.55 if large else 1.46)+side**2*r*(.232-.416*v)
        width=(.746 if large else .634)*r*(1.-.181*(v-.59)**2-.055*ramp(v,.8,1.))
        origin=tip-tangent*r*(.362 if large else .251)
        q=origin+length[...,None]*tangent+(width*side)[...,None]*across
        lo,hi=np.zeros_like(length),np.full_like(length,r*1.76)
        for _ in range(13):
            mid=.5*(lo+hi)
            outer=self.sample(q+mid[...,None]*out)>.0
            lo,hi=np.where(outer,lo,mid),np.where(outer,mid,hi)
        depth=lo+.51+.187*(1.-side**2)+.246*ramp(v,.81,.98)
        depth-=.694*ramp(abs(side),.77,1.)+.695*ramp(-v,-.128,.0)
        plate=q+depth[...,None]*out
        mesh.patch(plate*.001,colour,out=out,uv=coords(u,v),axis=(1.,flex))

    def nail(self,mesh,tint):
        colour=np.array([*np.minimum(1.,tint+[.082,.071,.128]),1.])
        self.nail_plate(mesh,colour,self.thumb_tip,self.thumb_tip-self.thumb_ip,
                        vec(-.578,.621,.717),9.48,-1.,True)
        for tip,previous,r,angle in self.nails:
            tangent=normal(tip-previous)
            out=normal(np.cross(Y,tangent))
            if np.dot(out,tip)<.0:out=-out
            self.nail_plate(mesh,colour,tip,tangent,out,r,ramp(angle,.1,2.13))
