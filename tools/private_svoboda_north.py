"""Private houses of Svobody and Devonskaya with the upper end of Budyonnogo,
north of Chaikovskogo. Rabochaya next to them belongs to tools/upper_lanes.py:
the border runs half way between the two lanes.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture. Panoramas of May
2025 look from Vysokovoltnaya (pan:ks_s1179h*, atmos_s1029_1, _b12) and from
Chaikovskogo (pan:atmos_s1029_4); every house not in SEEN is an estimate.
"""
import numpy as np
from private_homes import _inside,Quarter,YARDS,LINDEN,HAZEL,LILAC
from private_street import Street

LINES = dict(
    SN=Street([(2404,568),(2238,809),(2121,1004),(2034,1129),(2002,1183),(1973,1227),(1958,1242),(1948,1245)],2180),
    DN=Street([(2297,842),(2179,1043),(2065,1225),(2037,1275)],2030),
    BN=Street([(2215,1086),(2195,1147),(2122,1263)],2129),
    VV=Street([(2219,797.6),(2238,809),(2297,842),(2372,886)],3011),
    AG=Street([(2215,1086),(2179,1043),(2121,1004),(2097,988.7)],3012),
    PN=Street([(1980,1170.3),(2002,1183),(2065,1225),(2122,1263)],3013))


def _h(wall, fabric, roof, top, eaves=2.95, rise=None, **more):
    out = dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,**more)
    if rise:out["rise"] = rise
    return out


SEEN = {
    31476458:_h("d5dadb","plaster","gableend","6d7f8a",2.7,2.4,rect=[2206.,823.5,8.5,10.5,-.988]),
    31502142:_h("e2ddd4","brickw","gableend","3f8fd0",2.9,3.,courses=["7c3226",.07,[.75,1.15,1.55,1.95,2.35,2.7]],gable="4a9ad8",verge="3a7fc0",trim="e8ecee",rect=[2232.4,779.4,11.5,12.5,.506]),
    31476428:_h("ffe3a4","siding_wall","gableend","8a917a",3.3,3.8,trim="efece0",n=2,porch=0,socle="8d877c",rect=[2244.,841.5,11.5,13.5,3.648]),
    31477929:_h("d9c7a0","brickw","gableend","b5524c",2.8,2.8,verge="a5443e"),
    31477928:_h("cdb68a","brickw","gable","3a5fc8",2.8,2.6,verge="3a5fc8"),
}
FENCE = {
    31502142:("4a9a5a","e4e4df","picket",1.2),31476428:("2f6a50","24463a","picket",1.4),
    # Open slope before the yard (pan:atmos_s1029_4).
    -300715:None,
}
# Metres across the lanes in the frame of tools/upper_lanes.py, its yards end at 101.
def _across(x, z):
    return (x-2294.24)*.8352+(z-500.92)*.5499


# Corner plots of Vysokovoltnaya that tools/lower_lanes.py builds.
TAKEN = (31502197,31476410,31476411,31476412)
HOLES = [[(2249.7,804.1),(2275.6,818.8),(2293.6,787.1),(2267.7,772.4)],[(2275.6,819.),(2295.2,829.9),(2317.,792.),(2293.6,780.)],
    [(2309.2,838.),(2332.5,851.7),(2352.7,817.5),(2329.3,803.7)],[(2251.8,869.8),(2267.3,878.6),(2284.5,848.7),(2268.8,839.8)],
    [(2283.1,882.8),(2293.7,889.),(2285.3,903.4),(2300.5,912.4),(2323.3,873.7),(2298.,857.3)],[(2303.3,908.5),(2327.3,922.6),(2347.,889.1),(2323.7,874.)]]
HOMES = [tuple(r) for r in YARDS["svobodan"]["homes"] if r[1]!="R" and r[0] not in TAKEN and (r[0] in SEEN or _across(*r[2:4])>103.)]
YARDS["svobodan"]["sheds"] = [q for q in YARDS["svobodan"]["sheds"] if _across(*q[:2])>104. and not any(_inside(np.array([q[:2]]),h)[0] for h in HOLES)]
_side = 1 if _across(*LINES["SN"].at(100.,10.))<_across(*LINES["SN"].at(100.,0.)) else -1
AREA = [(2384.,560.),(1906.,1274.),(1930.,1310.),(2150.,1310.),(2450.,900.),(2450.,596.)]
QUARTER = Quarter("svobodan",5181,LINES,HOMES,SEEN,FENCE,asphalt=("VV",),
    low=True,
    bounds=(1884,520,2446,1300),fade=(1888,548,2442,1264),sheds=[(2259.3,844.2,6.2,4.,.559,"b9b8ae","box")],wires=("SN","DN","BN"),area=AREA,holes=HOLES,short={("SN",_side):lambda s:max(_across(*LINES["SN"].at(float(s),0.))-101.5,12.)},verges=True,
    # Tall trees and the thicket of the corner plots (pan:atmos_s1029_1, ks_s1179h31476452).
    plants=[(2210.2,814.9,LINDEN,1.05),(2222.1,814.7,HAZEL,1.4),(2219.6,813.4,HAZEL,1.3),(2224.4,816.6,LILAC,1.4)],
    # Open verges of Vysokovoltnaya on every panorama, trees of the photographs stay.
    clear=[[(2058.,1277.),(2100.,1277.),(2106.,1296.),(2062.,1296.)],[(2268.3,770.),(2272.5,770.),(2272.5,774.5),(2268.3,775.)],[(2234,797.2),(2240.5,797.6),(2240,803),(2234,803)],[(2238.,811.),(2258.,824.),(2253.5,834.6),(2240.6,827.2),(2235.4,817.)],
        # Open slope over the kitchen gardens (pan:atmos_s1029_4).
        [(2064.,1284.),(2066.,1262.),(2084.,1262.),(2095.,1296.),(2094.,1305.)]],
    bald=[[(2046,1286),(2050,1262),(2100,1255),(2112,1268),(2100,1312)],[(2236,816),(2256,825),(2270,834),(2262,842),(2250,834),(2238,830)],[(2208,783),(2225,789),(2246,801),(2232,801),(2205,789)]])
# The lawn of pan:atmos_s1029_4 from which the houses below are seen.
QUARTER.sweep = [QUARTER.clear[0]]
SITES = QUARTER.sites
# Pickets between white posts on Vysokovoltnaya.
QUARTER.extra = [([(2213.,781.),(2221.,785.6),(2229.4,790.4),(2240.6,796.8)],"picket",1.3,"4a9a5a","eceae4",1),
    # Before the cream house of the next corner (pan:ks_s1179h31476428).
    ([(2240.9,828.1),(2252.4,835.3)],"picket",1.35,"2f7a5a","24463a",1),([(2257.7,838.6),(2264.5,842.9)],"sheet",1.9,"6e4c3c","4a3a32",1)]
QUARTER.leaves = [(2255.05,836.95,.559,5.4,1.9,"2fa294","24756c","sheet")]
# Trodden way before the white posts.
QUARTER.trails = [([(2214.8,780.2),(2222.,784.2),(2230.4,789.),(2239.6,794.6)],2.6,0.)]
QUARTER.tracks(dict(SN=.35,DN=.7,BN=.5))
# Bazarny pereulok crosses the upper end of Svobody.
QUARTER.guard = [np.column_stack((np.linspace(a,c,60),np.linspace(b,d,60))) for a,b,c,d in ((2357.2,536.6,2404.1,567.7),(2404.1,567.7,2450.,586.6))]
