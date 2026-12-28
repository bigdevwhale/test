"""Verges and groves of Gagarina around the crossing with Tukaya.

Panoramas of May 2025 at nos. 33, 36 and 42-52 show grass with trees at the
kerb, a low black railing and one walk under the walls. The generated map
had a second walk along both kerbs. Everything is measured in the frame of
Tukaya Street: s runs along it, n to the right, so Gagarina follows n.
"""
from math import cos, sin
import numpy as np

AXIS = (-506.13,254.98,0.,0.,.7608)
# n from, n to, s of the railing; the carriageway starts beyond the lawn.
EVEN = ((-140.,-36.,1156.4),(16.,157.,1158.7),(196.,329.,1158.7))
KERB = 1167.
# The far side: from the kerb to the walk behind the birches.
FAR = (-4.,329.,1170.,1180.3)
MEDIAN = (-140.,-16.,1165.,1181.)
LOT = (1172.8,-110.6,14.8,71.)
# Lawns beside the lane to the south: both aerials have one path only.
GROVES = ((-33.6,-12.6),(-5.,5.6))
GROVE_S = (1192.5,1294.)

WALKS = [
    ([(1155.1,-140.),(1155.1,-36.)],2.3),
    ([(1156.2,15.),(1156.2,54.)],2.9),
    ([(1157.,61.5),(1157.,150.)],2.9),
    ([(1157.1,196.),(1157.1,268.)],2.5),
    ([(1181.8,-1.),(1181.8,322.)],2.3),
    ([(1171.,79.6),(1182.,79.6)],2.7),
    ([(1171.,158.),(1182.,158.)],2.3),
    ([(1167.4,-23.8),(1181.4,-23.8)],2.),
    ([(1154.8,-98.7),(1163.,-98.7)],2.1),
]


# From the car park to Agadullina, on the central map. Panoramas of May 2025
# at nos. 6, 8, 11, 16, 17, 23, 27 and 36 and the Bing image show one path on
# each side, 5-9 m from the kerb, and a median of grass. The generated walks
# ran along every kerb. Rows: n from, n to, s from, s to.
_CUT = [
    (-1008.,-861.,1146.,1158.2),(-842.,-692.,1146.,1158.2),(-604.,-471.,1146.,1158.2),
    (-461.,-437.,1146.,1158.2),(-411.,-291.,1146.,1158.2),
    (-974.,-886.,1181.,1192.3),(-863.,-769.,1181.,1192.3),(-756.,-692.,1181.,1190.),
    (-590.,-477.,1181.3,1193.4),(-472.,-437.,1181.3,1190.),
    (-1050.,-692.,1166.6,1173.6),(-604.,-432.,1166.6,1174.2),(-411.,-288.,1167.2,1179.4),
]
PATHS = [
    ([(1147.6,-1009.),(1147.6,-860.)],2.8),([(1147.5,-846.),(1147.5,-690.)],2.8),
    ([(1149.4,-606.),(1149.4,-474.)],2.8),([(1149.6,-459.),(1149.6,-434.)],2.8),
    ([(1147.9,-414.),(1147.9,-289.)],2.2),
    ([(1184.7,-976.),(1184.7,-885.)],2.6),([(1184.7,-881.),(1184.7,-768.)],2.6),
    ([(1185.6,-760.),(1185.6,-689.)],2.6),([(1186.3,-607.),(1186.3,-436.)],2.6),
    ([(1186.3,-578.5),(1191.,-578.5)],2.2),
    # Approaches to no. 8 and the crossings of the median.
    ([(1139.6,-922.),(1147.6,-922.)],1.9),([(1137.,-899.),(1158.,-899.)],2.6),
    ([(1155.4,-903.),(1155.4,-895.)],4.4),
    ([(1166.,-1018.),(1174.,-1018.)],1.8),([(1166.,-899.),(1174.,-899.)],2.4),
    ([(1166.,-874.),(1174.,-866.)],1.5),([(1166.,-467.),(1175.,-467.)],1.7),
    ([(1167.,-337.),(1180.,-346.)],1.5),([(1167.,-301.),(1180.,-303.)],1.7),
]
# The paved mouth of Tukaya before nos. 33 and 44, and the drive under the
# wall of no. 44. Asphalt in the panorama at no. 44 and on both aerials.
APRON = [[(1152.6,-21.),(1167.4,-19.),(1167.4,17.4),(1158.4,18.4),(1152.6,14.6)],
         [(1097.6,10.3),(1153.,10.3),(1153.,14.7),(1097.6,14.7)]]
# The walk down the middle of Tukaya is 7-8 m wide on both aerials.
# Bus shelter on the even side before no. 6A.
PATHS.append(([(1152.8,-1000.6),(1152.8,-996.6)],3.4))
ALLEY = ([(996.,-7.4),(1156.,-7.4)],7.6)


def at(s,n):
    x,z,_,_,a = AXIS
    return x+s*cos(a)-n*sin(a),z+s*sin(a)+n*cos(a)


def along(x,z):
    dx,dz,a = x-AXIS[0],z-AXIS[1],AXIS[4]
    return dx*cos(a)+dz*sin(a),dz*cos(a)-dx*sin(a)


def _inside(s,n):
    """Surface cells which belong to a lawn."""
    cut = (n>FAR[0])&(n<FAR[1])&(s>FAR[2])&(s<FAR[3])
    cut |= (n>MEDIAN[0])&(n<MEDIAN[1])&(s>MEDIAN[2])&(s<MEDIAN[3])
    for a,b,fence in EVEN:
        cut |= (n>a)&(n<b)&(s>fence)&(s<KERB)
    for a,b in GROVES:
        cut |= (n>a)&(n<b)&(s>GROVE_S[0])&(s<GROVE_S[1])
    return cut


def outer_walks(road,walk,trail,mask,X,Z,PIXEL):
    # Only the outer raster: every cell here has z>950.
    lo,hi = at(1150.,330.),at(1295.,-140.)
    i0,i1 = int((at(1150.,330.)[0]-X)/PIXEL)-4,int((hi[0]-X)/PIXEL)+4
    j0,j1 = int((at(1150.,-140.)[1]-Z)/PIXEL)-4,int((at(1295.,330.)[1]-Z)/PIXEL)+4
    jj,ii = np.mgrid[j0:j1,i0:i1]
    s,n = along(ii*PIXEL+X+PIXEL*.5,jj*PIXEL+Z+PIXEL*.5)
    cut = _inside(s,n)
    walk[j0:j1,i0:i1][cut] = 0
    trail[j0:j1,i0:i1][cut] = 0
    u,v,w,d = LOT
    lot = mask([[at(u+a*w*.5,v+b*d*.5) for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))]],[])
    np.maximum(lot,mask([[at(*p) for p in ring] for ring in APRON],[]),out=lot)
    np.maximum(road,lot,out=road)
    m = mask([],[([at(*p) for p in line],width) for line,width in WALKS+[ALLEY]])
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-np.maximum(m,lot),out=trail)


def _cut(s,n):
    cut = np.zeros(np.broadcast(s,n).shape,bool)
    for a,b,lo,hi in _CUT:
        cut |= (n>a)&(n<b)&(s>lo)&(s<hi)
    return cut


def grade(stone,paved,dirt,mask,X0,Z0):
    """The same street on the central raster, z<950."""
    corners = [at(s,n) for s in (1134.,1196.) for n in (-1052.,-286.)]
    x0,x1 = (int(f(p[0] for p in corners)-X0) for f in (min,max))
    z0,z1 = (int(f(p[1] for p in corners)-Z0) for f in (min,max))
    box = np.s_[max(z0,0):min(z1+1,stone.shape[0]),max(x0,0):min(x1+1,stone.shape[1])]
    jj,ii = np.ogrid[box]
    s,n = along(ii+X0+.5,jj+Z0+.5)
    stone[box][_cut(s,n)] = 0.
    m = mask([],[([at(*p) for p in line],width) for line,width in PATHS+[ALLEY]])
    np.maximum(stone,m*(1.-paved),out=stone)
    dirt *= 1.-m


def dropped(q):
    """No raised kerb across the paved mouth of Tukaya."""
    s,n = along(q.real,q.imag)
    return 1163.<s<1171. and -18.<n<16.


def foundations(terrain,X,Z,step,buildings):
    """The street in front of no. 46 falls 1.4 m towards Tukaya.

    The five flats storeys keep one level, the plinth grows into a shop
    storey at the lower end. The yard keeps the level of its porches.
    """
    b = next((b for b in buildings if b.get("cg")=="g46"),None)
    if b is None:return
    x,z,w,d,a = b["cg_frame"]
    i0,j0 = int((x-X-52.)//step),int((z-Z-52.)//step)
    m = int(104./step)+2
    patch = terrain[j0:j0+m,i0:i0+m]
    jj,ii = np.ogrid[j0:j0+m,i0:i0+m]
    dx,dz = ii*step+X-x,jj*step+Z-z
    u,v = dx*cos(a)+dz*sin(a),dz*cos(a)-dx*sin(a)

    def ease(t):
        t = np.clip(t,0.,1.)
        return t*t*(3.-2.*t)

    level = np.interp(u,(-34.,4.,34.),(b["y"]-.24,b["y"]-.76,b["y"]-1.57))
    blend = ease((v+5.6)/7.4)*ease((17.5-v)/5.)*ease((42.5-abs(u))/7.)
    patch += (level-patch)*blend


def bare(q):
    """No strip of asphalt slabs beside either kerb."""
    s,n = along(q.real,q.imag)
    if any(a-1.<n<b+1. and lo-3.<s<hi+1.5 for a,b,lo,hi in _CUT):return True
    if 1181.<s<1192. and -412.<n<-141.:return True
    return -141.<n<330. and 1150.<s<1186. or 1186.<s<GROVE_S[1] and any(a-1.<n<b+1. for a,b in GROVES)


def clear_sight(q):
    """Lawns with surveyed trees, the car park and the groves."""
    s,n = along(q.real,q.imag)
    if any(a<n<b and lo<s<hi for a,b,lo,hi in _CUT):return True
    if any(a<s<b and lo<n<hi for a,b,lo,hi in _EMPTY):return True
    if -76.<n<10. and 1163.<s<1183.:return True
    if -141.<n<=-76. and 1164.<s<1182.:return True
    if -36.<n<20. and GROVE_S[0]<s<GROVE_S[1]:return True
    return any(a<n<b and 1150.<s<1167. for a,b,_ in EVEN)


# s, species, scale, points along n
_ROWS = [
    # Limes between the railing and the kerb.
    (1161.4,3,.92,(68.5,77.,96.,104.5,112.8,121.,129.,145.)),
    (1161.6,3,.9,(199.,205.5,212.,219.,226.,233.5,240.,250.,255.)),
    (1160.9,0,.95,(20.5,36.7,49.)),
    # In front of no. 33 and the kindergarten birches, maples, one old lime.
    (1157.5,0,.92,(-65.5,-58.,-49.6,-42.)),
    (1158.6,4,.72,(-132.,-121.,-91.,-80.)),
    (1158.4,0,.9,(-126.,-109.,-86.)),
    # Shrubby group on the median beside the crossing path.
    (1171.6,0,.62,(-72.,-68.)),(1175.4,6,1.2,(-70.,-33.,-28.5)),(1171.,6,1.15,(-35.,-30.)),
]


def _run(a,b,step):
    return tuple(np.arange(a,b,step).round(1))


# The stretch on the central map. Trunks marked by a panorama have their own
# numbers; even spacing is an estimate from the crowns on the Bing image.
_CORE_ROWS = [
    # No. 36: maples between the railing and the kerb.
    (1155.2,4,.8,(-392.,-386.,-372.,-351.7,-345.,-334.,-318.5,-312.,-306.,-299.)),
    (1152.8,4,.72,(-379.,-366.,-326.)),
    # No. 16: a lime by the path, one tall poplar, birches further along.
    (1155.,0,1.,(-551.,-562.,-588.)),
    # The sports ground: spruces before the path, a green screen behind it.
    (1152.9,2,.66,_run(-840.,-693.,9.2)),(1155.6,2,.56,_run(-835.4,-693.,9.2)),
    (1141.,3,.72,_run(-838.,-694.,7.)),(1136.4,4,.68,_run(-834.,-694.,7.8)),
    # Nos. 6 and 8.
    (1152.4,0,.95,(-962.,-951.,-932.,-917.)),(1155.3,3,.84,(-957.,-925.,-911.)),
    (1151.6,2,.7,(-888.,-876.)),(1151.4,6,1.15,(-941.,-937.,-906.)),
    (1153.6,0,1.05,(-1007.,-979.,-971.)),(1154.7,0,1.2,(-990.3,)),(1151.,0,1.,(-994.6,)),
    # No. 11: a row of fruit trees at the kerb.
    (1182.5,6,1.15,_run(-958.,-892.,6.2)),(1190.5,6,1.1,(-965.,-960.)),(1182.6,3,.95,(-972.,)),
    # No. 17: the orchard reaches from the path to the flats.
    # Low uneven fruit trees, panorama of May 2025. Shrubs between them are
    # built by _thicket() in chaikovskogo.gd.
    (1182.5,6,.86,_run(-860.,-792.,9.4)),(1182.5,6,1.02,_run(-855.,-792.,18.8)),
    (1187.4,6,.7,_run(-858.,-783.,6.2)),(1191.,6,1.,_run(-857.,-782.,8.8)),
    (1194.6,6,.78,_run(-854.,-782.,6.4)),(1199.,6,.92,_run(-857.,-782.,8.2)),
    # Nos. 23 and 27.
    (1182.9,6,1.1,_run(-752.,-694.,7.)),(1188.7,6,1.25,_run(-745.,-703.,5.)),
    (1183.5,6,1.12,_run(-573.,-441.,6.4)),
    (1189.4,9,1.3,_run(-572.,-481.,3.2)),(1192.2,9,1.2,_run(-570.4,-481.,3.4)),
    # Spruces between nos. 31 and 31A and beside 31A.
    (1192.8,2,.62,(-302.,-298.,-294.,-290.,-286.)),(1193.8,2,.66,(-247.,-242.8)),
    # The median.
    (1169.4,3,.8,(-1036.,-1027.,-1012.,-1005.,-992.,-983.,-970.,-956.,-948.,-936.,-929.,-921.,-912.,-905.,-890.,-884.,-876.)),
    (1171.2,0,.9,(-1031.,-987.,-962.,-942.,-916.,-881.)),
    (1168.5,3,.4,_run(-796.,-695.,5.6)),(1170.,3,.8,(-793.,-728.)),
    (1168.2,3,.3,_run(-598.,-440.,5.)),(1172.,3,.3,_run(-595.,-440.,5.6)),
    (1174.,3,.94,(-394.,-388.,-380.,-372.,-361.,-331.,-319.)),(1171.,0,.94,(-384.,-356.,-333.)),
]


# Spruces before no. 10, trunks and heights from the panorama of May 2025.
# The rest of the row stands on the Bing image, its heights are estimates.
_SPRUCES = [(1078.3,-857.5,.58),(1073.9,-857.3,.41),(1082.1,-858.2,.25),(1085.9,-857.5,.51),
            (1070.2,-857.4,.39),(1066.5,-857.6,.4),(1062.2,-857.5,.46)]
_SPRUCES += [(s,-857.7,c) for s,c in zip(np.arange(1026.,1060.,4.1).round(1),(.42,.34,.45,.38,.47,.36,.43,.4,.35))]
# Cleared: the lane before no. 10, the wooden school of the fire brigade,
# the stalls beside no. 38A and both bus shelters.
_EMPTY = [(1018.,1142.,-864.5,-854.2),(1021.,1093.,-847.5,-827.2),(1145.,1157.,-202.,-163.),
          (1178.,1188.,-1022.5,-1005.),(1149.5,1156.5,-1003.,-994.),(1141.,1158.,-543.,-521.)]


def landscape(tr,free):
    """Rows of x, z, species, scale on the central map."""
    from scipy.spatial import cKDTree
    s,n = along(tr[:,0],tr[:,1])
    drop = _cut(s,n)
    drop |= (n>-842.)&(n<-692.)&(s>1133.)&(s<1147.)
    drop |= (n>-863.)&(n<-780.)&(s>1186.)&(s<1201.)
    for a,b,lo,hi in _EMPTY:
        drop |= (s>a)&(s<b)&(n>lo)&(n<hi)
    tr = tr[~drop]
    near = cKDTree(tr[:,:2])
    rng = np.random.default_rng(3338)
    new,total = [],0
    for s,kind,scale,row in _CORE_ROWS:
        gap = 2. if kind==9 else 2.7
        for n in row:
            total += 1
            for shift in (0.,-.7,.7,-1.4,1.4):
                x,z = at(s+shift+rng.uniform(-.25,.25),n+rng.uniform(-.4,.4))
                if not free(x,z) or near.query((x,z),distance_upper_bound=gap)[0]<gap:continue
                if any((x-a[0])**2+(z-a[1])**2<gap*gap for a in new):continue
                new.append((x,z,kind,scale*rng.uniform(.88,1.1)))
                break
    for s,n,scale in _SPRUCES:
        new.append((*at(s,n),2,scale))
    for s,n,kind,scale in ((1186.6,-1021.4,0,1.05),(1089.5,-825.,4,1.12),(1085.,-821.,4,1.05)):
        new.append((*at(s,n),kind,scale))
    print("Gagarina core trees",len(new),"of",total,"removed",int(drop.sum()),flush=True)
    return np.vstack((tr,np.asarray(new,dtype=tr.dtype)))


# Trunks clipped to a column with shoots all the way up, at nos. 36 and 52.
COLUMNS = {"g52":[(1160.2,275.4),(1160.3,269.4),(1160.4,263.8)],
           "g36":[(1154.4,-356.7),(1154.5,-360.6)]}
# A dense conical lime by the wall and a narrow poplar at the kerb. Height
# and width in metres follow from the panorama.
GROWN = {"g16":[(1145.3,-525.2,12.3,6.4),(1152.8,-537.3,14.5,1.9)]}


def columns(key):
    return [[round(float(v),2) for v in at(*p)] for p in COLUMNS.get(key,())]


def grown(key):
    return [[round(float(v),2) for v in (*at(*p[:2]),*p[2:])] for p in GROWN[key]]


def grove():
    """Dense limes on both sides of the lane, trunks 4-6 m apart."""
    rng = np.random.default_rng(3336)
    rows = []
    for n,first in ((-14.6,0.),(-19.4,2.6),(-24.6,.6),(-30.2,3.),(5.4,1.4),(10.6,3.6)):
        end = 1290. if n<0. else 1262.
        for s in np.arange(1196.+first,end,5.4):
            rows.append((s+rng.uniform(-.8,.8),n+rng.uniform(-.7,.7),3 if rng.random()<.86 else 4,rng.uniform(.76,.95)))
    # Four dense rows beside the walk of Tukaya between nos. 30 and 33. Both
    # aerials show closed crowns here, the spacing is an estimate.
    for n,first in ((-18.6,0.),(-13.4,3.2),(-.6,1.),(5.2,4.)):
        for a,b in ((1016.,1086.),(1099.,1148.)):
            for s in np.arange(a+first,b,6.4):
                rows.append((s+rng.uniform(-.7,.7),n+rng.uniform(-.6,.6),3 if rng.random()<.8 else 4,rng.uniform(.68,.86)))
    return rows


def outer_trees(trees,road,walk,X,Z,PIXEL,sample):
    from scipy.spatial import cKDTree
    s,n = along(trees[:,0],trees[:,2])
    drop = (n>-36.)&(n<4.)&(s>GROVE_S[0])&(s<GROVE_S[1])
    drop |= (n>-141.)&(n<-16.)&(s>1163.)&(s<1183.)
    for a,b,fence in EVEN:
        drop |= (n>a)&(n<b)&(s>fence-1.4)&(s<KERB)
    trees = trees[~drop]
    near = cKDTree(trees[:,[0,2]])
    points = [(s,q,k,c) for s,k,c,row in _ROWS for q in row]+grove()
    rng = np.random.default_rng(3337)
    new = []
    for s,n,kind,scale in points:
        for shift in (0.,-.8,.8,-1.6,1.6):
            x,z = at(s+shift,n)
            i,j = int((x-X)/PIXEL),int((z-Z)/PIXEL)
            if road[j,i]>80 or walk[j,i]>102:continue
            if near.query((x,z),distance_upper_bound=2.7)[0]<2.7:continue
            if any((x-a[0])**2+(z-a[1])**2<9. for a in new):continue
            new.append((x,z,kind,scale*rng.uniform(.94,1.06)))
            break
    x,z,kind,scale = np.asarray(new).T
    placed = np.column_stack((x,sample(x,z)-.135,z,kind,scale,rng.uniform(0,2*np.pi,len(x))))
    print("Gagarina trees",len(new),"of",len(points),flush=True)
    return np.vstack((trees,placed.astype("<f4")))


def limewash(x,z):
    s,n = along(x,z)
    share = np.where((n>-36.)&(n<20.)&(s>GROVE_S[0])&(s<GROVE_S[1]),.85,0.)
    share[(n>-592.)&(n<-437.)&(s>1181.)&(s<1186.)] = .9
    share[(n>-545.)&(n<-533.)&(s>1150.)&(s<1158.)] = 1.
    share[(n>196.)&(n<330.)&(s>1156.)&(s<1166.)] = .9
    return share


def unpainted(x,z):
    """The limes at no. 46 and the birches at nos. 44 and 33 are bare."""
    s,n = along(x,z)
    bare_ = (n>-68.)&(n<150.)&(s>1156.)&(s<1167.)
    bare_ |= (n>-411.)&(n<-291.)&(s>1146.)&(s<1180.)
    bare_ |= (n>-974.)&(n<-692.)&(s>1181.)&(s<1201.)
    return bare_


STALLS = [(1172.4,n,0.) for n in (-139.,-136.,-130.,-127.,-124.,-118.,-109.,-106.,-94.)]
