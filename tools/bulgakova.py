"""Bulgakova street between the first pond and Gagarina.

Street panoramas of May 2025 (data/src/street_sources.json, keys pan:ks_s1129b,
ks_s1129h28944255, ks_s1129h28944256, ks_s1129h28944260): olive and red fronts
of number 3, the fence and dark spruces of number 1, the crowns in front of
number 18. Red walls and the green roof of number 1 are seen from the pond.
Number 5 is known from above only. Rear walls are estimates.
Drawn by volume() in game/streets/agadullina.gd, local z faces the carriageway.
"""
import math
import numpy as np

A = -2.381
OLIVE,ORANGE,RED,PINK = "bfa964","cf6e45","b04a44","c98f7e"


def _row(side, n, a, b, y, w, h):
    return [[side,round(a+(b-a)*(i+.5)/n,2),y,w,h,"window"] for i in range(n)]


def _number_3():
    """Openings from the bearings of the panorama, x to the right from the middle."""
    front,panels = [],[]
    for x in (-15.8,-11.5,-4.,5.6,11.8,16.2):
        front += [[0,x,y,2.05,1.5,"window"] for y in (1.45,4.75)]
    for x in (-13.7,-7.9,-6.3,-1.6,1.4,3.2,8.6,14.):
        front += [[0,x,y,.95,1.5,"window"] for y in (1.45,4.75)]
    # x, y, width, height, colour
    for x,y,w,h,c in [(-11.5,4.3,2.9,2.4,ORANGE),(-11.5,1.,2.9,2.4,ORANGE),(-6.3,4.3,1.9,2.75,PINK),(-6.3,1.,1.9,2.3,ORANGE),
                      (-4.,1.,2.7,5.85,RED),(1.4,1.,1.7,2.3,PINK),(5.6,3.9,3.2,3.2,ORANGE),(5.6,1.,3.2,2.3,PINK),
                      (11.8,1.,2.7,5.85,RED),(16.2,4.3,2.8,2.5,ORANGE)]:
        panels.append([0,x,y,w,h,.07,c,"plaster"])
    return dict(rect=[651.105,211.402,38.344,14.355,A],eaves=7.3,wall=OLIVE,fabric="plaster",roof="hip",rise=2.7,top="2f6296",verge="c3c9cf",
                socle=[.85,"34333b"],panels=panels,
                open=front+[q for y in (1.45,4.75) for q in _row(2,9,-18.2,18.2,y,1.7,1.5)+_row(1,2,-5.,5.,y,1.5,1.5)+_row(3,2,-5.,5.,y,1.5,1.5)]
                    +[[2,2.02,.3,1.7,2.4,"glassdoor","dfe2e1"]],
                lean=[[2,2.02,2.95,3.6,1.9,"2f6296"]],steps=[[2,2.02,2.8,1.5,.35]])


SITES = {
    28944255: [_number_3()],
    28944256: [
        dict(rect=[604.309,170.314,32.127,12.958,A],eaves=6.1,wall="984a38",fabric="brickw",roof="hip",rise=3.,top="4fb583",verge="dfe3da",
             socle=[.7,"6d5a52"],belt=[[3.15,.22,"d9d3c5"]],
             open=[q for y in (1.25,4.05) for q in _row(0,8,-15.4,15.4,y,1.4,1.5)+_row(2,8,-15.4,15.4,y,1.4,1.5)+_row(1,3,-6.,6.,y,1.3,1.5)+_row(3,3,-6.,6.,y,1.3,1.5)]),
        # Corner pavilion under a pointed roof, its depth is an estimate.
        dict(rect=[594.6,163.2,6.6,6.6,A],eaves=6.7,wall="984a38",fabric="brickw",roof="hip",rise=3.6,top="4fb583",verge="dfe3da",
             socle=[.7,"6d5a52"],open=[[s,0.,y,1.6,1.6,"window"] for s in (0,1) for y in (1.25,4.2)])],
    28944257: [dict(rect=[686.557,244.167,21.99,13.402,.709-math.pi],eaves=6.2,wall="d8d5ca",fabric="plaster",roof="hip",rise=2.9,top="b0302f",verge="dcd8cf",
        socle=[.7,"7d6a63"],aerial=1,
        open=[q for y in (1.35,4.15) for q in _row(0,6,-10.4,10.4,y,1.4,1.5)+_row(2,6,-10.4,10.4,y,1.4,1.5)+_row(1,3,-6.,6.,y,1.3,1.5)+_row(3,3,-6.,6.,y,1.3,1.5)]
            +[[2,-1.73,.3,1.5,2.3,"door","5b4038"],[0,-1.7,.3,1.5,2.3,"door","5b4038"]],steps=[[2,-1.73,2.4,1.4,.35]])],
}


def settle(bl):
    """The houses keep their level and outline."""
    for b in bl:
        if b["id"] in SITES:
            b["agd"] = [dict(v,y=b["y"]) for v in SITES[b["id"]]]
            b["roof"] = b["agd"][0]["top"]
        elif b["id"]==28944260:
            b["survey"]["socle"] = "7c4a44"


def _local(i, q):
    x,z,_,_,a = SITES[i][0]["rect"]
    c,s = math.cos(a),math.sin(a)
    dx,dz = q[0]-x,q[1]-z
    return dx*c+dz*s,dz*c-dx*s


def _at(i, u, v):
    x,z,_,_,a = SITES[i][0]["rect"]
    c,s = math.cos(a),math.sin(a)
    return round(x+u*c-v*s,2),round(z+u*s+v*c,2)


# Black railing on a brick footing, behind the spruces of number 1.
FENCES = [dict(p=[list(_at(28944256,u,10.2)) for u in np.linspace(-18.6,15.8,7)],kind="bars",h=1.75,c="24272a",post="9c5240",gap=3.)]
# Trees of the front lawn, x and z in the frame of the house: kind, size.
LAWN = {28944255:12.9,28944256:14.4}
NUMBER_1 = [(-17.6+4.4*i,12.9+.5*(i%2),.88+.07*((i*5)%4)) for i in range(9)]
ROWS = {28944255: [(-21.2,12.6,2,.5),(-17.2,11.8,2,.44),(-12.9,11.6,2,.44),(-9.,12.2,2,.52),(-2.4,11.7,2,.46),(1.2,11.9,2,.38),
                   (4.4,11.8,2,.42),(8.,12.,2,.45),(11.6,11.8,2,.42),(15.4,12.,2,.45)]}
# Limes and maples in front of number 18, beside the camera and further along.
CROWNS = [(6.2,(3,4,3)[i%3],.92+.09*((i*7)%3)) for i in range(11)]
BACK = [(9.4,(3,3,4)[i%3],.98+.08*((i*5)%3)) for i in range(10)]


def firs():
    """Blue-black spruces of number 1 with bare trunks, the railing shows below."""
    return [[*_at(28944256,u,v),round(size,3),"blue",int(i%4!=2)] for i,(u,v,size) in enumerate(NUMBER_1)]


def _lawn(x, z):
    for i,(lo,hi) in {28944256:(-20.,20.),28944255:(-23.,18.)}.items():
        u,v = _local(i,(x,z))
        if lo<u<hi and 7.4<v<19.4:
            return True
    return False


def infill(planted, height, taken, free):
    """Roadside rows after all seeded planting: spruces take the place of the
    regular trees at numbers 1 and 3, new crowns close the row at number 18."""
    out = [p for p in planted if not _lawn(p[0],p[2])]
    rng = np.random.default_rng(1129)
    fresh = []
    def add(x,z,kind,size):
        fresh.append((x,height(complex(x,z))-.122,z,kind,size,rng.uniform(0,2*math.pi)))
    for i,rows in ROWS.items():
        for u,v,kind,size in rows:
            add(*_at(i,u,v),kind,size)
    for n,(off,kind,size) in enumerate(CROWNS+BACK):
        t = (-33.+6.6*n if n<len(CROWNS) else -29.7+6.6*(n-len(CROWNS)))+rng.uniform(-.6,.6)
        x,z = 693.56+.72*t+.694*off,227.29+.694*t-.72*off
        while off<13. and not free(complex(x,z)):
            off += .4
            x,z = 693.56+.72*t+.694*off,227.29+.694*t-.72*off
        near = min((math.dist((x,z),(p[0],p[2])) for p in out+fresh if abs(p[0]-x)<9.),default=9.)
        if off>=13. or taken(x,z)<2.6 or near<3.2:
            continue
        add(x,z,kind,size)
    print("Bulgakova: roadside trees removed",len(planted)-len(out),"added",len(fresh))
    return out+fresh


def surfaces(stone, dirt, x0, z0):
    """No paths cross the front lawns of 1 and 3, the doors are in the yard."""
    zz,xx = np.mgrid[int(125-z0):int(235-z0),int(575-x0):int(695-x0)]
    cut = np.s_[int(125-z0):int(235-z0),int(575-x0):int(695-x0)]
    for i,half in {28944256:17.4,28944255:20.4}.items():
        u,v = _local(i,(xx+x0+.5,zz+z0+.5))
        stone[cut][(abs(u)<half)&(v>5.)&(v<LAWN[i])] = 0
        if i==28944256:
            # Bare earth in the shade of the spruces.
            rag = .5*np.sin(xx*1.3+zz*.5)+.4*np.sin(zz*1.7-xx*.6)
            dirt[cut] = np.maximum(dirt[cut],np.clip(20.-abs(u)+rag,0,1)*np.clip(2.6-abs(v-12.9)+rag,0,1)*.9)


def core_trees(tr, ht):
    """Garden trees standing where the panorama shows the spruce row."""
    n = 0
    for i in range(len(tr)):
        x,z = float(tr[i,0]),float(tr[i,2])
        if 570<x<690 and 130<z<230 and _lawn(x,z):
            for a in SITES:
                u,v = _local(a,(x,z))
                if abs(u)<23 and 7.4<v<15.2:
                    q = _at(a,u,-13.-1.5*(n%3))
                    tr[i,0],tr[i,2],tr[i,1] = q[0],q[1],float(ht(*q))-.12
                    n += 1
                    break
    print("Bulgakova: trees moved to the yards",n)
    return tr
