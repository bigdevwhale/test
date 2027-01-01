"""Additional steering bosses and working consoles for driver_doors.py.

The original rim and hand positions remain shared. Numbers on these panels
use the car's actual speed, engine speed, in-game time and trip odometer.
"""
import math
import numpy as np
from moving_mesh import X, Y, Z, rotation, vec
import car_interior as ci

WOOD=ci.tone("985c39",16)
CARBON=ci.tone("44474a",17)
MILK=ci.tone("d9d3ba",2)
ALLOY=ci.tone("c9c7bc",5)
CARMINE=ci.tone("d3462f",15)
GREY=ci.tone("737573",15)


def wheel(group):
    m=ci.Interior()
    if group==0:return m
    face=Z*.046
    classic=group==35
    sport=group in (4,37)
    for side in (-1,1):
        a,b,c,d=side*X*.067,side*X*.154,side*X*.148,side*X*.059
        if classic:
            # Thin stamped spokes with a polished horn ring.
            m.tube([a+Z*.009,side*X*.115+Z*.003,b],.009,ALLOY,10)
            m.tube([a-Y*.018,b-Y*.017],.006,ALLOY,9)
            continue
        colour=CARBON if sport else ci.ABS
        spoke=np.array([a+Y*.037,b+Y*.015,c-Y*.019,d-Y*.043])
        m.wrap([spoke-Z*.023,spoke+Z*.005,spoke*.99+Z*.009],colour)
        if group==1:
            m.tube([a-Y*.034+Z*.009,c-Y*.014+Z*.010],.007,WOOD,8)
            m.tube([a-Y*.027+Z*.015,c-Y*.01+Z*.016],.0018,ALLOY,6)
        elif group==3:
            m.tube([a+Y*.023+Z*.008,c+Y*.011+Z*.005],.009,ci.SATIN,7)
        elif group==4:
            m.tube([a+Z*.008,c+Z*.008],.004,CARMINE,6)
        elif group==38:
            m.tube([a-Y*.025+Z*.011,c-Y*.012+Z*.011],.005,MILK,7)
        elif group==39:
            m.tube([a-Y*.024+Z*.011,c-Y*.017+Z*.011],.003,ci.TIN,7)
        elif group==36:
            m.tube([a+Y*.029+Z*.008,c+Y*.011+Z*.005],.006,GREY,7)
        else:
            for t in (0.,.019,.038):
                m.cylinder(side*X*(.093+t)+Z*.011,.006,.003,ci.SHADE,10)
        if not sport:
            m.pad(side*X*.116+Z*.013,(.044,.023,.009),.004,ci.PIANO)
            for k in (-1,1):
                p=side*X*(.116+.011*k)+Z*.019
                m.pad(p,(.019,.018,.006),.002,ci.CAP)
                ci.text(m,'+' if k==1 else '-',p+Z*.0034,.009,ci.MILD)
    if classic:
        m.tube(ci.ring(.115,60)+Z*.017,.0034,ALLOY,7,True)
        m.cylinder(Z*.019,.071,.043,ci.RUBBER,52)
        m.cylinder(Z*.035,.068,.018,ALLOY,52)
        m.cylinder(Z*.040,.061,.007,WOOD,52)
        m.cylinder(face,.037,.006,ci.SHADE,40)
        m.tube(ci.ring(.034,40)+face,.0018,ALLOY,6,True)
        m.line([face+vec(-.023,.0,.001),face+vec(.0,-.013,.001),face+vec(.023,.011,.001)],.005,MILK)
    elif group==1:
        # Split lower spokes, a shallow boss and a walnut inlay.
        for side in (-1,1):
            q=np.array([vec(side*.046,-.036,.0),vec(side*.046,-.078,.0),vec(side*.087,-.131,.0)])
            m.tube(q,.013,ci.ABS,8)
            m.tube(q+Z*.011,.004,WOOD,8)
        m.pad(Z*.009,(.178,.121,.046),.059,ci.LEATHER,.01,6,True)
        m.pad(Z*.027,(.149,.104,.018),.045,ci.GRIP,.005,5)
        m.ellipsoid(Z*.034,(.042,.024,.007),ALLOY,36,9)
        m.ellipsoid(Z*.037,(.039,.021,.006),ci.PIANO,34,8)
        m.tube([vec(-.027,.007,.042),vec(.0,-.008,.044),vec(.027,.007,.042)],.0024,ALLOY,6)
        ci.text(m,"SRS",vec(.0,-.037,.037),.007,ci.DULL)
    elif group==3:
        # Chunkier lower brace with an exposed bolt at each corner.
        m.pad(vec(.0,-.114,-.004),(.078,.104,.031),.018,ci.SATIN,.005,4,True)
        m.pad(Z*.011,(.173,.132,.055),.023,ci.GRIP,.007,4,True)
        m.pad(Z*.036,(.142,.092,.012),.013,ci.SATIN)
        m.pad(Z*.040,(.129,.081,.01),.009,ci.RUBBER)
        for side in (-1,1):
            for high in (-1,1):
                m.cylinder(vec(.054*side,.03*high,.047),.0035,.004,ALLOY,6)
        for slope in (-1,1):
            m.line([vec(-.036,.016*slope,.046),vec(.0,-.003*slope,.046),
                    vec(.036,.016*slope,.046)],.006,ALLOY)
    elif group==4:
        m.pad(vec(.0,-.11,.0),(.051,.098,.025),.012,ci.SATIN)
        m.cylinder(Z*.027,.082,.052,ci.RUBBER,50,.009)
        m.cylinder(Z*.032,.069,.013,ci.LEATHER,46)
        m.tube(ci.ring(.061,48)+Z*.033,.0017,ci.THREAD,5,True)
        m.cylinder(Z*.038,.036,.009,ALLOY,40)
        m.cylinder(Z*.041,.032,.006,ci.PIANO,36)
        m.line([vec(-.018,.012,.042),vec(.0,-.009,.042),vec(.018,.012,.042)],.006,CARMINE)
        m.tube(ci.ring(.172,10,-.047,.047)+Z*.020,.002,CARMINE,5)
    elif sport:
        m.pad(vec(0.,-.109,.0),(.049,.103,.024),.007,CARBON)
        for side in (-1,1):
            m.tube([side*X*.024-Y*.074+Z*.014,side*X*.015-Y*.157+Z*.008],.003,CARMINE,6)
        m.cylinder(Z*.026,.077,.057,ci.GRIP,48,.007)
        m.cylinder(Z*.034,.065,.01,CARBON,52)
        m.tube(ci.ring(.054,56)+Z*.037,.0026,CARMINE,6,True)
        for angle in np.linspace(.0,math.tau,6,endpoint=False):
            m.cylinder(vec(math.cos(angle)*.061,math.sin(angle)*.061,.038),.0027,.005,ALLOY,6)
        m.cylinder(face,.041,.013,ci.CAP,38)
        ci.text(m,"S",face+Z*.001,.028,CARMINE,thickness=.18)
        m.tube(ci.ring(.172,10,-.065,.065)+Z*.020,.003,CARMINE,5)
    elif group==36:
        m.pad(vec(.0,-.089,-.012),(.087,.131,.029),.014,ci.ABS)
        m.pad(Z*.005,(.178,.122,.058),.026,ci.GRIP,.008,5,True)
        m.pad(Z*.035,(.149,.074,.008),.012,ci.TIN)
        m.pad(Z*.040,(.141,.061,.009),.008,ci.LEATHER)
        ci.text(m,"4 X 4",Z*.047,.016,ALLOY,thickness=.174)
    else:
        for side in (-1,1):
            q=[vec(.056*side,-.04,.011),vec(.041*side,-.061,.005),vec(.026*side,-.153,.001)]
            m.tube(q,.014,ci.ABS,8)
            m.tube(np.array(q)+Z*.013,.0026,ci.TIN,6)
        colour=MILK if group==38 else ci.LEATHER
        m.pad(Z*.003,(.177,.131,.060),.046,ci.ABS,.01,6,True)
        m.pad(Z*.029,(.169,.123,.015),.039,colour,.006,5)
        m.pad(Z*.034,(.142,.092,.010),.035,colour,.002,5)
        m.cylinder(Z*.045,.028,.009,ALLOY)
        m.cylinder(Z*.048,.024,.004,ci.PIANO)
        ci.text(m,"SRS",vec(.0,-.038,.040),.007,ci.DULL)
        if group==38:
            m.line([vec(-.014,-.011,.05),vec(.0,.012,.05),vec(.014,-.011,.05)],.0035,ALLOY)
        else:
            m.line([vec(-.017,.0,.05),vec(.0,-.01,.05),vec(.017,.01,.05)],.004,ci.TIN)
    return m


def clock(m,p,h):
    for k in range(4):
        ci.segment(m,p+X*(k-1.5)*h*.946+X*(.126 if k>1 else -.126)*h,h,15+k)
    for s in (-1,1):m.line([p+Y*h*.239*s,p+Y*h*.376*s],h*.124,ci.PAPER)


def trip(m,p,h):
    ci.text(m,"TRIP",p-X*h*3.65,h*.475,ci.MILD)
    for k in range(4):
        ci.segment(m,p+X*(k-1.5)*h*.913+X*(.44*h if k==3 else 0.),h,11+k)
    ci.text(m,".",p+X*h*1.135-Y*h*.427,h*.538,ci.ACTIVE,thickness=.177)
    ci.text(m,"KM",p+X*h*3.196,h*.398,ci.MILD)


def strip(m,p,width,height,sport=False):
    for n in range(16):
        m.joint=(20+n,.0)
        x=width*((n+.5)/16.-.5)
        y=height*(.397+.603*n/15. if sport else 1.)
        m.line([p+X*x,p+X*x+Y*y],width*.048,ci.RED if n>12 else ci.AMBER if n>9 else ci.ACTIVE)
    m.joint=(0,0)


def console(m,group,lift):
    if group==0:return
    if group==37:
        # A compact bank of shift LEDs above the twin instruments.
        with m.at(ci.PANEL+Y*lift,rotation(X,ci.PANEL_TILT)):
            m.pad(vec(.0,.070,.031),(.147,.017,.024),.005,CARBON)
            strip(m,vec(.0,.065,.044),.131,.009)
    axes=rotation(Y,-.16)@rotation(X,-.195)
    p=vec(.0,.932+lift,-.470)
    with m.at(p,axes):
        if group==1:
            m.pad(Z*.0,(.342,.133,.067),.022,ci.ABS,.006,4,True)
            m.pad(Z*.031,(.335,.125,.014),.018,WOOD)
            m.pad(Z*.04,(.298,.091,.012),.016,ci.TIN)
            m.pad(Z*.044,(.289,.083,.01),.013,ci.SCREEN)
            clock(m,vec(-.081,.0,.051),.024)
            trip(m,vec(.069,.0,.051),.018)
            m.line([vec(-.016,-.026,.051),vec(-.016,.026,.051)],.0014,ci.MILD)
        elif group==3:
            # The bubble in the right dial follows actual roll and pitch.
            m.pad(Z*.0,(.326,.148,.061),.018,ci.GRIP,.006,4,True)
            m.pad(Z*.032,(.312,.137,.016),.017,ci.SATIN)
            m.pad(Z*.039,(.291,.118,.013),.011,ci.RUBBER)
            m.pad(vec(-.058,.0,.046),(.151,.094,.01),.007,ci.SCREEN)
            for k in range(3):
                ci.segment(m,vec(-.062+(k-1)*.032,.009,.052),.036,k+1)
            ci.text(m,"KM/H",vec(-.058,-.026,.052),.009,ci.PAPER)
            p=vec(.083,.0,.054)
            m.cylinder(p-Z*.005,.052,.011,ALLOY,44)
            m.cylinder(p-Z*.002,.047,.005,ci.FACE,44)
            for r in (.013,.025,.038):
                m.tube(ci.ring(r,32)+p,.00065,ci.MILD,4,True)
            for d in (X,Y):m.line([p-d*.042,p+d*.042],.001,ci.MILD)
            m.joint=(36,.0)
            m.cylinder(p+Z*.003,.006,.001,ci.AMBER,16)
            m.joint=(0.,0.)
        elif group==4:
            m.pad(Z*.0,(.315,.138,.059),.011,ci.ABS,.006,3,True)
            m.pad(Z*.032,(.298,.124,.012),.01,CARBON)
            m.pad(Z*.039,(.267,.093,.012),.009,ci.PIANO)
            m.pad(Z*.045,(.253,.081,.008),.006,ci.SCREEN)
            strip(m,vec(.0,.004,.051),.216,.026,True)
            trip(m,vec(.0,-.018,.051),.018)
        elif group==35:
            # Walnut trim, two knurled knobs and a recessed odometer.
            m.pad(Z*.0,(.342,.133,.067),.013,ci.RUBBER,.004,5,True)
            m.pad(Z*.031,(.338,.125,.014),.012,WOOD)
            m.pad(Z*.039,(.219,.083,.012),.008,ALLOY)
            m.pad(Z*.044,(.206,.073,.009),.005,ci.SCREEN)
            trip(m,Z*.05,.021)
            for side in (-1,1):
                p=side*X*.134
                m.cylinder(p+Z*.044,.023,.016,ALLOY)
                m.cylinder(p+Z*.055,.019,.012,ci.GRIP,28)
                m.line([p+Z*.056+Y*.009,p+Z*.056+Y*.018],.0023,ci.PAPER)
                m.line([p+Z*.039-Y*.043-X*.019,p+Z*.039-Y*.043+X*.019],.003,ALLOY)
        elif group==36:
            m.pad(Z*.0,(.328,.143,.061),.018,ci.GRIP,.006,5,True)
            m.pad(Z*.03,(.312,.129,.015),.013,GREY)
            m.pad(Z*.039,(.284,.096,.011),.008,ci.SHADE)
            m.pad(vec(-.044,.0,.043),(.165,.079,.011),.005,ci.SCREEN)
            trip(m,vec(-.044,.0,.049),.017)
            m.cylinder(vec(.082,.0,.045),.044,.013,ALLOY,42)
            m.cylinder(vec(.082,.0,.049),.04,.005,ci.FACE,42)
            ci.text(m,"4X4",vec(.082,.009,.05),.012,ci.PAPER,thickness=.157)
            m.line([vec(.057,-.019,.05),vec(.076,-.004,.05),vec(.088,-.015,.05),
                    vec(.096,-.008,.05),vec(.108,-.019,.05)],.002,ci.AMBER)
        elif group==37:
            m.pad(Z*.0,(.322,.121,.064),.019,CARBON,.006,4,True)
            m.pad(Z*.036,(.296,.096,.019),.009,ci.PIANO)
            for side in (-1,1):
                m.pad(vec(.092*side,.0,.048),(.088,.063,.012),.005,ci.FACE)
            ci.text(m,"RPM",vec(-.093,.015,.055),.007,ci.PAPER)
            strip(m,vec(-.092,-.021,.056),.073,.023,True)
            m.cylinder(Z*.048,.042,.018,GREY)
            m.cylinder(Z*.053,.037,.01,ci.SCREEN)
            clock(m,Z*.056,.013)
            trip(m,vec(.092,.0,.055),.009)
        else:
            wide=group==39
            w=.357 if wide else .304
            h=.159 if wide else .194
            m.pad(Z*.0,(w,h,.059),.017,ci.ABS,.006,4,True)
            m.pad(Z*.031,(w-.011,h-.011,.016),.011,ci.TIN)
            m.pad(Z*.04,(w-.016,h-.016,.011),.009,ci.PIANO)
            m.pad(Z*.047,(w-.032,h-.036,.008),.007,ci.SCREEN)
            if wide:
                clock(m,vec(-.084,.018,.053),.034)
                strip(m,vec(.064,.002,.053),.126,.031,True)
                ci.text(m,"RPM",vec(.068,.044,.053),.008,ci.PAPER)
                trip(m,vec(.0,-.027,.053),.021)
            else:
                clock(m,vec(.0,.032,.053),.047)
                trip(m,vec(.0,-.041,.053),.023)
                m.line([vec(-.113,-.009,.053),vec(.113,-.009,.053)],.0014,ci.TIN)
            for s in (-1,1):
                m.line([vec(-.092,.0,.052)+Y*(h*.5-.013)*s,
                        vec(.084,.0,.052)+Y*(h*.5-.013)*s],.002,ci.TIN)
