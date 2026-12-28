"""The asphalt square round the clock "Vremya" and three corners of Shkolnaya.

Outline of the asphalt: undated Yandex satellite picture. Panoramas of
25 May 2025 at 1188.8,-173.8, 1213.6,-179.9, 1171.8,-165.9, 1188.6,-129.9
(the square), 921.3,-332.2 and 866.2,-305.1 (Komsomolskaya), 1060.9,-402.8 and
1088.7,-417.4 (Promyslovaya), 1169.2,-459.4 (Pobedy lane).
"""
import math
import numpy as np

CENTRE,ISLAND = (1203.4,-176.9),5.6
DRIVE_KERB = [(1195.,-98.3),(1197.5,-108.),(1200.8,-120.),(1204.2,-127.),(1208.3,-131.),(1215.,-133.3),(1223.3,-133.9),(1232.5,-134.4)]
# Clockwise from the crossing at the west end. The buildings stay outside.
SQUARE = [(1150.,-155.),(1159.6,-165.5),(1163.,-167.),(1158.,-186.),(1160.6,-206.),(1159.5,-213.),(1166.,-219.5),
          (1174.,-214.),(1181.,-211.),(1196.5,-206.6),(1203.,-208.),(1207.,-213.),(1212.5,-213.),(1217.,-206.),(1221.,-201.5),
          (1240.,-194.4),(1249.,-198.),(1250.,-186.),(1247.,-176.),(1246.,-164.),(1240.,-157.),(1238.,-151.),(1226.,-154.6),
          (1212.,-156.6),(1204.,-155.2),(1199.4,-151.),(1198.,-146.),(1185.,-146.),(1184.6,-151.5),(1180.,-156.6),(1166.,-157.)]
# Lawns that begin behind a kerb.
KERBS = [[(1166.,-157.),(1173.,-157.4),(1180.,-156.6),(1183.4,-154.4),(1184.6,-151.5)],
         [tuple(p) for p in DRIVE_KERB],
         [(1199.4,-151.),(1201.2,-153.6),(1204.,-155.2),(1208.,-156.4),(1212.,-156.6),(1219.,-155.9),(1226.,-154.6)]]
# Open lawns at the corners, without the tall trees of the generated planting.
OPEN = [[(1064.,-401.),(1070.,-404.),(1092.,-364.),(1079.,-368.),(1068.,-386.)],
        [(1112.,-411.),(1079.,-400.),(1085.,-418.),(1100.,-420.)],
        [(1186.,-158.),(1230.,-157.),(1248.,-160.),(1262.,-156.),(1266.,-133.),(1262.,-100.),(1225.,-78.),(1179.,-78.)],
        [(1143.,-152.),(1166.,-157.),(1186.,-158.),(1184.,-118.),(1167.,-62.),(1152.,-62.),(1143.,-100.)]]
# Fastigiate poplars west of the street to the lake: five tall ones at the
# corner on the panoramas 1171.8,-165.9 and 1188.6,-129.9, the lower rest of
# the row on the satellite picture.
POPLAR = 10.5
POPLARS = [(1182.6,-144.4,1.36),(1181.7,-141.4,1.42),(1180.7,-137.6,1.34),(1179.2,-131.5,1.38),(1177.6,-125.6,1.27),(1175.9,-119.8,1.2),
           (1174.4,-114.,1.05),(1172.9,-108.6,1.),(1171.4,-103.2,.96),(1170.,-97.8,1.),(1168.3,-92.,.9),(1166.7,-86.4,.95),(1165.2,-80.6,.88),(1163.6,-75.,.9)]
# The crowns touch each other and reach the lawn: more columns between the tall
# ones and low young ones at their feet.
POPLARS += [((a[0]+b[0])*.5-.5,(a[1]+b[1])*.5,round((a[2]+b[2])*.46,2)) for a,b in zip(POPLARS,POPLARS[1:])]
POPLARS += [(x+dx,z+dz,round(.42+.12*s,2)) for x,z,s in POPLARS for dx,dz in ((1.15,.5),(-.9,-.75))]
# Forecourt drive on the south lawn with its rounded corner, and the trodden
# walks from the crossing (satellite picture; the corner also on the panorama).
DRIVE = [(1188.3,-79.),(1195.,-98.3),(1197.5,-108.),(1200.8,-120.),(1204.2,-127.),(1208.3,-131.),(1215.,-133.3),(1223.3,-133.9),(1232.5,-134.4),(1240.,-138.4),
         (1246.,-145.),(1251.,-143.4),(1245.,-135.4),(1238.,-131.),(1232.5,-129.6),(1223.3,-126.7),(1218.3,-123.3),(1214.2,-116.7),(1210.8,-108.3),(1208.3,-101.7),(1205.8,-88.),(1204.,-79.)]
WALKS = [([(1199.,-148.4),(1195.8,-141.7),(1191.7,-128.),(1185.8,-108.),(1180.,-88.),(1177.5,-77.)],2.),
         ([(1199.,-148.4),(1203.4,-151.4),(1210.,-153.2),(1220.,-152.2),(1230.,-148.6),(1240.,-144.8)],1.8)]
# Low railings between the kerb and the walk, and street lamps with one or two
# bent arms: x, z, bearing of the arm in degrees, arms.
RAILS = [[(1200.6,-151.4),(1204.4,-154.),(1212.,-155.4),(1219.,-154.8),(1226.,-153.4),(1233.,-150.6),(1238.6,-148.2)],
         [(1183.8,-150.8),(1182.5,-153.4),(1179.6,-155.4),(1174.,-156.2)]]
LAMPS = [(1179.4,-154.6,20.,1),(1202.4,-152.,-40.,1),(1256.2,-154.,-10.,2),(1140.4,-143.2,-15.,1),(1179.3,-213.4,215.,1),(1219.6,-209.6,215.,1),(1247.8,-187.6,250.,1)]
# The apple tree that stood inside the outline of Naberezhnaya 12.
STRAY = (1278.,-191.5)
# Zebra crossings: centre, direction of travel, width of the carriageway.
# Three on the satellite picture, two of them and the fourth on the panoramas
# 1188.6,-129.9 and 1192.1,-188.4.
CROSSINGS = [(1156.5,-156.7,.94,-.34,8.8),(1192.2,-148.5,.296,-.955,10.5),(1244.2,-150.6,.853,.522,7.9),(1171.1,-213.7,-.53,-.848,11.)]
# x, z, kind, size. 2 spruce, 4 maple, 5 rowan, 6 apple, 7 lilac, 9 hazel.
TREES = [
    # The spruce at the gate of Komsomolskaya 13.
    (887.7,-306.9,2,.62),
    # Dense young maples and shrubs along Shkolnaya behind Komsomolskaya 13.
    (876.48,-300.33,4,0.66),(872.99,-299.48,4,0.72),(868.15,-292.37,4,0.7),(864.49,-290.76,6,1.0),(860.64,-288.39,4,0.74),(880.32,-301.8,9,1.1),(855.94,-286.61,6,0.95),
    # The tall shrub at Promyslovaya 14 and the garden on the other corner.
    (1061.7,-395.9,9,1.5),(1057.2,-394.4,9,1.),(1068.8,-395.,7,.42),(1091.73,-407.92,9,1.35),(1089.13,-405.96,7,0.95),(1094.51,-409.52,7,0.8),(1099.07,-409.78,6,0.7),
    # Garden shrubs of Pobedy 8.
    (1175.99,-450.26,9,0.6),(1173.03,-448.98,9,0.62),(1180.19,-451.8,7,0.6),(1183.9,-441.57,6,0.85),(1176.3,-440.69,6,0.7),
]
WHITE_KERB,GREY_KERB = "e6e3da","a5a299"


def inside(poly, x, z, slack=0.):
    odd = False
    for (a,b),(c,d) in zip(poly,poly[1:]+poly[:1]):
        if (b>z)!=(d>z) and x<a+(c-a)*(z-b)/(d-b):
            odd = not odd
        if slack:
            t = min(1.,max(0.,((x-a)*(c-a)+(z-b)*(d-b))/((c-a)**2+(d-b)**2)))
            if math.hypot(x-a-(c-a)*t,z-b-(d-b)*t)<slack:
                return True
    return odd


def surfaces(paved, stone, dirt, x0, z0):
    from PIL import Image,ImageDraw
    n = 4
    i0,i1,j0,j1 = int(1146-x0),int(1254-x0),int(-224-z0),int(-142-z0)
    im = Image.new("L",((i1-i0)*n,(j1-j0)*n))
    pen = ImageDraw.Draw(im)
    pen.polygon([((x-x0-i0)*n,(z-z0-j0)*n) for x,z in SQUARE],fill=255)
    a,b,r = (CENTRE[0]-x0-i0)*n,(CENTRE[1]-z0-j0)*n,ISLAND*n
    pen.ellipse((a-r-3*n,b-r-3*n,a+r+3*n,b+r+3*n),fill=255)
    k = np.asarray(im.resize((i1-i0,j1-j0),Image.BOX),float)/255.
    hole = Image.new("L",im.size)
    ImageDraw.Draw(hole).ellipse((a-r,b-r,a+r,b+r),fill=255)
    h = np.asarray(hole.resize((i1-i0,j1-j0),Image.BOX),float)/255.
    cut = np.s_[j0:j1,i0:i1]
    paved[cut] = np.maximum(paved[cut],k)*(1-h)
    for m in (stone,dirt):
        m[cut] *= 1-np.maximum(k,h)
    _south_lawn(paved,stone,dirt,x0,z0)
    # Sandy ground under the legs of the clock.
    zz,xx = np.mgrid[cut]
    away = np.hypot(xx+x0+.5-CENTRE[0],zz+z0+.5-CENTRE[1])
    dirt[cut] = np.maximum(dirt[cut],np.clip(2.3-away,0,1)*.8)


def _south_lawn(paved, stone, dirt, x0, z0):
    from PIL import Image,ImageDraw
    n = 4
    i0,i1,j0,j1 = int(1160-x0),int(1262-x0),int(-160-z0),int(-72-z0)
    cut = np.s_[j0:j1,i0:i1]
    def drawn(paint):
        im = Image.new("L",((i1-i0)*n,(j1-j0)*n))
        paint(ImageDraw.Draw(im),lambda q:((q[0]-x0-i0)*n,(q[1]-z0-j0)*n))
        return np.asarray(im.resize((i1-i0,j1-j0),Image.BOX),float)/255.
    k = drawn(lambda pen,at:pen.polygon([at(q) for q in DRIVE],fill=255))
    def walks(pen,at):
        for line,w in WALKS:
            pen.line([at(q) for q in line],fill=255,width=round(w*n),joint="curve")
    # The generated footway gives way to the walks of the photograph.
    zz,xx = np.mgrid[cut]
    old = np.array([[inside(OPEN[2],x+x0+.5,z+z0+.5) for x in range(i0,i1)] for z in range(j0,j1)])&(paved[cut]<.5)
    stone[cut] *= ~old
    w = drawn(walks)*(1-k)*(paved[cut]<.5)
    paved[cut] = np.maximum(paved[cut],k)
    for m in (stone,dirt):
        m[cut] *= 1-k
    dirt[cut] = np.maximum(dirt[cut],w)


def free(x, z):
    """No generated lamp on the open asphalt, nor beside those of the photographs."""
    return not inside(SQUARE,x,z) and all(math.hypot(x-q[0],z-q[1])>17. for q in LAMPS) and math.hypot(x-1191.1,z+129.2)>1.


def _apart(x, z, p, q):
    (a,b),(c,d) = p,q
    t = min(1.,max(0.,((x-a)*(c-a)+(z-b)*(d-b))/((c-a)**2+(d-b)**2)))
    return math.hypot(x-a-(c-a)*t,z-b-(d-b)*t)


def crossings():
    return [(complex(x,z),complex(u,v)/abs(complex(u,v)),w) for x,z,u,v,w in CROSSINGS]


def kerbless(q):
    """Old kerbs of the ring road inside the square."""
    x,z = q.real,q.imag
    return math.hypot(x-CENTRE[0],z-CENTRE[1])<19. and z<-146. or 1150<x<1250 and -222<z<-146 and inside(SQUARE,x,z) \
        or any(_apart(x,z,p,q)<2.4 for row in KERBS for p,q in zip(row,row[1:]))


def trees(tr, ht, way, bm, x0, z0):
    """Rows keep their place. New ones go to the end."""
    rng = np.random.default_rng(1200)
    moved = 0
    for i in np.flatnonzero((tr[:,0]>1050)&(tr[:,0]<1280)&(tr[:,2]>-424)&(tr[:,2]<-62)):
        x,z = float(tr[i,0]),float(tr[i,2])
        if inside(SQUARE,x,z,1.5) or any(inside(p,x,z) for p in OPEN) and tr[i,3] in (0,1,2,3,4,5) or any(inside(p,x,z) for p in OPEN[2:]) or math.hypot(x-STRAY[0],z-STRAY[1])<1.:
            u,v = _garden(rng,x,z,lambda u,v:way[int(v-z0),int(u-x0)]<.12 and bm[int(v-z0)-3:int(v-z0)+4,int(u-x0)-3:int(u-x0)+4].max()<.1
                          and np.hypot(tr[:,0]-u,tr[:,2]-v).min()>3.)
            tr[i,0],tr[i,2],tr[i,1] = u,v,float(ht(u,v))-.12
            moved += 1
    rows = [(x,float(ht(x,z))-.1,z,k,size,rng.uniform(0,6.283)) for x,z,k,size in TREES+[(x,z,POPLAR,s) for x,z,s in POPLARS]]
    print("Vremya square:",moved,"trees moved,",len(rows),"planted",flush=True)
    return np.vstack((tr,np.array(rows))).astype("<f4")


def _garden(rng, x, z, clear):
    for attempt in range(9000):
        r = 16.+attempt*.01
        u,v = x+rng.uniform(-r,r),z+rng.uniform(-r,r)
        if inside(SQUARE,u,v,5.) or any(inside(p,u,v,1.5) for p in OPEN):continue
        if any(math.hypot(u-t[0],v-t[1])<2.6 for t in TREES+POPLARS):continue
        if inside(DRIVE,u,v,3.) or any(_apart(u,v,p,q)<3. for line,_ in WALKS for p,q in zip(line,line[1:])):continue
        if clear(u,v):return u,v
    raise ValueError(("no garden for a tree",x,z))


def verge(rows, clear, near, height):
    """The same for the trees of the roadsides."""
    rng = np.random.default_rng(1201)
    out,moved = [],0
    for p in rows:
        x,z = p[0],p[2]
        if 1050<x<1266 and -424<z<-62 and (inside(SQUARE,x,z,1.5) or any(inside(q,x,z) for q in OPEN)):
            u,v = _garden(rng,x,z,lambda u,v:clear(complex(u,v)) and near((u,v))>3. and all(math.hypot(u-q[0],v-q[2])>3. for q in out))
            p = (u,height(complex(u,v))-.122,v,*p[3:])
            moved += 1
        out.append(p)
    print("Vremya square:",moved,"roadside trees moved",flush=True)
    return out


def furniture():
    return dict(centre=list(CENTRE),island=ISLAND,kerbs=[[list(p) for p in row] for row in KERBS],white=WHITE_KERB,grey=GREY_KERB,
                rails=[[list(p) for p in row] for row in RAILS],lamps=[list(q) for q in LAMPS])
