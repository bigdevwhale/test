"""Pedestrian precinct between the palace, Tukay St and the central alley."""
import numpy as np
from scipy.spatial import cKDTree

# The palace and the square have a common axis, taken from the OSM corner points.
def place(x,z):
    return .6843*(x-41.03)-.72918*(z-768.33),.72918*(x-41.03)+.6843*(z-768.33)

def world(u,v):
    return 41.03+.6843*u+.72918*v,768.33-.72918*u+.6843*v

def is_frontage(x,z):
    u,v=place(x,z)
    return 48<abs(u)<66 and -49<v<144

def is_public(x,z):
    a,b=place(x,z)
    return (-178<a<450 and abs(b+133)<26) or (abs(a)<37 and -44<b<154) or (abs(a+5)<11 and -126<b<-64)

def level(u,v):
    """Ground of the palace and the square: even with the streets on both sides on the
    panoramas of May 2025, then a slight rise towards Kuibysheva street."""
    return 9.2+2.8*np.clip((v-36)/105,0,1.32)

def survey(gx,gz,hgt):
    """The open elevation tiles carry a hump of 4 to 6 m over the palace, the tall spruces
    and the blocks beside them. Panoramas show level streets there, so take it off."""
    u,v=place(gx,gz)
    target=level(u,v)+.03*np.clip(-35-u,0,60)
    # Lower as far as the houses across the eastern street, raise only the yard itself.
    high=hgt>target
    k=1.
    for d,m in ((-75-u,60),(np.where(high,u-42,u-31),np.where(high,30,24)),(-42-v,46),(v-172,55)):
        q=np.clip(1-np.maximum(d,0)/m,0,1);k=k*(q*q*(3-2*q))
    hgt+=k*(target-hgt)

def grade(gx,gz,hgt,stone,paved,dirt,x0,z0):
    # The low corner at Tukay St has a separate terrace for the poet's bust.
    sl=np.s_[int((524-z0)/2):,int((-200-x0)/2):int((230-x0)/2)]
    u,v=place(gx[sl],gz[sl])
    def blend(a,b,w,d,target,m):
        dist=np.hypot(np.maximum(abs(a)-w,0),np.maximum(abs(b)-d,0))
        k=np.clip(1.-dist/m,0,1)
        hgt[sl]+=k*k*(3-2*k)*(target-hgt[sl])
    blend(u,v-52.5,31,88.5,level(u,v),20)
    x,z=world(-4.9,-78.3)
    y=hgt[round((z-z0)/2),round((x-x0)/2)]
    blend(u+4.9,v+78.3,5,5,y,7)

    # Keep road markings outside the new aprons. Retain the two narrow service streets.
    sl=np.s_[380-z0:stone.shape[0], -218-x0:271-x0]
    z,x=np.ogrid[sl]
    u,v=place(x+x0,z+z0)
    plaza=(abs(u)<30.1)&(v>22)&(v<152.8)
    palace=(abs(u)<20.2)&(v>=-35)&(v<28)
    walk=(abs(u+4.7)<4.4)&(v>-137)&(v<-66)
    alley=(u>-157)&(u<436)&(abs(v+133)<9.2)
    raised=(abs(u)<30.1)&(v>53)&(v<89)&(abs(u)>4.8)&(abs(abs(u)-15.3)>2.7)
    sides=(abs(u)>30.1)&(abs(u)<37.5)&(v>42)&(v<145)
    cross=(abs(u)<49)&(abs(v-46)<5.4)
    for m in [plaza,palace,walk,sides,alley,cross]:
        stone[sl][m]=1.
        dirt[sl][m]=0.
    # From the crossing the brick paving narrows to the bust and goes on to the back
    # entrance of the palace, as on the panoramas. The carriageway stays asphalt.
    fan=(v>-91)&(v<-78)&(abs(u+4.7)<4.4+9*np.clip((-79-v)/11,0,1))
    fan|=(v>-112)&(v<-99)&(abs(u+4.7)<4.4+7*np.clip((v+111)/11,0,1))
    fan|=(v>=-68)&(v<-44)&(abs(u+4.7*np.clip((-44-v)/22,0,1))<3.4)
    fan|=(abs(u)<21)&(v>=-47)&(v<-34)
    stone[sl][fan]=1.
    dirt[sl][fan]=0.
    stone[sl][(paved[sl]>.5)&(abs(u+4.7)<20)&(v>-104)&(v<-84)]=0.
    paved[sl][plaza|palace|raised]=0.
    stone[sl][raised|(abs(u+4.9)<9)&(abs(v+78.3)<5)]=0.
    # An additional apron on the far side of the round basin.
    stone[sl][(abs(u+4.9)<8)&(abs(v+78.3)<4)]=1.

def trees(tr,bm,way,paved,wm,x0,z0,spots,bench):
    rng=np.random.default_rng(1961)
    u,v=place(tr[:,0],tr[:,1])
    tr=tr[~(((abs(u)<37)&(v>-41)&(v<148))|((u>-166)&(u<439)&(abs(v+133)<35)))]
    special=[]
    def plant(a,b,k,scale):
        x,z=world(a,b)
        j,i=int(z-z0),int(x-x0)
        if max(way[j,i],bm[j,i],paved[j,i],wm[j,i])>.21:return
        if k!=7 and np.any(paved[j-1:j+2,i-1:i+2]>.5): return
        special.append((x,z,k,scale))
    for sign in (-1,1):
        for i in [51.9,59,68,76,84.6]:
            plant(23*sign,i,3,rng.uniform(.69,1.05))
        for i in [56.4,65,77,85]:
            plant(sign*9,i,0 if i>72 else 3,rng.uniform(.72,1))
        for i in range(9):plant(sign*40.8,53+10.2*i,4,rng.uniform(.57,.79))
        for j in range(6):
            plant(-5+10.*sign,-111+j*6.38,4,rng.uniform(.62,.85))
        for j in range(6):
            plant(26.5*sign,-26+j*10.47,3,rng.uniform(.73,.97))
        for i in range(22):
            plant(6.23*sign,54+i*1.54,7,rng.uniform(.26,.41))
            plant(26*sign,54+i*1.54,7,rng.uniform(.25,.39))
    # Tall conifers between the avenue and the palace.
    for sign in (-1,1):
        for j,(a,b) in enumerate([(10.5,-73),(12,-65),(11,-57),(17.5,-80),(18,-70),(19,-60),(25,-76),(26,-66),(25,-56)]):
            plant(-4.7+sign*a,b+.9*sign,(2,1,2)[(j+(sign>0))%3],rng.uniform(.8,1.12))
    extras=np.asarray(special)
    clear=cKDTree([(r['x'],r['z']) for r in spots+bench]).query(extras[:,:2])[0]>1.8
    return np.vstack((tr,extras[clear]))
