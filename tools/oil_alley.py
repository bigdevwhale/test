"""Alleya Neftyanikov along Lenina: four places seen in the panoramas of
25 May 2025 (pan:av_s1110p0 ... p3). Species, undergrowth, uncut grass and the
paved walk beside the cross street. Everything between them stays as it was.
"""
import math
import numpy as np

# Trees by their former place: x, z -> x, z, species, size.
CHANGES = [
    # Corner by the cross street: maples of the kerb strip, one more behind.
    # The trees west of here are set by the gate square, see kuibysheva_street.py.
    ((109.7,522.4),(110.6,521.4,4,1.)),((112.5,520.5),(113.4,519.6,4,.95)),
    # Two hedge bushes make room for the walk.
    ((101.9,515.8),(107.,517.,9,.55)),((103.6,514.5),(109.5,515.5,9,.5)),
    # Avenue near the upper end: spruces and one broad apple tree.
    ((-107.3,770.7),(-101.8,770.,6,1.75)),((-103.2,765.9),(-103.2,765.9,2,1.)),((-116.1,770.1),(-116.1,770.1,2,1.1)),((-100.9,762.7),(-100.9,762.7,2,.95)),
    # Dark spruce group at the cross walk.
    ((-51.5,624.3),(-49.2,624.6,2,.88)),((-47.6,620.7),(-46.2,622.,2,.95)),((-52.8,628.4),(-51.4,629.4,2,.9)),
    ((-41.3,616.1),(-41.9,616.6,2,1.)),((-40.,613.),(-40.,613.,2,.72)),((-36.,617.4),(-36.,617.4,2,.68)),((-37.,609.8),(-37.,609.8,2,.7)),
    # Lindens in place of low fruit trees.
    ((173.6,479.5),(173.6,479.5,3,1.05)),((169.,472.,),(169.,472.,3,.95)),((160.2,482.6),(160.2,482.6,3,1.05)),
]
PANORAMAS = [((97.,531.4),20.9,9.5,24.),((-97.1,783.3),-38.3,11.,26.),((-59.9,616.9),118.5,10.5,24.),((177.4,491.),-46.6,9.,22.)]
WALK = [(94.6,512.),(121.4,537.)]


def _scatter(count, kinds, gap, seed, spread=50.):
    rng = np.random.default_rng(seed)
    out = []
    for (x,z),bearing,near,far in PANORAMAS:
        mine = []
        for _ in range(count*30):
            if len(mine)>=count:
                break
            b = math.radians(bearing+rng.uniform(-spread,spread))
            r = near+(far-near)*rng.random()**1.4
            p = (x+r*math.sin(b),z-r*math.cos(b))
            if any(math.dist(p,q[:2])<gap for q in mine):
                continue
            mine.append((*p,int(rng.choice(kinds)),round(float(rng.uniform(.4,.85)),2)))
        out += mine
    return out


def _on(a, b, p, half):
    v = np.subtract(b,a)
    t = float(np.clip(np.dot(np.subtract(p,a),v)/np.dot(v,v),0,1))
    return math.hypot(p[0]-a[0]-v[0]*t,p[1]-a[1]-v[1]*t)<half


def trees(tr, ht, way, x0, z0):
    tr = tr.copy()
    changed = 0
    for old,(x,z,kind,size) in CHANGES:
        r = np.hypot(tr[:,0]-old[0],tr[:,2]-old[1])
        i = int(r.argmin())
        if r[i]>2.6:
            raise ValueError(("no tree at",old,round(float(r[i]),2)))
        tr[i,0],tr[i,2],tr[i,1],tr[i,3],tr[i,4] = x,z,float(np.ravel(ht(x,z))[0])-.12,kind,size
        changed += 1
    rows = []
    for x,z,kind,size in _scatter(22,[9],1.5,11101):
        j,i = int(z-z0),int(x-x0)
        if way[j-1:j+2,i-1:i+2].max()>.1 or _on(*WALK,(x,z),2.4) or np.hypot(tr[:,0]-x,tr[:,2]-z).min()<1.3:
            continue
        rows.append((x,float(np.ravel(ht(x,z))[0])-.1,z,kind,size,(x*7.3+z)%6.283))
    print("Alley:",changed,"trees changed,",len(rows),"shrubs",flush=True)
    return np.vstack((tr,np.array(rows))).astype("<f4")


def surfaces(paved, stone, dirt, mask):
    k = mask(lines=[(WALK,2.3)])
    stone[:] = np.maximum(stone,k*(1-paved.clip(0,1)))


def grass(paved, stone, dirt, x0, z0):
    """Uncut tufts on the lawns of the same four views, off every surface."""
    out = []
    busy = np.maximum.reduce((paved,stone,dirt))
    rng = np.random.default_rng(11102)
    for (x,z),bearing,near,far in PANORAMAS[1:]:
        for _ in range(1500):
            b = math.radians(bearing+rng.uniform(-62.,62.))
            r = 6.+(far-4.)*rng.random()
            p = (x+r*math.sin(b),z-r*math.cos(b))
            j,i = int(p[1]-z0),int(p[0]-x0)
            if busy[j-1:j+2,i-1:i+2].max()<.12:
                out += [round(p[0],2),round(p[1],2)]
    return out
