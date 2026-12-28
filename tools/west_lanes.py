"""Private lanes west of the wood in one set of hooks: Kamyshlinsky lane, 2-y
Stadionny lane and Zemlyanichnaya. Every street keeps its own module. Ibraya
Murzina lies on the other side of the town, Stepnaya south of the centre,
their hooks run with these.
"""
import math
import numpy as np
from scipy.spatial import cKDTree
import kamyshlinsky,murzina_yards,stadionny,stadionnaya,stadionny2,stepnaya_yards,yanitskogo,zemlyanichnaya
from edge_street import EDGE

STREETS = (kamyshlinsky,stadionny2,zemlyanichnaya)
ALL = (*(v.ROAD for v in STREETS),murzina_yards.ROAD,*stepnaya_yards.PARTS)
# The caller keeps the whole list of outer trees below this number.
TREES = 229000
# Zemlyanichnaya is unpaved between these metres.
DIRT = (40.,322.)


def settle(*args):
    for road in ALL:
        road.settle(*args)


def shapes():
    return [s for v in STREETS for s in v.shapes()]


def core_trees(tr, *args):
    for v in STREETS:
        tr = v.ROAD.core_trees(tr,*args)
    return tr


def outer_trees(tr, *args):
    """Zemlyanichnaya lies whole on the inner map."""
    for v in STREETS:
        if v.ROAD.axis[:,0].min()>EDGE:continue
        tr = v.ROAD.outer_trees(tr,*args,TREES-len(tr))
    return stepnaya_yards.outer_trees(murzina_yards.outer_trees(tr,*args),*args)


def restore(tr, sample):
    """After Yanitskogo, which takes the trees of its wood from the depth and
    with them some plants of these lanes. They come back at the end of the list."""
    fresh = []
    index = cKDTree(tr[:,[0,2]].astype(float))
    solid = yanitskogo.ROAD_solid()
    for road in (stadionnaya.ROAD,stadionny.ROAD,*(v.ROAD for v in STREETS)):
        rows = [p for p in road.planted() if p[0]<=EDGE]
        if not rows:continue
        q = np.array([p[:2] for p in rows])
        # The mouth of Yanitskogo counts as lawn also behind the first point of
        # its axis, where the garden of no. 16 with the white lilac lies.
        behind = np.array([yanitskogo._offset(yanitskogo.YAN,*p)[0]<=0. and yanitskogo._offset(yanitskogo.BLAG,*p)[1]<-29. for p in q])
        lawn = yanitskogo._built(q)|yanitskogo._lawn(q)&~behind
        for p,far,no in zip(rows,index.query(q)[0],lawn):
            if far<1.2 or no or (np.hypot(solid[:,0]-p[0],solid[:,1]-p[1])<solid[:,2]).any():continue
            fresh.append((p[0],float(sample(np.array([p[0]]),np.array([p[1]]))[0])-.1,p[1],p[2],p[3],(p[0]*7.1+p[1])%6.283))
    print("West lanes:",len(fresh),"plants restored",flush=True)
    return np.vstack((tr,np.array(fresh,tr.dtype))) if fresh else tr


def ground(*args):
    for v in STREETS:
        v.ROAD.ground(*args)


def outer_ground(layers, mask):
    for road in ALL:
        road.outer_ground(layers,mask)


def lamps(rows):
    import agadullina
    return agadullina.private_mira.lamps(stepnaya_yards.lamps(rows))


def verge(rows, *args):
    for road in ALL:
        rows = road.verge(rows,*args)
    return rows


def roads():
    """Unpaved surfaces over the ground map: kind, height, sections x, z, unit
    normal, half widths, fade. The panoramas show grey-beige crushed stone at
    both mouths, the orthophoto the same tone up to the ends."""
    out = []
    for road,a,b,wide,mouths in ((kamyshlinsky.ROAD,3.,412.,2.7,(13.,8.)),(stadionny2.ROAD,5.,271.,2.5,(14.,8.)),(zemlyanichnaya.ROAD,DIRT[0],DIRT[1],2.6,(14.,12.))):
        rows = []
        for s in np.append(np.arange(a,b,2.),b):
            p,u = road.frame(float(s))
            k = min(1.,(s-a)/mouths[0],(b-s)/mouths[1])
            half = wide+.24*np.sin(s*.31)+.16*np.sin(s*.83)
            rows.append([round(float(v),4) for v in (p[0],p[1],-u[1],u[0],half,half+.12*np.sin(s*.47),k)])
        out.append([1.,.06,rows])
    return out


def edges():
    """Tufts that have grown into the ragged sides of the unpaved lanes."""
    rng = np.random.default_rng(1044)
    out = []
    roads_ = (kamyshlinsky.ROAD,stadionny2.ROAD,zemlyanichnaya.ROAD)
    for road,(_,_,rows) in zip(roads_,roads()):
        gaps = [(road.at(s,math.copysign(3.,d)),half+.4) for s,d,half,_ in road.drives]
        for q in rows[3:-3]:
            for side in (-1,1):
                # Clumps, with bare stretches between them.
                if rng.random()<.42:continue
                for _ in range(rng.integers(1,4)):
                    k = side*(q[4 if side<0 else 5]+rng.uniform(-.22,.7))
                    v = rng.uniform(-1.,1.)
                    p = q[0]+q[2]*k+q[3]*v,q[1]+q[3]*k-q[2]*v
                    if any(math.dist(p,g)<r for g,r in gaps):continue
                    out += [round(float(p[0]),2),round(float(p[1]),2)]
    return out


def furniture():
    out = {}
    for v in STREETS:
        for key,rows in v.furniture().items():
            # Wires of two streets are two lines.
            out.setdefault(key,[]).extend([rows] if key=="wires" else rows)
    out["roads"] = roads()
    out["edge"] = edges()
    out["murzina"] = murzina_yards.furniture()
    out["steppe"] = stepnaya_yards.furniture()
    return out
