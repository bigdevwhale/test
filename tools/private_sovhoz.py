"""Gagarina of the Sovkhoz with its blocks of two storeys, the road out to
Bugulma, the fork of the Cheremshan road and small things of the panoramas on
Solnechnaya, Kolkhoznaya, Podgorye and Shosseinaya: signs, crossings, gas pipes.

Panoramas of May 2025: pan:ga00 to ga14 along Gagarina, bu00 to bu05 on the
Bugulma road, ch00 to ch08 at the fork. Roofs and the run of the roads were
measured on the overhead picture (Esri), so were crowns and outbuildings
(sovhoz_yards.json). Storeys and walls of the school, numbers 1B, 4 and 8, of
the store and of the warehouse are estimates.
"""
import json
import math
from pathlib import Path
import numpy as np
import bugulminskaya
import private_far
import private_homes
import private_kolhoz
from private_homes import MAPLE,LINDEN,BIRCH,HAZEL
from private_kolhoz import Quiet,narrow
from private_street import Street
from private_vesel import _h

_data = json.loads((Path(__file__).parent/"sovhoz_yards.json").read_text())
private_homes.YARDS.update(_data)
# Axis of the overhead picture, up to 7 m west of the plan.
AXIS = [(3737.29,1209.07),(3735.6,1240.),(3742.5,1300.),(3750.8,1360.),(3758.6,1423.),(3763.2,1470.),(3759.8,1505.),(3753.8,1540.),(3746.5,1562.),(3735.,1600.),(3721.5,1641.),(3709.,1680.),(3697.5,1715.),(3692.,1731.),(3681.5,1768.),(3676.5,1789.)]
ROAD = Street(AXIS,3191)
PLAN = Street([(3737.29,1209.07),(3762.,1423.),(3767.,1512.),(3702.,1731.),(3686.,1790.)],3191)
# The broad street at the bus stop of Kolkhoznaya.
BROAD = Street([(3044.5,341.),(3055.,357.),(3069.6,377.),(3084.4,394.),(3098.,413.5),(3110.,427.),(3127.,447.),(3147.,471.),(3164.5,490.),(3184.,514.5)],3193)
OLD_BROAD = Street([(3044.88,344.43),(3072.36,377.26),(3191.4,514.7)],3193)
# Roads out of the town as far as the map goes: to Bugulma, to Cheremshan with its fork.
BUGULMA = Street([(4872.,906.9),(4933.3,892.8),(5018.3,870.8),(5074.5,858.4),(5105.9,851.8),(5139.7,846.5),(5170.6,843.4),(5211.5,841.6),(5294.,841.4)],3197)
CHEREM = Street([(-3094.,3467.1),(-2918.8,3424.),(-2825.8,3400.6),(-2790.,3391.8)],3199)
BRANCH = Street([(-2918.8,3424.),(-2903.6,3416.5),(-2888.7,3406.1),(-2880.1,3399.5),(-2869.4,3388.),(-2850.6,3365.6),(-2836.1,3351.9),(-2817.7,3342.),(-2796.9,3333.7),(-2780.3,3328.)],3201)
FORK = Street([(-2900.,3416.5),(-2882.,3407.5),(-2848.,3386.)],3203)
# Crossing of Asfaltnaya and Vysokovoltnaya at the island of Shosseinaya (pan:ea_sh00).
VOLT = Street([(2486.,954.3),(2530.25,982.55),(2588.23,1034.7),(2589.6,1048.),(2614.7,1071.),(2650.,1103.5)],3205)
ASF = Street([(2588.23,1034.7),(2544.45,1066.59),(2539.49,1076.43),(2531.03,1093.26)],3207)
# Sandy stop on the north side of the Bugulma road (pan:bu00, bu01).
STOP = Street([(4866.,897.),(4880.,890.),(4895.,880.),(4906.,866.)],3209)
BLOCK = dict(porch=0,flues=[],trim="eceae2",verge="c9cac6")
_two = lambda wall,fabric,top,n,rise=3.,**more:_h(wall,fabric,"hip",top,6.,rise,**{**BLOCK,"n":n,**more})
SEEN = {
    # Orange brick on a pink plinth, grey sheets (pan:ga08, ga09, ga14).
    254907323:_two("c98a55","brickw","99a39a",12,socle="d8a59c"),379304475:_two("c98a55","brickw","8b9893",8,2.4,socle="b8a59c"),
    254907529:_two("c98a55","brickw","96a09a",10,socle="b8a59c"),254907595:_two("c98a55","brickw","99a29b",12,socle="b8a59c"),
    # Grey silicate brick with brown balconies, red sheets (pan:ga10).
    254907480:_two("b9b2a2","brickw","b83a48",9,2.8,courses=["8a5a44",.5,[3.05]]),
    # Pink and brown bands, white crosses, blue balconies (pan:ga11, ga12, ga14).
    254907468:_two("e3c1b2","plaster","5b4340",8,3.4,courses=["a9705c",.62,[2.95,5.3]]),254907598:_two("e3c1b2","plaster","4f4240",10,3.2,courses=["a9705c",.62,[2.95,5.3]]),
    254907449:_two("e0cdb8","plaster","a9adb0",9,3.4,front=(.28,-.96),courses=["a9705c",.62,[2.95,5.3]]),
    # Council under a blue roof (pan:ga11, ga12).
    379304678:_h("d3d0ca","plaster","hip","3438a8",3.3,2.7,n=5,verge="3438a8",trim="f2f2ee",porch=0,flues=[]),
    379304679:_h("b9a898","brickw","gable","5a4540",3.,3.6),
    # Slate over a white veranda behind the brown fence (pan:ga13).
    -301309:_h("ddd8cc","plaster","gable","8f877a",3.,3.4,verge="8f877a",porch=0),
    # Claret shop Ulybka with a white band (pan:ga09, ga16).
    379307321:_h("a02a30","siding_wall","hip","a8323a",2.9,2.4,n=3,trim="f0efe9",verge="8a2a30",porch=0,flues=[]),
    379304474:_h("d9c4b4","plaster","gable","e4e2da",3.2,2.4,n=4,porch=0,flues=[]),
    379304680:_h("cfc6ae","brickw","gable","8f8a78",3.4,3.2,n=3,porch=0,flues=[]),
    # Empty shell of white brick, no glass left (pan:ga15).
    88734636:_h("d8d2c2","brickw","gable","5f564c",6.2,3.,blank=1,porch=0,flues=[],verge="6a645a"),
    # School under claret sheets, walls estimated from the far view (pan:ga03).
    88734709:_two("c99c84","brickw","c23a44",13,3.6),
}
QUARTER = Quiet("sovhoz",7225,dict(GA=Street(AXIS[4:],3191)),[tuple(r) for r in _data["sovhoz"]["homes"]],SEEN,{i:None for i in SEEN},bounds=(3625,1416,3835,1800),fade=(3625,1416,3835,1800),
    verges=True,area=[tuple(q) for q in _data["sovhoz"]["area"]],holes=[],short={("GA",1):44.,("GA",-1):44.},asphalt=("GA",),wires=("GA",),
    # Lawns of the panoramas ga08 to ga14.
    bald=[[(3738,1588),(3754,1590),(3742,1640),(3724,1636)],[(3706,1690),(3718,1692),(3706,1745),(3692,1742)],[(3696,1742),(3712,1746),(3702,1772),(3686,1768)],[(3738,1500),(3757,1500),(3752,1540),(3724,1536)],[(3737,1480),(3757,1470),(3754,1498),(3740,1500)]],
    plants=[(3711.5,1651.,LINDEN,1.),(3708.6,1661.,LINDEN,1.05),(3705.5,1671.,MAPLE,.95),(3703.4,1681.,LINDEN,.95),(3724.5,1689.,LINDEN,.95),(3767.5,1572.,MAPLE,1.1),
        (3758.4,1556.,HAZEL,1.5),(3761.,1553.4,HAZEL,1.6),(3756.9,1559.,HAZEL,1.35),(3700.5,1759.5,LINDEN,.8),(3702.5,1764.,HAZEL,1.3),(3734.,1492.,2,.8)],
    # Metal garage by the council, dark one at the brown fence (pan:ga12, ga13).
    garages={379304678:(9.8,4.2,6.,2.3,"dfe1dd","steel_wall","cfd2ce","b9bcb8","flat",1,dict(off=9.6)),
        -301309:(-17.,5.6,6.,2.8,"4a3a36","steel_wall","2f2726","4a3a36","flat",1,dict(off=10.,bold=1))})
_white = ("picket",.75,"e2e6e6","5f87ab",1)
QUARTER.extra = [([(3735.8,1640.),(3728.4,1662.),(3739.,1667.)],*_white),([(3716.6,1646.),(3705.8,1686.5),(3697.,1688.5)],*_white),
    ([(3697.4,1756.),(3689.2,1783.5),(3700.,1787.6)],*_white),([(3713.9,1701.5),(3709.8,1714.)],"slab",1.2,"4f7f9c","3f6a86",1),
    # Brown sheets with a gate (pan:ga13).
    ([(3707.6,1728.6),(3702.8,1743.8),(3711.,1746.6)],"sheet",1.7,"5a3f38","4a332e",1),
    # Pale blue railing before the school (pan:ga06).
    ([(3752.6,1477.),(3748.4,1487.),(3739.5,1497.)],"bars",1.2,"7fb4cf","6a9ab4",1),
    # Low claret fence of number 1B (pan:ga07).
    ([(3772.4,1478.),(3771.8,1498.),(3781.,1503.)],"sheet",.9,"6a2a30","54242a",1)]
QUARTER.pipes += [["d8a824",[[3696.2,1752.5,1.5],[3693.8,1759.6,1.5],[3691.2,1767.8,1.5],[3686.6,1783.2,1.5]]]]
# Earth lanes between the houses, line and half width (overhead picture).
EARTH = [([(3757.,1540.6),(3775.,1543.),(3797.,1546.),(3815.,1557.),(3842.,1571.)],2.7),([(3797.,1546.),(3815.,1533.),(3832.,1530.)],2.),
    ([(3690.,1583.),(3712.,1585.),(3737.,1587.)],2.2),([(3743.,1587.4),(3775.,1592.),(3800.,1605.),(3822.,1624.)],1.9),([(3680.,1617.),(3705.,1619.),(3725.,1621.)],2.2),
    ([(3731.,1622.),(3745.,1624.),(3763.,1628.),(3767.,1650.),(3762.,1672.),(3762.,1720.),(3752.,1760.),(3745.,1797.)],1.7),([(3671.,1668.),(3680.,1684.),(3704.,1692.)],2.4),
    ([(3640.,1737.),(3660.,1736.),(3687.,1742.)],2.3),([(3694.,1744.),(3702.,1747.)],2.4),([(3718.,1672.),(3722.,1684.),(3716.,1691.)],3.4),
    # Mouth of Oktyabrskaya on Kolkhoznaya, Novosyolov on Solnechnaya, yard of the garage (pan:ea_ko13, no0, so4).
    ([(3168.9,242.),(3183.,268.),(3199.,300.)],2.3),([(3206.,311.),(3213.,324.),(3222.,343.),(3229.5,358.),(3234.4,363.)],2.3),
    ([(3802.,1827.),(3797.,1843.),(3789.,1868.),(3784.,1885.)],2.2),([(4042.,1867.8),(4046.,1864.4)],3.2),([(4007.,1897.),(4030.,1880.5)],1.4),
    # Forecourt of the garages at the broad street (pan:ea_ko11).
    ([(3061.,384.),(3070.6,395.)],2.2)]
# Grass where the plan has old asphalt: island and verges of Shosseinaya, corners of the mouths.
TURF = [[(2604.5,1018.),(2601.5,1016.5),(2595.,1021.),(2591.5,1027.5),(2594.,1030.),(2600.,1025.5)],[(2560.,1000.),(2590.,1000.),(2596.,1007.),(2584.,1022.),(2580.,1022.)],
    [(3204.,311.),(3208.5,319.),(3216.,336.),(3206.,342.),(3186.,322.)],[(3210.,309.),(3222.,303.5),(3238.,338.),(3226.,343.)]]
# No trees there on the overhead picture: fields by Solnechnaya and Gagarina, verge of Shosseinaya.
OPEN = [[(4098,1785),(4330,1785),(4330,1800),(4215,1931),(4062,1874),(4092,1846)],[(4040,1884),(4204,1936),(4172,2005),(4010,2005)],
    [(3640,1250),(3729,1236),(3745,1360),(3753,1425),(3640,1440)],[(2541,985),(2600,985),(2598,1006),(2584,1024),(2572,1022)],[(3738,1212),(3764,1207),(3770,1230),(3742,1240)],[(3733,1639),(3739,1641),(3733,1663),(3724,1665),(3722,1656)],[(3694,1757),(3700,1759),(3692,1786),(3685,1786)],
    [(-3100,3477),(-2920,3432),(-2815,3408),(-2800,3640),(-3100,3640)],[(-3100,3376),(-2962,3352),(-2950,3385),(-2920,3412),(-3100,3458)],[(-2960,3300),(-2822,3300),(-2830,3335),(-2868,3375),(-2925,3412),(-2950,3385)],[(-2838,3358),(-2755,3325),(-2735,3345),(-2790,3385),(-2836,3392)]]


# Asphalt lot before the school.
LOT = [(3757.,1503.),(3752.,1536.),(3742.,1534.),(3726.,1519.),(3718.,1520.),(3721.,1503.),(3737.,1504.),(3750.,1496.)]


def _belt():
    """Birches and maples close to the east edge of Gagarina, bushes before them (pan:ga02 to ga05)."""
    dice = np.random.default_rng(1028)
    out = []
    for s in np.arange(50.,226.,4.6):
        for off,lo,hi,kinds in ((-9.4,.85,1.15,(BIRCH,BIRCH,LINDEN,MAPLE)),(-13.6,.8,1.1,(BIRCH,MAPLE,LINDEN))):
            if dice.random()<.12:continue
            out.append((*ROAD.at(float(s+dice.uniform(-1.4,1.4)),float(off+dice.uniform(-1.,1.))),int(dice.choice(kinds)),float(dice.uniform(lo,hi))))
        if dice.random()<.8:out.append((*ROAD.at(float(s+dice.uniform(-1.6,1.6)),float(-6.9+dice.uniform(-.5,.4))),HAZEL,float(dice.uniform(1.1,1.7))))
    # Rows on both sides of Bugulminskaya east of the crossing (pan:ga00).
    road = Street([(3737.29,1209.07),(3839.34,1181.79),*[p for p in bugulminskaya.AXIS if 3840.<p[0]<4100.]],3211)
    for s in np.arange(34.,230.,5.4):
        for off in (-13.,13.):
            out.append((*road.at(float(s+dice.uniform(-1.5,1.5)),float(off+dice.uniform(-1.,1.))),int(dice.choice((LINDEN,MAPLE,LINDEN))),float(dice.uniform(.72,.98))))
            if off<0 or dice.random()<.3:out.append((*road.at(float(s+dice.uniform(-1.5,1.5)),float(off*.78)),HAZEL,float(dice.uniform(1.,1.5))))
    # Close plantings at the fork of the Cheremshan road (overhead picture, pan:ch00, ch06).
    for a,b in (((-3090.,3404.),(-2966.,3376.)),((-3090.,3396.),(-2972.,3369.)),((-2843.,3382.),(-2772.,3365.)),((-2838.,3376.),(-2776.,3359.))):
        n = round(math.dist(a,b)/4.6)
        for i in range(n+1):
            t = i/n
            out.append((a[0]+(b[0]-a[0])*t+float(dice.uniform(-.8,.8)),a[1]+(b[1]-a[1])*t+float(dice.uniform(-.8,.8)),int(dice.choice((LINDEN,BIRCH,LINDEN))),float(dice.uniform(.7,.92))))
    return out


# Bushes and one birch on the verge of Shosseinaya (pan:ea_sh00).
MORE = [(2573.,1004.,HAZEL,1.5),(2576.4,1002.,HAZEL,1.7),(2580.,1000.5,HAZEL,1.6),(2583.6,999.,HAZEL,1.8),(2586.8,996.6,HAZEL,1.5),(2570.,1007.,HAZEL,1.3),(2598.,991.,BIRCH,.95),(2592.6,994.,HAZEL,1.4)]


def _inside(q, poly):
    return private_homes._inside(q,poly)


def trees(tr, height):
    q = tr[:,[0,2]].astype(float)
    gone = np.zeros(len(tr),bool)
    for poly in OPEN:gone |= _inside(q,poly)
    # Nothing stands on the moved roads and their paths.
    for v,s0,s1,r in ((ROAD,0.,float(ROAD.cum[-1]),5.4),(BROAD,0.,float(BROAD.cum[-1]),5.2),(BUGULMA,0.,float(BUGULMA.cum[-1]),6.),(CHEREM,0.,float(CHEREM.cum[-1]),6.),(BRANCH,0.,float(BRANCH.cum[-1]),6.),(FORK,0.,float(FORK.cum[-1]),9.),(VOLT,0.,float(VOLT.cum[-1]),5.4),(STOP,0.,float(STOP.cum[-1]),10.)):
        near = (abs(q[:,0]-v.axis[:,0].mean())<600)&(abs(q[:,1]-v.axis[:,1].mean())<600)
        i = np.flatnonzero(near)
        gone[i] |= v._path(0.).query(q[i])[0]<r
    dice = np.random.default_rng(1029)
    rows = [(x,height(x,z)-.12,z,k,size,dice.uniform(0,6.283)) for x,z,k,size in _belt()+MORE]
    print("Sovkhoz and fields:",int(gone.sum()),"trees of the plan removed,",len(rows),"added",flush=True)
    return np.vstack((tr[~gone],np.array(rows))).astype("<f4")


def _lines(v, half, a, b, middle=1):
    """White edge lines and the middle line of a road, in pieces of two metres."""
    out = []
    for off in (-half,half,0.) if middle else (-half,half):
        for s in np.arange(a,b,2.):
            p,u = v.frame(float(s+1.))
            out.append([*v.at(float(s+1.),off),round(float(u[0]),4),round(float(u[1]),4),2.04,.13,"d6d4cc"])
    return out


def lanes(add):
    """Pale dusty asphalt of the panoramas and the pavement west of the north half."""
    add(.248,ROAD,9.,float(ROAD.cum[-1])-1.5,3.4,.062,(8.,2.),skirt=.8)
    add(.248,WALK,0.,float(WALK.cum[-1]),.95,.072,(1.,1.),skirt=.12)
    add(.248,BROAD,.5,172.,lambda s:(4.,3.9),.068,(6.,40.),skirt=.9)
    # Grey asphalt between sandy shoulders (pan:bu00 to bu05, ch00 to ch07).
    add(.248,BUGULMA,0.,float(BUGULMA.cum[-1]),4.,.062,(30.,0.),skirt=1.7)
    add(.248,FORK,0.,float(FORK.cum[-1]),lambda s:(1.+s*.2,1.+s*.15),.05,(4.,4.),skirt=.4)
    add(.65,STOP,0.,float(STOP.cum[-1]),lambda s:(8.4*min(1.,.35+s/12.),8.4*min(1.,.35+s/12.)),.058,(3.,8.),skirt=.5)
    add(.248,VOLT,0.,float(VOLT.cum[-1]),3.7,.086,(30.,30.),skirt=.9)
    add(.248,ASF,1.,float(ASF.cum[-1]),3.5,.076,(3.,30.),skirt=.9)
    add(.248,CHEREM,0.,float(CHEREM.cum[-1]),4.2,.062,(0.,24.),skirt=1.7)
    add(.248,BRANCH,2.,float(BRANCH.cum[-1]),3.9,.066,(8.,24.),skirt=1.5)


WALK = Street([ROAD.at(float(s),4.75) for s in np.arange(24.,268.,6.)],3195)


def paving(layers, x0, z0, pixel):
    from shapely import LineString,Polygon,distance,points as dots,unary_union
    side = lambda *p:Street(list(p),3191)
    narrow(layers,ROAD,[side((3700.,1219.),(3780.,1198.)),side((3676.5,1789.),(3730.,1803.)),side((3676.5,1789.),(3655.,1850.))],x0,z0,pixel,2.7)
    narrow(layers,BROAD,[side((3069.6,377.),(3122.7,345.)),side((3044.5,341.),(3037.,318.),(3036.,280.)),side((3044.5,341.),(3010.,384.)),side((3044.5,341.),(3015.,318.))],x0,z0,pixel,3.)
    paved,stone,dirt = layers
    x1,z1 = np.min(LOT,0);x2,z2 = np.max(LOT,0)
    cut = np.s_[int((z1-z0)//pixel):int((z2-z0)//pixel)+1,int((x1-x0)//pixel):int((x2-x0)//pixel)+1]
    zz,xx = np.mgrid[cut]
    lot = _inside(np.column_stack((xx.ravel()*pixel+x0+pixel*.5,zz.ravel()*pixel+z0+pixel*.5)),LOT).reshape(xx.shape)
    paved[cut] = np.where(lot,np.maximum(paved[cut],225),paved[cut]).astype(paved.dtype)
    for shapes,mud in (([LineString(p).buffer(w) for p,w in EARTH],225),([Polygon(p) for p in TURF],0)):
        for g in shapes:
            a,b,c,d = g.bounds
            cut = np.s_[int((b-4-z0)//pixel):int((d+4-z0)//pixel)+1,int((a-4-x0)//pixel):int((c+4-x0)//pixel)+1]
            zz,xx = np.mgrid[cut]
            far = distance(dots(xx.ravel()*pixel+x0+pixel*.5,zz.ravel()*pixel+z0+pixel*.5),g).reshape(xx.shape)
            # Old asphalt of the plan goes in a wider strip than the earth itself.
            wipe,v = np.clip((5.-far)/1.5,0,1) if mud else np.clip(1-far,0,1),np.clip(1-far/1.2,0,1)
            for m in (paved,stone) if mud else (paved,stone,dirt):m[cut] = (m[cut]*(1-wipe)).astype(m.dtype)
            if mud:dirt[cut] = np.maximum(dirt[cut],(v*mud).astype(dirt.dtype))
    # No grass blades through the pale asphalt, after the mouths have wiped their strips.
    for v,half in ((BROAD,3.),(BUGULMA,3.),(CHEREM,3.2),(BRANCH,3.),(FORK,4.),(VOLT,2.8),(ASF,2.6),*((q.lines[k],2.) for q,k in ((private_kolhoz.EAST,'KB'),(private_far.SUN,'SO')))):
        g = LineString([v.at(float(s),0.) for s in np.arange(2.,float(v.cum[-1])-1.,3.)]).buffer(half,cap_style="flat")
        a,b,c,d = g.bounds
        cut = np.s_[int((b-4-z0)//pixel):int((d+4-z0)//pixel)+1,int((a-4-x0)//pixel):int((c+4-x0)//pixel)+1]
        zz,xx = np.mgrid[cut]
        far = distance(dots(xx.ravel()*pixel+x0+pixel*.5,zz.ravel()*pixel+z0+pixel*.5),g).reshape(xx.shape)
        paved[cut] = np.maximum(paved[cut],np.clip(1-far,0,1)*235).astype(paved.dtype)


def ground(terrain, before, x0, z0, step):
    """Levelled yards end beside the road: its own ground stays under the lanes of the east."""
    from scipy.spatial import cKDTree
    lanes_ = [ROAD,BROAD,*(v for q in (*private_kolhoz.QUARTERS,*private_far.QUARTERS) for v in q.lines.values())]
    near = cKDTree(np.vstack([[v.at(float(s),0.) for s in np.arange(0.,float(v.cum[-1]),.8)] for v in lanes_]))
    zz,xx = np.nonzero(terrain!=before)
    d = near.query(np.column_stack((xx*step+x0,zz*step+z0)),distance_upper_bound=8.)[0]
    k = np.clip((6.8-d)/2.4,0,1)
    terrain[zz,xx] += ((before[zz,xx]-terrain[zz,xx])*k).astype(terrain.dtype)


def lamps(rows):
    """Steel lamps behind the pavement of Gagarina, on the other side south of the school."""
    out = []
    p = np.array([(*PLAN.at(float(s),0.),s) for s in np.arange(0,PLAN.cum[-1],.5)])
    b = np.array([OLD_BROAD.at(float(s),0.) for s in np.arange(0,OLD_BROAD.cum[-1],.5)])
    for r in rows:
        if math.hypot(r[0]-3730,r[1]-1500)<330 and np.hypot(p[:,0]-r[0],p[:,1]-r[1]).min()<6.6 and r[1]>1228.:continue
        if np.hypot(b[:,0]-r[0],b[:,1]-r[1]).min()<6.6 and r[1]>350.:continue
        out.append(r)
    for v,rows_ in ((ROAD,[(s,7.6 if s<262 else -8.6) for s in np.arange(34.,585.,42.)]),(BROAD,[(56.,-6.4),(66.,6.6),(104.,-6.6),(140.,6.6)])):
        for s,off in rows_:
            _,u = v.frame(float(s))
            x,z = v.at(float(s),off)
            # Right of the way the plan counts the turn against it, so the arm looks at the carriageway.
            k = -1. if off>0 else 1.
            out.append([x,z,round(math.atan2(k*u[0],k*u[1]),4),1])
    return out


def verge(rows):
    def near(p):
        x,z = p[0],p[2] if len(p)==6 else p[1]
        return 3600<x<3830 and 1222<z<1800 and ROAD._path(0.).query((x,z))[0]<16. or 3040<x<3200 and 330<z<520 and BROAD._path(0.).query((x,z))[0]<12. or any(_inside(np.array([(x,z)],float),q)[0] for q in OPEN)
    return [p for p in rows if not near(p)]


# ------------------------------------------------------------- small things
def _across(x, z, bearing, wide, colours, long_=3.4, step=.86):
    """Bars of a crossing: centre, bearing of the road, its width."""
    a = math.radians(bearing)
    u,n = (math.sin(a),-math.cos(a)),(math.cos(a),math.sin(a))
    k = int(wide/step*2)//2
    return [[round(x+n[0]*step*.5*(i-(2*k-1)/2),2),round(z+n[1]*step*.5*(i-(2*k-1)/2),2),round(u[0],4),round(u[1],4),long_,round(step*.44,2),colours[i%len(colours)]] for i in range(2*k) if colours[i%len(colours)]]


def _hump(x, z, bearing, wide):
    """Two rows of white squares over a speed hump."""
    a = math.radians(bearing)
    u,n = (math.sin(a),-math.cos(a)),(math.cos(a),math.sin(a))
    k = int(wide/.9)
    return [[round(x+n[0]*.9*(i-(k-1)/2+.22*e)+u[0]*e*d,2),round(z+n[1]*.9*(i-(k-1)/2+.22*e)+u[1]*e*d,2),round(u[0],4),round(u[1],4),.36,.46,"dcdad2"] for e in (-1,1) for d in (1.5,1.95) for i in range(k)]


def _side(road, s, kind, bearing, d=7.4):
    """Sign behind the southern shoulder: the panoramas lie 3 to 9 m north of the plan here."""
    return (*(round(float(v),1) for v in road.at(s,d)),bearing,kind)


def furniture():
    pole = lambda x,z,h,r,c="33302e",mat="enamel":[x,z,-.5,x,z,h,r,c,mat]
    rods,solids,wires = [],[],[]
    # Three concrete props that meet at the top (pan:ea_ko11).
    for x,z in ((3076.1,372.5),(3075.4,370.9),(3077.2,373.2)):rods.append([x,z,-.5,round(3076.2+(x-3076.2)*.12,2),round(372.2+(z-372.2)*.12,2),8.6,.13,"a9a498","stone"])
    # Black A-shaped pole on the island of Shosseinaya (pan:ea_sh00).
    for s in (-1,1):rods.append([round(2595.5+s*.84,2),round(1026.6+s*.53,2),-.5,round(2595.5+s*.06,2),round(1026.6+s*.04,2),9.,.12,"2b2826","planks"])
    rods.append([2594.98,1026.27,3.9,2596.02,1026.93,3.9,.08,"2b2826","planks"])
    rods.append([2595.3,1026.5,8.2,2595.7,1026.7,8.2,.1,"4a4a48","enamel"])
    # x, z, bearing the face looks at, kind
    signs = [(3782.6,1812.6,112.,"ped"),(3780.4,1820.6,-68.,"ped"),(3812.4,1819.6,120.,"main"),(3075.3,376.4,-35.,"back"),
        (3741.6,1234.,195.,"yield"),(3730.,1232.4,14.,"ped"),(3747.8,1196.6,257.,"ped"),(3744.9,1213.4,257.,"ped"),(3757.6,1462.6,-10.,"hump"),(3768.4,1488.,170.,"ped"),(3757.,1482.,-10.,"ped"),
        (3761.2,1538.,-20.,"round"),_side(BUGULMA,56.,"warn",268.),(4989.,868.,88.,"round"),_side(BUGULMA,196.,"warn",268.),
        _side(CHEREM,82.,"board",256.),_side(CHEREM,236.,"board",256.),_side(CHEREM,122.,"km",256.),_side(CHEREM,12.,"warn",256.),(-2862.,3362.,215.,"round")]
    marks = _across(3782.4,1816.3,-68.,5.6,("e2e0d8","d9ac2e"))+_across(3762.2,1485.,-3.,6.2,("e2e0d8","d9ac2e"))+_across(3720.4,1213.2,75.,7.4,("e2e0d8","d9ac2e"))+_across(3746.6,1206.2,75.,7.4,("e2e0d8","d9ac2e"))
    for x,z,b in ((3735.5,1233.,2.),(3763.,1468.4,3.),(3760.,1502.4,-8.)):marks += _hump(x,z,b,6.)
    marks += _lines(BUGULMA,3.6,16.,float(BUGULMA.cum[-1])-1.)+_lines(CHEREM,3.8,0.,176.)
    solids += balconies()
    # Yellow tube on the empty shell (pan:ga15).
    x,z,w,d,a = QUARTER.sites[88734636][0]["rect"]
    for s in (-1,1):solids.append([x,z,a,0.,3.3,round(s*(d*.5+.12),2),w,.08,.08,"d8a824","enamel"])
    for s in (-1,1):solids.append([x,z,a,round(s*(w*.5+.12),2),3.3,0.,.08,.08,d,"d8a824","enamel"])
    for s in (-1,1):
        for k in range(8):
            for y in (1.,4.):solids.append([x,z,a,round((k-3.5)*3.8,2),y,round(s*(d*.5+.01),2),1.25,1.5,.04,"25221f","enamel"])
    # Green bins at the lawn of number 1 (pan:ga10).
    for k in range(2):solids += [[3737.4+k*1.5,1614.8,1.86,0.,.12,0.,1.25,1.,1.,"33493c","enamel"],[3737.4+k*1.5,1614.8,1.86,0.,1.12,0.,1.35,.12,1.1,"22302a","enamel"]]
    kerbs = [[ROAD.at(float(s),3.62) for s in np.arange(26.,266.,8.)]]
    return dict(rods=rods,signs=[list(q) for q in signs],marks=marks,solids=solids,kerbs=[[list(p) for p in k] for k in kerbs],wires=wires)


def balconies():
    """Glazed balconies on the street front and white crosses between the windows: house, places, storeys, colour."""
    out = []
    for i,places,rows,tone,cross in ((254907468,(-9.4,-3.2,3.2,9.4),(3.2,),"2f4fb4",1),(254907598,(-12.6,-4.4,4.4,12.6),(3.2,),"2f4fb4",1),(254907480,(-3.6,3.6),(.5,3.4),"8a5a44",0),
            (254907449,(-10.5,10.5),(.5,3.4),"b9a89c",1),(254907529,(-8.6,8.6),(3.2,),"8f6a54",0),(254907595,(-11.,0.,11.),(3.2,),"8f6a54",0)):
        x,z,w,d,a = QUARTER.sites[i][0]["rect"]
        f = d*.5
        for u in places:
            for y in rows:
                out.append([x,z,a,u,y,f+.55,3.1,1.,1.1,tone,"enamel"])
                out.append([x,z,a,u,y+1.,f+.5,3.,1.45,1.,"8fa3ad","enamel"])
                out += [[x,z,a,round(u+k*.98,2),y+1.,f+1.02,.07,1.45,.06,"f0f0ec","enamel"] for k in (-1.5,-.5,.5,1.5)]
                out.append([x,z,a,u,y+2.45,f+.55,3.2,.1,1.2,"e9e8e2","enamel"])
        if cross:
            for k in np.linspace(-w*.5+2.2,w*.5-2.2,5):
                for ww,hh,yy in ((.8,.28,4.62),(.28,.8,4.36)):out.append([x,z,a,round(float(k),2),yy,f+.02,ww,hh,.03,"f2efe8","enamel"])
    return out
