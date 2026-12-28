"""Far-distance shell for PED4, sampled from each near figure in bind space.

The original mesh budget leaves triangles *inside* the mouth and eyelids.
At a distance these surfaces make dark flickering holes. Replace the head
with actual horizontal sections of the same skull and a continuous face.
"""
import numpy as np
from scipy.spatial import ConvexHull, cKDTree
if __package__:
    from . import folk_details as geo
else:
    import folk_details as geo

SKIN, HAIR, TOP, SECOND, LEGS, SHOES, EXTRA, INNER, TRIM = range(9)


def section(edges,y,directions):
    """Intersect the mesh with a plane, then trace the skin from inside."""
    a,b=edges[:,0],edges[:,1]
    sel=(a[:,1]<=y)&(b[:,1]>y)
    a,b=a[sel],b[sel]
    points=a+(b-a)*((y-a[:,1])/(b[:,1]-a[:,1]))[:,None]
    profile=points[:,[0,2]]
    hull=ConvexHull(profile)
    normal=hull.equations[:,:2]
    offset=hull.equations[:,2]
    origin=np.array([.0,.48*profile[:,1].min()+.52*profile[:,1].max()])
    if (normal@origin+offset>=0.).any():
        origin=profile[hull.vertices].mean(0)
    # Distance along each ray until it meets a supporting line of the hull.
    reach=-(offset+normal@origin)[:,None]/np.maximum(normal@directions.T,1.e-7)
    return origin+directions*reach.min(0)[:,None]


def strip(rings):
    lower,upper=rings[:-1],rings[1:]
    quad=np.stack((lower,upper,np.roll(upper,-1,1),np.roll(lower,-1,1)),axis=2)
    return quad.reshape(-1,4)[:,[[0,1,2],[0,2,3]]].reshape(-1,3)


def face(mesh,reference,remove,flat_cap=False):
    centre,span=geo.eyes(reference)
    scale=span/.033
    q=(reference.xyz-centre)/scale
    x,y,z=q.T
    chosen=(reference.slot==SKIN)&(y>-.255)&(abs(x)<.145)
    faces=reference.tri[chosen[reference.tri].all(1)]
    pairs=np.column_stack((faces.ravel(),np.roll(faces,1,1).ravel()))
    edges=q[pairs]
    edges=edges[edges[:,1,1]>edges[:,0,1]]
    crown=float(y[chosen].max())
    if flat_cap:
        crown=min(crown,.062)
    cap=crown<.085
    levels=[-.107,-.072,-.037,-.004,.021]
    if cap:
        levels.append(max(.027,crown-.006))
    else:
        levels.extend([.056,min(.094,crown-.008)])
    # More samples at the bridge of the nose, fewer at the back of the head.
    arc=np.array([.363,1.008,1.677,2.397])
    theta=np.r_[0.,arc,np.pi,np.pi*2.-arc[::-1]]
    direction=np.c_[np.sin(theta),np.cos(theta)]
    outline=np.stack([section(edges,v,direction) for v in levels])
    # The uppermost skin under a flat cap can be only a forehead sliver.
    # End the shell inside the opaque hat rather than pulling in the skull.
    if cap:
        outline[-1]=.85*outline[-2]+np.array([.0,-.010])
        outline[-2]*=.974
    # Where the eyes would be, avoid stretching the nose onto the cheeks.
    outline[2,[1,-1],1]=np.minimum(outline[2,[1,-1],1],.015)
    outline[3,[1,-1],1]=np.minimum(outline[3,[1,-1],1],.009)
    outline[1,[1,-1],1]=np.minimum(outline[1,[1,-1],1],.012)
    # Keep the simplified cranium under the hair and cap, including profiles.
    outline[5:]=.943*outline[5:]+np.array([.0,-.005])
    # Include the ear in the silhouette, without stretching the entire
    # cheek out to the furthest point of the auricle.
    outline[:,:,0]*=1.-.086*np.exp(-((np.array(levels)+.012)/.035)**2)[:,None]
    # Retain this character's own neck width, collar height and bone blending.
    old=max(geo.parts(mesh,SKIN),key=lambda ids:mesh.xyz[ids,1].max())
    shoulder=(mesh.xyz[old]-centre)/scale
    base=np.clip(shoulder[:,1].min(),-.225,-.16)
    wrapped=not (reference.slot==TOP).any()
    width=.049 if wrapped else np.clip(np.abs(shoulder[:,0]).max(),.082,.121)
    neck=section(edges,-.126,direction)
    neck[:,1]=np.minimum(neck[:,1],-.064 if wrapped else -.044)
    middle=.5*(neck[:,1].min()+neck[:,1].max())
    bottom=direction*np.array([width,.033 if wrapped else .063])+np.array([.0,middle-.008])
    throat=direction*np.array([.046 if wrapped else .061,.033 if wrapped else .059])+np.array([.0,middle])
    outline=np.concatenate(([bottom,throat,neck],outline))
    levels=[base,.5*(base-.126),-.126]+levels
    shape=(len(levels),len(theta))
    ring=np.arange(np.prod(shape)).reshape(shape)
    xyz=np.empty((*shape,3))
    xyz[:,:,[0,2]]=outline
    xyz[:,:,1]=np.array(levels)[:,None]
    across=np.roll(xyz,-1,1)-np.roll(xyz,1,1)
    upward=np.gradient(xyz,axis=0)
    normal=geo.unit(np.cross(across,upward))
    soft=geo.unit(normal+.33*(np.roll(normal,-1,1)+np.roll(normal,1,1)))
    normal=geo.unit(soft+.21*(np.roll(soft,-1,0)+np.roll(soft,1,0)))
    normal[-1]=geo.unit(soft[-1]+[.0,.68,.0])
    end=xyz[-1].mean(0)
    end[1]=crown-.006 if not cap else crown
    points=np.vstack((xyz.reshape(-1,3),end))
    normal=np.vstack((normal.reshape(-1,3),[.0,1.,.0]))
    lid=np.column_stack((np.full(len(theta),len(points)-1),np.roll(ring[-1],-1),ring[-1]))
    triangles=np.vstack((strip(ring),lid))
    # Approximate lit cheek colour from the original layer, never the red
    # interior samples kept by an unconstrained triangle decimator.
    cheek=mesh.shade[old,1:]
    skin=np.percentile(cheek,79,axis=0)
    reject=np.zeros(len(mesh.xyz),bool)
    reject[old]=True
    remove(mesh,reject)
    trim=geo.Trim(mesh)
    trim.put(centre+points*scale,normal,triangles,SKIN,4,shade=250)
    _,_,uv,mat,bones,weights,shade,_=trim.parts[-1]
    # Negative layer IDs retain the source face atlas on the closed shell.
    mat[:,0]=-3.-reference.mat[chosen,0][0]
    uv[:]=points[:,:2]
    behind=points[:,2]<-.065
    uv[:,0]=np.abs(uv[:,0])
    uv[behind,0]+=.17
    # Fade the neck into the existing pose using the original skin weights.
    n=3*len(theta)
    ids=np.flatnonzero(chosen)
    closest=ids[cKDTree(q[ids]).query(points[:n])[1]]
    bones[:n]=reference.joint[closest]
    weights[:n]=reference.weight[closest]
    shade[:n,0]=np.tile(np.array([182,211,228])[:,None],(1,len(theta))).ravel()
    shade[:,1:3]=np.clip(np.rint(skin[:2]*.991),0.,255.)
    # Where the coarse hair cards do not meet, continue their colour
    # underneath. Use an actual coverage field along the skull, excluding
    # the ears, nape and eyebrows. B is derived from the cheek's G value.
    x,y,z=points.T
    def ramp(v,a,b):
        t=np.clip((v-a)/(b-a),0.,1.)
        return t*t*(3.-2.*t)
    rear=ramp(-z,.032,.099)
    side=ramp(abs(x),.035,.068)
    nape=ramp(y,-.116+.069*side,-.068+.050*side)
    top=ramp(y+.36*abs(x),.056,.095)
    mask=np.maximum(top,nape*rear)
    shade[:,3]=np.clip(np.rint(mask*255.),0.,255.)
    trim.flush()


def details(mesh,reference):
    slot=mesh.slot
    # Distant shirts retain their contrast panels. The former average
    # contained traces of the old painted graphic on folded cloth.
    cloth=slot==TOP
    ref=reference.slot==TOP
    if cloth.any() and ref.any():
        ids=np.flatnonzero(ref)
        mask=reference.mat[ids[0],0] in (0.,1.,4.,5.)
        if mask:
            close=ids[cKDTree(reference.xyz[ref]).query(mesh.xyz[cloth])[1]]
            mesh.shade[cloth,1]=124
            mesh.shade[cloth,2]=255-reference.shade[close,1]
            mesh.shade[cloth,3]=255
        return
    # The zipper can collapse into a handful of disconnected triangles.
    # Shade a narrow seam on the front of the coat in its place.
    zipper=(slot==TRIM)&(np.abs(mesh.xyz[:,0])<.009)&(mesh.xyz[:,2]>.036)
    zipper&=(mesh.xyz[:,1]>.32*mesh.xyz[:,1].max())&(mesh.xyz[:,1]<.91*mesh.xyz[:,1].max())
    if zipper.sum()>=3:
        mesh.shade[slot==EXTRA,3]=255
        mesh.mat[zipper,1]=EXTRA
        mesh.shade[zipper,1:]=[119,0,255]


def webbing(trim,near,ids,slot,stations):
    """Preserve the visible width of a strap with one ribbon of quads."""
    u,t=near.uv[ids].T
    values=t[:,None]-np.asarray(stations)[None,:]
    rows=np.column_stack([ids[np.argmin(np.abs(values)+np.abs(u[:,None]-r),axis=0)]
                          for r in (.0,.25)])
    rows=rows[np.r_[True,np.any(rows[1:]!=rows[:-1],axis=1)]]
    row=rows.ravel()
    x=near.xyz[row].copy()
    outward=.019 if slot==TRIM else .012
    x[:,2]+=outward*np.clip((x[:,2]-.032)*14.,.0,1.)
    if slot==TRIM:
        x[:2,2]-=.016
    else:
        x[:,2]-=.009*np.clip((-x[:,2]-.045)*16.,.0,1.)
    rings=np.arange(len(row)).reshape(-1,2)
    quads=np.c_[rings[:-1,0],rings[1:,0],rings[1:,1],rings[:-1,1]]
    triangles=quads[:,[[0,1,2],[0,2,3]]].reshape(-1,3)
    trim.put(x,near.normal[row],triangles,slot,2)
    _,_,_,mat,bones,weights,shade,_=trim.parts[-1]
    bones[:]=near.joint[row]
    weights[:]=near.weight[row]
    mat[:,0]=-2.
    shade[:,1]=127


def accessories(cast,remove):
    people=cast.figures[0]
    for i,donor in ((22,23),(16,5),(26,4)):
        near,mesh=people[i][0][0],people[i][2][0]
        source=people[donor][2][0]
        trim=geo.Trim(mesh)
        if i==26:
            geo.cap(trim,source,geo.eyes(people[donor][0][0]),geo.eyes(near))
        elif i==16:
            geo.carry(trim,source,cast.height[i],cast.height[donor],False)
        else:
            body=geo.subset(source,source.slot==INNER)
            body.xyz*=cast.height[i]/cast.height[donor]
            body.xyz[:,0]*=.935
            body.xyz[:,2]+=.002
            trim.append(body)
            for ids in geo.parts(near,TRIM):
                if np.ptp(near.xyz[ids,1])>.31:
                    webbing(trim,near,ids,TRIM,(0.,.20,.39,.52,.73,.93,1.14,1.32,1.55,1.80))
        trim.flush()
    for i in (5,7,10,16,19,21):
        near,mesh=people[i][0][0],people[i][2][0]
        straps=[ids for ids in geo.parts(near,INNER) if np.ptp(near.xyz[ids,1])>.30]
        if not straps:
            continue
        reject=np.zeros(len(mesh.xyz),bool)
        for ids in geo.parts(mesh,INNER):
            if np.ptp(mesh.xyz[ids,1])>.24:
                reject[ids]=True
        remove(mesh,reject)
        trim=geo.Trim(mesh)
        for ids in straps:
            t=near.uv[ids,1]
            webbing(trim,near,ids,INNER,np.linspace(t.min(),t.max(),15))
        trim.flush()


def finish(cast,remove):
    accessories(cast,remove)
    for s,season in enumerate(cast.figures):
        for i,lods in enumerate(season):
            near,far=lods[0][0],lods[2][0]
            face(far,near,remove,s==0 and i==26)
            details(far,near)


def check_shell(mesh,reference):
    """The neck is the only opening in a distant face."""
    layer=-3.-reference.mat[reference.slot==SKIN,0][0]
    shell=(mesh.mat[:,0]==layer)&(mesh.slot==SKIN)
    faces=mesh.tri[shell[mesh.tri].all(1)]
    if not len(faces):
        raise ValueError('Missing distant head surface')
    sides=np.column_stack((faces.ravel(),np.roll(faces,1,1).ravel()))
    edges,count=np.unique(np.sort(sides,axis=1),axis=0,return_counts=True)
    boundary=edges[count==1]
    if count.max()>2 or not len(boundary):
        raise ValueError('Non-manifold distant head')
    bottom=mesh.xyz[shell,1].min()
    if not np.allclose(mesh.xyz[boundary,1],bottom):
        raise ValueError('Open triangle in distant face')
    p=mesh.xyz[faces]
    area=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
    if (np.linalg.norm(area,axis=1)<1.e-8).any():
        raise ValueError('Collapsed triangle in distant face')

