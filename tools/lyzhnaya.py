"""Ski jumping hill, spring and the Yunost sports ground on Lyzhnaya.

The axes of the two lower jumps and the position of the overgrown K75 run
use an overhead view as well as the two ski corridors in OSM. This is the
summer layout before the K29 closure, not a reconstruction of construction
works. Ramp heights and the profile through the bowls are estimates.
"""
import math
import numpy as np
from kamyshla import poly_at,local

# Start of inrun, lip of table, descent length, flat runout, two heights,
# inrun and landing widths, rise of steel structure over ground at top.
JUMPS=[
    (75,-279.43,-262.44,-358.65,-229.48,111.,31.3,46.21,12.58,4.84,16.3,32.8),
    (48,-367.9,-150.13,-420.76,-118.64,68.53,20.,27.23,6.36,4.29,11.38,23.12),
    (29,-405.74,-147.22,-452.97,-126.44,42.31,17.,18.63,7.37,3.83,8.52,11.45)
]
STADE=(-769.8,53.15,.114)
CENTRE=(-632.16,-66.416,-.217)
NORTH=(-754.98,-56.356,.109)
SPRING=(-615.9,-228.66)
CAMPUS={89069071,89069062,303905747,88291366,88291392}
PATHS=[
    ('ski_out',3.3,'dirt',[(-554,-42),(-528,-55),(-517,-63),(-531,-119),(-545,-152),
                           (-541,-176),(-543,-208),(-526,-231),(-509,-238)]),
    ('ski_access',2.55,'dirt',[(-598,-155),(-576,-154),(-542,-152),(-505,-167),(-443,-183),
                             (-387,-197),(-361,-211),(-325,-226),(-289,-240),(-274,-260)]),
    ('jump_hill',1.8,'dirt',[(-507,-60),(-490,-63),(-434,-91),(-418,-95),
                            (-387,-117),(-362,-138),(-354,-149)]),
    ('spring_fork',1.87,'stone',[(-605,-186),(-609,-201),(-613,-216),(-615,-223.1)]),
    ('spring',3.8,'stone',[(-627,-227),(-622,-228),(-616,-230)]),
    ('campus',3.16,'stone',[(-879.6,-14.5),(-864.72,-15.27),(-847.7,-23.9),(-825.6,-36.74),(-813,-35),(-789,-39),(-744,-33),(-699,-14),(-667,-4)]),
    ('campus_side',2.48,'stone',[(-720,-17),(-714,1),(-719,79),(-700,107)]),
    ('pitch_approach',2.25,'stone',[(-858,-46),(-856,-30),(-828,-29),(-803,-43),(-799,-95)]),
    ('southwest_stand',2.5,'stone',[(-811,101),(-820,122),(-816,144),(-784,156),(-735,135),(-693,109)])
]

def ellipse(x,z,rx,rz,a=0.):
    return [(x+rx*math.cos(t)*math.cos(a)-rz*math.sin(t)*math.sin(a),
             z+rx*math.cos(t)*math.sin(a)+rz*math.sin(t)*math.cos(a))
             for t in np.linspace(0,math.tau,61)]

def xy(q,u,v=0.):
    _,x,z,a,b,*_=q
    l=math.hypot(a-x,b-z)
    return (x+((a-x)*u-(b-z)*v)/l,z+((b-z)*u+(a-x)*v)/l)

def clearings():
    out=[poly_at(*STADE[:2],55.,82.,STADE[2]),poly_at(-750.,-69.,40.,55.,.114),
         poly_at(-825.,-82.,50.,32.,.115),poly_at(-855.,23.4,17.,42.,.125),ellipse(*SPRING,9.,6.57,-.32)]
    for q in JUMPS:
        _,x,z,a,b,desc,run,_,_,inner,outer,_=q
        h=math.hypot(a-x,b-z)
        end=h+desc+run
        widths=[(-4.,5.2),(h,5.51),(h+desc*.57,outer*.5+3.9),(end,outer*.5+5.33)]
        out.append([xy(q,u,-v) for u,v in widths]+[xy(q,u,v) for u,v in reversed(widths)])
    return out

def grade(gx,gz,hgt,stone,paved,dirt,mask,x0,z0):
    area=np.s_[int((-335-z0)/2):int((205-z0)/2),int((-938-x0)/2):int((-206-x0)/2)]
    x,z,h=gx[area],gz[area],hgt[area]
    def blend(height,k):
        k=np.clip(k,0,1)
        h[:]=h+(height-h)*k*k*(3.-2*k)
    def pad(cx,cz,rx,rz,a,y,fall):
        u,v=local(x,z,cx,cz,a)
        delta=np.hypot(np.maximum(abs(u)-rx,0.),np.maximum(abs(v)-rz,0.))
        blend(y,1.-delta/fall)
    # Continuous grades at the three main buildings and the ends of the stands.
    pad(-855.8,3.8,12.41,13.4,.15,17.92,9.23)
    pad(-857,40.5,13,22,.114,17.28,12.)
    pad(-754.98,-56.36,33.4,19.,.109,19.37,15.)
    pad(-748,-104.5,32.4,15.38,.096,19.745,10.43)
    pad(-851.2,-70.34,25.25,24.8,.103,19.957,11.)
    pad(-803.4,-88.,12.11,21.64,.109,19.93,8.6)
    u,v=local(x,z,*STADE)
    r=np.hypot(u,np.maximum(abs(v)-44.5,0.))
    blend(18.334,1.-(r-42.37)/10.4)
    pad(*STADE[:2],55.15,59.,STADE[2],18.334,14.)
    pad(-818.167,47.435,7.576,68.,.114,18.334,8.44)
    pad(-715.,53.3,5.97,52.,.114,18.334,6.44)
    pad(-653.31,63.26,16.91,46.33,.194,14.79,21.6)
    pad(-679.,100.56,22.72,18.64,-.744,14.79,13.)
    pad(-635.8,-78.2,29.03,29.96,-.217,15.32,9.)
    pad(-632.16,-66.416,30.64,36.98,-.217,15.32,8.321)
    pad(-627.8,-25.1,26.98,15.872,-.217,15.32,15.12)
    pad(*SPRING,7.68,6.092,-.325,16.6,5.53)
    # The survey grid is too coarse to retain the convex knolls right
    # below the tables. Ease into the flatter runouts without a ridge.
    strips=[]
    for q in JUMPS:
        k,x1,z1,x2,z2,desc,run,top,base,inner,outer,_=q
        u,v=local(x,z,x1,z1,math.atan2(z2-z1,x2-x1))
        length=math.hypot(x2-x1,z2-z1)
        t=np.clip((u-length)/desc,0,1)
        width=(inner+(outer-inner)*np.clip(t*1.78,0,1))*.5
        distance=np.hypot(np.maximum(abs(v)-width-1.963,0.),np.maximum.reduce([length-u-1.6,u-length-desc-run,np.zeros_like(u)]))
        level=top+(base-top)*(.512*t+1.976*t*t-1.488*t*t*t)
        blend(level,1.-distance/8.24)
        strips.append([xy(q,length,-inner*.52),xy(q,length+desc*.68,-outer*.54),
                       xy(q,length+desc+run,-outer*.569),xy(q,length+desc+run,outer*.569),
                       xy(q,length+desc*.68,outer*.54),xy(q,length,inner*.52)])
    # Natural terrain is visible on the disused big landing hill.
    pad(-387.8,-198.8,11.76,6.55,-.181,40.07,7.95)
    pad(-429.,-95.99,5.46,4.349,-.583,23.3,4.45)
    aprons=[
        poly_at(-615.9,-228.66,6.99,5.47,-.325),
        poly_at(-818.167,47.435,7.9,68.,.114),
        poly_at(-754.98,-56.36,34.4,17.75,.109),
        poly_at(-719.16,52.925,7.3,52.2,.114),
        poly_at(-764.,-33.,38.3,8.314,.114),
        poly_at(-856.91,40.529,9.99,17.78,.148),
        poly_at(-855.8,3.8,10.775,12.306,.15),
        poly_at(-388.,-198.2,12.127,6.813,-.181),
        poly_at(-429.,-95.99,4.853,4.,-.583),
        poly_at(-684.,104.,22.817,13.34,-.744),
        poly_at(-640.23,64.63,5.87,41.05,.194),
        poly_at(-748,-104.5,31.,14.753,.096),
        poly_at(-851.2,-70.34,22.,22.7,.103),
        poly_at(-803.45,-88.,10.4,20.86,.109)]
    campaign=[poly_at(-632.16,-66.416,32.74,39.,-.217),
              [(-659.,-30.),(-617.,-41.),(-596.,-40.),(-605.,-21.),
               (-628.,2.),(-677.,20.),(-695.,-13.)],
              poly_at(-645.9,64.57,8.32,41.967,.194),
              poly_at(-663.,99.2,14.21,18.65,.147),
              # The asphalt ends at the street; the bank down to the skate ground is grass.
              [(-645.,8.),(-602.,-29.),(-597.,-14.),(-600.,4.),(-613.,24.),(-622.,42.),(-630.,66.),
               (-633.,79.),(-638.,90.),(-648.,112.),(-659.,132.),(-678.,128.),(-647.,90.)]]
    stone[:]=np.maximum(stone,mask(aprons))
    paved[:]=np.maximum(paved,mask(campaign))
    dirt[mask(strips[:1],q=1)>.25]=0.
    dirt[:]=np.maximum(dirt,mask(strips[1:]))
    # No service tracks or generated entrances across the running track.
    zslice=slice(-56-z0,163-z0)
    xslice=slice(-868-x0,-689-x0)
    zz,xx=np.ogrid[-56:163,-868:-689]
    u,v=local(xx,zz,*STADE)
    inside=np.hypot(u,np.maximum(abs(v)-44.5,0.))<42.1
    for channel in [stone,paved,dirt]:channel[zslice,xslice][inside]=0.

def landscape(trees,x0,z0,paved,stone,bm,mask):
    cleared=mask(clearings()+[poly_at(-653,41,33,78,.198),
           poly_at(-703.,49.,18,65,.112),poly_at(-689,100.,23.,24.,-.744),
           poly_at(-387.8,-198.8,13.31,7.67,-.181),poly_at(-429.,-95.99,7.,6.,-.583)],q=1)
    x,z=trees[:,:2].T
    remove=cleared[(z-z0).astype(int),(x-x0).astype(int)]>.2
    remove|=((x>-565)&(x<-490)&(z<-52)&(z>-142))
    add=[]
    rng=np.random.default_rng(116754)
    def plant(x,z,k,s):
        i,j=int(z-z0),int(x-x0)
        if max(paved[i,j],bm[i,j],stone[i,j])>.214:return
        if any((x-a)**2+(z-b)**2<6.45 for a,b,*_ in add):return
        add.append((x,z,k,s))
    for j in range(10):
        plant(-706.4-.611*j,-16.3+4.087*j,0,rng.uniform(.39,.649))
    for j in range(18):
        t=-1.24+j*.16
        plant(-776+math.sin(t)*58,104+math.cos(t)*41.998,2,rng.uniform(.26,.513))
    for j in range(9):plant(-626.+j*3.06,-233.6-1.047*j,0,rng.uniform(.564,.856))
    for x,z in [(-613.5,-221.79),(-610.1,-222.82),(-608.47,-227.4),
                (-613.55,-235.26),(-615.08,-234.98),(-612.07,-233.19)]:
        plant(x,z,2,rng.uniform(.25,.382))
    for q in JUMPS:
        for i in range(-2,55):
            for side in (-1,1):
                u=i*3.828
                if u>math.hypot(q[3]-q[1],q[4]-q[2])+q[5]-10:continue
                a,b=xy(q,u,side*rng.uniform(8.34,16.6))
                if cleared[int(b-z0),int(a-x0)]>.2:continue
                plant(a,b,int(rng.choice([0,2,4,0,5])),rng.uniform(.518,.924))
    return np.vstack([trees[~remove],add])
