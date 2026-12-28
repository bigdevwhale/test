"""Bake kerbs, sidewalks, street markings, roadside trees and transport.

Local coordinates use X east, imaginary Z south. Direction * 1j is the
right hand side of a road. Lane and bay widths are estimates in metres.
"""
from collections import defaultdict, Counter
from math import ceil, floor, sin, cos, atan2, pi
import json
from pathlib import Path
import street_survey
import photo_avenues, photo_kuibysheva, photo_gorky_street
import kuibysheva_street
import photo_jubilee
import photo_shore,embankment_north,south_shore
import photo_vahitova
import photo_murzina, court_grade
import gorky_carriageway
import photo_kutuzova
import photo_chaikovskogo
import photo_krupskaya
import photo_sovetskaya
import sovetskaya_homes,profsoyuz_homes,sportivnaya_homes,lesoparkovaya
import agadullina
import bondarenko, bulgakova
import druzhby_homes, korchagina, vremya_square
import northeast_lanes
import lower_lanes
import upper_lanes
import photo_tukaya
import osipenko
import shkolnaya
import victory_avenue
import kamyshlinskaya
import lyzhnaya_homes
import suvorova
import stadionnaya
import yanitskogo
import market_lanes
import stadionny
import west_lanes
import photo_gagarina
import random

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
import shapely
from shapely import Point, Polygon, STRtree, LineString

MAIN=('secondary','tertiary')
STREET=MAIN+('unclassified','residential')
SIDEWALK=("Шашина","Куйбышева","Ленинградская","Ленина","Горького","Булгакова",
          "Набережная","Тукая","50 лет Победы","Гагарина","Гафиатуллина","Чайковского",
          "Крупской","Краснокамская")
GREEN=("Шашина","Куйбышева","Ленинградская","Тукая","Гагарина","Гафиатуллина",
       "Чайковского","Крупской","Ленина","Агадуллина","Белинского","Кошевого","Горького")
# Crosswalks visible in the orthophoto and in local street photography.
CROSSINGS=[(283.5,395.7),(405.4,261.7),(548.5,112.6),(211.,326.9),(473.7,43.3),
           (-459.3,678.),(-338.9,546.7),(152.91,6.88),(-930.6,1096.),(-965.4,229.6),lower_lanes.CROSSING]
MARKET=461.07+861.124j
MARKET_U=complex(cos(-.82559),sin(-.82559))

def unit(v):
    return v/max(.0001,abs(v))

def pack(q,u):
    return [round(q.real,3),round(q.imag,3),round(u.real,6),round(u.imag,6)]

def core(q):
    return -1100<=q.real<1500 and -1250<=q.imag<950

def in_market(q):
    off=(q-MARKET)/MARKET_U
    return -57.<off.real<54. and 29.<off.imag<62.

def marks(d):
    src=d.src
    roads=[]
    directions=defaultdict(list)
    for way in d.ways.values():
        tags=way.get("tags",{})
        kind=tags.get("highway")
        if kind not in STREET or tags.get('surface') in ('ground','dirt','earth','sand'):continue
        row=[k for k in way['nodes'] if k in d.nodes]
        for j,k in zip(row,row[1:]):
            a,b=d.nodes[j],d.nodes[k]
            if abs(a-b)<.05:continue
            u=unit(b-a)
            w=d.road_width(tags,d.widths[kind])
            road=(a,b,u,w,kind,tags.get('name',''),way['id'],tags.get('junction')=='roundabout')
            roads.append(road)
            directions[j].append((u,w,tags.get('oneway')=='yes'))
            directions[k].append((-u,w,tags.get('oneway')=='-1'))
    axes=[LineString(d.pairs([a,b]))for a,b,*_ in roads]
    tree=STRtree(axes)
    main_idx=[i for i,r in enumerate(roads) if r[4] in MAIN]
    major=STRtree([axes[i]for i in main_idx])
    buildings=STRtree(d.shapes+[Polygon(d.pairs(d.polygon(b)))for b in d.core['houses']])
    def occupied(p,r):
        return bool(len(buildings.query(Point(p.real,p.imag),predicate='dwithin',distance=r)))
    signals=[]
    crossing=[]
    stops=[]
    for node in src['elements']:
        if node['type']!='node':continue
        tags=node.get('tags',{})
        typ=tags.get('highway')
        if typ not in ('crossing','bus_stop','traffic_signals'):continue
        k=node['id']
        q=d.nodes[k]
        if not d.district(q,15):continue
        if typ=='traffic_signals':
            # Group opposing approaches into one phase. Omit outgoing-only
            # lanes and use the orientation at the intersection.
            seen=[]
            for toward,w,outgoing in directions[k]:
                if outgoing or any(abs(toward-v)<.18 for v in seen):continue
                seen.append(toward)
                if w<7.:continue
                if any(abs(q-complex(*s[:2]))<14. and abs(toward-complex(*s[2:4]))<.48 for s in signals):continue
                phase=int(abs((toward*complex(.98,-.19)).real)<.707)
                signals.append(pack(q,toward)+[w,phase])
            continue
        if typ=='crossing':
            crossing.append(q)
            continue
        ix=main_idx[major.nearest(Point(q.real,q.imag))]
        a,b,u,w,*_=roads[ix]
        p=d.closest(q,a,b)
        if abs(q-p)>26:continue
        # The shelter faces into the carriageway, with an unobstructed path
        # behind the kerb. Keep room for doors to nearby shops.
        if ((q-p)/u).imag<0:u=-u
        shifts=(0.,-4.9,4.9,-8.,8.)
        # A brick pavilion stands at the mapped place of the market stop.
        if abs(q-complex(*photo_sovetskaya.PAVILION[:2]))<24.:shifts=(12.,13.5,10.8,15.,-22.,-26.)
        for offset in shifts:
            loc=p+u*(offset+1j*(w*.5+3.68))
            if occupied(loc,3.407):continue
            if len(tree.query(Point(loc.real,loc.imag),predicate='dwithin',distance=w*.5+2.883)):continue
            stops.append(pack(loc,u)+[tags.get('name',''),tags.get('shelter','')=='yes' and
                         abs(loc-complex(*photo_sovetskaya.BARE_STOP))>9.,w])
            break

    zebra=[]
    for q in crossing+[complex(*p) for p in CROSSINGS]:
        a,b,u,w,k,name,eid,_=roads[tree.nearest(Point(q.real,q.imag))]
        p=d.closest(q,a,b)
        if abs(p-q)>3.4 or any(abs(p-complex(*r[:2]))<6.12 for r in zebra):continue
        stripe_count=max(5,int((w-.421)/.88)+1)
        # The Shashina junction has yellow bars between the white ones.
        gold=abs(p-complex(*kuibysheva_street.JUNCTION))<20. or abs(p-complex(*lower_lanes.CROSSING))<4.
        for j in range(stripe_count):
            center=p+1j*u*.875*(j-.5*(stripe_count-1))
            d.add(19,center,d.height(center),u,3.42,1.,.376 if gold else .452)
            if gold and j<stripe_count-1:
                center+=1j*u*.4375
                d.add(23,center,d.height(center),u,3.42,1.,.376)
        zebra.append(pack(p,u)+[w])
    for p,u,w in gorky_carriageway.crossings():
        n=int((w-.421)/.88)+1
        for j in range(n):
            center=p+1j*u*.875*(j-.5*(n-1))
            gold=gorky_carriageway.north_side.golden(p)
            d.add(19,center,d.height(center),u,3.42,1.,.376 if gold else .452)
            if gold and j<n-1:
                center+=1j*u*.4375
                d.add(23,center,d.height(center),u,3.42,1.,.376)
        zebra.append(pack(p,u)+[round(w,2)])
    for p,u,w in vremya_square.crossings():
        n=int((w-.421)/.88)+1
        for j in range(n):
            center=p+1j*u*.875*(j-.5*(n-1))
            d.add(19,center,d.height(center),u,3.42,1.,.452)
        zebra.append(pack(p,u)+[round(w,2)])
    signals.extend(gorky_carriageway.signals())
    return roads,axes,tree,buildings,signals,zebra,stops

def trace(field,q,e,out,steps=11,step=.62):
    """Follow the edge of the asphalt from the kerb end q into the side road.

    e points along the kerb and out away from the main road."""
    path=[q]
    was=0.
    near=False
    for _ in range(steps):
        best=None
        for turn in range(-10,111,10):
            if abs(turn-was)>40:continue
            a=turn*np.pi/180.
            p=path[-1]+(e*np.cos(a)+out*np.sin(a))*step
            cost=abs(field(p)-128.)+.25*abs(turn-was)
            if best is None or cost<best[0]:best=(cost,p,turn)
        # The kerb may stand up to a metre inside the coarse asphalt edge.
        near=near or best[0]<62.
        if best[0]>62. and (near or len(path)>3):break
        path.append(best[1])
        was=best[2]
    if not near or was<50 or len(path)<5:return []
    # One bend instead of the steps of the coarse map: a curve tangent to the
    # kerb at one end and to the side road at the other.
    last=unit(path[-1]-path[-3])
    foot=next((i for i in range(2,len(path)) if ((path[i]-path[i-1])*last.conjugate()).real>step*.97),len(path)-1)
    end=path[-1]
    cross=(e.conjugate()*last).imag
    if abs(cross)<.35:return []
    s=((end-q).conjugate()*last).imag/cross
    r=(e.conjugate()*(end-q)).imag/cross
    if s<.25 or r<.25:return []
    corner=q+e*s
    # The straight remainder keeps the radius near that of the old bend.
    size=min(r,max(1.2,min(s*1.3,abs(path[foot]-corner)+.6)))
    lead=min(s,size)
    a,b=corner-e*lead,corner+last*size
    curve=[a+(corner-a)*2.*t*(1.-t)+(b-a)*t*t for t in (j/8. for j in range(9))]
    line=[q] if lead<s-.05 else []
    line+=curve
    n=int((r-size)/.75)
    line+=[b+(end-b)*j/n for j in range(1,n+1)]
    return line


def stub(run,k,turn,cand,skip,cut):
    """A few kerb stones between two openings, or an empty list."""
    part=[k]
    while 0<=(j:=part[-1]-turn)<len(run) and not skip[run[j]]:
        part.append(j)
        if len(part)>3:return []
    if not 0<=j<len(run):
        q=cand[run[part[-1]]][1]
        own={run[i]for i in part}
        for i,row in enumerate(cand):
            if row[0]==16 and i not in own and not skip[i] and abs(row[1]-q)<3.4:return []
    return [run[i]for i in part]


def returns(d,rows,cand,skip,cut,field,buildings,blocked):
    """Turn the open kerb ends of Leningradskaya into the side streets.

    rows are runs of candidate slots along one side of a road. The last slot
    before a gap cut by a crossing street gets a bend along the asphalt."""
    count=ends=0
    loose=[]
    for run in rows:
        for k,i in enumerate(run):
            if skip[i]:continue
            for turn in (-1,1):
                if not 0<=k+turn<len(run) or not cut[run[k+turn]]:continue
                _,q,v,length,_=cand[i]
                e=unit(cand[run[k+turn]][1]-q)
                path=trace(field,q+e*length*.5,e,v*1j)
                ends+=1
                if not path:
                    short=stub(run,k,turn,cand,skip,cut)
                    loose+=short
                    print('Open kerb end',np.round(q,1),'removed' if short else '')
                    continue
                print('Kerb arc',np.round(q,1))
                for a,b in zip(path,path[1:]):
                    p=(a+b)*.5
                    point=Point(p.real,p.imag)
                    if len(buildings.query(point,predicate='dwithin',distance=.7)):break
                    if len(blocked.query(point,predicate='dwithin',distance=2.45)):break
                    d.add(16,p,d.height(p),unit(b-a),abs(b-a)+.02,1.,.174)
                    count+=1
    skip[loose]=True
    print('Kerb returns on Leningradskaya',count,'pieces at',ends,'ends')


def ribbons(d,roads,axes,tree,buildings,signals,zebra,stops):
    # Check all openings in each strip in one vectorised query. Service drives
    # cut the kerb, and connecting streets also interrupt painted lines.
    blocked=STRtree([Point(*s[:2])for s in zebra+signals])
    masks=[np.asarray(Image.open(d.D/path))for path in ('splat1.bin','city_splat1.bin')]
    def pixel(q):
        if core(q):return masks[0][int(q.imag+1250),int(q.real+1100)]
        return masks[1][int((q.imag-d.z0)/2.),int((q.real-d.w0)/2.)]
    def field(q):
        # Asphalt between the cells, 128 marks the edge.
        x,z,m=(q.real+1100,q.imag+1250,masks[0]) if core(q) else ((q.real-d.w0)/2.,(q.imag-d.z0)/2.,masks[1])
        x,z=x-.5,z-.5
        i,j=int(x),int(z)
        x,z=x-i,z-j
        c=m[j:j+2,i:i+2,0].astype(float)
        return (c[0,0]*(1-x)+c[0,1]*x)*(1-z)+(c[1,0]*(1-x)+c[1,1]*x)*z
    cand=[]
    runs=[]
    widths=np.array([w*.5 for a,b,w in d.streets])
    side=[]
    for i,(a,b,u,w,k,n,eid,ring) in enumerate(roads):
        if eid==24966673:continue  # hand-set kerb returns, see osipenko.py
        walk_type=street_survey.street(n).get('walk')
        if not (k in MAIN or n and any(t in n for t in SIDEWALK) or
                walk_type in ('pavers','asphalt') and k in ('residential','living_street')):continue
        ln=abs(a-b)
        if ln<.35:continue
        if w>7. and not ring and eid not in (gorky_carriageway.zavarykina.WAY,*gorky_carriageway.moryakova.WAYS) and not 'Куйбышева' in n:  # no centre line in the 2025 panoramas
            count=int((ln+2.362)//8.16)
            for j in range(count):
                p=a+u*(ln*.5+(j-(count-1)*.5)*8.16)
                if str(eid)==embankment_north.STREET and 508.<p.real<1131.:continue  # resurfaced in 2025, no line
                if not d.district(p,5.) or pixel(p)[0]<120:continue
                if agadullina.private_mira.unlined(p) or agadullina.zavodskaya.unlined(p) or photo_krupskaya.photo_lermontova.unlined(p) or upper_lanes.unlined(p) or lower_lanes.unlined(p) or agadullina.unlined(p):continue
                point=Point(p.real,p.imag)
                if len(blocked.query(point,predicate='dwithin',distance=5.29)):continue
                overlap=False
                for m in tree.query(point,predicate='dwithin',distance=5.12):
                    if m!=i and abs(d.dot(roads[m][2],u))<.945:
                        overlap=True; break
                if not overlap:
                    if w>11.:
                        for sign in (-1,1):
                            offset=p+1j*u*sign*w*.25
                            d.add(18,offset,d.height(offset),u,2.685,1.,.117)
                    else:d.add(18,p,d.height(p),u,2.685,1.,.12)
        # Long rural sections only have lane markings.
        if not n and not ring:continue
        if a.real<-3200 and b.real<-3200:continue
        if a.real>5350 and b.real>5350:continue
        count=ceil(ln/3.311)
        step=ln/count
        bend={-1:[],1:[]}
        # The junctions with Kuibyshev, Tukaya and Gagarina are drawn elsewhere.
        if n=='Ленинградская улица':runs.extend(bend.values())
        for j in range(count):
            p=a+u*(step*(j+.5))
            if not d.district(p,10.):continue
            if pixel(p)[0]<100:continue
            if w>11.:
                # The double line breaks before a crossing, traffic signal
                # or road junction, without painting the splitter islands.
                axis_pt=Point(p.real,p.imag)
                interrupt=any(m!=i and abs(d.dot(roads[m][2],u))<.945 for m in tree.query(axis_pt,predicate="dwithin",distance=6.01))
                if not interrupt and not osipenko.in_forecourt(p) and not len(blocked.query(axis_pt,predicate="dwithin",distance=4.05)):
                    for sign in (-1,1):
                        centre=p+u*.121j*sign
                        d.add(18,centre,d.height(centre),u,step+.009,1.,.105)
            inside=core(p)
            guide=any(t in n for t in SIDEWALK) if inside else k in MAIN
            if walk_type is not None:
                guide=walk_type=='asphalt'
                if walk_type in ('none','dirt'):continue
            if not inside and not(-2330<p.real<3475 and -680<p.imag<3815):continue
            for sign in (-1,1):
                v=u*sign
                curb=p+v*1j*(w*.5-.045)
                if in_market(curb) or embankment_north.bare(curb) or gorky_carriageway.kerbless(eid,curb) or agadullina.bare(curb) or yanitskogo.bare(curb) or photo_krupskaya.photo_lermontova.kerbless(curb) or vremya_square.kerbless(curb):continue
                # Asphalt runs up to the pavilions on the market side.
                bare=n=='Краснокамская улица' and (v*1j*complex(-.68,-.73)).real>.5
                path=curb+v*1j*(1.185 if embankment_north.tight(curb) else 2.44 if inside else 2.585)
                def slot(q,kind,sz,sx):
                    cand.append((kind,q,v,sx,sz))
                    side.append((q.real,q.imag))
                if not photo_tukaya.dropped(curb) and not photo_gorky_street.opening(curb) and not agadullina.dropped(curb) and not bare:
                    if not any(abs(curb-c)<34. for c in (435+572j,155+876j,480+938j)):bend[sign].append(len(cand))
                    slot(curb,16,.174,step+.009)
                if not guide or ring:continue
                if eid==kuibysheva_street.WAY or eid in kuibysheva_street.REST:continue  # the walk is by the houses
                if eid==kuibysheva_street.ALLEY_WAY or kuibysheva_street.tiled(path.real,path.imag):continue
                # Keep the existing gardens, steps and decorated forecourts free.
                mask=pixel(path)
                if (inside and mask[1]<63) or mask[0]>149:continue
                if photo_avenues.tiled(path) or photo_tukaya.bare(path) or photo_krupskaya.bare(path):continue
                if abs(path-394.1-198.1j)<27. or abs(path-173.-1.j)<25. or abs(path-624.2-418.4j)<22.:continue
                slot(path,17,2.272,step+.003)
    for a,b in osipenko.lane_marks():
        p=(a+b)*.5
        d.add(18,p,d.height(p),unit(b-a),abs(b-a)+.006,1.,.12)
    points=shapely.points(np.array(side))
    skip=np.zeros(len(points),bool)
    # Parallel segments from the same road are harmless. Test openings in
    # front of each kerb using an offset point in the planting strip.
    cp=np.array([q+v*.994j if kind==16 else q for kind,q,v,_,_ in cand])
    a,b=d.street_tree.query(shapely.points(cp.real,cp.imag),predicate="dwithin",distance=7.15)
    distances=shapely.distance(d.street_tree.geometries[b],shapely.points(cp[a].real,cp[a].imag))
    skip[a[distances<widths[b]+.444]]=True
    cut=skip.copy()
    a,b=buildings.query(points,predicate='dwithin',distance=.736)
    skip[a]=True
    for i,item in enumerate(cand):
        if osipenko.in_forecourt(item[1]):skip[i]=True
        if item[0]==17 and victory_avenue.in_forecourt(item[1]):skip[i]=True
        # The rounded corner by No. 2 has its own kerb, see BEND.
        if item[0]==16 and abs(item[1]-(-159.86+2.51j))<.6:skip[i]=True
    if len(zebra):
        walk=STRtree([LineString(d.pairs([complex(*z[:2])+complex(*z[2:4])*1j*(z[4]*.5+.37)*s
                                      for s in [-1,1]]))for z in zebra])
        a,b=walk.query(points,predicate="dwithin",distance=2.446)
        for i in a:
            if cand[i][0]==16:skip[i]=True
        # The two dropped kerbs continue the line of the walk through the grass strip.
        for z in zebra:
            p,u=complex(*z[:2]),complex(*z[2:4])
            if kuibysheva_street.tiled(p.real,p.imag) or gorky_carriageway.owns(p):continue  # tiles in the ground map instead
            for side_ in (-1,1):
                q=p+u*1j*side_*(z[4]*.5+1.278)
                if len(buildings.query(Point(q.real,q.imag),predicate="dwithin",distance=1.48)):continue
                d.add(20,q,d.height(q),u*side_,3.583,1.,2.86)
    if len(stops):
        circles=STRtree([Point(*r[:2]) for r in stops])
        a,b=circles.query(points,predicate="dwithin",distance=3.54)
        for i in a:
            if cand[i][0]==17:skip[i]=True
    for i,item in enumerate(cand):
        # Sovetskaya and Pervomayskaya have no kerbs on the pictures.
        if item[0]==16 and (sovetskaya_homes.loose(item[1]) or bondarenko.loose(item[1]) or northeast_lanes.loose(item[1])):skip[i]=True
        # The kerb of Zavarykina ends where the bend into Stadionnaya begins.
        if item[0]==16 and abs(item[1]-(-954.2+235.2j))<2.6:skip[i]=True
        # Lawns in place of the kerbside walk in the west of Leningradskaya.
        if item[0]==17 and (photo_sovetskaya.lawn(item[1],1.6) or upper_lanes.roadside(item[1]) or lower_lanes.bare(item[1])):skip[i]=True
    returns(d,runs,cand,skip,cut,field,buildings,blocked)
    for i,(kind,q,v,sx,sz) in enumerate(cand):
        if not skip[i]:d.add(kind,q,d.height(q),v,sx,1.,sz)
    gorky_carriageway.furnish(d)
    suvorova.bends(d)

def parking(d,buildings,stops,zebra):
    stalls=[]
    used=[]
    no_places=[complex(*z[:2]) for z in stops+zebra]
    rng=random.Random(938)
    def row(q,u,count,pitch,direction,fullness):
        u=unit(u)
        across=u*1j
        for j in range(count+1):
            p=q+u*(j-.5*count)*pitch
            d.add(18,p,d.height(p),across,4.817,1.,.092)
            if j==count or rng.random()>fullness:continue
            center=p+u*(.5*pitch+rng.uniform(-.165,.165))+across*rng.uniform(-.18,.18)
            if any(abs(s-center)<3.696 for s in no_places):continue
            if any(abs(s-center)<2.13 for s in used):continue
            if len(buildings.query(Point(center.real,center.imag),predicate="dwithin",distance=2.537)):continue
            yaw=rng.uniform(-.047,.042)
            forward=direction*across*complex(cos(yaw),sin(yaw))*(1. if rng.random()<.712 else -1.)
            stalls.append(pack(center,forward))
            used.append(center)
    for center,side,count,s in [(23.7,36.64,16,1),(-23.54,36.42,14,1),
                                (23.373,55.58,18,-1),(-25.65,55.26,14,-1)]:
        row(MARKET+MARKET_U*complex(center,side),MARKET_U,count,2.669,s,.665)
    # Pairs of bays around the open central aisle at Essen and City.
    u=unit(complex(.805,-.593))
    for p,count,forward,prob in [(22.44+1649.491j,13,1,.48),(49.25+1629.8j,7,1,.42),
                                 (-3.283+1637.25j,9,-1,.37),(22.963+1618.361j,10,-1,.27),
                                 (-67.13+1530.111j,9,-1,.613),(-51.242+1548.9j,8,-1,.37)]:
        row(p,u,count,2.778,forward,prob)
    row(-43.681+1564.31j,complex(.889,-.479),15,2.893,-1,.378)
    # Cars at the polytechnic college stop before the entrance stairs.
    row(-912.561+1564.79j,complex(.012,1.),8,2.889,1,.51)
    # Approach to Ikhlas, the ice arena and the short stay bays outside Yunost.
    row(1078.-119.j,complex(.974,-.223),19,2.699,-1,.213)
    row(-633.87-23.91j,complex(.977,-.216),9,2.886,1,.494)
    row(-638.92+50.36j,complex(-.196,.98),12,2.842,1,.457)
    # Forecourts on either side of the blue entrance sign.
    row(933.1+1091.6j,complex(.768,-.641),8,2.733,-1,.621)
    row(904.4+1097.5j,complex(.672,.741),5,2.643,1,.727)
    row(1015.+1069.3j,complex(.943,-.335),6,2.732,1,.37)
    row(1019.6+1046.8j,complex(.694,-.727),7,2.754,-1,.572)
    stalls.extend(pack(complex(*p[:2]),unit(complex(*p[2:]))) for p in south_shore.PARKED)
    return stalls

def roadside_trees(d,roads,axes,buildings,signals,zebra,stops,parking):
    # Mark existing roadside trunks for whitewash, then plant regularly spaced
    # broad-leaved trees in the gaps. A sidecar avoids touching the terrain data.
    kuibysheva_street.off_stairs(d.D,d.height)
    f=np.vstack([np.fromfile(d.D/x,'<f4').reshape(-1,6)for x in ('trees.bin','city_trees.bin')])
    original=f[:,[0,2]]
    photo_kutuzova.prepare_sight(d.core['houses'],d.city['houses'])
    sight=photo_murzina.sight(d.core['houses']+d.city['houses'])
    reserved=[p for b in d.core['houses']+d.city['houses'] for p in b.get('ks_limes',[])]
    existing=cKDTree(np.vstack((original,reserved)) if reserved else original)
    profiles=[street_survey.street(r[5]) for r in roads]
    green=[i for i,r in enumerate(roads) if profiles[i].get('line')!='none' and (
            any(s in r[5] for s in GREEN) or profiles[i].get('line') and r[4] in
            ('secondary','tertiary','unclassified','residential','living_street'))]
    avenues=STRtree([axes[i]for i in green])
    ir=np.flatnonzero(np.isin(f[:,3],[0,3,4,5]))
    white=np.zeros(len(f),np.uint8)
    def paint_trunks(trees):
        pts=np.asarray(trees)
        if not len(pts):return np.zeros(0,dtype=np.uint8)
        x,z=pts[:,0],pts[:,2]
        chance=np.zeros(len(pts))
        i,j=avenues.query(shapely.points(x,z),predicate='dwithin',distance=13.)
        perc=np.array([profiles[k].get('wash',1. if any(s in roads[k][5]for s in GREEN) else .0) for k in green])
        np.maximum.at(chance,i,perc[j])
        for k in np.flatnonzero((x>-160)&(x<0)&(z>0)&(z<165)):
            if kuibysheva_street.bare_trunks(x[k],z[k]):chance[k]=0.
        np.maximum(chance,photo_tukaya.limewash(x,z),out=chance)
        for street in (gorky_carriageway.zavarykina,gorky_carriageway.moryakova,gorky_carriageway.north_side):np.maximum(chance,street.limewash(x,z),out=chance)
        chance[photo_gagarina.unpainted(x,z)] = 0.
        chance=np.maximum(chance,photo_kutuzova.whitewash(x,z))
        sample=np.mod(np.sin(77.347*x.astype(float)+13.875*z.astype(float))*748.47,1.)
        return ((sample<chance) & np.isin(pts[:,3],[0,3,4,5,10.5])).astype('u1')
    white[ir]=paint_trunks(f[ir])
    nearby=STRtree([Point(*p[:2])for p in signals+zebra+stops+parking]+
                   [Point(*p[:2])for p in d.city['lamps']+d.core['lamps']])
    # Seeded planting reads the map as it was before the walks round the pond.
    ground=[np.array(Image.open(d.D/path))for path in ('splat1.bin','city_splat1.bin')]
    if (d.D/'planting.bin').exists():
        first=np.asarray(Image.open(d.D/'planting.bin'))
        ground[0][first[...,3]>0]=first[first[...,3]>0,:3]
    def free(q):
        if photo_avenues.clear_sight(q):return False
        if photo_kuibysheva.clear_sight(q):return False
        if photo_gorky_street.clear_sight(q):return False
        if photo_jubilee.clear_sight(q):return False
        if photo_vahitova.clear_sight(q):return False
        if photo_kutuzova.clear_sight(q):return False
        if photo_sovetskaya.clear_sight(q):return False
        if photo_sovetskaya.verge(q):return False
        if abs(q-980.-1051.j)<13.4 or abs(q-957.-1019.j)<9.14:return False
        if core(q):pixel=ground[0][int(q.imag+1250),int(q.real+1100)]
        else:pixel=ground[1][int((q.imag-d.z0)/2.),int((q.real-d.w0)/2.)]
        return max(pixel)<86
    rng=random.Random(81425)
    planted=[]
    # Every street starts at its own recorded place in the sequence, so an edit
    # on one street leaves the planting on all the others where it was.
    starts=json.loads(Path(__file__).with_name('roadside_seeds.json').read_text())
    states,drawn={},0
    for key,at in sorted(starts.items(),key=lambda v:v[1]):
        for _ in range(at-drawn):rng.getrandbits(32)
        drawn=at
        states[key]=rng.getstate()
    previous=None
    def settle(eid):
        nonlocal previous
        if eid==previous:return
        previous=eid
        state=states.get(f'{eid}.0')
        if state:rng.setstate(state)
        else:rng.seed(f'roadside {eid}')
    cells=defaultdict(list)
    for i in green:
        a,b,u,w,_,name,eid,_=roads[i]
        settle(eid)
        species=profiles[i].get('line','mixed')
        spacing=profiles[i].get('space',8.45)
        for s in [-1,1]:
            count=int(abs(a-b)/spacing)
            for j in range(count):
                p=a+(b-a)*((j+rng.uniform(.39,.61))/count)
                if not d.district(p,28.) or not (profiles[i].get('line') or -2013<p.real<2795 and -300<p.imag<2955):continue
                if in_market(p) or abs(p-394.1-198.1j)<43. or abs(p-173.-1.j)<65.:continue
                if "Ленина" in name:
                    # Plant on the building side only, away from the esplanade.
                    mid=p-394.1-198.1j
                    if abs(d.dot(mid+u*1j*s*9,complex(.731,.682)))<48.:continue
                for off in (1.13,4.69,5.51,7.011):
                    q=p+u*1j*s*(w*.5+off)
                    old=kamyshlinskaya.roadside(q)
                    if old is False:continue
                    if old is None:
                        if not free(q):continue
                        p2=Point(q.real,q.imag)
                        if len(buildings.query(p2,predicate='dwithin',distance=3.423)):continue
                        if len(nearby.query(p2,predicate='dwithin',distance=3.462)):continue
                        if len(d.corridors.query(p2,predicate='intersects')):continue
                        if existing.query([q.real,q.imag],distance_upper_bound=4.478)[0]<4.478:break
                    x,y=floor(q.real/6),floor(q.imag/6)
                    if any(abs(q-r)<5.731 for jx in (x-1,x,x+1) for jy in (y-1,y,y+1)
                            for r in cells[jx,jy]):break
                    cells[x,y].append(q)
                    k={'birch':0,'pine':1,'spruce':2,'linden':3,'poplar':10.5}.get(species,rng.choice([0,3,3,4,3,0,4,5]))
                    if 'Ленинградская' in name and abs(q+326.-1116.j)<34.:k=3  # limes by school 40, photograph
                    if 'Куйбышева' in name and k in (0,5):k=3  # limes and maples only in the 2025 panoramas
                    planted.append((q.real,d.height(q)-.122,q.imag,k,rng.uniform(.817,1.083),rng.random()*2*pi))
                    break
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in
             sovetskaya_homes.verge(planted,lambda q:free(q) and existing.query([q.real,q.imag])[0]>3.,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)))]
    # Keep both approaches to the blue bridge and the two ends of the upper span clear.
    # This filter leaves seeded planting on unrelated streets unchanged.
    bridge=LineString([(32.379,1516.668),(51.806,1505.27),(65.629,1527.844),(50.794,1537.529)])
    planted=[p for p in planted if not (20<p[0]<83 and 1487<p[2]<1551 and
             bridge.distance(Point(p[0],p[2]))<7.7) and
             not photo_murzina.clear(sight,p[0],p[2]) and
             not upper_lanes.open_view(p[0],p[2]) and
             not lower_lanes.seen(p[0],p[2]) and
             not kuibysheva_street.planted_by_hand(p[0],p[2]) and
             not photo_gorky_street.planted(p[0],p[2]) and
             not photo_tukaya.clear_sight(complex(p[0],p[2])) and
             not photo_vahitova.clear_sight(complex(p[0],p[2])) and
             not (abs(p[0]+5.45)<1.5 and abs(p[2]-1060.36)<1.5) and  # stood on the paving of No. 57
             not photo_chaikovskogo.clear_sight(complex(p[0],p[2])) and
             not (abs(p[0]+309)<3.35 and abs(p[2]-147)<3.45)]
    planted=profsoyuz_homes.verge(planted,lambda q:free(q) and existing.query([q.real,q.imag])[0]>3.,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)),d.height)
    planted=sportivnaya_homes.verge(planted,lambda q:free(q) and existing.query([q.real,q.imag])[0]>3.,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)),d.height)
    planted=druzhby_homes.verge(planted,lambda q:free(q) and existing.query([q.real,q.imag])[0]>3.,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)),d.height)
    planted=yanitskogo.verge(planted)
    planted=lesoparkovaya.verge(planted,lambda q:free(q) and existing.query([q.real,q.imag])[0]>3.,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)),d.height)
    white,planted=photo_shore.roadside(d.D,white,planted,d.height)
    def garden(q):
        return free(q) and existing.query([q.real,q.imag])[0]>3.
    moved=shkolnaya.verge(planted,garden,lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)))
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in moved]
    moved=kamyshlinskaya.verge(planted,garden,lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)))
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in moved]
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in agadullina.verge(planted,garden,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)))]
    planted=korchagina.verge(planted,garden,lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)),d.height)
    planted=photo_shore.open_bank(planted,d.height)
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in bondarenko.verge(planted,garden,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)))]
    planted = [p for p in planted if not bondarenko.clear_sight(p[0],p[2])]
    planted=[p if p[1] is not None else (p[0],d.height(complex(p[0],p[2]))-.122,*p[2:]) for p in northeast_lanes.verge(planted,garden,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)))]
    planted = bulgakova.infill(planted,d.height,lambda x,z:existing.query([x,z])[0],free)
    planted += victory_avenue.infill(d.height)
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in lyzhnaya_homes.verge(planted,garden)]
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in suvorova.verge(planted,garden)]
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in stadionnaya.verge(planted,garden,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)))]
    planted=vremya_square.verge(planted,garden,lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)),d.height)
    planted=market_lanes.verge(planted,d.height)
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in stadionny.verge(planted,garden,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)))]
    planted=[p if len(p)==6 else (p[0],d.height(complex(p[0],p[1]))-.122,*p[1:]) for p in west_lanes.verge(planted,garden,
             lambda q:buildings.geometries.take(buildings.nearest(Point(*q))).distance(Point(*q)))]
    np.asarray(planted,'<f4').tofile(d.D/'avenue_trees.bin')
    np.concatenate((white,paint_trunks(planted))).tofile(d.D/'painted_trunks.bin')
    photo_shore.limbed(d.D,white,planted)
    victory_avenue.limbed(d.D)
    print('Roadside planting',len(planted),'whitewash',white.sum(),flush=True)

def bake(d):
    roads,axes,tree,buildings,signals,zebra,stops=marks(d)
    ribbons(d,roads,axes,tree,buildings,signals,zebra,stops)
    stalls=parking(d,buildings,stops,zebra)
    photo_kuibysheva.park(d,stalls,stops,zebra)
    photo_sovetskaya.park(d,stalls,stops,zebra)
    photo_tukaya.park(d,stalls,stops,zebra)
    photo_vahitova.park(d,stalls,stops,zebra)
    photo_jubilee.park(d,stalls,stops,zebra)
    photo_chaikovskogo.park(d,stalls,stops,zebra)
    agadullina.park(d,stalls)
    korchagina.park(stalls)
    import park_west
    park_west.park(d,stalls,stops,zebra)
    import yard_surfaces
    yard_surfaces.parking(d,stalls,stops,zebra)
    import upper_campus
    upper_campus.park(stalls)
    # A model is aligned to the grade below the axles. Check the actual
    # wheel supports on each side before reserving a position.
    before=len(stalls)
    stalls[:]=[p for p in stalls if court_grade.viable(d.height,p[0],p[1],atan2(-p[2],p[3]))]
    print('Parked cars omitted for grade',before-len(stalls))
    roadside_trees(d,roads,axes,buildings,signals,zebra,stops,stalls)
    import traffic_paths
    routes=traffic_paths.bake(d,signals,stops)
    data={'routes':routes,'lights':signals,'crossings':zebra,'stops':stops,'parked':stalls}
    print('Streets', {name:len(rows)for name,rows in data.items()},flush=True)
    (d.D/'transport.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
