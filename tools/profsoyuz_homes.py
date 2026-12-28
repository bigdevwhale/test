"""Private houses of Profsoyuznaya and Komsomolskaya, between the shore road and Shkolnaya.

Panoramas of 25 May 2025 show both ends of the two lanes: 838.8,-82 and
868.9,-86.3 on the shore road, 784.1,-262.1 on Shkolnaya at Profsoyuznaya 1 and
8, 894.7,-318.7 and 866.2,-305.1 at Komsomolskaya 13, 991.8,-113.7 at the south
end. Between them the lanes are known from above only: roof shape and colour,
outbuildings and fence lines follow the Yandex satellite picture (undated),
walls, windows and fence colours there are estimates.
s - metres from the start of the lane, d - offset, positive to the right.
"""
import math
import numpy as np
from scipy.spatial import cKDTree
from private_street import Street


class Lane(Street):
    """A short lane between two streets that already have their own planting."""
    lead = 3.

    def _path(self, spare):
        return cKDTree(np.array([self.at(s,0) for s in np.arange(self.lead,self.cum[-1]-3.,1.)]))

    def where(self, x, z):
        rows = [(math.hypot(x-p[0],z-p[1]),s,(x-p[0])*-u[1]+(z-p[1])*u[0]) for s in np.arange(0.,self.cum[-1],.25) for p,u in [self.frame(s)]]
        _,s,d = min(rows)
        return round(float(s),2),round(float(d),2)


# From the shore road up to Shkolnaya; odd numbers on the left, d < 0.
PROF = Lane([(879.14,-87.25),(849.51,-144.78),(790.62,-264.6)],1080)
PROF.lead = 22.
WEST,EAST = -2.045,1.097
PROF.world = {
    # No. 1, seen from Shkolnaya: white plaster, brown roof, brick round the windows.
    525149582: ([782.9,-239.3,13.8,13.7,WEST],3.3,"s",4.7,"e7dfd4","plaster","5a433e",dict(front=2,right=2,cross=(-3.4,6.2,3.6),gable="e7dfd4",verge="4a3632")),
    525149583: ([790.6,-215.2,17.6,15.4,WEST],5.6,"hip",3.5,"d8c6a4","brickw","4c8a5c",dict(front=4,left=2,right=2,cross=(-3.6,6.6,3.1),gable="d8c6a4")),
    525149586: ([808.,-188.2,13.6,13.6,WEST],5.6,"hip",4.1,"c07a58","brickw","aeb7bc",dict(front=3,left=2,right=2,stack="8e8f8e")),
    525149587: ([821.1,-158.6,14.4,17.6,WEST],5.5,"d",3.9,"ac6a4e","brickw","bcc5c9",dict(front=3,left=3,right=3,gable="ac6a4e")),
    # No. 8: two storeys of orange brick, pale blue metal, broad flue boxes.
    527846477: ([810.5,-253.,17.4,12.9,EAST],5.75,"hip",3.3,"b0674e","brickw","9fb7bf",dict(front=4,left=2,right=1,cross=(4.3,7.,3.3),gable="b0674e",stack="9a9fa0",verge="b9c8cc")),
    527846478: ([825.2,-230.4,14.2,15.2,EAST],3.5,"d",5.1,"c0704f","brickw","a7b1b7",dict(front=2,left=3,right=3,gable="c0704f")),
    527846479: ([838.,-201.4,17.6,16.6,EAST],3.5,"s",5.2,"dccbab","brickw","c0c8cb",dict(front=4,left=2,right=2,cross=(4.2,6.6,3.8),gable="dccbab")),
}
# The long pitched shed of no. 5, square to the lane.
PROF.extra = [(*PROF.where(814.8,-174.4),6.2,20.,2.7,"d",1.9,"b08a6c","brickw","c0c3c4",dict(front=1,left=2,right=0,back=0,gable="b08a6c"))]
CLAY,GREY = "7a4034","a9674c"
PROF.fences = [
    (83.,104.,-5.4,-5.4,"sheet",1.7,"754436",GREY,3.1),
    (114.6,136.6,-5.4,-5.4,"sheet",1.6,"6d776b","4d554c",2.5),
    (140.4,164.,-5.4,-5.4,"sheet",1.7,"4f6a55","36493a",2.5),
    (168.4,190.4,-5.4,-5.4,"bars",1.5,"2c2725","9a5a45",2.9),
    (100.,117.,5.2,5.2,"sheet",1.5,"858f81","5f675d",2.5),
    (121.4,136.4,5.2,5.2,"sheet",1.5,"858f81","5f675d",2.5),
    (142.6,147.,5.2,5.2,"sheet",1.6,"a4a9a7","6f7472",2.5),
    (151.,165.,5.2,5.2,"sheet",1.6,"a4a9a7","6f7472",2.5),
    (165.,184.,5.2,5.2,"sheet",1.35,"cfd2cf","aeb2b0",2.1),
    (187.6,193.8,5.2,5.2,"sheet",1.35,"cfd2cf","aeb2b0",2.1),
]
PROF.sides = [
    (138.6,-5.4,-30.,"sheet",1.6,"6d776b","4d554c",2.5),
    (166.,-5.4,-28.,"sheet",1.7,"4f6a55","36493a",2.5),
    (137.4,5.2,34.,"sheet",1.5,"858f81","5f675d",2.5),
    (165.,5.2,32.,"sheet",1.6,"a4a9a7","6f7472",2.5),
]
PROF.lines = [
    # Dark railing on a low base between brick posts, along Shkolnaya at no. 1.
    ([PROF.at(190.4,-5.4),(778.6,-247.6),(765.8,-241.)],"bars",1.5,"2c2725","9a5a45",2.9),
    # Green sheets of no. 8 along Shkolnaya.
    ([PROF.at(193.8,5.2),(808.,-267.6),(818.6,-272.9)],"sheet",1.35,"5e7466","45564b",2.5),
]
PROF.gates = [
    (105.6,-5.4,3.,1.9,"754436",GREY,"flat"),(138.5,-5.4,3.6,1.9,"4f6a55","36493a","flat"),
    (166.2,-5.4,4.2,1.9,"3a2f2b","9a5a45","flat"),
    (119.2,5.2,4.2,1.8,"858f81","5f675d","flat"),(149.,5.2,3.8,1.8,"a4a9a7","6f7472","flat"),(185.8,5.2,3.4,1.5,"cfd2cf","aeb2b0","flat"),
]
PROF.garages = [(139.6,5.4,3.8,5.6,2.5,"8d9a90","steel_wall","4b7f76","4aa595","shed",1)]
PROF.drives = [(105.6,-5.6,1.5,"dirt"),(138.5,-5.6,1.7,"dirt"),(166.2,-5.6,2.,"stone"),(119.2,5.4,2.,"stone"),(139.6,5.6,1.8,"dirt"),(149.,5.4,1.8,"dirt"),(185.8,5.4,1.6,"stone")]
PROF.plants = [(112.,-9.,6,.6),(132.,-10.,7,.7),(146.,-9.4,6,.62),(108.,10.,6,.7),(112.,17.,6,.8),(133.,11.5,5,.6),(170.,8.6,7,.5)]
# Two tall spruces on the lawn in front of no. 1, bushes at no. 8.
PROF.plants_world = [(785.6,-256.6,2,.64),(777.6,-252.4,2,.58),(803.6,-262.2,9,1.),(808.4,-264.,7,.9)]
PROF.plots = [(100.,112.,20.,32.),(141.,150.,28.,36.),(120.,132.,-34.,-27.)]

# From Shkolnaya down to the shore road; odd numbers on the right, d > 0.
KOMS = Lane([(890.81,-314.64),(949.8,-196.42),(980.7,-141.7)],1049)
LEFT,RIGHT = 1.11,-2.03
KOMS.verge_width = 7.
KOMS.world = {
    # No. 13: pale lilac walls, light gable over the front, blue-green hip behind.
    527846485: ([881.5,-290.5,15.8,15.,RIGHT],5.75,"hip",3.3,"cfcbd6","plaster","2c7a6c",dict(crosstop="cfd5d8",front=3,left=2,right=2,cross=(3.8,6.6,3.3),gable="dcdce2",porch=1,verge="2f7f76")),
    527846484: ([896.5,-265.6,14.4,12.,RIGHT],5.3,"s",3.3,"bd7a70","brickw","a5504d",dict(front=3,left=2,right=2,cross=(-3.8,6.2,2.9),gable="bd7a70",stack="6a3434")),
    527846483: ([907.6,-239.,19.,14.4,RIGHT],3.6,"s",4.9,"d6cdbd","brickw","ad5552",dict(front=4,left=2,right=2,cross=(-.6,8.,4.),gable="d6cdbd",stack="7a4040")),
    771857413: ([876.8,-244.2,16.2,9.5,-.46],3.,"s",2.7,"c39c80","brickw","b65f5c",dict(front=3,back=1,gable="c39c80")),
    527846498: ([934.8,-264.9,18.6,13.,LEFT],3.5,"s",4.7,"b8775a","brickw","5e4a47",dict(front=4,left=2,right=2,cross=(4.4,6.4,3.4),gable="b8775a")),
    771857411: ([951.7,-282.3,14.6,13.2,LEFT],5.5,"hip",3.6,"d6cbb8","brickw","b9c4ca",dict(front=3,left=2,right=2)),
    528051206: ([955.3,-153.6,12.3,13.8,-2.],3.4,"d",4.3,"b87b5d","brickw","c0c8cb",dict(front=2,left=3,right=2,gable="b87b5d")),
    771857414: ([982.9,-169.5,18.4,9.5,-.53],3.1,"s",3.,"d3c7b2","brickw","b1bcc2",dict(front=4,back=2,gable="d3c7b2")),
}
# Long red-roofed outbuilding behind Shkolnaya 47.
KOMS.extra = [(*KOMS.where(925.4,-288.6),7.2,26.,3.,"d",2.4,"944c3a","brickw","b4473f",dict(front=0,left=4,right=1,back=0,gable="944c3a"))]
TAN = "a68e70"
KOMS.fences = [
    (7.,18.6,5.,5.,"stone_sheet",1.6,TAN,"a98e6f",2.3),(22.4,32.6,5.,5.,"stone_sheet",1.6,TAN,"a98e6f",2.3),
    (37.4,57.,5.2,5.2,"sheet",1.6,"6d4a42","4c332d",2.5),
    (62.,91.,5.2,5.2,"sheet",1.6,"7a443c","543029",2.5),
    (20.,31.4,-4.6,-4.6,"bars",1.4,"4c3029","9b5b46",3.),
    (41.6,60.,-4.8,-4.8,"sheet",1.5,"6a5750","ddd8cb",2.4),(64.4,82.6,-4.8,-4.8,"sheet",1.5,"6a5750","ddd8cb",2.4),
    (86.4,100.4,-4.8,-4.8,"picket",1.3,"77695a","54493f",2.4),
    (158.6,166.,5.,5.,"sheet",1.6,"5c625f","434846",2.5),(170.,182.6,5.,5.,"sheet",1.6,"5c625f","434846",2.5),
    (158.4,164.,-5.4,-5.4,"sheet",1.6,"765246","523a32",2.5),
]
KOMS.sides = [
    (33.8,5.,24.,"stone_sheet",1.6,TAN,"a98e6f",2.3),(59.4,5.2,27.,"sheet",1.6,"6d4a42","4c332d",2.5),
    (91.,5.2,32.,"sheet",1.6,"7a443c","543029",2.5),(84.5,-6.4,-30.,"picket",1.3,"77695a","54493f",2.4),
    (182.6,5.,22.,"sheet",1.6,"5c625f","434846",2.5),
]
KOMS.gates = [
    (20.5,5.,3.6,2.1,"2f8074","a98e6f","arch"),(35.4,5.1,3.4,1.9,"6d4a42","4c332d","flat"),(59.6,5.2,4.,1.9,"7a443c","543029","flat"),
    (62.2,-4.8,4.2,1.9,"5a4a45","ddd8cb","flat"),(84.5,-4.8,3.4,1.6,"77695a","54493f","flat"),(168.,5.,3.8,1.8,"5c625f","434846","flat"),
]
KOMS.garages = [(35.6,-5.2,5.4,7.,2.6,"944c3a","brickw","5a3b33","b4473f","shed",1),(92.6,-7.,5.6,8.,2.6,"9d8b76","brickw","6a5446","8d7a70","shed",1)]
KOMS.awnings = [(29.,9.4,7.,5.,2.5,"d5dcda"),(56.,9.,6.,5.,2.5,"cdd5d4")]
KOMS.drives = [(20.5,5.2,1.8,"stone"),(35.4,5.2,1.6,"dirt"),(59.6,5.4,1.9,"stone"),(35.6,-5.4,2.4,"stone"),(62.2,-5.,2.,"stone"),(84.5,-5.,1.6,"dirt"),(92.6,-7.2,2.4,"dirt"),(168.,5.2,1.8,"dirt")]
KOMS.plants = [(13.,8.4,7,.6),(26.,8.,2,.4),(50.,8.8,6,.6),(70.,8.4,7,.6),(86.,12.,6,.7),(46.,-10.,6,.75),(74.,-8.8,7,.7),(96.,-15.,6,.8),(104.,-22.,6,.8),(176.,9.,7,.8),(180.,14.,6,.7)]
KOMS.plots = [(86.,92.,16.,27.),(70.,82.,-36.,-28.),(98.,106.,-32.,-24.)]

LANES = (PROF,KOMS)


def revise(bl):
    """After sovetskaya_homes.revise."""
    for lane in LANES:
        lane.revise(bl)


def furniture():
    return dict(profsoyuz=PROF.furniture(),komsomol=KOMS.furniture())


def surfaces(paved, stone, dirt, x0, z0):
    for lane in LANES:
        lane.surfaces(paved,stone,dirt,x0,z0)
    # The survey line stops short of the shore road; from above and in the
    # panorama at 991.8,-113.7 the asphalt runs on and widens into it.
    line = np.array([(980.7,-141.7),(985.6,-133.),(989.6,-119.5)])
    half = (2.9,3.2,5.4)
    i,j = int(970-x0),int(-150-z0)
    cut = np.s_[j:j+36,i:i+32]
    zz,xx = np.mgrid[cut]
    q = np.stack((xx+x0+.5,zz+z0+.5),-1)
    k = np.zeros(xx.shape)
    for a,b,u,w in zip(line,line[1:],half,half[1:]):
        t = np.clip(((q-a)@(b-a))/((b-a)@(b-a)),0,1)
        away = np.hypot(*np.moveaxis(q-a-(b-a)*t[...,None],-1,0))
        k = np.maximum(k,np.clip(u+(w-u)*t-away+.5,0,1))
    paved[cut] = np.maximum(paved[cut],k)
    dirt[cut] *= 1-k
    stone[cut] *= 1-k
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
