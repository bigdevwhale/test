"""Private houses of Vishnyovaya, Novostroyka, Shirokaya and lower Lesnaya,
and with the numbers of tools/far_lanes.py those of Meditsinskaya, Sosnovy Bor,
Pionerskaya, Podlesnaya and Kuznechnaya, with tools/podlesny.py those of
Zarechnaya and the four streets of Podlesny.

Roofs (place, size, direction of the ridge, colour) are read on the overhead
picture. Yandex panoramas of 26.05.2025 (vi2, no1, no3, no4, av_s1169,
av_s1169x1) and 25.05.2025 (le1, le4, sh1, sh14, sh16), July 2025 (sh15) show
the houses, fences and thickets on the corners with Oktyabrskaya, Nagornaya
and Chaikovskogo. All other walls, windows, fences and gates are estimates.

Imported by tools/market_lanes.py, which adds STREETS to its own.
"""
import math
import numpy as np
import far_lanes
import podlesny
from edge_street import cut
from market_lanes import Lane

# Bends of the plan that lie 4 to 8 m off the road of the picture.
NODES = {351667230:(2570.3,44.),318908159:(2624.,61.),1025552746:(2238.5,-267.)}

# Vishnyovaya is missing on the plan. Its asphalt is laid by drives_world.
CHERRY = Lane([(1692.,-868.),(1681.,-858.),(1665.7,-834.),(1650.4,-823.),(1636.,-808.8),(1621.6,-798.),(1609.,-781.),(1612.6,-771.),(1618.,-763.),(1631.5,-755.7),(1645.,-748.5),(1658.5,-736.8),(1669.,-729.6),(1690.,-714.)],1206)
GROWN = Lane([(1716.5,-965.2),(1906.7,-823.2)],1169)
CROSS = Lane([(1955.4,-885.1),(1906.7,-823.2),(1859.1,-737.)],1170)
WIDE = Lane([(2112.8,-173.7),(2154.4,-123.4),(2245.4,-28.9),(2272.7,-4.2),(2322.,40.4)],1103)
UPPER = Lane([(2314.4,-64.9),(2288.6,-78.),(2192.6,-140.1),(2198.1,-152.5),(2195.2,-197.5),(2204.6,-223.1),(2238.5,-267.),(2283.2,-337.1)],1104)
EAST = Lane([(2478.,18.4),(2570.3,44.),(2624.,61.),(2730.3,85.6)],1105)
SLOPE = Lane([(2040.,-448.8),(2157.4,-325.8),(2172.1,-310.6)],1058)
MED,PINES,PIONEER,HOLLOW,SMITH,KLEN,BER,DUB,SIR,ZAR = FAR = tuple(Lane(far_lanes.AXES[k],far_lanes.SEEDS[k]) for k in far_lanes.H)
LINK = [(2152.,-124.),(2172.,-128.),(2185.,-137.),(2194.,-148.)]
OKTYABRSKAYA = [(2079.4,-575.2),(2029.8,-625.),(1954.,-670.7),(1875.4,-722.5),(1859.1,-737.),(1830.9,-758.8),(1762.1,-815.3),(1710.6,-864.5),(1699.1,-876.9)]
BEHIND = [(1733.,-848.),(1738.,-866.),(1743.,-880.),(1752.,-897.),(1757.,-908.),(1768.,-922.)]
FIELD = [(1886.,-787.),(1867.,-807.),(1862.6,-820.),(1857.6,-840.),(1857.,-856.)]
SIDE = [(1609.,-775.),(1606.,-763.),(1598.5,-751.),(1585.,-740.)]
# Oval lawn before the cream house, its drive runs round it: vi2.
LAWN = (1705.6,-856.)
_ring = lambda a,b,t:(round(LAWN[0]+a*math.cos(t)*.77-b*math.sin(t)*.64,2),round(LAWN[1]+a*math.cos(t)*.64+b*math.sin(t)*.77,2))
FORE = [_ring(12.6,7.8,math.radians(v)) for v in range(-24,205,12)]
INNER = [(1742.,-826.),(1722.,-834.),(1708.,-846.8)]
OWN = [[tuple(map(float,p)) for p in s.axis] for s in (CHERRY,GROWN,CROSS,WIDE,UPPER,EAST,SLOPE,*FAR)]
ROADS = [*OWN,OKTYABRSKAYA,[(1690.,-714.),(1700.,-706.)],
         [(2272.7,-4.2),(2400.2,111.1)],[(2314.4,-64.9),(2478.,18.4)],[(2283.2,-337.1),(2315.5,-340.7)],
         [(2724.,-92.3),(2624.,61.)],[(2662.7,251.9),(2730.3,85.6),(2758.9,40.6)],[(2172.1,-310.6),(2204.,-346.)],[(2078.9,-220.7),(2151.9,-289.9),(2172.1,-310.6)],
         [(2460.8,41.3),(2478.,18.4),(2522.1,-43.5)],[(2594.5,106.5),(2558.6,211.)],
         [(1465.,-1408.),(1437.3,-1336.8),(1417.,-1285.)],[(2511.,-478.5),(2488.,-497.),(2478.,-503.)],[(2541.,-504.),(2539.,-535.)],
         [(2392.,-291.),(2439.8,-262.6),(2560.,-189.)],[(2230.,-407.),(2246.,-391.95),(2290.,-350.)],*podlesny.NEXT]
LANES = [LINK,BEHIND,FIELD,SIDE,FORE,INNER]


def _nearest(p, lines):
    best = None
    for line in lines:
        for a,b in zip(line,line[1:]):
            v = np.subtract(b,a)
            t = float(np.clip(np.subtract(p,a)@v/(v@v),0,1))
            q = np.add(a,v*t)
            d = float(np.hypot(*(q-p)))
            if best is None or d<best[0]:best = d,q,v/np.hypot(*v)
    return best


def _shape(r):
    from shapely import Polygon
    x,z,w,d,a = r[:5]
    c,q = math.cos(a),math.sin(a)
    return Polygon([(x+u*w/2*c-v*d/2*q,z+u*w/2*q+v*d/2*c) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))])


def _clear(rect):
    """Shift of a few metres off the plan's roads, which lie beside those of the picture."""
    from shapely.geometry import LineString
    from shapely.ops import nearest_points
    lines = [(LineString(w),5.9 if w is OKTYABRSKAYA else 4.1) for w in ROADS]+[(LineString(w),2.9) for w in LANES]
    x,z,*rest = rect
    for _ in range(12):
        body = _shape([x,z,*rest])
        far = min(((g.distance(body)-need,g,need) for g,need in lines),key=lambda v:v[0])
        if far[0]>=0:break
        q = far[1].interpolate(far[1].project(body.centroid))
        v = np.array((x-q.x,z-q.y))
        x,z = np.array((x,z))+v/max(np.hypot(*v),.1)*min(.6,.1-far[0])
    return [round(float(x),2),round(float(z),2),*rest]


def _rect(x, z, l, w, ridge=None, side=None, look=None):
    """Rectangle whose front looks at the nearest road, and the roof: s ridge along it, d gable to it."""
    d,q,u = _nearest((x,z),ROADS+LANES)
    if ridge is None:ridge = math.degrees(math.atan2(u[1],u[0]))
    look = (q-(x,z))/max(d,.1) if look is None else look
    best = None
    for k in range(4):
        a = math.radians(ridge)+k*math.pi/2
        if side and side!="sd"[k%2]:continue
        v = -math.sin(a)*look[0]+math.cos(a)*look[1]
        if best is None or v>best[0]+1e-6:best = v,a,k%2
    a = (best[1]+math.pi)%(2*math.pi)-math.pi
    return ([x,z,l,w,round(a,4)],"s") if best[2]==0 else ([x,z,w,l,round(a,4)],"d")


BRICK = ("c4b49a","b98f70","c6b393","bfa88a","a9785a","b48a6a","c9b99d","cdbb9d","b08565","d0c3a6")
WOOD = ("7d8f86","8f7f66","6f8d9a","a58a63","7c6a58","93a08c","b0a07e","5f7f8c")
SIDING = ("d9d6c8","c9cfcb","d8c9a4","b9c7cf","cfc4ae")


def _wall(rng):
    k = rng.random()
    if k<.62:return str(rng.choice(BRICK)),"brickw",{}
    if k<.85:return str(rng.choice(WOOD)),"planks",dict(planks=1)
    return str(rng.choice(SIDING)),"siding_wall",{}


def _house(rng, row):
    x,z,l,w,ridge,top,*more = row
    more = dict(more[0]) if more else {}
    rect,roof = _rect(x,z,l,w,ridge,more.pop("side",None),more.pop("look",None))
    wall,fabric,extra = _wall(rng)
    area = l*w
    roof = "hip" if more.pop("hip",0) else roof
    short = min(l,w)
    rise = short*(.27 if roof=="hip" else rng.uniform(.29,.36))
    eaves = 2.9+.2*(area>140)+rng.uniform(0,.15)
    out = dict(front=int(np.clip(round(rect[2]/3.6),2,5)),left=int(np.clip(round(rect[3]/4.6),1,3)),right=int(np.clip(round(rect[3]/4.6),1,3)),**extra)
    if roof!="hip":out["gable"] = wall
    if rng.random()<.35:out["verge"] = "e2e3de"
    for k in ("eaves","roof","rise","wall","fabric"):
        if k in more:
            v = more.pop(k)
            if k=="eaves":eaves = v
            elif k=="roof":roof = v
            elif k=="rise":rise = v
            elif k=="wall":wall = v;out["gable"] = v
            else:
                fabric = v
                out.pop("planks",0)
                if v=="planks":out["planks"] = 1
    out.update(more)
    return _clear(rect),round(float(eaves),2),roof,round(float(rise),2),wall,fabric,top,out


def _shed(rng, row):
    x,z,l,w,*rest = row
    ridge = rest[0] if rest and not isinstance(rest[0],str) else None
    top = next((r for r in rest if isinstance(r,str)),str(rng.choice(("93a2a8","a4b0b3","8f8a80","9a8f84","a9b1b1"))))
    more = rest[-1] if rest and isinstance(rest[-1],dict) else {}
    wall,fabric = ("8a7a66","planks") if rng.random()<.45 else (("a99c88","brickw") if rng.random()<.5 else ("a5adaf","siding_wall"))
    rect,roof = _rect(x,z,l,w,ridge,"s")
    out = dict(front=0,left=0,right=0,back=0,gable=wall,shed=1)
    if fabric=="planks":out["planks"] = 1
    row = [_clear(rect),round(2.3+.03*min(l,w),2),"s",round(min(w*.17,1.5),2),wall,fabric,top,out]
    for k,i in (("eaves",1),("roof",2),("rise",3),("wall",4),("fabric",5)):
        if k in more:row[i] = more[k]
    if "wall" in more:out["gable"] = more["wall"]
    if "roof" in more and more["roof"]=="hip":out["hip"] = 1
    if "door" in more:out["door_"] = more["door"]
    return tuple(row)


# x, z, along the ridge, across it, direction of the ridge in degrees, roof.
H,S = {},{}
H[CHERRY] = [
    (None,1622.,-818.7,17.,12.,33.,"a39088",dict(hip=1)),(1447079866,1606.,-795.9,16.,14.,None,"a08a7c",dict(hip=1)),(None,1629.7,-781.8,15.,11.,35.,"a9bccb",dict(hip=1)),
    (None,1569.4,-762.9,22.,7.,-53.,"a8404a"),(None,1589.2,-764.7,14.,13.,33.,"a23c46"),(None,1612.6,-746.7,17.,12.,33.,"9b877f",dict(hip=1)),
    (None,1634.2,-721.5,24.,18.,35.,"9b8a84",dict(hip=1,eaves=5.6)),(None,1662.,-717.4,12.,9.,None,"3f52b0",dict(hip=1)),
    (None,1666.6,-762.,17.,13.,35.,"c04048",dict(hip=1)),(-300831,1666.2,-810.1,16.,12.,38.,"9a877f"),(None,1670.7,-778.6,9.,8.,35.,"c3ccd0"),
    (None,1684.7,-777.3,12.,9.,35.,"a5b4c0"),(None,1672.9,-742.6,14.,11.,35.,"9a877f"),(None,1693.8,-732.2,11.,17.,-52.,"8296ab"),(None,1718.5,-720.1,13.,15.,40.,"8296ab"),
    # Cream house over the lawn: brown verge, tall middle window. vi2, av_s1206.
    (1442283743,1683.,-836.6,14.,13.,-48.,"54403a",dict(side="d",look=(.67,-.74),eaves=3.7,rise=4.,wall="ddd3b8",fabric="plaster",verge="4a2f27",front=2,left=3,right=2,middle=1,stack="7c5240")),
    # White gable under red sheets on its left.
    (-300832,1702.,-814.5,12.,10.,35.,"c23a48",dict(wall="e2e0d6",fabric="siding_wall",verge="b43440",rise=4.,eaves=3.1)),
    # Brown hipped house, white tower house under green sheets: no1.
    (None,1723.7,-794.6,12.,11.,None,"6b4c40",dict(hip=1,wall="8a7a68",fabric="brickw",rise=3.2)),
    (-300833,1735.9,-773.,11.5,11.,None,"2f9a62",dict(hip=1,eaves=5.8,rise=4.2,wall="dedbcd",fabric="plaster",front=2,left=2,right=2)),
    (None,1755.4,-779.,11.,9.,-50.,"2f6b50",dict(wall="8a4a36",fabric="brickw",verge="2a5a44")),
    (1451085515,1750.6,-753.9,18.,12.,40.,"8a5a48"),(None,1763.6,-742.6,12.,12.,-50.,"c4ced2"),(None,1777.5,-760.,10.,10.,None,"b9cfc4",dict(hip=1)),
]
S[CHERRY] = [(1599.,-767.,6.,5.,35.,"dfe4e4"),(1630.2,-740.,8.5,4.5,-50.),(1655.4,-814.2,8.,6.,38.,"9a877f"),(1683.4,-769.5,8.,4.,-52.,"a5b4c0"),(1704.7,-801.5,7.5,5.,40.,"c23a48"),(1787.9,-748.7,11.,6.,-45.,"dfe4e4"),
    # Low blue and white garage of the red-roofed house, garage under a green pyramid.
    (1715.5,-820.6,8.,7.,38.,"c23a48",dict(wall="dfe5ea",fabric="siding_wall",eaves=2.9,door="aeb9c4")),
    (1742.4,-792.,7.6,7.4,None,"2c9c58",dict(roof="hip",rise=2.7,eaves=3.,wall="b4ad9b",fabric="brickw",door="7f8688")),
    # Brown brick wing behind the cream house.
    (1694.4,-826.4,6.4,5.4,42.,"54403a",dict(wall="6b4636",fabric="brickw",eaves=4.6,rise=1.2))]
H[GROWN] = [
    (None,1709.1,-991.6,13.,11.,33.,"b0484e"),(-200161,1739.,-969.7,14.,10.5,-57.,"5f8f92"),(-200162,1771.2,-946.8,15.,13.,40.,"8ea3b3"),(-200163,1782.4,-928.6,10.,9.,37.,"b4c2ca"),
    (None,1805.3,-910.8,10.,10.,-57.,"d0dbe0"),(-200164,1814.7,-905.7,8.,11.,37.,"8e7b70"),(None,1830.4,-933.8,10.,7.,35.,"3b50b4"),(None,1785.2,-904.8,9.,6.,-50.,"5f9b66"),
    (None,1760.5,-877.7,10.,14.,37.,"c9d6dc"),(1470917419,1834.,-889.5,14.,10.,38.,"96837a"),(1442594821,1863.9,-876.6,13.,11.,38.,"a3a2a4"),
    (-200167,1830.9,-860.1,11.,13.,-52.,"7f98ad"),(-200165,1882.5,-860.6,13.,13.,-50.,"8ca4b8"),(1467855192,1831.5,-796.9,12.,14.,-50.,"dfe6e8"),
    (None,1847.4,-822.4,22.,14.,62.,"3a49b0",dict(eaves=3.4)),(-300835,1809.8,-814.9,11.,13.,-48.,"e3e8ea"),
    # Beige brick under green sheets behind the dark green fence: av_s1169.
    (-300834,1787.,-833.5,14.,13.,42.,"2f8a74",dict(side="s",wall="b58c6c",fabric="brickw",rise=3.6,eaves=3.,front=4,verge="2a6f5e")),
    # Dark logs under a grey gambrel roof, glazed balcony over the middle bay: no4.
    (-300830,1711.,-901.,14.,10.,38.,"a3afb6",dict(side="s",roof="mansard",rise=4.4,eaves=2.9,wall="54392c",fabric="planks",gable="54392c",front=2,balcony=1,verge="8d989c")),
]
S[GROWN] = [(1754.4,-987.9,22.,6.,35.,"b4a894"),(1754.9,-977.1,10.,7.5,-57.),(1786.2,-962.7,15.,6.,37.),(1799.2,-956.1,17.,6.,37.,"c9d9e6"),(1791.3,-921.6,8.,7.),
    (1782.,-894.5,8.,5.,-48.,"3f8f8c"),(1797.4,-875.4,12.,5.,48.),(1801.6,-882.3,8.,7.,"8b98a6"),(1857.7,-868.8,13.,4.,38.),(1843.8,-856.5,7.,6.5),(1868.,-858.,7.,3.5,-50.,"3f8f8c"),(1864.5,-840.5,8.,7.),
    (1840.5,-836.1,24.,7.,-30.,"b8bcc4"),(1823.,-787.4,7.,3.,"45a9a4"),(1810.9,-798.,9.,8.),(1838.,-782.6,6.,5.),(1846.4,-799.,8.,5.,-35.,"3f62b4"),(1848.5,-790.8,7.,6.),
    # White brick garage with a dark green door at the end of the drive.
    (1773.,-836.5,6.2,7.,42.,"8b7a68",dict(wall="d6d3c8",fabric="brickw",eaves=3.2,rise=1.1,door="1f3f35"))]
H[CROSS] = [
    (-200166,1898.,-841.,15.,12.,38.,"8e7d76"),(None,1913.4,-843.6,8.,8.,None,"8fb0cc",dict(hip=1)),(-200168,1881.5,-819.3,13.,11.,38.,"8e7a72"),(-200173,1941.8,-853.4,14.,12.,38.,"94827c"),
    (-200172,1931.,-825.5,11.,7.,-52.,"a9a68e"),(None,1933.,-841.5,12.,7.,30.,"9db4c6"),(-200171,1917.6,-804.9,12.,9.,-58.,"a39c8e"),(-200169,1866.5,-791.1,15.,12.,50.,"8e7b73"),
    (-200170,1891.4,-763.6,13.,12.,-60.,"c2434e"),(-300840,1914.,-750.3,13.,10.,25.,"4b8c90")]
S[CROSS] = [(1884.5,-847.,6.,6.),(1903.1,-853.9,7.,5.),(1924.8,-856.5,6.,5.5),(1919.6,-816.3,8.,3.6,33.),(1896.7,-777.3,7.,5.,"c2434e")]
H[WIDE] = [
    (-300720,2127.5,-171.7,12.,11.,-36.,"8ea6ba"),(-300721,2112.7,-158.7,12.,11.,36.,"8f7b73"),(None,2126.6,-131.8,11.,8.,48.,"9b968a"),(-300722,2113.6,-120.5,13.,9.,52.,"8b807a"),(None,2100.6,-115.3,14.,10.,52.,"a9b4b2"),
    (-300723,2147.,-105.,11.,12.,-42.,"8ea3b3"),(None,2132.,-102.,12.,11.,None,"c3d4de"),(-300734,2163.4,-141.3,15.,11.,-38.,"b8b49f"),(-300735,2184.6,-157.4,10.,12.,38.,"93b0b4"),
    (-300724,2132.5,-80.9,10.,11.,43.,"b5525c"),(-300725,2147.6,-78.6,14.,10.,-42.,"3f7cc0"),(-300726,2163.,-86.2,16.,10.,-42.,"8497a8"),(-300727,2179.5,-69.8,14.,9.,-42.,"a9b8b6"),(None,2169.3,-48.4,12.,8.,40.,"aca898"),
    (-300728,2207.6,-34.9,12.,10.,40.,"b4c6d4"),(-300729,2226.5,-22.,11.,10.,-50.,"b5525c"),(None,2241.5,-7.2,11.,8.,30.,"b08a76"),(-300744,2196.8,-118.8,13.,13.,-40.,"b9cdd6"),(-300746,2192.5,-103.6,10.,8.,None,"a9bcc4"),
    (-300745,2215.3,-107.1,16.,8.,-50.,"b4c8d2"),(1499001714,2224.,-97.9,11.,9.,-50.,"aca898"),(-300747,2222.6,-81.4,18.,10.,38.,"9fb2be"),(-300748,2254.,-80.3,12.,13.,-55.,"b8404a"),
    (-300730,2256.5,18.4,13.,12.,-45.,"3f74c0"),(None,2250.4,33.4,18.,8.,-45.,"8fa0ae"),(-300731,2270.,30.6,12.,12.,-45.,"4a8ad0"),(-300732,2284.5,43.6,11.,12.,-45.,"8fa6b4"),(-300733,2297.6,60.4,14.,12.,-45.,"b8404a"),
    (None,2266.8,-31.5,11.,9.,None,"7a7674")]
S[WIDE] = [(2133.5,-163.,10.,4.,-42.),(2101.5,-160.8,7.,6.),(2098.4,-150.,9.,4.,-55.),(2116.9,-147.4,5.,4.,"c23a48"),(2122.7,-147.3,6.,4.,85.,"3f62b4"),(2167.3,-161.5,6.,4.),(2171.8,-75.6,11.,5.,-42.,"b23a42"),(2156.2,-67.6,6.,5.),
    (2150.4,-63.,7.,4.,"c23a48"),(2191.,-36.8,11.,7.),(2220.8,-35.2,8.,6.,-50.,"9db0bc"),(2204.2,-15.5,10.,6.,-42.),(2184.2,-109.,7.,4.,-42.),(2214.2,-73.,9.,6.,38.,"9a877f"),(2276.6,-30.6,6.,4.5),(2247.6,-46.,9.,7.),
    (2259.8,49.2,13.,6.,-45.,"b4ccd8"),(2242.5,53.,9.,5.)]
H[UPPER] = [
    (-300736,2181.2,-183.8,14.,12.,25.,"93786c",dict(hip=1)),(None,2174.7,-208.,9.,6.,28.,"9fb6c8"),(-300737,2208.6,-191.6,13.,10.,-52.,"a5bccb"),(-300743,2208.6,-142.6,10.,8.,43.,"b5705e"),
    (-300738,2228.3,-155.9,11.,12.,-50.,"93a6b4"),(-300739,2243.8,-144.3,13.,10.,-50.,"3fa0a0"),(-300740,2254.,-112.8,10.,9.,-45.,"aaa794"),(-300741,2271.4,-101.,11.,12.,-52.,"3f4fb0"),
    (None,2304.3,-79.5,11.,9.,None,"b0a6a4"),(-300742,2297.6,-143.8,13.,12.,35.,"9db4c4"),(None,2316.,-134.6,14.,11.,36.,"3a47a8"),(None,2333.4,-123.5,13.,7.,40.,"3a47b0"),(-400047,2323.2,-109.4,10.,10.,35.,"c0d0d6"),(-400048,2311.6,-94.,12.,8.5,35.,"3f7a78"),
    (-300749,2292.9,-52.1,14.,9.,-52.,"3f7cc0"),
    (None,2193.6,-235.2,15.,11.,-45.,"93a8b8"),(None,2209.2,-250.,12.,8.,-50.,"b0c4d0"),(None,2221.4,-227.8,16.,8.,-60.,"a5b4ba"),(None,2236.,-219.,14.,10.,38.,"a9bccc"),(None,2243.6,-246.6,14.,9.,-52.,"2f7cd0"),
    (None,2263.6,-268.6,13.,12.,-52.,"3a47b0"),(None,2284.8,-298.,12.,9.,-52.,"8e7870")]
S[UPPER] = [(2184.7,-172.4,8.,6.,-65.,"9db4c2"),(2172.5,-189.9,7.,4.,-70.),(2206.6,-171.7,10.,4.,-52.),(2248.6,-157.,6.,5.),(2230.8,-140.6,6.,4.),(2223.4,-129.,6.,4.4),(2237.2,-130.4,6.,4.),(2289.8,-98.6,7.,6.,"3f62b4"),(2289.6,-41.4,7.,6.),
    (2219.4,-259.4,8.,6.),(2259.6,-256.,8.,5.),(2287.6,-318.4,7.,6.),(2296.,-306.,6.,5.)]
H[EAST] = [
    # White walls under green sheets, teal fence: sh16.
    (31504112,2524.,14.6,12.,10.5,25.,"2f9f7e",dict(side="s",wall="e3e3da",fabric="siding_wall",verge="e8e8e2")),
    (529421504,2511.5,49.4,14.,14.,25.,"d9e2e8",dict(eaves=5.4)),(None,2534.,-8.,11.,12.,25.,"3f7f74"),
    (529421520,2563.4,28.2,12.,10.,-60.,"93807a"),(529421517,2578.4,33.4,13.,6.,-58.,"a9b1b1"),(529421512,2589.4,38.8,11.,8.,14.,"3f9a94"),(529421509,2620.2,42.7,10.,8.,27.,"c23a48"),(-300471,2637.,20.6,15.,12.,None,"c23a48"),(-300473,2664.6,23.8,12.,11.,None,"a9b1b1"),
    (-300474,2652.6,38.4,14.,11.,None,"a9a79c"),(529421462,2645.4,52.8,9.,9.,None,"b4bdbd"),(529421466,2659.,59.,9.,9.,None,"9aa7ab"),(529421457,2684.3,62.1,12.,10.,-62.,"a09a88"),(529421449,2703.7,64.6,12.,12.,None,"3f7cc8"),(1572393694,2731.6,55.2,11.,10.,45.,"a82a44",dict(side="s",wall="cfcac0",fabric="siding_wall",verge="d9d6cc")),
    (529421501,2546.,56.,9.,9.,None,"8f8a80"),(529421495,2569.4,65.4,19.,11.,22.,"b5323e"),(529421491,2587.9,72.5,14.,11.,-65.,"a9b8bc"),(-300476,2607.3,72.6,11.,8.,None,"a9bccc"),(529421487,2620.9,81.6,11.,10.,-65.,"b0c0c4"),
    (529421474,2643.5,87.4,14.,10.,17.,"93a8b4"),(-300477,2663.,88.4,15.,8.,-82.,"9fb0b8"),(529421470,2677.,91.,9.,8.,None,"8a5a50")]
S[EAST] = [(2501.,55.4,12.,8.,25.,"9a8f84"),(2524.4,4.6,11.,4.,25.,"dfe6ec"),(2546.6,-16.6,7.,6.,25.),(2524.,74.4,10.,3.,20.,"dfe6ec"),(2477.6,71.6,6.,3.4,-65.,"dfe6ec"),(2611.,49.4,6.,5.)]
H[SLOPE] = [
    (-400025,2034.2,-430.6,15.,11.,-37.,"7f95b5"),(-400017,2053.2,-419.,10.,9.,45.,"9aa58f"),(-400019,2067.6,-391.4,15.,6.,-37.,"b9b194"),(-400020,2086.8,-379.8,14.,12.5,-38.,"3f6b72"),(-400021,2100.,-362.2,16.,10.5,-39.,"8aa0bd"),(-400022,2112.8,-346.8,15.,10.,-39.,"8794ab"),
    (531950020,2047.8,-455.,12.,9.,-39.,"c9d3dc"),(-400018,2063.6,-435.4,8.,8.,45.,"a9bccf",dict(hip=1)),(531950021,2083.4,-424.4,14.,10.5,-38.,"8aa3c2"),(1576396747,2099.6,-402.8,11.,8.,-38.,"a9bad0"),(531950022,2117.,-383.,9.,8.,-38.,"dfe6ea"),
    (None,2138.9,-359.4,11.,8.,-38.,"dfe4e4"),(None,2107.7,-432.,15.,9.,-38.,"93a3b5"),
    # Large pale roof above the long brick house.
    (None,2131.4,-327.6,17.,15.,-37.,"cfdbe4",dict(eaves=3.3,rise=4.2,wall="c9b99d",fabric="brickw")),
    # Green boards, grey gable, white surrounds over the stepped fence: le1, le4.
    (None,2158.4,-343.4,10.5,8.6,50.,"6f7274",dict(side="s",wall="3b7672",fabric="planks",gable="8b9296",verge="e4e6e2",rise=3.5,front=3,left=2,right=3,stack="a5552f"))]
S[SLOPE] = [(2019.8,-421.4,7.,5.,45.),(2022.2,-444.4,9.,6.,-37.,"dfe3e6"),(2081.8,-391.6,7.,5.,-37.,"dfe6ea"),(2069.5,-369.,9.,4.,-50.),(2064.,-363.,6.,3.,-37.),(2094.4,-351.6,7.,5.,45.,"cdd8e2"),(2123.4,-346.,7.,4.6,-37.,"cfd8de"),(2079.5,-345.,12.,6.,45.,"6f86a5"),
    (2090.7,-334.,9.,6.,-40.,"a9c3d9"),(2114.6,-317.,10.,3.,55.),(2107.6,-311.,9.,3.,55.),(2074.7,-444.6,9.,5.,50.,"9db4cc"),(2122.6,-431.,7.,5.,-37.,"5f9a90"),(2088.6,-407.4,7.,6.,-37.,"b9c6cf"),(2083.2,-440.,4.,4.,-37.),(2174.2,-339.,6.,5.,-38.,"4a4f9f")]

for _k,_s in zip(far_lanes.H,FAR):H[_s],S[_s] = far_lanes.H[_k],far_lanes.S[_k]
STREETS = (CHERRY,GROWN,CROSS,WIDE,UPPER,EAST,SLOPE,*FAR)
for _s in STREETS:
    _rng = np.random.default_rng(_s.seed*7+3)
    for _i,*_row in H[_s]:
        _spec = _house(_rng,_row)
        if _i is None:_s.built.append(_spec)
        else:_s.world[_i] = _spec
    _s.built += [_shed(_rng,r) for r in S[_s]]


KINDS = (("sheet",1.8,"8b9698","4a4f52",2.5),("sheet",1.8,"5a4643","33302e",2.5),("sheet",1.9,"3c5f4a","2b3a33",2.5),("picket",1.4,"6b5846","45392f",2.4),("sheet",1.8,"7a3b3c","33302e",2.5),
         ("mesh",1.4,"8d9492","4f5452",2.7),("picket",1.4,"8b8578","5a5348",2.4),("sheet",1.8,"4a5f86","2b3138",2.5),("sheet",1.9,"3f7c86","353b3e",2.5),("picket",1.5,"75624e","493e33",2.4))
MESH = ("mesh",1.4,"8d9492","4f5452",2.7)
# Stretches of the fronts whose fences are given by hand or do not exist: street, side, from, to.
HAND = [(CHERRY,-1,0.,46.),(EAST,-1,0.,57.),(EAST,1,0.,34.),(SLOPE,-1,136.,200.),(SLOPE,1,146.,200.),(GROWN,1,0.,12.),
        (PINES,1,0.,50.),(PINES,-1,0.,46.),(PIONEER,-1,0.,40.),(PIONEER,1,0.,34.),(HOLLOW,1,HOLLOW.cum[-1]-46.,999.),(HOLLOW,-1,HOLLOW.cum[-1]-46.,999.),
        (SMITH,-1,265.,364.),(SMITH,1,265.,364.),(MED,1,232.,999.),(MED,-1,232.,999.),
        *[(_s,*r) for _k,_s in zip(far_lanes.H,FAR) for r in podlesny.HAND.get(_k,())]]


def _yards():
    """One fence with a gate for every house along the lanes, clear of walls and roads."""
    import shapely
    from shapely import STRtree
    from shapely.geometry import LineString,Point
    walls = [_shape(r[0]) for s in STREETS for r in [*s.world.values(),*s.built]]
    tree = STRtree(walls)
    ways = [LineString(w) for w in ROADS]
    paths = [LineString(w) for w in LANES]
    laid = []
    fences = STRtree([])
    def free(p, own, slack=.55):
        q = Point(p)
        if any(walls[i].distance(q)<slack for i in tree.query(q.buffer(2.))):return False
        if any(w.distance(q)<5.2 for w in ways if w is not own):return False
        if own is not None and own.distance(q)<4.6:return False
        return all(w.distance(q)>3.1 for w in paths)
    def runs(street, points, own):
        near = np.zeros(len(points),bool)
        if len(points):near[fences.query(shapely.points(np.array(points,float)),"dwithin",1.1)[0]] = True
        ok = [not n and free(p,own) for n,p in zip(near,points)]
        i = 0
        while i<len(ok):
            j = i
            while j<len(ok) and ok[j]:j += 1
            if j-i>=3:yield i,j-1
            i = j+1
    for n,street in enumerate(STREETS):
        rng = np.random.default_rng(street.seed+91)
        own = ways[n]
        fences = STRtree(laid)
        fresh = []
        for side in (1,-1):
            homes = []
            for r in [*street.world.values(),*street.built]:
                if "shed" in r[-1]:continue
                p = Point(r[0][:2])
                s = own.project(p)
                q,u = street.frame(max(s,.01))
                d = (p.y-q[1])*u[0]-(p.x-q[0])*u[1]
                if d*side>0 and abs(d)<30. and 0<s<street.cum[-1]:homes.append((s,r[0]))
            homes.sort(key=lambda v:v[0])
            row = []
            for s,r in homes:
                if not row or s-row[-1][0]>9.:row.append((s,r))
            for k,(s,r) in enumerate(row):
                lo = max(s-13.,(row[k-1][0]+s)*.5 if k else 0.)
                hi = min(s+13.,(row[k+1][0]+s)*.5 if k+1<len(row) else 1e9,street.cum[-1])
                kind = KINDS[int(rng.integers(len(KINDS)))]
                d = 6.7*side
                steps = np.arange(lo+.2,hi-.2,.5)
                if len(steps)<6:continue
                hand = [(a,b) for v,w,a,b in HAND if v is street and w==side]
                keep = [v for v in steps if not any(a<v<b for a,b in hand)]
                points = [street.at(v,d) for v in keep]
                pieces = [(keep[i],keep[j]) for i,j in runs(street,points,own) if keep[j]-keep[i]<=(j-i)*.5+.6]
                if not pieces:continue
                a,b = max(pieces,key=lambda v:v[1]-v[0])
                gate = None
                if b-a>8.:
                    gate = b-2.9 if rng.random()<.5 else a+2.9
                    c,q = kind[2],kind[3]
                    street.gates.append((gate,d,3.6,1.8,c if kind[0]=="sheet" else "6f7f84",q,"flat"))
                    street.drives.append((gate,d+1.4*side,1.7,"dirt"))
                for x,y in pieces:
                    street.fences += cut((x,y,d,d,*kind),[(gate,3.7)] if gate and x<gate<y else [])
                    fresh.append(LineString([street.at(v,d) for v in np.arange(x,y+.1,1.)]))
                # Wire along the border with the next plot.
                if k+1<len(row) and hi==(row[k+1][0]+s)*.5:
                    line = [street.at(hi,side*v) for v in np.arange(7.2,24.,.5)]
                    first = next(iter(runs(street,line,own)),None)
                    if first and first[0]==0 and first[1]>5:
                        e = side*(7.2+.5*first[1])
                        street.sides.append((hi,side*7.2,e,*MESH))
                        fresh.append(LineString([street.at(hi,side*7.2),street.at(hi,e)]))
        laid += fresh


def _strip(street, points, half, kind):
    street.drives_world += [(a,b,half,kind) for a,b in zip(points,points[1:])]


# The lane of Vishnyovaya, its loop at the lawn and the tracks between the plots.
_strip(CHERRY,OWN[0],2.3,"paved")
_strip(CHERRY,SIDE,2.,"dirt")
_strip(CHERRY,FORE,1.9,"paved")
_strip(CHERRY,INNER,1.9,"dirt")
_strip(GROWN,BEHIND,2.,"paved")
_strip(GROWN,[(1698.,-888.),(1705.,-895.)],3.,"dirt")
_strip(GROWN,FIELD,1.5,"dirt")
# The lower end of Lesnaya runs into the carriageway of Nagornaya: le1.
_strip(SLOPE,[(2159.5,-323.6),(2170.8,-311.9)],2.9,"paved")
# Trodden path from the verge of Chaikovskogo to the lane: sh15.
_strip(EAST,[(2751.6,84.4),(2747.6,83.2),(2743.2,81.9),(2736.8,81.),(2731.6,82.6)],1.3,"dirt")
# Garage in the plinth of the corner house, concrete slope along its gable: le1.
_strip(SLOPE,[(2155.8,-310.4),(2161.4,-304.),(2167.,-306.4)],2.4,"paved")
_strip(SLOPE,[(2156.6,-321.8),(2163.4,-315.4),(2168.,-311.)],1.2,"paved")
_strip(WIDE,LINK,2.,"paved")
_strip(GROWN,[(1764.,-822.),(1768.6,-829.4)],2.6,"dirt")
_yards()

# ---- given by the panoramas
DARK_GREEN = ("sheet",1.9,"1f4a38","1a2b24",2.5)
CHERRY.lines += [
    # Ornamental stone fence of the cream house: vi2.
    ([(1684.2,-850.6),(1690.6,-844.8),(1694.,-841.7)],"stone_sheet",1.7,"4b4a52","8d8c90",2.6),
    ([(1699.6,-836.6),(1708.2,-828.8)],"sheet",1.7,"dfe5ea","8fa3b4",2.5),
    ([(1720.6,-814.8),(1729.6,-806.4)],"sheet",1.8,"5a3f36","33302e",2.5),
    ([(1729.6,-806.4),(1736.4,-800.)],*DARK_GREEN),([(1748.2,-789.6),(1757.4,-792.6),(1766.,-785.4)],*DARK_GREEN)]
CHERRY.lines += [([(1694.,-841.7),(1699.6,-836.6)],"leaf",2.,"2f2a2c","8d8c90",2.8)]
GROWN.lines += [([(1777.6,-829.6),(1790.,-819.4),(1803.6,-808.2)],*DARK_GREEN)]
# Low iron bars before the log house, yellow gas pipe on its left.
_u,_n = np.array((.788,.616)),np.array((-.616,.788))
_at = lambda s,d:tuple(np.round(np.array((1711.,-901.))+_u*s+_n*d,2).tolist())
BARS = [[_at(-17.,10.),_at(-8.4,10.)],[_at(3.4,10.),_at(17.,10.)]]
GROWN.pipes_world = [[[*_at(-34.,8.),1.7],[*_at(-20.,8.),1.7],[*_at(-9.,3.),1.7]]]
SLOPE.lines += [
    # Red-brown sheets in steps up the corner, dark green ones round it: le1, le4.
    ([(2150.2,-340.6),(2156.8,-333.6),(2163.4,-326.7),(2169.6,-324.6)],"sheet",2.,"7a3f33","4a2b25",2.5),
    ([(2169.6,-324.6),(2176.,-330.6),(2183.,-338.4)],"sheet",1.9,"24584a","1f3a33",2.5)]
EAST.lines += [
    ([(2514.6,18.4),(2520.4,21.),(2531.,25.8)],"sheet",1.8,"2f8f86","2a4f4c",2.5),
    # Long crimson fence at the east end: sh15.
    ([(2705.,74.4),(2716.,75.4),(2727.4,76.2),(2729.8,75.2),(2734.4,67.9),(2739.,60.6),(2743.6,53.3),(2747.4,47.4)],"sheet",2.,"8e2238","4a1c26",2.5)]


def _brush(street, seed, area, count, kinds, gap, clear):
    """Self-sown thicket inside a box s0, s1, d0, d1 of a line."""
    from shapely import STRtree
    from shapely.geometry import LineString,Point
    line,s0,s1,d0,d1 = area
    path = LineString(line)
    ways = [LineString(w) for w in ROADS+LANES]
    walls = STRtree([_shape(r[0]) for s in STREETS for r in [*s.world.values(),*s.built]])
    fence = [LineString(l[0]) for s in STREETS for l in s.lines]
    rng = np.random.default_rng(seed)
    out = []
    for _ in range(6000):
        s,d = rng.uniform(s0,s1),rng.uniform(d0,d1)
        a,b = np.array(path.interpolate(s).coords[0]),np.array(path.interpolate(s+.5).coords[0])
        u = (b-a)/np.hypot(*(b-a))
        x,z = float(a[0]-u[1]*d),float(a[1]+u[0]*d)
        p = Point(x,z)
        if any(w.distance(p)<clear for w in ways) or any(math.dist((x,z),q[:2])<gap for q in out):continue
        if len(walls.query(p.buffer(2.6),"intersects")) or any(f.distance(p)<1. for f in fence):continue
        kind = int(rng.choice([k for k,_ in kinds]))
        out.append((round(x,2),round(z,2),kind,round(dict(kinds)[kind]*rng.uniform(.82,1.18),2)))
        if len(out)==count:break
    street.plants_world += out


BUSH = ((9,1.5),(7,1.3),(6,1.15),(9,1.3))
# d positive on the right hand of the line: Oktyabrskaya runs down to the north-west here.
_brush(GROWN,1,(OKTYABRSKAYA[4:7],14.,66.,7.4,15.),46,BUSH,2.3,6.6)
# Low growth on both sides of the mouth of Novostroyka: no3.
_brush(GROWN,5,([(1862.,-737.),(1876.5,-762.)],4.,26.,-15.,-6.),14,((9,1.),(7,1.),(9.,.8)),2.1,6.4)
_brush(GROWN,6,([(1862.,-737.),(1876.5,-762.)],8.,28.,6.,16.),9,((9,1.),(7,.9),(6,.8)),2.6,6.4)
_brush(GROWN,2,(OKTYABRSKAYA[4:7],66.,84.,16.,24.),8,BUSH,2.5,6.6)
for _s in FAR:_brush(_s,_s.seed,([tuple(p) for p in _s.axis.tolist()],14.,min(230.,float(_s.cum[-1])-8.),8.,44.),6,((6,1.),(7,.9)),5.,7.)
for _s in (CROSS,WIDE,UPPER,EAST,SLOPE):
    _brush(_s,_s.seed,([tuple(p) for p in _s.axis.tolist()],20.,140.,14.,26.),6,((6,1.),),6.,8.)
# Bushy spruces hardly a metre high, spread over the whole lawn: vi2.
_rng = np.random.default_rng(1206)
CHERRY.plants_world += [(round(1705.6+x*.77-z*.64,2),round(-856.+x*.64+z*.77,2),2,round(float(_rng.uniform(.034,.056)),3)) for x,z in
                        ((-7.4,.2),(-6.,-1.6),(-5.4,1.3),(-4.2,-2.6),(-3.6,.1),(-3.,2.4),(-2.1,-1.3),(-1.5,-3.2),(-1.,1.2),(-.3,3.),(.4,-1.9),(1.,.4),(1.7,-3.),(2.,2.2),(2.9,-.8),(3.8,1.3),(4.3,-2.3),(5.3,-.2),(6.1,1.6),(7.,-1.))]
# Plantation of young spruces between Novostroyka and the log house.
def _plantation():
    from shapely import Polygon
    from shapely.geometry import Point
    area = Polygon([(1721.,-952.),(1728.,-944.),(1744.,-934.),(1757.,-920.),(1755.,-912.),(1746.,-897.),(1741.,-890.),(1735.,-899.),(1726.,-912.),(1720.,-926.)])
    out = []
    for i in range(16):
        for j in range(22):
            x,z = 1719.+i*3.1+_rng.uniform(-.6,.6),-954.+j*3.1+(i%2)*1.5+_rng.uniform(-.6,.6)
            if area.contains(Point(x,z)):out.append((round(float(x),2),round(float(z),2),2,round(float(_rng.uniform(.5,.68)),2)))
    return out


def _forest():
    """Looser older spruces further up the road, dark on the satellite picture and
    behind the log house in no4. Added after the gardens, they take no old place."""
    from shapely import Polygon
    from shapely.geometry import Point
    out = []
    wood = Polygon([(1662.,-985.),(1698.,-985.),(1710.,-968.),(1724.,-953.),(1730.,-936.),(1720.,-927.),(1712.,-934.),(1700.,-926.),(1682.,-919.),(1662.,-934.)])
    for i in range(15):
        for j in range(15):
            x,z = 1660.+i*5.+_rng.uniform(-1.4,1.4),-986.+j*5.+_rng.uniform(-1.4,1.4)
            if wood.contains(Point(x,z)):out.append((round(float(x),2),round(float(z),2),2 if (i*3+j*5)%7 else 0,round(float(_rng.uniform(.55,.8)),2)))
    return out


GROWN.plants_world += _plantation()
FOREST = _forest()
for _s in STREETS:
    _s.guard = math.inf
    _s.verge_width = 5.
    _s.limit = 330 if _s is GROWN else 150
    if _s in FAR:_s.limit = far_lanes.LIMIT[next(k for k,v in zip(far_lanes.H,FAR) if v is _s)]
    # No shrub of one street on the carriageway of another.
    _own = np.array([_s.at(v,0) for v in np.arange(0,_s.cum[-1],2.)])
    _s.solids = [[(a[0]+b[0])*.5,(a[1]+b[1])*.5,math.dist(a,b),6. if way is not OKTYABRSKAYA else 9.,math.atan2(b[1]-a[1],b[0]-a[0])]
                 for way in ROADS+LANES if way is not OWN[STREETS.index(_s)]
                 for a,b in zip(way,way[1:]) if min(np.hypot(*(_own-np.add(a,np.subtract(b,a)*t)).T).min() for t in (0,.25,.5,.75,1))<45.]
CHERRY.open = [(1705.,-856.,10.)]

# Fences, gas pipes and the garage the panoramas show.
for _k,_s in zip(far_lanes.H,FAR):
    _s.lines += far_lanes.LINES.get(_k,[])
    _s.lines += [([_s.at(*q) for q in line],*kind) for line,*kind in podlesny.LINES.get(_k,())]
    _s.pipes_world = [[[*_s.at(s,d),h] for s,d,h in line] for line in podlesny.PIPES.get(_k,())]
    _s.plants_world += [(*_s.at(s,d),kind,size) for s,d,kind,size in podlesny.PLANTS.get(_k,())]
SMITH.built.append(far_lanes.GARAGE)
# Slabs before the garage: kz5.
_strip(SMITH,[(2435.,-287.),(2434.6,-282.4),(2437.6,-279.4),(2442.4,-279.)],2.9,"stone")
# Drive of the brick house at Oktyabrskaya, slabs along the low rail at Podlesnaya: pi1, pd5.
_strip(PIONEER,[(2012.6,-632.),(2005.6,-620.4)],2.1,"paved")
# Slabs of the footway on the south-west side of Oktyabrskaya: pi1.
_strip(PIONEER,[(2043.8,-600.8),(2025.6,-619.1),(2024.2,-620.2)],1.25,"stone")
_strip(PIONEER,[(2027.2,-618.2),(1981.5,-645.7)],1.25,"stone")
_strip(ZAR,podlesny.LOOP,1.4,"dirt")
PATH = [(2250.2,-403.6),(2250.3,-399.4),(2250.6,-396.),(2251.2,-393.9),(2252.3,-392.4),(2255.4,-389.5),(2260.,-385.2),(2269.,-376.7)]
# private_street.py leaves the first two metres of every piece to the road.
for _a,_b in zip(PATH,PATH[1:]):
    _l = math.dist(_a,_b)
    HOLLOW.drives_world.append((tuple(p-(q-p)*2.4/_l for p,q in zip(_a,_b)),_b,1.15,"stone"))
PINES.pipes_world = [[[1496.,-1341.4,2.4],[1476.,-1342.,2.4],[1457.4,-1343.2,2.4],[1456.8,-1342.8,4.7],[1454.,-1331.2,4.7],[1453.6,-1330.6,2.4],[1449.6,-1319.,2.4],[1445.4,-1306.,2.4]]]

# Line posts: x, z, height, foot of a strut or 0, 0.
def _row(street, places, d, high=7.8):
    return [[*street.at(s,d),high,0,0] for s in places]


POSTS = [[[1751.7,-796.4,8.2,0,0]],
         [[*SLOPE.at(s,-5.3),7.8,0,0] for s in (146.,112.,78.,44.,10.)],
         [[*WIDE.at(s,5.2),7.8,0,0] for s in (14.,50.,86.,122.,158.,194.)],
         _row(MED,(8.,44.,80.,116.,152.,188.,222.),4.7),_row(PINES,(52.,88.,124.,160.,196.,230.),4.7),
         _row(PIONEER,(18.,56.,94.,132.,170.,212.,250.,288.,326.,364.,402.,440.,478.),4.9),
         _row(HOLLOW,(10.,46.,82.,118.,154.,190.,226.,262.,296.),-4.9),
         _row(SMITH,(20.,60.,100.,140.,180.,220.,258.),4.9),_row(SMITH,(330.,368.,406.,444.,470.),4.9),
         # Post with its strut among the bushes at the mouth of Shirokaya, another before the white house: sh16.
         [[2484.8,26.8,7.9,-.5,1.1]],[[2501.6,19.2,7.4,-1.3,.5]],[[2726.,79.2,7.6,1.1,-1.3]],
         # Behind the railing at Podlesnaya: pd5. Corner of Pionerskaya: pi1.
         [[2255.,-395.6,9.4,-.9,-.5]],[[2023.6,-637.2,8.2,1.5,.7]],
         *[(podlesny.CORNER[1::-1] if _k=="KLEN" else [])+_row(_s,*podlesny.POSTS[_k]) for _k,_s in zip(far_lanes.H,FAR) if _k in podlesny.POSTS],podlesny.CORNER[2:]]
# Single posts without wires: x, z, height, colour.
SINGLES = [[1706.8,-861.4,6.9,"a5a097"],[2490.8,11.6,8.4,"bdb9ae"],[2491.6,12.1,8.4,"b5b0a4"],[2748.,87.4,8.8,"a9a59a"],[2745.8,90.,8.8,"8f8b80"],[1454.,-1352.6,9.,"a9a59a"],[1458.2,-1347.6,7.3,"4a4038"],
           *[[*_s.at(s,d),h,c] for _k,_s in zip(far_lanes.H,FAR) for s,d,h,c in podlesny.SINGLES.get(_k,())]]
SURFACES = podlesny.surfaces(dict(zip(far_lanes.H,FAR)))
# Pale gravel of the trodden path by the crimson fence: sh15.
SURFACES.append(["pale",podlesny.trail([(2751.6,84.4),(2747.6,83.2),(2743.2,81.9),(2736.8,81.),(2731.6,82.6)],.5)])
SURFACES.append(["pale",podlesny.trail(podlesny.FIELD,3.05,2.)])
# Concrete post with a bent tube and a lamp at its end: x, z, bearing of the arm.
# With a height: tall steel mast behind the footway, pi1.
ARCS = [[1713.,-854.4,132.],[2017.2,-622.5,31.,8.,"steel"]]
# Low grey rails with crosses along the footpaths: pd5, sh16.
CROSSED = [[[2251.4,-404.],[2251.5,-399.6],[2251.8,-396.6],[2252.4,-394.7],[2253.5,-393.3],[2256.6,-390.4],[2261.2,-386.1],[2270.2,-377.6]],[[2479.9,24.4],[2475.4,30.4],[2468.6,39.4]]]
# Sheet-clad transformer on its frame: x, z, width, depth, turn, height.
BOOTH = [2258.6,-404.8,3.4,2.4,.64,2.7]


# Growth the neighbours' tables do not know. It is added after all lanes.
def _spread(seed, count, gap, kinds, place, clear=5.4):
    from shapely import STRtree
    from shapely.geometry import LineString,Point
    ways = [LineString(w) for w in ROADS]
    walls = STRtree([_shape(r[0]) for s in STREETS for r in [*s.world.values(),*s.built]])
    fence = [LineString(l[0]) for s in STREETS for l in s.lines]
    rng = np.random.default_rng(seed)
    out = []
    for _ in range(9000):
        x,z = map(float,place(rng))
        p = Point(x,z)
        if any(w.distance(p)<clear for w in ways) or any(math.dist((x,z),q[:2])<gap for q in out):continue
        if len(walls.query(p.buffer(2.2),"intersects")) or any(f.distance(p)<.9 for f in fence):continue
        k = int(rng.choice([v[0] for v in kinds],p=np.array([v[2] for v in kinds])/sum(v[2] for v in kinds)))
        size = next(v[1] for v in kinds if v[0]==k)
        out.append((round(x,2),round(z,2),k,round(size*float(rng.uniform(.84,1.18)),2)))
        if len(out)==count:break
    return out


def _edge():
    out = []
    along = lambda s0,s1,d0,d1:lambda r:MED.at(r.uniform(s0,s1),r.uniform(d0,d1)*r.choice((-1,1)))
    # Wall of maples and willows on both sides of the mouth of Meditsinskaya with a skirt of hazel: md5.
    out += _spread(1061,64,3.6,((4,.62,5),(8,.6,2),(0,.6,1),(2,.5,.8)),along(236.,344.,6.,24.))
    out += _spread(1062,84,2.3,((9,1.5,5),(6,1.1,1),(7,1.2,1)),along(240.,344.,4.8,11.),4.6)
    # Bushes on the right of the mouth of Shirokaya: sh16.
    # Two rows deep: what stands behind them is never seen from the street.
    out += _spread(1105,20,2.4,((9,1.75,6),(7,1.5,2),(6,1.2,1)),lambda r:EAST.at(r.uniform(9.,37.),r.uniform(7.,11.5)))
    out += _spread(1106,12,2.4,((9,1.75,6),(7,1.5,2),(6,1.2,1)),lambda r:EAST.at(r.uniform(9.,13.5),r.uniform(13.5,26.)))
    # Round maples on its left, a darker one by the twin post.
    out += [(2505.4,3.4,4,.66),(2509.4,-1.6,4,.62),(2502.,4.6,4,.58),(2499.2,8.4,9,1.6),(2505.,1.2,9,1.7),(2495.2,13.2,4,.46),(2497.4,12.2,9,1.6)]
    # Round bush behind the weeds and a small tree over the crimson fence: sh15.
    out += [(2736.4,92.8,9,1.9),(2738.,94.6,9,1.7),(2734.8,95.,9,1.8),(2727.6,65.4,5,.42)]
    # Willow scrub and one tall crown behind the transformer: pd5.
    out += [(2262.8,-402.4,8,.42),(2265.8,-399.6,9,1.9),(2267.4,-403.6,8,.46),(2264.6,-405.6,9,1.7),(2269.4,-400.8,9,1.8),(2274.,-395.6,8,.5)]
    # Lone trees of the crossing with Lesnaya: kz4, kz5.
    out += [(2443.2,-251.6,10,.62),(2454.5,-268.8,0,.72),(2428.3,-282.8,0,.68),(2457.2,-272.,1,.66),(2459.,-270.8,1,.62),(2425.8,-285.2,0,.42)]
    # Small tree by the corner fence of Pionerskaya, spruce further down Oktyabrskaya: pi1, pi2.
    out += [(2026.6,-644.4,5,.4),(2025.,-643.2,9,.9)]
    # Bushes before the green sheets, the large one over the dark palings: pi1.
    # Bushes standing in the weeds: sh15.
    out += [(2741.3,88.3,9,.5),(2738.6,91.4,9,.66),(2735.9,86.2,7,.5),(2733.,89.5,9,.8),(2743.8,92.6,9,.6),(2736.4,94.8,7,.7),(2734.4,97.6,9,.55),(2745.2,87.6,9,.36)]
    out += [(2024.6,-640.6,5,.46),(2019.6,-647.6,9,1.2),(2021.4,-646.,7,1.2),(2023.,-643.6,9,1.1),(2042.4,-632.4,9,2.3),(2045.,-630.6,9,2.1),(2041.,-635.4,9,1.9),(2047.4,-628.,7,1.7),(2044.,-634.6,7,1.8),(2043.6,-631.,4,.42)]
    # Evergreens round the last house of Sosnovy Bor, read on the overhead picture.
    out += _spread(1182,34,3.4,((1,.46,3),(2,.34,1)),lambda r:(r.uniform(1666.,1716.),r.uniform(-1372.,-1344.) if r.random()<.75 else r.uniform(-1312.,-1286.)))
    return out


# Nothing on the carriageway or the footways of Chaikovskogo.
def _far(q):
    from shapely.geometry import LineString,Point
    return LineString([(1465.,-1408.),(1437.3,-1336.8),(1417.,-1285.)]).distance(Point(q[:2]))>11.2 and q[:2]!=(1344.03,-1364.21)


def _wall():
    """Closed edge of the wood along Chaikovskogo: two rows of trees, bushes under
    them down to the ground, only the road left open: md5."""
    a,b = np.array((1465.,-1408.)),np.array((1417.,-1285.))
    m,u = np.array((1437.29,-1336.82)),(b-a)/np.hypot(*(b-a))
    n = np.array((-u[1],u[0]))
    if n[0]>0:n = -n
    from shapely.geometry import LineString,Point
    road = LineString(OWN[STREETS.index(MED)])
    rng = np.random.default_rng(1063)
    out = []
    def row(off, step, kinds, clear, reach=54.):
        for t in np.arange(-reach,reach,step):
            q = m+u*(t+rng.uniform(-.3,.3)*step)+n*(off+rng.uniform(-.5,.5))
            if road.distance(Point(q))<clear:continue
            k,size = kinds[int(rng.integers(len(kinds)))]
            out.append((round(float(q[0]),2),round(float(q[1]),2),k,round(size*float(rng.uniform(.88,1.14)),2)))
    row(11.9,2.1,((9,1.75),(9,1.9),(7,1.5),(9,1.55)),4.1)
    row(13.9,3.5,((4,.86),(4,.95),(8,.8),(4,.8)),4.7)
    row(15.6,2.3,((9,2.),(7,1.6),(9,1.8)),4.4)
    row(17.8,3.7,((4,1.02),(4,1.1),(0,.95),(8,.9)),4.7)
    row(19.8,3.,((9,2.1),(9,1.9)),4.6,40.)
    # Both sides of the road behind the mouth, so that the crowns close over it.
    for side in (-1,1):
        for s in np.arange(18.,46.,2.4):
            k,size = ((4,.9),(9,2.))[int(s/2.4)%2]
            q = MED.at(float(MED.cum[-1])-s,side*(4.7+rng.uniform(0,.7)))
            out.append((round(q[0],2),round(q[1],2),k,round(size*float(rng.uniform(.9,1.1)),2)))
    return out


EDGE = [q for q in _edge()+_wall() if _far(q)]+podlesny.GROVE
# Places the panoramas show without trees; what stands there moves to EDGE.
# The first four keep accepted views open whatever the scattered trees draw.
LATE = [(1759.5,-834.8,7.),(2410.1,921.7,7.),(2270.2,1381.1,5.),(1919.4,-679.3,4.),(4433.,1873.2,1.2),(4398.8,2152.8,2.),(4404.8,2149.5,2.),(2014.3,-624.,4.),(1999.6,-616.5,10.),(2010.,-617.,7.),(1420.1,-1325.3,1.6),(1428.,-1356.6,1.2),(1431.,-1358.3,1.),(1998.,-624.,10.),(2003.6,-629.,5.),(2044.,-630.,6.),(2459.,-270.4,2.6),(2741.,87.,10.),(2733.,91.,7.),(2738.,77.,8.),(1456.,-1358.,10.),(1451.,-1343.,9.),(1460.,-1331.,8.),(1449.,-1322.,9.),(2016.,-644.,9.),(2027.,-639.,8.),(2036.,-641.,7.),
        (2252.,-407.,10.),(2263.,-400.,9.),(2441.,-252.,12.),(2448.,-272.,9.),(2427.,-285.,9.),(2419.,-262.,9.),(2434.,-279.,7.),(2494.,10.,11.),(2164.,-314.,8.),(2154.,-306.,9.),(1692.1,-846.6,3.),(1702.3,-829.6,2.),(2018.2,-617.5,2.),(2010.1,-622.1,2.),(2017.6,-625.5,3.),(1429.5,-1348.9,1.2)]
# Tall summer weeds: sh15, before the green fence of Pionerskaya: pi2.
def _weeds():
    """Tufts of grass and, as kind, x, z, size: 0 burdock, 1 leafy stems, 2 pale
    plumes, 3 thistles in flower. Each kind keeps to patches of its own."""
    from shapely import STRtree,points
    from shapely.geometry import LineString
    rng = np.random.default_rng(2750)
    f,r = np.array((-.994,-.111)),np.array((.111,-.994))
    path = LineString([a for a,b,*_ in EAST.drives_world if a[0]>2731.]+[(2731.6,82.6)])
    d,q = rng.uniform(1.9,17.,5200),rng.uniform(-13.,3.2,5200)
    p = np.array((2750.1,85.9))+f*d[:,None]+r*q[:,None]
    keep = (STRtree([path]).query_nearest(points(p),return_distance=True)[1]>1.5)&((p-(2751.,84.5))@r<=1.5+.1*d)
    p = p[keep][:1500]
    wave = lambda a,b,c:np.sin(p[:,0]*a+c)*np.cos(p[:,1]*b-c)
    score = np.stack((wave(.9,1.1,.4)-.42,wave(.6,.5,2.1)+.42,wave(.5,.8,4.)-.16,wave(1.2,.9,5.2)-.5,np.full(len(p),.02)))+rng.normal(0,.3,(5,len(p)))
    kind = score.argmax(0)
    height = .84+.4*np.sin(p[:,0]*.7+1.)*np.cos(p[:,1]*.55)+rng.uniform(-.14,.2,len(p))
    herbs = [[int(k),round(float(x),2),round(float(z),2),round(float(h),2)] for k,(x,z),h in zip(kind,p,height) if k<4]
    grass = [round(float(v),2) for k,q in zip(kind,p) if k==4 for v in q]
    # Short growth under the green fence of Pionerskaya, cut like the rest of the lawn: pi1, pi2.
    a,b = np.array((2003.,-649.8)),np.array((2018.6,-639.6))
    u = (b-a)/np.hypot(*(b-a))
    for _ in range(34):
        x,z = a+u*rng.uniform(0,np.hypot(*(b-a)))+np.array((-u[1],u[0]))*rng.uniform(.3,.6)
        herbs.append([int(rng.choice((0,1))),round(float(x),2),round(float(z),2),round(float(rng.uniform(.14,.26)),2)])
    herbs += podlesny.herbs(STRtree([_shape(r[0]) for s in STREETS for r in [*s.world.values(),*s.built]]))
    return grass,herbs


WEEDS,HERBS = _weeds()
