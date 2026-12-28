"""Compile aligned Leninogorsk courtyard surveys for the walking sim.

Lengths in metres, angles from +X towards +Z. This pass runs after both
neighbourhoods are built. It masks the coarse street plan for grass, snow
and route planning. The detailed 1/6 metre field is paged around the eye.
"""
from pathlib import Path
from math import sin, cos, atan2, floor, ceil, pi
from collections import defaultdict, Counter
import json, struct, random, zlib
import cv2
import numpy as np
from PIL import Image
import shapely as sh
from shapely import Point, LineString, Polygon, STRtree, box

P=Path(__file__).parent
D=P.parent/'data'
SCALE=6
SPAN=48
PAD=2
TILE=SPAN*SCALE
N=TILE+2*PAD
TALL=(15.,19.,17.,14.,13.,7.,4.5,3.,9.2,2.64,10.96)
SWATCH={
    'grass': (0,0,0,255), 'gravel': (231,0,229,255),
    'walk': (0,255,0,255), 'sand': (0,0,255,255),
    'sport': (0,135,222,255), 'drive': (255,0,0,255),
    'parking': (255,0,0,255)}
EMPTY=Polygon()


def square(x,z,a,w,d):
    u=cos(a);v=sin(a)
    return Polygon([(x+i*u-j*v,z+i*v+j*u)
                    for i,j in [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]])


def load():
    known={}
    for path in sorted(P.glob('yards_*.json')):
        data=json.loads(path.read_bytes())
        for key,row in data.items():
            assert key not in known, (key,path)
            assert all(k in SWATCH for k in row.get('layers',{})), (path,key,list(row['layers']))
            assert all(len(q)==6 and q[4]>=0 and q[5]>=0 for q in row.get('items',[])),(path,key)
            assert len(row.get("boundary",[]))>=3 and row.get("refs"), (path,key)
            known[key]=row
    return known


def polygon(p):
    q=Polygon(p)
    return q if q.is_valid else q.buffer(0)


def union(p):
    return sh.union_all([q for q in p if not q.is_empty],grid_size=.003) if p else EMPTY


def pieces(shape):
    if shape.is_empty:return
    if isinstance(shape,Polygon):
        if shape.area>.008:yield shape
    else:
        for q in getattr(shape,"geoms",[]):yield from pieces(q)


def structure(b):
    x,z,w,d,a=b["rect"]
    return polygon(b["poly"]) if b.get("poly") else square(x,z,a,w,d)


def has(index,geom,d=.0):
    return bool(len(index.query(geom,predicate='dwithin',distance=d)))


def nearby(index,region):
    return index.geometries.take(index.query(region,predicate='intersects')).tolist()


def read_plots():
    return json.loads((D/'yards.json').read_bytes()) if (D/'yards.json').is_file() else {}


def front(row):
    x,z,a=row[1:4]
    return np.array([x,z]),np.array([-sin(a),cos(a)])


def footprint(item):
    key,x,z,a,w,d=item
    return square(x,z,a,max(.22,w),max(.22,d))


def draw(image,origin,geom,color):
    # Separate temporary stencil for polygons with holes, so that holes
    # retain the layers underneath rather than painting transparent black.
    def ring(poly):
        return np.rint(((np.asarray(poly.coords)-origin)*SCALE+PAD-.5)*16).astype('int32')
    for pg in pieces(geom):
        if not pg.interiors:
            cv2.fillPoly(image,[ring(pg.exterior)],color,shift=4)
        else:
            shape=[ring(p) for p in (pg.exterior,*pg.interiors)]
            mask=np.zeros(image.shape[:2],'uint8')
            cv2.fillPoly(mask,shape,255,shift=4)
            image[mask!=0]=color


class Layout:
    def __init__(self,key,data,roads):
        self.key=key
        self.raw=data
        self.bounds=polygon(data['boundary'])
        self.items=data.get('items',[])[:]
        self.slots=data.get('slots',[])[:]
        self.trees=data.get('trees',[])[:]
        self.layers={k:union([polygon(p) for p in data['layers'].get(k,[]) if len(p)>=3])for k in SWATCH}
        self.lines={k:data.get(k,[])[:]for k in ('fences','low_fences','mid_fences','hedges')}
        if key=='8587':self.osipenko()
        from photo_lermontova import yard
        self.layers=yard(key,self.layers)
        if key=='8679':
            import suvorova
            self.layers['drive']=self.layers['drive'].union(polygon(suvorova.MOUTH))
        protect=union(nearby(roads,self.bounds.buffer(7.5)))
        if not protect.is_empty:
            self.layers={k:q.difference(protect)for k,q in self.layers.items()}
        self.paved=union([self.layers["drive"],self.layers['parking'],self.layers['walk']])
        self.busy=union([q for k,q in self.layers.items()if k!='grass'])
        self.affected=union([self.busy,self.layers['grass']])
        self.reserved=union([footprint(item) for item in self.items]+[square(x,z,a,2.116,4.675) for x,z,a in self.slots]+
            [LineString(line).buffer(.14)for k,lines in self.lines.items()if k!='hedges'for line in lines if len(line)>1]+
            [Point(x-1.024*sin(a),z+1.024*cos(a)).buffer(.356)for kind,x,z,a,_,_ in self.items if kind=='bench'])
        self.rim=self.bounds.union(self.affected)
        sh.prepare(self.busy)
        sh.prepare(self.affected)
        sh.prepare(self.rim)

    def osipenko(self):
        # The 2020 plan assigns three yards and a circle of seats to the
        # empty middle. The aerial view and May 2026 photos instead show
        # one sand pad. Keep the specific photo model and its measured paths.
        left=square(-63.82,75.31,.752,132.,46.)
        right=square(38.19,104.22,2.326,121.,39.4)
        south=polygon([(-135,10),(-95,10),(-66,40),(-37,67),(-7,100),(7,85),
                       (48,56),(77,35),(91,48),(71,152),(-67,159)])
        clip=union([left,right]).intersection(south)
        self.layers={k:q.intersection(clip) for k,q in self.layers.items()}
        # Keep the drive that links the two five-storey blocks and parking
        # against the north side of the long brick frontage.
        self.layers['drive']=self.layers['drive'].union(LineString(
            [(-54.6,56.09),(-49.82,60.44),(-48.2,64.78),(-46.71,68.21)]).buffer(2.07))
        # A continuous run of nine bays on the plan blocks the doorway at
        # house 1. Leave a pedestrian route through to the carriageway.
        passage=square(-86.68,28.55,.742,3.83,8.9)
        self.slots=[row for row in self.slots if clip.covers(Point(*row[:2])) and
                    not square(*row,2.1,4.58).intersects(passage)]
        self.items=[row for row in self.items if row[0] in ('bench','lamp') and clip.covers(Point(*row[1:3]))]
        self.trees=[row for row in self.trees if clip.covers(Point(*row[:2]))]
        self.items+=[['utility',8.67,82.64,.73,10.72,5.3],['waste',-.37,75.76,-.829,4.67,1.66]]
        self.layers['walk']=self.layers['walk'].union(LineString(
            [(1.26,74.18),(6.09,78.37),(12.47,84.31),(22.91,94.08)]).buffer(.712))
        # Aerial view of the perpendicular bays in front of no. 4. The
        # service lane is in shadow on the image. Connect the bays to it.
        def at(along,offset):
            return (round(38.19+cos(2.326)*along-sin(2.326)*offset,3),
                    round(104.22+sin(2.326)*along+cos(2.326)*offset,3))
        strip=square(*at(2.16,14.53),2.326,21.82,10.31)
        self.layers['parking']=self.layers['parking'].union(strip)
        for along in (-6.77,-4.18,-1.59,1.0,6.18,8.77,11.36):
            self.slots.append([*at(along,16.843),2.326])
        # Stop the old lawn underneath the access apron from generating
        # extra kerbs *across* the path.
        self.layers['grass']=self.layers['grass'].difference(strip)
        self.layers['walk']=self.layers['walk'].union(LineString(
            [(22.91,94.08),at(3.59,18.3)]).buffer(.712))
        # The dark mesh enclosure round these shrubs is drawn in courtyard.gd.
        self.lines['hedges']+=[[[-3.61,41.91],[-.13,44.94],[4.63,46.21],[7.66,45.85]]]
        # All original 2020 items remain available in the source JSON.
        self.bounds=clip.intersection(self.bounds)

    def kerbs(self):
        # Kerbs border grass, not the joins between several adjoining masks.
        hard=self.paved
        if hard.is_empty or self.layers['grass'].is_empty:return []
        contact=hard.boundary.intersection(self.layers['grass'].buffer(.183)).difference(
            self.layers['sand'].buffer(.267))
        result=[]
        for part in sh.get_parts(sh.line_merge(contact)):
            if not isinstance(part,LineString) or part.length<.51:continue
            pts=np.array(part.simplify(.088).coords)
            for a,b in zip(pts,pts[1:]):
                if np.linalg.norm(b-a)>.313:result.append(np.r_[a,b].round(3).tolist())
        return result

def fields(layouts,root):
    tiles=defaultdict(list)
    for plan in layouts:
        for i,k in enumerate(SWATCH):
            for piece in pieces(plan.layers[k]):
                x,z,b,d=piece.bounds
                for a in range(floor((x-1)/SPAN),floor((b+1)/SPAN)+1):
                    for y in range(floor((z-1)/SPAN),floor((d+1)/SPAN)+1):
                        tiles[a,y].append((i,piece))
    primary=np.array(Image.open(root/'splat1.bin').convert("RGB"))
    outer=np.array(Image.open(root/'city_splat1.bin').convert("RGB"))
    coarse=[(primary,-1100,-1250,1),(outer,-3100,-1850,2)]
    entries=[]
    colors=list(SWATCH.values())
    for (u,v),features in sorted(tiles.items()):
        x=u*SPAN;z=v*SPAN
        pixels=np.zeros((N,N,4),'uint8')
        for idx,piece in sorted(features,key=lambda q:q[0]):
            draw(pixels,np.array([x,z]),piece,colors[idx])
        if not pixels[:,:,3].any():continue
        # Anti-alias only the final 16.7 cm wide edge, including the
        # two-pixel apron for bilinear sampling across cell boundaries.
        pixels=cv2.GaussianBlur(pixels,(3,3),.544)
        for surface,x0,z0,res in coarse:
            w=SPAN//res
            px=(x-x0)//res
            py=(z-z0)//res
            left=max(0,-px);right=min(w,surface.shape[1]-px)
            top=max(0,-py);bottom=min(w,surface.shape[0]-py)
            if right<=left or bottom<=top:continue
            chunk=surface[py+top:py+bottom,px+left:px+right]
            field=cv2.resize(pixels[PAD:-PAD,PAD:-PAD],(w,w),interpolation=cv2.INTER_AREA).astype(float)[top:bottom,left:right]
            flat=field[:,:,:3]
            # Athletic pads have their own treatment at ground level.
            grit=(field[:,:,2]>147)&(field[:,:,0]>147)
            flat[grit,0]=0
            gym=(field[:,:,2]>96)&(field[:,:,1]>56)
            flat[gym,1]=field[gym,3]
            flat[gym,2]=0
            coverage=field[:,:,3:]
            # Keep original surfaces outside the figure.
            base=chunk.astype('f')
            value=flat+base*(1.-coverage/255.)
            chunk[:]=value.round().clip(0,255).astype('uint8')
        entries.append((u,v,zlib.compress(pixels.tobytes(),4)))
    for path,surface in [('splat1',primary),('city_splat1',outer)]:
        Image.fromarray(surface).save(root/(path+'.bin'),'PNG',compress_level=4)
    dst=root/'grounds.bin'
    with dst.open('wb')as f:
        f.write(struct.pack('<4s2HI',b'YRD1',SPAN,SCALE,len(entries)))
        seek=12+12*len(entries)
        for ix,iy,raw in entries:
            f.write(struct.pack('<2h2I',ix,iy,seek,len(raw)))
            seek+=len(raw)
        for _,_,raw in entries:f.write(raw)
    print("Courtyard pages",len(entries),round(dst.stat().st_size/1e6,2),"MB")


def add_trees(plans,core,city,buildings,streets,root):
    # A TR row is x, trunk base elevation, z, species, scale and yaw.
    populations=[]
    heights_core=np.fromfile(root/'height.bin','<f')
    for path,g in [('trees',core),('city_trees',city)]:
        a=np.fromfile(root/(path+'.bin'),'<f').reshape(-1,6)
        height=np.fromfile(root/('height.bin'if path=='trees' else'city_h.bin'),'<f').reshape(g['nz'],g['nx'])
        keep=np.ones(len(a),bool)
        idx=STRtree(sh.points(a[:,0],a[:,2]))
        populations.append([path,g,a,height,keep,idx,[]])
    import photo_sadrieva_row
    rng=random.Random(938410)
    planted=[]
    seen=defaultdict(list)
    for plan in plans:
        near=plan.rim.buffer(3.2)
        reserved=plan.reserved.buffer(.43)
        blocked=plan.busy.buffer(.117)
        for _,_,_,_,retain,idx,_ in populations:
            uu=idx.query(near)
            pts=idx.geometries.take(uu)
            cut=sh.intersects(blocked,pts)|sh.intersects(reserved,pts)
            # Retain known vegetation where the plan does not inventory trees.
            if plan.trees:
                crowns=sh.union_all(sh.buffer(sh.points(np.array(plan.trees)[:,:2]),1.313))
                cut|=sh.intersects(crowns,pts)
            retain[uu[cut]]=False
        for x,z,h,k in plan.trees:
            if k not in (*range(11),10.5):raise ValueError((plan.key,k))
            if photo_sadrieva_row.replaced(x,z):continue  # the row of clipped birches
            p=Point(x,z)
            if blocked.covers(p) or reserved.covers(p) or has(streets,p,.32) or has(buildings,p,.652):continue
            cell=(floor(x),floor(z))
            if any((x-a)**2+(z-b)**2<.86 for u in (-1,0,1) for v in(-1,0,1)
                   for a,b in seen[cell[0]+u,cell[1]+v]):continue
            out=not(-1100<x<1500 and -1250<z<950)
            path,g,t,heights,kept,idx,new=populations[int(out)]
            u=(x-g['x0'])/g['step'];v=(z-g['z0'])/g['step']
            i,j=floor(u),floor(v)
            if i<0 or j<0 or i>=g['nx']-1 or j>=g['nz']-1:continue
            a=u-i;b=v-j
            y=(heights[j,i]*(1-a)+heights[j,i+1]*a)*(1-b)+(heights[j+1,i]*(1-a)+heights[j+1,i+1]*a)*b
            scale=min(1.63,max(.216,h/TALL[int(k)]))
            new.append([x,y-.122,z,k,scale,rng.uniform(0,pi*2)])
            seen[cell].append([x,z])
            planted.append(p)
    for path,g,t,_,kept,idx,new in populations:
        merged=np.vstack((t[kept],np.array(new,'<f').reshape(-1,6))).astype('<f')
        if path=='trees':
            # Last, so that every earlier trunk keeps its place in the list.
            import rotunda_walk
            merged=rotunda_walk.thicket(merged,g,heights_core)
            import hill_pad,park_west
            from scipy.ndimage import map_coordinates
            ground=lambda x,z:map_coordinates(heights_core.reshape(g['nz'],g['nx']),
                [[(z-g['z0'])/g['step']],[(x-g['x0'])/g['step']]],order=1)[0]
            merged=park_west.meadow(hill_pad.move(merged,ground),ground)
        print('Courtyard',path,'replaced',np.count_nonzero(~kept),'planted',len(new),'total',len(merged))
        merged.tofile(root/(path+'.bin'))
    return planted


def trim_poles(plans,core,city,root):
    # The road generator predates the surveys. A pole cannot follow the
    # centreline of a new exit or occupy the playing surface. Keep existing
    # street lights along the edge where they are still usable.
    banned=STRtree([g for p in plans for g in
        [p.layers[k] for k in ('drive','parking','sand','sport','gravel')]+[p.reserved]
        if not g.is_empty])
    for key,d in [('world',core),('city',city)]:
        before=len(d['lamps'])
        pts=sh.points(np.array(d['lamps'])[:,:2])
        bad=set(banned.query(pts,predicate='dwithin',distance=.214)[0].tolist())
        if not bad:continue
        d['lamps']=[a for i,a in enumerate(d['lamps'])if i not in bad]
        (root/(key+'.json')).write_text(json.dumps(d,ensure_ascii=False,separators=(',',':')),encoding='utf8')
        print(key,"pole conflicts removed",before-len(d['lamps']))


def prepare(root=D):
    core=json.loads((root/'world.json').read_bytes())
    city=json.loads((root/'city.json').read_bytes())
    outlines=STRtree([structure(b) for b in core['houses']+city['houses']])
    road_area=STRtree([LineString(r['p']).buffer(.5*r['w']+.114)for r in city['streets']if r['w']>3.7 and len(r['p'])>1])
    plans=[Layout(key,row,road_area)for key,row in load().items()]
    import photo_vahitova
    photo_vahitova.court(plans,core['houses'],LineString,polygon,union)
    trim_poles(plans,core,city,root)
    import north_side  # the measured carriageways win over the older yard plans
    lanes=union([Polygon(v.surface()).buffer(0) for v in north_side.STREETS])
    for plan in plans:
        if plan.bounds.intersects(lanes):plan.layers={k:g.difference(lanes) for k,g in plan.layers.items()}
    # The memorial square on the avenue only needs the surface field.
    from avenues import Square
    fields(plans+[Square()],root)
    known=[Point(float(s['x']),float(s['z']))for s in core['spots']+core['benches']]
    kept=STRtree(known)
    add_trees(plans,core,city,outlines,road_area,root)
    result={'anchors':{},'fences':[],'mid_fences':[],'low_fences':[],'hedges':[],'items':[],'slots':[],'kerbs':[],'ids':{}}
    counts=Counter()
    result['zones']=[]
    for plan in plans:
        result['zones'].extend(np.array(q.exterior.coords).round(3).tolist() for q in pieces(plan.bounds))
        used=[]
        for kind,x,z,a,w,d in plan.items:
            shape=square(x,z,a,max(.13,w-.127),max(.13,d-.127))
            if has(outlines,shape,.046)or has(road_area,shape,.032):
                counts['obstructed '+kind]+=1
                continue
            if kind=='bench' and has(kept,shape,.826):continue
            if kind=='bench':
                dx,dz=-sin(a),cos(a)
                for facing in (1,-1):
                    stand=Point(x+dx*1.024*facing,z+dz*1.024*facing)
                    if has(outlines,stand,.421)or any(g.distance(stand)<.307 for g in used):continue
                    if facing<0:a=round(a+pi,5)
                    break
                else:
                    counts['narrow bench']+=1
                    continue
            if any(g.intersection(shape).area>.12 for g in used if g.intersects(shape)):
                counts['near '+kind]+=1
                continue
            result['items'].append([kind,x,z,a,w,d,plan.key])
            used.append(shape)
        for slot in plan.slots:result['slots'].append([*slot,plan.key])
        for kind,lines in plan.lines.items():result[kind]+=lines
        result['kerbs']+=plan.kerbs()
        for eid in plan.raw.get('anchors',[]):result['anchors'][str(eid)]=plan.key
        result['ids'][plan.key]=[len(result['items']),len(result['slots'])]
    print('Fittings',dict(Counter(q[0] for q in result['items'])),'skipped',dict(counts))
    # No hedge on the open bank of Mendeleeva in 2025.
    result['hedges']=[h for h in result['hedges'] if not north_side.open_bank(*h[0])]
    from photo_krupskaya import open_beds
    open_beds(result)
    import suvorova
    result['kerbs']=suvorova.kerbs(result['kerbs'])
    (root/'yards.json').write_text(json.dumps(result,ensure_ascii=False,separators=(',',':')),encoding='utf8')
    return result

def parking(d,stalls,stops,zebras):
    inventory=read_plots()
    if not inventory:return
    # Retire default or guessed parking whenever the surveyed courtyard
    # has its own layout. Photo positions for Osipenko are a separate set.
    zone=STRtree([polygon(q)for q in inventory.get('zones',[])])
    before=len(stalls)
    stalls[:]=[row for row in stalls if not has(zone,Point(*row[:2]))]
    print('Removed obsolete parking',before-len(stalls))
    buildings=STRtree([structure(b)for b in d.core['houses']+d.city['houses']])
    roads=STRtree([LineString(r['p']).buffer(.5*r['w']+.11) for r in d.city['streets']if r['w']>3.7 and len(r['p'])>1])
    trees=[np.fromfile(D/(s+'.bin'),'<f').reshape(-1,6)for s in ('trees','city_trees')]
    trees=STRtree(sh.points(np.concatenate([t[:,[0,2]]for t in trees])))
    furniture=STRtree([footprint(q[:6]) for q in inventory['items']]+
        [Point(x-1.024*sin(a),z+1.024*cos(a)).buffer(.433)
            for name,x,z,a,*_ in inventory['items'] if name=='bench']+
        [LineString(p) for key in ('low_fences','mid_fences','fences','hedges')for p in inventory[key]if len(p)>1]+
        [Point(*a[:2])for a in d.core['lamps']+d.city['lamps']]+[
        square(*q[:2],atan2(-q[2],q[3]),1.92,4.55)for q in stalls+d.core['osipenko']['parking']]+
        [Point(s['x'],s['z']).buffer(.916)for s in d.core['benches']+d.core['spots']])
    rng=random.Random(1491)
    occupied=defaultdict(list)
    count=0
    by_yard=Counter()
    for x,z,a,k in inventory['slots']:
        if rng.random()>(.842 if k=='8587' else .526):continue
        car=square(x,z,a,1.947,4.596)
        if has(furniture,car,.328)or has(buildings,car,1.41)or has(roads,car,.25)or has(trees,car,.225):continue
        i,j=floor(x/8),floor(z/8)
        if any(car.distance(p)<.18 for u in (-1,0,1)for v in (-1,0,1)for p in occupied[i+u,j+v]):continue
        occupied[i,j].append(car)
        if rng.random()<.54:a+=pi
        stalls.append([x,z,round(-sin(a),5),round(cos(a),5)])
        count+=1
        by_yard[k]+=1
    print("Courtyard cars",count,"of",len(inventory['slots']),"in",len(by_yard),"sites")
    summary=D.parent/'build'/'yard_parking.json'
    if summary.parent.exists():summary.write_text(json.dumps(dict(by_yard),sort_keys=True),encoding='utf8')


if __name__=="__main__":
    prepare()
