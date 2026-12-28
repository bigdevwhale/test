"""Lermontova between Krupskoy and Shashina, both sides of the road.

Sources: Yandex panoramas of 26 May 2025 (av_s1158 n0, n2, n4, n7, p0, r130,
r132, r134, r135, r136) and of 25 June 2026 (n9, r133), Bing and Esri images.
Called from the hooks of photo_krupskaya, after the seeded planting of the
outer map, so that the trees of other districts stay where they are.
"""
from math import cos,sin,pi
import numpy as np

import photo_chaikovskogo_west as west
import photo_sadrieva_row as row_

HOMES = {28995668:"lm45",28995666:"lm43",28995667:"lm41",28995671:"lm39",28995672:"lm37"}
SHOP = 635000877                   # no. 52
SLAB = 28995698                    # no. 50, five storeys, OSM has none
KIOSK = 298773818                  # no. 42A
KEYS = {**HOMES,SHOP:"lm52",SLAB:"lm50",KIOSK:"lm42a"}
# West of Shashina: floors, whether the wall to the street is the back of the
# mapped rectangle, roof, and the entrances of the house cards (local offset).
WEST = {28998702:("lm18",6,False,"6f7274",(46.9,22.,.5,-22.6,-41.8)),
        236049849:("lm19",5,True,"696c6d",(37.2,23.9,8.8,-5.1,-20.2,-33.6)),
        28999283:("lm20",5,False,"6d6f6f",(53.3,35.9,22.,6.3,-7.6,-22.,-37.1,-54.5)),
        28999299:("lm20b",1,False,"6f7f86",())}
# Private quarter west of Stepnaya: the map has equal squares in places where
# the aerial shows no roof. Centre, size and turn from Bing, shifted by the
# lean of the walls. Colours of the roofs from the same picture.
PLOTS = {31135182:([-1098.6,1401.,10.4,9.8,3.1013],{"roof":"b0372d","wall":"d9d6cc","boundary":"none"}),
         31135229:([-1099.4,1441.,11.4,13.4,3.1013],{"roof":"b4bab9","wall":"9d9a90","boundary":"none"}),
         31135206:([-1134.6,1434.8,11.,11.4,3.1007],{"roof":"574340","boundary":"none"}),
         31135181:([-1134.4,1385.6,11.8,18.4,3.1013],{"roof":"93a9ac","wall":"3f9a9a"}),
         31154525:([-1168.6,1404.6,11.2,14.4,3.1014],{"roof":"a93a33"}),
         31135241:([-1194.,1439.6,11.4,12.6,3.1014],{"roof":"85533f"})}
# Low buildings missing on the map: key, frame (local z to the visible side), roof.
SHEDS = {-28998701:("lmshed_a",[-744.2,1353.4,17.4,8.8,-.052],"a4abab"),
         -28998703:("lmshed_b",[-758.6,1380.,6.2,8.2,-.052],"2f4d92"),
         -31135207:("lmshed_c",[-1111.8,1432.6,12.6,9.8,1.52],"4d4145")}

# Axis of the carriageway, way of the map.
_AX = [-1000.,-839.6,-713.2,-582.7,-471.5,-347.7,-236.2,-168.9]
_AZ = [1414.3,1407.8,1404.8,1401.4,1399.04,1395.3,1391.93,1389.9]


# Entrances on the yard side by the house cards of the map service: centre of
# the house, turn, half depth and offsets to the east.
DOORS = [(-196.97,1373.16,6.33,(-4.9,10.2)),(-244.94,1374.86,6.38,(-7.9,7.2)),(-297.59,1376.04,6.36,(-6.9,8.8)),
         (-350.71,1377.21,6.44,(-8.2,8.)),(-407.12,1379.38,6.33,(-9.1,11.1))]


from near import Line
axis = Line(_AX,_AZ)


def _box(x0,x1,v0,v1):
    """Area along the road, v metres from its axis, positive to the south."""
    return [(x0,axis(x0)+v0),(x1,axis(x1)+v0),(x1,axis(x1)+v1),(x0,axis(x0)+v1)]


# Generated trees give way to the places read from the panoramas.
OPEN = [(-433.,-176.,-24.,-4.),(-436.,-233.,4.,21.),(-210.,-178.,3.,48.),
        # Lawns at nos. 36, 20, 18, the lime row at no. 23, the thicket at no. 17.
        (-600.,-528.,4.,11.5),(-645.,-528.,-12.,-3.5),(-905.,-768.,4.,16.),
        (-1036.,-930.,4.,20.),(-774.,-729.,-80.,-8.),(-762.,-734.,4.,24.),
        (-726.,-699.,-9.5,-1.),
        # Yard of the sheds east of no. 17, clipped limes at no. 24, the garage.
        (-768.,-727.,-111.,-44.),(-690.5,-681.,6.,62.),(-682.,-664.,3.,12.),(-1119.,-1105.,10.,36.)]


def clear_sight(q):
    x,v = q.real,q.imag-axis(q.real)
    return any(a<x<b and c<v<d for a,b,c,d in OPEN)


def bare(q):
    v = q.imag-axis(q.real)
    return -437.<q.real<-176. and abs(v)<11. or -600.<q.real<-528. and 3.<v<11.


def kerbless(q):
    """The grass meets the asphalt without a kerb on every panorama."""
    if west.kerbless(q) or row_.kerbless(q):return True
    if -166.<q.real<-138. and 1450.<q.imag<1486.:return True  # bend at the school
    v = q.imag-axis(q.real)
    if -780.<q.real<-726.5 and 3.<v<8.5:return True  # lay-by at no. 20B
    if abs(v)>6.5:return False
    return -437.<q.real<(-179. if v<0. else -212.) or -655.<q.real<-520.


def unlined(q):
    """No centre line is visible on the panoramas of 2025 and 2026."""
    return -1035.<q.real<-176. and abs(q.imag-axis(q.real))<3.


APRON = [(-306.,1398.8),(-277.5,1397.6),(-279.2,1405.4),(-287.,1405.),(-293.,1409.4),(-301.5,1406.6)]
SQUARE = [(-206.5,1399.4),(-187.6,1399.),(-187.2,1410.8),(-190.6,1417.6),(-194.6,1415.6)]


def surfaces(road,walk,trail,mask):
    """Dirt footpath on the north side in place of the paved one."""
    gone = mask([_box(-436.,-177.,-11.4,-3.8),_box(-436.,-236.,3.8,11.),_box(-600.,-528.,3.8,11.),
                 # No path leads across the lawn to the box of no. 20B.
                 _box(-745.6,-740.4,9.6,23.)],[])
    # Paved widening of the road before the box of no. 20B, cars stand on it.
    bay = mask([[(-779.,1407.),(-727.5,1406.),(-727.5,1416.4),(-731.,1418.4),(-752.,1419.2),(-779.,1419.4)]],[])
    np.maximum(road,bay,out=road)
    np.minimum(walk,255-bay,out=walk)
    np.minimum(trail,255-bay,out=trail)
    # Footway along the new kerb.
    # The two round paved patches of the old plan lie in the lawn.
    lawn = mask([_box(-760.,-731.,13.4,24.)],[])
    walk[lawn>60] = 0
    side = mask([],[([(-779.,1420.6),(-752.,1420.3),(-731.,1419.6)],.85)])
    np.minimum(side,255-road,out=side)
    np.maximum(walk,side,out=walk)
    # Gravel yard round the sheds east of no. 17.
    yard_ = mask([[(-766.,1297.),(-727.,1297.),(-727.,1367.),(-754.,1367.),(-757.,1374.),(-766.,1374.)]],[])
    np.maximum(trail,np.minimum(yard_,255-np.maximum(road,walk)),out=trail)
    walk[gone>100] = 0
    x = np.arange(-434.,-176.,8.)
    sway = .32*np.sin(x*.071)+.18*np.sin(x*.19+1.)
    path = [(float(a),float(axis(a)-6.7+b)) for a,b in zip(x,sway)]
    earth = mask([APRON],[(path,.9),([(-181.,1384.4),(-172.4,1387.2)],.9)])
    # The strip itself is laid by lermontova_west.gd, finer than this grid.
    earth[:] = np.minimum(earth,np.maximum(110,mask([APRON],[])))
    np.minimum(earth,255-road,out=earth)
    np.minimum(walk,255-earth,out=walk)
    np.maximum(trail,earth,out=trail)
    steps = [([(x+u,z-half+.4),(x+u+.05,z-half-5.6)],1.7) for x,z,half,us in DOORS for u in us]
    tiles = mask([SQUARE],steps)
    np.minimum(tiles,255-road,out=tiles)
    np.maximum(walk,tiles,out=walk)
    np.minimum(trail,255-tiles,out=trail)


def yard(key,layers):
    """No. 23: lawn with the lime row where the plan of 2021 has wide paving.

    The panorama of May 2025 shows only a narrow path along the wall.
    """
    if key!="5100018577":return layers
    from shapely import Polygon
    strip = Polygon([(-646.2,1394.7),(-529.4,1392.3),(-529.4,1402.),(-646.2,1405.)])
    strip = strip.intersection(layers["walk"])
    layers["walk"] = layers["walk"].difference(strip)
    layers["grass"] = layers["grass"].union(strip)
    return layers


def finish(buildings,footprints,sample):
    from photo_chaikovskogo import _faces,STAIRS
    from photo_krupskaya import _corners
    for i,b in enumerate(buildings):
        if b["id"] not in PLOTS:continue
        rect,look = PLOTS[b["id"]]
        b.update(rect=rect,poly=[],roof=look["roof"],y=round(float(sample([rect[0]],[rect[1]])[0]),2))
        b["survey"] = {**b.get("survey",{}),**look}
        footprints[i] = _corners(rect)
    present = {b["id"] for b in buildings}
    for i,(key,frame,roof) in SHEDS.items():
        if i in present:continue
        buildings.append(dict(id=i,street="",number="",kind="public",lv=1,rect=frame[:],poly=[],osip="",
            y=round(float(sample([frame[0]],[frame[1]])[0]),2),roof=roof,name="",area=round(frame[2]*frame[3],1),
            cg=key,cg_frame=frame[:],cg_edges=_faces(frame,(),key),cg_doors=[]))
        footprints.append(_corners(frame))
    for b in buildings:
        if b["id"] in WEST:
            key,floors,back,roof,doors = WEST[b["id"]]
            x,z,w,d,a = b["rect"]
            a = round((a-(pi if back else 0.)+pi)%(2*pi)-pi,6)
            STAIRS[key] = doors
            frame = [x,z,w,d,a]
            walls = _faces(frame,(),key)
            b.update(cg=key,cg_frame=frame,cg_edges=walls,lv=floors,roof=roof,
                     cg_doors=[[i+1,u] for i,p in enumerate(walls) for u in p[4]])
            continue
        key = KEYS.get(b["id"])
        if not key:continue
        x,z,w,d,a = b["rect"]
        # Local z looks to the street, at no. 50 to the entrances and at
        # no. 52 to the side with the porch.
        if key!="lm50":a -= pi
        a = round((a+pi)%(2*pi)-pi,6)
        frame = [x,z,w,d,a]
        b.update(cg=key,cg_frame=frame,cg_edges=_faces(frame,(),key),cg_doors=[])
        b["lv"] = 5 if key=="lm50" else 1 if key in ("lm52","lm42a") else 2


def planting():
    rng = np.random.default_rng(119765)
    # x, z, species, size. Bearings of the panoramas give the direction, the
    # distance follows from the foot of the trunk or from the aerial.
    rows = [(-282.,1384.9,3,.72),(-377.6,1382.6,4,1.02),(-341.8,1384.6,3,1.05),
            (-399.2,1387.2,5,.72),(-430.6,1385.5,5,.6),(-430.8,1379.,3,.72),
            (-324.,1386.2,5,.58),(-262.6,1381.,5,.55),(-271.6,1383.,6,.8),
            (-220.,1380.2,5,.6),(-222.6,1385.4,3,.66),(-378.6,1376.,5,.62),
            # South side: apple tree on the lawn, willows by nos. 50 and 52.
            (-271.5,1412.5,6,1.18),(-310.,1405.4,3,1.16),(-306.2,1410.4,4,.98),
            (-334.2,1406.6,5,.96),(-339.4,1408.4,3,.95),(-343.,1404.2,5,.8),
            (-303.,1413.6,5,.62),(-262.5,1402.6,3,.82),(-256.,1407.6,3,.92),
            (-251.,1402.3,5,.7),(-263.,1412.,3,1.),(-253.,1416.6,3,.94),
            # Courtyard of no. 42 in June 2026.
            (-398.,1423.6,5,.86),(-414.2,1423.4,5,.98),(-391.,1439.,3,1.02),
            (-394.,1451.4,0,1.12),(-396.4,1446.2,5,.62),(-411.,1404.4,3,.9),
            (-403.6,1405.6,5,.7),(-391.4,1404.6,3,.72)]
    # Spruces around the square before no. 48, Bing and Esri.
    for x in (-207.2,-203.7,-200.2,-196.7,-193.2,-189.8,-186.4,-183.1):
        rows.append((x,1395.7+rng.uniform(-.3,.3),2,rng.uniform(.82,.98)))
    for x,z in ((-182.8,1399.4),(-183.1,1403.3),(-183.6,1407.4),(-188.6,1419.4),(-184.6,1416.),
                (-183.4,1420.6),(-181.4,1425.2),(-185.,1428.6)):
        rows.append((x,z,2,rng.uniform(.84,1.02)))
    # Dense whitewashed row before no. 23, spacing from the aerial.
    for x in np.arange(-641.5,-530.,4.4):
        rows.append((float(x),float(axis(x)-6.2+rng.uniform(-.3,.3)),5 if rng.random()<.72 else 3,rng.uniform(.9,1.16)))
    for x in np.arange(-639.,-531.,6.1):
        rows.append((float(x),float(axis(x)-8.7+rng.uniform(-.3,.3)),5,rng.uniform(.5,.78)))
    # Clipped limes at the corner of no. 24 by bearing, the row goes on
    # along Sadrieva with the spacing of the first four.
    # They are part of the row in sadrieva_birches.gd.
    for x,z,size in () and ((-686.1,1425.4,.62),(-686.6,1431.,.5),(-686.7,1436.6,.5),(-686.6,1442.2,.46),(-686.4,1448.,.46),(-686.2,1454.,.48),(-686.,1460.,.46)):
        rows.append((x,z,5,size))
    rows.append((-677.5,1412.2,3,.56))
    # Two birches by bearing before no. 20, the rest from the aerial.
    for x,v,kind,size in ((-842.4,9.,0,1.2),(-846.8,9.4,0,1.12),(-856.,9.2,0,1.05),(-866.5,9.3,5,1.),(-875.,9.,5,1.08),
                          (-884.,9.4,3,.95),(-893.,9.2,5,1.05),(-824.,9.,5,1.04),(-812.5,9.3,3,1.1),(-801.,9.1,5,1.12),(-793.,9.4,5,1.05)):
        rows.append((x,float(axis(x)+v),kind,size))
    # Clipped lime on the left of the shop corner at no. 21.
    rows.append((-718.4,float(axis(-718.4)-5.2),5,.62))
    # Bushy trees beside the box of no. 20B.
    for x,v,kind,size in ((-733.5,17.,5,.72),(-731.4,20.5,3,.8),(-734.2,23.6,5,.66),(-754.5,21.,6,.7)):
        rows.append((x,float(axis(x)+v),kind,size))
    # East of no. 17: growth along the wall and by the road, open lawn in
    # between. Extent from the aerial, density from a panorama of June 2025.
    for x0,x1,z0,z1,du,dv in ((-771.6,-763.,1332.,1396.,4.1,4.4),(-751.,-733.,1369.,1396.,4.6,4.8),(-761.,-755.,1385.,1396.,4.6,5.)):
        for x in np.arange(x0,x1,du):
            for z in np.arange(z0,z1,dv):
                if rng.random()<.12:continue
                rows.append((float(x+rng.uniform(-1.2,1.2)),float(z+rng.uniform(-1.3,1.3)),(5,3,6)[int(rng.integers(3))],rng.uniform(.58,.96)))
    return rows


def outer_trees(trees,road,walk,building,X,Z,PIXEL,sample):
    from scipy.spatial import cKDTree
    x,v = trees[:,0],trees[:,2]-axis(trees[:,0])
    drop = np.zeros(len(trees),bool)
    for a,b,c,d in OPEN:
        drop |= (x>a)&(x<b)&(v>c)&(v<d)
    trees = trees[~drop]
    near = cKDTree(trees[:,[0,2]])
    rows = planting()
    new = []
    for x,z,kind,size in rows:
        for shift in (0.,.8,-.8,1.6,-1.6):
            if not (0<=int((x+shift-X)/PIXEL)<road.shape[1]):continue
            i,j = int((x+shift-X)/PIXEL),int((z-Z)/PIXEL)
            if max(road[j,i],walk[j,i])>150 or building[j,i]>70:continue
            if near.query((x+shift,z),distance_upper_bound=1.8)[0]<1.8:continue
            if any((x+shift-q[0])**2+(z-q[1])**2<4. for q in new):continue
            new.append((x+shift,z,kind,size))
            break
        else:print("Lermontova: no room for",x,z)
    x,z,kind,size = np.asarray(new).T
    yaw = np.random.default_rng(119766).uniform(0,2*pi,len(x))
    placed = np.column_stack((x,sample(x,z)-.135,z,kind,size,yaw))
    print("Lermontova: trees removed",int(drop.sum()),"planted",len(new),"of",len(rows),flush=True)
    return np.vstack((trees,placed.astype("<f4")))
