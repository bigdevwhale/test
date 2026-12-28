"""North side of the Embankment street between the pitch and the mosque.

Panoramas of 25 May 2025, cars at x 627.9, 659.5, 691.1, 714.2, 775.7, 806.3,
838.8, 868.9, 900.3, 930.2, 960.6 and 991.8: there is a kerb and a walk on the
lake side only. On the houses' side the asphalt ends in a worn dirt shoulder
about a metre wide, then grass up to the fences. No panorama is available
between x 720 and 770, the shoulder there is interpolated.

East of the side road the views from 991.8, 1022, 1052.4 and 1083.1 along the
street show a walk about two metres wide right behind the kerb, without a
grass strip. At 1114.3 and 1144 it is gone, the asphalt ends in dirt again.
"""
import numpy as np

STREET='154920463'
WALK='sw_154920463_-1'
START,END=699.,993.
LAST,FAR=1101.,1145.


def centre(x):
    # Centre line of the street, metres.
    return np.interp(x,CX,CZ)


CX=(568.9,581.,596.7,613.7,646.1,666.1,681.5,691.8,703.8,725.9,780.2,798.,845.1,879.1,923.7,996.4,1024.9,1088.5,1139.2,1169.4)
CZ=(-63.3,-72.6,-78.5,-79.7,-81.,-79.9,-78.6,-77.5,-76.,-71.8,-73.3,-74.7,-80.6,-87.2,-96.3,-113.9,-120.4,-136.1,-149.1,-160.4)


def shifted(xs,far):
    """Points north of the centre line, far metres from it."""
    z=centre(xs)
    along=np.column_stack((np.gradient(xs),np.gradient(z)))
    along/=np.hypot(*along.T)[:,None]
    return np.column_stack((xs+along[:,1]*far,z-along[:,0]*far))


def beside():
    """Middle of the walk by the mosque."""
    return [tuple(map(float,p)) for p in shifted(np.arange(END+1.,LAST,4.),5.39)]


def routes(roads):
    line=next(r['pts'] for r in roads if str(r['id'])==STREET)
    for x in (700.,760.,850.,930.,980.):
        z=np.interp(x,[p[0] for p in line],[p[1] for p in line])
        assert abs(z-centre(x))<.8,(x,z,centre(x))
    for r in roads:
        if r['id']==WALK:
            west=dict(r,id=WALK+'_mosque',w=2.1,pts=beside())
            r['pts']=[p for p in r['pts'] if p[0]>FAR]
    roads.append(west)
    return roads


def ground(old,stone,paved,dirt,mask):
    """old: points of the walk as it was drawn into the one-metre maps."""
    strip=[tuple(p[:2]) for p in old if 620<p[0]<END+3.]
    stone[:]*=1.-mask([],[(strip,4.)])
    # The approach and the paved court of the mosque stay as they were.
    from mekhebbet import PATHS
    strip=[tuple(p) for p in shifted(np.arange(END-2.,FAR+3.,4.),6.67)]
    court=[(990,-153),(1003,-173.5),(1028,-179),(1048,-171),(1053.5,-131.4),(1007,-120.4)]
    keep=mask([court],[(next(p[3] for p in PATHS if p[0]=='love_avenue'),4.55)])
    stone[:]=np.where(mask([],[(strip,4.)])>.02,stone*np.maximum(keep,1.-mask([],[(strip,4.)])),stone)
    stone[:]=np.maximum(stone,mask([],[(beside(),2.1)]))
    shoulder=mask([],[([tuple(p) for p in shifted(np.arange(a,b,3.),4.75)],1.25) for a,b in((START,END+1.),(LAST+2.,FAR))])
    dirt[:]=np.maximum(dirt,shoulder*.8*(1.-np.clip(paved,0,1)))


def bare(q):
    """No kerb on this side."""
    # The open car park opposite the mosque begins at the carriageway.
    if 1016.5<q.real<1127. and -7.<centre(q.real)-q.imag<-2.:return True
    return (START-8.<q.real<END or LAST<q.real<FAR) and 2.<centre(q.real)-q.imag<7.


def tight(q):
    """The walk starts right behind the kerb."""
    return END<=q.real<=LAST and 2.<centre(q.real)-q.imag<7.


def side():
    """Strip north of the centre line, for the routes of passers-by. West of
    the side road the walk runs along the wall, behind a grass verge."""
    from shapely import Polygon
    x=np.arange(583.,FAR+1.,3.)
    z=centre(x)
    return Polygon([*zip(x,z-2.),*zip(x[::-1],z[::-1]-14.)])
