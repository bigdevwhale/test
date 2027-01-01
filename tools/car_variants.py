"""Five additional passenger cars. Run python tools/car_variants.py.

Each full model has the same three articulated surfaces as road_cars.py.
The second file contains intermediate meshes and shadow casters. Geometry
is in metres about the axle midpoint, +Z forward. Keep dimensions in
game/vehicles.gd in sync. The original fleet and bus files stay unchanged.
After changing a mesh run tools/driver_doors.py to update its panel ranges.
"""
from dataclasses import dataclass

import car_levels
from road_cars import *


@dataclass(frozen=True)
class Shape:
    name: str
    # Length / width / wheelbase halves, wheel radius and canopy height.
    size: tuple
    # Rear and front screen, their top edges and roof half width.
    canopy: tuple
    # Position of the belt, rocker panel, cabin, and curved bumper corners.
    profile: tuple
    # Longitudinal shoulder at nine stations, and corresponding fender width.
    shoulder: tuple
    fenders: tuple
    openings: tuple


SHAPES = {
    35: Shape("saloon",
        (2.116,.835,1.256,.301,1.447),(-1.342,.975,-1.056,.521,.671),
        (.0,.175,.0,.091),
        (.843,.884,.914,.925,.916,.906,.896,.839,.814),
        (.946,.993,1.,.992,.988,1.,.984,.975,.955),
        ((.067,.404),(.454,.772),(.787,.95))),
    36: Shape("pickup",
        (2.296,.908,1.383,.348,1.687),(-.658,1.167,-.578,.613,.721),
        (.108,.245,.072,.129),
        (.962,1.029,1.044,1.044,1.049,1.026,1.018,.966,.922),
        (.947,.985,.99,.986,1.,.976,1.,.981,.952),
        ((.17,.95),)),
    37: Shape("coupe",
        (2.152,.905,1.321,.323,1.376),(-1.81,1.141,-.767,.250,.616),
        (-.041,.146,-.061,.251),
        (.879,.937,.966,.954,.901,.852,.807,.669,.62),
        (.868,.956,1.,.996,.953,.989,1.,.959,.872),
        ((.185,.414),(.452,.95))),
    38: Shape("van",
        (2.242,.901,1.376,.334,1.833),(-2.154,1.396,-1.965,.767,.737),
        (.149,.209,.119,.155),
        (.999,1.051,1.079,1.073,1.059,1.035,1.02,.918,.871),
        (.942,.987,.996,1.,.997,.989,.984,.958,.93),
        ((.036,.227),(.257,.495),(.531,.95))),
    39: Shape("crossover",
        (2.195,.925,1.366,.352,1.648),(-2.068,1.243,-1.365,.402,.674),
        (.119,.237,.064,.216),
        (.976,1.061,1.112,1.101,1.054,1.017,1.006,.867,.807),
        (.9,.978,1.,.992,.966,.99,1.,.962,.913),
        ((.092,.228),(.257,.499),(.545,.95))),
}


class Trim(cab.Cabin):
    def car(self,b):
        # The wheel joint, seats, instruments and headrests all follow the
        # same lift. Pickups have a bulkhead instead of a second row.
        h=b.lift
        shade=cab.swatch(["735042","484845","482e31","574f4d","363d42"][b.group-35],1)
        pad=cab.PAD
        smooth=cab.TRIM
        satin=cab.SILVER
        wood=cab.swatch("976043",2)
        trim=wood if b.group==35 else satin
        base=.441+h
        z0=max(-1.33,b.rear+.052)
        length=.927-z0
        self.box((.0,.192+.36*h,z0+length*.5),(1.262,.074,length),smooth)
        self.padded(vec(.0,.826+h,.788),1.502,.54,.217,pad,14,np.eye(3))
        self.padded(vec(.0,.844+h,.692),1.455,.29,.154,smooth,18,rotation(X,-.078))
        for s in (-1,1):
            x=b.width-.146
            self.box([x*s,.599+h,z0+length*.5],[.053,.473,length],pad)
            seats=[.175] if b.group in (36,37) else [.175,-.866]
            for z in seats:
                self.padded(vec((x-.06)*s,.731+h,z),.087,.492,.06,smooth,8,np.eye(3))
                self.box([(x-.086)*s,.809+h,z+.123],[.041,.022,.107],trim)
                self.tube([vec((x-.06)*s,.754+h,z+.06),vec((x-.092)*s,.764+h,z-.084)],.011,trim,6)
            self.seat(vec(.378*s,base,-.286),-.011,shade)
            if b.group not in (36,37):
                self.seat(vec(.366*s,base-.077,-.994),-.036,shade,True)
            if b.group==38:
                self.seat(vec(.365*s,base-.094,-1.752),-.051,shade,True)
        self.padded(vec(.0,.652+h,-.063),.226,.518,.128,pad,12,np.eye(3))
        self.padded(vec(.0,.661+h,.217),.222,.302,.084,trim,12,np.eye(3))
        self.tube([vec(0,.676+h,.252),vec(.0,.789+h,.224)],.018,smooth,8)
        self.ellipsoid(vec(.0,.792+h,.218),[.032,.04,.034],cab.MAT,10,6)
        if b.group==36:
            self.box([0,.672+h,-.602],[1.488,.513,.055],smooth)
        else:
            shelf=max(-1.55,b.rear+.179)
            if b.group!=38:self.box([0,.92+h,shelf],[1.409,.049,.346],pad)
            if b.group==37:
                self.padded(vec(.0,.824,-.89),1.379,.727,.146,pad,10,np.eye(3))
        self.dashboard(vec(.378,.941+h,.553))
        self.wheel(vec(.378,.941+h,.418))
        self.box([-.364,.883+h,.535],[.62,.043,.039],trim)
        if b.group in (38,39):
            self.padded(vec(.0,1.023+h,.577),.368,.046,.179,cab.MAT,10,np.eye(3))
            self.box([.0,1.024+h,.551],[.346,.156,.01],cab.DISPLAY)
        # Roof-mounted mirror and visors.
        p=b.canopy(1.,.907,0.)
        m=p-.092*Y-.136*Z
        self.tube([p-Z*.028,m],.0145,smooth,7)
        self.padded(m,.223,.037,.069,cab.MAT,10)
        self.box(m-Z*.023,[.207,.056,.009],cab.swatch("73818b",2))
        for s in (-1,1):
            self.padded(b.canopy(.851,1.,s*.54)-Y*.04,.332,.143,.019,cab.PIPING,10)


class Variant(Body):
    def __init__(self,group,hi=True):
        Mesh.__init__(self)
        self.group=group
        spec=SHAPES[group]
        self.hi=hi
        self.i={35:0,36:0,37:0,38:1,39:2}[group]
        self.length,self.width,self.axle,self.r,self.h=spec.size
        self.rear,self.front,self.start,self.end,self.roof_w=spec.canopy
        self.rise,self.skirt,self.lift,self.corner=spec.profile
        self.rack=group in (38,39)
        self.glass_w=self.width*.905
        self.scuff=.042 if group in (36,39) else .018
        self.hood=.027 if group==35 else .046
        self.top=PchipInterpolator([-self.length,-self.length+.126,-1.723,-1.18,
            -.36,.788,1.342,self.length-.198,self.length],spec.shoulder)
        self.flare=PchipInterpolator([-self.length,-self.length+.12,-1.419,-.93,
            -.05,.863,1.384,self.length-.127,self.length],self.width*np.array(spec.fenders))
        section={
            35:[.932,.974,.988,.988,1.,.999,.972,.965,.934],
            36:[.913,.984,.996,.981,.991,1.,.99,.968,.934],
            37:[.956,.963,.946,.955,.971,.982,1.,.98,.934],
            38:[.937,.959,.992,.996,1.,.988,.976,.956,.934],
            39:[.927,.959,.949,.968,1.,.987,.992,.971,.934]}[group]
        self.inset=PchipInterpolator([0.,.088,.239,.55,.762,.82,.914,.973,1.],section)
        self.inside=Trim()
        self.glazing=Mesh()
        if hi:
            self.bodywork(continuous=True)
            cab.car_glass(self,spec.openings)
            self.nose()
            self.tail()
            self.trim()
        else:
            Approach.bodywork(self,continuous=True)
            self.distance_cab(spec.openings)
            self.distance_trim()
        for side in (-1,1):
            for z in (-self.axle,self.axle):
                if hi:self.rim(side,z)
                else:Approach.wheel(self,side,z)

    def rounding(self,z,x):
        return z-self.corner*(z/self.length)**9*np.abs(x)**3.57

    def deck(self,z0,z1,a):
        if self.group!=36 or z0>0.:
            super().deck(z0,z1,a)
            return
        # Full-depth pickup box. Wheel tubs, a corrugated bed liner,
        # tie-downs and an inside tailgate replace the usual boot lid.
        z=np.linspace(z0,z1,27)[:,None]
        for s in (-1,1):
            rail=self.lid(z,s*np.linspace(.84,1.,5)[None,:])
            self.patch(rail,PAINT,Y)
            rim=rail[:,0,:]
            liner=rim.copy()
            liner[:,1]=.676
            self.patch(np.stack([rim,liner]),GASKET,-s*X)
            self.tube(rim+Y*.002,.014,SEAL,6)
            self.box([.634*s,.749,-1.383],[.181,.166,.741],GASKET)
            self.tube([vec(.555*s,.836,-1.716),vec(.555*s,.836,-1.05)],.007,DECOR,6)
            for pos in (-1.913,-.892):
                self.tube([vec(.698*s,.91,pos),vec(.656*s,.88,pos),
                           vec(.656*s,.85,pos),vec(.698*s,.82,pos)],.009,ALLOY,6)
        self.box([0,.65,(z0+z1)*.5],[1.445,.079,z1-z0-.166],GASKET)
        for i in range(-10,11):
            self.box([.062*i,.695,(z0+z1)*.5],[.034,.022,z1-z0-.172],STEEL)
        for z,sign in [(z0,-1),(z1,1)]:
            edge=self.lid(z,a[0])
            lip=self.lid(z-.095*sign,a[0])
            self.patch(np.stack([edge,lip]),PAINT,Y)
            floor=lip.copy()
            floor[:,1]=.605
            self.patch(np.stack([lip,floor]),GASKET,-Z*sign)
            self.tube(lip+Y*.008,.012,SEAL,6)
        for s in [-1,1]:
            x=self.width*.792*s
            self.tube([vec(x,1.036,-1.085),vec(x,1.285,-.739),
                       vec(x,1.502,-.69),vec(x*.75,1.565,-.692),vec(0,1.565,-.692)],.037,STEEL,10)
            self.tube([vec(x,1.035,-.792),vec(x,1.489,-.687)],.029,STEEL,9)

    def valance(self,s,lo,hi,y0,y1,c,extra=.007,m=8):
        panel=super().valance(s,lo,hi,y0,y1,c,extra,m)
        # Close the sides of deep lamp boxes and bumpers, which also
        # keeps bright background pixels out of the side silhouette.
        if self.hi and extra>=.012 and np.ptp(panel[...,1])>.05:
            col=STEEL if c is CHROME else GASKET
            for edge,out in [(panel[0],-Y),(panel[-1],Y),
                             (panel[:,0],-X),(panel[:,-1],X)]:
                self.patch(np.stack([edge,edge-Z*s*(extra+.004)]),col,out)

    def optic(self,p,d,r):
        self.tube([p-.063*Z,p-.004*d],1.109*r,SEAL,18)
        super().optic(p,d,r)

    def trim(self):
        coupe=self.group==37
        classic=self.group==35
        heavy=self.group in (36,39)
        for side in (-1,1):
            # Lower body folds with a separate dark sill, interrupted
            # around the wheel openings on every length of body.
            r=self.r+.072
            for z0,z1 in [(-self.axle+r,self.axle-r),(-self.length,-self.axle-r),
                          (self.axle+r,self.length)]:
                z=np.linspace(z0,z1,16)[None,:]
                y=self.skirt+np.array([.0,.047,.061,.084])[:,None]
                self.patch(self.side(side,z,y,.018),DECOR if heavy else LIP,side*X)
            p=self.canopy(.879,.159,side)
            m=p+vec(.171*side,.041,-.027)
            self.tube([p,m-X*.06*side],.02,CHROME if classic else SEAL,7)
            self.ellipsoid(m,[.117,.063,.071],CHROME if classic else PAINT,14,7)
            self.ellipsoid(m-Z*.049,[.103,.054,.034],SEAL,12,6)
            self.ellipsoid(m-Z*.067,[.092,.043,.023],STEEL,12,5)
            self.tube([m+vec(0,-.013,.071),m+vec(side*.071,-.011,.052),
                       m+vec(side*.114,-.01,.018)],.008,BRIGHT,5)
            # Front door shut lines are also used by the opening-door mesh.
            cut=-.55 if coupe else -.34
            doors=[(.943,.873),(cut,cut-.067)]
            handles=[cut+.195]
            if self.group not in (36,37):
                doors.append((-1.352,-.922))
                if self.group!=38:handles.append(-1.102)
            for top,bottom in doors:
                edge=np.linspace(0,1,21)
                seamz=bottom+(top-bottom)*edge
                seam=self.side(side,seamz,self.skirt+.072+edge*(self.top(seamz)-self.skirt-.07),.004)
                self.tube(seam,.0032,GASKET,5)
            for cz in handles:
                h=self.top(cz)-.155
                self.ellipsoid(self.side(side,cz,h,.001),[.012,.045,.112],GASKET,12,5)
                color=CHROME if classic or self.group==38 else PAINT
                self.ellipsoid(self.side(side,cz,h,.017),[.022,.025,.107],color,12,5)
            if side==-1:
                az=np.linspace(0,math.tau,24)
                self.tube(self.side(side,-1.677+.086*np.sin(az),self.top(-1.677)-.122+.085*np.cos(az),.004),.0025,GASKET,4,True)
            long=np.linspace(-self.length*.956,self.length*.861,69)
            self.tube(self.side(side,long,self.top(long)-.069,.004),.004,LIP,4)
            self.ellipsoid(self.lid(self.front+.087,side*.511),(.017,.017,.024),DECOR,8,4)
            if classic:
                # A continuous polished rub strip, roof gutters and
                # narrow quarter lights on a slab-sided three-box body.
                t=np.linspace(-1.959,1.968,54)
                self.tube(self.side(side,t,.673,.009),.015,GASKET,5)
                self.tube(self.side(side,t,.673,.023),.008,CHROME,5)
                self.tube(self.canopy(np.linspace(0.,1.,18),1.,side)+X*side*.006,.011,CHROME,6)
                self.tube(self.canopy(.779,np.linspace(.128,.86,12),side)+X*side*.003,.007,CHROME,5)
                for i in range(5):
                    z=1.069+.033*i
                    self.tube([self.lid(z,.44*side)+Y*.004,self.lid(z,.66*side)+Y*.004],.006,SEAL,4)
            elif self.group==36:
                t=np.linspace(-.899,.916,29)
                self.tube(self.side(side,t,.253,.061),.037,STEEL,10,caps=True)
                self.box([.9*side,.301,.095],[.126,.034,1.321],INNER)
                self.tube(self.side(side,np.full(10,-.655),np.linspace(.321,1.027,10),.004),.005,GASKET,5)
                for j in range(3):
                    self.tube(self.side(side,t,.634+.023*j,.008),.006,DECOR,5)
            elif coupe:
                u,v=uvgrid(14,3)
                # Rear side cooling duct and a separate aero blade.
                self.patch(self.side(side,-.854+.165*u+.078*v,.339+.26*v-.063*u,.009),SEAL,X*side)
                self.tube(self.side(side,-.854+.185*u[0],.46-.07*u[0],.018),.012,STEEL,6)
                self.tube(self.side(side,np.linspace(-.88,.896,24),.186,.038),.019,INNER,6)
                self.box([.518*side,.978,-1.992],[.033,.118,.123],GASKET)
            elif self.group==38:
                # Recessed rail continues the sliding door under the rear glass.
                t=np.linspace(-2.089,-.366,41)
                self.tube(self.side(side,t,.917,.009),.022,GASKET,6)
                self.tube(self.side(side,t,.915,.025),.007,STEEL,5)
                self.tube(self.side(side,np.linspace(-.912,.921,26),.391,.011),.023,DECOR,6)
                self.ellipsoid(self.side(side,-.548,.8,.034),(.026,.034,.134),CHROME,12,5)
            else:
                t=np.linspace(-.883,.88,31)[None,:]
                y=np.linspace(.312,.386,3)[:,None]+.085*(t/.912)**4
                self.patch(self.side(side,t,y,.008),GASKET,X*side)
                self.tube(self.side(side,t[0],y[1],.017),.012,STEEL,6)
        if coupe:
            x=np.linspace(-1.,1.,31)
            blade=coords(.794*x,1.035+.058*x**4,-2.015+.054*x*x)
            self.tube(blade,.024,SEAL,8,caps=True)
            self.tube(blade+.021*Y,.008,PAINT,5)
        if self.group in (37,39):
            u,v=uvgrid(17,14)
            # Curved panoramic glass with a continuous gasket.
            roof=self.canopy(.045+.912*v,1.,1.44*u-.72)+Y*.004
            self.patch(roof,SKY,Y)
            for edge in [roof[0],roof[-1],roof[:,0],roof[:,-1]]:self.tube(edge,.006,SEAL,5)
        if self.group in (38,39):
            self.ellipsoid(self.canopy(.112,1.,0.),(.043,.061,.135),DECOR,11,6)
        if classic:
            p=self.lid(1.192,-.69)
            self.tube([p,p+.407*Y-.113*Z],.0038,STEEL,6)

    def rim(self,s,z):
        # Keep the common tyre, hub pivots and non-rotating brake caliper.
        self.wheel(s,z)
        self.joint=(z,self.r)
        out=s*X
        hub=vec((self.width-.119)*s,self.r,z)
        face=hub+out*.121
        angle=np.linspace(.0,math.tau,43)[:,None]
        radial=Y*np.cos(angle)+Z*np.sin(angle)
        if self.group==35:
            self.disk(face,out,.175,STEEL,32)
            self.ellipsoid(face,[.025,.108,.108],CHROME,18,8)
            self.tube(face+radial*.172,.006,CHROME,6,True)
            self.tube(face+radial*.244,.005,BRIGHT,5,True)
            for k in range(12):
                a=k*math.pi/6.
                self.disk(face+out*.003+.141*(Y*math.cos(a)+Z*math.sin(a)),out,.016,INNER,8)
            self.disk(face+out*.026,out,.028,STEEL,14)
        elif self.group==36:
            self.disk(face,out,.208,GASKET,32)
            self.tube(face+radial*.18,.011,DECOR,6,True)
            self.tube(face+radial*.203,.006,STEEL,6,True)
            self.disk(face+out*.004,out,.084,ALLOY,21)
            for k in range(8):
                a=k*math.pi/4.
                d=Y*math.cos(a)+Z*math.sin(a)
                self.disk(face+out*.004+d*.131,out,.032,INNER,11)
                self.disk(face+out*.005+d*.06,out,.011,GASKET,8)
            self.disk(face+out*.006,out,.033,SEAL,13)
        elif self.group in (37,39):
            aero=self.group==39
            if aero:self.disk(face-out*.001,out,.216,SEAL,28)
            for k in range(5 if aero else 7):
                a=k*math.tau/(5 if aero else 7)
                d=Y*math.cos(a)+Z*math.sin(a)
                t=np.cross(out,d)
                w=.043 if aero else .02
                def point(u,v):
                    return face+out*.003+d*(u*self.r)+t*v
                self.quad(point(.18,-.011),point(.57,-w),point(.612,w),
                          point(.226,.038),BRIGHT if aero else STEEL,out)
                self.quad(point(.226,.038),point(.612,w),point(.594,w+.013),point(.248,.05),STEEL if aero else ALLOY,out)
            self.disk(face+out*.006,out,.075,STEEL,21)
            self.disk(face+out*.007,out,.039,SEAL,14)
        else:
            self.disk(face,out,.205,ALLOY,29)
            for k in range(10):
                a=k*math.pi/5.
                d=Y*math.cos(a)+Z*math.sin(a)
                self.disk(face+out*.003+d*.152,out,.031,GASKET,9)
            self.ellipsoid(face,[.012,.099,.099],CHROME,14,7)
        self.joint=(.0,.0)

    def distance_cab(self,openings):
        # Match the silhouette and number of windows to the detailed model.
        u,v=uvgrid(6,5)
        self.patch(self.canopy(v,1.,2.*u-1.),PAINT,Y)
        cuts=[.0]+[k for pair in openings for k in pair]+[1.]
        for s in (-1,1):
            for i,(l,r) in enumerate(zip(cuts,cuts[1:])):
                u=np.linspace(l,r,4 if i%2 else 2)[None,:]
                for n,(h,j) in enumerate(((0.,.078),(.078,.898),(.898,1.))):
                    t=np.linspace(h,j,3 if n==1 else 2)[:,None]
                    self.patch(self.canopy(u,t,s),SKY if i%2 and n==1 else PAINT,X*s)
                sill=self.lid((1.-u[0])*self.rear+u[0]*self.front,np.ones(u.shape[1])*s)
                self.patch(np.stack([sill,self.canopy(u[0],.0,s)]),PAINT,s*X)
            edge=0. if s<0 else 1.
            for x0,x1 in ((-1.,-.922),(-.922,.922),(.922,1.)):
                x=np.linspace(x0,x1,7 if x1-x0>1. else 2)[None,:]
                for h,j in ((.0,.08),(.08,.946),(.946,1.)):
                    t=np.linspace(h,j,3 if h==.08 else 2)[:,None]
                    self.patch(self.canopy(edge,t,x),GLASS if x1-x0>1. and h==.08 else PAINT,Z*s)

    def distance_trim(self):
        y=[.641,.727,.58,.744,.712][self.group-35]
        tail=[.68,.815,.743,.851,.86][self.group-35]
        if self.group in (35,36,38):self.valance(1,-.507,.507,y-.142,y+.078,GASKET,.026,5)
        self.valance(1,-.478,.478,self.skirt+.066,self.skirt+.173,SEAL,.026,5)
        self.valance(1,-.311,.311,y-.284,y-.172,WHITE,.034,3)
        self.valance(-1,-.31,.31,tail-.19,tail-.083,WHITE,.036,3)
        for s in (-1,1):
            if self.group==35:
                for x in (.608,.835):
                    self.disk(self.face(1,s*x,y,.052),Z,.081,FLASH,10)
            elif self.group==39:
                self.valance(1,s*.019,s*.932,.703,.773,FLASH,.036,5)
            elif self.group==37:
                self.valance(1,s*.411,s*.969,.515,.593,FLASH,.037,5)
            else:
                self.valance(1,s*.521,s*.961,y-.074,y+.072,FLASH,.038,3)
            self.valance(-1,s*.533,s*.962,tail-.065,tail+.079,BRAKE,.032,3)
            if self.group==36:
                self.tube([vec(s*.597,1.044,-1.095),vec(s*.597,1.512,-.7),vec(0,1.551,-.7)],.038,STEEL,5)
            if self.group==37:
                self.tube([vec(s*.78,1.049,-1.984),vec(0,1.02,-2.006)],.024,SEAL,5)

    def strip_lamp(self,s,x0,x1,y0,y1,bend,kind,depth,thick):
        # A continuous light pipe follows the bumper contour.
        u,v=uvgrid(16,1)
        p=x0+(x1-x0)*u
        y=y0+(y1-y0)*u+bend*4.*u*(1.-u)
        self.patch(self.face(s,p,y+v*thick,depth),kind,s*Z)

    def grille(self,bottom,top,lower,upper,chrome=False,rows=4):
        # Both the grille surround and individual vanes are curved to
        # follow the nose. Keep the centre clear for the registration plate.
        for edge,c,pad in [(0,CHROME if chrome else GASKET,.019),(1,INNER,0.)]:
            self.valance(1,lambda v:-bottom+(bottom-top)*v-pad,
                         lambda v:bottom+(top-bottom)*v+pad,
                         lower-pad,upper+pad,c,.017+.004*edge,18)
        for k in range(1,rows+1):
            t=k/(rows+1)
            y=lower+t*(upper-lower)
            w=bottom+(top-bottom)*t
            self.valance(1,-w,w,y-.007,y+.006,STEEL if chrome else DECOR,.027,14)

    def nose(self):
        # Distinct bumper breaks, headlamps and intakes survive the
        # intermediate LODs. Beam centres match the driven vehicle.
        if self.group==35:
            # Thin chrome surround and four circular sealed beams.
            self.valance(1,-.979,.979,.506,.778,CHROME,.017,27)
            self.valance(1,-.962,.962,.522,.762,INNER,.023,27)
            for x in np.linspace(-.434,.434,18):
                self.valance(1,x-.006,x+.006,.527,.752,STEEL,.03,1)
            for y in np.linspace(.539,.737,8):
                self.valance(1,-.461,.461,y,y+.009,BRIGHT,.032,5)
            self.valance(1,-.978,.978,.33,.449,CHROME,.059,22)
            self.valance(1,-.982,.982,.387,.417,SEAL,.063,22)
            self.number_plate(1,.271)
            for s in (-1,1):
                for i,x in enumerate((.595,.843)):
                    p=self.face(1,s*x,.641,.037)
                    self.optic(p,normal(Z+s*X*.116),.073 if i else .069)
                self.valance(1,s*.579,s*.925,.454,.497,AMBER,.026,5)
                for x in (.574,.934):
                    self.valance(1,s*(x-.033),s*(x+.033),.296,.471,GASKET,.079,4)
            self.disk(self.face(1,0.,.642,.039),Z,.047,CHROME,18)
            self.disk(self.face(1,0.,.642,.042),Z,.037,SEAL,18)
        elif self.group==36:
            # Broad truck grille, separate upper and lower bumper caps.
            self.grille(.427,.521,.491,.895,True,6)
            self.valance(1,-.984,.984,.282,.471,SEAL,.047,28)
            self.valance(1,-.52,.52,.264,.329,STEEL,.053,13)
            for x in np.linspace(-.352,.352,6):
                self.valance(1,x-.033,x+.033,.29,.315,INNER,.057,1)
            self.number_plate(1,.554)
            for side in (-1,1):
                self.valance(1,side*.541,side*.96,.565,.872,SEAL,.029,9)
                self.valance(1,side*.56,side*.938,.613,.843,ALLOY,.034,9)
                self.valance(1,side*.758,side*.942,.58,.621,AMBER,.045,4)
                for x in (.66,.839):
                    p=self.face(1,side*x,.727,.048)
                    self.optic(p,normal(Z+side*X*.241),.062)
                self.valance(1,side*.557,side*.948,.854,.875,IVORY,.041,6)
                self.valance(1,side*.55,side*.638,.246,.523,GASKET,.075,4)
                self.disk(self.face(1,side*.789,.372,.057),Z,.071,STEEL,17)
                self.disk(self.face(1,side*.789,.372,.063),Z,.053,FLASH,16)
                self.glazing.ellipsoid(self.face(1,side*.789,.372,.064),[.055,.055,.014],cab.LENS,14,6)
            self.valance(1,-.48,.48,.692,.751,BRIGHT,.034,11)
        elif self.group==37:
            # Low splitter with a central intake and side ducts. Curved
            # light guides taper towards the middle of the nose.
            self.grille(.577,.413,.225,.437,False,4)
            self.valance(1,-.983,.983,.16,.219,SEAL,.036,27)
            self.number_plate(1,.356)
            for side in (-1,1):
                self.valance(1,lambda v:side*(.639-.106*v),side*.953,.232,.424,INNER,.026,11)
                for i in range(3):
                    self.valance(1,side*(.639-.021*i),side*.921,.277+.047*i,.287+.047*i,STEEL,.033,6)
                self.valance(1,side*.372,side*.982,lambda u:.495+.018*u,lambda u:.569+.051*u,GASKET,.024,12)
                for x in (.607,.779):
                    p=self.face(1,side*x,.555+.083*(x-.479),.037)
                    self.optic(p,normal(Z+side*X*.28),.035)
                self.strip_lamp(1,side*.375,side*.953,.561,.616,.012,IVORY,.054,.014)
                self.strip_lamp(1,side*.836,side*.975,.524,.557,-.011,AMBER,.047,.021)
                for j in range(4):
                    x=np.linspace(.312,.611,11)
                    self.tube(self.lid(1.569+.044*j+.13*x,side*x)+Y*.004,.009,GASKET,6)
        elif self.group==38:
            self.grille(.401,.53,.548,.836,True,3)
            self.valance(1,-.587,.587,.292,.438,GASKET,.014,17)
            self.number_plate(1,.486)
            for side in (-1,1):
                self.valance(1,side*.529,side*.974,lambda u:.581+.071*u,
                             lambda u:.832+.053*u,SEAL,.026,10)
                self.valance(1,side*.551,side*.944,lambda u:.61+.071*u,
                             lambda u:.806+.053*u,ALLOY,.03,10)
                for x in (.662,.834):
                    self.optic(self.face(1,side*x,.728+.178*(x-.662),.046),normal(Z+side*X*.28),.056)
                self.strip_lamp(1,side*.58,side*.94,.61,.654,.0,AMBER,.043,.036)
                self.strip_lamp(1,side*.027,side*.958,.823,.859,.009,IVORY,.059,.02)
                self.valance(1,side*.636,side*.932,.275,.496,GASKET,.023,6)
                self.valance(1,side*.68,side*.881,.348,.407,BRIGHT,.033,6)
            for k in range(-5,6):
                x=k*.082
                self.valance(1,x-.008,x+.008,.554,.821,STEEL,.03,1)
            self.valance(1,-.928,.928,.209,.269,SEAL,.04,23)
        else:
            # Split beam crossover. A recessed daytime strip sits above two
            # independent projector pods and a dark lower intake.
            self.grille(.611,.487,.311,.526,False,4)
            self.number_plate(1,.475)
            self.valance(1,-.962,.962,.251,.317,GASKET,.021,19)
            self.valance(1,-.523,.523,.249,.287,ALLOY,.031,16)
            for side in (-1,1):
                self.valance(1,side*.003,side*.953,.68,.786,SEAL,.019,13)
                self.strip_lamp(1,side*.034,side*.908,.719,.764,-.016,IVORY,.034,.023)
                self.strip_lamp(1,side*.896,side*.925,.76,.686,.0,IVORY,.035,.024)
                self.strip_lamp(1,side*.646,side*.868,.686,.704,-.008,AMBER,.034,.014)
                self.valance(1,side*.672,side*.926,.356,.644,GASKET,.026,8)
                for y in (.433,.564):
                    self.optic(self.face(1,side*.797,y,.04),normal(Z+side*X*.377),.047)
                for k in range(9):
                    x=.037+.067*k
                    self.valance(1,side*x,side*(x+.014),.336,.409,STEEL,.033,1)
            self.ellipsoid(self.face(1,0.,.739,.027),(.067,.044,.014),ALLOY)
            self.ellipsoid(self.face(1,0.,.739,.039),(.047,.031,.009),DARK)

    def exhaust(self,side,x,r):
        tip=self.face(-1,side*x,self.skirt+.059,.005)
        self.tube([tip+Z*.044,tip-Z*.063],r,CHROME,16)
        self.disk(tip-Z*.064,-Z,r*.861,INNER,16)

    def tail(self):
        y=[.68,.815,.743,.851,.86][self.group-35]
        plate=[.645,.384,.511,.688,.476][self.group-35]
        self.number_plate(-1,plate)
        if self.group==35:
            self.valance(-1,-.984,.984,.32,.443,CHROME,.057,25)
            self.valance(-1,-.988,.988,.364,.396,SEAL,.06,25)
            self.valance(-1,-.97,.97,.787,.803,CHROME,.012,21)
            self.exhaust(-1,.673,.039)
        elif self.group==36:
            self.valance(-1,-.97,.97,.257,.447,SEAL,.028,25)
            self.valance(-1,-.709,.709,.532,.94,LIP,.012,23)
            self.valance(-1,-.664,.664,.557,.901,PAINT,.019,23)
            self.valance(-1,-.199,.199,.811,.887,SEAL,.026,8)
            self.valance(-1,-.159,.159,.832,.859,STEEL,.033,7)
            for x in np.linspace(-.572,.572,7):
                self.valance(-1,x-.018,x+.018,.578,.766,LIP,.044,2)
            self.exhaust(-1,.662,.052)
        elif self.group==37:
            self.valance(-1,-.962,.962,.152,.347,SEAL,.022,28)
            self.valance(-1,-.959,.959,.621,.851,GASKET,.018,28)
            for x in np.linspace(-.461,.461,6):
                self.valance(-1,x-.017,x+.017,.136,.284,DECOR,.046,2)
            self.valance(-1,-.428,.428,.787,.807,BRAKE,.023,8)
        elif self.group==38:
            self.valance(-1,-.696,.696,.759,.806,CHROME,.034,19)
            self.valance(-1,-.961,.961,.234,.328,GASKET,.026,24)
            self.exhaust(-1,.592,.039)
        else:
            self.valance(-1,-.967,.967,.796,.952,GASKET,.018,32)
            self.valance(-1,-.961,.961,.246,.386,INNER,.017,31)
            self.valance(-1,-.663,.663,.26,.304,ALLOY,.035,17)
        for side in (-1,1):
            x=side
            if self.group==35:
                self.valance(-1,x*.481,x*.954,.537,.755,CHROME,.032,9)
                self.valance(-1,x*.504,x*.926,.551,.739,GASKET,.036,9)
                self.valance(-1,x*.519,x*.892,.56,.628,RUBY,.039,8)
                self.valance(-1,x*.52,x*.81,.644,.725,BRAKE,.039,6)
                self.valance(-1,x*.827,x*.915,.641,.721,AMBER,.04,3)
                for off in (.574,.901):
                    self.valance(-1,x*(off-.028),x*(off+.028),.293,.473,GASKET,.069,2)
            elif self.group==36:
                self.valance(-1,x*.743,x*.962,.54,.968,GASKET,.02,6)
                for lo,hi,c in [(.558,.641,RUBY),(.664,.717,BRIGHT),(.724,.784,AMBER),(.796,.952,BRAKE)]:
                    self.valance(-1,x*.762,x*.943,lo,hi,c,.035,7)
                self.valance(-1,x*.413,x*.854,.406,.437,STEEL,.035,8)
                self.valance(-1,x*.429,x*.876,.274,.296,STEEL,.037,8)
            elif self.group==37:
                for off in (.59,.813):
                    p=self.face(-1,x*off,y,.041)
                    n=normal(-Z+x*X*(.256 if off<.7 else .625))
                    self.tube([p+Z*.11,p-n*.002],.079,GASKET,24)
                    for rad,depth,c in [(.081,.0,ALLOY),(.074,.004,RUBY),(.066,.008,BRAKE),(.048,.011,SEAL),(.023,.013,AMBER if off>.7 else BRAKE)]:
                        self.disk(p+n*depth,n,rad,c,26)
                    self.glazing.ellipsoid(p-Z*.015,[.077,.077,.019],cab.LENS,15,7)
                for off in (.67,.817):self.exhaust(x,off,.047)
            elif self.group==38:
                # Rear lamp stacks rise into the corners of the backlight.
                self.valance(-1,x*.733,x*.955,.643,.994,GASKET,.034,8)
                for lo,hi,c in [(.657,.729,BRAKE),(.741,.794,BRIGHT),(.807,.883,AMBER),(.897,.981,BRAKE)]:
                    self.valance(-1,x*.755,x*.936,lo,hi,c,.039,7)
                t=np.linspace(.008,.864,12)[:,None]
                panel=self.canopy(.0,t,x*np.linspace(.919,.995,4)[None,:])
                self.patch(panel-.012*Z,BRAKE,-Z)
                self.valance(-1,x*.654,x*.904,.396,.434,BRAKE,.024,7)
            else:
                self.strip_lamp(-1,.0,x*.934,.873,.934,-.009,BRAKE,.028,.02)
                self.strip_lamp(-1,x*.932,x*.627,.934,.839,-.034,BRAKE,.033,.019)
                self.strip_lamp(-1,x*.67,x*.912,.805,.852,-.015,AMBER,.035,.016)
                self.valance(-1,x*.599,x*.877,.326,.357,BRAKE,.032,7)
                z=np.linspace(-self.length,-self.length+.365,13)[None,:]
                d=np.linspace(.0,.046,3)[:,None]
                self.patch(self.side(x,z,.928+.053*(z+self.length)+d,.008),BRAKE,x*X)
            if self.group not in (36,37):
                seam=self.face(-1,side*np.linspace(0.,.483,15),plate-.094,.009)
                self.tube(seam,.003,GASKET,5)
        if self.group not in (36,39):
            self.ellipsoid([0,y+.047,-self.length-.037],[.044,.032,.011],CHROME)


def main():
    variants=OUT/'car_variants.tmp'
    levels=OUT/'car_variant_levels.tmp'
    with variants.open('wb') as stream, levels.open('wb') as lod:
        stream.write(b'VAR1')
        stream.write(struct.pack('<I',len(SHAPES)))
        lod.write(b'CRL2')
        for index,spec in SHAPES.items():
            model=Variant(index)
            stream.write(struct.pack('<f',model.r))
            for part in (model,model.inside,model.glazing):
                part.save(stream)
            low=Variant(index,False)
            low.save(stream)
            car_levels.write_levels(lod,f"{index} {spec.name}",model)
    print('Variant bytes',variants.stat().st_size,levels.stat().st_size)
    levels.replace(OUT/'car_variant_levels.bin')
    variants.replace(OUT/'car_variants.bin')


if __name__=='__main__':
    main()
