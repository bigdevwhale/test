"""Residential buildings in the six municipal courtyards beside the stadium,
Lyzhnaya and Murzina. The local positive Z side faces the entrances.

Angles refer to the first axis (east, south). Stairwells centre on the short
footpaths in the site plans. Projections are measured from the main wall.
"""
import math
import numpy as np
from shapely import Point, STRtree, LineString

SITES={
# tag, storeys, axis, stairwells, roof, street, address
    31134373:('ku',1,-2.482185,[0],'73675b','Камышлинская улица','1'),
    31140432:('kp',5,-2.48959,[-1.28],'8a8382','Камышлинский переулок','1'),
    -18558:('lz25',1,-3.0115927,[-5.96,2.38],'8f9190','Лыжная улица','25'),
    427836248:('lz1',6,-0.79559,[-56.22,-47.18,-22.19,-10.78,10.61,20.72,43.37,51.58],'8f9ca4','Лыжная улица','1'),
    88291419:('lz2',6,0.769,[-26.9,-6.12,3.55,24.38],'596856','Лыжная улица','2'),
    246030857:('lz3',6,2.35659,[-22.22,1.35,25.9],'546580','Лыжная улица','3'),
    88291390:('lz4',5,2.27359,[-24.1,-7.6,7.9,24.3],'455a74','Лыжная улица','4'),
    88291359:('lz5',6,-2.41259,[-7.4,9.89],'66696e','Лыжная улица','5'),
    31142278:('m14',5,-0.30839,[-9.64,8.48],'876b6c','улица Ибрая Мурзина','14'),
    31142279:('m16',4,2.9493,[-19.1,-0.46,22.94],'716c6c','улица Ибрая Мурзина','16'),
    31142280:('m18',3,3.1188,[-18.5,1.46,21.32],'8d9198','улица Ибрая Мурзина','18'),
    31142281:('m18a',5,-2.7047,[-31.48,-14.62,2.96,19.34,34.04],'906454','улица Ибрая Мурзина','18А'),
    31502209:('m2a',3,-0.93469,[-0.27],'984939','улица Ибрая Мурзина','2А'),
    31502210:('m2g',3,-0.93469,[0],'984939','улица Ибрая Мурзина','2Г'),
    31502215:('m4',3,-0.93439,[-0.26],'994f46','улица Ибрая Мурзина','4'),
    # Suvorova: entrances of the address cards of 1, 2, 4 and 6.
    28998589:('sv1',5,3.1143,[-24.9,-7.0,8.1,25.5],'5a5f64','улица Суворова','1'),
    28998588:('sv2',5,-.0273,[-24.3,-7.5,7.0,26.1],'5a5f64','улица Суворова','2'),
    28998586:('sv4',5,1.5534,[-36.4,-21.3,-7.4,6.5,20.4,34.9],'565b60','улица Суворова','4'),
    28998587:('sv6',5,-1.6012,[-38.1,-23.0,-10.9,6.5,19.3,33.8],'565b60','улица Суворова','6'),
    254907382:('m2b',3,-0.85699,[-18.08,0.35,18.75],'903e32','улица Ибрая Мурзина','2Б'),
}
ADDRESSES={k:(street,num) for k,(*_,street,num) in SITES.items()}
# A second stadium building carries the same address. Keep its entry as
# "25 · стадион" and make the address without a qualifier open the courtyard.
WEST_HOUSE=(-904.82,19.15,18.19,9.21)
def add_west(houses,ht):
    x,z,w,d=WEST_HOUSE
    houses.append(dict(id=-18558,street='Лыжная улица',number='25',kind='house',
                       lv=1,rect=[x,z,w,d,SITES[-18558][2]],poly=[],y=round(float(ht(x,z)),2),
                       osip='',roof='929699',hip=False,name='',area=round(w*d,2)))

def faces(b,u):
    d=b['rect'][3]*.5
    if b['mz']=='lz1':d=7.94 if u < -51 else (7.78 if u>54.04 else 3.291)
    elif b['mz']=='m18a':d=7.43 if u < -21.26 else 3.84
    return d

def world(b,u,v):
    x,z,_,_,a=b['rect']
    return complex(x,z)+complex(math.cos(a),math.sin(a))*complex(u,v)

def ground(b,u=0.,v=0.):
    p=world(b,u,v)
    return p.real,p.imag

def revise(buildings):
    for b in buildings:
        if b['id'] not in SITES:continue
        name,lv,axis,doors,roof,street,num=SITES[b['id']]
        b.update(mz=name,lv=lv,kind='flat' if lv>=3 else 'house',
                 mz_doors=doors,roof=roof,street=street,number=num)
        b['rect'][4]=axis
        if name=='ku':
            b['mz_doors']=[]
        b['mz_front']=[round(faces(b,u),3) for u in b['mz_doors']]

def view(b):
    tag=b['mz']
    # Channel the sightline across the gap between parked cars, including
    # the row under the cantilever of Lyzhnaya 1.
    eye,look={
        'lz25':((5.58,13.3),(0.,3.8)),
        'kp':((4.36,17.7),(-1.28,5.6)),
        'ku':((-9.35,15.46),(-.64,4.0)),
        'm14':((6.23,14.91),(-.55,5.)),
        'm16':((-19.,17.9),(-9.,6.1)),
        'm18':((6.13,18.3),(1.46,6.2)),
        'm18a':((-10.24,21.14),(1.,3.4)),
        'm4':((9.37,22.27),(-.1,5.)),
        'm2g':((-.31,24.53),(.02,5.)),
        'm2a':((-11.28,22.52),(0.,4.83)),
        'm2b':((-.13,21.95),(.08,6.54)),
        'lz1':((12.17,20.36),(4.86,3.98)),
        'lz2':((13.26,17.98),(5.4,6.01)),
        'lz3':((9.13,26.64),(2.43,7.26)),
        'lz4':((8.36,15.44),(2.6,7.03)),
        'lz5':((-13.71,21.13),(-4.3,6.51)),
        'sv1':((13.2,19.),(8.1,6.2)),
        'sv2':((12.,19.),(7.,6.2)),
        'sv4':((11.2,18.),(6.5,6.2)),
        'sv6':((11.2,18.),(6.5,6.2)),
    }[tag]
    return world(b,*eye),world(b,*look)

def foundations(terrain,x0,z0,step,houses):
    # Hold the apron at the same elevation as the doorstep. The levelling
    # falls away before it reaches the other side of the driveway. On Suvorova
    # the general grading is enough and the road beside the walls stays.
    for b in houses:
        if 'mz' not in b or b['mz'].startswith('sv'):continue
        x,z,w,d,a=b['rect']
        c,s=math.cos(a),math.sin(a)
        r=math.hypot(w*.5,d*.5)+11.
        ix=slice(max(0,int((x-r-x0)/step)),int((x+r-x0)/step)+2)
        iz=slice(max(0,int((z-r-z0)/step)),int((z+r-z0)/step)+2)
        zz,xx=np.ogrid[iz,ix]
        X=xx*step+x0-x
        Z=zz*step+z0-z
        u,v=X*c+Z*s,-X*s+Z*c
        gap=np.hypot(np.maximum(abs(u)-w*.5,0.),np.maximum(abs(v)-d*.5,0.))
        for t,offset in zip(b['mz_doors'],b['mz_front']):
            gap=np.minimum(gap,np.hypot(np.maximum(abs(u-t)-1.5,0.),np.maximum(abs(v-offset-1.42)-1.4,0.)))
        k=np.clip((8.1-gap)/6.7,0.,1.)
        region=terrain[iz,ix]
        region+=(b['y']-region)*k*k*(3.-2.*k)


def sight(houses):
    lines=[]
    for b in houses:
        if 'mz' not in b or b['mz'].startswith('sv'):continue
        a,look=view(b)
        lines.append(LineString([(a.real,a.imag),(look.real,look.imag)]))
        for u,v in zip(b['mz_doors'],b['mz_front']):
            lines.append(LineString([ground(b,u,v),ground(b,u,v+5.23)]))
    return STRtree(lines)


def clear(index,x,z,gap=2.1):
    return len(index.query(Point(x,z),predicate='dwithin',distance=gap))!=0


def trees(original,houses):
    visible=sight(houses)
    if not len(visible):return original
    import shapely
    q=shapely.points(original[:,[0,2]])
    selected=visible.query(q,predicate='dwithin',distance=2.04)[0]
    return np.delete(original,np.unique(selected),axis=0)
