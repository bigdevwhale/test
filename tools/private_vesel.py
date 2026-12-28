"""Private houses of Vesyolaya, Vesyoly pereulok and Sosnovskaya with the lower
end of Kombainovskaya, the south side of Vysokovoltnaya below Asfaltnaya and
the row above Chaikovskogo.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture. Panoramas of May
2025 look from the two ends only: the garages and the mast at Asfaltnaya
(pan:ks_res10220), the corner of Kombainovskaya and Chaikovskogo
(pan:atmos_jx1_1048, atmos_jx3_1048b) and the yard at Bugulminskaya
(pan:atmos_jx2_1089a). Every house not in SEEN is an estimate. The plots of
Asfaltnaya and Peschanaya west of the border belong to tools/lower_lanes.py.
"""
import math
from private_homes import Quarter,YARDS,MAPLE,HAZEL,BIRCH,LILAC
from private_street import Street

SPRUCE = 2
LINES = dict(
    VE=Street([(2531,1093.3),(2554,1101),(2566,1113),(2580,1130),(2592,1145),(2606,1163),(2617.5,1190),(2629,1206.6),(2637.5,1244.5)],3109),
    KO=Street([(2725.5,1156.5),(2708,1178),(2679.6,1201),(2661.3,1222),(2647,1235),(2637.5,1244.5),(2628.8,1254.6),(2618,1274),(2606.5,1300),(2593.3,1317.4),(2570,1346.5),(2546,1369),(2531,1421)],3111),
    SO=Street([(2593.3,1317.4),(2601,1323),(2643.8,1333),(2686.5,1337.8),(2732,1342),(2754.5,1344.6),(2797,1351.5)],3113),
    VP=Street([(2661.3,1222),(2667,1232),(2706,1255),(2731,1278.5),(2738,1290),(2732,1342)],3117),
    VV=Street([(2589.6,1048),(2614.7,1071),(2650,1103.5),(2671,1122),(2706.5,1133),(2725.5,1156.5),(2774,1211),(2804,1242.5),(2866,1299),(2863,1320),(2889,1365),(2897,1393),(2901.5,1406),(2897,1425)],3129),
    CH=Street([(2531,1423),(2557,1429.5),(2610,1442),(2656,1448),(2717,1452),(2776,1450),(2828,1445),(2904,1434),(2950,1419.7)],3131))


def _h(wall, fabric, roof, top, eaves=2.95, rise=None, **more):
    out = dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,**more)
    if rise:out["rise"] = rise
    return out


SEEN = {
    # Corner of Kombainovskaya (pan:atmos_jx3_1048b)
    -300001:_h("9a5a40","brickw","gable","23a05c",2.8,3.2,trim="ece9e0",verge="1f8a50",porch=0),
    -300002:_h("b9a88c","brickw","gable","9a3f3e",2.7,2.6,rect=[2587.,1398.,15.,8.5,.14],verge="6a3a30",porch=0),
    -300003:_h("8fa3b4","siding_wall","gable","2f4a9a",2.7,2.7,rect=[2603.4,1399.3,15.,9.,.12],verge="3a63b8",porch=0),
    254907285:_h("dbd6c6","plaster","hip","b9c4c6",6.6,3.4,socle="8d877c",trim="eeece4",verge="d5d3ca",n=11,porch=0,flues=[]),
    # Row of garages at Asfaltnaya, grey walls to the lawn, doors to the passage (pan:ks_res10220)
    -300212:_h("a39d90","brickw","flat","6e6a62",2.7,rect=[2581.4,1085.2,48.,6.5,-.748],coping="6e6a62",win=[],blank=1,porch=0,flues=[],bays=[[-21.6+4.8*k,3.,2.2,("5a4a3c","6a6f71","7a3a30","4a5a52")[k%4]] for k in range(10)]),
}
FENCE = {
    -300001:("1fa05c","1a804a","sheet",1.7),-300002:("2f6fb8","2a5f9a","sheet",1.8),-300003:("2f6fb8","2a5f9a","sheet",1.8),-300212:None,254907285:None,
    -300206:("d9b92f","b99a28","sheet",1.8),-300205:("d9b92f","b99a28","sheet",1.8),
}
# The second row of garages looks back over the passage.
LINES["VE"].boxes_world = [([2592.1,1094.,50.,6.5,2.394],2.7,"a39d90","brickw","5f5a50","6e6a62","flat",10),
    # White garage with a green and a red gate beside the green house (pan:atmos_jx3_1048b).
    ([2574.9,1403.8,3.1,9.4,.13],2.5,"d9d6cc","plaster","2f7a3a","c9ccca","flat",1),([2578.,1404.2,3.1,9.4,.13],2.5,"d9d6cc","plaster","8e2f36","c9ccca","flat",1)]
# The large two-storeyed building between the lanes is drawn here too, a public house of the city plan.
# Six roofs behind the houses of Chaikovskogo already stand in tools/lower_lanes.py (barns).
YARDS["vesel"]["sheds"] = [q for q in YARDS["vesel"]["sheds"] if tuple(q[:2]) not in
    {(2566.9,1258.),(2563.5,1276.4),(2554.3,1296.3),(2557.5,1317.2),(2561.4,1296.5),(2560.8,1303.7)}]
HOMES = [tuple(r) for r in YARDS["vesel"]["homes"]]+[(254907285,"VE",2628.5,1122.4,36.9,25.7,.9,2,"b9c4c6","hip")]
# Houses above Chaikovskogo stand far behind the verge: the fence goes just before the house.
CH = LINES["CH"]
def _near(x, z):
    return min(math.dist((x,z),CH.at(float(s),0.)) for s in range(0,int(CH.cum[-1]),2))
FACE = {r[0]:("CH",round(_near(*r[2:4])-r[5]*.5-3.,1)) for r in HOMES if r[1]=="CH"}
AREA = [(2524,1090),(2538,1072),(2590,1040),(2618,1066),(2653,1098),(2673,1115),(2709,1126.5),(2731,1152),(2779,1206),(2809,1237.5),(2874,1297),(2871,1319),(2897,1363),(2908,1400),(2952,1392),(2952,1418),(2905,1431),(2828,1444),(2776,1449),(2717,1451),(2656,1447),
    (2610,1441),(2557,1429),(2529,1421),(2540,1380),(2549,1330),(2556,1250),(2566,1175),(2567,1140),(2569,1127),(2550,1106),(2527,1098)]
QUARTER = Quarter("vesel",5191,LINES,HOMES,SEEN,FENCE,asphalt=("CH",),face=FACE,
    low=True,
    bounds=(2522,1040,2954,1446),fade=(2526,1044,2950,1442),wires=("KO","SO","VP","VV"),verges=True,area=AREA,short={("VE",1):21.,("VE",-1):21.},
    # Lawn before the garages, the green beside the lane and the slope at the bypass.
    clear=[[(2527,1096),(2542,1072),(2588,1044),(2603,1062),(2560,1098),(2548,1104)],[(2612,1190),(2630,1212),(2637,1243),(2623,1272),(2604,1272),(2608,1200)],[(2800,1345),(2860,1330),(2862,1368),(2836,1430),(2790,1440),(2822,1385)],
        [(2592,1106),(2640,1150),(2612,1160),(2580,1128)]],
    # Trees over the bypass (pan:atmos_jx1_1089).
    plants=[(2866.,1410.,SPRUCE,.9),(2862.,1407.,SPRUCE,.8),(2872.,1408.,BIRCH,.85),(2882.,1404.,BIRCH,.6),(2890.5,1407.,BIRCH,1.),(2870.,1412.,HAZEL,1.1),(2878.5,1409.,HAZEL,1.),(2857.,1412.,HAZEL,1.3),
        # Young growth on the slope (pan:atmos_jx2_1089a), bushes of the corner at Asfaltnaya (pan:ks_res10220).
        (2909.6,1413.6,HAZEL,1.),(2914.2,1411.,HAZEL,1.1),(2926.,1408.,LILAC,.6),(2934.,1410.,LILAC,.5),(2546.6,1081.2,HAZEL,.85),(2543.2,1088.,LILAC,.6),(2539.,1090.4,LILAC,.5),
        # Willows before the blue house (pan:atmos_jx3_1048b).
        (2567.5,1416.,HAZEL,2.6),(2574.,1418.5,HAZEL,2.3),(2583.,1419.,MAPLE,.95),(2595.,1422.,HAZEL,1.8),(2609.,1424.,MAPLE,.85),(2621.,1427.,HAZEL,1.6)],
    # Open grass at both mouths (pan:atmos_jx1_1048, atmos_jx2_1089a).
    bald=[[(2520,1398),(2560,1406),(2632,1416),(2630,1452),(2516,1450)],[(2845,1450),(2850,1428),(2864,1405),(2884,1398),(2955,1388),(2955,1452)]])
SITES = QUARTER.sites
# Path between the fences instead of a carriageway.
QUARTER.ruts = dict(VE=[(4.,float(LINES["VE"].cum[-1])-3.,.35,3.8)])
QUARTER.tracks(dict(KO=.4,VV=.35,SO=.45,VP=.45),faint=True)
# Gravel instead of the paving at the mouth, no old asphalt at the bend.
QUARTER.earth = [([(2536.5,1095.2),(2546,1098.2)],2.2),([(2846,1280.8),(2866,1299),(2863,1320),(2868,1329)],3.)]
QUARTER.lawn = [[(2535,1092),(2543,1077),(2560,1064),(2572,1078),(2562,1104),(2546,1103)]]
# Lattice mast on the lawn: x, z, height.
QUARTER.masts = [(2578.7,1076.,27.)]
# Asphalt between earth shoulders, the wide gravel mouth of Kombainovskaya, the drives beside it and the lot opposite.
QUARTER.kerbless = {"CH"}
QUARTER.pads = [[(2536.,1399.),(2538.5,1410.),(2544.,1420.),(2556.,1427.),(2518.,1418.),(2527.,1410.),(2531.,1400.)],[(2537.,1407.2),(2563.,1408.2),(2563.,1410.),(2538.,1410.)],
    [(2631.,1418.),(2640.,1420.),(2636.,1442.),(2630.,1441.)],[(2522.,1427.),(2553.,1435.5),(2538.,1441.),(2522.,1445.)]]
# Second way down from the yellow yard, the path past the mast.
QUARTER.trails = [([(2887.,1399.),(2883.,1408.),(2874.5,1418.),(2866.,1427.),(2858.,1436.)],3.6,0.),([(2555.,1099.),(2566.,1086.),(2577.,1073.5),(2590.,1058.)],2.,0.)]
# Poles of the two corners, one with a prop.
QUARTER.stands = [(2527.4,1414.,1.8,1),(2543.4,1407.8,1.8,1,(2547.2,1408.6)),(2549.9,1411.8,1.8,1),(2564.4,1082.,2.4,0),(2548.6,1086.6,2.4,0),(2540.4,1101.4,2.4,1)]
