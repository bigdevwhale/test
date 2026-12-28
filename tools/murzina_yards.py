"""Private houses of Ibraya Murzina street from the three-storey blocks to
Chaikovskogo. The blocks themselves belong to tools/photo_murzina.py.

Yandex panoramas of May and July 2025 (pan:ks_s1147*) show the houses 13, 17B,
the plots 19-29 with their garages, the junction with Vysokovoltnaya, the rear
row behind no. 14 and no. 71 on Chaikovskogo. Between Vysokovoltnaya and no. 71
there are no pictures from the ground: outlines, colours of roofs and lot lines
follow the orthophoto, walls, windows and fences are estimates.
s - metres from the turning before 2A, d - offset, positive towards the blocks.
"""
import math
import numpy as np
from edge_street import Border,cut
from lane_plan import Plan


class East(Plan):
    """Lies whole on the outer map east of the centre."""
    def _side(self, x):
        return True

    def shapes(self):
        return []

    def _grid(self, outer):
        lo,hi = self.axis.min(0)-110,self.axis.max(0)+110
        x0,z0 = [int(v)//2*2 for v in lo]
        w,h = [int(v)//2*2 for v in hi-lo]
        return x0,z0,np.zeros((h,w),np.float32),np.zeros((h,w),np.float32)

    def outer_ground(self, layers, mask):
        road,walk,trail = layers
        rows = [(name,[self.at(s,math.copysign(2.,d)),self.at(s,d)],half*2.) for s,d,half,name in self.drives]
        rows += [(name,[a,b],half*2.) for a,b,half,name in self.drives_world]
        layer = dict(paved=road,stone=walk,dirt=trail)
        for name in {r[0] for r in rows}:
            m = mask(lines=[r[1:] for r in rows if r[0]==name])
            m[road>128] = 0
            np.maximum(layer[name],(m*{"dirt":.8,"stone":.93,"paved":1.}[name]).astype(m.dtype),out=layer[name])


ROAD = East([(2079.15,534.33),(2005.43,656.05),(1878.94,857.55),(1794.54,983.79),(1758.36,1040.67),(1666.,1187.84)],1147)


def fix(x, z):
    """The picture runs 0-5 m east of the carriageway in the southern half."""
    return round(x-float(np.interp(z,[960.,1040.,1080.],[0.,4.,5.])),2),z


def H(ident, x, z, *rest, **more):
    ROAD.house(ident,*fix(x,z),*rest,**more)


def G(x, z, *rest):
    ROAD.garage(*fix(x,z),*rest)


CREAM,GREY,BROWN,MAROON = "cbbd9f","9aa4a8","5b4038","7a2f2c"
# East side from the panoramas. id, x, z, width along the street, depth, eaves, roof, rise, wall, fabric, roof colour.
H(31501894,2117.2,513.8,11.4,10.8,3.3,"d",5.1,CREAM,"brickw","8f5a48",front=0,left=2,right=2,gable=CREAM,verge="5e3a30",plain=1,porch=[-1.9,7.4,2.,"8f5a48"])
H(31501898,2101.6,533.6,18.6,12.4,3.1,"hip",2.7,"c8b08a","brickw","5a443c",shutter=[-7.4,2.7,2.3,"5a3a30"],front=2,left=2,right=2,verge="4c342c",flues=[[-4.6,-1.,1.3,.5],[1.6,1.8,.7,.3]],stack="6b4a3c")
H(31501899,2103.6,554.6,9.4,9.,2.9,"d",2.8,"e9e7e0","plaster","a52832",front=3,left=2,right=2,gable="e9e7e0",verge="d9d6cd")
H(31501902,2091.6,569.6,13.4,11.6,3.,"s",3.2,"b9b4a6","brickw","2c6352",front=3,gable="a8adab")
H(31501904,2080.6,587.4,14.6,13.4,3.1,"hip",3.2,"cbc6ba","brickw","9fb0ae",front=4)
H(31501909,2069.4,606.4,9.8,11.4,3.,"d",3.3,"eae8e2","plaster","8f9799",front=2,left=2,right=2,gable="eae8e2",verge="d5d8d8")
H(31501910,2060.4,621.6,11.6,12.,3.,"s",3.,"cfc9bd","brickw","d5d8d6",front=3,gable="cfc9bd")
H(31501914,2044.6,637.,15.4,13.6,3.6,"s",4.4,CREAM,"brickw","6b3b34",front=3,left=2,right=2,cross=(-3.4,6.,3.),gable=CREAM,verge="59322c",flues=[[2.6,-.6,1.4,.8]],stack="8a5c50")
# The second volume of no. 13 stands back to the left, its slope looks at the drive.
_s13,_d13 = ROAD.homes[31501894][:2]
ROAD.extra.append((_s13-7.4,_d13-1.9,7.,8.4,3.3,"s",4.1,CREAM,"brickw","8f5a48",dict(front=1,left=1,right=0,back=1,gable=CREAM,verge="5e3a30",plain=1)))
# Beyond Vysokovoltnaya. The first house looks at the junction with its gable, panorama ks_s1147c.
H(31475322,2008.6,698.4,11.,13.,3.,"d",3.9,"e6e1d8","brickw","6f8093",front=2,left=2,right=2,gable="e6e1d8",verge="b9bec2")
H(31475324,1991.4,723.6,10.4,9.4,2.9,"hip",3.,"b79a7a","brickw","8a7868",front=2)
H(31475325,1983.6,739.4,11.,11.6,3.1,"d",3.4,"c4a07c","brickw","7a6455",front=2,gable="c4a07c",verge="6a4a40")
H(31475327,1971.4,746.,10.,9.,2.8,"hip",2.6,"d8d2c4","plaster","a89a86",front=2)
H(31475328,1973.4,770.4,10.4,9.,2.9,"s",2.8,"a9aeac","siding_wall","ccd1d1",front=2,gable="a9aeac")
H(31475330,1950.2,781.4,11.,9.4,2.8,"d",2.9,"8d7d68","planks","7d6656",front=3,gable="8d7d68",planks=1)
H(31475332,1945.6,801.4,11.4,10.2,3.,"hip",3.2,"b3805f","brickw","5f534c",front=3)
H(31475333,1932.6,820.6,12.,11.,3.1,"s",3.2,"d4ccbc","brickw","c6bdae",front=3,gable="d4ccbc")
H(31475335,1919.2,836.4,12.2,11.8,5.1,"s",3.2,"cdbd9c","brickw","3f8f74",front=3,left=2,right=2,gable="cdbd9c")
H(31475337,1913.,853.6,15.6,12.4,3.2,"hip",3.6,"b99572","brickw","7f979c",front=4)
# West side.
H(31475353,1973.2,690.,11.,9.6,3.,"s",3.2,"b7a58c","brickw","8d8272",front=3,gable="b7a58c")
H(31475352,1960.4,698.4,12.6,12.,3.2,"hip",4.2,"c9b498","brickw","5f4c45",front=3)
H(31475351,1948.8,713.4,11.4,14.8,3.1,"s",3.2,"dcd8ce","plaster","aebcbb",front=3,gable="dcd8ce")
H(31475350,1935.8,734.6,10.8,9.8,2.8,"d",2.9,"b9ad99","brickw","a39684",front=3,gable="8c9aa0",planks=1)
H(31475349,1921.,745.4,12.,10.6,2.9,"hip",3.,"a88468","brickw","6d5a50",front=3)
H(31475348,1912.4,762.6,13.,13.,5.1,"s",3.4,"d6c9ad","brickw","4a7fa8",front=3,left=2,right=2,gable="d6c9ad")
H(31475345,1901.4,785.6,11.4,10.4,2.9,"s",3.,"c9c2b0","brickw","b4a896",front=3,gable="c9c2b0")
H(31475343,1893.4,802.,8.8,12.6,2.8,"s",2.7,"94735a","planks","7a4f45",front=2,gable="94735a",planks=1)
H(31475342,1887.4,813.,12.4,12.6,3.2,"hip",3.4,"d1cabd","brickw","8fa0a5",front=3)
H(31475340,1874.6,832.6,11.8,11.2,3.,"s",3.2,"c08d68","brickw","c9ccca",front=3,gable="c08d68")
H(31475267,1855.6,858.6,14.4,15.6,5.1,"s",3.8,"d3c5a4","brickw","8da0a3",front=4,left=2,right=2,gable="d3c5a4")
H(31475268,1843.8,876.6,13.,12.8,3.1,"s",3.6,"e2ddd1","plaster","8b9ea1",front=3,gable="e2ddd1")
H(31475271,1831.6,892.6,14.,12.6,3.1,"s",3.6,"b98a66","brickw","a4b2b2",front=4,gable="b98a66")
H(31475273,1810.,908.6,9.2,12.,3.,"s",3.,"d8c7a6","brickw","b9353a",front=2,gable="d8c7a6")
H(31475275,1799.6,917.4,8.6,9.4,2.9,"hip",2.7,"d9d4cb","siding_wall","6a5c84",front=2)
H(31475277,1803.6,942.6,9.8,11.4,2.8,"d",2.8,"9c978c","planks","8e8f8a",front=3,gable="7f9aa6",planks=1)
H(31475280,1788.8,961.,10.6,12.,3.,"d",3.,"c6b9a1","brickw","a9a297",front=3,gable="c6b9a1")
H(31475282,1774.,981.2,9.2,13.4,3.,"s",2.8,"c2a07c","brickw","a4623f",front=2,gable="c2a07c")
H(31475284,1764.6,995.4,9.,13.8,3.,"s",3.,"dad3c5","plaster","b83c43",front=2,gable="dad3c5")
H(31475286,1755.,1018.,10.8,11.4,2.9,"d",3.,"b7a68c","brickw","a08f78",front=3,gable="8d7d64",planks=1)
# East side between Agadullina and the lane before the round plot.
H(31475249,1887.4,883.4,13.4,12.8,3.1,"s",3.4,"cfc3ab","brickw","cfd4d3",front=4,gable="cfc3ab")
H(31475251,1876.6,902.,11.6,10.6,2.9,"hip",3.,"a57a5c","brickw","9a8c78",front=3)
H(31475252,1867.4,916.4,10.4,12.4,3.,"s",3.1,"e0d9cc","plaster","c98d8a",front=3,gable="e0d9cc")
H(31475254,1857.4,926.4,9.2,9.4,2.9,"d",2.9,"c9bda4","brickw","2f7d7c",front=2,gable="c9bda4")
H(31475256,1846.2,948.4,11.,14.4,3.1,"d",3.6,"bca284","brickw","8399a1",front=3,gable="bca284")
H(31475258,1835.6,965.8,11.8,13.,3.1,"s",3.4,"d9d5ca","siding_wall","dfe1de",front=3,gable="d9d5ca")
H(31475260,1822.4,981.6,11.6,13.2,3.1,"s",3.4,"b77c5a","brickw","d3b9b2",front=3,gable="b77c5a")
H(31475261,1809.6,1003.,10.4,12.2,3.,"s",3.2,"cfc8b9","brickw","a9b8bb",front=3,gable="cfc8b9")
H(31475263,1795.8,1019.4,7.6,11.6,2.8,"s",2.5,"9d8b73","planks","d2d4d0",front=2,gable="9d8b73",planks=1)
H(31475264,1788.6,1031.2,11.6,13.,3.2,"hip",3.6,"b08a68","brickw","5d4c48",front=3)
# Houses that the map does not have, all by the picture.
H(None,1737.,1042.6,10.4,12.4,3.,"s",3.2,"b9876a","brickw","77606a",front=2,gable="b9876a")
H(None,1726.,1058.6,9.6,12.6,2.9,"s",2.9,"cdc6b9","plaster","9a9a94",front=2,gable="cdc6b9")
H(None,1713.4,1075.,10.4,13.,3.,"s",3.1,"a87c5e","brickw","b89b8b",front=2,gable="a87c5e")
H(None,1702.4,1096.6,7.4,10.4,2.7,"s",2.5,"8f806a","planks","b0a48f",front=2,gable="8f806a",planks=1)
H(None,1691.4,1111.6,8.,11.4,2.8,"s",2.7,"c5b594","brickw","b7ab98",front=2,gable="c5b594")
H(None,1680.4,1126.6,7.8,14.,2.9,"s",2.8,"d8d3c7","siding_wall","dcdcd6",front=2,gable="d8d3c7")
H(None,1668.,1144.6,12.,13.4,3.1,"s",3.6,"d9cfbb","brickw","3f8f86",front=3,gable="d9cfbb")
H(None,1770.4,1066.4,15.6,14.4,3.2,"hip",3.8,"c4b194","brickw","a9b3b3",front=4)
# No. 71 on Chaikovskogo: pale brick, red mansard, its long side looks at the crossroads.
ROAD.world = {298775089: ([1699.4,1164.6,15.6,13.,.53],5.7,"mansard",4.4,"c4b494","brickw","bf2f33",
    dict(front=2,left=2,right=2,gable="b0563f",verge="a32a2e",flues=[[1.2,1.6,.7,.4],[5.2,1.2,.8,.6]],stack="a4392f"))}

# x, z, width, depth, height, wall, fabric, door, top, kind, bays
G(2103.6,516.6,5.6,5.2,2.6,"7b4a38","siding_wall","8a5038","4c342c","shed",1)
G(2059.4,590.8,5.4,5.8,2.5,"c39f62","plaster",BROWN,"9d9a90","flat",1)
G(1981.4,726.2,7.,6.4,2.5,"b9b1a0","brickw",GREY,"a9b4b8","shed",1)
G(1958.8,760.6,8.,7.6,2.6,"cdc6b8","brickw",GREY,"c7c9c2","flat",2)
G(1927.6,806.4,7.4,6.2,2.5,"a57a5c","brickw",MAROON,"dcdedb","shed",1)
G(1903.6,841.6,7.,7.4,2.5,"c7bda9","brickw",BROWN,"b9b2a6","flat",1)
G(1917.4,773.8,9.6,8.,2.9,"b9b9b3","brickw","7b8589","b7bab6","flat",2)
G(1822.4,923.,9.6,8.6,2.7,"a9bcc6","siding_wall","5f7f95","8fa9b5","shed",2)
G(1792.6,973.6,6.8,8.,2.5,"b3b7b6","siding_wall",GREY,"a3b1b6","shed",1)
G(1813.4,985.2,6.6,6.6,2.5,"b77c5a","brickw",MAROON,"d8cec6","flat",1)
G(1755.6,1071.8,5.,7.2,2.6,"cfd6d4","siding_wall","3c8a82","4f9f98","shed",1)

SHEET = lambda c,h=1.8,p="3b3533":("sheet",h,c,p,2.5)
PICKET = lambda c="6f6353":("picket",1.3,c,"493e33",2.4)
WEB = ("mesh",1.4,"8d9492","4f5452",2.7)
_s = lambda x,z:ROAD.near(*fix(x,z))
ROAD.gates = [
    # s, d, width, height, leaf, post, style
    (88.6,-10.6,1.2,2.,"9ba3a4","2f6b57","flat"),
    (214.4,-7.4,3.6,1.9,BROWN,"3b3533","flat"),(233.6,-7.6,3.4,1.9,"6d4a3c","b98c62","flat"),(251.4,-7.4,3.4,1.9,GREY,"4a4f52","flat"),(285.6,-7.6,3.4,1.9,"2f5f4d","3b3533","flat"),(306.6,-7.6,3.6,1.9,MAROON,"3b3533","flat"),(339.4,-7.4,3.6,1.9,"3f8f74","3b3533","flat"),
    (196.4,6.6,3.4,1.9,GREY,"4a4f52","flat"),(221.4,7.6,3.6,1.9,"3c8a82","4a4f52","flat"),(243.4,7.4,3.4,1.9,BROWN,"3b3533","flat"),(259.8,7.4,3.4,1.9,"6d4a3c","3b3533","flat"),(322.4,7.4,3.2,1.9,BROWN,"3b3533","flat"),(337.4,7.4,3.6,1.9,GREY,"4a4f52","flat"),(356.4,7.4,3.4,1.9,"2f5f4d","3b3533","flat"),
    (397.6,7.4,3.8,1.9,GREY,"b9b2a4","flat"),(417.6,7.4,3.6,1.9,"5a7d8c","3b3533","flat"),(441.6,7.4,3.8,1.9,BROWN,"b98c62","flat"),(494.6,7.4,3.4,1.9,"6d4a3c","3b3533","flat"),(541.6,7.4,3.6,1.9,"a4623f","3b3533","flat"),(560.6,7.4,3.4,1.9,MAROON,"3b3533","flat"),(583.,7.4,3.2,1.5,"7d705c","493e33","flat"),
    (401.4,-8.,3.6,1.9,GREY,"4a4f52","flat"),(421.,-8.,3.4,1.9,BROWN,"3b3533","flat"),(440.6,-8.2,3.4,1.9,"8d4a48","3b3533","flat"),(456.6,-8.2,3.2,1.9,"2f7d7c","3b3533","flat"),(477.6,-8.2,3.4,1.9,"5a7d8c","3b3533","flat"),(500.6,-8.2,3.6,1.9,GREY,"4a4f52","flat"),(543.4,-8.2,3.4,1.9,GREY,"4a4f52","flat"),(584.6,-8.2,3.6,1.9,BROWN,"b98c62","flat"),
    (614.,9.4,3.4,1.8,MAROON,"3b3533","flat"),(634.,9.6,3.2,1.6,"7d705c","493e33","flat"),(655.,9.6,3.4,1.9,BROWN,"3b3533","flat"),(712.6,9.6,3.4,1.9,GREY,"4a4f52","flat"),(732.4,9.6,3.8,1.9,"3f8f86","3b3533","flat"),
]
for line in [
    # The long brown fence behind the blue car, garden pickets, grey sheets by the pole.
    (44.6,50.,-10.6,-10.6,*PICKET("9a8a72")),(80.4,83.6,-10.4,-10.4,*SHEET("aab2b3",1.6,"8b9294")),
    (85.8,92.,-10.6,-10.6,*SHEET("aab2b3",1.9,"2f6b57")),(92.,117.,-10.6,-9.6,*SHEET("7d342d",1.8)),
    (176.,186.,-9.,-8.6,*SHEET("a5282f",1.4)),(205.,220.,-7.4,-7.4,*SHEET(BROWN)),(222.,240.,-7.4,-7.6,*SHEET("6d4a3c")),(240.,258.,-7.4,-7.4,*SHEET(GREY)),(268.,298.,-7.4,-7.6,*SHEET("2f5f4d",1.7)),(298.,314.,-7.6,-7.6,*SHEET(MAROON)),(330.,350.,-7.4,-7.4,*SHEET("5d8a78")),(357.,366.,-7.4,-7.2,*SHEET(GREY)),
    (198.,206.,7.,7.,*SHEET(GREY)),(210.,230.,7.6,7.6,*SHEET("6f8f8b")),(234.,252.,7.4,7.4,*PICKET()),(252.,270.,7.4,7.4,*SHEET("6d4a3c")),(270.,276.6,7.4,7.4,*SHEET("4a6f8a")),(312.,330.,7.4,7.4,*SHEET(BROWN,1.7)),(330.,346.,7.4,7.4,*SHEET(GREY)),(346.,366.,7.4,7.2,*SHEET("3f6a58",1.7)),
    (384.,408.,7.2,7.4,*SHEET(GREY)),(408.,426.,7.4,7.4,*SHEET("5a7d8c")),(427.,444.6,7.4,7.4,*SHEET(BROWN)),(464.4,470.,7.4,7.4,*SHEET(MAROON,1.7)),(484.,505.,7.4,7.4,*PICKET("7d705c")),(505.,522.,7.4,7.4,*WEB),(532.,551.,7.4,7.4,*SHEET("a4623f",1.7)),(551.,569.,7.4,7.4,*SHEET(MAROON,1.7)),(575.,592.,7.4,7.4,*PICKET()),
    (391.,410.,-8.,-8.,*SHEET(GREY,1.7)),(410.,430.,-8.,-8.2,*PICKET()),(430.,448.,-8.2,-8.2,*SHEET("8d4a48",1.7)),(448.,466.,-8.2,-8.2,*SHEET("4b7f80",1.7)),(466.,488.,-8.2,-8.2,*SHEET("5a7d8c",1.7)),(488.,511.,-8.2,-8.2,*SHEET(GREY)),(526.,553.,-8.2,-8.2,*SHEET(BROWN,1.7)),(553.,575.,-8.2,-8.2,*PICKET("7d705c")),(575.,597.,-8.2,-8.,*SHEET(BROWN)),
    (606.,624.,9.4,9.4,*SHEET(MAROON,1.7)),(624.,645.,9.6,9.6,*PICKET()),(645.,668.,9.6,9.6,*SHEET(BROWN,1.7)),(668.,704.,9.6,9.6,*WEB),(704.,720.,9.6,9.6,*SHEET(GREY,1.7)),(724.,740.,9.6,9.8,*SHEET("3f7f78",1.7)),
]:
    ROAD.fences += cut(line,[(g[0],g[2]) for g in ROAD.gates if g[1]*line[2]>0])
def _gap(s, a, b):
    """Line between two plots moved along the street into the free gap."""
    from shapely.geometry import LineString,Polygon
    solid = [Polygon(_corners(r)) for r,_ in ROAD.outlines().values()]+[Polygon(_corners(g["rect"])) for g in ROAD.furniture()["garages"]]
    best = None
    for step in range(0,21):
        for t in {s+step*.5,s-step*.5}:
            line = LineString([ROAD.at(t,a),ROAD.at(t,b)]).buffer(.5)
            cost = sum(line.intersection(p).area for p in solid)*4.+abs(t-s)*.1
            if best is None or cost<best[0]-1e-6:
                best = cost,t
    return best[1],a,b


def _corners(r):
    c,n = math.cos(r[4]),math.sin(r[4])
    return [(r[0]+u*r[2]*.5*c-v*r[3]*.5*n,r[1]+u*r[2]*.5*n+v*r[3]*.5*c) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]


ROAD.sides = [(*_gap(s,a,b),*WEB) for s,a,b in ((206.,7.,34.),(230.,7.6,34.),(252.,7.4,34.),(270.,7.4,36.),(330.,7.4,25.),(346.,7.4,34.),(408.,7.4,36.),(427.,7.4,36.),(449.,7.4,36.),(470.,7.4,36.),(505.,7.4,36.),(522.,7.4,36.),(551.,7.4,36.),(569.,7.4,34.),(592.,7.4,30.),
    (204.,-7.4,-34.),(221.,-7.4,-34.),(240.,-7.4,-34.),(262.,-14.,-36.),(314.,-7.6,-23.),(350.,-7.4,-34.),(410.,-8.,-36.),(430.,-8.2,-36.),(448.,-8.2,-34.),(466.,-8.2,-34.),(488.,-8.2,-36.),(526.,-8.2,-36.),(553.,-8.2,-34.),(575.,-8.2,-34.),(597.,-8.,-30.))]
F = lambda *q:[fix(*p) for p in q]
ROAD.lines = [
    # No. 13: brown sheets round the front garden with a wicket, panorama ks_s1147h31501894.
    ([(2112.4,502.6),(2109.6,504.4),(2109.04,505.08)],"level",1.75,"5e3b2f","4a4747",2.4),
    ([(2108.26,506.02),(2107.7,506.7),(2106.6,509.2),(2106.2,512.4)],"level",1.75,"5e3b2f","4a4747",2.4),
    # Low fence of no. 17B between piers of pale brick along the road.
    ([(2094.4,522.6),(2088.4,532.6)],"sheet",1.15,"5e3b2f","c8b08a",2.6),
    # Long brown fence behind the pole.
    ([(2088.,535.4),(2083.4,543.6),(2078.4,554.6)],"sheet",1.9,"5e3b2f","3b3533",2.5),
    # Corner of no. 29 and the back lane.
    (F((2024.6,640.4),(2032.,645.6),(2045.4,652.4)),"sheet",1.8,"7d342d","3b3533",2.5),
    # Vysokovoltnaya: green sheets beyond the dark shed.
    ([(1971.4,669.4),(1964.6,666.2),(1957.6,663.)],"sheet",1.7,"1f5a35","2a4a35",2.5),
    # Rear fence behind no. 14, panorama ks_s1147h31475327.
    ([(1922.4,703.6),(1918.2,711.4),(1913.4,720.2)],"sheet",2.05,"53302a","3b2622",2.5),
    # Front of no. 71: red sheets between brick piers.
    ([(1688.,1172.),(1694.6,1175.4),(1701.,1178.4)],"sheet",1.35,"a5242b","b9a27c",3.),
    ([(1704.6,1179.4),(1722.,1184.4),(1741.,1189.6)],"sheet",1.35,"a5242b","b9a27c",3.),
]
ROAD.drives = [(s,d,half,name) for s,d,half,name in [
    (30.,-8.,2.6,"dirt"),(41.4,-12.,1.2,"dirt"),(47.4,-13.,1.2,"dirt"),(58.8,-13.,1.6,"dirt"),(75.,-11.,3.6,"dirt"),(88.6,-10.6,.6,"stone"),
    *[(g[0],g[1],1.7,"stone" if i%3==0 else "dirt") for i,g in enumerate(ROAD.gates) if g[0]>150.],
    (264.4,-9.,3.4,"stone"),(300.,6.4,4.4,"stone"),(320.6,-9.,2.8,"dirt"),(355.,-7.,2.6,"dirt"),(476.6,5.6,4.4,"stone"),(526.6,7.6,2.6,"stone"),(518.4,-8.,2.6,"dirt"),(588.,-8.,2.,"dirt")]]
ROAD.drives_world = [((1909.,716.),(1895.,739.),1.4,"dirt"),(fix(1757.,1078.),fix(1790.,1094.),2.2,"dirt"),(fix(1758.,1041.),fix(1745.,1037.),1.8,"dirt")]
ROAD.plants = [
    # Broad hedge and a pale spruce at the first drive, two trimmed shrubs before
    # the second one, panoramas ks_s1147h31501902 and ks_s1147h31501904.
    (25.4,-4.9,9,1.25),(23.,-5.3,9,1.3),(24.2,-6.9,9,1.35),(26.6,-6.2,9,1.2),(21.,-6.6,9,1.3),(44.4,-5.,9,.5),
    # The tall crown at the pole of no. 25, the wild shrub before no. 27, the vine at its gate.
    (57.,-8.4,4,.6),(58.,-9.2,4,.5),(82.,-8.4,9,1.6),(84.4,-9.8,9,1.5),(79.4,-9.6,9,1.4),(83.2,-6.8,7,.9),(86.6,-11.8,9,1.),(91.,-11.8,9,.95),(100.,-14.,6,1.1),
    # Two young trees on the grass before the dark shed.
    (155.,10.4,4,.36),(157.4,13.6,4,.38),(163.,-10.6,4,.4),(170.,-9.,9,1.1),(182.,-7.,9,.9),
]
ROAD.plants_world = [
    # Spruces and lilacs left of no. 13, young apples along the road of no. 17B.
    (2114.6,498.4,2,.66),(2119.,495.6,2,.6),(2111.8,495.,9,1.2),(2109.4,502.6,9,.42),(2106.4,505.6,9,.38),(2105.2,508.2,9,.42),(2104.9,510.8,9,.4),
    # The pale spruce left of the green gates, a low shrub at the wooden fence.
    (2070.4,559.6,2,.42),(2068.4,562.6,9,.42),
    (2091.4,523.4,4,.27),(2089.4,526.8,4,.26),(2087.4,530.2,4,.28),
    # Young crowns in the wide grass at the junction, panorama ks_s1147h31475322.
    (2017.2,682.8,4,.5),(2021.,690.4,9,1.6),(2028.6,686.,4,.44),(2012.4,678.6,9,1.1),
    (1964.8,662.2,4,.24),(1913.6,716.8,9,.6),(1941.4,670.4,4,.26),(1940.4,677.4,4,.22),
]
ROAD.clear_areas = [(-34.,0.,-20.,6.),*[(20.*i-2.,20.*i+22.,-9.,-3.) for i in range(0,37)],*[(20.*i-2.,20.*i+22.,3.,8.) for i in range(7,37)],(120.,176.,-34.,-3.),(134.,176.,3.,30.),(700.,748.,-46.,-4.),(256.,274.,43.,55.),
    # Open gravel between the fence of no. 71 and Chaikovskogo, panorama ks_s1147a.
    (744.,774.,-58.,-3.5)]
# Front gardens that the pictures show without tall shrubs.
ROAD.shut = [(1700.,1176.,9.),(1712.,1180.,9.),(2110.,507.,9.5),(2090.,531.,7.),(2083.,541.,9.),(2067.,579.,6.)]
ROAD.guard = math.inf
# Dark sheet shed with its long side to Vysokovoltnaya, the pale row and the
# gabled garages behind no. 14, the rubble wall between them.
SHEDS = [
    # Grey garage of no. 25 with a low gable and two white gates to the street.
    dict(rect=[2054.4,604.,9.4,12.4,-2.595],h=2.6,rise=1.7,wall="a9b0b1",fabric="siding_wall",top="a3abac",verge="8b9496",doors=[[-3.2,3.,2.25,"e4e5e2"],[1.4,3.,2.25,"e4e5e2"],[4.6,.9,2.,"9aa0a0"]],end=1),
    dict(rect=[1974.4,675.2,12.,5.2,3.586],h=2.7,rise=.5,wall="393835",fabric="steel_wall",top="8f8a88",verge="6f5c58",doors=[]),
    dict(rect=[1911.,731.6,9.6,8.,2.13],h=3.8,rise=1.8,wall="cbbd9a",fabric="stone",top="4b5054",verge="4b5054",doors=[[-1.6,2.6,2.3,"3f9a83"]]),
    dict(rect=[1905.4,740.4,10.6,8.,2.13],h=3.4,rise=1.5,wall="cfc3a4",fabric="stone",top="5a5f63",verge="4b5054",doors=[[2.6,2.8,2.3,"b9bdbd"],[-2.4,2.6,2.3,"3f9a83"]]),
    dict(rect=[1950.6,811.4,15.6,5.8,2.13],h=2.8,rise=.6,wall="8d99a5",fabric="steel_wall",top="2f5fa8",verge="2f5fa8",doors=[]),
    dict(rect=[1932.,846.4,13.,4.8,2.13],h=2.6,rise=.5,wall="5d7a70",fabric="steel_wall",top="2f6f66",verge="2f6f66",doors=[]),
    dict(rect=[1711.4,1148.4,13.4,9.4,.53],h=3.1,rise=.9,wall="b7a78c",fabric="brickw",top="a9b4b4",verge="8b9496",doors=[[-3.4,2.8,2.4,"6d787a"],[2.6,2.8,2.4,"6d787a"]]),
    dict(rect=[1725.8,1157.2,17.,9.4,.53],h=3.1,rise=.9,wall="b7a78c",fabric="brickw",top="8b9ea9",verge="8b9496",doors=[[-4.6,2.8,2.4,"6d787a"],[0.,2.8,2.4,"6d787a"],[4.6,2.8,2.4,"6d787a"]]),
]


def _along(x, z, t, back, w, d, u=(-.5177,.8556)):
    """Box of a row that starts at x, z: its front stands `back` behind the line.
    The fronts look at the street, local x runs to the south."""
    n = (-u[1],u[0])
    r = t+w*.5
    k = back+d*.5
    a = math.atan2(u[1],u[0])
    return [round(x+u[0]*r-n[0]*k,2),round(z+u[1]*r-n[1]*k,2),w,d,round(a,4)]


# Nos. 21-23, panorama ks_s1147h31501902: one white wall with green and pale
# gates, an ochre shed looks over its lower part, an orange one over the end.
# start, step, setback, width, depth, height, gates [shift, width, height, colour]
ROW = (2077.3,555.9)
WHITE_WALL = [
    dict(rect=_along(*ROW,0.,0.,13.5,8.,),h=2.95,doors=[[-3.9,2.6,2.25,"2f6b45"],[2.,2.7,2.25,"2f6b45"],[5.35,2.7,2.25,"2f6b45"]],wall="e6e5df",fabric="plaster",cap="d5d5cf"),
    dict(rect=_along(*ROW,13.5,-.25,4.2,3.6),h=2.3,doors=[[.55,2.5,2.05,"e9e9e4"]],wall="d9dcda",fabric="siding_wall",cap="b9bdbb"),
    dict(rect=_along(*ROW,17.7,.0,5.4,.4),h=1.9,doors=[],wall="e6e5df",fabric="plaster",cap="c9cdca"),
    dict(rect=_along(*ROW,13.4,3.5,4.9,5.4),h=4.2,rise=.45,wall="cbbd98",fabric="siding_wall",top="8f989b",verge="7a8285",doors=[]),
    dict(rect=_along(*ROW,18.5,1.4,2.6,5.),h=2.75,rise=.55,wall="cf8420",fabric="siding_wall",top="d08a24",verge="b8741a",doors=[]),
]
# Rear row behind no. 14, panorama ks_s1147h31475352: sheds of pale sheets set
# side by side, every one of its own height.
ROW2 = (1946.3,673.1)
_t = 0.
for w,h,back,d,c in ((3.9,2.7,-.4,5.4,"98a6ad"),(6.6,2.35,0.,5.,"a1aeb3"),(5.6,2.55,-.15,5.,"95a3aa"),(5.,2.1,.1,4.6,"a4b0b4"),(6.8,1.9,0.,4.4,"93a0a6"),(6.2,2.2,-.1,4.2,"9dabb0")):
    SHEDS.append(dict(rect=_along(*ROW2,round(_t,2),back,w-.04,d),h=h,rise=.28,wall=c,fabric="steel_wall",top="b9c2c4",verge="9da5a7",doors=[]))
    _t += w
_rng = np.random.default_rng(11472)
# Uncut grass before it, to the breast.
HERBS = []
for _ in range(230):
    t,k = _rng.uniform(-3.,31.),1.+5.6*_rng.random()**1.3
    HERBS += [round(float(ROW2[0]-.5177*t-.8556*k),2),round(float(ROW2[1]+.8556*t-.5177*k),2)]
# The same grass beside the brick hut, panorama ks_s1147h31475343.
for _ in range(70):
    HERBS += [round(float(_rng.uniform(1891.,1897.4)),2),round(float(_rng.uniform(726.,741.)),2)]
WALLS = [[1913.2,720.4,1910.6,724.8,2.1]]
# Brick transformer hut with one white door, a banner without words on no. 71.
HUT = [1889.6,719.4,8.4,6.8,-.98]
# Wooden lattice mast of the line and the poles: x, z, height, foot of the strut.
MAST = [1967.6,657.4,11.4]
POLES = [[2090.4,520.4,7.2,0.,0.],[2082.6,541.2,7.4,-1.1,1.4],[2059.6,574.,7.4,0.,0.],[2047.6,593.8,7.4,0.,0.],[2034.3,615.7,7.4,0.,0.],[2022.1,635.8,7.4,0.,0.]]
SIGNS = [[1990.6,656.4,"main"],[1989.,655.2,"bump"]]
TREES = 229000


settle = ROAD.settle
outer_ground,verge = ROAD.outer_ground,ROAD.verge


def outer_trees(tr, *args):
    return ROAD.outer_trees(tr,*args,TREES-len(tr))


def solid_extra():
    return [r["rect"] for r in SHEDS+WHITE_WALL]+[HUT]


ROAD.blocks = solid_extra()


def yard():
    """Crushed stone from the kerb of Chaikovskogo to the fence of no. 71."""
    u = np.array([1822.63-1666.,1231.1-1187.84]);u /= np.hypot(*u)
    n = np.array([-u[1],u[0]])
    out = []
    for s in np.arange(1.,47.1,2.):
        # The lane joins on the left, the grass strip begins on the right.
        far = float(np.interp(s,[1.,8.,20.,34.,47.],[-17.,-18.,-17.6,-14.6,-10.4]))
        half = (-6.9-far)*.5
        c = np.array([1666.,1187.84])+u*s+n*(-6.9-half)
        out.append([round(float(v),4) for v in (*c,*n,half,half,min(1.,(s+1.)/4.,(48.-s)/7.))])
    return out


def furniture():
    out = ROAD.set_()
    s = [ROAD.at(p,-5.4) for p in (196.,236.,276.,316.,352.,394.,434.,474.,514.,554.,592.)]+[ROAD.at(p,6.) for p in (632.,672.,712.)]
    out["gates"].append(dict(out["gates"][0],x=2108.65,z=505.55,a=2.2622,w=1.22,h=1.75,c="5e3b2f",post="4a4747",kind="flat"))
    out["poles"] = POLES+[[*p,7.2,0.,0.] for p in s]
    out["wires"] = [[[p[0],p[1],p[2]-.12] for p in POLES],[[*p,7.05] for p in s]]
    out.update(sheds=SHEDS,terrace=WHITE_WALL,herbs=HERBS,yard=yard(),rough=WALLS,hut=HUT,mast=MAST,plates=SIGNS,banner=[1699.4,1164.6,.53,6.5,0.,2.7,5.6,2.8])
    return out
