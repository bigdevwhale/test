"""Anatomical head surfaces fitted to the eight original faces.

Landmarks are measured on two square 627-unit contact sheets. The generator
uses mm above the chin, then returns metres in the coordinate system of gait.
The UV map ends at the temples. The nape and ears use the skin dye.
"""
from moving_mesh import *
from scipy.interpolate import PchipInterpolator

# left and right pupil (x), eye line, centre nostril (x,y), lip seam (x,y),
# chin (x,y), hairline, breadth factor, jaw factor, nose projection, brow relief
FITS=[
 (125.5,198.,133.6,162,187.7,163,218.,162,272.,58.,  1.,1.014,.96,.96),
 (433.,511.2,129.6,474,179.,475,210.,474,271.,52.,1.041,1.08,1.07,1.15),
 (125.5,203.5,440.3,164,493.,164,525.,163,581.,345.,1.065,1.03,1.09,1.22),
 (436.,515.,435.6,477,492.,478,526.,476,583.,372.,.964,.969,1.05,.94),
 (123.,198.6,133.7,161,190.5,161,221.,161,271.,41.,.975,.965,.91,.78),
 (437.,512.,131.9,475,184.1,476,214.,476,272.,48.,1.028,.989,.97,.807),
 (124.,203.,446.,164,501.4,164,534.,164,587.,358.,.962,.948,.94,.76),
 (437.,515.,448.6,477,504.2,477,536.,477,586.,364.,.94,.941,.92,.79)
]

def profile(index):
    width,jaw=FITS[index][10:12]
    # height, half breadth, depth radius and centre relative to ear canal
    p=np.asarray([[0,3.8,5.9,71.9],[2,17.,18.,62.8],[5,25.,33.,52.8],
                  [11,37.,47.,41.9],[19,46.,56.,33.7],[29,54.,65.,24.4],
                  [43,59.,75.5,16.3],[57,63.,80.,12.8],[71,66.,85.,9.2],
                  [86,69.6,89.,6.4],[99,71.5,91.,6.3],[113,71.,93.,4.7],
                  [129,70.6,93.4,6.6],[143,71.,94.,6.5],[158,71.8,94.,5.6],
                  [178,70.,92.,4.6],[194,65.,85.,3.],[211,56.,72.,.2],
                  [224,39.,51.,-.9],[231,23.,31.,-.7],[234,1.,1.,-.7]],float)
    p[:,1]*=1.016*width*(1.+(jaw-1.)*np.exp(-((p[:,0]-33.)/35.)**2))
    p*=.001
    p[:,0]+=1.525
    return PchipInterpolator(p[:,0],p[:,1:],axis=0)

def relief(x,y,i):
    a=abs(x)*1000.
    h=(y-1.525)*1000.
    nose,brow=FITS[i][-2:]
    def bump(u,v,w,d):return np.exp(-((a-u)/w)**2-((h-v)/d)**2)
    # Cheekbone, infraorbital rim, temporal fossa and zygomatic arch.
    z=4.5*bump(41,88,22,17)+2.4*bump(32,99,19,7)-2.*bump(53,61,14,26)
    z-=1.4*bump(61,124,11,18)
    z+=2.*bump(42,38,19,21)
    # Recessed orbital bowl, cornea, lids following the surface of an eyeball.
    z+=5.1*brow*bump(28,130,24,9)+2.6*brow*bump(9,126,15,12)
    z-=8.3*bump(29,114,19,12)
    z+=5.5*bump(30.8,113.2,10.6,7.3)
    lid=np.sqrt(np.clip(1.-((a-30.8)/14.8)**2,0.,1.))
    z+=1.3*bump(31,113.+5.1*lid,14.4,2.)
    z-=.84*bump(31,114.6+7.5*lid,13.,1.7)
    z+=.95*bump(30.5,113.5-4.9*lid,13.,1.5)
    # Bridge, tip, nasal wings and the two nostrils, with a steep underside.
    z+=nose*(12.*bump(0,98,9.5,23)+5.5*bump(0,85,11,16))
    z+=nose*(16.1*bump(0,79.7,10.8,8.6)+8.7*bump(12.,74.,6.2,6.6))
    z-=3.7*bump(8.8,70.4,3.8,2.1)+1.2*bump(17.5,73.6,2.6,6.)
    z+=3.8*bump(.0,70.,3.8,3.8)-1.4*bump(0.,66.5,10.,2.6)
    # Philtrum, upper and lower lip volumes, smile creases and chin pad.
    z+=5.9*bump(0,57.,31.,18.)+.83*bump(3.2,61.3,1.8,5.9)
    line=47.8+.54*np.exp(-((a-5.)/4.)**2)-.35*(a/25.)**2
    z+=3.*bump(3.,line+2.6,16.8,3.1)+4.4*bump(0.,line-3.4,18.,3.9)
    z-=1.4*bump(0,line,21,1.4)+2.*bump(24,47.3,5.,4.6)
    z-=(1.34 if i in (1,2,5) else .58)*bump(17.+.48*(71.-h),61,2.4,15.)
    z+=2.*bump(0,43.,23.,9.)-1.3*bump(0,33.,19.,4.4)+4.1*bump(0,19.,22.,11.)
    return z*.001

def surface(i,hi,outline):
    # Concentrate samples in the facial area. The last column closes at the nape.
    if hi:
        front=np.linspace(-.97,.97,69)
        angles=np.r_[np.linspace(-math.pi,-.97,16)[:-1],front,np.linspace(.97,math.pi,16)[1:]]
        levels=np.r_[0,2,5,8,11,15,19,23,27,31,34,np.arange(36,87,1.6),90,94,98,101,
                     np.arange(103,125,1.6),127,130,134,139,145,153,163,175,186,197,208,218,225,230,233,234]
    else:
        angles=np.linspace(-math.pi,math.pi,25)
        levels=np.array([0,5,16,30,44,55,66,73,80,87,97,107,114,121,130,144,167,185,203,222,234])
    theta=angles[None,:]
    y=1.525+.001*levels[:,None]
    w,d,c=np.moveaxis(outline(y),-1,0)
    x=w*np.sin(theta)
    cs=np.cos(theta)
    power=2.+.42*np.exp(-((levels[:,None]-97.)/72.)**2)
    front_z=np.clip(1.-abs(x/w)**power,0.,1.)**(1./power)
    z=c+np.where(cs>0.,front_z,cs)*d
    z+=relief(x,y,i)*np.clip(cs*2.,0.,1.)
    # Lift the jaw as it approaches the ramus while retaining a defined chin.
    # A shallow arch at the underside of the jaw. Lifting the whole lower
    # ring on the sides would turn a human chin into a sharp triangular point.
    rising=np.clip(1.-levels[:,None]/82.,0.,1.)
    behind=np.maximum(0.,.34-cs)
    yy=y+(.006*(1.-cs)+.029*behind**1.55)*rising**1.41
    yy+=.0032*rising*rising
    # Submental transition to the underside of the mandible.
    z-=.0105*(1.-np.maximum(cs,-.14))*rising**3
    p=coords(x,yy,z)
    a,b,eye,bridge,base,mouth,line,chin,tip,hair=FITS[i][:10]
    center=.5*(a+b)
    uc=PchipInterpolator([0.,48.,70.,113.,174.,234.],[chin,mouth,bridge,center,center,center])(levels)
    vv=PchipInterpolator([0.,10.,48.,70.,113.,132.,171.,234.],
                         [tip-1.,tip-11.,line,base,eye,eye-22.,hair+2.,hair-45.])(levels)
    half=(b-a)*.5
    # Match the pupils exactly. Compress the flanks to retain skin at the ear.
    hor=x/.0308*half
    hor*=1.-.071*np.minimum(1.,np.maximum(abs(x)-.038,0.)/.026)
    u=uc[:,None]+hor
    # Bend the map away from the original hair at the temples. All actual
    # hair is separate geometry using the local hairstyle colour.
    cap=np.clip((levels[:,None]-129.)/30.,0.,1.)
    u=uc[:,None]+hor*(1.-cap*.143)
    v=vv[:,None]
    v=np.maximum(v,hair+8.+(hor*.013)**4*27.)
    uv=coords(np.clip(u,center-80.,center+80.),v)/627.
    normals=coords(np.sin(theta),0*y,cs)
    shade=1.-.23*np.exp(-((yy-1.533)/.017)**2)-.12*np.exp(-((yy-1.716)/.029)**2)
    return p,uv,normals,shade
