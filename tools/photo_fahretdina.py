"""West side of Lyzhnaya. House numbers 1 to 14 along Rizy Fakhretdina.

The local baseline follows the residential way. U increases eastwards,
V points south. Roof forms and ancillary ranges follow the aerial view.
Street-level facade details behind the corner houses are estimates.
"""
from math import atan2
from photo_kuibysheva import _at


# The map lacks No. 8. ID is reserved for that measured footprint alone.
MISSING = -485001
_ORIGIN = complex(-874.49, -230.58)
_ALONG = complex(239.41, 19.36)
_ALONG /= abs(_ALONG)
_ANGLE = atan2(_ALONG.imag, _ALONG.real)
# OSM id, floors, body centre on baseline, extents, roof, wall, gates
_HOMES = {
    1:(427836252,2,11.917,-16.257,15.005,14.7,"654042","b7906b","5b3837"),
    2:(427836297,2,13.829,11.902,17.894,13.446,"584445","c8a572","673f38"),
    3:(427836302,2,40.547,-17.489,18.985,15.163,"385654","c99b73","355549"),
    4:(427836306,2,45.804,13.639,11.761,13.454,"514046","e0c299","574038"),
    5:(427836310,2,65.533,-16.534,16.779,14.98,"8a6253","ba805e","70473e"),
    6:(427836316,2,68.758,11.521,11.762,13.449,"754742","c09b76","673e3a"),
    7:(427836321,2,93.09,-23.078,11.762,13.449,"68695f","e0c5a1","4d5146"),
    8:(MISSING,2,96.806,13.392,17.339,16.28,"99765b","d6b38b","735343"),
    9:(427836330,2,122.856,-21.06,25.207,21.417,"797c72","c7a97a","4b514a"),
    10:(427836260,1,123.158,13.984,13.496,11.381,"514146","b48967","634a42"),
    11:(427836266,2,150.812,-21.789,11.762,13.449,"62645e","c6a674","6a5441"),
    12:(427836269,2,158.114,13.489,15.715,11.382,"654043","c8a67d","5c3937"),
    13:(427836273,2,174.295,-19.114,11.762,13.446,"54383b","b78961","503636"),
    14:(427836277,2,181.96,13.892,14.739,11.192,"594343","bb8a59","633b35"),
}

# Building spans in a common street survey. The first span owns the door.
# u,v,width,depth,wall height,ridge rise,form. Garage, wing, shed, main.
BLOCKS = {
    1:[(14.215,-18.04,10.43,11.06,5.673,2.139,"hip"),
       (6.762,-15.88,4.68,13.862,3.114,1.18,"garage")],
    2:[(13.822,11.914,17.882,13.437,5.648,2.563,"hip"),
       (25.487,20.868,6.195,8.294,3.207,1.142,"shed")],
    3:[(38.011,-17.52,13.88,8.94,5.643,2.014,"hip"),
       (37.36,-23.41,7.708,3.096,5.608,1.898,"wing"),
       (47.485,-17.466,5.104,14.916,3.222,1.406,"garage")],
    4:[(45.804,13.639,11.761,13.454,5.876,2.495,"hip")],
    5:[(67.912,-17.979,11.84,12.148,5.76,2.533,"hip"),
       (61.701,-13.534,9.167,9.164,3.459,1.917,"garage")],
    6:[(68.758,11.521,11.762,13.449,5.602,2.571,"hip"),
       (79.887,18.804,6.127,9.14,3.04,1.151,"shed")],
    7:[(93.09,-23.078,11.762,13.449,5.894,2.766,"hip"),
       (93.817,-14.279,12.129,4.215,3.454,1.715,"porch"),
       (102.775,-32.95,6.882,5.948,3.127,1.149,"garage")],
    8:[(99.057,15.751,12.837,11.564,5.655,2.576,"hip"),
       (90.42,11.453,4.566,12.352,3.214,1.18,"garage"),
       (95.734,7.643,6.152,4.782,3.236,1.147,"wing")],
    9:[(122.43,-17.148,13.76,13.673,5.635,2.179,"hip"),
       (122.886,-27.903,25.164,7.858,4.144,1.971,"rear")],
    10:[(123.158,13.984,13.496,11.381,3.762,2.667,"hip")],
    11:[(150.812,-21.789,11.762,13.449,5.914,2.574,"hip"),
        (151.179,-12.526,11.139,5.156,3.281,1.917,"porch")],
    12:[(158.114,13.489,15.715,11.382,5.667,2.32,"hip"),
        (164.575,19.419,4.265,4.563,3.212,1.461,"wing")],
    13:[(174.295,-19.114,11.762,13.446,5.461,2.597,"hip"),
        (184.21,-12.81,6.9,8.563,3.067,1.258,"garage")],
    14:[(181.96,13.892,14.739,11.192,5.608,2.77,"hip"),
        (190.71,9.611,5.885,8.959,3.44,1.273,"garage"),
        (182.539,9.148,4.705,6.588,5.398,1.917,"dormer")],
}

# Street-side bounds, setback, limit of the side hedge, wicket and door,
# width and centre of the car gate, end of the drive.
_LOTS = {
    1:(1.026,27.15,-7.21,-31.94,11.024,11.994,4.28,6.717,-8.97),
    2:(1.018,30.77,4.431,24.76,20.885,20.873,4.18,25.52,16.94),
    3:(27.15,54.48,-7.523,-29.65,41.481,40.682,4.836,47.525,-10.045),
    4:(30.77,56.169,5.46,24.783,41.788,41.788,4.507,37.037,16.606),
    5:(54.48,81.403,-7.238,-31.869,68.232,68.368,5.156,61.612,-9.124),
    6:(56.169,85.936,3.911,24.69,72.27,72.27,4.873,79.954,14.541),
    7:(81.403,106.711,-8.835,-36.257,97.036,96.135,4.268,102.782,-29.993),
    8:(85.936,112.629,4.328,24.893,102.266,102.219,4.274,90.462,5.31),
    9:(106.711,140.229,-7.484,-33.16,118.735,118.722,5.219,111.422,-24.001),
    10:(112.629,140.03,5.012,24.651,126.762,126.753,4.478,133.622,18.05),
    11:(140.229,162.806,-7.442,-32.053,146.777,147.364,4.239,143.081,-22.161),
    12:(140.03,168.437,5.539,24.216,151.802,152.191,5.046,146.323,16.64),
    13:(162.806,189.879,-7.13,-32.11,177.576,177.345,4.505,184.167,-8.564),
    14:(168.437,196.61,4.525,24.279,186.117,186.231,4.829,190.639,5.153),
}

# The line in front of homes 2 and 6 runs into the house itself. Widen
# the wicket up to the wall there. In the other gardens it opens into
# a short walk to the porch. No fence is repeated at a shared boundary.
def _point(u,v):
    z=_ORIGIN+complex(u,v)*_ALONG
    return round(z.real,3),round(z.imag,3)


def _frame(n):
    _,_,x,z,w,d,*_=_HOMES[n]
    return (*_point(x,z),w,d,round(_ANGLE,6))


SITES={row[0]:(f"rz{n}",row[1],1,row[6],"cottage")
       for n,row in _HOMES.items()}
KEYS={r[0] for r in SITES.values()}
FRAMES={f"rz{n}":_frame(n)for n in _HOMES}
ADDRESSES={row[0]:("улица Ризы Фахретдина",str(n))for n,row in _HOMES.items()}
VIEWS={}
ROWS={}
CLEAR={}
PARKING={}

def _lot(n):
    _,_,x,z,_,_,_,wall,fence=_HOMES[n]
    lo,hi,street,back,gate,door,width,drive,stop=_LOTS[n]
    toward=1 if street<0 else -1
    cells=BLOCKS[n]
    owner=next((k for k,q in enumerate(cells)if q[-1]=="porch"),0)
    _,v,_,d,*_=cells[owner]
    step=v+toward*d*.5
    joined=_LOTS.get(n+2)
    # Deliberately leave openings at the wicket and drive.
    spans=[]
    front=min(lo,hi)
    for left,right in sorted(((gate-.926,gate+.926),(drive-width*.5,drive+width*.5))):
        if left>front+.08:spans.append([front-x,street-z,left-x,street-z])
        front=right
    if hi>front+.08:spans.append([front-x,street-z,hi-x,street-z])
    if n<=2:spans.append([lo-x,street-z,lo-x,back-z])
    end=joined[2]if joined else street
    spans.append([hi-x,(max(street,end) if toward>0 else min(street,end))-z,hi-x,back-z])
    if not joined:
        u,v=(193.323,-8.29) if n==13 else (201.297,5.14)
        spans.append([hi-x,street-z,u-x,v-z])
    return dict(blocks=[[round(u-x,4),round(v-z,4),w,d,h,r,k]for u,v,w,d,h,r,k in cells],
                fences=spans, front=street-z, dir=toward, entrance=owner, gate=gate-x,
                door=door-x, threshold=step-z, drive=drive-x, width=width,
                end=stop-z, wall=wall, fence=fence)


def _near(n):
    _,_,cx,cz,*_=_HOMES[n]
    return (lambda x,z:(round(x-cx,3),round(z-cz,3)))


def _indices():
    for n,(oid,lv,cx,cz,*_)in _HOMES.items():
        key=f"rz{n}"
        info=_lot(n)
        toward=info["dir"]
        # The free shoulder between kerb and fence, clear of the lamp
        # row at stations 8, 48, 88, 128 and 168 m on the street.
        u=cx+(-1.425 if n in (1,9,13) else 1.516)
        eye=complex(*_point(u,-3.501*toward))
        target=complex(*_point(cx,cz))
        VIEWS[oid]=(eye,target)
        areas=[]
        for x,z,w,d,*_ in info["blocks"]:
            areas.append((x-w*.5-.53,x+w*.5+.53,z-d*.5-.48,z+d*.5+.48))
        u=info["drive"]
        v=info["end"]
        m=info["width"]*.5+.494
        top=-3.27*toward-cz
        areas.append((u-m,u+m,min(v,top),max(v,top)))
        left=min(info["gate"],info["door"])
        right=max(info["gate"],info["door"])
        v=info["threshold"]
        areas.append((left-1.465,right+1.465,min(v,top),max(v,top)))
        for x,z,xx,zz in info["fences"]:
            areas.append((min(x,xx)-.37,max(x,xx)+.37,min(z,zz)-.37,max(z,zz)+.37))
        CLEAR[key]=areas

    for n,coords in {
        1:[(3.022,-14.21,6,.64),(25.41,-18.54,6,.55),(22.53,-26.68,6,.72)],
        2:[(2.491,13.71,7,.41),(23.882,7.416,7,.46)],
        3:[(28.877,-23.76,3,.84),(51.996,-19.28,7,.473),(34.588,-10.51,6,.611)],
        4:[(32.255,9.288,6,.711),(32.322,14.458,6,.556),(54.461,19.63,6,.613)],
        5:[(80.079,-11.63,7,.43),(78.354,-19.468,6,.528),(78.428,-25.712,6,.64)],
        6:[(58.251,7.984,6,.42),(59.421,17.114,7,.473)],
        7:[(84.741,-13.02,6,.539),(83.88,-22.587,3,.783),(91.37,-10.145,7,.42)],
        8:[(87.629,20.233,6,.63),(111.21,14.727,7,.438)],
        9:[(136.835,-8.332,3,.892),(134.804,-11.757,6,.813),(136.112,-20.359,6,.645)],
        10:[(114.473,14.53,7,.421),(124.595,22.641,6,.583),(137.71,9.223,6,.68)],
        11:[(159.336,-11.837,6,.61),(160.034,-20.64,6,.743)],
        12:[(141.911,12.676,7,.47),(158.38,22.559,6,.681)],
        13:[(164.277,-10.084,6,.645),(165.522,-20.687,3,.871),(186.811,-23.022,6,.61)],
        14:[(171.467,14.918,6,.644),(171.94,20.133,6,.574),(194.53,20.545,7,.444)],
    }.items():
        local=_near(n)
        ROWS[f"rz{n}"]=[(*local(u,v),k,s)for u,v,k,s in coords]
    # Two cars on the front aprons and one set back from the kerb.
    for n,x,z,a in [(7,101.448,-5.831,.314),(9,111.793,-15.217,-.861),
                    (11,143.237,-5.416,.182)]:
        PARKING[f"rz{n}"]=[(*_near(n)(x,z),a)]


_indices()


def add_missing(houses):
    # This is an inner-world address only. Use its neighbours to tell
    # this pass apart from the outer district pass, including small tests.
    ids={b["id"]for b in houses}
    if not {427836321,427836330}<=ids or MISSING in ids:return
    # Composite outline of the west garage, its link and the hipped house.
    contour=[(88.137,5.277),(98.81,5.277),(98.81,9.969),(105.475,9.969),
             (105.475,21.533),(92.638,21.533),(92.638,17.629),(88.137,17.629)]
    houses.append(dict(id=MISSING, street=ADDRESSES[MISSING][0], number="8",
                       kind="cottage", lv=2, rect=list(FRAMES["rz8"]), y=19.67,
                       poly=[list(_point(u,v)) for u,v in contour], osip="", roof=_HOMES[8][6],
                       hip=True, name="", area=232.998))


def revise(b):
    n=int(b["vah"][2:])
    b["vah_frame"]=list(FRAMES[b["vah"]])
    b["rz_plot"]=_lot(n)


def works(b,walk,lot,stone,level,porch):
    detail=b["rz_plot"]
    toward=detail["dir"]
    u,door=detail["gate"],detail["door"]
    v=detail["threshold"]
    n=int(b["vah"][2:])
    r=-_HOMES[n][3]
    for x,z,w,d,h,rise,k in detail["blocks"]:
        level(x,z,w+.336,d+.376)
    # The garage apron reaches the asphalt, the wicket leads directly to
    # the three steps. Leave a grass verge either side of the drive.
    depth=min(1.717,max(.408,abs(detail["front"]-v)-.06))
    porch(door,v+.5*depth*toward,2.218,depth)
    walk(u,r-1.925*toward,u,detail["front"],1.37)
    walk(u,detail["front"],door,v+.173*toward,1.261)
    a=detail["end"]
    d=r-1.979*toward
    lot(detail["drive"],(a+d)*.5,detail["width"]+.334,abs(a-d))
    if n in (7,11):
        u=99.804 if n==7 else 143.253
        lot(u-_HOMES[n][2],r-5.323,7.566,4.264)
    if n==9:
        stone(12.49,2.222,6.293,15.77)
        lot(-11.459,4.63,7.355,10.668)
