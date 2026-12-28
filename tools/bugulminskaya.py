"""Bugulminskaya east of Vysokovoltnaya: a road out of the town with earth
shoulders and open grass, no kerbs, pavement or planted rows.

Panoramas of May 2025 (pan:atmos_jx2_1089a at x 2915, atmos_jx1_1028 at 3736,
atmos_s1018 at 3885) and the overhead picture for the mouths of the earth roads.
"""
import numpy as np

AXIS = [(2945,1421.3),(3064.06,1384.15),(3386.29,1303.64),(3498.61,1273.43),(3619.87,1240.81),(3685.59,1223.14),(3737.29,1209.07),
    (3839.34,1181.79),(3951.04,1151.75),(3995.27,1139.86),(4457.86,1015.45),(4643.99,964.99),(4854.63,911.15),(4933.3,892.79),(5018.3,870.8),(5074.5,858.4),(5105.9,851.8),(5139.7,846.5),(5170.6,843.4),(5211.5,841.6),(5299.,841.4)]
# Earth roads that leave the asphalt on the overhead picture: line, half width.
MOUTHS = [([(3183.,1358.),(3189.,1376.),(3195.,1400.),(3203.,1440.)],2.6),([(3190.,1382.),(3170.,1405.),(3150.,1420.),(3130.,1441.)],1.4),([(3191.,1384.),(3208.,1402.),(3222.,1415.),(3233.,1441.)],1.4),
    ([(2954.,1414.),(2957.,1396.),(2950.,1376.),(2925.,1346.)],1.5),([(3062.,1381.),(3066.,1364.),(3074.,1350.)],5.),([(2943.,1424.),(2946.,1440.)],2.),
    # Sandy stop, field road and the drive of the base on the Bugulma road (pan:bu00, bu03).
    ([(4886.,897.),(4893.,878.),(4906.,862.),(4912.,846.)],11.),([(4938.,887.),(4934.,860.),(4922.,836.),(4904.,812.)],1.4),([(5075.,862.),(5078.5,874.),(5080.,891.),(5078.,923.),(5071.,985.)],3.),([(5162.,840.),(5160.,822.),(5155.,790.)],1.6)]


def _walk(line, step=1.):
    p = np.asarray(line,float)
    s = np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]
    q = np.arange(0,s[-1],step)
    return np.stack((np.interp(q,s,p[:,0]),np.interp(q,s,p[:,1])),-1)


_tree = None
def far(points):
    global _tree
    if _tree is None:
        from scipy.spatial import cKDTree
        _tree = cKDTree(_walk(AXIS))
    return _tree.query(np.atleast_2d(points))[0]


def bare(q):
    return bool(far((q.real,q.imag))[0]<9.)


def open_(x, z):
    """No planted row beside the road, the belts of the Bugulma road stay."""
    return bool(x<4960. and far((x,z))[0]<14.)


def trees(rows, spots):
    """The invented rows go to the gardens of Karla Marksa (`spots`), where the
    quarter puts them on real crowns; no row of the table is lost. Trees stay by the junction (pan:atmos_jx1_1028) and
    where the overhead picture shows them north of the road."""
    d = far(rows[:,[0,2]])
    x,z = rows[:,0],rows[:,2]
    south = z>np.interp(x,[p[0] for p in AXIS],[p[1] for p in AXIS])
    real = (x>3280)&(x<3450)&~south|(x>3770)&(x<3795)&south|(x>4960)
    go = np.flatnonzero((d<18.)&~real&(x>2945))
    rows = rows.copy()
    rows[go,0],rows[go,2] = [np.array([spots[i%len(spots)][k] for i in range(len(go))]) for k in (0,1)]
    print("Bugulminskaya: roadside trees moved to the gardens",len(go),flush=True)
    return rows


def ground(layers, x0, z0, pixel):
    from scipy.spatial import cKDTree
    paved,stone,dirt = layers
    p = _walk(AXIS,40.)
    side = np.vstack([_walk(line) for line,_ in MOUTHS])
    half = np.concatenate([np.full(len(_walk(line)),w) for line,w in MOUTHS])
    mouths = cKDTree(side)
    done = set()
    for x,z in p:                       # tiles of 64 cells along the road
        for a in (-1,0,1):
            for b in (-1,0,1):done.add((int((x-x0)/pixel)//64+a,int((z-z0)/pixel)//64+b))
    for i,j in done:
        if i<0 or j<0 or i*64>=paved.shape[1] or j*64>=paved.shape[0]:continue
        cut = np.s_[j*64:(j+1)*64,i*64:(i+1)*64]
        zz,xx = np.mgrid[cut]
        zz,xx = zz[:paved[cut].shape[0],:paved[cut].shape[1]],xx[:paved[cut].shape[0],:paved[cut].shape[1]]
        q = np.stack((xx*pixel+x0+pixel*.5,zz*pixel+z0+pixel*.5),-1)
        d = far(q.reshape(-1,2)).reshape(xx.shape)
        stone[cut] = (stone[cut]*(1-np.clip((13.-d)/2.,0,1))).astype(stone.dtype)
        shoulder = np.clip((d-3.9)/.8,0,1)*np.clip((7.-d)/1.6,0,1)*200
        e,k = mouths.query(q.reshape(-1,2))
        track = (np.clip((half[k]-e)/1.+.6,0,1).reshape(xx.shape)*np.clip((d-3.9)/.8,0,1))*225
        dirt[cut] = np.maximum(dirt[cut],np.maximum(shoulder,track).astype(dirt.dtype))
