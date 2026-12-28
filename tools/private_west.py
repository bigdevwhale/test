"""Private houses between Vishkina and Farrakhova with Khaliullina.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture. SEEN lists what the
street panoramas show: Khaliullina 5 to 18 and Vishkina 1 to 7 on a winter
drive (pan:ks_s1131h*, atmos_s1196_*, ks_s1192h529500411), the north end of
Vishkina and Farrakhova in late summer (pan:ks_s1131d, ks_s1067h*, ks_s1192f).
Every other wall, window and fence is an estimate.
"""
from private_homes import Quarter,YARDS,MAPLE,LILAC,HAZEL
from private_street import Street

SPRUCE = 2
LINES = dict(
    HS=Street([(450,2168),(343,2630)],2196),
    HM=Street([(500,1936),(450,2168)],2196),
    HN=Street([(513,1520),(541,1540),(547,1570),(537,1694)],2196),
    H=Street([(537,1694),(500,1936)],2196),
    F=Street([(541,1397),(565,1441),(625,1476),(641,1487),(645,1498),(625,1711),(585,1954),(540,2186)],2192),
    VS=Street([(360,2153),(305,2387),(290,2448)],2131),
    V=Street([(534,1410),(530,1418),(519,1471),(513,1506),(501,1581),(484,1683),(453,1848),(443,1892),(443,1909),(427,1926),(397,1993),(358,2126),(360,2153)],2131),
    K=Street([(484,1683),(537,1694),(625,1711)],2101),
    KZ=Street([(443,1909),(451,1919),(500,1936),(585,1954)],2041),
    R=Street([(360,2153),(450,2168),(540,2186)],2176),
    NE=Street([(205,2593),(343,2630),(461,2659)],2167))


def _h(wall, fabric, roof, top, eaves=2.95, rise=None, **more):
    out = dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,**more)
    if rise:out["rise"] = rise
    return out


SEEN = {
    528117249: _h("b0563c","brickw","gableend","a69791",4.4,4.6),
    528117250: _h("c4b49a","brickw","gableend","bc3037",5.4,4.2,verge="6a3a30"),
    528117253: _h("d2cdbf","brickw","gable","a9b5b1",5.2,2.8),
    # Khaliullina, west side
    528748168: _h("d5c4a4","plaster","gable","a02c32",3.1,3.6),
    528748171: _h("c9b48f","brickw","gable","aeb7b2",5.5,1.5,inset=8.5,trim="a5583c",wing=["right",.45,3.2,"c9b48f","brickw","gable"],n=3),
    528748174: _h("c2a27c","brickw","gableend","92a6a3",3.3,3.9),
    528748177: _h("b05a36","brickw","gableend","3c2b2f",5.6,2.6,wing=["right",.44,5.,"cdbb9c","brickw","lean"],n=2,porch=0,flues=[[-1.,-1.5,1.1,1.8,"5a3a34"]]),
    528748179: _h("c9ae86","brickw","gableend","d2d6d3",3.3,3.8),
    528748181: _h("e3e6ea","siding_wall","gambrel","d9a99c",5.8,2.3,verge="2d3fa0",quoin="2d3fa0",trim="e6e9ec",wing=["right",.42,3.3,"e3e6ea","siding_wall","lean"],inset=1.6,win=[[-7.6,3.7,2.1,1.6],[-3.,3.7,2.5,1.6],[1.2,3.7,1.8,1.6],[-7.,1.,1.6,1.5],[-3.,1.,1.6,1.5],[-3.4,6.35,1.,.9]],flues=[],porch=0),
    528748184: _h("cdbd96","brickw","gable","a8b0ac",5.6,1.8),
    528748186: _h("cdbd96","brickw","gable","cfd4d2",5.6,1.8),
    # and the east side
    528117346: _h("d6c8a4","plaster","gableend","a5b8b5",3.2,4.2),
    528117347: _h("cdbfa3","plaster","gable","dcdad5",3.2,2.8),
    528117348: _h("905e47","planks","gable","3c3236",3.1,3.,verge="e3e0d5"),
    528117349: _h("dfe2e6","plaster","gableend","6489a3",4.9,2.6),
    528117350: _h("cfc3a8","brickw","gable","6b6362",3.2,3.),
    528117355: _h("b8a58d","brickw","gableend","dedbd6",3.6,4.2,verge="59483e"),
}
BLUE,BROWN = ("2d4aa6","2f3f78"),("5a3b30","45302a")
FENCE = {
    528117249:(*BROWN,"sheet",2.1),528117250:("d6d6d2","3a3634","sheet",1.6),
    528748168:("6a2a2c","4a2224","sheet",1.7),528748171:("6a3a30","b0664a","bars",1.5),528748174:("33292a","2b2425","picket",1.3),
    528748177:("6b2c28","4a2224","picket",1.4),528748181:("2a7a62","2a5a4c","picket",1.5),528748184:("a9adad","7d8184","rail",1.3),
    528748186:("a9adad","7d8184","rail",1.3),528117349:("2f5fa8","2f4f80","sheet",1.6),528117355:("8a3f2e","5e2c24","sheet",1.9),
    528117347:("53688a","3d4d68","sheet",1.7),528117348:("65534d","4a3d38","sheet",1.7),
}
GARAGES = {
    528748171:(-11.2,8.,8.,2.9,"c4b498","brickw","4a4644","e6e8e8","port",1,dict(off=5.2)),
    528748174:(-15.6,10.4,6.2,3.1,"e4e8ea","plaster","2f86c4","9aa4a8","flat",2),
    528748177:(7.8,5.4,6.2,2.7,"3a2428","steel_wall","3a2428","dfe3e6","pediment",1,dict(gable="e8ebee")),
    528748179:(-14.4,5.4,5.6,2.6,"a5694e","brickw","2fb07a","c9cdca","flat",2),
    528748181:(6.9,5.6,4.4,3.3,"e8ebee","siding_wall","e3e6ea","2d3fa0","flat",1,dict(trim="2d3fa0",off=5.2)),
    528748184:(-12.6,5.4,6.2,2.8,"c9a878","brickw","2446b0","e6e8e8","flat",1,dict(trim="2446b0",off=5.2)),
    528117349:(14.4,5.6,6.2,2.9,"e2e4e6","plaster","2446b0","c3cacc","pediment",1),
    528117355:(-14.8,9.6,6.2,2.9,"c2ab88","brickw","dcdfdf","b0b4b2","flat",2),
}
# Brown fence along the open side of the brick house, spruces stand before it.
LINES["V"].lines = [([(500.6,1434.9),(499.5,1438.7),(494.3,1457.),(492.6,1462.8)],"sheet",1.9,*BROWN,2.5)]
QUARTER = Quarter("west",3301,LINES,[tuple(r) for r in YARDS["west"]["homes"]],SEEN,FENCE,asphalt=("V","HS","R","NE"),bounds=(200,1410,652,2650),
    bald=[[(356,2466),(372,2464),(372,2488),(356,2490)]],doors={528748171:None},wires=("HS","HM","HN","H","VS","V","K"),pipes=[["b08a3a",[(355.6,2551.4,0.),(355.6,2551.4,3.4),(351.,2550.4,3.4),(351.,2550.4,0.)]]],
    fade=(204,1414,648,2646),garages=GARAGES,short={("HS",-1):57.,("V",1):lambda s:46. if s<360 else 30.},
    plants=[(497.6,1440.0,SPRUCE,.34),(495.8,1446.2,SPRUCE,.42),(398.6,2471.6,SPRUCE,1.35),(351.6,2531.8,SPRUCE,1.05),
            (577.,1456.2,MAPLE,.95),(584.6,1459.8,MAPLE,1.05),(592.4,1463.6,MAPLE,.95),(580.6,1455.,HAZEL,1.1),(588.8,1459.6,LILAC,1.2),(597.4,1464.6,LILAC,1.1)])
SITES = QUARTER.sites
