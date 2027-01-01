"""Private streets north-east of the first pond, one module for all of them:
Pervomayskaya east of Sovetskaya, Krasnoflotskaya and Zelenogorskaya.

Street panoramas of May (data/src/street_sources.json, keys pan:ks_s1071h528049938,
pan:ks_s1071h528049942, pan:atmos_s1053, _1, _2, pan:ks_s1036, pan:ks_s1036h528049931)
show Pervomayskaya 9, the west gable of Krasnoflotskaya 2 behind its spruces, the
south gable and the fence of Krasnoflotskaya 6, the garage side of Zelenogorskaya 5
and the grassy track itself. Distances come from bearings, about half a metre near
the camera and two metres further away. The other houses are known from above only:
outline, roof shape and colour follow the overhead picture, their walls, windows
and fences are estimates.
s - metres along the axis, d - offset, positive to the right of the direction.
"""
import math
import numpy as np
from private_street import Street

MAY = Street([(1317.92,-230.24),(1374.89,-262.24),(1428.16,-292.17)],1071)
NAVY = Street([(1374.89,-262.24),(1422.36,-173.87)],1053)
GREEN = Street([(1292.24,-289.81),(1397.37,-345.51)],1036)
STREETS = [MAY,NAVY,GREEN]

STEEL,IRON = "a4abad","2c2d2f"
CLARET,WINE = "602426","431b1b"
MAY.world = {
    # Number 9: grey sand-lime brick, red corners, a tall gable over the front.
    528049938: ([1397.9,-294.,15.,13.6,-.512],4.6,"s",3.7,"b5aea2","brickw","b9c0c2",
                dict(front=0,left=2,right=2,gable="b5aea2",quoins="a5533c",verge="9aa1a3",stack="a9705a",bon="may9")),
    # Krasnoflotskaya 2 turns its gable to Pervomayskaya: red roof, claret dormer.
    528049945: ([1369.6,-241.6,12.6,11.4,2.63],3.4,"d",4.6,"9a4b38","brickw","c4484b",
                dict(front=2,left=2,right=2,gable="9a4b38",verge="b03a3e",bon="navy2")),
}
MAY.homes = {
    528049943: (105.8,14.1,12.6,12.4,3.2,"hip",3.6,"c3b69e","brickw","a2afad",dict(front=3,left=2,right=2,verge="c9cdca")),
}
NAVY.homes = {
    528049944: (15.,-15.2,14.,9.4,3.2,"s",3.3,"cdbf9f","brickw","5f7f9e",dict(front=3,gable="b9a27c",verge="d9dcda",porch=1)),
    528049946: (39.,16.8,10.8,11.,3.05,"s",3.9,"b98a66","brickw","55403e",dict(front=3,gable="6d4c3f",verge="3f302e",stack="6b3b30")),
    # Number 6: white brick with red courses and red window frames.
    528049947: (66.4,16.6,12.8,9.4,3.2,"s",4.1,"cfc9bd","brickw","9fa9ab",
                dict(front=3,left=0,right=1,gable="cfc9bd",quoins="a34f3a",verge="4c3c38",bon="navy6")),
}
NAVY.extra = [(29.2,-13.6,12.6,8.2,2.8,"s",1.9,"d2cbb8","plaster","3f9c98",dict(front=3,left=1,right=1,gable="d2cbb8",verge="d9dcda"))]
GREEN.homes = {
    528049940: (40.,16.1,14.2,10.,3.05,"s",2.9,"bfae94","brickw","c3c6c4",dict(front=4,gable="a7937a")),
    # Number 5: dark boarded upper floor, gable to the lane, garage under a slab.
    528049939: (70.,15.4,12.4,15.6,4.7,"d",2.3,"84776d","brickw","6a5552",dict(front=3,left=3,right=2,gable="4e4140",planks=1,verge="c9c6c0",stack="5f4a45")),
    528049932: (40.9,-16.8,9.8,16.,2.9,"d",3.9,"93705c","brickw","6d4847",dict(front=2,gable="5d3331",planks=1,verge="4a2c2b")),
    528049931: (71.4,-17.4,10.7,15.4,3.3,"d",3.6,"c6b999","brickw","b2bcbb",dict(front=2,gable="b7a98a",verge="d6d9d5",porch=1)),
}

MAY.fences = [
    (62.4,69.6,-7.4,-7.2,"picket",1.25,"8a7a63","574a3b",2.5),
    (77.2,117.4,-5.6,-5.4,"level",1.3,STEEL,IRON,4.4),
    (28.6,44.,7.4,7.4,"sheet",1.55,CLARET,WINE,2.6),(47.6,60.,7.4,7.4,"sheet",1.55,CLARET,WINE,2.6),
    (72.4,91.4,6.8,6.8,"sheet",1.5,"8b9396","4a4e50",2.6),(98.,116.4,6.8,6.8,"picket",1.3,"6f8a63","4b5d43",2.4),
]
MAY.sides = [(28.6,7.4,27.,"sheet",1.55,CLARET,WINE,2.6),(91.4,6.8,24.,"sheet",1.4,"8b9396","4a4e50",2.6)]
MAY.lines = [
    # Along Shkolnaya at number 9.
    ([MAY.at(117.4,-5.4),MAY.at(117.6,-21.)],"level",1.3,STEEL,IRON,4.4),
    # South boundary of Krasnoflotskaya 6: ribbed white sheets, black posts and a gate.
    ([(1405.5,-192.7),(1393.6,-185.5)],"level",1.2,"eef0ef",IRON,3.6),
    ([(1392.4,-184.8),(1376.,-174.9)],"level",1.2,"eef0ef",IRON,3.6),
]
MAY.gates = [(73.4,-7.4,5.4,1.7,"6d7f80","4a5354","flat"),(45.8,7.4,3.4,1.75,CLARET,WINE,"flat"),(94.7,6.8,4.4,1.6,"6f8a63","4b5d43","flat")]
MAY.garages = [(71.6,-8.4,5.8,17.6,2.7,"a59d90","brickw","6d7f80","93a8a8","shed",1)]
MAY.pipes = [[(27.8,6.6,0.),(27.8,6.6,2.25),(61.4,6.6,2.25),(61.4,6.6,0.)]]
MAY.boxes_world = [([1391.4,-187.4,3.7,2.6,-.5],1.85,"2f8a86","planks","2f7f7c","b9bfc0","shed",1)]
MAY.tunnels = [(76.,-26.,6.4,2.8)]
MAY.plots = [(80.,93.,-30.,-21.),(76.,88.,24.,31.)]
MAY.drives = [(73.4,-7.2,2.4,"dirt"),(45.8,7.2,1.8,"dirt"),(94.7,6.6,2.,"dirt")]
MAY.lanes = [([MAY.at(5.,0.),MAY.at(65.3,0.),MAY.at(121.,0.)],2.9,"worn")]
# Tall spruces in front of Krasnoflotskaya 2, a birch and bushes on the verge.
MAY.plants_world = [(1364.4,-249.8,2,.72),(1368.8,-252.6,2,.6),(1357.4,-245.3,2,.76),(1350.6,-241.8,2,.62)]
MAY.plants = [(112.,-8.,9,.9),(114.6,-11.4,7,.95),(115.,-16.,6,.8),
              (76.,8.8,7,.8),(84.,8.6,9,.8),(102.,8.8,6,.8),(110.4,9.,7,.9)]
MAY.open = [(1356.5,-251.3,3.),(1410.,-280.5,3.4),(1406.6,-284.6,2.8),(1393.2,-178.9,3.4),(1393.6,-183.,2.6),(1361.,-246.6,1.4)]
# Open view of the front of number 9 and low beds behind the fence of Krasnoflotskaya 6.
MAY.open += [(*MAY.at(s,-7.8),1.8) for s in range(81,111,4)]
MAY.open += [(1390.,-181.,4.),(1386.6,-179.4,4.),(1385.4,-184.6,4.),(1397.6,-184.6,3.),(1398.4,-190.,2.4),(1394.6,-186.8,1.8)]

NAVY.fences = [
    (22.4,31.6,6.6,6.4,"sheet",1.55,CLARET,WINE,2.6),(36.6,50.8,6.2,6.2,"picket",1.3,"7a5a48","4f3b30",2.4),
    (55.4,79.8,6.,5.9,"level",1.2,"eef0ef",IRON,3.6),
    (8.6,20.4,-6.8,-6.8,"sheet",1.5,"8b9396","4a4e50",2.6),(24.4,38.,-6.8,-6.8,"sheet",1.5,"8b9396","4a4e50",2.6),
]
NAVY.sides = [(38.,-6.8,-20.,"sheet",1.5,"8b9396","4a4e50",2.6),(50.8,6.2,24.,"picket",1.3,"7a5a48","4f3b30",2.4)]
NAVY.gates = [(53.1,6.1,4.,1.6,"8f9699","4a4e50","flat"),(22.4,-6.8,3.4,1.7,"5f7f9e","4a4e50","flat")]
NAVY.garages = [(34.,8.6,4.8,21.6,2.6,"9a5a45","brickw","7a2f2e","c24a48","shed",1)]
NAVY.drives = [(53.1,6.,1.9,"dirt"),(22.4,-6.6,1.6,"dirt"),(34.,8.4,1.9,"dirt")]
NAVY.lanes = [([NAVY.at(4.,0.),NAVY.at(94.,0.)],2.7,"worn")]
NAVY.plots = [(56.,66.,25.,33.)]
NAVY.plants = [(42.,7.8,7,.8),(47.,8.,6,.75),(58.6,7.6,9,.7),(70.,7.4,9,.6),(77.,7.6,7,.7),(12.,-8.6,6,.8),(34.4,-8.2,7,.8)]

DARK,OAK = "4a3a36","342826"
GREEN.fences = [
    (28.,46.4,6.8,6.8,"picket",1.25,"7c6a55","51443a",2.4),(62.,66.6,6.8,6.8,"sheet",1.6,DARK,OAK,2.5),(70.4,85.4,6.8,6.8,"sheet",1.6,DARK,OAK,2.5),
    (27.4,33.,-6.4,-6.4,"sheet",1.6,"6f3a35","45231f",2.5),(36.8,53.6,-6.4,-6.4,"sheet",1.6,"6f3a35","45231f",2.5),
    (57.,64.4,-6.2,-6.2,"picket",1.2,"4b443c","332e29",2.4),(68.2,84.6,-6.2,-6.2,"picket",1.2,"4b443c","332e29",2.4),
]
GREEN.sides = [(28.,6.8,25.,"picket",1.25,"7c6a55","51443a",2.4),(53.6,-6.4,-29.,"sheet",1.5,"6f3a35","45231f",2.5),(84.6,-6.2,-26.,"picket",1.2,"4b443c","332e29",2.4),
               (27.4,-6.4,-27.,"sheet",1.5,"6f3a35","45231f",2.5),(85.4,6.8,16.,"sheet",1.6,DARK,OAK,2.5)]
GREEN.gates = [(48.6,6.8,3.4,1.5,"7c6a55","51443a","flat"),(68.5,6.8,3.4,1.7,DARK,OAK,"flat"),(34.9,-6.4,3.4,1.8,"6f3a35","45231f","arch"),(66.3,-6.2,3.4,1.4,"4b443c","332e29","flat")]
GREEN.garages = [(55.6,6.6,8.4,6.6,2.7,"8d857b","brickw","5b4a43","c4c2bb","flat",2)]
GREEN.drives = [(48.6,6.6,1.6,"dirt"),(55.6,6.6,3.6,"dirt"),(68.5,6.6,1.6,"dirt"),(34.9,-6.2,1.7,"dirt"),(66.3,-6.,1.5,"dirt")]
GREEN.lanes = [([GREEN.at(5.,0.),GREEN.at(115.,0.)],1.9,"track")]
GREEN.plots = [(30.,40.,25.,33.),(74.,84.,-33.,-26.),(44.,52.,-34.,-26.)]
# Round bushes on the wide south verge and the thicket opposite.
GREEN.plants = [(108.2,-12.4,9,1.15),(108.,-16.6,7,1.3),(108.1,-20.6,7,1.15),(98.,8.6,7,.95),(93.4,7.6,9,1.05),(88.4,7.4,6,1.),(102.4,9.6,9,.8),(87.6,-5.6,7,1.),(82.,-4.8,9,.85),(77.,-4.6,7,.8),(60.4,-4.7,9,.8),(75.6,5.2,9,.7)]
GREEN.open = [(1393.3,-345.9,4.),(1407.7,-320.1,3.),(*GREEN.at(100.,2.8),2.6),(*GREEN.at(100.,-3.),2.4)]
for road in STREETS:
    road.verge_width = 7.4
# Concrete poles of the lane, wires in between.
WIRES = [[GREEN.at(107.6,5.4),GREEN.at(71.,5.4),GREEN.at(33.,5.4),GREEN.at(4.,6.2)]]
for road in STREETS:
    road.open += [(x,z,1.5) for line in WIRES for x,z in line]
# Neighbours must not move their trees into each other's views.
VIEWS = [q for road in STREETS for q in road.open]
for road in STREETS:
    road.open = VIEWS
DESIGNED = {i for road in STREETS for i in (*road.world,*road.homes)}


def revise(bl):
    for road in STREETS:
        road.revise(bl)


def grass():
    """Uncut tufts, x and z in turn: both edges of Zelenogorskaya and the foot
    of the street fences. game/streets/agadullina.gd leaves out those on the lanes."""
    rng = np.random.default_rng(1036)
    out = []
    def row(a,b,step,wide,keep):
        n = max(1,int(math.dist(a,b)/step))
        u = ((b[0]-a[0])/math.dist(a,b),(b[1]-a[1])/math.dist(a,b))
        for i in range(n):
            if rng.random()>keep:continue
            t,off = (i+rng.random())/n,rng.uniform(-wide,wide)
            out.extend((round(a[0]+(b[0]-a[0])*t-u[1]*off,2),round(a[1]+(b[1]-a[1])*t+u[0]*off,2)))
    for side in (-1,1):
        for away,keep in ((3.3,.8),(4.1,.9),(4.9,.75)):
            row(GREEN.at(6.,side*away),GREEN.at(114.,side*away),.62,.4,keep)
    for road in STREETS:
        for item in road.furniture()["fences"]:
            for a,b in zip(item["p"],item["p"][1:]):
                row(a[:2],b[:2],.8,.75,.7)
    for off in (-6.6,-7.4):
        row(GREEN.at(92.,off),GREEN.at(108.,off-.9),.45,.5,.9)
    for away in (107.6,108.6):
        row(GREEN.at(away,-8.),GREEN.at(away,-23.),.45,.6,.9)
    return out


def thickets():
    """Leafy growth of the panoramas: x, z, reach, height. Nettles and bushes hide
    the pickets of Zelenogorskaya, a low row stands before the white fence."""
    rng = np.random.default_rng(1037)
    out = []
    for s in np.arange(57.4,84.6,1.35):
        if abs(s-66.3)<2.3:continue
        out.append([*GREEN.at(float(s),-5.45+float(rng.uniform(-.2,.2))),round(float(rng.uniform(.7,1.)),2),round(float(rng.uniform(.85,1.45)),2)])
    # Corner of Shkolnaya, right in front of the panorama: only a short piece
    # of the dark pickets is left open.
    for s in (*np.arange(93.8,100.4,1.2),104.6,105.8):
        out.append([*GREEN.at(float(s),-7.95-.06*(float(s)-94.)),round(float(rng.uniform(.75,1.)),2),round(float(rng.uniform(.95,1.5)),2)])
    for d in np.arange(-10.2,-23.,-1.2):
        out.append([*GREEN.at(106.75+float(rng.uniform(-.1,.35)),float(d)),round(float(rng.uniform(.75,1.05)),2),round(float(rng.uniform(1.,1.7)),2)])
    a,b = np.array((1405.5,-192.7)),np.array((1376.,-174.9))
    u = (b-a)/np.hypot(*(b-a))
    for t in np.arange(2.,32.5,1.25):
        p = a+u*t+np.array((-u[1],u[0]))*(-.62 if (-u[1]*(1393.2-a[0])+u[0]*(-178.9-a[1]))<0 else .62)
        if math.dist(p,(1393.,-185.15))<1.5 or rng.random()<.12:continue
        out.append([round(float(p[0]),2),round(float(p[1]),2),.5,round(float(rng.uniform(.3,.5)),2)])
    return out


def furniture():
    import lower_lanes
    import upper_lanes

    out = {}
    for road in STREETS:
        for key,rows in road.furniture().items():
            out.setdefault(key,[]).extend(rows)
    # Pale wicket in the white fence of Krasnoflotskaya 6.
    out["gates"].append(dict(x=1393.,z=-185.15,a=-.528,w=1.3,h=1.3,c="e2e6e6",post="2c2d2f",kind="flat"))
    out["grass"] = grass()
    out["thickets"] = thickets()
    out["ruts"] = [[[GREEN.at(float(s),d) for s in np.arange(5.,115.6,1.)],1.25] for d in (-.92,.92)]
    out["upper"] = upper_lanes.furniture()
    out["lower"] = lower_lanes.furniture()
    out["wires"] = [[list(p) for p in line] for line in WIRES]
    return out


def trees(tr, ht, way, bm, x0, z0):
    for road in STREETS:
        tr = road.trees(tr,ht,way,bm,x0,z0)
    return tr


def surfaces(paved, stone, dirt, x0, z0):
    for road in STREETS:
        road.surfaces(paved,stone,dirt,x0,z0)


def verge(rows, clear, near):
    for road in STREETS:
        rows = [p if len(p)==6 else (p[0],None,*p[1:]) for p in road.verge(rows,clear,near)]
    return rows


def loose(q):
    import lower_lanes
    import upper_lanes

    return any(road.loose(q.real,q.imag) for road in STREETS) or upper_lanes.bare(q) or lower_lanes.bare(q)


def uncut(hm, x0, z0):
    """High grass at the foot of the fences and along both edges of the lanes."""
    zz,xx = np.mgrid[int(-420-z0):int(-160-z0),int(1275-x0):int(1470-x0)]
    cut = np.s_[int(-420-z0):int(-160-z0),int(1275-x0):int(1470-x0)]
    p = np.stack((xx+x0+.5,zz+z0+.5),-1)
    tall = np.zeros(xx.shape,np.float32)
    def near(points,reach,strength):
        for a,b in zip(points,points[1:]):
            a,b = np.array(a[:2],float),np.array(b[:2],float)
            v = b-a
            t = np.clip(((p-a)@v)/max(v@v,1e-6),0,1)
            away = np.hypot(*np.moveaxis(p-a-v*t[...,None],-1,0))
            np.maximum(tall,strength*np.clip((reach-away)/.8,0,1),out=tall)
    for road in STREETS:
        for item in road.furniture()["fences"]:
            near(item["p"],1.9,1.)
        for line,half,kind in road.lanes:
            near(line,half+(3.4 if kind=="track" else 1.9),.8)
    hm[cut] *= 1.-.78*tall
    return hm
