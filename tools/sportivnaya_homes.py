"""Private houses of Sportivnaya, Promyslovaya and Pobedy lane, Shkolnaya to the shore road.

Panoramas of 25 May 2025 show the ends only: 976.7,-359.5 (Sportivnaya from
Shkolnaya), 1083.1,-136.8 (its south end), 1060.9,-402.8 (Promyslovaya 14, the
red garages, the white house 12), 1192.1,-188.4 (its south end), 1196.5,-467.9.
Everything between follows the undated Yandex satellite picture: roof shape and
colour, sheds, fence lines. Walls, windows and fence colours there are estimates.
s - metres from the start of the lane, d - offset, positive to the right.
"""
import numpy as np
from profsoyuz_homes import Lane

SPORT = Lane([(976.4,-359.5),(1036.,-240.8),(1062.3,-187.9),(1088.5,-136.1)],1090)
EAST,WEST = 1.11,-2.03
SPORT.verge_width = 7.
SPORT.world = {
    527846503: ([988.2,-303.6,12.4,11.8,WEST],3.4,"hip",3.6,"b9a78f","brickw","8d8478",dict(front=3,left=2,right=2)),
    527846502: ([1000.6,-284.4,12.3,15.2,WEST],3.3,"d",4.6,"c7b096","brickw","bb4a50",dict(front=2,left=3,right=3,gable="c7b096",stack="7d3a38")),
    528049903: ([1013.7,-319.9,18.1,8.,EAST],3.1,"s",3.,"a9a294","brickw","6f756f",dict(front=4,left=1,right=1,gable="8d8778")),
    528049902: ([1027.,-292.,12.,8.5,EAST],2.9,"s",2.9,"8f8a78","planks","8b8f85",dict(front=3,left=1,right=2,gable="8f8a78")),
    528049962: ([1071.9,-204.4,11.3,13.8,EAST],3.2,"d",4.,"d3cbb8","brickw","3d7fc0",dict(front=2,left=3,right=2,gable="d3cbb8")),
    528049963: ([1100.6,-219.8,26.,12.4,2.66],3.3,"s",3.4,"d8d2c2","plaster","cfd5d7",dict(front=5,left=2,right=2,back=3,gable="d8d2c2")),
}
SPORT.extra = [
    (*SPORT.where(1009.6,-272.4),4.2,10.,2.4,"d",1.3,"8c4a42","brickw","b8454a",dict(front=0,left=1,right=1,back=0,gable="8c4a42")),
    (*SPORT.where(1004.4,-326.6),6.6,6.8,2.6,"s",1.5,"cfcfca","steel_wall","e2e4e4",dict(front=0,left=1,right=0,back=0,gable="cfcfca")),
]
PROM = Lane([(1069.2,-407.6),(1129.8,-289.1),(1177.5,-206.2),(1195.,-187.1)],1078)
PROM.verge_width = 7.
PROM.world = {
    527846509: ([1071.5,-349.6,11.,14.2,WEST],3.4,"d",4.3,"c9bfa6","brickw","5f9f66",dict(front=2,left=3,right=2,gable="c9bfa6")),
    528049904: ([1085.6,-335.,12.6,15.8,WEST],3.5,"d",4.6,"b9785c","brickw","5aa264",dict(front=2,left=3,right=3,gable="b9785c",stack="5a4038")),
    # White low house behind an orange picket fence.
    528049905: ([1090.2,-398.4,15.6,10.4,EAST],3.,"hip",2.7,"e6e4dc","plaster","c3c9cb",dict(front=4,left=0,right=0,gable="dcdcd6")),
    528049913: ([1110.4,-360.2,12.,11.6,EAST],5.7,"hip",2.8,"e4e3de","plaster","858d94",dict(front=3,left=2,right=3)),
    528049958: ([1134.2,-239.6,16.3,18.4,WEST],5.4,"d",4.4,"cfc7b7","brickw","aebcc6",dict(front=3,left=3,right=3,gable="cfc7b7")),
}
# Picket fence round the corner garden, greenhouse and white tunnel in it.
PROM.lines = [([(1086.73, -408.56),(1078.64, -402.32)],"picket",1.25,"4f3526","3d291e",2.4)]
PROM.tunnels = [(16.2,-30.,6.4,3.),(12.4,-28.,5.,1.8)]
PROM.extra = [(*PROM.where(1122.4,-350.2),10.,11.4,4.9,"d",4.4,"c9b69a","brickw","83716a",dict(front=2,left=2,right=2,back=1,gable="8c6a58"))]
POB = Lane([(1161.2,-453.4),(1218.9,-335.)],1115)
POB.verge_width = 5.
# Rutted earth with grass, seen at 1169.2,-459.4.
POB.lanes = [([POB.at(3.,0.),POB.at(64.,0.),POB.at(129.,0.)],2.1,"ground")]
POB.lines = [([(1170.71, -450.16),POB.at(5.5,-4.2),POB.at(14.,-4.2)],"sheet",1.7,"5e2a28","8b8983",3.1)]
# Garden house under a pale pink pyramid at no. 8.
POB.extra = [(12.5,-14.3,3.6,3.6,2.2,"hip",1.9,"5a342e","planks","d9a8a6",dict(front=0,left=0,right=0,back=0))]
POB.world = {
    528049908: ([1163.4,-398.8,17.4,10.4,WEST],5.3,"hip",3.2,"b98a70","brickw","85776f",dict(front=4,left=2,right=2)),
    528049909: ([1184.9,-383.2,10.4,12.,WEST],3.4,"d",4.2,"d8d3c8","brickw","a8353a",dict(front=2,left=2,right=2,gable="d8d3c8")),
    528049917: ([1186.6,-424.6,9.8,8.6,EAST],3.2,"d",4.,"d5d0c2","brickw","6f6a68",dict(front=2,left=1,right=2,gable="4f4644")),
    528049918: ([1200.4,-401.8,12.4,12.8,EAST],5.2,"d",3.8,"a9583f","brickw","b7c0c5",dict(front=3,left=2,right=2,gable="e0e0da")),
}
# Fences. Seen: the orange pickets and the red garage doors of Promyslovaya 14,
# white posts at Sportivnaya 4. The rest are estimates on lines seen from above.
BROWN,GREY,GREEN = "6a4a40","7b8284","4d6a58"
SPORT.fences = [
    (28.,44.,5.,5.,"sheet",1.6,BROWN,"4c332d",2.5),(47.4,62.,5.,5.,"sheet",1.6,BROWN,"4c332d",2.5),
    (64.,86.,5.,5.,"sheet",1.6,"7a3f3c","d9d3c6",2.6),(97.4,103.,5.,5.,"sheet",1.6,"7a3f3c","d9d3c6",2.6),
    (30.,38.,-4.8,-4.8,"picket",1.3,"7d7364","5a5246",2.4),(47.,70.,-4.8,-4.8,"picket",1.3,"7d7364","5a5246",2.4),
    (73.6,100.,-4.8,-4.8,"picket",1.3,"6f7a63","55604c",2.4),
    (158.,172.,-4.8,-4.8,"sheet",1.5,GREY,"dfe0dc",2.6),(176.,189.,-4.8,-4.8,"sheet",1.5,GREY,"dfe0dc",2.6),
]
SPORT.gates = [(45.7,5.,3.4,1.8,BROWN,"4c332d","flat"),(63.,5.,1.8,1.8,"7a3f3c","d9d3c6","flat"),(71.8,-4.8,3.4,1.5,"7d7364","5a5246","flat"),(174.,-4.8,3.8,1.8,GREY,"dfe0dc","flat")]
SPORT.sides = [(62.6,5.,26.,"sheet",1.6,BROWN,"4c332d",2.5),(72.,-6.,-28.,"picket",1.3,"7d7364","5a5246",2.4),(158.,-4.8,-28.,"sheet",1.5,GREY,"dfe0dc",2.6)]
SPORT.drives = [(45.7,5.2,1.8,"stone"),(71.8,-5.,1.6,"dirt"),(92.,5.2,2.2,"stone"),(174.,-5.,1.9,"dirt")]
SPORT.plants = [(36.,9.,6,.6),(66.,8.4,7,.6),(88.,-9.,6,.7),(96.,-12.,7,.7),(108.,8.,9,.7),(164.,-9.,6,.6),(170.,-12.,7,.7)]
SPORT.plots = [(98.,110.,-30.,-20.),(90.,98.,-24.,-16.),(84.,92.,20.,30.)]
PROM.fences = [
    (9.,29.,-6.,-5.6,"picket",1.25,"b8743f","8f5a32",2.4),
    (44.,51.,-5.4,-5.4,"sheet",1.7,GREY,"d5d2c8",2.6),(55.,68.,-5.4,-5.4,"sheet",1.7,"80675b","cbb9a0",2.6),(72.4,90.,-5.4,-5.4,"sheet",1.7,"80675b","cbb9a0",2.6),
    (33.,45.,5.4,5.4,"sheet",1.6,GREEN,"3c5446",2.5),(49.,60.,5.4,5.4,"sheet",1.6,GREEN,"3c5446",2.5),
    (62.,72.,5.4,5.4,"sheet",1.6,"8a5a44","5d3c2e",2.5),(76.,100.,5.4,5.4,"sheet",1.6,"8a5a44","5d3c2e",2.5),
    (164.,176.,5.4,5.4,"sheet",1.7,GREY,"d5d2c8",2.6),(180.4,194.,5.4,5.4,"sheet",1.7,GREY,"d5d2c8",2.6),
]
PROM.gates = [(53.,-5.4,3.8,1.9,GREY,"d5d2c8","flat"),(70.2,-5.4,4.2,1.9,"80675b","cbb9a0","flat"),(47.,5.4,3.8,1.8,GREEN,"3c5446","flat"),(74.,5.4,3.8,1.8,"8a5a44","5d3c2e","flat"),(178.2,5.4,4.2,1.9,GREY,"d5d2c8","flat")]
PROM.garages = [(36.6,-5.6,7.6,6.4,2.6,"d6d1c4","brickw","a4322c","9aa1a4","shed",2)]
PROM.drives = [(36.6,-5.8,3.6,"stone"),(53.,-5.6,1.9,"stone"),(70.2,-5.6,2.1,"stone"),(47.,5.6,1.8,"dirt"),(74.,5.6,1.8,"dirt"),(178.2,5.6,2.,"stone")]
PROM.plants = [(12.,-9.,7,.6),(31.,8.,6,.6),(58.,8.6,6,.6),(84.,9.,7,.7),(96.,10.,6,.7),(88.,-9.,9,.7),(170.,9.,6,.6),(200.,9.,7,.8)]
PROM.plots = [(84.,96.,20.,30.),(26.,40.,-34.,-24.)]
POB.fences = [
    (14.,30.,-4.2,-4.2,"sheet",1.7,"5e2a28","8b8983",3.1),(33.6,44.,-4.2,-4.2,"sheet",1.7,BROWN,"4c332d",2.5),
    (48.,56.,-4.2,-4.2,"sheet",1.7,"7c4438","b86a4c",2.6),(60.,72.,-4.2,-4.2,"sheet",1.7,"7c4438","b86a4c",2.6),
    (30.,62.,4.2,4.2,"sheet",1.6,GREY,"5c6264",2.5),(66.,86.,3.6,3.6,"picket",1.3,"7d7364","5a5246",2.4),
]
POB.gates = [(31.8,-4.2,3.2,1.8,BROWN,"4c332d","flat"),(58.,-4.2,3.6,1.8,"7c4438","b86a4c","flat"),(64.,4.,3.4,1.7,GREY,"5c6264","flat")]
POB.drives = [(31.8,-4.4,1.6,"dirt"),(58.,-4.4,1.8,"stone"),(64.,4.2,1.7,"dirt")]
POB.plants = [(24.,-8.,6,.6),(46.,-8.,7,.6),(80.,-9.,6,.7),(90.,8.,7,.7),(40.,9.,6,.6)]
POB.plots = [(20.,30.,18.,28.)]
LANES = (SPORT,PROM,POB)


def revise(bl):
    """After sovetskaya_homes.revise."""
    for lane in LANES:
        lane.revise(bl)


def furniture():
    return dict(sportivnaya=SPORT.furniture(),promyslovaya=PROM.furniture(),pobedy=POB.furniture())


def surfaces(paved, stone, dirt, x0, z0):
    for lane in LANES:
        lane.surfaces(paved,stone,dirt,x0,z0)
    dirt[:] = np.minimum(dirt,1.)


def trees(tr, *rest):
    for lane in LANES:
        tr = lane.trees(tr,*rest)
    return tr


def verge(rows, clear, near, height):
    """Rows of highways.py keep six values."""
    for lane in LANES:
        rows = [p if len(p)==6 else (p[0],height(complex(p[0],p[1]))-.122,*p[1:]) for p in lane.verge(rows,clear,near)]
    return rows
