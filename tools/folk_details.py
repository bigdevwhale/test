"""Close and medium distance geometry attached to the PED4 skeleton."""
import math
import numpy as np
from scipy.spatial import cKDTree

SKIN, HAIR, TOP, SECOND, LEGS, SHOES, EXTRA, INNER, TRIM, EYE, METAL, LEATHER = range(12)
LASH, FRAME, ACCENT, CANVAS = 12, 13, 14, 15


def unit(a):
    return a/np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1.e-10)


def at(mat, point):
    return mat[:,:3]@point+mat[:,3]


def joint(poses, bone, parent=None):
    # All rows except the last (metadata) transform the same hinge from
    # either adjoining bone. Use the complete motion, including bent arms.
    parent=bone-1 if parent is None else parent
    equations=(poses[:-1,bone]-poses[:-1,parent]).reshape(-1,4).astype(float)
    pivot,_,rank,_=np.linalg.lstsq(equations[:,:3],-equations[:,3],rcond=None)
    if rank!=3:
        raise ValueError(f'Cannot reconstruct bone {bone}')
    return pivot


def pose_vertices(mesh, pose):
    m=(mesh.weight[...,None,None]/255*pose[mesh.joint]).sum(1)
    return (m[:,:,:3]@mesh.xyz[:,:,None])[:,:,0]+m[:,:,3]


def rotation_x(a):
    c,s=math.cos(a),math.sin(a)
    return np.array([[1.,0.,0.],[0.,c,-s],[0.,s,c]])


def swing(a, b):
    """Shortest rotation between the old and new axes of a seated leg."""
    x,y=unit(a),unit(b)
    i,j,k=np.cross(x,y)
    cross=np.array([[0.,-k,j],[k,0.,-i],[-j,i,0.]])
    return np.eye(3)+cross+cross@cross/(1.+x@y)


def shoe_vertices(mesh, side):
    # Both trainers and insulated boots can use different hem and heel heights.
    return (mesh.xyz[:,0]*side>.0)&(mesh.xyz[:,1]<.108)


def feet(mesh, poses):
    """Fit the bend of each adult's leg to the actual sole and bench height."""
    sitting=poses[82:99]
    for side, thigh in ((1,9),(-1,17)):
        hip=joint(poses,thigh,0)
        knee=joint(poses,thigh+1)
        ankle=joint(poses,thigh+2)
        start=sitting[0]
        sole=pose_vertices(mesh,start)[shoe_vertices(mesh,side)]
        old=at(start[thigh+2],ankle)
        gap=sole[:,1].min()
        # A shorter shin naturally plants the toe first. Preserve most of
        # the seated thigh height so the cloth stays above the front slat.
        tip=rotation_x(np.clip((gap-.016)/.153,.0,.326))
        floor=((sole-old)@tip.T)[:,1].min()+old[1]
        lower=np.array([.0,.001-floor,.0])
        for frame in sitting:
            h=at(frame[thigh],hip)
            k=at(frame[thigh+1],knee)
            a=at(frame[thigh+2],ankle)
            target=a+lower
            axis=unit(target-h)
            reach=np.linalg.norm(target-h)
            first=np.linalg.norm(k-h)
            second=np.linalg.norm(a-k)
            along=(first*first-second*second+reach*reach)/(2.*reach)
            pole=unit((k-h)-axis*((k-h)@axis))
            joint_at=h+axis*along+pole*math.sqrt(max(.0,first*first-along*along))
            rotations=(swing(k-h,joint_at-h),swing(a-k,target-joint_at),tip,tip)
            # Pin the start of each segment to the end of the previous one.
            # Toe and foot move together so the sole keeps its curvature.
            for index,(before,after,turn) in enumerate(zip((h,k,a,a),(h,joint_at,target,target),rotations)):
                row=frame[thigh+index]
                row[:,:3]=turn@row[:,:3]
                row[:,3]=after+turn@(row[:,3]-before)


def lap(mesh, poses):
    """Rest the palm on the actual knee or skirt for each body and outfit."""
    sitting = poses[82:99]
    frame = sitting[0]
    p = pose_vertices(mesh, frame)
    body = ~np.isin(mesh.joint[:,0], (5,6,7,8,13,14,15,16))
    lap = body & (p[:,2]>.119) & (p[:,1]>.480) & (p[:,1]<.76) & (abs(p[:,0])<.207)
    if not lap.any():
        return
    surface = p[lap]
    tree = cKDTree(surface[:,[0,2]])
    for b in (7,15):
        palm = (mesh.joint[:,0]==b+1) & (mesh.weight[:,0]>195)
        hand = p[palm]
        if len(hand)==0:
            continue
        d, idx = tree.query(hand[:,[0,2]],k=4)
        offsets = np.where(d < .037, surface[idx,1]-hand[:,1,None], -.2)
        lift = float(np.clip(np.quantile(offsets.max(1),.967)+.003, -.019, .112))
        if abs(lift) < .001:
            continue
        elbow, wrist = joint(poses,b), joint(poses,b+1)
        e, h = at(frame[b],elbow), at(frame[b],wrist)
        dy,dz = (h-e)[1:]
        angle = math.atan2(dy,dz)-math.asin(np.clip((dy+lift)/math.hypot(dy,dz),-.99,.99))
        turn = rotation_x(angle)
        for row in sitting:
            pin = at(row[b],elbow)
            row[b,:,:3] = turn@row[b,:,:3]
            row[b,:,3] = pin-row[b,:,:3]@elbow
            # Keep the wrist relaxed rather than rotating the fingertips up.
            row[b+1,:,3] = at(row[b],wrist)-row[b+1,:,:3]@wrist


class Trim:
    """Append small solid details to the existing surface and its draw call."""
    def __init__(self, mesh):
        self.base = mesh
        self.parts = []
        self.count=len(mesh.xyz)

    def put(self, xyz, normal, tri, slot, bone, uv=None, shade=236):
        m=len(xyz)
        joint=np.zeros((m,4),'u1')
        weight=np.zeros((m,4),'u1')
        joint[:,0]=bone
        weight[:,0]=255
        data=np.zeros((m,4),'u1')
        data[:,0]=shade
        mat=np.tile(np.array([-1.,slot],'<f4'),(m,1))
        if slot==LASH:
            mat[:,0]=0.
        if uv is None:
            uv=np.zeros((m,2))
        arrays=[np.asarray(x,'<f4') for x in (xyz,normal,uv,mat)]
        self.parts.append((*arrays,joint,weight,data,np.asarray(tri,'<i4')+self.count))
        self.count+=m

    def append(self, item):
        item.tri+=self.count
        self.parts.append(tuple(vars(item).values()))
        self.count+=len(item.xyz)

    def tube(self, path, width, slot, bone=4, normal=(0.,0.,1.), count=5, loop=False):
        path=np.array(path,dtype=float)
        tangent=np.roll(path,-1,0)-np.roll(path,1,0)
        if not loop:
            tangent[0]=path[1]-path[0]
            tangent[-1]=path[-1]-path[-2]
        tangent=unit(tangent)
        x=unit(np.cross(tangent,normal))
        y=np.cross(tangent,x)
        a=np.arange(count)*math.tau/count
        n=(x[:,None,:]*np.cos(a)[None,:,None]+y[:,None,:]*np.sin(a)[None,:,None])
        v=path[:,None,:]+n*np.broadcast_to(width,(len(path),))[:,None,None]
        base=np.arange(len(path)*count).reshape(-1,count)
        nxt=np.roll(base,-1,axis=1)
        quads=np.stack((base,nxt,np.roll(nxt,-1,0),np.roll(base,-1,0)),2)
        if not loop:
            quads=quads[:-1]
        tri=quads.reshape(-1,4)[:,[[0,2,1],[0,3,2]]].reshape(-1,3)
        uv=np.stack((np.repeat(np.linspace(0,1,len(path)),count),
                     np.tile(np.arange(count)/count,len(path))),1)
        self.put(v.reshape(-1,3),n.reshape(-1,3),tri,slot,bone,uv)

    def flush(self):
        if self.parts:
            for n,pieces in zip(vars(self.base),zip(*self.parts)):
                setattr(self.base,n,np.concatenate([getattr(self.base,n),*pieces]))


def eyes(mesh):
    q = mesh.xyz[mesh.slot==EYE].astype(float)
    return np.array([0.,q[:,1].mean(),q[:,2].mean()]),np.mean(abs(q[:,0]))


def lashes(trim, kind, longer):
    """Tapered tufts, with the UV of their roots for the eyelid animation."""
    a=trim.base
    e,span=eyes(a)
    rng=np.random.default_rng(5380+kind)
    for side in (-1,1):
        inside=(a.slot==SKIN)&(a.uv[:,0]>.284)&(a.uv[:,0]<.306)
        inside&=(a.xyz[:,0]*side>.011)&(a.xyz[:,0]*side<.062)&(a.xyz[:,2]>e[2]-.019)
        verts=a.xyz[inside]
        uv=a.uv[inside]
        if len(verts)<3:
            continue
        n=22 if longer else 17
        u=(np.arange(n)+rng.uniform(.23,.77,n))/n
        t=np.stack((.2982-.005*np.sin(np.pi*u)-.0018*u,.49962-side*(.034+.0265*u)),1)
        d,i=cKDTree(uv).query(t,k=3)
        w=1./(d+.00013)**2
        w/=w.sum(1,keepdims=True)
        root=(w[:,:,None]*verts[i]).sum(1)
        root[:,2]+=.00024
        length=rng.uniform(.8,1.14,n)*(.0055 if longer else .00375)*span/.033
        length*=.48+.52*np.sin(np.pi*u*.83)
        end=root+np.stack((side*(u*.87-.11),.25+.22*u+rng.uniform(-.12,.12,n),
                           .85-.28*u),1)*length[:,None]
        wing=np.array([.00031,0.,0.])
        p=np.stack((root-wing,root+wing,end),1).reshape(-1,3)
        normals=np.tile((0.,.77,.638), (len(p),1))
        trim.put(p,normals,np.arange(len(p)).reshape(-1,3),LASH,4,np.repeat(t,3,axis=0),161)


def barrette(trim, eye, detail):
    """Enamel clip at the side of the crown, anchored just inside the hair."""
    centre, width = eye
    scale = width/.033
    normal = unit(np.array([.751,.234,.617]))
    axis = unit(np.array([.637,-.083,-.772]))
    up = unit(np.cross(normal,axis))
    # The crown recedes towards the ear. Offset the enamel and sink each
    # tip of the clip into the measured surface of its hair layer.
    pin = np.array([.069,.072,-.013])+.009*axis-(.0063 if detail else .0045)*normal
    def point(x, y, depth):
        curve = 9.*x*x+.132*x
        return centre+scale*(pin+x*axis+y*up+(depth-curve)*normal)
    for sign in (-1,1):
        rail = [point(x,sign*.0022,.0024-.0032*(x/.016)**4) for x in np.linspace(-.015,.017,7)]
        trim.tube(rail,.00139*scale,METAL,normal=normal,count=4)
    for i in range(5):
        phase = i*math.tau/5.
        points = []
        for angle in np.linspace(0,math.tau,7 if detail else 11):
            a = .0046*(1.-math.cos(angle))
            b = .00235*math.sin(angle)
            points.append(point(a*math.cos(phase)-b*math.sin(phase),
                                a*math.sin(phase)+b*math.cos(phase),.0062))
        trim.tube(points,.00167*scale,ACCENT,normal=normal,count=4)
    trim.tube([point(0.,0.,d) for d in (.001,.006,.009,.01)],
              np.array([.002,.003,.002,.0002])*scale,METAL,count=7)


def glasses(trim, kind, detail):
    centre,span=eyes(trim.base)
    # Acetate, panto and thin metal profiles share only their attachment.
    power,height,radius,slot = {
        14:(.65,.016,.00136,FRAME), 15:(.76,.020,.00183,FRAME),
        19:(.72,.0168,.00139,FRAME),21:(.91,.018,.00108,METAL)
    }[kind]
    scale=span/.033
    count, sides=(28,5) if detail==0 else (14,3)
    z=.020
    def make(x,y,depth):
        return centre+np.stack(np.broadcast_arrays(x,y,depth),axis=-1)*scale
    def curve(t):
        return np.sign(t)*np.abs(t)**power
    a=np.arange(count)*math.tau/count
    x=.034+.0255*curve(np.cos(a))
    y=height*curve(np.sin(a))-.002+(.002 if kind==19 else .0)*np.cos(a)
    along=make(x,y,z-.007*np.cos(a))
    for side in (-1,1):
        trim.tube(along*[side,1.,1.],radius*scale,slot,count=sides,loop=True)
        # Temples pass above the ears and curve down behind them.
        arm=np.array([[.058,.003,.014],[.067,.003,.012],[.074,.003,.005],
                      [.077,.006,-.023],[.080,.010,-.065],[.081,.006,-.094],
                      [.082,-.008,-.111],[.080,-.024,-.115]])
        trim.tube(centre+arm*[scale*side,scale,scale],radius*scale,slot,
                  normal=(0.,1.,0.),count=sides)
    m=np.linspace(-1,1,8)
    trim.tube(make(.009*m,.005-.006*m*m,.026+.002*(1.-m*m)),radius*scale,
              slot,count=sides)


def band(trim, poses):
    """An oval strap on the left forearm, just above the wrist bone."""
    wrist=joint(poses,8)
    elbow=joint(poses,7)
    up=unit(elbow-wrist)
    forward=unit(np.cross((1.,0.,0.),up))
    outward=np.cross(up,forward)
    centre=wrist+(elbow-wrist)*.117
    ring=np.linspace(0,math.tau,22,endpoint=False)
    skin=trim.base.xyz[(trim.base.joint[:,0]==7)&(trim.base.slot==SKIN)]
    if not len(skin):
        return
    near=skin[np.abs((skin-centre)@up)<.036]
    if len(near)<4:
        return
    ext=(near-centre)@np.column_stack((outward,forward))
    radius=np.clip(np.ptp(ext,axis=0)*.5,.018,.046)
    centre+=outward*ext[:,0].mean()*.42+forward*ext[:,1].mean()*.42
    path=centre+np.cos(ring)[:,None]*radius[0]*outward+np.sin(ring)[:,None]*radius[1]*forward
    trim.tube(path,.0071,FRAME,7,up,6,True)
    watch=centre+outward*(radius[0]+.007)
    face=watch+.0173*(np.cos(ring)[:,None]*up+np.sin(ring)[:,None]*forward)
    trim.tube(face,.0022,METAL,7,outward,4,True)
    disc=np.vstack((watch,face))+.001*outward
    idx=np.arange(len(face))+1
    tri=np.column_stack((idx*0,np.roll(idx,-1),idx))
    trim.put(disc,np.tile(outward,(len(disc),1)),tri,FRAME,7,shade=132)



def subset(mesh, keep):
    tri=mesh.tri[keep[mesh.tri].all(1)]
    active, remap=np.unique(tri,return_inverse=True)
    return type(mesh)(*(a[active].copy() for a in list(vars(mesh).values())[:-1]),
                      remap.reshape(-1,3).astype('<i4'))


def carry(trim, src, dest_height, donor_height, backpack):
    """Refit an existing bag, weighting the strap against its new owner."""
    source=np.isin(src.slot,(INNER,TRIM)) if backpack else src.slot==INNER
    accessory=subset(src,source)
    if not len(accessory.xyz):
        return
    g=accessory.xyz
    g*=dest_height/donor_height
    # Keep pack breadth close to that of the torso and put a messenger bag
    # just behind the wrist rather than letting it swing through the fingers.
    ratio=.935 if backpack else 1.095
    g[:,0]*=ratio
    if backpack:
        g[:,2]+=.002
    else:
        hip=np.clip((.615-g[:,1]/dest_height)*8.,0.,1.)
        for part in parts(accessory,INNER):
            if np.ptp(g[part,1])<.20:
                hip[part]=.77
        g[:,2]-=hip*.118
        g[:,0]+=hip*.014
    trim.append(accessory)


def parts(m, slot):
    """Separate strap and bag, also after a UV seam or a simplification."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    active=m.slot==slot
    faces=m.tri[active[m.tri].all(1)]
    if not len(faces):
        return []
    ids,inv=np.unique(faces,return_inverse=True)
    _,common=np.unique(m.xyz[ids].round(5),axis=0,return_inverse=True)
    t=common[inv.reshape(faces.shape)]
    edges=coo_matrix((np.ones(t.size),(t.ravel(),np.roll(t,1,1).ravel())))
    n,labels=connected_components(edges,directed=False)
    return [ids[labels[common]==i] for i in range(n)]


def elastic(m, indices, amount):
    """Fade an attachment to the bag's bone over the first few band segments."""
    joints=m.joint[indices]
    w=m.weight[indices].astype(float)
    w*=1.-amount[:,None]
    which=np.where((joints==0).any(1),(joints==0).argmax(1),w.argmin(1))
    row=np.arange(len(indices))
    joints[row,which]=0
    w[row,which]+=255.-w.sum(1)
    w=np.rint(w)
    w[row,w.argmax(1)]+=255.-w.sum(1)
    order=np.argsort(-w,axis=1)
    m.joint[indices]=np.take_along_axis(joints,order,axis=1)
    m.weight[indices]=np.take_along_axis(w,order,axis=1)


def refit_straps(m, kind, season, detail):
    """Stitch straps to the hip bag or rucksack in the wearer's rest pose."""
    def ramp(v,a,b):
        s=np.clip((v-a)/(b-a),0.,1.)
        return s*s*(3.-2.*s)
    if kind in (22,23):
        if season>0 and kind==22:
            return
        for ids in parts(m,TRIM):
            p=m.xyz[ids]
            if np.ptp(p[:,0])<.047 or np.ptp(p[:,1])<.31:
                continue
            t=m.uv[ids,1]
            side=np.sign(p[:,0])
            front=ramp(t,.48,.71)*ramp(t,1.30,1.)
            shoulder=np.exp(-((t-.427)/.197)**2)
            below=ramp(t,1.51,1.835)
            above=ramp(t,.247,.0)
            p[:,0]-=side*(.026*below+.014*above)
            p[:,1]+=.024*below-.021*above-.006*shoulder
            p[:,2]+=-.051*below-.041*above
            p[:,2]-=np.exp(-((t-.269)/.165)**2)*(.016 if kind==22 else .009)
            if kind==22:
                # The donor's chest and shoulders are deeper. Seat the padded
                # webbing on the new shirt without narrowing its cross-section.
                stops=(.41,.515,.605,.71,.83,.956,1.08,1.19,1.30,1.42,1.58)
                p[:,0]-=.001*side*np.interp(t,stops,(0,3,2,1,1,4,8,12,15,12,0))
                p[:,1]-=.001*np.interp(t,stops,(0,17,15,8,4,2,0,0,0,0,0))
                p[:,2]-=.001*np.interp(t,stops,(0,8,12,11,18,14,17,26,22,10,0))+.015*front
                if detail:
                    # At lower LODs each strap spans a longer chord across
                    # the chest. Allow a little clearance at the fullest point.
                    p[:,2]+=.018*ramp(t,.72,.90)*ramp(t,1.31,1.06)
            if m.mat[ids[0],0]>-1.5:
                m.shade[ids,1]=11
            # Keep each band's cross section, round the path at the collar.
            signed=side*.105
            p[:,0]+=(signed-p[:,0])*(.15*shoulder)
            p[:,0]-=.009*side*np.exp(-((t-.403)/.049)**2)
            m.xyz[ids]=p
        return
    if season and kind not in (5,7,19):
        return
    items=parts(m,INNER)
    bags=[v for v in items if np.ptp(m.xyz[v,0])<.10 and .111<np.ptp(m.xyz[v,1])<.20]
    straps=[v for v in items if np.ptp(m.xyz[v,1])>.30]
    if not bags or not straps:
        return
    bag=m.xyz[max(bags,key=len)]
    ids=max(straps,key=len)
    p=m.xyz[ids]
    centre=(bag.min(0)+bag.max(0))*.5
    centre[1]=bag[:,1].max()-.016
    u=m.uv[ids,1]
    if detail==2:
        # Simplification may discard both original end points.
        u-=u.min()
    u/=max(.1,u.max())
    shoulder=np.exp(-((u-.505)/.102)**2)
    if kind==16:
        p[:,1]+=.032*shoulder
        # Fit the deeper torso and wider hip of this particular wearer.
        p[:,2]+=.036*np.exp(-((u-.414)/.134)**2)-.020*np.exp(-((u-.655)/.120)**2)
        p[:,2]+=.061*np.exp(-((u-.172)/.151)**2)-.024*np.exp(-((u-.837)/.093)**2)
    else:
        p[:,1]+=.006*shoulder
    for v, sign in ((u,1.),(1.-u,-1.)):
        anchor=centre+[.0,.0,sign*.044]
        delta=anchor-p[v<.016].mean(0)
        blend=ramp(v,.128,.004)
        p+=delta*blend[:,None]
        elastic(m,ids[blend>0.],blend[blend>0.])
    m.xyz[ids]=p


def cap(trim, src, donor_eye, eye):
    item=subset(src,src.slot==INNER)
    item.xyz[:]=(item.xyz-donor_eye[0])*(eye[1]/donor_eye[1])*[1.016,1.,1.021]+eye[0]
    item.xyz[:,1]+=.004
    trim.append(item)


def temple(skin,hair,eye):
    """Keep the original scalp just inside the shorter brushed haircuts."""
    centre,span=eye
    x,y,z=((skin.xyz-centre)*(.033/span)).T
    take=(skin.slot==SKIN)&(np.abs(x)>.037)&(y>.029)&(z<-.011)&(skin.shade[:,1]>.33*255.)
    if not take.any() or len(hair.xyz)<6:
        return
    p=skin.xyz[take]
    dist,j=cKDTree(hair.xyz).query(p,k=6)
    along=((p[:,None]-hair.xyz[j])*hair.normal[j]).sum(2)
    amount=np.clip(np.median(along,axis=1)+.0045,.0,.0073)
    amount*=np.clip((.026-dist[:,0])/.009,.0,1.)
    skin.xyz[take]-=skin.normal[take]*amount[:,None]


def crown(trim, hair, eye):
    """Short under-hair fills the part line under the translucent strands."""
    mesh=trim.base
    centre, width=eye
    x,y,z=((mesh.xyz-centre)*(.033/width)).T
    skin=(mesh.slot==SKIN)&(y>.091)&(abs(x)<.062)&(z>-.149)
    cap=subset(mesh,skin)
    if not len(cap.xyz):
        return
    d,i=cKDTree(hair.xyz).query(cap.xyz,k=6)
    along=(cap.normal[:,None,:]*(hair.xyz[i]-cap.xyz[:,None,:])).sum(2)
    spread=np.maximum(.0,np.median(along,axis=1)-.002)
    centre_y=(cap.xyz[:,1]-centre[1])*(.033/width)
    spread*=np.clip((centre_y-.091)/.015,.0,1.)
    cap.xyz+=cap.normal*(np.clip(spread,.00046,.020)[:,None])
    cap.mat[:]=[-1.,HAIR]
    cap.shade[:]=[255,0,0,0]
    trim.append(cap)


def palm_gaps(mesh):
    # The source hides some skin under garments. Keep the sleeve openings
    # at each wrist. Seal only single loops lying entirely on one hand.
    skin = np.isin(mesh.slot,(SKIN,TRIM))&np.isin(mesh.joint[:,0],(8,16))
    if not skin.any():
        return
    triangles = mesh.tri[skin[mesh.tri].any(axis=1)]
    active,indices = np.unique(triangles,return_inverse=True)
    _,rep,weld = np.unique(np.rint(mesh.xyz[active]*1.e5).astype(np.int32),axis=0,
                           return_index=True,return_inverse=True)
    canonical = active[rep[weld]]
    ids = canonical[indices.reshape(-1,3)]
    edges = np.vstack((ids[:,[0,1]],ids[:,[1,2]],ids[:,[2,0]]))
    _,first,count = np.unique(np.sort(edges,axis=1),axis=0,return_index=True,return_counts=True)
    open_edges = edges[first[count==1]]
    # Reverse the existing boundary, maintaining Godot's clockwise winding.
    # Two missing patches can share a vertex. Follow each shortest cycle
    # separately so closing one does not erase the other's starting edge.
    from collections import deque
    following = {}
    for a,b in open_edges[skin[open_edges].all(1)]:
        if mesh.joint[a,0]==mesh.joint[b,0]:
            following.setdefault(b,set()).add(a)
    for start in sorted(following):
        if not following[start]:
            continue
        while following[start]:
            first = min(following[start])
            following[start].remove(first)
            queue = deque([[start,first]])
            seen = {start,first}
            ring = []
            while queue:
                path = queue.popleft()
                for nxt in sorted(following.get(path[-1],())):
                    if nxt==start:
                        ring=path
                        queue.clear()
                        break
                    if nxt not in seen and len(path)<17:
                        seen.add(nxt)
                        queue.append(path+[nxt])
            if len(ring)<3:
                continue
            for u,v in zip(ring[1:],ring[2:]+[start]):
                following[u].remove(v)
            yield from palm_chart(mesh,ring,active,canonical)


def palm_chart(mesh,ring,active,canonical):
    points = mesh.xyz[ring]
    if np.linalg.norm(np.ptp(points,axis=0))>.072:
        return
    # At a UV seam use the copy on the nearest continuous skin island.
    ring = np.asarray(ring)
    if mesh.mat[ring[0],0]>=0. and np.ptp(mesh.uv[ring],axis=0).max()>.076:
        options=[active[canonical==i] for i in ring]
        def chart(uv):
            return np.array([pool[np.argmin(np.linalg.norm(mesh.uv[pool]-uv,axis=1))]
                             for pool in options])
        ring = min((chart(uv) for uv in mesh.uv[np.concatenate(options)]),
                   key=lambda ids:np.ptp(mesh.uv[ids],axis=0).max())
    yield ring


def seal_palms(mesh):
    additions=[]
    for ring in palm_gaps(mesh):
        # A polygon on the back of a hand may be concave. Choose a set of
        # well-shaped triangles with the same orientation as the boundary.
        if mesh.mat[ring[0],0]>=0. and np.ptp(mesh.uv[ring],axis=0).max()>.076:
            continue
        p=mesh.xyz[ring].astype(float)
        p-=p.mean(0)
        axis=np.cross(p,np.roll(p,1,axis=0)).sum(0)
        span=np.linalg.norm(axis)
        if span<1.e-9:
            continue
        axis/=span
        n=len(ring)
        cost=np.full((n,n),np.inf)
        faces={}
        for i in range(n-1):
            cost[i,i+1]=0.
            faces[i,i+1]=[]
        for count in range(2,n):
            for i in range(n-count):
                j=i+count
                for k in range(i+1,j):
                    u,v=p[k]-p[i],p[j]-p[i]
                    area=np.cross(v,u)@axis
                    if area<=1.e-10:
                        continue
                    quality=(u@u+v@v+(v-u)@(v-u))/area
                    score=cost[i,k]+cost[k,j]+quality
                    if score<cost[i,j]:
                        cost[i,j]=score
                        faces[i,j]=faces[i,k]+faces[k,j]+[[ring[i],ring[k],ring[j]]]
        additions.extend(faces.get((0,n-1),[]))
    if additions:
        mesh.tri=np.vstack((mesh.tri,np.asarray(additions,dtype='<i4')))


def features(cast, src, kind, base, season, detail, height):
    if detail==2:
        return
    trim=Trim(cast.figures[season][kind][detail][0])
    surfaces=cast.figures[season][kind][detail]
    if len(surfaces)>1 and season<2 and kind in (11,13):
        temple(trim.base,surfaces[1],eyes(cast.figures[season][kind][0][0]))
    if len(surfaces)>1 and season<2 and base in (5,6,7,8,10,13):
        crown(trim,surfaces[1],eyes(cast.figures[season][kind][0][0]))
    if detail==0:
        lashes(trim,kind,kind in (5,6,7,8,17,18,19,20,22))
        if season==0 and kind in (0,11,15,17,20):
            band(trim,cast.poses[season,kind])
    if kind in (14,15,19,21):
        glasses(trim,kind,detail)
    if kind==25 and season==0:
        barrette(trim,eyes(cast.figures[season][kind][0][0]),detail)
    if kind==26 and season==0:
        donor=src.figures[season][4]
        cap(trim,donor[detail][0],eyes(donor[0][0]),eyes(cast.figures[season][kind][0][0]))
    if kind==22 and season==0:
        carry(trim,src.figures[0][11][detail][0],height,src.height[11],True)
    if kind==16 and season==0:
        carry(trim,src.figures[0][5][detail][0],height,src.height[5],False)
    trim.flush()
    if season<2 and kind in (5,7,10,16,19,21,22,23):
        refit_straps(trim.base,kind,season,detail)

