"""East of the Lower Pond. Projection in metres.
The Ak Bars plaza and the two connected channels are not part of the impoundment.
The level of the stream and lengths of the timber ramps are estimates.
"""
import math
import numpy as np
from shapely import LineString,Polygon
from shapely.ops import unary_union
from scipy import ndimage as nd
from kamyshla import poly_at,local

ROOFS={88734707:(2,"386fb8"),88734706:(1,"37665c"),304481923:(1,"8c9ea5"),
       88734672:(1,"8ba4aa"),771857415:(1,"345aa3"),88734654:(2,"375995"),
       88734667:(2,"25419e"),88734679:(2,"274da2"),304482241:(3,"952625")}
BRANCH=[(908,68),(931,47),(954.5,20.8),(975.7,-3.3),(988,-16.3),
        (1008,-41),(1015.2,-44),(1025.9,-50.5)]
BROOK=[(907,-62),(921,-64),(941,-68),(956,-72.6),(968,-75.1),(983,-77.7),
       (994,-77.2),(1002.3,-75.4),(1009.4,-71.1),(1014.1,-66.7),(1017.8,-59.2),
       (1019.1,-54.1),(1025.9,-50.5),(1032.8,-51.8),(1036.7,-54.1),
       (1041.9,-53.3),(1047.6,-53.8),(1054.5,-57.7),(1058.6,-59.6),
       (1069,-60.9),(1073.4,-58.3),(1079.3,-56.4),(1086,-57.2),
       (1092.3,-63.2),(1097,-64.7),(1102.8,-70.1),(1104.5,-72.7),
       (1109.2,-71.3),(1113.6,-73.4),(1118,-77.7),(1126,-81.4),
       (1141,-83.3),(1147,-80.4),(1152.5,-75.8),(1158,-76.5),(1164.3,-80.3)]
POOL=[(1099,-70),(1103,-75),(1116,-78),(1127,-85.7),(1142,-87),(1150,-83.5),
      (1155,-79),(1154,-71.9),(1144,-69.),(1135,-70.1),(1127,-74.7),
      (1118,-73.3),(1110,-68.5),(1103,-68.9)]
Y=-24.946
LEOPARD=(1027.13,-5.684)
PATHS=[
    ("riverwalk",2.91,"stone",[(880,-57),(909,-58),(942,-63.3),(971,-69.4),(992,-70.1),(1007,-64.7),(1012,-54.3),(1008,-48),(1003,-43)]),
    ("boardwalk",2.49,"stone",[(900,74),(916,69),(926,55),(942,50.7)]),
    ("lowercross",3.01,"stone",[(964,29),(951,17),(942,14),(919,25),(887,35)]),
    ("love_avenue",4.55,"stone",[(1019,-131),(1026.7,-113.9),(1037.9,-72.02),(1046.6,-43.7)]),
    ("love_ramp",3.58,"stone",[(1029.8,-100.8),(1074.6,-113.1),(1076.4,-106.5),(1031.6,-94.2),(1033.35,-87.77),(1078.18,-100.06),(1079.94,-93.69),(1035.14,-81.4)]),
    ("garden_entry",3.67,"stone",[(1028,41),(1028.6,72),(1021,93),(1024,106)]),
    ("love_west",3.52,"stone",[(920,85),(895,86),(884,75)]),
    ("love_pool",2.32,"stone",[(1109,-54),(1129,-49),(1141,-51),(1157,-55),(1161,-66.2)]),
    ("love_south",3.14,"stone",[(1028,40.5),(1091,37),(1124,52)]),
]

def contains(x,z):
    return 901<x<1159 and -117<z<76 or 993<x<1075 and -179<z<-126

def disc(x,z,r):
    return [(x+math.cos(a)*r,z+math.sin(a)*r)for a in np.linspace(0,math.tau,61)]

def channel():
    shape=unary_union([LineString(BROOK).buffer(2.139,quad_segs=5),
                       LineString(BRANCH).buffer(1.663,quad_segs=5),
                       Polygon(POOL),LineString([(1116,-75),(1135,-76)]).buffer(4.05)])
    return [(round(x,2),round(z,2))for x,z in shape.simplify(.21).exterior.coords]

def grade(gx,gz,hgt,stone,paved,dirt,mask,x0,z0,wm,wl):
    outer=channel()
    wl.append(dict(y=Y,poly=outer,stream=True))
    bed=mask([outer])
    wm[:]=np.maximum(wm,bed)
    dirt*=1.-bed
    stone*=1.-bed
    dry=mask([disc(*LEOPARD,14.01),poly_at(1049.8,-75.12,8.35,6.148,-.267),disc(1009.35,-19.75,5.61),
              poly_at(1027.9,51.28,5.9,7.44,0.),poly_at(1047,-32.2,4.87,8.38,.21),
              poly_at(945.5,11.31,5.,5.,-.491),poly_at(1114.1,-36.9,5.9,7.68,.22),
              [(990,-153),(1003,-173.5),(1028,-179),(1048,-171),(1053,-134),(1007,-123.6)],
              poly_at(1062,-157,9.3,12.41,-.264),
              [(1013.,-111.),(1053.,-118.),(1071.,-110.),(1027.,-99.)]],
             [([(994,-50),(1000,-43.6),(1011,-35.56),(1027,-38.7),(1046.5,-43.4)],3.34),
              ([(1026.89,-38.86),(1027.64,41.44)],4.477),
              ([(1052,-43.74),(1067,-48),(1085,-44)],3.21),
              ([(1085,-44),(1090,-31),(1095,-11)],2.704),
              ([(1024.37,-18.407),(1007.1,-19.75)],2.445),
              ([(912,71.),(896,80.)],3.54)])
    stone[:]=np.maximum(stone,dry*(1.-bed))
    dirt*=1.-dry
    plaza=mask([poly_at(1069.1,-116.,46.477,8.421,-.225)])
    paved[:]=np.maximum(paved,plaza)
    region=np.s_[int((-216-z0)/2):int((154-z0)/2),int((866-x0)/2):int((1230-x0)/2)]
    x,z,h=gx[region],gz[region],hgt[region]
    def blend(value,k):
        k=np.clip(k,0,1)
        h[:]=h+(value-h)*k*k*(3.-2*k)
    # The gentle hollow to the right of the embankment. Retain the ridge of
    # the dyke and descend only on its inland side.
    # Naberezhnaya itself stays on its own level: the houses 34 to 41 look straight at it.
    street=np.interp(x,[861.,900.,947.,1000.,1050.,1140.],[-86.,-92.2,-101.7,-114.7,-127.,-149.])
    k=np.minimum.reduce([(x-887.)/39.,(z-street-9.)/33.,(z+119.)/33.,(89.-z)/36.,
                         (1146.-(x+.241*z))/34.])
    level=-23.574+.00226*(1019.-x)+.00313*np.maximum(z+18.,0)
    slope=np.maximum(0,-z-67.)*.075+np.maximum(0,z-26.)*.037
    blend(level+slope+.137*np.cos((x-910)*.069)+.157*np.sin(z*.145),k)
    # Set the broader valley before tracing the narrow bed on the two-metre grid.
    z1,x1=(np.array(region[0].start)*2,np.array(region[1].start)*2)
    raw=bed[z1:z1+2*x.shape[0],x1:x1+2*x.shape[1]]
    dist=nd.distance_transform_edt(raw<.384)-nd.distance_transform_edt(raw>=.384)
    d=dist[::2,::2]
    base=Y+np.where(d>=0,np.minimum(1.31,d*.322),np.maximum(-1.2,d*.458))
    blend(base,1.-(d-1.42)/10.21)
    # The public square and the raised terrace of the mosque.
    def pad(cx,cz,rx,rz,a,y,margin):
        u,v=local(x,z,cx,cz,a)
        delta=np.hypot(np.maximum(abs(u)-rx,0.),np.maximum(abs(v)-rz,0.))
        blend(y,1.-delta/margin)
    blend(-23.51,1.-(np.hypot(x-LEOPARD[0],z-LEOPARD[1])-14.26)/8.71)
    pad(1027.9,51.2,6.42,6.97,0.,-22.31,5.87)
    pad(1016.09,-152.,22.2,14.71,-.263,-17.283,6.81)
    pad(1031.5,-160.481,12.91,12.73,.29,-17.283,5.64)
    pad(1008.4,-145.9,9.91,9.666,.29,-17.283,5.33)
    pad(1062.4,-157.01,8.022,8.23,-.261,-17.771,5.38)
    pad(1069.1,-116.,44.2,9.26,-.225,-19.671,7.544)
    # A two-flight stair running through the turfed bank. The flanking ramp
    # spans the same elevation in four long traverses. Keep the stream bed
    # clear, and meet the pavement on the upper side of the terrace.
    u,v=local(x,z,1042.811,-53.56,-.267)
    inside=np.hypot(np.maximum.reduce([-u-5,u-47.,np.zeros_like(u)]),
                    np.maximum.reduce([v+16.,-50.-v,np.zeros_like(v)]))
    grade=np.clip((-v-28.78)/20.12,0.,1.)
    blend(-23.638+3.967*grade,1.-inside/8.54)
    pad(1049.8,-75.12,8.57,6.14,-.267,-23.638,2.025)
    # Each traverse climbs toward the landing at its far end. Leave headroom
    # beneath the timber joists and do not cut across the next landing.
    for i in range(4):
        s=np.clip((u-3.23)/42.4,0.,1.)
        t=np.hypot(np.maximum.reduce([2.35-u,u-47.,np.zeros_like(u)]),
                   np.maximum(np.abs(v+28.78+i*6.70667)-1.9,0))
        deck=-23.638+.99175*(i+(1.-s if i%2 else s))-.34
        blend(np.minimum(h,deck),1.-t/1.94)
    # Retain gentle drainage on the five-arm roundabout without letting
    # a single DEM texel tip the traffic island sideways.
    rad=np.hypot(x-1203.4,z+176.9)
    blend(-20.773-.0033*(x-1203.4)-.0083*(z+176.9),1.-(rad-15.3)/10.88)
    # The timber crossing has two abutments and a gap where the stream passes.
    for cx,cz,a,y in [(1042.811,-53.56,-.267,-23.601),
                      (954.5,20.8,-.84,-23.34),(1008.,-41.,-1.107,-23.601),
                      (930.,48.,-.755,-23.296)]:
        u,v=local(x,z,cx,cz,a)
        radial=np.hypot(np.maximum(abs(u)-3.4,0.),abs(abs(v)-7.035))
        blend(y,1.-(radial-1.608)/3.004)

def planting(trees,x0,z0,stone,paved,bm,wm):
    x,z=trees[:,:2].T
    remove=((x>902)&(x<1168)&(z>-115)&(z<73)&(x+z*.222<1141))
    remove|=((x>989)&(x<1073)&(z>-179)&(z<-106))
    more=[]
    rng=np.random.default_rng(10843)
    def add(x,z,kind,size,force=False):
        i,j=int(z-z0),int(x-x0)
        if max(paved[i,j],bm[i,j],wm[i,j])>.16:return
        if not force and stone[i,j]>.21:return
        if any((x-a)**2+(z-b)**2<6.72 for a,b,*_ in more):return
        more.append((x,z,kind,size))
    # Frame the minaret from the park without closing the central sight line.
    for x,z in [(1000,-133.6),(994,-136),(1034,-137.4),(1044,-140.6),
                (1050,-144.12),(1058,-140.),(1070,-142.99)]:
        add(x,z,2,rng.uniform(.51,.722),True)
    for i in range(10):
        add(948.+7.86*i,-85.-i*1.155,0,rng.uniform(.662,.86))
        add(992.+i*4.76,-46.5+i*.214,3 if i%4==0 else 0,rng.uniform(.317,.49))
    # Birch and spruce framing the sloping bank. Smaller groups around the
    # play court and on the approach to the upper parking terrace.
    for j in range(9):
        add(949.+j*8.14,-107.78-j*1.95,2 if j in (2,4,8) else 0,rng.uniform(.39,.694))
    for j in range(13):
        add(1084.+j*4.44,-147.78-j*.99,2 if j%3==0 else 0,rng.uniform(.486,.734))
    for j in range(8):
        add(1063.84+j*4.314,-74-j*.635,0,rng.uniform(.349,.562))
    for x,z in [(1025,-73),(1021,-74.7),(1017,-78),(1052,-91),(1074,-70),
                (1006,5),(1003,11),(1007,13),(1061,18),(1055,15),(1050,17)]:
        add(x,z,2,rng.uniform(.379,.445))
    for j in range(12):
        add(935+j*7.44,35+j*.217,rng.choice([2,4,0]),rng.uniform(.355,.683))
    for i in range(11):
        add(1124.+i*2.35,28.2-i*8.46,2 if i%3==0 else 3,rng.uniform(.674,1.023))
    for i in range(24):
        add(rng.uniform(1070,1124),rng.uniform(-49.6,31.1),rng.choice([0,5,4,7]),rng.uniform(.37,.728))
    for _ in range(57):
        add(rng.uniform(913,985),rng.uniform(-55,18),rng.choice([0,0,4,6,7]),rng.uniform(.394,.924))
    for x,z in [(1005.61,-22.),(1010.,-2.4),(1047.53,7.92),(1060.4,-29.6),(1042.73,37.36)]:
        add(x,z,2,rng.uniform(.44,.872))
    return np.vstack([trees[~remove],more])
