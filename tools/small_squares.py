"""Street-level cuts for local memorials, the gymnasium and the town hall."""
import math
import numpy as np

PADS=(
    (-164.,327.4,.824,11.87,-4.75,8.34,8.18),
    (-255.1,800.,.655,4.51,-3.54,4.31,13.58),
    (699.2,259.9,.836,3.54,-2.62,3.14,-8.29),
    (-337.399,737.406,.047,28.76,1.33,36.16,13.87),
    (-239.251,868.959,2.3998,16.34,16.1,31.72,12.25),
)

def local(x,z,a,b,r):
    c,s=math.cos(r),math.sin(r)
    return c*(x-a)-s*(z-b),s*(x-a)+c*(z-b)

def grade(gx,gz,hgt,stone,paved,dirt,x0,z0):
    for i,(cx,cz,a,w,near,far,level) in enumerate(PADS):
        c,r=int(cx)-x0,int(cz)-z0
        region=np.s_[(r-80)//2:(r+80)//2,(c-80)//2:(c+80)//2]
        x,z=local(gx[region],gz[region],cx,cz,a)
        dist=np.hypot(np.maximum(abs(x)-w,0.),np.maximum(np.maximum(near-z,z-far),0.))
        alpha=np.clip(1.-dist/(8.21 if i in (0,3,4) else 4.12),0,1)
        hgt[region] += (level-hgt[region])*alpha*alpha*(3-2*alpha)
        area=np.s_[r-79:r+79,c-79:c+79]
        yy,xx=np.ogrid[area]
        u,v=local(xx+x0,yy+z0,cx,cz,a)
        m=(abs(u)<w)&(v>near)&(v<far)
        if i==0:
            m|=(abs(u)<12.32)&(v>4)&(v<18.)
            m|=(abs(u)<2.78)&(v> -22)&(v<0)
        elif i==1:
            m|=(abs(u)<2.)&(v>0)&(v<6.2)
        elif i==2:
            m|=(abs(u)<1.9)&(v>1)&(v<7.2)
        elif i==3:
            m=(abs(u)<21.15)&(v>1.3)&(v<35.)
            m|=(abs(u)<5.19)&(v>=34.)&(v<66.)
            m|=(abs(u)<36.6)&(v>11.2)&(v<16.6)
            m|=(abs(u)<36.1)&(v>33.)&(v<47.7)
            m|=(abs(u)<37.)&(v>60.3)&(v<65.4)
            m|=(abs(u)<39.)&(abs(u)>30.81)&(v>1.)&(v<62.7)
        elif i==4:
            m|=(abs(u)<23.29)&(v>16)&(v<42.31)
        stone[area][m]=1.
        dirt[area][m]=0.
        safe=m&(v<far+.5)&(v>near-.5)
        if i!=4:paved[area][safe]=0.

def near_pad(px,pz):
    inside=False
    for cx,cz,a,w,near,far,level in PADS:
        u,v=local(px,pz,cx,cz,a)
        inside |= (np.abs(u)<w+.92)&(v>near-.41)&(v<far+1.6)
    return inside

def plant(tr,paved,wm,x0,z0):
    x,z=tr[:,:2].T
    take=~near_pad(x,z)
    u,v=local(x,z,*PADS[0][:3])
    take&=~((abs(u)<13.4)&(v>-5)&(v<19.1))
    u,v=local(x,z,*PADS[3][:3])
    take&=~((abs(u)<38.6)&(v>0.)&(v<65.8))
    u,v=local(x,z,*PADS[4][:3])
    take&=~((abs(u)<23.72)&(v>13.6)&(v<42.52))
    row=[]
    def add(i,u,v,kind,sz):
        cx,cz,a,*_=PADS[i]
        c,s=math.cos(a),math.sin(a)
        px,pz=cx+u*c+v*s,cz-u*s+v*c
        if max(paved[int(pz-z0),int(px-x0)],wm[int(pz-z0),int(px-x0)])<.28:
            row.append([px,pz,kind,sz])
    for side in (-1,1):
        for xx,zz in ((7.261,24.97),(11.419,25.9),(16.17,25.417)):
            add(4,side*xx,zz,2,.853+xx*.008)
        for j in range(3):
            add(0,side*(3.92+j*3.86),-7.5-j%2*.811,[0,3,1][j],.979+j*.084)
        for j in range(4):
            add(3,side*(9.6+j*6.66),53.82+(j%2)*1.59,0,1.+.06*(j%3))
        for j in range(4):
            add(3,side*25.17,6.65+j*7.66,3,.889+.08*(j%2))
    return np.vstack([tr[take],row])
