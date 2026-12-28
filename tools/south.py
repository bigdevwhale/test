"""Three separately graded public sites on the south side of the centre."""
import math
import numpy as np
from scipy.spatial import cKDTree

PARK=(573.7,1114.6,2.36)
RINK=(153.98,1556.19,2.278)
YOUTH=(-932.5424,1946.2669,2.2189)
def pos(site,x,z):
    a,b,r=site
    c,s=math.cos(r),math.sin(r)
    return a+c*x+s*z,b-s*x+c*z

def local(site,x,z):
    a,b,r=site
    c,s=math.cos(r),math.sin(r)
    return c*(x-a)-s*(z-b),s*(x-a)+c*(z-b)

def grade(terrain,origin_x,origin_z,step,buildings):
    for site in [PARK,RINK,YOUTH,(-2711.7,3339.8,0.)]:
        i,j=(int(site[0])-origin_x)//step,(int(site[1])-origin_z)//step
        r=127//step
        sl=np.s_[j-r:j+r,i-r:i+r]
        z,x=np.ogrid[sl]
        x,z=step*x+origin_x,step*z+origin_z
        u,v=local(site,x,z)
        def apply(dist,height,width):
            w=np.clip(1.-dist/width,0,1)
            terrain[sl]+=(height-terrain[sl])*w*w*(3.-2*w)
        def pad(a,b,hw,hd,height,blend):
            dist=np.hypot(np.maximum(abs(u-a)-hw,0),np.maximum(abs(v-b)-hd,0))
            apply(dist,height,blend)
        if site[0]<-2600.:
            apply(np.hypot(u,v)-14.568,84.59,14.54)
        elif site==PARK:
            apply(np.hypot(u-1.6,v-1.46)-32.54,-7.519,21.)
            pad(1.,-51.2,17.42,9.12,-6.788,11.31)
            pad(-39.617,-45.42,13.16,22.17,-6.31,13.8)
            pad(-.9,51.,17.,10.,-7.831,11.)
            pad(-28.,54.,9.2,9.6,-7.761,12.41)
            # Distinct building beyond the stage stays on its own level.
            pad(2.917,79.6,12.07,6.41,-10.196,6.318)
        elif site==RINK:
            pad(0.,3.254,26.24,54.45,12.37,16.98)
            pad(0.,57.55,27.23,11.083,12.37,19.5)
            pad(0.,75.37,14.55,7.27,12.37-.054*np.maximum(v-67.3,0.),17.116)
        else:
            pad(0.,4.18,20.44,24.51,59.81,10.48)
            pad(1.34,32.54,10.783,5.668,59.81,12.24)
    for b in buildings:
        if b['id']==1119334320:b['y']=12.37
        if b['id']==31135166:b['y']=59.81

def court(site,u,v,width,depth):
    return [pos(site,u+sx*width/2,v+sz*depth/2)
            for sx,sz in ((-1,-1),(1,-1),(1,1),(-1,1))]

def circle(site,u,v,r):
    return [pos(site,u+r*math.cos(i*math.tau/144.),v+r*math.sin(i*math.tau/144.))
            for i in range(145)]

BORDER=[(-53.8,-72.6),(-51.5,91.1),(53.1,89.9),(55.5,-68.5),(-53.8,-72.6)]
TRAILS=[
    ([(-51,83),(-32,50),(-11,21),(-3,6)],4.05),
    ([(54,88),(32,56),(16,25),(4,7)],4.02),
    ([(51,-68),(30,-45),(19,-33),(3,-20)],3.),
    ([(57,-65),(32,-30),(25,-20),(13,-7)],3.5),
    ([(56,0),(24,1),(3,1),(-26,1),(-55,2)],4.13),
    ([(-6,61),(-18,60),(-32,59)],3.47),
    ([(-13,-52),(-25,-52),(-25,-37),(-26,-20),(-33,-9)],3.06),
    ([(18,-20),(9,-39),(3,-51)],3.06),
    ([(1,-71),(1,-53)],3.81),
    ([(-35,87),(-33,58),(-41,40),(-42,2),(-39,-17)],5.38),
    ([(41,-48),(40,-27),(44,-2),(42,23),(34,46),(26,60),(-1,66)],5.62),
    ([(1,66),(-27,65),(-35,61)],5.24),
    ([(-36,-12),(-18,-31),(3,-35),(25,-30),(42,-19)],5.48),
    (BORDER,4.52)
]

def paving(aprons,entries,drives,parking):
    aprons.extend((circle((-2711.7,3339.8,0.),0.,0.,12.884),circle(PARK,1.6,1.46,27.),court(PARK,-39.62,-45.42,22.2,41.45),
                   court(PARK,1.,-51.2,28.17,13.8),court(PARK,1.2,51.9,27.,16.8),
                   circle(PARK,-28.,54.,9.2),court(RINK,0,52.897,45.,13.76),
                   court(YOUTH,.07,17.04,36.98,25.79)))
    for path,width in TRAILS: entries.append(([pos(PARK,*p)for p in path],width))
    entries.extend([(circle(PARK,1.6,1.46,32.78),4.129),
                    ([pos(RINK,*p)for p in [(28,57),(28,-50),(-24.6,-50),(-24.6,56)]],3.06),
                    ([pos(RINK,1.,64.),pos(RINK,3.,77.),(220.,1495.),(205.,1467.),(187.,1451.)],4.6),
                    ([pos(YOUTH,.0,18.),pos(YOUTH,.0,43.),(-887.5,1912.7)],4.041)])
    drives.extend([([(113.87,1485.66),(124.,1502.),(171.,1476.),(205.,1466.),(227.,1491.),
                     pos(RINK,4.,77.),pos(RINK,6.,59.),pos(RINK,-22.,57.),pos(RINK,-28.,42.),
                     pos(RINK,-28.,-51.),pos(RINK,29.,-51.),pos(RINK,29.,54.),pos(RINK,9.,56.)],6.21),
                   ([(-931.,1872.),pos(YOUTH,21.97,30.23),pos(YOUTH,-13.21,30.23)],4.81)])
    parking.extend([court(RINK,0.,64.13,42.68,9.026),court(RINK,1.774,73.64,14.46,12.631),court(YOUTH,.12,31.76,32.11,4.289)])

def plant(trees,ground,walk,X,Z,pixel,sample):
    result=[]
    rng=np.random.default_rng(4118)
    def tree(site,x,z,k,scale):
        a,b=pos(site,x,z)
        j,i=int((b-Z)/pixel),int((a-X)/pixel)
        if max(ground[j,i],walk[j,i])<54:
            result.append((a,b,k,scale))
    keep=np.hypot(trees[:,0]+2711.7,trees[:,2]-3339.8)>47.
    for site,w,d,offset in [(PARK,54.,81.,9.),(RINK,34.,76.,16.),(YOUTH,23.,32.,6.)]:
        u,v=local(site,trees[:,0],trees[:,2])
        keep&=~((abs(u)<w)&(abs(v-offset)<d))
    for sign in (-1,1):
        for k in range(17):
            t=-61+k*8.46
            tree(PARK,sign*rng.uniform(46.43,49.34),t+rng.uniform(-1.3,1.3),rng.choice([0,2,3,4]),rng.uniform(.497,.882))
        for j in range(14):
            angle=math.pi*(j+.5)/14
            x,z=1.6+sign*37.84*math.sin(angle),1.46+37.89*math.cos(angle)
            if z<-16 and x<0 or abs(x)<6:continue
            tree(PARK,x,z,rng.choice([0,3,4,6]),rng.uniform(.44,.853))
        # Young pines lining the playground and the side promenades.
        for j in range(5):
            tree(PARK,sign*(18.1+j*.623),-62.8+5.33*j,rng.choice([2,3]),rng.uniform(.43,.652))
            tree(PARK,sign*(43.15-j*.811),-56.9+5.27*j,rng.choice([0,2,4]),rng.uniform(.642,.956))
        for j in range(4):
            tree(PARK,sign*(3.46+4.4*j),-64.172+rng.uniform(-1.22,.047),rng.choice([0,2,3]),rng.uniform(.53,.82))
        for j in range(6):
            tree(YOUTH,sign*16.688,36.+j*3.056,2,.815)
            tree(YOUTH,sign*9.141,36.91+j*2.636,3,.637)
        for j in range(8):
            tree(RINK,sign*33.15,-45+j*11.41,3,rng.uniform(.463,.856))
    x,z,t,h=np.asarray(result).T
    return np.vstack((trees[keep],np.column_stack((x,sample(x,z)-.135,z,t,h,rng.uniform(0,math.tau,x.size))))).astype('<f4')
