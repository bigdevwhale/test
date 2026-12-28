"""South and south-east shore of the Lower Pond, the outflow and the trees
round the pond.

Traced on the Yandex satellite picture (undated, before May 2025; registered to
about a metre) and compared with the panoramas of 25 May 2025: cars at 537,79;
514,57; 561,100; 830,154; 859,140; 869,-86; 691,-82; 776,-76. Heights are
estimated from the panoramas against the ground of the game.
"""
import numpy as np
import shapely
from shapely import LineString,Polygon
from shapely.geometry import box

LEVEL=-20.45
WATER=-21.32
# Slabs along the sand: middle line and width.
STRIP=((593.6,57.),(687.,124.6)),4.5
PROM=((594.,57.4),(610.,68.9),(634.,86.2),(655.,101.4),(672.,113.8),(686.,123.9),(694.,130.3),(704.,134.1),(722.,132.6),(757.,129.3),(788.,125.4),(821.,121.5),(829.,117.5))
SAND_EDGE=((657.5,95.),(650.,87.6),(640.,80.4),(620.,66.),(606.,55.6),(598.,51.),(593.8,50.6),(591.2,52.6))
# Low wall between the beach and its walk, and the white one by the lawn.
WALL=((705.6,131.),(730.,128.7),(755.,126.3),(790.,122.2),(819.6,118.7))
WHITE=((790.6,171.8),(800.2,161.2),(828.6,131.8))
STEPS=((820.4,118.6),(836.6,115.2))
DECK=((654.3,99.3),(660.9,94.9),(706.2,131.6),(694.5,133.),(688.3,122.8))
SQUARE=((686.,122.),(706.5,131.4),(706.5,137.),(694.,137.5),(684.,128.))
LOT=((843.,136.),(849.,121.),(855.,119.9),(872.,118.2),(893.,116.2),(918.,112.2),(919.,118.),(892.,122.2),(871.,125.6),(853.,131.))
FENCE=((853.4,120.4),(872.,118.6),(893.,116.6),(917.,112.7))
# Cars between the street and this fence, side on: grey crossover by the brick
# shed, two more further east (859,140 on 25 May 2025). x, z, direction.
PARKED=((852.3,122.9,-.993,.12),(872.8,121.5,.994,-.11),(881.6,120.6,.994,-.11))
JUNCTION=((831.,120.5),(846.,118.5),(852.5,120.),(851.,132.5),(840.,137.),(830.,127.5))
# Boat station: plaza in front of it, foot and head of the flight beside it.
FORE=((519.5,65.),(528.2,55.7),(531.3,54.6),(541.,62.9),(540.9,67.2),(543.1,69.4),(545.2,71.6),(541.,78.5),(531.,74.))
# Flights on both sides of the platform, as mapped in OpenStreetMap: id, width.
FLIGHTS={94550921:2.,94564875:3.}
# Bridge over the outflow: middle line, height of both ends.
BRIDGE=((881.4,-80.),(884.6,-47.6)),4.3
OUTFLOW=((874.,-61.),(885.,-62.),(893.,-64.5),(901.,-65.6))
WEST_STAIR=((876.6,-71.2),(876.5,-80.2),3.9)
CAR_PARK=((884.8,-82.5),(901.,-86.),(902.2,-73.4),(885.,-71.))

# Open ground on the panoramas and from above: beach lawn, car park behind the
# dam. The seeded planting moves whenever another part of the town changes.
CLEAR=(((776.,134.),(803.,133.5),(836.,133.5),(836.,146.),(822.,158.),(812.,168.),(800.,159.),(776.,157.)),
       ((853.,120.),(914.,113.5),(916.,123.),(872.,136.),(853.,137.)))
PINES=((853.5,113.6),(857.,118.),(860.,113.8),(862.5,109.2),(865.,116.4),(868.5,112.),(871.,107.8),(874.,115.6),(877.,110.6),(880.5,114.),
       (883.6,115.),(896.,113.2),(898.5,108.6),(902.,112.),(905.5,106.6),(909.,110.),(912.5,105.4),(915.6,108.4),(857.5,111.5),(866.,104.5),(872.5,103.2),(878.,105.6),(862.,104.6),(894.8,104.5),(900.5,105.5),(907.,103.))
POPLARS=((889.4,-39.),(889.5,-32.),(889.6,-26.5),(889.9,-21.5),(890.2,-17.),(890.3,-12.),(891.6,-5.),(892.,0.),(892.4,8.5),(893.,14.5),(896.,57.5))
YOUNG=((821.9,146.8,.3),(825.2,142.2,.36),(828.4,137.4,.42))


def _swap():
    """Pairs for the two tree files: old place -> new place, kind, scale."""
    north=[(870.6,-72.3),(896.4,-72.9),(573.6,-51.7),(577.4,-63.),(592.4,-67.4),(619.3,-74.5),(631.1,-69.1),(639.8,-75.3),(662.4,-60.2),
           (658.4,-69.4),(697.5,-71.4),(706.9,-64.),(717.5,-63.5),(732.,-62.2),(741.5,-62.5),(752.4,-67.2),(764.8,-63.9),(775.,-67.8),(790.6,-68.7),
           (804.4,-70.1),(816.4,-68.),(828.4,-73.1),(839.3,-74.4),(833.4,-59.6),(903.5,-52.5),(851.1,-76.2),(865.,-73.),(901.6,-82.9),(885.5,-79.4),(897.3,-81.8)]
    lot=[(855.7,133.1),(865.2,126.3),(876.7,127.2),(886.8,125.6),(895.3,124.2),(904.4,122.7),(911.6,121.5)]
    verge=[(816.6,157.2),(824.1,150.7),(831.8,145.3)]
    slope=[(819.9,-64.4),(834.2,-65.6),(803.2,-59.7)]
    lawn=[(807.,145.3),(785.,152.7),(795.,150.7),(810.9,159.1),(778.5,145.9),(777.1,148.3),(783.3,151.1),(797.7,147.2),(813.,162.7),(809.7,144.2),
          (792.5,144.1),(790.3,145.),(802.5,142.),(806.3,138.1),(835.1,134.8),(780.,142.3),(791.,152.),(815.8,151.),(779.2,146.),(779.5,147.6),(811.3,145.2),
          (802.3,135.8),(782.8,134.7),(832.4,137.2),(791.8,155.3),(779.1,136.8),(818.9,135.3),(826.,144.6),(799.7,134.),(790.1,156.7),(813.,135.7)]
    row=[(898.2,-59.9),(898.3,-54.),(898.8,-47.8),(898.7,-40.9),(899.2,-34.5),(899.4,-28.8),(899.5,-22.1),(900.2,-15.8),(900.5,-9.3),(900.6,-2.9),(900.4,3.4),
         (901.2,9.7),(900.8,15.9),(901.8,22.4),(890.7,-27.1),(890.9,-16.1),(894.,-8.9)]
    grove=[(873.2,107.8),(879.6,106.5),(885.2,105.4),(891.4,104.9),(897.4,103.2),(904.,102.2),(909.9,101.2),(858.4,107.4),(867.6,120.9),(888.5,108.1)]
    # Leafless broad-leaved wood on the satellite picture, south-east corner
    # and behind the dam. A loose grid, single trunks are not legible.
    west=Polygon(((852.,92.5),(866.,86.),(880.5,75.),(883.,84.),(886.,99.),(880.,104.5),(859.,105.5),(848.5,102.)))
    east=Polygon(((899.,66.),(926.,74.),(930.,102.),(896.,101.),(896.5,84.)))
    far=Polygon(((906.,-46.),(930.,-46.),(930.,48.),(908.,40.)))
    ways=shapely.union_all([LineString([(903.6,86.3),(903.9,79.5),(916.,69.),(926.,55.),(942.,50.7)]),LineString([(889.2,81.5),(903.6,86.3),(930.,95.)])])
    gen=np.random.default_rng(859140)
    wood=[]
    for area,step in ((west,4.6),(east,5.4),(far,8.2)):
        a,b,c,d=area.bounds
        for x in np.arange(a,c,step):
            for z in np.arange(b,d,step):
                p=np.array((x,z))+gen.uniform(-.34,.34,2)*step
                if area.contains(shapely.Point(p)) and ways.distance(shapely.Point(p))>2.6:wood.append((float(p[0]),float(p[1]),int(gen.choice((3,3,4,0,10,5))),float(gen.uniform(.62,.98))))
    # Avenue trees first: young ones, poplars, pines. The rest is woodland.
    new=[(x,z,3,s) for x,z,s in YOUNG]+[(x,z,3,1.18+.13*np.sin(3.*z)+(.2 if z<-30 else 0.)) for x,z in POPLARS]
    pines=[(x,z,1,.82+.12*np.sin(x*2.3)) for x,z in PINES]
    stay=len(grove)-1
    old_a=[*verge,*north,*lot]
    old_c=[*grove,*slope,*row,*lawn]
    core=list(zip(old_c[:stay],pines[:stay]))
    rest=[*pines[stay:],*wood]
    fresh=[*new,*rest]
    assert len(fresh)>=len(old_a)+len(old_c)-stay,(len(fresh),len(old_a),len(old_c))
    avenue=list(zip(old_a,fresh[:len(old_a)]))
    core+=list(zip(old_c[stay:],fresh[len(old_a):]))
    r=lambda q:(round(q[0],2),round(q[1],2),q[2],round(q[3],2))
    return tuple((a,r(b)) for a,b in core),tuple((a,r(b)) for a,b in avenue)


CORE,AVENUE=_swap()


def routes(roads):
    for r in roads:
        if r['id']=='pond_south_prom':r.update(w=4.6,pts=[(546.,59.),(568.,80.),(590.,60.),*PROM])
        elif r['id']=='riverwalk':r['pts']=[(887.6,-47.),(891.,-50.4),(895.5,-55.4),(901.5,-57.4),*[p for p in r['pts'] if p[0]>905]]
        elif r['id'] in('94564872',94564872) and r['pts'][0][0]>840:r['pts']=[p for p in r['pts'] if p[1]>50]
        elif r['id']=='pond_east':r['pts']=[(885.2,-46.),*[p for p in r['pts'] if p[1]>-44.]]
        elif str(r['id'])=='94550921':r['w']=FLIGHTS[94550921]
    roads[:]=[r for r in roads if len(r['pts'])>1]
    return roads


def _side(line,x,z):
    """Distance along and to the right of a straight line."""
    a,b=map(np.array,line)
    u=(b-a)/np.hypot(*(b-a))
    return (x-a[0])*u[0]+(z-a[1])*u[1],-(x-a[0])*u[1]+(z-a[1])*u[0],np.hypot(*(b-a))


def _ease(k):
    k=np.clip(k,0,1)
    return k*k*(3-2*k)


def shape(gx,gz,hgt,wm,wl,mask,x0,z0):
    """Ground and water. Runs after lower_lake.bed."""
    old=[tuple(p) for p in wl[0]['poly']]
    i,j=(next(k for k,p in enumerate(old) if np.hypot(p[0]-x,p[1]-z)<.1) for x,z in((655,97),(590,54)))
    pond=[*old[:i],*SAND_EDGE,*old[j+1:]]
    pond=Polygon(pond).union(LineString(((872.,-61.),(888.4,-62.8))).buffer(3.4,cap_style='flat'))
    assert pond.is_valid and pond.geom_type=='Polygon'
    wl[0]['poly']=[[round(float(v),2) for v in q] for q in pond.exterior.coords[:-1]]
    part=np.s_[-92-z0:140-z0,506-x0:906-x0]
    was,now=mask([old])[part],mask([wl[0]['poly']])[part]
    wm[part]=np.maximum(wm[part]*(1-was),now)

    s=np.s_[int(-92-z0)//2:int(186-z0)//2,int(506-x0)//2:int(922-x0)//2]
    x,z,y=gx[s],gz[s],hgt[s]
    p=shapely.points(x,z)
    def lay(level,k):
        y[:]+=(level-y)*_ease(k)
    # Slabs, sand in front of them, grass behind.
    u,v,run=_side(STRIP[0],x,z)
    edge=LineString(SAND_EDGE)
    d=shapely.distance(edge,p)
    wet=shapely.contains(pond,p)
    near=(u>-6)&(u<run-24)&(v<2.7)
    beach=near&(v>-16)
    sand=np.where(wet,WATER-np.minimum(.1+d*.24,2.4),WATER+(LEVEL-WATER)*np.clip(d/np.maximum(d+np.maximum(-v-2.4,0),.5),0,1)-.02)
    sand=np.where(v>-2.4,LEVEL,sand)
    y[beach]=np.where(wet,np.maximum(np.minimum(y,WATER-.1),sand),sand)[beach]
    lay(np.interp(v,(2.6,6.4),(LEVEL,-20.2)),np.minimum(np.minimum(u+6,run+4-u)/4.,1)*((v>-2.4)&(v<6.4)))
    # Level strip under the boards with the loungers.
    # The foot of the lighthouse keeps its ground, its first tread sits just above it.
    lamp=np.clip((np.hypot(x-593.,z-66.)-5.5)/3.,0,1)
    lay(-20.17,(1-np.maximum(np.maximum(-u-1,u-84),np.maximum(6.6-v,v-13.4)).clip(0)/2.6)*lamp)
    # Boards beside the slabs. Their ground is out of sight.
    board=Polygon(DECK)
    y[:]=np.where(shapely.contains(board.buffer(.9),p),np.minimum(y,-20.6),y)
    lay(LEVEL,1-shapely.distance(Polygon(SQUARE),p)/7.)
    # Beach walk and the drop along its wall.
    wall=LineString(WALL)
    wx=np.array(WALL)
    at=np.interp(x,wx[:,0],wx[:,1])
    mine=(x>705)&(x<822)
    lay(LEVEL+.05,mine*(1-np.maximum(z-at-5.6,0)/7.)*(z>at-.3))
    drop=mine&(z<at-.3)&(z>at-16)
    y[drop]=np.minimum(y,np.maximum(LEVEL-.47-(at-z)*.034,WATER-.05+(z-104)*0))[drop]
    # Square with the wooden post: three steps up to the junction.
    u,v,run=_side(STEPS,x,z)
    lay(LEVEL,(1-np.maximum(np.maximum(-u,u-run-3),np.maximum(v+.2,-v-12)).clip(0)/2.)*(~wet)*(v<.9))
    lay(LEVEL+.47,(1-np.maximum(np.maximum(-u-1,u-run-4),np.maximum(2.2-v,v-5)).clip(0)/3.)*(v>.9))
    # One even ramp from the steps up to the car park and the street. The street
    # of the game lies higher above the pond than on the panoramas.
    upper=LineString(((854.,131.5),(838.5,138.5)))
    ramp=Polygon(((827.,122.),(837.4,117.6),(847.5,120.5),(853.,131.),(839.,138.),(829.,131.)))
    up=np.maximum(v-2.2,0.);down=shapely.distance(upper,p)
    lay(LEVEL+.47+(-16.05-LEVEL-.47)*up/np.maximum(up+down,.5),(1-shapely.distance(ramp,p)/3.)*(v>2.))
    # Boat station: the pavement comes up to the platform.
    fore=Polygon(FORE)
    lay(-15.3,1-shapely.distance(fore,p)/2.4)
    base=Polygon(((531.6,54.),(535.4,49.6),(545.2,57.5),(541.2,62.4)))
    y[:]=np.where(shapely.contains(base,p),np.minimum(y,-17.),y)
    # Outflow under the bridge and the bank steps west of it.
    a,b,w=WEST_STAIR
    t,v,run=_side((a,b),x,z)
    lay(np.interp(t,(0,run),(-20.62,-15.85))-.16*((t>.4)&(t<run-.2)),1-np.maximum(np.maximum(-t-.4,t-run-.4),abs(v)-w*.5-.2).clip(0)/1.7)
    t,v,run=_side(BRIDGE[0],x,z)
    under=(abs(v)<np.where(t>24.6,2.,3.2))&(t>1.5)&(t<run-1.)
    y[under]=np.minimum(y,bridge_y(t)-.75)[under]
    line=LineString(OUTFLOW)
    d=shapely.distance(line,p)
    bed=np.interp(x,(874.,888.,893.,901.),(-22.1,-21.9,-22.2,-22.5))
    lay(np.minimum(y,bed+.12*d),(1-(d-3.)/3.2)*(x>877)*(x<903))
    global MODEL
    from embankment_north import shifted
    MODEL=dict(verge=shifted(np.arange(600.,880.,4.),-8.3).round(2).tolist(),prom=[list(q) for q in PROM],wall=[list(q) for q in WALL],white=[list(q) for q in WHITE],steps=[list(q) for q in STEPS],
               deck=[list(q) for q in DECK],fence=[list(q) for q in FENCE],bridge=[*BRIDGE[0][0],float(bridge_y(0)),*BRIDGE[0][1],float(bridge_y(1e3)),BRIDGE[1]],
               west=[*WEST_STAIR[0],-20.61,*WEST_STAIR[1],-15.85,WEST_STAIR[2]])


def stairs(steps,roads,gx,gz,hgt,ht,grade):
    """The flights by the boat station again, from the raised forecourt."""
    ways=[r for r in roads if str(r['id']) in {str(k) for k in FLIGHTS}]
    assert len(ways)==2
    ends=[p for r in ways for p in (r['pts'][0],r['pts'][-1])]
    left=[s for s in steps if min(np.hypot(s['pts'][0][0]-p[0],s['pts'][0][1]-p[1]) for p in ends)>1.5]
    assert len(left)==len(steps)-2
    # The forecourt reaches the top step without a dip, before and after the cut.
    def level(head,foot,back=-.15):
        head,foot=np.array(head[:2],float),np.array(foot[:2],float)
        u=(head-foot)/np.hypot(*(head-foot))
        t,v=(gx-head[0])*u[0]+(gz-head[1])*u[1],(gx-head[0])*u[1]-(gz-head[1])*u[0]
        near=(t>back)&(t<3.4)&(abs(v)<3.2)
        hgt[near]=np.maximum(hgt[near],-15.31)
    fresh=[]
    for r in ways:
        ends=sorted((r['pts'][0],r['pts'][-1]),key=lambda p:ht(*p[:2]))
        level(ends[1],ends[0],-1.7)
        fresh.append(grade(r,gx,gz,hgt,ht))
        level(ends[1],ends[0])
    return left+fresh


def bridge_y(t):
    return np.interp(t,(0,32.56),(-15.82,-17.7))


MODEL={}


def surfaces(stone,paved,dirt,mask,roads):
    """One-metre maps. Runs after photo_shore.bank."""
    from kamyshla import PATHS
    old=next(r[3] for r in PATHS if r[0]=='pond_south_prom')
    gone=mask([],[([q for q in old if q[0]>=590],7.),([(900,-57.4),(880.,-57.)],3.6)])
    part=mask([[(588.,40.),(845.,40.),(845.,121.),(826.,137.),(700.,142.),(588.,72.)],[(878.,-66.),(903.,-66.),(903.,-54.),(886.,-52.)]])
    stone[:]=stone*(1-np.minimum(gone,part))
    stone[:]=np.maximum(stone,mask([SQUARE,JUNCTION,FORE],[(PROM,4.6)]))
    for r in roads:
        if r['id'] in('riverwalk','sand_walk'):stone[:]=np.maximum(stone,mask([],[(r['pts'],r['w'])]))
    paved[:]*=1-mask([FORE])
    lot=mask([LOT,CAR_PARK])*(1-stone)
    paved[:]=np.maximum(paved,lot)
    dirt[:]=np.maximum(dirt,mask([LOT])*.5)
    lawn=mask([[(790.,172.),(828.,132.),(822.,128.),(760.,135.),(770.,160.)]])
    stone[:]*=1-lawn*(stone<.9)


def ground(sand,wm,mask):
    """Sand where the picture shows it."""
    a,b=np.array(STRIP[0][0]),np.array(STRIP[0][1])
    u=(b-a)/np.hypot(*(b-a));n=np.array((-u[1],u[0]))
    front=[tuple(a-n*2.1-u*1.),*[tuple(np.array(q)-n*2.) for q in SAND_EDGE[::-1]],tuple(a-n*2.1+u*72)]
    sand[:]=np.maximum(sand,mask([front])*(wm<.5))
    slab=mask([SQUARE],[(PROM,4.4)])
    back=mask([[tuple(a+n*2.4),tuple(a+n*6.2),tuple(b+n*6.2),tuple(b+n*2.4)]])
    sand[:]*=1-np.maximum(slab,back)


def free(x,z):
    """Old lamps and benches do not stand on the bridge or the steps."""
    return not (870<x<905 and -84<z<-46 or 527<x<547 and 45<z<66)
