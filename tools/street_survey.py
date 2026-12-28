"""Join the street observations to the two OSM building sets.

Precedence: modelled landmarks and surveyed full facades, then point
observations, then local colour/material profiles, then regular defaults.
Images are references only and are not distributed with the game.
"""
from pathlib import Path
from collections import Counter, defaultdict
from functools import lru_cache
import json
import math
import random
import re
from urllib.parse import urlparse

ROOT=Path(__file__).resolve().parents[1]
DATA=ROOT/'data'
SOURCE=DATA/'src'
LINKS=SOURCE/'street_sources.json'
AREAS={r['id']:r for r in json.loads((SOURCE/'street_areas.json').read_bytes())}
NAMES={r['name']:i for i,r in AREAS.items()}
ALIASES={'улица Б.Хмельницкого':'улица Богдана Хмельницкого',
         'улица М.Джалиля':'улица М. Джалиля','Гагарина':'улица Гагарина',
         'проспект Шашина':'улица Шашина'}
MANUAL=('avenue','ks','sov','cg','tuk','gorky_street','kutuzova','bel','vah','jub','osip')
EXCLUDE={264492811,261128606,28999290,298751795,28937837,243776382,
         88291366,88291392,89069071,303905747,28936641,28936645,28936649,
         28964873,28944253,28938161,28944099,28994772,89137694,28965012,
         28965753,31132527,94550920,94550855,231141024,31501918,1119334320,31135166}
COLOURS=('wall','roof','trim','fence','socle')
FABRICS=('brick','silicate','render','wood','siding','panel','metal')
CHOICES={'kind':('house','flat','public','hall','cottage'),
         'fabric':FABRICS,
         'shape':('hip','gable','flat'),
         'boundary':('none','sheet','brick','board','rail','picket'),
         'walk':('asphalt','pavers','dirt','none'),
         'line':('birch','linden','poplar','pine','spruce','mixed','none')}
SOURCES={'photo':'Уличные снимки','aerial':'Снимки сверху','map':'Карта','unknown':'Нет подтверждения'}


def street_id(name):
    return NAMES.get(ALIASES.get(name,name))


def direct(ref):
    return ref.startswith('pan:') or (urlparse(ref).scheme in ('https','http') and
                  urlparse(ref).netloc and not re.search(r'[?&](?:token|signature|key|sign|sig)=',ref,re.I))


def values(site,where):
    for k,v in site.items():
        key=where+'.'+k
        if k in COLOURS:
            colours=[v] if isinstance(v,str) else v
            if not colours or not all(re.fullmatch('[a-fA-F0-9]{6}',item) for item in colours):raise ValueError((key,v))
        elif k in CHOICES:
            if v not in CHOICES[k]:raise ValueError((key,v))
        elif k=='ref':
            if not direct(v):raise ValueError((key,v))
        elif k=='lv':
            if not isinstance(v,int) or not 1<=v<=25:raise ValueError((key,v))
        elif k in ('hedge','wash','space'):
            if not (5<=v<=60 if k=='space' else 0<=v<=1):raise ValueError((key,v))
        elif k in ('rect','number','name','poly') and '.-' in where:
            if k=='rect':
                if len(v)!=5 or not all(math.isfinite(a) for a in v) or not (
                     -3095<v[0]<5295 and -1845<v[1]<5145 and 1.5<v[2]<350 and
                     1.5<v[3]<350 and abs(v[4])<=math.tau):raise ValueError((key,v))
            elif k=='poly':
                if v and (len(v)<3 or not all(len(p)==2 and all(math.isfinite(a) for a in p) for p in v)):
                    raise ValueError((key,v))
            elif not isinstance(v,str) or not v.strip():raise ValueError((key,v))
        elif k=='front':
            if len(v)!=2 or not all(math.isfinite(a) for a in v):raise ValueError((key,v))
        else:raise ValueError(('unknown field',key))


@lru_cache(maxsize=1)
def profiles():
    rows={}
    point={}
    files=sorted((ROOT/'tools').glob('survey_*.json'))
    for path in files:
        if path.stem.endswith('_infill'):continue
        # Each researcher owns a disjoint list. Duplicate identifiers can
        # indicate a corner building entered from both streets.
        raw=json.loads(path.read_bytes())
        for i,row in raw.items():
            area=AREAS[i]
            if i in rows or path.stem!='survey_'+area['owner']:raise ValueError(('repeated',i))
            if row['name']!=area['name'] or row['source'] not in SOURCES:raise ValueError((i,row['name']))
            if not row['note'].strip() or not all(direct(r) for r in row['refs']):raise ValueError(('reference',i))
            for k in ('house','block','public','street'):values(row.get(k,{}),i+'.'+k)
            for bid,profile in row.get('buildings',{}).items():
                values(profile,i+'.'+bid)
                bid=int(bid)
                if bid<0 and ('rect' not in profile or bid in point):raise ValueError((i,bid))
                if bid in point:
                    # Prefer the fuller description when two views are
                    # available. Keep both sets of references in the report.
                    other,earlier=point[bid]
                    if len(earlier)>len(profile):continue
                point[bid]=(i,profile)
            rows[i]=row
    for path in files:
        if path.stem.endswith('_infill'):add_infill(rows,point,path)
    return rows,point


def footprint(b):
    if b.get('poly'):return b['poly']
    x,z,w,d,a=b['rect']
    c,s=math.cos(a),math.sin(a)
    return [[x+i*w*c-j*d*s,z+j*d*c+i*w*s] for i,j in
            ((-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5))]


def additional():
    """Only roof prints measured in untraced parts of the outer city."""
    _,point=profiles()
    for bid,(i,obs) in sorted(point.items(),reverse=True):
        if bid>=0:continue
        row=dict(id=bid,street=AREAS[i]['name'],rect=obs['rect'],
                 poly=obs.get('poly',[]),lv=obs.get('lv',1),
                 kind=obs.get('kind','house'),name=obs.get('name',''))
        if 'number' in obs:row['number']=obs['number']
        yield row


def add_infill(rows,point,path):
    owner=path.stem[len("survey_"):-len("_infill")]
    low={'avenues':-200000,'sky':-300000,'kuibysheva':-400000,'people':-500000}[owner]
    for i,patch in json.loads(path.read_bytes()).items():
        if not patch.get('buildings'):raise ValueError((path,i))
        if set(patch)-{'name','note','refs','buildings','source'}:raise ValueError((path,i,list(patch)))
        row=rows.setdefault(i,dict(name=AREAS[i]['name'],source='aerial',refs=[],note=''))
        if row['source'] in ('unknown','map'):row['source']='aerial'
        row['note']=(row['note']+' '+patch.get('note','')).strip()
        for key,entry in patch['buildings'].items():
            bid=int(key)
            if bid in point or not low-100000<bid<low:raise ValueError(('infill id',i,bid))
            values(entry,i+'.'+key)
            if not entry.get('rect'):raise ValueError(('missing rect',i,bid))
            row.setdefault('buildings',{})[key]=entry
            point[bid]=(i,entry)
        for ref in patch.get('refs',[]):
            if not direct(ref):raise ValueError((i,ref))
            if ref not in row['refs']:row['refs'].append(ref)


def street(name):
    return profiles()[0].get(street_id(name),{}).get('street',{})


def designed(b):
    return b['id'] in EXCLUDE or any(b.get(k) for k in MANUAL)


def road_neighbours():
    # The road centrelines in data/src are source data, available even on
    # a clean rebuild before city.json and the address index are generated.
    from shapely import LineString, STRtree, Point
    from geodesy import KX,KZ,LON,LAT
    osm=json.loads((SOURCE/'city.json').read_bytes())['elements']
    nodes={v['id']:((v['lon']-LON)*KX,(LAT-v['lat'])*KZ) for v in osm if v['type']=='node'}
    axes=[]
    names=[]
    tags={}
    for e in osm:
        if e['type']!='way':continue
        t=e.get('tags',{})
        if 'addr:street' in t:tags[e['id']]=t['addr:street']
        if t.get('highway') not in ('residential','secondary','unclassified','tertiary','living_street','service'):continue
        i=street_id(t.get('name',''))
        if not i:continue
        path=[nodes[q] for q in e['nodes'] if q in nodes]
        if len(path)>1:
            axes.append(LineString(path))
            names.append(i)
    tree=STRtree(axes)
    def find(b):
        tag=b.get('street') or tags.get(b['id'],'')
        if tag:return street_id(tag),False
        x,z,w,d,a=b['rect']
        p=Point(x,z)
        hit=tree.nearest(p)
        if hit is None or axes[hit].distance(p)>min(44,23+.57*min(w,d)):return None,False
        return names[hit],True
    return find


def apply(buildings,extra=()):
    rows,point=profiles()
    find=road_neighbours()
    total=Counter()
    for b in buildings:
        bid=b['id']
        if designed(b) or bid in extra:continue
        area,near=find(b)
        addressed=bid in point
        if addressed:
            area,observation=point[bid]
            near=False
        else:observation={}
        if area not in rows:continue
        row=rows[area]
        if 'kind' in observation:b['kind']=observation['kind']
        if 'lv' in observation:b['lv']=observation['lv']
        k=b['kind']
        group='house' if k in ('house','cottage','old') else 'block' if k in ('stalin','flat') else 'public'
        style={**row.get(group,{}),**observation}
        if 'front' in style and math.dist(b['rect'][:2],style['front'])>128:
            raise ValueError(('front out of range',area,bid))
        if not style:continue
        # Independent stable variation, kept when observations are added to
        # neighbouring homes. Measured values are always copied exactly.
        rng=random.Random(bid*313+171)
        for key in COLOURS:
            if key not in style:continue
            if isinstance(style[key],list):style[key]=rng.choice(style[key])
        if 'roof' in style:b['roof']=style['roof']
        if 'shape' in style:b['hip']=style['shape']=='hip'
        for key in ('ref','lv','kind','number','name','rect','poly'):style.pop(key,None)
        style.update(area=area,match='point' if addressed else 'near' if near else 'street')
        b['survey']=style
        total[style['match']]+=1
    print('Local profiles',sum(total.values()),dict(total),flush=True)
    return total
