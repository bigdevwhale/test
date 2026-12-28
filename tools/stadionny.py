"""Stadionny lane from Zavarykina past nos. 1 and 3 to the last house no. 22.

Nos. 4A (31140433) and 5 (427702540) of 1-y Stadionny lane are not described here.

Yandex panoramas of 25 May 2025 (pan:av_s1092n0...r34) and one of April 2026
(p0, the house with the blue roof) show the even side house by house. The odd
side beyond Kamyshlinskaya, the yards and the rear walls follow the
orthophoto, their walls and colours are estimates. Nos. 1 and 3 belong to
tools/photo_gubkina.py, nos. 8A, 10B and the corner of Kamyshlinskaya to
tools/kamyshlinskaya.py.
s - metres from Zavarykina, d - offset, positive on the even side.
"""
import math
import numpy as np
import stadionnaya
from edge_street import Border,cut


class Lane(Border):
    """Front gardens that the pictures show open get no automatic shrubs."""
    views = []
    moving = False

    def _open(self, points):
        """A moved tree does not land at the mouth of Stadionnaya street."""
        hit = super()._open(points)
        if self.moving and len(points)==1:
            x,z = points[0]
            if math.hypot(x+975.,z-235.)<42. or stadionnaya.ROAD._open(points)[0]:return np.array([True])
        return hit

    def trees(self, *args):
        self.moving = True
        try:
            return super().trees(*args)
        finally:
            self.moving = False

    def _gardens(self):
        rows = super()._gardens()
        keep,self.clear_areas = self.clear_areas,self.views
        try:
            shut = self._open([p[:2] for p in rows])
        finally:
            self.clear_areas = keep
        return [p for p,hit in zip(rows,shut) if not hit]


ROAD = Lane([(-951.,228.),(-949.,203.),(-950.,172.),(-958.,141.),(-975.,110.),(-992.,82.),(-1004.,63.),(-1046.,34.),(-1070.,27.),(-1164.,-55.),(-1207.,-93.),(-1257.,-123.)],1092)
ROAD.verge_width = 5.5
SLATE,BROWN = "a09a8c","5a4038"
# id: s, d, width along the lane, depth, eaves, roof, rise, wall, fabric, roof colour, details
ROAD.homes = {
    31136229: (116.7,36.6,14.4,11.8,2.9,"s",3.6,"dedad0","plaster","d2502f",dict(front=3,left=1,right=1,gable="dedad0")),
    31136231: (153.8,27.6,12.4,11.9,2.9,"hip",3.4,"d8d2c4","brickw","b8232b",dict(front=3,stack="b8232b")),
    31136233: (178.4,24.,10.3,16.3,5.3,"d",3.3,"b9552f","brickw","2f7d58",dict(front=2,left=3,right=2,gable="b9552f")),
    # One of the twin houses under the grey roof, the other half is in extra.
    31136234: (180.5,37.2,8.3,14.,6.1,"s",3.,"e6e2d8","plaster","5c6063",dict(front=2,left=2,right=0,cross=(0.,5.2,2.3),gable="e6e2d8",flues=[[-1.8,-.6,1.55,1.9],[2.6,.8,.9,.9]],stack="3f4144")),
    31136235: (216.1,25.2,13.4,10.8,5.4,"hip",2.7,"e3c3b0","plaster","2f7a55",dict(front=3,left=2,right=2,cross=(1.6,4.,1.8),gable="e3c3b0",verge="e8e6e0",flues=[[-4.4,-.8,.9,1.7]],stack="2f7a55",veranda=[0,2.2,5.4,-2.6,"2f7a55","e6e4de"])),
    31140413: (290.9,24.3,10.8,14.9,2.9,"d",2.7,"c9c2b2","planks","9aa09d",dict(front=3,gable="8fb0c4",planks=1)),
    427702521: (288.4,46.6,15.2,14.9,5.4,"hip",4.,"a9502f","brickw","6b3f33",dict(front=4,left=3,right=3,cross=(-3.,5.4,2.4),gable="a9502f")),
    31140414: (326.1,19.6,10.8,12.4,3.,"d",3.4,"e9e6de","plaster","b32c36",dict(front=3,gable="e9e6de",flues=[[2.8,-2.4,.7,1.]],stack="8e2f35")),
    31140415: (342.7,18.8,8.,10.4,2.8,"d",2.5,"c5d5dd","planks","9aa09d",dict(front=3,gable="9dc0d4",planks=1,corner="7fa9c6")),
    31140417: (373.8,19.9,7.2,9.6,2.35,"d",2.6,"e8e8e4","plaster",SLATE,dict(front=3,light=.74,gable="6f9dc6",planks=1,corner="5d93c4",verge="5d93c4")),
    31140419: (397.4,21.1,8.8,15.,2.9,"d",2.8,"d4cdbd","brickw",SLATE,dict(front=2,gable="b9b2a2")),
    427702529: (416.4,19.2,8.8,12.6,3.,"d",3.,"d8d2c2","brickw","8e8570",dict(front=2,gable="d8d2c2",verge="b9b3a5")),
    31140421: (429.,20.6,7.1,16.1,2.8,"d",2.9,"d5cfc1","brickw","8e8570",dict(front=2,gable="d5cfc1",verge="b9b3a5")),
    427702532: (434.6,45.,8.8,6.6,2.6,"s",2.1,"c4b79f","planks","9aa09d",dict(front=2,gable="c4b79f",planks=1)),
    427702533: (446.6,25.7,9.5,9.4,5.4,"hip",1.9,"8f7a52","plaster","5a3a34",dict(front=2,left=2,right=2,cross=(-.4,4.2,1.3),gable="8f7a52",flues=[[-2.6,-1.,.9,1.3],[1.4,-1.6,.8,1.2]],stack="4c3330")),
    427702534: (464.1,22.4,12.3,10.9,5.3,"s",2.6,"d8cfba","brickw","c9cfd0",dict(front=3,left=1,right=1,gable="d8cfba",flues=[[-5.4,-2.6,.45,1.7]],stack="b9bfc0")),
    427702535: (312.1,-26.9,14.2,6.3,2.5,"s",1.9,"a8957c","planks","7a6258",dict(front=2,left=0,right=1,back=1,gable="a8957c",planks=1)),
    # No. 5A of 1-y Stadionny: grey boarded shed among shrubs, panorama s1204p0.
    31140434: (357.9,-25.7,10.1,10.4,2.5,"d",2.7,"8c8a83","planks","9a9f9f",dict(front=0,gable="8c8a83",planks=1,store=1,verge="8a8d8c")),
}
# No. 14 of 2-y Stadionny: pinkish walls under a steep brown roof, panorama
# s1006x0. The sides away from the junction are an estimate.
ROAD.world = {
    427702528: ([-1187.3,-174.1,11.6,10.,.5],2.9,"d",4.7,"cfa79c","stone","5e443f",dict(front=2,left=1,right=2,back=2,gable="9c8583",verge="6a5650")),
}
ROAD.extra = [
    (188.9,37.2,8.3,14.,6.1,"s",3.,"e6e2d8","plaster","5c6063",dict(front=2,left=0,right=2,cross=(0.,5.2,2.3),gable="e6e2d8",flues=[[-2.6,.8,.9,.9],[1.8,-.6,1.55,1.9]],stack="3f4144")),
    # Garages: no. 2 under a red gambrel, 4A of rubble, 6 under brown shingles.
    (135.5,31.6,7.,15.4,2.7,"gambrel",2.7,"e4e0d6","plaster","b3262c",dict(store=1,front=0,left=0,right=0,back=0,gable="e4e0d6",verge="b3262c")),
    (163.6,21.6,6.4,14.,2.8,"d",2.9,"b9ab8f","rubble",BROWN,dict(store=1,front=0,left=0,right=0,back=0,gable=BROWN,verge=BROWN,plain=1)),
    (193.2,15.4,9.4,8.,2.6,"hip",2.3,"b7ab97","stone","8d6b52",dict(store=1,front=0,left=0,right=0,back=0)),
]
# Yard house and dwelling no. 1A in the panorama p0, outlines from the image.
HOUSE = [-926.6,162.,20.,11.4,2.137]
YARD = [-916.2,147.4,16.4,8.2,.588]
BLUE,OCHRE = "356491","b99b7a"
BRICK_1A = [
    dict(rect=HOUSE,lift=1.9,kam=dict(eaves=3.2,roof="s",rise=5.6,wall=OCHRE,fabric="brickw",top=BLUE,front=4,left=1,right=1,back=3,cross=(-5.5,8.9,5.4),aside=-1.25,gable=OCHRE,verge="9fb4c4",stack="8f6a48")),
    dict(rect=YARD,kam=dict(eaves=2.9,roof="s",rise=2.5,wall=OCHRE,fabric="brickw",top=BLUE,front=3,left=0,right=1,back=2,gable=OCHRE,verge="9fb4c4",stack="8f6a48")),
]
ROAD.blocks = [HOUSE,YARD]
ROAD.garages = [
    # s, d of the front, width, depth, height, wall, fabric, door, top, kind, bays
    (202.2,14.2,6.2,10.,2.7,"b9b2a4","brickw","6d787a","9fb0b0","pediment",1),
    (308.6,11.6,6.,10.6,2.8,"dedacf","plaster",BROWN,"6a5046","pediment",1),
    (310.,25.4,5.2,8.,2.4,"8a7360","planks",BROWN,"5d463f","shed",1),(316.2,24.6,6.8,9.4,2.5,"c6c1b4","brickw","8a9292","b9bfbe","shed",1),
    (333.6,12.,4.2,12.,2.4,"9aa7ac","siding_wall","6d787a","8fa6b2","shed",1),
    (351.6,10.6,7.6,15.4,2.4,"8a7256","planks","6b5a46","8b7d68","shed",1),(362.4,7.6,6.4,6.4,2.4,"9fb4b6","siding_wall","6d8a90","8fb0b8","shed",1),
    (407.9,8.6,7.45,7.8,2.8,"d9d3c3","brickw","b5b8b8","6d665c","flat",1),(412.5,7.9,1.7,1.7,2.3,"d9d3c3","brickw","7b8285","b9bfbe","flat",1),
    (436.4,7.8,5.4,7.2,2.6,"d2c9b6","brickw","c3c7c8","9b968b","pediment",1),
    # The garages before nos. 5 and 4A are drawn from tools/yanitskogo.py, CORNER.
]
WEB = ("mesh",1.4,"8d9492","4f5452",2.7)
GATES = [
    # s, d, width, height, leaf, post, style
    (169.5,14.6,4.4,2.35,"4b3a36","b9ab8f","wave"),(172.8,14.1,1.2,2.1,"4b3a36","b9ab8f","wave"),
    (182.4,9.4,3.4,2.1,"55606a","b7ab97","flat"),(185.,9.,1.1,2.1,"55606a","b7ab97","flat"),
    (214.4,8.5,4.4,2.1,"2fa58f","3c8878","arch"),(211.2,8.5,1.1,2.,"2fa58f","3c8878","arch"),
    (445.,10.4,3.8,2.1,"3a3436","6b2a2a","wrought"),(449.4,-9.6,4.2,2.,"2a2a2c","8a4a33","wrought"),(461.4,11.6,3.2,1.4,"2f3032","2f3032","bars"),
]
ROAD.gates = GATES
_at = [g[:1]+(g[2],) for g in GATES if g[1]>0]
LINES = [
    (100.6,131.8,29.6,24.8,"sheet",1.7,"8f2a2c","5e2022",2.5),(140.6,158.6,23.,16.2,"slats",1.5,"c9a36b","8a7a5c",2.6),
    (173.7,181.,13.9,10.4,"rubble",1.95,"4b3a36","b9ab8f",3.),(185.6,199.,9.,8.2,"blocks",2.65,"c3b9a4","b7ab97",3.2),
    (205.6,228.,8.6,8.4,"sheet",1.8,"2e7d5c","7d8482",2.5),(281.4,305.4,12.2,9.6,"sheet",1.8,"2f9e3e","2b6b34",2.5),
    (311.8,331.4,11.4,11.2,"sheet",1.7,"a03a44","6b2a30",2.5),(335.2,347.6,8.,8.,"sheet",1.9,"2a9fa4","24757a",2.5),(355.6,359.,8.,8.,"sheet",1.9,"2a9fa4","24757a",2.5),
    (365.8,384.4,8.,8.,"wire",.9,"565b55","3a3e3a",2.7),(384.4,403.,8.,8.2,"picket",1.4,"6f6353","493e33",2.4),
    (413.8,424.2,8.2,8.,"sheet",1.8,"3a3c42","2b2d31",2.5),(424.2,428.8,8.,8.,"mesh",1.1,"5f7f6a","4f5f55",2.3),(428.8,433.4,8.,8.,"sheet",1.2,"b9bfc0","7f8787",2.5),
    (439.4,456.8,10.4,10.4,"sheet",1.8,"6b2a2a","3b2326",2.5),(456.8,470.4,11.6,11.6,"bars",1.4,"2f3032","2f3032",3.),
]
for line in LINES:
    ROAD.fences += cut(line,_at)
ROAD.fences += [
    (304.,333.,-14.4,-14.8,"sheet",1.6,"c2bfb6","7f7f7a",2.5),(343.,371.,-11.6,-11.8,"wire",1.1,"6d7472","4f5452",2.7),(417.,429.,-7.4,-7.,*WEB),
    *cut((440.6,467.6,-9.6,-9.4,"sheet",1.9,"2a2a2c","9a5238",3.),[(449.4,4.2)]),
]
ROAD.sides = [
    (335.2,8.,20.,"sheet",1.8,"2a9fa4","24757a",2.5),(359.,8.,40.,*WEB),(384.4,8.,40.,*WEB),(405.,17.,40.,*WEB),(424.2,8.,40.,*WEB),(439.4,14.,40.,*WEB),
    (470.4,11.6,34.,*WEB),(228.,8.4,40.,"sheet",1.7,"6d787a","3b4246",2.5),(331.4,27.,40.,*WEB),
    (333.,-14.8,-44.,*WEB),(366.,-14.,-44.,*WEB),(467.6,-9.4,-40.,"sheet",1.8,"3a3c42","2b2d31",2.5),
]
ROAD.lines = [
    # Brick posts and wrought panels with a sagging top before no. 1A.
    ([(-930.9,157.8),(-933.4,156.6),(-938.6,165.4),(-940.4,169.4)],"scallop",1.35,"46637c","a57f68",2.7),
    ([(-940.4,169.4),(-930.,175.8),(-919.6,182.4),(-908.,172.)],*WEB),
]
_q = ROAD.at
ROAD.drives = [(s,d,half,name) for s,d,half,name in [
    (202.2,14.2,2.2,"dirt"),(229.4,40.,1.1,"dirt"),
    (308.6,11.6,2.2,"dirt"),(330.,11.,1.2,"dirt"),(407.4,8.6,2.6,"dirt"),(436.4,7.8,1.9,"dirt"),(445.,10.4,2.6,"stone"),(461.4,11.6,.8,"dirt"),
    (452.6,-9.4,8.6,"stone"),(434.6,-8.8,4.,"stone"),(406.6,-9.,2.,"dirt"),
    # Trodden ways to the wickets and the cars on the grass, panoramas n10-n16.
    (293.,10.,2.4,"dirt"),(300.,9.6,1.6,"dirt"),(322.6,11.,1.3,"dirt"),(341.,8.,1.3,"dirt"),(357.4,8.4,1.6,"dirt"),(376.,8.,.8,"dirt"),(388.,8.,.9,"dirt"),(418.6,8.,1.3,"dirt"),(428.6,8.,1.1,"dirt")]]
ROAD.drives_world = [
    # Worn loop to the garage of no. 2 and the path behind no. 1A.
    (_q(120.,1.),_q(124.4,16.),1.2,"dirt"),(_q(123.6,13.),_q(133.6,23.6),1.7,"dirt"),(_q(139.6,1.),_q(138.4,15.),1.6,"dirt"),(_q(139.4,12.),_q(135.6,24.),2.2,"dirt"),
    (_q(101.,1.),_q(96.4,15.),1.7,"dirt"),(_q(97.4,12.),_q(89.6,25.),1.5,"dirt"),
]
# Worn shoulder of the even side.
ROAD.drives_world += [(_q(s,3.7),_q(s+16.,3.9),.8,"dirt") for s in (286.,318.,336.,372.,392.,412.,428.)]
ROAD.plots = [(7.,13.,-27.,-18.),(17.,30.,-13.6,-12.),(33.,52.,22.,41.),(217.4,227.,2.8,7.6),(188.,197.,3.,7.),(281.4,289.,3.6,9.4),(334.,352.,-42.,-18.),(388.,420.,-44.,-26.),(336.,350.,27.,42.),(366.,382.,28.,42.),(193.,222.,-29.,-13.)]
ROAD.orchard = [(336.,356.,24.,42.),(361.,383.,26.,42.),(386.,404.,28.,42.),(425.,438.,30.,42.),(441.,470.,32.,42.),(305.,332.,-42.,-32.),(368.,386.,-42.,-10.),(388.,428.,-24.,-10.),(100.,128.,43.,52.)]
ROAD.plants = [
    # Big spruces of the panoramas and the crowns beside them.
    (156.8,13.8,2,.76),(341.,13.2,2,.74),(398.4,12.6,2,.88),(392.6,11.2,4,.62),(402.6,13.4,4,.5),
    (101.4,31.,6,1.2),(144.,25.,6,1.),
    # Lilacs, white and mauve, and the shrubs at the fences.
    (338.4,6.2,7,.75),(367.6,11.4,7,1.5),(366.6,13.6,7,1.35),(379.,12.4,7,1.35),(381.4,13.6,9,1.5),(383.6,14.8,6,1.35),(381.8,10.6,9,.7),(361.,11.,9,1.45),(363.4,13.,9,1.3),(374.,10.2,2,.12),(322.,13.6,4,.42),(345.6,11.4,9,1.2),(349.,6.6,9,1.),
    (218.,6.8,9,.32),(220.4,6.4,9,.26),(223.,6.9,9,.34),(226.,6.6,9,.3),(209.,5.6,9,.32),(177.6,8.6,9,.5),
    (297.,8.4,9,.7),(302.,8.2,9,.6),(388.,6.8,9,.9),(394.,6.6,9,.9),(452.,8.4,6,.8),(429.6,10.6,6,.62),
    # The double lime by the paved court of the red-roofed house.
    (441.4,-5.8,3,.8),(442.1,-6.2,3,.78),(445.4,-6.4,9,.6),
    (300.,-10.,9,1.1),
    # The round bush at the end of no. 1, panorama n0.
    (12.,-27.,9,1.25),
    # Shrubs round no. 5A.
    *[(343.6+2.5*i,-13.2-1.1*(i%3),(9,9,7,9)[i%4],(1.15,1.3,1.1,1.05)[i%4]) for i in range(11)],(349.6,-19.6,9,1.2),(350.,-24.,6,1.2),(366.4,-20.,9,1.3),(366.6,-25.,6,1.2),(420.,-10.4,6,1.),(425.,-9.6,6,1.1),
    (474.,14.,4,.4),(478.,19.,4,.55),(484.,24.,4,.5),(476.,26.,6,1.2),(488.,14.,3,.4),(474.,-14.,4,.45),(482.,-20.,3,.42),
]
ROAD.plants_world = [(-935.,158.8,9,.6),(-937.6,163.6,7,.7),(-939.2,167.4,9,.6)]
# Clumps of tall herbs on the lawn of the entrance.
ROAD.plants += [(16.+2.3*i+.7*(i%3),-9.6-3.1*j-.9*((i*2+j)%3),9,.2+.05*((i+2*j)%4)) for j in range(4) for i in range(9-2*j)]+[(4.+2.6*i,-12.-2.2*(i%4),9,.24+.05*(i%3)) for i in range(4)]
ROAD.views = [(364.,383.,7.,15.),(454.,474.,11.,17.),(418.,434.,8.,13.),(108.,126.,24.,33.),(176.,200.,8.,16.)]
# Trees that the pictures do not show: before no. 1 of Stadionnaya, no. 1A, on the lawn of no. 2, at
# the gates of nos. 4-8 and on the verge as far as no. 22.
ROAD.clear_areas = []
for a,b,p,q in ((56.,104.,3.,46.),(104.,136.,3.,33.),(136.,176.,3.,22.),(176.,200.,3.,34.),(200.,300.,3.,13.),(234.,258.,3.,20.),(300.,440.,3.,12.),(440.,490.,3.,16.),(300.,430.,-9.,-3.),(60.,140.,-40.,-6.),(0.,60.,-52.,-5.),(-5.,6.,-54.,-4.)):
    n = math.ceil((b-a)/22.)
    ROAD.clear_areas += [(a+(b-a)*i/n-3.,a+(b-a)*(i+1)/n+3.,p,q) for i in range(n)]
ROAD.guard = math.inf
# Paved drive between the lane, the yard and the garden strip of no. 1A.
MOUTH = [ROAD.at(s,d) for s,d in ((59.,2.),(63.6,5.6),(70.8,14.4),(73.,24.),(80.,33.),(86.,37.),(87.6,27.),(80.,18.6),(72.,10.6),(65.6,2.))]
APRONS = [
    [ROAD.at(s,d) for s,d in q] for q in (
        ((159.4,1.5),(160.4,14.8),(173.8,14.6),(176.6,8.),(177.,1.5)),((179.6,1.5),(180.4,9.6),(186.6,8.9),(199.6,7.9),(201.,1.5)),((211.4,1.5),(212.2,8.6),(216.8,8.6),(217.6,1.5)))
]+[[(-930.8,157.),(-924.6,147.6),(-928.,142.),(-935.,146.),(-936.,152.4)]]
# Stubs of the old drives across the grass.
OLD = [[ROAD.at(s,d) for s,d in ((a,p),(b,p),(b,q),(a,q))] for a,b,p,q in ((296.,384.,3.2,17.),(385.,474.,3.2,17.),(300.,366.,-17.,-3.4),(398.,474.,-17.,-3.4))]
KERB = [ROAD.at(s,d) for s,d in ((71.,15.),(67.6,10.4),(63.6,6.4),(59.4,4.),(55.4,4.),(51.,6.6))]
# Doors that the pictures show on the houses: x, z of the wall, angle, width, height, colour.
def _door(s, d, w, h, c):
    r = ROAD.rect(s,d,w,0.)
    return [r[0],r[1],r[4],w,h,c]


def _wall(rect, x, z, turn, w, h, c):
    a = rect[4]
    return [round(rect[0]+x*math.cos(a)-z*math.sin(a),2),round(rect[1]+x*math.sin(a)+z*math.cos(a),2),round(a+turn,4),w,h,c]


DOORS = [_door(135.5,23.85,3.,2.3,"6e4a35"),_door(163.6,14.6,3.1,2.3,"7a5f48"),_wall(HOUSE,-5.5,HOUSE[3]/2+.5,0.,3.,1.95,"2c55a0"),
         _wall(YARD,-YARD[2]/2,-.4,math.pi/2,2.9,2.2,"2c55a0"),_door(467.4,16.8,3.,2.5,"5a3a34")]
# Lamps of the regular row and the poles of the pictures.
LAMPS = {(-946.44,178.03):(-942.6,186.),(-976.11,101.28):(-953.7,93.3),(-1004.09,70.28):(-992.6,67.),(-1030.76,40.18):(-1023.,41.4),
         (-994.62,91.):None,(-1142.86,-41.64):(-1125.5,-29.8),(-1179.67,-73.98):(-1182.2,-83.4),(-1218.61,-104.55):(-1219.4,-109.4)}
# Poles without a lamp: x, z, height, foot of the strut.
POLES = [[-932.3,152.9,6.7,0.,0.],[-946.,111.,6.7,0.,0.],[-1052.6,26.4,6.7,0.,0.],[-1077.6,5.6,6.7,0.,0.],[-1099.,-11.6,6.7,0.,0.],[-1157.9,-61.6,6.7,0.,0.],[-1202.6,-100.2,6.7,0.,0.]]
WIRES = [(-942.6,186.),(-932.3,152.9),(-946.,111.),(-953.7,93.3),(-992.6,67.),(-1023.,41.4),(-1052.6,26.4),(-1077.6,5.6),(-1099.,-11.6),(-1125.5,-29.8),(-1157.9,-61.6),(-1182.2,-83.4),(-1202.6,-100.2),(-1219.4,-109.4)]


def lamps(rows):
    out = []
    for row in rows:
        near = next((k for k in LAMPS if math.dist(k,row[:2])<1.5),None)
        if near is None:
            out.append(row)
        elif LAMPS[near]:
            out.append([*LAMPS[near],*row[2:]])
    return out


# Dark low shrubs in rows on the lawn of the entrance, panorama n0: two dense
# rows on both sides of the path along Zavarykina 1, single ones before them.
def _beds():
    rng = np.random.default_rng(10924)
    out = []
    for d,step,size in ((10.2,.75,.95),(14.8,.7,1.1),(16.2,.9,1.),(18.6,1.,1.15),(21.,1.1,1.05)):
        last = 40. if d<13. else 20.+(27.-d)/.75
        for s in np.arange(4.,last,step):
            if rng.random()<.16:continue
            out.append([*ROAD.at(float(s+rng.uniform(-.16,.16)),-float(d+rng.uniform(-.2,.2))),round(float(size*rng.uniform(.75,1.2)),2)])
    for s,d in ((6.,5.6),(9.4,7.4),(12.6,6.),(16.,8.2),(20.4,6.8),(24.6,8.),(29.,7.),(33.6,8.4)):
        out.append([*ROAD.at(s,-d),1.2])
    return [[round(float(v),2) for v in q] for q in out]


# Descent to the garage under no. 1A, its floor lies below the lane, panorama p0.
def dip(hgt, x0, z0, step):
    a = HOUSE[4]
    i0,j0 = int((HOUSE[0]-14-x0)/step),int((HOUSE[1]-14-z0)/step)
    for j in range(j0,j0+16):
        for i in range(max(i0,0),i0+16):
            dx,dz = x0+i*step-HOUSE[0],z0+j*step-HOUSE[1]
            u,v = dx*math.cos(a)+dz*math.sin(a)+5.5,-dx*math.sin(a)+dz*math.cos(a)-HOUSE[3]/2-.5
            q = max(abs(u)-1.4,0.)/2.4,max(v-1.6,-v-1.5,0.)/3.4
            k = max(0.,1.-math.hypot(*q))
            hgt[j,i] -= .62*k*k*(3-2*k)


def furniture():
    out = ROAD.set_()
    out["extra"] += BRICK_1A
    out["doors"] = DOORS
    out["beds"] = _beds()
    # Brick gate house with an arched wicket left of the front of no. 1A.
    out["wicket"] = [HOUSE[0],HOUSE[1],HOUSE[4],-10.95,HOUSE[3]/2-.1]
    a,b = (_wall(HOUSE,x,z,0.,0,0,0)[:2] for x,z in ((-11.9,HOUSE[3]/2+.2),(-13.9,HOUSE[3]/2+1.3)))
    out["gates"].append(dict(x=round((a[0]+b[0])/2,2),z=round((a[1]+b[1])/2,2),a=round(math.atan2(b[1]-a[1],b[0]-a[0]),4),w=round(math.dist(a,b),2),h=2.1,c="2b2f38",post="2b2f38",kind="wave"))
    # Lilacs in flower: x, z, size of the bush, tone. White on the right of no.
    # 16 and at no. 8A, mauve on its left.
    white,mauve = "f1efe4","a886b4"
    out["lilacs"] = [[*ROAD.at(379.,12.4),1.35,white],[*ROAD.at(338.4,6.2),.75,white],[-1058.4,9.6,1.5,white],[-1055.8,8.,1.3,white],[*ROAD.at(367.6,11.4),1.5,mauve],[*ROAD.at(366.6,13.6),1.35,mauve]]
    out["poles"] = POLES
    out["wires"] = [[*p,6.78] for p in WIRES]
    # Small open shelter of blue pipes with two hoops before no. 3, panorama r31.
    out["shelter"] = ROAD.rect(108.,-7.,3.4,1.5)
    # Gas main on tall posts over the drives of nos. 20-22.
    out["gas"] = [[*ROAD.at(s,d),h] for s,d,h in ((431.4,7.,.5),(431.4,7.,4.3),(440.,7.2,4.4),(449.,7.6,4.4),(458.,8.6,4.4),(467.,9.4,4.4),(476.,9.6,4.3),(485.,9.6,4.2))]
    out["signs"] = [[*ROAD.at(213.,3.6),round(math.radians(215.),3)]]
    return out


def shapes():
    from kamyshlinskaya import _shape
    return ROAD.shapes()+[_shape(HOUSE),_shape(YARD)]


settle,core_trees,verge = ROAD.settle,ROAD.core_trees,ROAD.verge


def outer_ground(layers, mask):
    np.minimum(layers[0],255-mask(OLD),out=layers[0])
    ROAD.outer_ground(layers,mask)


def ground(paved, stone, dirt, x0, z0):
    from stadionnaya import fill
    ROAD.ground(paved,stone,dirt,x0,z0)
    for area in [MOUTH,*APRONS]:
        fill(area,paved,stone,dirt,x0,z0)


def outer_trees(tr, *args):
    return ROAD.outer_trees(tr,*args,228000-len(tr))
