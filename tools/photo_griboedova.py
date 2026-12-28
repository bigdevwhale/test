"""Griboedova between Chaikovskogo and Sadrieva: trees and bushes.

Panoramas of 26 May 2025 (av_s1140, n2-n5, p1-p3) and the undated Bing image,
which lies about 4 m north-west of the outlines here. Bearings are measured on
the panoramas, distances and species are estimated.
"""
import numpy as np

# Strips cleared of generated trees.
_CLEAR = [
    [(-901.,1685.),(-812.,1684.),(-812.,1697.),(-901.,1698.)],   # north of no. 10
    [(-901.,1668.5),(-792.,1667.5),(-792.,1677.),(-901.,1678.)],  # south of no. 11
    [(-790.,1667.5),(-771.5,1667.5),(-771.5,1677.),(-790.,1677.)],
    [(-764.,1660.5),(-722.,1660.),(-722.,1676.),(-764.,1676.)],
    [(-792.,1687.),(-716.,1685.5),(-716.,1698.5),(-792.,1700.)],  # north of Sadrieva 52
    [(-1186.,1693.),(-1143.,1693.),(-1143.,1706.),(-1186.,1706.)],  # weeds and sheds
    [(-682.,1660.),(-650.,1660.),(-650.,1675.),(-682.,1675.)],    # south of no. 19
    [(-924.,1709.),(-912.,1709.),(-912.,1734.),(-925.5,1734.)],
]
# x, z, kind, scale. 2 spruce 3 linden 4 maple 6 apple 7 lilac 9 hazel
_TREES = [
    (-896.4,1688.,4,.98),(-861.6,1688.2,9,.5),
    # Maples before no. 11.
    (-851.2,1674.2,4,.72),(-848.8,1675.3,4,.63),(-845.9,1673.9,4,.77),
    # Ash and apple trees at nos. 13 and 15.
    (-780.2,1674.6,4,.98),
    # The apple trees and the thicket at no. 11 are in sadrieva_birches.gd.
    (-733.2,1670.6,4,.8),(-729.8,1670.6,4,.88),
    # Old limes before Sadrieva 52.
    (-763.4,1693.6,3,.94),(-747.,1694.2,3,.98),(-729.4,1694.6,3,1.04),(-723.1,1694.4,3,.98),
    # Thicket at no. 19.
    (-668.4,1668.6,9,1.05),(-665.,1669.8,4,.42),(-661.6,1668.2,9,1.15),(-658.1,1669.4,4,.5),(-654.6,1668.,9,1.1),
    # Young maple and hazel between the bushes of no. 11.
    (-888.2,1671.6,4,.5),(-883.6,1670.,9,.95),(-878.9,1672.4,4,.42),(-874.4,1670.8,9,.86),(-870.2,1672.,4,.54),
    (-865.1,1670.2,9,.9),(-860.6,1671.9,4,.46),(-856.2,1670.6,9,.8),
    # Tall trees behind the shop at no. 14.
    (-652.2,1689.5,0,1.02),(-647.4,1685.4,4,1.),(-643.8,1691.6,3,.96),(-656.4,1694.6,4,.9),
    # Spruce at the path to Chaikovskogo 45.
    (-920.5,1713.9,2,.85),(-922.6,1731.,4,.5),
]


def _inside(line,x,z):
    out = np.zeros(np.shape(x),bool)
    for (x0,z0),(x1,z1) in zip(line,line[1:]+line[:1]):
        if z0!=z1:out ^= ((z0>z)!=(z1>z))&(x<(x1-x0)*(z-z0)/(z1-z0)+x0)
    return out


def replaced(x,z):
    return any(bool(_inside(p,x,z)) for p in _CLEAR)


def bare(q):
    """West of Chaikovskogo weeds grow between the road and the old fences."""
    return -1190.<q.real<-1060. and 1692.<q.imag<1702.


def kerbless(q):
    """The carriageway runs into Shashina without a kerb across it."""
    return -475.<q.real<-461. and 1630.6<q.imag<1640.4


def outer_walks(walk,X,Z,PIXEL):
    """No pavement at the south side of the western part, only weeds."""
    i0,i1 = int((-1186.-X)/PIXEL),int((-1062.-X)/PIXEL)
    j0,j1 = int((1694.9-Z)/PIXEL),int((1700.-Z)/PIXEL)+1
    walk[j0:j1,i0:i1] = 0


def ground(terrain,X,Z,step):
    """Level carriageway and a low lawn before no. 10.

    The street fell 1.4 m across its width between two foundations. On the
    panoramas it is level, the plinth of no. 10 begins about .8 m above it.
    """
    i0,i1 = int((-906.-X)//step),int((-704.-X)//step)+1
    j0,j1 = int((1668.-Z)//step),int((1718.-Z)//step)+1
    z,x = np.ogrid[j0:j1,i0:i1]
    x,z = (x*step+X)[0],(z*step+Z)[:,0]
    patch = terrain[j0:j1,i0:i1]
    axis = np.array([np.interp(1682.,z,patch[:,i]) for i in range(len(x))])
    side = np.clip(np.minimum((x+904.)/10.,(-706.-x)/10.),0.,1.)
    k = np.clip(1.-(abs(z-1682.)-4.6)/6.,0.,1.)[:,None]*side
    patch += (axis-patch)*k
    top = axis+np.interp(z,[1686.,1690.,1694.,1697.],[.1,.22,.45,.6])[:,None]
    lawn = ((z>1686.)&(z<1697.3))[:,None]*(x<-806.)*side
    patch -= np.maximum(0.,patch-top)*lawn
    # The former level of the house itself, now 1.1 m lower.
    # The yard behind falls towards the doors over 6 m.
    under = ((z>1697.3)&(z<1718.))[:,None]*(x<-806.)*(x>-900.5)
    yard = 56.35+np.clip((z-1711.5)/6.,0.,1.)[:,None]*1.4
    patch -= np.maximum(0.,patch-yard)*under
    crossing(terrain,X,Z,step)


def crossing(terrain,X,Z,step):
    """Koshevogo climbs evenly past no. 16.

    The model rose 4 m within 20 m between two level foundations. The
    panoramas av_s1140, av_s1140p3 and atmos_s1154_b7 show an even street of
    about 6 or 7 per cent and a plinth of no. 16 that grows to the north. The
    heights far from the crossing are kept, those between are estimated.
    """
    i0,i1 = int((-952.-X)//step),int((-896.-X)//step)+1
    j0,j1 = int((1606.-Z)//step),int((1750.-Z)//step)+1
    z,x = np.ogrid[j0:j1,i0:i1]
    x,z = x*step+X,z*step+Z
    patch = terrain[j0:j1,i0:i1]
    line = np.interp(z,[1606.,1640.,1660.,1682.,1750.],[51.1,52.7,53.5,55.2,60.1])
    wall = np.interp(z,[1650.,1720.],[56.4,57.6])
    k = np.clip((x+926.)/8.,0.,1.)
    front = wall+(line+.12-wall)*k
    along = np.clip(np.minimum((z-1606.)/12.,(1750.-z)/12.),0.,1.)
    # Next to the house only as far as its two gables.
    near = np.clip(np.minimum((z-1642.)/9.,(1729.-z)/8.),0.,1.)
    side = np.where(x<-918.,near,1.)
    east = np.clip((-901.-x)/3.,0.,1.)
    weight = np.where(x>=-926.,side*along*east,0.)
    goal = np.where(x<-918.,front,line)
    # The house on one level, the yard behind it climbs as before.
    level = np.clip((x+948.)/7.,0.,1.)*near*(x<-926.)
    goal = np.where(x<-926.,57.65,goal)
    patch += (goal-patch)*np.maximum(weight,level)
    # Old edge of the two levels at the eastern verge, 1 m above the road.
    verge = (x>-904.)&(x<-895.)&(z>1688.)&(z<1752.)
    patch -= np.maximum(0.,patch-line-.25)*verge


def clear_sight(q):
    """No regular row of kerb trees between Chaikovskogo and no. 19."""
    if -906.<q.real<-705. and 1667.<q.imag<1698.:return True
    if -682.<q.real<-672. and 1664.<q.imag<1676.:return True
    if bare(q):return True
    return -920.<q.real<-911. and 1709.<q.imag<1721.


def outer_trees(trees,road,walk,building,X,Z,PIXEL,sample):
    old = np.zeros(len(trees),bool)
    for p in _CLEAR:old |= _inside(p,trees[:,0],trees[:,2])
    rows = list(_TREES)
    rng = np.random.default_rng(1140)
    new = []
    for x,z,kind,size in rows:
        i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
        if road[j,i]>110 or building[j,i]>60:
            print("Griboedova: no room at",round(x,1),round(z,1),flush=True)
            continue
        new.append((x,z,kind,size))
    x,z,kind,size = np.asarray(new).T
    print("Griboedova: planted",len(new),"removed",int(old.sum()),flush=True)
    return np.vstack((trees[~old],np.column_stack((x,sample(x,z)-.13,z,kind,size,rng.uniform(0,2*np.pi,len(x)))).astype("<f4")))
