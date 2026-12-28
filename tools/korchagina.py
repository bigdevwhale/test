"""Korchagina street: car wash at the corner of Leningradskaya, rows of garages,
the store sheds and the yards of nos. 1 and 2.

Seen from the ground: the corner, panorama of 25 May 2025 with the car at
1144.4,17.2 (car wash, end of the first garage row, bushes on the right), and
the east side of the three-storey building at 1453,93, April 2026, from
1469.5,84.9. No street panorama exists between them. Outlines, roof colours,
lanes, cars and thickets there follow the undated Yandex satellite picture;
walls, doors and heights (from the length of the shadows) are estimates.
In every rect local z faces the front and local x runs to the viewer's right.
"""
import math
import numpy as np
from profsoyuz_homes import Lane
from agadullina import _inside

ROAD = Lane([(1146.3,18.2),(1229.6,36.7),(1282.6,71.),(1290.7,76.2),(1335.7,84.6),(1372.4,95.7),(1440.6,102.)],1153)
ROAD.lead = 3.
ROAD.verge_width = 5.
A = .79


def _grid(side, xs, y, w, h, kind="window", *more):
    return [[side,x,y,w,h,kind,*more] for x in xs]


GREY = [.4,"85807a"]
SITES = {
    377580785: [dict(rect=[1168.1,-1.3,13.6,8.7,1.8],eaves=2.9,wall="d9dad7",fabric="siding_wall",roof="flat",top="c9ccd0",coping="2b62b4",socle=[.2,"8d8a83"],wash=1,
        panels=[[s,x,.1,.34,2.8,.05,"2b62b4"] for s,x in ((0,-6.6),(0,6.6),(1,-4.15),(1,4.15),(0,2.4))],
        open=_grid(1,(-2.4,2.6),1.45,.95,.6)+_grid(0,(3.6,5.2),1.45,1.,.6)+[[3,0.,.1,3.2,2.5,"gate","2b62b4"],[2,-3.4,.1,3.,2.5,"gate","2b62b4"],[2,1.6,.1,3.,2.5,"gate","2b62b4"]])],
    377580533: [dict(rect=[1346.6,101.5,18.2,12.8,1.8],eaves=5.9,wall="d6cdb9",fabric="plaster",roof="hip",rise=2.5,top="3a74b6",socle=GREY,aerial=1,
        open=[w for y in (1.2,4.) for w in _grid(0,(-6.6,-2.2,2.2,6.6),y,1.6,1.45)+_grid(2,(-6.6,-2.2,2.2,6.6),y,1.6,1.45)+_grid(1,(-3.4,3.4),y,1.5,1.45)+_grid(3,(-3.4,3.4) if y>2 else (-3.6,),y,1.5,1.45)]+[[3,2.2,.25,1.1,2.1,"door","5b4338"]])],
    377580534: [dict(rect=[1403.4,71.6,73.2,23.2,3.2],eaves=4.9,wall="b8b2a6",fabric="brickw",roof="gable",rise=2.1,top="b6c1c8",socle=GREY,aerial=1,
        open=_grid(2,(-30.,-24.,-18.,-6.,0.,6.,18.,24.,30.),2.2,2.4,1.3)+_grid(0,(-30.,-18.,-6.,6.,18.,30.),2.2,2.4,1.3)+[[2,-12.,.1,3.6,3.6,"gate","5a6a72"],[2,12.,.1,3.6,3.6,"gate","5a6a72"]]),
        dict(rect=[1357.4,68.9,18.6,23.2,3.2],eaves=4.7,wall="a88f7c",fabric="brickw",roof="gable",rise=2.,top="6f6a63",socle=GREY,aerial=1,
        open=_grid(2,(-5.4,5.4),2.,2.,1.3)+[[2,0.,.1,3.4,3.4,"gate","4f5d58"]]+_grid(1,(-5.,5.),2.,2.,1.3))],
    # Three floors: pale slabs between the windows, brick below them.
    377580535: [dict(rect=[1453.,95.2,23.,12.8,1.6],eaves=10.3,wall="a3958a",fabric="brickw",roof="hip",rise=2.2,top="2e7d72",socle=[.5,"8c877e"],verge="d9d8d3",
        panels=[[s,x,.3,1.75,10.,.12,"cfccc4","concrete_panel"] for s in (0,2) for x in (-10.6,-6.4,-2.2,2.2,6.4,10.6)],
        open=[w for y in (1.35,4.6,7.75) for s in (0,2) for w in _grid(s,(-8.5,-4.3,0.,4.3,8.5),y,2.1,1.65)]+_grid(3,(0.,),7.75,1.6,1.6)),
        dict(rect=[1455.4,79.1,8.4,9.,1.6],eaves=3.3,wall="96493a",fabric="brickw",roof="gable",rise=1.8,top="5c6466",socle=GREY,open=[]),
        dict(rect=[1463.8,100.5,8.6,5.6,-1.54],eaves=2.5,wall="b9aa9c",fabric="brickw",roof="flat",top="5b5552",socle=[.1,"85807a"],open=[[0,-2.1,.05,3.,2.1,"gate","2a2726"],[0,2.1,.05,3.,2.1,"gate","8a4a35"]])],
    377580537: [dict(rect=[1454.5,131.,37.,15.6,1.6],eaves=6.,wall="b9b7ae",fabric="siding_wall",roof="gable",rise=2.4,top="2f625f",socle=GREY,aerial=1,open=_grid(0,(-14.,-7.,7.,14.),2.6,2.4,1.2)+[[0,0.,.1,4.,4.2,"gate","4b6a66"]]),
        dict(rect=[1429.2,114.,33.6,9.4,3.17],eaves=4.6,wall="c6c5bd",fabric="siding_wall",roof="shed",top="c8cbc6",socle=GREY,aerial=1,open=[[2,x,.1,3.6,3.4,"gate","7d8a8c"] for x in (-12.,-4.,4.,12.)]),
        dict(rect=[1425.8,136.5,26.6,14.4,.13],eaves=4.4,wall="cfd2d2",fabric="siding_wall",roof="gable",rise=2.4,top="d3dade",socle=GREY,aerial=1,open=[[0,0.,.1,4.,3.8,"gate","6b7a80"]]+_grid(0,(-9.,9.),1.8,2.,1.2))],
}
# Sheds that are missing on the map; they come with the first house.
SHEDS = [dict(rect=[1252.7,67.6,57.,10.6,A+math.pi],eaves=3.4,wall="ab9a88",fabric="brickw",roof="gable",rise=2.2,top="77746c",socle=GREY,aerial=1,
              open=[[0,x,.05,2.8,2.6,"gate",c] for x,c in ((-22.,"5c5148"),(-9.,"4f5b5a"),(5.,"6b4a3b"),(19.,"5c5148"))]+_grid(0,(-15.5,-2.,12.,25.5),1.7,1.3,.8)),
         dict(rect=[1279.6,97.,10.,12.6,A],eaves=3.4,wall="a2907f",fabric="brickw",roof="flat",top="57504b",socle=GREY,aerial=1,open=[[1,0.,.05,2.8,2.5,"gate","5c5148"]]),
         dict(rect=[1269.2,105.4,6.2,5.2,A],eaves=2.5,wall="b7b3a8",fabric="siding_wall",roof="shed",top="4b4390",socle=[.1,"85807a"],aerial=1,open=[])]
SITES[377580785] += SHEDS

# Garage rows: middle line, depth, width of a bay, side of the doors as seen
# along the line (1 right, -1 left).
ROWS = [(((1181.4,16.),(1203.,18.),(1223.8,23.1),(1248.,32.7),(1272.2,43.),(1287.8,49.1)),6.6,4.2,-1),
        (((1189.,-6.3),(1210.,.7),(1234.2,9.3),(1258.4,19.7),(1293.,32.7)),7.2,4.3,1),
        (((1191.,-13.4),(1210.,-7.8),(1232.,.4),(1258.,10.),(1295.,24.6)),4.8,3.9,-1),
        (((1300.,34.6),(1342.6,48.8)),7.6,4.3,1),(((1294.7,54.),(1335.,66.4)),6.2,4.2,-1),(((1303.4,26.6),(1341.,36.6)),4.4,4.,-1)]
ROOFS = ["8a8780","77706a","8f8d89","6f6760","7d7a75","85776c","9a9994","716c69"]
WALLS = ["a98b78","b7a999","98786a","c2bbae","8f8178","ad9c8a","94705f"]
DOORS = ["5d4a3f","4c5a5c","7a4432","5b6466","3f4a3f","6d5a4a","78716a","46536a"]


def _rows():
    rng = np.random.default_rng(1153)
    out = []
    for i,(line,depth,bay,side) in enumerate(ROWS):
        for a,b in zip(line,line[1:]):
            length = math.dist(a,b)
            n = max(1,round(length/bay))
            u = ((b[0]-a[0])/length,(b[1]-a[1])/length)
            turn = math.atan2(u[1],u[0])
            for k in range(n):
                t = (k+.5)*length/n
                x,z = a[0]+u[0]*t,a[1]+u[1]*t
                blue = i==1 and 1252.<x<1262.
                h = round(2.65+.16*float(rng.random()),2)
                angle = turn if side>0 else turn-math.pi
                out.append(([round(x,2),round(z,2),round(length/n+.03,2),depth,round(angle,4)],h,str(rng.choice(WALLS)),"brickw",str(rng.choice(DOORS)),
                            "2f68b4" if blue else str(rng.choice(ROOFS)),"flat",1))
    return out


ROAD.boxes_world = _rows()
# Concrete fence south of the carriageway, seen from above as a pale line.
ROAD.lines = [([(1177.5,37.),(1200.,42.5),(1224.5,48.5),(1225.,60.5),(1246.,79.),(1268.,98.)],"stone",2.,"a9a59b","97938a",3.1)]
YARDS = [
    ([(1156.,8.),(1178.,-24.),(1190.,-24.),(1186.,-9.),(1181.,8.),(1179.,24.),(1160.,24.)],("dirt",.8)),
    ([(1182.,-2.),(1212.,5.),(1240.,15.),(1296.,37.),(1290.,47.),(1246.,28.),(1224.,18.6),(1204.,13.4),(1180.,11.4)],("dirt",.84)),
    ([(1297.,39.),(1345.,54.),(1343.,68.),(1334.,63.),(1296.,50.)],("dirt",.82)),
    ([(1289.,33.),(1297.,33.),(1297.,60.),(1289.,60.)],("dirt",.8)),
    ([(1286.,62.),(1300.,60.),(1338.,72.),(1336.,96.),(1318.,103.),(1300.,112.),(1287.,98.)],("dirt",.78)),
    ([(1358.,84.),(1440.,88.),(1441.,107.),(1411.,107.),(1409.,140.),(1390.,136.),(1356.,112.)],("dirt",.74)),
]
# Along the right side of the entrance stands a dense thicket: willow, maple,
# bird cherry. Its edge follows the panorama, its depth the satellite picture.
_G = np.random.default_rng(11531)
THICKET = [(1152.,36.,4,1.05),(1155.4,40.,10,1.1),(1158.6,34.6,9,1.5),(1162.6,31.8,9,1.45),(1161.6,36.4,10,1.1),(1166.4,31.4,9,1.4),(1170.2,31.6,9,1.45),(1173.6,33.,10,.9),
           (1177.4,34.2,9,1.4),(1181.6,36.,9,1.45),(1185.4,37.6,10,.85),(1189.6,39.6,9,1.4),(1154.6,33.,9,1.3),(1157.6,44.6,4,1.),(1172.,43.,10,1.1),(1163.6,42.6,4,1.1),
           (1171.,35.,4,.7),(1178.,38.6,8,.95),(1163.5,38.5,8,1.02),(1168.,46.,4,.95),(1185.5,41.5,9,1.25),(1192.,43.6,4,.7),(1198.,46.,9,1.3),(1204.,49.,8,.78),
           (1211.,50.4,9,1.2),(1217.6,52.5,4,.62),(1160.,46.5,4,.86),(1186.,50.,8,.9),(1195.,54.5,4,.8),(1204.,58.,9,1.3),(1214.,60.5,8,.8),(1181.,46.,7,1.3),(1174.5,41.5,9,1.3),(1167.,34.,7,1.05)]
ROAD.plants_world = [*THICKET]
for q in ((1206.,-30.),(1222.,-24.),(1236.,-18.),(1249.,-10.),(1263.,-5.),(1277.,1.),(1291.,8.),(1303.,13.),(1316.,15.),(1330.,20.),(1212.,-18.),(1228.,-13.),(1284.,-8.),(1311.,3.)):
    ROAD.plants_world.append((q[0]+float(_G.uniform(-1.5,1.5)),q[1]+float(_G.uniform(-1.5,1.5)),int(_G.choice([4,0,3,8])),round(float(_G.uniform(.75,1.)),2)))
CARS = [(1304.6,43.4,.95,.3),(1314.4,46.6,.95,.3),(1330.8,51.6,.95,.3),(1333.6,58.4,.3,-.95),(1329.,94.5,.9,-.44),(1180.4,2.6,.9,.42),(1184.6,8.2,-.95,-.3),(1282.4,33.6,.93,.36)]


def _solid_rects():
    return [v["rect"] for g in SITES.values() for v in g]


ROAD.outlines = lambda: {i:(r,{}) for i,r in enumerate(_solid_rects())}


def _open(points):
    """Bare yards, lanes between the garages and the buildings themselves."""
    q = np.asarray(points,float)
    out = np.zeros(len(q),bool)
    for poly,_ in YARDS:
        out |= _inside(q,poly)
    for x,z,w,d,a in _solid_rects():
        dx,dz = q[:,0]-x,q[:,1]-z
        out |= (abs(dx*math.cos(a)+dz*math.sin(a))<w*.5+1.8)&(abs(dz*math.cos(a)-dx*math.sin(a))<d*.5+1.8)
    return out


ROAD._open = _open
ROAD._gardens = lambda: []  # only what the pictures show


def settle(bl, hgt, x0, z0, step, ht):
    """Level floors; every volume at the height of the ground in front of it."""
    nz,nx = hgt.shape
    left = set(SITES)
    for b in bl:
        if b["id"] not in SITES:continue
        left.discard(b["id"])
        group = [dict(v) for v in SITES[b["id"]]]
        for v in group:
            x,z,w,d,a = v["rect"]
            f = [ht(x-(d*.5+1.5)*math.sin(a)+u*w*math.cos(a),z+(d*.5+1.5)*math.cos(a)+u*w*math.sin(a)) for u in (-.4,0.,.4)]
            y = v["y"] = round(float(np.mean(f)),2)
            r = math.hypot(w,d)*.5+7
            i0,i1 = max(int((x-r-x0)/step),0),min(int((x+r-x0)/step)+2,nx)
            j0,j1 = max(int((z-r-z0)/step),0),min(int((z+r-z0)/step)+2,nz)
            gz,gx = np.mgrid[j0:j1,i0:i1]*step
            dx,dz = gx+x0-x,gz+z0-z
            c,s = math.cos(a),math.sin(a)
            o = np.hypot(np.maximum(abs(dx*c+dz*s)-w*.5,0),np.maximum(abs(dz*c-dx*s)-d*.5,0))
            k = np.clip(1-(o-1.2)/4.6,0,1)
            axis = ROAD._path(0.).query(np.stack((gx+x0,gz+z0),-1))[0]
            k = k*k*(3-2*k)*np.clip((axis-4.)/3.,0,1)
            hgt[j0:j1,i0:i1] += (y-hgt[j0:j1,i0:i1])*k
        b["agd"] = group
        b["y"] = group[0]["y"]
        b["rect"],b["poly"] = list(group[0]["rect"]),[]
        b["roof"] = group[0]["top"]
        b["lv"] = {377580535:3,377580533:2}.get(b["id"],1)
    if left:raise ValueError(("Outlines missing",sorted(left)))


def trees(tr, ht, *rest):
    """After the yards of Agadullina, new trees at the end."""
    k = (tr[:,0]>1140)&(tr[:,0]<1480)&(tr[:,2]>-40)&(tr[:,2]<170)
    tr[k,1] = ht(tr[k,0],tr[k,2])-.12
    return ROAD.trees(tr,ht,*rest)


def verge(rows, clear, near, height):
    return [p if len(p)==6 else (p[0],height(complex(p[0],p[1]))-.122,*p[1:]) for p in ROAD.verge(rows,clear,near)]


def park(stalls):
    stalls.extend(list(c) for c in CARS)


def furniture():
    f = ROAD.furniture()
    f["extra"] = []
    f["pole"] = [1158.8,13.7]
    return dict(korchagina=f)


def surfaces(paved, stone, dirt, x0, z0):
    from PIL import Image,ImageDraw
    layer = dict(paved=paved,stone=stone,dirt=dirt)
    for poly,(name,value) in YARDS:
        xs,zs = [p[0] for p in poly],[p[1] for p in poly]
        i0,i1,j0,j1 = int(min(xs)-x0)-3,int(max(xs)-x0)+4,int(min(zs)-z0)-3,int(max(zs)-z0)+4
        im = Image.new("L",((i1-i0)*4,(j1-j0)*4))
        ImageDraw.Draw(im).polygon([((x-x0-i0)*4,(z-z0-j0)*4) for x,z in poly],fill=255)
        k = np.asarray(im.resize((i1-i0,j1-j0),Image.BOX),float)/255.
        cut = np.s_[j0:j1,i0:i1]
        zz,xx = np.mgrid[cut]
        k = k*(1-np.clip(paved[cut]*1.6,0,1))
        value = value-.12*(.5+.5*np.sin(xx*.21+zz*.13)*np.sin(zz*.17-xx*.07))
        for key,m in layer.items():
            if key!=name:m[cut] *= 1-k
        layer[name][cut] = np.maximum(layer[name][cut],k*value)
