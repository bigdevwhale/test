"""Kamyshlinsky lane from Stadionny lane to Butuzova.

Yandex panoramas of 25 May 2025 (pan:av_s1043n0, n4, x0, r14, r15) show the
first houses of the right side: grey no. 472, the red brick one under a green
roof, the pale one under a brown gambrel and the orange one, their fences, the
long wall of white brick round the corner. Farther on there are no pictures
from the ground: outlines, colours of roofs and lot lines follow the
orthophoto, walls, windows and fences are estimates.
s - metres from Stadionny lane, d - offset, positive on the right.
"""
from edge_street import cut
from lane_plan import Plan

ROAD = Plan([(-991.76,82.5),(-1012.66,104.93),(-1030.44,133.28),(-1081.62,214.96),(-1116.75,271.02),(-1224.19,436.96)],1043)
H,G = ROAD.house,ROAD.garage
# Right side. id, x, z, width along the lane, depth, eaves, roof, rise, wall, fabric, roof colour.
H(427812472,-1016.4,73.6,11.6,15.,3.,"d",3.7,"b4b1aa","brickw","b2babb",front=3,left=2,right=2,gable="b4b1aa",verge="5c5a58")
H(427812507,-1025.4,94.6,9.6,12.4,5.4,"clip",3.2,"96503a","brickw","4f8f62",front=2,left=2,right=2,gable="96503a",verge="8f9a88",flues=[[3.4,1.2,1.1,2.6]],stack="6b3a30")
H(None,-1018.6,86.2,8.4,10.,4.8,"hip",1.7,"96503a","brickw","4f8f62",front=2,left=0,right=2,low="a9a59c",verge="8f9a88")
H(427812511,-1035.6,109.4,7.6,10.8,3.3,"gambrel",3.8,"d8cec8","plaster","5a3734",front=1,left=1,right=2,gable="d8cec8",verge="8b7f78",flues=[[1.,-1.,.7,.8]],stack="6b5148")
H(427812515,-1046.2,126.6,10.6,11.4,3.2,"s",3.6,"c58a55","brickw","6b5550",front=3,left=2,right=2,gable="c58a55",verge="cfc6b8",flues=[[2.,1.,.8,1.1]],stack="5a3a34")
H(427812448,-1055.6,145.,13.,16.,3.,"s",3.6,"9c5a44","brickw","b9252b",front=3)
H(427812452,-1068.,164.4,10.,10.4,2.7,"hip",2.7,"d9d6cc","plaster","553a39",front=2)
H(427812455,-1086.4,175.8,12.6,17.,5.3,"hip",3.6,"c9ab86","brickw","5a3f3c",front=3)
H(427812460,-1088.8,196.,11.8,13.8,3.2,"s",3.6,"c4c7c2","siding_wall","98a3a7",front=3,gable="c4c7c2")
H(427812464,-1104.,217.,14.,15.6,5.4,"s",3.4,"b9704f","brickw","c3cace",front=3,gable="b9704f")
H(427812474,-1110.4,235.,12.2,15.6,3.3,"s",4.2,"e4dfd3","plaster","a3242c",front=3,gable="e4dfd3")
H(427812481,-1124.,253.4,21.6,13.2,4.9,"s",3.6,"b8956f","brickw","9a1f28",front=5,gable="b8956f")
H(31136219,-1137.6,272.4,12.,15.,2.8,"s",3.3,"8b7a64","planks","b7c0c4",planks=1,front=3)
H(427812485,-1146.2,287.,13.2,14.2,4.6,"s",3.,"b9c4c6","siding_wall","d5dadc",front=3)
H(31136220,-1171.,324.4,16.4,12.2,5.2,"hip",3.4,"e6e2d6","plaster","2a7a7a",front=4)
H(31136221,-1183.8,343.4,13.2,11.4,2.9,"hip",3.,"a4624a","brickw","5b7d99",front=3)
H(427812504,-1193.4,360.2,14.8,13.2,3.4,"s",4.,"c9b896","siding_wall","584443",front=3)
H(31136223,-1206.6,375.2,16.,13.,5.,"hip",3.2,"d0c9ba","plaster","207a69",front=4)
H(427812506,-1216.2,394.4,17.4,17.6,5.2,"hip",4.2,"dcc3b4","plaster","cf6483",front=4)
# Left side.
H(427812492,-1096.4,266.,16.4,15.,3.4,"hip",3.8,"8f5641","brickw","6f8488",front=4)
H(31136224,-1121.6,310.6,16.,14.8,5.2,"hip",3.6,"ddd7ca","plaster","4b3a3a",front=4)
H(31136225,-1144.,341.,13.4,12.6,2.8,"hip",2.9,"8d8069","planks","bcc6cc",planks=1,front=3)
H(427812457,-1163.4,371.4,13.2,13.2,4.8,"hip",3.4,"c2a479","brickw","bb2a33",front=3)
H(31136226,-1189.6,411.6,17.6,16.,5.2,"s",3.8,"cfd3d1","siding_wall","93a0a6",front=4)
BROWN,RED,GREEN,GREY = "5b4541","6b2529","2f6657","8b9698"
# x, z, width, depth, height, wall, fabric, door, top, kind, bays
G(-1057.6,157.6,7.4,8.,2.2,"8c7f6d","planks",BROWN,"97a1a4","shed",2)
G(-1093.6,208.8,6.,15.,2.3,"a9a79f","siding_wall",GREY,"9aa4a7","shed",1)
G(-1108.6,280.,7.6,8.,2.3,"cfcabe","plaster",GREY,"c9cfd1","flat",1)
G(-1172.8,384.,16.,6.8,2.4,"96604a","brickw",BROWN,"b52a32","shed",3)
G(-1156.,393.6,6.8,7.,2.2,"7d705f","planks",BROWN,"b52a32","shed",1)
G(-1209.,430.,7.4,7.2,2.5,"9fb0ba","siding_wall","36648f","2f5c93","pediment",1)
G(-1217.6,412.6,6.,6.6,2.5,"b98c62","brickw",BROWN,"b52a32","shed",1)
WEB = ("mesh",1.4,"8d9492","4f5452",2.7)
SHEET = lambda c,h=1.8:("sheet",h,c,"3b3533",2.5)
ROAD.gates = [
    # s, d, width, height, leaf, post, style
    (46.6,10.6,3.8,2.,GREEN,"3b3533","flat"),(76.,7.6,3.8,1.9,BROWN,"b98c62","flat"),(120.,7.6,3.8,1.9,BROWN,"3b3533","flat"),(137.6,8.4,3.6,1.9,BROWN,"b98c62","flat"),
    (184.6,7.6,3.4,1.9,RED,"3b3533","flat"),(200.6,7.6,3.2,1.9,RED,"3b3533","flat"),(230.,7.6,3.4,1.9,BROWN,"3b3533","flat"),(247.4,7.6,3.,1.9,GREY,"4a4f52","flat"),
    (288.,7.8,3.8,1.9,"2a7a7a","3b3533","flat"),(313.4,8.,3.8,1.9,"4d6f8c","3b3533","flat"),(333.4,8.2,3.4,1.9,BROWN,"3b3533","flat"),(352.6,8.4,3.4,1.9,"207a69","3b3533","flat"),(373.,7.8,3.4,1.9,BROWN,"b98c62","flat"),(397.,7.,3.6,1.9,RED,"3b3533","flat"),
    (222.6,-6.6,3.6,1.9,GREY,"4a4f52","flat"),(253.,-7.4,3.6,1.9,BROWN,"b98c62","flat"),(311.,-7.6,3.6,1.9,GREY,"4a4f52","flat"),(345.4,-7.4,3.4,1.9,RED,"b98c62","flat"),(373.6,-7.,3.4,1.9,GREY,"4a4f52","flat"),
]
for line in [
    (32.,45.,11.,10.4,*SHEET(GREEN,1.7)),(45.,58.,10.4,9.4,*SHEET(GREEN,1.7)),(62.,74.,8.2,7.6,*SHEET(BROWN)),(74.,80.6,7.6,7.4,*SHEET(BROWN)),
    (104.,116.,7.6,7.4,*SHEET(BROWN)),(116.,142.,7.6,8.6,*SHEET(BROWN)),(154.2,158.6,8.,7.8,*SHEET(GREY)),(181.6,187.,7.6,7.6,*SHEET(RED)),(199.,204.4,7.6,7.6,*SHEET(RED)),(226.4,233.2,7.6,7.6,*SHEET(BROWN)),(245.4,249.4,7.6,7.6,*SHEET(GREY)),
    (263.,293.,7.8,8.,*SHEET(GREY)),(309.4,317.,8.,8.,*SHEET("4d6f8c")),(330.2,336.,8.2,8.2,*SHEET(BROWN)),(350.6,354.6,8.4,8.4,*SHEET("207a69")),(371.,375.2,7.8,7.8,*SHEET(BROWN)),(404.4,416.,6.6,6.,*SHEET(BROWN)),
    (199.,204.,-6.6,-6.6,*SHEET(GREY)),(220.,226.,-6.6,-6.8,*SHEET(GREY)),(234.,255.,-7.2,-7.4,*SHEET(BROWN)),(270.6,293.,-7.6,-7.6,*WEB),(307.,328.,-7.6,-7.6,*SHEET(GREY)),(343.,347.4,-7.4,-7.4,*SHEET(RED)),(360.4,376.,-7.2,-7.,*SHEET(GREY)),(392.6,404.,-7.2,-6.6,*SHEET(GREY)),
]:
    ROAD.fences += cut(line,[(g[0],g[2]) for g in ROAD.gates if g[1]*line[2]>0])
ROAD.lines = [
    # Maroon sheets between pale rubble posts round the grey house on the corner.
    ([(-1007.4,71.6),(-1003.6,78.4),(-1007.6,84.4),(-1011.4,89.6)],"sheet",1.7,"5e2328","b9b19f",2.7),
]
ROAD.sides = [(s,a,b,*WEB) for s,a,b in ((60.4,8.6,34.),(79.8,8.,34.),(103.,9.,34.),(118.,8.,36.),(140.4,10.,36.),(165.4,9.,36.),(185.2,8.,36.),(203.4,8.,36.),(231.4,8.,36.),(263.,8.,34.),(293.,9.,34.),(315.4,9.,34.),(334.6,9.,34.),(353.6,9.,34.),(374.,9.,34.),(416.,6.,30.5),
    (234.,-7.4,-34.,),(284.,-7.8,-34.),(319.,-7.8,-34.),(347.4,-7.6,-34.),(374.6,-7.2,-34.))]
ROAD.drives = [(s,d,h,k) for s,d,h,k in (
    (9.,-10.,2.8,"dirt"),    (22.6,10.6,3.,"stone"),(46.6,10.6,2.,"dirt"),(76.,7.6,2.,"dirt"),(98.6,5.6,3.2,"stone"),(120.,7.6,1.8,"dirt"),(137.6,8.4,1.8,"stone"),(161.5,5.2,2.6,"dirt"),(184.6,7.6,1.6,"stone"),(200.6,7.6,1.5,"dirt"),(230.,7.6,1.6,"stone"),(247.4,7.6,1.4,"dirt"),(288.,7.8,1.9,"stone"),(313.4,8.,1.8,"dirt"),(333.4,8.2,1.6,"dirt"),(352.6,8.4,1.6,"stone"),(373.,7.8,1.6,"dirt"),(397.,7.,1.7,"dirt"),
    (222.6,-6.6,1.7,"stone"),(253.,-7.4,1.7,"dirt"),(311.,-7.6,1.7,"dirt"),(352.,-10.6,7.6,"stone"),(373.6,-7.,1.6,"dirt"),(410.,-5.6,2.,"dirt"))]
ROAD.plots = [(28.,42.,24.,36.),(62.,80.,24.,34.),(106.,138.,31.,40.),(144.,162.,25.,36.),(188.,212.,26.,38.),(236.,262.,27.,40.),(266.,290.,10.,34.),(298.,330.,26.,40.),(336.,362.,27.,38.),(394.,414.,10.,26.),
    (258.,282.,-30.,-26.),(284.,296.,-34.,-24.),(304.,330.,-34.,-23.),(362.,372.,-34.,-12.),(394.,412.,-32.,-17.)]
# The whitewashed apple tree of the panoramas and shrubs on the corner lawn.
ROAD.plants = [(271.,-6.,9,1.),(277.,-6.4,9,1.1),(291.,-5.8,6,1.),(240.,-5.8,9,.9),(300.,5.8,9,.8),(263.,6.,9,.9)]
# The last one is the only crown before no. 3 of Stadionny on the panoramas.
ROAD.plants_world = [(-1000.8,82.6,6,.9),(-982.3,116.,4,.42),(-998.4,75.4,9,.4),(-1007.4,67.9,4,.72),(-1006.2,68.7,4,.68),(-1006.9,69.6,4,.7),(-1008.8,69.6,9,1.35),(-1005.6,70.6,9,1.2)]
ROAD.clear_areas = [(0.,22.,3.,12.),(-6.,24.,-14.,-3.),(20.,44.,-30.,-3.),(42.,66.,-30.,-3.),(64.,84.,-20.,-3.),*[(20.*i,20.*i+24.,3.,7.6) for i in range(1,20)],*[(20.*i,20.*i+24.,-7.,-3.) for i in range(9,20)]]
# The picture is taken 7.6 m from the wall, whose top stands a little above the
# eye. The barn behind it shows a gable of dark boards under grey sheets.
WALL = [-1018.,63.2,27.,3.4,-2.5216]
BARN = [-1033.,69.4,7.2,11.,-.951]


def furniture():
    out = ROAD.set_()
    # Blind wall of white brick along Stadionny lane, a barn of old boards behind.
    out["walls"] = [dict(rect=WALL,h=2.65,c="c2b29b",top="d3d7d6")]
    out["extra"].append(dict(rect=BARN,kam=ROAD.spec((0,0,0,0,2.5,"gambrel",3.1,"4f463f","planks","9aa3a6",dict(front=0,store=1,gable="4f463f",planks=1,verge="7d8587")))))
    out["poles"] = [[-1000.4,80.2,7.2,0.,0.],[-1008.6,64.6,7.4,-1006.4,65.6],*[[*ROAD.at(s,5.),7.,0.,0.] for s in (43.,84.,125.,166.,207.,248.,290.,332.,374.,414.)]]
    out["wires"] = [[p[0],p[1],7.05] for p in out["poles"][:1]+out["poles"][2:]]
    return out


def shapes():
    from kamyshlinskaya import _shape
    return ROAD.shapes()+[_shape(WALL),_shape(BARN)]
