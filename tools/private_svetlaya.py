"""Private houses of Traktornaya, upper Kombainovskaya, Svetlaya and the west
side of Ovrazhnaya, between Vysokovoltnaya and Pismyanskaya.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture. Open panoramas
stand outside these lanes: one shows the corner house at Vysokovoltnaya
(pan:ks_res10971). Other walls, windows and fences are estimates.
"""
from private_homes import Quarter,YARDS
from private_street import Street
from private_vesel import _h

LINES = dict(
    TR=Street([(2651,1100),(2655,1095),(2700,1062.5),(2740,1025),(2770,996),(2800,970),(2830,946),(2860,922.5),(2885,903.5)],3141),
    KN=Street([(2725.5,1156.5),(2800,1080),(2825,1052.5),(2860,1010),(2880,985),(2910,945),(2916.5,938.5)],3143),
    SV=Street([(2774,1211),(2800,1188.7),(2820,1170),(2855,1132.5),(2880,1103.5),(2910,1072.5),(2940,1032.5),(2962.5,1005),(2976,986)],3145),
    LS=Street([(2880,1103.5),(2905,1122.5),(2927.5,1147.5),(2931,1180)],3147),
    OV=Street([(2866,1299),(2890,1252.5),(2900,1227.5),(2920,1192.5),(2931,1180),(2945,1167.5),(2972.5,1127.5),(3002.5,1085),(3025,1060),(3031,1040),(3025,1025),(3005,1005),(2976,986)],3149),
    PI=Street([(2885,903.5),(2916.5,938.5),(2976,986)],3151),
    VN=Street([(2650,1103.5),(2671,1122),(2706.5,1133),(2725.5,1156.5),(2774,1211),(2804,1242.5),(2866,1299)],3153))
SEEN = {
    # Dark gable over the lawn, green roof (pan:ks_res10971)
    -500022:_h("e2dfd6","siding_wall","gableend","2fa893",2.7,3.6,front=(-.84,-.55),gable="35322f",verge="2a8f80",trim="ece9e0"),
}
FENCE = {}
# The house (2858,895.5) of tools/lower_lanes.py stands on this roof.
YARDS["svetlaya"]["sheds"] = [q for q in YARDS["svetlaya"]["sheds"] if tuple(q[:2])!=(2856.7,898.6)]
HOMES = [tuple(r) for r in YARDS["svetlaya"]["homes"]]
AREA = [(2640,1074),(2647,1055),(2664,1051),(2685,1042),(2725,1005),(2785,950),(2815,926),(2862,888),(2885,903),(2917,940),(2977,985),(3005,1005),(3034,1036),(3051,1031),(3065,1045),(3064,1064),(3048,1091),(3036,1113),(3017,1144),(2988,1178),(2973,1188),(2951,1195),(2930,1222),(2910,1248),(2891,1270),(2872,1292),(2774,1206),(2727,1152),(2706,1128),(2672,1115),(2651,1099)]
QUARTER = Quarter("svetlaya",6173,LINES,HOMES,SEEN,FENCE,asphalt=(),
    low=True,
    bounds=(2636,884,3074,1300),fade=(2640,888,3070,1296),wires=("TR","KN","SV","OV"),verges=True,area=AREA,
    # Lawn at the shop and the open strip of the ravine.
    clear=[[(2650,1100),(2668,1088),(2712,1122),(2706,1130),(2672,1118)],[(2706,1096),(2722,1086),(2753,1118),(2745,1141),(2722,1141),(2698,1120)],[(2935,1160),(2945,1150),(3022,1030),(3027,1040),(3020,1058),(2968,1128)],[(2870,1286),(2902,1206),(2912,1200),(2896,1238)],[(2870,1214),(2888,1195),(2902,1206),(2894,1240),(2874,1236)]])
SITES = QUARTER.sites
# Steel pole and the wooden one on the lawn (pan:ks_res10971).
QUARTER.ladders = [(2600.6,1042.4,2.35)]
QUARTER.stands = [(2624.4,1047.9,2.35,0)]
# Earth lanes of the picture: two ruts with turf between.
QUARTER.tracks(dict(SV=.35,OV=.4,LS=.35))
QUARTER.tracks(dict(TR=.4,KN=.4),faint=True)
# The bend to Vysokovoltnaya is earth, no patch of old asphalt.
QUARTER.earth = [([(2866,1299),(2877,1277.7),(2884,1264)],3.)]
