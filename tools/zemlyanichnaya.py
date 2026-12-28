"""Zemlyanichnaya: the drive between the private houses west of the wood and the
road through the birches to no. 15.

Yandex panoramas of 25 May 2025 (pan:av_s1039n12, x1) show no. 15 with its
fence (the house itself belongs to tools/photo_lyzhnaya_houses.py) and the entry from the east, one of spring 2026 (n6) the rear of the
houses 427836254 and its neighbours. Everything else follows the orthophoto,
walls, windows and the colours of the fences there are estimates.
"""
from edge_street import cut
from lane_plan import Plan

ROAD = Plan([(-940.,-179.),(-870.,-173.),(-727.,-161.),(-682.,-146.),(-662.,-144.),(-613.,-153.)],1039)
DARK = "4b3638"
ROAD.homes = {
    # South side.
    427836293: (61.3,12.1,24.5,13.2,3.2,"hip",3.7,"c3ab8c","brickw",DARK,dict(front=5,cross=(6.,6.,2.4),gable="c3ab8c")),
    427836303: (95.9,17.4,17.,12.3,3.3,"hip",3.6,"c9b79c","brickw","a7a0a2",dict(front=4)),
    427836311: (119.4,17.,20.,13.,3.2,"hip",3.4,"d3cbbd","plaster","4c5257",dict(front=5)),
    427836322: (156.7,20.4,14.8,13.7,3.3,"hip",3.8,"c8b08e","brickw","a39c9e",dict(front=3)),
    # Tall beige house with clipped gables, panorama n6.
    427836254: (210.5,20.4,11.6,14.6,5.3,"clip",4.2,"e3d0aa","plaster","5a4a46",dict(front=2,left=2,right=2,back=2,gable="e3d0aa",flues=[[2.4,-3.,1.,1.4]],stack="3f3a39")),
    # North side.
    427836247: (82.,-19.2,16.5,15.4,3.4,"hip",4.2,"c9a07a","brickw",DARK,dict(front=3,left=3,right=3)),
    427836299: (108.7,-20.3,14.1,12.3,3.3,"hip",3.6,"c3a588","brickw",DARK,dict(front=3)),
    427836307: (138.,-20.4,14.6,14.6,3.4,"hip",4.,"bfa07f","brickw",DARK,dict(front=3)),
    427836317: (160.3,-15.7,24.,15.2,3.5,"hip",4.4,"c9b79c","brickw","8d8487",dict(front=5,left=3,right=3)),
    427836326: (185.8,-16.7,11.6,13.8,3.3,"d",3.9,"c4a384","brickw",DARK,dict(front=3,gable="c4a384")),
    427836261: (217.4,-19.6,11.4,13.4,3.3,"hip",3.8,"d2b48f","brickw","c2343c",dict(front=3)),
    427836270: (233.6,-20.8,14.4,14.,5.3,"hip",3.8,"c7a988","brickw",DARK,dict(front=3)),
}
ROAD.verge_width = 3.2
ROAD.extra = [
    # Broad dark roof beside the beige house and the brown one at the wood.
    (191.,18.,20.,19.,3.3,"hip",4.4,"c9b79c","brickw",DARK,dict(front=5,left=3,right=3)),
    (231.4,16.4,9.,21.,3.,"d",3.2,"c4a384","brickw",DARK,dict(front=2,left=3,right=3,gable="c4a384")),
]
GREY,BROWN = "8d9698","5a4643"
ROAD.garages = [
    # s, d of the front, width, depth, height, wall, fabric, door, top, kind, bays
    (136.,4.4,4.,6.6,2.4,"a9aca6","siding_wall","7d8688","b9c0c0","shed",1),
    (198.2,6.,13.6,2.4,2.5,"3f6a62","siding_wall","2c4d47","4d7a70","shed",2),
    (199.,-7.2,7.4,8.6,2.6,"c3a588","brickw",BROWN,DARK,"shed",1),(199.4,-20.4,7.8,8.6,2.6,"c3a588","brickw",BROWN,DARK,"shed",1),
    (207.,-6.4,6.6,8.6,2.7,"d2b48f","brickw",BROWN,"c2343c","pediment",1),(206.8,-21.,6.6,8.,2.7,"d2b48f","brickw",BROWN,"c2343c","hip",1),
    (246.4,-22.4,8.6,10.,2.7,"c7a988","brickw",BROWN,DARK,"shed",1),(255.8,-12.4,8.,14.6,2.7,"c7a988","brickw",BROWN,DARK,"shed",2),
]
WEB = ("mesh",1.4,"8d9492","4f5452",2.7)
SHEET = lambda c,h=1.8:("sheet",h,c,"3b3533",2.5)
_gates = [(66.,-5.,3.8,1.9,BROWN,"3b3533","flat"),(106.,-6.4,4.,1.9,BROWN,"c3a588","flat"),(139.,-6.6,3.8,1.9,BROWN,"3b3533","flat"),(232.6,-3.7,4.,1.9,BROWN,"3b3533","flat"),
          (98.,6.6,4.,1.9,BROWN,"3b3533","flat"),(224.4,3.8,4.,1.9,"7d8688","4a4f52","flat"),(152.,7.,3.6,1.9,BROWN,"3b3533","flat")]
ROAD.gates = _gates
for line in [(62.,92.,-5.,-5.2,*SHEET(BROWN)),(92.,120.,-6.4,-6.4,*SHEET(BROWN)),(131.,146.,-6.6,-6.8,*SHEET(BROWN)),(176.,192.,-3.4,-3.4,*WEB),(209.,225.,-3.4,-3.6,*WEB),(228.,247.,-3.6,-4.,*SHEET(BROWN)),
             (76.,110.,6.6,6.6,*SHEET(BROWN)),(110.,132.,6.6,5.4,*SHEET(GREY)),(146.,168.,7.,7.,*SHEET(BROWN)),(178.,191.,4.4,4.4,*SHEET(BROWN)),(205.4,236.,3.8,3.8,*SHEET(GREY))]:
    ROAD.fences += cut(line,[(g[0],g[2]) for g in _gates if g[1]*line[2]>0])
ROAD.sides = [
    (62.,-5.,-29.,*WEB),(92.4,-6.4,-29.,*WEB),(120.4,-6.4,-29.,*WEB),(147.,-7.,-30.,*WEB),(175.,-3.4,-29.,*WEB),(192.4,-3.4,-6.8,*WEB),(209.,-3.4,-6.,*WEB),(225.,-3.6,-29.,*WEB),
    (110.,6.6,27.,*WEB),(146.,7.,30.,*WEB),(172.,7.,31.,*WEB),(236.,3.8,28.,*SHEET(GREY)),
]
_q = lambda *p:[ROAD.at(s,d) for s,d in p]
ROAD.lines = [
    # Grey sheets behind the beige house, panorama n6.
    (_q((178.,31.),(206.,31.),(222.,30.),(236.,28.)),*SHEET(GREY,1.9)),
    (_q((62.,-29.),(92.,-29.4),(120.,-29.4),(147.,-30.),(175.,-29.),(203.,-30.)),*WEB),
]
ROAD.drives = [(66.,-5.,2.,"dirt"),(106.,-14.,3.,"stone"),(139.,-13.,3.6,"stone"),(160.,-8.,11.,"stone"),(232.6,-13.,2.2,"stone"),(98.,10.6,4.,"stone"),(224.4,24.,2.8,"stone"),(136.,4.4,2.2,"dirt"),(152.,13.,2.,"stone")]
ROAD.plots = [(178.,191.,-7.,-3.),(211.,224.,-8.,-3.),(210.,232.,36.,46.)]
ROAD.plants = [(134.,16.,4,.6),(142.,14.,9,1.1),(173.6,14.,9,1.2),(174.4,20.,6,1.2),(80.4,18.,2,.5),(240.,14.,0,.8),(243.,20.,0,.85),(249.,12.,0,.8)]


def furniture():
    return ROAD.set_()


def shapes():
    return ROAD.shapes()
