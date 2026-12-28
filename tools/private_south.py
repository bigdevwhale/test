"""Private houses south of Kazanskaya: Repina, Ushakova, Musy Dzhalilya,
Farrakhova below Repina, Sufiyanova, Nakhimova, Bogdana Khmelnitskogo and Aivazovskogo.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture. SEEN lists what the
street panoramas show (May 2025: pan:ks_s1160*, ks_s1176*, ks_s1189h5316839*,
atmos_s1186*; Ushakova 44 to 48, 58 and 60 on an autumn drive, Dzhalilya 44 to
65 on a winter one). Every other wall, window and fence is an estimate.
"""
import numpy as np
from private_homes import Quarter,YARDS,MAPLE,LINDEN,ROWAN,LILAC,HAZEL,APPLE
from private_street import Street

SPRUCE = 2
LINES = dict(
    D=Street([(693,1977),(685,2010),(677,2077),(650,2210)],2160),
    DA=Street([(650,2210),(610,2388),(545,2682),(525,2799),(521,2822)],2161),
    F=Street([(585,1954),(540,2186)],2192),
    FS=Street([(568,2192),(461,2659)],2193),
    N=Street([(773,1988),(724,2226),(691,2405),(631,2700),(610,2807)],2165),
    U=Street([(840,2000),(796,2242),(758,2418),(743,2482),(703,2714),(693,2782),(679,2836)],2189),
    B=Street([(871,2257),(863,2288),(838,2394),(830,2435),(809,2583),(791,2727),(787,2772),(772,2834)],2125),
    SU=Street([(976,2263),(930,2453),(928,2476),(915,2534),(903,2601),(889,2666),(878,2744),(853,2847)],2186),
    A=Street([(610,2388),(691,2405),(758,2418),(830,2435),(930,2453)],2120),
    # Asphalt.
    R=Street([(450,2168),(540,2186),(568,2192),(650,2210),(724,2226),(796,2242),(871,2257)],2176),
    NE=Street([(461,2659),(545,2682),(631,2700),(703,2714),(791,2727),(878,2744),(959,2762)],2167),
    BY=Street([(879,2003),(891,2015),(902,2035),(908,2063),(909,2112),(900,2170),(881,2245),(871,2257)],2126),
    KZ=Street([(585,1954),(624,1960),(650,1965),(693,1977),(718,1980),(773,1988),(840,2000),(879,2003)],2041))

BRICK,YELLOW,SILICATE = "a5533a","cdb181","cbc8c0"


def _h(wall, fabric, roof, top, eaves=2.95, rise=None, **more):
    out = dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,**more)
    if rise:out["rise"] = rise
    return out


SEEN = {
    # Garage of white brick under green sheets on the corner of Vasilkovaya (pan:atmos_s1020).
    528748151: _h("d5d3c8","brickw","flat","1f7a50",2.3,.3,rect=[970.8,2776.4,6.4,8.6,1.7508],coping="1f7a50",blank=1,porch=0,bays=[[-1.8,3.,2.35,"3f4244"]],flues=[[1.,-3.,.6,.7,"1f7a50"]]),
    # Repina
    314570365: _h("d8bd8b","brickw","gableend","c3c6c2",3.1,4.3,wing=["right",.52,2.5,"b9a581","brickw","flat"],quoin="a5482f",trim="a5482f",n=2,attic=1.3,flues=[[-3.4,-3.,1.,1.5,"8f8c86"]],porch=0),
    531683797: _h("9c4a34","brickw","gableend","2f8f7a",2.9,3.8,verge="2f8f7a"),
    531683817: _h("cfcbbd","siding_wall","gable","4c9a63"),
    531683882: _h("d9dcd8","siding_wall","gable","55b073",3.,4.1),
    531683912: _h("e2e4e3","plaster","gableend","bdb59c",2.7,3.2,verge="2b4b8a"),
    531683964: _h("e3e5e1","plaster","gableend","6f7a78",2.9,2.6,verge="2f8f7a"),
    531693176: _h("d0c6b4","plaster","gable","b53a35"),
    # Kazanskaya at the bend (pan:ks_s1041a, h531683923, h531683973, h531693167)
    531693167: _h("e4e6e2","siding_wall","gable","eceeec",2.8,3.3,trim="e4e4df",porch=0),
    531683973: _h("dde4ea","siding_wall","gableend","bfc4c6",5.7,3.1,front=(.16,-.99),wing=["right",.27,2.5,"8d8f90","steel_wall","lean"],verge="e6eaec",trim="423c3a",attic=.8,win=[[-4.4,1.,1.4,1.5],[-1.6,1.,1.4,1.5],[1.2,1.,1.4,1.5],[-4.4,3.8,1.4,1.45],[-1.6,3.8,1.4,1.45],[1.2,3.8,1.4,1.45],[-1.97,6.4,.8,1.]],flues=[]),
    # Ushakova
    531683963: _h("a8804e","planks","gableend","a9a59c",3.1,3.9,verge="6a4e30"),
    531683965: _h("b95430","brickw","gableend","27775a",3.1,4.,verge="2a8a63",attic=1.7,win=[[-3.6,1.,1.7,1.5],[.6,1.,.75,1.5],[2.2,1.,.75,1.5],[3.8,1.,.75,1.5],[0,3.6,1.7,1.35]],trim="2a8a63"),
    531683914: _h("b98a6c","brickw","gable","aca79b",2.8,3.9),
    531683915: _h("b95430","brickw","gableend","2f7d4a",5.2,3.4),
    531683921: _h("e4e5e1","plaster","gableend","b9beba",5.6,3.2),
    531683971: _h("d5d3ca","brickw","gableend","a5aaa8",2.8,2.9),
    531683970: _h("ddd3b4","plaster","gableend","9aa0a0",2.9,3.2),
    531683969: _h("e0e1de","planks","gableend","aeb2b0",2.8,2.7,verge="2a5a9a"),
    531683968: _h("35608c","planks","gableend","2f8f72",2.8,2.7),
    531683899: _h("e3ddc4","siding_wall","gable","7c3a44",3.2,3.2,verge="efece0"),
    531683898: _h("d9d4c6","plaster","gable","d9796c",2.9,2.8),
    314570398: _h("e6e3dc","plaster","gableend","6a5048",2.9,4.1,verge="8a5a44"),
    314570399: _h("e4e4df","plaster","gambrel","a8aca8",3.1,4.3,verge="e9e9e4"),
    528748142: _h("d5d3ca","plaster","gambrel","5a626b",3.,4.4),
    528748145: _h("9a9e9f","steel_wall","gable","6a6f73",4.4,1.5,n=0,porch=0),
    531683925: _h("d2b57f","brickw","hip","c3c9c9",3.7,1.7,porch=0),
    314570404: _h("c2bfb8","plaster","gableend","4b4846",5.2,2.6),
    314570406: _h("e0d2a5","siding_wall","gableend","a9b3bb",2.9,4.7,verge="aab4bd"),
    # Musy Dzhalilya, west side
    314570364: _h("e6e2d6","plaster","hip","8c4a38",5.6,2.4),
    314570368: _h("d9b878","plaster","gableend","c8c8c0",3.,4.2,verge="2a7a63",win=[[-2.2,.9,1.3,1.4],[2.4,.9,1.1,1.5],[.3,3.7,1.2,1.5]],flues=[]),
    314570370: _h("c0b6a6","plaster","gableend","8f9698",2.9,4.4),
    531630986: _h("c8b078","brickw","hip","c5ced2",5.6,1.7,wing=["left",.46,3.2,"c8b078","brickw","hip"],n=2,flues=[],porch=0,annex=[[.8,6.6,2.8,2.8,2.7,"hip","8a3f33","efeae0","plaster","door"]]),
    531630984: _h("d6d4cd","brickw","hip","7c4436",3.2,2.1),
    314570375: _h("bdbab3","brickw","gable","5f4238",3.2,2.3),
    314570376: _h("dedad0","plaster","gable","8a5f4e",2.9,3.4),
    314570377: _h("d8d6cf","stone","hip","4a63d0",2.9,2.6),
    314570378: _h("5f8f92","planks","hip","4fcdb8",2.7,3.9,band="35606a",ridge=2.7,hook=-6.,flues=[[-3.,1.2,.85,1.,"7a2a30"]],n=0,porch=0),
    314570379: _h("d8cda8","siding_wall","hip","b03a48",3.,3.1),
    314570381: _h("dfb6a8","plaster","gable","35b068",3.1,2.3),
    314570385: _h("dfb6a8","plaster","gable","35b068",3.1,2.3),
    314570384: _h("c9c5bc","brickw","hip","c6c9c6",3.,2.8),
    314570383: _h("ddd6b8","siding_wall","gable","c04a4a",2.8,2.8),
    314570389: _h("d2d3cf","plaster","gable","4a6aa8"),
    314570390: _h("e3e4e0","siding_wall","gableend","aab0ae",2.9,3.6),
    314570392: _h("d8cf9f","siding_wall","gableend","4a3f3a",3.,3.4,trim="e2e2da",verge="4a3a32"),
    531630982: _h("d5d6d3","stone","flat","9ba19c",5.8,None,coping="3fb54a",porch=0),
    313783860: _h("c9b183","brickw","gableend","a9a59c",3.1,3.6,verge="ded8c6"),
    313783861: _h("e2e3e4","plaster","gableend","a9afb0",3.,3.4),
    313783862: _h("c6ad85","brickw","gableend","9aa09f",3.,3.9),
    313783864: _h("b0563a","brickw","gambrel","9aa09c",3.2,3.8),
    # and the east side
    314570366: _h("b79a7c","brickw","gableend","a7aaa6",5.3,2.7),
    314570367: _h("d9d6cb","brickw","gableend","bfc3bf",2.9,3.5),
    314570369: _h("d9d9d2","siding_wall","gable","3c4450",2.9,3.6),
    314570371: _h("e1ddd2","plaster","gableend","b5453f",3.,3.2),
    314570372: _h("c9b48c","brickw","gable","5a6470"),
    314570373: _h("a08d7d","brickw","gambrel","c3c9c8",2.6,3.9,front=(-1.,.15),gable="1f7f80",trim="eef0ee",verge="eef0ee",porch=0),
    531683798: _h("5f84a4","planks","gableend","7d8285",2.7,3.2,front=(-1.,-.2),gable="3a78b0",trim="e6ebee",verge="2f62a0",porch=0),
    531683799: _h("b7b2a6","brickw","gable","7d7d7a"),
    531683800: _h("b8b0a0","brickw","gable","b3b7b4",5.4,1.9),
    314570380: _h("a8563c","brickw","gableend","b1b6b4",2.7,2.7),
    531683801: _h("b9bab4","plaster","gable","9aa1a3"),
    314570382: _h("4a3f38","planks","gableend","4d4b4a",2.9,3.5),
    531683802: _h("c7ae8a","brickw","gableend","a9afaf",2.9,2.8),
    314570388: _h("c5c6c0","plaster","hip","8c9498",2.8,2.6),
    314570387: _h("c9ccd0","siding_wall","gableend","9ba2a6",2.8,2.9,verge="5a86c0"),
    314570391: _h("a54a35","brickw","gable","7a3a34",3.1,3.4),
    314570393: _h("dcdcd4","brickw","gable","2a7ac0",3.4,2.6,porch=0),
    531683803: _h("1f7d50","siding_wall","gambrel","a8a59c",2.8,4.1),
    314570407: _h("d8cfb8","brickw","gableend","a9a9a2",3.5,4.8),
    314570408: _h("d9cf9f","siding_wall","gable","8a3a3a",2.8,3.),
    # Nakhimova
    531683818: _h("e8e9ea","siding_wall","gableend","2279ac",2.9,3.1,trim="e4e6e6",verge="1f6f66"),
    531683881: _h("e0cd72","plaster","gable","2882af",3.,2.8,verge="1d5a4a"),
    531683807: _h("d2a184","plaster","gableend","787c6e",4.6,3.,verge="3a2f2c"),
    531683806: _h("6f8fa0","planks","gableend","aab0b0",2.8,2.4,wing=["right",.5,2.6,"a59b52","planks","flat"],n=2,attic=.7,porch=0,trim="dfe2de"),
    531683805: _h("d3d1ca","plaster","gableend","a9a59a",2.9,4.4,verge="1f8a94"),
    531683804: _h("c9f0e2","plaster","hip","2e5967",5.8,1.9,trim="a9d6d2"),
    531683896: _h("ece2bd","siding_wall","gable","8a3a3f",2.9,2.9),
    314570397: _h("d8c8bc","brickw","gableend","b9bcb6",3.,3.7),
    314570400: _h("c9b9a0","brickw","gableend","b5b0a4",3.,4.),
    314570396: _h("a94f34","brickw","gableend","99a5a5",5.2,2.4,verge="e3e0da",porch=0),
    313783866: _h("d8bd62","plaster","gable","8f9b96",5.6,2.2),
    313783867: _h("cdb9a8","brickw","hip","4a3a40",5.8,1.6),
    314570401: _h("d9d2c8","brickw","gableend","3f97b0",3.,3.7,verge="19a0a0",n=3,attic=1.5,gable="e4e7e6",quoin="b98a6c",flues=[[-3.2,-2.,.8,.8,"2f9f98"]]),
    313783868: _h("cbb79c","brickw","gable","3f8fb0",5.8,1.9),
    314570403: _h("e5e2de","plaster","gambrel","4a4a50",3.2,3.9,trim="3a3c40",win=[[-2.6,.95,1.5,1.4],[2.4,.95,1.3,1.4],[-1.6,3.75,1.15,1.35],[1.6,3.75,1.15,1.35]]),
    313783869: _h("d2cabc","brickw","gable","b2b8b4",5.8,1.3),
    314570405: _h("e2d6a2","siding_wall","gableend","dcdcd8",2.9,4.1,verge="8a8f94"),
    # Bogdana Khmelnitskogo
    531693168: _h("d9bd8a","plaster","gambrel","4a3436",5.4,3.4,verge="5a2f26",cut=10.,n=2,attic=1.5,trim="a5806a",porch=0),
    531693169: _h("e6e3de","plaster","gableend","a83a40",2.9,3.),
    531693171: _h("dccb96","siding_wall","gableend","b5b1a8",2.9,3.2),
    531693172: _h("e5e1d6","plaster","gambrel","b9b6aa",2.9,3.9),
    531693173: _h("e4e6e8","plaster","gableend","c2bfb4",2.9,2.8,verge="2453a8"),
    531693174: _h("2a5aa0","planks","gableend","3f9a68",2.8,3.),
    531693175: _h("e0d3a0","siding_wall","gableend","a5625f",2.9,3.7,verge="6a4a40"),
    531693177: _h("e3d795","siding_wall","gableend","5a4038",3.1,4.4),
    531693212: _h("9a5a48","brickw","gableend","3aa872",2.9,4.4),
    531693195: _h("c8b79a","brickw","hip","5b4d51",3.3,2.4),
}
BROWN,GREEN,BLUE,TEAL,GREY,CRIMSON,DARK = ("5a3b30","45302a"),("1f6a42","2a5a3f"),("2d4aa6","2f3f78"),("1f8a92","2a6a70"),("969da1","6d7377"),("7d1f30","5a2428"),("33292a","2b2425")


def _f(c, h=1.75, kind="sheet"):
    return (*c,kind,h)


FENCE = {
    531693167:None,531683973:_f(("c9c6b4","a9a596"),1.3),
    314570365:_f(BROWN,1.6),531683797:_f(GREY,1.8),531683817:_f(GREEN),531683882:_f(GREEN,1.9),531683912:_f(GREY,2.1),531683964:_f(("1f3a30","24332c")),
    531693176:_f(("a02430","7a2a2c")),531683963:_f(("4a3630","3c2f2b")),531683965:_f(("2b8a4a","2a5a3f"),1.5),531683971:_f(("5e1f22","45201f"),1.6),
    531683969:_f(BLUE,1.6),531683968:_f(("8b8578","6f695e"),1.6,"picket"),531683899:_f(("7c3232","5a2a28")),531683898:_f(GREY,1.9),314570398:_f(CRIMSON,1.9),
    314570399:_f(GREY,1.4),528748142:_f(("b5b3ab","8d8a82"),2.),531683925:_f(GREY,1.4),314570404:_f(("4a4e55","3b3e44"),1.7),314570406:_f(TEAL,1.8),
    314570364:_f(("6b3f30","8a5a44")),314570366:_f(("6a4028","4a3024"),1.9),314570367:_f(("1f7a55","2a5a48"),1.6),314570369:_f(BLUE,1.6),314570371:_f(BROWN,1.5),
    314570372:_f(BLUE,1.6),314570373:_f(TEAL,1.6),531683798:_f(("5a2a2c","40201f"),1.5),531683799:_f(BROWN,1.7),314570380:_f(GREY,1.3),531683801:_f(GREY,1.3),
    314570382:_f(DARK,1.2,"picket"),314570388:_f(("6f7478","5a5e62"),1.6),314570387:_f(("6f7478","5a5e62"),1.4),314570391:_f(("5e2a24","4a2420"),1.7),314570393:_f(GREEN,1.4,"picket"),
    314570368:_f(("c9b99a","c9b99a"),1.45,"block"),314570370:_f(BLUE,1.6),531630986:_f(("c3beb2","6a3f34"),1.65),531630984:_f(("a04a34","a04a34"),2.,"block"),314570375:_f(BLUE,1.8),314570376:_f(BROWN,1.8),
    314570377:_f(("1f5c3a","274a36"),1.6),314570378:_f(GREEN,1.95),314570379:_f(("4a3630","3c2f2b"),1.6),314570381:_f(("1f7a4a","5f5a50"),1.4,"picket"),
    314570384:_f(("c9b9a5","8a3c34"),1.6),314570383:_f(("7d8084","5f6266"),1.5),314570389:_f(("a33a34","2f4f80"),1.7),314570390:_f(GREEN,1.7),314570392:_f(BROWN,1.7),
    313783860:_f(("b89c78","7a6248"),1.5,"picket"),313783861:_f(GREEN,1.8),313783862:_f(TEAL,1.8),313783864:_f(("1d5c4c","9a4c36"),2.),313783865:_f(("3f474c","2f3538"),1.6),
    314570407:_f(("2a9aa8","2a6a70"),1.7),314570408:_f(CRIMSON,1.7),531630982:None,
    531683818:_f(("2433c8","5a9ad0"),1.7),531683881:_f(GREY,1.5),531683806:_f(("9aa6a8","5f93b4"),1.4,"mesh"),531683805:_f(("1f6a4a","2a5a3f"),1.7),
    531683804:_f(("3f8468","24382f"),1.8,"ornate"),531683896:_f(("7a2a26","3a2826"),1.8),314570397:_f(("8a1f2c","6a2028"),1.8),314570400:_f(("d5d6d2","b5b6b2"),1.4,"picket"),
    314570396:_f(CRIMSON,1.8),313783866:_f(("3a2622","2b2020"),1.7),313783867:_f(("2a6a52","2a5a48"),1.6),314570401:_f(("1f2f9a","2a2f3a"),1.7),
    313783868:_f(("1d8fae","b9a080"),1.7),314570403:_f(("3f454d","33373d"),1.7),313783869:_f(("4a342c","3a2a26"),1.5),314570405:_f(("1a98a8","2a7a84"),1.8),
    531693168:_f(("c0962c","a5533a"),2.1,"panel"),531693169:_f(("5a2620","45201c"),1.6),531693171:_f(("2c3a40","252d31"),1.4),531693173:_f(("2453a8","2a4a88"),1.7),
    531693174:_f(("9a988f","7a786f"),1.5,"picket"),531693175:_f(("5a2a24","45221e"),1.6),531693177:None,531693195:_f(("5e2f24","c9a56a"),1.9),
}
# Garages on the lane: metres to the viewer's right of the house, width, depth,
# height, wall, fabric, doors, roof, shape, bays.
GARAGES = {
    314570365:(6.2,7.6,5.4,2.9,"d8bd8b","brickw","d5d8d6","8d8a80","wicket",1),
    314570368:(-13.4,5.6,5.6,2.8,"d9b878","plaster","4a3a30","8a8880","flat",1),
    531683797:(11.5,9.,5.4,2.7,"9c4a34","brickw","8396a0","8d8f8c","flat",2),
    531683817:(8.4,3.8,5.,2.4,"cfc9bd","plaster","2f6b45","7a6f62","flat",1),
    531683914:(-12.6,9.6,5.4,2.6,"d9d6cf","plaster","e3e3de","8a8880","flat",2),
    314570366:(-12.6,6.,5.4,2.7,"7a4a2a","planks","3a2d28","5a4a40","flat",1),
    314570369:(10.8,7.8,5.4,2.6,"dfe2e6","plaster","3c2c28","8d9294","flat",2),
    314570371:(-8.4,4.4,5.4,2.6,"a34a33","brickw","3f2a26","8a3a34","flat",1),
    314570376:(10.6,7.6,5.6,2.9,"e6e2d8","plaster","4a3028","8a5f4e","flat",1),
    314570384:(10.4,4.6,5.2,2.6,"b39a7c","brickw","2a8a86","9a8f80","flat",1),
    314570383:(-9.6,6.,5.6,2.9,"4f3f3a","steel_wall","5a5654","7c8287","flat",1),
    313783860:(10.4,6.8,6.4,2.9,"d9cda8","siding_wall","d9dadb","c5c6c0","pediment",1),
    313783862:(-9.8,5.4,5.6,2.7,"b8a07c","brickw","2b2725","8a8880","flat",1),
    314570391:(-11.6,5.4,5.6,2.6,"a5482f","brickw","8a2f28","b23a3a","pediment",1),
    314570381:(-14.6,7.6,5.6,2.9,"d9c995","brickw","6a4030","a9a596","flat",1),
    531683818:(-12.4,5.6,5.4,2.6,"2a3fc0","steel_wall","6aa6d8","8a8d90","flat",1),
    531683881:(11.6,7.6,5.2,2.5,"7a6a58","planks","2f9a52","8a8880","flat",2),
    531683807:(-1.6,5.4,5.6,3.1,"cfc8ba","stone","4a403e","8a7d76","flat",1),
    313783868:(8.6,6.2,5.8,3.3,"d8c493","brickw","1f8ab0","b0aea6","flat",1),
    # Block garage with a dark gate right of the blue house (pan:ks_s1165h531683806).
    531683806:(8.6,5.4,5.6,2.7,"bdae8c","brickw","4a4644","4a3a34","flat",1),
    # White brick garage beside Nakhimova 62 (pan:ks_s1165h314570401).
    314570401:(-10.4,4.4,6.,2.7,"dcdad2","brickw","9aa0a4","5a5450","flat",1),
    531693168:(9.6,8.4,5.6,2.9,"d9c49a","plaster","4a3a34","5a4038","flat",2),
    531693174:(-9.4,5.4,5.4,2.8,"d9cfa8","siding_wall","3a3432","c9c6b8","flat",1,dict(off=20.)),
}
# Gas main on posts along the east side of Nakhimova below Neftyanikov
# (pan:ks_s1165h531683804, h314570401, h314570403), its spacing is an estimate.
_n = LINES["N"]
_s = _n.cum[3]+12.
MAIN = [(*(round(v,1) for v in _n.at(float(s),-5.2)),2.6) for s in np.arange(_s,_n.cum[-1]-8.,13.)]
# Brown fence round the corner plot of Khmelnitskogo 78 (pan:ks_s1126h531693177).
# Nakhimova 51 on the corner: crimson sheets round the yard and a glazed gallery
# over them along Neftyanikov (pan:ks_s1165h314570396).
LINES["N"].lines = [([(641.,2680.6),(639.8,2686.5),(638.4,2694.),(639.4,2698.9)],"sheet",2.,"7d2636","5a2028",2.5)]
YARDS["south"]["sheds"].append([645.1,2697.3,10.9,3.4,.1608,"b4bcbf","gallery"])
# Tall dark sheets of Kazanskaya 16 along the bypass (pan:ks_s1041h531693167).
LINES["BY"].lines = [([(888.4,2026.4),(893.4,2036.4),(898.,2046.)],"sheet",2.5,"3f322f","2f2624",2.5),
    ([(864.,2015.5),(883.,2021.5)],"sheet",1.8,"1f7048","2a5a3f",2.5)]
LINES["R"].lines = [([(859.1,2273.6),(862.7,2266.2),(853.1,2257.5),(844.3,2258.6)],"sheet",1.4,"4a342c","3a2a26",2.5)]
# Teal canopies beside Nakhimova 58, open below.
for _q in YARDS["south"]["sheds"]:
    if _q[5] in ("2c556a","2a565a"):_q[5:7] = ["1f9aa0","canopy"]
# Two corner houses stood on the edge of the carriageway: the plan draws the axes
# of Ushakova and Khmelnitskogo four metres east of the road.
for _q in YARDS["south"]["homes"]:
    if _q[0] in (531683963,531693201):_q[2] += 2.3
# Brick garage and teal gates between brick posts left of the teal gambrel.
LINES["DA"].boxes_world.append(([630.2,2359.9,4.2,6.,1.79],2.8,"c9b79c","brickw","e8e9e6","8f9698","flat",1))
# Pale garage and wrought gate of the red house at the southern corner (pan:ks_s1165h531683811).
LINES["DA"].boxes_world.append(([616.4,2427.6,4.6,5.4,1.79],2.6,"d9d3c6","plaster","3d3633","8a8880","flat",1))
for _q in YARDS["south"]["sheds"]:
    if _q[:2]==[952.7,2410.7]:_q[1],_q[3] = 2409.3,8.
QUARTER = Quarter("south",2202,LINES,[tuple(r) for r in YARDS["south"]["homes"] if r[0]!=528748148],SEEN,FENCE,asphalt=("DA","R","NE","BY","KZ","SU"),bounds=(446,1993,986,2850),
    fade=(446,1996,986,2846),garages=GARAGES,short={("FS",1):57.},own=[("FS",1)],
    # d1: wrought gate by the garage, d2: green one left of the house.
    doors={531693168:(-1.,3.2,2.1,"b08a2a","a5533a","wrought"),314570366:(-7.4,3.4,2.,"4a3a30","4a3a30","wrought"),314570368:(-8.4,3.8,1.7,"1f7a4a","b59a7c","wrought")},
    wires=("D","DA",("N",-1),"U","A","SU","B","R","NE"),
    # Gardens lie open before the houses of Khmelnitskogo, the fences stand 20 m back.
    face={531683818:("R",),531683881:("R",),531693169:("BY",12.),531693170:("BY",16.),**{i:("BY",20.) for i in (531693171,531693172,531693173,531693174,531693175)},314570378:("DA",5.),531683799:("DA",12.),531683882:("R",5.),531683817:("R",5.),531683965:("R",),531683963:("R",),531683914:("R",)},bald=[[(832,1996),(880,2000),(886,2018),(862,2017),(858,2030),(844,2016),(832,2014)],[(618.9,2795.7),(636.6,2799.3),(634.6,2808.6),(617.,2805.)],[(886,2130),(881,2155),(874,2196),(868,2224),(884,2238),(908,2130)],[(798,2229),(822,2226),(826,2236),(800,2244)],[(866,2250),(868,2270),(858,2262),(846,2256),(846,2250)]],
    clear=[[(684,2715),(702,2718),(700,2727),(682,2723)],
        # Lawns before the teal and the blue house at the mouth of Aivazovskogo (pan:atmos_s1123_1, ks_s1165h531683812).
        [(614,2358),(626,2359.5),(622.5,2382.5),(609.5,2379)],[(611,2390),(621.6,2393.5),(620.6,2398.6),(617.6,2408.5),(608,2409)]],
    plants=[(888.9,2024.3,MAPLE,.6),(724.4,2214.6,LILAC,1.5),(603.4,2297.,LINDEN,.86),(852.4,2239.6,MAPLE,.95),(872.6,2236.,LINDEN,1.),(636.4,2693.6,MAPLE,.72),(623.6,2402.,LILAC,1.5),(624.4,2407.,HAZEL,1.1),(623.4,2399.2,LILAC,1.3),(631.5,2378.5,HAZEL,1.5)],
    stand={(640.8,2696.8):(636.4,2698.4,0),(625.,2752.8):(627.,2742.5),(618.3,2787.1):(617.2,2792.7)},
    # Yellow gas pipe across Sufiyanova and along Neftyanikov.
    pipes=[[(866.6,2752.4,1.),(866.6,2752.4,4.9),(872.,2753.4,5.5),(880.4,2755.2,5.3),(885.4,2756.4,4.7),(885.4,2756.4,1.)],
           [(712.4,2720.9,0.),(712.4,2720.9,4.5),(698.2,2718.2,4.4),(698.2,2718.2,1.3),(690.,2716.6,1.3),(676.,2713.9,1.3),(660.,2710.8,1.3),(648.,2708.4,1.3),(648.,2708.4,0.)],
           [(712.4,2720.9,1.3),(720.,2722.6,1.3),(731.,2724.8,1.3),(742.,2727.,1.3),(742.,2727.,0.)],
           # Grey pipes on posts: behind the fence at Dzhalilya and over the gate on the shore corner.
           [(*MAIN[0][:2],0.),*MAIN,(*MAIN[-1][:2],0.)],
           ["8a9296",[(590.9,2434.,0.),(590.9,2434.,1.9),(593.6,2421.6,1.9),(595.8,2411.,1.9),(595.8,2411.,0.)]]])
QUARTER.leaves += [(627.4,2363.9,1.79,3.,1.8,"1f7f80","7a4a38","wrought"),(613.,2432.1,1.79,3.8,1.9,"2a2624","2a2624","wrought")]
QUARTER.sweep = QUARTER.clear[1:3]
SITES = QUARTER.sites
