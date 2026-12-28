"""Zavodskaya from the works road to the compound with red roofs.

One panorama shows the street, its mouth at the road of the industrial zone
(pan:atmos_jx1_1033): two roads parting round a tongue of grass with bushes,
young pines on the left, boards on legs, a white and green stele, broken
asphalt without kerbs or marking. No picture from the ground shows the
buildings. Their outlines, roofs, yards, hedges and cars come from the overhead
picture, the eaves from the length of the shadows (SHIFA, 9.8 m, gives the
scale). Walls, windows and doors are estimates.
Records are those of tools/agadullina.py, OSM outlines here take in the shadow
and lie 5 to 8 m north-west of the roofs.
"""
import math
import numpy as np
import agadullina as north
from agadullina import _row,_inside,corners,MAPLE,BIRCH,ROWAN,LILAC,HAZEL
from agadullina_outer import _doors,_belt,SPRUCE
from private_street import Street

PINE = 1
AXIS = [(1678.1,3748.2),(1702.1,3686.4),(1736.8,3631.5),(1744.,3615.7),(1749.5,3603.8),(1764.9,3580.3),(1864.1,3466.4),(1876.,3458.9),(1941.1,3383.6)]
WORKS = [(1697.,3744.),(1701.,3728.),(1709.,3711.),(1722.,3688.),(1737.,3664.),(1752.,3649.),(1770.,3638.),(1792.,3629.)]
ROAD = Street(AXIS,1033)
RED,SHEET,FELT = "bf3a2e","8fb3bb","5a5f5c"
CREAM,BRICK,GREY = "d9cfba","a9705a","b3aa9b"


def _house(rect, eaves, wall, fabric, roof, top, **more):
    return dict(rect=rect,eaves=eaves,wall=wall,fabric=fabric,roof=roof,top=top,socle=more.pop("socle",[.4,"85827b"]),aerial=1,open=more.pop("open",[]),**more)


SITES = {
    # Compound: long two-storey building along the yard, office, gatehouse, garage, two houses behind.
    379500841: [_house([1839.2,3428.,78.,17.6,.728-math.pi],6.6,CREAM,"plaster","hip",RED,rise=3.2,verge="8e2c24",
        open=_row(0,18,-36.,36.,4.1,1.5,1.5)+_row(0,6,-37.,-12.,1.1,1.5,1.5)+_row(0,6,12.,37.,1.1,1.5,1.5)+_doors(0,(-8.4,-3.6,3.6,8.4),3.4,3.,"7c8488")+[[0,0.,.1,1.3,2.2,"door","6b4a3c"]]
            +_row(2,16,-36.,36.,4.1,1.5,1.4)+_row(2,16,-36.,36.,1.1,1.5,1.4)+[[s,x,y,1.4,1.4,"window"] for s in (1,3) for x in (-4.5,0.,4.5) for y in (1.1,4.1)])],
    379500843: [_house([1893.4,3383.4,26.6,14.,.7],7.,CREAM,"plaster","hip",RED,rise=3.4,verge="8e2c24",dormers=[[0,-8.,1],[0,.5,1]],
        open=_row(0,6,-12.6,6.,4.3,1.5,1.6)+_row(0,6,-12.6,6.,1.1,1.5,1.6)+_row(2,8,-12.4,12.4,4.3,1.4,1.5)+_row(2,8,-12.4,12.4,1.1,1.4,1.5)+[[3,x,y,1.4,1.5,"window"] for x in (-3.6,0.,3.6) for y in (1.1,4.3)]),
        _house([1897.2,3394.6,7.6,6.4,.7],7.,CREAM,"plaster","gableend",RED,rise=2.6,verge="8e2c24",
            open=[[0,0.,.35,1.8,2.4,"glassdoor","dfe2e1"],[0,0.,4.3,2.2,1.6,"window"],[1,0.,4.3,1.3,1.5,"window"],[3,0.,4.3,1.3,1.5,"window"]],steps=[[0,0.,3.,1.4,.32]])],
    379500844: [_house([1895.2,3417.4,6.8,6.8,-.87],2.9,CREAM,"plaster","hip",RED,rise=1.9,verge="8e2c24",open=[[0,-1.4,1.,1.7,1.4,"window"],[0,1.7,.1,1.,2.1,"door","6b4a3c"],[1,0.,1.,1.5,1.4,"window"],[3,0.,1.,1.5,1.4,"window"]])],
    379500842: [_house([1831.,3384.2,18.6,11.2,-.82],4.2,CREAM,"plaster","hip",RED,rise=2.6,verge="8e2c24",open=_doors(0,(-6.2,-1.6,3.),3.4,3.,"7c8488")+[[0,7.2,1.1,1.3,1.4,"window"],[1,0.,1.1,1.5,1.4,"window"]])],
    379500845: [_house([1942.3,3356.8,40.,13.8,-.872],5.,CREAM,"plaster","hip",RED,rise=3.,verge="8e2c24",
        open=_row(0,9,-18.,18.,1.6,1.7,1.7)+_doors(2,(-14.,-7.,0.,7.),3.6,3.4,"7c8488")+[[2,14.,1.2,1.5,1.5,"window"],[3,0.,1.6,1.7,1.7,"window"],[1,0.,1.6,1.7,1.7,"window"]])],
    -300868: [_house([1918.8,3334.6,20.4,16.6,-.872+math.pi/2],3.7,"d8cdb6","brickw","hip","2f6d66",rise=3.6,verge="24544f",
        rect_note=0,open=_row(0,3,-7.,3.,1.,1.5,1.5)+[[0,5.6,.3,1.1,2.2,"door","6b4a3c"]]+_row(2,3,-7.,7.,1.,1.4,1.4)+_row(1,3,-8.,8.,1.,1.5,1.5)+_row(3,3,-8.,8.,1.,1.5,1.5))],
    # South-western yard: felt roofs, sheet roofs, a round hangar.
    379502431: [_house([1708.4,3550.,21.4,13.,-.87],4.,BRICK,"brickw","flat",FELT,open=_doors(0,(-7.,-2.),3.4,3.2,"6a7276")+_row(0,2,2.,10.,1.4,1.6,1.4)+_row(2,4,-9.,9.,1.6,1.5,1.2))],
    379502432: [_house([1705.2,3615.6,23.6,13.6,-.83],4.6,GREY,"brickw","flat",FELT,coping="dfe0dc",open=_row(0,6,-10.8,10.8,1.4,1.8,1.7)+_doors(1,(0.,),3.2,3.2,"6a7276")+_row(2,5,-10.,10.,1.6,1.6,1.4)+[[3,0.,.1,1.2,2.1,"door","5a4a42"]])],
    379502433: [_house([1739.8,3571.,30.6,10.4,-.857],3.6,GREY,"stone","gable",SHEET,rise=1.5,verge="c9cdca",open=_row(0,7,-13.6,13.6,1.2,1.4,1.4)+_doors(2,(-10.,-3.,4.),3.2,2.9,"6a7276")+[[2,10.,.1,1.1,2.1,"door","5a4a42"]])],
    -300865: [_house([1673.,3627.6,48.,13.4,.42],4.4,BRICK,"brickw","flat",FELT,coping="b9bcb8",open=_doors(2,(-18.,-9.,0.,9.),3.6,3.4,"6a7276")+_row(0,9,-22.,22.,1.8,1.8,1.4)+[[1,0.,1.6,1.8,1.4,"window"]])],
    -300866: [_house([1710.,3509.6,28.4,13.4,-.2],.9,"a9bcc2","steel_wall","vaultx","a3c0c8",rise=4.6,open=[[1,0.,.05,4.,3.8,"slider","7f9298"]])],
    -300867: [_house([1782.8,3529.4,12.6,10.4,-.63],3.4,GREY,"stone","gable","a9bdc3",rise=1.7,verge="d5d9d8",open=_doors(2,(-2.4,),3.2,2.8,"6a7276")+_row(0,3,-5.,5.,1.1,1.3,1.3)),
        _house([1777.,3538.4,6.,4.2,-.63],2.4,"c9cdca","steel_wall","shed","dfe4e4",open=[[2,0.,.1,1.,2.,"door","6a7276"]])],
    # Works behind the slab wall. The survey has five storeys for the long shed.
    379502300: [_house([1984.,3553.,17.,90.,-.25],6.6,"b9c6c9","steel_wall","gableend","93bcc8",rise=1.5,verge="c9d3d5",open=_row(3,14,-42.,42.,3.6,3.,1.2)+_row(1,14,-42.,42.,3.6,3.,1.2)+_doors(2,(0.,),4.2,4.4,"5f6a70"))],
    379502302: [_house([1916.,3503.8,41.,12.,-.25],5.9,GREY,"brickw","flat",FELT,open=_row(0,11,-19.4,19.4,1.1,1.5,1.5)+_row(0,11,-19.4,19.4,3.9,1.5,1.5)+_row(2,11,-19.4,19.4,1.1,1.5,1.5)+_row(2,11,-19.4,19.4,3.9,1.5,1.5)),
        _house([1941.,3498.4,7.6,13.,-.25],4.2,"b9c6c9","steel_wall","shed","93bcc8"),
        _house([1875.4,3533.,12.4,36.6,-.25],4.4,GREY,"brickw","flat",FELT,coping="b9bcb8",open=_doors(1,(-12.,-4.,4.,12.),3.4,3.2,"6a7276")+_row(3,7,-16.,16.,1.8,1.7,1.3))],
    379502303: [_house([1948.6,3525.6,12.4,13.,-.25],4.4,GREY,"brickw","flat",FELT,open=_doors(3,(0.,),3.4,3.2,"6a7276")+_row(0,3,-4.6,4.6,1.4,1.5,1.4))],
    379502304: [_house([1963.4,3576.,12.,24.,-.25],4.8,GREY,"brickw","flat",FELT,open=_doors(3,(-6.,3.),3.4,3.4,"6a7276")+_row(1,5,-10.,10.,1.6,1.6,1.4)),
        _house([1954.,3551.6,12.4,9.,-.25],3.8,BRICK,"brickw","flat",FELT,open=_doors(0,(0.,),3.2,3.,"6a7276"))],
}
for _g in SITES.values():
    for _v in _g:_v.pop("rect_note",None)

ROAD.lines = [
    # Slab wall of the works along the south-eastern side, a pale one round the machine yard.
    ([(1763.,3627.6),(1796.,3592.),(1838.,3543.),(1872.,3506.),(1899.,3475.),(1922.,3447.6),(1950.,3417.),(1986.,3378.)],"slab",2.2,"bdb8ab","a39d90",3.),
    ([(1806.,3408.),(1789.,3393.6),(1762.,3372.),(1736.,3350.)],"slab",2.2,"cfcabd","b5afa2",3.),([(1812.4,3303.),(1834.,3325.),(1855.8,3347.),(1874.,3326.),(1892.6,3306.)],"slab",2.2,"cfcabd","b5afa2",3.),
    # Low rail fences of the compound, open at the two gates.
    ([(1873.8,3447.6),(1880.,3440.8),(1884.6,3435.6)],"bars",1.6,"6a3a34","6a3a34",2.5),([(1889.,3431.),(1892.4,3427.2),(1896.4,3422.8)],"bars",1.6,"6a3a34","6a3a34",2.5),
    ([(1907.4,3408.8),(1916.,3399.),(1925.,3388.6),(1933.2,3379.4)],"bars",1.6,"6a3a34","6a3a34",2.5),([(1892.,3414.),(1880.,3403.8),(1866.,3392.),(1851.4,3379.6),(1858.6,3368.4)],"bars",1.4,"6a3a34","6a3a34",2.5),
]


def _strip(points, wide):
    from shapely import LineString
    return [(round(x,1),round(z,1)) for x,z in LineString(points).buffer(wide*.5,cap_style="flat",join_style="round",quad_segs=3).exterior.coords[:-1]]


PAVED,DIRT,LAWN = ("paved",.86),("dirt",.88),("grass",1.)


def _verge(near, far, side):
    """Grass beside the carriageway. The plan has pavements there, the overhead picture none."""
    from shapely import LineString
    line = LineString([(1689.5,3719.)]+AXIS[1:-1]+[(1934.,3391.8)])
    a,b = (list(line.offset_curve(side*d,join_style="mitre").coords) for d in (near,far))
    return [(round(x,1),round(z,1)) for x,z in a+b[::-1]]


GROUND = [
    (_verge(4.6,11.,1),LAWN),(_verge(4.6,11.,-1),LAWN),
    # Mouth of the street and the works road beside it (atmos_jx1_1033).
    ([(1672.,3748.),(1681.,3741.),(1685.,3728.),(1688.6,3739.),(1693.,3739.),(1697.,3728.),(1705.6,3734.),(1709.,3748.)],PAVED),(_strip(WORKS,8.4),PAVED),
    ([(1770.,3633.),(1798.,3603.),(1814.,3582.),(1821.,3583.),(1828.,3620.),(1800.,3634.)],DIRT),([(1745.,3654.),(1757.,3645.),(1766.,3652.),(1764.,3666.),(1755.,3672.)],DIRT),
    # South-western yard with its loop and the lane to the shed.
    (_strip([(1739.,3614.),(1726.,3602.),(1714.,3584.),(1708.,3570.)],11.),DIRT),(_strip([(1712.,3578.),(1724.,3556.),(1745.,3539.),(1772.,3524.)],7.),DIRT),
    (_strip([(1710.,3571.),(1692.,3560.),(1672.,3555.),(1655.,3561.),(1645.,3577.),(1646.,3593.),(1662.,3603.)],4.6),DIRT),(_strip([(1712.,3576.),(1696.,3584.),(1680.,3596.),(1664.,3604.)],5.),DIRT),
    # Compound: yard of the long building, drive of the office, loop to the houses, machine yard.
    ([(1828.4,3396.6),(1842.,3381.4),(1850.6,3380.6),(1890.6,3414.6),(1896.,3423.),(1875.,3446.4)],PAVED),([(1858.,3376.),(1866.,3368.),(1875.,3383.),(1893.,3401.),(1908.,3407.6),(1899.,3414.6),(1880.,3399.)],PAVED),
    (_strip([(1862.,3371.),(1874.,3362.),(1888.,3347.),(1899.,3343.4),(1910.,3350.),(1922.,3357.6),(1931.,3352.),(1947.,3333.)],4.6),PAVED),(_strip([(1862.,3371.),(1851.,3355.),(1836.,3346.)],4.),DIRT),
    ([(1762.,3350.),(1776.,3334.),(1804.,3324.),(1826.,3336.),(1848.,3352.),(1838.,3368.),(1818.,3376.),(1806.,3392.),(1786.,3380.)],DIRT),
    # Cars stand on both sides of the last hundred metres.
    ([(1876.,3449.4),(1897.,3426.),(1909.,3411.6),(1935.,3382.4),(1944.,3390.),(1926.,3412.),(1898.,3444.),(1880.,3464.),(1866.,3463.)],PAVED),([(1880.,3464.),(1897.,3444.),(1907.,3447.),(1887.,3469.)],DIRT),
    (_strip([(1940.,3385.),(1956.,3370.),(1970.,3355.),(1977.,3340.)],3.),DIRT),
]
_W,_E = (-.755,-.656),(-.7,-.714)
CARS = [(1911.,3412.4,*_W),(1914.2,3408.8,*_W),(1919.4,3402.8,*_W),(1922.6,3399.2,*_W),(1928.6,3392.2,*_W),(1931.8,3388.6,*_W),
    (1886.2,3462.,*_E),(1889.4,3458.6,*_E),(1892.6,3455.2,*_E),(1896.4,3450.8,*_E),(1899.6,3447.2,*_E),(1866.,3400.4,.66,.75),(1873.6,3407.,.66,.75),(1877.4,3414.,.75,-.66),(1702.4,3730.6,.3,-.95)]


def _plants():
    rng = np.random.default_rng(1033)
    out = []
    # Front rows of the young pines left of the mouth, the wood behind them is that of the plan.
    for i in range(9):
        for j in range(8):
            x,z = 1684.-4.2*i-1.6*(j%2),3733.-4.2*j
            if x<1675.+(3733.-z)*.36:out.append((x+rng.uniform(-.5,.5),z+rng.uniform(-.5,.5),SPRUCE if (i+j)%3 else PINE,rng.uniform(.25,.36)))
    # Bushes on the tongue between the two roads.
    out += [(1691.2,3735.6,HAZEL,1.25),(1691.8,3732.4,LILAC,1.),(1692.4,3724.,MAPLE,.52),(1694.2,3721.,HAZEL,1.5),(1697.2,3714.4,HAZEL,1.3),(1700.6,3707.4,LILAC,1.4),(1704.4,3700.,HAZEL,1.4),(1709.,3692.,MAPLE,.45),(1713.6,3684.,LILAC,1.3),(1719.6,3675.,HAZEL,1.3)]
    # Clipped row along the yard and the front fence, as counted from above.
    out += [(1853.+3.05*i,3383.4+2.6*i,HAZEL,.34) for i in range(13)]+[(1910.+2.3*i,3404.4-2.7*i,HAZEL,.32) for i in range(10)]
    # Undergrowth along the slab wall and between the long shed and the road; the verges are bare from above.
    out += _belt([(1776.,3609.),(1836.,3541.),(1890.,3480.)],9.,[HAZEL,MAPLE,LILAC],.8,11)+_belt([(1746.,3592.),(1760.,3571.)],5.,[HAZEL,LILAC],.7,12)
    return out


PLANTS = _plants()
# Thickets of the overhead picture take the trees that stand on yards and roofs.
WOODS = [[(1692.,3404.),(1782.,3398.),(1846.,3462.),(1800.,3510.),(1745.,3486.),(1692.,3480.)],[(1730.,3692.),(1764.,3676.),(1782.,3722.),(1760.,3738.),(1718.,3734.)],[(1652.,3490.),(1688.,3488.),(1690.,3530.),(1656.,3540.)]]
BOX = (1640.,3300.,2006.,3750.)


def rects():
    return [v["rect"] for g in SITES.values() for v in g]


def _held(points):
    """Roofs, yards and roads, with room for a crown."""
    from shapely import Polygon,LineString,unary_union,contains_xy
    if not hasattr(_held,"area"):
        _held.area = unary_union([Polygon(corners(r,2.4)) for r in rects()]+[Polygon(p).buffer(0).buffer(1.2) for p,_ in GROUND]+[LineString(AXIS).buffer(6.6)]+[LineString(q[0]).buffer(1.) for q in ROAD.lines])
    q = np.asarray(points,float)
    return contains_xy(_held.area,q[:,0],q[:,1])


def _blocked(x, z):
    """A plant of the list keeps off walls and the two carriageways only."""
    return any(_inside([(x,z)],corners(r,1.))[0] for r in rects()) or _axis.query((x,z))[0]<4.6 or bool(_inside([(x,z)],_strip(WORKS,8.4))[0])


def trees(tr, height):
    from scipy.spatial import cKDTree
    q = tr[:,[0,2]].astype(float)
    box = (q[:,0]>BOX[0])&(q[:,0]<BOX[2])&(q[:,1]>BOX[1])&(q[:,1]<BOX[3])
    k = np.flatnonzero(box)
    plants = np.array([p[:2] for p in PLANTS])
    k = k[_held(q[k])|(cKDTree(plants).query(q[k])[0]<1.6)]
    rng = np.random.default_rng(10330)
    stand = [tuple(p) for p in np.delete(q[box],[],0)]
    for i in k:
        for _ in range(6000):
            wood = WOODS[int(rng.integers(len(WOODS)))]
            x,z = (rng.uniform(min(p[a] for p in wood),max(p[a] for p in wood)) for a in (0,1))
            if _inside([(x,z)],wood)[0] and not _held([(x,z)])[0] and min(math.dist((x,z),p) for p in stand)>2.6:break
        else:raise ValueError("no room in the thickets of Zavodskaya")
        tr[i,:3] = x,height(x,z)-.12,z
        stand.append((x,z))
    rows = [(x,height(x,z)-.1,z,kind,size,rng.uniform(0,6.283)) for x,z,kind,size in PLANTS if not _blocked(x,z)]
    print("Zavodskaya:",len(k),"trees moved,",len(rows),"planted",flush=True)
    return np.vstack((tr,np.array(rows))).astype("<f4")


_axis = ROAD._path(0.)


def bare(q):
    """Neither kerb nor walk nor marking (atmos_jx1_1033)."""
    return bool(1660<q.real<1960 and 3370<q.imag<3745 and _axis.query((q.real,q.imag))[0]<9.)


unlined = bare
