"""Private houses on the west side of Stepnaya and along Stepnoy lane. The
flats, shops and schools of the other side belong to tools/photo_stepnaya.py,
the two plots at the corner of Lermontova to tools/photo_lermontova.py.

Yandex panoramas of 26 May 2025 (pan:av_s1093*, av_s1094*) and one of October
2025 (av_s1094p1, no. 13 of the lane) show the plots named in the comments.
The others follow the orthophoto: outline, colour of the roof and lot lines,
their walls, windows and fences are estimates.
s - metres along the axis, d - offset, positive to the right of the travel.
"""
import math
import numpy as np
from edge_street import cut
from murzina_yards import East


STEP = East([(-1090.59,1093.01),(-1086.29,1199.57),(-1082.76,1257.12),(-1077.92,1346.06),(-1074.,1418.26),(-1073.01,1443.81),(-1064.16,1687.5),(-1064.8,1894.97)],1093)
LANE = East([(-1090.59,1093.01),(-1385.19,1102.41)],1094)
PARTS = (STEP,LANE)


def fix(x, z):
    """The picture lies 0-4 m west and 3 m south of the axes and panoramas."""
    return round(x+float(np.interp(z,[1100.,1450.,1550.,1640.,1700.],[3.5,4.2,3.,1.5,0.])),2),round(z-3.,2)


def H(ident, x, z, *rest, **more):
    STEP.house(ident,*fix(x,z),*rest,**more)


def L(ident, x, z, *rest, **more):
    """The west end of the lane bends away from its axis."""
    LANE.house(ident,x+3.5,z-float(np.interp(x,[-1340.,-1300.],[4.8,3.4])),*rest,**more)


def G(x, z, *rest, road=STEP):
    road.garage(*fix(x,z),*rest)


GREY,BROWN,SLATE = "9aa4a8","5b4038","a3a69f"
# Width along the street (north to south), depth, eaves, roof, rise, wall, fabric, roof colour.
# No. 2: small blue wooden house behind the green fence, panorama n20.
H(31135197,-1110.,1177.4,9.6,11.,2.7,"d",2.6,"4c93b8","planks","b4bcbd",front=2,left=1,right=1,gable="4c93b8",planks=1,corner="dfe6e8",verge="dfe6e8")
# The orange brick house with a gable to the street, panorama n20.
H(-200265,-1115.4,1151.,15.2,14.4,5.3,"d",3.7,"c25a30","brickw","6b4640",front=3,left=3,right=3,gable="c25a30",verge="8a4a38",flues=[[-3.4,1.6,1.2,1.3]],stack="5a3d38")
H(-200264,-1107.4,1132.6,11.8,14.2,3.1,"d",3.2,"c2a07c","brickw","5a4644",front=3,gable="c2a07c")
H(-200259,-1110.6,1110.6,14.8,15.,3.2,"d",4.2,"cdbfa6","brickw","a8283a",front=3,left=3,right=3,gable="cdbfa6",verge="7d2430")
H(-200266,-1119.6,1166.6,6.6,14.6,2.7,"d",2.2,"b9b2a2","brickw","b9b2ac",front=1,gable="b9b2a2")
H(-200267,-1121.6,1191.8,10.,14.6,3.,"d",3.1,"b99b78","brickw","5e4a46",front=2,gable="b99b78")
# No. 4: teal roof before the corner of Suvorova.
H(31135177,-1108.6,1213.8,12.,12.4,3.,"d",3.4,"d6d0c2","brickw","2b9070",front=3,gable="2b9070",planks=1,verge="d6d8d2")
# No. 6: white house, its long slope of grey sheets with a yellow chimney, panorama r51.
H(-200268,-1108.6,1252.8,16.4,12.8,3.,"s",4.3,"e8e6de","plaster","b3b8b9",front=3,left=2,right=2,gable="ecebe4",verge="d9dbd8",flues=[[2.2,-.4,.85,.8]],stack="b0823f",veranda=[-1,2.2,6.4,1.4,"b3b8b9","9a7c5c"])
# No. 10: green boarded gable over pale brick, white annexe on the right, panorama r35.
H(-200269,-1106.4,1274.4,10.2,11.6,2.75,"d",2.35,"b8a48c","brickw","a2a8a8",front=3,left=1,right=0,gable="1d6a4c",planks=1,plain=1,verge="1d6a4c")
STEP.extra.append((*STEP.near(*fix(-1108.2,1267.)),4.,7.4,2.6,"s",.9,"e6e5df","plaster","a9adab",dict(front=1,left=0,right=0,back=0,gable="e6e5df",plain=1)))
# No. 12: pale roof behind the two limes, panorama r37.
H(31135178,-1104.6,1301.2,9.8,11.,2.9,"d",2.8,"d5cfc0","brickw","d4d6d2",front=2,gable="b9b7ae")
# No. 16: long house of ochre brick, its right part and the garage under brown tiles, panorama r38.
H(31135179,-1105.,1346.6,18.6,13.6,3.1,"s",3.9,"c48e58","brickw","a9afae",front=5,left=2,right=0,gable="e9e8e2",verge="e4e4de",flues=[[.6,1.8,1.25,1.1]],stack="70808a")
H(31135180,-1105.6,1333.8,7.2,12.2,3.4,"s",3.4,"c48e58","brickw","5c3a34",front=1,left=0,right=0,back=1,gable="e9e8e2",verge="e4e4de",plain=1,door=[1.5,"4a2c22"])
STEP.extra.append((*STEP.near(*fix(-1103.6,1326.)),8.4,10.6,2.95,"hip",2.1,"c48e58","brickw","5c3a34",dict(front=0,left=0,right=0,back=0,shutter=[.5,3.,2.35,"2c292a"],verge="4c302c")))
# No. 22: cream boards under a blue roof, panorama r44.
H(-200288,-1104.6,1371.8,10.,15.4,3.,"d",3.1,"e6dfc2","siding_wall","3b4f9e",front=2,gable="e6dfc2",verge="e8e6dc")
H(-200290,-1101.8,1457.7,12.6,12.8,3.,"s",3.2,"ab9a86","brickw","5f4a42",front=4,gable="ab9a86")
# Wooden house with carved windows, and no. 36 with a brick arch, panorama p1.
H(None,-1097.4,1504.3,7.6,9.6,2.7,"d",2.7,"73452f","planks","8a8c86",front=2,left=1,right=2,gable="7f8b91",planks=1,verge="6d7a80",corner="7f4c34")
H(-200291,-1104.4,1514.4,8.6,16.6,2.7,"d",2.3,"8f6c4a","brickw","8d9390",front=2,gable="97754f",planks=1,verge="c29a45")
H(-200292,-1094.8,1543.8,11.4,12.4,2.8,"d",2.6,"a3987a","brickw","6f675b",front=3,gable="8d7f6a")
H(None,-1092.6,1557.2,8.4,9.6,2.8,"d",2.6,"a8937a","planks","b5a184",front=2,gable="a8937a",planks=1)
H(-200293,-1090.8,1573.2,9.8,12.2,3.,"d",3.,"dad6cb","siding_wall","c3cfd6",front=2,gable="dad6cb")
H(1489430099,-1096.6,1597.6,8.8,15.2,3.,"d",2.4,"c9bda4","brickw","c9cac3",front=2,gable="c9bda4")
H(-200294,-1095.6,1621.8,11.,18.4,3.1,"d",3.1,"c6b293","brickw","8fa1ab",front=3,gable="c6b293")
# Red brick house with a gable and no. 48 under a broad roof, panorama r50.
H(-200295,-1093.4,1642.4,13.4,14.6,3.3,"d",4.7,"bd4f2e","brickw","6d3f38",front=3,left=3,right=3,gable="bd4f2e",verge="5a332e",flues=[[-1.4,2.2,1.,.7]],stack="5a3d38")
H(31135219,-1091.8,1657.6,12.6,12.,3.1,"s",5.5,"b98f5d","brickw","8b6c39",front=2,light=.52,left=2,right=2,gable="b98f5d",verge="6b5230",flues=[[4.4,-1.,1.3,.7]],stack="4b3a38")
# No. 50 on the corner of Griboedova: grey gable with two windows, panorama n2.
H(31135251,-1088.6,1706.2,11.,8.2,2.9,"s",2.9,"aca79f","plaster","a49c8c",front=2,left=1,right=2,gable="aca79f")
H(None,-1089.6,1721.4,15.,11.,3.1,"hip",3.6,"d3cab6","brickw","2c6cb2",front=4)
H(None,-1088.6,1746.,8.,8.6,2.7,"d",2.6,"9f8567","planks","6d4538",front=2,gable="9f8567",planks=1)
H(-200308,-1088.6,1763.4,13.6,13.8,3.1,"s",3.6,"d8cdb7","brickw","4f9fc6",front=4,gable="d8cdb7")
H(-200309,-1089.4,1797.,10.,13.8,3.,"d",3.2,"cfc4ae","brickw","34499a",front=3,gable="cfc4ae")
H(-200310,-1086.8,1811.,10.6,11.4,3.,"d",3.3,"c9a884","brickw","b8323a",front=3,gable="c9a884")
# Dark brown boards under a brown roof behind a blue fence, panorama av_s1164p0.
H(-200311,-1088.,1840.4,11.6,14.2,2.9,"d",3.8,"4b4038","siding_wall","5f463c",front=2,gable="463b34",planks=1,verge="3a2f2a",corner="3a2f2a")
H(-200312,-1085.8,1853.4,10.2,11.2,3.,"d",3.,"b7a388","brickw","c4cac3",front=3,gable="b7a388")
H(31135259,-1085.,1880.6,9.4,11.6,2.8,"d",2.8,"a28a6c","planks","a08d70",front=2,gable="a28a6c",planks=1)
# East side south of the shop: no. 25, pale two-storey house, panorama p0, and two red roofs.
H(1457144281,-1039.4,1745.,11.6,14.4,4.9,"d",4.1,"dcd0c8","plaster","7a4a44",front=2,left=3,right=3,gable="dcd0c8",verge="e8e2da")
H(89069063,-1036.4,1867.,12.6,11.6,3.,"hip",3.6,"b98159","brickw","b0303a",front=3)
H(None,-1046.4,1844.4,10.6,14.6,3.1,"hip",3.3,"c7b69c","brickw","a92c3a",front=3)

# Stepnoy lane. South side from the corner to no. 13.
L(-200258,-1137.6,1112.2,13.2,12.6,3.1,"hip",3.6,"c7ab86","brickw","8c8176",front=3)
L(-200257,-1170.2,1115.8,15.4,16.2,3.3,"hip",4.6,"b98a66","brickw","8d8479",front=4,left=3,right=3)
L(-200256,-1201.,1111.6,21.,9.4,2.7,"s",.7,"b9ae98","brickw","b3a78f",front=0,left=0,right=0,back=2,gable="b9ae98",plain=1)
L(-200255,-1234.,1115.8,14.8,14.4,3.2,"hip",4.1,"c9b394","brickw","8f8880",front=4,left=2,right=2)
L(-200254,-1280.6,1116.4,14.2,11.6,3.1,"s",3.4,"c4a07c","brickw","b8323c",front=3,gable="b8323c",cross=(-1.,5.,3.))
L(-200253,-1299.2,1118.4,13.,14.,3.2,"hip",4.1,"bd9a76","brickw","7d7068",front=3)
# No. 13: red brick, two storeys, an eight-sided tower on the left, panorama av_s1094p1.
L(-200252,-1342.4,1119.4,13.,11.6,4.7,"hip",4.7,"a85a3c","brickw","596567",front=0,left=2,right=2,verge="3a2c28",dark_tower=1,turret=[-3.9,5.4,1.95,5.5,1.25])
# North side beyond the wall of the school.
L(-200260,-1294.2,1087.6,12.4,14.8,3.2,"hip",4.,"c2a27e","brickw","53433f",front=3,left=2,right=2)
L(-200261,-1266.4,1084.2,18.6,13.4,3.3,"hip",4.2,"cdb592","brickw","5a443e",front=4,left=2,right=2)
L(-200262,-1266.,1063.8,18.,10.6,3.1,"d",3.6,"d9cba8","brickw","5a403a",front=3,left=2,right=2,gable="d9cba8")
L(-200263,-1344.2,1067.8,9.8,16.8,3.,"d",3.1,"b9a68a","brickw","2d3f9a",front=2,gable="b9a68a")

# x, z, width, depth, height, wall, fabric, door, top, kind, bays
# Concrete garage left of the blue house, no. 10 and its neighbour, no. 22, no. 36.
G(-1104.4,1187.6,5.4,9.4,2.3,"97958e","plaster","85878a","8f8f8a","flat",1)
G(-1101.6,1267.,4.4,5.6,2.6,"e6e5df","plaster","a9afb0","cfd0ca","flat",1)
G(-1102.6,1287.2,7.8,7.,2.5,"dcdad2","plaster","8d9799","c9ccc6","flat",2)
G(-1099.8,1310.8,8.4,5.,2.3,"8b9599","steel_wall","7e898d","8f999c","flat",2)
G(-1101.6,1362.2,5.4,6.6,2.5,"2a5aa6","steel_wall","2f62b2","e6ddb4","flat",1)
# Three garages in a row, panorama av_s1164: grey between striped piers, grey
# with brown leaves, whitish with rusty ones.
G(-1090.8,1521.8,5.,8.6,2.75,"9aa0a2","brickw","8f9a9e","6d6a63","shed",1)
G(-1090.4,1527.3,5.8,8.,2.5,"9da3a6","plaster","5f4238","7a7771","flat",1)
G(-1090.2,1532.9,5.2,7.6,2.4,"a39a8c","plaster","b7b5b0","77726a","flat",1)
G(-1094.6,1585.,8.,11.,2.7,"a07a5e","brickw",BROWN,"5a4440","shed",2)
G(-1096.6,1609.6,8.6,8.,2.6,"b3a48a","brickw",BROWN,"5f4a44","shed",2)
G(-1083.4,1785.,7.4,8.4,2.8,"c3bcae","brickw","33489a","33489a","shed",1)
# Large grey garage by the stop and a low brick one with rusty leaves, av_s1164p0.
G(-1082.,1822.3,6.8,9.6,2.95,"a3a5a4","plaster","9da0a1","8a8a86","flat",1)
G(-1084.2,1828.3,4.6,7.4,2.2,"94714f","brickw","7c3a2a","5e4a40","flat",1)
G(-1052.6,1728.7,4.2,9.4,2.6,"cfc9bc","brickw","5b3a34","5a4a48","shed",1)
G(-1052.8,1734.,5.8,10.4,2.7,"8d8479","brickw","4a3a36","55474a","shed",2)
G(-1049.4,1856.4,8.,8.6,2.6,"d2c6ae","brickw",BROWN,"cdbfa6","flat",2)
_g = lambda x,z,*r:LANE.garage(x+3.5,z-3.4,*r)
_g(-1123.4,1111.,5.6,10.2,2.7,"b89a78","brickw","9a2f38","b5303a","shed",1)
_g(-1157.6,1118.,5.4,15.8,2.7,"b89a78","brickw","9a2f38","b5303a","shed",1)
_g(-1264.4,1111.4,8.4,12.4,3.4,"72282a","siding_wall","5d2022","a32a34","shed",2)
_g(-1354.4,1114.6,5.2,8.,2.7,"82898c","brickw","8f979a","8d999c","hip",1)

SHEET = lambda c,h=1.8,p="3b3533":("sheet",h,c,p,2.5)
PICKET = lambda c="6f6353",h=1.3:("picket",h,c,"493e33",2.4)
WEB = ("mesh",1.4,"8d9492","4f5452",2.7)
RED = ("sheet",1.75,"5b332d","b5532f",2.7)
_s = lambda x,z:STEP.near(*fix(x,z))
_S = lambda z:_s(-1100.,z)[0]
STEP.gates = [
    # s, d, width, height, leaf, post, style
    (_S(1141.),11.4,3.8,2.,"5b332d","b5532f","flat"),(_S(1172.4),11.6,3.4,1.9,"1f7a66","2c4c44","flat"),(_S(1222.4),11.,3.4,1.9,"2f8f7c","3b3533","flat"),
    (_S(1279.8),12.4,3.2,2.,"23847f","3a5a58","flat"),(_S(1258.4),13.,1.3,1.8,"54302a","3b3533","flat"),
    (_S(1357.6),15.,3.6,1.7,"9a4c22","9a5a34","bars"),(_S(1467.),13.,3.4,1.9,GREY,"4a4f52","flat"),
    (_S(1552.),10.,3.2,1.8,BROWN,"3b3533","flat"),(_S(1566.),9.4,3.4,1.8,"6d787a","3b3533","flat"),(_S(1631.),10.6,4.2,1.9,"5b332d","b5532f","flat"),(_S(1665.),13.6,4.2,1.7,"55322c","8c5038","flat"),
    (_S(1731.4),14.6,3.4,1.9,"2f62a4","3b3533","flat"),(_S(1753.4),14.4,3.4,1.9,"6d4a3c","3b3533","flat"),(_S(1804.6),14.,3.4,1.9,"5e2328","3b3533","flat"),(_S(1845.4),13.6,3.4,1.75,"2039a6","3b3533","flat"),(_S(1861.6),13.6,3.6,1.9,GREY,"4a4f52","flat"),
    (STEP.near(-1052.,1753.6)[0],-9.6,4.2,1.9,"3c2f2c","b7a27c","wrought"),(STEP.near(-1052.,1851.)[0],-9.4,3.4,1.9,"8f2f36","3b3533","flat"),
]
_at = lambda side:[(g[0],g[2]) for g in STEP.gates if g[1]*side>0]
for z0,z1,d0,d1,*style in [
    # Brown sheets between orange piers, green ones before the blue house.
    (1140.,1163.4,11.4,11.4,*RED),(1164.,1183.,11.5,11.8,*SHEET("1f7a66",1.8,"2c4c44")),
    (1207.4,1221.,11.,11.,*SHEET("2b9070",1.7)),(1224.,1238.,11.,11.6,*SHEET(GREY,1.7)),
    # Brown sheets of no. 6, teal pickets of no. 10.
    (1240.4,1264.4,12.6,13.,*SHEET("54302a",1.7)),(1269.6,1278.2,12.4,12.4,"picket",1.4,"3f8f88","3a5a58",2.6),
    # Ochre piers and brown rails before no. 16, blue panels between brown piers of no. 22.
    (1335.6,1355.8,15.,15.,"picket",1.35,"6d3c2c","c08e58",2.8),(1365.8,1389.,14.6,15.,"sheet",1.45,"24449c","7a4438",2.9),
    (1467.,1495.,13.,12.,*PICKET("7d705c",1.4)),
    # Weathered pickets of the wooden house, grey sheets between piers left of the arch.
    (1494.8,1499.,11.8,11.8,*SHEET("5d8a4c",1.4,"4a6a3e")),(1499.,1511.4,11.8,11.6,*PICKET("8d8570",1.25)),(1514.4,1518.8,11.2,11.,"sheet",1.9,"a9b0b4","8d5a48",2.9),
    (1536.,1550.,10.,10.,*SHEET("3a8f92",1.6,"3b5a5a")),(1554.,1564.,10.,9.4,*PICKET()),(1590.,1604.,11.6,11.,*SHEET(BROWN,1.7)),(1614.,1629.,10.8,10.6,*SHEET("6d787a",1.7)),
    # Brown piers of the red house and of no. 48.
    (1633.,1648.,10.8,12.6,*RED),(1649.,1686.,13.4,14.4,"sheet",1.5,"55322c","8c5038",2.7),
    (1712.,1730.,14.6,14.6,*SHEET("2f62a4",1.7)),(1733.,1751.,14.6,14.6,*PICKET("7d705c")),(1755.,1779.,14.4,14.4,*SHEET("7f9fb0",1.7)),(1790.,1803.,14.2,14.,*SHEET("33489a",1.7)),(1803.,1818.4,14.,14.,*SHEET("5e2328",1.8)),(1831.,1847.6,13.8,13.6,*SHEET("2039a6",1.6,"26324f")),(1848.,1858.,13.6,13.6,*SHEET("6f8f8b",1.7)),(1858.,1874.,13.6,13.4,*SHEET(BROWN,1.7)),(1874.,1892.,13.4,13.,*PICKET("7d705c",1.2)),
]:
    STEP.fences += cut((_S(z0),_S(z1),d0,d1,*style),_at(1.))
_E = lambda z:STEP.near(-1052.,z-3.)[0]
STEP.fences += cut((_E(1737.),_E(1753.2),-9.4,-9.6,"stone",1.35,"8f8c84","b7a27c",2.8),_at(-1.))
STEP.fences += cut((_E(1838.),_E(1886.),-9.4,-9.4,*SHEET("6d3a34",1.7)),_at(-1.))
STEP.fences.append((_E(1758.4),_E(1800.),-8.4,-8.6,"wire",.9,"4d534d","3a3e3a",2.7))
_side = lambda z,a,b,*style:(_S(z),a,b,*(style or WEB))
STEP.sides = [
    _side(1140.,11.4,34.,*SHEET(BROWN)),_side(1162.4,11.4,34.),_side(1183.,16.8,32.),_side(1224.,11.,34.),_side(1239.6,11.8,34.),_side(1263.,13.2,17.,*SHEET("54302a",1.7)),_side(1281.8,20.,34.),_side(1294.,20.6,34.),_side(1316.,18.,36.),_side(1392.,15.,32.),
    _side(1467.,13.,34.),_side(1497.6,12.,34.),_side(1537.7,16.,32.),_side(1551.4,10.,32.),_side(1566.6,18.,32.),_side(1579.,17.,30.),_side(1591.,12.,32.),_side(1614.6,14.,34.),_side(1632.6,14.,34.),_side(1650.,14.,30.),
    _side(1732.,14.6,36.),_side(1752.,14.6,36.),_side(1778.,14.4,36.),_side(1790.,14.2,34.),_side(1804.,14.,34.),_side(1818.,14.,36.),_side(1832.,14.,36.),_side(1847.4,14.,34.),_side(1860.,14.,34.),
]
STEP.lines = [
    # Grey-brown sheets round no. 50, panorama n2.
    ([(-1080.2,1694.6),(-1090.,1694.9),(-1100.,1695.4),(-1112.,1695.8)],"sheet",1.75,"4b3b36","3b302c",2.5),
    ([(-1080.2,1694.6),(-1079.8,1702.),(-1079.4,1708.6)],"sheet",1.75,"4b3b36","3b302c",2.5),
]
STEP.drives = [(g[0],g[1],1.7,"stone" if i%3==1 else "dirt") for i,g in enumerate(STEP.gates)]
STEP.drives += [(_S(z),d,half,name) for z,d,half,name in [
    (1187.6,11.,2.4,"stone"),(1267.,12.6,1.5,"dirt"),(1287.2,13.,3.6,"dirt"),(1326.6,16.6,4.4,"stone"),(1362.2,16.,2.,"dirt"),(1512.9,11.6,.9,"dirt"),(1527.3,10.4,2.5,"dirt"),(1532.9,10.2,2.3,"dirt"),(1575.,8.6,5.4,"dirt"),(1609.6,10.4,3.4,"dirt"),(1785.,8.4,4.6,"stone"),(1822.3,8.,3.3,"dirt"),(1828.3,10.,2.6,"dirt")]]
STEP.drives += [(_E(1728.7),-7.,1.8,"dirt"),(_E(1734.),-7.,2.4,"dirt"),(_E(1856.4),-9.,2.4,"stone"),(_E(1744.),-9.4,.7,"stone")]
STEP.plants = [(_S(z),d,k,q) for z,d,k,q in [
    # Crowns and shrubs on the grass before the blue house, panorama n20.
    (1177.4,8.6,4,.78),(1176.4,7.4,9,1.75),(1178.2,8.,9,1.5),(1174.,9.6,4,.6),(1174.6,9.,9,1.2),(1172.6,9.8,9,1.1),(1183.4,7.6,9,1.4),(1169.4,8.6,9,.9),(1192.4,8.6,9,1.5),(1194.6,10.,4,.5),(1197.,12.,4,.55),
    # Between no. 6 and the corner of Suvorova.
    (1238.6,10.8,9,1.35),(1236.,9.6,9,1.45),(1233.4,10.6,7,1.3),(1241.4,10.6,9,.7),(1228.,8.6,9,.6),(1254.,15.8,6,1.2),(1262.6,18.,6,1.3),(1266.,21.,6,1.2),
    # Two limes before no. 12, the garden between it and the garage of no. 16.
    (1310.4,9.8,3,.74),(1309.,9.,9,1.9),(1311.8,9.2,9,1.8),(1310.6,11.2,9,1.9),(1300.6,9.4,3,.86),(1297.4,10.6,3,.8),(1302.2,8.8,9,1.95),(1299.8,8.4,9,2.),(1297.,9.4,9,1.9),(1295.2,11.,9,1.75),(1299.,11.4,9,2.),(1303.4,10.8,9,1.8),
    (1316.,17.,6,1.35),(1319.4,16.,6,1.3),(1314.6,13.6,4,.55),(1320.6,12.4,7,1.45),(1317.,12.,9,1.7),(1319.2,11.,9,1.5),(1314.8,11.2,9,1.6),(1320.6,14.4,9,1.6),
    # Trimmed bushes at the ochre fence, the broad spruce of no. 22.
    (1337.8,13.6,9,.62),(1343.,13.4,9,.85),(1344.6,13.2,9,.9),(1346.2,13.5,9,.85),(1347.8,13.3,9,.8),(1352.,13.5,9,.5),(1356.,13.4,9,.5),
    (1371.4,12.4,2,.62),(1372.4,11.6,9,.9),(1383.,17.6,6,1.35),(1387.,18.4,6,1.3),(1379.4,18.,6,1.2),
    # Thick round crown beside the wooden house, a young tree, the last trees of the street.
    (1538.4,8.4,9,1.3),(1541.4,8.,4,.5),(1545.6,7.8,9,1.35),(1550.4,7.4,9,1.2),(1536.6,9.4,7,.8),
    # Vine and shrubs over the dark red fence before the stop, panorama av_s1164p0.
    *[(1807.4+1.25*i,13.1-.3*(i%2),(9,7,9)[i%3],(1.15,1.05,1.3)[i%3]) for i in range(9)],
    (1509.6,13.8,4,.56),(1510.4,13.2,4,.5),(1519.6,8.4,4,.3),(1492.,15.,6,1.35),(1487.,15.,6,1.4),(1481.,14.6,9,1.4),(1474.,16.,6,1.3),
    (1652.6,17.4,2,.3),(1671.6,9.4,9,1.),(1675.,8.8,9,1.2),(1678.6,10.,9,1.05),(1683.,18.,2,.4),(1686.,20.,2,.36),
    (1883.,10.,9,1.5),(1886.6,10.6,8,.72),(1880.,11.,9,1.5),(1876.6,10.4,9,1.35),(1889.6,12.,9,1.3),(1870.6,10.,9,.8),
]]
STEP.plants_world = [(-1085.2,1698.2,3,.86),(-1088.8,1699.,3,.6),(-1082.6,1704.,9,1.2),
    # Tall trees behind the low wire of the east side, panorama p0.
    (-1051.,1759.8,3,.9),(-1050.,1765.4,0,.86),(-1053.6,1775.,3,.92),(-1051.6,1781.,4,.8),(-1053.4,1787.,3,.86),(-1052.4,1793.6,0,.8)]
# Undergrowth before the red brick house, right of the shelter in panorama r50.
STEP.plants_world += [(-1072.6,1649.6,9,1.),(-1075.,1647.4,9,1.25),(-1077.4,1649.4,9,.95),(-1074.,1644.2,9,1.3),(-1077.2,1642.6,7,1.2),(-1072.4,1640.8,9,1.05),(-1075.4,1638.6,9,1.35),(-1079.4,1645.4,9,1.1),(-1071.6,1652.8,9,.6)]
# Red and ochre piers of the northern garage at no. 36.
PIERS = [[*fix(-1086.3,z)] for z in (1519.1,1524.5)]
# Row of dark thujas behind the fence of no. 48: x, z, height.
THUJAS = [[-1083.4,1663.2+1.15*i,h] for i,h in enumerate((3.1,3.5,3.7,3.6,3.3,3.))]
STEP.verge_width = 5.2
STEP.shut = [(*STEP.at(_S(z),d),r) for z,d,r in ((1346.,15.,12.),(1330.,16.,9.),(1274.,14.,7.),(1254.,14.,9.),(1505.,13.,7.),(1658.,16.,10.),(1151.,14.,9.))]
STEP.plots = []
# Front lawns that the pictures show open.
STEP.clear_areas = [(20.*i-1.,20.*i+21.,2.6,11.2) for i in range(0,16)]+[(20.*i-1.,20.*i+21.,2.6,9.2) for i in range(17,40)]+[(_S(1240.),_S(1296.),2.6,14.),(_S(1322.),_S(1366.),2.6,16.),(_S(1500.),_S(1508.),2.6,16.),(_S(1640.),_S(1692.),2.6,14.)]
STEP.guard = math.inf

_q = lambda x,z:(round(x+3.5,2),round(z-float(np.interp(x,[-1340.,-1300.],[4.8,3.4])),2))
_n = lambda x,z:LANE.near(*_q(x,z))
LANE.gates = [(_n(x,z)[0],_n(x,z)[1],w,h,c,p,k) for x,z,w,h,c,p,k in [
    (-1148.6,1106.,3.6,1.9,BROWN,"3b3533","flat"),(-1182.,1106.6,3.2,1.9,GREY,"4a4f52","flat"),(-1221.6,1106.6,3.6,2.,"1f3a30","22332c","flat"),(-1290.6,1108.4,3.4,1.9,"6b2f2a","3b3533","flat"),(-1309.6,1109.,3.4,1.9,BROWN,"3b3533","flat"),
    (-1283.4,1097.4,4.,2.,"5f2f29","4a2a26","flat"),
    # No. 13: dark green leaves, the wicket beside them is teal.
    (-1346.2,1109.8,6.4,2.05,"2c4438","2b2622","flat"),(-1339.6,1109.9,1.2,2.1,"17857c","1d5a55","flat")]]
_at = lambda side:[(g[0],g[2]) for g in LANE.gates if g[1]*side>0]
for a,b,z,*style in [
    (-1121.,-1131.,1104.6,*SHEET(BROWN)),(-1131.,-1152.,1105.6,*SHEET(GREY,1.7)),(-1161.,-1183.6,1106.6,*SHEET(BROWN,1.9)),
    (-1212.,-1251.4,1106.6,*SHEET("1f3a30",2.,"22332c")),(-1288.4,-1292.4,1108.4,*SHEET("6b2f2a")),(-1292.4,-1316.4,1109.,*SHEET(BROWN)),
    (-1330.,-1351.6,1109.8,*SHEET("2c4438",2.05,"2b2622")),
    (-1256.8,-1287.6,1097.2,*SHEET("5f2f29",2.,"4a2a26")),(-1288.,-1312.,1097.6,"stone_sheet",1.7,"6b5a4c","9a8f80",3.),
]:
    s0,d0 = _n(a,z)
    s1,d1 = _n(b,z)
    LANE.fences += cut((s0,s1,d0,d1,*style),_at(d0))
LANE.sides = []
LANE.lines = [([_q(*p) for p in line],*style) for line,*style in [
    ([(-1161.2,1106.6),(-1161.2,1126.)],*WEB),([(-1183.6,1106.6),(-1183.4,1130.),(-1183.,1158.)],*SHEET(GREY,1.7)),([(-1189.8,1106.),(-1189.8,1124.)],*WEB),([(-1217.,1107.),(-1217.,1128.)],*WEB),
    ([(-1251.4,1106.6),(-1251.2,1128.)],*SHEET("1f3a30",2.,"22332c")),([(-1316.4,1109.),(-1316.4,1132.)],*WEB),([(-1330.,1109.8),(-1329.4,1134.)],*SHEET("2c4438",1.8,"2b2622")),([(-1357.8,1109.4),(-1357.6,1130.)],*WEB),
    ([(-1256.8,1097.2),(-1256.6,1078.),(-1256.4,1057.)],*SHEET("5f2f29",2.,"4a2a26")),([(-1287.3,1097.4),(-1287.3,1076.),(-1286.9,1056.)],*WEB),([(-1312.,1097.6),(-1312.4,1078.),(-1312.6,1058.)],"stone_sheet",1.7,"6b5a4c","9a8f80",3.),
    ([(-1321.6,1098.4),(-1321.,1080.),(-1320.6,1060.)],*PICKET("7d705c")),([(-1321.6,1098.4),(-1352.,1099.),(-1376.,1099.6)],*PICKET("7d705c")),
]]
LANE.drives = [(g[0],g[1],1.6,"dirt") for g in LANE.gates]
LANE.drives += [(_n(x,z)[0],_n(x,z)[1],half,name) for x,z,half,name in ((-1123.4,1106.,2.,"dirt"),(-1157.6,1110.,2.,"dirt"),(-1264.4,1105.,3.8,"dirt"),(-1354.4,1110.,2.,"stone"))]
# Cross lanes that the map does not name: to Suvorova and to the wood.
LANE.drives_world = [(_q(-1187.,1103.),_q(-1187.,1199.),2.3,"dirt"),(_q(-1254.4,1103.),_q(-1255.6,1200.),2.2,"dirt"),(_q(-1253.,1098.),_q(-1252.,1050.),2.2,"dirt"),(_q(-1316.8,1099.),_q(-1316.4,1050.),2.2,"dirt"),(_q(-1323.4,1106.),_q(-1322.6,1140.),1.8,"dirt")]
LANE.plants = [(_n(x,z)[0],_n(x,z)[1],k,q) for x,z,k,q in [
    # Ash shoots along the wall of the school, panoramas av_s1094p0 and av_s1094.
    *[(-1114.-2.5*i-.5*(i%3),1092.5+.45*(i%2),(9,9,7,9,9,4,9)[i%7],(1.5,1.75,1.45,1.6,1.85,.42,1.55)[i%7]) for i in range(50)],
    # Elder and low growth before the dark green fence, the pole stands beside them.
    (-1246.4,1105.4,9,.95),(-1249.6,1104.4,9,.6),(-1234.,1104.8,9,.45),(-1229.,1105.,9,.55),(-1226.,1104.8,9,.4),
    (-1163.,1105.,9,.5),(-1172.,1105.2,9,.6),(-1140.,1104.4,9,.5),(-1361.4,1107.,6,1.3),(-1366.,1108.,9,1.4),(-1371.,1107.6,6,1.2),(-1336.,1097.,6,1.3),(-1344.,1096.4,9,1.4),(-1352.,1097.,6,1.2),(-1362.,1097.4,3,.5),
]]
LANE.verge_width = 3.4
LANE.shut = [(*_q(-1346.,1112.),9.),(*_q(-1264.,1110.),9.)]
LANE.clear_areas = [(20.*i+4.,20.*i+26.,-9.6,-2.6) for i in range(14)]+[(170.,294.,2.6,6.)]
LANE.guard = math.inf
TREES = 229000
# Lamps stand on the west side, about 33 m apart: metres of z.
LAMPS = [1132.,1166.,1199.,1232.4,1265.6,1300.2,1332.,1359.6,1393.,1440.,1473.,1506.4,1540.,1573.,1606.,1639.,1675.,1718.,1752.,1779.,1806.,1832.,1857.,1882.]
# Poles without a lamp: x, z, height, foot of the strut.
POLES = [[-1101.8,1098.6,7.,0.,0.],[-1134.,1103.4,7.,0.,0.],[-1166.6,1104.2,7.,0.,0.],[-1200.,1104.6,7.,0.,0.],[-1244.6,1104.6,7.2,1.1,.3],[-1283.6,1105.,7.,0.,0.],[-1318.6,1105.6,7.,0.,0.],[-1353.4,1106.2,7.,0.,0.]]
# Open steel shelter with five bins, blue and orange screens at its north end, panorama r50.
BINS = [-1070.9,1663.4,13.,1.7,-1.6066]
# Brick arch with a wrought wicket of no. 36.
_a = STEP.rect(_S(1512.9),11.5,3.,.6)
ARCH = [_a[0],_a[1],_a[4]]
# Bent teal sheets over the yard and the wicket of no. 13: x, z, width, depth, angle, height, rise.
_c = LANE.rect(_n(-1346.2,1112.8)[0],_n(-1346.2,1112.8)[1],8.6,5.6)
_w = LANE.rect(_n(-1339.4,1111.4)[0],_n(-1339.4,1111.4)[1],2.2,3.2)
HOODS = [[*_c,2.75,1.2],[*_w,2.7,.75]]
STEP.blocks = [BINS]


def settle(*args):
    for p in PARTS:p.settle(*args)


def outer_trees(tr, *args):
    for p in PARTS:
        tr = p.outer_trees(tr,*args,TREES-len(tr))
    return tr


def lamps(rows):
    """Those of the regular row between Stepnoy lane and the end of the street."""
    out = [r for r in rows if not (-1092.<r[0]<-1055. and 1096.<r[1]<1888. and abs(math.sin(r[2]))<.3)]
    turn = [-3.1025,1]  # as the row of Sadovaya had it
    for z in LAMPS:
        x = float(np.interp(z,STEP.axis[:,1],STEP.axis[:,0]))-7.1
        out.append([round(x,2),z,*turn])
    return out


def roads():
    """The lane is unpaved from the first plot to its end."""
    rows = []
    for s in np.append(np.arange(5.,293.,2.),293.):
        p,u = LANE.frame(float(s))
        half = 2.75+.24*np.sin(s*.29)+.16*np.sin(s*.77)
        rows.append([round(float(v),4) for v in (p[0],p[1],-u[1],u[0],half,half+.12*np.sin(s*.43),min(1.,(s-5.)/12.,(293.-s)/8.))])
    return [[1.,.06,rows]]


# The street from the junction by no. 1A to its southern end, map of the town.
ROAD = [(-1105.21,793.88),(-1101.76,815.84),(-1097.95,910.23),(-1092.63,1042.38),(-1091.,1082.87)]+[tuple(map(float,p)) for p in STEP.axis]
# Mouths of the side streets: two points and the width.
CROSS = [
    ((-1098.5, 1200.5), (-1086.3, 1199.6), 5.8),
    ((-1077.5, 1688.0), (-1064.2, 1687.5), 5.8),
    ((-1064.2, 1687.5), (-1050.2, 1700.5), 4.8),
    ((-1087.5, 1418.7), (-1061.0, 1417.8), 8.5),
    ((-1098.1, 1093.3), (-1090.6, 1093.0), 5.8),
]
# New asphalt lay north of Griboedova on 26 May 2025, panoramas p3, r51, av_s1093,
# r44 and r47. South of it the street was old and pale, r45, p0 and n0.
CHANGE = 1690.
# Earth thrown up along the lawns: z from, z to, west 0 or east 1, height.
EARTH = [(800.,935.,0,.15),(800.,905.,1,.17),(1352.,1410.,0,.18),(1448.,1682.,0,.21),(1505.,1655.,1,.17)]


def tar():
    """Rows across the carriageway, see street() in stepnaya_yards.gd."""
    line = np.array(ROAD)
    step = np.hypot(*np.diff(line,axis=0).T)
    cum = np.append(0.,np.cumsum(step))
    cross = [(np.array((a,b),float),w*.5+1.4) for a,b,w in CROSS]
    cross += [(np.array((a,b),float),half+.5) for p in PARTS for a,b,half in [(p.at(s,math.copysign(2.,d)),p.at(s,d),h) for s,d,h,_ in p.drives]+[(a,b,h) for a,b,h,_ in p.drives_world]]
    cross = [(p,r) for p,r in cross if p[:,0].min()<-1040. and p[:,0].max()>-1120. and p[:,1].min()<1910. and p[:,1].max()>780.]
    def open_(q):
        gap = 9.
        for p,r in cross:
            for a,b in zip(p,p[1:]):
                v = b-a
                gap = min(gap,float(np.hypot(*(q-a-v*np.clip((q-a)@v/(v@v),0,1))))-r)
        return min(1.,max(0.,gap/1.2))
    rows = []
    marks = np.arange(0.,cum[-1],1.6)
    for s in np.append(marks,cum[-1]-.5):
        i = min(int(np.searchsorted(cum,s,"right"))-1,len(step)-1)
        p = line[i]+(line[i+1]-line[i])*(s-cum[i])/step[i]
        # Directions of the neighbours, so that the edge has no notch at a bend.
        a,b = (np.array([np.interp(s+k,cum,line[:,j]) for j in (0,1)]) for k in (-3.,3.))
        u = (b-a)/np.hypot(*(b-a))
        n = np.array([-u[1],u[0]])
        age = float(p[1]>CHANGE)
        out = [*p,*n,2.95,age]
        for side,k in ((1,-1.),(0,1.)):
            free = open_(p+n*k*4.)
            rough = .55+.3*math.sin(s*1.9+side)+.25*math.sin(s*.83+2.*side)+.2*math.sin(s*3.7)
            high = max((h for z0,z1,w,h in EARTH if w==side and z0<p[1]<z1),default=0.)
            out += [free if not age else 0.,high*free*max(.2,rough)]
        out.append(min(1.,s/7.,(cum[-1]-s)/5.))
        rows.append([round(float(v),3) for v in out])
    return rows


def _rough():
    """Tall grass before the red brick house, panorama r50."""
    rng = np.random.default_rng(1095)
    out = []
    for x,z in zip(rng.uniform(-1080.4,-1070.6,420),rng.uniform(1637.,1654.,420)):
        if math.sin(x*1.3)+math.sin(z*.9+x*.4)+rng.normal(0,.5)>-.2:out += [round(float(x),2),round(float(z),2)]
    return out


def furniture():
    a,b = STEP.set_(),LANE.set_()
    out = {k:a[k]+b[k] for k in a}
    out["roads"] = roads()
    out["poles"] = POLES
    out["wires"] = [[[p[0],p[1],p[2]-.12] for p in POLES],[[round(float(np.interp(z,STEP.axis[:,1],STEP.axis[:,0]))-7.1,2),z,7.3] for z in LAMPS]]
    out.update(bins=BINS,arch=ARCH,hoods=HOODS,tar=tar(),thujas=THUJAS,piers=PIERS,rough=_rough())
    return out
