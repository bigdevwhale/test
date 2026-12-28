"""Additional districts surrounding the high resolution town centre.

All game data is offline. The outer grid covers the complete OSM administrative
outline with margin. Terrain nodes at 4 m, surface masks at 2 m. The existing
2 m / 1 m core, hand-built sites and building addresses are left in place.
"""
from pathlib import Path
import math
import json
from collections import Counter
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree
import streetscape, road_grade, south, kuibysheva
import photo_jubilee
import photo_belinskogo
import photo_vahitova
import photo_murzina, court_grade
import photo_tukaya
import street_survey
import photo_chaikovskogo
import photo_krupskaya
import park_ridge
import photo_sovetskaya
import kamyshlinskaya
import agadullina,agadullina_outer
import lower_lanes
import upper_lanes
import lyzhnaya_homes
import suvorova
import stadionnaya
import yanitskogo
import market_lanes
import stadionny
import west_lanes
from geodesy import sampler, rect, LAT, LON, KX, KZ

ROOT = Path(__file__).resolve().parents[1]
D = ROOT / 'data'
X, Z, W, H = -3100, -1850, 8400, 7000
DX, PIXEL = 4, 2
NX, NZ = W // DX + 1, H // DX + 1
PW, PH = W // PIXEL, H // PIXEL
rng = np.random.default_rng(8155)
core = json.loads((D / 'world.json').read_bytes())
x0, z0 = core['x0'], core['z0']
x1, z1 = x0+core['w'], z0+core['h']
snapshot = json.loads((D / 'src/city.json').read_bytes())
import lane_axes
lane_axes.fix(snapshot['elements'])
nodes = {e['id']: ((e['lon'] - LON) * KX, (LAT - e['lat']) * KZ)
         for e in snapshot['elements'] if e['type']=='node'}
import osipenko
osipenko.move_road(nodes)
import photo_tolstogo
photo_tolstogo.move_road(nodes)
ways = {e['id']: e for e in snapshot['elements'] if e['type']=='way'}
limits = next(e for e in snapshot['elements'] if e['type']=='relation' and e['id']==3385986)
outline = [nodes[i] for m in limits['members'] if m['role']=='outer' for i in ways[m['ref']]['nodes']]
assert all(X+30 < a < X+W-30 and Z+30 < b < Z+H-30 for a,b in outline)
print("City boundary, local metres:", np.min(outline, axis=0).round(), np.max(outline, axis=0).round(), flush=True)

def inside(a,b,border=0):
    return X+border < a < X+W-border and Z+border < b < Z+H-border

def core_area(a,b,border=0):
    return x0+border < a < x1-border and z0+border < b < z1-border

def polygon_area(p):
    return abs(sum(a[0]*b[1]-a[1]*b[0] for a,b in zip(p,p[1:]+p[:1]))*.5)

def coords(p):
    return [[round(a,2),round(b,2)] for a,b in p]

def mask(polys=(), lines=()):
    # Draw once at 1 m per pixel, then box-sample to maintain road widths.
    image = Image.new("L", (W,H))
    pen = ImageDraw.Draw(image)
    def xy(p):
        return [(round(a-X),round(b-Z)) for a,b in p]
    for p in polys:
        if len(p)>=3:
            pen.polygon(xy(p),fill=255)
    for p,width in lines:
        if len(p)<2:continue
        pen.line(xy(p), fill=255, width=max(1,round(width)), joint='curve')
    return np.array(image.resize((PW,PH),Image.Resampling.BOX))

def offset(path, metres):
    pts = np.array(path)
    d = np.diff(np.pad(pts,((1,1),(0,0)),mode='edge'),axis=0)
    d = d[:-1]+d[1:]
    return list(pts + np.column_stack((-d[:,1],d[:,0]))*(metres/np.maximum(np.linalg.norm(d,axis=1),.01))[:,None])

WIDTH = dict(secondary=9.5,tertiary=8.5,residential=5.8,service=4.8,unclassified=7,
             living_street=5.4,pedestrian=6.5,footway=2.6,path=1.9,track=3.4,steps=3,road=5)
asphalt, stone, dirt, streets, railway, lamps = [], [], [], [], [], []
buildings, footprints, woodland, urban, lawns, plazas, locations = [], [], [], [], [], [], []
for eid,e in ways.items():
    t = e.get('tags',{})
    p = [nodes[j] for j in e['nodes'] if j in nodes]
    if len(p)<2: continue
    a,b = np.mean(p[:-1] if p[0]==p[-1] else p, axis=0)
    name = t.get('name','')
    route = t.get('highway')
    if route=='service':p=photo_vahitova.align_services(eid,p)
    if route in WIDTH:
        w = road_grade.road_width(t,WIDTH[route])
        if route in ['footway','pedestrian'] and p[0]==p[-1] and t.get('area')=='yes':
            plazas.append(p)
            continue
        if route in ['footway','steps','pedestrian']:
            stone.append((p,w))
        elif route in ['path','track'] or t.get('surface') in ('ground','dirt','earth','sand'):
            dirt.append((p,w))
        else:
            asphalt.append((p,w))
        walk_type=street_survey.street(name).get('walk')
        if (route in ('secondary','tertiary','unclassified') or
            route in ('residential','living_street') and walk_type in ('asphalt','pavers','dirt')):
            if walk_type!='none':
                for side in (-1,1):
                    road_edge=offset(p,side*(w*.5+2.55))
                    if walk_type=='dirt':dirt.append((road_edge,1.52))
                    else:stone.append((road_edge,2.4 if walk_type else 3.45))
        if name and any(inside(*pt) for pt in p):
            streets.append(dict(n=name,p=coords(p),w=w))
        if route in ['secondary','tertiary','residential','unclassified']:
            distance = 12.
            for u,v in zip(p,p[1:]):
                dx,dz = v[0]-u[0],v[1]-u[1]
                length = math.hypot(dx,dz)
                if length<.1:continue
                dx/=length; dz/=length
                while distance<length:
                    ax=u[0]+distance*dx-dz*(w/2+.92)
                    az=u[1]+distance*dz+dx*(w/2+.92)
                    if inside(ax,az,20) and not core_area(ax,az,-8):
                        lamps.append([round(ax,2),round(az,2),round(math.atan2(-dx,-dz),4),1])
                    distance += 36 if w>7 else 49
                distance -= length
    if t.get('railway') in ('rail','light_rail') and t.get('service')!='yard':
        railway.append(coords(p))
        dirt.append((p,4.0))
    if t.get('landuse')=='forest' or t.get('natural') in ('wood','scrub'):
        woodland.append(p)
    if t.get('landuse') in ('industrial','residential','retail','commercial','garages'):
        urban.append(p)
    if t.get('landuse') in ('grass','cemetery','meadow') or t.get('leisure') in ('park','garden','pitch','playground','stadium'):
        lawns.append(p)
    if t.get('amenity')=='parking' or t.get('area:highway')=='parking':
        plazas.append(p)
    if name and inside(a,b,35) and any(k in t for k in ('historic','leisure','amenity','tourism','building','shop','railway')):
        locations.append([name,round(a,1),round(b,1)])
    # The sports-centre polygon is already the footprint of the new rink.
    if eid==1119334320:t={**t,"building":"public","building:levels":"3"}
    if 'building' not in t or p[0]!=p[-1] or len(p)<4 or not inside(a,b,5): continue
    if core_area(a,b,8): continue
    pts = p[:-1]
    if eid==264492811:
        # The old OSM retail polygon ends in the front car park.
        # Main frontage, loading recess and the back wall on the aerial.
        pts=[(9.74,1673.69),(70.84,1629.02),(117.04,1693.63),(64.81,1731.03),
             (55.24,1717.02),(45.98,1723.64)]
    area = polygon_area(pts)
    if area<14.0: continue
    r = rect(pts)
    if min(r[2:4])<1.6: continue
    levels = int(t.get('building:levels','0') or '0')
    k = t['building']
    if k in ('industrial','warehouse','garage','garages','roof','service','hangar') or t.get('landuse')=='industrial':
        kind,levels='hall', levels or (2 if area>400 else 1)
    elif k in ('house','detached','hut','cabin') or (area<238 and levels<=2):
        kind,levels='house',levels or (2 if area>=165 else 1)
    elif levels>3 or k in ('apartments','residential') or (r[2]>45 and r[3]<19):
        kind,levels='flat',levels or 5
    elif area>2000 and not name:
        kind,levels='hall',levels or 2
    else:
        kind,levels='public',levels or (3 if area>545 else 2)
    if eid in (264492811,261128606,298751795):kind,levels='public',2
    if eid==298751146:kind,levels="public",1
    if eid==28999290:kind,levels='public',4
    if eid==31135166:kind,levels,name="public",2,"Молодёжный центр Высота"
    if area/(r[2]*r[3])>.94 and eid!=264492811:
        poly=[]
    else:poly=coords(pts)
    footprints.append(pts)
    buildings.append(dict(id=eid,rect=[round(float(i),4) for i in r],poly=poly,lv=levels,kind=kind,name=name))
for e in snapshot['elements']:
    t=e.get('tags',{})
    if e['type']!='node' or not t.get('name') or not any(k in t for k in ('historic','leisure','amenity','tourism','shop','railway')):continue
    a,b=nodes[e['id']]
    if inside(a,b,40):locations.append([t['name'],round(a,1),round(b,1)])

for b in street_survey.additional():
    x,z=b['rect'][:2]
    if core_area(x,z,8):raise ValueError(('infill overlaps centre',b['id'],x,z))
    buildings.append(b)
    footprints.append(street_survey.footprint(b))
    if b['name']:locations.append([b['name'],x,z])
photo_murzina.revise(buildings)
streetscape.DESIGNED.update(photo_murzina.SITES)
photo_sovetskaya.revise(buildings)
streetscape.DESIGNED.update(photo_sovetskaya.DESIGNED)
lamps=[q for q in lamps if not photo_sovetskaya.clear_sight(complex(q[0],q[1]))
       and not photo_vahitova.clear_sight(complex(q[0],q[1]))]
lamps=agadullina.promyshlennaya.lamps(lamps)
lamps=agadullina.lamps(lamps)
lamps=upper_lanes.lamps(lamps)
lamps=yanitskogo.lamps(lamps)
lamps=market_lanes.lamps(lamps)
photo_chaikovskogo.revise(buildings,footprints)
streetscape.DESIGNED.update(photo_chaikovskogo.DESIGNED)
photo_tukaya.revise(buildings)
streetscape.DESIGNED.update(photo_tukaya.DESIGNED)
photo_vahitova.revise(buildings)
streetscape.DESIGNED.update(photo_vahitova.DESIGNED)
photo_belinskogo.revise(buildings,footprints)
streetscape.DESIGNED.update(photo_belinskogo.DESIGNED)
photo_jubilee.revise(buildings,footprints)
streetscape.DESIGNED.update(photo_jubilee.DESIGNED)
street_survey.apply(buildings,set(kuibysheva.STORES)|set(kuibysheva.TOWERS)|streetscape.DESIGNED)
kamyshlinskaya.revise(buildings,footprints)
lyzhnaya_homes.revise(buildings)
suvorova.revise(buildings,footprints)
stadionnaya.settle(buildings,footprints)
yanitskogo.prepare(buildings)
market_lanes.settle(buildings,footprints)
stadionny.settle(buildings,footprints)
west_lanes.settle(buildings,footprints)
lamps=west_lanes.lamps(stadionny.lamps(lamps))
print('Extras:',len(buildings),Counter(b['kind'] for b in buildings),len(lamps),'lamps',len(locations),'places',flush=True)


# The height grid uses the same altitude datum as the centre. Work in strips to
# keep the memory requirement of the Mercator transformation small.
fine = sampler(14,core=False)
ref = float(fine(np.array([0.]),np.array([0.]))[0])
terrain = np.empty((NZ,NX),np.float32)
for begin in range(0,NZ,96):
    stop = min(NZ,begin+96)
    gx,gz = np.meshgrid(X+np.arange(NX)*DX,Z+np.arange(begin,stop)*DX)
    terrain[begin:stop]=fine(gx,gz)-ref
terrain=nd.gaussian_filter(terrain,1.52)

# Coastline of the western pond crosses the old map edge.
def wet_edge(pond):
    p=pond['poly']
    area=np.asarray(p)
    if np.all(area.min(0)>[x0,z0]) and np.all(area.max(0)<[x1,z1]):return
    l,t=np.maximum(np.floor((area.min(0)-[X,Z])/DX).astype(int)-9,[0,0])
    r,b=np.minimum(np.ceil((area.max(0)-[X,Z])/DX).astype(int)+10,[NX,NZ])
    im=Image.new("L",(r-l,b-t))
    ImageDraw.Draw(im).polygon([((x-X)/DX-l,(z-Z)/DX-t) for x,z in p],fill=255)
    lake=np.asarray(im)>0
    outside=nd.distance_transform_edt(~lake)*DX
    inside=nd.distance_transform_edt(lake)*DX
    level=pond['y']
    patch=terrain[t:b,l:r]
    amount=np.clip(1.-(outside-4.)/13.,0,1)
    target=level+np.minimum(outside*.095,1.28)-np.minimum(2.4,inside*.249)
    patch[:]=patch+amount**2*(3.-2.*amount)*(target-patch)

def sample(x,z):
    return nd.map_coordinates(terrain,[(np.asarray(z)-Z)/DX,(np.asarray(x)-X)/DX],order=1,mode='nearest')

# Ponds added after all seeded planting do not touch this map.
core["water"]=[w for w in core["water"] if not w.get("late")]
for pool in core["water"]:wet_edge(pool)
# Make foundations level without flattening the slopes of whole districts.
# Rounded boxes are sufficient for the grading, collision follows the polygon.
for b,shape in zip(buildings,footprints):
    x,z,w,h,ang=b['rect']
    near=np.array(shape)
    q=np.median(sample(*near.T))
    if b['id']==264492811:q=18.65
    if b['id']==261128606:q=27.33
    b['y']=round(float(q),3)
    r=math.hypot(w,h)*.5+9
    l,t=max(0,int((x-X-r)//DX)),max(0,int((z-Z-r)//DX))
    r,bottom=min(NX,int((x-X+r)//DX)+2),min(NZ,int((z-Z+r)//DX)+2)
    zz,xx=np.ogrid[t:bottom,l:r]
    c,s=math.cos(ang),math.sin(ang)
    a=xx*DX+X-x; z_=zz*DX+Z-z
    d=np.hypot(np.maximum(abs(a*c+z_*s)-w*.5,0),np.maximum(abs(z_*c-a*s)-h*.5,0))
    coeff=np.clip(1.-(d-1.6)/7.,0,1)
    g=terrain[t:bottom,l:r]
    g+=(q-g)*coeff*coeff*(3-2*coeff)

# Model the commercial aprons as shallow, continuous terraces.
for bid,sx,sz,half,deep,yaw,middle in [
        (31501918,2181.32,490.94,20.,7.38,.4404,None),
        (298751795,-28.61,1484.41,16.29,10.43,.903,23.24),
        (298751795,31.72,1413.22,16.29,10.43,.903,23.24),
        (298751795,16.11,1468.13,27.127,9.52,-.6676,23.24),
        (264492811,36.6,1652.2,38.,14.,-.628,18.65),
        (261128606,-68.,1518.25,28.,13.,-.642,27.33),
        (28999290,-880.41,1556.46,14.,8.,1.5777,None)]:
    if middle is None: middle=next(b['y']for b in buildings if b['id']==bid)
    l,t=int((sx-X-70)//DX),int((sz-Z-70)//DX)
    zz,xx=np.ogrid[t:t+36,l:l+36]
    a=xx*DX+X-sx; z_=zz*DX+Z-sz
    c,s=math.cos(yaw),math.sin(yaw)
    dist=np.hypot(np.maximum(abs(a*c+z_*s)-half,0),np.maximum(abs(z_*c-a*s)-deep,0))
    k=np.clip(1.-dist/14.,0,1)
    g=terrain[t:t+36,l:l+36]
    g+=(middle-g)*k*k*(3.-2*k)

# Match surface heights on all four sides. The 200 m ground tiles meet exactly
# at shared 4 m vertices and retain the original 2 m grid inside.
central=np.fromfile(D/'height.bin','<f4').reshape(core['nz'],core['nx'])
i0=(x0-X)//DX; j0=(z0-Z)//DX
a=i0-14; b=j0-14; c=(x1-X)//DX+15; e=(z1-Z)//DX+15
q=terrain[b:e,a:c]
edge=np.pad(central[::2,::2],14,mode='edge')
zz,xx=np.ogrid[0:q.shape[0],0:q.shape[1]]
d=np.hypot(np.maximum(np.maximum(14-xx,xx-q.shape[1]+15),0),np.maximum(np.maximum(14-zz,zz-q.shape[0]+15),0))
k=np.clip(1.-d/14.,0,1)
q+=(edge-q)*k*k*(3.-2.*k)
del q,k,edge,d,central
road_grade.apply(terrain,X,Z,DX,asphalt,core=(x0,z0,x1,z1))
# Retain a continuous view over the bay lines towards the malls. A shallow
# slope rather than a step joins these aprons to the lower street level.
for x,z,ang,wide,deep,y in [(40.29,1651.355,-.63159,37.,57.7,18.65),
                            (-68.7,1518.14,-.6421,22.57,42.,27.33)]:
    l,t=int((x-X-108)//DX),int((z-Z-108)//DX)
    g=terrain[t:t+55,l:l+55]
    zz,xx=np.ogrid[t:t+55,l:l+55]
    a=xx*DX+X-x; z_=zz*DX+Z-z
    c,s=math.cos(ang),math.sin(ang)
    u=a*c+z_*s
    v=(z_*c-a*s)*(1 if x>0 else -1)
    dist=np.hypot(np.maximum(abs(u)-wide,0),np.maximum(np.maximum(v-3.,-deep-v),0))
    k=np.clip(1.-dist/14.81,0,1)
    grade=y+np.maximum(-v-5.,0)*np.clip(.03-u*.0014,-.014,.078)
    g+=(grade-g)*k*k*(3.-2.*k)
for b in buildings:
    x,z=b["rect"][:2]
    near=max(x0-x,x-x1,z0-z,z-z1)
    if near<58:b['y']=round(float(sample([x],[z])[0]),2)
south.grade(terrain,X,Z,DX,buildings)
kuibysheva.grade(terrain,X,Z,DX,True)
photo_jubilee.foundations(terrain,X,Z,DX,buildings)
photo_belinskogo.foundations(terrain,X,Z,DX,buildings)
photo_vahitova.foundations(terrain,X,Z,DX,buildings)
photo_tukaya.foundations(terrain,X,Z,DX,buildings)
photo_chaikovskogo.foundations(terrain,X,Z,DX,buildings)
photo_sovetskaya.foundations(terrain,X,Z,DX,buildings)
photo_murzina.foundations(terrain,X,Z,DX,buildings)
court_grade.fit(terrain,X,Z,DX,buildings)
agadullina_outer.foundations(terrain,X,Z,DX,sample)
upper_lanes.foundations(terrain,X,Z,DX,sample)
lower_lanes.foundations(terrain,X,Z,DX,sample)
yanitskogo.foundations(terrain,X,Z,DX,sample)
terrain.astype('<f4').tofile(D/'city_h.bin')
print('Height span in metres:',terrain.min().round(1),terrain.max().round(1),flush=True)

# Generated surfaces in the same channel order as the centre.
aprons,entries,drives=streetscape.paths([kamyshlinskaya.former(b) for b in buildings],asphalt,stone,
                                           [q['poly'] for q in core["water"]],outer=True)
print('Outer approaches',len(aprons),len(entries),len(drives),flush=True)
aprons+=[streetscape.corners(complex(2180.63,490.71),complex(.90458,.4263),46.7,16.21),
         streetscape.corners(complex(2194.81,503.47),complex(.90458,.4263),5.45,14.01),
         streetscape.corners(complex(-28.61,1484.41),complex(.62,.785),32.18,20.33),
         streetscape.corners(complex(31.72,1413.22),complex(.62,.785),32.18,20.33),
         streetscape.corners(complex(16.11,1468.13),complex(.785,-.62),51.116,8.35),
         streetscape.corners(complex(-881.3,1549.6),complex(-.007,1.),50.8,11.38),
         streetscape.corners(complex(-67.2,1520.8),complex(.801,-.599),45.2,6.4),
         streetscape.corners(complex(38.26,1648.74),complex(.81,-.587),72.1,7.57)]
station=70.5648+3904.01j
station_axis=complex(math.cos(.2034),math.sin(.2034))
for a,b,w,e in [(0,1.3,36.,29.9),(1.,-9.17,58.,4.7),(-1.3,19.5,8.,14.9),
                (-4.,26.84,117.,5.55),(31.41,48.,3.55,110.),(-29.,-13.,26.8,4.7)]:
    aprons.append(streetscape.corners(station+station_axis*complex(a,b),station_axis,w,e))
entries+=[([(21.,1463.),(35.,1483.),(52.,1510.)],3.72),
          ([(-46.,1516.),(51.,1442.)],3.72)]
parking=[[(8.4,1668.),(-32.,1620.),(26.,1583.),(71.,1623.)],
         [(-83.,1530.),(-47.,1501.),(-22.,1535.),(-66.,1567.)],
         [(-65.4,1581.1),(-12.9,1553.1),(-19.1,1544.),(-73.,1572.)],
         [(53.5,3876.4),(65.2,3879.2),(77.5,3854.6),(88.9,3857.2),(91.8,3875.5),
          (103.7,3896.7),(94.1,3900.3),(52.,3891.9)]]
drives+=[([(91.,3817.),(81.3,3866.),(77.,3885.)],7.71),
         ([(-29.,1553.),(-9.8,1576.),(32.,1633.)],6.82),
         ([(16.5,1553.),(56.7,1603.),(65.,1617.)],6.54),
         ([(-68.,1562.),(-91.,1581.)],5.78)]
south.paving(aprons,entries,drives,parking)
kuibysheva.paving(aprons,entries,drives,parking)
road=mask(parking,[(p,w+.625 if w>=5.8 else w)for p,w in asphalt]+drives)
walk=mask(plazas+aprons,stone+entries)
trail=mask(lines=dirt)
photo_jubilee.outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL)
photo_belinskogo.outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL)
photo_vahitova.outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL)
photo_tukaya.outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL)
photo_chaikovskogo.outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL)
photo_sovetskaya.outer_walks(buildings,road,walk,trail,mask,X,Z,PIXEL)
park_ridge.outer_walks(road,walk,trail,mask,X,Z,PIXEL)
finished=kamyshlinskaya.outer_walks(road,walk,trail,mask,asphalt,dirt,X,Z,PIXEL)
finished=photo_krupskaya.surfaces(finished,mask,X,Z,PIXEL)
woods=mask(woodland)
grass=mask(lawns)
building=mask(kamyshlinskaya.former_shapes(footprints))
waters=mask([w['poly'] for w in core['water']])
nearby=mask(urban)
nearby=np.maximum(nearby,np.maximum(grass,nd.maximum_filter(building,size=21)))
nearby=np.maximum(nearby,nd.maximum_filter(road,size=9))
woods[np.maximum.reduce([building,waters,road])>10]=0
nearby[woods>180]=0
woods_s=nd.gaussian_filter(woods,1.95)
near_s=nd.gaussian_filter(nearby,2.14)
coast=nd.gaussian_filter(nd.maximum_filter(waters,size=3),.87)
kamyshlinskaya.wild(near_s,X,Z,PIXEL,255.)
agadullina_outer.outer_walks(finished,X,Z,PIXEL)
agadullina_outer.verge_grass(near_s,X,Z,PIXEL)
yanitskogo.surfaces(finished,mask)
yanitskogo.verge_grass(near_s,X,Z,PIXEL)
lyzhnaya_homes.outer_walks(finished[2],mask)
stadionnaya.outer_ground(finished,mask)
upper_lanes.lanes(finished,X,Z,PIXEL)
lower_lanes.lanes(finished,X,Z,PIXEL)
upper_lanes.wild(near_s,X,Z,PIXEL)
market_lanes.outer_ground(finished,mask)
stadionny.outer_ground(finished,mask)
west_lanes.outer_ground(finished,mask)
lower_lanes.wild(near_s,X,Z,PIXEL)
for name,channels in [('city_splat1',finished),('city_splat2',(woods_s,near_s,coast))]:
    Image.fromarray(np.dstack(channels)).save(D/(name+'.bin'),'PNG',compress_level=4)
print('Surfaces ready',flush=True)

# Forest, planted rows, scrub and garden trees all share collision-free cells.
busy=np.maximum.reduce([road,walk,trail,building,waters])
avoid=nd.maximum_filter(busy,size=3)
def trees_at(x,z,types,sizes):
    j=((z-Z)//PIXEL).astype(int).clip(0,PH-1)
    i=((x-X)//PIXEL).astype(int).clip(0,PW-1)
    outside=(x<x0-2)|(x>x1+2)|(z<z0-2)|(z>z1+2)
    ok=outside&(avoid[j,i]<44)&(types>=0)&(x>X+4)&(x<X+W-4)&(z>Z+4)&(z<Z+H-4)
    x,z=x[ok],z[ok]
    return np.column_stack((x,sample(x,z)-.135,z,types[ok],sizes[ok],rng.uniform(0,math.tau,x.size))).astype('<f4')

blocks=[]
# Blue noise is approximated by a different jittered grid in each habitat.
for mode,step,threshold in [(0,8.35,.86),(1,8.6,.416),(2,12.1,.39),(3,21.5,.124)]:
    xx,zz=np.meshgrid(np.arange(X+step/2,X+W,step),np.arange(Z+step/2,Z+H,step))
    x=xx.ravel()+rng.uniform(-step*.42,step*.42,xx.size)
    z=zz.ravel()+rng.uniform(-step*.42,step*.42,xx.size)
    j=((z-Z)//PIXEL).astype(int).clip(0,PH-1)
    i=((x-X)//PIXEL).astype(int).clip(0,PW-1)
    ok=[woods[j,i]>100,(woods[j,i]<50)&(grass[j,i]>115),
        (woods[j,i]<50)&(nearby[j,i]>120)&(grass[j,i]<75),
        (woods[j,i]<50)&(nearby[j,i]<95)][mode]
    ok &= rng.random(ok.size)<threshold
    kinds=[[0,0,1,1,1,2,3,4],[0,2,3,4,5],[0,3,4,5,6,6,7],[0,1,3,4,6,7]][mode]
    types=rng.choice(kinds,ok.sum())
    size=rng.uniform(.67 if mode==0 else .44,1.15 if mode==0 else .97,ok.sum())
    blocks.append(trees_at(x[ok],z[ok],types,size))
del xx,zz
# Provide shade on both sides of broad avenues.
rows=[]
for path,w in asphalt:
    if w<7.:continue
    for side in (-1,1):
        for a,b in zip(path,path[1:]):
            dx=b[0]-a[0];dz=b[1]-a[1]
            dist=math.hypot(dx,dz)
            if dist<12:continue
            for v in np.arange(6,dist-4,9.3):
                if rng.random()<.19:continue
                k=side*(w*.5+rng.uniform(6.7,8.53))
                rows.append([a[0]+(dx*v-dz*k)/dist,a[1]+(dz*v+dx*k)/dist])
if rows:
    x,z=np.array(rows).T
    blocks.append(trees_at(x,z,rng.choice([0,2,3,3,4,5],len(x)),rng.uniform(.61,.892,len(x))))
trees=kuibysheva.clear_trees(south.plant(np.vstack(blocks),road,walk,X,Z,PIXEL,sample))
trees=photo_jubilee.outer_trees(trees,road,walk,X,Z,PIXEL,sample)
trees=photo_belinskogo.outer_trees(trees,road,walk,X,Z,PIXEL,sample)
trees=photo_vahitova.outer_trees(trees,road,walk,X,Z,PIXEL,sample)
trees=photo_tukaya.outer_trees(trees,road,walk,X,Z,PIXEL,sample)
trees=photo_chaikovskogo.outer_trees(trees,road,walk,X,Z,PIXEL,sample)
trees=photo_sovetskaya.outer_trees(trees,road,walk,X,Z,PIXEL,sample)
trees=photo_murzina.trees(trees,buildings)
trees=park_ridge.outer_trees(trees,road,walk,X,Z,PIXEL,sample)
# Seeded planting above still sees the former outlines, so other districts keep their trees.
road,walk,trail=finished
photo_krupskaya.finish(buildings,footprints,sample)
building=mask(footprints)
trees=kamyshlinskaya.outer_trees(trees,road,walk,trail,building,X,Z,PIXEL,sample)
trees=photo_krupskaya.outer_trees(trees,road,walk,building,X,Z,PIXEL,sample)
trees=agadullina_outer.outer_trees(trees,road,building,X,Z,PIXEL,sample)
agadullina_outer.revise(buildings)
trees=lyzhnaya_homes.outer_trees(trees,sample)
trees=stadionnaya.outer_trees(trees,road,walk,trail,building,X,Z,PIXEL,sample)
trees=stadionny.outer_trees(trees,road,walk,trail,building,X,Z,PIXEL,sample)
trees=west_lanes.outer_trees(trees,road,walk,trail,building,X,Z,PIXEL,sample)
trees=suvorova.outer_trees(trees,road,walk,building,X,Z,PIXEL,sample)
trees=yanitskogo.outer_trees(trees,road,building,X,Z,PIXEL,sample)
trees=west_lanes.restore(trees,sample)
yanitskogo.revise(buildings)
trees=market_lanes.outer_trees(trees,road,walk,trail,building,X,Z,PIXEL,sample)
if len(trees)>230000:
    trees=trees[rng.choice(len(trees),230000,replace=False)]
# After the limit: every row here has its place on the picture.
trees=upper_lanes.outer_trees(trees,lambda x,z:float(sample(np.array([x]),np.array([z]))[0]))
trees=lower_lanes.outer_trees(trees,lambda x,z:float(sample(np.array([x]),np.array([z]))[0]))
trees=market_lanes.after(trees,lambda x,z:float(sample(np.array([x]),np.array([z]))[0]))
upper_lanes.revise(buildings)
lower_lanes.revise(buildings)
trees.tofile(D/'city_trees.bin')
print('Additional trees:',len(trees),flush=True)

# Map is a flexible texture; house outlines and numbers are overlaid by Godot.
# One channel at a time avoids the memory cost of three full-size float layers.
dz,dx=np.gradient(nd.gaussian_filter(terrain,1.17),4)
shade=(.92-.80*dx+.5*dz).clip(.7,1.12)
shade=np.repeat(np.repeat(shade[:-1,:-1],2,0),2,1)
map_rgb=np.empty((PH,PW,3),np.uint8)
for channel,base in enumerate([.90,.86,.75]):
    comp=np.full((PH,PW),base,dtype=np.float32)
    for alpha,rgb in [
        (woods_s,[.66,.74,.55]),(grass,[.76,.82,.61]),(building,[.72,.55,.44]),
        (road,[.97,.95,.89]),(walk,[.94,.87,.73]),(trail,[.8,.66,.47]),(waters,[.52,.68,.76])]:
        comp+=(rgb[channel]-comp)*(alpha.astype(np.float32)/255.)
    map_rgb[:,:,channel]=(comp*shade*255).clip(0,255).astype(np.uint8)
paper=Image.fromarray(map_rgb)
paper.paste(Image.open(ROOT/'tex/map.png'),((x0-X)//PIXEL,(z0-Z)//PIXEL))
paper.resize((3150,2625),Image.Resampling.LANCZOS).save(ROOT/'tex/city.png')
import clear_road
lamps=clear_road.lamps(lamps,streets)
payload=dict(x0=X,z0=Z,w=W,h=H,step=DX,nx=NX,nz=NZ,px=PIXEL,
             houses=buildings,lamps=lamps,streets=streets,railway=railway,places=locations,
             yanitskogo=yanitskogo.furniture())
# Homes modelled one by one are not counted under a street of the survey.
for b in buildings:
    if 'area' in b.get('survey',{}) and street_survey.designed(b):
        b['survey']={k:v for k,v in b['survey'].items() if k not in ('area','match')}
(D/'city.json').write_text(json.dumps(payload,ensure_ascii=False,separators=(',',':')),encoding='utf8')
print('Saved outer districts and full city map')
import yard_surfaces
yard_surfaces.prepare(D)
