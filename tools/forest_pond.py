"""The two crossings on the Osipenko approach to Gorky Park.

Control points are in local metres. The edges visible from overhead are
augmented by the views from the three banks. The cut between the crossings
is under trees. Its profile and the fork below the lodge are estimates.
"""
import math
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator, LinearNDInterpolator
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
import shapely

Y = -10.64
EAST_Y = -17.41
# White footing at the upper fork. The gazetteer and nearby geotag
# place it in this area. The position and angle use the orthophoto.
STATUE = (262.48,-209.28)
LODGE_Y = .20
# Centres, longitudinal axis towards the entrance, clear width and road level.
WEST = (244.72,-129.28,.627,.779,13.4,3.54,-9.18)
EAST = (286.61,-148.31,.2216,.97514,13.12,4.16,-15.08)
CROSSINGS = (WEST,EAST)
FORK = (237.83,-142.47)
JUNCTION = (284.36,-156.28)
SPLIT = (265.42,-99.17)
MEADOW = (282.15,-166.92)


def curve(points,step=1.36):
    s = np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
    spline = CubicSpline(s,points,bc_type="natural",axis=0)
    p=spline(np.unique(np.r_[s,np.arange(0,s[-1],step)])).round(3)
    return list(map(tuple,p[np.r_[True,np.any(p[1:]!=p[:-1],axis=1)]]))


def along(b,s):
    x,z,dx,dz=b[:4]
    return (round(x+dx*s,3),round(z+dz*s,3))


# The winding west end is concealed by flooded stems. The last two
# cross sections at x=251 meet the descending stream with a common seam.
OUTLINE = [(251,-132.57),(248.92,-131.07),(246.46,-128.18),
    (245.82,-125.07),(245.73,-122.96),(246.83,-119.55),(245.89,-116.28),
    (243.26,-112.74),(238.35,-109.52),(235.13,-108.45),(230.28,-106.98),
    (226.58,-104.53),(220.09,-101.12),(215.2,-100.43),(209.76,-100.82),
    (204.67,-102.81),(201.83,-103.67),(198.45,-104),(194.45,-104.87),
    (191.04,-104.52),(187.19,-106.61),(182.71,-111.15),(180.45,-114.9),
    (177.45,-116.21),(173.87,-115.99),(169.33,-114.27),(165.1,-114.83),
    (161.87,-114.21),(159.13,-115.16),(163.93,-117.05),(170.72,-118.49),
    (175.13,-120.26),(178.42,-124.49),(183.38,-127.39),(187.83,-129.56),
    (194.38,-130.31),(198.75,-131.61),(203.26,-133.88),(207.66,-134.44),
    (211.26,-136.01),(219.35,-136.36),(223.16,-136.03),(226.3,-136.72),
    (230.86,-135.27),(234.04,-133.21),(237.24,-132.14),(239.07,-131.06),
    (241.45,-131.19),(243.84,-132.78),(247.3,-134.97),(251,-136.1)]
POND = list(map(tuple,CubicSpline(np.arange(len(OUTLINE)), OUTLINE)(
    np.arange(0,len(OUTLINE)-.97,.5)).round(2)))
assert shapely.Polygon(POND).is_valid

# From the small pond to the stony inlet under the metal span.
CHANNEL_X = np.arange(251.,281.01,1.5)
CHANNEL_Z = PchipInterpolator([251,254,259,262.5,269,275,280,281],
                              [-134.335,-135.04,-139.7,-139.89,-140.41,-143.73,-145.9,-146.1])
HALF = 1.63+.21*np.sin(np.arange(len(CHANNEL_X))*1.56+.702)
CHANNEL = [(round(x,3),round(z,3)) for x,z in zip(CHANNEL_X,CHANNEL_Z(CHANNEL_X)-HALF)]
CHANNEL += [(round(x,3),round(z,3)) for x,z in zip(CHANNEL_X[::-1],(CHANNEL_Z(CHANNEL_X)+HALF)[::-1])]
SLOPE = (EAST_Y-Y)/30

# One trace per route, including the western approach to the upper lake.
NORTH = curve([(120.9,-123.2),(137.7,-126.09),(156.08,-129.34),(175.38,-133.64),
    (191.59,-137.43),(204.48,-139.89),(218.36,-142.04),(228.74,-142.42),FORK,
    (247.4,-145.53),(258.16,-149.5),(269.88,-153.64),(277.28,-155.24),JUNCTION])
ENTRY = [(161.36,14),(173,1),(203.14,-31.66),(236.95,-68.39),SPLIT,(277,-111.55),
         (284.35,-119.47),(290.77,-131.28)]
APPROACH = (curve([SPLIT,(261.87,-103.76),(257.76,-109.23),(252.36,-118.62),along(WEST,6.7)])
            +[along(WEST,-6.7)]+curve([(239.11,-136.63),(238.05,-139),FORK])[0:])
# Walk from the west bridge up the slope. The last bend is below the cafe
# stairs. The path forks to the writer's plinth and the rope park to its right.
FRONT = (246.15,-200.75)
TOP = (246.06,-209.84)
BEND = (270.14,-204.33)
ASCENT = curve([FORK,(238.44,-147.15),(239.54,-151.4),(239.31,-156.88),
              (239.09,-161.34),(240.41,-170.56),(241.21,-175.21),(242.76,-184.12),
              (244.66,-192.21),FRONT,(247.97,-205.22),TOP],.89)
UPHILL = curve([(239.54,-151.4),(240.81,-154.01),(243.7,-155.19),(249.33,-157.61),
                 (256.6,-163.47),(269.8,-168.87),MEADOW])
# Landing on the eastern, glazed side and the walk around its lower terrace.
LODGE = [(242.78,-200.59),(244.38,-200.66),FRONT]
LADDER = curve([(238.52,-201.62),(238.83,-206.5),(242.03,-209.52),TOP],.71)
BACK_WALK = curve([(241.21,-175.21),(232.29,-174.73),(218.94,-173.06),
                    (205.18,-177.7),(197.34,-184.29),(185.66,-194.55),
                    (155,-197.3),(137,-200.68),(115.31,-205.57),(105,-205),
                    (74,-221),(49,-231),(39,-241)],2.05)
WRITER = curve([BEND,(268.1,-203.72),(266.25,-203.08),(264.9,-203.66),
              (263.1,-204.68),(261.48,-205.48),(258.9,-206.87),(255.44,-207.5),
              (253.05,-207.08),(249.1,-208.92),TOP],.52)
UPPER_FORK = (256.56,-230.18)
HILL = curve([UPPER_FORK,(253.43,-242.53),(249.64,-264.73),(251.02,-286.84),
             (257.76,-305.89),(266.24,-326.92)],1.2)
FIRS = curve([(165.25,-253.68),(194.3,-245.38),(212.28,-235.71),
             (228.04,-230.37),(248.26,-224.65),UPPER_FORK],1.29)
CUT = curve([TOP,(247.79,-215.2),(248.26,-224.65)],.78)
CIRCUIT = curve([(304.74,-284.53),(294.55,-279.84),(281.78,-265.05),
               (281.25,-251.23),(278.47,-241.55),(280.22,-233.5),(282.18,-228.38),(283.85,-218.11),(287.69,-209.78),
               (288.2,-202.52),(286.88,-194.21),(287,-190)],1.13)
TRUSS = [JUNCTION,along(EAST,-6.56),along(EAST,6.56),(289.51,-134.53),(290.77,-131.28)]
TERRACE = curve([JUNCTION,(296.1,-160.91),(303.48,-163.2),(313.63,-165.69),
                 (322.83,-167.6),(330.86,-169.15),(335.84,-171.3),(339.98,-171.73),
                 (343.28,-171.15),(347.51,-170.69),(349.12,-170.38),(355.6,-170.17)],.73)
RAMP = curve([MEADOW,(280.5,-175.6),(278.8,-179.4),(278.6,-184.1),(277.9,-188.2),
              (275.73,-193.3),(272.57,-200.3),(271.1,-203.3),BEND,
              (268.84,-207.1),(267.05,-210),(266.4,-212),(265.75,-215.3),
              (265.26,-219.3),(264.3,-221.5),(262.9,-223.8),UPPER_FORK],.77)
SPUR = curve([MEADOW,(283.17,-161.51),JUNCTION])
SOUTH = curve([(290.77,-131.28),(295,-127.53),(303.46,-121.95),(316.99,-112.11),
               (331.46,-103.31),(349.13,-86.89),(368.24,-72.85),(381.88,-62.96)])
EAST_LINK = curve([(277,-111.55),(287.17,-112.66),(299.13,-111.69),
                   (317.43,-107.91),(331.46,-103.31)])
LANES = [
    ("osipenko_bridge",3.58,"stone",APPROACH),
    ("gorky_wood",3.17,"stone",ASCENT),
    ("statue_bend",3.14,"stone",WRITER),
    ("writer_cut",2.32,"stone",CUT),
    ("terrace_return",2.67,"stone",BACK_WALK),
    ("forest_high",1.94,"dirt",HILL),
    ("forest_cross",2.22,"dirt",FIRS),
    ("ropes_bend",2.09,"dirt",CIRCUIT),
    ("lodge_cross",3.28,"stone",UPHILL),
    ("lodge",2.44,"stone",LODGE),
    ("steps_walk",2.36,"stone",LADDER),
    ("lake_truss",3.62,"stone",TRUSS),
    ("lake_bank",4.35,"stone",TERRACE),
    ("sports_link",2.82,"stone",EAST_LINK),
]


def realign(roads):
    # Existing OSM ways share portions with the reconstructed waterfront.
    # Trim these rather than layering several parallel footpaths on the hill.
    for road in roads:
        r=road["id"]
        pts=road['pts']
        if r==94550895: road.update(pts=[p for p in pts if p[0]<119]+NORTH,w=3.67)
        elif r==94550844: road.update(pts=RAMP,w=3.61)
        elif r==94550883: road.update(pts=SPUR,w=3.58)
        elif r==79429115: road.update(pts=ENTRY,w=4.14)
        elif r==96557062: road.update(pts=pts[:-1]+[MEADOW])
        elif r==540340287: road.update(pts=pts[:8])
        elif r=='upper_south': road.update(pts=SOUTH+[p for p in pts if p[0]>382])
        elif r=='upper_prom': road.update(pts=TERRACE[-1:]+[p for p in pts if p[0]>357])
        elif r=='grove':
            # Secondary branch comes off the promenade above the playgrounds.
            road.update(pts=curve([(130.4,-265.76),(153.55,-273.44),(182.71,-270.3),
                              (213.64,-258.77),(238.38,-242.19),UPPER_FORK]))
        elif r=='fair_promenade':
            road.update(pts=curve([(85.32,-308.03),(92.22,-300.4),(96.37,-295.53),
                            (103.5,-284.47),(116.3,-274.27),(130.4,-265.76),
                            (153.14,-255.15),(165.25,-253.68),(183.25,-242.69),
                            (201.99,-227.8),(208.17,-220.65),(216.74,-220.48),
                            (233.42,-217.6),(242.03,-209.52)]))
        elif r=='lane': road.update(pts=pts[:-1]+[(137.7,-126.09)])
    roads[:]=[r for r in roads if r['id'] not in (531950010,'upper_approach')]
    assert all(len(r["pts"])>=2 for r in roads)


def section(px,pz,x,z,dx,dz,*_):
    return (px-x)*dx+(pz-z)*dz,(px-x)*dz-(pz-z)*dx


def sample(path,step=.23):
    length=np.linalg.norm(np.diff(path,axis=0),axis=1)
    return np.concatenate([np.linspace(a,b,1+math.ceil(d/step),endpoint=False)
                           for a,b,d in zip(path,path[1:],length)]+[np.asarray(path[-1:])])


def limits(x,z):
    return ((x>152)&(x<361)&(z<-89)&(z>-200) |
            (x>202)&(x<281)&(z<-180)&(z>-228) |
            (x>224)&(x<267)&(z<-66)&(z>-90))


# The west and east ends have very different freeboard. Use the same
# long sections to form the ground, the footway approaches and the decks.
def grade(gx,gz,hgt,wm,wl,stone,dirt,wood,lawn,mask,x0,z0,upper):
    sl=np.s_[(-248-z0)//2:(-24-z0)//2,(94-x0)//2:(374-x0)//2]
    x,z,y=gx[sl],gz[sl],hgt[sl]
    query=np.stack((x,z),axis=-1)

    def smooth(k):
        a=np.clip(k,0,1)
        return a*a*(3-2*a)

    def blend(height,k):
        y[:]+=(height-y)*smooth(k)

    def line(path,levels,width=3.6,rim=5.3):
        points=sample(path)
        dist,ix=cKDTree(points).query(query)
        a=np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
        if np.isscalar(levels):level=levels
        else:
            breaks=[np.argmin(np.sum((points-[u,v])**2,axis=1)) for u,v,h in levels]
            level=PchipInterpolator(a[breaks],np.array(levels)[:,2])(a[ix])
        blend(level,1-(dist-width*.5-.48)/rim)

    def shore(outline):
        p=shapely.Polygon(outline)
        assert p.is_valid
        inside=shapely.contains_xy(p,x,z)
        dist=cKDTree(sample(outline+[outline[0]],.12)).query(query)[0]
        return np.where(inside,-dist,dist)

    def pad(cx,cz,w,d,h,edge):
        blend(h,1-np.hypot(np.maximum(0,abs(x-cx)-w),np.maximum(0,abs(z-cz)-d))/edge)

    # Reconstruct a continuous valley from the two water levels. This
    # removes the near-vertical join of the old DEM with the promenade.
    points=np.array([
        (122,-140,-1.92),(123,-124,-4.41),(127,-93,-8.32),
        (155,-132,-7.56),(151,-120,-9.17),(160,-101,-9.18),(152,-163,2.77),
        (181,-140,-8.35),(174,-128,-9.77),(177,-105,-9.74),(176,-86,-8.75),
        (203,-109,-10.78),(211,-133,-10.82),(196,-82,-8.31),
        (217,-97,-10.09),(230,-74,-9.44),(251,-75,-10.43),(277,-83,-11.6),
        (196,-145,-8.46),(205,-163,-4.75),(193,-186,.77),(171,-187,4.27),
        (219,-144,-9.54),(225,-161,-6.59),(225,-188,LODGE_Y),(229,-215,1.04),
        (238,-142,-9.29),(245,-160,-7.42),(245,-180,-5.22),(249,-204,-1.82),
        (266,-201,-4.74),(260,-178,-7.12),(274,-180,-9.28),
        (245,-112,-10.11),(258,-108,-10.91),(263,-95,-11.55),
        (259,-129,-11.98),(269,-126,-12.17),(280,-131,-13.93),
        (265,-147,-13.23),(275,-154,-13.96),(277,-170,-11.13),
        (282,-113,-13.68),(291,-128,-14.92),(286,-137,-15.31),
        (291,-152,-15.09),(291,-162,-14.75),(288,-170,-11.74),
        (295,-181,-9.28),(305,-174,-9.93),(302,-160,-15.65),
        (323,-168,-16.24),(335,-170,-16.58),(309,-120,-15.87),
        (314,-111,-15.08),(323,-105,-14.9),(318,-90,-13.65),
        (335,-85,-13.84),(358,-96,-16.68),(355,-171,-16.25)])
    rough=LinearNDInterpolator(points[:,:2],points[:,2])(x,z)
    field=gaussian_filter(np.where(np.isnan(rough),y,rough),1.37)
    blend(field,np.minimum.reduce([(x-123)/26,(347-x)/27,(z+204)/22,(-z-70)/20]))
    west=shore(POND)
    east=shore(upper)
    blend(Y+np.clip(west*.194,-2.14,1.15),1.-(west-4.1)/7.6)
    blend(EAST_Y+np.clip(east*.345,-2.4,2.26),1.-(east-3.68)/6.7)

    line(ENTRY[2:],[(203,-32,-7.85),(237,-68,-9.56),(*SPLIT,-11.52),
                   (277,-111.55,-13.16),(284,-119,-14.35),(290.77,-131.28,-15.06)],4.13,9.)
    line(APPROACH,[(*SPLIT,-11.52),(257,-110,-10.28),(251,-121,-9.22),
                   (249,-124,-9.22),(240,-134,-9.22),(*FORK,-9.24)],3.8,5.42)
    line(NORTH,[(121,-123,-2.36),(139,-126,-5.43),(158,-130,-8.17),
                (176,-133,-9.48),(202,-139,-9.81),(225,-142,-9.79),(*FORK,-9.24),
                (244,-145,-9.83),(252,-148,-10.93),(267,-153,-13.11),
                (278,-155,-14.84),(*JUNCTION,-15.12)],4.,5.2)
    line(SOUTH,[(290.77,-131.28,-15.06),(303,-122,-15.48),(317,-112,-16.07),
                (333,-101,-16.61),(357,-86,-16.736),(380,-62,-16.736)],4.1,8.)
    line(EAST_LINK,[(277,-111.55,-13.16),(295,-112,-14.49),
                    (317.43,-107.91,-15.38),(333,-101,-16.61)],2.8,5.)
    # Let the bridge walk reach the foot of the stairs without putting it
    # through the lower flight. The new fork sits above the coach-house bend.
    line(BACK_WALK,[(241,-175,-5.76),(228,-174,-5.18),(217,-173,-4.31),
          (207,-176,-2.38),(197,-184,.07),(186,-195,2.77),(167,-197,5.86),
          (139,-201,9.33),(105,-205,13.55),(74,-221,16.86),(49,-231,20.0),(39,-241,21.3)],3.46,7.36)
    line(ASCENT,[(*FORK,-9.24),(239,-153,-8.09),(239,-161,-7.24),
          (241,-175,-5.76),(243,-184,-4.63),(244.66,-192.21,-3.84),
          (*FRONT,-3.1),(248,-205,-2.43),(*TOP,-1.77)],3.62,6.21)
    line(UPHILL,[(239,-151,-8.19),(244,-155,-7.82),(250,-158,-7.84),
                 (258,-164,-8.54),(270,-169,-10.62),(*MEADOW,-12.53)],3.68,6.1)
    line(RAMP,[(*MEADOW,-12.53),(280.5,-175.6,-10.98),(278,-184,-8.81),
               (275.73,-193.3,-6.53),(272.57,-200.3,-4.57),(*BEND,-3.39),
               (267,-210,-2.55),(265,-219,-1.77),(*UPPER_FORK,-.58)],4.13,7.1)
    line(WRITER,[(*BEND,-3.39),(266.25,-203.08,-3.19),(263,-205,-2.84),
                 (259,-207,-2.22),(253,-207,-2.05),(*TOP,-1.77)],3.31,4.6)
    line(CUT,[(*TOP,-1.77),(248.26,-224.65,-.88)],2.48,4.68)
    line(SPUR,[(*MEADOW,-12.53),(*JUNCTION,-15.12)],3.86,3.8)
    line(TERRACE,[(*JUNCTION,-15.12),(296,-161,-15.213),(306,-164,-15.714),
                  (317,-166,-16.253),(327,-168,-16.47),(340,-172,-16.676),
                  (349,-170,-16.734),(355.6,-170.17,-16.735)],4.64,4.72)
    # Landings under the three benches beside the lilac painted wall.
    for seat in furniture()['seats'][-3:]:
        sx,sz=seat['x'],seat['z']
        tx,tz=round((sx-94)/2),round((sz+248)/2)
        pad(sx,sz,.942,.527,float(y[tz,tx]),1.47)
    # Flat stone footing with grass around it, raised a little above the
    # two arms of the fork. The taper leaves the eastern asphalt undisturbed.
    # The ratio of feet to roof height in the night view implies a
    # low rise, nearly level with the ascending east walk.
    pad(*STATUE,1.69,1.52,-2.729,2.81)
    line(LADDER,[(238.52,-201.62,-2.046),(239,-207,-1.943),(*TOP,-1.77)],2.51,2.2)
    # Ground follows both flights. Keep the gridded samples a few centimetres
    # under the tread surfaces, including where they meet the landings.
    pad(222.5,-198,9.5,12,LODGE_Y,9.21)
    pad(217,-206,8.5,9.55,LODGE_Y,6.71)
    tread=np.interp(x,[231.94,236.94,240.,242.8,244.4,246.15],
                    [LODGE_Y,-2.116,-2.07,-3.16,-3.16,-3.10])
    tread-=np.where((x>232)&(x<236.9),.103,0.)
    blend(tread,np.minimum((246.36-x)/1.44,np.minimum((x-222)/3.2,(8.97-abs(z+201.03))/5.17)))
    # Smooth the east-facing embankment between plinth, front terrace and path.
    line(LODGE,-3.16,2.97,1.74)
    pad(224.5,-197.89,6.95,11.76,LODGE_Y,.94)
    # Blend the two steep approaches into a continuous camber on the 2 m
    # height grid. Keep the stone steps, the level plinth and the bank fixed.
    falloff=np.clip((x-244.)/6.,0.,1.)*np.clip((285.-x)/4.,0.,1.)
    falloff*=np.clip((z+233.)/9.,0.,1.)*np.clip((-z-174.)/14.,0.,1.)
    fixed=np.clip(np.hypot(x-STATUE[0],z-STATUE[1])-1.94,0,1)
    softening=np.maximum(falloff,np.clip((x-245.)/2.,0,1)*np.clip((252.-x)/3.,0,1)*
                           np.clip((z+210.)/4.,0,1)*np.clip((-z-200.9)/2.,0,1))*fixed
    for _ in range(5):
        y[:]+=(gaussian_filter(y,.699)-y)*softening
    # The last upper tread crosses a grid diagonal at its south corner.
    # Lift the deck clear of the sampled ground across the whole landing.
    landing=(x>=236)&(x<=238)&(z>=-204)&(z<=-198)
    y[landing]-=np.where(z[landing]==-198,.08,.16)
    # Form each road crest before cutting the narrow channel below it.
    for b in CROSSINGS:
        u,v=section(x,z,*b)
        blend(b[6]-.041,np.minimum((b[4]*.5+5.-abs(u))/3.52,(6.4-abs(v))/3.6))

    # Submerged surfaces remain continuous where the three meshes meet.
    channel=np.maximum(abs(z-CHANNEL_Z(np.clip(x,251,281)))-1.75,np.maximum(251-x,x-281))
    slope_y=Y+np.clip((x-251)*SLOPE,EAST_Y-Y,0.)
    blend(slope_y+np.clip(channel*.55,-1.12,1.75),1-(channel-1.42)/3.48)
    sw=1.-smooth((x-247.2)/3.85)
    se=smooth((x-281)/2.86)
    blend(Y+np.clip(.194*west,-2.14,1.13),sw*(1-(west-.74)/3.69))
    steep=np.clip((340.-x)/32.,0,1)
    blend(EAST_Y+np.clip((.217+.203*steep)*east,-2.4,.69+1.66*steep),
          se*(1-(east-1.22)/3.08)*smooth((359.-x)/24.))
    # Concrete abutments and the road surface meet at the ends. Stay
    # below the whole deck to avoid clipping through planks or asphalt.
    for b in CROSSINGS:
        u,v=section(x,z,*b)
        half=b[4]*.5
        blend(b[6]-.043,np.minimum((abs(u)-half+3.46)/2.18,
              np.minimum((half+3.64-abs(u))/2.1,(4.29-abs(v))/1.72)))
        footprint=(abs(u)<half+1.42)&(abs(v)<3.54)
        y[footprint]=np.minimum(y[footprint],b[6]-.042)

    # wetness, paper map and vegetation share the same water outlines
    wm[:]=np.maximum(wm,mask([CHANNEL]))
    wl.append(dict(y=Y,poly=CHANNEL,stream=True,slope=round(SLOPE,7),start=251))
    m=np.s_[-213-z0:-70-z0,139-x0:368-x0]
    zz,xx=np.mgrid[-213:-70,139:368]
    edge=cKDTree(sample(POND,.48)).query(np.stack((xx,zz),axis=-1))[0]
    lake=edge<4.
    wood[m]*=1-.91*lake
    lawn[m][lake]=1
    # The east bank and upper landing are kept mown. The southern and
    # western sides of the dark pool are fringed with woodland.
    shoulder=((xx>276)&(zz>-175)&(zz<-116)&(xx<367))|((xx>194)&(xx<240)&(zz<-132)&(zz>-144))
    wood[m][shoulder]=0
    lawn[m][shoulder]=1
    dirt[m]=np.maximum(dirt[m],np.clip(2.07-edge,0,1)*.52*(1-wm[m]))
    # Avoid exposing the graded path mask on the two banks beneath a span.
    for b in CROSSINGS:
        u,v=section(xx,zz,*b)
        stone[m][(abs(u)<b[4]*.5-1.1)&(abs(v)<b[5]*.5+1.)]=0
    island=np.hypot(xx-STATUE[0],zz-STATUE[1])
    lawn[m][island<5.38]=1.
    wood[m][island<5.38]=0.
    dirt[m]=np.maximum(dirt[m],np.clip(1.81-island,0,1)*.92)


def soil(dirt,stone,wm,x0,z0):
    """Bare ground added once the trees stand, so their random sequence is kept."""
    m=np.s_[-213-z0:-70-z0,139-x0:368-x0]
    zz,xx=np.mgrid[-213:-70,139:368]
    edge=cKDTree(sample(POND,.48)).query(np.stack((xx,zz),axis=-1))[0]
    # Trodden clay between the asphalt and the water at the east end.
    clay=np.clip((7.2-edge)/2.6,0,1)*np.clip((xx-244.)/2.5,0,1)*np.clip((zz+124.)/3.,0,1)*np.clip((-103.-zz)/4.,0,1)
    speck=gaussian_filter(np.random.default_rng(243).normal(size=clay.shape),1.07)
    patch=np.clip(.08+1.37*speck+.47*(edge<2.9),0,.79)
    dirt[m]=np.maximum(dirt[m],clay*patch*(1-wm[m])*(stone[m]<.2))
    island=np.hypot(xx-STATUE[0],zz-STATUE[1])
    dirt[m]=np.maximum(dirt[m],np.clip((3.6-island)/1.7,0,1)*.71*(stone[m]<.2))


# Small furniture on the two uphill sides. The wall space behind each
# bench, and the framing of the path beside the statue, follow the photos.
def offset(path,axis,a,b,gap,step=1.86):
    path=np.array(path)
    path=path[np.argsort(path[:,axis])]
    coord,ind=np.unique(path[:,axis],return_index=True)
    f=PchipInterpolator(coord,path[ind,1-axis])
    sign=1 if b>a else -1
    u=np.linspace(a,b,max(2,math.ceil(abs(b-a)/step)+1))
    v=f(u)
    d=f.derivative()(u)
    dy=gap/np.sqrt(1.+d*d)
    p=np.stack((u-dy*d,v+dy),axis=-1)
    return p[:,::1 if axis==0 else -1].round(3).tolist()


def furniture(stand=False):
    # stand=True returns the layout around which the wood was first planted.
    # Moving a bench then leaves the random sequence of the trees alone.
    walls=[]
    for path,axis,a,b,gap,rise in [
        (NORTH,0,158,225.4,-3.45,.78),(NORTH,0,245,273.9,-2.36,.71),
        (TERRACE,0,293.41 if stand else 288.9,331.52,-3.34,1.014),
        (TERRACE,0,331.1,350.5,-2.391,1.515),
        (ASCENT,1,-145.9,-170.48,-2.29,.72),
        (ASCENT,1,-179.3,-194.5,-2.53,.61),
        (RAMP,1,-197.46,-174.98,-2.38,.54),
        (SPUR,1,-166.92,-159.46,-2.24,1.13)]:
        walls.append([[u,v,rise] for u,v in offset(path,axis,a,b,gap)])
    # Square change of face beside the bend, visible from the east.
    walls[3]=[[331.21,-173.01,1.04],[332.59,-173.72,1.16],[334.19,-173.84,1.26],
              [336.75,-174.18,1.33],[339.04,-174.32,1.434],[341.46,-173.91,1.431],
              [343.81,-173.69,1.43],[344.25,-174.97,1.38],[344.94,-177.58,1.19],
              [345.22,-178.72,1.07]]
    seats=[]
    for path,gap,points in [(NORTH,-2.596,[169.41,184.86,199.63,215.28]),
                            (TERRACE,-2.384,[300.612,309.62,318.314] if stand else [290.71,308.4,321.3])]:
        for x in points:
            a,p,b=np.array(offset(path,0,x-.61,x+.61,gap,.63))
            ax,az=(b-a)/np.linalg.norm(b-a)
            seats.append(dict(x=p[0],z=p[1],dx=round(-az,3),dz=round(ax,3),name="",view=0))
    lamps=[]
    for path,axis,at,gap in [
        (NORTH,0,[160.5,179.1,194.91,209.86,221.83],-2.51),
        (NORTH,0,[252.6,270.8],2.42),
        (ASCENT,1,[-148.94,-164.89,-180.64,-193.58],2.42),
        (RAMP,1,[-185.01,-198.02],2.57),
        (APPROACH[0:14],1,[-108.52],2.48),
        (ENTRY,0,[242.67,259.27],2.72),
        (TERRACE,0,[297.32,320.86,330.31],-2.693),
        (SOUTH,0,[300.67,320.14],2.53)]:
        for v in at:
            a,b=np.array(offset(path,axis,v-.58,v+.58,gap))
            dx,dz=b-a
            lamps.append([*np.round((a+b)*.5,2),round(math.atan2(dz,dx)+
                       (math.pi*.5 if axis==0 else 0)+(math.pi if gap<0 else 0),3),0])
    # Stone parapet on the left of the uphill walk as seen from the lower fork.
    walls.append(([] if stand else [[269.94,-198.86,.593]])+[[268.05,-200.04,.623],[266.27,-201.33,.652],[264.9,-202.29,.681],
                  [263.25,-203.28,.678],[261.57,-204.2,.642],[259.27,-205.57,.601],
                  [257.11,-205.93,.567],[254.68,-205.84,.517],[253.29,-205.49,.473]])
    lamps.extend([[260.27,-208.24,2.048,0],[249.49,-211.63,2.061,0]] if stand else
                 [[254.03,-210.53,1.72,0],[232.93,-219.87,1.6,0]])
    lamps.extend([[265.95,-221.72,-2.36,0]])
    return dict(crossings=CROSSINGS,statue=STATUE,walls=walls,seats=seats,lamps=lamps)


def trees(tr,way,wm,x0,z0,fittings):
    x,z=tr[:,:2].T
    # Open the long view over the main bridge, leaving the nearby woodland
    # standing. Keep tall trunks at the west end and the thinner trees
    # between the lodge and statue.
    mask=((x>151)&(z<-89)&(x<289)&(z>-200) |
          (x>203)&(z<-181)&(x<268)&(z>-222) |
          (x>=279)&(x<361)&(z>-175.12)&(z<-126) |
          (x>226)&(x<266)&(z<-68)&(z>-94))
    keep=tr[~mask]
    rng=np.random.default_rng(94550895)
    paths=cKDTree(np.concatenate([sample(p,.62) for p in (NORTH,ENTRY,APPROACH,ASCENT,UPHILL,
                                              LODGE,LADDER,WRITER,BACK_WALK,CUT,HILL,FIRS,CIRCUIT,TRUSS,TERRACE,RAMP,SPUR,SOUTH,EAST_LINK)]))
    present=fittings
    fittings=furniture(stand=True)
    fixed=[item[:2]for item in fittings["lamps"]]+[(s["x"],s["z"]) for s in fittings["seats"]]
    wall=cKDTree([p[:2]for w in fittings['walls']for p in w])
    planted=[]
    furniture_tree=cKDTree(fixed)

    def try_plant(x,z,k,s,force=False):
        if not (151.5<x<352.15 and -222<z<-70.62):return
        if 207.03<x<232.6 and -216.97<z<-184.63:return
        if 231.1<x<245.42 and -204.75<z<-197.23:return
        if not force:
            if x>322 and z>-119:return
            if 229.41<x<277 and -212.53<z<-195.87:return
            if 230.04<x<243 and -184<z<-151.11 and k!=7:return
            if 280.46<x<332 and z<-119 and z> -161.97-.118*(x-286):return
            if 158<x<246 and -141.79<z<-112.05 and x>179 and z> -143:return
            if 278.5<x<313.4 and z<-172.8:return
            if 239<x<252 and -125.06<z<-108:return
            if math.dist((x,z),STATUE)<5.5 or math.dist((x,z),(295.6,-182.1))<10:return
            if (wm[int(z-z0),int(x-x0)]>.1 or way[int(z-z0),int(x-x0)]>.15):return
            if paths.query((x,z))[0]<(2.66 if k==7 else 3.46):return
            if furniture_tree.query((x,z))[0]<2 or wall.query((x,z))[0]<.95:return
            for b in CROSSINGS:
                u,v=section(x,z,*b)
                if abs(u)<b[4]*.5+3. and abs(v)<5.5:return
            nearest=1.29 if k==7 else 3.2
            if any((x-a)**2+(z-b)**2<nearest**2 for a,b,_,_ in planted):return
        planted.append((x,z,k,s))

    # Thin submerged trees are modelled separately, with bare lower boughs.
    for p in [
        (179.24,-116.01,0,1.03),(184.48,-109.09,3,1.04),(190.56,-105.3,1,1.01),
        (201.67,-102.3,4,1.25),(208.41,-99.98,0,1.11),(217.47,-98.38,1,1.06),
        (223.66,-101.67,3,1.31),(227.83,-104.46,0,.94),(236.49,-106.98,4,1.23),
        (175.83,-122.96,8,.95),(190.92,-130.21,9,.91),(244.43,-114.96,9,.31),
        (232.33,-176.33,1,.95),(233.05,-166.92,0,1.04),(235.67,-157.61,1,1.06),
        (234.04,-152.27,0,1.02),(245.73,-169.09,4,1.21),(248.09,-165.17,0,.95),
        (276.03,-140.71,0,.915),(277.68,-131.42,3,1.07),(272,-115.3,4,1.18),
        (258.4,-118.02,0,1.06),(257.18,-122.49,3,1.19),
        (202.94,-146.76,3,1.13),(191.98,-143.73,3,1.33),(217.7,-148.58,4,1.19)]:
        try_plant(*p,True)

    for i in range(2185):
        x,z=rng.uniform(151.8,331.1),rng.uniform(-199.86,-72.)
        if x>288.9 and (z<-169 or z>-123):continue
        if z>-89.64 and not 226<x<266:continue
        kind=int(rng.choice([0,0,0,3,3,4,4,4,1,1,5]))
        try_plant(x,z,kind,rng.uniform(.757,1.337))
    for i in range(1537):
        x,z=rng.uniform(152,319),rng.uniform(-197,-93)
        if z>-166 and x>283:continue
        if x>266 and z<-185:continue
        if ((z>-113 and x>180 and x<225) or x<208 or z<-154 or x>265 or -131<z<-119):
            try_plant(x,z,7,rng.uniform(.31,1.07))
    # Keep the glazed gable in the opening, framed by the line of mature
    # larches and pale trunks below the wall in the night photograph.
    for tree in [(240.35,-189.14,0,.941),(247.29,-192.64,4,.912),
                 (257.61,-201.96,4,1.053),(251.24,-202.28,4,.879),
                 (254.75,-204.03,0,1.062),(232.62,-191.41,0,1.25),
                 (234.96,-196.43,4,.79),(237.02,-196.85,0,1.212),
                 (246.97,-213.81,0,.895),(264.08,-214.86,3,1.188),
                 (258.84,-213.41,0,1.231),(254.18,-211.64,4,1.212),
                 (271.76,-211.02,0,1.057),(259.4,-215.66,9,.765),
                 (257.2,-211.04,9,.934),(262.79,-215.45,0,.998)]:
        u,v=tree[:2]
        if paths.query((u,v))[0]>2.14 and furniture_tree.query((u,v))[0]>1.16:try_plant(*tree,True)
    # This additional sample set has its own seed to keep the shore unchanged.
    high=np.random.default_rng(94550844)
    for i in range(624):
        j=7 if i%3==0 else int(high.choice([0,0,3,3,4,4,1]))
        sx,sz=high.uniform(203,268),high.uniform(-222,-184)
        if 225<sx<271 and -216<sz<-192.51 and (j!=7 or sz<-195.5):continue
        try_plant(sx,sz,j,high.uniform(.67,1.27))
    # Grey alders on the waterline and a hazel belt overhanging the wall.
    # Restrict lilac to a few sheltered groups, rather than a repeating
    # patch of pale flowers under every tree.
    for j,(x,z,k,s) in enumerate(planted):
        if k==7 and (x>168 or z<-136 or rng.random()>.13):
            planted[j]=(x,z,9,s*rng.uniform(1.,1.76))
        if k in (3,4) and z>-154 and x<260 and rng.random()<.33:
            planted[j]=(x,z,10,s*rng.uniform(.91,1.31))
    for a,b,nx,nz in [(160,223,1.06,5.02),(287,344,1.16,5.52)]:
        path=NORTH if a<200 else TERRACE
        for line in (0.,3.34):
            for x,z in offset(path,0,a,b,-nz-line,nx):
                if math.hypot(x-301,z+179)<8.7:continue
                x+=rng.uniform(-.731,.731)
                z-=rng.uniform(-1.133,1.273)
                if way[int(z-z0),int(x-x0)]>.16:continue
                st=rng.uniform(.731,1.344)
                if rng.random()<.19 and line==0:continue
                kind=10 if line>0 and rng.random()<.19 else 9
                try_plant(x,z,kind,st,True)
    for x,z in [(191.9,-107.91),(197.26,-104.24),(187.91,-110.33),(178.11,-115.97),
                (215.13,-97.71),(221.81,-99.58),(185.38,-124.77),(235.13,-104.85),
                (233.56,-110.17),(273.38,-121.16),(280.04,-140.41),(276.82,-137.31)]:
        try_plant(x,z,10,rng.uniform(1.02,1.33),True)
    # A thicker stand behind the mosaic and a few soft-edged clumps on
    # the west bank. Leave the sight line from the statue to the gable.
    for cx,cz,r,count in [(254,-172,10.6,36),(268,-137,7.88,21),
             (275.5,-150.2,5.14,18),(264,-123.6,7.54,16),
             (277.8,-164.66,6.42,19),(291.1,-173,3.8,14),(318.7,-184.53,7.92,27),
             (182,-111.,9.2,19),(209,-97.24,8.71,20),(225.83,-98.61,8.5,26),
             (234.24,-102,3.33,10),(235.8,-161.17,2.4,6)]:
        for i in range(count):
            angle=rng.uniform(0.,2*math.pi)
            size=r*math.sqrt(rng.random())
            x,z=cx+size*math.cos(angle),cz+size*math.sin(angle)
            if paths.query((x,z))[0]<2.91 or wm[int(z-z0),int(x-x0)]>.11:continue
            if math.hypot(x-301,z+179)<8.9:continue
            kind=int(rng.choice([9,9,9,9,10,3]))
            try_plant(x,z,kind,rng.uniform(.654,1.546) if kind==9 else rng.uniform(.76,1.21),True)
    for a,z in [(297,-169.06),(311.34,-170.09),(317.12,-173.03),(322.13,-172.64),
                (325.66,-175.74),(329.42,-174.46),(334.56,-176.76),(341.41,-176.27),
                (343.92,-179.54),(346.92,-176.39),(350.88,-177.93),
                (294.44,-167.33),(291.19,-166.43),(287.63,-165.38)]:
        try_plant(a,z,4,rng.uniform(1.256,1.558),True)
    # Open ground at the east end of the small pond and around the switchgear
    # behind the plinth. Applied last so the rest of the stand stays as it was.
    def cleared(x,z):
        return (237.5<x<257 and -125.06<z<-100.5-(x-236)*.13 or
                math.dist((x,z),(259.3,-215.2))<1.5)
    spots=cKDTree([q[:2] for q in present["lamps"]]+[(q["x"],q["z"]) for q in present["seats"]])
    masonry=cKDTree([q[:2] for w in present["walls"] for q in w])
    # Move these trees up the slope instead of dropping them. The number and
    # order stay the same, so no other tree in the town changes its shape.
    move=np.random.default_rng(147)
    for i,(x,z,k,s) in enumerate(planted):
        if not (cleared(x,z) or spots.query((x,z))[0]<=1.16 or masonry.query((x,z))[0]<=.6):continue
        for attempt in range(4000):
            u,v=move.uniform(172.,226.),move.uniform(-196.,-147.)
            if 205<u and v<-182 or paths.query((u,v))[0]<3.7 or spots.query((u,v))[0]<2.2 or masonry.query((u,v))[0]<1.3:continue
            if wm[int(v-z0),int(u-x0)]>.1 or way[int(v-z0),int(u-x0)]>.15:continue
            if min((u-a)**2+(v-b)**2 for a,b,_,_ in planted)<2.1**2:continue
            planted[i]=(u,v,k,s)
            break
        else:raise AssertionError('no room for a moved tree')
    return np.vstack((keep,planted))


def _wayside(path,shift):
    """Ground on one side of a walk, used to leave its edge without a kerb."""
    from shapely import Polygon
    other=[(x+shift[0],z+shift[1]) for x,z in path]
    return Polygon(list(path)+other[::-1]).buffer(0)


# A shared outline for concrete edging and flush asphalt. Buffer the union
# once so neither a through route nor an entrance is blocked by a stray curb.
def path_surface(roads,target):
    from PIL import Image,ImageDraw
    from shapely import LineString,Polygon,Point,box
    from shapely.affinity import scale,translate
    use={94550895,79429115,94550844,94550883,'squirrel','upper_south','lake_truss',
         'lake_bank','lodge','lodge_cross','steps_walk','gorky_wood','sports_link',
         'osipenko_bridge',96557062,'upper_prom','grove','lane','rot_approach','forest_fork',94550848}
    use.update(r['id'] for r in roads if str(r['id']).startswith('campus_'))
    rect=box(126,-240,370,-36)
    strips=[]
    for r in roads:
        if r['id'] not in use and not (r['surf']=='stone' and r['kind'] in ('path','footway','pedestrian')):continue
        axis=LineString(r['pts']).intersection(rect.buffer(7))
        if not axis.is_empty:strips.append(axis.buffer(r["w"]*.5,quad_segs=12))
    # Flush shoulder at the lower end of the fieldstone wall and the
    # right-hand turn. There is no wedge of unpaved ground in this view.
    strips.append(Polygon([(263.04,-203.37),(264.74,-202.51),(266.21,-201.59),
                            (267.99,-200.32),(270.65,-198.83),(271.44,-197.99),
                            (273.46,-198.84),(271.61,-203.75),(267.26,-204.43),
                            (264.9,-204.39)]))
    strips.append(Point(301,-179).buffer(8.15,quad_segs=28))
    for seat in furniture()['seats'][-3:]:
        p=Point(seat['x'],seat['z'])
        strips.append(p.buffer(1.31,quad_segs=7))
    foot=shapely.union_all(strips).buffer(.81).buffer(-.81).simplify(.011)
    assert foot.is_valid
    # Pink and pale-cream concrete blocks above the stony bank.
    block=Polygon([(300.32,-168.03),(356.94,-180.2),(368.91,-166.54),(367.2,-154.01),(302.52,-154.86)]).intersection(foot)
    blocked=[]
    for b in CROSSINGS:
        blocked.append(LineString([along(b,-b[4]*.5+.19),along(b,b[4]*.5-.19)]).buffer(b[5]*.5+.73,cap_style='flat'))
    blocked=shapely.union_all(blocked)
    coastal=foot.difference(blocked)
    extent=box(164,-174.,326.,-49.).difference(
        shapely.union_all([box(151,-182.,232.,-121.),box(256,-163.6,279.9,-146.3),
                           box(296.21,-185.,336.,-158.36), box(223,-201,234,-150),
                           box(263,-155.,280.,-146.5)]))
    marked=foot.boundary.intersection(extent).difference(blocked)
    marked=marked.union(foot.boundary.intersection(box(246.4,-223.78,278.58,-181.71)).difference(
                       shapely.union_all([box(250,-206.54,259,-205.05),_wayside(WRITER,(0,4.2))])))
    # Loose edge towards the small pond, no kerb in the view of June 2023.
    marked=marked.difference(_wayside([p for p in APPROACH if -123.<p[1]<-103.],(-4.,-1.2)))
    border=[]
    for line in shapely.get_parts(shapely.line_merge(marked)):
        if not isinstance(line,LineString) or line.length<1.6:continue
        seg=shapely.segmentize(line.simplify(.039),max_segment_length=1.061)
        border.append(np.asarray(seg.coords).round(3).tolist())
    # Eight texels per metre so the edge of a path meets its modelled kerb.
    # Each texel stores how much of it is covered. A plain in-or-out mask
    # cut the slanted kerb of the lake terrace into 12 cm teeth.
    ratio,fine=8,8
    outline=Image.new("L",(244*ratio*fine,204*ratio*fine),0)
    result=[]
    # A separate channel for dry decks and covered steps. Suppress stems
    # without painting paved polygons on the ground around their posts.
    import estrada
    roofed=shapely.union_all(estrada.no_grass()).buffer(.21)
    for shape in (coastal,block,roofed):
        target_mask=outline.copy()
        draw=ImageDraw.Draw(target_mask)
        shape=scale(translate(shape.intersection(rect),-126,240),ratio*fine,ratio*fine,origin=(0,0))
        for poly in shapely.get_parts(shape):
            if not isinstance(poly,Polygon):continue
            draw.polygon(list(poly.exterior.coords),255)
            for h in poly.interiors:draw.polygon(list(h.coords),0)
        result.append(target_mask.reduce(fine))
    Image.merge("RGB",tuple(result)).save(target/"park_surface.bin","PNG")
    return border
