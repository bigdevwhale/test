"""2-y Stadionny lane from the garages at the wood to the corner of Stadionny.

Yandex panoramas pan:av_s1006x0, n0 (25 May 2025) show the entry from the
garages with no. 14 (tools/stadionny.py) and the red and green roofs behind it.
All the rest follows the orthophoto: outlines, colours of roofs, drives and lot
lines. Walls, windows, storeys and the colours of fences are estimates.
s - metres from the garages, d - offset, positive on the right (south-west).
"""
from edge_street import cut
from lane_plan import Plan

ROAD = Plan([(-1204.2,-207.84),(-1158.88,-179.35),(-1070.31,-115.71),(-1019.76,-79.96),(-985.42,-52.01)],1006)
H,G = ROAD.house,ROAD.garage
# Left side. id, x, z, width along the lane, depth, eaves, roof, rise, wall, fabric, roof colour.
H(427702523,-1125.2,-185.2,14.4,9.6,3.2,"hip",3.2,"d3b48d","brickw","c43a2e",front=3)
H(427702519,-1114.4,-165.7,12.8,11.4,3.3,"hip",3.5,"cdbf9f","brickw","2f5f96",front=3)
H(427702543,-1096.4,-150.6,13.,10.4,3.2,"hip",3.4,"d9d2c2","plaster","4a3534",front=3)
H(427702542,-1075.6,-134.4,12.6,13.4,3.2,"s",3.6,"c7bda8","brickw","98a3a7",front=3)
H(427702537,-1053.6,-118.4,13.4,11.8,3.3,"hip",3.9,"d6c5a2","brickw","a2acaf",front=3)
H(427702531,-1030.6,-105.2,13.2,12.8,3.2,"s",3.6,"cfc7b6","brickw","b4bcbe",front=3)
H(427702518,-995.6,-81.2,12.,15.4,5.2,"d",3.5,"c59a72","brickw","33475a",front=3,gable="c59a72")
H(None,-1011.8,-93.4,7.4,16.,3.,"d",2.9,"c59a72","brickw","33475a",front=1,left=2,right=1,gable="c59a72")
# Three houses on the upper drive behind the garages.
H(427702527,-1060.6,-188.,16.,12.6,5.2,"s",3.6,"cbb794","brickw","9da7aa",front=4,cross=(2.6,5.,2.),gable="cbb794")
H(427702526,-1047.6,-167.4,12.6,9.8,3.1,"hip",3.,"b98c62","brickw","4d3a38",front=3)
H(427702525,-1034.2,-155.4,16.,11.6,5.2,"s",3.6,"d2c6ae","brickw","9aa5a8",front=4,cross=(-3.,5.,2.),gable="d2c6ae")
# Right side.
H(427702524,-1138.2,-150.4,16.,12.4,5.2,"hip",3.8,"d8c39c","brickw","2e8544",front=4,cross=(-3.4,5.4,2.6),gable="d8c39c")
H(427702520,-1124.2,-138.8,14.,10.8,3.3,"hip",3.8,"bd8a62","brickw","6a2d2b",front=3)
H(427702544,-1105.4,-126.,11.4,10.6,3.2,"hip",3.4,"cfc3ab","brickw","9ba6aa",front=3)
H(427702541,-1083.4,-109.8,13.6,13.,5.1,"hip",3.6,"c9b38c","brickw","98a4a8",front=3,cross=(0.,5.,2.3),gable="c9b38c")
H(427702538,-1068.3,-98.4,13.,7.2,2.9,"s",2.4,"c9b9a0","brickw","b22c36",front=3)
H(427702536,-1039.4,-79.4,24.6,11.4,5.2,"s",3.8,"d9c7a8","plaster","bf2b36",front=6,gable="d9c7a8")
H(None,-1053.8,-86.4,7.8,13.,3.4,"d",3.,"d9c7a8","plaster","bf2b36",front=1,left=1,right=0,gable="d9c7a8")
H(427702530,-1015.4,-62.8,13.2,12.2,3.3,"hip",3.6,"d4cbb8","brickw","dfe2e2",front=3)
H(None,-998.6,-50.4,11.6,10.,3.2,"hip",3.2,"bf8f68","brickw","c4313a",front=2)
BROWN,DARK,GREY,GREEN = "5b4541","3b3533","8b9698","2f6b45"
# x, z, width, depth, height, wall, fabric, door, top, kind, bays
G(-1175.2,-165.4,12.6,5.2,2.5,"c2beb2","brickw",GREY,"cfd6d8","flat",3)
G(-1156.6,-157.6,20.6,6.6,2.7,"d8c39c","brickw","6b7a5c","6fa85c","shed",3)
G(-1109.4,-153.2,7.,7.4,2.6,"cdbf9f","brickw",GREY,"2f6d8c","shed",1)
G(-1117.2,-178.2,5.,5.,2.4,"b7a98f","planks",GREY,"2f6d8c","shed",1)
G(-1095.6,-120.6,5.4,10.,2.6,"cfc3ab","brickw",GREY,"9ba6aa","shed",1)
G(-1044.6,-108.6,5.,9.,2.5,"cfc7b6","brickw",GREY,"9aa5a8","shed",1)
G(-1077.,-178.6,8.,8.6,2.8,"cbb794","brickw",BROWN,"b8302c","hip",1)
G(-1018.,-137.8,13.,10.4,2.9,"b7a98f","brickw",BROWN,"4d3a38","shed",2)
G(-1075.4,-155.6,5.2,7.6,2.4,"b4ab9b","siding_wall",GREY,"9aa5a8","shed",1)
G(-1045.4,-65.6,6.4,7.,2.5,"d9c7a8","plaster",BROWN,"bf2b36","hip",1)
WEB = ("mesh",1.4,"8d9492","4f5452",2.7)
SHEET = lambda c,h=1.8:("sheet",h,c,DARK,2.5)
ROAD.gates = [
    # s, d, width, height, leaf, post, style
    (62.,-7.6,3.6,1.9,GREY,"4a4f52","flat"),(95.6,-4.6,3.8,2.,"2f5f82",DARK,"flat"),(116.6,-4.6,3.6,1.9,BROWN,DARK,"flat"),(137.6,-4.6,3.4,1.9,GREY,"4a4f52","flat"),(171.4,-5.,3.6,1.9,BROWN,"cfc3ab","flat"),(208.,-5.4,3.8,1.9,BROWN,DARK,"flat"),(234.8,-5.4,4.,2.,"33475a","c59a72","flat"),
    (90.6,5.4,3.8,2.,GREEN,"d8c39c","flat"),(114.6,5.6,3.6,2.,"6a2d2b","bd8a62","flat"),(146.,5.2,3.4,1.9,GREY,"4a4f52","flat"),(183.4,5.,3.6,2.,"8f2f36","d9c7a8","flat"),(229.6,4.6,3.8,1.9,GREY,"4a4f52","flat"),
]
for line in [
    # Dark red sheets past no. 14, panorama x0.
    (31.,48.,8.4,7.6,*SHEET("5e3530",1.9)),(48.,68.,7.6,6.,*SHEET("5e3530",1.9)),
    (59.4,88.,-8.4,-4.4,*WEB),(88.,112.4,-4.4,-4.4,*SHEET("2f5f82")),(112.4,132.6,-4.4,-4.4,*SHEET(BROWN)),(132.6,161.6,-4.4,-5.,*SHEET(GREY)),(161.6,187.6,-5.,-5.2,*SHEET(BROWN)),(187.6,214.6,-5.2,-5.4,*SHEET(BROWN)),(214.6,252.6,-5.4,-5.4,"sheet",1.9,"33475a","c59a72",3.),
    (68.,98.4,6.,5.2,"sheet",1.9,GREEN,"d8c39c",3.),(98.4,117.,5.2,5.6,"sheet",1.9,"6a2d2b","bd8a62",3.),(117.,143.4,5.6,5.2,*SHEET(GREY)),(143.4,164.,5.2,5.,*WEB),(164.,181.4,5.,5.,*SHEET("8f2f36")),(181.4,226.6,5.,4.8,"sheet",1.7,"8f2f36","d9c7a8",3.),(226.6,250.,4.8,4.8,*SHEET(GREY)),
]:
    ROAD.fences += cut(line,[(g[0],g[2]) for g in ROAD.gates if g[1]*line[2]>0])
ROAD.sides = [(s,a,b,*WEB) for s,a,b in ((87.6,-4.4,-19.),(112.4,-4.4,-28.),(131.4,-4.4,-26.),(161.6,-5.,-29.),(187.6,-5.2,-28.),(214.6,-5.4,-34.),(252.6,-5.4,-24.),
    (54.4,7.2,34.),(98.4,5.2,34.),(117.,5.6,36.),(143.4,5.2,38.),(164.,5.,36.),(181.4,5.,36.),(226.6,4.8,34.))]
# Grey sheets round the bend of the upper drive and along its south side.
_q = lambda *p:[ROAD.at(s,d) for s,d in p]
ROAD.lines = [
    (_q((59.4,-8.4),(63.6,-22.),(67.4,-27.4),(72.,-30.),(86.,-31.4),(98.,-30.6),(112.,-30.),(132.,-31.),(150.,-31.),(164.,-31.)),*SHEET(GREY,1.7)),
    (_q((126.,-38.),(134.,-38.4)),*SHEET(BROWN)),(_q((139.6,-38.4),(152.,-38.4),(162.,-38.)),*SHEET(BROWN)),(_q((166.,-38.),(186.,-38.4)),*SHEET(GREY)),
    (_q((115.2,-43.),(115.,-66.)),*WEB),(_q((141.,-38.4),(141.,-64.)),*WEB),(_q((164.6,-38.),(164.6,-62.)),*WEB),(_q((186.,-38.4),(186.,-62.)),*WEB),
]
_track = _q((52.4,-2.5),(56.4,-10.),(60.,-22.),(65.,-30.),(72.,-34.),(87.3,-35.6),(107.4,-34.6),(137.2,-35.),(162.3,-34.6),(189.,-34.4))
ROAD.drives_world = [(a,b,1.9,"dirt") for a,b in zip(_track,_track[1:])]+[(ROAD.at(208.,-20.),ROAD.at(208.,-40.),2.4,"dirt"),(ROAD.at(189.,-34.4),ROAD.at(207.,-40.),2.,"dirt")]
ROAD.drives = [(62.,-7.6,1.7,"dirt"),(95.6,-10.6,2.,"stone"),(116.6,-4.6,1.8,"dirt"),(137.6,-4.6,1.6,"dirt"),(171.4,-12.,2.2,"stone"),(208.,-4.6,1.6,"dirt"),(234.8,-24.,2.4,"stone"),
    (43.6,8.,5.4,"dirt"),(90.6,5.4,2.,"stone"),(114.6,12.,2.,"stone"),(136.,9.,1.8,"dirt"),(146.,5.2,1.5,"dirt"),(183.4,9.,2.,"stone"),(229.6,12.,2.,"stone"),(250.,9.,2.4,"stone")]
ROAD.plots = [(68.,84.,-16.,-6.),(98.,110.,-28.,-20.),(120.,131.,-14.,-6.),(146.,160.,-28.,-18.),(174.,186.,-28.,-18.),(256.,268.,-26.,-10.),
    (70.,96.,24.,34.),(100.,116.,23.,36.),(118.,142.,22.,38.),(146.,163.,24.,38.),(166.,180.,20.,36.),(184.,224.,24.,36.),(228.,246.,24.,34.),(140.,150.,-62.,-52.),(166.,186.,-62.,-52.)]
ROAD.plants = [(76.,-3.4,9,.6),(150.,-3.6,9,.7),(24.,8.,9,1.1),(18.,7.,9,.9),(12.,9.,6,1.25),(9.4,10.6,9,1.5),(14.8,11.,9,1.6),(11.6,12.4,6,1.2),(17.4,9.6,9,1.35),(20.6,10.4,6,1.15),(262.,-9.,6,1.1),(270.,-14.,6,1.1),(274.,-8.,9,1.),(30.,-8.,9,1.2),(36.,-9.,9,1.1)]
# Low growth under the maples behind the garden, panorama n0.
ROAD.plants_world = [(-1211.4,-181.3,9,1.1),(-1210.4,-179.2,9,1.2),(-1208.4,-183.,9,1.15),(-1212.,-178.2,9,1.),(-1207.4,-179.6,9,1.3),(-1206.6,-185.2,9,1.2)]
ROAD.clear_areas = [(20.*i,20.*i+24.,p,q) for i in range(1,13) for p,q in ((2.5,5.),(-5.,-2.5))]+[(50.+20.*i,74.+20.*i,-39.,-30.) for i in range(7)]


def furniture():
    out = ROAD.set_()
    out["poles"] = [[*ROAD.at(s,d),6.9,0.,0.] for s,d in ((24.,-4.6),(58.,3.8),(92.,3.8),(127.,3.8),(162.,3.8),(196.,3.6),(231.,3.4),(266.,3.4))]
    out["wires"] = [[p[0],p[1],6.95] for p in out["poles"]]
    return out


def shapes():
    return ROAD.shapes()
