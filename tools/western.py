"""Upper cascade, west of the centre.

The promenade, water edge, causeways and polygonal fishing pier share one
measured plan in local metres. The western pond continues into the outer
terrain. Its water level must be identical on both grids.
"""
import math
import numpy as np
from scipy import ndimage as nd
from kamyshla import poly_at,local

# The crosswalk on Zavarykina is between the reservoirs. On the north shore
# a short wooden loop over the water has two smaller round platforms.
POND=[(-860.6,332.9),(-857.6,323.),(-855.1,317.1),(-856.,310.2),(-862.2,294.5),
      (-864.2,285.2),(-859.2,273.0),(-845.,238.1),(-839.7,228.2),(-831.4,219.3),
      (-824.8,214.2),(-818.6,213.2),(-801.6,214.6),(-785.2,218.),(-768.7,217.),
      (-752.3,211.7),(-732.,201.6),(-701.,177.4),(-677.3,162.4),(-664.7,153.7),
      (-657.,154.2),(-623.6,179.3),(-595.5,205.9),(-590.2,224.3),(-613.9,256.2),
      (-766.3,401.2),(-776.7,407.4),(-787.1,405.),(-795.7,398.8),(-860.6,332.9)]
WEST=[(-1181.,656.),(-1185.,649.),(-1183.3,642.8),(-1125.,576.),(-1060.8,507.3),
      (-1010.5,450.9),(-974.5,412.8),(-941.5,378.8),(-924.,365.),(-911.,352.4),
      (-904.4,350.9),(-888.,361.2),(-866.8,377.8),(-834.,408.2),(-826.8,414.4),
      (-826.8,424.2),(-833.2,437.7),(-865.1,465.7),(-900.1,495.8),(-975.8,560.3),
      (-1123.,696.),(-1131.4,703.1),(-1136.,702.7),(-1145.,696.5),(-1181.,656.)]
DECK=[(-795.6,211.35),(-776.5,237.8),(-748.4,245.1),(-743.6,243.6),(-727.1,219.),(-751.8,206.72)]
COVES=[(-777.9,251.8),(-713.6,212.7)]
QUAY=[(-790.,428.),(-778.2,416.1),(-758.6,401.8),(-717.51,362.42),(-668.3,315.13),
      (-625.8,274.59),(-609.1,258.98),(-585.78,228.3),(-584.59,214.8),(-590.7,202.34),
      (-624.03,171.1),(-650.4,149.11),(-657.76,146.47),(-667.23,148.38),(-691.44,162.71),
      (-728.,188.76),(-747.11,198.41),(-766.12,204.5),(-782.55,206.42),(-798.4,204.63),
      (-815.6,203.5),(-828.3,206.52),(-842.76,217.97),(-850.6,231.53),(-869.83,278.36),
      (-870.43,290.55),(-862.71,312.81),(-866.33,326.78),(-864.66,336.71),
      (-825.51,377.61),(-784.43,415.36),(-779.14,416.06)]
SHORE=[(-765.,403.99),(-681.8,324.12),(-611.7,257.25),(-587.42,225.24),
       (-593.18,204.36),(-655.51,150.08),(-664.49,149.84)]
# A crescent of paths in front of the ramps on the left bank of the stream.
SPORT=[(-611.,41.),(-578.,13.),(-552.41,12.9),(-508.4,55.47),(-538.,96.),
       (-571.58,132.39),(-602.71,139.61),(-616.42,109.)]
PAVED=[(-593.97,74.62),(-567.63,43.27),(-534.25,63.83),(-529.68,76.66),
       (-558.51,111.42),(-577.,119.),(-602.87,126.24),(-608.21,100.34),(-603.45,82.)]
COURT=(-588.44,101.995,1.42)
SAN=(-710.,454.779,.772)
WALKWAYS=[
    ('sanatorium_line',9.29,'stone',QUAY[:15]),
    ('north_bank',2.94,'stone',QUAY[14:]),
    ('lookout_approach',2.88,'stone',[(-803.52,204.3),DECK[0],(-779.,209.),(-751.82,206.72),(-744.1,198.93)]),
    ('stands_lake',3.3,'stone',[(-783.,155.),(-798.,169.),(-809.3,185.7),(-816.,203.2)]),
    ('quay_stairs',4.01,'stone',[(-584.59,214.8),(-571.36,203.18),(-551.24,183.9)]),
    ('small_bridge',2.68,'stone',[(-594.2,139.4),(-568.4,132.4),(-560.6,145.8),(-549.7,156.4),(-533.,201.7)]),
    ('near_bank',3.53,'stone',[(-568.4,132.4),(-545.,109.),(-508.5,70.),(-481.,39.),(-446.,7.)]),
    ('upper_east',3.42,'stone',[(-549.7,156.4),(-543.,139.),(-498.,91.),(-485.,70.),(-460.,49.),(-428.,22.)]),
    ('skate',3.87,'stone',[(-602.7,124.5),(-571.33,115.75),(-533.1,116.3)]),
    ('sports_track',5.9,'asphalt',[(-583.07,-17.1),(-597.61,26.),(-608.8,48.),
        (-605.18,76.05),(-603.75,111.3),(-597.12,133.7),(-577.9,160.75),(-545.87,199.55)]),
    ('spa_lane',3.38,'stone',[(-697.7,407.3),(-678.,433.35),(-690.02,448.53),(-693.63,455.8)]),
    ('spa_entrance',2.9,'stone',[(-738.16,426.04),(-731.74,429.77),(-708.64,429.78),(-688.6,447.83)]),
    ('west_path',2.36,'dirt',[(-969.1,603.4),(-991.,589.),(-1051.,649.),(-1104.,692.),(-1131.,718.4)]),
    ('top_bank',2.37,'dirt',[(-918.14,341.9),(-935.,356.),(-999.,419.),(-1078.,499.),(-1142.,567.)])
]

def in_garden(x,z):
    return (-879<x<-564 and 143<z<435 and x+z< -294 and x-z> -1216) or (-628<x<-466 and -9<z<174)

def shoreline(x,z,h,points,y,width,fall):
    # Small footprints follow the water. Use a smooth transition on the
    # landward side, leaving the steep edge of the stone quay visible.
    dist=np.full_like(x,1e9,dtype=float)
    for (a,b),(c,d) in zip(points,points[1:]):
        u=(x-a)*(c-a)+(z-b)*(d-b)
        k=np.clip(u/((c-a)**2+(d-b)**2),0.,1.)
        np.minimum(dist,(x-a-k*(c-a))**2+(z-b-k*(d-b))**2,out=dist)
    k=np.clip(1.-(np.sqrt(dist)-width)/fall,0.,1.)
    h[:]+=(y-h)*k*k*(3.-2.*k)

def grade(gx,gz,hgt,stone,paved,dirt,mask,x0,z0):
    area=np.s_[int((0-z0)/2):int((725-z0)/2),:int((-348-x0)/2)]
    x,z,h=gx[area],gz[area],hgt[area]
    def blend(height,k):
        k=np.clip(k,0.,1.)
        h[:]=h+(height-h)*k*k*(3.-2.*k)
    def pad(cx,cz,rx,rz,a,y,fall):
        u,v=local(x,z,cx,cz,a)
        delta=np.hypot(np.maximum(abs(u)-rx,0.),np.maximum(abs(v)-rz,0.))
        blend(y,1.-delta/fall)
    # Separate terraces of the narrow mill stream, the lawns and the track.
    u,v=local(x,z,*COURT)
    pad(-556.4,85.07,36.64,14.61,-.819,3.54,16.3)
    pad(-555.33,95.49,32.47,6.51,-.85,3.443,12.84)
    pad(-588.44,101.995,22.17,19.74,1.42,3.81,19.66)
    pad(-565.32,75.42,14.4,13.8,-.871,3.81,12.7)
    pad(-554.26,95.03,13.98,3.37,-.871,3.19,7.88)
    shoreline(x,z,h,[(-576.,128.2),(-565.5,118.3),(-535.,85.3),(-501.,48.)],2.08,2.035,5.02)
    pad(-562.52,143.5,3.571,5.621,.742,1.772,6.072)
    pad(-547.37,159.1,5.619,7.898,.742,1.772,5.323)
    pad(-552.52,153.51,4.029,2.981,.797,1.697,1.932)
    pad(-500.9,59.56,4.166,2.637,.777,1.183,6.945)
    pad(-484.98,75.47,3.994,2.39,.777,1.183,6.167)
    pad(-603.38,104.25,18.3,5.969,1.42,3.81,10.64)
    # The end of this terrace stops before Zavarykina, whose carriageway runs on unbroken.
    pad(-720.2,409.,42.7,11.86,-.797,10.122,12.4)
    # The panoramas av_gr36 and av_gg36 put the floor of the main block about level with
    # Gorkogo: 14.9, within half a metre. The garden court leans towards the pond.
    pad(-743.7,446.6,16.1,5.2,.772,13.1,8.)
    u,v=local(x,z,*SAN)
    delta=np.hypot(np.maximum(abs(u-1.2)-15.77,0.),np.maximum(abs(v+23.6)-14.34,0.))
    blend(14.9-3.2*np.clip((-13.-v)/25.,0.,1.),1.-delta/11.7)
    pad(*SAN[:2],26.51,11.915,SAN[2],14.9,14.27)
    # The long uppermost basin retains a natural grass bank. Its water
    # continues onto the outer terrain at the same elevation.
    pad(-890.5,511.77,8.094,7.84,-.743,9.33,6.1)
    wall=mask([POND],q=2)
    inner=(wall[::2,::2][area])>.45
    dist=nd.distance_transform_edt(~inner)*2.
    near=np.clip(1.-(dist-5.67)/16.32,0.,1.)*(~inner)
    blend(4.76+np.minimum(.837,dist*.158),near)
    # Keep the whole rim and the open loop level for the walking camera.
    shoreline(x,z,h,QUAY[1:15],5.598,4.43,10.26)
    shoreline(x,z,h,QUAY[14:29],5.598,2.55,12.43)
    shoreline(x,z,h,QUAY[28:],5.598,1.738,5.817)
    shoreline(x,z,h,[(-812.,204.4),(-792.,209.75),(-753.1,204.1)],5.598,4.63,6.94)
    # Don't allow a wide pavement to raise the water bed at tight corners.
    dst=nd.distance_transform_edt(inner)*2.
    blend(4.76-np.minimum(dst*.224,2.45),inner*1.)
    plazas=[PAVED,poly_at(*COURT[:2],21.,12.613,COURT[2]),poly_at(-603.221,104.84,16.6,6.39,1.42),
            poly_at(-565.32,75.42,15.5,10.6,-.871),poly_at(-558.,96.3,17.,6.15,-.851),
            poly_at(-692.5,438.3,18.,13.2,.772),poly_at(-890.5,511.77,7.324,7.132,-.743)]
    stone[:]=np.maximum(stone,mask(plazas))
    stone[wall>.54]=0.
    # Suppress emergent plants through the planks and both landings.
    stone[:]=np.maximum(stone,mask([poly_at(-554.95,151.3,13.454,2.95,.797),
        poly_at(-492.94,67.48,12.746,2.975,.777),
        poly_at(-789.66,219.77,14.4,2.871,.945),poly_at(-743.3,210.9,13.4,2.957,.47)]))
    # A single asphalt lane along the skate plaza. No through traffic here.
    route=mask([poly_at(-603.388,104.267,23.564,2.876,1.42)])
    paved[:]=np.maximum(paved,route)

def plant(trees,x0,z0,paved,stone,bm,wm,mask):
    cleared=mask([SPORT,poly_at(-695.75,437.2,31.,18.,.772),poly_at(-890.5,511.77,8.,8.,.751),
        poly_at(-545.31,110.95,19.,97.3,.756),poly_at(-532.86,141.,21.97,4.2,-.81)],q=1)
    x,z=trees[:,:2].T
    remove=cleared[(z-z0).astype(int),(x-x0).astype(int)]>.2
    add=[]
    rng=np.random.default_rng(116765)
    def put(x,z,k,s):
        i,j=int(z-z0),int(x-x0)
        if i<1 or j<1 or i>=wm.shape[0]-1 or j>=wm.shape[1]-1:return
        if max(paved[i,j],bm[i,j],stone[i,j],wm[i,j])>.173:return
        if any((x-a)**2+(z-b)**2<6.764 for a,b,*_ in add):return
        add.append((x,z,k,s))
    for j in range(34):
        x,z=-759.9+4.837*j,415.6-4.588*j
        put(x,z,int(rng.choice([0,2,4,0,5])),rng.uniform(.587,.923))
    for j in range(17):
        # No row of birches at Yunost in av_ya_s7 and s9. The draws keep the later rows the same.
        rng.uniform(.379,.513)
    for j in range(11):
        x,z=-817.538-3.719*j,206.942+3.683*j
        put(x-13.51,z-7.922,2,rng.uniform(.545,.943))
    for j in range(20):
        x,z=-939.-7.411*j,351.62+7.343*j
        put(x+rng.uniform(-7.,9.),z+rng.uniform(-12.,4.),4,rng.uniform(.37,.715))
    for j in range(29):
        x,z=-834.1-4.96*j,468.581+4.638*j
        put(x,z,0,rng.uniform(.51,.89))
    return np.vstack([trees[~remove],add])
