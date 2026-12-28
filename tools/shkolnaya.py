"""Private houses of Shkolnaya street between school no. 8 and the shore road.

Measured against street panoramas of May (see data/src/street_sources.json,
keys pan:av_s1104*). Everything is laid out in the frame of the carriageway:
s - metres from the bend above the school, d - offset from the centre line,
positive uphill. House outlines keep the mapped centre, fence lines are read
off the pictures by projecting this frame on them (error up to 2 m).
"""
import math
import numpy as np
from scipy.spatial import cKDTree

AXIS = np.array([[1463.7,-230.61],[1428.16,-292.17],[1397.37,-345.51],[1353.15,-417.93],
                 [1282.13,-442.02],[1190.06,-470.39],[1161.2,-453.38],[1069.15,-407.64],
                 [976.44,-359.51],[890.81,-314.64],[790.62,-264.6],[726.72,-230.5],
                 [643.49,-186.82],[686.95,-87.06],[691.79,-77.51]])
CUM = np.r_[0,np.cumsum(np.linalg.norm(np.diff(AXIS,axis=0),axis=1))]


def frame(s):
    i = int(np.clip(np.searchsorted(CUM,s)-1,0,len(AXIS)-2))
    u = (AXIS[i+1]-AXIS[i])/(CUM[i+1]-CUM[i])
    return AXIS[i]+u*(s-CUM[i]), u


def at(s, d):
    p, u = frame(s)
    if 211.<s<CUM[3]:
        # The yard of no. 14 runs straight on past the bend in the road.
        u = (AXIS[4]-AXIS[3])/(CUM[4]-CUM[3])
        p = AXIS[3]+u*(s-CUM[3])
    return round(float(p[0]-u[1]*d),2), round(float(p[1]+u[0]*d),2)


# id: s, d, width along the street, depth, eaves, roof, rise, wall, fabric,
# roof colour, details. "s" ridge runs along the street, "d" towards it.
# front/back/left/right are window columns per storey, left and right as seen
# from the carriageway.
HOMES = {
    528049937: (117,-20.8,12.2,10.4,3.,"d",3.5,"b8a98d","brickw","a4a8a8",dict(front=2,gable="85735f",planks=1)),
    304480701: (528,25.4,30.,12.4,3.35,"s",2.9,"e3d9bf","plaster","b9bfc0",dict(front=7,cross=(-4.2,6.8,3.5),gable="e6dcc2",cafe=1)),
    528049936: (122,19.6,10.6,10.2,5.75,"hip",3.1,"b9935c","brickw","84343d",dict(front=3,trim="c9b48c")),
    528049935: (140,23.4,13.2,9.6,4.6,"s",3.3,"d3cfc4","brickw","5b403b",dict(front=3,cross=(0,4.9,2.9),gable="dedcd4")),
    528049930: (149.5,-19.6,10.8,12.2,3.05,"d",4.1,"c4b896","brickw","b4b9b9",dict(front=2,gable="6a4238",planks=1)),
    528049934: (175,20.6,12.4,10.4,3.1,"s",2.7,"c6c0b2","plaster","5f4038",dict(front=3,gable="8a6c5a")),
    528049929: (182.5,-19.4,11.2,11.4,3.05,"d",3.9,"cfd0cb","siding_wall","b5babb",dict(front=2,gable="dfe0da")),
    528049924: (228.6,17.,19.2,9.8,2.95,"s",2.75,"e0cc8f","plaster","5b3634",dict(front=6,share=.38,halves=("e7e3da","plaster","b4babb"))),
    528049928: (229,-17.4,12.8,12.4,2.95,"d",3.55,"96543f","brickw","aab0b0",dict(front=2,gable="969a94",band="5f717d")),
    528049916: (351,-17.2,12.6,11.6,3.05,"tier",4.3,"bfa984","brickw","4c4546",dict(front=3,skirt="9b8478")),
    528049923: (361,27.6,11.4,13.2,4.4,"d",3.7,"b7653f","brickw","a14a45",dict(front=2,gable="b7653f",verge="e8e6dc")),
    528049914: (397,-19.2,13.4,10.8,3.05,"s",3.5,"b2603f","brickw","8d4a43",dict(front=3,left=1,right=1,gable="e6e8e4")),
    528049907: (436,-18.2,14.8,11.2,3.05,"s",3.3,"a88068","brickw","7a463c",dict(front=3,left=0,gable="9c7a66",vents=(-1,4))),
    528049906: (468,-18.,12.2,11.8,4.35,"d",3.7,"c6bda4","brickw","ab3b3e",dict(front=2,gable="c6bda4",stack="a53a3a",verge="deddd4")),
    527846508: (546,-16.6,12.8,11.6,4.,"s",6.,"e3e3dc","siding_wall","9c989b",dict(front=2,gable="e3e3dc",stack="35383a",long=1)),
    527846494: (567,23.4,13.,12.6,5.7,"d",3.1,"ad5a3a","brickw","70504b",dict(front=3,gable="ad5a3a",verge="e2e1d9",porch=1)),
    527846507: (582.5,-17.9,13.4,9.8,3.05,"s",2.9,"dac8a3","plaster","b1b7b8",dict(front=3,cross=(-2.7,5.2,2.1),gable="d6d5cd")),
    527846493: (599.5,21.6,11.7,9.8,3.15,"s",4.35,"e8e2cc","siding_wall","338765",dict(front=2,gable="e8e2cc")),
    527846506: (614.5,-17.2,12.4,11.2,2.95,"s",4.7,"bb573b","brickw","7e4b3b",dict(front=3,gable="bb573b",verge="7e4b3b",tall=1)),
    527846504: (643,-15.9,14.2,9.4,2.95,"s",2.45,"c9a4a0","plaster","72514e",dict(front=4,gable="c9a4a0")),
    527846492: (644,19.9,25.,9.6,3.05,"s",2.7,"a59c90","brickw","8b867c",dict(front=7,gable="ddd8cb")),
    527846505: (672,-17.6,13.8,12.2,5.6,"d",3.5,"cfcab6","siding_wall","355b53",dict(front=2,gable="cfcab6",stack="2d3b39",porch=1,skirt="355b53",verge="355b53")),
    527846491: (705,20.4,18.,9.6,3.05,"s",2.75,"5592a0","planks","a9b3b7",dict(front=5,gable="5592a0")),
    527846497: (714,-16.6,12.8,11.2,6.1,"hip",2.55,"7d463a","brickw","b8483c",dict(verge="a5392e",front=0,back=3,left=1,right=2,stack="a83230",wide=1)),
    527846489: (744,23.,12.8,10.2,5.95,"hip",2.4,"c5a872","brickw","6d4c43",dict(front=4,cross=(2.6,3.5,2.7),gable="c5a872",quoins="d9ceb0",verge="e4dcc6")),
    527846486: (775.5,-18.2,12.2,12.,3.05,"gambrel",4.9,"dcdeda","siding_wall","c4c8c8",dict(front=1,gable="dcdeda",strip=4)),
    527846488: (785,20.2,36.4,9.6,3.05,"s",2.75,"a9a195","brickw","a9b0b1",dict(front=9,patch=(4.6,9.4,"c45a35"),gable="a9a195")),
    527846487: (822,19.4,13.6,11.4,3.05,"s",2.9,"c9bba0","brickw","8c989d",dict(front=3,gable="c0b6a4")),
    525149579: (857.5,17.8,15.6,9.4,3.1,"s",3.35,"8e5141","brickw","865849",dict(front=4,gable="6d4a40",verge="5d423a")),
    525149578: (878.2,21.4,12.6,14.4,6.2,"d",4.9,"bd8149","brickw","5d443b",dict(front=2,strips=1,gable="bd8149",verge="4c3730")),
    525149577: (920,20.4,11.2,12.4,6.05,"s",4.1,"bb9c62","brickw","2f764a",dict(front=3,gable="bb9c62",verge="2f764a",low="a87252")),
    525149576: (954,17.9,24.4,10.,2.95,"s",3.,"d0c9ba","brickw","ab4147",dict(front=7,gable="d0c9ba")),
    525149572: (960,-17.6,13.2,11.8,5.75,"s",2.9,"a9523b","brickw","4b8a51",dict(front=3,cross=(-2.6,5.6,3.),gable="a9523b",verge="4b8a51")),
    525149571: (982,-16.4,12.4,9.8,5.75,"s",2.45,"ebdfbd","plaster","6b4c46",dict(front=3,gable="ebdfbd",quoins="7d5340",verge="e8e4d6")),
    525149575: (983.5,20.7,12.4,10.8,2.95,"s",3.1,"dbd8cd","plaster","6b4a45",dict(front=3,gable="dbd8cd")),
    525149573: (1083,-28.,14.2,10.6,5.7,"s",3.,"b4563c","brickw","b93f3c",dict(front=3,cross=(-3.4,7.2,3.8),gable="b4563c",verge="d8cfc0",stack="a83230")),
    525149570: (1101,-24.6,11.2,14.6,5.65,"d",3.7,"a34e38","brickw","2f8a68",dict(front=2,gable="a34e38",verge="2f8a68")),
    525149567: (0,0,0,0,3.25,"s",3.5,"a54e37","brickw","36997a",dict(front=5,gable="93432f",verge="36997a",keep=1)),
}
# A new house next to the mapped older roof of no. 12.
EXTRA = [(193.5,20.,10.6,9.2,3.35,"hip",2.35,"cbae7d","brickw","603d37",dict(front=2,tower=(-5.4,4.4,8.4,5.3),bay=2.7,trim="e2d5b5")),
         # Older half of no. 44 under grey slate, to the left of the brick gable.
         (892.6,19.6,14.6,9.6,2.95,"s",3.,"c3b295","brickw","8d8b84",dict(front=3,gable="a79c88"))]

# s0, s1, d0, d1, kind, height, panel colour, post colour, post spacing.
# Kinds: sheet, picket, bars, brick, mesh. A gap in the line is a gate below.
FENCES = [
    (108,127,-13.2,-13.2,"sheet",1.45,"4a3130","3b2a2a",2.6),
    (137.8,146.6,9.4,9.4,"sheet",1.85,"b0302e","8c2a29",2.5),
    (142.5,157,-12.4,-12.2,"picket",1.15,"3d3431","342c2a",2.4),
    (174.5,190.5,-12.,-12.,"picket",1.25,"3f5871","374a5c",2.4),
    (180.4,204.6,9.6,9.8,"brick",1.72,"d0b482","d8cba9",3.6),
    (198.2,217,-8.8,-8.8,"sheet",1.45,"43322f","9d5038",3.1),
    (221,240,-8.8,-9.,"sheet",1.45,"43322f","9d5038",3.1),
    (232.6,240.,8.7,8.7,"sheet",1.3,"a83230","86302c",2.5),
    (336.5,341.6,-8.6,-8.6,"sheet",1.75,"382723","2e2220",2.5),
    (345.6,364.,-8.6,-8.6,"sheet",1.7,"382723","2e2220",2.5),
    (346.,354.6,13.6,13.8,"sheet",1.75,"8a2f2f","75292a",2.5),
    (359.4,369.,14.,13.8,"sheet",1.75,"8a2f2f","75292a",2.5),
    (374.,384.6,-9.6,-9.6,"sheet",1.7,"4a2c2a","372423",2.5),
    (393.1,415.8,-9.6,-7.6,"sheet",1.7,"5e2a28","8b8983",3.1),
    (427.,444.6,-8.2,-8.2,"picket",1.25,"77776c","5f5f57",2.6),
    (479.8,495.5,-8.8,-8.8,"sheet",1.35,"6b3029","5a2925",2.6),(496.,509.,-8.,-7.,"picket",1.25,"4f3526","3d291e",2.4),
    (538.4,558.,-9.,-9.,"sheet",1.65,"203a2d","1c3026",2.6),
    (531.6,552.4,11.3,11.3,"panel",1.15,"e6e5de","37332f",2.4),
    (516.,527.6,11.3,11.5,"panel",1.15,"e6e5de","37332f",2.4),
    (531.,553.,7.6,7.6,"kerb",.55,"b39a78","b39a78",3.6),
    (97.6,108.4,10.4,10.6,"sheet",1.3,"2f8763","c9cdc8",2.6),
    (555.6,565.2,10.2,10.2,"stone",1.35,"a4735f","b09a7c",3.),
    (568.8,580.8,10.2,10.2,"stone",1.35,"a4735f","b09a7c",3.),
    (558.,585.6,-9.,-9.,"sheet",1.65,"203a2d","1c3026",2.6),
    (589.4,591.6,-9.,-9.,"sheet",1.65,"203a2d","1c3026",2.6),
    (589.8,601.4,11.,11.,"mesh",1.3,"274f40","77a088",2.1),
    (602.8,608.,11.,11.,"mesh",1.3,"274f40","77a088",2.1),
    (606.4,621.8,-9.4,-9.4,"sheet",1.45,"41302e","342725",2.6),
    (637.8,650.4,-9.,-9.,"picket",1.1,"2f2c2b","2f2c2b",2.4),
    (630.,652.4,10.8,10.4,"picket",1.1,"57746c","4b645d",2.4),
    (665.8,674.4,-9.2,-9.2,"brick",1.75,"b08152","b08152",3.),(674.4,692.6,-9.2,-7.6,"panel",1.95,"8f7556","6a6e70",2.5),
    (749.,752.8,-7.8,-7.8,"mesh",1.7,"7c8284","565c5e",2.),(754.2,767.,-7.8,-7.8,"sheet",1.75,"2f383c","3a4246",2.5),
    (695.6,717.,10.6,10.4,"sheet",1.7,"4c332f","3d2a28",2.6),
    (705.6,721.4,-8.6,-8.6,"bars",1.25,"2a2826","9d5038",2.5),
    (739.4,748.4,11.2,11.2,"bars",1.7,"2a2826","c9b993",3.4),
    (769.,778.4,-9.4,-9.4,"picket",1.1,"6f7270","5e6160",2.4),
    (814.,832.,10.6,10.6,"picket",1.2,"5b5148","4b433c",2.4),
    (847.4,866.6,8.2,8.2,"sheet",1.5,"4b332e","9a4c37",2.9),
    (879.6,897.,9.2,9.2,"picket",1.45,"3f322d","9b6349",3.2),
    (910.,914.4,10.2,10.2,"sheet",1.75,"25733f","b9b3a4",3.),
    (918.8,930.,10.2,10.4,"sheet",1.75,"25733f","b9b3a4",3.),
    (943.2,965.,9.2,9.2,"picket",1.15,"4a413b","a9a59b",3.1),
    (953.8,961.6,-9.2,-9.2,"sheet",1.55,"46332d","a5694c",3.),
    (965.6,973.,-9.2,-9.2,"sheet",1.55,"46332d","a5694c",3.),
    (974.4,990.4,-9.2,-9.4,"sheet",1.65,"4b332e","cbb589",3.2),
    (977.6,994.4,11.6,11.8,"sheet",1.6,"4d302b","402926",2.6),
    (1018.,1034.6,-10.,-10.,"sheet",1.65,"4b332e","cbb589",3.2),
    (1074.8,1079.4,-15.,-15.,"brick",1.7,"a34e38","a34e38",3.),
    (1083.6,1091.6,-15.,-15.,"brick",1.7,"a34e38","a34e38",3.),
    (1093.,1103.6,-13.6,-13.6,"sheet",1.65,"2c7a62","9d5038",3.),
]
# Garden sides, following the lanes: s, d from, d to, kind, height, colours.
SIDES = [
    (142.5,-12.4,-24.5,"picket",1.15,"3d3431","342c2a",2.4),
    (198.2,-8.8,-19.,"sheet",1.4,"43322f","9d5038",3.1),
    (538.4,-9.,-26.,"sheet",1.6,"203a2d","1c3026",2.6),
    (621.8,-9.4,-27.,"sheet",1.4,"41302e","342725",2.6),
    (692.6,-7.6,-24.,"bars",1.3,"3a3a38","4a4a46",2.5),
    (721.4,-8.6,-20.,"bars",1.25,"2a2826","9d5038",2.5),
    (847.4,8.2,19.,"sheet",1.5,"4b332e","9a4c37",2.9),
    (994.4,11.8,28.,"sheet",1.6,"4d302b","402926",2.6),
    (204.6,9.8,20.,"brick",1.72,"d0b482","d8cba9",3.6),
]
# s, d, opening, height, leaf colour, post colour, arched head, plain or wrought
GATES = [
    (117.4,11.2,3.9,2.5,"4a302c","c9b48c","portal"),
    (219,-8.8,3.4,1.6,"43322f","9d5038","arch"),
    (343.6,-8.6,3.6,1.9,"2f2422","2e2220","arch"),
    (357,14.,4.3,1.9,"8f2c2e","75292a","flat"),
    (372.,-9.6,3.4,1.8,"4a2c2a","372423","arch"),
    (529.6,11.3,3.4,1.15,"8d5f43","37332f","bars"),
    (567,10.2,3.2,1.5,"3b2f2a","b09a7c","bars"),
    (587.5,-9.,3.4,1.9,"1f3b2d","1c3026","arch"),
    (657.6,10.4,4.5,1.75,"4c8d8a","427773","flat"),
    (663.9,-9.2,3.4,2.2,"292724","b08152","wrought"),
    (693.2,10.7,4.4,1.7,"4c332f","9d5038","flat"),
    (751.2,11.2,4.6,1.9,"2a2826","c9b993","wrought"),
    (784.2,-9.4,4.1,2.2,"bcae83","8c928f","flat"),
    (753.5,-7.8,1.3,1.9,"6b7274","4a5254","flat"),
    (781.,-9.4,1.4,1.9,"4a7a99","60737c","flat"),
    (868.6,8.2,3.4,1.75,"4b332e","9a4c37","flat"),
    (916.6,10.2,4.,2.1,"25733f","b9b3a4","arch"),
    (940.8,9.2,1.4,2.,"39667f","a9a59b","wrought"),
    (963.6,-9.2,3.7,1.8,"c9bf9e","a5694c","flat"),
    (1036.6,-10.,3.6,1.9,"4b332e","cbb589","arch"),
    (1016.,-10.,3.6,1.9,"4b332e","cbb589","arch"),
    (1081.5,-15.,3.8,1.9,"74372d","a34e38","arch"),
    (1105.6,-13.6,3.6,2.1,"2c7a62","9d5038","canopy"),
]
# s, d of the front, width, depth, height, wall, fabric, door, roof, kind, bays
GARAGES = [
    (133.9,9.6,6.4,7.2,2.6,"d5d2c8","brickw","b0302e","a5352f","pediment",1),
    (194.,-13.2,4.6,6.,2.5,"b7a98a","brickw","5a3a32","8b8982","flat",1),
    (215.4,12.2,5.8,6.4,2.45,"94694c","planks","73402f","ddd9cf","shed",1),
    (459.6,-10.4,3.6,6.,2.55,"dcdad0","plaster","663231","cfcfc8","flat",1),
    (594.2,-8.8,5.,6.8,2.75,"b48883","plaster","40302e","3d3837","flat",1),
    (601.8,-8.8,8.4,6.8,2.75,"b0573c","brickw","45322c","3d3837","flat",1),
    (635.8,-9.,3.8,2.1,2.55,"c9a4a0","plaster","5a2b2b","6b4c49","flat",1),
    (654.,-8.9,3.6,6.6,2.7,"b4b79b","plaster","b9c29c","4a4a48","flat",1),
    (659.,-8.9,6.2,6.6,3.05,"bd9d69","brickw","4a322b","3c4648","flat",1),
    (686.8,12.4,5.6,7.,2.7,"b56a43","brickw","5a4034","6a4b43","pediment",1),
    (757.6,11.4,6.6,7.2,2.75,"c5a872","brickw","4a342e","6d4c43","pediment",1),
    (789.4,-9.6,6.2,6.2,2.7,"b3a78f","brickw","6b98b4","6f7476","flat",1),
    (874.6,9.4,7.2,4.6,2.55,"8a5a43","brickw","5d3f32","b9bfc0","barrel",1),
    (936.6,9.4,5.4,6.4,2.75,"b8a27c","brickw","2c4f9c","8b9499","flat",1),
]
# Gas main: s, d, height above ground. The high spans cross lanes and drives.
PIPES = [
    [(128,8.7,.0),(128,8.7,3.05),(147,8.5,3.05),(147,8.5,2.),(160,8.8,2.)],
    [(212,8.1,.0),(212,8.1,2.),(243,7.8,2.05)],
    [(345,12.6,2.1),(353.6,12.7,2.1),(353.6,12.7,4.2),(361,12.8,4.2),(361,12.8,2.1),(371,12.9,2.1)],
    [(536.4,-14.,.0),(536.4,-14.,2.),(536.4,-8.2,2.05),(585.,-8.2,2.15),(585.,-8.2,3.55),(605.8,-7.9,3.55),(605.8,-7.9,2.6),(622.4,-8.4,2.1),(622.4,-8.4,4.05),(632.3,-8.2,4.05),(632.3,-8.2,2.45),(663.,-8.1,2.45),(663.,-8.1,2.35),(681,-8.4,2.35),(692.4,-7.2,2.3),(704.6,-7.8,2.1)],
    [(589,10.1,2.15),(614,10.,2.15)],
    [(633,9.7,2.2),(662,9.5,2.25)],
    [(683.5,9.8,2.9),(690.,9.7,2.9),(690.,9.7,2.15),(718,9.6,2.05)],
    [(705,-7.9,2.05),(722.4,-7.9,2.05),(722.4,-7.9,4.15),(731.,-8.1,4.15),(731.,-8.1,2.05),(738,-8.4,2.05)],
    [(738,10.3,3.6),(768,10.2,3.6)],
    [(833,9.5,4.),(845.4,7.4,4.),(845.4,7.4,2.1),(869.6,7.3,2.1),(869.6,7.3,3.3),(881.,7.9,3.3),(881.,7.9,2.1),(900,8.4,2.1)],
    [(909,9.2,3.35),(919.6,9.2,3.35),(919.6,9.2,2.1),(934,8.7,2.1),(934,8.7,2.95),(941.6,8.5,2.95),(941.6,8.5,2.1),(966,8.4,2.1)],
]
# Bushes and trees seen along the frontages. Kinds: 2 spruce, 3 linden,
# 4 maple, 5 rowan, 6 apple, 7 lilac, 9 hazel.
PLANTS = [
    *[(s,6.4,9,.27+.02*(j%3)) for j,s in enumerate(np.arange(99.,112.6,1.25))],(111.2,8.6,4,.7),(108.6,8.9,5,.62),
    *[(s,-11.5+.7*math.sin(s),[7,9,5][int(s)%3],.92+.07*(int(s*3)%4)) for s in np.arange(107.,127.,2.)],
    (143.6,-10.3,7,.71),(146.8,-10.,9,.6),(152.6,-10.6,7,.74),(155.6,-10.4,7,.66),(172.,-10.,9,.9),(168.4,-10.6,7,.95),(178.6,-10.4,9,.47),
    *[(s,7.6,2,.17+.02*(j%3)) for j,s in enumerate((182.4,186.6,190.8,195.2,199.6))],
    (234.4,7.1,2,.33),(238.,7.3,2,.3),(230.6,7.4,5,.42),
    (347.,-7.2,7,.55),(350.4,-7.,6,.55),(353.6,-7.2,6,.6),(357.2,-7.1,9,.5),(362.8,-7.,2,.3),
    (349.6,9.6,4,.72),(352.6,10.2,7,.7),(341.2,11.,4,.86),(345.,8.6,7,.75),(355.4,11.2,4,.62),(361.8,10.6,7,.95),(365.6,10.8,9,1.),
    (380.4,-7.4,7,1.12),(383.8,-7.9,6,.86),(397.,-7.4,7,.8),(401.4,-7.6,9,.6),
    *[(s,-6.6-.5*math.cos(s),[7,9,6,7][int(s)%4],.64+.06*(int(s*5)%4)) for s in np.arange(427.,453.,2.9)],
    (474.8,-9.4,2,1.16),(470.6,-7.9,9,.66),(478.8,-7.4,7,.66),(486.,-11.,6,.55),(491.,-11.4,6,.52),
    (547.4,-7.6,9,.76),(551.,-10.4,6,.45),(540.6,-7.2,7,.6),(560.6,-11.6,6,.62),(577.,-11.4,5,.56),
    (514.4,13.6,2,1.),(536.4,13.8,2,1.05),(541.6,14.,2,.96),(545.6,13.6,3,.72),(512.,12.6,3,.75),
    *[(s,7.7,4 if j%3 else 3,.63+.05*(j%3)) for j,s in enumerate((556.6,561.4,565.8,571.,576.4))],
    (601.6,8.3,3,.6),(608.6,8.6,3,.64),(594.8,9.7,7,.36),
    (639.8,-7.4,7,.38),(645.6,-7.3,2,.33),(648.4,-10.6,6,.5),
    (648.6,8.7,7,.62),(645.,8.8,9,.6),(640.4,12.,2,.62),(664.4,8.8,7,.74),(667.6,9.4,9,.72),(670.8,9.2,7,.68),
    # Two whitewashed saplings, two rowans, then wild shrubs (921.3,-332.2).
    (683.4,-5.6,5,.42),(686.2,-5.5,5,.42),(689.8,-5.4,5,.62),(692.4,-5.6,5,.6),(696.4,-8.8,9,1.05),(699.8,-9.4,7,1.),(703.4,-9.,6,.72),
    (708.6,-9.9,7,.52),(705.6,8.4,7,.4),
    (742.6,9.2,7,.6),(745.4,9.,7,.52),(748.6,13.1,6,.46),(753.,13.1,7,.35),
    (767.4,-6.8,2,.6),(764.8,-8.4,2,.54),(771.6,-11.4,6,.44),
    *[(s,9.3+.9*math.sin(s*1.7),[7,9,7,5][int(s)%4],.92+.07*(int(s*7)%4)) for s in np.arange(767.6,804.,2.3)],
    *[(s,8.1+.7*math.sin(s*2.1),[9,4,7,4][int(s)%4],.98+.08*(int(s*3)%4)-.42*(int(s)%4%2)) for s in np.arange(808.,833.,2.1)],
    (850.6,6.7,7,.22),(854.4,6.8,7,.21),(858.8,6.6,7,.23),(863.,6.8,7,.2),
    (888.6,7.6,7,.42),(893.4,11.4,6,.55),(897.4,11.6,6,.6),
    (924.6,8.6,0,.62),(927.6,8.8,0,.5),(912.2,8.4,5,.52),(921.2,8.6,7,.42),
    (945.6,10.8,7,.55),(949.8,10.7,6,.5),(954.4,10.7,7,.5),(958.8,10.8,6,.55),(941.8,7.9,7,.36),
    (956.4,-7.5,5,.72),(959.4,-7.6,4,.62),(967.6,-7.4,5,.82),(971.6,-7.6,5,.7),
    (985.6,14.,3,1.12),(1021.,-8.,5,.52),(1025.4,-8.,5,.46),(1029.6,-8.,5,.5),(1033.8,-8.1,5,.45),(1040.8,-8.6,4,.82),(1045.6,-8.8,4,.78),
    (1072.4,-13.,4,.6),(1077.,-13.2,2,.62),(1086.4,-12.6,7,.6),(1089.6,-12.2,7,.52),(1095.6,-11.8,4,.76),(1100.2,-11.8,4,.64),(1103.4,-10.6,2,.22),
]
# No. 69 stands round the corner, on the shore road. World metres.
CORNER = [(714.2,-93.),(715.8,-87.6),(720.4,-84.2),(726.5,-83.8),(731.,-82.9),(738.,-82.2)]
CORNER_TREES = [(711.2,-84.6,2,.98),(713.6,-83.2,7,.95),(727.6,-81.3,2,.84),(716.8,-83.4,9,.5),(719.,-89.6,6,.7),(733.,-87.4,2,.5)]
# Gravel or asphalt between a gate and the carriageway: s, d, half width, surface
DRIVES = [(524.2,11.4,4.6,"paved"),(117.4,11.2,1.7,"stone"),(133.9,9.6,2.3,"dirt"),(141.4,9.4,1.4,"dirt"),(194.,-13.2,1.9,"dirt"),
          (219,-8.8,1.5,"dirt"),(214.6,11.8,2.4,"dirt"),(343.6,-8.6,1.5,"stone"),(357,14.,2.2,"stone"),
          (372.,-9.6,1.5,"dirt"),(459.6,-10.4,1.6,"dirt"),(567,10.2,1.2,"stone"),(587.5,-9.,1.4,"dirt"),
          (597.8,-8.8,5.2,"paved"),(657.6,10.4,1.8,"dirt"),(659.4,-9.,6.2,"paved"),(686.8,12.4,2.3,"dirt"),
          (754.,11.2,6.4,"paved"),(785.6,-9.6,4.6,"dirt"),(874.6,9.4,3.,"stone"),(916.6,10.2,1.8,"paved"),
          (936.6,9.4,2.4,"paved"),(963.6,-9.2,1.9,"dirt"),(1016.,-10.,1.8,"stone"),(1036.6,-10.,1.7,"stone"),
          (1081.5,-15.,3.6,"paved"),(1105.6,-13.6,1.9,"stone")]


def _rect(s, d, w, depth):
    _, u = frame(218. if 211.<s<218. else s)
    a = math.atan2(u[1],u[0])
    if d>0:
        a += math.pi if a<=0 else -math.pi
    x, z = at(s,d)
    return [x,z,w,depth,round(a,4)]


def _spec(row):
    s,d,w,depth,eaves,roof,rise,wall,fabric,top,more = row
    return dict(eaves=eaves,roof=roof,rise=rise,wall=wall,fabric=fabric,top=top,**more)


def revise(bl):
    """Set outlines and shapes before the ground is levelled for the houses."""
    left = set(HOMES)
    for b in bl:
        row = HOMES.get(b["id"])
        if row is None:
            continue
        left.discard(b["id"])
        spec = _spec(row)
        if not spec.pop("keep",0):
            b["rect"] = _rect(*row[:4])
        b.update(poly=[],kind="cottage" if row[4]>4.8 else "house",lv=2 if row[4]>4.8 else 1,
                 roof=row[9],hip=row[5]=="hip",shk=spec)
        b.setdefault("survey",{}).update(wall=row[7],roof=row[9],shape="hip" if row[5]=="hip" else "gable")
    if left:
        raise ValueError(("Shkolnaya outlines missing",sorted(left)))


def _line(s0, s1, d0, d1):
    n = max(1,math.ceil(abs(s1-s0)/6.))
    bends = [c for c in CUM if min(s0,s1)<c<max(s0,s1)]
    k = sorted({*np.linspace(s0,s1,n+1).round(2).tolist(),*[round(float(c),2) for c in bends]},reverse=s1<s0)
    return [at(s,d0+(d1-d0)*(s-s0)/(s1-s0)) for s in k]


def furniture():
    """Everything the game builds outside the house walls, in world metres."""
    fences = [dict(p=_line(a,b,d0,d1),kind=k,h=h,c=c,post=q,gap=g) for a,b,d0,d1,k,h,c,q,g in FENCES]
    for s,d0,d1,k,h,c,q,g in SIDES:
        n = math.ceil(abs(d1-d0)/6.)
        fences.append(dict(p=[at(s,d) for d in np.linspace(d0,d1,n+1)],kind=k,h=h,c=c,post=q,gap=g))
    fences.append(dict(p=[list(q) for q in CORNER],kind="sheet",h=1.65,c="2f9b7a",post="9d5038",gap=3.1))
    gates = []
    for s,d,w,h,c,q,style in GATES:
        r = _rect(s,d,w,0.)
        gates.append(dict(x=r[0],z=r[1],a=r[4],w=w,h=h,c=c,post=q,kind=style))
    boxes = []
    for s,d,w,depth,h,wall,fabric,door,top,kind,bays in GARAGES:
        r = _rect(s,d+math.copysign(depth*.5,d),w,depth)
        boxes.append(dict(rect=r,h=h,wall=wall,fabric=fabric,door=door,top=top,kind=kind,bays=bays))
    pipes = [[[*at(s,d),h] for s,d,h in row] for row in PIPES]
    extra = [dict(rect=_rect(*row[:4]),shk=_spec(row)) for row in EXTRA]
    well = _rect(991.4,9.,2.4,2.4)
    return dict(fences=fences,gates=gates,garages=boxes,pipes=pipes,extra=extra,well=well,figure=[*at(531.4,5.)])


def surfaces(paved, stone, dirt, x0, z0):
    layer = dict(paved=paved,stone=stone,dirt=dirt)
    for s,d,half,name in DRIVES:
        p,u = frame(s)
        n = np.array([-u[1],u[0]])*math.copysign(1.,d)
        length = abs(d)
        c = p+n*length*.5
        r = int(length+half+4)
        i,j = int(c[0]-x0),int(c[1]-z0)
        cut = np.s_[max(j-r,0):j+r,max(i-r,0):i+r]
        zz,xx = np.mgrid[cut]
        q = np.stack((xx+x0-p[0],zz+z0-p[1]),-1)
        along,across = q@n,abs(q@u)
        value = np.clip(half+.5-across,0,1)*np.clip(length+.4-along,0,1)*np.clip(along-2.,0,1)
        value *= {"dirt":.86,"stone":.93,"paved":1.}[name]
        for key,m in layer.items():
            if key!=name:
                m[cut] *= 1-value*(1. if name!="dirt" else .55)
        layer[name][cut] = np.maximum(layer[name][cut],value)


def _solid():
    """Sample points of everything a trunk must not stand in, with a radius."""
    rows = []
    def path(points,r):
        for a,b in zip(points,points[1:]):
            n = max(1,math.ceil(math.dist(a[:2],b[:2])/.7))
            rows.extend((a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n,r) for i in range(n+1))
    f = furniture()
    for item in f["fences"]:
        path(item["p"],.85)
    for item in f["pipes"]:
        path(item,.75)
    for s,d,half,_ in DRIVES:
        for v in np.arange(-half,half+.1,.8):
            path([at(s+v,0),at(s+v,d+math.copysign(1.5,d))],1.1)
    for x,z,w,d,a in [_rect(*r[:4]) for r in HOMES.values() if r[2]]+[g["rect"] for g in f["garages"]]+[e["rect"] for e in f["extra"]]:
        c,q = math.cos(a),math.sin(a)
        for u in np.linspace(-w/2,w/2,max(2,int(w/1.4))):
            for v in np.linspace(-d/2,d/2,max(2,int(d/1.4))):
                rows.append((x+u*c-v*q,z+u*q+v*c,1.9))
    return np.array(rows)


def trees(tr, ht, way, bm, x0, z0):
    """Trees keep their row and kind. Those in the way move to the gardens."""
    solid = _solid()
    index = cKDTree(solid[:,:2])
    def blocked(x,z,slack=0.):
        near = index.query_ball_point((x,z),2.4)
        return any(math.hypot(solid[k,0]-x,solid[k,1]-z)<solid[k,2]+slack for k in near)
    rng = np.random.default_rng(1104)
    axis = cKDTree(np.array([at(s,0) for s in np.arange(100.,1112.,1.)]))
    dist,_ = axis.query(tr[:,[0,2]])
    plants = [(*at(s,d),k,size) for s,d,k,size in PLANTS]+CORNER_TREES
    planted = cKDTree(np.array([p[:2] for p in plants]))
    count = 0
    taken = cKDTree(tr[:,[0,2]])
    fresh = []
    for i in np.flatnonzero(dist<34.):
        x,_,z,kind = tr[i,:4]
        # Large lawn trees in front of a fence hide the houses in the game
        # only. Panoramas show the ones listed in PLANTS there.
        verge = dist[i]<9.5
        if not (verge or blocked(x,z) or planted.query((x,z))[0]<2.2):
            continue
        for attempt in range(5000):
            r = 14.+attempt*.006
            u,v = x+rng.uniform(-r,r),z+rng.uniform(-r,r)
            if not 16.<axis.query((u,v))[0]<46. or blocked(u,v,1.2):continue
            if way[int(v-z0),int(u-x0)]>.12 or bm[max(int(v-z0)-3,0):int(v-z0)+4,max(int(u-x0)-3,0):int(u-x0)+4].max()>.1:continue
            if taken.query((u,v))[0]<3. or any(math.dist((u,v),q)<3. for q in fresh):continue
            tr[i,0],tr[i,2],tr[i,1] = u,v,float(ht(u,v))-.12
            fresh.append((u,v))
            count += 1
            break
        else:
            raise ValueError(("no garden for a tree",x,z))
    rows = [(x,float(ht(x,z))-.1,z,k,size,rng.uniform(0,6.283)) for x,z,k,size in plants]
    print("Shkolnaya:",count,"trees moved,",len(rows),"planted")
    return np.vstack((tr,np.array(rows))).astype("<f4")


def verge(rows, clear, near):
    """Regular roadside trees do not exist here. Same rows, moved to gardens.

    clear(q) tells a free lawn, near(q) the distance to the nearest house."""
    axis = cKDTree(np.array([at(s,0) for s in np.arange(96.,1112.,1.)]))
    solid = _solid()
    index = cKDTree(solid[:,:2])
    rng = np.random.default_rng(1105)
    fresh = []
    out = []
    for row in rows:
        x,z = row[0],row[2]
        r,_ = axis.query((x,z))
        if r>14.:
            out.append(row)
            continue
        for _ in range(4000):
            q = x+rng.uniform(-44,44),z+rng.uniform(-44,44)
            if not 17.<axis.query(q)[0]<44. or index.query(q)[0]<3.4:continue
            if not clear(complex(*q)) or near(q)<3.6:continue
            if any(math.dist(q,o)<4.2 for o in fresh):continue
            fresh.append(q)
            out.append((q[0],q[1],*row[3:]))
            break
        else:
            raise ValueError(("no garden for a roadside tree",x,z))
    print("Shkolnaya: roadside trees moved",len(fresh))
    return out
