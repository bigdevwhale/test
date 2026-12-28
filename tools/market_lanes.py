"""Bazarny lane from Murzina to the east end, Inkubatornaya between the bypass
and Chaikovskogo with the shop at no. 1B, Chistopolskaya, Chistopolsky
lane and the upper end of Lesnaya.

Yandex panoramas of May 2025 and April 2026 (pan:ks_s1014, ks_s1147h31501887,
ks_s1021h31502017, bz2, bz6, in1-in6, atmos_s1040_1) show the playground with
the large greenhouse, the corners of the church lane, the shop and the north
end of Inkubatornaya. The other houses follow the orthophoto: outlines and the
colours of the roofs are read there, walls, windows, gates and the colours of
the fences are estimates.
"""
import math
import numpy as np
from edge_street import Border,cut


# Bends of Lesnaya and Inkubatornaya that lie up to 7 m off the road of the orthophoto.
NODES = {1025554497:(1927.6,-637.6),8957320390:(1942.9,-615.4),1025549900:(1948.8,-606.),8957320389:(1952.9,-596.),8957320391:(1951.4,-579.),1025550863:(1952.6,-563.),
         1025554744:(2288.,1067.),8844776896:(2276.,1094.)}


def move_road(nodes):
    for i,p in NODES.items():
        if i in nodes:
            nodes[i] = complex(*p) if isinstance(nodes[i],complex) else p


class Lane(Border):
    """Whole street on the outer grid."""
    limit = 200

    def __init__(self, axis, seed):
        super().__init__(axis,seed)
        self.built = []  # houses missing on the map: rectangle and the usual specification

    def _side(self, x):
        return True

    def planted(self):
        rows = super().planted()
        return rows if self.room is None else rows[:self.room]

    def _grid(self, outer=True):
        lo,hi = self.axis.min(0)-110,self.axis.max(0)+110
        x0,z0 = [int(v)//2*2 for v in lo]
        w,h = [int(v)//2*2 for v in hi-lo]
        return x0,z0,np.zeros((h,w),np.float32),np.zeros((h,w),np.float32)

    def outer_ground(self, layers, mask):
        road,walk,trail = layers
        rows = [(name,[self.at(s,math.copysign(2.,d)),self.at(s,d)],half*2.) for s,d,half,name in self.drives]
        rows += [(name,[a,b],half*2.) for a,b,half,name in self.drives_world]
        layer = dict(paved=road,stone=walk,dirt=trail)
        for name in sorted({r[0] for r in rows}):
            m = mask(lines=[r[1:] for r in rows if r[0]==name])
            m[road>128] = 0
            np.maximum(layer[name],(m*(.8 if name=="dirt" else .93)).astype(m.dtype),out=layer[name])

    def furniture(self):
        out = super().furniture()
        out["extra"] += [dict(rect=list(r),row=self.spec((0,0,0,0,*q))) for r,*q in self.built]
        return out

    def solid(self):
        self.blocks = [list(r) for r,*_ in self.built]+list(self.solids)
        return super().solid()

    solids = ()

    def along(self, x, z, w, depth, turn=0.):
        """Rectangle at a place of the image, its front to the carriageway."""
        p = np.array((x,z))
        best = min((float(np.hypot(*(np.array(self.at(s,0))-p))),s) for s in np.arange(0,self.cum[-1],1.))[1]
        q,u = self.frame(best)
        d = (z-q[1])*u[0]-(x-q[0])*u[1]
        return [x,z,w,depth,round(self.rect(best,d,w,depth)[4]+turn,4)]


MESH = ("mesh",1.4,"8d9492","4f5452",2.7)
GREEN = ("sheet",1.9,"17a257","1d4d33",2.5)
GREY,BROWN = "a9b4b5","5a4643"

# Bazarny lane. s from Murzina, d positive on the south side.
BAZAR = Lane([(2115.3,405.54),(2226.83,465.98),(2294.24,500.92),(2357.19,536.6),(2404.1,567.74),(2515.57,613.49)],1014)
_b = BAZAR.along
BAZAR.world = {
    # Two storeys, beige, grey hipped roof: bz5.
    378111596: ([2119.,447.2,19.,9.6,-.9152],5.6,"hip",2.7,"d3c4a4","plaster","a3adad",dict(front=5,left=2,right=2,back=4)),
    # Grey metal store and the long house under a dark blue gambrel roof behind the playground.
    378111598: ([2148.2,446.8,14.5,11.2,-1.025],3.1,"s",1.9,"9aa3a4","siding_wall","aab3b4",dict(front=0,left=0,right=0,back=0,gable="9aa3a4",shed=1)),
    31501888: ([2148.2,468.,27.4,9.8,.59-math.pi],2.9,"mansard",4.,"a9adb0","siding_wall","3d5270",dict(front=5,left=1,right=1,gable="8f999f",verge="c9cdce")),
    # Brown slope with a chimney, dark timber wall towards the lane.
    31501915: (_b(2201.,466.8,12.6,9.),2.9,"s",3.4,"6d5a4b","planks","8b8378",dict(front=3,left=2,right=2,gable="7a6554",planks=1,stack="a06a50")),
    378111600: ([2184.3,417.8,13.6,11.6,.6306],3.1,"hip",3.2,"c9bda6","brickw",GREY,dict(front=3,left=2,right=2)),
    31501887: (_b(2193.9,435.6,15.6,8.6),2.9,"s",2.7,"a5866a","brickw","44566a",dict(front=3,left=1,right=1,gable="a5866a")),
    -400246: ([2219.9,441.9,13.98,9.83,.4712],2.9,"s",3.,"a89678","planks","7d706a",dict(front=3,left=2,right=2,gable="a89678",planks=1)),
    # Pale blue boards, white trim, attic window: bz2.
    -400247: (_b(2252.4,464.,12.4,9.6),2.9,"s",3.1,"86bccb","planks","a4aaa8",dict(front=4,left=2,right=2,gable="7fb6c8",verge="e6e8e4",planks=1)),
    # White-grey boards and a wide glazed veranda towards the church lane: ks_s1021h31502017.
    31501927: (_b(2232.4,490.6,9.6,12.),2.8,"d",3.3,"d2d3ce","planks","9ba19f",dict(front=2,left=3,right=4,gable="b9bcb8",verge="e3e4e0",planks=1)),
    31501923: ([2232.,514.,6.2,5.6,.5643],2.3,"s",1.,"8a7a66","planks","35655f",dict(front=0,left=0,right=0,back=0,gable="8a7a66",shed=1)),
    31501928: ([2209.4,522.4,11.6,6.6,3.7063],2.7,"s",2.6,"8d5a47","brickw","9a5a4a",dict(front=3,left=1,right=1,gable="8d5a47")),
    31502015: ([2237.,541.,11.,9.6,3.8574],2.8,"s",2.9,"7a4337","planks","6f3a2f",dict(front=3,left=2,right=2,gable="7a4337",planks=1)),
    31502017: (_b(2264.1,504.6,10.8,10.4),2.9,"hip",3.,"c2b49c","brickw","a7adab",dict(front=3,left=2,right=2)),
    31502264: (_b(2273.8,476.9,10.4,10.6),3.1,"s",3.8,"cbb799","brickw","2f6cb4",dict(front=3,left=2,right=2,gable="cbb799",verge="dfe2e2")),
    31502263: (_b(2296.4,462.2,11.,6.4),2.7,"s",1.8,"b3a58d","brickw","93a2a8",dict(front=2,left=0,right=0,gable="b3a58d")),
    31502257: ([2284.,456.4,10.8,10.,.3816],3.,"s",3.2,"b98f70","brickw",GREY,dict(front=3,left=2,right=2,gable="b98f70")),
    31502273: ([2324.8,473.7,10.4,4.4,.45],2.4,"s",1.1,"8f938d","siding_wall","93a2a8",dict(front=0,left=0,right=0,back=0,gable="8f938d",shed=1)),
    31502055: ([2327.4,534.8,10.8,5.,.516-math.pi],2.7,"s",1.7,"b7ab97","brickw","c4cbca",dict(front=2,left=0,right=0,back=0,gable="b7ab97")),
    31502195: ([2403.2,585.2,9.,8.,.5-math.pi],2.7,"s",1.8,"b2a48e","brickw","a9b1b1",dict(front=2,left=0,right=0,gable="b2a48e")),
    31502276: ([2341.8,457.2,11.4,10.8,.38],3.,"s",3.4,"c4a88c","brickw","a8454a",dict(front=3,left=2,right=2,gable="c4a88c")),
    31502269: (_b(2317.4,504.4,19.4,6.8),2.9,"s",1.9,"b2a48e","brickw","a4b0b3",dict(front=4,left=1,right=1,gable="b2a48e")),
    31502018: (_b(2291.6,521.8,7.,5.4),2.6,"s",1.4,"8d959a","siding_wall","2e6db0",dict(front=0,left=0,right=0,back=0,gable="8d959a",shed=1)),
    31502021: (_b(2298.6,531.6,12.4,10.8),3.,"s",3.7,"c4a88c","brickw","8f3a3c",dict(front=3,left=2,right=2,gable="c4a88c")),
}
BAZAR.built = [
    # Sheds and annexes of the image.
    ([2197.2,485.6,10.6,5.2,.497],2.4,"s",.9,"8f938d","siding_wall","93a2a8",dict(front=0,left=0,right=0,back=0,gable="8f938d",shed=1)),
    ([2263.,460.,7.6,6.6,.42],2.6,"s",1.4,"86bccb","planks","8fa3ad",dict(front=1,left=0,right=0,back=0,gable="86bccb",planks=1)),
    ([2283.4,485.2,6.4,5.8,.46],2.4,"s",1.2,"8a7a66","planks","2f7271",dict(front=0,left=0,right=0,back=0,gable="8a7a66",shed=1)),
    # Grey hipped house between the drives further east.
    ([2421.2,557.6,10.4,13.,.38],3.2,"hip",3.6,"b98f70","brickw","8b9ba6",dict(front=3,left=2,right=2)),
]
# The plots of Frunze, Rabochaya and Verkhnyaya are drawn by lower_lanes and upper_lanes.
for _i in (378111600,31502015,31502017,31502264,31502263,31502257,31502273,31502055,31502276,31502269,31502018,31502021):
    BAZAR.world.pop(_i)
del BAZAR.built[2]
NORTH_GATES = [(112.6,3.4,1.8,"6d5e4e","4a4038","flat"),(157.,3.6,1.9,"17a257","1d4d33","flat"),(243.,3.6,1.8,"8c8f8e","4a4f52","flat")]
SOUTH_GATES = [(151.,3.4,1.8,"17a257","1d4d33","flat"),(181.4,3.4,1.8,"8c8f8e","4a4f52","flat"),(246.6,3.6,1.9,BROWN,"33302e","flat"),(312.,3.4,1.8,"6f7f84","353b3e","flat")]
NORTH = [(50.,74.,-6.4,-6.4,"picket",1.4,"8b8578","5a5348",2.4),(91.8,120.,-6.2,-6.,"picket",1.5,"6d5e4e","4a4038",2.4),
         (133.4,166.,-7.6,-7.2,*GREEN),
         (235.4,274.,-6.4,-6.6,*MESH)]
SOUTH = [(89.4,118.,7.6,7.2,"picket",1.5,"a9aaa0","7f8077",2.4),
         (132.,160.,7.2,6.8,*GREEN),(160.,190.,6.8,6.8,"sheet",1.7,"8c8f8e","4a4f52",2.5),
         (212.,256.,7.,6.6,"sheet",1.8,"b9beba","6f7674",2.5),(281.,317.,6.4,6.6,"picket",1.4,"6b5846","45392f",2.4)]
for lines,gates in ((NORTH,NORTH_GATES),(SOUTH,SOUTH_GATES)):
    for line in lines:
        BAZAR.fences += cut(line,[g[:2] for g in gates])
    for s,w,h,c,q,style in gates:
        d = next(a[2]+(a[3]-a[2])*(s-a[0])/(a[1]-a[0]) for a in lines if a[0]<=s<=a[1])
        BAZAR.gates.append((s,d,w,h,c,q,style))
BAZAR.sides = [
    # Corners of the church lane: grey pickets, bright green sheets on rubble.
    (118.,7.2,21.,"picket",1.5,"a9aaa0","7f8077",2.4),(132.,7.2,30.,*GREEN),(133.4,-7.6,-24.,*GREEN),
    (160.,8.,30.,*MESH),(256.,6.6,26.,"sheet",1.7,"6f7f84","353b3e",2.5),(281.,6.4,28.,*MESH),(74.,-6.4,-26.,*MESH),(274.,-6.6,-30.,*MESH),
]
# Iron railing on a red footing round the playground.
PLAY = [BAZAR.at(s,d) for s,d in ((55.,8.),(62.,8.),(70.,8.),(78.,8.),(88.8,7.8))]
PLAY = [PLAY,[PLAY[-1],BAZAR.at(89.,16.),BAZAR.at(89.2,24.)]]
BAZAR.drives = [(s,math.copysign(7.4,d),1.7,"dirt") for s,d in ((112.6,-1),(157.,-1),(243.,-1),(151.,1),(181.4,1),(246.6,1),(312.,1))]
BAZAR.plots = [(95.,116.,-26.,-13.),(236.,270.,-32.,-12.),(284.,300.,10.,24.)]
BAZAR.orchard = [(91.,119.,-30.,-8.),(134.,168.,-30.,-9.),(133.,158.,9.,40.),(160.,190.,9.,30.),(236.,300.,-34.,-8.),(214.,255.,9.,30.),(92.,117.,9.,18.)]
BAZAR.plants = [
    # Lilac and bird cherry over the picket corner, maples and limes of bz2 and bz6.
    (115.6,9.4,7,1.5),(114.8,12.6,3,.5),(116.2,13.4,9,1.7),(114.4,17.,3,.46),(115.8,16.6,9,1.6),(113.,20.4,7,1.4),(112.4,9.2,9,1.35),(110.4,19.6,3,.44),(105.,19.8,9,1.5),(100.,20.2,3,.42),(93.2,10.4,6,1.),
    (136.,10.4,6,1.),(140.6,9.8,7,1.),(146.,10.2,6,.9),(143.,-6.2,7,.7),
    # Young shrubs behind the railing.
    (60.,9.6,9,.62),(65.,9.4,9,.7),(69.4,9.6,9,.6),(75.,9.5,9,.62),
    # Dense crowns beyond the store.
    (43.4,30.,3,.62),(40.,26.,3,.56),
]
BAZAR.clear_areas = [(56.,88.,7.,33.)]
BAZAR.open = [(2173.1,457.8,8.6),(2158.,457.4,3.6),(2158.4,450.6,3.6),(2160.8,445.4,2.6),(2166.,447.,3.)]
BAZAR.guard = math.inf
BAZAR.verge_width = 5.

# Inkubatornaya from the bypass down to Chaikovskogo, d positive on the west side.
INCUB = Lane([(2410.74,908.85),(2391.96,924.93),(2343.68,999.87),(2314.35,1027.5),(2288.,1067.),(2276.,1094.),(2272.97,1124.89),(2208.83,1335.46)],1040)
_i = INCUB.along
RED = "9c4146"
INCUB.world = {
    # Blue house with an ochre gable behind the yellow fence: in6, May 2025.
    31508849: ([2403.4,943.2,9.4,11.4,-2.6],2.8,"d",3.5,"3b86c4","planks","8d979b",dict(front=3,left=2,right=2,gable="cf7d33",verge="b56a2b",planks=1)),
    31508848: ([2413.6,953.6,10.6,11.4,-2.58],2.9,"d",3.3,"c4b49a","brickw","2f6fb8",dict(front=2,left=2,right=2,gable="c4b49a")),
    31508847: ([2433.4,967.4,15.4,10.8,-2.62],3.1,"s",3.8,"c9b396","brickw","8e3e42",dict(front=4,left=2,right=2,gable="c9b396")),
    31508826: ([2372.2,1001.2,10.2,14.,2.2486],3.,"s",3.7,"c2ab8e","brickw","3a78b6",dict(front=3,left=2,right=2,gable="c2ab8e")),
    -400327: ([2351.8,1035.6,12.4,10.4,-2.5482],3.,"s",3.2,"b98f70","brickw",GREY,dict(front=3,left=2,right=2,gable="b98f70")),
    1524171619: ([2286.3,1163.6,12.,10.4,_i(2286.3,1163.6,1,1)[4]],3.,"d",3.2,"bfa88a","brickw",GREY,dict(front=3,left=2,right=2,gable="bfa88a")),
    -300694: (_i(2264.4,1230.8,11.4,9.6),3.1,"s",3.5,"cdbb9d","brickw","4a55a8",dict(front=3,left=2,right=2,gable="cdbb9d",verge="dcdedd")),
    -300695: (_i(2262.4,1254.8,11.8,11.8),3.2,"d",3.8,"b8815f","brickw",GREY,dict(front=3,left=2,right=2,gable="b8815f")),
    -300696: (_i(2245.8,1276.2,10.8,11.4),3.,"d",3.3,"c6b393","brickw",GREY,dict(front=3,left=2,right=2,gable="c6b393")),
    -300697: (_i(2241.6,1300.4,13.6,15.),3.1,"d",3.6,"c9b99d","brickw","b4bdbd",dict(front=3,left=3,right=3,gable="c9b99d")),
}
INCUB.built = [
    (_i(2302.2,1074.,11.4,16.),2.9,"d",2.7,"9d8a72","planks","9a9c97",dict(front=2,left=2,right=2,gable="9d8a72",planks=1)),
    (_i(2322.4,1082.6,12.,8.),2.8,"s",2.4,"b2a48e","brickw","8fa3ad",dict(front=2,left=1,right=1,gable="b2a48e")),
    (_i(2309.6,1059.6,8.6,8.6),2.7,"s",2.3,"b9b09a","planks","b5b3a0",dict(front=2,left=1,right=1,gable="b9b09a",planks=1)),
    (_i(2283.8,1098.2,13.,6.8),2.6,"s",1.5,"8f8b84","siding_wall","5f6570",dict(front=0,left=0,right=0,back=0,gable="8f8b84",shed=1)),
    (_i(2303.,1113.4,6.6,6.6),2.7,"hip",2.2,"b2a48e","brickw","a9bfcc",dict(front=2,left=1,right=1)),
    (_i(2291.,1135.2,8.4,9.),2.8,"d",2.9,"b48a6a","brickw",RED,dict(front=2,left=1,right=1,gable="b48a6a")),
    (_i(2294.4,1146.9,11.,8.6),2.9,"s",3.1,"c6b393","brickw","b0565a",dict(front=3,left=1,right=1,gable="c6b393")),
    (_i(2277.3,1185.8,9.,11.4),2.9,"d",2.9,"bfa88a","brickw",GREY,dict(front=2,left=2,right=2,gable="bfa88a")),
    (_i(2272.9,1203.,11.,10.),3.,"d",3.2,"c4b49a","brickw",GREY,dict(front=3,left=2,right=2,gable="c4b49a")),
    (_i(2263.8,1217.8,6.6,8.),2.6,"s",1.4,"cbd0cf","siding_wall","c2ccd0",dict(front=0,left=0,right=0,back=0,gable="cbd0cf",shed=1)),
    (_i(2253.4,1241.8,7.6,7.2),2.5,"s",1.2,"a99c88","brickw","a39d92",dict(front=0,left=0,right=0,back=0,gable="a99c88",shed=1)),
    (_i(2246.,1264.2,5.6,7.6),2.4,"s",1.,"8a7360","planks","84584c",dict(front=0,left=0,right=0,back=0,gable="8a7360",shed=1)),
    # West side.
    (_i(2259.2,1117.,16.,7.6),2.9,"s",1.9,"aaa79e","brickw","a9adab",dict(front=3,left=0,right=0,gable="aaa79e")),
    (_i(2243.4,1167.2,16.4,5.),2.7,"s",1.2,"9fb4c4","siding_wall","3a86cc",dict(front=0,left=0,right=0,back=0,gable="9fb4c4",shed=1)),
    (_i(2232.8,1186.6,18.,9.),3.,"s",2.8,"b48a6a","brickw","7d6f6a",dict(front=4,left=2,right=2,gable="b48a6a")),
    (_i(2220.6,1205.6,13.,13.),3.1,"hip",3.6,"c4b49a","brickw","4d827c",dict(front=3,left=2,right=2)),
    (_i(2217.,1233.8,12.4,9.),3.,"s",3.2,"a9785a","brickw","6f5f5b",dict(front=3,left=2,right=2,gable="a9785a")),
    (_i(2210.8,1252.4,6.4,8.),2.7,"s",1.7,"b2a48e","brickw","b23a3c",dict(front=1,left=0,right=0,back=0,gable="b2a48e")),
    ([2196.,1255.4,14.,9.4,.28],3.,"s",3.4,"c6b393","brickw","3f8a5c",dict(front=3,left=2,right=2,gable="c6b393")),
]
INCUB.boxes_world = [
    # Low pale garage at the end of the yellow fence.
    ([2394.6,936.6,6.2,8.6,-2.42],2.5,"9b9992","stone","8f9290","5b6a70","shed",1),
]
# Blue house with the orange gable, the yellow fence before it. The two behind it are drawn by lower_lanes.
INCUB.built.append(INCUB.world.pop(31508849))
for _j in (31508848,31508847,31508826,-400327):INCUB.world.pop(_j)
YELLOW = ("sheet",1.5,"cda61c","2b2a28",2.5)
INCUB.lines = [
    ([(2416.2,937.4),(2411.,934.2),(2404.6,930.8)],*YELLOW),([(2403.8,930.4),(2399.4,930.8)],"sheet",1.6,"c39e1c","242322",1.5),
    ([(2296.4,1064.),(2292.4,1071.4),(2288.4,1079.6),(2285.4,1087.)],"picket",1.4,"6b5846","45392f",2.4),
    ([(2279.6,1107.),(2281.4,1113.8),(2289.,1117.4),(2299.,1121.6)],"picket",1.4,"6b5846","45392f",2.4),
    ([(2282.6,1131.),(2281.,1141.),(2278.4,1152.)],"sheet",1.8,RED,"33302e",2.5),
    ([(2272.,1172.),(2267.4,1181.),(2264.,1190.6)],"sheet",1.8,"8c8f8e","4a4f52",2.5),
    ([(2262.8,1194.6),(2260.,1204.),(2257.4,1212.)],*MESH),
    ([(2255.4,1220.),(2252.6,1229.),(2250.2,1236.)],"sheet",1.9,"4a5f86","2b3138",2.5),
    ([(2248.2,1247.),(2245.4,1256.6)],"sheet",1.8,BROWN,"33302e",2.5),
    ([(2237.4,1270.),(2234.8,1278.4),(2232.8,1287.)],"sheet",1.8,"6f7f84","353b3e",2.5),
    ([(2231.6,1291.),(2229.,1300.4),(2226.6,1311.4)],"sheet",1.9,"3f7c86","353b3e",2.5),
    ([(2226.6,1311.4),(2240.,1314.6),(2256.,1318.6),(2269.,1321.8)],*MESH),
    ([(2228.6,1216.),(2224.4,1229.),(2219.2,1243.)],"sheet",1.8,"7d8a8c","3b4246",2.5),
    ([(2217.4,1247.6),(2212.6,1263.)],"picket",1.4,"75624e","493e33",2.4),
]
INCUB.drives_world = [((2388.,927.4),(2394.,934.),2.2,"dirt"),((2272.8,1113.),(2264.,1111.),2.4,"stone"),((2246.6,1207.),(2232.,1204.),4.2,"dirt"),((2219.8,1299.6),(2230.4,1301.8),2.2,"stone")]
INCUB.plants_world = [(2419.,947.,3,.42),(2425.,946.,3,.5),(2282.,1129.4,6,1.),(2263.,1192.,7,.9),(2241.,1289.4,6,1.)]
# Brushwood on both sides of the mouth at the bypass: in6, May 2025.
def _thicket():
    rng = np.random.default_rng(1046)
    out = []
    v0,v1 = np.array((2410.7,908.9)),np.array((2297.5,842.2))
    n = np.array((v1-v0)[::-1])*(-1.,1.)/np.hypot(*(v1-v0))
    for _ in range(4000):
        s,d = rng.uniform(13.,66.),rng.uniform(6.6,19.)
        if len(out)>=78:d,s = -rng.uniform(6.8,10.),rng.uniform(33.,58.)
        x,z = INCUB.at(s,d)
        if abs(((x,z)-v0)@n)<9. or math.dist((x,z),(2395.,936.))<8. or any(math.dist((x,z),q[:2])<2.2 for q in out):continue
        kind = int(rng.choice((9,7,6,8),p=(.62,.2,.12,.06)))
        out.append((x,z,kind,round({9:1.6,7:1.3,6:1.1,8:.34}[kind]*rng.uniform(.8,1.2),2)))
        if len(out)==90:break
    return out
THICKET = _thicket()
# Bank of broken brick along the track, bar frame against the yellow fence.
RUBBLE = [2404.6,922.9,12.,3.2,2.47]
FRAME = [2410.3,932.4,3.1,2.4,1.75]
INCUB.guard = math.inf
INCUB.verge_width = 5.
INCUB.limit = 160

# Chistopolskaya from Oktyabrskaya (av_s1101, av_s1101p0, ks_res10570, May 2025),
# d positive on the north-west side. Past the first houses only the orthophoto.
HILL = Lane([(1954.,-671.),(1927.6,-637.6),(1905.,-614.),(1879.,-574.),(1871.,-553.),(1870.,-537.),(1884.,-505.),(1899.,-470.),(1913.,-436.),(1914.,-400.)],1101)
_h = HILL.along
GREEN_ROOF,CREAM = "3f9e58","d8c88e"
HILL.world = {
    # No. 136 on Oktyabrskaya: attic house, its gable to the main road.
    -200208: ([1950.9,-645.4,10.6,17.6,-2.36],2.9,"d",5.2,CREAM,"siding_wall",GREEN_ROOF,dict(front=2,left=4,right=4,gable=CREAM,verge="2c7a48",stack="2f7d4b")),
    -300843: ([1971.6,-642.6,12.,13.,.4887-math.pi],3.2,"d",3.8,"8e4a3a","brickw","b3b6b3",dict(front=1,left=1,right=1,gable="6d5a50")),
    -200209: (_h(1905.9,-631.4,14.,11.6),3.1,"hip",3.4,"c9ac8e","brickw","a4474c",dict(front=4,left=2,right=2)),
    -200210: (_h(1875.8,-620.4,13.,15.4),5.5,"hip",3.6,"b98a68","brickw","8c9aa3",dict(front=3,left=3,right=3)),
    -200211: (_h(1872.4,-601.2,9.4,13.6),3.1,"d",3.2,"c4b49a","brickw",GREY,dict(front=2,left=2,right=2,gable="c4b49a")),
    -200212: ([1921.2,-611.,14.6,11.6,.7505],5.4,"s",3.2,"a9785a","brickw","71504b",dict(front=4,left=2,right=2,gable="a9785a")),
    -200213: ([1916.9,-591.4,10.6,8.8,.6632],2.9,"s",2.9,"b98f70","brickw",GREY,dict(front=3,left=2,right=2,gable="b98f70")),
    1456459601: (_h(1900.,-566.6,9.8,13.8),2.9,"d",2.8,"a5937a","planks","8f8a80",dict(front=2,left=2,right=2,gable="a5937a",planks=1)),
    -200215: (_h(1894.,-548.8,10.4,10.2),3.,"s",3.2,"b98f70","brickw","a3b0b5",dict(front=3,left=2,right=2,gable="b98f70")),
    -200214: (_h(1854.8,-562.8,11.,13.6),3.1,"hip",3.,"c6b393","brickw","aeb8b6",dict(front=3,left=2,right=2)),
    -200216: (_h(1900.4,-520.6,9.6,13.),3.,"d",2.9,"c4b49a","brickw","93a2a8",dict(front=3,left=2,right=2,gable="c4b49a")),
    1466089398: (_h(1914.6,-494.6,9.,13.4),2.9,"d",2.8,"b98f70","brickw",GREY,dict(front=2,left=2,right=2,gable="b98f70")),
    -200217: (_h(1917.6,-478.4,9.6,12.8),2.9,"d",2.9,"c4b49a","brickw",GREY,dict(front=2,left=2,right=2,gable="c4b49a")),
    -200218: ([1924.4,-432.,10.9,10.25,-.384],2.9,"d",2.7,"a9a08c","brickw",GREY,dict(front=2,left=2,right=2,gable="a9a08c")),
}
HILL.built = [
    # Two storeys under a steep hipped roof at the back of no. 136.
    ([1941.2,-633.,9.8,9.8,.7816],6.1,"hip",3.6,CREAM,"siding_wall",GREEN_ROOF,dict(front=2,left=3,right=2,back=2)),
    # Yellow walls under old slate, Chistopolsky lane 3.
    ([1917.8,-668.4,13.2,11.4,.5665-math.pi/2],2.7,"s",3.5,"d6c38c","plaster","8f8d85",dict(front=2,left=2,right=2,gable="cdb878")),
    (_h(1920.9,-643.6,8.6,7.6),2.8,"s",1.4,"b9b6ac","brickw","b9c6cc",dict(front=1,left=0,right=0,back=0,gable="b9b6ac")),
    (_h(1904.8,-589.8,7.,8.),2.7,"s",1.2,"a9a08c","brickw","a4b0b3",dict(front=0,left=0,right=0,back=0,gable="a9a08c",shed=1)),
]
HILL.garages = [(107.5,7.,5.2,5.4,2.5,"b3a68f","brickw","7a5a48","a39a8c","shed",1)]
SILVER = ("sheet",1.9,"a3afb4","5f686c",2.6)
HEDGE_BRICK = ("stone_sheet",1.9,"1c5a3a","8f4a36",2.7)
HILL.lines = [
    # Brick posts and green sheets on both sides of the corner.
    ([(1960.6,-659.9),(1956.4,-662.6),(1951.,-655.9),(1945.4,-648.9),(1939.8,-641.9),(1937.,-638.4)],*HEDGE_BRICK),
    ([(1966.4,-656.2),(1960.6,-659.9)],"brick",2.3,"8f4a36","8f4a36",2.8),
    # Silver sheets round the garden of the lane, rust-brown ones after them.
    ([(1922.5,-680.9),(1932.6,-674.4),(1944.,-667.2),(1938.6,-660.4),(1933.,-653.4),(1928.6,-648.)],*SILVER),
    ([(1909.6,-689.),(1922.5,-680.9)],"sheet",1.9,"7b3b30","4b2a24",2.6),
]
HILL.fences = [(71.,84.,7.,7.,"sheet",1.8,"8c8f8e","4a4f52",2.5),(88.,104.,7.,7.,"sheet",1.8,"6b4a40","33302e",2.5),
               (76.,104.,-6.6,-7.,"sheet",1.8,"7d8a8c","3b4246",2.5),(112.,146.,-9.,-9.,*MESH),
               (150.,186.,-9.,-9.,"picket",1.4,"6b5846","45392f",2.4),(190.,222.,-8.6,-8.6,"sheet",1.8,"8b9698","4a4f52",2.5)]
HILL.gates = [(86.,7.,4.,1.9,"5b423a","33302e","flat"),(74.,-6.6,3.8,1.9,"6f7f84","353b3e","flat"),(188.,-8.8,3.8,1.8,"6b7a80","3b4246","flat")]
HILL.plants_world = [
    # Dense shrubs and a tall crown over the silver fence.
    (1940.,-666.6,9,1.5),(1937.,-664.6,7,1.3),(1934.6,-668.,9,1.6),(1931.6,-664.,6,1.3),(1931.,-670.,9,1.3),(1928.,-671.8,6,1.2),(1927.,-662.6,7,1.2),
    (1935.6,-659.,9,1.3),(1931.4,-655.,7,1.1),(1941.,-668.4,9,1.7),(1943.4,-664.2,9,.85),(1940.2,-660.,7,.8),(1937.2,-656.4,9,.8),(1934.4,-653.2,6,.65),(1939.8,-671.2,9,1.05),(1936.2,-673.6,7,.95),(1932.6,-675.8,9,.8),(1924.6,-675.4,5,.8),(1925.8,-668.,4,.5),(1928.6,-676.6,7,1.2),
    # Thuja-like bush behind the green panels.
    (1953.6,-657.4,2,.24),
]
HILL.drives = [(86.,7.,1.8,"dirt"),(107.5,7.,2.2,"dirt"),(74.,-6.6,1.7,"dirt"),(188.,-8.8,1.7,"dirt")]
HILL.guard = math.inf
HILL.verge_width = 5.
HILL.limit = 130

# The upper end of Lesnaya, orthophoto only, d positive on the south-west side.
WOODS = Lane([(1927.6,-637.6),(1942.9,-615.4),(1948.8,-606.),(1952.9,-596.),(1951.4,-579.),(1952.6,-563.),(2021.,-469.),(2040.,-446.)],1057)
_w = WOODS.along
VIOLET = "4350a0"
WOODS.world = {
    -400011: (_w(1961.4,-623.4,12.6,12.6),3.1,"hip",3.6,"c9b396","brickw",VIOLET,dict(front=3,left=2,right=2)),
    -400012: ([1937.2,-568.8,15.6,11.2,1.1694-math.pi],3.1,"s",3.6,"bfa88a","brickw","3f7fb4",dict(front=4,left=2,right=2,gable="bfa88a")),
    531950019: (_w(1965.,-562.6,12.4,9.4),2.9,"s",2.2,"b2a48e","brickw","93a2a8",dict(front=3,left=1,right=1,gable="b2a48e")),
    531950018: (_w(1977.2,-548.4,11.6,14.8),3.1,"d",3.6,"b98f70","brickw",GREY,dict(front=3,left=3,right=3,gable="b98f70")),
    -400013: (_w(1952.6,-537.4,11.4,14.6),3.1,"d",3.5,"c6b393","brickw","3c449c",dict(front=3,left=3,right=3,gable="c6b393",verge="dcdedd")),
    -400014: (_w(1969.4,-513.6,11.8,15.6),3.1,"d",3.6,"c9b396","brickw","3f82c4",dict(front=3,left=3,right=3,gable="c9b396",verge="dcdedd")),
    -400015: (_w(1982.8,-503.2,11.,14.2),3.,"d",2.4,"b2a48e","brickw","4a78a8",dict(front=2,left=2,right=2,gable="b2a48e")),
    531950017: (_w(1993.6,-524.2,10.8,12.4),3.,"d",3.2,"bfa88a","brickw",GREY,dict(front=3,left=2,right=2,gable="bfa88a")),
    531950015: (_w(2009.9,-504.8,9.6,11.6),3.,"d",3.1,"b98f70","brickw",GREY,dict(front=3,left=2,right=2,gable="b98f70")),
    531950014: (_w(2022.6,-486.4,10.4,12.),3.,"d",3.2,"c6b393","brickw","3a86c4",dict(front=3,left=2,right=2,gable="c6b393")),
    1577975982: (_w(1995.8,-477.8,10.4,12.4),3.,"d",3.2,"bfa88a","brickw",GREY,dict(front=3,left=2,right=2,gable="bfa88a")),
    -400016: (_w(2009.6,-458.6,12.4,15.4),3.1,"d",3.5,"c9b396","brickw","3f82c4",dict(front=3,left=3,right=3,gable="c9b396",verge="dcdedd")),
}
WOODS.built = [
    (_w(1962.4,-596.,12.4,7.4),2.8,"s",1.6,"a9a79f","brickw","a4b0b3",dict(front=1,left=0,right=0,back=0,gable="a9a79f")),
    (_w(1956.8,-610.4,6.,5.6),2.6,"s",1.2,"9aa3a4","siding_wall","9fb4c4",dict(front=0,left=0,right=0,back=0,gable="9aa3a4",shed=1)),
]
WOODS.fences = [(18.4,28.,-6.4,-6.4,"sheet",1.9,"1c5a3a","33302e",2.6),(10.,32.,6.8,7.,"picket",1.4,"75624e","493e33",2.4),(32.,60.,7.,7.,"sheet",1.8,"7d8a8c","3b4246",2.5),
                (65.,73.,-7.,-7.,*MESH),(74.,92.,7.,7.,"sheet",1.8,"4a5f86","2b3138",2.5),(98.,124.,7.,7.,"sheet",1.8,"8b9698","4a4f52",2.5),
                (151.,161.,-5.1,-5.1,"sheet",1.8,"6f7f84","353b3e",2.5),(177.,184.,-5.1,-5.1,"sheet",1.8,"8b9698","4a4f52",2.5)]
WOODS.plants = [(38.,15.,6,1.)]
WOODS.guard = math.inf
WOODS.verge_width = 5.
WOODS.limit = 110

# Chistopolsky lane, orthophoto only, d negative on the north side.
PASS = Lane([(1740.,-495.),(1870.,-537.)],1102)
_p = PASS.along
PASS.world = {
    -200220: (_p(1760.4,-527.,16.6,15.4),5.5,"hip",3.6,"b08565","brickw","6a5b56",dict(front=4,left=3,right=3)),
    -200221: (_p(1769.3,-550.6,12.8,10.6),3.,"s",3.,"c4b49a","brickw",GREY,dict(front=3,left=2,right=2,gable="c4b49a")),
    -200222: (_p(1831.3,-536.4,16.8,10.2),3.1,"s",3.2,"c6b393","brickw","a7b4ba",dict(front=4,left=2,right=2,gable="c6b393")),
    -200223: (_p(1773.4,-495.6,15.6,8.6),3.,"s",2.8,"b98a68","brickw","a2444b",dict(front=4,left=2,right=2,gable="b98a68")),
    -200224: ([1823.2,-498.2,11.4,10.4,.3316-math.pi],3.1,"d",3.3,"c4b49a","brickw","3f6f70",dict(front=3,left=2,right=2,gable="c4b49a")),
}
PASS.built = [
    ([1766.2,-478.2,13.4,13.,-.9],3.2,"s",4.,"b98a68","brickw","8e3e45",dict(front=4,left=2,right=2,gable="b98a68")),
    (_p(1810.8,-536.8,8.4,7.6),2.8,"s",2.2,"cbd0cf","brickw","c0ccd2",dict(front=2,left=1,right=1,gable="cbd0cf")),
    (_p(1823.6,-509.6,7.,5.),2.5,"s",1.2,"a9a79f","brickw","a4b0b3",dict(front=0,left=0,right=0,back=0,gable="a9a79f",shed=1)),
    ([1799.2,-457.,12.4,11.6,-.66],3.1,"hip",4.2,"c9b99d","brickw","b0bbc2",dict(front=3,left=2,right=2,back=2)),
    ([1745.6,-456.2,11.,12.6,-.9],3.1,"s",3.4,"b98f70","brickw",GREY,dict(front=3,left=2,right=2,gable="b98f70")),
]
PASS.lines = [([(1727.,-497.2),(1744.,-502.),(1758.,-505.8)],"sheet",1.8,"8b9698","4a4f52",2.5),([(1762.2,-507.),(1778.,-511.9),(1791.4,-516.)],"sheet",1.8,"8b9698","4a4f52",2.5),
              ([(1797.6,-481.),(1806.,-491.),(1814.4,-501.)],"sheet",1.8,"3f6f70","353b3e",2.5)]
PASS.gates = [(24.4,-5.1,3.8,1.8,"5b423a","33302e","flat")]
PASS.drives_world = [((1758.4,-501.6),(1759.6,-506.),1.7,"dirt")]
PASS.plants = [(12.,-14.,6,1.),(48.,-12.,6,1.1)]
PASS.guard = math.inf
PASS.verge_width = 4.5
PASS.limit = 70

# Vishnyovaya, Novostroyka, Shirokaya and lower Lesnaya, laid out in a file of their own.
import orchard_lanes
STREETS = (BAZAR,INCUB,HILL,WOODS,PASS,*orchard_lanes.STREETS)
NODES.update(orchard_lanes.NODES)

# Playground of the church: large greenhouse, two tents, tube slide.
YARD = dict(house=[2173.1,457.8,10.,10.7,round(math.atan2(.4765,.8792)+math.pi,4)],eaves=3.4,top=6.,base=.9,
            tents=[[2157.8,458.,3.6,4.4,"2f6f9c"],[2158.4,450.6,3.8,5.,"5c8f93"]],slide=[2161.,445.2,5.2],fence=[[list(p) for p in line] for line in PLAY])
BAZAR.solids = [YARD["house"]]
# Timber poles with wires along the north verge, bz2 and bz6; the pale concrete one at the corner.
for _s in STREETS:
    # The planting of one street sees the houses of the others.
    _axis = np.array([_s.at(v,0) for v in np.arange(0,_s.cum[-1],2.)])
    _s.solids = [*_s.solids,*[r for o in STREETS if o is not _s for r in [v[0] for v in o.outlines().values()]+[v[0] for v in o.built]
                              if np.hypot(*(_axis-r[:2]).T).min()<(62. if _s in orchard_lanes.STREETS else 40.)]]
POLES = [[*BAZAR.at(s,d),h] for s,d,h in ((22.,-5.2,8.2),(58.,5.4,8.2),(94.,5.4,8.2),(130.6,6.4,8.4),(160.,5.2,8.2),(192.,5.2,8.2))]
CONCRETE = [[*BAZAR.at(135.4,-5.6),8.6]]
SHOP = 1261366907
# Slender mast behind the east wall of the shop with a caged ladder at its side and
# aerials on top: atmos_s1040_1, in2. Its height follows the shadow, about 24 m.
MAST = [2273.6,1379.9,24.]
# Posts at the mouth of Chistopolskaya, the near one with a dark strut: av_s1101.
POSTS = [[1955.9,-664.2,7.4,-1.4,.5,1],[1943.4,-669.1,7.2,0,0],[1921.6,-636.4,7.4,0,0],[1899.4,-612.,7.4,0,0]]
# Cars before the shop, noses to the wall: in1, in2. x, z, heading, body, finish.
def _cars():
    u,n = np.array((math.cos(.3086),math.sin(.3086))),np.array((math.sin(.3086),-math.cos(.3086)))
    out = []
    for k,d,turn,body,tone in ((19.4,14.6,.5,4,0),(15.4,13.8,.32,0,5),(12.2,13.5,.3,1,1),(9.,13.5,.27,0,0),(5.9,13.4,.3,3,20),(-9.4,14.8,2.9,1,14)):
        x,z = np.array((2253.42,1376.88))+u*k+n*d
        h = -n*math.cos(turn)+u*math.sin(turn)
        out.append([round(float(x),2),round(float(z),2),round(float(h[0]),3),round(float(h[1]),3),body,tone])
    return out
CARS = _cars()+orchard_lanes.podlesny.cars()
RAILS = [[[2276.4,1366.6],[2278.6,1373.6],[2276.6,1384.8],[2273.4,1394.2]]]


def settle(buildings, footprints):
    for street in STREETS:
        street.settle(buildings,footprints)
    for b in buildings:
        if b["id"]==SHOP:
            b["kam"] = dict(shop=1)
            b.setdefault("survey",{})["boundary"] = "none"


def outer_ground(layers, mask):
    orchard_lanes.podlesny.ground(layers,mask)
    for street in STREETS:
        street.outer_ground(layers,mask)
    # Bare forecourt of the shop.
    m = mask(lines=[([(2241.,1354.6),(2276.,1365.4)],13.)])
    m[layers[0]>128] = 0
    np.maximum(layers[2],(m*.85).astype(m.dtype),out=layers[2])
    # The oval lawn of Vishnyovaya keeps a round edge.
    m = mask(lines=[([orchard_lanes._ring(a,0.,math.pi),orchard_lanes._ring(a,0.,0.)],w) for a,w in ((5.4,9.2),(8.,7.),(9.6,3.6))])
    for layer in layers:layer[m>128] = 0
    # Red soil of the playground.
    m = mask(lines=[([(2160.,449.),(2168.,452.4)],9.)])
    np.maximum(layers[2],(m*.7).astype(m.dtype),out=layers[2])


# Trees of the general planting that hide what the pictures show open:
# x0, x1, z0, z1 and their new places x, z, size.
MOVES = [
    (2234.,2282.,1346.,1392.,[(2250.,1399.,.62),(2262.,1403.,.7),(2216.,1390.,.6),(2226.,1405.,.7),(2206.,1382.,.6)]),
    (2380.,2424.,910.,936.,[(2394.,950.,.6),(2389.,957.,.75),(2404.,957.,.6),(2385.,947.,.6),(2380.,962.,.6)]),
    (1916.,1922.,-682.,-675.,[(1927.5,-660.,.45)]),
]
# The same for the roadside row.
ROADSIDE = {(1946.2,-654.7):(1927.6,-671.4),(1733.,-835.):(1693.5,-933.),(1870.6,-749.6):(1884.6,-738.4),(2452.3,-261.9):(2459.,-270.)}
# Single trees away from lawns the panoramas show open: old place, new place and size.
SINGLE = {(2272.86,1372.13):(2262.4,1398.,.8),(2188.7,458.35):(1700.5,-931.5,.62),(1872.3,-742.1):(1684.,-934.,.6)}
# Lawns the panoramas show without trees: both sides of the mouth of Vishnyovaya
# (vi2, no1) and the drive of the log house (no4). Their trees join the spruces.
GLADES = [(1748.,-815.,9.5),(1736.,-823.,10.),(1725.,-831.,8.),(1713.,-834.,8.),(1702.5,-891.5,8.5),(1693.,-896.,5.)]
# Street lamps the panoramas do not show: both corners of Bazarny lane, the
# mouth of Chistopolskaya, the north end of Inkubatornaya.
DARK = [(2160.18,-317.42),(2491.59,9.13),(1449.19,-1332.7),(2251.73,-394.42),(2432.69,-273.82),(2452.68,-261.4),(2036.44,-635.7),(2029.79,-631.63),
        (2217.,473.85),(2236.69,458.15),(1943.57,-663.72),(2406.91,912.6)]


def outer_trees(tr, *args):
    sample = args[-1]
    tr = tr.copy()
    for x0,x1,z0,z1,spots in MOVES:
        here = np.flatnonzero((tr[:,0]>x0)&(tr[:,0]<x1)&(tr[:,2]>z0)&(tr[:,2]<z1)&(np.isin(tr[:,3],(0,1,2,3,4,8))))
        if len(here)>len(spots):
            raise ValueError(("places missing",x0,z0,len(here)))
        for i,(x,z,size) in zip(here,spots):
            tr[i,[0,2]],tr[i,4] = (x,z),size
            tr[i,1] = float(sample(np.array([x]),np.array([z]))[0])-.12
    for street in STREETS:
        tr = street.outer_trees(tr,*args,min(street.limit,229900-len(tr)))
    for (x0,z0),(x,z,size) in SINGLE.items():
        away = np.hypot(tr[:,0]-x0,tr[:,2]-z0)
        i = int(away.argmin())
        if away[i]>.6:
            print("Lanes: no tree at",x0,z0,flush=True)
            continue
        tr[i,[0,2]],tr[i,4] = (x,z),size
        tr[i,1] = float(sample(np.array([x]),np.array([z]))[0])-.12
    wood = [q for q in orchard_lanes.FOREST if np.hypot(tr[:,0]-q[0],tr[:,2]-q[1]).min()>2.4]
    lawn = np.zeros(len(tr),bool)
    for x,z,r in GLADES:lawn |= np.hypot(tr[:,0]-x,tr[:,2]-z)<r
    for i in np.flatnonzero(lawn&(tr[:,4]>.15)):
        x,z,*_ = wood.pop()
        tr[i,[0,2]],tr[i,4] = (x,z),min(tr[i,4],.9)
        tr[i,1] = float(sample(np.array([x]),np.array([z]))[0])-.12
    rows = np.array([(x,float(sample(np.array([x]),np.array([z]))[0])-.12,z,k,size,(x*7.3+z*3.1)%6.283) for x,z,k,size in wood])
    return np.vstack((tr,rows)).astype("<f4")


def _out_of_houses(tr, height):
    """Trees of the grove and of the gardens step out of the houses and sheds and
    off the roads of the lanes to the nearest free spot. The order of the list stays."""
    from shapely import STRtree,points
    from shapely.geometry import LineString,Point
    rects = [r[0] for s in STREETS for r in [*s.outlines().values(),*s.built]]
    shapes = [orchard_lanes._shape(r) for r in rects]
    houses = STRtree(shapes)
    ways = STRtree([LineString(w) for w in orchard_lanes.ROADS+orchard_lanes.LANES])
    roads = STRtree([LineString(w) for w in orchard_lanes.ROADS])
    lost = 0
    # Shirokaya and the older lanes, then Zarechnaya and Podlesny.
    area = np.zeros(len(tr),bool)
    for x0,x1,z0,z1 in ((1050.,2820.,-1500.,1700.),(2820.,3050.,-420.,-160.),(4080.,4760.,1780.,2530.)):
        area |= (tr[:,0]>x0)&(tr[:,0]<x1)&(tr[:,2]>z0)&(tr[:,2]<z1)
    here = np.flatnonzero(area&(tr[:,3]!=2))
    spots = points(tr[here][:,[0,2]].astype(float))
    hit = np.union1d(houses.query(spots,"dwithin",.35)[0],roads.query(spots,"dwithin",3.3)[0])
    for i in here[hit]:
        close = np.hypot(tr[:,0]-tr[i,0],tr[:,2]-tr[i,2])<24.
        close[i] = False
        beside = tr[close][:,[0,2]]
        found = None
        for reach in np.arange(1.,18.,.8):
            for turn in np.arange(0.,6.28,.3927):
                x,z = tr[i,0]+reach*math.cos(turn),tr[i,2]+reach*math.sin(turn)
                q = Point(x,z)
                if len(houses.query(q.buffer(1.3),"intersects")) or len(ways.query(q.buffer(4.8),"intersects")):continue
                if len(beside) and np.hypot(*(beside-(x,z)).T).min()<1.3:continue
                found = x,z
                break
            if found:break
        if found:tr[i,:3] = found[0],height(*found)-.1,found[1]
        lost += 1
        if not found:print("Still in a house:",tr[i,[0,2]],flush=True)
    print("Out of the houses and off the roads of the lanes:",lost,flush=True)
    return tr


def after(tr, height):
    """The thicket of Inkubatornaya comes after the lanes of the lower town,
    which put every tree of that slope on their own places."""
    tr = tr.copy()
    spare = list(orchard_lanes.EDGE)
    away = np.zeros(len(tr),bool)
    for x,z,r in orchard_lanes.LATE:away |= np.hypot(tr[:,0]-x,tr[:,2]-z)<r
    away |= orchard_lanes.podlesny.bare(tr[:,0],tr[:,2])&(tr[:,4]>.15)&np.isin(tr[:,3],(0,1,2,3,4,8,10))|orchard_lanes.podlesny.meadow(tr[:,0],tr[:,2])&(tr[:,4]>.15)
    for i in np.flatnonzero(away):
        if not spare:break
        x,z,k,size = spare.pop()
        tr[i,:5] = x,height(x,z)-.1,z,k,size
    # Shrubs of the front gardens keep clear of the drives of the new lanes.
    for street in orchard_lanes.FAR:
        for s,d,half,_ in street.drives:
            a,b = np.array(street.at(s,math.copysign(3.,d))),np.array(street.at(s,d))
            u = (b-a)/np.hypot(*(b-a));v = np.array((-u[1],u[0]))
            p = tr[:,[0,2]]-a
            along,off = p@u,p@v
            for i in np.flatnonzero((along>0.)&(along<np.hypot(*(b-a)))&(abs(off)<half+.8)&(tr[:,3]!=2)):
                x,z = a+u*along[i]+v*math.copysign(half+1.1,off[i])
                tr[i,:3] = x,height(x,z)-.1,z
    tr = _out_of_houses(tr,height)
    print("Moved off open corners:",int(away.sum()),"of",len(orchard_lanes.EDGE),flush=True)
    rows = [(x,height(x,z)-.1,z,k,size,(x*7.3+z*3.1)%6.283) for x,z,k,size in THICKET+spare if np.hypot(tr[:,0]-x,tr[:,2]-z).min()>1.6]
    print("Inkubatornaya thicket:",len(rows),flush=True)
    return np.vstack((tr,np.array(rows))).astype("<f4")


def lamps(rows):
    """The pictures of Bazarny lane show line posts only."""
    axis = np.array([BAZAR.at(s,0) for s in np.arange(6.,BAZAR.cum[-1],1.)])
    return [q for q in rows if np.hypot(*(axis-(q[0],q[1])).T).min()>9. and min(math.dist(q[:2],p) for p in DARK)>1. and not orchard_lanes.podlesny.dark(q[0],q[1])]


def verge(rows, height):
    """One lime of the roadside stood before the green house."""
    out,moved = [],0
    for p in rows:
        new = next((v for k,v in ROADSIDE.items() if math.dist(k,(p[0],p[2]))<1.),None)
        if new is None and any(math.dist(g[:2],(p[0],p[2]))<g[2] for g in GLADES+orchard_lanes.LATE) or new is None and orchard_lanes.podlesny.bare(np.array([p[0]]),np.array([p[2]]))[0]:
            new = (1665.5+7.*(moved%4),-989.5-6.*(moved//4))
            moved += 1
        out.append(p if new is None else (new[0],height(complex(*new))-.122,new[1],p[3],.55,p[5]))
    return out


def furniture():
    return dict(rows=[_set(s) for s in STREETS],yard=YARD,poles=POLES,concrete=CONCRETE,mast=MAST,rails=RAILS,
                posts=[POSTS]+orchard_lanes.POSTS,cars=CARS,rubble=RUBBLE,frame=FRAME,bars=orchard_lanes.BARS,
                singles=orchard_lanes.SINGLES,arcs=orchard_lanes.ARCS,crossed=orchard_lanes.CROSSED,booth=orchard_lanes.BOOTH,box=orchard_lanes.podlesny.BOX,weeds=orchard_lanes.WEEDS,herbs=orchard_lanes.HERBS,surfaces=orchard_lanes.SURFACES)


def _joint(out):
    """No fence of this module through or along one of the neighbouring plots."""
    from shapely import STRtree,Polygon
    from shapely.geometry import LineString,Point
    import lower_lanes, upper_lanes
    lines = [LineString(list(zip(f[4][::2],f[4][1::2]))) for m in (lower_lanes,upper_lanes) for f in m.FENCES]
    homes = [Polygon(upper_lanes.corners(v[0]["rect"])) for m in (lower_lanes,upper_lanes) for v in m.SITES.values()]
    tree = STRtree(lines)
    keep,gone = [],[]
    for item in out["fences"]:
        line = LineString(item["p"])
        wide = line.buffer(1.5)
        hit = [lines[i] for i in tree.query(wide)]
        if any(line.crosses(q) or wide.intersection(q).length>1.5 for q in hit):gone.append(line)
        elif any(line.intersection(q).length>1.5 for q in homes):gone.append(line)
        else:keep.append(item)
    out["fences"] = keep
    out["gates"] = [g for g in out["gates"] if not any(q.distance(Point(g["x"],g["z"]))<3. for q in gone)]
    return len(gone)


def _set(street):
    out = street.furniture()
    _joint(out)
    for item in out["extra"]:
        item["kam"] = item.pop("row")
    out["tufts"] = street.tufts()
    return out
