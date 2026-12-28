"""Private houses of Geofizikov: the lane from the field to the bend of
Farrakhova and the south side of the road to Vishkina.

Panoramas of 25 May 2025: pan:ks_s1136, ks_s1136a, ks_s1136b and
ks_s1136h313783852 to h528748136. Footprints come from OSM, roofs without a
panorama from the overhead picture. Backs and yards are estimates. The big gas
pipe and the forged fence of no. 5 are drawn by game/streets/geofizikov.gd.
"""
import base64
import zlib
import numpy as np
from private_homes import Quarter,YARDS,LILAC,HAZEL,MAPLE
from private_street import Street
SPRUCE,LINDEN,ALDER = 2,3,10

# x, z, w, d, a. On the panoramas but neither in OSM nor on the overhead picture.
NEW = {-28748099:(135.6,2606.5,14.5,12.5,.24)}
# id, line, x, z, w, d, a, storeys, roof, ridge
_ROOFS = [
    (528748097,"NX",115.3,2594.9,14.5,12.,-1.38,2,"b9c0c0","z"),(-28748099,"NX",135.6,2606.5,14.5,12.5,.24,1,"3a434c","z"),
    (528748104,"NX",152.8,2603.3,14.6,14.,.25,2,"45404a","z"),(528748105,"NX",189.,2611.3,16.2,11.9,1.83,1,"3c4146","x"),
    (528748106,"NX",224.4,2618.8,13.8,13.,-2.9,1,"b8323a","x"),(528748111,"NX",241.1,2622.8,13.7,13.,-1.37,2,"2f8f83","x"),
    (528748112,"NX",264.3,2628.9,13.3,12.7,.22,1,"2f6f66","z"),(528748113,"NX",283.3,2635.2,12.,11.7,.21,1,"a9b8bc","z"),
    (528748114,"NX",298.6,2638.7,12.8,11.4,-2.91,1,"aab6ba","z"),(528748115,"NX",315.3,2644.,13.4,12.5,-1.37,1,"a9b8bc","x"),
    (528748110,"NX",342.9,2653.2,12.7,11.5,1.8,1,"a9c0c4","x"),(528748109,"NX",362.5,2655.3,14.8,11.8,1.81,1,"2f8f7c","x"),
    (528748108,"NX",387.3,2660.7,22.9,13.,-2.92,1,"a9bcc2","x"),(528748107,"NX",419.,2667.5,13.2,10.7,-1.35,1,"4a403c","x"),
    (313783858,"NX",436.1,2670.5,11.3,9.8,.24,2,"a9c0c6","z"),
    (528748100,"GF",121.5,2659.2,12.9,11.6,.25,1,"c2323a",None),(528748101,"GF",138.5,2664.6,15.1,11.4,.26,1,"a9b8bc","x"),
    (528748102,"GF",157.6,2671.1,15.6,11.7,-2.88,1,"7d7d6a","x"),(528748103,"GF",179.2,2676.6,12.6,8.4,1.79,1,"a5a9a8","x"),
    (528748128,"GF",231.9,2679.4,15.2,13.7,1.79,2,"b9c2c4","x"),(528748131,"GF",267.,2692.3,16.1,12.8,1.82,1,"c8323a",None),
    (528748133,"GF",289.3,2699.3,15.5,14.7,.24,2,"8f2830","x"),(528748136,"GF",326.4,2711.,14.3,13.5,-2.94,1,"6e4a44",None),
    (313783854,"GF",364.2,2705.8,19.5,17.,.29,2,"c83a3c",None),(313783853,"GF",383.5,2722.9,16.4,11.8,-2.83,2,"c4322c","z"),
    (313783852,"GF",405.8,2726.6,17.,12.,-1.31,1,"b8302c",None),
    (528748116,"GF",195.4,2715.8,18.2,15.,-1.35,1,"2f9f8f",None),(528748119,"GF",250.3,2729.8,15.,14.4,3.39,1,"84403a","x"),
    (528748122,"GF",274.6,2734.2,17.3,12.,1.74,1,"b5323a","x"),(528748125,"GF",311.2,2739.6,23.8,13.2,.22,1,"c4343a",None),
    (1449952205,"GF",352.6,2749.6,13.6,13.1,-1.36,1,"5e4038","x"),
    (313783855,"FX",429.4,2711.3,10.8,10.5,-1.36,2,"9a6258","x"),
]
_SHEDS = [
    (143.,2653.,8.,6.,"b8323a"),(217.5,2642.,5.,7.,"b8323a"),(238.5,2664.5,8.,9.,"a9bcc2"),(263.,2677.5,5.,6.,"b8323a"),
    (291.,2673.5,8.,9.,"b03038"),(370.6,2656.,6.,28.,"c4323a"),(334.,2641.,4.,14.,"a9bcc2"),(301.,2752.,15.,6.,"c4343a"),
    (254.,2749.,5.5,30.,"9fb0b6"),(205.,2730.,4.5,9.,"2f9f8f"),(344.,2714.,4.,9.,"a83038"),(309.,2709.5,4.,7.,"a9bcc2"),
    (438.,2692.,4.5,18.,"a9bcc2"),(299.,2663.5,6.,5.,"5a4a44"),(281.,2612.8,.1,.1,"5a4a44"),
]
_SHEDS.pop()


def _soil():
    nx,nz = 180,140
    bits = np.zeros((nz,nx),np.uint8)
    # Dug beds behind the houses on the overhead picture.
    for x,z,w,d in ((160.,2632.,18.,16.),(192.,2643.,1.,1.),(296.,2661.,24.,16.),(330.,2680.,22.,22.),(352.,2682.,16.,18.),
                    (400.,2690.,30.,22.),(422.,2692.,18.,24.),(166.,2622.,20.,10.),(236.,2652.,16.,8.),(192.,2737.,16.,14.),
                    (330.,2748.,16.,8.),(238.,2742.,14.,22.)):
        i,j = int((x-98.)/2),int((z-2570.)/2)
        bits[max(0,int(j-d/4)):int(j+d/4),max(0,int(i-w/4)):int(i+w/4)] = 1
    return dict(x0=98,z0=2570,nx=nx,nz=nz,bits=base64.b85encode(zlib.compress(np.packbits(bits).tobytes())).decode())


YARDS["geo"] = dict(homes=[],sheds=[[x,z,w,d,.23,c,"shed"] for x,z,w,d,c in _SHEDS],crowns=[[326.,2690.,2.],[240.,2700.,1.6],[180.,2650.,2.],[414.,2684.,1.8]],soil=_soil())
LINES = dict(
    UA=Street([(124.,2588.6),(134.,2590.6),(147.,2593.6)],2140),
    UB=Street([(125.,2593.),(135.,2595.),(146.,2597.8)],2141),
    GF=Street([(98,2673.5),(200,2698),(299,2721.5),(352,2733),(400,2743.5),(409,2751),(432,2746)],1136),
    NX=Street([(112,2573),(142,2579),(205,2593),(343,2630),(448,2656)],2136),
    FX=Street([(459,2668),(452,2705),(446,2733),(434,2752)],2137),
    GC=Street([(299,2722),(292,2768),(285,2811)],2138),
    GT=Street([(226,2839),(284,2812.5),(345,2785),(409,2753)],2139))


def _h(wall, fabric, roof, top, eaves=3., rise=None, **more):
    out = dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,**more)
    if rise:out["rise"] = rise
    return out


SEEN = {
    # b: pale yellow, two storeys, light sheets, glazed veranda to the road.
    528748097: _h("e8d68c","siding_wall","gable","b9c0c0",5.3,2.9,trim="f0f0ec",verge="e2e2dc",flues=[],win=[[-3.6,1.2,2.,1.5],[-1.4,1.2,2.,1.5],[.8,1.2,2.,1.5],[3.,1.2,2.,1.5],[-2.6,3.9,1.2,1.4],[2.4,3.9,1.2,1.4]]),
    # b: unfinished, concrete blocks with boarded openings and a blue door.
    -28748099: _h("a8a59c","brickw","gableend","3a434c",3.5,2.9,gable="3a4550",verge="343c44",blank=True,flues=[],
        bays=[[.7,1.25,2.3,"3f86a8"],[-3.4,2.2,1.5,"b6b8b4",.9],[4.2,2.2,1.5,"b6b8b4",.9]]),
    # h101: red brick, two storeys, pale verge, dark flue.
    528748104: _h("9c4a36","brickw","gableend","45404a",4.9,2.9,trim="f0f0ec",verge="d9d6cc",flues=[[2.6,-1.4,1.5,1.2,"33343a"]],win=[[-3.4,2.9,.8,1.5],[.6,3.7,1.4,1.5],[4.4,3.7,1.1,1.5],[.6,.9,1.4,1.5]]),
    # s1136: cream plaster, one attic window, two dark flues on the left.
    528748105: _h("ebcb98","plaster","gableend","2c2523",3.1,3.9,trim="cdbfa3",verge="2c2523",quoin="cdbfa3",flues=[[-3.4,1.6,.7,1.3,"2f3236"],[-2.4,-.6,.7,1.9,"2f3236"]],
        win=[[-3.6,.9,1.5,1.6],[-.4,.9,1.6,1.6],[3.2,.9,1.6,1.6],[1.2,4.,1.6,1.5]]),
    528748106: _h("a8553c","brickw","hip","b8323a",3.,2.6),
    # h128: grey brick, red brick quoins and casings, two attic windows.
    528748111: _h("b7aea0","brickw","gambrel","2f8f83",3.7,4.3,trim="a4432f",verge="a4432f",quoin="a4432f",flues=[[-2.4,-2.,1.,.9,"3f8f88"]],
        win=[[-3.4,.9,1.4,1.5],[2.6,.9,1.6,1.5],[-2.2,4.1,1.4,1.6],[1.4,4.1,1.,1.6]]),
    # h128: yellowish lower part, white boards in the gable.
    528748112: _h("d9d2b0","siding_wall","gableend","2f6f66",2.9,3.9,gable="eceeec",trim="f0f0ec",verge="e2e6e2",flues=[[4.4,1.,.2,.6,"b9bcbd"]],win=[[-3.8,.9,1.1,1.5],[-1.,.9,1.4,1.5],[3.4,.9,1.6,1.5],[-.4,3.9,1.2,1.5]]),
    # h131: grey brick with red casings under a broken roof.
    528748113: _h("a59d92","brickw","gambrel","a9b8bc",3.,4.4,trim="a4432f",verge="a4432f",flues=[],win=[[-3.,.9,1.4,1.5],[2.8,.9,1.4,1.5],[0.,4.,1.3,1.6]]),
    528748114: _h("9f998f","brickw","gableend","aab6ba",3.1,4.,trim="a4432f",verge="77787a",flues=[[-2.4,2.,1.3,1.,"7d8f9a"]],win=[[-2.8,.9,1.3,1.5],[2.6,.9,1.3,1.5],[-.6,3.8,1.1,1.5]]),
    528748115: _h("c9bd9c","brickw","gableend","a9b8bc",3.1,4.4,verge="b9bcb8",flues=[]),
    # h852: white gable of two storeys far on the right.
    313783858: _h("e9eae6","plaster","gableend","a9c0c6",5.,3.,trim="f0f0ec",verge="e2e6e2",flues=[]),
    # h119, h122: seen across the field.
    528748116: _h("e2e4de","siding_wall","hip","2f9f8f",3.,2.8),
    528748119: _h("93503c","brickw","gable","84403a",2.9,3.6,flues=[]),
    528748122: _h("e9e7e0","plaster","gambrel","b5323a",3.,4.2,trim="e4e4df",verge="efeee8",flues=[]),
    528748125: _h("a8553c","brickw","hip","c4343a",3.,3.6,flues=[[-4.,-1.,.8,.8,"9c5a45"]]),
    # h205: cream house under a long brown roof, eaves to the field.
    1449952205: _h("ecd38c","siding_wall","gableend","5e4038",2.9,4.1,trim="5a3a30",verge="4a332c",flues=[]),
    # h854: yellow, two storeys, red hips.
    313783854: _h("dcc27c","brickw","hip","c83a3c",5.6,3.,trim="f0f0ec",verge="e9e6dc",flues=[[4.,-2.,.9,.8,"b04a34"]]),
    # h854: orange brick with white casings and a stepped flue.
    313783853: _h("b0583a","brickw","gambrel","c4322c",3.2,4.6,trim="efece2",verge="b0a08c",band="cdb58c",flues=[[-1.,2.6,1.2,1.3,"a8402c"]],
        win=[[-2.9,.9,2.2,1.7],[2.4,.9,2.4,1.7],[-1.7,4.1,1.2,1.5],[1.7,4.1,1.2,1.5]]),
    # h852, h854: red hips over red brick, a red awning before the front.
    313783852: _h("a04832","brickw","hip","b8302c",3.1,4.3,verge="c4322c",flues=[],bays=[[-3.2,3.,2.4,"a9a49a"]],win=[[.4,.9,1.8,1.4],[3.6,.9,1.8,1.4]]),
    # h855: cream boards, three windows, brown tiles, long dark flue.
    313783855: _h("efdfa2","siding_wall","gable","9a6258",4.5,2.5,trim="f0f0ec",verge="efeee8",flues=[[1.2,-.8,2.6,.5,"3f3634"]],win=[[-3.5,1.6,1.1,1.6],[-1.3,1.6,1.4,1.6],[2.9,1.6,1.6,1.8]]),
}
BROWN,SILVER,DARK = ("6e362c","45302a"),("a9b1b6","7f888d"),("44302c","2e2422")
FENCE = {
    528748097:None,-28748099:None,528748104:None,528748105:None,528748111:("a9a59b","8a867c","sheet",1.4),528748112:("2f6f5c","24463a","sheet",1.4),
    528748113:("cfcac0","a4432f","block",1.2),528748114:("5a342c","3f2c26","sheet",1.7),528748115:("5a4a3c","3f342c","sheet",1.6),
    313783853:("a82a2c","b0583a","sheet",1.7),313783852:("c4282a","a04832","sheet",1.9),313783854:("a82a2c","b0583a","sheet",1.7),
    1449952205:None,528748125:None,528748122:(*SILVER,"sheet",1.8),528748119:(*SILVER,"sheet",1.8),313783855:None,
}
LINES["GF"].lines = [
    # Round no. 10: grey sheets to the field, dark ones to the lane.
    ([(341.,2758.),(354.5,2766.),(366.,2764.8),(382.,2759.)],"sheet",1.8,*SILVER,2.5),([(382.,2759.),(383.,2745.),(361.,2740.4),(345.,2737.4),(341.,2758.)],"sheet",1.7,*DARK,2.5),
    ([(298.4,2757.),(318.,2759.),(336.,2754.),(340.,2738.)],"sheet",1.8,*SILVER,2.5),
    ([(227.,2716.),(225.,2757.),(247.,2763.)],"sheet",1.8,*SILVER,2.5)]
LINES["FX"].lines = [([(440.4,2702.),(436.6,2722.4),(423.,2720.4)],"sheet",1.7,*DARK,2.5),
    ([(420.6,2734.6),(432.4,2732.4),(435.4,2723.6)],"sheet",1.8,"7c3c30","56302a",2.5)]


def _gf(x, n):
    """Metres east and metres south of the axis of the road to Vishkina."""
    z = 2573.+(x-112.)*.2 if x<142. else 2579.+(x-142.)*.2222 if x<205. else 2593.+(x-205.)*.2681
    return round(x-.21*n,2),round(z+.978*n,2)


LINES["NX"].lines = [([_gf(168.2,9.2),_gf(146.,9.2),_gf(146.,13.)],"sheet",1.8,"4a3430","33302e",2.5)]
LINES["NX"].drives_world = [(_gf(168.,5.6),_gf(213.6,5.6),3.,"concrete")]
LINES["NX"].boxes_world = [
    # Both garages of no. 5, those of nos. 11 and 15.
    ([*_gf(209.3,12.8),8.4,8.2,-2.92],3.1,"ebcb98","plaster","4a3a34","3c4146","pediment",1),
    ([*_gf(177.2,12.8),8.6,8.2,-2.92],3.1,"eed299","plaster","4a3a34","33383c","pediment",1),
    # Pale stone, the left one taller, the right one under a lean turquoise roof.
    ([254.8,2617.2,6.4,7.,-2.88],3.2,"c9bb9a","stone","2f5f50","a39c8c","flat",1),([249.,2614.3,6.8,6.,-2.88],2.4,"b9ab8c","stone","2f5f50","3f9f90","flat",1),
    ([307.6,2632.8,6.6,8.,-2.9],2.8,"6d6964","brickw","4a3a36","6f7a82","pediment",1)]
LINES["FX"].boxes_world = [([416.7,2727.6,6.2,14.,-.2],2.8,"cba97c","brickw","5a342c","6e3c32","pediment",1)]
_PIPE = "c9ae4a"
QUARTER = Quarter("geo",1136,LINES,_ROOFS,SEEN,FENCE,asphalt=("NX",),verges="grass",bounds=(98,2580,446,2845),fade=(90,2578,454,2853),
    wires=("GF",),short={("NX",1):26.,("GF",-1):26.,("GF",1):34.,("FX",1):12.},own=("FX","GC","GT","UA","UB"),
    # Field south of the lane and the mouth at the bend.
    bald=[[(98,2683),(180,2703),(180,2845),(98,2845)],[(180,2760),(284,2768),(278,2845),(180,2845)],[(300,2762),(400,2756),(446,2745),(446,2845),(290,2845)],[(160,2584),(216,2598),(214,2604),(158,2592)],[(234,2604),(264,2611),(258,2628),(230,2620)]],
    plants=[(290.8,2787.,MAPLE,.5),(292.6,2789.,HAZEL,.6),(324.6,2628.8,ALDER,.4),(320.6,2628.4,LINDEN,.5),(316.4,2627.4,MAPLE,.36),(322.6,2627.6,LILAC,.8),(318.6,2626.8,HAZEL,.8),(314.8,2626.,LILAC,.7),(325.8,2628.,HAZEL,.8),
        # Thuja and guelder rose before the wall of no. 15 (h131).
        (*_gf(289.6,4.7),SPRUCE,.42),(*_gf(292.,4.6),LILAC,.6),(*_gf(294.,4.9),LILAC,.55),(*_gf(287.2,4.6),HAZEL,.5),(*_gf(285.,4.8),LILAC,.55),(127.4,2597.6,HAZEL,.8)])
# The concrete before nos. 3 and 5 stays paved, geofizikov.gd lays its slabs.
QUARTER.turf = [[_gf(a,n),_gf(b,n),_gf(b,19.),_gf(a,19.)] for a,b,n in ((112.,142.,4.4),(142.,167.,4.4),(167.,205.,9.4),(205.,214.4,9.4),(214.4,330.,4.4))]
# Street trees of the plan that the panoramas of the south side do not show.
QUARTER.sight = [[_gf(a,n) for n in (2.,20.)]+[_gf(b,n) for n in (20.,2.)] for a,b in ((112.,142.),(142.,205.),(205.,345.))]
SITES = QUARTER.sites
