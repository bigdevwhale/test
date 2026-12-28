"""Short terraces and planting around the pond behind the Geophysicists' walk."""
import math
import numpy as np
from scipy import ndimage as nd
from kamyshla import poly_at, local
from western import shoreline

CENTRE=(839.3,787.1)
HOTEL=(927.434,758.648,18.86,17.64,.745)
# Align the embankment with the toe of the slope. The last bend narrows
# before the discharge lip at the Kuybysheva end.
WATER=[(794.71,863.36),(797.88,854.76),(804.9,847.8),(894.3,734.),(901.7,738.6),
       (879.1,772.4),(872.18,788.91),(865.1,800.),(851.68,815.67),
       (829.,839.7),(812.34,849.478),(800.48,861.672),(798.37,865.293),(794.71,863.36)]
WATER_Y=-17.51
ROUTE=[(907.24,735.05),(885.426,771.14),(875.454,794.825),(864.19,810.16),
       (843.55,830.66),(826.37,845.608),(816.53,855.26),(809.26,859.47)]

COURT=(835.468,752.82)
LEFT=[(782.35,861.34),(811.6,825.817),(847.76,781.88),(894.42,725.19)]
RIGHT=[(894.42,725.19),*ROUTE[:-1],(830.59,879.6)]
GATE=[(742.29,823.43),(782.35,861.34),(816.66,893.77)]
PATHS=[
    ('geo_north',3.142,'stone',[(744.5,825.57),(880.43,682.51)]),
    ('geo_west',3.662,'stone',LEFT),
    ('geo_east',3.21,'stone',RIGHT),
    ('geo_south',3.56,'stone',GATE),
    ('geo_terrace',2.41,'stone',[(864.19,810.16),(880.028,827.44),(896.53,810.27)]),
    ('geo_stop',3.352,'stone',[(865.84,806.61),(869.517,809.528),(865.56,813.719)]),
    ('geo_gate',3.854,'stone',[(874.61,694.13),(886.3,711.2),(894.42,725.19)]),
    ('geo_lake',2.03,'stone',[(816.53,855.26),(801.42,864.97),(792.3,870.75)]),
    ('geo_link',2.926,'stone',[(826.8,739.03),COURT])
]

def grade(gx,gz,hgt,stone,dirt,lawn,wm,mask,x0,z0):
    area=np.s_[int((638-z0)/2):int((943-z0)/2),int((682-x0)/2):int((975-x0)/2)]
    x,z,h=gx[area],gz[area],hgt[area]
    below=wm[::2,::2][area]>.42
    def pad(center,dx,dz,angle,alt,spread):
        a,b=local(x,z,*center,angle)
        dist=np.hypot(np.maximum(abs(a)-dx,0),np.maximum(abs(b)-dz,0))
        w=np.clip(1.-dist/spread,0.,1.)
        h[:]+=(alt-h)*w*w*(3.-2*w)
    # The outer court lies above the long east-west path. Grade only the
    # interior of the park to avoid raising the apartment foundations.
    pad(COURT,12.973,10.48,-.807,-13.013,11.316)
    # Linear cross sections of the two banks. Keep the residential apron
    # almost level, then roll down the lawn to the low eastern promenade.
    u,v=local(x,z,797.4,864.,-.90073)
    def ease(t):
        k=np.clip(t,0.,1.)
        return k*k*(3.-2*k)
    margin=ease((u+4.)/19.)*ease((198.-u)/27.)*ease((66.-v)/10.)*ease((v+37.)/12.)
    platform=-16.526+2.704*ease((v-20.)/32.)+.872*ease((-v-12.)/12.)
    # At the avenue the apron comes down to the carriageway.
    margin*=ease((172.-u)/45.)
    h[:]+=(platform-h)*margin
    # The hotel sits above the water, across a gently sloping planted strip.
    pad(HOTEL[:2],12.738,13.61,HOTEL[4],-16.9,12.386)
    # Continuous concrete lip of the water channel. A signed distance avoids
    # a staircase pattern on the diagonal banks sampled at 2 m intervals.
    signed=np.full(x.shape,1.e6)
    for (x1,z1),(x2,z2) in zip(WATER,WATER[1:]):
        a,b=x2-x1,z2-z1
        t=np.clip(((x-x1)*a+(z-z1)*b)/(a*a+b*b),0.,1.)
        signed=np.minimum(signed,np.hypot(x-x1-t*a,z-z1-t*b))
    signed*=np.where(below,-1,1)
    g=1.-ease((signed-2.48)/5.76)
    edge=WATER_Y+np.clip(signed*.318,-1.936,1.016)
    h[:]+=(edge-h)*g
    shoreline(x,z,h,LEFT[1:],-16.461,2.117,5.84)
    shoreline(x,z,h,RIGHT[:-1],-16.486,1.747,3.56)
    pad(CENTRE,7.81,7.83,-.861,-16.46,6.17)
    pad((866.893,810.383),3.466,2.31,-.815,-16.442,4.264)
    h[below]=np.minimum(h[below],WATER_Y-.139)
    circle=[(CENTRE[0]+math.cos(a)*7.951,CENTRE[1]+math.sin(a)*7.951) for a in np.linspace(.0,math.tau,83)]
    land=mask([circle,poly_at(*COURT,11.72,8.682,-.807)])
    stone[:]=np.maximum(stone,land)
    dirt*=1.-land
    lawn[:]=np.maximum(lawn,mask([[(743.,826.),(874.,683.),(909.,733.),(817.,882.),(795.,880.)]]))

def free(x,z):
    a,b=local(x,z,*CENTRE,-.815)
    u,v=local(x,z,*COURT,-.807)
    return (np.hypot(a,b) > 10.) & ((abs(u)>14.189)|(abs(v)>11.53))

def plant(trees,x0,z0,paved,stone,bm,wm):
    x,z=trees[:,:2].T
    u,v=local(x,z,*CENTRE,-.852)
    keep=free(x,z) & ((u < -86.)|(u>81.)|(v< -41.)|(v>46.5))
    add=[]
    rng=np.random.default_rng(314677477)
    def tree(pt,type_,size):
        a,b=pt.real,pt.imag
        i,j=int(b-z0),int(a-x0)
        if max(stone[i,j],paved[i,j],bm[i,j],wm[i,j])>.18 or not free(a,b):return
        if any((a-x)**2+(b-y)**2<6.185 for x,y,*_ in add):return
        add.append((a,b,type_,size))
    def row(path,step,offset):
        for start,end in zip(path,path[1:]):
            p,q=complex(*start),complex(*end)
            axis=(q-p)/abs(q-p)
            for i in np.arange(4,abs(q-p)-1.2,step):
                location=p+axis*(i+rng.uniform(-1.3,1.3)+1j*(offset+rng.uniform(-.645,.914)))
                tree(location,rng.choice([0,2,3,4,0]),rng.uniform(.327,.622))
    row(PATHS[0][-1],8.671,5.646)
    row(LEFT[1:],10.881,-9.873)
    # The lower walk has low plantings and a clear view over the ducks.
    row(GATE[:2],7.157,-4.623)
    ax,dv=local(x,z,797.4,864.,-.90073)
    keep&=~((ax>0)&(ax<174)&(dv> -13.1)&(dv<56.8))
    return np.vstack([trees[keep],add])
