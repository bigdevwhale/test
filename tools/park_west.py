"""West side of the forest park, in metres relative to Osipenko.

Course controls on the two western loops are from publicly shared race
tracks. They describe the route, not kerbs. The narrower summer footpaths
share the same clearing. Changes to the jumps avoid their buildings and
keep the cut-throughs independent of the pitched landing surfaces.
"""
from math import ceil, cos, sin, pi, hypot

import numpy as np


# Local X points up Lyzhnaya, local Z from the muzzle towards the hill.
SOURCE = (-618.70, -234.49)
ANG = -pi*.5-.338
C, S = cos(ANG), sin(ANG)
POOL = (-.27, 3.48)
LEVEL = 16.60


def site(u, v):
    return SOURCE[0]+C*u-S*v, SOURCE[1]+S*u+C*v


def local(x, z):
    dx,dz=x-SOURCE[0],z-SOURCE[1]
    return C*dx+S*dz, C*dz-S*dx


def _curve(marks, step=1.62):
    # Short Hermite segments with common directions at each control. Keep
    # every surveyed junction as an exact point in both polylines.
    p=np.asarray(marks,dtype=float)
    d=np.diff(p,axis=0)
    length=np.linalg.norm(d,axis=1)
    if np.min(length)<.001:raise ValueError("Repeated path vertex")
    n=d/length[:,None]
    tangent=np.vstack((n[0],(n[:-1]+n[1:])*.5,n[-1]))
    span=np.minimum(np.r_[length[0],length],np.r_[length,length[-1]])
    tangent*=span[:,None]
    out=[]
    for i,dist in enumerate(length):
        count=max(1,ceil(dist/step),ceil(15./len(d)))
        u=np.linspace(0.,1.,count,endpoint=False)[:,None]
        q=p[i]+u*u*(3.-2.*u)*d[i]+u*(1.-u)*((1.-u)*tangent[i]-u*tangent[i+1])
        out.extend(map(tuple,q))
    return out+[tuple(p[-1])]


def _lane(name,width,surf,marks):
    return name,width,surf,_curve(marks)


# Shared points with the northern forest and with the established fair.
NORTH_OUT=(-708.27,-367.8)
NORTH_RETURN=(-654.31,-377.34)
NORTH_HILL=(-324.72,-327.02)
WEST_GATE=(-218.413,-46.071)
WEST_WALK=(-202.49,-122.05)
UPPER_FORK=(-47.05,-136.33)
WHEEL_TRACK=(-58.,-203.)
TULPAR_IN=(-561.62,-162.59)
TULPAR_EAST=(-539.46,-181.7)
RACE_FORK=(-538.11,-196.05)
UPPER_FIELD=(-550.74,-148.13)
JUMP_APRON=(-516.11,-61.36)
LIFT_FORK=(-540.88,-186.48)
NORTH_EDGE=(-352.74,-238.97)
CABIN=(-387.8,-198.8)
CROSS_HILL=(-333.34,-257.98)
BRIDGE_Z=2.758
BRIDGE_NORTH=site(4.436,BRIDGE_Z)
BRIDGE_SOUTH=site(-4.524,BRIDGE_Z)
SPRING_GATE=site(3.721,-11.843)
SPRING_CORNER=site(4.69,.51)
SPRING_FORK=site(-24.31,.538)
LYZHNAYA_END=site(-48.45,-10.926)

# Along the outer rim of the pond. The alley from the car park meets it
# on the north side. The two gates to the footbridge are left open.
RIM=[site(POOL[0]+4.972*cos(a),POOL[1]+4.972*sin(a))
     for a in np.linspace(-.146,pi+.145,15)]
RIM[0]=BRIDGE_NORTH
RIM[-1]=BRIDGE_SOUTH

PATHS=[
    _lane("pw_tulpar_up",3.41,"dirt",[TULPAR_IN,(-567.36,-166.28),(-578.22,-184.07),
            (-592.43,-218.36),(-611.42,-262.81),(-635.15,-291.16),(-664.,-324.85),
            (-688.86,-348.29),NORTH_OUT]),
    _lane("pw_tulpar_back",3.43,"dirt",[NORTH_RETURN,(-650.95,-360.31),(-646.01,-339.17),
            (-636.33,-320.08),(-625.26,-303.37),(-599.11,-280.53),(-580.78,-265.28),
            (-559.38,-244.11),(-542.41,-225.67),(-539.31,-209.75),RACE_FORK]),
    _lane("pw_tulpar_finish",3.38,"dirt",[RACE_FORK,LIFT_FORK,TULPAR_EAST,
            (-541.83,-175.18),(-545.67,-168.87),(-550.55,-162.59),(-557.47,-162.59),TULPAR_IN]),
    _lane("pw_upper_fork",2.32,"dirt",[NORTH_HILL,(-333.8,-302.98),(-343.01,-279.56),
            (-339.8,-270.12),CROSS_HILL,(-334.75,-248.53),NORTH_EDGE]),
    _lane("pw_upper_hill",2.64,"dirt",[NORTH_EDGE,(-366.17,-237.98),(-377.63,-236.52),
            (-399.48,-239.27),(-419.09,-241.3),(-457.84,-238.97),(-483.57,-231.18),
            (-504.9,-224.62),(-520.46,-215.66),(-529.79,-210.28),RACE_FORK]),
    # The westbound trail merges with wheel_track at the clearing.
    _lane("pw_shurale",2.01,"dirt",[(-266.93,-260.43),(-251.71,-267.55),(-247.58,-281.89),
            (-229.6,-301.02),(-226.82,-308.14),(-228.18,-317.7),(-218.51,-324.82),
            (-206.12,-315.1),(-192.2,-301.02),(-164.89,-287.77),(-143.78,-277.11),
            (-135.53,-267.55),(-127.21,-243.75),(-105.09,-224.62),(-84.59,-212.71),WHEEL_TRACK]),
    _lane("pw_jump_link",2.22,"dirt",[UPPER_FIELD,(-545.67,-168.87)]),
    _lane("pw_ski_gate",2.58,"dirt",[(-591.57,-125.57),(-572.84,-130.44),
            (-562.9,-134.92),(-556.77,-140.91),UPPER_FIELD]),
    _lane("pw_ski_field",1.24,"dirt",[(-582.56,-91.73),(-570.64,-82.09),(-552.15,-72.78),
            (-530.46,-60.26),(-514.09,-51.03),(-501.28,-45.88)]),
    # Close around both sides of the three young pines. The inside
    # track reaches the equipment hut. The outside track skirts a short
    # white enclosure in the street photo from 54.60770, 52.43749.
    _lane("pw_kiosk_turn",1.723,"dirt",[(-542.31,-122.32),(-542.94,-117.07),
            (-541.24,-111.72),(-538.36,-105.23),(-533.72,-98.19),(-529.31,-91.8)]),
    _lane("pw_kiosk_door",1.96,"dirt",[(-542.31,-122.32),(-537.41,-122.68),
            (-533.98,-122.41),(-531.17,-121.911)]),
    _lane("pw_small_jump",1.48,"dirt",[(-564.92,-49.2),(-546.91,-73.29),
            (-529.31,-91.8),(-515.5,-100.14)]),
    _lane("pw_canopy",2.13,"dirt",[(-427.28,-87.29),(-426.37,-92.31)]),
    _lane("pw_shop",2.49,"dirt",[(-380.14,-190.44),(-380.13,-194.28)]),
    _lane("pw_spring_rim",1.905,"stone",RIM),
    _lane("pw_spring_bridge",1.429,"stone",[BRIDGE_NORTH,BRIDGE_SOUTH]),
    _lane("pw_spring_split",1.623,"stone",[site(-24.31,-11.232),site(-24.,-9.74),
            site(-23.81,-7.12),site(-24.07,-2.16),SPRING_FORK]),
]

# Existing roads are edited in place so wayfinding and the surface masks
# keep a single centreline. The older data included two 'spring' entries.
_REVISED={
    "gate":(2.18,"dirt",[WEST_GATE,(-218.87,-56.94),(-218.72,-64.23),(-213.41,-79.77),
            (-206.31,-99.51),WEST_WALK]),
    "ski_out":(2.334,"dirt",[(-560.04,-37.72),(-546.74,-44.38),(-530.13,-52.83),
            JUMP_APRON,(-522.09,-68.39),(-529.31,-91.8),(-531.41,-107.53),
            (-535.52,-115.26),(-542.31,-122.32),(-550.48,-126.52),(-551.43,-139.42),UPPER_FIELD]),
    "ski_access":(2.451,"dirt",[TULPAR_EAST,(-532.61,-178.51),(-515.99,-169.8),
            (-494.26,-171.11),(-471.62,-172.71),(-460.61,-172.73),(-444.11,-176.21),
            (-425.7,-180.94),(-406.54,-187.72),(-397.44,-188.9),(-386.42,-189.27),
            (-380.14,-190.44),(-369.81,-193.06),(-355.45,-198.38),(-342.81,-211.75),
            (-329.21,-227.07),(-306.78,-235.12),(-289.04,-241.3),(-278.29,-250.92),
            (-266.93,-260.43)]),
    "jump_hill":(1.634,"dirt",[JUMP_APRON,(-507.62,-59.86),(-491.7,-63.31),
            (-463.41,-76.55),(-448.79,-82.46),(-437.5,-86.34),(-427.28,-87.29),
            (-420.06,-92.68),(-401.21,-105.23),(-383.52,-117.63),(-370.02,-129.54),
            (-359.39,-140.77),(-354.19,-147.66)]),
    "spring":(2.237,"stone",[SPRING_GATE,site(4.15,-8.19),site(4.47,-4.06),
            site(4.82,-1.993),SPRING_CORNER,BRIDGE_NORTH]),
    "spring_fork":(1.866,"stone",[LYZHNAYA_END,site(-43.82,-7.28),site(-38.91,-3.828),
            site(-33.87,-.934),site(-28.19,.334),SPRING_FORK,site(-17.65,1.116),
            site(-10.49,1.792),site(-6.47,2.24),BRIDGE_SOUTH]),
}

# A single continuous path beside the road. Retain the northern OSM tail.
# These intermediate controls pass the two plaza entry points and the
# narrow fork below the ski meadow.
SIDE=[(-560.04,-37.72),(-564.92,-49.2),(-568.32,-55.56),(-582.56,-91.73),
      (-591.57,-125.57),LYZHNAYA_END,site(-24.31,-11.232),SPRING_GATE,
      (-638.19,-249.2),(-646.14,-262.51),(-657.38,-278.75),(-689.63,-319.2),
      (-700.27,-335.06)]

# Filled after all neighbouring path authors have contributed their lanes.
_AXES={}


def lanes(roads):
    roads[:]=[r for r in roads if not (r["id"]=="spring" and r["surf"]=="dirt")]
    _AXES.clear()
    own={k for k,*_ in PATHS}
    for r in roads:
        key=r["id"]
        if key in _REVISED:
            w,s,p=_REVISED[key]
            r.update(w=w,surf=s,pts=_curve(p),kind="footway" if s=="stone" else "path")
        elif key==581634522:
            tail=[tuple(p)for p in r["pts"] if p[1]<-335.32]
            r.update(w=2.432,surf="stone",kind="footway",pts=_curve(SIDE+tail,2.163))
        elif key=="upper":
            r["pts"][0]=UPPER_FORK
        if key in _REVISED or key in own or key in (94550895,581634522,"upper","wheel_track","wheel_gate"):
            _AXES[key]=(r["w"],r["surf"],r["pts"])


def _blend(a):
    t=np.clip(a,0.,1.)
    return t*t*(3.-2.*t)


def _hill_grade(gx,gz,hgt,x0,z0):
    # The separate flat pads under the timing hut and the workshop start
    # abruptly on the original slope. Bring up the approaching trails just
    # before the doors, leaving the tables and the landing hills alone.
    from scipy.spatial import cKDTree
    def ramp(tag,profile,radius):
        if tag not in _AXES:return
        p=np.array(_AXES[tag][2],float)
        s=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
        knots,elev=np.array(profile,float).T
        u=np.linspace(knots[0],knots[-1],1+ceil((knots[-1]-knots[0])/.19))
        q=np.stack([np.interp(u,s,v)for v in p.T],axis=1)
        x,z=np.floor((q.min(axis=0)-radius-[x0,z0])*.5).astype(int)
        e,b=np.ceil((q.max(axis=0)+radius-[x0,z0])*.5).astype(int)+1
        zone=np.s_[z:b,x:e]
        target=hgt[zone]
        rows=np.column_stack([gx[zone].ravel(),gz[zone].ravel()])
        d,j=cKDTree(q).query(rows)
        along=u[j]
        fade=np.minimum(along-knots[0],knots[-1]-along)
        blend=_blend((radius-d)/(radius-1.42))*_blend(fade/9.81)
        h=np.interp(along,knots,elev)
        target+=(h.reshape(target.shape)-target)*blend.reshape(target.shape)
    # Do not let the wider shoulder raise or uncover a wall footing.
    crop=np.s_[(-224-z0)//2:(-71-z0)//2,(-451-x0)//2:(-340-x0)//2]
    base=hgt[crop].copy()
    ramp("jump_hill",[(42.,7.53),(55.,9.85),(66.,13.41),(78.,17.69),
                        (88.,21.23),(94.3,22.72),(102.,22.84),(112.,23.5),
                        (120.,25.23),(132.,28.013)],7.89)
    ramp("ski_access",[(104.,25.81),(118.,30.6),(130.,34.08),(139.,37.14),
                         (146.,39.45),(153.,40.02),(166.,40.06),(179.,41.93)],8.37)
    # The last few metres to the door share the existing stone landing.
    zone=np.s_[(-104-z0)//2:(-78-z0)//2,(-451-x0)//2:(-402-x0)//2]
    h=hgt[zone]
    x=gx[zone]+426.82
    z=gz[zone]+90.85
    h+=(23.22-.078*z-h)*_blend((6.22-np.hypot(x-.198*z,z*.69))/4.47)
    xx,zz=gx[crop],gz[crop]
    left=np.hypot(np.maximum(abs((xx+429.)*.835-(zz+95.99)*.551)-5.46,0.),
                  np.maximum(abs((xx+429.)*.551+(zz+95.99)*.835)-4.349,0.))
    right=np.hypot(np.maximum(abs((xx+387.8)*.984-(zz+198.8)*.18)-11.76,0.),
                   np.maximum(abs((xx+387.8)*.18+(zz+198.8)*.984)-6.55,0.))
    h=hgt[crop]
    h+=(base-h)*_blend((2.17-np.minimum(left,right))/1.99)


def _spring_grade(gx,gz,hgt,x0,z0):
    crop=np.s_[int((-270-z0)//2):int((-167-z0)//2),int((-676-x0)//2):int((-581-x0)//2)]
    u,v=local(gx[crop],gz[crop])
    a=hgt[crop]
    # Even fall over the pull-in, increasing towards the north end.
    active=_blend((6.41-np.abs(v+16.07))/3.24)*_blend((29.6-np.abs(u+14.))/5.59)
    a+=(17.091+.02062*u-.038*(v+16.)-a)*active
    # The basin and ring of pavers are one structure. Cut the ground beneath
    # the water, keep the flush transition at each side of the bridge.
    r=np.hypot(u-POOL[0],v-POOL[1])
    flat=np.maximum(_blend((11.89-r)/4.76),
                    _blend((7.79-np.abs(u))/2.7)*_blend((8.42-np.abs(v+2.33))/2.19))
    a+=(LEVEL-.736*_blend((5.39-r)/2.13)-a)*flat


def apply(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0):
    _hill_grade(gx,gz,hgt,X0,Z0)
    _spring_grade(gx,gz,hgt,X0,Z0)
    crop=np.s_[-262-Z0:-173-Z0,-669-X0:-583-X0]
    zz,xx=np.ogrid[-262:-173,-669:-583]
    u,v=local(xx+.5,zz+.5)
    apron=np.minimum(10.73-u,u+38.44)
    apron=np.minimum(apron,np.minimum(v+23.31,-13.477-v-u*.026))
    asphalt=np.clip(apron+.53,0.,1.)
    paved[crop]=np.maximum(paved[crop],asphalt)
    # The old rectangular pad in lyzhnaya used the old origin. Remove its
    # surplus only inside the former limits, away from the restored walk.
    stone[crop][(np.abs(u+6.483)<5.7)&(np.abs(v-1.071)<7.4)]=0.
    r=np.hypot(u-POOL[0],v-POOL[1])
    ring=np.maximum(_blend((6.704-r)/.95),
          _blend((5.714-np.abs(u))/.89)*_blend((5.89-np.abs(v+1.81))/.87))
    stone[crop]=np.maximum(stone[crop],ring)
    for k in ("spring_fork","pw_spring_split"):
        width,_,line=_AXES.get(k,(0,None,()))
        for (x,z),(q,p) in zip(line,line[1:]):
            a,b=q-x,p-z
            t=np.clip(((xx+.5-x)*a+(zz+.5-z)*b)/(a*a+b*b),0.,1.)
            m=np.clip(width*.5+.5-np.hypot(xx+.5-x-a*t,zz+.5-z-b*t),0.,1.)
            stone[crop]=np.maximum(stone[crop],m)
    dirt[crop]*=1.-np.maximum(ring,asphalt)
    kiosk=np.s_[-130-Z0:-115-Z0,-537-X0:-521-X0]
    zz,xx=np.ogrid[-130:-115,-537:-521]
    apron=_blend((3.79-np.hypot((xx+.5+529.508)*.825,zz+.5+122.29))/1.345)
    dirt[kiosk]=np.maximum(dirt[kiosk],apron)


_ENCLOSURE=[(-551.81,-117.13),(-550.335,-115.11),(-544.715,-112.173),
            (-541.494,-104.042),(-537.335,-97.134),(-534.633,-92.033)]


def _edge_space(x,z,r):
    hit=np.zeros(x.shape,bool)
    for (a,b),(c,d) in zip(_ENCLOSURE,_ENCLOSURE[1:]):
        p,q=c-a,d-b
        u=np.clip(((x-a)*p+(z-b)*q)/(p*p+q*q),0.,1.)
        hit|=np.hypot(x-a-p*u,z-b-q*u)<r
    return hit


def _objects(x,z):
    u,v=local(x,z)
    return (((u>-39.18)&(u<13.338)&(v>-20.49)&(v< -12.56)) |
            (np.hypot(x+528.86,z+122.312)<3.224) |
            (np.hypot(x+529.395,z+125.517)<.739) |
            (np.hypot(x+551.029,z+45.983)<1.674) |
            _edge_space(x,z,.478) |
            ((x>-551.2)&(x< -516.09)&(abs(z+40.38-.093*(x+550.72))<.526)) |
            (np.hypot(u-POOL[0],v-POOL[1])<7.13) |
            ((np.abs(u)<5.42)&(v>-8.277)&(v<2.8)))


def _near_paths(x,z,margin):
    # A sampled 2D test avoids a matrix the size of the whole city.
    from scipy.spatial import cKDTree
    hit=np.zeros(x.shape,bool)
    candidates=np.flatnonzero((x>-728.)&(x<99.)&(z>-380.)&(z< -26.))
    if not len(candidates):return hit
    q=np.column_stack([x[candidates],z[candidates]])
    for tag,(w,_,line) in _AXES.items():
        space=w*.5+margin
        samples=[]
        for (a,b),(c,d) in zip(line,line[1:]):
            n=max(1,ceil(hypot(c-a,d-b)/.74))
            samples.extend((a+(c-a)*i/n,b+(d-b)*i/n) for i in range(n))
        samples.append(line[-1])
        dist=cKDTree(samples).query(q,distance_upper_bound=space+.068)[0]
        hit[candidates]|=dist<space+.058
    return hit


def trees(tr,way,bm,wm,spots,X0,Z0):
    from scipy.spatial import cKDTree
    x,z=tr[:,:2].T
    remove=_objects(x,z)|_near_paths(x,z,.337)
    kept=tr[~remove]
    nearby=cKDTree(kept[:,:2])
    claimed=[]
    def grow(x,z,k,scale):
        i,j=int(z-Z0),int(x-X0)
        if max(way[i,j],bm[i,j],wm[i,j])>.198:return
        if nearby.query((x,z))[0]<2.179:return
        if any((a-x)**2+(b-z)**2<6.702 for a,b,*_ in claimed):return
        if any((p["x"]-x)**2+(p["z"]-z)**2<2.14 for p in spots):return
        claimed.append((x,z,k,scale))
    # Small pine group along the curved path and birches round the back.
    for i,(u,v) in enumerate([(-5.43,-2.82),(-8.98,-3.71),(-11.82,-4.04),
             (-15.42,-4.86),(-19.28,-4.52),(-22.11,-4.72),(-31.84,-4.31),
             (-35.55,-5.7),(-10.51,5.74),(-15.53,5.14),(-21.61,4.35)]):
        grow(*site(u,v),2.31+i*.041,.341+.019*(i%5))
    for i,(u,v) in enumerate([(9.75,-6.41),(8.65,-2.71),(9.071,1.57),(9.38,4.61),
             (8.325,7.56),(5.76,10.48),(1.72,12.36),(-3.13,11.57),(-6.614,9.21)]):
        grow(*site(u,v),.13+i*.058,.658+.023*(i%6))
    for i,(x,z) in enumerate([(-568.9,-113.7),(-562.71,-107.5),(-557.34,-103.08),
                              (-532.18,-84.28),(-529.06,-105.49),(-527.89,-117.69)]):
        grow(x,z,1.37+i*.032,.402+i*.026)
    # Mixed belt behind the fire equipment store, open downhill between
    # the jumping lanes. Densities come from the crowns on the overhead
    # image. The pines at the trail fork are visible in both directions.
    for i,(x,z) in enumerate([(-538.218,-112.667),(-534.542,-111.454),
            (-535.316,-115.89),(-547.691,-106.553),(-552.592,-113.734),
            (-531.453,-103.433),(-525.337,-104.509)]):
        grow(x,z,1.486+.069*i,.391+i*.024)
    groups=[
        (-565.,-106.,11.14,9.12,12),(-559.34,-110.33,6.91,7.19,7),
        (-524.55,-130.21,17.73,15.92,44),(-516.,-114.,15.93,9.493,19),
        (-494.,-132.,14.89,17.66,22),(-534.257,-129.431,6.44,6.369,6),
        (-518.261,-78.792,13.07,8.98,15),(-511.781,-75.517,8.71,10.38,8),
        (-502.824,-90.27,11.114,14.57,14),(-493.18,-89.881,9.31,18.617,18),
        (-482.911,-62.12,15.9,19.5,23),(-476.31,-83.12,14.11,11.2,12),
        # Two dense crowns either side of Lyzhnaya. Keep the junction
        # at Nikishina in sight and leave the way to the ski start open.
        (-697.886,-292.869,17.4,11.6,20),(-704.178,-304.079,13.3,9.8,14),
        (-720.464,-319.579,19.1,10.8,12),(-686.546,-281.7,8.9,4.7,5),
        (-674.14,-269.61,4.6,5.17,5),(-660.66,-293.089,9.3,7.2,6),
        (-696.59,-328.506,8.01,17.2,9),(-683.96,-309.5,7.3,16.3,10)]
    rng=np.random.default_rng(433819)
    for x,z,w,d,n in groups:
        for i in range(n):
            angle=2.39996323*i+rng.uniform(-.149,.149)
            radius=((i+.479)/n)**.5
            px=x+cos(angle)*radius*w
            pz=z+sin(angle)*radius*d
            if _edge_space(np.array([px]),np.array([pz]),.994)[0]:continue
            if hypot(px+528.86,pz+122.312)<3.781:continue
            if hypot(px+529.395,pz+125.517)<1.251:continue
            if -712.<px<-640. and abs(pz+277.1-(px+711.4)*.08)<4.98:continue
            if px<-630. and pz>-291.:
                if pz>-260.9:continue
                if px>-687. and pz>-266.3:continue
            species=(0,4,3,7,3,0,4,3,4,1)[i%10]
            grow(px,pz,species+rng.uniform(.02,.94),rng.uniform(.665,1.131))
    if not claimed:return kept
    extra=np.array(claimed,dtype=tr.dtype)
    return np.vstack([kept,extra[~_near_paths(*extra[:,:2].T,.52)]])


# The field below the spring is open on the overhead picture (Google, 2026) and
# the wood between it and the ski jumps is closed.
MEADOW=[(-604.,-199.6),(-590.,-202.),(-575.,-200.),(-552.,-200.),(-549.,-165.),(-560.,-145.),
        (-585.,-136.),(-597.,-135.),(-605.,-160.)]
WOOD=[(-536.,-170.),(-528.,-179.),(-492.,-174.),(-470.,-170.),(-478.,-146.),(-506.,-141.),(-530.,-145.)]


def meadow(tr,ht):
    """Stray trunks of the field go into the wood beside it, in place."""
    import shapely
    from shapely.geometry import Polygon
    field,wood=Polygon(MEADOW),Polygon(WOOD)
    ids=np.nonzero(shapely.contains_xy(field,tr[:,0],tr[:,2]))[0]
    near=(tr[:,0]>-545)&(tr[:,0]<-460)&(tr[:,2]>-190)&(tr[:,2]<-130)
    taken=tr[near][:,[0,2]].tolist()
    rng=np.random.default_rng(77123)
    for i in ids:
        for _ in range(4000):
            x,z=rng.uniform(-536,-470),rng.uniform(-179,-141)
            p,q=np.array([x]),np.array([z])
            if shapely.contains_xy(wood,x,z) and not(_objects(p,q)|_near_paths(p,q,.9))[0] \
                    and np.hypot(*(np.array(taken)-(x,z)).T).min()>2.8:break
        else:continue
        taken.append([x,z])
        tr[i,[0,1,2]]=x,float(ht(x,z))-.12,z
    print('Meadow by the spring',len(ids),'trunks',flush=True)
    return tr


def fittings(bench,lamps):
    for group,seat in ((bench,True),(lamps,False)):
        coords=np.array([(p["x"],p["z"]) if seat else p[:2]for p in group],float)
        if not len(coords):continue
        x,z=coords.T
        drop=_objects(x,z)|_near_paths(x,z,.406 if seat else .144)
        u,v=local(x,z)
        if seat:
            drop|=(u>-31.38)&(u<7.)&(v>-11.81)&(v<12.67)
        group[:]=[p for p,d in zip(group,drop) if not d]


def park(d,stalls,stops,zebra):
    from photo_kuibysheva import checked_stalls
    from shapely import Polygon
    from photo_kuibysheva import _box
    frames={"spring":[*SOURCE,.0,.0,ANG]}
    marks={"spring":[(u,-16.631-.026*u,-pi*.5) for u in (-33.83,-28.05,-13.18,-6.19,7.93)]}
    extra=[]
    checked_stalls(d,extra,stops,zebra,frames,marks)
    # Check all four corners against existing parking polygons as well as
    # the centre distance. Skewed stalls can conflict without close centres.
    existing=[p for p in stalls if abs(p[0]-SOURCE[0])<64. and abs(p[1]-SOURCE[1])<66.]
    def poly(s):
        x,z,dx,dz=s[:4]
        return Polygon(_box((x,z,0,0,np.arctan2(dz,dx)),0,0,5.36,2.367))
    for slot in extra:
        if any(poly(slot).intersects(poly(old))for old in existing):continue
        stalls.append(slot)
        existing.append(slot)
