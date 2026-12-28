"""Low sports bank below the long blue roof.

The unnumbered, single-storey workshop is clearly visible behind the row
of poplars in the oblique pictures. A smoothed DEM alone created a second
terrace above the path. Fit the field, dorm and campus as a single grade.
Absolute levels are estimates. The elevations of the bridges, the water,
the opposite hillside and the rest of the town remain boundary conditions.
"""
from math import hypot,cos,sin
import numpy as np
from scipy.ndimage import gaussian_filter
import shapely
from shapely import LineString,Polygon,Point
from scipy.interpolate import splprep,splev

PITCH=-16.602
COURTS=[(383.69,-.38,21.14,11.02,-.789),(421.47,.38,15.28,8.48,-.826)]
# Distance of the running strip around the grass is independent of the
# straight front edge of the two newer hard courts.
TRACK=[(291.27,-50.5),(288.06,-56.9),(286.55,-63.57),(286.85,-71.9),
       (289.51,-79.77),(294.64,-87.56),(301.12,-92.79),(309.19,-95.24),
       (317.39,-95.49),(324.26,-94.1),(330.16,-91.45),(338.06,-86.34),
       (355.64,-69.43),(371.83,-55.04),(390.27,-37.32),(399.7,-27.09),
       (407.84,-16.03),(409.77,-11.89),(409.31,-8.07),(402.5,-.51),
       (394.86,7.44),(385.03,17.42),(377.8,24.5),(374.12,26.36),
       (370.24,25.95),(365.5,22.94),(355.92,13.43),(342.86,1.63),
       (327.64,-12.43),(306.77,-31.89),(295,-44.12)]
def closed(p):
    arc=splprep(np.asarray(p+[p[0]]).T,s=.08,per=True)[0]
    return np.asarray(splev(np.linspace(0,1,377),arc)).T.tolist()
RUN=closed(TRACK)
GATES=[
    [(369.19,25.47),(371.6,28.28),(376.25,31.54)],
    [(409.46,-10.77),(417.07,-17.29),(423.73,-21.36)],
    [(403.81,10.43),(408.18,14.4),(418.72,24.79)],
    [(440.8,-1.7),(446.8,-6.18),(454.62,-6.04),(462.94,-2.16),(471.95,3.55),(481.89,8.41)],
]
# Service roads and the yard between the LNT dormitories and the dam. Traced
# from the satellite view and the slope photographs of 8 May 2022, about
# 1.5 m uncertainty. The back lane is partly hidden by the roof shadow.
LANES=[
    ('campus_drive',3.6,'asphalt',[(481.5,25.5),(468,15.2),(456,9.3),(446,7.4),(437,8.9),(430,14.8),(421,25.5)]),
    ('campus_back',2.1,'asphalt',[(421,25.5),(411.5,44.5),(400,61),(395.5,67.5),(400.5,77),(408,84)]),
    ('campus_service',4.6,'asphalt',[(296.5,131.5),(313,112.3),(331,90.8),(345,77),(357,66.4),(367.5,56),(373,46),(376.25,33)]),
    ('campus_transformer',3.9,'asphalt',[(369.5,53.8),(378,56.2)]),
    ('campus_link',2.3,'asphalt',[(384,75),(392.5,84.2),(402,93.5),(410,99.3)]),
]
YARDS=[
    # Open yard, leaving the small lawn with a pole beside the promenade.
    [(473.5,30),(469,26),(464.5,22.5),(455,13.5),(448.5,11),(441,12),(434,19.5),
     (430.5,16.5),(437,6.3),(442,4.1),(449,3.8),(456,5.2),(459.5,4),(464,3.5),
     (472,6.5),(470.8,8.2),(472,13),(476,18.5),(479.5,20.5),(482.5,19),(485.5,23),(479,31.5)],
    [(404.6,71.6),(414,80.2),(411.5,83.5),(406.5,87.5),(399.5,81.5),(392.5,73.5),(391,66.5),(396.5,61)],
]
MOUTH=[(473.5,30),(479.5,20.5),(482,21),(486,17.5),(489.5,22),(481,33)]
# The tiled walk widens between the little lawn, the slope and the kerb.
WALK=[(475.5,7.3),(484,5),(489.5,10),(486,17),(482,21),(479,19.5),(478.3,13)]
# Concrete cover of the buried main, parallel to the front of house 2, and
# the trail worn round its corner. Both are clear in the autumn aerial view.
COVER=[(331.2,161.2),(347,146.7),(366,129),(384,112.4),(400.4,96.6)]
TRAIL=[(321.5,125),(324.4,141),(330.4,160)]
DOOR=[(358.8,117.4),(363.6,113.9),(366.6,119),(366.8,124.6),(362.6,127.2),(359.2,123)]
PATHS=[('campus_run',2.78,'stone',RUN)]+[('campus_gate_'+str(i),2.72 if i<3 else 4.19,'stone',path) for i,path in enumerate(GATES)]+[
    ('campus_door',2.4,'stone',[(364.6,125.4),(368.4,131.2),(374,138.6)])]+LANES
TREES=[(337.25,-89.87),(354.82,-75.08),(372.46,-59.46),
       (387.46,-48.52),(394.14,-42.92),(400.46,-38.2),(406.85,-33.16),
       (413.35,-28.27),(419.13,-24.86),(427.18,-19.49),(433.8,-15.08),
       (440.13,-11.15),(445.28,-8.65)]

def offset(x,z,cx,cz,a):
    return (x-cx)*cos(a)+(z-cz)*sin(a),(z-cz)*cos(a)-(x-cx)*sin(a)

def shape(cx,cz,w,d,a):
    return [(cx+i*w*cos(a)-j*d*sin(a),cz+i*w*sin(a)+j*d*cos(a))
            for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]

def grade(gx,gz,hgt,x0,z0,houses):
    # Solve only in the strip south of the walk. The flood side of the
    # promenade and the western bridge ramp must never be resampled.
    sector=np.s_[(-152-z0)//2:(217-z0)//2,(120-x0)//2:(558-x0)//2]
    x=gx[sector];z=gz[sector];y=hgt[sector]
    area=Polygon([(149,-7),(189,-42),(240,-70),(277,-112.2),(295,-114.5),
        (314.5,-109.4),(329,-102),(351.6,-83.3),(378,-63.51),
        (398.1,-48.83),(418.6,-32.12),(447.6,-12.8),(462,-2.35),
        (481.91,8.77),(490.1,13.8),(493.8,65),(447.64,125.3),
        (383.23,170.32),(328.71,167.13),(273.74,126.77),(216.9,95.3),(169,43.04)])
    active=shapely.contains_xy(area,x,z)
    region_mask=active.copy()
    fixed=y.copy()
    # Along the length of the oval and in the two side enclosures, avoid
    # discontinuities at the edges of box-shaped terrain patches.
    low=Polygon(TRACK).buffer(4.44)
    for r in COURTS:low=low.union(Polygon(shape(*r)).buffer(3.1))
    low=low.union(Polygon([(310,-108),(349,-81),(390,-52),(422,-29),(452,-9),
                           (465,1),(459,6),(442,4),(420,9),(367,-32),(291,-74)]))
    points=shapely.contains_xy(low,x,z)&active
    fixed[points]=PITCH
    active[points]=False
    def lock(polygon,level):
        zone=shapely.contains_xy(polygon,x,z)
        fixed[zone]=level
        active[zone]=False
    # Neighbouring bases are used as fixed data in the same solve so
    # steps and window sills stay level all the way along the block.
    levels={28964870:-14.42,28964873:-10.44,28964877:-14.81,28964875:-10.15}
    for b in houses:
        cx,cz,w,h,a=b['rect']
        if not (90<cx<580 and -115<cz<237):continue
        region=Polygon(b['poly'] or shape(cx,cz,w*.5,h*.5,a))
        if b['id'] not in levels:
            edge=shapely.contains_xy(region.buffer(5.1),x,z)&region_mask
            active[edge]=False
            continue
        b['y']=levels[b['id']]
        if b['id']==28964870:
            b.update(kind='public',lv=1,roof='416d86')
            region=region.buffer(2.1)
        if b['id']==28964873:
            u,v=offset(x,z,257.76,40.14,.753)
            entry=((abs(u)<19.63)&(v>-.7)&(v<24.5))|((abs(u-40.)<27.)&(v>-2.)&(v<5.77))
            fixed[entry]=b['y']
            active[entry]=False
        if b['id'] in (28964877,28964875):
            region=region.buffer(3.06,join_style='mitre')
        lock(region.buffer(1.7),b['y'])
    field=fixed.copy()
    # Harmonic interpolation with progressively smaller kernels. Without
    # clamping each iteration the paths on the dam become submerged.
    for scale,n in ((5.5,16),(2.7,18),(1.2,32),(.823,21)):
        for _ in range(n):
            sm=gaussian_filter(field,scale)
            field[active]=sm[active]
    y[:]=field


def ground(stone,dirt,paved,lawn,wood,mask):
    grass=mask([TRACK])
    dirt*=1.-grass
    paved*=1.-grass
    stone*=1.-grass
    wood*=1.-grass
    lawn[:]=np.maximum(lawn,grass)
    stone*=1.-mask([MOUTH])
    # The cabin closes the end of the former side path.
    stone*=1.-mask([[(445.1,-8.5),(449.5,-2.2),(443,3),(436,3),(436,-5),(440,-8)]])
    platform=mask([shape(*r) for r in COURTS]+[DOOR,WALK],
                  [(p,w) for _,w,surface,p in PATHS if surface=='stone']+[(COVER,1.15)])
    stone[:]=np.maximum(stone,platform)
    paved*=1.-platform
    drive=mask(YARDS,[(p,w) for _,w,_,p in LANES])*(1.-stone)
    paved[:]=np.maximum(paved,drive)
    dirt[:]=np.maximum(dirt,.82*mask([],[(TRAIL,.9)]))
    dirt*=1.-np.maximum(platform,drive)
    # Grey, dusty old asphalt rather than a newly laid carriageway.
    dirt[:]=np.maximum(dirt,.27*drive)


def avenue(trees,way,bm,x0,z0):
    # Avoid isolated procedural trunks on the running surface. The south
    # bank has three widely spaced trees followed by a much denser row.
    border=Polygon(TRACK).buffer(4.25)
    for r in COURTS:border=border.union(Polygon(shape(*r)).buffer(2.12))
    border=border.union(LineString(TREES).buffer(6.08))
    for p in YARDS:border=border.union(Polygon(p).buffer(1.3))
    for _,w,_,p in LANES:border=border.union(LineString(p).buffer(w*.5+.9))
    border=border.union(LineString(COVER).buffer(1.35)).union(Polygon(DOOR).buffer(.8))
    old=trees[~shapely.contains_xy(border,trees[:,0],trees[:,1])]
    new=[]
    for i,(cx,cz) in enumerate(TREES):
        # Respect the kerbs and the openings in the fence. The first
        # three trees stand between the shore path and the track.
        for dist in [.0,.54,-.58,1.09,-1.14,1.71,-1.68,2.24,-2.37,2.93]:
            x=cx-dist*.638
            z=cz+dist*.770
            u,v=round(x-x0),round(z-z0)
            if way[v,u]>.14 or bm[v,u]>.04:continue
            if min(Polygon(shape(*r)).distance(Point(x,z)) for r in COURTS)<1.08:continue
            new.append((x,z,10.5 if i not in (0,5,9) else 3,
                        (1.32,1.27,1.451,1.41,1.29,1.24,1.38,1.32,1.56,1.27,1.36,1.41,1.265)[i]))
            break
    print('Upper south shore',len(new),'trees',flush=True)
    return np.vstack((old,new))


def park(stalls):
    """Four cars in the places occupied in the photographs of 8 May 2022."""
    stalls.extend([[457.9,13.9,.677,-.736],[460.9,16.7,.677,-.736],
                   [466.6,7.6,.25,-.968],[469.2,10.2,.25,-.968]])
