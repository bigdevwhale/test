"""Walking lanes and clearings of the hillside park. Coordinates in local metres.
The rides and lodge follow the aerial footprints. Individual rope spans are a
reconstruction within the reported ~3000 square metres, not a tree survey.
"""
import math
import numpy as np
import forest_pond
from scipy.spatial import cKDTree
import park_family
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d

# Three non-intersecting courses around the central woodland path.
COURSES = [
    [(284,-212),(278,-216),(273,-211),(272,-218),(271,-224),(271,-229),
     (270,-236),(275,-240),(276,-234),(277,-229),(278,-224),(281,-221),(282,-216)],
    [(299,-215),(304,-219),(310,-216),(317,-213),(322,-218),(319,-225),
     (324,-231),(317,-235),(312,-232),(309,-238),(303,-236),(305,-229),(300,-225)],
    [(293,-231),(295,-238),(288,-243),(281,-241),(274,-246),(278,-253),
     (286,-251),(295,-255),(303,-250),(312,-254),(320,-250),(314,-244),(303,-243)]
]
# Coordinates, lane widths and terraces of the amusement grounds share
# one reference frame with the Ferris wheel and the children's areas.
CLEAR = [(173,1,22.7),(*forest_pond.STATUE,5.25)]
LANES = [
    *forest_pond.LANES,
    *park_family.PATHS,
    ("squirrel",3.1,"dirt",[(282,-179),(287,-190),(295,-198),(295,-214),(296,-223),(297,-232)])
]
def grade(gx,gz,hgt,ht,court_grade,stone,paved,dirt,mask,x0,z0):
    court_grade(297,-228,29,25,11,float(ht(297,-228))-.085*(gz+228)-.017*(gx-297))
    court_grade(295,-205,5,4,5,float(ht(295,-205)))
    court_grade(312,-208,6,3,5,float(ht(312,-208)))
    # Bare soil below the platforms, leaf litter and occasional grass between.
    p = [(269,-203),(268,-247),(278,-257),(316,-257),(327,-251),(327,-211),(319,-202)]
    np.maximum(dirt,mask([p])*.72,out=dirt)
    np.maximum(stone,mask([[(306,-212),(318,-212),(318,-202),(306,-202)],
                          [(291,-210),(300,-210),(300,-199),(291,-199)]]),out=stone)
    # Red brick paving continues in front of the gate. Remove the protruding end of the asphalt.
    patch=np.s_[-19-z0:22-z0,145-x0:195-x0]
    yy,xx=np.mgrid[-19:22,145:195]
    u,v=.7071*(xx-173+yy-1),.7071*(-xx+173+yy-1)
    paved[patch][(v<6.68)&(v>-5)&(u>-21)&(u<16)]=0

def free(x,z):
    return not (park_family.in_grove(x,z) or 268<x<328 and -256<z<-200 or 213<x<239 and -201<z<-160 or
                any(math.hypot(x-px,z-pz)<r for px,pz,r in CLEAR))

def plant(tr):
    x,z=tr[:,:2].T
    remove = ((268<x)&(x<328)&(-257<z)&(z<-201) |
              (213<x)&(x<239)&(-201<z)&(z<-178) |
              (abs(x-226)<5)&(-180<z)&(z<-159))
    for cx,cz,r in CLEAR:
        remove |= np.hypot(x-cx,z-cz)<r+.8
    anchor = [(x,z,[3,4,1,0,3][i%5],1.18+(i*17%8)*.026)
              for route in COURSES for i,(x,z) in enumerate(route)]
    return np.vstack((tr[~remove],anchor))

def trails(roads,lamps,bench,ht,way,x0,z0):
    # Leave gaps at path junctions and seating niches in the uphill retaining walls.
    furniture = [(b['x'],b['z']) for b in bench]+[p[:2] for p in lamps]
    barrier = cKDTree(furniture)
    walls=[]
    for r in roads:
        name = r["id"]
        if name not in ("gorky_wood","amusements","glade",94550895,79429115):continue
        p = r['d']
        length = np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
        a = np.arange(0,length[-1],1.95)
        centers = np.stack([gaussian_filter1d(np.interp(a,length,t),1.6) for t in p.T],axis=1)
        dirs = np.gradient(centers,axis=0)
        norm = dirs[:,::-1]*[1,-1]/np.maximum(.1,np.linalg.norm(dirs,axis=1))[:,None]
        # Consistent side over each run.
        dh = gaussian_filter1d(ht(*(centers+norm*6).T)-ht(*(centers-norm*6).T),3.7)
        for side in (-1,1):
            points = centers+norm*(r["w"]*.5+.38)*side
            x,z = points.T
            ok = ((dh*side>.52)&(x>-422)&(z<-18)&(barrier.query(points)[0]>2.14)&
                  (way[(z-z0).astype(int),(x-x0).astype(int)]<.43))
            current = []
            for j,(xx,zz) in enumerate(points):
                if ok[j] and free(xx,zz) and not forest_pond.limits(xx,zz):
                    current.append([round(xx,2),round(zz,2),round(min(.98,.44+abs(dh[j])*.19),2)])
                else:
                    if len(current)>4:walls.append(current)
                    current=[]
            if len(current)>4:walls.append(current)
    return dict(courses=COURSES,walls=walls,track=park_family.track().tolist(),
                pond=forest_pond.furniture())
