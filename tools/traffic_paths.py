"""Direct ambient traffic along the one-way graph in the OSM snapshot.

No intersection teleports. Curved corners and right hand lane offsets are
baked in metres so the runtime only has to sample a closed polyline.
"""
from math import hypot,ceil,sin,cos,pi
import networkx as nx
import gorky_carriageway
import numpy as np
from shapely import LineString,Point
from scipy.spatial import cKDTree

# The anchors constrain route choice at the main junctions. The paths in
# between are network paths, not straight segments through the buildings.
CIRCUITS=[
    (13,[270+411j,561+100j,485+31j,196+343j]),
    (3,[-166-2j,161+14j,16+173j]),
    (13,[-247+811j,-480+1127j,-176+1116j,-179+866j,261+402j,196+343j]),
    (9,[-494+715j,16+173j,-166-2j,-677+539j]),
    (19,[-480+1127j,-360+1811j,753+1200j,644+756j,435+572j]),
    (5,[435+572j,261+402j,59+492j,299+721j]),
    (14,[627+751j,434+957j,345+1054j,118+1293j,435+572j]),
    (14,[998+1091j,644+756j,1103+131j,1588+1167j]),
    (7,[-360+1811j,-480+1127j,-703+1135j,-543+1946j]),
    (13,[1105+97j,1071+101j,485+31j,196+343j,59+492j,299+721j,435+572j]),
    (14,[435+572j,443+222j,616+384j,964+766j,998+1091j])
]
# A scenic round trip based on city route 5. The forecourt at Pismyanka
# and the local loop by the sports quarter are modelled separately.
BUS=[-924-523j,-960-508j,-1204-208j,-951+228j,-677+539j,
     -703+1135j,-480+1127j,-68+1112j,299+721j,435+572j,
     892+131j,1071+101j,1173+150j,1588+1167j,753+1200j,
     871+2257j,650+2210j,545+2682j,138+3593j,79+3879j]

def graph(d):
    g=nx.DiGraph()
    for e in d.ways.values():
        t=e.get("tags",{})
        kind=t.get("highway")
        if kind not in d.widths or kind in ("living_street","pedestrian"):continue
        if t.get('surface') in ('ground','dirt','earth','sand'):continue
        oneway=t.get('oneway','yes' if t.get('junction')=='roundabout' else 'no')
        p=[k for k in e["nodes"]if k in d.nodes]
        for a,b in zip(p,p[1:]):
            if not (d.district(d.nodes[a],10) and d.district(d.nodes[b],10)):continue
            length=abs(d.nodes[a]-d.nodes[b])
            if length<.1:continue
            weight=length*({'service':4.31,'residential':1.468}.get(kind,1.))
            width=d.road_width(t,d.widths[kind])
            if oneway!='-1':g.add_edge(a,b,w=weight,kind=kind,width=width,way=e['id'])
            if oneway!='yes':g.add_edge(b,a,w=weight,kind=kind,width=width,way=e['id'])
    return g

def slot(width,outer):
    if width>11.:return width*(.373 if outer else .125)
    return min(1.81,width*.222)

def lane(path,outer=False):
    ret=[]
    for i,(p,w) in enumerate(path):
        a,b=path[i-1][0],path[(i+1)%len(path)][0]
        if min(abs(p-a),abs(b-p))<.1:raise ValueError(('Repeated route point',p))
        v=(p-a)/abs(p-a)
        u=(b-p)/abs(b-p)
        proj=(v/u).real
        if proj<-.86:raise ValueError(('U-turn at',p))
        d1=slot(path[i-1][1],outer)
        d2=slot(w,outer)
        pivot=p+(v*d1+u*d2)*1j/(1.+max(-.4,proj))
        if proj>.99:
            ret.append(pivot)
            continue
        right=(u/v).imag>0
        length=5.11 if right else 10.161
        # A nearby crosswalk marker is often a collinear node. Let the arc
        # reach past half the straight distance there, never past a corner.
        prev=path[i-2][0]
        later=path[(i+2)%len(path)][0]
        entry=.93 if ((a-prev)/v).real>.974*abs(a-prev) else .474
        exit_=.93 if ((later-b)/u).real>.974*abs(later-b) else .474
        last=p-v*min(abs(p-a)*entry,length)+v*d1*1j
        next_=p+u*min(abs(b-p)*exit_,length)+u*d2*1j
        # Narrow intersections can be shorter than the lateral offset.
        if ((pivot-last)/v).real<.41 or ((next_-pivot)/u).real<.41:
            pivot=p+(v*d1+u*d2)*.5j
        for t in (0.,.2,.4,.6,.8,1.):
            ret.append((1.-t)**2*last+2.*(1-t)*t*pivot+t*t*next_)
    return ret+[ret[0]]

def bake(d,signals,stops):
    g=graph(d)
    ids=list(g.nodes)
    lookup=cKDTree(d.pairs(d.nodes[k]for k in ids))
    def path(points,closed=True):
        keys=[ids[i]for i in lookup.query(d.pairs(points))[1]]
        out=[]
        for a,b in zip(keys,keys[1:]+([keys[0]] if closed else [])):
            part=nx.shortest_path(g,a,b,weight='w')
            for i,j in zip(part,part[1:]):
                out.extend((p,g[i][j]['width']) for p in gorky_carriageway.leg(g[i][j]['way'],d.nodes[i],d.nodes[j]))
        return out
    # The railway terminal has an open loop in front of the passenger hall.
    here=path(BUS,False)
    there=path(BUS[::-1]+[-856-462j,-890-410j,-967-482j,-924-523j],False)
    forecourt=[(68+3881j,7.),(65+3886j,7.),(68+3891j,7.),(76+3893j,7.),(81+3887j,7.)]
    bus=here+forecourt+there
    records=[]
    def record(line,count,service=False):
        outer=service or len(records) in (4,8)
        points=lane(line,outer)
        s=LineString(d.pairs(points))
        def location(q,v,max_dist=4.8):
            # A road may be used in both directions. Match the direction as
            # well as the position, including through the two terminal loops.
            dist=s.project(Point(q.real,q.imag))
            a,b=[complex(*s.interpolate((dist+t)%s.length).coords[0]) for t in (-1.6,1.6)]
            heading=(b-a)/max(.001,abs(b-a))
            if (heading/v).real<.79 or abs(q-.5*(a+b))>max_dist:return None
            return dist
        lights=[]
        for x,z,ux,uz,w,phase,*_ in signals:
            pos=complex(x,z)
            vector=complex(ux,uz)
            offset=location(pos+vector*(13.43-slot(w,outer)*1j),-vector,3.825)
            if offset is not None:lights.append([round(offset,2),phase])
        halt=[]
        if service:
            for x,z,ux,uz,name,shelter,w in stops:
                p=complex(x,z)
                axis=complex(ux,uz)
                offset=location(p-axis*1j*(w*.5+3.68-slot(w,outer)),axis,3.2)
                if offset is not None:halt.append(round(offset,2))
            halt.append(round(s.project(Point(67,3889)),2))
            halt.append(0.)
        records.append(dict(path=[[round(p.real,3),round(p.imag,3)]for p in points],
                        length=round(s.length,3),count=count,lights=sorted(lights),stops=sorted(halt)))
    for n,anchors in CIRCUITS:record(path(anchors),n)
    record(bus,1,True)
    print("Traffic",sum(q['count'] for q in records),"routes",len(records),
          "km",round(sum(q['length']for q in records)/1000,1),"halts",len(records[-1]['stops']),flush=True)
    return records
