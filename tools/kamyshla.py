"""Walking loops, sports fields and beach on both sides of the dam.
See docs/locations.md for public reference photos and project drawings.
All positions are metres in (east, south) from the Osipenko origin.
"""
import math
import numpy as np
from scipy.spatial import cKDTree

# The additional bends avoid cutting off the lookout on the east shore,
# the lighthouse terrace, the launch ramp and the two fishing platforms.
LOWER = [(880,68),(876,75),(869,82),(859,88),(844,96),(828,102),(811,108),
         (793,111),(767,114),(741,115),(715,116),(697,116),(687,114),(677,111),
         (655,97),(606,65),(590,54),(568,76),(539,49),(528,40),(526,35),(526,29),
         (532,19),(540,7),(548,-6),(554,-16),(574,-36),(588,-45),(597,-49),(605,-51),
         (619,-52),(646,-51),(675,-47),(704,-39),(726,-36),(745,-35),(763,-37),
         (783,-40),(802,-44),(836,-51),(875,-59),(877,-25),(880,8),(882,36),
         (883,52),(882,61),(880,68)]
# Upper cascade. The inset at the sports ground and the three short piers
# give control points on both banks. Keep the 281 m seam to the tributary.
UPPER = [(482,1),(474.9,-1.62),(468.71,-5.56),(449.8,-19.94),
         (430.86,-33.5),(417.73,-42.67),(401.32,-57.46),(389.8,-67.31),
         (375.14,-78.16),(364.1,-86.91),(345.72,-98.99),(328.34,-113.98),
         (318.9,-122.17),(310.65,-127.21),(301.22,-136.21),(299.15,-138.11),
         (297.89,-142.78),(296.21,-144.51),(293.4,-145.29),(289.8,-145.55),
         (285.6,-145.12),(281,-144.46),(281,-147.74),(284.73,-148.58),
         (288.16,-149.96),(292.61,-150.98),(296.89,-153.48),(300.76,-156.34),
         (304.25,-157.97),(309.6,-159.64),(318.67,-161.82),(326.1,-163.53),
         (332.34,-165.46),(342.7,-166.56),(346.2,-166.38),(351.63,-165.34),
         (363.73,-161.71),(376.37,-159.35),(384.14,-156.85),(388.31,-154.56),
         (396.4,-149.11),(403.9,-141.8),(410.4,-137.75),(419.6,-132.92),
         (431.6,-126.66),(441.28,-120.73),(454.23,-117.07),(468.4,-113.17),
         (477.08,-111.5),(490.24,-108.84),(501.64,-107.77),(513.3,-109.04),
         (531.85,-111.23),(548.01,-112.07),(559.6,-111.77),(565.43,-110.46),
         (570.64,-107.29),(573.43,-102.3),(572.71,-98.1),(569.66,-93.49),
         (535.65,-55.97),(514.3,-32.12),(492.05,-6.06),(487.82,-1.89),(482,1)]
PATHS = [
    ("pond_north_prom",6.2,"stone",[(538,52),(525,41),(522,35),(522,28),(529,17),
      (537,4),(545,-9),(551,-19),(571,-39),(587,-49),(596,-53),(605,-55),(619,-56),
      (646,-55),(676,-51),(705,-43),(726,-40),(745,-39),(763,-41),(783,-44),
      (801,-48),(835,-55),(879,-64)]),
    ("pond_south_prom",5.2,"stone",[(526,43),(546,59),(568,80),(590,60),(610,73),
      (653,102),(677,118),(699,126),(722,127),(757,126),(788,124),(817,121),
      (832,112),(848,104),(871,94),(887,78)]),
    ("pond_east",6.2,"stone",[(878,-70),(880,-49),(883,-13),(885,9),(887,38),
      (887,57),(884,71),(879,80),(868,90),(855,96),(837,104),(819,113)]),
    ("upper_prom",4.55,"stone",[(285,-156.3),(296,-161.14),(313.63,-165.69),
      (323,-167.6),(334.54,-170.81),(340.91,-171.79),(355.6,-170.17),(363,-168.23),
      (374,-165.42),(381.18,-162.74),(388.52,-159.81),(395.53,-155.23),
      (403.61,-147.48),(411.25,-142.67),(420.88,-138.13),(432.73,-131.56),
      (443.96,-125.03),(456.19,-121.37),(469.7,-117.59),(482.3,-115.07),
      (493.66,-113.62),(502.86,-112.62),(513.91,-113.97),(532.44,-115.98),
      (548.42,-116.92),(562.53,-115.89),(573.68,-112.72),(579.74,-105.54),(578.9,-96.18)]),
    ("upper_south",3.9,"stone",[(284.4,-156.28),(289.2,-136.63),(290.77,-131.28),
      (303.46,-121.95),(316.99,-112.11),(331.46,-103.31),(349.13,-86.89),
      (368.24,-72.85),(381.88,-62.96),(397.81,-50.21),(420,-32.6),(447,-14.07),
      (462,-2.36),(477.01,6.53),(482.41,8.48),(487.39,7.65),(491.6,4.52)]),
    ("upper_pier_one",3.6,"stone",[(391.29,-157.76),(388.84,-153.7)]),
    ("upper_pier_two",3.4,"stone",[(478.86,-115.71),(477.6,-112.58)]),
    ("upper_pier_three",3.1,"stone",[(401.95,-46.61),(405.02,-51.97)]),
    ("upper_approach",3.3,"stone",[(283,-165),(286,-156),(289,-152)]),
    ("upper_west",3.2,"stone",[(417,-151),(408,-145.14),(395,-155.2)]),
    ("upper_school",3.0,"stone",[(490,-150),(506,-143),(514,-143),(527,-165)]),
    ("upper_dam",4.3,"stone",[(482.41,8.48),(491.6,4.52),(498.16,-2.65),(518,-24.19),(535.19,-43.01),(550,-59),(567.21,-78.1),(578.9,-96.18),(580.41,-102.29)]),
    ("lower_crossing",3.3,"stone",[(576,-97),(592,-93),(610,-87),(630,-86),(657,-88)]),
    ("dam_west",3.0,"stone",[(481,6),(491,16),(508,22),(522,29)]),
    ("dam_east",2.5,"stone",[(573,-86),(578,-72),(580,-58),(587,-50)]),
    ("pier_conn_1",3.2,"stone",[(685,-70),(685,-53),(679,-51)]),
    ("pier_conn_2",3.2,"stone",[(783,-66),(789,-47),(784,-44)]),
    ("sand_walk",3.2,"stone",[(662,114),(686,128),(702,149),(724,173),(756,141),(775,127)]),
    ("stage_walk",4,"stone",[(535,75),(554,91),(571,104),(593,127)]),
]
SAND = [[(657,93),(678,106),(708,105),(748,107),(806,101),(823,104),
         (818,119),(767,129),(699,133),(675,124),(661,113)],
        [(699,126),(765,124),(754,144),(726,171),(705,152)]]

def local(x,z,a,b,ang):
    c,s=math.cos(ang),math.sin(ang)
    return (x-a)*c+(z-b)*s,(z-b)*c-(x-a)*s

def poly_at(x,z,w,d,a):
    c,s=math.cos(a),math.sin(a)
    return [(x+u*c-v*s,z+v*c+u*s) for u,v in
            [(-w,-d),(w,-d),(w,d),(-w,d)]]

# Two small willows either side of the light, then the planted wedge with
# a slender birch and small pruned trees between the upper path and water.
BEACON_GREEN = ((586.4,64.7,8,.514),(598.5,64.8,8,.537),
                (582.4,73.8,5,.754),(583.2,76.8,6,.884),(580.6,79.7,0,.722),
                (581.4,75.2,7,.38),(584.47,74.18,7,.32),(582.2,78.33,7,.35))

def grade(gx,gz,hgt,stone,paved,dirt,mask,x0,z0):
    # Work locally, including part of both shorelines. Distance is evaluated
    # to the sub-metre centreline to keep a continuous walk on the 2 m DEM.
    section = np.s_[( -264-z0)//2:(242-z0)//2,(212-x0)//2:(963-x0)//2]
    x=gx[section]; z=gz[section]; y=hgt[section]
    def blend(height,k):
        k=np.clip(k,0,1)
        y[:] += (height-y)*k*k*(3-2*k)

    def bench(cx,cz,w,d,rot,level,rim):
        u,v=local(x,z,cx,cz,rot)
        dd=np.hypot(np.maximum(abs(u)-w,0),np.maximum(abs(v)-d,0))
        blend(level,1-dd/rim)

    def ring(path,level,width,edge):
        p=np.array(path)
        rail=np.concatenate([np.linspace(a,b,1+int(4*np.linalg.norm(a-b)))
                             for a,b in zip(p,p[1:])])
        d=cKDTree(rail).query(np.column_stack([x.ravel(),z.ravel()]))[0].reshape(x.shape)
        blend(level,1-(d-width*.5)/edge)

    # The sports grounds occupy flat terraces on both sides of the upper pond.
    # The low sports shore has its own continuous grade in upper_campus.
    bench(624.6,-117.9,22.9,14,-.207,-9.41,12.)
    bench(622,-154,22.9,14,-.415,-7.38,11.)
    # Recessed court between the halls and the continuous upper walk.
    bench(551.42,-196.40,20.36,11.76,1.102,-5.61,18.42)
    bench(548,-174,17.42,14.31,1.102,-5.94,15.72)
    bench(509.73,-180.75,16.75,11.37,-.599,-6.14,12.67)
    bench(475.4,-172.4,33.4,15,.390,-6.27,12.6)
    ring([(437,-159),(480,-145.9),(510,-141.4),(524,-141.6),(553,-146.5),(574,-146.4)],-6.47,6.,10.4)
    bench(492,-152,10.74,7.29,0,-6.27,8.26)
    bench(729,147,12.5,8,0,-19.72,10.)
    bench(723.8,161.2,8.5,4.1,.71,-19.56,8.4)
    for name,w,_,path in PATHS:
        if name in ('upper_prom','upper_south','upper_dam') or name.startswith('upper_pier'):
            ring(path,-16.736,w+1.,6.85)
        elif name in ('pond_north_prom','pond_east'):
            ring(path,-20.622,w+1.6,8.15)
    # Keep the two northern multi-sport plots on separate, flat terraces.
    bench(624.6,-117.9,22.9,13.55,-.207,-9.41,4.7)
    # Continuous ramp around the east end and the path at the rear of the sand.
    bench(859,94,34.4,7.3,-.48,-20.32,9.3)
    bench(749,127.6,62,3.8,-.028,-20.292,8.)
    for sx,sz in [(695,125),(708,125),(726,125),(748,124),(774,123),(789,122)]:
        bench(sx,sz,3.45,3.95,-.023,-20.44,4.)
    # Three staggered terraces on the ZAGS axis. The travertine stairs down
    # to the west promenade are generated last by build_world.
    u,v=local(x,z,542.8,55.4,.74)
    dist=np.hypot(np.maximum(abs(u)-12,0),np.maximum(abs(v-7.5)-7.7,0))
    blend(-20.69+np.clip((v-2.6)/13.6,0,1)*5.31,1-dist/7.6)
    # Kiosk roof meets the foot of the bleachers. Level the narrow rear
    # access and support the outside of the kerb beside the last row.
    dist=np.hypot(np.maximum(abs(u+1.627)-8.46,0),np.maximum(abs(v-17.26)-1.51,0))
    blend(-15.377,1.-dist/4.19)
    bench(651,134.5,15.55,9.7,.59,-19.635,5.6)
    bench(625,113.1,10.5,9.1,.59,-20.14,4.2)

    # Set the exact water's edge last so terraces never occlude the water.
    for shore,level in ((LOWER,-21.32),(UPPER,-17.41)):
        lake=mask([shore],q=2)[::2,::2][section]>.5
        from scipy import ndimage as nd
        d=nd.distance_transform_edt(lake)*2
        y[lake]=level-np.minimum(d[lake]*.27,2.4)
        d=nd.distance_transform_edt(~lake)*2
        k=np.clip((5.-d)/3.35,0,1)
        h=level+np.minimum(.18*d+.015,.685)
        if shore is LOWER:
            beach=np.clip((x-655)/23,0,1)*np.clip((839-x)/25,0,1)*np.clip((z-76)/24,0,1)
            h+=beach*(level+np.minimum(.072*d,1.016)-h)
            k+=(1-k)*beach*np.clip((12-d)/3.,0,1)
        blend(h,np.where(lake,0,k))

    # A shallow, continuous gradient in the swimming area. The DEM samples
    # are 2 m apart and a binary cut here made the waterline look like stairs.
    run = np.array(LOWER[5:16][::-1])
    shore = np.interp(x,run[:,0],run[:,1])
    line = z-shore
    k = np.clip((x-667.)/19.,0,1)*np.clip((822.-x)/12,0,1)*np.clip((14.-abs(line))/6,0,1)
    sand_y = -21.32+line*(.082+.047*np.clip(-line/13.,0,1))+.029*np.sin(.483*x+.1*z)+.011*np.sin(x*.96)
    blend(sand_y,k)
    # Leave broad green areas between the three play circles and the paths.
    grass=[poly_at(613,103,43,11.4,.59),poly_at(643.7,127.6,17.1,11.8,.59)]
    grass_mask=mask(grass)
    stone *= 1-grass_mask
    new_areas=[[(397,-190),(442,-195),(445,-168),(435,-147),(412,-157)],
               [(475,-161),(499,-166),(529,-181),(535,-170),(505,-153),(497,-144),(477,-151)],
               poly_at(509.73,-180.75,15.34,9.76,-.599),
               poly_at(554.52,-172.52,10.14,4.55,1.1),
               poly_at(540.7,57,14,9.8,.74),poly_at(651,134.5,14.6,9.42,.59),
                [(815,113),(850,92),(870,79),(885,55),(905,80),(875,99),(838,110)],
                poly_at(887,18.3,4,23.5,-.05)]
    # Close grass gaps under the three disks. Dilate very slightly since
    # individual roadside grasses are distributed with a random offset.
    for cx,cz,r in [(597,92,10.67),(624,113,8.94),(612,101,5.84)]:
        new_areas.append([(cx+r*math.cos(a),cz+r*math.sin(a))
                           for a in np.linspace(0,math.tau,48)])
    new_links=[([(397,-190),(441,-197),(477,-185),(489,-184),(543,-218),(570,-158)],3.3),
               ([(424,-165),(449,-158),(477,-148),(503,-142),(520,-141),(552,-147),(573,-146),(618,-174)],6.2),
               ([(568,-147),(546,-182),(539,-196)],7.1),
               ([(534,-193),(556,-148)],3.1),
               ([(556,-186),(574,-192),(597,-193),(618,-178)],3.2),
               ([(585,-193),(570,-157),(573,-146)],2.86),
               ([(572,-147),(597,-118.8),(590,-106)],3.27),
               ([(583,70),(606,83),(648,111),(676,130)],3.3),
               ([(569,93),(599,112),(645,143),(674,164)],3.2),
               ([(579,95),(590,80),(597,70)],2.5),
               ([(606,112),(612,99),(624,82)],2.5),
               ([(638,135),(650,114),(658,106)],2.5),
               ([(622,114),(635,123),(651,133)],3.3),
               ([(479,-111),(485,-108)],3.5)]
    stone[:]=np.maximum(stone,mask(new_areas,new_links))
    for cx,cz,w,d,a in [(624.6,-117.9,21.5,13,-.207),(622,-154,21.5,13,-.415)]:
        area=mask([poly_at(cx,cz,w,d,a)])
        stone[:]=np.maximum(stone,area)
        for splat in [paved,dirt]:
            splat *= 1-area
    # The first crossing connects the sand to the wooden descent, rather than
    # slicing through the whole length of the beach.
    s=mask([[(681,105),(817,105),(815,118),(682,124)]])
    stone *= 1-s
    dirt *= 1-s
    paved *= 1-s
    # Keep a walkway on both sides of each tree pit. Use staggered outlines
    # to avoid removing any stone under the quay or the beacon's plinth.
    pits=[[(px+1.09*math.cos(a),pz+1.02*math.sin(a))
           for a in np.linspace(0,math.tau,18,endpoint=False)] for px,pz,_,_ in BEACON_GREEN[:2]]
    lawn=mask(pits)
    stone*=1-lawn
    paved*=1-lawn

def managed(x,z):
    return ((275<x<590 and -160<z<23) or
            (590<x<652 and -171<z<-91) or
            (518<x<898 and -62<z<130) or
            (620<x<770 and 124<z<169))

def plant(trees,paved,stone,buildings,water,x0,z0):
    x,z=trees[:,:2].T
    clear=(x>561)&(x<837)&(z>58)&(z<143)
    for cx,cz,w,d,a in [(347.4,-36,65.3,28.6,.735),(424,4,9.3,17,.735),
                         (624.6,-117.9,22.9,14,-.207),(622,-154,22.9,14,-.415),
                         (723,145,28,21,.00),(541,57,14.4,11.8,.74),
                         (884,7,5.5,73,-.04),(681,-50,13,16,.20),(785,-43,12,16,-.15)]:
        u,v=local(x,z,cx,cz,a)
        clear |= (abs(u)<w)&(abs(v)<d)
    clear |= ((x>417)&(x<589)&(z>-216)&(z< -117))
    kept=trees[~clear]
    additions=[]
    gen=np.random.default_rng(108)
    def place(x,z,k,scale):
        i,j=round(z-z0),round(x-x0)
        if max(paved[i,j],stone[i,j],buildings[i,j],water[i,j]) < .16:
            additions.append((x,z,k,scale))
    def row(a,b,step,sizes=(.7,.98),kinds=(0,0,3,4),jitter=.43):
        n=round(math.dist(a,b)/step)
        for j in range(n):
            x,z=np.array(a)+(np.array(b)-np.array(a))*j/n
            x+=gen.uniform(-jitter,jitter)
            z+=gen.uniform(-jitter,jitter)
            place(x,z,int(gen.choice(kinds)),gen.uniform(*sizes))
    row((347,-176.77),(388,-163.86),5.31,(.739,1.24))
    row((391.9,-162.4),(418,-143.27),4.6,(.858,1.298))
    row((424,-142),(450,-126.9),4.41,(.65,1.15))
    # A continuous conifer row traced on both sides of the sports grounds.
    for a,b in [((444,-155.9),(481,-140.6)),((481,-140.6),(507,-135.45)),
                ((507,-135.45),(524,-135.4)),((524,-135.4),(548.8,-141.8)),
                ((548.8,-141.8),(572,-141.2)),((572,-141.2),(596,-118.45)),
                ((443,-199.8),(481,-187.6)),((485,-187.6),(510,-204.1))]:
        row(a,b,4.82,(.26,.351),(2,),.142)
    row((581,-160),(615,-177),4.72,(.215,.373),(2,),.13)
    row((507,-155),(529,-165),5.12,(.315,.438),(2,),.21)
    # Keep a broad view from the colonnade, closing the east and west
    # sides of the glade with the dense, mixed trees on the aerial photo.
    for a,b,n in [((412,-209),(486,-195),5.31),((412,-216),(509,-214),5.15),
                  ((425,-224),(501,-226),5.73),((397,-236),(435,-229),4.63),
                  ((455,-235),(513,-242),5.11),((457,-241),(510,-254),6.02),
                  ((506,-220),(568,-253),5.01),((523,-215),(572,-246),5.12),
                  ((560,-222),(596,-252),5.39),((564,-215),(606,-238),4.93),
                  ((572,-205),(618,-224),4.48),((563,-208),(585,-214),4.97)]:
        row(a,b,n,(.65,.989),(0,0,3,3,4,4,2),1.87)
    for dx in [-7.17,7.17]:
        additions.append((492.54+.924*dx+.384*6.79,-155.77-.384*dx+.924*6.79,2,.361))
    # A row along each side of the road crossing the dam.
    for q in (7.2,19.5):
        row((481+q,8),(582+q,-95),7.15,(.56,.84),(0,3,4))
    row((597,-81),(641,-86),6.05,(.7,1.06),(0,0,3))
    row((602,-73),(658,-74),5.8,(.73,1.02))
    row((898,-60),(903,60),6.27,(.69,.99),(3,3,0))
    row((873,108),(916,100),6.,(.66,.93),(0,3))
    row((593,59),(661,104),6.2,(.21,.36),(7,))
    row((594,73),(668,123),7.8,(.41,.63),(5,5,4))
    row((575,88),(654,145),8.6,(.49,.78),(0,3,4))
    for k in range(32):
        a,b=gen.uniform(-11,67),gen.uniform(35.9,39.6)
        place(603+.831*a-.556*b,67+.556*a+.831*b,7,gen.uniform(.37,.59))
    for j in range(35):
        xx=gen.uniform(761,854)
        zz=gen.uniform(133,159)
        place(xx,zz,int(gen.choice([0,5,4,3])),gen.uniform(.43,.92))
    # Maintain a clear view of the corner entrance and the stairs.
    out=np.vstack([kept,additions,BEACON_GREEN])
    x,z=out[:,:2].T
    return out[~(((abs(x-487)<12)&(z<-115)&(z>-153)) |
                 ((abs(x-498+.236*(z+108))<3.1)&(z<-108)&(z>-144)))]
