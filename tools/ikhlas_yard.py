"""Slope, steps and trees between the Ikhlas mosque and Naberezhnaya.

Yandex panoramas of 25 May 2025 with the car at 1022,-121.2; 1052.4,-128.9 and
1083.1,-136.8, and the Yandex satellite picture (undated, before the street was
resurfaced). The court is fenced; a lawn goes down from the fence to the walk
at the kerb. Wide pink steps lead to the gate, a second narrow flight with a
railing leads to the red-brick building with the turquoise dome.
Bearings of the round trees agree between two or three cars to about a metre.
"""
import numpy as np
import shapely
from embankment_north import shifted

FENCE=((993.6,-129.6),(1013.5,-134.8),(1033.,-140.1),(1060.3,-147.),(1074.5,-150.9),(1070.,-163.5))
# Foot, head, width: the steps to the gate and the flight to the brick house.
STEPS=((1024.6,-126.7),(1021.5,-137.2),4.9)
SIDE=((1069.6,-138.),(1066.5,-147.9),2.)
LOT_SOUTH=((1031.,-112.),(1036.,-107.5),(1045.,-104.8),(1053.,-105.4),(1085.,-113.5),(1118.,-121.8),(1126.,-130.),(1130.,-141.))
DUST=.88
COURT=((1033.,-140.),(1060.3,-146.7),(1074.3,-150.6),(1069.8,-163.),(1057.5,-162.),(1058.,-184.),(1045.,-180.),(1043.5,-170.),(1040.,-150.))
PLAZA=((1012.8,-135.3),(1032.6,-140.7),(1031.,-152.),(1011.,-152.))
# x, z, kind, scale. The row along the lawn, spruces west of the side wing.
ROUND=((1004.2,-131.),(1016.4,-134.2),(1029.6,-138.),(1041.8,-141.2),(1054.2,-144.2),(1064.,-146.4))
# Lawn below the fence, footway, carriageway and the car park opposite.
CLEAR=(((990.,-119.),(990.,-132.),(1074.,-150.),(1104.,-147.),(1126.,-141.),(1124.,-127.),(1085.,-110.),(1050.,-103.),(1030.,-112.)),)
CORE=(((1000.,-133.6),(987.8,-140.5,2,.78)),((994.,-136.),(984.8,-146.,2,.72)),((1034.,-137.4),(1029.6,-138.,4,.5)),
      ((1044.,-140.6),(1041.8,-141.2,4,.52)),((1050.,-144.1),(1054.2,-144.2,3,.56)),((1058.,-140.),(1064.,-146.4,4,.47)),
      # Spruces and bushes grown into one clump between Sportivnaya and no. 22.
      ((1083.76,-160.75),(1082.8,-160.9,9,1.1)),((1084.9,-158.55),(1084.6,-158.4,2,.8)),((1087.28,-157.04),(1086.7,-156.3,2,.9)),
      ((1088.28,-154.61),(1088.8,-154.7,2,.82)),((1084.97,-163.68),(1085.6,-161.2,9,1.2)),((1086.74,-163.62),(1091.2,-154.6,7,1.15)),
      # The maple between Profsoyuznaya 1 and its fence is not on the panorama.
      ((779.88,-252.07),(767.6,-235.6,6,.75)),
      ((1070.,-143.),(1016.4,-134.2,3,.4)),((998.7,-127.5),(1004.2,-131.,4,.44)))


def line(x):
    return np.interp(x,[p[0] for p in FENCE[:5]],[p[1] for p in FENCE[:5]])


def ground(gx,gz,hgt,stone,paved,dirt,mask,ht,x0,z0):
    s=np.s_[(-168-z0)//2:(-116-z0)//2,(988-x0)//2:(1092-x0)//2]
    x,z,y=gx[s],gz[s],hgt[s]
    top=np.interp(x,(1046.,1056.,1072.,1086.),(-17.283,-17.72,-17.79,-18.2))
    foot=line(x)
    edge=np.array(shifted(np.arange(985.,1100.,1.),6.6))
    low=np.interp(x,edge[:,0],edge[:,1])
    base=np.array([ht(a,b) for a,b in edge])
    base=np.interp(x,edge[:,0],base)
    k=np.clip((z-foot-.3)/np.maximum(low-foot-.3,1.),0,1)
    k=k*k*(3-2*k)*.35+k*.65
    lawn=(z>foot-.6)&(z<low+.3)&(x>993)&(x<1084)
    side=np.clip(np.minimum(x-991.,1086.-x)/5.,0,1)
    y[lawn]=(y+(top+(base-top)*k-y)*side)[lawn]
    # Dusty car park on the other side of the street, level with it at the edge.
    south=np.array(LOT_SOUTH)
    xs=np.arange(1030.,1131.,2.)
    kerb=np.array(shifted(xs,-3.7))
    q=np.s_[(-150-z0)//2:(-98-z0)//2,(1024-x0)//2:(1136-x0)//2]
    X,Z,Y=gx[q],gz[q],hgt[q]
    a=np.interp(X,kerb[:,0],kerb[:,1]);b=np.interp(X,south[:,0],south[:,1])
    h=np.interp(X,kerb[:,0],[ht(*p) for p in kerb])
    f=np.clip((Z-a)/np.maximum(b-a,1.),0,1);f*=f*(3-2*f)
    m=np.clip(np.minimum(X-1026.,1134.-X)/6.,0,1)*np.clip((b+4.-Z)/4.,0,1)*(Z>a)
    Y+=(h+(-19.67-h)*f-Y)*m
    lot=mask([[*map(tuple,kerb),*LOT_SOUTH[::-1]]])
    # Its near corner reaches the tiled place at the head of the red stairs.
    corner=[tuple(p) for p in shifted(np.arange(1022.,1033.,2.),-3.7)]
    lot=np.maximum(lot,mask([[*corner,(1036.,-107.5),(1031.,-112.),(1022.5,-113.6)]]))
    tiles=mask([[(1022.,-113.4),(1031.,-111.8),(1037.,-107.2),(1040.,-104.),(1022.,-104.)]])
    paved*=1-tiles*(stone>.5)
    across=mask([[*map(tuple,shifted(np.arange(1012.,1036.,2.),3.6)),*map(tuple,shifted(np.arange(1012.,1036.,2.),-3.8)[::-1])]])
    stone*=1-across
    for layer in (stone,paved,dirt):layer*=1-lot
    dirt+=lot*DUST  # drawn as pale trodden ground, see terrain.gdshader
    flights=[]
    for a,b,w in (STEPS,SIDE):
        a,b=np.array(a),np.array(b)
        lo=float(ht(*(a+(a-b)/np.linalg.norm(a-b)*.6)))
        hi=float(np.interp(b[0],(1046.,1056.,1072.),(-17.283,-17.72,-17.79)))
        run=np.linalg.norm(b-a);u=(b-a)/run
        t=(x-a[0])*u[0]+(z-a[1])*u[1]
        off=np.abs((x-a[0])*u[1]-(z-a[1])*u[0])
        want=lo+(hi-lo)*np.clip(t/run,0,1)-.13*((t>.2)&(t<run-.2))
        m=np.clip(1-(off-w*.5-.7)/2.,0,1)*((t>-.5)&(t<run+1.))
        y[:]+=(want-y)*m*m*(3-2*m)
        flights.append([*a,round(lo,3),*b,round(hi,3),w])
    from shapely.geometry import Polygon
    xs=np.arange(990.,1084.,2.)
    green=[*zip(xs,line(xs)+.25),*[tuple(p) for p in shifted(np.arange(991.,1084.,2.),6.55)[::-1]]]
    grass=mask([green])
    for layer in (stone,paved,dirt):layer*=1-grass
    stone[:]=np.maximum(stone,mask([COURT,PLAZA],[([a,b],w-.5) for a,b,w in (STEPS,SIDE)]))
    global MODEL
    # Low white-washed kerb from the near corner, turning into the car park.
    turn=[*shifted(np.arange(1016.4,1029.,1.),-4.25)]
    turn+=[turn[-1]+q for q in ((.9,.05),(1.65,.42),(2.1,1.05),(2.25,1.9))]
    MODEL=dict(kerb=np.round(turn,2).tolist(),fence=[list(p) for p in FENCE],flights=[[round(float(v),3) for v in f] for f in flights])


MODEL={}
