"""Private corner of Dostoevskogo and Sadrieva and the bend of Kazanskaya.

Dostoevskogo 22 and 26 on pan:av_s1144n2 and n4: yellow brick house with a
three-sided bay under a brown hipped roof, orange brick house of two storeys
next to it. Kazanskaya, the white house under turquoise sheets on the north
side of the bend: pan:ks_s1041a, h531683923, h531683973. Backs of the houses
are estimates. The fences are drawn by game/streets/dostoevskogo_corner.gd.
"""
from math import cos,sin

FRONT = -2.1962  # local z looks north-east, at Sadrieva
SITES = {
    531628187: dict(rect=[-388.4623,2195.6994,8.5072,13.4534,FRONT],eaves=3.4,wall="d6b47c",fabric="brickw",roof="gableend",rise=3.7,top="54403c",verge="4a3632",
        socle=[.45,"8a7a68"],open=[],trim="6a4a3c",plots=1,flues=[[-2.2,-1.4,.9,.5,"3a302e"]],stairs=0,door=[1,2.6,"5b3b2e"],
        win=[[0,0.,4.35,.95,1.25],[1,-3.6,.95,1.3,1.5],[1,3.9,.95,1.3,1.5],[3,-3.8,.95,1.4,1.5],[3,0.,.95,1.4,1.5],[3,3.8,.95,1.4,1.5],[2,-2.,.95,1.3,1.5],[2,2.,.95,1.3,1.5]]),
    531628186: dict(rect=[-405.1362,2170.7014,9.8622,10.8054,-2.2039],eaves=5.7,wall="cb6c3c",fabric="brickw",roof="gableend",rise=1.9,top="8a5648",verge="d8cfc4",
        socle=[.5,"6b554c"],open=[],trim="e6e4de",plots=1,flues=[[1.6,-2.,.6,.8,"9c4f36"]],stairs=0,door=[1,2.6,"5a3028"],bays=[[-1.5,2.2,2.5,"5a3028"]],
        win=[[0,-3.8,3.75,.7,1.3],[0,3.8,3.75,.7,1.3],[0,3.5,1.1,1.,1.5],[1,-3.4,3.75,.6,1.2],[1,-3.4,1.1,1.2,1.4],[3,-2.6,1.1,1.3,1.4],[3,2.6,1.1,1.3,1.4],[3,-2.6,3.75,1.3,1.4],[3,2.6,3.75,1.3,1.4],[2,-2.4,1.1,1.3,1.4],[2,2.4,1.1,1.3,1.4],[2,-2.4,3.75,1.3,1.4],[2,2.4,3.75,1.3,1.4]]),
    531693166: dict(rect=[849.7073,1971.1516,11.0847,13.7658,.1843],eaves=2.8,wall="e6e7e2",fabric="plaster",roof="gableend",rise=4.,top="25a98c",verge="e4e8e4",
        socle=[.4,"8d9490"],open=[],trim="e9ebe8",plots=1,flues=[],stairs=1,door=[3,1.5,"6b5a4b"],
        win=[[0,-3.3,.85,1.1,1.35],[0,-1.1,.85,.8,1.35],[0,.3,.85,.8,1.35],[0,2.6,.85,1.1,1.35],[0,0.,3.9,.8,1.1],[1,-4.6,.85,1.1,1.3],[1,-1.6,.85,1.1,1.3],[1,1.6,.85,1.1,1.3],[1,4.6,.85,1.1,1.3],[2,-2.5,.85,1.1,1.3],[2,2.5,.85,1.1,1.3]]),
}
# Open lawn between the kerb and the fence, both lanes.
_LAWN = [(-364.5,2199.),(-370.,2183.),(-392.,2153.),(-409.,2163.),(-392.4,2175.),(-377.,2197.),(-404.,2216.),(-407.,2220.),(-401.,2222.)]
# Open grass across Dostoevskogo, only poles on it.
_SOUTH = [(-352.,2196.),(-364.,2199.),(-426.,2242.),(-436.,2256.),(-428.,2262.),(-352.,2208.)]
# Grass on the north side of the bend, one birch at the kerb.
_BEND = [(841.,1983.),(864.,1987.),(879.,1994.),(876.,1999.),(842.,1994.)]
TREES = [(871.8,1988.4,0,.62),(-386.6,2176.6,7,.5),(-385.,2182.9,7,.42)]


# Dostoevskogo from the corner to the west: the carriageway ends in grass, no
# kerb and no pavement on either side (av_s1144n2).
def _strip(p,u,s0,s1,o0,o1):
    """Band beside a road through p along u, offsets to the right of u."""
    n = (-u[1],u[0])
    return [(round(p[0]+u[0]*s+n[0]*o,2),round(p[1]+u[1]*s+n[1]*o,2)) for s,o in ((s0,o0),(s1,o0),(s1,o1),(s0,o1))]


_VERGES = [
    _strip((-363.07,2194.94),(-.819,.574),4.,74.,-9.,-2.),_strip((-363.07,2194.94),(-.819,.574),13.,74.,.6,7.5),
    # House side of the street at no. 11; its kerb is one line in dostoevskogo_corner.gd.
    _strip((-17.,1934.06),(-.718,.697),1.5,27.,2.,8.),
    # Bend of Kazanskaya, ks_s1041a.
    [(873.,1978.),(879.5,1978.),(879.5,1999.),(866.,2000.)]]
# Lawn up to the kerb of Sadrieva before no. 22 and its neighbour, av_s1144n4.
_SLABS = _strip((-363.07,2194.94),(-.59,-.807),7.,46.,-9.,-3.2)


def corners(rect):
    x,z,w,d,a = rect
    c,s = cos(a),sin(a)
    return [(x+u*c-v*s,z+u*s+v*c) for u,v in ((-w*.5,-d*.5),(w*.5,-d*.5),(w*.5,d*.5),(-w*.5,d*.5))]


def settle(bl):
    """The houses keep their level, the frame is turned to the street."""
    for b in bl:
        if b["id"] not in SITES:continue
        v = SITES[b["id"]]
        b["agd"] = [dict(v,y=b["y"])]
        b["roof"] = v["top"]
        b["rect"] = list(v["rect"])
        b["poly"] = [[round(q,2) for q in p] for p in corners(v["rect"])]
