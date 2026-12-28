"""Field notes for the street, its row of point blocks and the service lanes.

All numbers are local design estimates in metres. The three interior
nodes of way 24966673 and the two junctions leading up Chkalova move.
Keep these junctions common to roads, vehicle routes and the map.
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

BENDS = {8957188217: (-150.92, -7.08), 346172163: (134.42, 1.33), 8957174016: (150.5, 4.36)}
# At the junction the unadjusted centreline grazes the front wall of
# house 2. Survey of both fences gives a clear passage 7.3 m wide.
CORNER = {271293489: (-168.654, .118), 346174784: (-218.413, -46.071)}
ROAD = [CORNER[271293489], *BENDS.values(), (161.38, 13.96)]
# Each address is placed relative to the walkway and its own external door.
# Inserted rear loggias are part of the footprint, the front balconies project.
TOWERS = {
    '1': (-78.02, 19.30, .742),
    '3': (-30.40, 22.89, .742),
    '5': (12.52, 24.79, .742),
    '7': (58.10, 27.47, .742),
    '9': (106.04, 33.48, .742+math.pi/2),
}
# x, z, width facing the street, depth, roof rotation, storeys, colour, hipped
HOMES = {
    '2': (-172.28, -18.54, 13.56, 11.92, .706, 1, 'a62d31', True),
    '4': (-134.57, -34.42, 16.36, 14.72, .033, 2, '9f8875', True),
    '6': (-109.61, -31.34, 13.63, 16.04, .045, 1, 'bc3739', False),
    '8': (-74.14, -25.73, 14.69, 10.77, .035, 1, 'b1b8c2', False),
    '10': (-48.11, -26.84, 14.97, 9.91, .017, 1, '774940', False),
    '12': (-20.89, -24.96, 13.96, 9.66, .032, 1, '858e94', False),
    '14': (7.02, -24.86, 14.34, 11.17, .039, 1, '2868a9', False),
    '16': (31.22, -27.37, 9.82, 16.94, .016, 1, '765046', False),
    '18': (54.51, -25.38, 14.68, 15.62, .036, 1, 'b4b9bd', True),
    '20': (78.71, -24.43, 13.68, 15.12, .028, 1, 'bec2c9', True),
    '22': (103.52, -24.21, 12.31, 16.17, .016, 1, 'b7bdc2', True),
    '24': (134.61, -54.88, 11.26, 12.26, .219, 2, '76513f', False),
}
# Projected gate fronts. A single taller opening provides access to each bay.
# Garage centre X, garage front Z, width, depth, door, jambs, roof.
GARAGES = [
    (-121.47,-20.56,6.21,7.44,'dcdbce','ad674c','85312f'),
    (-95.938,-19.58,6.20,8.52,'555552','bcb6a8','8a8886'),
    (-87.99,-19.37,6.53,7.95,'49454a','b1aa9c','703934'),
    (-34.68,-17.24,4.91,7.18,'723c32','a99c8b','743b28'),
    (-7.79,-16.43,5.19,7.15,'2b2a2b','d3cec4','85898c'),
    (20.27,-15.58,6.22,8.43,'573931','a69c96','633e34'),
    (44.29,-15.08,4.53,7.78,'514138','af9a8b','674332'),
    (66.63,-14.51,4.98,7.76,'813c33','ab917e','635854'),
    (92.14,-13.57,5.39,8.53,'6a5a58','b4b2aa','8c8b8b'),
    (136.526,-40.313,6.432,7.906,'60382b','a97354','5c3c36'),
    # The angled pair of doors by no. 26 belongs to its measured property.
]
# Here and on the sloping lots, garage and outbuilding plans refer to
# different anchors. For the numbered garages above it is the sill centre.
# Below use roof centres and omit a street number if none was confirmed.
# x,z,w,d,a, height under eaves, wall, roof, profile.
SHEDS = [
    # Reverse side of the broad entrance between Nos. 2 and 4.
    (-154.18,-35.986,14.39,10.981,-.143,3.396,'d7b490','957468',1),
    (-155.71,-45.974,16.854,6.21,-.205,3.253,'c6ae8d','645956',1),
    (-166.416,-40.86,5.39,7.82,-.276,2.597,'ab876b','899699',0),
    (-162.895,-32.39,2.421,5.34,-.318,2.284,'895343','993831',0),
    (-155.446,-55.316,13.61,4.144,-.205,2.564,'d7c3a6','bda281',0),
    (-163.978,-51.232,3.368,4.087,-.205,2.461,'b7a795','af9278',0),
    # Parallel garden rows behind the red roof and the double bay.
    (-117.25,-51.491,5.813,5.387,.11,2.344,'92885d','76675c',0),
    (-111.87,-58.162,7.62,3.044,.074,2.324,'868174','9b9994',3),
    (-104.586,-65.94,8.125,8.304,.106,2.651,'baaa91','c7ccc7',0),
    (-94.011,-59.873,9.98,3.495,.129,2.083,'a99e78','b7b9b3',3),
    (-92.168,-64.041,5.658,3.296,.162,2.348,'97765c','807569',0),
    (-85.714,-66.538,5.217,3.319,.233,2.333,'967966','aeb6ba',0),
    (-82.491,-60.892,6.11,4.321,.207,2.381,'946a51','554953',1),
    (-78.209,-47.323,3.637,2.962,.121,2.285,'8f7562','534f56',0),
    (-89.445,-29.812,6.21,3.158,.032,2.583,'a9836f','9ea5a4',0),
    (-76.194,-33.818,8.687,3.427,.032,2.534,'8b7055','797772',0),
    # Three conspicuously narrow roofs against the trees, Nos. 10–14.
    (-48.812,-47.169,6.288,2.473,.094,2.075,'807979','8b9691',3),
    (-33.395,-44.663,4.29,6.385,.117,2.434,'9f7861','5e4945',1),
    (-20.942,-47.883,6.489,3.462,.103,2.32,'977b58','9e998c',0),
    (-20.914,-43.529,6.01,2.681,.098,2.154,'a5937d','c8c0af',3),
    (-12.824,-47.972,6.792,4.124,.068,2.281,'948569','7c7062',0),
    (-.484,-45.832,5.867,4.557,.077,2.587,'977e61','635756',1),
    # The long axis of No. 16 points at these two sheds.
    (28.285,-54.993,6.211,5.51,.112,2.475,'826853','6f4a44',1),
    (27.767,-47.835,6.132,5.225,.056,2.474,'918677','bcbfba',0),
    (43.624,-56.935,6.351,2.898,.218,2.154,'908676','bbb9ae',3),
    (70.113,-47.45,3.862,4.976,.181,2.257,'9d8771','767468',0),
    (98.75,-39.174,5.726,9.096,.069,2.544,'847060','879493',0),
    (99.996,-48.146,5.637,2.433,.047,2.091,'877354','bbc3bc',3),
    (114.552,-44.656,7.24,5.367,.034,2.569,'a99a88','b6bbbc',0),
]
# Side and garden boundaries end against a wall or follow the actual
# taper of a plot. Avoid the old straight rails cutting through the roofs.
DIVIDERS = [
    [(-124.574,-20.566),(-124.119,-42.883),(-120.733,-49.368)],
    [(-99.031,-19.92),(-98.145,-39.863),(-99.47,-56.811),(-99.484,-62.455)],
    [(-65.91,-18.611),(-65.612,-45.513),(-65.09,-50.848)],
    [(-37.153,-18.219),(-36.184,-39.82),(-36.792,-47.974)],
    [(-10.441,-16.459),(-10.125,-35.916),(-9.221,-43.381)],
    [(17.126,-15.667),(17.175,-39.682),(18.511,-47.189)],
    [(42.042,-14.899),(41.995,-44.725),(42.912,-50.591)],
    [(64.118,-14.541),(64.441,-32.758),(65.129,-44.881)],
    [(89.421,-13.771),(89.689,-40.75),(88.899,-46.302)],
    [(117.421,-12.771),(117.971,-24.731),(119.704,-36.036),(119.282,-48.558)],
]
# Gables with ornaments, wickets, timber garden gates and brick pillars
# are drawn by address in game/osipenko.gd. A separate pedestrian gate
# faces the bend alongside the first house.
FRONTS = [
    # The wall of No. 4 begins at the right-hand pillar of the wide iron gate.
    (-147.42,-124.57,-20.92,'d3c7ac',2,-146.612,3.8,1.91),
    (-118.36,-99.02,-20.44,'834537',4,-117.07,1.35,1.32),
    (-92.838,-91.255,-19.52,'777275',2,-92.,1.16,1.8),
    (-84.725,-37.14,-19.21,'784535',3,-82.15,3.62,1.38),
    (-32.22,-10.39,-17.15,'20599a',0,-30.2,2.89,1.29),
    (-5.19,17.16,-16.32,'245181',1,-2.14,3.43,1.22),
    (23.38,42.02,-15.49,'614332',3,38.93,3.92,1.17),
    (46.56,64.14,-14.97,'60442f',3,61.78,3.67,1.33),
    (69.12,89.44,-14.37,'3f3026',1,86.95,3.17,1.39),
    (94.84,117.43,-13.47,'503d2b',3,114.82,3.52,1.43),
]
DIVISIONS = [-149.6,-99.02,-65.91,-37.14,-10.39,17.16,42.02,64.14,89.44,117.43]
DRIVEWAYS = [(x,z,w-.55) for x,z,w,*_ in GARAGES[:9]] + [(-150.,-20.9,4.02),(-82.15,-19.29,3.51),
    (-30.20,-17.32,2.69),(-2.14,-16.37,3.41),(38.93,-15.18,3.93),(61.78,-14.47,3.59),
    (86.95,-13.98,3.38),(114.82,-12.97,3.38)]
POLES = [-154.5,-107.908,-78.138,-54.78,-18.814,11.812,41.679,78.429,104.818,140.42]


def smooth(points,rounds=4):
    # Chaikin subdivision keeps both ends and has no kinks.
    for _ in range(rounds):
        out=[points[0]]
        for (a,b),(c,d) in zip(points,points[1:]):
            out+=[(.75*a+.25*c,.75*b+.25*d),(.25*a+.75*c,.25*b+.75*d)]
        points=out+[points[-1]]
    return points


def even(points,step):
    # Kerb stones of one length along the curve.
    from shapely import LineString
    line=LineString(points)
    n=math.ceil(line.length/step)
    return [(p.x,p.y)for p in (line.interpolate(k/n,normalized=True)for k in range(n+1))]


# Centre line in the photographs of 1 and 2 May 2026. From the mouth of
# Gorky Street (bearing 57 degrees in the photo and on the satellite view) it
# curves gently into Osipenko: solid, eight short dashes on the bend opposite
# the shared forecourt, solid, then 3:1 and finally 1:3 dashes.
CENTRE = [*smooth([(-166.,-.2),(-162.,-2.6),(-157.9,-5.05),(-152.6,-6.93),(-146.,-6.93)]),
          (134.42,1.33)]
# From x, to x, dash, gap. Zero means solid. The last change is an estimate.
MARKS = [(-166.,-158.,0.,0.),(-157.62,-148.4,.72,.45),(-148.,-137.5,0.,0.),
         (-136.5,-98.,3.,1.),(-97.,134.,1.,3.)]

# Kerb round the lawn with the limes, south-east of the bend. The part up to
# x=-156.6 follows the photo of 2 May, the return into Kuibyshev is estimated.
BEND = even(smooth([(-149.81,-3.95),(-152.3,-3.35),(-154.7,-1.98),(-156.9,-.72),
               (-158.9,.42),(-160.35,1.95),(-158.67,3.6)],4),.62)
BEND_PATH = [(-161.4,-1.),(-152.7,5.1),(-149.5,9.6)]


def bend_kerbs():
    # A dropped kerb where the walk from Kuibyshev meets the carriageway.
    from shapely import LineString,Point
    path=LineString(BEND_PATH)
    out=[]
    for a,b in zip(BEND,BEND[1:]):
        gap=path.distance(Point((a[0]+b[0])*.5,(a[1]+b[1])*.5))
        out.append([*(round(v,3)for v in (*a,*b)),.116 if gap>1.25 else .024])
    tile=[(-147.22,-10.28),(-151.33,-10.116),(-156.414,-7.96)]
    out+=[[*a,*b,.02]for a,b in zip(tile,tile[1:])]
    bed=[(-156.414,-7.96),(-159.2,-6.78),(-161.9,-5.72)]
    out+=[[*a,*b,.116]for a,b in zip(bed,bed[1:])]
    return out


def lane_marks():
    from shapely import LineString,Point
    line=LineString(CENTRE)
    at=lambda x:line.project(Point(x,float(np.interp(x,*zip(*CENTRE)))))
    for x0,x1,dash,gap in MARKS:
        start,end=at(x0),at(x1)
        if not dash:dash=end-start
        while start+dash<=end+.001:
            # Short straight pieces follow the curve and the local grade.
            n=max(1,math.ceil(dash/(.55 if x0<-140. else 1.13)))
            for i in range(n):
                a=line.interpolate(start+dash*i/n)
                b=line.interpolate(start+dash*(i+1)/n)
                yield complex(a.x,a.y),complex(b.x,b.y)
            start+=dash+gap


def pole_z(x):
    if x<-154.:return -15.6
    return z_at(x)-(3.853 if x>135. else 5.838 if 41.<x<42. else 4.32)


def z_at(x):
    return float(np.interp(x, *zip(*ROAD)))


def move_road(nodes):
    for i, p in {**BENDS, **CORNER}.items():
        if i in nodes:
            nodes[i] = complex(*p) if isinstance(nodes[i], complex) else p
    import market_lanes
    market_lanes.move_road(nodes)


def layout(number):
    if number in TOWERS:
        x,z,r = TOWERS[number]
        return (x,z,14.95,16.58,r), 5, '285398', False
    x,z,w,d,a,lv,roof,hip=HOMES[number]
    return (x,z,w,d,a), lv, roof, hip


def corners(rect,extra=0.):
    x,z,w,d,a=rect
    c,s=math.cos(a),math.sin(a)
    return [(x+u*c-v*s, z+u*s+v*c)for u,v in
            [(i*(w/2+extra),j*(d/2+extra))for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]]


# The narrow pavement is behind the first line of limes. The north side is a
# grass verge with individual drives, posts, shallow ditches and a gas line.
WALK = [(-151.7,5.8),(-140.8,3.1),(-112.1,2.46),(-92.5,3.12),(-56.7,4.46),
        (-32.3,5.39),(2.3,6.37),(34.5,7.41),(75.2,8.54),(107,9.48),
        (126.6,10.38),(143,13.43),(151.86,17.09),(156.64,21.32)]

# Paved lanes (centre lines), walkways, cut-throughs and actual parking aprons.
DRIVES = [
    (4.38,[(-113.4,28.27),(-101.4,15.07),(-96.,13.39),(-84.,29.28),(-54.6,56.09),
            (-25.5,83.8),(-7.3,100.16),(-1.83,106.4)]),
    (4.24,[(-51.18,-4.32),(-51.84,8.41),(-52.71,17.03),(-51.51,21.73),
            (-46.8,26.26),(-39.52,33.11),(-34.74,36.73)]),
    (4.75,[(-47.39,62.57),(-38.46,51.25),(-27.7,39.46),(-20.54,30.71),
            (-14.6,24.53),(-10.68,23.89),(-6.3,26.52),(-.83,32.59),(6.16,38.63)]),
    (4.47,[(-13.1,-3.15),(-13.4,11.7),(-14.6,24.53)]),
    (4.12,[(6.2,38.6),(5.4,46.6),(4.1,56.57),(-1.41,66.51),(-7.2,73.75),(-17.7,84.6)]),
    (4.32,[(6.2,38.6),(10.4,39.19),(15.1,36.95),(21.83,30.06),(28.51,23.02),
            (32.06,22.07),(34.6,21.74),(38.82,23.78)]),
    (4.76,[(34.68,-1.7),(35.44,6.42),(37.95,15.53),(36.69,21.51)]),
    (4.62,[(41.8,30.71),(53.6,40.83),(58.88,46.37),(66.37,51.21)]),
    (4.34,[(132.11,3.91),(128.1,11.07),(125.1,22.8),(116.31,33.32),(108.73,41.28),
            (101.34,48.91),(97.27,50.43),(91.45,46.1),(83.67,38.67),(82.12,31.04),
            (83.56,15.57),(84.42,1.06)]),
    (4.44,[(84.2,29.3),(93.6,25.9),(99.17,27.15)]),
    (4.79,[(123.36,1.48),(126.62,-6.244),(130.37,-16.373),(136.76,-27.42),
            (142.3,-30.8),(148.691,-30.926),(150.482,-33.12)]),
    (4.146,[(137.3,-27.82),(135.369,-34.263),(136.526,-40.313)]),
]
HILL_PATH=(1.61,[(137.3,-29.47),(141.966,-37.527),(143.014,-42.108),
                 (145.667,-53.87),(148.581,-65.226),(149.67,-73.8),(143,-100),(136,-124)])
TRAILS=[
    (1.42,[(14.13,57.15),(19.6,54.29),(27.62,48.22),(35.2,42.2),(43.48,34.06)]),
    (1.3,[(2.24,69.3),(8.64,62.74),(14.13,57.15)]),
    (1.18,[(1.27,70.8),(14.73,65.21),(28.35,61.11),(44.16,56.49)]),
    (1.14,[(4.56,52.4),(16.7,53.01),(23.73,49.52),(27.62,48.22)]),
    (1.29,[(30.22,26.65),(33.86,32.58),(35.2,42.2)]),
    (1.12,[(-92.64,3.08),(-109.24,27.92)]),
    (1.22,[(-47.83,55.55),(-59.56,42.33),(-60.75,36.91),(-50.15,25.39)]),
    (1.05,[(76.56,8.65),(72.32,26.01),(61.25,45.09)]),
]
PARKING = [
    [(-107.8,15.3),(-99.78,7.86),(-89.65,17.28),(-94.41,23.33),(-97.27,20.37)],
    [(-47.39,57.04),(-21.09,26.91),(-18.1,31.45),(-40.7,61.89)],
    [(-13.63,20.66),(-5.43,23.54),(6.34,34.64),(12.48,39.54),(9.82,43.32),(-2.3,34.96),(-9.78,29.05)],
    [(21.23,28.69),(17.65,23.63),(23.64,17.38),(29.2,21.72),(28.43,25.11)],
    [(24.66,18.07),(30.76,13.04),(36.93,19.13),(31.5,24.91)],
    [(31.18,28.22),(35.96,23.47),(39.11,26.89),(34.14,31.29)],
    [(43.3,28.32),(56.71,40.56),(53.81,44.82),(39.14,31.77)],
    [(-32.68,78.33),(-27.68,71.58),(-8.99,85.51),(-13.11,94.08)],
]

# The upper gravel apron is a different surface from the sand underneath
# the chute. A continuous concrete strip protects the foot of every wall.
APRON = [(1.47,[(14.31,36.91),(26.53,47.41),(33.75,50.43),(45.64,59.42),(54.51,67.48)])]
SAND = [(11.21,55.01),(12.66,51.25),(13.73,49.05),(14.59,47.36),
        (16.71,45.68),(19.35,44.22),(23.73,42.33),(25.7,42.94),(27.1,45.11),
        (26.45,47.26),(24.14,50.99),(22.04,54.95),(19.46,57.94),(16.0,58.4),(12.88,57.91)]
# Soft-surface values are local to the close-up mask.
GRAVEL=[[(120.48,-2.61),(124.292,-10.11),(129.401,-24.273),(131.731,-29.27),
         (129.341,-34.38),(124.206,-39.539),(123.54,-44.905),(131.147,-44.433),
         (133.34,-41.012),(139.797,-39.602),(140.358,-38.015),(143.419,-39.287),
         (154.13,-29.157),(153.319,-26.189),(150.668,-24.359),(143.201,-24.862),
         (138.276,-24.052),(134.779,-20.56),(128.043,-5.447),(126.391,-1.647)]]
# Small gravel pull-offs and tapered aprons on the private side.
for cx, cz, w, depth in [(79.73,-10.51,6.52,3.54),(13.83,-11.17,3.84,6.23),
                          (31.8,-10.65,7.23,3.36),(-73.51,-12.54,6.72,3.64)]:
    back,near=cz-.5*depth,cz+.5*depth
    join=z_at(cx)-3.01
    GRAVEL.append([(cx-.5*w-.07,back),(cx+.5*w-.21,back+.12),(cx+.5*w,near),
                   (cx+.5*w+.86,join+.14),(cx-.5*w-.69,join),(cx-.5*w+.11,near-.08)])
SEATS=[(-69.27,29.24,-.656,.755),(-33.76,35.,-.685,.73),
       (7.81,54.29,.965,-.262),(21.89,60.84,-.169,-.986),
       (32.95,53.78,-.644,-.765),(48.6,41.01,-.723,.691)]
PARKED = [
    (-101.9,12.79,-.696,.719),(-95.97,16.18,-.697,-.717),(-39.79,50.27,-.644,.765),
    (-30.63,43.27,.714,.7),(-10.59,23.64,.745,.666),(28.57,19.69,-.747,-.664,3,13),
    (31.03,17.63,-.745,-.667,1,16),(35.57,27.1,.748,-.664,0,15),
    (53.73,42.85,-.675,.738),(142.843,-33.112,-.344,.939),
    (87.16,28.28,-.664,.748),(79.73,-10.51,-.994,-.109),(13.83,-11.17,.068,-.998),
    (31.8,-10.65,.998,.066),(-73.51,-12.54,.998,.052),
]


# Side entrance of the college, just east of the two fans at the end of
# Shashina. These coordinates refer to the central axis of the new posts.
def _entry(u,v):
    return round(168.343+(u-v)*.70710678,3),round(6.536+(u+v)*.70710678,3)


SERVICE=[_entry(u,v)for u,v in [
    (19.518,7.266),(20.402,3.126),(21.104,-3.427),
    (22.93,-7.143),(25.258,-9.397),(29.039,-9.511)]]
SIDE_PADS=[[_entry(u,v)for u,v in pts]for pts in [
    [(19.657,2.638),(22.651,1.141),(27.781,2.492),(27.908,10.971),
     (26.866,14.831),(21.932,14.395),(18.595,11.876)],
    [(21.81,-3.147),(22.909,-15.332),(25.227,-15.864),(31.896,-11.754),
     (35.912,-11.754),(36.317,-7.532),(28.617,-7.335),(24.125,-3.213)]]]
PARKED.append((*_entry(25.073,10.243),.708,.706))


# From the forecourt through the wicket, then between the wall and the fence.
ACCESS=[(-157.2,-9.4),(-159.3,-13.1),(-161.57,-16.86),(-162.42,-17.62),(-163.55,-16.95)]


def realign(roads):
    roads[:]=[r for r in roads if r["id"] not in (203487204,203487577,203487853,'lane')]
    for r in roads:
        if r["id"]==24966673:
            r["pts"]=ROAD
            r["w"]=6.19
        elif r["id"] in (24966069, 31132978, 154977019):
            p=r["pts"]
            if r["id"]==154977019:
                p[-1]=CORNER[271293489]
            else:
                p[0]=CORNER[271293489]
                if r["id"]==31132978:p[1]=CORNER[346174784]
        elif str(r["id"]).startswith(("sw_24966069_","sw_154977019_")):
            i=0 if str(r["id"]).startswith("sw_24966069_") else -1
            r["pts"][i]=(r["pts"][i][0]-2.324,r["pts"][i][1]+2.518)
    roads.append(dict(id='osi_college',kind='lane',surf='asphalt',w=3.779,name='',pts=SERVICE))
    # Short pedestrian access to the open gate on No. 2.
    roads.append(dict(id="osi2_access",kind="lane",surf="asphalt",w=1.48,name="",
                      pts=ACCESS))
    for i,(width,points) in enumerate([(1.83,WALK),*DRIVES,*APRON]):
        roads.append(dict(id=f'linden_{i}',kind='lane',surf='asphalt',w=width,name='',pts=points))
    for i,(width,points) in enumerate([*TRAILS,HILL_PATH]):
        roads.append(dict(id=f'cut_{i}',kind='trail',surf='dirt',w=width,name='',pts=points))


def hardstand():
    turns=[]
    for x,z,w in DRIVEWAYS:
        y=z_at(x)-2.46
        d=w*.5
        turns.append([(x-d,z-.4),(x+d,z-.4),(x+d+.32,y-1.6),(x+d+1.53,y),
                      (x-d-1.5,y),(x-d-.43,y-1.74)])
    for number in TOWERS:
        r=layout(number)[0]
        x,z,w,d,a=r
        c,s=math.cos(a),math.sin(a)
        turns.append(corners(r,1.08))
        # Asphalt reaches the stair and runs continuously below both
        # ground-floor window bays at number 5. No planted strip here.
        if number=='5':
            turns.append([(x+u*c-v*s, z+u*s+v*c)for u,v in
                         [(-7.96,8.05),(7.7,8.05),(7.73,11.67),(7.47,12.41),
                          (6.98,12.75),(-7.69,12.75)]])
        turns.append([(x+u*c-v*s, z+u*s+v*c)for u,v in
                     [(-2.01,8.52),(2.01,8.52),(2.52,12.61),(-2.52,12.61)]])
    return PARKING+turns+SIDE_PADS


# End of Prospekt Shashina. Local U is across the entrance, V points
# back to the road. Keep this frame in sync with terrain.gdshader.
def gate_point(u,v):
    return round(173.+(u-v)*.70710678,3),round(1.+(u+v)*.70710678,3)


def gate_plaza():
    # The approach has a broad splayed apron and a narrow walk beyond.
    return [[gate_point(u,v)for u,v in [
        (-18.14,4.59),(-11.89,4.32),(-9.85,3.717),(-4.783,2.093),
        (-1.633,.818),(-1.688,-9.438),(2.817,-9.41),(2.811,.918),
        (10.83,2.31),(19.693,2.871),(20.12,6.232),(18.879,9.247),
        (15.183,12.41),(12.47,13.139),(5.567,13.42),(-9.641,13.67),
        (-13.913,14.01),(-16.27,10.05),(-18.18,6.276)]]]


def forecourt():
    # Asphalt between the plaza and Shashin Street, read from the satellite
    # view turned to the axis of the gate. The tiles end at the plaza edge.
    # The corner radii beside the street are estimates.
    return [gate_point(u,v)for u,v in [
        (-11.2,13.71),(5.567,13.42),(12.47,13.139),(15.183,12.41),(18.879,9.247),
        (20.12,6.232),(24.,8.),(27.3,13.),(27.,21.4),(14.2,22.3),(8.,23.4),
        (5.6,26.),(-4.4,26.),(-6.,23.4),(-11.2,22.4)]]


def in_forecourt(p):
    from shapely import Point,Polygon
    return abs(p-171.)<45. and Polygon(forecourt()).buffer(.35).contains(Point(p.real,p.imag))


def gate_grade(gx,gz,hgt,ht):
    # The path still descends beyond the posts. Just the pillars and
    # their backing panels stand on the shallow grade of the landing.
    z0,z1=int(( -47+1250)/2),int((49+1250)/2)
    x0,x1=int((117+1100)/2),int((217+1100)/2)
    g=hgt[z0:z1,x0:x1]
    x=np.broadcast_to(gx,hgt.shape)[z0:z1,x0:x1]-173.
    z=np.broadcast_to(gz,hgt.shape)[z0:z1,x0:x1]-1.
    u=(x+z)*.70710678
    v=(z-x)*.70710678
    # The road crossing and fan share a shallow landing. In the 30 m DEM
    # a ridge used to rise 1.4 metres above the lettering, obscuring its
    # lower row from the winter camera by the south side of the street.
    span=np.hypot(np.maximum(abs(u-.62)-19.1,0),np.maximum(abs(v-8.653)-7.14,0))
    k=np.clip(1.-span/13.72,0.,1.)
    high=float(ht(*gate_point(-9.,18.5)))
    low=float(ht(*gate_point(.62,5.48)))
    y=.368*low+.632*high+.018*(v-5.48)
    g+=(y-g)*k*k*(3.-2.*k)


def grade(gx,gz,hgt):
    # The play surface is effectively flat. Its approaches taper separately.
    def pad(x,z,w,d,fade,y):
        dx,dz=np.maximum(np.abs(gx-x)-w,0.),np.maximum(np.abs(gz-z)-d,0.)
        k=np.clip(1.-np.hypot(dx,dz)/fade,0.,1.)
        hgt[:]+=(y-hgt)*k*k*(3.-2.*k)
    y=float(hgt[638,556])
    pad(18.4,52.4,9.,8.26,9.,y-.185)
    pad(31.3,36.64,4.3,4.32,6.11,y-.46)
    pad(43.1,38.55,3.8,3.41,4.9,y-.89)
    pad(34.15,54.13,5.51,4.16,6.,y-.59)
    # Let the A-frame roof and the garage share their terrace. Both houses
    # stand below the street. Preserve the grade to the plots behind them.
    pad(134.814,-54.785,6.871,7.649,3.946,float(hgt[596,618]))
    pad(124.54,-57.01,2.822,4.437,2.845,float(hgt[597,612]))
    # Keep the timber sheds level without extending a high rear terrace
    # right up to a lower garden wall. Limit each operation to its own rows.
    for x,z,w,d,a,*_ in SHEDS:
        size=.51*math.hypot(w,d)+2.36
        i,j=int((x+1100-size)*.5),int((z+1250-size)*.5)
        zone=np.s_[j:j+int(size)+2,i:i+int(size)+2]
        center=float(hgt[round((z+1250)/2),round((x+1100)/2)])
        xz=np.broadcast_to(gx,hgt.shape)[zone]-x
        zz=np.broadcast_to(gz,hgt.shape)[zone]-z
        u=xz*math.cos(a)+zz*math.sin(a)
        v=zz*math.cos(a)-xz*math.sin(a)
        dist=np.hypot(np.maximum(abs(u)-w*.49,0.),np.maximum(abs(v)-d*.49,0.))
        k=np.clip(1.-dist/2.132,0.,1.)
        hgt[zone]+=(center-hgt[zone])*k*k*(3.-2.*k)
    # The lintel of No. 6 continues at one level over its vehicle bay,
    # glass transom and three-pane wicket. Keep the sill continuous.
    six=float(hgt[round((-20.56+1250)/2),round((-121.47+1100)/2)])
    pad(-117.042,-20.215,2.127,1.56,2.798,six)
    for x,z,w,d,*_ in GARAGES:
        center=float(hgt[round((z+1250)/2),round((x+1100)/2)])
        if x>120.:
            pad(x+.84,z-d*.488,w*.539,d*.519,2.355,center)
        else:
            pad(x,z-d*.5,w*.51,d*.54,3.12,center)


def materials(paved,stone,dirt,data):
    from shapely import LineString,Polygon,union_all
    import cv2
    # The high resolution linden patch stops west of the centre of the
    # entrance. Continue its paving through the full fan on the main tile.
    from shapely import contains_xy
    apron=Polygon(gate_plaza()[0])
    rows,cols=np.mgrid[-18:31,142:193]
    paved[-18+1250:31+1250,142+1100:193+1100][contains_xy(apron,cols+.5,rows+.5)]=0.
    # Bitmaps are derived from the same metres as the 3D kerbs. At 8 px/m a
    # footpath retains its own edges and does not swallow the narrow lawn.
    x0,z0,w,h=-164,-66,326,154
    q=8
    block=np.s_[z0+1250:z0+h+1250,x0+1100:x0+w+1100]
    surface=np.stack([cv2.resize(a[block],(w*q,h*q),interpolation=cv2.INTER_LINEAR)for a in (paved,stone,dirt)],axis=-1)
    def draw(shapes):
        channel=Image.new("L",(w*q,h*q),0)
        pen=ImageDraw.Draw(channel)
        geometry=union_all(shapes)
        def poly(ring,value):
            pen.polygon([(round((x-x0)*q-.5),round((z-z0)*q-.5))for x,z in ring.coords],fill=value)
        for obj in getattr(geometry,'geoms',[geometry]):
            poly(obj.exterior,255)
            for loop in obj.interiors:
                poly(loop,0)
        return np.asarray(channel,dtype=np.float32)/255,geometry
    lane_geom=[LineString(pts).buffer(.5*w,quad_segs=8,join_style='round') for w,pts in DRIVES]
    lane_geom.extend(Polygon(v)for v in hardstand())
    lane_geom.append(LineString(ACCESS).buffer(.733))
    # The narrow apron across the play area is flush and has no kerb.
    geom=union_all(lane_geom)
    lane_geom.extend(LineString(pts).buffer(.5*w,quad_segs=8,join_style='round') for w,pts in APRON)
    paved_bits,_=draw(lane_geom)
    spine,_=draw([LineString(ROAD).buffer(3.095), LineString(WALK).buffer(.915)])
    # The cut-through behind No. 24 continues beyond the local tile.
    soft,_=draw([LineString(pts).buffer(.5*w) for w,pts in [*TRAILS,HILL_PATH]])
    plots,_=draw([Polygon(SAND),*(Polygon(p)for p in GRAVEL)])
    rows,cols=np.ogrid[:h*q,:w*q]
    z,x=z0+(rows+.5)/q,x0+(cols+.5)/q
    lip=np.minimum(x+159.7,155.7-x)
    # Clip back before the two apartment blocks which bound the courtyard.
    lip=np.minimum(lip,np.minimum(z+63.7,83.-z))
    lip=np.minimum(lip,np.minimum(117.5-x*.922-z,117.28+x*.92-z))
    lip=np.minimum(lip,np.where(x>110.,10.29+(150.-x)*.74-z,125.))
    lip=np.maximum(lip,np.minimum(np.minimum(x+153.,141.-x),np.minimum(14.-z,z+55.)))
    mix=np.clip(lip*.215,0.,1.).astype('f')
    soft=np.maximum(soft,plots)
    pavement=np.maximum(paved_bits,spine)
    pavement*=1.-plots
    surf=np.stack([pavement,np.zeros_like(pavement),soft],axis=2)
    surface+=(surf-surface)*mix[...,None]
    # Pale concrete, shallow gravel and an older grey drive separate
    # immediately behind the grassy island below the end of Osipenko.
    for ring in [
        # Pale pavers at No. 2 and a concrete lip at No. 6.
        [(-162.42,-16.62),(-160.95,-17.62),(-157.8,-18.52),(-156.2,-18.42),(-147.3,-21.24),
         (-146.86,-15.4),(-147.22,-10.28),(-151.33,-10.116),(-156.414,-7.96),(-159.4,-11.1)],
        [(-124.578,-20.771),(-116.031,-20.48),(-116.016,-15.631),
         (-118.673,-14.698),(-119.081,-11.723),(-119.408,-9.344),(-124.338,-9.398)],
        [(-92.793,-19.786),(-84.726,-19.382),(-84.678,-12.685),
         (-84.997,-9.217),(-90.496,-9.322),(-92.135,-13.893)],
        [(23.342,-15.48),(24.661,-17.638),(26.063,-17.242),(26.121,-14.713),
         (41.317,-14.192),(41.548,-11.899),(22.738,-12.667)],
        [(132.246,-41.143),(139.912,-39.404),(138.718,-34.49),
         (135.716,-32.547),(131.314,-35.87)],
        [(142.535,-38.431),(144.304,-38.591),(154.572,-29.422),
         (151.347,-24.361),(143.34,-24.888),(138.064,-27.37)],
        [(121.931,-45.176),(128.553,-42.718),(133.826,-41.047),
         (132.311,-36.116),(123.708,-40.086)]]:
        apron,_=draw([Polygon(ring)])
        surface[:,:,1]=np.maximum(surface[:,:,1],apron)
        surface[:,:,0]*=1.-apron
        soft*=1.-apron
        # The tiles of the shared forecourt reach both gates without asphalt.
        if ring[0]==(-162.42,-16.62):paved_bits=paved_bits*(1.-apron)
    surface[:,:,2]=np.maximum(surface[:,:,2],soft)
    surface[:,:,0]=np.maximum(surface[:,:,0],paved_bits*(1.-plots))
    approach,_=draw([Polygon(p)for p in gate_plaza()])
    surface[:,:,1]=np.maximum(surface[:,:,1],approach)
    surface[:,:,0]*=1.-approach
    # The bend by No. 2: asphalt right up to the kerb, one clean lawn behind
    # it and the walk from Kuibyshev cut off at the dropped kerb.
    fill,_=draw([Polygon([*BEND,(-163.4,8.),(-168.,3.),(-166.,-3.),(-161.9,-5.72),
                          (-156.6,-7.7),(-151.,-9.),(-149.81,-6.)])])
    lawn_ring=Polygon([*BEND,(-156.3,5.8),(-153.,8.85),(-146.,8.4),(-146.,-3.86)]).buffer(0)
    lawn,_=draw([lawn_ring])
    walks,_=draw([LineString(BEND_PATH).buffer(.915).intersection(lawn_ring),
                  LineString(WALK).buffer(.915).intersection(lawn_ring)])
    bed,_=draw([Polygon([(-164.,-4.9),(-161.9,-5.72),(-156.6,-7.9),(-159.6,-10.9),(-164.,-8.4)])])
    for i in range(3):
        surface[:,:,i]*=(1.-fill)*(1.-lawn)
    surface[:,:,1]*=1.-bed
    surface[:,:,0]=np.maximum(surface[:,:,0],np.maximum(fill*(1.-lawn),walks))
    stone[1242:1250,933:936]=0.
    buf=cv2.GaussianBlur(surface,(3,3),.503)
    Image.fromarray(np.rint(255*buf).clip(0,255).astype('uint8')).save(data/'linden.bin','PNG')
    coarse=cv2.resize(buf,(w,h),interpolation=cv2.INTER_AREA)
    for i,field in enumerate([paved,stone,dirt]):
        field[block]=coarse[:,:,i]
    # Draw individual short segments with their local slope in the game.
    kerb=[]
    for part in getattr(geom,'geoms',[geom]):
        for ring in [part.exterior,*part.interiors]:
            pts=list(ring.simplify(.13).coords)
            for (a,b),(c,d) in zip(pts,pts[1:]):
                if min(b,d)<9.7 or max(a,c)>102 or min(a,c)<-115:continue
                if max(b,d)>79.4 or math.hypot(a-c,b-d)<.25:continue
                if any(math.hypot((a+c)*.5-x,(b+d)*.5-z)<11.4 for x,z,_ in TOWERS.values()):continue
                kerb.append([round(v,2)for v in (a,b,c,d)])
    return dict(fronts=FRONTS,divisions=DIVISIONS,garages=GARAGES,
                sheds=SHEDS,dividers=DIVIDERS,poles=POLES,parking=PARKED,kerbs=kerb,drives=DRIVEWAYS,bend=bend_kerbs())

def trees(tr,paths,buildings,benches):
    x,z=tr[:,0],tr[:,1]
    central=(x>-157)&(x<139)&(z>-48)&(z<np.maximum(12.,np.minimum(77.,np.minimum(108.-x*.92,108.+x*.92))))
    central|=(x>-187)&(x<-157)&(z>-36)&(z<1.)
    central|=(x>117)&(x<168)&(z>-66)&(z<-2.4)
    u=(x-173.+z-1.)*.70710678
    v=(-x+173.+z-1.)*.70710678
    central|=(abs(u-.62)<20.312)&(v>-.976)&(v<14.618)
    central|=(abs(u-.62)<2.873)&(v>-9.77)&(v<1.6)
    # Guard the roofs and the two hidden wings at No. 24 as well as the
    # garage sills. Other trees keep the silhouette of the wooded hillside.
    roof_masks=[]
    for p,q,w,d,a,*_ in [*SHEDS,*HOMES.values(),
            (123.993,-57.883,4.661,11.19,.219),(141.29,-52.77,2.805,10.891,.219),
            (137.419,-44.187,6.432,7.906,.219)]:
        c,s=math.cos(a),math.sin(a)
        central|=(abs((x-p)*c+(z-q)*s)<w*.5+.519)&(abs((z-q)*c-(x-p)*s)<d*.5+.519)
        roof_masks.append((p,q,w*.5+.52,d*.5+.52,c,s))
    central|=(u>20.)&(u<29.3)&(v>-8.9)&(v<22.4)
    central|=(u>26.)&(u<38.3)&(v>-5.59)&(v<.87)
    tr=tr[~central]
    picks=[]
    rng=np.random.default_rng(128)
    def plant(x,z,t,s):
        u,v=int(x+1100),int(z+1250)
        if paths[v,u]>.482 or buildings[v,u]>.37:return
        if any((x-b['x'])**2+(z-b['z'])**2<1.38 for b in benches):return
        if any((x-a)**2+(z-b)**2<1.65 for a,b,*_ in PARKED):return
        if any(abs(x-a)<w*.5+.35 and b-d-.35<z<b+.25 for a,b,w,d,*_ in GARAGES):return
        if any((x-a)**2+(z-pole_z(a))**2<.87 for a in POLES):return
        if any(abs((x-p)*c+(z-q)*r)<w and abs((z-q)*c-(x-p)*r)<d for p,q,w,d,c,r in roof_masks):return
        if any((x-p)**2+(z-q)**2<1.17 for p,q,*_ in picks):return
        picks.append((x,z,t,s))
    # Limes along the south side. Positions bracketing the corner views are
    # kept fixed, rather than distributing evenly through the photo viewpoints.
    trunk=[-154.,-148.2,-142.17,-137.33,-131.47,-126.18,-122.6,-117.74,-112.82,
           -107.,-101.72,-98.07,-93.18,-88.12,-80.49,-76.05,-70.3,-65.42,-59.67,
           -54.88,-47.18,-41.3,-37.22,-31.85,-27.57,-21.5,-17.32,-8.4,
           -3.76,1.58,6.53,10.05,15.92,21.32,25.16,28.28,
           38.6,42.81,47.57,51.42,55.25,61.42,67.04,73.4,78.91,
           88.82,94.41,98.33,102.92,108.13,112.71,118.81,122.,130.3,136.]
    for i,x in enumerate(trunk):
        species=4 if i%7==1 else 3
        plant(x,z_at(x)+rng.uniform(4.62,5.66),species,rng.uniform(.868,1.144))
    # A second, less regular strip with gaps around the service turns. The
    # May 2026 views in both directions show dark limes here, without birches.
    for p in [(-132,7.9),(-122,6.7),(-106,7.9),(-87.25,6.14),(-68.1,8.35),(-62.85,10.4),
              (-44.96,9.24),(-26.1,10.81),(-20.62,9.4),(-4.3,10.24),(1.72,10.97),
              (17.18,11.31),(24.65,11.3),(29.42,11.47),(42.7,12.58),(49.68,13.16),
              (60.79,13.08),(69.44,12.87),(73.4,12.65),(80.61,12.38),
              (91.6,15.84),(97.2,12.61),(117.51,13.62),(129.74,16.3)]:
        plant(*p,int(rng.choice([3,3,4])),rng.uniform(.786,1.141))
    # Spruces seen beside the long loggias. Lower branches reach nearly to grade.
    for p in [(-85,8.36),(-37.82,9),(-34,10.17),(21.72,13.6),(18.39,12.45),
              (25.58,15.37),(55.44,14.2),(64.85,13.88),(69.1,20.35),
              (113.71,16.01),(114.88,33.8),(95.1,45.21)]:
        plant(*p,2,rng.uniform(.774,1.097))
    # North frontage. The views at Nos. 10, 16 and 20 stay open.
    for x,z,t,s in [(-170.85,-8.05,2,.613),(-173.58,-10.72,2,.535),(-164.0,-8.5,2,.704),
                    (-140.81,-12.58,4,1.121),(-138.08,-15.521,3,.914),
                    (-133.4,-12.48,3,1.02),(-128.12,-12.81,3,.982),(-126.975,-16.212,3,.764),
                    (-115.007,-12.341,3,.941),(-104.51,-12.732,2,1.092),
                    (-99.98,-12.22,2,.791),(-91.87,-11.75,4,.864),(-79.58,-10.1,2,.99),
                    (-68.62,-10.71,3,.772),(-62.35,-10.49,3,.788),(-58.6,-11.16,3,.59),
                    (-55.461,-11.991,4,.722),(-40.022,-10.782,4,.664),
                    (-26.44,-9.6,3,.986),(-17.51,-9.1,4,.958),(-13.65,-8.64,3,.901),
                    (-11.24,-8.76,3,.874),(1.36,-8.79,3,.869),(6.37,-9.45,3,1.07),
                    (11.24,-8.74,3,.91),(23.73,-8.01,3,.836),(40.946,-10.493,4,.866),
                    (47.63,-6.66,3,1.05),(53.71,-7.3,3,.994),(57.65,-7.9,4,.868),
                    (71.078,-8.911,4,.976),(82.12,-6.11,4,1.048),(89.11,-5.72,0,1.06),
                    (96.84,-5.03,4,.92),(102.14,-4.88,3,1.12),(109.26,-5.51,4,.854),
                    (99.341,-9.574,4,.97),(107.301,-10.473,3,.872),(118.56,-8.51,5,.574),
                    (117.97,-20.4,6,.912),(156.31,-11.84,3,1.063),(122.19,-34.68,5,.911)]:
        plant(x,z,t,s)
    for x in [-139.,-112.26,-108.38,-103.7,-77.4,-64.7,-61.1,-57.7,-54.,-50.7,-47.3,-44.3,
              -39.4,-28.3,-25.1,-15.71,8.36,72.84,83.37,89.81,99.81,104.36]:
        plant(x,z_at(x)-rng.uniform(6.6,7.76),7,rng.uniform(.368,.713))
    for a,b in zip(DIVISIONS,DIVISIONS[1:]):
        for _ in range(7):
            plant(rng.uniform(a+1.5,b-1.6),rng.uniform(-49.33,-26.44),int(rng.choice([5,6,6,7,9])),rng.uniform(.764,1.286))
    # Lilac by the mesh enclosure and two mature groups between the drives.
    for x,z,k,s in [(-82.5,35.,3,1.04),(-66.6,33.5,3,.886),(-62.4,25.9,0,.99),
                    (-65.1,14.4,5,.86),(-41.5,25.3,6,.77),(-30.8,49.05,3,1.03),
                    (-22.,14.1,7,.9),(-23.3,14.48,7,.76),(-15.53,14.44,3,.737),
                    (-5.85,19.11,9,.81),(-4.35,20.34,6,.977),(2.2,12.21,7,.783),
                    (-.91,41.,7,.867),(.4,42.74,7,1.04),(2.,44.,7,.846),(2.4,45.8,7,.79),
                    (3.4,47.45,7,.728),(5.15,59.,7,.934),(6.95,62.76,3,1.124),
                    (14.6,70.47,3,.991),(19.8,71.89,4,.917),(23.1,74.4,6,.867),
                    (35.2,63.7,7,.7),(36.1,61.8,7,.887),(47.37,48.26,7,.62),
                    (41.1,42.6,7,.893),(64.87,41.72,3,.91),
                    (71.12,35.9,4,.978),(75.44,30.56,0,.92),(79.81,26.86,3,.811)]:
        plant(x,z,k,s)
    for u,v,kind,scale in [(-14.11,-2.346,3,.924),(-12.468,-2.582,4,.885),
                            (-7.81,-4.88,3,1.028),(-6.43,-7.814,4,.979),
                            (-6.81,-13.499,3,.841),(-7.186,-18.462,3,.971),
                            (-8.382,-23.53,4,.823),(-5.239,-28.433,3,.945),
                            (-6.556,-33.682,4,1.008)]:
        plant(*gate_point(u,v),kind,scale)
    print("Osipenko planted",len(picks))
    return np.vstack((tr,picks))
