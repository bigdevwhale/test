"""Private houses of Gazovikov between Dostoevskogo and the lane to the north.

Panoramas of the street (pan:av_s1134n0, n1, n4, n6, n8, n9, n10, n12, r106 to
r109) show the fronts of twelve houses. Backs, yards and the house behind
no. 18 are estimates, footprints and roofs come from the overhead picture.
Brick piers, the wrought fence and the raised gas pipe are drawn by
game/streets/gazovikov.gd.
"""
import numpy as np
from private_homes import _inside,Quarter,YARDS,LILAC,HAZEL,MAPLE,APPLE
from private_street import Street

AXIS = [(-272.,2313.),(-215.,2272.),(-175.,2242.5),(-148.,2221.),(-112.,2196.),(-99.,2186.)]
_ROOFS = [
    (531628213,-241.2,2311.4,13.6,11.8,-.6,1,"6e4038","x"),(531628215,-224.3,2296.9,11.6,9.6,-.6,1,"7a3a36","z"),
    (531628216,-247.1,2272.3,18.2,12.5,-.6,2,"67666a","z"),(531628217,-225.9,2256.3,17.8,12.7,-.6,2,"8f3442",None),
    (531628230,-202.8,2282.8,11.6,15.4,-.63,1,"3f444d","x"),(531628219,-180.3,2228.8,13.3,9.,-.6,1,"a83a48","x"),
    (531628220,-156.,2203.7,10.2,13.3,-.71,2,"6a4034","z"),(531628222,-129.3,2186.8,11.4,11.9,-.67,2,"4a3a36","z"),
    (531628223,-102.7,2207.,11.7,8.5,-.6,1,"b63531","x"),(531628225,-128.2,2225.9,11.,12.1,-.57,2,"6a4632","z"),
    (531628226,-145.9,2237.4,16.,13.5,-.6,1,"5f3c33","z"),(531628227,-166.,2252.4,12.2,8.8,-.64,1,"1fa3a6","x"),
    (531628229,-159.,2268.7,13.1,9.5,-.6,1,"508db6","x"),(531628232,-183.,2258.4,11.3,7.4,-.64,1,"8d8a80","x"),
]
_SHEDS = [(-218.2,2285.4,4.,9.5,"5a332e"),(-168.4,2221.,5.,8.,"c9cdca"),(-184.,2213.,6.,4.5,"8d9690"),(-173.,2262.,4.5,4.,"c2b9ae"),(-146.,2262.,4.,11.,"9aa7ae")]
YARDS["gaz"] = dict(homes=[],sheds=[[x,z,w,d,-.62,c,"shed"] for x,z,w,d,c in _SHEDS],crowns=[[-262.,2297.,2.2],[-196.,2252.,1.8],[-120.,2207.,1.6]],
    soil=None)


def _soil():
    import base64,zlib
    bits = np.zeros((90,110),np.uint8)
    for x,z,w,d in ((-203.,2246.,16.,14.),(-262.,2289.,8.,8.),(-196.,2222.,14.,12.),(-186.,2275.,18.,12.)):
        i,j = int((x+300)/2),int((z-2160)/2)
        bits[int(j-d/4):int(j+d/4),int(i-w/4):int(i+w/4)] = 1
    return dict(x0=-300,z0=2160,nx=110,nz=90,bits=base64.b85encode(zlib.compress(np.packbits(bits).tobytes())).decode())


YARDS["gaz"]["soil"] = _soil()
LINES = dict(GZ=Street(AXIS,1134))


def _h(wall, fabric, roof, top, eaves, rise, **more):
    return dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,rise=rise,**more)


SEEN = {
    # n0: log house under a steep brown roof, windows low behind the fence.
    531628213: _h("b9793f","planks","gable","6e4038",2.9,4.,trim="6a4a36",verge="d9d2c2",flues=[],win=[[-3.6,1.,2.2,1.4],[1.4,1.,2.2,1.4]]),
    # n1: cream house, broad gable, lower wing on the right.
    531628216: _h("f2c88c","plaster","gableend","67666a",5.8,2.7,verge="efe6d2",wing=["right",.36,3.7,"f2c88c","plaster","gable"],flues=[[1.6,-1.4,.9,1.,"3a3436"]],
        win=[[-7.4,3.7,1.,1.4],[-2.6,4.,1.3,1.8],[-5.,1.,1.2,1.4]]),
    # r108: white walls, red hipped roof, tall maroon flue.
    531628217: _h("efeee9","plaster","hip","8f3442",5.6,1.8,verge="4a3a38",flues=[[-5.6,1.6,1.3,1.7,"6e2a36"]],win=[[-2.2,3.7,1.3,1.5],[5.2,3.7,.9,1.4],[-2.2,1.,1.3,1.4]]),
    # r109: orange cladding, gable to the street, lower wing with a porch.
    531628215: _h("b9613c","siding_wall","gableend","7a3a36",3.,3.7,verge="d9cfc4",wing=["right",.34,2.7,"b9613c","siding_wall","lean"],flues=[],
        win=[[-2.9,1.,1.4,1.6],[-1.4,4.,1.5,1.5],[1.2,1.,.5,1.1],[3.,.95,.7,1.5],[4.8,.95,.8,1.5]]),
    # n4: red brick, slate-blue roof along the street, three steel flues.
    531628230: _h("b2523a","brickw","gableend","3f444d",2.9,4.6,verge="d9d4cc",flues=[[-1.6,-1.2,.34,1.5,"b9bcbd"],[-1.,-1.2,.34,1.5,"b9bcbd"],[-.4,-1.2,.34,1.5,"b9bcbd"]]),
    # n6, r107: sand siding, turquoise roof and flue.
    531628227: _h("d5bd8c","siding_wall","gable","1fa3a6",2.8,2.3,trim="f0f0ec",verge="e9ece8",flues=[[1.2,-.6,.9,1.1,"1f9c9f"]],win=[[-4.,.95,1.2,1.4],[-2.,.95,1.2,1.4],[1.6,.95,1.2,1.4],[4.2,.95,1.4,1.4]]),
    # n6: grey block shed with a white door beside no. 18.
    531628232: _h("97928a","brickw","gable","8d8a80",2.7,1.,blank=True,flues=[],bays=[[-3.4,2.8,2.2,"e2e4e2"]]),
    # n8: cream siding under red sheets.
    531628219: _h("ece2c0","siding_wall","gable","a83a48",3.,2.2,trim="f0f0ec",verge="e9e6dc",flues=[[2.4,-.6,.3,.7,"6e2a36"]],win=[[-1.8,1.,1.2,1.5],[1.4,1.,1.2,1.5],[4.4,1.,1.2,1.5]]),
    # n10: peach brick, two storeys.
    531628220: _h("d8b190","brickw","gableend","6a4034",5.4,2.4,trim="5a3a30",verge="5a3a30",flues=[],win=[[-1.7,3.8,1.4,1.5],[1.8,3.8,1.1,1.5],[-1.9,1.,1.5,1.6],[2.4,1.,1.,1.5]]),
    # n9: yellow brick, brown casings, low garage on the left.
    531628226: _h("dcc78e","brickw","gambrel","5f3c33",3.,4.2,trim="5a3a30",verge="5a3a30",flues=[],rect=[-147.8,2238.8,11.2,13.5,2.515],
        bays=[[-.4,1.15,2.15,"4a3530"]],win=[[-3.7,1.,1.2,1.6],[3.3,1.,2.1,1.6],[.2,4.,1.7,1.6]]),
    # n12: two storeys, orange above, cream below, two steel flues.
    531628222: _h("b5583a","brickw","gableend","4a3a36",5.3,2.8,trim="e6d9a8",verge="5a3a30",flues=[[-2.4,1.,.3,1.8,"3a3634"],[-1.8,1.,.3,1.8,"3a3634"],[-4.,-1.,.8,.9,"3a3634"]],
        win=[[-1.6,3.8,1.3,1.5],[2.6,3.8,1.3,1.5],[-1.6,1.,1.3,1.5],[2.6,1.,1.3,1.5]]),
    # r106: orange-yellow brick, two windows under the gable.
    531628225: _h("d6a066","brickw","gableend","6a4632",4.9,3.2,trim="5a3a2c",verge="4f352c",flues=[],win=[[.2,3.9,1.4,1.5],[3.2,3.9,1.2,1.5],[1.,.9,1.2,1.8],[3.4,1.,1.4,1.5]]),
}
BROWN,MAROON = ("5a322c","33302e"),("6e2a30","4a2428")
FENCE = {
    531628213:("5a4334","4a382c","picket",1.75),531628216:(*BROWN,"sheet",1.9),531628217:(*MAROON,"sheet",1.9),531628215:None,
    531628230:None,531628227:None,531628219:None,
    531628220:None,531628226:None,531628222:None,531628225:None,531628223:(*BROWN,"sheet",1.7),531628229:None,531628232:None,
}


def _at(s, n):
    return round(-272.+.8066*s+.5911*n,2),round(2313.-.5911*s+.8066*n,2)


# Turquoise sheets before no. 18, maroon ones round the corner of no. 16.
LINES["GZ"].lines = [([_at(111.,6.),_at(131.,6.),_at(131.,12.)],"sheet",1.8,"16909c","2a2c2e",2.6),
    ([_at(65.,6.2),_at(89.,6.2),_at(89.,26.)],"sheet",1.9,"70352c","77756f",2.6),
    ([_at(102.,-6.2),_at(136.,-6.2),_at(136.,-26.)],"sheet",1.7,*MAROON,2.6)]


def _wood():
    """Young wood south-east of the last houses, on n12, r106 and from above."""
    rng = np.random.default_rng(1134)
    area = ([(-166,2286),(-141,2264),(-118,2246),(-92,2232),(-92,2341),(-152,2341)])
    x,z = np.meshgrid(np.arange(-168,-90,5.6),np.arange(2230,2342,5.6))
    p = np.column_stack((x.ravel(),z.ravel()))+rng.uniform(-2.2,2.2,(x.size,2))
    p = p[_inside(p,area)]
    kinds = rng.choice([MAPLE,HAZEL,0],len(p),p=[.45,.4,.15])
    return [(round(float(a),1),round(float(b),1),int(k),round(float(rng.uniform(.45,.8)),2)) for (a,b),k in zip(p,kinds)]


GARAGES = {531628225:(-6.4,6.4,6.2,3.,"d6a066","brickw","3a2a26","6a4632","flat",1,dict(off=7.4)),531628226:(-8.2,4.9,8.,2.9,"dcc78e","brickw","3f302b","5f3c33","flat",1,dict(off=8.2))}
QUARTER = Quarter("gaz",1134,LINES,[[r[0],"GZ",*r[1:]] for r in _ROOFS],SEEN,FENCE,bounds=(-272,2168,-92,2342),fade=(-280,2160,-86,2348),
    garages=GARAGES,doors={531628216:(4.9,4.,2.,"3f2c28","26201e","sheet")},short={("GZ",-1):30.,("GZ",1):30.},verges="grass",
    # Open lawns of n8, n10, n12 and r108.
    stand={(-210.5, 2263.3):(-211.7, 2262.6),(-182.3, 2242.6):(-183.3, 2241.6),(-126.2, 2200.6):(-126.9, 2199.9),(-238.8,2283.8):(-227.4,2274.3)},bald=[[_at(100,-31),_at(205,-31),_at(205,-3),_at(100,-3)],[_at(82,-13),_at(96,-13),_at(96,-3),_at(82,-3)],[_at(180,14),_at(205,14),_at(205,3),_at(180,3)]],
    plants=[(-245.7,2304.9,LILAC,1.),(-218.,2281.6,HAZEL,.5),(-207.6,2271.4,HAZEL,.55),(-204.4,2269.2,HAZEL,.5),(-201.8,2267.6,HAZEL,.45),(-136.6,2226.4,MAPLE,.62),*_wood()])
SITES = QUARTER.sites
