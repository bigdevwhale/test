"""Kamyshlinskaya from Stadionny pereulok past Yasnaya to its lower end.

Seen from the ground in the street panoramas of May and of a grey summer day
(keys pan:av_s1042x0, r2, r7, n8, av_s1092r26, n8, n10, av_s1109n21): the plot
of no. 2, the odd side up to no. 7, Stadionny 8A and 10B, nos. 33 and 35.
All other houses are known from above only. Their outlines, roofs, garages,
drives and fence lines follow the orthophoto, while wall materials, windows,
gates and fence colours are estimates.
s - metres from Stadionny pereulok, d - offset, positive towards even numbers.
The street crosses the border of the detailed centre at x = -1100, hence the
functions for both terrain grids.
"""
import copy
import math
import numpy as np
from scipy.spatial import cKDTree
import kamyshlinskaya_far as far
from private_street import Street

EDGE = -1100.
FIRST = 845.  # Roadside trees are cleared up to here.


class Row(Street):
    part = None  # "core", "outer" or both

    def _side(self, x):
        return self.part is None or (x>EDGE)==(self.part=="core")

    def planted(self):
        return [p for p in super().planted() if self._side(p[0])]

    def _path(self, spare):
        rows = [self.at(s,0) for s in np.arange(spare,FIRST,1.)]
        for line in self.clear_lines:
            for a,b in zip(line,line[1:]):
                n = max(1,math.ceil(math.dist(a,b)))
                rows.extend((a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n) for i in range(n+1))
        return cKDTree(np.array(rows))


ROAD = Row([(-1070.47,27.03),(-1310.18,390.82),(-1430.18,572.21),(-1464.32,623.57),(-1543.53,736.46),(-1555.21,787.6)],1042)
ROAD.guard = math.inf  # the side lanes here are not listed one by one

# id: s, d, width along the street, depth, eaves, roof, rise, wall, fabric, roof colour, details
ROAD.homes = {
    # Even side. No. 2: two pale storeys under a hipped roof of grey-brown tiles.
    31134351: (17.4,34.6,16.4,14.4,5.7,"hip",3.3,"cdc4b2","plaster","857b76",dict(front=4,left=3,right=3,twin=1)),
    31134350: (57.,32.4,7.6,9.,2.9,"s",2.6,"c9bfae","siding_wall","b9ad9e",dict(front=2,gable="a99c8b")),
    31134349: (69.4,36.4,12.4,16.,3.7,"d",4.4,"b4583f","brickw","3b5f5c",dict(front=3,left=3,right=3,gable="b4583f",verge="dcdcd4")),
    427650450: (84.6,32.2,9.6,12.4,3.1,"d",3.5,"c4a78c","brickw","c9b23e",dict(front=2,gable="c4a78c")),
    31134348: (107.,32.6,5.4,10.8,2.7,"d",2.3,"9a8672","planks","8a857c",dict(front=1,gable="9a8672",planks=1)),
    31134347: (139.,33.4,21.,13.,3.4,"s",3.8,"b0604a","brickw","6a5450",dict(front=5,gable="b0604a")),
    427650440: (159.2,33.6,10.4,13.4,3.3,"d",3.4,"c7a58d","brickw","a7b3b5",dict(front=2,gable="c7a58d")),
    31134346: (173.6,33.8,6.6,12.6,2.8,"d",2.5,"bfae93","planks","9facb2",dict(front=2,gable="bfae93",planks=1)),
    31134344: (195.8,31.,8.8,8.8,2.9,"d",2.9,"b8b2a1","siding_wall","97a3a4",dict(front=2,gable="b8b2a1")),
    427650442: (217.4,30.2,11.,10.8,3.,"d",3.1,"b8a08a","brickw","9b9a96",dict(front=3,gable="a8968a")),
    31134341: (243.8,30.4,8.4,11.,2.9,"d",2.9,"7f8f94","planks","84898b",dict(front=2,gable="7f8f94",planks=1)),
    31134339: (259.,29.8,10.4,9.2,2.9,"s",2.7,"b99e7e","planks","857e74",dict(front=3,gable="b99e7e",planks=1)),
    31134337: (285.4,34.2,9.6,17.6,3.3,"d",3.3,"cfc6b6","plaster","bcc5c9",dict(front=2,left=4,right=4,gable="cfc6b6")),
    31134336: (306.4,28.8,7.4,13.2,3.,"d",3.3,"c7a58d","brickw","2f4590",dict(front=2,gable="d6d4cb")),
    31134334: (332.4,25.2,6.4,10.8,2.7,"d",2.3,"a3917b","planks","7d8d86",dict(front=2,gable="a3917b",planks=1)),
    31134333: (353.8,28.6,9.4,16.8,3.4,"d",3.9,"c08a6c","brickw","a5443f",dict(front=2,left=4,right=4,gable="c08a6c")),
    31134332: (368.6,31.4,11.6,12.,3.1,"d",3.4,"c4bcab","brickw","a5b4b8",dict(front=3,gable="b7b0a2")),
    31134352: (387.2,38.6,14.2,12.8,3.4,"s",4.4,"b7ac9a","brickw","869a99",dict(front=4,gable="b7ac9a")),
    427650444: (402.6,39.6,9.4,11.2,3.1,"s",3.4,"c1a68e","brickw","9cb0b5",dict(front=3,gable="c1a68e")),
    31134354: (421.,30.4,7.,12.8,2.8,"d",2.7,"94745a","planks","5f4e4f",dict(front=2,gable="94745a",planks=1)),
    # Odd side. No. 3 turns a plank gable to the corner, no. 5 has a low green
    # hip, no. 7 a steep maroon roof with a pale gable.
    31134372: (30.,-21.4,10.4,9.8,2.8,"s",3.3,"8e7663","planks","5f5650",dict(front=3,left=2,gable="6d594b",planks=1,verge="5b5049")),
    31134371: (52.8,-19.8,10.2,15.,3.2,"hip",3.,"b98f76","brickw","355a52",dict(front=2,right=3,left=3)),
    427650451: (72.2,-22.6,9.8,16.2,3.3,"d",4.2,"c9b7a0","brickw","843745",dict(front=2,right=3,left=3,gable="d5d1c6",verge="e0ddd4")),
    31134370: (90.6,-24.6,10.8,11.8,3.1,"d",3.7,"c4b49c","brickw","55464a",dict(front=2,gable="c4b49c")),
    31134368: (109.6,-22.4,8.8,14.8,3.1,"d",3.2,"b5775c","brickw","6d5353",dict(front=2,gable="b5775c")),
    31134367: (130.6,-21.8,7.6,10.8,2.8,"s",2.6,"b3a48b","planks","868c82",dict(front=2,gable="b3a48b",planks=1)),
    427650441: (153.4,-23.8,12.2,15.,3.3,"d",3.6,"cbbda6","brickw","a0b0b4",dict(front=3,gable="cbbda6")),
    31134366: (175.,-21.,10.4,13.8,3.1,"d",3.4,"c0a78f","brickw","a5b1b5",dict(front=2,gable="b9b6ac")),
    31134365: (196.2,-21.8,9.4,9.8,2.9,"d",2.8,"a98d72","planks","a19b95",dict(front=2,gable="a98d72",planks=1)),
    31134364: (220.6,-22.4,12.2,10.8,3.1,"d",3.2,"cdbfa8","brickw","aeb8ba",dict(front=3,gable="cdbfa8")),
    31134363: (237.,-22.6,10.2,11.,3.,"d",3.3,"c6c1b3","siding_wall","c0c9cc",dict(front=2,gable="c6c1b3")),
    31134362: (261.,-22.8,13.4,12.8,3.5,"hip",3.8,"c39a7e","brickw","347da2",dict(front=3,cross=(-2.6,5.6,2.6),gable="c39a7e")),
    31134360: (276.,-22.4,5.8,9.4,2.6,"d",2.3,"9c866c","planks","8c8073",dict(front=1,gable="9c866c",planks=1)),
    31134359: (299.8,-24.6,6.2,14.4,2.8,"d",2.4,"b8b2a1","siding_wall","cfc7ba",dict(front=2,left=3,right=3,gable="b8b2a1")),
    427650443: (326.6,-20.3,17.4,12.6,3.2,"s",3.3,"bfb39d","brickw","c0cbce",dict(front=5,share=.62,halves=("c2a48c","brickw","9fb5b6"),gable="bfb39d")),
    31134358: (345.,-21.8,13.4,12.4,3.4,"d",4.3,"b9aa93","brickw","675254",dict(front=3,gable="b9aa93")),
    31134356: (365.4,-24.6,15.,11.,3.1,"s",3.4,"cbbfaa","brickw","adbabd",dict(front=4,gable="cbbfaa")),
    # No. 33: beige brick, big brown hip, wide white windows, dark red stack.
    31134355: (396.6,-24.8,13.4,14.2,3.4,"d",4.8,"d3bf97","brickw","5c4138",dict(front=3,left=3,right=3,gable="5b4030",verge="4a342a",wide=1,stack="6d2a30")),
    # No. 35: pale brick with blue corners, green gambrel roof, white gables.
    31134374: (448.6,-26.,10.8,11.4,2.7,"mansard",4.6,"cfc9ba","brickw","1f8a58",dict(front=4,left=2,right=2,gable="dfe2df",verge="e4e6e2",corner="2f63a8",stack="b9b2a6")),
}
# Corner of Stadionny pereulok: x, z, width, depth, angle in world metres.
ROAD.world = {
    # 10B: white stucco, clipped gables and brown brackets under wide eaves.
    427702522: ([-1062.75,-3.94,6.2,14.,.631],5.1,"clip",5.,"e6e4dd","plaster","6e3c2e",dict(front=0,gable="e6e4dd",stack="c4b08c",verge="6e3c2e",arch=1)),
    # 8A: orange brick, steep white-edged gable above a white skirt roof.
    427702545: ([-1048.71,4.9,9.2,12.3,.651],3.4,"d",4.5,"b8613f","brickw","8f979a",dict(front=2,gable="b8613f",verge="e8e8e4",stack="e8e6df",skirt=1)),
}
ROAD.homes.update(far.HOMES2)
CORE = {31134372,31134371,427650451,427702522,427702545}
DESIGNED = set(ROAD.homes)|set(ROAD.world)
ROAD.extra = [
    # Dark green roof between 26 and 28, missing on the map.
    (342.,28.6,8.2,13.,3.1,"d",3.6,"b9775c","brickw","2f5259",dict(front=2,gable="b9775c")),
    (327.4,38.4,9.2,10.4,3.1,"s",3.,"cfc6b8","plaster","c6bbae",dict(front=3,gable="cfc6b8")),
    *far.EXTRA2,
]

MAROON,WINE = "5f2b33","3f2226"
GREEN,MOSS = "2e6b46","26382c"
GREY = "8e959a"
STONE,CAP = "c9ad7c","92908a"

# s from, s to, kind, height, colour, post, spacing
EVEN = [
    (5.2,28.4,"stone",2.15,STONE,CAP,3.1),(28.4,42.,"sheet",1.9,"5b423a","33302e",2.5),
    (42.,62.6,"sheet",1.7,"754f40","3a322e",2.5),(62.6,63.9,"brick",1.6,"b4583f","a24d37",3.),(68.5,79.,"brick",1.6,"b4583f","a24d37",3.),
    (79.,99.,"sheet",1.8,"80514b","3b2c2a",2.5),(99.,124.,"picket",1.35,"75603f","4b3f2f",2.4),
    (152.8,169.4,"sheet",1.8,"59655a","30363a",2.5),(169.4,181.5,"sheet",1.7,"5e6a70","30363a",2.5),
    (187.7,210.,"picket",1.4,"6f5b49","463a30",2.4),(210.,228.,"sheet",1.7,"3f6558","2c3a34",2.5),
    (228.,250.,"mesh",1.5,"8d9492","4f5452",2.7),(250.,268.8,"sheet",1.6,"596b78","30363a",2.5),
    (274.4,294.,"sheet",1.9,"80514b","3b2c2a",2.5),(300.,322.,"sheet",1.75,"3d5b86","2b3138",2.5),
    (322.,337.4,"sheet",1.8,"7d7a72","3a3836",2.5),(337.4,349.,"sheet",1.8,"754039","3b2927",2.5),
    (363.3,374.9,"sheet",1.8,"596559","30363a",2.5),(380.6,392.6,"sheet",1.7,"80514b","3b2c2a",2.5),
    (408.4,435.4,"picket",1.4,"6b5846","45392f",2.4),
]
ODD = [
    # In the panorama: dark red sheets, a mesh panel, a bush in a gap, then green.
    (.8,10.,"sheet",1.65,MAROON,WINE,2.5),(10.,12.4,"mesh",1.7,"9b8a7c","6a5144",1.2),(12.4,21.,"sheet",1.6,MAROON,WINE,2.5),
    (21.,45.,"sheet",1.45,GREEN,MOSS,2.5),(45.,61.4,"sheet",1.7,"35574b",MOSS,2.5),(66.,80.,"sheet",1.8,"6f353c","3b2326",2.5),
    (80.,99.4,"sheet",1.8,"596559","30363a",2.5),(104.4,121.,"sheet",1.7,"754f40","3a322e",2.5),
    (126.4,144.,"picket",1.4,"6f5b49","463a30",2.4),(144.,163.2,"sheet",1.8,"754039","3b2927",2.5),
    (168.8,186.,"sheet",1.8,"5d6b72","30363a",2.5),(191.2,212.,"picket",1.45,"66543f","453a2d",2.4),
    (212.,229.,"sheet",1.8,"754039","3b2927",2.5),(229.,247.6,"sheet",1.75,"4d6658","2f3b34",2.5),
    (252.8,268.6,"sheet",1.9,"3a5f86","2b3138",2.5),(268.6,290.,"picket",1.35,"75624e","493e33",2.4),
    (290.,306.,"sheet",1.6,"8c8577","45423c",2.5),(314.4,336.6,"sheet",1.8,"80514b","3b2c2a",2.5),
    (336.6,354.,"sheet",1.85,"6a4a45","382b29",2.5),(354.,374.,"sheet",1.7,"6f7f84","353b3e",2.5),
    (387.4,428.,"sheet",2.,"6b2735","42222a",2.6),
    # The green sheets of no. 35 beyond Yasnaya.
    (439.,460.5,"sheet",1.85,"2f6f43",MOSS,2.6),
]
# s, width, height, style. The leaf takes the colour of the fence.
EVEN_GATES = [(10.4,5.2,2.1,"door"),(19.4,1.3,2.1,"door"),(36.8,4.,1.9,"flat"),(56.4,1.2,1.6,"flat"),(76.,3.4,1.9,"arch"),(88.,1.3,1.7,"flat"),
              (92.8,3.6,1.9,"flat"),(162.6,4.4,2.,"arch"),(177.6,3.4,1.8,"flat"),(200.,1.2,1.4,"flat"),(224.,3.2,1.8,"flat"),
              (254.,3.6,1.8,"flat"),(290.6,3.4,1.9,"arch"),(311.,1.2,1.7,"flat"),(326.4,4.2,1.9,"flat"),(343.,3.,1.9,"flat"),
              (366.,3.,1.9,"flat"),(390.,3.,1.8,"flat"),(411.6,3.,1.6,"flat")]
ODD_GATES = [(41.4,3.4,1.5,"flat"),(59.9,1.2,1.6,"flat"),(83.6,1.2,1.8,"flat"),(116.8,3.4,1.8,"arch"),(140.6,3.2,1.7,"flat"),(160.4,3.6,1.9,"arch"),
             (183.4,3.2,1.9,"flat"),(203.4,3.4,1.7,"flat"),(226.4,3.,1.8,"flat"),(244.4,3.4,1.9,"arch"),(257.2,1.3,1.9,"flat"),
             (302.6,3.,1.7,"flat"),(323.4,1.3,1.8,"flat"),(351.,3.4,1.9,"arch"),(358.4,3.6,1.8,"flat"),(394.6,5.,2.1,"arch"),(443.8,3.4,1.9,"flat")]


def lines_of(plots, gates, line):
    for s0,s1,kind,h,c,post,gap in plots:
        cut = sorted((g[0]-g[1]*.5,g[0]+g[1]*.5) for g in gates if s0<g[0]<s1)
        a = s0
        for lo,hi in cut+[(s1,s1)]:
            if lo-a>.5:
                ROAD.fences.append((a,lo,line(a),line(lo),kind,h,c,post,gap))
            a = hi
        for g in gates:
            if s0<g[0]<s1:
                leaf = "37292a" if g[3]=="door" else c
                ROAD.gates.append((g[0],line(g[0]),g[1],g[2],leaf,post if kind not in ("mesh","picket","brick") else "3a332e","flat" if g[3]=="door" else g[3]))


def even(s):
    return float(np.interp(s,[5,42,137,153,205,250,285,436],[19.3,19.9,21.,21.4,21.6,20.4,19.6,19.4]))


def odd(s):
    # The red fence before no. 33 stands well back from the road.
    return -16.8 if 387. < s < 430. else float(np.interp(s,[0,131,285,320,430,460],[-11.8,-11.8,-12.2,-13.3,-13.1,-13.1]))


lines_of(EVEN,EVEN_GATES,even)
lines_of(ODD,ODD_GATES,odd)
lines_of(far.EVEN2,far.EVEN_GATES2,lambda s:float(np.interp(s,*zip(*far.EVEN_D))))
lines_of(far.ODD2,far.ODD_GATES2,lambda s:float(np.interp(s,*zip(*far.ODD_D))))
ROAD.sides = [
    (5.2,19.3,46.,"stone",2.15,STONE,CAP,3.1),(.8,-11.8,-31.,"sheet",1.65,MAROON,WINE,2.5),
    (428.,-16.8,-42.,"sheet",2.,"6b2735","42222a",2.6),(439.,-13.1,-40.,"sheet",1.85,"2f6f43",MOSS,2.6),
    (435.4,19.4,42.,"picket",1.4,"6b5846","45392f",2.4),
    (42.,20.,44.,"mesh",1.5,"8d9492","4f5452",2.7),(99.,20.8,44.,"mesh",1.4,"8d9492","4f5452",2.7),
    (21.,-12.2,-40.,"mesh",1.4,"8d9492","4f5452",2.7),(80.,-12.2,-40.,"mesh",1.4,"8d9492","4f5452",2.7),
    (212.,-12.4,-42.,"mesh",1.4,"8d9492","4f5452",2.7),(228.,21.4,44.,"mesh",1.4,"8d9492","4f5452",2.7),
    (290.,-12.8,-40.,"mesh",1.4,"8d9492","4f5452",2.7),
    *far.SIDES2,
]
BUFF = "cdb98f"
ROAD.lines = [
    # 10B: dark pickets between stone posts, red wicket and gates.
    ([(-1077.4,1.1),(-1067.6,6.6)],"picket",1.35,"4c352c",BUFF,2.5),
    ([(-1065.7,8.),(-1065.1,8.4)],"ashlar",1.75,BUFF,"b9a47c",2.),
    ([(-1061.4,11.2),(-1060.4,11.9)],"ashlar",1.6,BUFF,"b9a47c",2.),
    # 8A: weathered pickets framed by the same stone.
    ([(-1060.4,11.9),(-1056.4,14.9)],"scoop",1.3,"8d8272","b9a47c",5.),
    ([(-1056.4,14.9),(-1055.7,15.4)],"ashlar",1.3,BUFF,"b9a47c",2.),
    ([(-1052.4,17.9),(-1046.8,22.1)],"ashlar",1.3,BUFF,"b9a47c",2.8),
]
ROAD.garages = [
    # s, d of the front, width, depth, height, wall, fabric, door, top, kind, bays
    (66.2,20.9,4.4,7.,2.7,"b4583f","brickw","4b5a58","3b5f5c","shed",1),
    (184.6,22.2,6.,6.4,2.6,"9d8a78","planks","5e534a","8f8782","shed",1),
    (206.4,21.8,8.,3.6,2.5,"a9aeb0","siding_wall","7a8386","dfe3e4","flat",2),
    (271.6,20.4,5.4,10.,2.6,"a3a59e","brickw","5d6a66","b2bdb4","shed",1),
    (296.8,18.8,5.2,9.6,2.6,"a98a74","brickw","486a6b","7fa5a7","shed",1),
    (361.4,19.6,3.4,11.,2.6,"b9b2a5","plaster","6d5548","d2d5d3","shed",1),
    (377.6,19.4,5.2,11.8,2.7,"a78770","brickw","5b4a44","a9b7bb","shed",1),
    (395.4,19.4,5.2,13.,2.7,"b0a391","brickw","66504a","a5b7bb","shed",1),
    (404.,19.4,7.6,10.8,2.7,"b0a391","brickw","4f3f3d","59494b","pediment",1),
    (63.8,-11.4,3.8,8.4,2.6,"b98f76","brickw","35574b","35606a","shed",1),
    (102.,-10.2,4.4,15.4,2.6,"a77962","brickw","5b433c","65504e","shed",1),
    (123.8,-9.6,4.8,18.6,2.6,"9da3a1","siding_wall","60706f","8fa1a4","shed",1),
    (166.,-11.8,5.2,17.6,2.6,"b7b3a9","brickw","6d7a80","d4d9da","shed",1),
    (188.6,-10.4,5.,7.8,2.6,"9f7a62","brickw","5d453b","6a5551","shed",1),
    (250.2,-11.2,4.8,12.4,2.6,"b9a58e","brickw","4e6472","9fadb1","shed",1),
    (310.2,-11.8,7.8,16.,2.7,"aaa79f","brickw","6b7679","b4bfc2","shed",2),
    (377.,-12.8,5.4,7.,2.6,"a5a69f","brickw","6d7a7a","b2c3c8","shed",1),
    (384.2,-12.2,5.8,13.4,2.7,"b5735c","brickw","7c2a34","a32a38","shed",1),
    # Sheds behind the houses.
    (96.2,34.8,4.4,4.4,2.4,"a08c72","planks","6b5a48","c9b23e","shed",1),
    (144.2,-19.4,3.8,9.4,2.4,"9d7a66","planks","6b4a40","9e3338","shed",1),
    *far.GARAGES2,
]
ROAD.drives = [
    # s, length, half width, surface
    (10.4,19.,4.2,"paved"),(22.,17.6,3.6,"paved"),(33.4,18.,3.2,"paved"),
    (66.2,20.6,1.7,"dirt"),(76.,19.8,1.7,"dirt"),(88.,20.,.7,"dirt"),(92.8,20.2,1.7,"dirt"),(139.6,24.,4.8,"dirt"),(162.6,20.6,3.9,"dirt"),(177.6,21.,1.7,"dirt"),(184.6,22.,1.5,"dirt"),
    (224.,21.,1.5,"dirt"),(254.4,20.,1.9,"dirt"),(271.6,20.,2.1,"dirt"),(297.,18.4,1.3,"dirt"),(311.,19.,.7,"dirt"),(326.6,19.,2.8,"dirt"),
    (343.,19.,1.6,"dirt"),(355.,19.,1.1,"dirt"),(361.8,19.,1.6,"dirt"),(377.6,19.,1.6,"dirt"),(394.,19.,2.5,"dirt"),(411.6,19.,1.5,"dirt"),
    (41.4,-11.4,1.6,"dirt"),(62.6,-11.2,2.9,"dirt"),(83.6,-11.4,.6,"dirt"),(101.6,-10.,2.3,"dirt"),(123.8,-9.6,2.2,"dirt"),(140.6,-11.6,1.4,"dirt"),(167.,-11.6,1.6,"dirt"),
    (188.6,-10.4,2.9,"dirt"),(203.4,-11.6,2.6,"dirt"),(226.4,-12.,1.4,"dirt"),(248.,-11.2,3.1,"dirt"),(257.2,-12.,1.4,"dirt"),
    (310.2,-11.6,2.,"dirt"),(323.4,-12.8,.9,"dirt"),(357.,-12.8,3.2,"dirt"),(377.,-12.6,1.3,"dirt"),(394.4,-12.8,8.4,"dirt"),(443.8,-12.6,1.6,"dirt"),
    *[(*q,"dirt") for q in far.DRIVES2],
]
ROAD.drives_world = [
    ((-1073.,23.),(-1063.6,9.4),2.3,"stone"),((-1062.8,29.2),(-1054.4,16.4),2.2,"stone"),
    ((-1054.6,16.6),(-1052.6,10.),1.9,"stone"),((-1087.,13.4),(-1073.4,-6.4),2.5,"stone"),
]
ROAD.plants = [
    # Island in front of no. 2: a young spruce and shrubs by the pole.
    (15.4,8.4,2,.28),(18.8,7.2,7,.42),(12.8,6.4,9,.36),(20.6,9.6,7,.36),(16.6,5.8,7,.3),
    # No. 1 stands behind tall lilacs, no. 3 behind fruit trees.
    (4.2,-13.8,7,1.25),(8.4,-14.2,9,1.1),(12.2,-14.6,6,.95),(15.8,-14.,7,.8),(19.2,-14.6,7,.76),(23.4,-14.4,6,.7),
    (14.6,-10.2,9,.45),(36.8,-9.4,7,.8),(38.6,-8.6,9,.8),(40.8,-7.2,9,.7),(47.,-8.4,7,.55),(38.2,-15.4,6,.8),
    # Spruces on the right further on, a pair of them breaks the skyline.
    (104.,14.6,2,.62),(107.8,15.2,2,.52),(58.,11.,7,.5),(118.,13.,6,.6),
    (81.,-17.4,6,.75),(117.6,-17.,6,.8),(137.6,-15.,7,.7),(206.6,-15.4,6,.9),(209.6,-13.6,7,.95),(272.,-14.6,7,.9),(284.,-17.,6,.85),(287.6,-21.,6,.9),
    (47.6,24.8,6,.8),(101.6,25.,6,.8),(114.,24.6,7,.7),(118.6,30.,6,.9),(121.,24.,6,.8),(209.6,29.,6,.9),(190.4,24.4,7,.6),(232.,27.,6,.8),(236.6,26.,6,.75),
    (268.,25.,6,.8),(279.,23.4,7,.6),(301.4,23.4,7,.7),(314.6,24.4,6,.8),(415.,24.,6,.8),(428.6,24.6,6,.85),(431.6,31.,6,.8),
    (409.6,-17.6,6,.75),(414.6,-21.,6,.7),(421.,-16.2,7,.7),(426.6,-18.,6,.7),(421.4,-10.8,6,.62),
    # Two dark crowns hide the corner of no. 35.
    (443.6,-16.2,6,1.15),(447.6,-16.,6,1.2),(451.4,-15.8,7,.95),(456.6,-17.6,7,.7),
    *far.PLANTS2,
    # Larger crowns of the orthophoto beyond Yasnaya.
    (581.,51.,6,1.3),(577.4,-42.4,6,1.25),(573.4,-45.6,6,1.15),(526.6,-13.8,1,.36),(520.4,-41.,6,1.1),(612.4,-52.,6,1.2),(604.,-51.6,6,1.1),
    (771.4,48.,6,1.25),(787.,58.,6,1.2),(667.6,49.,6,1.15),(669.,56.,6,1.1),(687.4,-15.8,7,1.2),(691.,-17.6,6,1.25),(695.6,-15.6,7,1.1),
    (489.,24.,6,1.),(451.6,33.4,6,1.05),(445.8,28.,6,1.1),(700.2,27.2,6,1.2),(688.8,22.8,6,1.05),(764.,-39.4,6,1.2),(762.4,-45.,6,1.1),
    (835.6,-34.,6,1.3),(838.4,-40.4,6,1.25),(832.,-47.4,6,1.2),(683.4,-49.4,6,1.25),(504.6,42.8,6,1.),(547.6,34.,6,1.),
]
# The panorama of the lower end was taken here.
VIEW = -1541.73,785.29


def _beside(x, z):
    """Metres to the axis of the street."""
    return min(math.dist((x,z),ROAD.at(s,0.)) for s in np.arange(700.,ROAD.cum[-1],.8))


def _thicket():
    """Undergrowth of the May panorama av_s1042n80. Rows of bearing from, bearing to,
    metres from, metres to, how many, kinds, size from, size to. The mass and its
    height are seen, the place of each single bush is not."""
    rng = np.random.default_rng(1042)
    out = []
    for a,b,near,far_,count,kinds,low,high in [
            (9.,51.,14.,25.,30,(9,9,7),.45,.86),(-51.,-37.,27.,35.,11,(7,9),1.15,1.65),(-37.,-19.,58.,74.,15,(7,9),.95,1.4)]:
        for _ in range(count):
            for _ in range(400):
                t,r = math.radians(rng.uniform(a,b)),rng.uniform(near,far_)
                x,z = VIEW[0]+r*math.sin(t),VIEW[1]-r*math.cos(t)
                if _beside(x,z)>6. and all(math.dist((x,z),q[:2])>1.5 for q in out):
                    break
            else:
                raise ValueError(("no place in the thicket",a,b))
            out.append((round(x,2),round(z,2),int(rng.choice(kinds)),round(rng.uniform(low,high),2)))
    return out


ROAD.plants_world = [
    # White lilac at the seam of 10B and 8A and garden bushes in front.
    (-1058.4,9.6,7,1.5),(-1056.6,11.,7,1.25),(-1054.6,12.4,9,.95),(-1060.4,8.4,7,1.2),(-1051.2,14.4,7,.75),(-1049.6,15.4,7,.6),(-1055.8,8.,7,1.3),(-1069.6,9.2,9,.35),
    # Lower end, May panorama: broad upright crowns of an unknown kind, shaped as limes.
    (-1553.6,744.,3,.88),(-1551.6,742.4,10,.95),(-1534.6,757.4,3,.76),(-1531.8,759.4,10,.8),(-1528.4,752.6,3,.74),
    (-1521.6,761.6,3,1.),(-1519.8,764.4,10,1.),(-1577.4,768.4,3,.61),(-1580.6,759.,6,1.05),
    *_thicket(),
]
ROAD.clear_areas = [(-20.,28.,9.,46.),(-2.,62.,-44.,-11.),(-6.,46.,4.,19.),(-4.,24.,-12.,-2.),(436.,464.,-13.,-3.)]
ROAD.clear_lines = [[(-1068.,21.),(-1059.,2.)],[(-1064.,24.),(-1052.,12.)]]


_former = {}
_old_shapes = {}


def former(b):
    """The house as it was before revise(). Seeded planting reads these outlines."""
    return _former.get(b["id"],b)


def former_shapes(footprints):
    return [_old_shapes.get(i,p) for i,p in enumerate(footprints)]


def _shape(rect):
    x,z,w,d,a = rect
    c,s = math.cos(a),math.sin(a)
    return [(x+u*w*.5*c-v*d*.5*s,z+u*w*.5*s+v*d*.5*c) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]


def shapes():
    """Outlines on the map of the centre."""
    return [_shape(rect) for i,(rect,_) in ROAD.outlines().items() if i in CORE]


def revise(bl, footprints=None):
    """After street_survey.apply. Each builder takes the houses of its own list."""
    here = {b["id"] for b in bl}
    keep = ROAD.homes,ROAD.world
    wanted = CORE if footprints is None else DESIGNED-CORE
    if not wanted<=here:
        raise ValueError(("Outlines missing",sorted(wanted-here)))
    for i,b in enumerate(bl):
        if b["id"] in wanted:
            _former[b["id"]] = copy.deepcopy(b)
            if footprints is not None:
                _old_shapes[i] = footprints[i]
    ROAD.homes = {k:v for k,v in keep[0].items() if k in wanted}
    ROAD.world = {k:v for k,v in keep[1].items() if k in wanted}
    try:
        ROAD.revise(bl)
    finally:
        ROAD.homes,ROAD.world = keep
    for i,b in enumerate(bl):
        if b["id"] not in wanted:
            continue
        b["kam"] = b.pop("row")
        for key in ("sov","sov_gate","sov_frame","sov_doors"):
            b.pop(key,None)
        b["survey"]["boundary"] = "none"
        if footprints is not None:
            footprints[i] = _shape(b["rect"])


def furniture():
    out = ROAD.furniture()
    for item in out["extra"]:
        item["kam"] = item.pop("row")
    gate = lambda x,z,w,h,c,post,kind,a=.6435: dict(x=x,z=z,a=a,w=w,h=h,c=c,post=post,kind=kind)
    out["gates"] += [
        gate(-1063.3,9.8,4.2,1.9,"8e2630",BUFF,"flat"),gate(-1066.6,7.3,1.5,1.9,"8e2630",BUFF,"flat"),
        gate(-1054.1,16.7,4.1,1.6,"dcdcd6","dcdcd6","wrought"),
        gate(-1075.6,-3.6,3.8,1.9,"2b49a0","9c5a44","flat"),
    ]
    # Lean-to roofs over the wall of no. 2: middle, width, depth, low and high edge.
    out["leans"] = [[*ROAD.rect(13.6,23.2,17.4,7.8),2.45,3.75],[*ROAD.at(7.1,34.8),16.,4.2,_turn(ROAD.rect(7.1,34.8,1,1)[4]),2.45,3.35]]
    x,z = ROAD.at(441.6,-8.6)
    # Concrete line posts of the panoramas: x, z, height, foot of the strut.
    # The line follows the street above the verge, never from house to house.
    # The lamps of the even side carry it on, the post at 62 m is an estimate.
    out["poles"] = [
        [*ROAD.at(62.,3.9),7.7,0,0],[-1082.4,38.4,7.7,1.5,2.2],[-1077.9,47.2,7.7,0,0],
        [-1297.4,394.4,7.6,.9,-2.6],[-1301.5,409.2,7.,0,0],[-1541.9,765.6,8.4,2.8,-.1],
    ]
    lamp = [[*ROAD.at(s,3.8),6.78] for s in range(110,846,49)]
    out["tufts"] = ROAD.tufts()
    # Side line over Stadionny pereulok, seen above no. 10B in the panorama.
    out["spans"] = [[[-1077.9,47.2,7.5],[-1031.2,39.6,6.9]],[[-1082.4,38.4,7.5],[-1077.9,47.2,7.5]]]
    out["wires"] = [[-1082.4,38.4,7.62],[*ROAD.at(62.,3.9),7.62],*lamp,[-1541.9,765.6,8.3]]
    out["stop"] = [*ROAD.at(453.,-10.6),3.4,1.5,ROAD.rect(453.,-10.6,1,1)[4]]
    out["sign"] = [-1557.3,765.7,math.radians(141.)]
    out["logs"] = [-1565.,741.,.4]
    out["cabinet"] = [x,z,4.6,1.6,ROAD.rect(441.6,-8.6,1,1)[4]]
    return out


def post_instead(x, z):
    """The lamp at the entry, where the pictures show a line post."""
    return math.dist((x,z),(-1071.8,35.77))<3.


def _turn(a):
    """The same frame turned to the start of the street."""
    return round(a-math.pi*.5,4)


def surfaces(paved, stone, dirt, x0, z0):
    keep = ROAD.drives,ROAD.drives_world
    ROAD.drives = [r for r in keep[0] if ROAD.at(r[0],r[1]*.5)[0]>EDGE-8.]
    try:
        ROAD.surfaces(paved,stone,dirt,x0,z0)
    finally:
        ROAD.drives,ROAD.drives_world = keep


def wild(urban, x0, z0, pixel=1, full=1.):
    """Uncut grass and herbs of the panoramas: the island with the pole at the
    entry, the lawn by its drive and the thicket at the lower end."""
    for x,z,r in [(*ROAD.at(15.,8.),8.5),(*ROAD.at(23.,9.),5.),(-1533.,767.,17.),(-1566.,762.,13.),(-1571.,732.,16.)]:
        h,w = urban.shape
        i0,i1 = [min(max(int((x+q-x0)/pixel),0),w) for q in (-r-3,r+3)]
        j0,j1 = [min(max(int((z+q-z0)/pixel),0),h) for q in (-r-3,r+3)]
        if i0>=i1 or j0>=j1:
            continue
        zz,xx = np.mgrid[j0:j1,i0:i1]
        away = np.hypot((xx+.5)*pixel+x0-x,(zz+.5)*pixel+z0-z)
        keep = np.clip((away-r)/3.+.5,0,1)
        # A third of the scale keeps the turf tall without a bed of flowers.
        urban[j0:j1,i0:i1] = np.minimum(urban[j0:j1,i0:i1],(np.maximum(keep,.35)*full).astype(urban.dtype))


def outer_walks(road, walk, trail, mask, asphalt, soil, x0, z0, pixel):
    """Finished copies of the 2 m surface layers: roads as before, own drives."""
    street = [ROAD.at(s,0) for s in np.arange(6.,ROAD.cum[-1]-6.,6.)]
    zone = mask(lines=[(street,66.)])>128
    layer = dict(paved=road.copy(),stone=walk.copy(),dirt=trail.copy())
    layer["paved"][zone] = mask(lines=[(p,w+.625 if w>=5.8 else w) for p,w in asphalt])[zone]
    layer["dirt"][zone] = mask(lines=soil)[zone]
    layer["stone"][zone] = 0
    rows = dict(paved=[],stone=[],dirt=[])
    for s,d,half,name in ROAD.drives:
        rows[name].append(([ROAD.at(s,math.copysign(2.,d)),ROAD.at(s,d)],half*2.))
    for name,runs in rows.items():
        if runs:
            m = mask(lines=runs)
            for key,g in layer.items():
                if key!=name:
                    g[m>128] = np.minimum(g[m>128],255-m[m>128])
            np.maximum(layer[name],(m*(.8 if name=="dirt" else .93 if name=="stone" else 1.)).astype(m.dtype),out=layer[name])
    # The lane itself stays closed asphalt at the mouths of the drives.
    lane = mask(lines=[(p,w+.625 if w>=5.8 else w) for p,w in asphalt])
    on = zone&(lane>128)
    layer["paved"][on] = lane[on]
    layer["dirt"][on] = np.minimum(layer["dirt"][on],255-lane[on])
    return layer["paved"],layer["stone"],layer["dirt"]


def _grid(outer):
    """1 m masks around the street, closed on the other side of the border."""
    x0,z0,w,h = -1660,-120,700,1000
    way,built = np.zeros((h,w),np.float32),np.zeros((h,w),np.float32)
    column = np.arange(w)+x0
    way[:,column>EDGE-3 if outer else column<EDGE+3] = 1.
    return x0,z0,way,built


def trees(tr, ht, way, bm, x0, z0):
    u,v,free,built = _grid(False)
    i,j = int(x0-u),int(z0-v)
    if i<0 or j>0:
        raise ValueError(("grid",i,j))
    a = np.s_[-j:-j+free.shape[0],:free.shape[1]-i]
    free[:,i:] = np.maximum(free[:,i:],way[a])
    built[:,i:] = bm[a]
    ROAD.part = "core"
    try:
        return ROAD.trees(tr,ht,free,built,u,v)
    finally:
        ROAD.part = None


def outer_trees(tr, road, walk, trail, building, x0, z0, pixel, sample):
    u,v,free,built = _grid(True)
    i,j = int(u-x0)//pixel,int(v-z0)//pixel
    cut = np.s_[j:j+free.shape[0]//pixel,i:i+free.shape[1]//pixel]
    big = lambda m:np.repeat(np.repeat(m[cut],pixel,0),pixel,1)/255.
    free = np.maximum(free,np.maximum(big(road),np.maximum(big(walk),big(trail))))
    built[:] = big(building)
    ROAD.part = "outer"
    try:
        return ROAD.trees(tr,lambda a,b:float(sample(np.array([a]),np.array([b]))[0]),free,built,u,v)
    finally:
        ROAD.part = None


verge = ROAD.verge


# Accepted positions of the seeded draw in tools/highways.py, x and z.
SEEDED = [
    (-1541.40,790.99),(-1514.48,781.67),(-1540.20,782.87),(-1592.42,795.51),(-1567.60,781.25),(-1288.75,397.75),
    (-1073.96,39.66),(-1093.26,68.95),(-1105.55,94.07),(-1145.58,148.36),(-1176.58,201.87),(-1191.10,223.90),
    (-1211.45,248.32),(-1261.44,330.65),(-1279.42,357.94),(-1081.86,37.00),(-1101.24,66.41),(-1136.19,112.97),
    (-1149.59,139.79),(-1169.39,169.84),(-1203.07,220.95),(-1220.71,247.71),(-1237.21,272.76),(-1254.52,299.04),
    (-1272.14,319.30),(-1286.15,347.03),(-1306.63,378.11),(-1311.51,406.59),(-1333.92,434.02),(-1346.66,459.73),
    (-1363.45,485.10),(-1379.79,509.79),(-1396.26,534.70),(-1417.90,560.95),(-1326.78,402.17),(-1340.91,429.97),
    (-1357.22,454.62),(-1374.33,480.49),(-1389.75,503.80),(-1406.60,529.27),(-1425.14,557.29),(-1431.73,588.26),
    (-1451.85,612.08),(-1440.74,580.82),(-1472.35,642.03),(-1490.88,668.44),(-1512.29,698.94),(-1530.67,725.14),
    (-1477.09,634.75),(-1495.50,660.98),(-1518.00,686.85),(-1537.80,721.27),(-1541.02,759.54),(-1552.34,756.93),
    (-1453.71,634.80),(-1447.45,629.19),(-1086.09,18.68),(-1079.77,13.50),
]
_rows = None


def roadside(q):
    """Seeded roadside planting before the street was drawn: True where a tree
    stood, False where the draw was refused, None outside of this street. The
    trees are moved by verge(), the seed sequence of other streets stays."""
    global _rows
    if _rows is None:
        line = [ROAD.at(s,0) for s in np.arange(0.,ROAD.cum[-1]+1.,2.)]
        _rows = cKDTree(np.array(line)),cKDTree(np.array(SEEDED))
    p = (q.real,q.imag)
    if _rows[0].query(p)[0]>42.:
        return None
    return _rows[1].query(p)[0]<.06
