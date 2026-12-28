"""Private houses along the forest: Vasilkovaya, Yagodnaya and Lugovaya with the
east side of Sufiyanova.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture. Panoramas of May
2025 show only the ends of the lanes: Yagodnaya from Repina (pan:ks_s1108a) and
at the forest (pan:ks_s1108b), the crossing of Vasilkovaya and Neftyanikov
(pan:atmos_s1020, atmos_s1020_b1). Every other wall, window and fence is an
estimate.
"""
import math
from private_homes import Quarter,YARDS,MAPLE,LINDEN,BIRCH,LILAC,HAZEL
from private_street import Street

LINES = dict(
    SU=Street([(976,2263),(930,2453),(928,2476),(915,2534),(903,2601),(889,2666),(878,2744)],2186),
    V=Street([(1059,2268),(1015,2476),(959,2762),(942,2858)],2020),
    Y=Street([(1145,2271),(1144,2287),(1126,2375),(1115,2432),(1102,2491),(1078,2592),(1057,2668),(1042,2739),(1033,2776)],2108),
    L=Street([(1249,2267),(1246,2285),(1218,2407),(1208,2450),(1202,2476),(1190,2495),(1180,2504),(1173,2506)],2059),
    RE=Street([(976,2263),(1059,2268),(1131,2272),(1145,2271),(1154,2269),(1200,2271),(1249,2267)],2176),
    A=Street([(930,2453),(1015,2476),(1102,2491),(1173,2506)],2123),
    # Neftyanikov loses its asphalt behind the last corner (pan:ks_s1108b).
    NE=Street([(878,2744),(959,2762),(1000,2769.7)],2167),NY=Street([(1000,2769.7),(1033,2776)],2168))


def _h(wall, fabric, roof, top, eaves=2.95, rise=None, **more):
    out = dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,**more)
    if rise:out["rise"] = rise
    return out


SEEN = {
    # Yagodnaya from Repina: red brick under a brown roof, cream siding under a
    # blue one, a tall grey house behind it.
    -400384:_h("a4553c","brickw","gableend","5d4038",3.1,3.6,verge="4a3630",flues=[[1.6,-3.,.9,.9,"6a5a52"]]),
    1458158500:_h("e2cf9d","siding_wall","gableend","3557b8",3.2,4.2,verge="3557b8",trim="8a6a4a"),
    -400395:_h("a7a9a8","siding_wall","gableend","8f9599",5.2,2.2),
    # At the forest: log house with a glazed gable, block house of two storeys,
    # cream house under a brown pyramid roof.
    -400409:_h("c08a3e","planks","gable","5e443b",4.8,3.2,verge="5a3f34",trim="6a4a30",porch=0),
    -400408:_h("cfcabd","brickw","hip","5a3f3a",5.4,2.,verge="4a3630",trim="4a3f3a",porch=0),
    -400419:_h("dccda2","plaster","hip","6b4641",3.,2.8,verge="4f3833"),
    # Vasilkovaya beyond Neftyanikov: red brick under grey sheets.
    314573715:_h("93493a","brickw","gableend","8b9092",3.2,3.2,flues=[[-1.8,-1.5,.8,.9,"6e3a30"]]),
}
FENCE = {
    -400384:("3d322d","2f2724","picket",1.5),1458158500:("2747b4","24408f","sheet",1.7),-400395:("2747b4","24408f","sheet",1.7),
    -400409:None,-400408:("b9bdbd","7d8184","sheet",1.7),-400419:("5e2f28","45221e","sheet",1.8),
}
LINES["RE"].lines = [
    ([(1068.,2292.),(1092.,2294.),(1134.,2297.)],"picket",1.5,"3d322d","2f2724",2.5),
    ([(1149.,2285.),(1160.,2286.),(1176.,2287.)],"sheet",1.7,"2747b4","24408f",2.5)]
LINES["NE"].lines = [
    ([(1001.,2764.4),(1014.,2766.8),(1026.,2768.8),(1029.6,2765.),(1033.,2750.),(1035.5,2739.)],"sheet",1.8,"6a352b","45221e",2.5)]
# Flat shapes of the overhead picture that the panoramas show as open ground.
YARDS["forest"]["sheds"] = [q for q in YARDS["forest"]["sheds"] if min(math.dist(q[:2],p) for p in ((1028.5,2766.1),(1133.8,2294.1)))>1.]
QUARTER = Quarter("forest",4407,LINES,[tuple(r) for r in YARDS["forest"]["homes"]],SEEN,FENCE,asphalt=("SU","RE","NE"),bounds=(900,2255,1258,2862),
    fade=(904,2259,1254,2858),wires=("V","Y","L","RE","A"),
    bald=[[(1064,2274),(1140,2275),(1136,2292),(1062,2289)]],
    plants=[(970.5,2771.5,LILAC,1.5),(973.4,2770.6,HAZEL,1.3),(1009.,2773.,HAZEL,.5),(930.,2768.5,MAPLE,.7),(934.5,2769.5,HAZEL,1.4),(939.5,2770.5,HAZEL,1.2),(942.,2774.,MAPLE,.6),(1022.,2762.,LILAC,1.),
        # Edge of the forest beside the lane.
        *((x,z,(BIRCH,MAPLE,LINDEN)[n%3],(.95,.85,.9,1.05)[n%4]) for n,(x,z) in enumerate(((1044.4,2776.7),(1049.9,2773.7),(1046.4,2768.5),(1050.6,2765.2),(1052.1,2761.3),(1049.8,2756.4),(1051.2,2752.4),(1051.7,2748.2),(1050.9,2743.7),(1054.5,2739.6),(1053.7,2735.1))))],
    # Rank weeds between the brown fence and the road, forest close to the lane.
    weeds=[[(1001.,2765.4),(1014.,2767.8),(1026.6,2769.8),(1030.6,2765.6),(1034.,2750.4),(1036.6,2751.),(1033.4,2766.6),(1028.6,2772.4),(1014.,2769.8),(1001.,2767.4)]],
    # Yellow gas pipe over the lane at the corner and on along Neftyanikov.
    pipes=[[(966.,2770.4,0.),(966.,2770.4,4.4),(962.6,2770.8,4.2),(953.,2769.,4.2),(946.6,2767.6,4.2),(946.6,2767.6,2.7),(938.,2766.,2.7),(929.,2764.2,2.7),(921.,2762.6,2.7),(921.,2762.6,0.)]])
SITES = QUARTER.sites
