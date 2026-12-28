"""Close-up hands for the first-person cabin. Run from the project root.

python tools/car_hands.py [--check]
Read the driver's palm span, wrist, finger lengths and skin tones from PED4.
Fit a continuous surface over the bent phalanges and palm pads in millimetres,
then emit one mesh for both arms. Positive X is away from the wheel centre,
Y follows the thumb, Z points back to the driver. The shader wraps the fingers
round the varying rim section and articulates the cuffs, elbows and sleeves.
"""
import argparse
import io
import math
import struct
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from skimage.measure import marching_cubes

from moving_mesh import Mesh, OUT, X, Y, Z, coords, colour, normal, uvgrid, vec
from folk_cast import Crowd, OUT as PED4
from folk_details import joint
from folk_lod import simplify

TARGET = OUT/'car_hands.bin'
# Local origin is the centre of the 172 mm rim section.
WRIST = vec(29., -17., 87.)
FOREARM, UPPER = 257., 289.
SKIN, NAIL, KNIT, JACKET, THREAD, DENIM, COAT, BELT = range(8)
ARM, POLO, WATCH, STEEL, DIAL, BUTTON, SHOE, SOLE, TONGUE, TAB = range(8,18)
# PED4 resident 0, dye 4, including the actual left wrist watch colours.
POLO_BLUE, WIND_COAT, CHARCOAL, CUFF = '3e4d67', '7c313e', '36373e', '372a31'
STRAP, CASE = '35272d', 'b9b9b4'


def ramp(v, low, high):
    q = np.clip((v-low)/(high-low),0.,1.)
    return q*q*(3.-2.*q)


def landmarks():
    people = Crowd.load(PED4)
    who = 0
    arm = people.figures[0][who][0][0]
    poses = people.poses[0,who]
    mcp = poses[-1,0,1,:3]
    hinge = joint(poses,16)
    skin = (arm.joint[:,0]==16) & (arm.slot==0)
    x,depth,up = ((arm.xyz[skin]-mcp)*[-1000.,-1000.,1000.]).T
    uv = arm.uv[skin]
    # The thumb has a separate UV island and lies beside the index.
    thumb = ((uv[:,0]>.598)&(uv[:,1]<.549)) | ((uv[:,0]>.721)&(uv[:,1]<.688))
    palm = ((depth>-26.)&(depth<9.)) & ~thumb
    outer = np.percentile(up[palm],[1.,99.])
    width = np.clip((outer[1]-outer[0])/84.,.93,1.055)
    height = abs(mcp[1]-hinge[1])*1000.
    digits = []
    for lo,hi in ((15.,50.),(-11.,14.),(-32.,-12.),(-55.,-33.)):
        band = (depth>13.) & (up>lo) & (up<hi) & ~thumb
        length = depth[band].max()
        thickness = np.ptp(np.percentile(up[band],[4.,96.]))
        digits.append((float(length),float(thickness)))
    assert 85.<height<115. and 57.<digits[0][0]<79. and 40.<digits[3][0]<62.
    layer = int(arm.mat[skin,0][0])
    with Image.open(OUT.parent/'tex/folk_skin.png') as tex:
        size = tex.width//4
        x0,y0 = layer%4*size,layer//4*size
        samples = np.asarray(tex.crop((x0,y0,x0+size,y0+size)))
    ix,iy = (uv*size).astype(int).T
    colours = samples[iy,ix,:3]
    tint = np.percentile(colours,62.,axis=0)/255.
    return digits,width,height/100.,tint+vec(.048,.028,.008)


def smooth_min(a,b,amount):
    delta = np.maximum(0.,amount-abs(a-b))
    return np.minimum(a,b)-.25*delta*delta/amount


class Palm:
    STEP = 1.39
    START = np.array([-52.,-64.,-52.])
    END = np.array([67.,87.,139.])

    def __init__(self):
        # Sparse axes avoid a full 3D vector allocation for every phalanx.
        self.grid = np.ix_(*(np.arange(lo,hi,self.STEP,dtype=np.float32)
                            for lo,hi in zip(self.START,self.END)))
        self.field = 999.

    def oval(self, centre, radii, soften=5., angle=0.):
        x,y,z = [q-c for q,c in zip(self.grid,centre)]
        dx,dz = math.cos(angle)*x-math.sin(angle)*z, math.sin(angle)*x+math.cos(angle)*z
        f = np.sqrt((dx/radii[0])**2+(y/radii[1])**2+(dz/radii[2])**2)-1.
        self.field = smooth_min(self.field,min(radii)*f,soften)

    def bone(self, a, b, r0, r1, soften):
        x,y,z = [q-c for q,c in zip(self.grid,a)]
        u,v,w = np.subtract(b,a)
        t = np.clip((x*u+y*v+z*w)/(u*u+v*v+w*w),0.,1.)
        k = np.sqrt((x-t*u)**2+(y-t*v)**2+(z-t*w)**2)-r0-(r1-r0)*t
        self.field = smooth_min(self.field,k,soften)

    def shape(self, digits, width, length):
        # Wrist and carpus merge into the metacarpal fan. Hollow out the palm
        # rather than making a solid torus, so the thenar pad reads in profile.
        self.oval(WRIST+[.1,.0,6.],(20.1,28.2,34.))
        self.oval([28.,-13.,60.*length],(19.,27.*width,33.),7.,.06)
        self.oval([31.,-7.,41.],(16.3,36.8*width,30.),6.,-.15)
        self.oval([31.,-1.,21.],(15.,42.*width,23.),5.,-.13)
        self.oval([25.,-27.,42.],(12.,15.,32.),5.,.19)
        self.oval([14.,11.,44.],(17.,19.,27.),7.,.63)
        self.oval([29.,-40.,79.],(9.,6.4,11.),3.,.14)
        # Opposition follows the raised pad on the inner lip of the wheel.
        self.bone([15.,17.,49.],[-1.,28.,38.],14.8,13.3,6.1)
        self.bone([-1.,28.,38.],[-15.,38.,30.],13.2,10.9,3.4)
        self.oval([-3.5,33.6,39.],(10.,7.7,10.),2.,.08)
        self.oval([-17.,41.9,31.],(8.9,7.8,8.5),1.9)
        self.bone([-15.,38.,30.],[-23.,44.,21.],11.2,10.5,2.4)
        self.bone([-23.,44.,21.],[-27.,46.,8.5],10.5,9.4,2.1)
        self.nails=[]
        # The four flexed fingers progress independently around the leather.
        # Keep the proximal knuckle slightly fuller than the fingertip.
        for i,((size,thick),level) in enumerate(zip(digits,(30.,9.,-12.,-32.))):
            y = level*width
            r = np.clip(thick*.47,8.2,9.95)*[1.01,1.,1.05,.913][i]
            end = min((size+3.)/29.5-.22,2.18)
            angles = np.array([-.31,.10,.53,.84,1.17,1.49,1.83,2.13])*((end+.31)/2.44)
            widths = r*np.array([1.13,1.09,1.,1.04,.93,.96,.89,.87])
            arc = []
            for t,theta,radius in zip(np.linspace(0.,1.,len(angles)),angles,widths):
                rho = 20.25+radius+.33*np.cos(4.*theta)
                arc.append(vec(rho*math.cos(theta),y*(1.-.025*t)-.7*t,
                               -rho*math.sin(theta)))
            # Independent metacarpal heads and the curved extensor fan.
            self.oval([38.8,y*.96,13.+i*.65],(7.5,9.3,13.6),2.3,-.25)
            self.bone([35.,y*.96,29.],arc[0],r*1.16,widths[0],3.1)
            self.nails.append((arc[-1],arc[-2],widths[-1],angles[-1]))
            for j in range(len(arc)-1):
                self.bone(arc[j],arc[j+1],widths[j],widths[j+1],2.7 if j==0 else .92)
        x,y,z = self.grid
        # The skin over the moving tendons rises a little from the back
        # of the hand. Hollow between each adjacent metacarpal head.
        relief = .0
        for i,level in enumerate((30.,9.,-12.,-32.)):
            path = level*width*(.98-.48*ramp(z,19.,84.))-12.5*ramp(z,24.,80.)
            line = (y-path)/3.45
            relief += .84*np.exp(-line**2)-.73*np.exp(-((y-path-9.4)/3.2)**2)
        self.field -= relief*ramp(x,39.,46.)*ramp(z,7.,19.)*ramp(-z,-86.,-61.)
        socket = 19.6-np.hypot(x,z)
        self.field = -smooth_min(-self.field,-socket,1.7)
        self.field = gaussian_filter(self.field,.48)
        assert all(self.field.take([0,-1],axis=axis).min()>0. for axis in range(3))

    def sample(self,p):
        index = (p-self.START)/self.STEP
        return map_coordinates(self.field,np.moveaxis(index,-1,0),order=1,mode='nearest')

    def surface(self, mesh, tint):
        p,tri,_,_ = marching_cubes(self.field,0.,spacing=(self.STEP,)*3,allow_degenerate=False)
        p = p+self.START
        important = 1.+2.*ramp(p[:,1],26.,48.)
        tri = simplify(p,np.arange(len(p)),tri,12700,importance=important)
        used,ids = np.unique(tri,return_inverse=True)
        tri = ids.reshape(-1,3)
        p = p[used]
        n = normal(np.stack([self.sample(p+v)-self.sample(p-v) for v in (X,Y,Z)],axis=1))
        a,b,c = p[tri].transpose((1,0,2))
        if (np.cross(c-a,b-a)*n[tri].mean(1)).sum()<0.:
            tri = tri[:,::-1]
        x,y,z = p.T
        # The shaft-side pads compress onto the rim. Store a signed flexion
        # mask, with opposite movement on the thumb and on the fingers.
        bend = np.arctan2(-z,x)
        flex = ramp(bend,.1,2.15)*ramp(-z,.0,9.)
        flex -= ramp(-x,-8.,16.)*ramp(z,-14.,.0)*ramp(y,13.,32.)
        contact = np.hypot(x,z)
        edge = ramp(contact,20.,32.)
        knuckle = np.exp(-((z-6.)/13.)**2-((x-40.)/10.)**2)
        thumb = np.exp(-((y-39.)/12.)**2-((x+18.)/14.)**2)
        warm = np.clip(knuckle+.75*thumb+.45*ramp(-z,8.,31.),.0,1.)
        skin = tint*(.994+.027*np.sin(x*.183+y*.101)*np.sin(z*.194-y*.087))[:,None]
        skin += warm[:,None]*[.045,-.024,-.027]
        # Cooler hue along the superficial branching vein, no black ink.
        t = (z-55.)*.052
        branch = np.exp(-((y+7.+t*7.+2.4*np.sin(t+1.))/2.15)**2)
        branch += np.exp(-((y+7.+11.*t**2)/1.64)**2)*ramp(-t,.0,.68)
        skin += (branch*ramp(x,39.,46.)*ramp(z,24.,47.)*ramp(-z,-95.,-76.))[:,None]*[-.047,.001,.012]
        occlusion = .64+.36*edge
        # Approximate local occlusion in the folds between adjacent digits.
        for axis in (X,Y,Z,-X,-Y,-Z):
            shift = normal(n+axis*.82)
            occlusion -= .071*ramp(7.-self.sample(p+shift*7.),1.,6.)
        data = np.column_stack((p*.001,n,warm,edge,np.zeros(len(p)),flex,skin,occlusion))
        mesh.v.append(data)
        mesh.t.append(tri+mesh.n)
        mesh.n += len(p)


    def nail(self,mesh,tint):
        # Fit the nail plate to the actual pad. A thin raised free edge and
        # a recessed cuticle catch the light without intersecting the skin.
        u,v = uvgrid(14,17)
        tangent = normal(vec(-.38,.19,-.896))
        out = normal(vec(-.545,.765,.401))
        across = normal(np.cross(tangent,out))
        out = normal(np.cross(across,tangent))
        side = 2.*u-1.
        length = (v-.5)*14.-side**2*(1.9*v-1.6*(1.-v))
        width = 6.27*(1.-.157*(v-.67)**2)
        origin = vec(-25.,45.,14.)
        q = origin+tangent*length[...,None]+across*(width*side)[...,None]
        lo,hi = np.zeros_like(length),np.full_like(length,20.)
        for _ in range(13):
            mid = (lo+hi)*.5
            outwards = self.sample(q+mid[...,None]*out)>0.
            lo,hi = np.where(outwards,lo,mid),np.where(outwards,mid,hi)
        depth = lo+.58+.264*(1.-side**2)+.34*ramp(v,.79,.97)
        depth -= .78*(ramp(abs(side),.87,1.)+ramp(-v,-.12,.0))
        plate = q+depth[...,None]*out
        colour = np.array([*np.minimum(1.,tint+[.124,.068,.083]),1.])
        mesh.patch(plate*.001,colour,out=out,uv=coords(u,v),axis=(NAIL,-1.))


        # The remaining plates face away from the driver. They become
        # visible through the windscreen during a handover.
        u,v = uvgrid(7,8)
        side=2.*u-1.
        for tip,previous,r,angle in self.nails:
            tangent=normal(tip-previous)
            across=Y
            out=normal(np.cross(across,tangent))
            if np.dot(out,tip)<0.:out=-out
            ext=((v-.51)*1.48-.18*side**2*(2.*v-1.))*r
            q=tip-.07*r*tangent+ext[...,None]*tangent+(.59*r*side)[...,None]*across
            a,b=np.zeros(q.shape[:2]),np.full(q.shape[:2],r*1.7)
            for _ in range(10):
                mid=.5*(a+b)
                outside=self.sample(q+mid[...,None]*out)>.0
                a,b=np.where(outside,a,mid),np.where(outside,mid,b)
            plate=q+(a+.54-.46*side**4)[...,None]*out
            mesh.patch(plate*.001,colour,out=out,uv=coords(u,v),axis=(NAIL,ramp(angle,.1,2.15)))


def apparel(m, profile, tone, slot):
    """Sewn or bare cross sections, measured from wrist towards shoulder."""
    count = 48 if slot in (ARM, JACKET) else 40
    u,v = uvgrid(count,len(profile)-1)
    theta = u*math.tau
    distance,rx,ry = np.array(profile,float).T[:,:,None]
    t = theta
    d = distance
    scale = np.ones_like(u+v)
    z = np.broadcast_to(d,scale.shape).copy()
    x0,y0 = np.zeros_like(z),np.zeros_like(z)
    ao = np.ones_like(z)
    if slot==ARM:
        # Extensors, the radial prominence and the two flexor masses have
        # different paths to the elbow. This avoids a rotationally symmetric
        # forearm when the hand turns to feed the rim.
        twist = ramp(d,15.,236.)
        def ridge(angle,radius):
            return np.exp(-(2.*np.sin((t-angle)*.5)/radius)**2)
        scale += (.053*ridge(1.11-.64*twist,.31)
                  +.034*ridge(-1.07-.38*twist,.36)
                  -.021*ridge(.17-.71*twist,.148)
                  +.041*ridge(2.61+.28*twist,.61))*np.sin(twist*np.pi)
        scale += .019*ridge(1.36,.27)*np.exp(-((d-25.)/18.)**2)
        scale += (.075*ridge(-1.17,.54)-.041*ridge(1.51,.44))*np.exp(-((d-260.)/22.)**2)
        x0 += 3.2*np.sin(twist*np.pi)
        y0 -= 2.4*np.sin(twist*np.pi)
        ao -= .29*ramp(d,321.,344.)
    elif slot==JACKET or slot==POLO:
        # Oblique folds gather against the knit and compress in the bend.
        cold=slot==JACKET
        amount=.041 if cold else .03
        ripple=np.sin(t*4.+d*.057+.72*np.sin(2.*t))*.56+.41*np.cos(t*2.-d*.074)
        scale += amount*ripple
        seams=np.exp(-(np.sin(t-.36)*13.)**2)
        scale -= .031*seams
        ao -= .172*seams
        if cold:
            for at,skew,phase,deep in ((69.,8.,.3,.062),(91.,-11.,1.4,.045),
                                      (178.,15.,-.2,.051),(218.,17.,1.1,.084),
                                      (239.,-11.,.7,.074),(276.,12.,.9,.091),
                                      (304.,18.,2.8,.062),(427.,12.,1.1,.033)):
                line=d-at-skew*np.cos(t+phase)
                side=.65+.35*np.sin(t+phase)
                crease=np.exp(-(line/5.6)**2)
                scale += deep*side*(.56*np.exp(-((line-9.4)/7.6)**2)-crease)
                ao -= .227*crease*side
            ao -= .27*ramp(-d,-56.,-32.)
        else:
            z += 8.*np.cos(t+.25)*ramp(-d,-398.,-336.)
            ao -= .177*np.exp(-((d-355.)/3.)**2)
            scale += .026*np.cos(5.*t+.76)*np.exp(-((d-374.)/42.)**2)
        ao -= .09*ramp(d,494.,560.)
    elif slot==KNIT:
        scale += .009*np.cos(t*20.)
        ao -= .24*ramp(d,24.,39.)
    x=x0+rx*np.cos(t)*scale
    y=y0+ry*np.sin(t)*scale
    rgb=colour(tone)[:3] if isinstance(tone,str) else np.asarray(tone)
    col=np.broadcast_to(np.r_[rgb,1.],(*ao.shape,4)).copy()
    col[...,3]=np.clip(ao,.23,1.)
    if slot==ARM:
        # Faint suntan, veins and the shadow from the wrist seam.
        shift=t-1.6-.29*np.sin(.037*d)-.11*np.cos(.091*d)
        vein=np.exp(-(shift/.052)**2)*ramp(d,30.,64.)*ramp(-d,-189.,-153.)
        col[...,:3]+=vein[...,None]*[-.047,.001,.012]
        col[...,:3]*=1.-.064*ramp(d,64.,286.)[...,None]
        col[...,:3]+=np.exp(-((d-257.)/27.)**2)[...,None]*[.014,-.012,-.018]
    m.patch(coords(x,y,z)*.001,col,out=coords(x,y,.0),seam=True,
            uv=coords(u,z*.001),axis=(slot,0.))


def watch(m):
    # The driver's leather wristband runs around the radial styloid on
    # the anatomical left arm. The hour/minute hands read the city's clock.
    apparel(m, [(23.,22.,28.),(23.4,24.38,30.77),(24.,24.75,31.26),
                (25.,24.81,31.32),(35.2,25.79,31.68),(36.1,25.64,31.59),
                (36.8,25.28,31.33),(37.,22.,28.)],STRAP,WATCH)
    angle=1.384
    face=normal(vec(math.cos(angle),math.sin(angle),-.061))
    x=normal(np.cross(Z,face))
    y=np.cross(face,x)
    centre=vec(4.5,30.74,30.)
    # A shallow case, separate rim inset, crystal, strap pins and winder.
    rows=np.array([(15.4,-3.6),(16.7,-2.9),(17.3,-1.7),(17.3,1.9),
                   (16.98,2.4),(17.2,2.9),(17.,3.42),(16.46,3.98),
                   (15.64,4.12),(15.12,3.72),(14.94,3.13)],float)
    u,v=uvgrid(56,len(rows)-1)
    radial=np.cos(u*math.tau)[...,None]*x+np.sin(u*math.tau)[...,None]*y
    crown=centre+radial*rows[:,0,None,None]+face*rows[:,1,None,None]
    m.patch(crown*.001,colour(CASE),out=radial,seam=True,uv=coords(u,v),axis=(STEEL,0.))
    u,v=uvgrid(56,4)
    disc=centre+radial*(v*15.25)[...,None]+face*(3.92-.46*v*v)[...,None]
    uv=coords(np.cos(u*math.tau)*v,np.sin(u*math.tau)*v)
    m.patch(disc*.001,colour(STRAP),out=face,seam=True,uv=uv,axis=(DIAL,0.))
    m.joint=(STEEL,0.)
    for sign in (-1,1):
        for ear in (-1,1):
            line=[centre+sign*x*12.+ear*y*8.,
                  centre+sign*x*16.+ear*y*8.-3.*face,
                  centre+sign*x*19.+ear*y*8.-6.*face]
            m.tube(np.array(line)*.001,[.0015,.00134,.0011],colour(CASE),9,caps=True)
    m.tube(np.array([centre+16.9*y,centre+19.2*y])*.001,.00176,colour('8c8784'),15,caps=True)
    m.joint=(0,0)


def sleeve(m,tint):
    # The short-sleeve outfit uses the anatomically continuous arm under
    # its opening. The second sleeve is selected by the same season as PED4.
    apparel(m,[(3.,17.,24.),(5.,19.46,27.),(9.,20.,27.82),(13.,20.82,28.5),
               (18.,22.2,29.3),(24.,22.91,29.6),(31.,23.07,29.55),
               (37.,24.36,30.15),(43.,24.6,30.66),(54.,25.67,31.12),
               (67.,27.,32.12),(83.,29.03,34.),(101.,31.46,36.03),
               (118.,33.96,38.64),(132.,35.27,40.5),(147.,37.14,42.22),
               (162.,38.46,43.25),(178.,39.01,43.7),(192.,39.72,43.53),
               (206.,39.61,42.9),(222.,39.78,41.65),(235.,39.,40.88),
               (246.,38.5,40.),(253.,38.1,39.86),(258.,38.4,40.42),
               (264.,38.2,40.3),(273.,38.,41.),(282.,38.4,42.4),
               (291.,39.9,43.7),(305.,42.1,45.2),(321.,44.2,46.6),
               (344.,46.1,48.8),(361.,48.5,50.),(380.,48.,48.7)],tint,ARM)
    apparel(m,[(343.,40.,43.),(336.,44.,47.),(333.,47.,50.),(333.,51.,54.),
               (334.,53.,56.),(336.,54.,57.),(339.,54.3,56.9),(344.,54.,57.),
               (347.,53.7,56.6),(350.,54.2,57.),(353.,54.5,57.4),
               (355.,54.,57.),(358.,54.5,57.6),(371.,55.,58.2),
               (393.,57.,60.),(411.,58.,61.),(438.,60.,63.),(465.,62.,65.),
               (487.,64.,66.),(511.,65.,67.),(533.,63.,65.),
               (550.,59.,60.),(568.,45.,46.),(579.,29.,30.),(586.,1.,1.)],POLO_BLUE,POLO)
    watch(m)
    apparel(m,[(16.,15.,20.),(9.,17.,22.),(7.,20.,26.),(8.,23.,29.),
               (9.4,25.,31.),(13.,25.7,31.1),(17.,25.,30.6),(26.,27.,32.),
               (38.,30.,34.),(48.,30.,35.)],CUFF,KNIT)
    apparel(m,[(11.6,25.9,31.3),(13.,26.1,31.6),(14.,26.,31.3)],'65505a',THREAD)
    points=np.array([(33.,26.,31.),(32.,29.,35.),(33.5,33.,39.),(38.,34.,40.),
                     (43.,35.,41.),(47.,35.5,41.),(53.,35.,41.5),(62.,35.,42.2),
                     (73.,36.,43.),(87.,39.,45.),(101.,42.,48.),(113.,43.,47.),
                     (126.,45.,49.),(153.,46.,52.),(164.,48.,52.),(187.,50.,54.),
                     (199.,50.,53.),(206.,48.,51.),(220.,53.,56.),(232.,55.,56.),
                     (244.,53.,57.),(257.,55.,58.),(268.,54.,58.),(281.,56.,58.),
                     (298.,56.,59.),(316.,58.,60.),(342.,60.,63.),(366.,62.,65.),
                     (387.,63.,66.),(416.,66.,66.),(454.,68.,71.),(483.,72.,74.),
                     (508.,74.,75.),(530.,71.,72.),(545.,66.,67.),(563.,53.,54.),
                     (579.,36.,37.),(588.,.8,.8)],float)
    samples=np.sort(np.r_[points[:,0],np.arange(57.5,319.,5.)])
    rows=np.column_stack([samples,*[np.interp(samples,points[:,0],a) for a in points.T[1:]]])
    apparel(m,rows,WIND_COAT,JACKET)



def jacket(m):
    """Continue the sleeves down to the lap, immediately in front of the seat."""
    # The upper surface closes below the player's line of sight. Even the
    # widest lens can see the belt only when the camera is angled downwards.
    rows = np.array([
        [736,131,69,34],[753,148,80,34],[769,153,87,35],[777,159,91,36],
        [786,161,96,36],[796,158,96,36],[807,161,102,36],[823,163,105,36],
        [836,164,101,36],[848,163,100,36],[868,162,100,36],[885,165,101,36],
        [895,166,99,36],[907,167,101,36],[926,170,102,37],[943,172,102,38],
        [966,175,102,39],[984,178,101,40],[1000,183,100,41],
        [1016,190,106,42],[1032,191,100,44],[1044,188,97,47],
        [1055,175,94,49],[1063,159,92,51],[1070,134,86,54],
        [1076,117,80,57],[1080,100,78,58],[1087,84,71,58],
        [1092,69,67,58],[1097,1,1,58]
    ],float)
    def shell(y,theta):
        rx,rz,z0 = (np.interp(y,rows[:,0],section) for section in rows.T[1:])
        t = np.sin(theta)
        # A few irregular folds gather against the waistband.
        wave = np.sin(2.*theta+.081*y)*np.sin(.145*y+.34*np.cos(theta))
        r = 1.+(.014+.013*ramp(-y,-914.,-820.))*wave
        r -= (.045*np.exp(-((y-819.+17.*np.sin(theta*3.1))/7.)**2)
             +.039*np.exp(-((y-846.-21.*np.sin(theta*1.78))/9.)**2)
             +.022*np.exp(-((y-916.+18.*np.sin(theta*2.7))/13.)**2))*np.cos(theta)**2
        # The belt presses diagonally against the seated driver's chest.
        r -= .031*np.exp(-((rx*t+.824*(y-901.))/24.)**2)*ramp(np.cos(theta),.0,.4)
        x = r*rx*t
        z = z0-r*rz*np.cos(theta)
        return coords(-378.+x,y,z)*.001

    h=np.sort(np.r_[rows[:,0],np.arange(784.,1000.,5.4)])[:,None]
    u,v = uvgrid(72,len(h)-1)
    theta = (u-.5)*math.tau
    out = coords(np.sin(theta),.0,-np.cos(theta))
    m.patch(shell(h,theta),colour(POLO_BLUE),out=out,seam=True,uv=coords(u,h*.001),axis=(COAT,0.))

    # Shirt placket with two pierced shell buttons. Hidden under the coat.
    m.joint=(BUTTON,0.)
    for at in [1017.,1055.]:
        u,v=uvgrid(24,5)
        origin=shell(np.array(at),np.array(.0))
        rings=np.array([[4.7,.0],[4.9,1.3],[4.8,2.1],[4.1,2.5],[3.3,1.8],[.0,1.8]])
        r,z=rings.T[:,:,None]
        p=origin+coords(r*np.sin(u*math.tau),r*np.cos(u*math.tau),-z)*.001
        m.patch(p,colour('c3bfad'),out=-Z,seam=True,
                uv=coords((p[...,0]+.378)*200.,(p[...,1]-at*.001)*200.))
    m.joint=(0,0)

    # From the driver's left shoulder to the inboard buckle. A shallow
    # crown and two narrow hems catch oblique light without an extra pass.
    u,v = uvgrid(10,68)
    offset = (u-.5)*43.
    y = 1062.-323.*v-.655*offset*(.19+.81*ramp(v,.0,.080))
    x = -132.+267.*v-.744*offset
    rx = np.interp(y,rows[:,0],rows[:,1])
    angle = np.arcsin(np.clip(x/rx,-.997,.997))
    strap = shell(y,angle)
    facing = coords(np.sin(angle),.0,-np.cos(angle))
    depth = .0054+.0014*np.sin(u*np.pi)
    depth = (depth+.0015*(1.-ramp(v,.03,.096)))*ramp(1.-v,.0,.070)
    strap += facing*depth[...,None]
    # Fold the belt over the shoulder and back into the outer seat bolster.
    # Join the rows before making normals so the weave stays continuous.
    t = np.linspace(1.,.0,13)[:-1,None,None]
    start = strap[:1]
    arch = start + vec(-.006,.032,.019)
    anchor = coords(-.531-.001*offset[:1],1.085,.106)
    bend = (1.-t)**2*start+2.*t*(1.-t)*arch+t*t*anchor
    strap = np.vstack((bend,strap))
    u,v = uvgrid(10,len(strap)-1)
    m.patch(strap,colour('252b31'),out=-Z,uv=coords(u,v),axis=(BELT,0.))


def trousers():
    """Lap, knees and shins in the existing left seat's local footwell."""
    m = Mesh()
    # Longitudinal coordinate, distance from centre, height and transverse
    # radii. Round the knees before the low edge of the steering wheel.
    profile = np.array([
        [106,73,735,52,54],[79,76,749,77,79],[32,78,750,83,85],
        [-13,81,750,84,86],[-64,86,749,82,84],[-102,96,747,80,82],
        [-129,103,746,76,77],[-157,107,744,73,74],[-182,111,743,68,72],
        [-204,114,742,68,68],[-219,117,741,66,68],[-230,118,739,67,69],
        [-243,119,736,66,67],[-256,120,730,64,67],[-267,121,722,61,65],
        [-278,122,711,60,62],[-289,122,695,59,61],[-297,122,677,58,56],
        [-306,122,661,57,56],[-319,122,641,58,55],[-333,121,621,55,54],
        [-356,120,598,55,54],[-396,118,553,53,53],[-438,116,501,53,51],
        [-454,116,484,53,52],[-479,115,465,52,49],
        [-493,114,453,54,51],[-499,114,448,53,49],[-503,114,444,47,45],
        [-511,115,441,50,48],[-519,115,438,53,50],[-522,115,435,49,47]
    ],float)
    # Interpolate centreline and radius without flattening the kneecap.
    from scipy.interpolate import PchipInterpolator
    lengths=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(profile[:,:3],axis=0),axis=-1))]
    cuts=np.linspace(0.,lengths[-1],87)
    sweep=PchipInterpolator(lengths,profile,axis=0)(cuts)
    z,offset,height,radius,thick = sweep.T
    u,_ = uvgrid(46,len(sweep)-1)
    theta = u*math.tau
    for side in (-1,1):
        # A seated thigh broadens against the cushion, narrowing through
        # the denim stretched over the patella. The inner leg self-shadows.
        centre = coords(-378.+offset*side,height,z)
        centre[:,0] += 3.*np.sin(cuts*.011+side*.4)
        if side>0:
            centre[:,2] -= 18.*ramp(-z,260.,490.)
            centre[:,1] -= 6.*ramp(-z,80.,229.)
        tangent = normal(np.gradient(centre,axis=0))
        up = normal(np.cross(X,tangent))
        lateral = normal(np.cross(tangent,up))
        around = np.cos(theta)[...,None]*lateral[:,None,:]+np.sin(theta)[...,None]*up[:,None,:]
        p = lateral[:,None,:]*(np.cos(theta)*radius[:,None])[...,None]
        p += up[:,None,:]*(np.sin(theta)*thick[:,None])[...,None]
        v=cuts[:,None]*.001
        bend=ramp(cuts[:,None],280.,386.)*(1.-ramp(cuts[:,None],485.,620.))
        flare=ramp(cuts[:,None],42.,98.)*(1.-ramp(cuts[:,None],267.,311.))
        folds=.016*np.sin(theta*3.+cuts[:,None]*.083+side)
        folds+=.012*np.cos(theta*5.+v*176.)
        light=np.ones_like(folds)
        for offset_,a,w,strength in ((132.,.58,7.,.044),(168.,-.37,8.,.046),
                                     (239.,.61,7.,.029),(305.,.41,6.,.052),
                                     (343.,-.32,5.,.04),(390.,.55,7.,.056),
                                     (441.,-.42,8.,.078),(479.,.68,6.,.064),
                                     (627.,.14,8.,.053)):
            delta=cuts[:,None]-offset_-side*64.*a*np.cos(theta)-6.4*np.sin(theta*3.+side)
            weight=.58+.42*np.cos(theta-side-a*4.)
            crease=np.exp(-(delta/w)**2)
            folds+=strength*weight*(.67*np.exp(-((delta-10.)/w)**2)-crease)
            light-=.21*weight*crease
        p*= (1.+folds+.047*flare+.037*bend*np.cos(theta)**2)[...,None]
        p[...,1]+=3.8*bend*np.sin(theta)**3
        p[...,1]+=12.3*flare*np.minimum(.0,np.sin(theta))**4
        light*=.91+.09*np.sin(theta)
        light*=1.-.21*np.maximum(.0,-side*np.cos(theta))*ramp(-v,-.28,-.11)
        light*=.83+.17*ramp(v,.08,.23)
        rgb=colour(CHARCOAL)
        col=np.broadcast_to(rgb,(*light.shape,4)).copy()
        col[...,3]=light
        p = (centre[:,None,:]+p)*.001
        m.patch(p,col,out=around,seam=True,uv=coords(u,v),axis=(DENIM,side))
        # Trouser topstitching and a brass rivet at the top corner.
        ridge=(.38 if side>0. else np.pi-.38)
        pick=round(ridge/(2.*np.pi)*(p.shape[1]-1))
        m.joint=(TAB,side)
        m.tube(p[:,pick]+.00034*around[:,pick],.00086,colour('565253'),5)
        m.ellipsoid(p[17,pick]+.00052*around[17,pick],(.0028,.0028,.003),
                    colour('836248'),10,5)
        shoe(m,side)
    m.joint=(0,0)
    jacket(m)
    return m


def shoe(m,side):
    rows=np.array([
        [439.,16.,14.],[445.,28.,43.],[453.,38.,71.],[471.,42.,84.],
        [488.,43.,92.],[508.,42.,93.],[530.,42.,89.],[554.,42.,74.],
        [576.,45.,67.],[600.,47.,59.],[620.,47.,53.],[637.,44.,48.],
        [649.,36.,41.],[657.,24.,34.],[662.,6.,22.]])
    z,w,h=rows.T[:,:,None]
    u,v=uvgrid(22,len(rows)-1)
    theta=u*math.tau
    x0=-378.+side*115.+side*(z-500.)*.045
    z=z+(18. if side>0 else .0)
    x=x0+w*np.cos(theta)
    y=391.+(np.sin(theta)*.5+.5)*h
    p=coords(x,y,-z)*.001
    out=coords(np.cos(theta),np.sin(theta),.0)
    m.patch(p,colour('322c2c'),out=out,seam=True,axis=(SHOE,side))
    y=387.+np.sin(theta)*10.7
    p=coords(x0+(w+1.6)*np.cos(theta),y,-z)*.001
    m.patch(p,colour('201e1e'),out=out,seam=True,axis=(SOLE,side))
    m.joint=(TONGUE,side)
    for i in range(6,10):
        edge=np.linspace(-.71,.71,9)
        x=x0[i]+w[i]*edge
        y=392.+(.5+.5*np.sqrt(1.-edge*edge))*h[i]
        m.tube(coords(x,y,-z[i]+5.*edge*(-1.)**i)*.001,.00135,colour('524747'),5)


def assemble():
    digits,width,length,tint = landmarks()
    mesh = Mesh()
    palm = Palm()
    palm.shape(digits,width,length)
    palm.surface(mesh,tint)
    palm.nail(mesh,tint)
    sleeve(mesh,tint)
    stream = io.BytesIO()
    stream.write(struct.pack('<4s5f',b'HND2',*(WRIST*.001),FOREARM*.001,UPPER*.001))
    vertices,triangles = mesh.save(stream)
    trousers().save(stream)
    print('Arm with fitted grip:',vertices,'vertices,',triangles,'triangles,',
          len(stream.getvalue()),'bytes')
    v,t = mesh.arrays()
    assert vertices<23000 and triangles<39000 and np.isfinite(v).all()
    dst = v[(v[:,8]==SKIN)&(v[:,2]<.045),:3]
    assert len(dst)>1000 and np.linalg.norm(dst[:,[0,2]],axis=1).min()>.018
    # Sample contact on each of the four phalange chains, in the thumb web
    # and on the metacarpal pad. A bad fit shows before a GPU capture.
    for y in (30.,9.,-12.,-32.):
        ring = dst[(abs(dst[:,1]*1000-y*width)<5.) & (dst[:,2]<-.004)]
        assert len(ring)>6 and np.linalg.norm(ring[:,[0,2]],axis=1).min()<.022
    return stream.getvalue()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check',action='store_true')
    raw = assemble()
    if parser.parse_args().check:
        if TARGET.read_bytes()!=raw:
            raise SystemExit('Regenerate data/car_hands.bin with tools/car_hands.py')
    else:
        tmp = TARGET.with_suffix('.hands.tmp')
        tmp.write_bytes(raw)
        tmp.replace(TARGET)


if __name__=='__main__':
    main()



