"""Promyshlennaya street from the depot at Bugulminskaya to the yards beyond 1A.

Seen on panoramas of May 2025 (keys pan:ks_s1079, _b, _c, _d, _e, _f and
h254907296, h254907440, h254907477, h254907560, h254907638, h298781551): fronts
of 12, 11, 2, 1A and building 13, the blue sheet fence, both relief concrete
walls with their birches, the row of spruces. Yards, roofs and the lock-ups
follow the overhead picture (`aerial`), walls there are estimates.
CORE lies on the inner map, OUTER on the map of the outer city; records are
those of tools/agadullina.py. The painted hall on the corner of Agadullina is
listed in tools/agadullina_outer.py.
"""
import math
import numpy as np
import agadullina as north
from agadullina import _row,_inside,corners,ASPHALT,GRAVEL,MAPLE,LINDEN,BIRCH,ROWAN,LILAC,HAZEL
from agadullina_outer import _lockups,_doors,_belt,SPRUCE
from private_street import Street

ROAD = Street([(1048.,1007.),(1059.,993.),(1079.,976.),(1135.,928.),(1539.,591.),(1554.,570.),(1788.,366.),(1805.,357.),(1931.,243.),(1951.,226.),(2128.,63.)],1079)
ROAD.verge_width = 4.4
YELLOW,WHITEWASH,RUST,TEAL = "e2b01c","e6e5df","74342c","2e8f8a"


def _shift(rect, along, out=0.):
    """Rectangle moved in its own frame: along the front, then outwards."""
    x,z,w,d,a = rect
    return [round(x+along*math.cos(a)-out*math.sin(a),2),round(z+along*math.sin(a)+out*math.cos(a),2),w,d,a]


def _shed(rect, eaves, wall, fabric, top, rise=1.8, doors=(), windows=0, **more):
    w = rect[2]
    return dict(rect=rect,eaves=eaves,wall=wall,fabric=fabric,roof="gable",rise=rise,top=top,socle=[.4,"85827b"],aerial=1,
                open=_doors(0,doors,3.4,min(3.4,eaves-.6),"5f6a70")+(_row(2,windows,-w*.5+3,w*.5-3,1.7,1.7,1.4) if windows else []),**more)


def _ruin(rect, h, tint):
    """Four walls with empty window holes."""
    x,z,w,d,a = rect
    out = []
    for u,v,l,turn in ((0.,d*.5,w,0.),(0.,-d*.5,w,math.pi),(w*.5,0.,d,-math.pi*.5),(-w*.5,0.,d,math.pi*.5)):
        c = [round(x+u*math.cos(a)-v*math.sin(a),2),round(z+u*math.sin(a)+v*math.cos(a),2)]
        n = int(l//6.2)
        out.append(dict(rect=[*c,l,.5,round(a+turn,4)],eaves=h,wall=tint,fabric="brickw",roof="flat",top="7d776d",socle=[.4,"85786c"],aerial=1,
                        open=[[s,round(l*((i+.5)/n-.5),2),1.6,2.4,2.2,"plate","23211f"] for s in (0,2) for i in range(n)]))
    return out


# Open ground on the overhead picture; the last one is a thicket on the panorama
# from Neftyanikov too (pan:atmos_s1020_b1).
DROP = {254907518,254907585,528748148}


OFFICE = [1172.3,849.8,33.7,13.6,2.43-math.pi]
AXES = (-13.1,-9.7,-6.3,.6,4.1,7.5,10.9,14.3)
CORE = {
    # Number 12, office of three storeys between two clumps of spruces. The
    # words along the roof cannot be read and are left out.
    254907477: [dict(rect=OFFICE,eaves=10.5,wall="d9ceb4",fabric="concrete_panel",roof="hip",rise=2.5,top="2f8cc8",verge="35a08f",socle=[.6,"a59c8c"],
        panels=[[0,x,y,1.9,1.25,.04,"5d7295","enamel"] for x in (*AXES,-2.8) for y in (3.,6.2)]+[[s,0.,10.05,w,.5,.12,"35a08f","enamel"] for s,w in ((0,33.9),(1,13.8),(3,13.8))],
        open=[[0,x,y,1.8,1.75,"window"] for x in (*AXES,-2.8) for y in (1.1,4.3,7.5) if x!=-2.8 or y>2]+[[0,-2.8,.55,4.2,2.3,"panes",4]]
            +_row(2,9,-15.,15.,1.1,1.6,1.7)+_row(2,9,-15.,15.,4.3,1.6,1.7)+_row(2,9,-15.,15.,7.5,1.6,1.7)+[[s,x,y,1.6,1.7,"window"] for s in (1,3) for x in (-3.4,3.4) for y in (1.1,4.3,7.5)],
        lean=[[0,-2.8,3.,5.4,2.,"5a7ea6"]],steps=[[0,-2.8,5.4,1.8,.55]])],
    # Number 11: yellow house under a grey hipped roof, the cream hall with the
    # green edge and the block behind them.
    254907560: [
        dict(rect=[1198.3,906.5,30.,12.,.865],eaves=3.5,wall=YELLOW,fabric="plaster",roof="hip",rise=2.9,top="b2b8b8",verge="8d9391",socle=[.5,"9b8f77"],
            open=_row(0,9,-13.5,13.5,1.2,1.3,1.5)+_row(2,8,-13.,13.,1.2,1.3,1.5)+_row(3,3,-4.,4.,1.2,1.3,1.5)),
        dict(rect=[1208.6,888.,15.9,16.2,2.36],eaves=4.5,wall="e6bf62",fabric="plaster",roof="gableend",rise=2.5,top="2f9d8c",verge="2c8a5e",socle=[.4,"a08f6a"],
            open=[[1,0.,.1,3.4,3.2,"gate","5f6a70"],[2,3.,.1,3.4,3.2,"gate","5f6a70"]]),
        dict(rect=[1215.7,923.4,18.2,13.4,.865],eaves=5.2,wall="9c5743",fabric="brickw",roof="gable",rise=1.8,top="1e4d55",socle=[.4,"85786c"],
            open=_row(0,4,-6.,6.,1.6,1.6,1.5)+[[1,0.,.1,3.2,3.2,"gate","5f6a70"]],aerial=1)],
    377278116: [_shed([1231.6,873.3,19.,9.4,-.7],3.2,"9a7a63","brickw","6f5f55",1.,(-5.,3.))],
    377278118: [_shed([1254.6,857.4,16.4,15.2,.88],4.6,"a89a88","brickw","3f3634",1.4,(-3.,4.))],
    254907479: [_shed([1289.7,838.,44.4,37.7,2.43],7.4,"bfc8c6","steel_wall","9fb0af",3.2,(-14.,0.,14.))],
    254907632: [_shed([1241.5,799.3,38.,11.2,.85],4.4,"c4bcab","plaster","9dadad",2.,(-12.,8.),8)],
    254907313: [_shed([1265.4,756.2,29.9,16.5,.86],4.8,"b9b2a3","stone","98a8a8",2.,(-8.,6.),6)],
    254907298: [_shed([1294.8,770.8,59.6,13.6,2.43],4.6,"c9c0ae","plaster","98a8a8",2.,(-20.,0.,20.),11)],
    254907577: [_shed([1283.9,732.,39.5,13.,.91],4.6,"b9b2a3","stone","8f9a99",1.8,(-12.,2.,13.),8)],
    # Houses along the south side on the overhead picture.
    254907455: [_shed([1440.,706.3,26.2,13.3,-.68+math.pi],4.6,"dcd3bd","plaster","2f86c4",2.4,(6.,),6)],
    254907573: [_shed([1470.9,680.5,32.2,11.4,-.69+math.pi],3.8,"b3aa9b","stone","8d8980",1.,(-10.,0.,10.))],
}
CORE.update({
    # Whitewashed workshop behind the relief wall, dark barred windows.
    254907384: [dict(rect=[1342.4,704.,66.,20.,-.6856],eaves=5.3,wall="e6e0d0",fabric="plaster",roof="gable",rise=2.1,top="8a9698",verge="6d6a63",socle=[.5,"a08a78"],
        open=_row(0,14,-29.,31.,1.5,1.9,1.9,"plate")+_row(2,12,-30.,30.,1.5,1.9,1.9,"plate")+[[3,0.,.1,3.6,3.6,"gate","5f6a70"],[1,-3.,.1,3.6,3.6,"gate","5f6a70"]])],
    # The survey joins four buildings into one of three storeys.
    254907273: [
        dict(rect=[1433.6,616.8,40.,17.,-.7],eaves=6.,wall="cfd2c8",fabric="steel_wall",roof="hip",rise=2.8,top="1f8a4e",verge="1b7441",socle=[.4,"85827b"],open=_row(0,8,-17.,17.,1.5,2.,1.6)+_doors(2,(-10.,8.),3.6,3.6,"5f6a70"),aerial=1),
        dict(rect=[1417.,634.6,15.6,26.,-.7],eaves=6.,wall="cfd2c8",fabric="steel_wall",roof="gableend",rise=2.4,top="1f8a4e",verge="1b7441",socle=[.4,"85827b"],open=_row(0,3,-6.,6.,1.5,2.,1.6)+_row(3,5,-11.,11.,1.5,2.,1.6),aerial=1),
        _shed([1398.4,662.,31.,14.,-.7],4.8,"c4c8c4","steel_wall","9fb2ba",2.,(-8.,6.),6),
        _shed([1431.4,664.4,25.6,9.6,-.7],3.2,"b9b2a3","stone","b0a79a",.7,(-8.,0.,8.))],
    254907545: [_shed([1346.1,897.9,68.7,24.8,-2.297],6.,"b9b2a3","concrete_panel","98a8a8",2.6,(-22.,0.,22.),12)],
})
NO2 = [1763.4,362.3,52.2,12.2,-.7255]
LONG = [1849.24,288.85,61.5,11.4,-.72]
CREAM = "e6d6a6"
OUTER = {
    # Number 2: cream siding under a long blue roof, a gable towards the road.
    254907440: [
        dict(rect=NO2,eaves=3.5,wall=CREAM,fabric="siding_wall",roof="gable",rise=2.9,top="2f72d8",verge="2a5fae",socle=[.45,"3558a8"],
            panels=[[0,20.2,.45,11.6,3.,.05,"d9dad6","siding_wall"]],
            open=[[0,x,1.05,1.25,1.4,"window"] for x in (-22.4,-14.6,2.8,5.6,8.4,17.6,23.)]+[[0,-19.2,.2,1.2,2.2,"door","6b3a33"],[0,1.,.2,1.15,2.2,"door","2f62b4"],[0,11.4,.2,1.2,2.2,"door","2f62b4"],[0,14.4,.15,2.4,2.6,"gate","5b3a36"]]
                +_row(2,12,-24.,24.,1.1,1.3,1.4)+[[s,0.,1.1,1.3,1.4,"window"] for s in (1,3)],lean=[[0,1.,2.5,1.9,1.1,"2f72d8"]]),
        dict(rect=[*_shift(NO2,-5.7,4.4)[:2],10.6,6.4,-.7255],eaves=3.5,wall=CREAM,fabric="siding_wall",roof="gableend",rise=2.8,top="2f72d8",verge="2a5fae",socle=[.45,"3558a8"],
            panels=[[0,.4,3.05,7.4,.95,.12,"efe3bd","siding_wall"]],open=[[0,-.1,.15,1.9,2.5,"door","5b352e"],[0,-3.8,1.05,1.3,1.45,"window"],[0,3.7,1.05,1.3,1.45,"window"],[0,0.,4.6,.6,.6,"window"]])],
    # Building 13 of 1A: two storeys of tan tiles, a white glazed porch.
    254907296: [dict(rect=[1785.09,304.5,57.74,12.01,.84],eaves=7.3,wall="c6a57e",fabric="concrete_panel",roof="gable",rise=1.7,top="2c4fb4",verge="d8d6cd",socle=[.5,"7b6a58"],
        panels=[[0,-1.7,3.05,5.6,1.15,2.2,"eceeec","enamel"],[0,-12.,.1,12.,1.5,.7,"e9e9e5","paint"]],
        open=[[0,x,y,1.65,1.55,"window"] for x in np.round(np.linspace(-26.6,26.6,20),2).tolist() for y in (1.2,4.75) if not (y<2 and -5<x<1.6)]+[[0,-1.7,.3,5.,2.7,"panes",5]]
            +[[2,x,y,1.65,1.55,"window"] for x in np.round(np.linspace(-26.,26.,14),2).tolist() for y in (1.2,4.75)]+[[1,0.,4.75,1.6,1.5,"window"]],steps=[[0,-1.7,5.6,1.6,.3]])],
    # The whitewashed row of 1A with the green mansard house at its near end.
    298781551: [
        dict(rect=_shift([*LONG[:2],42.6,11.4,-.72],8.6),eaves=3.9,wall=WHITEWASH,fabric="plaster",roof="gable",rise=1.1,top="9a978f",verge="8b8880",socle=[.35,"8e8a81"],
            open=[[0,x,.75,1.35,1.95,"window"] for x in (-19.6,-12.,-5.1,-1.8)]+[[0,3.8,.1,4.2,3.2,"gate",RUST],[0,15.8,.1,3.6,2.5,"gate",RUST]],
            lean=[[0,3.8,3.35,4.6,.9,"b4b7b4"],[0,15.8,2.7,4.,.8,"b4b7b4"]]),
        dict(rect=_shift([*LONG[:2],13.,12.4,-.72],-19.6,.3),eaves=2.9,wall=WHITEWASH,fabric="plaster",roof="mansard",rise=3.,inset=1.,top="1f6a4c",verge="1c5a41",socle=[.35,"8e8a81"],
            open=[[0,3.6,1.,1.7,1.1,"window"],[0,-2.6,.6,2.4,1.9,"plate","d9dbd6"],[3,1.,1.,1.4,1.2,"window"]],dormers=[[0,-3.],[0,3.]]),
        dict(rect=_shift([*LONG[:2],8.,6.4,-.72],34.,-1.6),eaves=2.9,wall="d9dbd8",fabric="plaster",roof="gableend",rise=2.2,top="a4aaa9",verge="8b8f8c",socle=[.3,"8e8a81"],
            open=[[0,-2.2,1.,1.,1.3,"window"],[0,1.6,.1,2.2,2.2,"gate",RUST]])],
    354031218: [_shed([1822.9,317.4,12.6,7.2,-.74],3.9,"a3513b","brickw","55504c",.8,(-2.,))],
    354031217: [dict(rect=[1807.95,329.81,19.3,9.2,2.4-math.pi],eaves=3.,wall="dcdcd6",fabric="plaster",roof="hip",rise=2.3,top="a79d8b",verge="8f8778",socle=[.3,"8e8a81"],open=_row(0,5,-7.5,7.5,1.1,1.1,1.3)+[[1,0.,.2,1.1,2.1,"door","6b5a4b"]])],
    # Long green workshop behind the grey fence.
    254907563: [dict(rect=[1851.98,383.83,76.3,14.,.86],eaves=4.6,wall="1f6e54",fabric="siding_wall",roof="gable",rise=1.5,top="a3b3b1",verge="c9cdca",socle=[.45,"85827b"],
        open=_row(0,15,-34.,34.,1.5,2.2,1.4)+_row(2,12,-32.,32.,1.5,2.2,1.4)+[[3,0.,1.5,2.4,1.4,"window"],[1,0.,.1,3.4,3.2,"gate","5f6a70"]])],
    # Cooperative garages on both sides of the lanes, one storey each.
    -400424: [dict(rect=[1669.,487.5,108.,6.,2.438],eaves=2.7,wall="a89c8b",fabric="brickw",roof="patch",bays=30,top="6f665c",socle=[.15,"7d776d"],open=[[0,round(-52.2+3.6*i,2),.05,2.7,2.25,"gate",("3a3431","4a403a","353a3c","52423a")[i*5%4]] for i in range(30)])],
    -400425: [
        dict(rect=[1756.,447.,67.,12.4,.73],eaves=2.6,wall="a89c8b",fabric="stone",roof="patch",bays=18,double=1,top="6f665c",socle=[.15,"7d776d"],open=_lockups((0,2),67.,18),aerial=1),
        dict(rect=[1729.5,447.5,40.,9.,.96],eaves=2.6,wall="a89c8b",fabric="stone",roof="patch",bays=11,top="6f665c",socle=[.15,"7d776d"],open=_lockups((2,),40.,11),aerial=1),
        dict(rect=[1770.,438.,67.,6.2,.87],eaves=2.6,wall="a89c8b",fabric="stone",roof="patch",bays=18,top="6f665c",socle=[.15,"7d776d"],open=_lockups((0,),67.,18),aerial=1)],
    -400420: [_shed([1716.4,402.4,30.7,10.7,-.7],6.2,"c0664a","brickw","55504c",1.2,(8.,),7)],
    -400421: [_shed([1667.8,445.8,53.2,13.3,-.65],4.6,"b9b2a3","stone","a9b8b7",1.8,(-18.,-4.,10.),11)],
    -400423: [_shed([1614.5,555.,50.,15.,-.76],4.8,"b9b2a3","stone","5a5552",1.8,(-14.,0.,14.),10)],
    # South-western end: teal office with a white base, two halls with blue roofs.
    254907550: [
        dict(rect=[1159.5,941.,28.6,14.6,.89],eaves=6.3,wall="2d7681",fabric="steel_wall",roof="gable",rise=1.8,top="2f8fc6",verge="c9d6d6",socle=[.4,"85827b"],
            panels=[[s,0.,.4,w,2.7,.08,"e4e6e1","plaster"] for s,w in ((0,28.8),(1,14.8),(2,28.8),(3,14.8))],
            open=[[s,x,y,1.5,1.4,"window"] for s in (0,2) for x in (-11.5,-7.,-2.5,2.5,7.,11.5) for y in (1.3,4.3)]+[[3,x,4.3,1.5,1.4,"window"] for x in (-4.,0.,4.)]),
        dict(rect=[1158.8,925.6,13.6,9.6,.89],eaves=3.3,wall="e4e6e1",fabric="plaster",roof="hip",rise=1.9,top=TEAL,verge="cfe0de",socle=[.4,"85827b"],open=[[3,-2.4,1.1,1.4,1.4,"window"],[3,2.,.2,1.3,2.2,"glassdoor","dfe2e1"]]+_row(2,3,-4.,4.,1.1,1.4,1.4))],
    254907583: [dict(rect=[1111.04,982.33,68.7,19.1,-.73],eaves=6.2,wall="b9ae98",fabric="concrete_panel",roof="gable",rise=1.8,top="1f3fae",verge="1b358f",socle=[.5,"85827b"],
        open=[[2,round(-30.+6.*i,1),3.4,4.6,1.3,"panes",4] for i in range(11)]+_doors(0,(-22.,0.,22.),4.,4.2,"5f6a70"))],
    # Blue-roofed hall in the yard, one storey on the overhead picture.
    254907528: [_shed([1137.4,1002.3,54.2,13.4,2.4156],5.,"c4bcab","plaster","1f3fae",2.,(-16.,0.,16.),10)],
    254907322: [_shed([1223.8,989.2,95.9,19.7,.7831],5.4,"b9ae98","concrete_panel","5a504d",1.6,(-30.,-10.,10.,30.),16)],
    # Two halls without roofs, bare walls of the full outline.
    254907581: _ruin([1645.7,407.8,98.5,18.35,-.7327],5.,"a2634b"),
    254907420: _ruin([1622.8,380.5,60.,14.3,.86],5.4,"b3a898"),
    # A row of sheds stands where the survey has five storeys.
    254907378: [_shed([1729.3,238.9,80.8,11.,.8222],3.2,"b3aa9b","stone","7d7873",1.2,(-30.,-18.,0.,12.,30.),9)],
    254907331: [_shed([1910.1,197.5,64.4,25.6,.85],6.2,"b7a78c","concrete_panel","a58f72",2.6,(-20.,0.,20.))],
    254907389: [_shed([1956.,259.8,86.3,23.9,2.39],6.6,"cfd5d1","steel_wall","2f9f8e",2.8,(-28.,0.,28.))],
}


def _front(rect, u):
    x,z,w,d,a = _shift(rect,u,rect[3]*.5)
    return x,z


# Line of the street with an offset, positive to the south-east.
def _along(s0, s1, d, n=8):
    return [ROAD.at(float(s),d) for s in np.linspace(s0,s1,n)]


def _s(x, z):
    """Metres along the axis at the foot of a point."""
    best = min(range(int(ROAD.cum[-1])),key=lambda s:math.dist(ROAD.at(s,0),(x,z)))
    return best


SIDE = 1. if ROAD.at(_s(1384,721),5.)[1]>ROAD.at(_s(1384,721),0.)[1] else -1.   # sign of the south-eastern side
ROAD.lines = [
    # Blue sheet fence of number 11.
    ([(1204.3,948.7),(1187.,926.6),(1170.6,905.4),(1190.4,889.),(1201.,881.2),(1213.4,872.9)],"sheet",2.5,"2b4a9e","3a4468",2.6),
    ([(1170.6,905.4),(1138.5,932.1),(1110.,957.)],"sheet",2.5,"2b4a9e","3a4468",2.6),
    # White relief slabs between blue posts, inner side of the walk.
    (_along(_s(1286,798),_s(1402,700),-SIDE*8.2,12),"relief",1.7,"eceeed","4f93cf",3.),
    # The same slabs, weathered to cream, and the grey ones opposite 1A.
    (_along(_s(1594,535),_s(1699,443),-SIDE*7.,10),"relief",2.3,"ddd2bb","d6c9ae",3.),
    ([(1836.4,322.2),(1826.6,327.6),(1816.6,332.8)],"relief",2.2,"cfc6b0","c4baa4",3.),
    ([(1853.,330.6),(1843.,341.2),(1832.6,353.4),(1825.4,362.4)],"slab",2.2,"b3aea2","a39d90",3.),
    # Pale slabs at the south-western end.
    ([(1079.4,985.),(1062.,997.6),(1055.6,1006.),(1050.6,1018.),(1048.4,1032.)],"slab",2.3,"cdc3ac","bfb49b",3.),
]
_door = _front(OFFICE,-2.8)
_a = OFFICE[4]
_n,_t = (-math.sin(_a),math.cos(_a)),(math.cos(_a),math.sin(_a))
def _yard(u0, u1, v0, v1):
    return [(_door[0]+u*_t[0]+v*_n[0],_door[1]+u*_t[1]+v*_n[1]) for u,v in ((u0,v0),(u1,v0),(u1,v1),(u0,v1))]


STONE = ("stone",.95)
YARDS = [
    # Two paved walks to the office with a flower bed between them.
    (_yard(-4.6,-1.7,1.6,25.),STONE),(_yard(1.7,4.6,1.6,25.),STONE),(_yard(-4.6,4.6,0.,3.4),STONE),
    # Trodden parking strips along the blue fence and before 1A and number 2.
    (_along(_s(1172,897),_s(1236,844),SIDE*3.4,7)+_along(_s(1236,844),_s(1172,897),SIDE*8.6,7),GRAVEL),
    (_along(_s(1668,470),_s(1716,430),SIDE*3.2,5)+_along(_s(1716,430),_s(1668,470),SIDE*7.6,5),GRAVEL),
    (_along(_s(1846,317),_s(1882,284),-SIDE*3.2,5)+_along(_s(1882,284),_s(1846,317),-SIDE*12.,5),GRAVEL),
    (_along(_s(1794,363),_s(1816,345),-SIDE*3.2,4)+[(1804.,340.),(1786.,320.),(1762.,294.),(1754.,300.),(1770.,322.),(1786.,344.)],GRAVEL),
    # Lanes between the lock-ups.
    ([(1714.,433.),(1721.,427.),(1773.,480.),(1786.,489.),(1780.,496.),(1766.,486.)],GRAVEL),([(1737.,416.),(1743.,411.),(1792.,466.),(1786.,472.)],GRAVEL),
]
CLEAR = [_yard(-15.,14.,0.,9.),_yard(-5.6,5.6,0.,27.),
         _along(_s(1744,404),_s(1790,364),-SIDE*2.,4)+_along(_s(1790,364),_s(1744,404),-SIDE*16.,4),
         _along(_s(1830,331),_s(1890,277),-SIDE*2.,4)+_along(_s(1890,277),_s(1830,331),-SIDE*18.,4),
         [(1766.,322.),(1800.,344.),(1772.,298.),(1758.,300.)]]


def _spruces():
    """Tall spruces on both sides of the way to number 12, as counted on the picture."""
    out = []
    for u,v,size in ((-17.,8.,.98),(-13.4,12.,1.12),(-9.8,8.6,1.02),(-13.,17.,.94),(-7.2,14.6,.6),(8.2,10.,1.1),(11.6,14.6,1.14),(15.4,11.,1.04),(12.6,20.,1.),(17.6,17.,1.06),(20.6,12.6,.96)):
        out.append((_door[0]+u*_t[0]+v*_n[0],_door[1]+u*_t[1]+v*_n[1],SPRUCE,size))
    return out


def _side(x0, z0, x1, z1, d, step, kinds, size, seed):
    return _belt(_along(_s(x0,z0),_s(x1,z1),d,7),step,kinds,size,seed)


ROAD.plants_world = [
    *_spruces(),
    # Row of spruces along the south side opposite the white wall.
    *_side(1300,790,1376,727,SIDE*8.6,5.6,[SPRUCE],.72,1),*_side(1396,711,1424,687,SIDE*8.8,5.2,[SPRUCE],.6,2),
    # Weeping birches behind both relief walls.
    *_side(1350,749,1396,711,-SIDE*10.6,4.2,[BIRCH],1.12,3),*_side(1346,752,1350,749,-SIDE*13.4,4.6,[SPRUCE],.6,13),
    # Bushes at the near corner of the wall.
    *_side(1284,803,1290,798,-SIDE*7.4,1.7,[LILAC,HAZEL],.6,14),
    *_side(1612,521,1656,482,-SIDE*12.4,5.4,[BIRCH],1.2,4),*_side(1606,527,1650,488,-SIDE*18.,7.,[BIRCH,MAPLE],1.05,5),
    # Spruces and an apple tree along building 13.
    (1779.4,314.6,SPRUCE,1.02),(1782.6,317.8,SPRUCE,1.1),(1785.4,320.8,SPRUCE,1.),(1788.4,324.,SPRUCE,1.06),(1791.4,327.6,SPRUCE,.9),(1794.4,331.,SPRUCE,.82),(1760.6,313.4,6,1.),
    # The big bush before number 2, the old linden at the grey fence.
    (1751.6,382.6,MAPLE,.62),(1754.,381.2,LILAC,1.3),(1829.4,351.4,LINDEN,1.3),
    # Maples along the pale wall at the south-western end.
    (1063.6,999.,MAPLE,1.1),(1060.2,1003.2,MAPLE,.85),(1056.8,1010.,MAPLE,.8),(1054.4,1015.,HAZEL,1.),(1052.6,1022.,MAPLE,.9),
    # Thick growth of maple shoots before the slabs, open only where the pole stands.
    *_belt([(1078.7,984.1),(1061.2,996.8),(1054.7,1005.6),(1049.5,1018.)],2.1,[HAZEL,LILAC,MAPLE],.5,15),
]
CARS = [(1190.6,885.6,-.8,.6),(1181.6,893.,-.8,.6),(1217.6,862.8,.8,-.6),(1224.,857.6,.8,-.6),(1698.,447.6,.76,-.65)]
POLES = [(1055.6,1004.6),(1189.8,884.8),(1332.,756.8)]


# Lamps of the general spacing that the panoramas of 1A and of Shevchenko do not show.
UNLIT = [(1863.27,299.07),(639.48,1594.13),(634.73,2699.59),(625.53,2747.67),(616.34,2795.8)]
# Khmelnitskogo 72: the lamp stands to the right of the open meadow (pan:ks_s1126h531693171).
MOVED = {(898.49,2146.45):(900.7,2133.6)}


def lamps(rows):
    out = []
    for q in rows:
        if min(math.dist(q[:2],p) for p in UNLIT)<=4.:continue
        for a,b in MOVED.items():
            if math.dist(q[:2],a)<1.:q = [*b,*q[2:]]
        out.append(q)
    return out


def rects(sites=None):
    return [v["rect"] for s in ([CORE,OUTER] if sites is None else [sites]) for g in s.values() for v in g]


def _ground():
    if not hasattr(_ground,"area"):
        from shapely import Polygon,unary_union
        _ground.area = unary_union([Polygon(p).buffer(0).buffer(1.6) for p,(name,_) in YARDS])
    return _ground.area


def _open(points):
    from shapely import contains_xy
    q = np.asarray(points,float)
    out = contains_xy(_ground(),q[:,0],q[:,1])
    for poly in CLEAR:
        out |= _inside(points,poly)
    for r in rects():
        out |= _inside(points,corners(r,1.8))
    return out


ROAD._open = _open
ROAD.outlines = lambda: {i:(r,{}) for i,r in enumerate(rects())}


def outside(x, z):
    return x>1500 or z>950


def half(outer):
    """The street with the plants of one of the two maps."""
    import copy
    road = copy.copy(ROAD)
    road.plants_world = [p for p in ROAD.plants_world if outside(*p[:2])==outer]
    return road


def dropped(q):
    """Level verges: no kerb before the fence of 11, at number 2 and 1A."""
    return any(_inside([(q.real,q.imag)],p)[0] for p in KERBLESS)


def bare(q):
    """Neither kerb nor walk: both ends of the street have earthen verges."""
    if not (1040<q.real<1235 or 1592<q.real<2130) or not 60<q.imag<1010:return False
    return bool(_axis.query((q.real,q.imag))[0]<5.)


_axis = ROAD._path(0.)
KERBLESS = [YARDS[3][0],YARDS[4][0],YARDS[5][0],YARDS[6][0],*CLEAR[2:4]]


def _others(q):
    return bool(north._open([q])[0] or north.agadullina_outer._open([q])[0] or north.dobrolyubova._open([q])[0])


def trees(tr, ht, way, bm, x0, z0):
    k = (tr[:,0]>1020)&(tr[:,0]<1500)&(tr[:,2]>560)&(tr[:,2]<950)
    tr[k,1] = ht(tr[k,0],tr[k,2])-.12
    def taken(x, z):
        if outside(x+4,z+4) or x<x0+4 or z<z0+4:return True
        j,i = int(z-z0),int(x-x0)
        return way[j,i]>.12 or bm[max(j-3,0):j+4,max(i-3,0):i+4].max()>.1 or _others((x,z))
    return north.relocate(tr,half(False),_open,lambda x,z:float(np.ravel(ht(x,z))[0]),taken,None,None,1079,"Promyshlennaya",reach=110.)


def outer_trees(tr, held, height):
    """`held` says where the outer map has a road or a building."""
    return north.relocate(tr,half(True),_open,height,lambda x,z:not outside(x-4,z-4) and not (x>1504 or z>954) or held(x,z) or _others((x,z)),None,None,1080,"Promyshlennaya, outer",reach=110.)


def surfaces(paved, stone, dirt, x0, z0):
    north.paint([y for y in YARDS if max(p[0] for p in y[0])<1500 and max(p[1] for p in y[0])<950],paved,stone,dirt,x0,z0)
