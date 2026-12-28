"""Agadullina street between the hotel and Promyshlennaya: wholesale base,
stone yard, hangars, their walls, gates, yards and planting.

Seen on street panoramas (data/src/street_sources.json, keys pan:atmos_s1122_3,
_b3, _b9, pan:ks_l_mar, pan:av_mg_all, pan:ks_pubAG11, _pubAG13, _pubAG24,
pan:ks_s1143b, May 2025 and an undated winter): fronts of 5A, 7, 7A, the hangar
at 8, the green building at 13. Volumes marked `aerial` are known only from
above, their walls and heights are estimates.
In every rect local z faces the carriageway and local x runs to the viewer's right.
"""
import math
import numpy as np
from private_street import Street

ROAD = Street([(1262,258),(1363,373),(1386,400),(1447,470),(1511,541.7)],1122)
A = -2.2866                       # fronts of the odd side
OUT = (-math.sin(A),math.cos(A))  # from those fronts towards the road
RIGHT = (math.cos(A),math.sin(A))
WHITE,BLUE,BROWN = "e7d9ba","2c4fb0","4a3a35"


def _arches(xs, y, w, h):
    return [[0,x,y,w,h,"arch"] for x in xs]


def _row(side, n, a, b, y, w, h, kind="window"):
    return [[side,round(a+(b-a)*(i+.5)/n,2),y,w,h,kind] for i in range(n)]


SITES = {
    # Number 7: white walls, arched windows, dark mansard.
    377428840: [dict(rect=[1350.8,398.25,31.9,14.8,A],eaves=8.4,wall=WHITE,fabric="plaster",
        roof="mansard",rise=3.9,inset=1.55,top="3b3335",socle=[.75,"8791a0"],
        open=_arches((-14.4,-10.2,-5.9,-1.5,2.9,7.3,11.7),5.75,1.3,1.35)+_arches((-14.4,-11.6),1.75,1.3,1.15)
            +_arches((3.1,7.7),1.45,2.5,1.45)
            +[[0,12.6,.9,1.25,2.3,"archdoor","e4e5e2"],[0,-7.6,.85,4.6,2.55,"doors","2d3466"],[0,-3.9,.85,1.7,2.3,"glassdoor","dfe2e1"]]
            +[[1,x,5.75,1.3,1.35,"arch"] for x in (-4.4,0.,4.4)]+[[1,x,1.75,1.3,1.15,"arch"] for x in (-4.4,0.)]
            +[[3,x,5.75,1.3,1.35,"arch"] for x in (-4.4,0.,4.4)]+[[3,x,1.75,1.3,1.15,"arch"] for x in (-3.,2.5)],
        dormers=[[0,x] for x in (-13.6,-4.4,2.6,7.4)]+[[3,.6]],
        lean=[[0,-6.9,3.75,9.8,2.4,"3b3335"]],steps=[[0,-6.2,8.,1.9,.8]],
        boards=[[0,5.1,4.55,10.2,1.35,"e9e6df","c23a31"],[0,.4,1.4,1.7,1.9,"b9b08a",""],[0,-7.6,4.62,3.,.62,"a4382f",""]])],
    356895749: [dict(rect=[1341.3,406.5,31.9,10.4,A],eaves=4.6,wall="cfccc2",fabric="plaster",roof="flat",top="433a3b",socle=[.4,"8a867e"],
        open=_row(2,5,-14.,14.,1.3,1.5,1.3)+[[2,4.,.1,2.8,2.8,"gate","5b6470"]],aerial=1)],
    377428841: [dict(rect=[1366.7,407.9,4.8,4.4,A],eaves=4.1,wall=BROWN,fabric="siding_wall",roof="shed",top="2f54b4",socle=[.35,"857f78"],
        open=[[0,.7,1.25,1.05,1.35,"window"],[1,.2,.3,1.,2.1,"door","3b2f2b"]],boards=[[0,.1,3.,2.6,.62,"a94434","e8dcc8"]])],
    356896348: [dict(rect=[1332.186,421.622,21.569,20.063,2.439],eaves=4.8,wall="c9cfd4",fabric="siding_wall",roof="gable",rise=2.6,top="98a9ad",socle=[.4,"8a867e"],verge="3f62ae",
        open=_row(1,4,-9.,9.,1.5,1.5,1.3)+_row(0,3,-9.,6.,1.5,1.5,1.3)+[[1,7.5,.1,3.,2.9,"gate","3f62ae"]],aerial=1)],
    # Cafe "Vodopad" in front of the two-storey hall of the base.
    356896811: [dict(rect=[1379.4,430.1,31.4,9.6,-2.283],eaves=4.25,wall="c3ab82",fabric="stone",roof="flat",top="4b4a4c",socle=[1.,"76604f"],
        panels=[[0,-7.5,4.05,16.4,1.15,.5,"2d2a2b"],[0,8.2,4.05,15.1,.42,.24,"2d2a2b"],[0,12.75,.3,6.,3.8,.1,BROWN],[1,0.,.3,9.7,3.9,.08,"d5d3ca"]],
        open=[[0,-8.6,1.05,11.6,2.85,"glazing",7],[0,-15.,.95,1.6,2.6,"glassdoor","3a3636"],[0,11.6,1.5,1.05,1.6,"window"],[1,-1.,.2,2.7,2.7,"gate","2e4b9c"]],
        steps=[[0,-14.6,2.8,2.1,.95]],letters=[[0,-8.2,4.24,6.8,.82,"Водопад","f1efe8",.53],[0,5.2,3.05,2.1,.5,"кафе","f1efe8",.03]],
        boards=[[0,5.4,2.35,2.9,.42,"e9e6df",""],[0,2.4,2.75,1.,.45,"4b2f2a",""]])],
    356896563: [dict(rect=[1363.804,449.287,36.518,30.287,2.438],eaves=8.6,wall="dfe2e4",fabric="siding_wall",roof="hip",rise=3.2,top="2b45b4",socle=[.6,"8d9096"],verge="3f62ae",
        open=_row(3,7,-13.8,13.8,5.6,1.7,1.5)+_row(0,5,-16.,16.,1.6,1.7,1.5)+_row(0,8,-16.,16.,5.6,1.7,1.5)+_row(2,8,-16.,16.,5.6,1.7,1.5)
            +[[1,-6.,.1,3.6,3.4,"gate","3f62ae"],[1,5.,.1,3.6,3.4,"gate","3f62ae"]],belt=[[4.3,.5,"3f62ae"]],aerial=1)],
    377428679: [dict(rect=[1397.93,451.233,9.369,7.642,-2.283],eaves=3.6,wall="d5d6d2",fabric="siding_wall",roof="shed",top="2b45b4",socle=[.35,"857f78"],
        open=[[0,-1.6,1.2,1.5,1.3,"window"],[0,2.,.25,1.1,2.1,"door","4a5660"]],aerial=1)],
    # Number 9: pale walls and a crimson canopy, both seen from the lane behind.
    356896850: [dict(rect=[1399.261,470.81,29.9,12.812,-2.2826],eaves=7.4,wall="d6d1c6",fabric="plaster",roof="flat",top="4a4043",socle=[.7,"8b8178"],
        open=[q for y in (1.55,4.75) for q in _row(0,7,-14.4,14.4,y,1.6,1.5)+_row(2,7,-14.4,14.4,y,1.6,1.5)]+_row(3,3,-6.,6.,4.75,1.5,1.5)
            +[[3,0.,.3,1.7,2.3,"glassdoor","dfe2e1"]],
        lean=[[3,0.,3.3,11.6,2.6,"9c2743"]],steps=[[3,0.,3.2,1.5,.3]],coping="9c2743")],
    # Stone yard at 5A: turquoise-blue front wing and a long pale wing behind.
    31141211: [
        dict(rect=[1302.6,375.3,46.6,17.6,A],eaves=4.7,wall="d3cfc3",fabric="plaster",roof="hip",rise=3.6,top="35a3c4",socle=[.5,"8a867e"],
            open=_row(0,8,-22.6,8.,1.5,1.4,1.5)+_row(2,4,2.,22.,1.5,1.4,1.5)+_row(3,3,-7.,7.,1.5,1.3,1.5)),
        dict(rect=[1289.5,405.2,40.,19.2,-.725],eaves=4.7,wall="cbc8bd",fabric="plaster",roof="gable",rise=3.5,top="b9c2c2",socle=[.5,"8a867e"],
            open=_row(0,6,-18.,14.,1.5,1.4,1.5)+_row(2,6,-18.,14.,1.5,1.4,1.5)+[[3,0.,.1,3.4,3.2,"gate","6b7478"]],aerial=1),
        dict(rect=[1305.9,355.3,7.4,12.2,A],eaves=3.9,wall="d6d2c8",fabric="plaster",roof="gableend",rise=3.1,top="8a6a58",socle=[.5,"8a867e"],
            panels=[[0,0.,.0,7.5,3.95,.1,"94503a","brickw"]],open=[[0,2.1,.35,1.3,2.2,"door","2c3f86"],[0,-1.7,1.3,1.4,1.4,"window"]]+_row(3,3,-4.,5.,1.5,1.3,1.4),
            vaults=[[0,2.,2.75,3.6,1.9,"2c7fb4","d9c052"]],steps=[[0,2.1,2.6,1.5,.35]],boards=[[3,3.4,2.5,2.2,.5,"d9c052",""]])],
    # Hangar at number 8, grey ribbed sheets on a brick footing.
    254907425: [
        dict(rect=[1434.7,250.2,14.8,29.4,.708],eaves=.5,wall="7c5b4a",fabric="brickw",roof="vault",rise=7.6,top="6d7072",socle=[.45,"7c5b4a"],
            open=[[0,2.1,.35,4.6,4.5,"slider","5f6263"],[0,-3.6,.5,1.6,1.5,"plate","8d9599"],[0,-3.5,2.3,1.4,1.4,"plate","a96f45"]]),
        dict(rect=[1426.7,275.1,14.6,6.4,2.278],eaves=2.75,wall="c4bdac",fabric="plaster",roof="flat",top="565b58",socle=[.4,"7f7468"],
            panels=[[0,0.,2.7,14.8,1.55,.22,"1f4a3c","steel_wall"],[0,-.3,2.7,2.4,1.56,.27,"d8ccab","steel_wall"]],
            open=[[0,-4.6,.35,2.6,1.95,"glazing",3],[0,-.5,.05,2.5,2.3,"gate","2a3035"],[0,4.7,.3,2.4,2.,"plate","2b2d2e"]]),
        dict(rect=[1403.4,268.6,10.2,8.2,-.725],eaves=2.7,wall="c9c4b8",fabric="plaster",roof="hip",rise=2.4,top="2b56b0",socle=[.35,"857f78"],
            open=[[0,0.,1.2,1.3,1.2,"window"],[1,0.,.2,1.,2.,"door","5b6470"]],aerial=1)],
    254907649: [
        dict(rect=[1474.6,258.9,21.6,12.6,-.725],eaves=4.2,wall="cdd0d2",fabric="siding_wall",roof="gable",rise=2.3,top="a8b0b3",socle=[.35,"857f78"],
            open=[[0,x,.1,3.2,3.,"gate","5d6b86"] for x in (-7.,0.,7.)],aerial=1),
        dict(rect=[1453.6,277.4,30.4,12.6,-.725],eaves=4.6,wall="cdd0d2",fabric="siding_wall",roof="gable",rise=2.5,top="7f86c4",socle=[.35,"857f78"],
            open=[[0,x,.1,3.2,3.,"gate","4a548e"] for x in (-11.,-4.,3.5,11.)],aerial=1)],
    254907610: [dict(rect=[1374.955,337.058,30.266,16.32,-2.294],eaves=.6,wall="8d8a83",fabric="stone",roof="vaultx",rise=6.2,top="aab4b4",socle=[.5,"8a867e"],
        open=[[1,0.,.2,4.2,4.,"slider","7b8587"]],aerial=1)],
    254907558: [
        dict(rect=[1451.0,359.5,64.6,39.3,2.426],eaves=9.2,wall="b9b6ab",fabric="concrete_panel",roof="flat",top="5d5f60",socle=[.7,"85827b"],
            open=_row(0,9,-32.,32.,5.6,4.4,2.)+_row(2,9,-32.,32.,5.6,4.4,2.)+[[2,20.,.1,4.4,4.2,"gate","5b6470"]],aerial=1),
        dict(rect=[1420.3,386.2,39.6,12.6,.855],eaves=7.2,wall="d9d6cc",fabric="plaster",roof="gable",rise=2.7,top="2b45b4",socle=[.6,"85827b"],
            open=[q for y in (1.5,4.6) for q in _row(2,10,-19.,19.,y,1.7,1.6)]+[[2,0.,.2,1.7,2.4,"glassdoor","dfe2e1"]],aerial=1)],
    254907606: [dict(rect=[1467.983,538.464,24.678,14.347,-2.3066],eaves=6.5,wall="1d7a4e",fabric="siding_wall",roof="gable",rise=2.1,top="c9cfcc",socle=[.5,"7f7b73"],verge="e3e5e0",
        panels=[[s,x,.6,1.15,5.7,.08,"dfe3dd"] for s,xs in ((0,(-9.4,-5.6,-1.9,1.9,5.6,9.4)),(3,(-4.7,0.,4.7)),(1,(-4.7,0.,4.7))) for x in xs],
        open=[[s,x,y,1.05,1.5,"window"] for y in (1.5,4.3) for s,xs in ((0,(-9.4,-5.6,-1.9,5.6,9.4)),(3,(-4.7,0.,4.7)),(1,(-4.7,0.,4.7))) for x in xs]+[[0,1.9,.4,1.2,2.2,"door","dfe3dd"]],
        steps=[[0,1.9,2.2,1.5,.4]])],
    354055739: [
        dict(rect=[1445.771,508.256,20.402,6.857,-2.3226],eaves=2.9,wall="c9c5ba",fabric="siding_wall",roof="gable",rise=1.5,top="a3adae",socle=[.35,"857f78"],
            open=_row(0,4,-9.,9.,1.1,1.3,1.2)+[[1,0.,.2,1.,2.,"door","5b6470"]],aerial=1),
        dict(rect=[1419.6,520.6,13.2,27.6,.835],eaves=.5,wall="8d8a83",fabric="stone",roof="vault",rise=5.6,top="a4b3b6",socle=[.45,"8a867e"],
            open=[[2,0.,.3,4.,3.8,"slider","7b8587"]],aerial=1),
        dict(rect=[1435.6,534.2,7.6,20.4,.835],eaves=.4,wall="8d8a83",fabric="stone",roof="vault",rise=3.6,top="c3cbcc",socle=[.4,"8a867e"],
            open=[[2,0.,.2,2.8,2.6,"slider","7b8587"]],aerial=1)],
    254907445: [dict(rect=[1418.53,592.63,85.4,18.,2.4],eaves=6.,wall="b9bcb4",fabric="steel_wall",roof="gable",rise=1.6,top="a3b1b0",socle=[.4,"85827b"],
        open=[[2,round(-34.+17.*i,1),.1,4.2,4.2,"gate","5f6a70"] for i in range(5)],aerial=1)],
    254907591: [dict(rect=[1473.86,629.17,71.,11.,2.42],eaves=4.6,wall="cfc9bc",fabric="plaster",roof="gable",rise=1.8,top="9aa9ab",socle=[.4,"85827b"],
        open=_row(2,11,-34.,34.,1.5,1.7,1.5)+[[1,0.,.1,3.2,3.2,"gate","5f6a70"]],aerial=1)],
    254907491: [dict(rect=[1389.,740.93,64.6,11.3,2.47],eaves=5.6,wall="cdbfaa",fabric="plaster",roof="gable",rise=2.4,top="b01c2a",socle=[.4,"85827b"],
        open=[q for y in (1.3,3.7) for s in (0,2) for q in _row(s,12,-31.,31.,y,1.5,1.3)],aerial=1)],
    254907418: [dict(rect=[1387.25,786.09,53.,15.6,.88],eaves=5.6,wall="cdbfaa",fabric="plaster",roof="gable",rise=2.6,top="b01c2a",socle=[.4,"85827b"],
        open=[q for y in (1.3,3.7) for s in (0,2) for q in _row(s,9,-25.,25.,y,1.5,1.3)],aerial=1)],
}
NUMBERS = {31141211:"5А",356896563:"7А"}
NAMES = {31141211:"Гранитная мастерская",356896563:"Нижняя оптовая база"}
# Outlines used for map, address search and planting when a site has several volumes.
MAIN = {377428840:0,356895749:0,377428841:0,356896811:0,254907425:0}

# Concrete walls: points, kind, height, colour, posts, spacing.
SLAB,SLAB_POST = "e0d6c1","c9bfa9"
ROAD.lines = [
    ([(1299.6,330.4),(1303.2,334.5)],"slab",2.35,SLAB,SLAB_POST,2.7),
    ([(1306.7,338.5),(1313.1,345.8)],"slab",2.35,SLAB,SLAB_POST,2.7),
    ([(1318.6,352.1),(1337.4,373.5)],"slab",2.35,SLAB,SLAB_POST,2.7),
    ([(1341.8,378.5),(1345.3,382.5)],"slab",2.35,SLAB,SLAB_POST,2.7),
    ([(1299.6,330.4),(1262.,361.8),(1240.6,382.4)],"slab",2.35,SLAB,SLAB_POST,2.8),
    # Leaves of the open gate at 5A, swung towards the road.
    ([(1303.4,334.3),(1305.,332.9)],"sheet",2.1,"b9bcb8","6b6e6c",2.2),
    ([(1306.9,338.3),(1308.5,336.9)],"sheet",2.1,"b9bcb8","6b6e6c",2.2),
    # Grey wall along the lane behind number 9.
    ([(1396.3,530.4),(1410.,516.6),(1424.5,502.6),(1437.,491.)],"slab",2.4,"c2ad90","a8977c",2.8),
    # White wall in front of the large hall, towards the court.
    ([(1412.4,396.4),(1449.2,438.2)],"slab",2.3,"ddd3bf","c8beaa",2.8),
    # Green sheets between the two buildings of number 13.
    ([(1482.2,543.9),(1484.,546.1)],"sheet",1.75,"1f7a4f","1a5a3c",2.4),
    ([(1488.,551.),(1490.,553.5)],"sheet",1.75,"1f7a4f","1a5a3c",2.4),
    # Car park on Dobrolyubova: low green rails.
    # The gateway by the gatehouse stays open, the lane passes west of the rails.
    ([(1240.6,345.),(1241.8,331.),(1244.8,312.4)],"rails",1.45,"5fae83","478a66",2.9),
    ([(1245.4,305.8),(1245.8,300.6),(1262.6,299.4),(1287.4,317.6),(1297.4,329.6)],"rails",1.45,"5fae83","478a66",2.9),
]
GATES = [dict(x=1455.3,z=444.6,a=.85,w=5.2,h=2.,c="2f56a8",post="33539a",kind="flat")]
BOOTHS = [
    # x, z, width, depth, angle, height, wall, roof
    [1452.2,441.3,3.4,3.2,A,2.7,"d9dad4","2f56a8"],
    [1249.8,303.4,3.2,3.,-1.45,2.6,"d5dad6","7b8a5c"],
]
ARCH = dict(a=[1370.8,410.],b=[1373.6,414.3],h=5.2,word="ОПТОВАЯ БАЗА",small="НИЖНЯЯ")
SHELTER = dict(rect=[1469.6,563.,14.,11.,2.406],h=4.8,rise=2.9,c="2a2726")
# Overhead line on the odd side. Pole near 5A, at the cafe and at 13 are on the pictures.
# Between them the wires cross to the even side: no pole stands in front of 7.
POLES = [(1262.2,287.6),(1282.,308.8),(1301.6,328.9),(1341.4,336.9),(1378.2,379.),
         (1392.8,420.6),(1414.8,446.2),(1435.4,470.8),(1454.4,493.6),(1475.8,515.6),(1494.4,535.6),(1511.7,552.4)]

ASPHALT,GRAVEL = ("paved",.92),("dirt",.9)
# Yards in the order they are laid, taken from the overhead picture and the panoramas.
YARDS = [
    ([(1300.4,329.8),(1345.6,381.8),(1356.4,372.4),(1311.2,320.6)],ASPHALT),
    # Threshold of the open gate at 5A.
    ([(1302.,332.8),(1308.4,340.2),(1303.6,344.6),(1297.2,337.2)],ASPHALT),
    ([(1262.4,362.6),(1299.,332.),(1341.,379.),(1322.,391.),(1284.,428.),(1270.,421.),(1244.,384.)],GRAVEL),
    ([(1342.,378.),(1367.4,407.),(1376.,417.),(1396.,440.6),(1413.,461.),(1428.6,478.4),(1441.,470.4),(1354.8,370.4)],ASPHALT),
    ([(1371.,407.6),(1366.4,412.),(1346.,429.),(1330.,432.),(1341.4,442.),(1339.4,453.),(1362.8,474.4),(1326.,503.),(1277.,506.),(1272.,494.),(1310.,462.),(1325.,441.),(1344.,430.),(1366.,418.),(1375.,413.4)],ASPHALT),
    ([(1240.,301.),(1262.,301.),(1286.6,319.),(1297.,330.6),(1262.,360.),(1240.,380.6),(1228.,376.),(1240.,349.),(1239.6,331.)],GRAVEL),
    ([(1288.,209.),(1294.,206.),(1322.,236.),(1350.,280.),(1360.,318.),(1356.,319.),(1345.,282.),(1318.,240.)],GRAVEL),
    ([(1330.,216.),(1346.,220.6),(1380.,247.),(1398.,258.),(1412.,250.6),(1420.6,256.),(1430.,266.4),(1420.,280.),(1408.,274.),(1398.,262.6),(1377.,250.),(1344.,224.)],GRAVEL),
    ([(1443.,300.),(1497.,257.),(1492.,250.6),(1487.,254.),(1441.,293.)],GRAVEL),
    ([(1482.8,544.4),(1489.8,553.2),(1482.4,560.),(1470.,575.),(1458.,590.),(1446.,580.),(1462.,562.),(1476.,550.)],GRAVEL),
    ([(1447.6,497.6),(1456.4,507.4),(1450.,520.),(1434.,516.),(1428.,502.),(1438.,494.)],GRAVEL),
    ([(1449.6,438.6),(1459.,449.4),(1451.6,456.),(1440.,443.4),(1424.,426.),(1433.,408.4)],GRAVEL),
]
# Views of 3, 4 and 6A that the panoramas show without trees.
CLEAR = [[(1257.,242.),(1269.,242.),(1269.,252.),(1257.,252.)],[(1216.,218.),(1227.,213.),(1230.,226.),(1213.,234.)],[(1184.,157.),(1198.,164.),(1208.,179.),(1200.,184.),(1184.,170.)],
         [(1262.,259.),(1266.,263.),(1287.,247.),(1272.,235.)],
         [(1507.,543.),(1478.,541.),(1484.,560.),(1499.,576.),(1510.,564.)],[(1478.,547.),(1490.,536.),(1473.,521.),(1460.,530.)]]
# Grass strip between the wall and the apron stays below the maples of the lane.
LANE = [(1446.,478.),(1436.,486.),(1424.,494.6),(1400.,515.),(1384.,532.),(1370.,549.),(1361.,558.)]
MAPLE,LINDEN,BIRCH,ROWAN,LILAC,HAZEL,POPLAR = 4,3,0,5,7,9,10.5
ROAD.plants_world = [
    *[(1326.-9.4*i+1.2*math.sin(i*2.),404.6+8.2*i+.9*math.sin(i*3.),(MAPLE,LINDEN,MAPLE,BIRCH)[i%4],.92+.12*math.sin(i*2.2)) for i in range(9)],
    *[(x,z,k,s) for x,z,k,s in ((1284.6,264.8,MAPLE,1.2),(1291.4,271.6,LINDEN,1.24),(1298.8,279.6,MAPLE,1.25),(1305.6,288.2,LINDEN,1.16),
        (1296.,263.4,LINDEN,1.12),(1304.6,272.4,MAPLE,1.18),(1312.6,282.4,BIRCH,1.12),(1315.6,296.6,MAPLE,.98),
        (1276.,298.4,LINDEN,1.16),(1286.6,309.,MAPLE,1.1),(1268.4,290.8,MAPLE,1.14))],
    # Bushes in front of the wall, seen left of the gatehouse.
    (1322.6,361.6,LILAC,.8),(1327.4,367.,HAZEL,.85),(1331.6,372.4,LILAC,.78),(1385.1,413.2,2,.17),
    # Birches at the right wall of 6A.
    (1278.6,251.4,BIRCH,1.06),(1281.6,255.,BIRCH,1.12),(1284.2,250.6,BIRCH,1.),(1287.,255.4,BIRCH,1.1),(1291.,252.6,BIRCH,1.04),(1280.6,259.6,BIRCH,.96),(1286.4,260.4,LINDEN,1.),
    # Lombardy poplars between Dobrolyubova and the car park.
    *[(x,z,POPLAR,k) for x,z,k in ((1247.8,291.8,1.62),(1249.2,290.6,1.7),(1250.6,292.2,1.58),(1249.9,293.6,1.5),(1255.4,291.4,1.5),(1256.3,290.7,1.42),(1260.6,290.2,1.2),(1261.3,290.8,1.12),(1267.,294.6,1.28),(1267.8,295.2,1.2),(1272.2,300.6,1.42),(1273.,301.2,1.36))],
    # Bushy trees left of the front of 6A.
    (1262.4,246.6,MAPLE,.74),(1266.,243.2,LILAC,1.2),(1259.4,249.8,MAPLE,.62),
    # A low birch at the left corner of 13.
    (1507.6,563.4,BIRCH,.42),(1509.4,566.6,BIRCH,.3),
    # Thick maple shoots all along the rails of the car park.
    *[(round(1242.9-.105*i+.35*math.sin(i*2.),2),round(314.2+.92*i,2),HAZEL,.46+.09*math.sin(i*1.7)) for i in range(32)],
]


def _thicket():
    """Closed band of maples between number 9 and the lane, as wide as the crowns
    on the overhead picture, and the trunks along the wall seen from the lane."""
    rng = np.random.default_rng(9)
    street = Street(LANE,9)
    out = []
    for d,first,last,step,kinds,size in ((4.6,18.,104.,4.3,(MAPLE,MAPLE,LINDEN),1.02),(8.9,38.,106.,4.7,(MAPLE,),1.),(13.4,52.,100.,5.2,(MAPLE,MAPLE,BIRCH),.98),
                                         (-5.1,34.,72.,6.2,(MAPLE,),.92),(3.3,20.,104.,3.6,(HAZEL,LILAC,HAZEL),.72),(11.2,48.,104.,5.6,(HAZEL,LILAC),.85)):
        for i,s_ in enumerate(np.arange(first,last,step)):
            x,z = street.at(float(np.clip(s_+rng.uniform(-.9,.9),0,street.cum[-1])),d+rng.uniform(-.7,.7))
            out.append((x,z,kinds[i%len(kinds)],size*rng.uniform(.84,1.14)))
    return out


ROAD.plants_world += _thicket()
GRASS = ("grass",1.)
# The survey draws the lane 8 m further north, under the trees.
YARDS.append(([(1441.,472.),(1431.,478.6),(1418.6,487.6),(1394.4,508.),(1376.4,526.),(1363.,542.),(1354.,555.),(1366.,566.),(1378.,556.),(1392.,539.),(1406.6,522.4),(1430.,502.6),(1444.,492.6)],GRASS))
YARDS.append(([(1444.,475.6),(1434.4,483.8),(1422.4,492.4),(1398.2,512.8),(1382.2,530.),(1368.,547.4),(1359.,556.),(1363.,560.4),(1372.,550.8),(1386.,534.2),(1401.8,517.2),(1425.6,496.8),(1437.6,488.2),(1448.,480.4)],GRAVEL))
# Lawn between the lane and the rails of the car park.
YARDS.append(([(1242.,313.6),(1244.6,313.6),(1241.6,331.),(1240.4,345.),(1237.,345.),(1238.6,331.)],GRASS))
# Fire pond behind 6A, its outline on the overhead picture.
POND = [(1351.2,244.6),(1355.2,246.4),(1360.,250.6),(1365.4,255.),(1371.2,260.),(1376.6,266.6),(1371.4,271.),(1362.4,274.8),(1354.4,276.),(1349.,272.8),(1343.4,266.6),(1338.8,260.),(1339.4,256.8),(1342.6,252.6),(1346.6,249.)]


def rects():
    return [v["rect"] for group in SITES.values() for v in group]


def corners(r, grow=0.):
    x,z,w,d,a = r
    c,s = math.cos(a),math.sin(a)
    w,d = w+2*grow,d+2*grow
    return [(x+i*w*c-j*d*s,z+i*w*s+j*d*c) for i,j in ((-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5))]


def _inside(points, poly):
    q = np.asarray(points,float)
    out = np.zeros(len(q),bool)
    for (x0,z0),(x1,z1) in zip(poly,poly[1:]+poly[:1]):
        if z0==z1:continue
        out ^= ((z0>q[:,1])!=(z1>q[:,1]))&(q[:,0]<(x1-x0)*(q[:,1]-z0)/(z1-z0)+x0)
    return out


def _ground():
    if not hasattr(_ground,"area"):
        from shapely import Polygon,unary_union
        _ground.area = unary_union([Polygon(p).buffer(0).buffer(2.3) for p,(name,_) in YARDS if name!="grass"])
    return _ground.area


def _open(points):
    """No trunks in yards, buildings and in front of the frontages."""
    out = np.zeros(len(points),bool)
    from shapely import contains_xy
    q = np.asarray(points,float)
    out |= contains_xy(_ground(),q[:,0],q[:,1])
    for poly in CLEAR+[POND]:
        out |= _inside(points,poly)
    for r in rects():
        out |= _inside(points,corners(r,1.8))
    q = np.asarray(points,float)
    for x,z in POLES+[(b[0],b[1]) for b in BOOTHS]:
        out |= np.hypot(q[:,0]-x,q[:,1]-z)<2.6
    return out


ROAD._open = _open
ROAD.outlines = lambda: {i:(v["rect"],{}) for i,v in enumerate(q for g in SITES.values() for q in g)}
ROAD.verge_width = 5.9


def level(v, hgt, x0, z0, step, ht, road):
    nz,nx = hgt.shape
    x,z,w,d,a = v["rect"]
    f = [np.ravel(ht(np.array([x-(d*.5+2.)*math.sin(a)+u*w*math.cos(a)]),np.array([z+(d*.5+2.)*math.cos(a)+u*w*math.sin(a)])))[0] for u in (-.4,0.,.4)]
    y = v["y"] = round(float(np.mean(f)),2)
    v["wall"] = warm(v["wall"],v["fabric"])
    r = math.hypot(w,d)*.5+8
    i0,i1 = max(int((x-r-x0)/step),0),min(int((x+r-x0)/step)+2,nx)
    j0,j1 = max(int((z-r-z0)/step),0),min(int((z+r-z0)/step)+2,nz)
    gz,gx = np.mgrid[j0:j1,i0:i1]*step
    dx,dz = gx+x0-x,gz+z0-z
    c,s = math.cos(a),math.sin(a)
    o = np.hypot(np.maximum(abs(dx*c+dz*s)-w*.5,0),np.maximum(abs(dz*c-dx*s)-d*.5,0))
    k = np.clip(1-(o-1.2)/5.4,0,1)
    axis = road._path(0.).query(np.stack((gx+x0,gz+z0),-1))[0]
    k = k*k*(3-2*k)*np.clip((axis-5.6)/3.,0,1)
    hgt[j0:j1,i0:i1] += (y-hgt[j0:j1,i0:i1])*k
    return v


def warm(hexa, fabric):
    """Pale walls look blue under the open sky in the shade. The panoramas show
    them neutral there and cream in the sun: R/B 1.0 and 1.3 at number 7."""
    c = [int(hexa[i:i+2],16) for i in (0,2,4)]
    if fabric in ("steel_wall",) or max(c)<150 or max(c)-min(c)>34:
        return hexa
    m = sum(c)/3.
    return "%02x%02x%02x"%tuple(min(255,round(max(v,m*k) if k>1 else min(v,m*k))) for v,k in zip(c,(1.045,1.,.90)))


def settle(bl, hgt, x0, z0, step, ht):
    """After the seeded planting. Foundations level, houses at their frontage."""
    for b in bl:
        sites = next((q for q in (SITES,dobrolyubova.SITES,promyshlennaya.CORE) if b["id"] in q),None)
        if sites is None:continue
        group = [dict(v) for v in sites[b["id"]]]
        group = [level(v,hgt,x0,z0,step,ht,ROAD) for v in group]
        main = group[0]
        b["agd"] = group
        b["y"] = main["y"]
        if b["id"] in MAIN or b["id"] in dobrolyubova.MAIN or b["id"] in promyshlennaya.CORE:
            b["rect"],b["poly"] = list(main["rect"]),[]
        if b["id"] in NUMBERS:
            b["street"],b["number"] = "улица Агадуллина",NUMBERS[b["id"]]
        b["name"] = NAMES.get(b["id"],b["name"])


def pond(hgt, wm, wl, dirt, mask, x0, z0, step, ht):
    """After the seeded planting. A pale bank of trodden soil runs round the water."""
    from scipy import ndimage as nd
    mk = mask([POND],q=2)
    lvl = round(float(min(np.ravel(ht(x,z))[0] for x,z in POND))-.45,2)
    g = mk[::step,::step]>.5
    g = np.pad(g,((0,hgt.shape[0]-g.shape[0]),(0,hgt.shape[1]-g.shape[1])))
    into,out = nd.distance_transform_edt(g)*step,nd.distance_transform_edt(~g)*step
    hgt[g] = lvl-np.minimum(into[g]*.3,1.9)
    k = np.clip(1-out/7.,0,1)**1.4*(~g&(out<7.))
    hgt += (lvl+.14+out*.09-hgt)*k
    near = nd.distance_transform_edt(mk<.5)
    np.maximum(wm,mk,out=wm)
    np.maximum(dirt,(near>0)*np.clip((3.-near)/1.2,0,1)*.75,out=dirt)
    dirt *= 1-mk
    wl.append(dict(y=lvl,poly=[list(p) for p in POND],late=True))


def meadow(hm, x0, z0):
    """Unmown verges: tall grass along the kerb on every panorama."""
    axis = ROAD._path(0.)
    zz,xx = np.mgrid[250:640,1160:1500]
    cut = np.s_[250-z0:640-z0,1160-x0:1500-x0]
    d = axis.query(np.stack((xx+.5,zz+.5),-1))[0]
    k = np.clip((d-3.8)/1.2,0,1)*np.clip((13.-d)/3.,0,1)
    k = np.maximum(k,np.clip(1.4-np.hypot(xx-1492.,zz-553.)/14.,0,1))
    hm[cut] *= 1-.86*k


def dropped(q):
    """The pictures show no raised kerb along the apron of 5A, 7, 7A and 9."""
    d = OUT
    p = [(q.real-d[0]*2.2,q.imag-d[1]*2.2)]
    # Nor along the verge of 13.
    if abs(q-complex(1497.,540.))<27 and _inside([(q.real,q.imag)],[(1474.,503.),(1524.,556.),(1500.,590.),(1450.,540.)])[0]:
        return True
    return bool(_inside(p,YARDS[0][0])[0] or _inside(p,_apron())[0]) or agadullina_outer.dropped(q) or dobrolyubova.dropped(q) or promyshlennaya.dropped(q)


def bare(q):
    return promyshlennaya.bare(q) or zavodskaya.bare(q) or bugulminskaya.bare(q) or any(k.bare(q) for k in quarters())


def unlined(q):
    """Carriageways without a painted line on the panoramas."""
    return any(k.unlined(q) for k in quarters() if hasattr(k,"unlined"))


def _apron():
    return next(p for p,_ in YARDS if p[0]==(1342.,378.))


# x, z and the direction of the bonnet. The places vary from picture to picture.
CARS = [(1328.4,357.6,.66,.75),(1314.6,342.8,-.66,-.75),(1333.8,363.8,.66,.75),(1360.6,390.2,.66,.75),(1392.6,430.,.74,-.67),
        (1399.6,438.2,.74,-.67),(1411.4,466.4,.74,-.67),(1424.4,268.4,-.5,-.87)]
CARS += [(1250.+4.1*i,318.5+3.2*i,.63,-.78) for i in range(7)]+[(1246.6+4.1*i,341.4+1.7*i,.63,-.78) for i in range(4)]


def park(d, stalls):
    stalls.extend(list(c) for c in CARS+agadullina_outer.CARS+dobrolyubova.CARS+promyshlennaya.CARS+works_belinskogo.CARS+private_mira.CARS+zavodskaya.CARS)


def furniture():
    out = ROAD.furniture()
    out["gates"] += GATES
    extra = agadullina_outer.furniture()
    out["fences"] += extra["fences"]
    street = dobrolyubova.furniture()
    out["fences"] += street["fences"]+promyshlennaya.ROAD.furniture()["fences"]+zavodskaya.ROAD.furniture()["fences"]
    works = street["works"]
    plots = []
    for k in quarters():
        plots.append(k.plot_set())
        out["fences"] += k.precast() if hasattr(k,"precast") else []
        for key,rows in k.works().items():works.setdefault(key,[]).extend(rows)
    works.setdefault("grass",[]).extend(private_pugach.tufts())
    street["works"]["posts"] += [list(p) for p in promyshlennaya.POLES]
    out["works"] = dict(extra["works"],**street["works"],booths=BOOTHS,arch=ARCH,shelter=SHELTER,poles=[list(p) for p in POLES],plots=plots)
    return out


def surfaces(paved, stone, dirt, x0, z0):
    paint(YARDS,paved,stone,dirt,x0,z0)


def paint(yards, paved, stone, dirt, x0, z0):
    from PIL import Image,ImageDraw
    layer = dict(paved=paved,stone=stone,dirt=dirt)
    h,w = paved.shape
    q = 4
    for poly,(name,value) in yards:
        xs,zs = [p[0] for p in poly],[p[1] for p in poly]
        i0,i1 = int(min(xs)-x0)-3,min(int(max(xs)-x0)+4,w)
        j0,j1 = int(min(zs)-z0)-3,min(int(max(zs)-z0)+4,h)
        im = Image.new("L",((i1-i0)*q,(j1-j0)*q))
        ImageDraw.Draw(im).polygon([((x-x0-i0)*q,(z-z0-j0)*q) for x,z in poly],fill=255)
        k = np.asarray(im.resize((i1-i0,j1-j0),Image.BOX),float)/255.
        cut = np.s_[j0:j1,i0:i1]
        if name=="dirt":
            # Gravel does not cover the carriageway or the lanes.
            k = k*(1-np.clip(paved[cut]*1.6,0,1))
            zz,xx = np.mgrid[cut]
            value = value-.12*(.5+.5*np.sin(xx*.21+zz*.13)*np.sin(zz*.17-xx*.07))
        for key,m in layer.items():
            if key!=name:
                m[cut] *= 1-k
        if name=="grass":continue
        layer[name][cut] = np.maximum(layer[name][cut],k*value)


def relocate(tr, road, bare_at, height, taken_by, west, east, seed, title, reach=150.):
    """Trees that stand in the drawn yards move to lawns near by, rows keep their order."""
    from scipy.spatial import cKDTree
    solid = road.solid()
    from near import Near,draw
    discs = [(tuple(r[:2]),r[2]) for r in solid.tolist()]
    index,axis = cKDTree(solid[:,:2]),road._path(0.)
    plants = np.array(road.plants_world,float)
    if east:plants = plants[plants[:,0]<east]
    elif west:plants = plants[plants[:,0]>=west-3.]
    spots,taken = cKDTree(plants[:,:2]),cKDTree(tr[:,[0,2]])
    rng = np.random.default_rng(seed)
    def held(q, slack=0.):
        return any(math.dist(discs[i][0],q)<discs[i][1]+slack for i in index.query_ball_point(q,3.6+slack))
    d = axis.query(tr[:,[0,2]])[0]
    near = np.flatnonzero(d<reach)
    bare = np.zeros(len(tr),bool)
    bare[near] = bare_at(tr[near][:,[0,2]])
    fresh,moved = Near(3.),0
    reaches = 12.+np.arange(14000)*.007
    def clear(points):
        away = axis.query(points)[0]
        ok = (away>9.)&(away<170.)
        if east:ok &= ~(points[:,0]>east)
        if west:ok &= ~(points[:,0]<west)
        return ok
    def lawn(p):
        return not (held(p,1.) or fresh.near(p,3.) or taken.query(p)[0]<3. or spots.query(p)[0]<3. or taken_by(*p) or bare_at([p])[0])
    for i in near:
        q = float(tr[i,0]),float(tr[i,2])
        if not (bare[i] or d[i]<road.verge_width or held(q) or spots.query(q)[0]<2.4):continue
        p = draw(rng,q,reaches,clear,lawn)
        if p is None:
            raise ValueError(("no lawn for a tree",*q))
        tr[i,0],tr[i,2],tr[i,1] = *p,height(*p)-.12
        fresh.add(p)
        moved += 1
    rows = [(x,height(x,z)-.1,z,k,size,rng.uniform(0,6.283)) for x,z,k,size in plants]
    print("Agadullina",title+":",moved,"trees moved,",len(rows),"planted",flush=True)
    return np.vstack((tr,np.array(rows))).astype("<f4")


def trees(tr, ht, way, bm, x0, z0):
    # The new foundations moved the ground under some trunks.
    k = (tr[:,0]>1225)&(tr[:,0]<1496)&(tr[:,2]>220)&(tr[:,2]<840)
    tr[k,1] = ht(tr[k,0],tr[k,2])-.12
    # Birches, not spruces, stand on the right of 6A.
    k = (tr[:,0]>1268)&(tr[:,0]<1320)&(tr[:,2]>195)&(tr[:,2]<262)&(tr[:,3]==2)
    tr[k,3] = 0
    def taken(x, z):
        j,i = int(z-z0),int(x-x0)
        return way[j,i]>.12 or bm[max(j-3,0):j+4,max(i-3,0):i+4].max()>.1 or bool(_inside([(x,z)],POND)[0])
    return relocate(tr,ROAD,_open,lambda x,z:float(np.ravel(ht(x,z))[0]),taken,None,1494.,1122,"core")


def lamps(rows):
    """Without the lamps that the panoramas do not show: the corner of Vesyolaya, the mouth of
    Karla Marksa, the corner of Aivazovskogo and the crossing above the far Ovrazhnaya. No
    picture shows any along the far Ovrazhnaya itself."""
    bare = ((2542.25,1082.45),(3354.55,222.91),(620.91,2394.38),(4230.03,1924.35),(4230.7,1938.95),(4276.13,1952.22))
    line = np.array(private_ovrazhnaya.LINES_OV,float)
    road = np.vstack([p+(q-p)*np.linspace(0.,1.,30)[:,None] for p,q in zip(line,line[1:])])
    ravine = lambda q:np.hypot(*(road-q[:2]).T).min()<9.
    return [q for q in rows if min(math.dist(q[:2],p) for p in bare)>1.5 and not ravine(q)]


STRAY,GROVE = (2050.3,693.3),(2004.,714.)


def verge(rows, clear, near):
    """Roadside trees leave the aprons and yards for the lawns behind."""
    from scipy.spatial import cKDTree
    south = agadullina_outer.ROAD
    streets = [ROAD,south,dobrolyubova.ROAD,promyshlennaya.ROAD]
    index,axis = cKDTree(np.vstack([r.solid() for r in streets])[:,:2]),cKDTree(np.vstack([r._path(0.).data for r in streets]))
    _open = lambda q:globals()["_open"](q)|agadullina_outer._open(q)|dobrolyubova._open(q)|promyshlennaya._open(q)
    rng = np.random.default_rng(1123)
    fresh,out = [],[]
    blocks = quarters()
    lanes = cKDTree(np.vstack((promyshlennaya._axis.data,zavodskaya._axis.data,*[k.lane_tree().data for k in quarters()])))
    for row in rows:
        x,z = row[0],row[2]
        # Seeded birch in front of Vysokovoltnaya, not on pan:ks_s1141h31475302: it joins the grove behind.
        if math.dist((x,z),STRAY)<1.5:
            out.append((*GROVE,*row[3:]))
            continue
        if any(k.seen_open(x,z) for k in blocks):continue
        if any(k.unplanted(x,z) for k in blocks if hasattr(k,"unplanted")):continue
        # No picture of these streets shows a planted roadside row.
        if lanes.query((x,z))[0]<10.5 and not 1440<x<1560:
            continue
        if bugulminskaya.open_(x,z):
            continue
        # Open grass of the panoramas on both sides of an asphalt road.
        if any(k._slope([(x,z)])[0] or k._bald([(x,z)])[0] for k in quarters()):
            continue
        if axis.query((x,z))[0]>90 or not _open([(x,z)])[0] and index.query((x,z))[0]>2.:
            out.append(row)
            continue
        for _ in range(8000):
            p = x+rng.uniform(-60,60),z+rng.uniform(-60,60)
            if axis.query(p)[0]<11. or index.query(p)[0]<3.4 or _open([p])[0]:continue
            if not clear(complex(*p)) or near(p)<3.6 or any(math.dist(p,o)<4.2 for o in fresh):continue
            fresh.append(p)
            out.append((p[0],p[1],*row[3:]))
            break
        else:
            raise ValueError(("no lawn for a roadside tree",x,z))
    print("Agadullina: roadside trees moved",len(fresh),flush=True)
    return out


import agadullina_outer  # the other half reads the tables above
import dobrolyubova
import promyshlennaya
import private_quarter
import bugulminskaya
import private_south
import private_west
import private_forest
import private_svoboda
import private_svoboda_north
import private_novo
import private_vesel
import private_svetlaya
import private_gazovikov
import private_geofizikov
import private_narodnaya
import private_lanes
import private_volgogradsky
import private_razina
import private_chishma
import private_pismo
import private_pryam
import private_marx
import private_kamala
import works_belinskogo
import private_pugach
import private_yakov
import private_kolhoz
import private_far
import private_mira
import private_lesop
import private_ovrazhnaya
import private_gubkina
import private_halikova
import private_kirzavod
import zavodskaya
import private_sovhoz


def quarters():
    return [private_quarter.QUARTER,private_south.QUARTER,private_west.QUARTER,private_forest.QUARTER,private_svoboda.QUARTER,private_svoboda_north.QUARTER,private_novo.QUARTER,private_vesel.QUARTER,private_svetlaya.QUARTER,private_gazovikov.QUARTER,private_geofizikov.QUARTER,private_narodnaya.QUARTER,private_lanes.QUARTER,private_volgogradsky.QUARTER,private_razina.QUARTER,private_chishma.QUARTER,private_pismo.QUARTER,private_pryam.QUARTER,private_marx.QUARTER,private_kamala.QUARTER,works_belinskogo.QUARTER,private_pugach.QUARTER,private_yakov.QUARTER,*private_kolhoz.QUARTERS,*private_far.QUARTERS,private_mira.QUARTER,private_lesop.QUARTER,private_ovrazhnaya.QUARTER,private_gubkina.QUARTER,private_halikova.QUARTER,private_kirzavod.QUARTER,private_sovhoz.QUARTER]
