"""Dobrolyubova street from the car park at Agadullina to number 14A.

Seen on panoramas of May 2025 (keys pan:ks_s1143, _a, _b, h31141177, h31141184,
h31141193, h31141197, h88734662, h1532385675, cga13): street fronts of 5, 7, 9
and 12A, the brick garage, the low white house with the board parapet, the wall
of 8 above its hedge, both walks and the square. The plan of the square, the
yard fronts and the block under the red roof follow the overhead picture.
Records are those of tools/agadullina.py. Numbers 4, 11, 13, 14A and 19 belong
to other streets and stay as they are.
"""
import math
import numpy as np
import agadullina as north
from agadullina import _row,_inside,corners,ASPHALT,GRAVEL,MAPLE,LINDEN,BIRCH,ROWAN,LILAC,HAZEL
from private_street import Street

ROAD = Street([(906.1,664.3),(970.1,596.7),(1044.2,519.6),(1080.2,482.1),(1154.7,404.5),(1198.1,384.1),(1218.8,367.3),(1232.8,336.6),(1237.7,311.8),(1237.8,291.3)],1143)
ROAD.verge_width = 4.6
APPLE,PINE,SPRUCE = 6,1,2
WIDE,SLIM = (-34.6,-26.2,-22.9,-18.,-14.3,-6.7,-3.5,0.,8.1,11.1,21.,24.6,29.6,33.6),(-32.,-29.3,-20.5,-11.5,-9.2,2.7,5.2,13.7,17.1,27.1)


def _front(first, sill):
    """Slab block: wide and narrow windows in the rhythm of the panorama."""
    return [[0,x,round(first+2.72*k,2),w,1.45,"window"] for k in range(5) for q,w in ((WIDE,1.95),(SLIM,.92)) for x in q]


def _yard(first, doors, floors=5, step=3.4, w=74.):
    out = []
    for k in range(floors):
        for i in range(int(w/step)):
            x = round((i-(int(w/step)-1)/2.)*step,2)
            if k==0 and any(abs(x-d)<1.7 for d in doors):continue
            out.append([2,x,round(first+2.72*k,2),1.5 if i%3 else 1.9,1.45,"window"])
    return out+[[2,d,.15,1.5,2.2,"door","5a6066"] for d in doors]


DOORS = (-27.,-9.,9.,27.)
SITES = {
    # Number 7: cream tiles in piers, darker aprons under the windows, a yellow ground floor.
    31141184: [dict(rect=[1083.65,427.73,74.37,12.36,2.32-math.pi],eaves=15.3,wall="d9caa2",fabric="ch_tile",roof="flat",top="6b6d6c",coping="4a4a4a",socle=[.45,"4b4742"],
        panels=[[0,0.,.45,74.5,3.55,.07,"ddd291","ch_tile"],[1,0.,.45,12.5,3.55,.07,"ddd291","ch_tile"],[3,0.,.45,12.5,3.55,.07,"ddd291","ch_tile"]]
            +[[0,x,round(3.98+2.72*k,2),w,1.2,.035,"a89a80","stone"] for k in range(4) for q,w in ((WIDE,2.05),(SLIM,1.)) for x in q],
        open=_front(1.95,0)+_yard(1.95,DOORS),lean=[[2,x,2.55,2.4,1.3,"6d7f82"] for x in DOORS])],
    # Number 9: warm grey-beige tiles with dark joints, a plinth painted almost black.
    31141177: [dict(rect=[1011.9,523.45,74.35,12.04,2.3-math.pi],eaves=15.6,wall="d0bc94",fabric="ch_tile",roof="flat",top="6b6f71",coping="3f4043",socle=[1.25,"454240"],
        open=_front(2.25,0)+_yard(2.25,DOORS),lean=[[2,x,2.55,2.4,1.3,"6d7f82"] for x in DOORS])],
    # Number 5: orange brick corners, the pale grey middle with the loggias
    # stands proud and rises above them, the corners step up towards it.
    31141197: [dict(rect=[1146.44,368.32,21.06,12.74,2.33-math.pi],eaves=18.35,wall="bd6440",fabric="brickw",roof="flat",top="766e69",coping="5d5a56",socle=[.9,"6e4b40"],
        panels=[[0,round(s*(6.55+1.32*i),2),16.95-.42*i,1.32,1.38+.42*i,.09,"cbc3b2","brickw"] for s in (-1,1) for i in range(3)]
            +[[s,round(x,2),17.4+.3*(i%2),1.5,.3,.05,"d6c3a0","brickw"] for s in (1,3) for i in range(4) for x in [11.*((i+.5)/4-.5)]],
        open=[[0,x,round(2.1+2.9*k,2),1.5,1.5,"window"] for k in range(6) for x in (-8.7,8.4)]
            +[[2,x,round(2.1+2.9*k,2),1.6,1.5,"window"] for k in range(6) for x in (-8.4,-4.6,4.6,8.4)]+[[2,0.,.2,1.5,2.2,"door","5a6066"]]
            +[[2,0.,round(3.6+2.9*k,2),1.4,1.4,"window"] for k in range(5)]+[[s,x,round(2.1+2.9*k,2),1.4,1.5,"window"] for s in (1,3) for k in range(6) for x in (-3.2,3.2)],
        lean=[[2,0.,2.6,2.6,1.4,"6d7f82"]]),
      dict(rect=[1146.31,368.46,12.6,13.1,2.33-math.pi],eaves=20.1,wall="c9c6bd",fabric="brickw",roof="flat",top="766e69",coping="5d5a56",socle=[.9,"6e4b40"],
        panels=[[0,x,round(1.02+2.9*k,2),3.75,1.02,.07,("dcdfde","c3c7c6")[(k+i)%2],"paint"] for k in range(6) for i,x in enumerate((-4.1,0.,4.1))]
            +[[0,round(-4.9+1.4*i,2),18.55+.32*(i%3),.62,.3,.05,"a9573b","brickw"] for i in range(8)],
        open=[[0,x,round(2.1+2.9*k,2),3.75,1.6,"panes",4] for k in range(6) for x in (-4.1,0.,4.1)])],
    # Brick garage under a green hipped roof, white double gates.
    353838387: [dict(rect=[1181.44,375.86,12.88,6.76,-.7],eaves=3.35,wall="c8623f",fabric="brickw",roof="hip",rise=1.75,top="35a98a",verge="2f9a7d",socle=[.35,"bdb8ac"],
        open=[[0,x,.12,2.6,2.55,"gate","dfe2e0"] for x in (-4.3,-.2,3.9)])],
    # Number 8 behind its hedge, with the annex, the white house in front of it
    # and the three-storey block that the survey lacks.
    31141193: [
        dict(rect=[1143.,480.7,35.4,14.2,2.41],eaves=7.4,wall="74493b",fabric="brickw",roof="gable",rise=1.5,top="24474d",verge="4c4a48",socle=[.6,"6f675f"],
            open=[q for y in (1.4,4.7) for q in _row(0,8,-16.,16.,y,1.7,1.5)]+_row(2,8,-16.,16.,4.7,1.7,1.5)+[[2,0.,.1,3.,2.8,"gate","5f6a70"],[2,-8.,.1,3.,2.8,"gate","5f6a70"],[2,9.,.2,1.3,2.2,"door","5a6066"]]),
        dict(rect=[1142.4,503.6,13.2,12.,2.41],eaves=4.2,wall="b8b1a2",fabric="stone",roof="shed",top="a3b4bb",socle=[.4,"85827b"],open=[[1,0.,.1,3.2,3.,"gate","5f6a70"]],aerial=1),
        dict(rect=[1130.8,453.5,19.6,7.8,2.42],eaves=4.55,wall="e2e4df",fabric="plaster",roof="flat",top="86827a",socle=[.25,"a9a9a2"],
            panels=[[s,0.,2.5,w+.3,2.3,.13,"8f897c","planks"] for s,w in ((0,19.6),(1,7.8),(2,19.6),(3,7.8))],
            open=[[s,round(-8.1+2.7*i,2),.95,1.05,1.25,"plate","aeb3ae"] for s in (0,2) for i in range(7)]+[[3,1.2,.15,1.2,2.1,"door","8c9490"],[1,-1.,.95,1.05,1.25,"plate","aeb3ae"]]),
        dict(rect=[1097.,529.8,43.,13.6,2.32],eaves=9.8,wall="e0dcd0",fabric="plaster",roof="gable",rise=2.9,top="c21f33",verge="e5e2da",socle=[.8,"8d857a"],
            panels=[[0,x,round(3.25+2.85*k,2),3.2,1.1,.05,"7d5546"] for k in range(2) for x in (-16.5,-5.5,5.5,16.5)],
            open=[[0,x,round(1.6+2.85*k,2),3.,1.5,"glazing",4] for k in range(3) for x in (-16.5,-5.5,5.5,16.5)]
                +[[0,x,round(1.6+2.85*k,2),1.4,1.4,"window"] for k in range(3) for x in (-20.,-12.6,-9.4,-1.6,1.6,9.4,12.6,20.)]
                +[[2,round(-19.5+3.*i,1),round(1.6+2.85*k,2),1.4,1.4,"window"] for k in range(3) for i in range(14) if k or i not in (2,6,11)]
                +[[2,round(-19.5+3.*i,1),.2,1.4,2.2,"door","6b3a33"] for i in (2,6,11)]+[[s,0.,round(1.6+2.85*k,2),1.4,1.4,"window"] for s in (1,3) for k in range(3)],
            lean=[[2,round(-19.5+3.*i,1),2.6,2.4,1.4,"a4343c"] for i in (2,6,11)],aerial=1)],
    # Shop 12A, still without signs on the picture.
    1532385675: [dict(rect=[997.54,591.64,43.2,14.36,2.3],eaves=6.4,wall="4a4d52",fabric="steel_wall",roof="flat",top="52545c",coping="c9ccce",socle=[.45,"37383b"],
        panels=[[s,0.,5.05,w,1.4,.12,"cfd2d3","steel_wall"] for s,w in ((0,43.4),(1,14.5),(2,43.4),(3,14.5))]+[[s,0.,3.35,w,1.7,.09,"3a3d43","steel_wall"] for s,w in ((0,43.3),(1,14.4),(3,14.4))]
            +[[0,3.85,.45,16.4,2.9,.08,"8b4a30","planks"]]+[[0,x,.45,.09,5.9,.14,"c9ccce","enamel"] for x in (-4.4,3.8,12.1)],
        open=[[0,-13.1,.45,16.6,2.85,"glazing",13],[0,17.7,.45,7.4,2.85,"glazing",6],[0,13.1,.45,1.6,2.6,"glassdoor","3a3d43"],[3,0.,.45,12.6,2.85,"glazing",9],[1,0.,.45,12.6,2.85,"glazing",9],
              [2,-12.,.2,2.8,2.8,"gate","5f6a70"],[2,8.,.2,1.2,2.2,"door","5f6a70"]])],
}
MAIN = {31141193}
# Lattice mast of the phone company behind number 8: x, z, height.
TOWER = [1134.6,508.6,24.]
MASTS = []
POSTS = [(987.2,582.2,8.6),(988.6,583.6,8.2)]
# Neighbours of other streets and the mown forecourts, both without tall grass.
OTHERS = [[945.65,600.085,33.561,12.357,-.862],[950.26,647.115,22.524,20.737,2.32],[1018.962,458.444,63.598,12.364,-2.391],[894.006,616.932,66.708,12.368,.75]]
MOWN = [[(925.,660.),(925.,640.),(966.,602.),(1000.,563.),(1050.,590.),(1000.,660.)],[(1130.,404.),(1206.,340.),(1206.,420.),(1160.,425.)]]
BENCHES = [(1064.4,509.1,.72,.69),(1094.1,479.1,.72,.69),(1100.9,485.8,-.72,-.69),(1072.6,516.6,-.68,-.73),(1080.6,503.4,-.7,-.71),(1118.2,464.6,-.73,.68),(1109.2,461.9,.1,.99),(1118.9,470.6,-.99,-.1)]
PAVED,WALK,TRAIL = ASPHALT,("stone",.95),("dirt",.86)


def _round(x, z, r):
    return [(x+r*math.cos(k*math.pi/12),z+r*math.sin(k*math.pi/12)) for k in range(24)]


def _half(along, out, n=16):
    """Half an oval on the north-eastern side of the slanting walk."""
    turn = [k*math.pi/n for k in range(n+1)]
    return [(round(1111.3-.622*along*math.cos(t)+.783*out*math.sin(t),2),round(469.4-.783*along*math.cos(t)-.622*out*math.sin(t),2)) for t in turn]


# Red tiles: outer and inner outline of every patch, laid by game/streets/agadullina.gd.
TILES = [(_half(6.9,6.4),_half(4.34,3.7))]+[(o+o[:1],[c]*25) for c,r in (((1067.9,512.5),5.2),((1097.5,482.4),5.1)) for o in [_round(*c,r)]]


def _path(points, width):
    from shapely import LineString
    return [(round(x,2),round(z,2)) for x,z in LineString(points).buffer(width*.5,cap_style="flat",join_style="mitre").exterior.coords[:-1]]


# Pink walk along the odd side, over its whole length.
YARDS = [(_path(p,w),kind) for p,w,kind in (
    ([(930.,628.4),(956.5,599.8)],2.2,WALK),
    ([(962.3,592.7),(1003.2,548.),(1022.7,527.2),(1039.6,509.6),(1093.9,455.4),(1115.8,428.9),(1142.3,403.5)],3.,WALK),
    ([(1100.8,417.3),(1115.8,428.9)],1.6,WALK),([(1094.4,455.),(1097.5,458.)],2.2,WALK),([(1040.,509.),(1044.,513.4)],1.8,WALK),
    # Square between the road and number 8.
    ([(1058.1,537.3),(1086.,506.6)],2.4,WALK),([(1091.4,500.8),(1115.8,473.9),(1142.3,450.8)],2.4,WALK),
    ([(1053.5,526.9),(1080.6,498.8)],2.1,WALK),([(1087.6,491.6),(1108.9,471.6)],2.1,WALK),
    ([(1047.4,522.8),(1060.4,536.2)],1.9,WALK),([(1103.6,463.9),(1116.2,478.4)],3.2,WALK),
    ([(1150.6,443.8),(1164.4,429.8)],2.,WALK),([(1172.,422.6),(1182.2,410.2),(1208.7,386.),(1203.4,380.6)],1.9,WALK),
    # Walk below the garden of 3A towards Agadullina.
    ([(1168.4,375.6),(1184.5,360.7),(1215.6,328.4),(1230.4,313.8)],1.9,WALK),([(1184.5,361.8),(1194.6,373.)],1.8,WALK),
    # Unpaved lanes to the yards of 8 and 4 and the trodden path behind 12A.
    ([(1159.6,410.4),(1168.9,425.4),(1179.3,448.5),(1190.,464.6)],4.2,TRAIL),([(1169.8,426.6),(1190.,440.)],3.2,TRAIL),
    ([(1131.,438.6),(1150.4,454.2),(1168.,468.),(1164.,488.)],4.2,TRAIL),
    ([(966.9,644.6),(992.3,616.9),(1032.7,583.4),(1046.5,553.4)],1.9,TRAIL),
)]
YARDS += [(_round(1067.9,512.5,5.3),WALK),(_round(1097.5,482.4,5.2),WALK),(_half(6.9,6.4)+_half(4.34,3.7)[::-1],WALK),
          # Car park before number 5 and the garage.
          ([(1143.4,404.8),(1137.8,398.2),(1147.,394.),(1156.,388.8),(1163.,379.),(1168.,373.4),(1175.,380.6),(1182.4,384.4),(1191.,381.),(1176.,391.),(1160.,399.6)],ASPHALT)]
# The end of Gagarina 13 stands free but for one willow at its right corner.
CLEAR = [[(1036.,474.),(1050.,472.),(1056.,488.),(1046.,500.),(1036.,488.)],[(1048.,496.),(1055.,478.),(1075.,485.),(1054.,508.)],[(1066.,470.),(1108.,430.),(1130.,404.),(1112.,396.),(1052.,452.)],[(1022.,537.),(1052.,505.),(1036.,494.),(984.,548.),(996.,560.)],
         [(1143.,404.),(1190.,382.),(1172.,374.),(1150.,381.),(1133.,394.)],[(978.,583.),(972.,600.),(1000.,570.),(1017.,560.),(1006.,556.)],
         [(1181.,394.),(1202.,405.),(1192.,424.)],[(1048.,524.),(1062.,537.),(1118.,474.),(1104.,462.)],[(1062.,537.),(1097.,502.),(1105.,499.),(1137.,467.),(1127.,461.),(1112.,470.)]]
ROAD.plants_world = [
    # Spruces and a birch round number 5.
    (1159.4,382.4,SPRUCE,.56),(1161.8,377.4,SPRUCE,.64),(1145.4,390.2,SPRUCE,.5),(1150.2,386.6,SPRUCE,.42),(1172.6,369.,SPRUCE,.86),(1158.6,357.6,BIRCH,.8),
    # Thick maples at the edge of the lawn, the clump at the white house.
    (1115.4,407.6,MAPLE,.7),(1120.2,405.6,MAPLE,.62),(1119.2,460.4,HAZEL,1.75),(1121.8,463.8,HAZEL,1.5),(1117.4,456.6,HAZEL,1.05),
    # Shrubs at the end of number 11.
    (934.1,615.4,HAZEL,.8),(925.4,626.6,HAZEL,.7),
    # Old apple trees in front of number 4.
    (1194.6,405.6,APPLE,1.25),(1187.8,411.4,APPLE,1.3),(1203.,398.6,APPLE,1.05),(1179.4,417.6,LILAC,.7),
    # Hedge before number 8 and the row under the garden of 3A.
    *[(round(1104.4+1.75*i+.9*(i%2),2),round(497.2-1.72*i+.9*(i%2),2),HAZEL,1.45+.12*(i*5%4)) for i in range(19)],
    *[(1173.+4.6*i,363.6-4.6*i,(MAPLE,LINDEN,MAPLE)[i%3],.95+.08*(i*2%3)) for i in range(11)],
]
CARS = [(1150.6,397.4,-.8,.6),(1154.,395.4,-.8,.6),(1158.4,392.6,-.6,-.8),(1164.6,389.8,.55,-.83),(1172.4,388.2,-.66,-.75),(1167.4,380.6,.72,.69),(1125.4,436.6,.69,-.72)]


def _ground():
    if not hasattr(_ground,"area"):
        from shapely import Point,Polygon,prepare,unary_union
        _ground.area = unary_union([Polygon(p).buffer(0).buffer(1.5) for p,(name,_) in YARDS if name!="grass"]
            +[Polygon(p).buffer(0) for p in CLEAR]+[Polygon(corners(r,1.8)) for r in rects()]
            +[Point(p).buffer(2.) for p in [TOWER[:2]]+[q[:2] for q in POSTS+BENCHES]])
        prepare(_ground.area)
    return _ground.area


def rects():
    return [v["rect"] for g in SITES.values() for v in g]


def _open(points):
    from shapely import contains_xy
    q = np.asarray(points,float)
    out = contains_xy(_ground(),q[:,0],q[:,1])
    # No panorama shows a roadside row between 14A and number 5.
    out |= (_axis.query(q)[0]<10.5)&(q[:,0]>928)&(q[:,0]<1196)
    return out


_axis = ROAD._path(0.)
ROAD._open = _open
ROAD.outlines = lambda: {i:(r,{}) for i,r in enumerate(rects())}


# Young pines between the walk and the road: x, z, size. Drawn by game/streets/agadullina.gd.
SAPLINGS = [(round(x+dx,2),round(1555.-x+dz,2),s) for x,dx,dz,s in (
    (1037.4,.3,.2,1.),(1041.,0.,0.,1.15),(1043.4,-.8,-.9,.85),(1045.5,0.,.3,1.3),(1048.,.7,.6,.9),(1050.6,0.,0.,1.2),(1053.,-.9,-.7,1.),(1055.4,0.,.2,1.35),
    (1058.2,.6,.8,.8),(1060.8,0.,0.,1.2),(1063.2,-.7,-.8,1.05),(1066.,0.,0.,1.1),(1070.4,.3,.1,.9),(1074.6,-.4,.2,1.15))]


def lamps(rows):
    """The lamp at the square stands a little further along, as on the panorama."""
    return [[1122.8,445.8,*q[2:]] if math.dist(q[:2],(1110.94,455.34))<4. else q for q in rows]


def dropped(q):
    """Level edge along the car park of number 5 and at the two lanes."""
    return any(abs(q-complex(*c))<r for c,r in (((1168.,394.),20.),((1159.4,410.),5.2),((1131.6,438.6),4.8))) and bool(_inside([(q.real,q.imag)],[(1140.,398.),(1192.,376.),(1196.,386.),(1168.,424.),(1126.,446.),(1122.,436.),(1146.,412.)])[0])


def park(stalls):
    stalls.extend(list(c) for c in CARS)


def sit(bench):
    """Benches round the two small squares, after the seeded ones."""
    bench.extend(dict(name="",x=x,z=z,dx=a,dz=b,view=0) for x,z,a,b in BENCHES)


def trees(tr, ht, way, bm, x0, z0):
    from PIL import Image
    k = (tr[:,0]>900)&(tr[:,0]<1240)&(tr[:,2]>290)&(tr[:,2]<670)
    tr[k,1] = ht(tr[k,0],tr[k,2])-.12
    def taken(x, z):
        # Only towards the wasteland behind the square: the yards across the road are finished.
        if x+z<1592 or x<1020:return True
        j,i = int(z-z0),int(x-x0)
        return way[j,i]>.12 or bm[max(j-3,0):j+4,max(i-3,0):i+4].max()>.1 or bool(north._open([(x,z)])[0])
    return north.relocate(tr,ROAD,_open,lambda x,z:float(np.ravel(ht(x,z))[0]),taken,None,None,1143,"Dobrolyubova",reach=70.)


def surfaces(paved, stone, dirt, x0, z0):
    north.paint(YARDS,paved,stone,dirt,x0,z0)


def _uncut():
    """Tall grass of the verges and lawns, one tuft to 0.4 square metres."""
    from shapely import Polygon,contains_xy,unary_union
    rng = np.random.default_rng(1957)
    step = .64
    zz,xx = np.mgrid[380.:660.:step,925.:1206.:step]
    q = np.stack((xx,zz),-1).reshape(-1,2)+rng.uniform(-.3,.3,(xx.size,2))
    d = _axis.query(q)[0]
    q = q[(d>4.5)&(d<23.)]
    held = unary_union([Polygon(p).buffer(0) for p,(name,_) in YARDS if name!="grass"]+[Polygon(o+i[::-1]).buffer(0) for o,i in TILES[:1]]).buffer(.3)
    keep = ~contains_xy(held,q[:,0],q[:,1])
    for r in rects()+OTHERS:
        keep &= ~np.asarray(_inside(q,corners(r,.45)))
    # Mown forecourts of 14A and 12A, the yards beyond number 5.
    for poly in MOWN:
        keep &= ~np.asarray(_inside(q,poly))
    return [round(float(v),1) for p in q[keep] for v in p]


def furniture():
    out = ROAD.furniture()
    out["works"] = dict(posts=[list(p) for p in POSTS],tower=TOWER,pines=[list(p) for p in SAPLINGS],tiles=[[list(map(list,o)),list(map(list,i))] for o,i in TILES],grass=_uncut())
    return out
