"""Pedestrian access to entrances and frontage alignments in local metres.

Service walks that are missing in the source are estimated. Keep the public
entrance connected to an existing path and never cut through another house.
"""
from collections import defaultdict
from math import cos, sin, hypot
from shapely import LineString, Point, Polygon, STRtree
from shapely.ops import nearest_points

# Reference point near the door, then yaw (radians), frontage width and the
# search title. Project onto the real footprint to keep additions flush.
SHOPS={
    28994762:[(-403.4,657.8,-.7412,12.95,'Почта России · Шашина, 25'),
              (-321.12,558.43,-2.312,6.1,'Канцтовары · Шашина, 25')],
    28999858:[(291.6,976.4,-.7358,9.21,'Салон · Тукая, 31')],
    28965737:[(-410.9,311.,-.7864,7.36,'Алия · Тукая, 3/11')],
    28965738:[(-281.07,434.16,-.7751,18.43,'Миляш · Тукая, 11')],
    28966405:[(57.4,713.18,-.752,5.1,'Алекс · Тукая, 25')],
    88734664:[(1038.6,181.,-.7571,13.87,'Почта России · Ленинградская, 21')],
    31127481:[(286.31,1046.54,-.7605,9.23,'Русалка · Гагарина, 44/32')],
    28995659:[(-348.1,1139.7,-3.112,8.48,'Югория · Ленинградская, 75')],
    28943651:[(379.5,542.,.8172,10.88,'Вега · Куйбышева, 30')],
    28943873:[(121.5,294.6,2.3846,10.02,'Ярмарка · Куйбышева, 20')],
    28937830:[(489.3,655.5,2.3903,15.87,'Магнит · Куйбышева, 36')],
}
# Important sites already have a designed forecourt or garden.
DESIGNED={88291366,88291392,89069071,303905747,31501918,28964873,28944253,28938161,28944099,94550855,243776382,28937837,
          261128606,264492811,28999290,298751795,61412485,530310498,304481583}

def outline(b):
    x,z,w,d,a=b['rect']
    f=complex(cos(a),sin(a))
    if b['poly']:
        p=[complex(*q) for q in b['poly']]
        if p[0]==p[-1]:p.pop()
        if sum((a.conjugate()*b).imag for a,b in zip(p,p[1:]+p[:1]))>0:
            p.reverse()
        return p
    return [complex(x,z)+f*(sx*w+sz*d*1j)*.5 for sx,sz in ((-1,-1),(-1,1),(1,1),(1,-1))]

def pairs(points):
    return [(v.real,v.imag) for v in points]

def corners(q,u,w,d):
    return pairs([q+u*(sx*w+sz*d*1j)*.5 for sx,sz in ((-1,-1),(-1,1),(1,1),(1,-1))])

def placements(b):
    p=outline(b)
    result=[]
    for x,z,yaw,w,title in SHOPS.get(b['id'],[]):
        f=complex(cos(yaw),-sin(yaw))
        a,c=min(zip(p,p[1:]+p[:1]),
                key=lambda v:abs(v[1]-v[0]-f*abs(v[1]-v[0]))+
                LineString(pairs(v)).distance(Point(x,z)))
        u=(c-a)/abs(c-a)
        mid=a+u*max(w*.5,min(abs(c-a)-w*.5,((complex(x,z)-a)/u).real))
        result.append([title,round(mid.real,3),round(mid.imag,3),yaw,w])
    if result:b['stores']=result
    return result

def paths(houses,road_lines,walk_lines,water,outer=False):
    """Estimate entrance walks on the offline map from the edge of each house."""
    lines=[]
    width=[]
    for group in (walk_lines,road_lines):
        start=len(lines)
        for p,w in group:
            if len(p)<2:continue
            edge=LineString(p)
            if edge.length<.05:continue
            lines.append(edge)
            width.append(w)
    paths_tree=STRtree(lines)
    streets=STRtree(lines[start:]) if outer else None
    footprints=[Polygon(pairs(outline(b)))for b in houses]
    obstacles=STRtree(footprints+[Polygon(loop) for loop in water if len(loop)>2])
    aprons=[]
    walks=[]
    drives=[]
    def clear(line,own,room):
        for j in obstacles.query(line,predicate='dwithin',distance=room):
            if j!=own:return False
            if line.intersection(footprints[own]).length>.52:return False
        return True
    def connect(q,u,w,depth=1.44,max_length=39.,through=False):
        anchor=q+u*1j*depth
        line=LineString(pairs([q,anchor]))
        if not clear(line,i,w*.32):return
        walks.append((pairs([q,anchor]),w))
        p=Point(anchor.real,anchor.imag)
        candidates=[]
        for j in paths_tree.query(p,predicate='dwithin',distance=max_length):
            target=nearest_points(p,lines[j])[1]
            r=complex(target.x,target.y)
            v=(r-anchor)/u
            if v.imag<-.73 and not through:continue
            if abs(v)<width[j]*.5+.348:return
            cost=abs(v)+.23*abs(v.real)+(1.56 if width[j]>4 else 0)
            candidates.append((cost,j,r))
        for _,j,r in sorted(candidates,key=lambda x:x[0]):
            line=LineString(pairs([anchor,r]))
            if clear(line,i,w*.29):
                walks.append((list(line.coords),w))
                break

    for i,b in enumerate(houses):
        x,z,w,d,a=b['rect']
        kind=b['kind']
        shops=placements(b)
        for title,sx,sz,yaw,width_ in shops:
            mid=complex(sx,sz)
            u=complex(cos(yaw),-sin(yaw))
            aprons.append(corners(mid+u*2.235j,u,width_+1.54,5.01))
            connect(mid,u,3.54,4.27,46.,True)
        if b['id'] in DESIGNED or b.get('osip'):continue
        if not outer and (-178<x<145 and -45<z<99 or 288<x<1210 and z<48):continue
        if kind in ('house','cottage','old'):
            # Follow the same gap left by the boundary mesh. Service lanes
            # and outbuildings can replace a separate front drive.
            if not outer:continue
            q=complex(x,z)
            line=lines[start+streets.nearest(Point(x,z))]
            target=nearest_points(Point(x,z),line)[1]
            to=complex(target.x,target.y)-q
            if not 6.<abs(to)<36.:continue
            u=to/abs(to)
            p=q+to-u*2.628/1j
            approach=p-to*.677
            route=LineString(pairs([approach,p]))
            if any(j!=i for j in obstacles.query(route,predicate='dwithin',distance=1.1)):continue
            drives.append((list(route.coords),3.64))
            continue
        p=outline(b)
        spans=list(zip(p,p[1:]+p[:1]))
        longest=max(abs(c-a)for a,c in spans)
        for a,c in spans:
            length=abs(c-a)
            if length<5.4:continue
            u=(c-a)/length
            if length>10. or kind=='stalin':
                # Rain apron along the foundations with room for drainpipes.
                line=LineString(pairs([a+u*.36j,c+u*.36j]))
                if clear(line,i,.15):walks.append((list(line.coords),1.31 if not outer else 2.19))
            if length<min(longest-.15,18.) or kind=='hall':continue
            if kind=='stalin':
                count=int((length-1.)/3.25)
                bays=list(range(2,count,5))
            elif outer:
                count=max(1,int(round(length/3.158)))
                bays=list(range(2,count,5)) if kind=='flat' else [int((count-1)*.5)]
            else:
                count=max(1,int((length-.9)/(3.15 if kind=='flat' else 2.85)))
                bays=list(range(3,count,6))
            for j in bays:
                q=a+u*(j+.5)*length/count
                if any(abs(q-complex(row[1],row[2]))<.5*row[4]+1.57 for row in shops):continue
                connect(q,u,2.25 if outer else 1.86,2.58,33. if longest>18 else 24.)
    return aprons,walks,drives
