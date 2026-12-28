"""Storeys, outlines and entrance walks around Stepnaya, south of the tile.

The two buildings on the north side of the district line have their own
entries in photo_avenues. The plan measurements and field comparisons are
listed in docs/stepnaya.md. No network files are loaded by the game.
"""
from math import atan2, cos, hypot, pi, sin

import numpy as np
from streetscape import outline, pairs

# House id, label, floors and roof colour.
# +depth is the view from the street on all the yellow and teal blocks.
SITES = {
    28998581: ("S1", 5, "655e61"),
    28998582: ("S3", 5, "675f60"),
    634867195: ("meat", 1, "375340"),
    634867198: ("gem", 1, "375293"),
    31004907: ("lyceum", 3, "a94c4c"),
    298784791: ("gym", 2, "ad5150"),
    28998607: ("U3", 6, "6c6d72"),
    28998606: ("U5", 6, "65676b"),
    28998603: ("S7", 5, "57818b"),
    28998605: ("S9", 6, "477d95"),
    28998602: ("O6", 5, "77747b"),
    28998604: ("O6a", 5, "858285"),
    155027319: ("kiosk", 1, "50535b"),
    28998705: ("S11", 6, "706b6d"),
    28998708: ("S15", 2, "894640"),
    28998707: ("S17", 5, "625861"),
    28999680: ("S19", 5, "5f595e"),
    28999681: ("S19a", 5, "625b5d"),
    354449312: ("S23a", 1, "843338"),
}
DESIGNED = set(SITES)

# The wing of S9 shifts east at the southern end. O6a changes from flats
# to a single storey supermarket. Its long south face follows Lermontova.
_PLAN = {
    "S1": (-1015.93, 1056.91, 130.64, 13.19, -.0068),
    "S3": (-1016.28, 1099.77, 130.49, 13.15, -.0042),
    "lyceum": (-1206.57, 1045.67, 72.62, 53., -.0129),
    "gym": (-1140.12, 1049.04, 32.39, 31.32, -.0129),
    "U3": (-965.34, 1238.16, 46.53, 14.99, -.0249),
    "U5": (-1036.18, 1241.27, 63.68, 12.66, -.0731),
    "S7": (-1054.73, 1300.37, 64.23, 12.56, 1.5392),
    "S9": (-1053.21, 1376.77, 49.54, 17.45, 1.5231),
    "O6": (-942.54, 1336.62, 129.90, 12.56, 1.5303),
    "O6a": (-987.163, 1331.89, 130.35, 38.85, 1.5453),
    "S19": (-1039.78, 1640.42, 104.91, 12.35, 1.518),
    "S19a": (-997.86, 1677.25, 60.39, 12.61, 1.5309),
    "kiosk": (-1052.59, 1435.82, 13.46, 7.72, -.0483),
}
for annex, parent, depth in (("gem","S3",4.43),("meat","S1",3.42)):
    # The two small sales floors are extensions at the eastern ends.
    x, z, width, length, angle = _PLAN[parent]
    dx = (width + depth)*.5
    _PLAN[annex] = (x + cos(angle)*dx, z + sin(angle)*dx, length, depth, angle-pi*.5)

_UNITS = {
    "lyceum": [(-24.71,-26.5), (24.71,-26.5), (24.71,-11.23),
               (16.74,-11.23), (16.74,7.83), (36.31,7.83),
               (36.31,26.5), (17.04,26.5), (17.04,20.11),
               (3.81,20.11), (3.81,24.09), (-3.81,24.09),
               (-3.81,20.11), (-17.04,20.11), (-17.04,26.5),
               (-36.31,26.5), (-36.31,7.83), (-16.74,7.83),
               (-16.74,-11.23), (-24.71,-11.23)],
    "S9": [(-24.77,8.725), (13.81,8.725), (13.81,4.27),
           (24.77,4.27), (24.77,-8.725), (10.59,-8.725),
           (10.59,-4.27), (-24.77,-4.27)],
    "O6a": [(-65.175,10.66), (-65.175,-1.7), (36.14,-1.7),
            (36.14,-19.425), (65.175,-19.425), (65.175,19.425),
            (33.71,19.425), (33.71,10.66)],
}
# Measurements are relative to the centre of each wall, seen from outside.
# S9 doors both use the long part of the eastern wall.
_STAIRS = {
    "S1": (2, (-55.66,-38.33,-24.43,-9.41,5.69,20.17,34.65,52.03)),
    "S3": (2, (-54.31,-37.52,-23.04,-7.98,5.92,20.4,35.46,52.26)),
    "U3": (0, (-.29,)),
    "U5": (0, (-22.6,-7.5,7.6,22.7)),
    "S7": (2, (-24.99,-8.76,7.49,23.72)),
    "S9": (2, (-12.71,7.13)),
    "O6": (0, (-55.85,-41.33,-25.1,-10.,7.39,25.39,39.89,55.)),
    "O6a": (0, (-39.79,-24.69,-7.86,7.81,25.8,39.69)),
    "S11": (2, (-12.17,2.93)),
    "S17": (0, (-21.78,-.31,21.81)),
    "S19": (2, (-45.39,-22.72,-.09,22.05,44.12)),
    "S19a": (2, (-22.32,-.79,21.81)),
}
_LABELS = {
    "gym": "Спортивный корпус лицея № 12",
    "lyceum": "Лицей № 12",
    "S15": "Детский сад № 10",
    "S23a": "Продукты",
    "gem": "Алмаз",
    "meat": "Мясная долина",
}
_sites = {}


def _world(plan, u, v):
    x,z,_,_,angle = plan
    return [x + cos(angle)*u - sin(angle)*v, z + sin(angle)*u + cos(angle)*v]


def revise(buildings, footprints=None):
    _sites.clear()
    for i, b in enumerate(buildings):
        record = SITES.get(b["id"])
        if not record:
            continue
        tag, lv, roof = record
        if tag in _PLAN:
            rect = _PLAN[tag]
            poly = [[round(q,4) for q in _world(rect,*p)] for p in _UNITS.get(tag,())]
            b.update(rect=list(rect),poly=poly)
        x,z,w,d,a = b["rect"]
        b.update(lv=lv,roof=roof,kind="flat" if tag in _STAIRS else "public",
                 bel="step",bel_frame=[x,z,a])
        if tag in _LABELS:
            b["name"] = _LABELS[tag]
        if tag[0] in "SUO":
            b["number"] = tag[1:].replace("a","А")
            b["street"] = {"S":"Степная улица","U":"улица Суворова","O":"улица Кошевого"}[tag[0]]
        elif tag=="kiosk":
            b.update(street="улица Лермонтова",number="16")
        else:
            b.update(street="Степная улица",
                     number={"gem":"3","meat":"1","gym":"2А","lyceum":"2"}[tag])
        p = outline(b)
        if footprints is not None:
            footprints[i] = pairs(p)
        encoded, walls = [], []
        for start,end in zip(p,p[1:]+p[:1]):
            length = abs(end-start)
            u = (end-start)/length
            side = round((atan2(u.imag,u.real) - a)/(.5*pi))%4
            entry_side, stations = _STAIRS.get(tag,(-1,()))
            stairs = stations if side==entry_side and length>33. else ()
            if tag=="O6a" and length<70.:
                stairs = ()
            encoded.append([round(start.real,4),round(start.imag,4),side,stairs])
            walls.append(((start+end)*.5,u,side,stairs,length))
        _sites[tag] = (b,walls)
        b["step"] = {"tag":tag, "walls":encoded}


# Short, independent landings on the 4 m terrain grid. Constrain the
# entrances first, then smooth the adjoining slope without grading the
# entire 720 metre stretch of street into one horizontal platform.
def foundations(terrain, X, Z, DX):
    if not _sites:
        return
    if "gym" in _sites and "lyceum" in _sites:
        main, play = _sites["lyceum"][0], _sites["gym"][0]
        main["y"] = play["y"] = round(main["y"]*.56 + play["y"]*.44,3)
    for a,b in (("gem","S3"), ("meat","S1")):
        if a in _sites and b in _sites:
            _sites[a][0]["y"] = _sites[b][0]["y"]
    # Preserve the fall towards Suvorova. The OSM bounding box of the
    # whole complex includes the open lawns on both sides of 6A.
    if "O6a" in _sites:
        _sites["O6a"][0]["y"] = 43.62
    for tag,(b,walls) in _sites.items():
        x,z,w,d,a = b["rect"]
        r = int((.5*hypot(w,d)+17.)/DX)+1
        i,j = int((x-X)/DX),int((z-Z)/DX)
        patch = terrain[j-r:j+r+1,i-r:i+r+1]
        jj,ii = np.ogrid[j-r:j+r+1,i-r:i+r+1]
        dx,dz = (X+ii*DX)-x,(Z+jj*DX)-z
        u,v = dx*cos(a)+dz*sin(a), dz*cos(a)-dx*sin(a)
        margin = 3.8 if tag in ("gym","lyceum","S15","meat","gem","S23a") else 1.6
        if tag=="kiosk":
            margin = 1.8
        if tag=="O6a":
            first = np.hypot(np.maximum(abs(u+15.2)-50.3,0.),np.maximum(abs(v-4.48)-6.18,0.))
            last = np.hypot(np.maximum(abs(u-50.12)-15.45,0.),np.maximum(abs(v)-19.425,0.))
            dist = np.minimum(first,last)
        else:
            dist = np.hypot(np.maximum(abs(u)-w*.5,0.),np.maximum(abs(v)-d*.5,0.))
        # Two extra grid points beyond every stoop keep the first step
        # low enough even on the steep cul-de-sac at the 19A gable.
        for q,axis,side,stairs,_ in walls:
            for station in stairs:
                pt = q + axis*complex(station,1.121)
                dr = np.hypot(dx+x-pt.real,dz+z-pt.imag)-1.08
                np.minimum(dist,dr,out=dist)
        if tag=="kiosk":
            dist = np.minimum(dist,np.hypot(u-3.04,v+d*.5+1.6)-1.4)
        if tag=="S1":
            dist = np.minimum(dist,np.hypot(u+w*.5+2.6,v+1.1)-1.91)
        if tag=="O6a":
            dist = np.minimum(dist,np.hypot(u-w*.5-2.2,v+6.9)-3.4)
        width = 4.8 if tag in ("S11","kiosk") else 10.3
        t = np.clip(1.-(dist-margin)/width,0.,1.)
        patch += (b["y"]-patch)*t*t*(3.-2.*t)


def outer_walks(road, walk, trail, mask):
    if not _sites:
        return
    paths, forecourts, dirt, parking = [], [], [], []
    def line(points,width):
        paths.append((points,width))
    def apron(tag, x,z,w,d):
        p = _sites[tag][0]["rect"]
        forecourts.append([_world(p,x+su*w*.5,z+sv*d*.5)
                           for su,sv in ((-1,-1),(-1,1),(1,1),(1,-1))])
    for tag,(b,walls) in _sites.items():
        for q,u,side,stairs,length in walls:
            if not stairs:
                continue
            def pos(station,depth):
                pt = q+u*complex(station,depth)
                return (pt.real,pt.imag)
            line([pos(-length*.5,2.38),pos(length*.5,2.38)],2.61)
            distance = {"S1":8.21, "S3":11.12, "S17":12.46, "S19":14.21,
                        "S19a":9.53, "S11":8.3, "U5":9.71, "U3":10.25}.get(tag,7.36)
            for x in stairs:
                line([pos(x,-.1),pos(x,distance)],2.44)
    if "lyceum" in _sites:
        # Paved square between school wings, the north gate and the
        # round planting bed. The circular island stays free of paving.
        forecourts.extend([
            [(-1189.,1030.),(-1170.,1030.),(-1163.,1021.),(-1156.,1021.),
             (-1155.,1059.),(-1182.,1059.),(-1192.,1051.)],
            [(-1186.,1015.),(-1158.,1015.),(-1157.,1031.),(-1199.,1034.)],
            [(-1159.,1023.),(-1118.,1022.),(-1116.,1047.),(-1158.,1046.)],
        ])
        line([(-1246.,1017.),(-1188.,1018.),(-1093.,1017.)],6.84)
        line([(-1196.,1018.),(-1196.,991.),(-1182.,986.)],3.64)
        line([(-1119.,1022.),(-1119.,1069.),(-1110.,1073.),(-1093.,1073.)],3.51)
        line([(-1119.,1069.),(-1154.,1069.),(-1156.,1075.),(-1246.,1076.),
              (-1246.,1016.)],2.74)
        line([(-1119.,1016.),(-1120.,995.),(-1120.,980.)],3.19)
        ring = [(-1146.+4.8*cos(k*pi/10.),1007.93+4.8*sin(k*pi/10.)) for k in range(21)]
        line(ring,2.44)
        line([(-1146.,1012.3),(-1146.,1018.)],2.52)
    if "S1" in _sites:
        apron("S1",-68.5,0.,8.21,17.42)
        parking.append([(-1091.,1044.4),(-1085.71,1044.4),(-1085.45,1065.8),(-1089.9,1065.8)])
        line([(-1088.,1056.),(-1078.,1056.)],4.15)
    for tag in ("gem","meat"):
        if tag in _sites:
            apron(tag,0.,4.18,15.2,6.42)
            x,z = _sites[tag][0]["rect"][:2]
            parking.append([(x+5.,z-8.),(x+10.2,z-9.),(x+11.,z+8.),(x+5.,z+7.)])
            line([(x+1.,z+1.),(x+8.,z+1.),(x+16.,1081.)],3.8)
            line([(x+3.,z-5.),(x-10.,z-9.)],2.6)
    if "S7" in _sites:
        dirt.append(([(-1072.,1256.),(-1069.,1266.),(-1065.9,1293.),(-1064.1,1331.),
                       (-1060.,1345.),(-1066.,1371.),(-1065.1,1394.),(-1059.,1405.)],2.46))
    if "O6" in _sites:
        line([(-934.,1254.),(-933.,1278.),(-930.6,1343.),(-928.,1397.),(-932.,1405.)],2.36)
    if "O6a" in _sites:
        forecourts.append([(-1008.,1395.),(-964.,1394.),(-962.,1402.),(-1007.,1405.)])
        line([(-1004.,1399.),(-1009.,1390.),(-1008.,1357.)],3.45)
    if "S11" in _sites:
        line([(-1066.,1444.),(-1062.,1456.),(-1061.4,1478.),(-1060.,1490.),(-1067.,1503.)],2.44)
        line([(-1045.,1483.),(-1058.,1484.),(-1067.,1488.)],2.45)
    if "kiosk" in _sites:
        line([(-1074.,1429.),(-1058.,1428.),(-1045.,1428.)],3.83)
        apron("kiosk",0.,-5.06,16.9,5.67)
    if "S15" in _sites:
        line([(-1071.,1501.),(-1044.,1500.),(-1043.,1531.),(-1041.,1548.)],3.61)
        forecourts.append([(-1049.,1496.),(-1011.,1495.),(-1011.,1505.),(-1049.,1509.)])
        line([(-1043.,1528.),(-1032.,1528.)],4.89)
        line([(-1041.,1548.),(-1040.,1556.),(-1007.,1554.),(-1009.,1498.)],2.45)
    if "S19" in _sites:
        line([(-1067.,1567.),(-1055.,1585.),(-1050.,1642.),(-1049.,1683.),(-1049.,1700.)],2.54)
        line([(-1061.,1685.),(-1049.,1687.)],2.72)
    if "S23a" in _sites:
        apron("S23a",0.,8.17,16.22,7.53)
        line([(-1058.,1723.),(-1059.,1707.),(-1051.,1700.)],2.82)
    m = mask(parking,[])
    np.maximum(road,m,out=road)
    np.minimum(walk,255-m,out=walk)
    np.minimum(trail,255-m,out=trail)
    m = mask(forecourts,paths)
    np.minimum(m,255-road,out=m)
    np.maximum(walk,m,out=walk)
    np.minimum(trail,255-m,out=trail)
    m = mask([],dirt)
    np.minimum(m,255-np.maximum(road,walk),out=m)
    np.maximum(trail,m,out=trail)


def outer_trees(trees, road, walk, X, Z, PIXEL, sample):
    if not _sites:
        return trees
    x,z = trees[:,0],trees[:,2]
    selected = np.flatnonzero((-1253.<x)&(x<-914.)&(973.<z)&(z<1746.))
    x,z = x[selected],z[selected]
    keep = ~((x<-1103.)&(z<1090.))
    keep &= ~((-1073.<x)&(x<-1049.)&(1421.<z)&(z<1559.))
    keep &= ~((-1069.<x)&(x<-1039.)&(1584.<z)&(z<1728.))
    keep &= ~((-1084.<x)&(x<-1041.)&(1273.<z)&(z<1330.))
    keep &= ~((-960.<x)&(x<-929.)&(1039.<z)&(z<1112.))
    keep &= ~((-1095.<x)&(x<-1075.)&(1043.<z)&(z<1067.))
    keep &= ~((-1009.<x)&(x<-961.)&(1393.<z)&(z<1414.))
    for b,walls in _sites.values():
        for q,u,side,stairs,width in walls:
            p = (x+1j*z-q)/u
            keep &= ~((abs(p.real)<width*.5+1.38)&(abs(p.imag)<2.64))
            for station in stairs:
                keep &= ~((abs(p.real-station)<1.9)&(p.imag>=0.)&(p.imag<10.26))
    rng = np.random.default_rng(86768680)
    new = []
    def place(x0,z0,kind,size):
        i,j = int((x0-X)/PIXEL),int((z0-Z)/PIXEL)
        if road[j,i]>104 or walk[j,i]>120:
            return
        if np.any(keep&((x-x0)**2+(z-z0)**2<6.56)):
            return
        if any((v[0]-x0)**2+(v[2]-z0)**2<5.96 for v in new):
            return
        new.append([x0,0.,z0,kind,size,rng.uniform(0.,2.*pi)])
    # Spruces either side of the school gate, then a close southern
    # windbreak above the pale wall seen from Stepnoy Lane.
    if "lyceum" in _sites:
        for i in range(28):
            place(-1242.+i*4.68,1086.-i*.11+rng.uniform(-.45,.45),2,rng.uniform(.97,1.28))
        for i in range(22):
            place(-1232.+i*5.13,988.+rng.uniform(-1.11,1.41),2,rng.uniform(.86,1.18))
        for i in range(6):
            place(-1111.+i*.12,982.+i*4.41,2,rng.uniform(.76,1.01))
        for i in range(7):
            place(-1110.+i*.12,1028.+i*6.13,2,rng.uniform(.94,1.13))
        for i in range(15):
            place(-1250.1+rng.uniform(-.37,.96),993.+i*5.88,1,rng.uniform(.91,1.13))
        for i in range(5):
            place(-1191.-i*9.52,1001.8,4,rng.uniform(.88,1.19))
        for i in range(3):
            place(-1135.-i*9.04,1007.8,9,.618)
    for tag in ("S1","S3"):
        if tag in _sites:
            p = _sites[tag][0]["rect"]
            for j in range(7):
                x0 = (j-3)*15.024
                place(*_world(p,x0,-11.27),[3,4,0,3][j%4],rng.uniform(.83,1.21))
                for t in (3.47,6.91):
                    place(*_world(p,x0+t,11.86),[0,4][j%2],rng.uniform(.79,1.12))
    for x0,z0,kind,sz in (
            (-1070.,1346.7,4,.79),(-1069.,1355.,0,.74),(-1066.,1386.7,4,.96),
            (-1065.,1401.3,4,.92),(-1064.,1487.4,4,.55),(-1054.,1492.3,2,.61),
            (-1048.,1511.,2,.93),(-1048.6,1517.3,2,.97),(-1046.5,1553.,3,.74),
            (-1051.8,1669.,0,.91),(-1046.1,1710.,0,.86),
            (-939.7,1244.,4,1.06),(-938.,1236.,3,.97),(-930.7,1282.,2,.66),
            (-929.1,1326.,2,.71),(-928.,1367.5,2,.8)):
        place(x0,z0,kind,sz)
    taken = np.ones(len(trees),bool)
    taken[selected] = keep
    if not new:
        return trees[taken]
    rows = np.asarray(new,dtype="<f4")
    rows[:,1] = sample(rows[:,0],rows[:,2])-.107
    return np.vstack((trees[taken],rows))
