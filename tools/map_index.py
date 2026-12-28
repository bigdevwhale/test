"""Geocoding from the city OSM snapshot. Store a pavement and a look target.

This deliberately uses the same building IDs as the two scene builders.
Each named street also gets a representative point on its longest stretch.
"""
from pathlib import Path
from collections import defaultdict
import json
from shapely import LineString, Point, Polygon, STRtree
from math import cos, sin
from geodesy import KX, KZ, LAT, LON

D = Path(__file__).resolve().parents[1] / "data"
core = json.loads((D / "world.json").read_bytes())
city = json.loads((D / "city.json").read_bytes())
elements = json.loads((D / "src/city.json").read_bytes())['elements']
import lane_axes
lane_axes.fix(elements)
nodes = {a["id"]: complex((a["lon"] - LON) * KX,(LAT - a["lat"]) * KZ)
         for a in elements if a['type']=='node'}
from road_grade import road_width
import osipenko
import photo_murzina
import photo_gubkina
import photo_sadrieva
osipenko.move_road(nodes)
import photo_tolstogo
photo_tolstogo.move_road(nodes)
import kuibysheva_street
kuibysheva_street.move_road(nodes)
models = {b["id"]:complex(*b["rect"][:2]) for b in core["houses"]+city["houses"]}
widths = {"residential":5.8,"tertiary":8.5,"secondary":9.5,"unclassified":7.,
          "living_street":5.4,"service":4.8,"pedestrian":6.5,"road":5.}
roads = defaultdict(list)
addresses, locations = {}, {}
X,Z = city['x0'],city['z0']
def inside(q):
    return X+31<q.real<X+city['w']-31 and Z+31<q.imag<Z+city['h']-31

def closest(p,a,b):
    v=b-a
    return a+v*max(0,min(((p-a)/v).real,1)) if v else a

def values(start,target):
    return [round(v,2) for v in (start.real,start.imag,target.real,target.imag)]

def line(e):
    return [nodes[n] for n in e['nodes'] if n in nodes]

def along(p,street,shape):
    segments=roads.get(street,[])
    if not segments:
        return p+12j
    q,width=min(((closest(p,a,b),w) for a,b,w in segments),key=lambda obj:abs(obj[0]-p))
    # Repeated street names in neighbouring villages can yield a segment
    # several kilometres away, especially for single house-number nodes.
    if abs(p-q)>59:
        nearby=((closest(p,a,b),w) for stretches in roads.values() for a,b,w in stretches)
        q,width=min(nearby,key=lambda obj:abs(obj[0]-p))
        if abs(p-q)>59 and not shape:return p+8j
    diff=p-q
    if abs(diff)<.2:
        return p+12j
    q += diff/abs(diff)*min(abs(diff)*.4,width*.5+1.4)
    if abs(p-q)>38 and len(shape)>2:
        side=min((closest(q,a,b) for a,b in zip(shape,shape[1:])),key=lambda a:abs(a-q))
        q=side+(q-p)*(2.4/abs(p-q))
    return q

for e in elements:
    t=e.get('tags',{})
    if e['type']=='way' and t.get('highway') in widths and t.get('name'):
        street=t['name']
        if street=='300-летия Кузбаса':street='улица 300-летия Кузбасса'
        path=line(e)
        roads[street].extend((a,b,road_width(t,widths[t["highway"]])) for a,b in zip(path,path[1:]) if abs(b-a)>1.)

def save(label,point):
    # Some separate buildings share a number. Keep both. The closer one to
    # the centre is the default, others get a relative compass direction.
    other=addresses.get(label)
    if other is None:
        addresses[label]=point
        return
    if abs(complex(*other[2:])-complex(*point[2:]))<2.:return
    if abs(complex(*point[2:]))<abs(complex(*other[2:])):
        point,other=other,point
        addresses[label]=other
    delta=complex(*point[2:])-complex(*other[2:])
    if abs(delta.real)>abs(delta.imag):
        side='восточнее' if delta.real>0 else 'западнее'
    else:
        side='южнее' if delta.imag>0 else 'севернее'
    extra=f"{label} · {side}"
    if extra in addresses:
        extra+=f" {round(abs(delta))} м"
    addresses[extra]=point

def footprint(b):
    if b['poly']:
        p=Polygon(b['poly'])
        return p if p.is_valid else p.buffer(0)
    x,z,w,d,a=b['rect']
    c,s=cos(a),sin(a)
    return Polygon([(x+w*u*c-d*v*s,z+d*v*c+w*u*s) for u,v in
                    [(-.5,-.5),(-.5,.5),(.5,.5),(.5,-.5)]])

buildings=core['houses']+city['houses']
footprints=[footprint(b) for b in buildings]
by_center={complex(round(b["rect"][0],2),round(b["rect"][1],2)):i for i,b in enumerate(buildings)}
tree=STRtree(footprints)

def view_from(marker):
    """Keep the sidewalk when the facade is visible. A point on another
    building's footprint can be dry and still give a very poor view."""
    p=complex(*marker[:2])
    aim=complex(*marker[2:])
    idx=by_center.get(aim)
    if idx is None:return marker
    shape=footprints[idx]
    def open_view(q):
        if not inside(q) or abs(q-aim)<.1:return False
        a=Point(q.real,q.imag)
        if shape.distance(a)<4.8:return False
        if len(tree.query(a,predicate='dwithin',distance=2.26)):return False
        line=LineString([(q.real,q.imag),(aim.real,aim.imag)])
        for k in tree.query(line,predicate='intersects'):
            if k!=idx and not footprints[k].intersects(shape):return False
            if k!=idx and line.intersection(footprints[k]).length>1.3:return False
        return True
    if open_view(p):return marker
    if shape.geom_type!='Polygon':return marker
    pts=[complex(x,z)for x,z in shape.exterior.coords]
    best=float('inf')
    chosen=p
    for a,b in zip(pts,pts[1:]):
        if abs(b-a)<2.06:continue
        axis=(b-a)/abs(b-a)
        if shape.exterior.is_ccw:axis=-axis
        for depth in (9.17,14.61,6.17):
            for shift in (0.,.267,-.267):
                pos=(a+b)*.5+axis*(shift*abs(b-a)+depth*1j)
                cost=abs(pos-p)+.43*abs(depth-10)+.071*abs(pos-aim)-.33*min(abs(b-a),36.)
                if cost<best and open_view(pos):
                    chosen=pos
                    best=cost
    return values(chosen,aim)

# Special buildings are placed in GDScript and intentionally excluded from
# generic meshes. Use the same public entrance as the corresponding landmark.
special = {95610136:(complex(934.85,1071.06),complex(913.41,1066.91)),
           95610139:(complex(949.3,1033.5),complex(960.72,1016.68)),
           298751146:(complex(974.4,1064.16),complex(984.2,1054.73)),
           303943084:(complex(1025.4,1064.7),complex(1013.4,1042.42)),
           28965753:(complex(-307.61,142.26),complex(-296.43,160.53)),
           31132527:(complex(-681.46,433.4),complex(-711.10,448.12)),
           88291366:(complex(-620.55,-4.75),complex(-624.68,-32.8)),
           303905747:(complex(-755.,-32.),complex(-754.98,-56.356)),
           88291392:(complex(-618.52,56.84),complex(-663.,62.)),
           298751795:(complex(35.2,1482.8),complex(19.74,1461.611)),
           264492811:(complex(23.8,1629.8),complex(40.29,1651.35)),
           261128606:(complex(-69.09,1540.43),complex(-79.34,1526.18)),
           28999290:(complex(-907.66,1553.02),complex(-880.4,1558.57)),
           28937837:(complex(482.,880.),complex(460.94,861.19)),
           28937024:(complex(516.,875.),complex(540.,897.)),
           243776382:(complex(601.25,719.87),complex(605.32,711.09)),
           94550920:(complex(505,-141),complex(492.53,-155.75)),
           28964873:(complex(244.83,53.91),complex(257.76,40.14)),
           28944253:(complex(513.17,170.58),complex(518.34,175.30)),
           28944099:(complex(-28.5,575.25),complex(-39.7,565.17)),
           28938161:(complex(558.2,389.4),complex(553.8,394.1)),
           61412485:(complex(29,757),complex(43.7,770.9)),
           530310498:(complex(462,126),complex(475.7,110.9)),
           304481583:(complex(1020,-128.6),complex(1029.9,-157.3)),
           31501919:(complex(2201.6,516.9),complex(2181.,492.))}
# New observations take precedence over a previously tagged shared house
# number. A measured sight point is preferred when the building can be seen.
corrected={28965752:('улица Ф.Энгельса','5'),1441622804:('улица Ф.Энгельса','5А'),
           89137682:('улица Кутузова','5А'),28988851:('улица Кутузова','26')}
corrected.update(photo_gubkina.ADDRESSES)
corrected.update(photo_murzina.ADDRESSES)
for b in buildings:
    if 'mz' in b:special[b['id']]=photo_murzina.view(b)
special.update(photo_gubkina.VIEWS)
special.update(getattr(photo_sadrieva,'CAMERA',{}))
for bid,(tag,*_) in (photo_sadrieva.SITES|photo_sadrieva.CORE).items():
    corrected[bid]=(photo_sadrieva.STREETS[tag[:2]],tag[2:].replace('a','А').replace('b','Б'))
for b in buildings:
    bid=b['id']
    q=models[bid]
    if b.get('osip') in osipenko.TOWERS:
        direction=complex(cos(b['rect'][4]),sin(b['rect'][4]))
        offset=(3.81+16.68j) if b['osip']=='5' else (1.42+15.996j)
        special[bid]=(q+direction*offset,q)
    elif bid not in special and 'front' in b.get('survey',{}):
        pos=complex(*b['survey']['front'])
        if 5.<abs(pos-q)<92. and inside(pos):special[bid]=(pos,q)
storefronts=[]
for b in core["houses"]+city["houses"]:
    for i,(name,x,z,yaw,w) in enumerate(b.get('stores',[])):
        target=complex(x,z)
        depth=min(17.,8.81+w*.416)
        u=complex(cos(yaw),-sin(yaw))
        origin=target+u*1j*depth
        storefronts.append([name,*values(origin,target)])
        if not i:special[b['id']]=(origin,target)

for e in elements:
    t=e.get('tags',{})
    street=t.get('addr:street','').strip()
    number=t.get('addr:housenumber','').strip()
    if e['type']=='way' and e['id'] in corrected:street,number=corrected[e['id']]
    if not street or not number: continue
    label=f"{street}, {number}"
    k=e['id']
    if e['type']=='way':
        path=line(e)
        if len(path)<3:continue
        model=models.get(k,sum(path[:-1])/(len(path)-1))
        if not inside(model):continue
        if k in special:
            save(label,values(*special[k]))
        elif k in models or 'building' in t:
            save(label,values(along(model,street,path),model))
    elif e['type']=='node' and inside(nodes[k]):
        model=nodes[k]
        addresses.setdefault(label,values(along(model,street,[]),model))

# Unmapped buildings and ways without an addr:* tag use the same fixed
# camera as the geocoded outlines. Skip disabled or superseded labels.
for bid,(street,number) in corrected.items():
    q=models.get(bid)
    label=f"{street}, {number}"
    if not street or not number or q is None or not inside(q):continue
    if bid in special:
        if label in addresses and bid in photo_murzina.SITES:
            other=addresses[label]
            if abs(complex(*other[2:])-q)>20:
                suffix='стадион' if bid==-18558 else 'частный сектор'
                addresses[f"{label} · {suffix}"]=other
        addresses[label]=values(*special[bid])
    elif label not in addresses:save(label,values(along(q,street,[]),q))
for b in buildings:
    if not b.get('number') or not b.get('street') or b['id'] in corrected:continue
    q=models[b['id']]
    s=b['street']
    label=f"{s}, {b['number']}"
    position=complex(*b['survey']['front']) if 'front' in b.get('survey',{}) else along(q,s,[])
    if label not in addresses:save(label,values(position,q))

for street,segments in roads.items():
    # Keep only usable segments within the playable area.
    choices=[(a,b,w) for a,b,w in segments if inside((a+b)*.5)]
    if not choices:continue
    a,b,w=max(choices,key=lambda item:abs(item[1]-item[0]))
    unit=(b-a)/abs(b-a)
    q=(a+b)*.5+unit*1j*(w*.5+1.43)
    if inside(q):
        locations[street]=values(q,q+unit*22.)

places=list(storefronts)
for title,x,z,u,v in storefronts:
    if 'Тукая, 3/11' in title:addresses["улица Тукая, 3/11"]=[x,z,u,v]
    if 'Гагарина, 44/32' in title:addresses["улица Гагарина, 44/32"]=[x,z,u,v]
seen=defaultdict(list)
for name,x,z in city['places']:
    if name=="Барельеф М.А. Булгакову":name="Барельеф Р. Т. Булгакову"
    if name=="Юбилейный" and abs(complex(x+285.7,z-169.2))<8:
        places.append(["Бассейн «Юбилейный»",*addresses["улица Горького, 5"]])
        continue
    text=' '.join(name.split())
    p=complex(x,z)
    key=text.casefold().replace('ё','е')
    if not inside(p) or len(text)<2 or any(abs(p-q)<32 for q in seen[key]):continue
    seen[key].append(p)
    if 890<x<1020 and 985<z<1090 and name in ('SHIFA','Suare','Форум Авто','Пятёрочка','Lada Dеталь'):
        marker=95610136 if name in ('SHIFA','Suare') else 303943084 if name=='Пятёрочка' else 298751146
        places.append([text,*values(*special[marker])])
        continue
    places.append([text,x,z])
places.append(["Магнит · Куйбышева, 39",*values(*special[95610139])])

addresses={label:view_from(marker) for label,marker in addresses.items()}
addresses["улица Чайковского, 19/5"]=[211.71,1506.83,189.113,1526.09]
addresses["улица Кошевого, 28"]=[-903.876,1924.547,-932.542,1946.267]
# The corner tower has the same entrance under the street alias and the
# postal address used by the municipality in drawing 5100008587.
if "улица Мира, 8" in addresses:addresses["улица Мира, 8А"]=addresses["улица Мира, 8"].copy()
if "Набережная улица, 22" in addresses:addresses["Спортивная улица, 2"]=addresses["Набережная улица, 22"].copy()
if "Камышлинский переулок, 1" in addresses:addresses["Камышлинская улица, 1 · пятиэтажка"]=addresses["Камышлинский переулок, 1"].copy()
addresses["улица Шашина, 2"]=addresses["улица Осипенко, 9"].copy()
addresses["улица Кутузова, 1"]=[-208.86,835.78,-227.,855.7]
addresses["улица Кутузова, 2"]=[-334.76,774.32,-337.3,739.8]
assert all(inside(complex(*v[:2])) for v in addresses.values())
for name,content in [('addresses',addresses),('streets',locations),('places',places)]:
    (D/(name+".json")).write_text(json.dumps(content,ensure_ascii=False,sort_keys=True,
                                          separators=(',',':'))+'\n',encoding="utf-8")
    print(len(content),name)
print('Address streets',len({a.rsplit(", ",1)[0]for a in addresses}))
