"""Finishing pass for the residents' garments in bind space.

Apply after the seated gestures have been fitted. These additions do not
alter the skeleton, walk stride, action clips or existing UV coordinates.
"""
import math
import numpy as np
from scipy.spatial import cKDTree
if __package__:
    from . import folk_details as geo
else:
    import folk_details as geo

SKIN, HAIR, TOP, SECOND, LEGS, SHOES, EXTRA, INNER, TRIM = range(9)

# Each rack alternates dark, light and stronger colours. All sixteen dye
# indices pick distinct tops. Neighbours in the cast start on different hues.
TEES = '25485b b2ac98 8e3447 426054 d6d5cb 385e91 a66d3c 343946 8399a2 5d3e51 a5b6ab 293d61 736346 4d8181 c8d4db 42536b'
BLOUSES = '35516f bcd1bc 984954 486c61 e3dbcc 607fa6 cda24d 594964 90a8be 6f3249 c1adcf 304d52 bc6372 629894 d0cbd8 5a5e89'
OLD = '38495a b7b19e 783c45 636742 cec6b8 57778a 986c4c 53454e 75818c 5d3846 9fa999 414d63 79604a 3e6c6d b9c6cb 6b6271'
SPORT = '106364 8ea6be a22f46 34475d d5dbd2 2b5399 c65826 302f39 508393 8a396b 9cad74 1a3e59 6361a0 38725e e8bb57 3f5069'
SCHOOL = '265b76 b7cd89 a33f52 577c69 e5d4bc 517bb2 d88734 5d4485 92b4bd 874779 d7b743 345186 ac5142 338180 e3e0d1 617d4e'
TRIM_COLOUR = 'c3d6d3 294653 f5b896 d4d8ac 314b5d b7dcdd efdbb0 b2b1c2 384b64 e9d2c8 2d5048 e3c272 d6c2a8 e9e2cd 394869 d6d7dc'
TROUSERS = '303744 526b88 444647 343134 384f74 5c5154 414f59 677d8f 242b35 434b45 374663 745e4c 3e5a72 36373e 4b4c56 675e50'
SKIRTS = '31394b 526076 434d48 513548 4d5c7e 76515a 414f59 657889 262936 5a5b46 31455d 724858 3c5361 35343e 604f65 655841'
JACKETS = '27384d 786744 803742 556148 938779 476178 9a543b 413e48 698896 5d3744 744d67 2a4264 6d4940 2c5652 a39885 515971'
SCARVES = 'cba889 5f7291 bbb5a1 487078 85444f aa9999 473a46 884e5b 3f4d61 bc9e85 55576c b3ac90 7b7264 8b969c 55687d 578388'
TRAINERS = '485562 d7c8ad 643d43 3e4749 bdc7c8 4b5c77 82624c 363940 71879a 51363f 898a72 3d5069 61473c 395958 bdbab7 756b62'


def rack(codes):
    return np.frombuffer(bytes.fromhex(codes),dtype=np.uint8).reshape(16,3)


def dyes(cast,men,runners,seniors):
    for i,swatches in enumerate(cast.dyes):
        child=i>=23
        tops=rack(SCHOOL if child else SPORT if i in runners else OLD if i in seniors
                  else TEES if i in men else BLOUSES)
        trim=rack(TRIM_COLOUR)
        legs=rack(SKIRTS if i in (6,7,9,18,19) else TROUSERS)
        outer,scarf,shoes=map(rack,(JACKETS,SCARVES,TRAINERS))
        for j,s in enumerate(swatches):
            # Odd multipliers are permutations modulo 16. Pairing several
            # independent cycles avoids a fixed shirt, trousers, shoe tuple.
            top=(i*5+j*(5 if i%2 else 11)+3)%16
            match=(i*9+j*3+1)%16
            foot=(i*3+j*13+2)%16
            tint=np.array([i%5-2,(i*2)%7-3,i//5-2])*2
            s[TOP,:3]=tops[top]+tint
            strength=.88 if child or i in runners else .62
            s[SECOND,:3]=np.rint((1.-strength)*tops[top]+strength*trim[top])
            s[LEGS,:3]=np.rint(legs[match]*(.68 if i in runners else 1.))
            s[EXTRA,:3]=outer[(i*9+j*11+6+(i//16)*7)%16]+tint
            s[INNER,:3]=scarf[(i*13+j*3)%16]
            # Trims include zippers and winter gloves. Preserve their dark
            # value while adjusting the hue toward the outer garment.
            s[TRIM,:3]=np.rint(.68*s[TRIM,:3]+.32*s[EXTRA,:3]*.64)
            if i in runners:
                s[SHOES,:3]=np.rint(shoes[foot]*.54+np.array((212,220,222))*.46)
            elif i not in (2,4,6,7,9,10,13,14,18,19,21):
                s[SHOES,:3]=shoes[foot]
            else:
                s[SHOES,:3]=np.rint(.52*shoes[foot]+.48*s[SHOES,:3])


def smooth(x,lo,hi):
    t=np.clip((x-lo)/(hi-lo),0.,1.)
    return t*t*(3.-2.*t)


def exposure(mesh):
    # The source AO bake was made with both arms down by the waist. That
    # shadow would follow the hand to the face, even in direct sunlight.
    skin=mesh.slot==SKIN
    bones=mesh.joint[skin]
    weights=mesh.weight[skin].astype(float)/255.
    def part(ids):
        return (weights*np.isin(bones,ids)).sum(1)
    hand=part((8,16))
    arms=part((6,7,14,15))
    legs=part((9,10,11,17,18,19))
    neck=part((3,5,13))
    amount=.55*hand+.68*arms+.30*legs+.47*neck
    shade=mesh.shade[skin,0].astype(float)
    mesh.shade[skin,0]=np.rint(shade+(255.-shade)*amount)


def armholes(mesh, mask, tri):
    """Signed distance to a rounded sleeve seam, plus the open hems.

    The exported cut zigzags along the source triangles. Fit one continuous
    sewing line through the joined front, back and sleeve, and leave the
    neck, hem and cuff rims on their actual material boundaries.
    """
    from scipy.sparse import coo_matrix
    layer=mesh.mat[mask,0][0]
    uv=mesh.uv[mask]
    arm=uv[:,1]>.51 if layer==5. else uv[:,0]>.704
    points,index=np.unique(mesh.xyz[mask].round(5),axis=0,return_inverse=True)
    faces=index[np.searchsorted(np.flatnonzero(mask),tri)]
    count=len(points)
    left,right=faces.ravel(),np.roll(faces,1,1).ravel()
    pairs,num=np.unique(np.sort(np.c_[left,right],axis=1),axis=0,return_counts=True)
    border=points[pairs[num==1]]
    # UV duplicates meeting at the shoulder belong to both pieces.
    sleeve=np.bincount(index[arm],minlength=count)>0
    body=np.bincount(index[~arm],minlength=count)>0
    stitch=points[sleeve&body]
    if len(stitch)>4:
        length=cKDTree(stitch).query(points)[0]
        field=np.minimum(length,.065)*np.where(sleeve,-1.,1.)
        delta=points[left]-points[right]
        weights=1./np.maximum(.006,np.linalg.norm(delta,axis=1))
        graph=coo_matrix((weights,(left,right)),shape=(count,count)).tocsr()
        graph+=graph.T
        degree=np.maximum(1.,np.asarray(graph.sum(axis=1)).ravel())
        for _ in range(5):
            field=.40*field+.60*((graph@field)/degree)
        field=field[index]
    else:
        field=np.where(arm,-.032,.032)
    mesh.shade[mask,1]=np.clip(np.rint(field*2500.+127.5),0,255)
    return border


def undersleeves(mesh,height):
    # The upper arm and sleeve pivot around different centres. Taper only
    # the hidden portion of the skin into the armhole, giving cloth room
    # to slide over the biceps when taking a selfie or pointing.
    layers=mesh.mat[mesh.slot==TOP,0]
    if len(layers)==0 or layers[0] not in (0.,4.,5.):
        return
    for bone in (6,14):
        mask=(mesh.slot==SKIN)&(mesh.joint[:,0]==bone)
        p=mesh.xyz[mask]/height
        inside=p[p[:,1]>.705]
        if len(inside)<3:
            continue
        mid=(inside.min(0)+inside.max(0))*.5
        end=.733 if layers[0]==0. else .727
        amount=smooth(p[:,1],end-.023,end+.014)
        p[:,[0,2]]+=(mid[[0,2]]-p[:,[0,2]])*(amount*.321)[:,None]
        mesh.xyz[mask]=p*height


def seam_distances(mesh,height):
    # UV islands correspond to individual cut pieces. Measure distance to
    # their edges in metres before skinning. Baking into CUSTOM2.a keeps
    # narrow seams registered when a sleeve is bent or the wearer runs.
    for slot in (TOP,LEGS,EXTRA,INNER):
        mask=mesh.slot==slot
        if not mask.any():
            continue
        tri=mesh.tri[mask[mesh.tri].all(1)]
        # Reconstruct normalized position from the exact bind position in
        # the shader. Quantizing Y per vertex caused steps in pocket seams.
        mesh.shade[mask,2]=round((float(height)-1.10)*255)
        if slot==TOP and mesh.mat[mask,0][0] in (0.,1.,4.,5.):
            ends=armholes(mesh,mask,tri)
        else:
            edges=np.vstack((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
            pairs,count=np.unique(np.sort(edges,axis=1),axis=0,return_counts=True)
            ends=mesh.xyz[pairs[count==1]]
        if not len(ends):
            mesh.shade[mask,3]=255
            continue
        # Include the full edge, including the interior of coarse LOD edges.
        samples=np.linspace(ends[:,0],ends[:,1],11).reshape(-1,3)
        distance=cKDTree(samples).query(mesh.xyz[mask])[0]
        mesh.shade[mask,3]=np.clip(np.rint(distance*4000.),0.,255.)


def cuffs(mesh,reference,poses,height,detail,winter):
    """Bridge the open coat sleeves to the articulated wrist with knit rib."""
    trim=geo.Trim(mesh)
    scale=height/1.716
    count=(12,8,5)[detail]
    for b in (7,15):
        wrist=geo.joint(poses,b+1)
        axis=geo.unit(wrist-geo.joint(poses,b))
        x=geo.unit(np.cross(axis,[.0,.0,1.]))
        plane=np.stack((x,np.cross(axis,x),axis),axis=1)
        # Use the same actual sleeve opening at every distance. The far
        # mesh can have only one vertex left on the hem after decimation.
        local=(reference.xyz-wrist)@plane/scale
        limb=np.isin(reference.joint[:,0],(b,b+1))
        sleeve=limb&(reference.slot==EXTRA)
        hand=limb&(reference.slot==(TRIM if winter else SKIN))
        if not sleeve.any() or not hand.any():
            continue
        lip=local[sleeve,2].max()
        if lip<-.096 or lip>.035:
            continue
        rim=local[sleeve&(local[:,2]>lip-.022),:2]
        palm=local[hand&(local[:,2]<.026),:2]
        if len(palm)<4 or len(rim)<4:
            continue
        start=np.percentile(rim,(3,97),axis=0)
        end=np.percentile(palm,(3,97),axis=0)
        centre=start.mean(0)
        target=end.mean(0)
        # Bring the sleeve itself toward the wrist before adding the rib.
        sleeve=np.isin(mesh.joint[:,0],(b,b+1))&(mesh.slot==EXTRA)
        current=(mesh.xyz[sleeve]-wrist)@axis/scale
        fit=smooth(current,lip-.137,lip-.012)
        shift=(target-centre)*.52
        extension=min(.009,max(.0,-lip-.006))
        mesh.xyz[sleeve]+=(np.r_[shift,extension]@plane.T*scale)*fit[:,None]
        centre+=shift
        lip+=extension
        radius=np.clip((start[1]-start[0])*.454,[.022,.025],[.046,.049])
        narrow=np.clip((end[1]-end[0])*.543,[.023,.031],[.039,.044])
        tip=max(.012 if winter else .018,lip+.012)
        # The last ring tucks inside the palm. The cuff follows a share of
        # hand rotation at its lip to stay closed when a phone is raised.
        stops=[(lip-.019,.0,.94,.0),(lip+.002,.17,1.,.04),
               (tip-.003,.927,.975,.38),(tip,1.,.916,.51),
               (tip-.002,1.,.44,.55)]
        if detail==1:stops=[stops[i] for i in (0,1,3,4)]
        if detail==2:stops=[stops[i] for i in (0,3,4)]
        u=np.linspace(.0,1.,count+1)
        rim=np.stack((np.cos(u*math.tau),np.sin(u*math.tau)),axis=1)
        points,normals,tex,ties=[],[],[],[]
        for longitudinal,f,r,load in stops:
            centre2=centre+f*(target-centre)
            radial=radius+f*(narrow-radius)
            points.append(np.c_[centre2+rim*radial*r,np.full(len(u),longitudinal)])
            normals.append(geo.unit(np.c_[rim,np.full(len(u),.88 if r<.6 else .124)]))
            tex.append(np.c_[u,np.full(len(u),f)])
            ties.extend([round(load*255.)]*len(u))
        pos=wrist+np.vstack(points)@plane.T*scale
        normal=np.vstack(normals)@plane.T
        row=np.arange(len(pos)).reshape(-1,len(u))
        quads=np.stack((row[:-1,:-1],row[1:,:-1],row[1:,1:],row[:-1,1:]),2)
        triangles=quads.reshape(-1,4)[:,[[0,1,2],[0,2,3]]].reshape(-1,3)
        trim.put(pos,normal,triangles,EXTRA,b,np.vstack(tex),218)
        _,_,_,mat,bones,weights,shade,_=trim.parts[-1]
        bones[:,1]=b+1
        weights[:,1]=ties
        weights[:,0]=255-weights[:,1]
        if detail<2:
            shade[:,1]=10
            shade[:,3]=255
        else:
            mat[:,0]=-2.
            shade[:,1]=102
    trim.flush()


def side_fit(mesh,height):
    # The flared sides of this parka used to envelop the resting hands.
    # Take the side seams in over the hip, along with the trousers underneath.
    free=np.isin(mesh.slot,(EXTRA,LEGS,TRIM))&~np.isin(mesh.joint[:,0],(6,7,8,14,15,16))
    x,y,z=(mesh.xyz[free]/height).T
    band=smooth(y,.256,.431)*(1.-smooth(y,.507,.714))
    ease=band*smooth(abs(x),.055,.128)
    mesh.xyz[free,0]*=1.-ease*.253
    mesh.xyz[free,2]*=1.+ease*.023
    normals=mesh.normal[free]
    normals[:,0]*=1.+ease*.32
    mesh.normal[free]=geo.unit(normals)


def scarf(mesh,detail):
    """Turn the hanging end of the scarf over the front of a fitted coat."""
    for ids in geo.parts(mesh,INNER):
        p=mesh.xyz[ids]
        # Distinguish the narrow hanging end from the coils at the throat.
        if np.ptp(p[:,0])>=.115 or np.ptp(p[:,1])<=.15 or p[:,2].min()<=.056:
            continue
        length=np.ptp(p[:,1])
        along=(p[:,1].max()-p[:,1])/length
        # The front of the garment sits up to 18 mm in front of the original
        # lining. Give the scarf 6 mm of clearance, gradually from its knot.
        room=.025+detail*.002
        s=np.clip(along/.80,0.,1.)
        delta=room*s*(2.-s)
        slope=-room*2.*(1.-s)/(.80*length)
        mesh.xyz[ids,2]+=delta
        normal=mesh.normal[ids]
        normal[:,1]-=slope*normal[:,2]
        mesh.normal[ids]=geo.unit(normal)
        mesh.shade[ids,0]=np.maximum(mesh.shade[ids,0],(172.*s).astype('u1'))


def finish(cast,men,runners,seniors):
    dyes(cast,men,runners,seniors)
    for season,people in enumerate(cast.figures):
        for kind,levels in enumerate(people):
            for detail in (2,1,0):
                mesh=levels[detail][0]
                exposure(mesh)
                if season and kind in (8,20):
                    side_fit(mesh,cast.height[kind])
                if season==1:
                    scarf(mesh,detail)
                if detail<2:
                    if season==0:
                        undersleeves(mesh,cast.height[kind])
                    seam_distances(mesh,cast.height[kind])
                if season:
                    cuffs(mesh,levels[0][0],cast.poses[season,kind],cast.height[kind],detail,season==2)

