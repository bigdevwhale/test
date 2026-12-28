"""Modelling axes of the two educational buildings, oil museum and shops."""
import numpy as np
import math
from kamyshla import poly_at, local

# Centre of door, angle of front and y base, in local metres.
POOL = (-285.657,169.207,math.pi-.821,8.12)
LNT = (257.76, 40.14, .753, -5.8)
OIL = (512.83, 190.90, .742, -9.8)
# The entrance of the museum towards the avenue, see avenues_museum.gd.
OIL_FRONT = (518.34, 175.30, 2.3118, -9.8)
OFFICE = (540.96,439.675,-.827,-3.08)
KAI = (-39.7,565.17,-.838,7.18)
MARKET = (461.070,861.124,-.82559,2.53)
KIOSK = (607.716,713.169,.726,-.23)

def spot(row,u,v):
    x,z,a,_=row
    return (x+u*math.cos(a)-v*math.sin(a),z+u*math.sin(a)+v*math.cos(a))

def area(row,u,v,w,d):
    return poly_at(*spot(row,u,v),w*.5,d*.5,row[2])

def grade(gx,gz,hgt,stone,paved,dirt,mask,x0,z0):
    # The long walk to the college hall opens onto a red-on-grey court.
    plazas=[area(POOL,.0,16.45,33.02,6.17),area(POOL,0.,20.863,10.76,8.79),
            area(LNT,0,20.9,37.36,43.2),area(LNT,39.12,3,53.,6.38),
            area(LNT,-29.4,32.6,23.,8.18),area(LNT,63.85,23.14,3.8,41.),
            area(OIL,0,3.52,10.45,8.75),area(OIL,-13.6,3.8,18.85,4.1),
            area(OIL,9.3,4.29,11.38,4.),area(OIL,21.7,-10.51,2.72,21.5),
            area(OIL,21.5,-18.22,7.76,4.92),area(OIL,21.6,2.,10.1,10.4),
            # Way from the open gate to the steps. Its line is an estimate.
            area(OIL_FRONT,0,5.9,5.2,3.2),area(OIL_FRONT,7.5,7.6,20.,1.9),area(OIL_FRONT,14.7,10.6,2.4,6.4),
            area(KAI,0,7.99,16.9,16.5),area(KAI,22.9,1.3,69.,2.19),area(OFFICE,4.4,4.1,47.87,8.95),
            area(MARKET,0.,4.11,65.62,9.943),area(MARKET,-29.,-13.,6.55,26.6),
            area(MARKET,28.735,-14.,6.257,30.847),area(MARKET,2.2,-28.,61.314,8.522),
            area(MARKET,3.,-58.3,46.84,59.86),area(KIOSK,0.,2.15,16.56,6.6),
            area(KIOSK,-7.,-4.1,3.87,11.84),area(KIOSK,3.99,6.51,6.88,5.48)]
    regions=mask(plazas)
    stone[:]=np.maximum(stone,regions)
    dirt*=1.-regions
    paved*=1.-regions
    # Forecourt behind the museum, linked to the service lane from the avenue.
    court=mask([area(OIL,12.4,11.37,63.85,7.93),area(OIL,-13.,1.,12.32,15.95),
                area(OIL,37.5,-5.7,13.47,30.85),area(OIL,11.5,-10.,8.5,26.42),
                # Central market. Keep the two parking strips entirely separate
                # from moving traffic on the one-way carriageways of Gagarina.
                area(MARKET,-2.5,38.52,110.,11.85),area(MARKET,-4.23,20.5,87.6,27.28),
                area(MARKET,4.,55.32,110.07,15.46),area(MARKET,41.23,-5.,23.24,62.15),
                area(MARKET,-33.5,-26.,19.22,72.11),area(MARKET,-3.81,-64.,69.711,53.79),
                area(MARKET,22.72,-87.77,21.16,19.5),area(KIOSK,-1.7,9.,28.79,11.14)])
    paved[:]=np.maximum(paved,court*(1.-regions))
    dirt*=1.-court
    def level(row,u,v,w,d,border,y):
        x,z=spot(row,u,v)
        b=int(math.hypot(w,d)+border+9)
        patch=np.s_[int((z-z0-b)//2):int((z-z0+b)//2),int((x-x0-b)//2):int((x-x0+b)//2)]
        a,c=local(gx[patch],gz[patch],x,z,row[2])
        r=np.hypot(np.maximum(abs(a)-w,0),np.maximum(abs(c)-d,0))
        k=np.clip(1.-r/border,0,1)
        hgt[patch]+=(y-hgt[patch])*k*k*(3.-2*k)

    level(POOL,0.,15.731,16.41,2.973,6.48,8.12)
    level(LNT,0,17.,18.5,20.9,8.,-5.8)
    level(OIL,0,2.,7.11,4.3,6.,-9.8)
    level(OIL,21.4,-18.14,4.1,3.2,5.2,-10.21)
    level(KAI,0,3.1,7.42,4.1,5.64,7.18)
    level(OFFICE,0,2.45,12.88,4.35,5.66,-3.08)
    level(MARKET,0.,1.4,26.54,5.91,12.68,2.53)
    level(MARKET,0.,-13.2,27.39,12.28,7.711,2.53)
    level(KIOSK,0.,-.48,6.16,3.55,4.55,-.23)

def landscape(trees,x0,z0,stone,paved,bm):
    x,z=trees[:,:2].T
    remove=np.zeros(len(trees),bool)
    for row,left,right,near,far in [(POOL,-16.597,16.594,13.,21.55),
                                    (LNT,-19.5,67,-5.,41.9),(OIL,-9.,35.,-28.,11.),
                                    (OFFICE,-21.,41.,-1.,11.),(KAI,-15.,59.,-4.,16.),
                                    (MARKET,-52.,54.,-89.5,65.),(KIOSK,-10.,8.5,-8.,12.)]:
        a,b=local(x,z,*row[:3])
        remove|=(a>left)&(a<right)&(b>near)&(b<far)
    more=[]
    def add(row,u,v,kind,scale):
        x,z=spot(row,u,v)
        i,j=int(z-z0),int(x-x0)
        if max(stone[i,j],paved[i,j],bm[i,j])<.17:more.append((x,z,kind,scale))
    for j in range(6):
        for v in [10.33,30.05]:
            add(LNT,21.65+j*7.75,v,6 if j%2==0 else 5,.426+.033*(j%3))
    for j in range(4):
        add(OIL,11.45,-1.7-j*6.8,2,.61+.063*(j%2))
        add(OIL,30.15,-3.-j*6.45,2,.697-.03*(j%3))
    for j in range(3):add(OIL,16.4,-9.-j*7.54,2,.65+.076*j)
    # Rows outside the two public entrances. Leave a break wide enough for
    # a clear sight line from the far side of the street.
    for j in range(7):
        add(KAI,10.91+j*7.31,6.83+(j%3)*.65,[0,3,4][j%3],.923+j%2*.122)
        add(KAI,11.5+j*7.31,12.4,[4,0,3][j%3],.76+(j%4)*.078)
    for u,v in [(-9.8,5.7),(-10.2,12.2),(-14.6,8.4)]:add(KAI,u,v,3 if v>9 else 0,.937)
    for u in [-17.2,-10.52,10.6,19.5,25.3]:
        x,z=spot(OFFICE,u,6.27)
        more.append((x,z,0,.965))
    for j in range(3):add(OFFICE,30.5+j*5.42,5.59,2,.81+j*.09)
    add(OIL,-8.,-12.5,2,.76)
    add(OIL,-8.7,-19.8,2,.625)
    return np.vstack([trees[~remove],more])
