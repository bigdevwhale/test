"""Works, garages and roadsides of Belinskogo, Trubnaya, Kamala and Vokzalnaya.

Ground views: Belinskogo pan:av_s1124* (25 May 2025, n23 in autumn), Trubnaya
pan:av_s1098* (26 May 2025). They give the fronts of Belinskogo 2, 16, 16A,
the filling station, 26 and 49, the white-red house, both garage rows, the blue
hall, no. 9 and the thickets along the roads. Kamala and Vokzalnaya have no
usable view: their hangars, slab fences and yards follow the overhead picture,
heights and walls there are estimates. Halls behind the first row as well.
The houses north-east of Belinskogo belong to other modules.
"""
import math
import numpy as np
import private_homes
from agadullina import _inside,_row,corners,MAPLE,LINDEN,BIRCH,ROWAN,LILAC,HAZEL
from agadullina_outer import _doors,_belt,SPRUCE
from private_chishma import fill
from private_homes import Quarter
from private_street import Street
ALDER = 10

LINES = dict(
    BEL=Street([(-800.,2275.4),(-725.58,2378.93),(-667.88,2457.01),(-567.21,2594.66),(-509.2,2674.09),(-494.59,2700.24),(-489.6,2713.31),(-488.46,2743.2),(-493.73,2773.24),(-490.19,2793.01),(-477.89,2809.59),(-459.48,2816.96),(-428.97,2825.56),(-315.92,2857.42),(-120.17,2912.25),(-102.56,2923.9),(-95.29,2937.43),(-96.56,2950.31),(-138.82,3158.29),(-174.59,3324.59),(-182.11,3361.69),(-206.66,3482.81)],1124),
    # The map draws both up to 10 m beside the carriageway, see tools/lane_axes.py.
    TRU=Street([(-1549.92,2734.6),(-1517.6,2768.),(-1499.5,2807.8),(-1472.6,2839.8),(-1435.4,2897.8),(-1387.4,2969.8),(-1346.6,3025.8),(-1312.3,3076.5),(-1302.,3091.6),(-1263.6,3145.8),(-1233.2,3199.8),(-1205.4,3246.8),(-1188.5,3269.3),(-1167.4,3297.4),(-1124.,3353.5)],1098),
    KAM=Street([(-29.7,3561.54),(-1.07,3403.1),(4.79,3370.56),(8.2,3351.8),(13.04,3334.),(30.54,3292.5),(41.4,3233.),(46.8,3206.),(56.5,3187.),(63.2,3172.),(69.4,3140.),(74.8,3110.),(76.6,3080.),(85.61,3038.76),(89.1,3022.9),(109.11,2931.04)],1148),
    VOK=Street([(-138.82,3158.29),(-64.28,3173.85),(22.47,3198.22)],1024))
BEL,TRU,KAM,VOK = LINES.values()
# Lock-ups were measured along the old lines of the map.
KAM_OLD = Street([(-29.7,3561.54),(4.79,3370.56),(13.04,3334.),(30.54,3292.5),(51.81,3176.25),(85.61,3038.76),(109.11,2931.04)],1148)
BOXES_PARK = Street([(-1402.,2994.6),(-1356.4,3055.2)],1098)
BOXES_WEST = Street([(-1281.,3154.),(-1232.3,3232.),(-1183.4,3297.8),(-1147.,3346.)],1098)
T = .9826                # along Trubnaya, fronts of the north-eastern side
W = T-math.pi            # fronts of the south-western side
SLATE,PALE,ZINC,BLUE = "5a4f4c","c9cdca","98a5a6","2c4ba6"


def _hall(rect, eaves, wall, fabric, top, rise=1.8, doors=(), windows=0, roof="gable", **more):
    w = rect[2]
    return dict(dict(rect=rect,eaves=eaves,wall=wall,fabric=fabric,roof=roof,rise=rise,top=top,socle=[.4,"85827b"],aerial=1,
                open=_doors(0,doors,3.6,min(3.8,eaves-.6),"5f6a70")+(_row(2,windows,-w*.5+3,w*.5-3,1.8,1.8,1.4) if windows else [])),**more)


OFFICE = [-698.6,2493.5,37.8,13.1,.94-math.pi]
NINE = [-1097.4,3307.,72.1,23.6,2.6]
SITES = {
    # Belinskogo 2: two storeys of white panels between brown strips, a mauve hipped roof.
    254907360: [dict(rect=OFFICE,eaves=6.7,wall="e4e2da",fabric="concrete_panel",roof="hip",rise=2.6,top="8a7c80",verge="6a5c5a",socle=[.4,"6b5a52"],
        panels=[[0,x,.4,1.7,6.2,.1,"5b443c","enamel"] for x in (-18.,-7.6,7.6,18.)]+[[0,0.,3.2,7.4,.7,1.5,"4a3a36","enamel"]],
        open=[[0,x,y,1.7,1.6,"window"] for x in (-14.6,-11.2,-4.6,4.6,11.2,14.6) for y in (1.1,4.3)]+[[0,0.,4.3,2.,1.6,"window"],[0,0.,.2,2.6,2.6,"glassdoor","dfe2e1"]]
            +_row(2,9,-17.,17.,1.1,1.6,1.6)+_row(2,9,-17.,17.,4.3,1.6,1.6)+[[s,x,y,1.5,1.6,"window"] for s in (1,3) for x in (-3.,3.) for y in (1.1,4.3)],
        dormers=[[0,-5.,"dark",1.35,1.]],steps=[[0,0.,4.6,1.6,.2]])],
    # Long hall beside the road, its rear wall towards the carriageway.
    254907410: [_hall([-613.7,2595.2,100.1,20.2,-2.2+math.pi],5.8,"cfccc2","concrete_panel","8f9290",2.2,(-36.,-12.,12.,36.),18)],
    254907281: [_hall([-764.3,2500.3,75.4,30.7,-1.48],6.2,"b9b3a6","concrete_panel",ZINC,2.4,(-24.,0.,24.),11)],
    31232042: [_hall([-830.9,2496.8,55.1,14.1,-1.44],5.,"c4bfb2","concrete_panel",ZINC,1.9,(-18.,0.,18.),8)],
    254907270: [_hall([-727.2,2596.6,37.,29.,-1.64],6.2,"a89a88","brickw","4c4644",.5,(-8.,8.),5,"flat")],
    254907578: [_hall([-694.9,2631.3,72.5,15.8,1.54],5.2,"b9b3a6","concrete_panel","4f5a5e",2.,(-24.,-8.,8.,24.),10)],
    377598556: [_hall([-749.4,2623.1,39.7,12.4,3.09],4.6,"d5d6d0","steel_wall",BLUE,1.7,(-10.,8.),6)],
    377598557: [_hall([-722.2,2638.1,24.8,13.1,1.52],4.6,"d5d6d0","steel_wall",BLUE,1.7,(0.,),4)],
    377598558: [_hall([-731.7,2664.2,42.4,16.7,-3.03],4.8,"d5d6d0","steel_wall",BLUE,1.9,(-10.,8.),6)],
    377598555: [_hall([-767.5,2640.6,19.2,11.4,1.64],4.4,"d5d6d0","steel_wall",BLUE,1.6,(0.,),3)],
    254907508: [_hall([-674.6,2793.,61.4,22.1,1.69],5.8,"c4c8c4","steel_wall",ZINC,2.2,(-18.,0.,18.),9)],
    # Belinskogo 16 and its yard.
    354247705: [dict(rect=[-210.,2949.3,27.8,12.7,.25-math.pi],eaves=3.5,wall="d9c58c",fabric="plaster",roof="hip",rise=2.4,top="8f2f36",verge="6e2a2e",socle=[.4,"8a7c66"],
        panels=[[0,8.6,.1,10.4,3.3,.06,"b9b6ae","enamel"]],
        open=[[0,x,1.05,1.3,1.4,"window"] for x in (-11.6,-8.4,-5.2)]+[[0,-1.6,.15,1.2,2.2,"door","5a3b34"],[0,1.4,1.05,1.3,1.4,"window"]]+_doors(0,(6.4,11.),3.2,2.8,"8d8f8c")+_row(2,5,-11.,11.,1.1,1.3,1.3)+[[s,0.,1.1,1.3,1.4,"window"] for s in (1,3)])],
    354247704: [_hall([-242.4,2977.5,57.3,16.9,1.83],4.6,"b9b3a6","brickw",PALE,.4,(-14.,4.,18.),7,"flat")],
    # 16A: white, one storey, a dark edge along the flat front, the grey box of blocks at its end.
    354247395: [dict(rect=[-159.9,3006.8,70.,24.,-1.36],eaves=4.6,wall="dfe1dd",fabric="plaster",roof="gable",rise=1.,top=BLUE,verge="33383c",socle=[.4,"8e8c84"],
            open=[[0,x,1.3,w,1.7,"panes",n] for x,w,n in ((-31.,2.6,2),(-26.,2.6,2),(-20.,2.6,2),(-13.6,1.8,2),(-9.6,2.6,2),(-3.,2.6,2),(3.,1.8,2),(9.,2.6,2),(15.4,2.6,2),(22.,3.6,3),(30.,2.6,2))]+_doors(2,(-20.,0.,20.),3.4,3.4,"5f6a70")),
        dict(rect=[-168.6,3051.,13.6,14.,-1.36],eaves=7.4,wall="9d978c",fabric="brickw",roof="flat",top="6d6a63",socle=[.4,"85827b"],open=[[0,-3.,4.4,1.1,1.1,"plate","4a4b48"]]+_doors(1,(0.,),3.,3.,"6a4038"))],
    # Filling station: pale kiosk behind the canopy. South of it the wall of blocks with an open bay.
    298502920: [dict(rect=[-181.4,3085.2,15.,8.4,-1.36],eaves=3.7,wall="dde6ea",fabric="steel_wall",roof="flat",top="8d9294",coping="3f7fc0",socle=[.3,"8e8c84"],
            open=[[0,-4.2,1.,2.4,1.6,"panes",2],[0,0.,.15,1.3,2.2,"glassdoor","dfe2e1"],[0,4.2,1.,2.4,1.6,"panes",2]]),
        dict(rect=[-186.,3131.,48.,28.,-1.36],eaves=5.2,wall="a59b8c",fabric="brickw",roof="gable",rise=1.2,top="6f655e",verge="8f8b82",socle=[.4,"85827b"],
            panels=[[0,-18.,.1,9.6,5.,.05,"8a8264","planks"]],open=[[0,-17.6,.1,4.2,4.,"plate","1d1f20"]]+[[0,x,3.6,2.4,.8,"plate","4a4b48"] for x in (-6.,2.,10.,18.)])],
    579215584: [_hall([-227.,3104.,22.,14.,.23],4.6,"a89a88","brickw","8d9a9c",.4,(-5.,5.),4,"flat")],
    579215935: [_hall([-272.,3117.,40.,30.,-1.42],5.4,"b0a593","brickw","5d5753",.4,(-10.,8.),5,"flat")],
    579213760: [_hall([-242.,3161.7,79.8,19.8,.17],5.6,"b3a998","concrete_panel","4f4a48",1.6,(-26.,-8.,10.,28.),12)],
    254907388: [_hall([-310.8,2920.9,64.5,14.7,.28-math.pi],4.8,"cdd6d8","steel_wall","8fb0c4",1.8,(-20.,0.,20.),9)],
    254907394: [_hall([-346.3,2959.5,36.7,14.,1.87],4.8,"cdd6d8","steel_wall","7fa6c4",1.8,(-8.,8.),5)],
    254907604: [_hall([-304.4,3037.7,65.9,37.6,1.65],6.4,"b3a998","concrete_panel","5a5653",.4,(-20.,0.,20.),9,"flat")],
    254907564: [_hall([-319.,3175.,83.6,20.1,1.71],6.,"d5d6d0","steel_wall",BLUE,2.2,(-26.,0.,26.),12)],
    # 22 behind the pale panels, with a row of spruces before it.
    354247396: [dict(rect=[-252.5,3235.,52.2,14.4,1.74-math.pi],eaves=4.4,wall="c7a978",fabric="brickw",roof="flat",top="6d6a63",socle=[.4,"85827b"],open=_row(0,9,-24.,20.,1.2,1.7,1.7)+_doors(0,(23.,),3.2,3.,"4f7fae")+_row(2,8,-24.,24.,1.2,1.6,1.5))],
    # 26: low gatehouse with turquoise trims, the dark hall north of it.
    298500757: [dict(rect=[-245.8,3475.4,15.4,7.6,1.75-math.pi],eaves=3.2,wall="dfe3df",fabric="plaster",roof="flat",top="8d9294",coping="2f8f86",socle=[.35,"7f9a96"],
            open=[[0,-5.4,.2,1.1,2.1,"door","2f7f78"],[0,-1.4,1.,2.2,1.4,"panes",3],[0,3.4,1.,1.4,1.4,"window"],[0,6.2,.2,1.1,2.1,"door","2f7f78"]]),
        _hall([-228.,3386.,48.,22.,1.76],5.4,"b3a998","concrete_panel","554d49",1.8,(-14.,0.,14.),7)],
    # White house under a red broken roof, the centre gable towards the road and the field.
    298498611: [dict(rect=[-122.3,3264.1,33.,13.7,1.78],eaves=6.2,wall="eeeeea",fabric="siding_wall",roof="mansard",rise=2.1,inset=1.,top="a83a42",verge="8f3038",socle=[.4,"9a968c"],
            open=[[s,x,y,1.5,1.7,"window"] for s in (0,2) for x in (-13.,-8.4,-3.,3.,8.4,13.) for y in (1.1,3.9)]+[[1,x,y,1.4,1.7,"window"] for x in (-3.8,3.8) for y in (1.1,3.9)]+[[3,x,4.,.95,1.65,"window"] for x in (-4.4,-.85,1.2,5.2)]+[[3,x,1.1,1.2,1.5,"window"] for x in (-4.4,4.4)]),
        # Steep gables with an attic window through both axes, the turret on the side of the road.
        dict(rect=[-122.3,3264.1,8.6,14.,1.78],eaves=6.2,wall="eeeeea",fabric="siding_wall",rise=4.6,roof="gableend",socle=[.4,"9a968c"],top="a83a42",verge="8f3038",open=[[s,0.,6.7,1.6,1.7,"window"] for s in (0,2)]),
        dict(rect=[-122.3,3264.1,5.6,33.2,1.78+math.pi*.5],eaves=6.2,wall="eeeeea",fabric="siding_wall",rise=4.4,roof="gableend",socle=[.4,"9a968c"],top="a83a42",verge="8f3038",open=[[s,0.,7.,1.4,.9,"arch"] for s in (0,2)]),
        dict(rect=[-129.4,3253.6,4.4,4.4,1.78],eaves=8.8,wall="eeeeea",fabric="siding_wall",roof="hip",rise=2.8,socle=[.4,"9a968c"],top="a83a42",verge="8f3038",open=[[s,0.,y,1.5,1.7,"window"] for s in (0,3) for y in (1.1,3.9,6.6)]),
        dict(rect=[-88.,3246.6,23.,9.,.2],eaves=3.2,wall="b0664c",fabric="brickw",roof="hip",rise=2.2,top="a83a42",verge="8f3038",socle=[.35,"85827b"],open=_doors(2,(-6.,0.,6.),2.8,2.4,"6a4038"))],
    # 49: pale grey panels, dark hipped roof with two small gables, a green porch.
    314573722: [dict(rect=[-139.4,3329.1,26.5,14.5,-1.38+math.pi],eaves=4.1,wall="b7bfc9",fabric="siding_wall",roof="hip",rise=2.9,top="4b5259",verge="3c4247",socle=[.5,"4e5358"],
        panels=[[0,-10.4,.1,4.8,3.1,3.,"e9ece9","enamel"],[0,-10.4,3.2,5.6,.6,3.5,"1f8a5a","enamel"],[0,3.4,3.,3.,.5,.08,"f0efec","enamel"]],
        open=[[0,x,1.2,1.7,1.8,"panes",2] for x in (-5.2,-2.,1.2,4.4,7.6,10.8)]+[[0,-10.4,.35,3.6,2.5,"panes",3]]+[[s,x,1.2,1.6,1.7,"window"] for s in (1,3) for x in (-4.,0.,4.)]+_row(2,6,-11.,11.,1.2,1.6,1.7),dormers=[[0,-3.3,"dark",.95,1.45],[0,3.4,"dark",.95,1.45]])],
    -300882: [dict(rect=[-75.6,3342.6,31.,19.,-1.36],eaves=4.6,wall="d5d6d0",fabric="steel_wall",roof="hip",rise=3.2,top="1f6e54",verge="1b5c46",socle=[.4,"85827b"],aerial=1,open=_row(0,6,-13.,13.,1.2,1.5,1.5)),
        _hall([-143.,3387.6,56.,14.,.21],5.4,"c9cdca","steel_wall","a9b8bc",2.,(-18.,0.,18.),8),
        _hall([-85.,3399.6,50.,15.,.21],5.8,"c9cdca","steel_wall","a9b8bc",2.2,(-16.,0.,16.),8)],
    # Vokzalnaya 47: a long two-storey house at the end of the track.
    254907506: [dict(rect=[-1.3,3179.7,37.1,13.,.2],eaves=6.,wall="b3a892",fabric="plaster",roof="gable",rise=3.,top="4f5254",verge="6d6a63",socle=[.5,"85827b"],aerial=1,open=[[s,x,y,1.3,1.5,"window"] for s in (0,2) for x in (-15.,-10.,-5.,5.,10.,15.) for y in (1.1,3.9)]+[[0,0.,.2,1.3,2.2,"door","5a4a40"]])],
    # Kamala: warehouse of two bays under red sheets.
    # The road passes east of it, the western bay is the shorter one.
    298503029: [_hall([43.,3150.,44.,12.,1.78],5.4,"d9d2c2","steel_wall","b52f35",2.,(-14.,0.,14.),7)],
    318938394: [_hall([57.4,3142.8,62.,13.,1.78-math.pi],5.8,"d9d2c2","steel_wall","b52f35",2.2,(-20.,0.,20.),0)],
    -300877: [_hall([56.,3078.5,16.,8.6,1.78-math.pi],3.8,"d9d2c2","steel_wall","b52f35",1.5,(-4.,4.),0)],
    -300878: [_hall([59.4,3053.7,16.,8.6,1.78-math.pi],3.8,"c9cdca","steel_wall","a9b8bc",1.5,(0.,),0)],
    -300879: [_hall([27.5,3100.9,12.6,11.,.227],3.8,"d5d6d0","steel_wall","2f5fb4",1.7,(0.,),0)],
    -300880: [_hall([-19.2,3267.4,59.7,10.5,.21],4.4,"c9cdca","steel_wall",PALE,1.6,(-20.,0.,20.),7)],
    -300881: [_hall([1.9,3296.2,32.3,13.3,-1.34],4.8,"c9cdca","steel_wall","9fb0b2",1.8,(-8.,8.),4)],
    314573720: [_hall([53.2,3347.9,31.5,18.5,-1.36+math.pi],6.2,"c4bfb2","plaster","4c5257",2.6,(),0,"hip",open=[[s,x,y,1.6,1.6,"window"] for s in (0,2) for x in (-12.,-7.,-2.4,2.4,7.,12.) for y in (1.1,4.)])],
    771848006: [_hall([11.5,3462.5,9.8,5.7,1.75],2.9,"b7a48c","brickw","6d6a63",1.4,(),0,open=_row(0,3,-3.4,3.4,1.,1.2,1.3))],
    771848007: [_hall([9.2,3497.4,21.1,13.4,1.73],4.,"d5d0c2","plaster","a1a5a3",1.8,(),0,"hip",open=_row(0,5,-9.,9.,1.1,1.4,1.5)+_row(2,5,-9.,9.,1.1,1.4,1.5))],
    # The survey closes the yard inside the angle of two wings.
    771848008: [_hall([60.,3541.6,90.,17.,.19-math.pi],6.4,"cdd2d0","steel_wall","b7c2c4",2.2,(-30.,-10.,10.),13),_hall([98.7,3516.4,29.,17.,.19+math.pi*.5],6.4,"cdd2d0","steel_wall","b7c2c4",2.2,(-6.,6.),4)],
    -300883: [_hall([105.9,3488.7,33.7,14.8,.19-math.pi],5.,"c4c8c4","steel_wall","8fa3aa",1.9,(-8.,8.),5),
        dict(rect=[88.4,3433.,52.,13.,.2],eaves=.6,wall="b9bfbd",fabric="steel_wall",roof="vaultx",rise=5.2,top="b4bcbc",socle=[.3,"85827b"],aerial=1,open=[])],
    # Trubnaya, north-eastern side.
    89374909: [_hall([-1488.,2710.2,61.1,39.7,2.5],6.8,"d3d6d3","steel_wall","c3c7c5",3.2,(-18.,0.,18.),9)],
    89374928: [dict(rect=[-1403.9,2846.8,73.5,50.9,.97],eaves=8.2,wall="e4e4de",fabric="concrete_panel",roof="gable",rise=2.6,top="4a3b3b",verge="5a4a48",socle=[.6,"85827b"],
        open=[[0,round(-32.+6.4*i,1),y,4.2,1.5,"panes",4] for i in range(11) for y in (1.6,5.2)]+[[3,x,y,3.4,1.5,"panes",3] for x in (-18.,-6.,6.,18.) for y in (1.6,5.2)]+[[1,x,5.2,3.4,1.5,"panes",3] for x in (-18.,-6.,6.,18.)]+_doors(1,(-12.,8.),4.,4.2,"5f6a70"))],
    89374918: [_hall([-1306.,2801.,109.5,48.2,2.56],8.,"d9d9d2","concrete_panel","4a3b3b",2.6,(-36.,-12.,12.,36.),16)],
    254907665: [_hall([-1313.7,2921.5,66.5,18.4,2.55],5.6,"b9b3a6","concrete_panel","6d6f6e",2.,(-22.,0.,22.),10)],
    254907643: [_hall([-1271.6,2930.9,45.3,17.2,-.59],5.6,"d5d6d0","steel_wall",BLUE,2.,(-12.,8.),7)],
    # The blue hall: white sheets above, blue ones and the windows below.
    254907380: [dict(rect=[-1235.4,3148.6,66.,18.4,T],eaves=6.8,wall="e4e8ea",fabric="steel_wall",roof="gable",rise=2.4,top="2d3fa8",verge="2a3a94",socle=[.4,"85827b"],
        panels=[[s,0.,.4,w,3.5,.08,"2f45a6","steel_wall"] for s,w in ((0,66.1),(2,66.1),(1,18.5),(3,18.5))],
        open=[[0,round(-29.+5.2*i,1),2.,2.4,1.3,"panes",2] for i in range(12)]+[[3,x,2.,2.2,1.3,"panes",2] for x in (-5.4,0.,5.4)]+_doors(2,(-20.,0.,20.),3.8,4.,"5f6a70"))],
    378094201: [dict(rect=[-1204.1,3199.1,36.7,12.,T],eaves=6.,wall="b9ad98",fabric="brickw",roof="flat",top="777880",socle=[.4,"85786c"],open=[[0,round(-15.+5.*i,1),y,1.8,1.6,"window"] for i in range(7) for y in (1.2,3.9)])],
    254907630: [_hall([-1170.2,3164.2,48.1,20.2,-2.16+math.pi],5.4,"b3a998","concrete_panel","3d3a39",.4,(-14.,0.,14.),7,"flat")],
    254907565: [_hall([-1098.8,3162.3,67.5,21.8,-.59],5.4,"b3a998","concrete_panel","7d8078",1.8,(-20.,0.,20.),9)],
    89374920: [_hall([-1080.3,3220.2,69.1,22.8,.96],6.4,"cdd2d0","steel_wall","aeb9ba",2.4,(-22.,0.,22.),9)],
    # No. 9: white sheets under a dark green roof, two rows of small windows.
    254907335: [dict(rect=NINE,eaves=6.9,wall="e2e7e9",fabric="steel_wall",roof="gable",rise=3.3,top="2c6f6b",verge="d5dadb",socle=[.35,"8e8c84"],
        open=[[1,x,3.9,1.1,1.4,"window"] for x in (-9.,-6.4,-3.8,-1.2,1.4,4.,6.6,9.2)]+[[1,x,.9,1.2,1.5,"window"] for x in (-7.,3.,5.6,8.2)]+[[1,-2.4,.1,1.4,2.3,"door","cfd4d6"]]
            +[[s,round(-32.+5.8*i,1),y,1.2,1.4,"window"] for s in (0,2) for i in range(12) for y in (.9,3.9)])],
    # South-western side.
    31231704: [dict(rect=[-1496.6,2870.6,38.,15.6,T-.02-math.pi],eaves=8.6,wall="e6e3da",fabric="plaster",roof="gable",rise=2.,top="b22a35",verge="9a2a32",socle=[.5,"85786c"],
        open=[[0,round(-16.+4.*i,1),y,1.6,1.6,"window"] for i in range(9) for y in (1.1,4.,6.4)]+[[s,x,y,1.5,1.6,"window"] for s in (1,3) for x in (-3.6,3.6) for y in (1.1,4.,6.4)])],
    31231705: [_hall([-1526.3,2824.9,26.1,15.7,W],6.,"d5d6d0","plaster","2f3f9e",2.4,(),0,"hip",open=[[0,x,y,1.5,1.5,"window"] for x in (-10.,-5.,0.,5.,10.) for y in (1.1,3.9)])],
    31231709: [_hall([-1528.2,2896.5,60.4,36.6,-.61],7.,"b3a998","concrete_panel","7f7b72",.4,(-18.,0.,18.),9,"flat")],
    31231710: [_hall([-1542.7,2954.6,115.,25.,.98-math.pi],6.4,"c4c8c4","steel_wall","9fb4b8",2.4,(-40.,-14.,12.,38.),14)],
    254907414: [_hall([-1490.8,2917.3,36.9,9.7,2.54],3.6,"a89a88","brickw","4c4644",.8,(-10.,4.),5)],
    31231718: [_hall([-1592.7,2996.,48.,15.8,.96],4.4,"a89a88","brickw","3f3a39",1.4,(-14.,0.,14.),7)],
    254907510: [_hall([-1416.4,2976.9,14.4,7.6,-.61+math.pi*2],3.2,"c4bfb2","plaster",PALE,1.,(-3.,),0),
        # White gatehouse under a blue hip beside the car park.
        dict(rect=[-1406.6,2987.4,7.6,6.4,W],eaves=2.9,wall="ecece8",fabric="plaster",roof="hip",rise=1.7,top="2f6fc4",verge="2a5fae",socle=[.3,"8e8c84"],open=[[0,-1.8,1.,1.3,1.3,"window"],[0,1.6,.2,1.,2.1,"door","dfe2e1"],[1,0.,1.,1.3,1.3,"window"],[3,0.,1.,1.3,1.3,"window"]])],
    # Cream house: one steep gable in the middle of its blue roof, a blue vault over the door.
    771857404: [dict(rect=[-1406.4,3019.6,27.6,14.4,W],eaves=6.4,wall="ded3b8",fabric="plaster",roof="gable",rise=3.2,top="3b86d6",verge="2f6fb4",socle=[.5,"a89a80"],
        vaults=[[0,0.,2.95,4.6,2.2,"2f6fc4","e4ddc8"]],
        open=[[0,x,y,1.6,1.6,"window"] for x in (-11.4,-6.8,5.6,10.6) for y in (1.1,4.1)]+[[0,0.,.3,2.2,2.4,"glassdoor","dfe2e1"]]+[[s,x,y,1.4,1.5,"window"] for s in (1,3) for x in (-3.4,3.4) for y in (1.1,4.1)]),
        dict(rect=[-1406.4,3019.6,7.6,14.8,W],eaves=6.4,wall="ded3b8",fabric="plaster",rise=5.2,roof="gableend",socle=[.5,"a89a80"],top="3b86d6",verge="d9cdb0",open=[[0,0.,4.1,2.,1.6,"window"],[0,0.,7.4,1.,1.8,"window"]])],
    771857403: [_hall([-1402.5,3073.8,61.9,27.3,-.55],7.,"d3cfc2","steel_wall","2f6fc4",3.,(-18.,0.,18.),0,open=_doors(0,(-18.,0.,18.),4.,4.2,"5f6a70")+[[1,x,4.4,2.4,1.2,"panes",2] for x in (-9.,-3.,3.,9.)]+_row(2,9,-27.,27.,4.4,2.4,1.2)),
        _hall([-1451.,3077.,58.,23.,T],7.,"d3cfc2","steel_wall","2f6fc4",3.,(-18.,0.,18.),0)],
    254907589: [_hall([-1205.9,3348.3,59.4,22.3,.99],5.6,"c9cdca","steel_wall","9fb4b8",2.4,(-18.,0.,18.),8)],
}
# Outlines without a building on the overhead picture, two sheds of tools/private_kamala.py.
DROP = {31231703,31231706,89374950,771847999,771848001}


def _cottage(x, z, w, d, top, wall, fabric="brickw", eaves=3.1):
    return dict(rect=[x,z,w,d,.2],eaves=eaves,wall=wall,fabric=fabric,roof="hip",rise=round(min(w,d)*.27,2),top=top,verge="3a3230",socle=[.45,"85786c"],
        open=[[s,k*w*.3,1.05,1.4,1.5,"window"] for s in (0,2) for k in (-1,1)]+[[0,0.,.3,1.1,2.1,"door","5a4a40"]]+[[s,k*d*.24,1.05,1.3,1.4,"window"] for s in (1,3) for k in (-1,1)])


# Houses beside Kamala that stand on the overhead picture and have no outline yet; walls are estimates.
SITES[771848006] += [_cottage(*r) for r in ((86.,3187.,12.,10.6,"4a3a36","c9b79a"),(115.6,3199.6,13.4,11.4,"4a3a36","b0977c"),(133.4,3227.,16.,13.,"3f4247","d8d0bd","plaster"),(122.4,3273.4,15.,14.,"463936","cbb48e"),
    (104.,3271.,10.,15.,"8f9a9c","b8ab98"),(121.,3297.,14.,11.6,"42393a","c4a987"),(105.6,3296.,11.,10.6,"4d3d38","b0977c"),(152.6,3325.,13.6,12.,"44505a","dcd7ca","plaster"),(142.4,3363.6,14.6,13.4,"3f3f44","cfc3ac"))]


def _boxes():
    """Lock-ups in rows, pieces of about 25 m that follow the ground."""
    out = []
    def row(rect, h=2.7, wall="a2937f", door="3d3937", top="6c645b", fabric="brickw", bays=None):
        out.append(dict(rect=[round(v,4) if i==4 else round(v,2) for i,v in enumerate(rect)],h=h,wall=wall,fabric=fabric,door=door,top=top,kind="flat",bays=bays or max(1,round(rect[2]/3.7))))
    doors = "3d3937","5a3a32","4a4f50","6a6e6d","2f3433","57483c"
    walls = "a2937f","9a8a76","aa9c88"
    def along(street, s0, s1, off, deep=5.8, step=25.2, gaps=()):
        n = max(1,round((s1-s0)/step))
        for i in range(n):
            a,b = s0+(s1-s0)*i/n,s0+(s1-s0)*(i+1)/n
            if any(a<g<b for g in gaps):continue
            row(street.rect((a+b)*.5,off,b-a-.05,deep),2.6+.12*(i%3),walls[i%3],doors[(i*5+int(abs(off)))%6])
    # Both sides of Trubnaya on pan:av_s1098 and n2, the row before the car park on n0.
    along(BOXES_WEST,0.,BOXES_WEST.cum[-1],.01)
    q = lambda x,z:min(np.arange(0,TRU.cum[-1],1.),key=lambda s:math.dist(TRU.at(s,0),(x,z)))
    along(TRU,q(-1276,3128),q(-1246,3178),-8.7)
    # The row behind the car park: concrete blocks, the three doors at the gate are pale.
    for i in range(6):row(BOXES_PARK.rect(6.2+12.4*i,.6,12.35,5.8),2.6+.1*(i%2),"b3ab9c","a9aeb0" if not i else ("2e2f31","3a3331")[i%2],"8f897f")
    # Cooperative at the bend of Belinskogo: rows across, one long row turns its back to the road.
    for k,(z,d) in enumerate(((2699.,12.),(2723.,12.),(2744.,6.),(2759.6,12.),(2777.4,6.),(2792.6,12.),(2806.,6.),(2829.,6.))):
        for i,x in enumerate((-576.2,-545.)):
            sides = ((z-d*.25,math.pi),(z+d*.25,0.)) if d>8 else ((z,0.),)
            for q,a in sides:row([x,q,31.,min(d*.5,6.) if d>8 else 6.,a],2.6+.1*((i+k)%3),walls[(i+k)%3],doors[(i*2+k)%6])
    for i in range(4):row([-511.6,2730.4+26.4*i,26.3,5.8,math.pi*.5],2.7,walls[i%3],doors[i])
    # Lock-ups above Kamala, ten double rows on the slope and two rows west of the road.
    for i,(x,z) in enumerate(((120.,3024.),(142.,3026.),(163.,3030.),(187.,3034.),(203.,3037.),(218.5,3041.),(234.5,3045.),(257.,3047.5),(278.5,3053.),(300.,3058.5))):
        for s in (-1,1):row([x+s*3.05*math.cos(.17),z+s*3.1*math.sin(.17),26.,6.,.17+(math.pi*.5 if s<0 else -math.pi*.5)],2.6+.08*(i%3),walls[i%3],doors[(i+s)%6])
    along(KAM_OLD,520.,594.,-11.6)
    # Teal gatehouse under a hipped roof at the gate of the works, sheds at the road.
    row([-1388.8,2936.4,6.,6.,W],2.7,"2f8a72","dfe2e1","1f7f5c","steel_wall",1)
    return out


SLAB,WHITE_SLAB = ("c3bcab","aca491"),("dcdad0","c4c1b6")


def _walls():
    """Fences: points, kind, height, colour, posts."""
    b,t,k = BEL.at,TRU.at,KAM.at
    along = lambda at,s0,s1,d,n=10:[at(float(s),d) for s in np.linspace(s0,s1,n)]
    return [
        # Trubnaya: slab wall of the works, broken at the gate, and the low one at no. 9.
        ([(-1503.4,2784.),(-1492.6,2797.8),(-1464.6,2827.8),(-1434.6,2867.8),(-1415.4,2899.4),(-1393.4,2929.)],"relief",2.1,*SLAB),
        ([(-1374.,2953.4),(-1353.,2991.8),(-1321.,3036.8),(-1306.,3057.)],"relief",2.1,*SLAB),
        ([(-1306.,3057.),(-1283.6,3062.),(-1230.,3027.),(-1196.,3003.)],"slab",2.1,*SLAB),
        ([(-1180.,3265.6),(-1163.,3290.4),(-1146.,3315.4)],"relief",1.7,"b9b2a2","a39c8b"),
        # Belinskogo 2: black railings with an opening for cars.
        ([_yard(-10.,28.8),_yard(-1.,28.8)],"rails",1.15,"24272a","24272a"),([_yard(3.4,28.6),_yard(10.,28.2)],"rails",1.15,"24272a","24272a"),
        # Whitewashed slabs of 16A, panels of 22, grey slabs between them.
        ([(-137.3,2972.),(-144.8,3010.),(-152.3,3045.)],"slab",2.,*WHITE_SLAB),([(-137.3,2972.),(-190.,2960.5)],"slab",2.,*WHITE_SLAB),
        ([(-184.6,3196.),(-191.4,3232.),(-200.4,3280.)],"sheet",2.2,"dde3e4","2f7a8a"),([(-184.6,3196.),(-207.,3192.)],"sheet",2.2,"4a3430","33231f"),([(-200.4,3280.),(-250.,3290.)],"slab",2.1,*SLAB),
        # 49 and its northern neighbour.
        ([(-150.6,3308.),(-147.4,3292.6),(-144.6,3281.)],"relief",1.8,"d5d2c6","c4c0b2"),([(-144.6,3281.),(-140.8,3262.),(-136.,3240.)],"sheet",2.,"9ed6bc","5f9a82"),
        ([(-136.,3240.),(-100.,3232.),(-72.,3236.)],"slab",2.,"b7b3a9","3b3836"),([(-150.,3352.),(-128.,3350.),(-108.,3346.)],"slab",2.,"e0dfd8","c9c6bb"),
        # 26: white slabs on both sides of the gatehouse.
        ([(-243.4,3452.),(-245.,3465.6)],"slab",1.9,*WHITE_SLAB),([(-252.,3492.6),(-256.,3510.)],"slab",1.9,*WHITE_SLAB),
        # Kamala: grey sections on the left of the entry, white ones on the right; the long yard west of the road.
        (along(k,16.,146.,-10.6),"slab",2.1,*SLAB),(along(k,20.,118.,12.),"slab",2.1,*WHITE_SLAB),([k(20.,12.),(38.,3555.),(104.,3567.)],"slab",2.1,*WHITE_SLAB),
        ([k(146.,-10.6),(-60.,3395.2),(-100.,3386.4)],"slab",2.1,*SLAB),
    ]


def _yard(u, v):
    """Metres to the left of the door of no. 2 and out of it."""
    x,z,w,d,a = OFFICE
    return round(x+u*math.cos(a)-(v+d*.5)*math.sin(a),2),round(z+u*math.sin(a)+(v+d*.5)*math.cos(a),2)


GRAVEL,ASPHALT = ("dirt",.95),("paved",.72)
GROUND = [
    ([(-800,2392),(-744,2383),(-732,2388),(-734,2420),(-739,2450),(-790,2450)],GRAVEL),
    ([_yard(-13,.6),_yard(13,.6),_yard(8.6,14),_yard(8.4,27),_yard(-6,27),_yard(-9,16)],GRAVEL),([_yard(-9,26),_yard(8,26),_yard(12,40),_yard(-14,40)],GRAVEL),
    ([(-660,2508),(-637,2524),(-655,2546),(-690,2546),(-690,2525)],GRAVEL),([(-690,2546),(-655,2548),(-592,2640),(-618,2682),(-690,2682)],GRAVEL),
    ([(-605,2690),(-520,2690),(-516,2715),(-516,2845),(-605,2845)],GRAVEL),
    ([(-503,2826),(-484,2814),(-452,2824),(-448,2848),(-503,2852)],GRAVEL),
    ([(-345,2935),(-272,2932),(-272,3010),(-345,3010)],GRAVEL),([(-264,2862),(-250,2866),(-264,2935),(-272,3010),(-284,3010),(-272,2932)],GRAVEL),
    ([(-215,2890),(-196,2895),(-193,2941),(-224,2936)],GRAVEL),([(-222,2958),(-192,2962),(-196,3042),(-214,3040),(-232,3002)],GRAVEL),
    ([(-172,3060),(-141,3060),(-146,3102),(-153,3152),(-168,3152),(-174,3104),(-190,3100),(-190,3066)],ASPHALT),([(-142,3056),(-122,3052),(-124,3064),(-142,3072)],ASPHALT),([(-153,3146),(-138,3144),(-140,3155),(-154,3156)],ASPHALT),
    ([(-233,3208),(-208,3206),(-214,3268),(-242,3266)],GRAVEL),([(-163,3290),(-151,3292),(-149,3346),(-172,3346)],GRAVEL),
    ([(-258,3492),(-222,3478),(-212,3500),(-222,3518),(-254,3514)],GRAVEL),([(-160,3408),(-36,3412),(-44,3530),(-118,3520),(-140,3470)],GRAVEL),
    ([(-1478,2905),(-1446,2893),(-1424,2925),(-1445,2952),(-1490,2985),(-1520,2950)],GRAVEL),
    ([(-1420,2962),(-1396,2956),(-1383,2976),(-1336,3042),(-1366,3042),(-1400,2996),(-1418,2996)],GRAVEL),([(-1404,2944),(-1384,2940),(-1374,2936),(-1330,2985),(-1300,2962),(-1340,2938),(-1366,2920)],GRAVEL),
    ([(-1440,3000),(-1408,2997),(-1372,3052),(-1420,3056)],GRAVEL),
    ([(-1306,3080),(-1282,3094),(-1238,3064),(-1210,3082),(-1212,3130),(-1196,3190),(-1168,3192),(-1180,3130),(-1176,3066),(-1240,3040)],GRAVEL),
    ([(-1200,3238),(-1150,3215),(-1122,3192),(-1064,3272),(-1122,3290),(-1150,3268)],GRAVEL),([(-1136,3350),(-1120,3344),(-1062,3310),(-1042,3330),(-1120,3385),(-1160,3385)],GRAVEL),
    ([(14,3105),(28,3104),(16,3172),(8,3172)],GRAVEL),([(66,3108),(80,3084),(76,3122),(62,3178)],GRAVEL),
    ([(36,3292),(74,3296),(72,3368),(20,3368),(34,3330)],ASPHALT),([(26,3432),(60,3440),(108,3446),(90,3524),(24,3494)],GRAVEL)]


def _thicket(street, s0, s1, d0, d1, step, kinds, size, seed, gaps=()):
    """Self-sown trees and bushes in a band along a road, tall behind, low in front."""
    rng = np.random.default_rng(seed)
    out,rows = [],max(1,round(abs(d1-d0)/step))
    for j in range(rows):
        d = d0+(d1-d0)*(j+.5)/rows
        for s in np.arange(s0,s1,step):
            q = float(s)+rng.uniform(-.4,.4)*step
            if any(a<q<b for a,b in gaps):continue
            k = kinds[int(rng.integers(len(kinds)))] if j else (HAZEL,LILAC)[int(rng.integers(2))]
            out.append((*street.at(q,d+rng.uniform(-.35,.35)*step),k,size*rng.uniform(.8,1.2)*(1. if j else .75)))
    return out


def _plants():
    s = lambda x,z:float(BEL_FOOT[int(np.hypot(BEL_FOOT[:,0]-x,BEL_FOOT[:,1]-z).argmin()),2])
    a,b = s(-712,2396),s(-505,2680)
    out = []
    # Wood on both sides before the turn, the belt along the north-eastern side after it.
    out += _thicket(BEL,4.,a-22,8.,24.,5.4,(LINDEN,MAPLE,ALDER,BIRCH),1.05,1)
    out += _thicket(BEL,4.,a-10,-8.5,-22.,5.6,(LINDEN,MAPLE,ALDER),1.05,2)
    out += _thicket(BEL,a+18,s(-560,2604),-9.,-23.,5.,(LINDEN,MAPLE,BIRCH,ALDER),.98,3,gaps=((s(-655,2474)-4,s(-655,2474)+5),(s(-610,2536)-7,s(-610,2536)+7)))
    out += _thicket(BEL,s(-560,2604),b-6,-9.5,-22.,4.6,(MAPLE,HAZEL,BIRCH),.6,4)
    out += [(x,z,(HAZEL,LILAC,ALDER)[k%3],(1.35,1.4,.6)[k%3]) for k,(x,z) in enumerate((x,z) for x in np.arange(-728.,-702.,4.6) for z in np.arange(2396.,2438.,5.2) if x>-729.+(2396.-z)*.05)]
    # Willow bushes at the corner of the turn, weeping birches and spruces at no. 2.
    out += [(-718.,2404.,HAZEL,1.5),(-714.6,2409.,ALDER,.8),(-711.4,2413.4,HAZEL,1.4),(-706.,2420.,MAPLE,.7),(-700.,2428.,LINDEN,.8),(-694.,2437.,BIRCH,.9),(-688.,2445.,LINDEN,.85)]
    out += [(*_yard(u,v),k,q) for u,v,k,q in ((-15.,12.,BIRCH,1.35),(-18.,16.,BIRCH,1.3),(-21.6,11.,BIRCH,1.4),(-24.,17.,BIRCH,1.25),(-14.6,19.,BIRCH,1.2),(-19.,6.,SPRUCE,.9),(24.,7.,SPRUCE,1.),(11.8,23.4,BIRCH,1.3),(16.,24.6,BIRCH,1.35),(10.4,17.6,BIRCH,1.25),(15.8,18.6,BIRCH,1.3),(21.,20.,BIRCH,1.2),(20.6,13.,BIRCH,1.1))]
    # Sparse shoots along the hall, bushes behind the bend.
    out += _belt([(-640.,2516.),(-600.,2571.),(-556.,2632.),(-524.,2676.)],7.4,[HAZEL,LILAC,MAPLE],.7,5)
    # 16: the clump of spruces west of the drive, bushes east of it.
    out += [(x,z,SPRUCE,q) for x,z,q in ((-229.,2916.,.95),(-233.4,2920.,1.05),(-237.6,2914.6,1.),(-241.,2921.,1.1),(-245.,2916.,.98),(-231.,2927.,1.08),(-236.,2930.,1.),(-242.6,2929.,1.12),(-247.6,2925.,1.),(-240.,2936.6,1.04),(-246.6,2935.,.96),(-251.,2930.,.9))]
    out += _belt([(-222.6,2930.),(-218.,2919.),(-220.,2908.)],3.2,[HAZEL,LILAC],1.1,6)+_belt([(-186.,2934.),(-170.,2938.),(-152.,2944.)],3.4,[HAZEL,LILAC],1.1,7)
    # Young growth before 16A and towards the station.
    out += _belt([BEL.at(s(-99,2962)+i*9.,14.+3.*(i%3)) for i in range(11)],4.6,[HAZEL,LILAC],.62,8)
    # Dense willows along the field on the other side, down to the white house.
    out += _thicket(BEL,s(-98,2958),s(-131,3120),-10.,-24.,4.8,(ALDER,LILAC,HAZEL),.6,9)
    out += _thicket(BEL,s(-136,3146)+16,s(-147,3196),-12.,-24.,5.4,(ALDER,HAZEL,LILAC),.62,10)
    # 22: strip of bushes before the panels, the row of spruces behind them.
    out += _thicket(BEL,s(-151,3196),s(-168,3288),10.,17.,4.2,(HAZEL,LILAC),.62,11)
    out += [(round(-237.4-.52*i,1),3218.+3.5*i,SPRUCE,.8+.06*(i*5%4)) for i in range(9)]
    # 26: lawn with bushes, one spruce.
    out += [(-232.,3466.,HAZEL,1.1),(-229.,3458.,LILAC,1.2),(-235.6,3459.,HAZEL,1.2),(-238.,3452.6,SPRUCE,.85),(-236.4,3490.6,MAPLE,.6),(-128.,3357.,HAZEL,1.1),(-120.,3355.,LILAC,1.2),(-112.,3353.,MAPLE,.7)]
    # Trubnaya: poplars before the works on both sides, bushes along the slab walls.
    t = TRU.at
    out += _thicket(TRU,30.,92.,9.,21.,5.6,(LINDEN,MAPLE,LINDEN,ALDER),1.2,12)
    out += _thicket(TRU,120.,152.,9.,17.,5.4,(LINDEN,MAPLE,ALDER),1.1,13)+_thicket(TRU,176.,232.,9.5,18.,5.8,(LINDEN,MAPLE,HAZEL),1.,14,gaps=((186.,206.),))
    out += _belt([t(20.,-15.),t(130.,-15.4),t(240.,-15.)],5.4,[LINDEN,MAPLE,ALDER],1.,15)+_belt([t(272.,-9.6),t(330.,-9.8),t(392.,-9.6)],4.4,[HAZEL,LILAC,MAPLE],.8,16)
    out += [(*t(412.,-14.),MAPLE,1.),(*t(424.,-17.),LINDEN,1.),(*t(436.,-15.),HAZEL,1.4),(*t(541.,-8.4),SPRUCE,1.25),(*t(441.,9.6),ALDER,.75),(*t(503.,7.6),MAPLE,.85)]
    out += _belt([t(634.,-6.9),t(664.,-6.7)],2.8,[LILAC,HAZEL],.75,17)+_belt([t(600.,-14.),t(660.,-17.)],5.,[MAPLE,HAZEL],.9,18)
    # Kamala and the track of Vokzalnaya: overgrown verges on the overhead picture.
    out += _belt([KAM.at(150.,-9.4),KAM.at(236.,-9.4)],5.4,[MAPLE,HAZEL,LILAC],.8,19)+_belt([KAM.at(300.,10.),KAM.at(376.,10.)],5.6,[MAPLE,HAZEL],.8,20)
    out += _belt([VOK.at(14.,-7.),VOK.at(110.,-7.)],5.,[HAZEL,ALDER,LILAC],.7,21)+_belt([VOK.at(14.,7.),VOK.at(124.,7.4)],4.6,[HAZEL,MAPLE,ALDER],.75,22)
    return out


class Works:
    """What tools/agadullina.py asks of a quarter, for streets of yards and halls."""
    name,seed,area = "belinskogo",1124,None

    def __init__(self):
        self.lines,self.sites,self.drop,self.guard = LINES,SITES,DROP,[]
        self.foot = {k:np.array([(*r.at(float(s),0),s) for s in np.arange(0,r.cum[-1],.5)]) for k,r in LINES.items()}
        self.boxes,self.walls = _boxes(),_walls()
        self.cars = CARS

    def keep(self, x, z):
        return np.zeros(np.shape(x),bool) if np.ndim(x) else False

    def _near(self, points, keys=None):
        q = np.asarray(points,float)
        from scipy.spatial import cKDTree
        if not hasattr(self,"trees_"):self.trees_ = {k:cKDTree(p[:,:2]) for k,p in self.foot.items()}
        return np.min([self.trees_[k].query(q)[0] for k in keys or self.foot],axis=0)

    # Carriageways: village roads without kerb, pavement and paint.
    def bare(self, q):
        return -1560<q.real<112 and 2270<q.imag<3565 and float(self._near([(q.real,q.imag)])[0])<7.

    unlined = bare

    def unplanted(self, x, z):
        return -1560<x<112 and 2270<z<3565 and float(self._near([(x,z)])[0])<16.

    # The private quarters have such open ground, the works here do not.
    def seen_open(self, x, z):
        return False

    def _slope(self, points):
        return np.zeros(len(points),bool)

    _bald = _slope

    def lane_tree(self, spare=0.):
        from scipy.spatial import cKDTree
        return cKDTree(self.foot["VOK"][:,:2])

    def lanes(self, layers, x0, z0, pixel):
        paved,stone,dirt = layers
        for key,p in self.foot.items():
            a,b = p[:,:2].min(0)-14,p[:,:2].max(0)+14
            i0,i1 = int((a[0]-x0)//pixel),int((b[0]-x0)//pixel)
            j0,j1 = int((a[1]-z0)//pixel),int((b[1]-z0)//pixel)
            cut = np.s_[j0:j1,i0:i1]
            zz,xx = np.mgrid[cut]
            x,z = xx*pixel+x0+pixel*.5,zz*pixel+z0+pixel*.5
            from scipy.spatial import cKDTree
            d,n = cKDTree(p[:,:2]).query(np.stack((x,z),-1))
            half = {"BEL":4.2,"TRU":3.6,"KAM":3.1,"VOK":2.6}[key]
            v = np.clip((d-half+.6)/1.,0,1)*np.clip((17.-d)/3.,0,1)
            stone[cut] = (stone[cut]*(1-v)).astype(stone.dtype)
            # Sandy shoulders.
            rag = Street._grain(x*.6,z*.6)
            k = np.clip((half+1.5+.8*rag-d)/1.2,0,1)
            old = np.zeros_like(d)
            if key=="VOK":old = np.clip((half+1.6-d)/1.,0,1)
            if key=="TRU":old = np.clip((half+1.6-d)/1.,0,1)*np.clip((p[n,2]-430.)/60.,0,1)*.55
            paved[cut] = (paved[cut]*(1-old)).astype(paved.dtype)
            dirt[cut] = np.maximum(dirt[cut],(k*(.86 if key!="VOK" else .92)*235*np.maximum(np.clip((d-half+1.2)/1.2,0,1),old)).astype(dirt.dtype))
        fill(GROUND,layers,x0,z0,pixel)

    def mown(self, near, x0, z0, pixel):
        """No meadow flowers beside the roads, the pictures show weeds and tall grass."""
        for p in self.foot.values():
            a,b = p[:,:2].min(0)-64,p[:,:2].max(0)+64
            cut = np.s_[int((a[1]-z0)//pixel):int((b[1]-z0)//pixel),int((a[0]-x0)//pixel):int((b[0]-x0)//pixel)]
            zz,xx = np.mgrid[cut]
            from scipy.spatial import cKDTree
            d = cKDTree(p[:,:2]).query(np.stack((xx*pixel+x0+1.,zz*pixel+z0+1.),-1))[0]
            near[cut] = np.where(d<60.,np.maximum(near[cut],158),near[cut]).astype(near.dtype)

    # Trees
    def _solid(self):
        if not hasattr(self,"solid_"):
            from shapely import Polygon,LineString,unary_union
            own = [Polygon(corners(v["rect"],1.6)) for g in self.sites.values() for v in g]+[Polygon(corners(g["rect"],1.4)) for g in self.boxes]
            own += [LineString(w[0]).buffer(1.) for w in self.walls]+[Polygon(corners(r,2.)) for r in (q["rect"] for q in FUELS)]
            self.solid_ = unary_union(own)
            self.open_ = unary_union([self.solid_]+[Polygon(p).buffer(0) for p,_ in GROUND])
        return self.solid_,self.open_

    def spots(self):
        from shapely import contains_xy
        q = _plants()
        p = np.array([r[:2] for r in q])
        # The verge of 6.4 m stays free, crowns keep off walls and yards.
        ok = ~contains_xy(self._solid()[1],p[:,0],p[:,1])&(self._near(p)>6.4)
        posts = np.array([r[:2] for r in POLES])
        ok &= np.hypot(p[:,0,None]-posts[None,:,0],p[:,1,None]-posts[None,:,1]).min(1)>1.8
        # Open grass between the wall of the white house and the track.
        ok &= ~((p[:,0]>-136)&(p[:,0]<-84)&(p[:,1]>3206)&(p[:,1]<3242))
        return [r for r,k in zip(q,ok) if k]

    def trees(self, tr, height):
        """Trees standing in the yards and on the verges take the seen places."""
        from shapely import contains_xy
        spots = self.spots()
        q = tr[:,[0,2]]
        box = (q[:,0]>-1640)&(q[:,0]<340)&(q[:,1]>2260)&(q[:,1]<3580)
        i = np.flatnonzero(box)
        d = self._near(q[i])
        held = (d<13.)|contains_xy(self._solid()[1],q[i,0],q[i,1])|((q[i,0]>-136)&(q[i,0]<-84)&(q[i,1]>3206)&(q[i,1]<3242))
        idx = i[held]
        rng = np.random.default_rng(self.seed)
        order = sorted(spots,key=lambda p:-p[3])
        for n,k in enumerate(idx):
            if n<len(order):x,z,kind,size = order[n]
            else:
                # More trees than places: bushes beside the others.
                x,z,*_ = order[n%len(order)]
                x,z = x+rng.uniform(-2.2,2.2),z+rng.uniform(-2.2,2.2)
                kind,size = LILAC,.5
                if self._near([(x,z)])[0]<6.4 or contains_xy(self._solid()[1],x,z):x,z,kind,size = *order[n%len(order)][:2],LILAC,.4
            tr[k] = x,height(x,z)-.12,z,kind,size,rng.uniform(0,6.283)
        rows = [(x,height(x,z)-.12,z,k,size,rng.uniform(0,6.283)) for x,z,k,size in order[len(idx):]]
        print("Works of Belinskogo:",len(idx),"trees moved,",len(rows),"added",flush=True)
        return np.vstack((tr,np.array(rows))).astype("<f4") if rows else tr

    # Furniture
    def plot_set(self):
        rows = [[k,h,c,q,0,[round(float(v),2) for p in line for v in p]] for line,k,h,c,q in self.walls if k not in ("relief","rails","slab")]
        return dict(ruts=[],masts=[],fences=rows,gates=[],garages=self.boxes,pipes=[],barns=[],poles=POLES,wires=WIRES,drops=[],stations=FUELS,dust=self.dust(),mounts=[[-121.4,3231.4,.2]])

    def precast(self):
        """Slab walls and railings go to the builder of Agadullina."""
        return [dict(p=[list(p) for p in line],kind=k,h=h,c=c,post=q,gap=3.) for line,k,h,c,q in self.walls if k in ("relief","rails","slab")]

    def works(self):
        """Weeds of the verges in drifts, x and z in turn."""
        from shapely import contains_xy
        rng = np.random.default_rng(self.seed+5)
        out = []
        for key,p in self.foot.items():
            half = {"BEL":5.8,"TRU":5.6,"KAM":4.4,"VOK":3.4}[key]
            n = int(p[-1,2]*4.4)
            s,d = rng.uniform(0,p[-1,2],n),half+rng.exponential(2.6,n)
            d *= rng.choice((-1,1),n)
            q = np.array([LINES[key].at(float(a),float(b)) for a,b in zip(s,d)])
            q = q[(np.abs(d)<13.)&(rng.random(n)<1.1*(.6+.5*Street._grain(q[:,0]*.35,q[:,1]*.35)))]
            out.append(q)
        q = np.vstack(out)
        q = q[~contains_xy(self._solid()[1],q[:,0],q[:,1])&(self._near(q)>3.4)&(self._near(q,("BEL","TRU"))>5.4)]
        return dict(grass=[round(float(v),1) for p in q for v in p])

    def dust(self):
        """Pale crushed stone over the dark earth of the ground map: strips along the
        roads (points, offsets, share of sand, wear) and yards as cells of 2.5 m."""
        from shapely import Polygon,contains_xy,distance,points,unary_union
        strips = []
        def strip(key, s0, s1, offs, sand, old):
            p = [LINES[key].at(float(s),0) for s in np.linspace(s0,s1,max(3,round((s1-s0)/2.6)+1))]
            strips.append([[list(v) for v in p],offs,sand,old])
        end = {k:float(r.cum[-1]) for k,r in LINES.items()}
        # Beige shoulders of Belinskogo, the whole width elsewhere.
        for o in ((3.3,4.4,5.7,7.),(-7.,-5.7,-4.4,-3.3)):strip("BEL",96.,end["BEL"]-2.,o,[1.]*4,1.)
        strip("TRU",3.,end["TRU"]-2.,(-6.2,-4.4,-2.,0.,2.,4.4,6.2),[1.,.8,.24,.18,.24,.8,1.],1.)
        strip("KAM",3.,end["KAM"]-2.,(-4.4,-3.,-1.4,0.,1.4,3.,4.4),[1.,.9,.6,.55,.6,.9,1.],1.)
        strip("VOK",3.,end["VOK"]-1.,(-3.2,-1.8,0.,1.8,3.2),[1.]*5,.5)
        yards = []
        solid = unary_union([Polygon(corners(v["rect"],.3)) for g in self.sites.values() for v in g]+[Polygon(corners(g["rect"],.3)) for g in self.boxes])
        for poly,(kind,_) in GROUND:
            if kind!="dirt":continue
            a = Polygon(poly).buffer(.8).difference(solid)
            x0,z0,x1,z1 = (round(v/2.5)*2.5 for v in a.bounds)
            nx,nz = int((x1-x0)/2.5)+2,int((z1-z0)/2.5)+2
            xx,zz = np.meshgrid(x0+2.5*np.arange(nx),z0+2.5*np.arange(nz))
            v = np.where(contains_xy(a,xx,zz),np.clip(distance(points(xx,zz),a.boundary)/2.6,.12,1.),0.)
            yards.append([x0,z0,nx,"".join(str(int(round(float(q)*9))) for q in v.ravel())])
        return dict(strips=strips,yards=yards)


BEL_FOOT = np.array([(*BEL.at(float(s),0),s) for s in np.arange(0,BEL.cum[-1],.5)])
# Canopy before the kiosk, its price board is left without words.
FUELS = [dict(rect=[-163.6,3089.,13.,7.6,-1.36+math.pi*.5],h=4.5,word="",tint="2c5fae",board=[-136.6,3093.6,-1.36+math.pi*.5])]


def _line():
    rows,links = [],[]
    def run(street, s0, s1, off, step=38.):
        first = len(rows)
        n = max(1,round((s1-s0)/step))
        for i in range(n+1):
            s = s0+(s1-s0)*i/n
            _,u = street.frame(s)
            p = street.at(s,off)
            rows.append([*p,round(math.atan2(u[1],u[0]),3),1])
            if i:links.append([len(rows)-2,len(rows)-1])
        return first
    q = lambda x,z:float(BEL_FOOT[int(np.hypot(BEL_FOOT[:,0]-x,BEL_FOOT[:,1]-z).argmin()),2])
    run(BEL,q(-706,2404),q(-500,2688),-7.6)
    run(BEL,q(-430,2825),q(-150,2904),-8.4)
    run(BEL,q(-99,2962),q(-200,3452),11.)
    run(TRU,24.,420.,-5.4)
    run(TRU,452.,735.,-4.7)
    # The pair beside the transformer at the white house.
    rows.extend([[-122.4,3234.4,.2,1],[-128.4,3231.6,.2,1]]);links.append([len(rows)-2,len(rows)-1])
    run(KAM,30.,560.,8.2)
    return rows,links


POLES,WIRES = _line()
# Car park of Trubnaya on n0, the station and the drives; the places vary between pictures.
_PARK = min(range(0,700),key=lambda s:math.dist(TRU.at(s,0),(-1365.6,2997.)))
CARS = [(*TRU.at(_PARK+a+3.*i,d),*u) for a,d,u,n,gone in ((1.,19.7,(-.832,.555),20,(3,9,15)),(-20.,14.4,(.832,-.555),15,(5,6,12)),(-24.,7.9,(.832,-.555),13,(4,9,10))) for i in range(n) if i not in gone]
CARS += [(-157.6,3082.,.2,-.98),(-206.,2914.,.97,.25),(-218.6,3501.,.9,.3),(-738.,2420.,.9,.1),(-744.,2428.,.9,.1),(66.,3310.,.98,.2),(65.4,3314.,.98,.2),(64.8,3318.,.98,.2)]
QUARTER = Works()
