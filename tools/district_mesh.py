"""Bake residential districts in metre-scale meshes and instanced components.

The centre uses hand-made scenery. Outlying building polygons from build_city
are grouped by tile. Near details are independent meshes with shorter draw
distances. The little-endian arrays can be read directly by Godot.
"""
from pathlib import Path
from math import sin, cos, pi, floor, hypot, ceil, atan2
from collections import defaultdict, Counter
import struct
import random
import kuibysheva
from road_grade import road_width
import json
import zlib
import numpy as np
import shapely
from shapely import Polygon, Point, LineString, STRtree
from geodesy import KX, KZ, LAT, LON

D = Path(__file__).resolve().parents[1] / "data"
city = json.loads((D / 'city.json').read_bytes())
core = json.loads((D / 'world.json').read_bytes())
src = json.loads((D / 'src/city.json').read_bytes())
import lane_axes
lane_axes.fix(src['elements'])
nodes = {a["id"]: complex((a["lon"] - LON) * KX,(LAT - a["lat"]) * KZ)
         for a in src['elements'] if a['type']=='node'}
import osipenko
osipenko.move_road(nodes)
import photo_tolstogo
photo_tolstogo.move_road(nodes)
import kuibysheva_street
kuibysheva_street.move_road(nodes)
ways = {e['id']:e for e in src['elements'] if e['type']=='way'}
terrain = np.fromfile(D/"city_h.bin","<f4").reshape(city['nz'],city['nx'])
ground = np.fromfile(D/"height.bin","<f4").reshape(core["nz"],core["nx"])
w0,z0=city['x0'],city['z0']
w1,z1=w0+city['w'],z0+city['h']
houses=city["houses"]
walls = ["d9ccb4","d4c195","ceb596","ccc3bc","ddccb7","b6b5b1","d1b785","c9c6bb","ceae93"]
paint = ["d2b88e","c0ceb2","e7e1d3","bf775b","c7bd98","d4c4a0","b66a52","d9d4c8","d0bfa1","afc8c0","e4e6d3"]
roofs = ["8e4438","755048","55706c","806d5d","958b77","786568","7b3532","884735","31837a","516675","485665","887665","606068","742f31","788688"]
palettes = {"red":"893535","green":"376158","brown":"764e3c","blue":"426691",
           "grey":"6e7275","gray":"71716e","silver":"a5a9a7","black":"414247",
           "orange":"aa5c36","yellow":"ebc979","white":"e2ddd7","beige":"d2b89f"}
def rgb(value):
    return tuple(int(value[k:k+2],16)/255 for k in (0,2,4))+(1.,)

def color(t, fallback):
    text=palettes.get(t,t).strip('#')
    if len(text)!=6:return fallback
    try:int(text,16)
    except ValueError:return fallback
    return text

def height(q):
    x,z=q.real,q.imag
    if -1100<=x<=1500 and -1250<=z<=950:
        ux,vz=(x+1100)*.5,(z+1250)*.5
        a=ground
    else:
        ux,vz=(x-w0)*.25,(z-z0)*.25
        a=terrain
    i,j=min(a.shape[1]-2,max(0,int(ux))),min(a.shape[0]-2,max(0,int(vz)))
    dx,dz=min(1.,max(0.,ux-i)),min(1.,max(0.,vz-j))
    return float((a[j,i]*(1-dx)+a[j,i+1]*dx)*(1-dz)+(a[j+1,i]*(1-dx)+a[j+1,i+1]*dx)*dz)

def district(q,margin=0):
    return (w0+margin<q.real<w1-margin and z0+margin<q.imag<z1-margin)

def dot(u,v):
    return u.real*v.real+u.imag*v.imag

def closest(q,a,b):
    v=b-a
    return a+v*max(0.,min(1.,dot(q-a,v)/max(.0001,dot(v,v))))

def polygon(b):
    x,z,w,d,a=b['rect']
    cen=complex(x,z)
    u=complex(cos(a),sin(a))
    if b['poly']:
        p=[complex(*q)for q in b['poly']]
        if p[-1]==p[0]:p.pop()
        if sum((a.conjugate()*b).imag for a,b in zip(p,p[1:]+p[:1]))>0:
            p.reverse()
        return p
    return [cen+u*(s*w+1j*t*d)*.5 for s,t in ((-1,-1),(-1,1),(1,1),(1,-1))]

def pairs(x):
    return [(v.real,v.imag)for v in x]

def vertex(p,y):
    return (p.real,y,p.imag)

def write_int(n):
    return struct.pack('<I',int(n))

class Mesh:
    def __init__(self):
        self.p=[]
        self.uv=[]
        self.info=[]
        self.tint=[]
        self.index=[]

    def face(self,ps,uv,col,mode,pitch=0):
        i=len(self.p)
        n=len(ps)
        self.p.extend(ps)
        self.uv.extend(uv)
        self.info.extend([(pitch,mode)]*n)
        self.tint.extend([rgb(col)]*n)
        self.index.extend([i,i+2,i+1])
        if n==4:self.index.extend([i,i+3,i+2])

    def wall(self,a,b,y,h,col,mode,pitch=0):
        w=abs(a-b)
        self.face([vertex(a,y),vertex(b,y),vertex(b,y+h),vertex(a,y+h)],
                  [(0,0),(w,0),(w,h),(0,h)],col,mode,pitch)

    def slope(self,a,b,c,d,base,rise,col,mode=6):
        w=abs(b-a)
        if w<.04:return
        u=(b-a)/w
        z=hypot(dot(c-a,1j*u),rise)
        ps=[vertex(a,base),vertex(b,base),vertex(c,base+rise)]
        uv=[(0,0),(w,0),(dot(c-a,u),z)]
        if abs(d-c)>.001:
            ps.append(vertex(d,base+rise))
            uv.append((dot(d-a,u),z))
        self.face(ps,uv,col,mode)

    def roof(self,points,y,col):
        # Footprint loops run clockwise in x,z. In Godot the top
        # of a roof therefore has a positive Y normal before winding.
        if len(points)==4 and Polygon(pairs(points)).equals(Polygon(pairs(points)).convex_hull):
            self.face([vertex(p,y)for p in points],
                      [(p.real-points[0].real,p.imag-points[0].imag)for p in points],col,5)
            return
        shape=Polygon(pairs(points))
        if not shape.is_valid:shape=shape.buffer(0)
        for tri in shapely.constrained_delaunay_triangles(shape).geoms:
            p=list(tri.exterior.coords)[:3]
            if tri.exterior.is_ccw:p.reverse()
            self.face([(x,y,z) for x,z in p],[(x-p[0][0],z-p[0][1])for x,z in p],col,5)

    def serialize(self):
        pos=np.asarray(self.p,dtype='<f4')
        index=np.asarray(self.index,dtype='<i4')
        # Vertices are shared within a face, never across a hard edge.
        i,j,k=index.reshape(-1,3).T
        normals=np.zeros_like(pos)
        tri=np.cross(pos[k]-pos[i],pos[j]-pos[i])
        normals[i]=tri;normals[j]=tri;normals[k]=tri
        lengths=np.linalg.norm(normals,axis=1)
        if not (np.all(lengths>0) and np.isfinite(pos).all()):
            raise ValueError('degenerate geometry in district')
        normals/=lengths[:,None]
        return b''.join([write_int(len(pos)),write_int(len(index)),pos.tobytes(),
                         normals.tobytes(),np.asarray(self.uv,'<f4').tobytes(),
                         np.asarray(self.info,'<f4').tobytes(),np.asarray(self.tint,'<f4').tobytes(),
                         index.tobytes()])

meshes=defaultdict(Mesh)
inst=defaultdict(list)
types=Counter()
fences=[]
def add(kind,q,y,u,sx=1.,sy=1.,sz=1.):
    # +X along the wall, +Z outwards. Rows of a Godot MultiMesh transform.
    if min(sx,sy,sz)<=0 or not district(q):return
    key=(kind,floor(q.real/196),floor(q.imag/196))
    c,s=u.real,u.imag
    inst[key].append((c*sx,0,-s*sz,q.real,0,sy,0,y,s*sx,0,c*sz,q.imag))
    types[kind]+=1

widths={'secondary':9.5,'tertiary':8.5,'unclassified':7.0,'residential':5.8,'service':4.8,
        'living_street':5.4,'pedestrian':6.5}
roads=defaultdict(list)
streets=[]
for e in ways.values():
    t=e.get('tags',{})
    if t.get('highway') not in widths:continue
    line=[nodes[k] for k in e['nodes'] if k in nodes]
    for a,b in zip(line,line[1:]):
        if abs(a-b)<.05:continue
        row=(a,b,road_width(t,widths[t["highway"]]))
        streets.append(row)
        if t.get('name'):roads[t['name']].append(row)

shapes=[Polygon(pairs(polygon(b)))for b in houses]
footprints=STRtree(shapes)
corridors=STRtree([LineString(pairs((a,b))).buffer(w*.5+.7,quad_segs=2) for a,b,w in streets])
street_tree=STRtree([LineString(pairs((a,b)))for a,b,w in streets])

def front(q,p,t,look=None):
    near=roads.get(t.get("addr:street",""),[])
    if not near:near=[streets[street_tree.nearest(Point(q.real,q.imag))]]
    a,b,w=min(near,key=lambda l:abs(closest(q,*l[:2])-q))
    r=closest(q,a,b)
    if abs(r-q)>65:
        a,b,w=streets[street_tree.nearest(Point(q.real,q.imag))]
        r=closest(q,a,b)
    at=complex(*look) if look is not None and abs(complex(*look)-q)>.05 else r
    direction=(at-q)/max(.001,abs(at-q))
    best=-1
    score=-999.
    for i,(a,b) in enumerate(zip(p,p[1:]+p[:1])):
        u=(b-a)/max(.01,abs(b-a))
        weight=dot(direction,u*1j)+min(.44,abs(b-a)/31.)
        if abs(b-a)>3.2 and weight>score:
            best=i
            score=weight
    return best,r,w

# Shared fence profiles. The 16-float instance carries alignment, slope
# and the colour observed from the road. Short panels follow the verge.
COLOURED={10,11,12,13,21,22}
frontage_cells=defaultdict(list)
lane_tree=STRtree([LineString(pairs([nodes[v]for v in e['nodes'] if v in nodes]))
                   for e in ways.values() if e.get('tags',{}).get('highway') in
                   ('footway','path','pedestrian','steps','cycleway')
                   and sum(v in nodes for v in e['nodes'])>=2])


def fence_piece(kind,mid,dir_,width,scale,hue):
    section=4.332 if kind==14 else width
    d0=height(mid-dir_*(section*.5))
    d1=height(mid+dir_*(section*.5))
    y=(d0+d1)*.5
    u,v=dir_.real,dir_.imag
    tr=(u*width,0,-v,mid.real,(d1-d0)*width/section,scale,0,y,v*width,0,u,mid.imag)
    key=(kind,floor(mid.real/196),floor(mid.imag/196))
    inst[key].append(tr+rgb(hue) if kind in COLOURED else tr)
    types[kind]+=1


def reserve(seg):
    # No overlapping fences on neighbouring plots or over mapped footways.
    if len(lane_tree.query(seg,predicate='dwithin',distance=.955)):return False
    x,z=seg.centroid.coords[0]
    cx,cz=floor(x/18),floor(z/18)
    for i in range(cx-1,cx+2):
        for j in range(cz-1,cz+2):
            for other in frontage_cells.get((i,j),()):
                if seg.distance(other)<.367:return False
    frontage_cells[cx,cz].append(seg)
    return True


def boundary(q,road,w,bid,obs):
    if obs.get('boundary')=='none' or not 12<abs(road-q)<34 or not district(q,30):return
    d=(road-q)/abs(road-q)
    u=d/1j
    if abs(road-q)-w*.5<10.:return
    cp=road-d*(w*.5+3.99)
    if abs(cp-q)<7.8:return
    end_a=cp-u*7.017
    end_b=cp+u*7.017
    seg=LineString(pairs([end_a,end_b]))
    if len(corridors.query(seg,predicate='intersects')):return
    if len(footprints.query(seg,predicate='dwithin',distance=.81)):return
    if abs(height(end_a)-height(end_b))>1.82 or not reserve(seg):return
    dice=random.Random(8261*bid)
    gate=cp-u*2.628
    style=obs.get('boundary',dice.choice(('sheet','sheet','brick','sheet','board','picket','rail')))
    kind={'sheet':10,'brick':11,'board':12,'rail':13,'picket':21}[style]
    hue=obs.get('fence',dice.choice(('41675e','355874','793830','9f9e89','644736','959794','783334')))
    scale=dice.uniform(.91,1.122) if kind not in (13,21) else dice.uniform(.65,.94)
    # The road apron and the 4.5 m opening have the same offset in
    # streetscape.paths. Posts are either side of the wheel tracks.
    for v0,v1 in ((-7.017,-4.88),(-.38,7.017)):
        n=ceil((v1-v0)/2.51)
        span=(v1-v0)/n
        for j in range(n):
            pos=cp+u*(v0+(j+.5)*span)
            fence_piece(kind,pos,u,span,scale,hue)
        a,b=cp+v0*u,cp+v1*u
        fences.append([round(v,2)for v in (a.real,a.imag,b.real,b.imag)])
    fence_piece(14,gate,u,1.,min(1.103,.94+.061*scale),hue)
    # Leave an uninterrupted approach through paired open leaves. No games
    # of chance with collision when the space is occupied by a building.
    if kind in (10,11,12) and dice.random()>.19:
        extent=2.042
        for side in (-1,1):
            pivot=gate+u*side*2.165-d*.165
            direction=-d*complex(cos(.074),-side*sin(.074))
            tip=pivot+direction*extent
            outline=LineString(pairs([pivot,tip]))
            if len(footprints.query(outline,predicate='dwithin',distance=.6)):continue
            if len(lane_tree.query(outline,predicate='dwithin',distance=.76)):continue
            if abs(height(pivot)-height(tip))>.31:continue
            fence_piece(22,(pivot+tip)*.5,direction*side,extent,scale,hue)
            fences.append([round(v,2)for v in (pivot.real,pivot.imag,tip.real,tip.imag)])

def bake(b):
    bid=int(b['id'])
    if b.get('sov'):return
    if b.get('cg'):return
    if b.get('kam'):return
    if b.get('agd') is not None:return
    if b.get('tuk'):return
    if b.get('mz'):return
    if b.get('vah'):return
    if b.get('bel'):return
    if b.get('jub'):return
    if bid in kuibysheva.STORES:return
    if bid in (264492811,261128606,28999290,298751795,231141024,31501918,1119334320,31135166):return
    tags=ways.get(bid,{}).get('tags',{'addr:street':b.get('street',''),'addr:housenumber':b.get('number','')})
    rng=random.Random(bid)
    x,z,w,d,a=b['rect']
    base=b['y']
    q=complex(x,z)
    u=complex(cos(a),sin(a))
    p=polygon(b)
    m=meshes[(floor(x/192),floor(z/192))]
    if bid in kuibysheva.TOWERS:
        return kuibysheva.tower(m,bid,add,rng)
    obs=b.get('survey',{})
    k=b['kind']
    if k=='cottage':k='house'
    lv=b['lv']
    if k=='house' and lv>=3:k='flat'
    if k=='public' and obs.get('match')!='point' and tags.get('building')=='yes' and lv in (2,3) and d<16 and w>24 and tags.get('addr:housenumber'):
        if not any(t in tags for t in ('shop','amenity','office','tourism','name')):k='flat'
    mode={'flat':1,'house':2,'public':3,'hall':4}[k]
    floor_h=[0,2.88,2.98,3.54,3.48][mode]
    target=[0,3.158,3.169,3.083,4.145][mode]
    body=[0,.663,.571,.559,.357][mode]
    h=floor_h*lv
    top=base+body+h
    trim=rng.choice(['a59c8b','838077','655e56','988b7e'])
    wall=color(tags.get('building:colour',''),rng.choice(paint if k=='house' else walls))
    roof=color(tags.get('roof:colour',''),rng.choice(roofs))
    roof_type=6
    rs=tags.get('roof:shape','')
    rs={'hip':'hipped','gable':'gabled','flat':'flat'}.get(obs.get('shape'),rs)
    # Long apartment blocks carry flat felt or low gabled roofs while most
    # private houses have higher red, green or aged galvanised sheets.
    pitched=(not b['poly'] and k!='hall' and d>3 and
             (k=='house' or (lv<=5 and d<19 and rng.random()<.54)))
    if rs=='flat':pitched=False
    if rs in ('hipped','gabled') and not b['poly']:pitched=True
    if k=='flat' and lv<=5 and rng.random()<.39:roof=rng.choice(['953a32','993735','7c4c3a'])
    hip=pitched and (rs=='hipped' or (rs!='gabled' and k=='house' and rng.random()<.446))
    facing,road,rw=front(q,p,tags,obs.get('front'))
    wall=obs.get('wall',wall)
    roof=obs.get('roof',roof)
    plinth=obs.get('socle',trim)
    trim=obs.get('trim','d5cdbc' if k!='hall' else trim)
    # The integer part is the facade type. The fractional bits are the
    # cladding, constant per face. Keep window pitch in the other channel.
    if 'fabric' in obs:fabric=obs['fabric']
    elif k=='public':fabric='render' if bid%3 else 'silicate'
    elif k=='flat':fabric='panel' if lv>5 or bid%3==1 else 'silicate'
    elif k=='hall':fabric='metal' if bid%2 else 'brick'
    else:fabric=('brick','render','silicate','siding','wood','wood','brick','silicate')[abs(bid)%8]
    finish=(1+('brick','silicate','render','wood','siding','panel','metal').index(fabric))/16.
    base_depth=max(.953,base-min(height(pt)for pt in p)+.392)
    for n,(a0,b0) in enumerate(zip(p,p[1:]+p[:1])):
        length=abs(b0-a0)
        if length<.033:continue
        axis=(b0-a0)/length
        outward=axis*1j
        count=max(1,int(round(length/target)))
        step=length/count
        pitch=step if (length>2.42 and (length>=17 or k!='flat' or n==facing or length>w*.61)) else 0
        # The shader derives the bays and storeys from the same metres as the
        # projected balconies, avoiding runtime geometry for distant windows.
        m.wall(a0,b0,base-base_depth,body+base_depth,plinth,5)
        m.wall(a0,b0,base+body,h,wall,mode+finish,pitch)
        m.wall(a0,b0,top,.116 if pitched else .287,trim,5)
        if k=='flat' and length>19:
            for j in range(count):
                pos=a0+axis*(j+.5)*step+outward*.024
                store=any(abs(pos-complex(s[1],s[2]))<.5*s[4]+1.284 for s in b.get('stores',[]))
                if j%5==2 and n==facing and count>3 and not store:
                    add(2,pos,base,axis,min(1.1,step/3.))
                elif j%5 in [0,4] and step>2.64:
                    for floor_ in range(1,lv):
                        uid=1 if rng.random()<.438 else 0
                        add(uid,pos,base+body+floor_*floor_h,axis,min(1.11,step/3.))
                elif rng.random()<.314:
                    add(5,pos+axis*1.204,base+body+2.041+floor_h*rng.randint(0,lv-1),axis)
            for off in [.285,length-.285]:
                pos=a0+axis*off+outward*.127
                add(8,pos,base,axis,1,h+body)
        if k in ('house','public') and n==facing and pitch>0:
            pos=a0+axis*(int((count-1)/2)+.5)*step+outward*.059
            add(3 if k=="house" else 2,pos,base,axis,1. if k=="house" else 1.21)
        if k=='house' and pitch>0:
            for j in range(count):
                pos=a0+axis*(j+.5)*step+outward*.036
                if j==int((count-1)/2) and n==facing:continue
                for level in range(lv):
                    add(9,pos,base+body+floor_h*level,axis)
        if k=='hall' and n==facing and length>10.2:
            for j in range(max(1,int(length/23))):
                add(6,a0+axis*(5.243+23*j)+outward*.03,base,axis)
        if k=='public' and n==facing and length>13:
            for off in [.411,length-.411]:
                add(8,a0+axis*off+outward*.125,base,axis,1,h+body)
    if pitched:
        dz=d*.5+.423
        dx=w*.5+.468
        rise=max(.771,min(4.21,d*(.285 if k=='house' else .17)))
        ridge=max(.261,dx-dz*.821) if hip else dx
        def P(a,c):return q+u*(a+1j*c)
        for side in (-1,1):
            a0,b0=P(-side*dx,side*dz),P(side*dx,side*dz)
            c0,d0=P(side*ridge,0),P(-side*ridge,0)
            m.slope(a0,b0,c0,d0,top+.128,rise,roof,roof_type)
            m.wall(a0,b0,top-.036,.17,trim,5)
            if hip:
                a1,b1=P(side*dx,side*dz),P(side*dx,-side*dz)
                m.slope(a1,b1,c0,c0,top+.128,rise,roof,roof_type)
                m.wall(a1,b1,top-.036,.17,trim,5)
            else:
                x_end=side*(w*.5)
                edge_h=rise*(1.-d*.5/dz)
                a1,b1=P(x_end,side*d*.5),P(x_end,-side*d*.5)
                m.wall(a1,b1,top+.103,edge_h+.023,wall,finish)
                m.slope(a1,b1,P(x_end,0),P(x_end,0),top+.126+edge_h,rise-edge_h,wall,finish)
        # A downward facing soffit closes the eaves from street level.
        m.face([vertex(P(a,b),top+.116) for a,b in
                ((-dx,dz),(-dx,-dz),(dx,-dz),(dx,dz))],
               [(0,2*dz),(0,0),(2*dx,0),(2*dx,2*dz)],trim,5)
        if rng.random()<.84:
            add(4,q+u*(.29*ridge+1j*.36*dz),top+rise*.57,u,1,rise*.46+.711)
    else:
        m.roof(p,top+.288,obs.get('roof',rng.choice(['605c56','676059','737473','7b786e'])))
        if k in ('flat','public'):
            for j in range(max(1,int(w/15.86))):
                pos=q+u*(-w*.5+7.82+15.86*j+1j*min(d*.29,4.33))
                if not b['poly'] or Polygon(pairs(p)).contains(Point(pos.real,pos.imag)):
                    add(7,pos,top+.272,u)
    if k=='house' and bid!=31501919:
        boundary(q,road,rw,bid,obs)

def rails():
    # Keep both rails and the periodic sleepers aligned to the same centreline.
    # Clip the source ways to the city area instead of walking out to the DEM edge.
    for path in city['railway']:
        line=[complex(*p) for p in path]
        for a,b in zip(line,line[1:]):
            if abs(a-b)<.44:continue
            u=(b-a)/abs(b-a)
            count=ceil(abs(b-a)/3.01)
            span=abs(b-a)/count
            for i in range(count):
                p=a+u*(i+.5)*span
                if not district(p,5):continue
                t0,t1=height(p-u*span*.5),height(p+u*span*.5)
                h=(t0+t1)*.5
                sy=(t1-t0)/span
                key=(15,floor(p.real/196),floor(p.imag/196))
                c,s=u.real,u.imag
                inst[key].append((c*span,0,-s,p.real,sy*span,1,0,h,s*span,0,c,p.imag))
                types[15]+=1

def save():
    stream=bytearray(b'LGR3')
    stream.extend(write_int(len(houses)))
    stream.extend(write_int(len(meshes)))
    for m in meshes.values():stream.extend(m.serialize())
    stream.extend(write_int(len(inst)))
    for (kind,x,z),batch in sorted(inst.items()):
        coords=np.asarray(batch,dtype='<f4')
        assert np.isfinite(coords).all()
        stream.extend(write_int(kind))
        stream.extend(write_int(len(batch)))
        stream.extend(coords.tobytes())
    stream.extend(write_int(len(fences)))
    stream.extend(np.array(fences,dtype='<f4').tobytes())
    print('Parts',types,'tiles',len(meshes),len(inst),flush=True)
    data=zlib.compress(stream,level=5)
    (D/'districts.bin').write_bytes(write_int(len(stream))+data)
    print(f'District meshes {len(stream)/1e6:.2f} MB raw, {len(data)/1e6:.2f} MB on disk')

if __name__=="__main__":
    for building in houses:bake(building)
    rails()
    import sys, highways
    highways.bake(sys.modules[__name__])
    save()
