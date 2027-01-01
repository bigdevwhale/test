"""Fit crossed laces and eyelets to the actual skinned upper of each shoe.

Detail meshes share the existing opaque surface and the foot's four weights.
Model units are metres. No bone, gait measurement or contact point is moved.
"""
import numpy as np

if __package__:
    from . import folk_details as geo
else:
    import folk_details as geo

SHOE = 5
SHAFT = 11


def unthread(m):
    """Remove only complete old bar laces, leaving the shoe shell intact."""
    remove = np.zeros(len(m.xyz),bool)
    for indices in geo.parts(m,SHOE):
        if len(indices)<70 and (m.xyz[indices,1]>.032).all():
            u,v = m.uv[indices].T
            if u.min()>.51 and u.max()<.55 and v.min()>.44 and v.max()<.47:
                remove[indices] = True
    if not remove.any():
        return
    keep = ~remove
    ids = np.cumsum(keep,dtype='<i4')-1
    m.tri = ids[m.tri[keep[m.tri].all(1)]]
    for name in ('xyz','normal','uv','mat','joint','weight','shade'):
        setattr(m,name,getattr(m,name)[keep])


class Vamp:
    """The upper surface in X/Z, sampled vertically in the bind pose."""
    def __init__(self,m,indices):
        self.tri = m.tri[indices[m.tri].all(1)]
        # Exclude heel, sole and toe faces outside the rows of laces.
        p = m.xyz[indices].astype(float)
        self.lo, self.hi = p.min(0), p.max(0)
        self.span = self.hi-self.lo
        self.scale = self.span[2]/.252
        self.offset = (self.lo[0]+self.hi[0])*.5
        tri = m.xyz[self.tri]
        keep = (tri[:,:,1].max(1)>.036) & (tri[:,:,2].max(1)>self.lo[2]+.35*self.span[2])
        self.tri = self.tri[keep]
        a,b,c = m.xyz[self.tri.T].astype(float)
        self.a,self.d,self.e = a,b-a,c-a
        self.m = m

    def sample(self,x,z):
        """Return point, smooth normal and interpolated skin influences."""
        a,d,e = self.a,self.d,self.e
        det = d[:,0]*e[:,2]-d[:,2]*e[:,0]
        area = np.where(abs(det)<1.e-11,1.e-11,det)
        dx,dz = x[:,None]-a[:,0],z[:,None]-a[:,2]
        u = (dx*e[:,2]-dz*e[:,0])/area
        v = (dz*d[:,0]-dx*d[:,2])/area
        good = (abs(det)>1.e-11)&(u>=-1.e-6)&(v>=-1.e-6)&(u+v<=1.000001)
        level = np.where(good,a[:,1]+u*d[:,1]+v*e[:,1],-.1)
        j = level.argmax(1)
        i = np.arange(len(j))
        y = level[i,j]
        if (y<.036).any():
            raise ValueError(f'No tongue below lace {np.c_[x,y,z][y<.036]}')
        faces = self.tri[j]
        coeff = np.stack((1.-u[i,j]-v[i,j],u[i,j],v[i,j]),1)
        n = geo.unit((coeff[:,:,None]*self.m.normal[faces]).sum(1))
        n[n[:,1]<0] *= -1.
        weights = np.zeros((len(j),25))
        np.add.at(weights,(i[:,None,None],self.m.joint[faces]),
                  coeff[:,:,None]*self.m.weight[faces])
        joints = np.argsort(-weights,axis=1)[:,:4]
        weight = np.take_along_axis(weights,joints,axis=1)
        weight = np.maximum(0.,np.rint(weight))
        weight[:,0] += 255.-weight.sum(1)
        return np.column_stack((x,y,z)),n,joints.astype('u1'),weight.astype('u1')


def attach(trim, point, normal, tri, uv, joint, load, tag, slot=SHOE):
    """Write all load channels, including skin transitions over the toes."""
    trim.put(point,normal,tri,slot,0,uv,222)
    _,_,_,mat,bone,weight,shade,_ = trim.parts[-1]
    if slot==SHOE:
        mat[:,0] = 14.
    bone[:] = joint
    weight[:] = load
    shade[:,3] = tag


def bands(rows,arcs):
    """Index a sequence of open rings. Match the engine's clockwise faces."""
    base = np.arange(rows*arcs).reshape(rows,arcs)
    nxt = np.roll(base,-1,1)
    quad = np.stack((base[:-1],nxt[:-1],nxt[1:],base[1:]),2)
    return quad.reshape(-1,4)[:,[[0,2,1],[0,3,2]]].reshape(-1,3)


def lace(trim,vamp,winter):
    # The four rows are compressed for a child's shoe. The two paths cross
    # at different elevations and terminate below the rim of each eyelet.
    rows = 4
    x = vamp.offset
    width = vamp.span[0] * np.linspace(.205,.178,rows)
    depth = vamp.lo[2] + vamp.span[2]*np.linspace(.528,.714,rows)
    endpoints = np.zeros((rows,2,2))
    endpoints[:,:,0] = x+width[:,None]*np.array([-1.,1.])
    endpoints[:,:,1] = depth[:,None]
    steps = 7 if winter else 6
    around = 5 if winter else 4
    count = (rows-1)*2
    t = np.linspace(.0,1.,steps)
    xz = ((1.-t[:,None])*endpoints[:-1,:,None,:]+t[:,None]*endpoints[1:,::-1,None,:])
    p,n,joint,weight = vamp.sample(*xz.reshape(-1,2).T)
    p = p.reshape(count,steps,3)
    lift = np.tile([.0036,.0068],rows-1)[:,None]*np.sin(t*np.pi)[None,:]-.0011
    p[:,:,1] += lift*vamp.scale
    tangent = geo.unit(np.gradient(p,axis=1))
    u = geo.unit(np.cross(tangent,[.0,1.,.0]))
    v = np.cross(tangent,u)
    a = np.arange(around)*2.*np.pi/around
    radial = np.cos(a)[:,None]*u[:,:,None,:]+np.sin(a)[:,None]*v[:,:,None,:]
    offset = np.cos(a)[:,None]*u[:,:,None,:]+.68*np.sin(a)[:,None]*v[:,:,None,:]
    points = p[:,:,None,:]+(.00212 if winter else .00238)*vamp.scale*offset
    tri = bands(steps,around)[None,:,:]+(np.arange(count)*around*steps)[:,None,None]
    uv = np.tile(np.c_[np.repeat(t,around),np.tile(a/(2*np.pi),steps)],(count,1))
    attach(trim,points.reshape(-1,3),radial.reshape(-1,3),tri.reshape(-1,3),uv,
           joint.repeat(around,axis=0),weight.repeat(around,axis=0),238 if winter else 73)
    if not winter:
        return
    # Slightly raised brass rings follow the slope of the tongue.
    p,n,joint,weight = vamp.sample(*endpoints.reshape(-1,2).T)
    u = geo.unit(np.cross(n,[1.,.0,.0]))
    v = np.cross(n,u)
    around = 8
    a = np.arange(around)*2.*np.pi/around
    radial = np.cos(a)[:,None]*u[:,None,:]+np.sin(a)[:,None]*v[:,None,:]
    band = np.array([.0026,.0048])[None,:,None,None]
    points = p[:,None,None,:]+vamp.scale*(radial[:,None,:,:]*band+n[:,None,None,:]*.00105)
    normals = geo.unit(n[:,None,None,:]+np.array([-.31,.31])[None,:,None,None]*radial[:,None,:,:])
    tri = bands(2,around)[None,:,::-1]+(np.arange(len(n))*around*2)[:,None,None]
    uv = np.tile(np.c_[np.repeat([0.,1.],around),np.tile(a/(2*np.pi),2)],(len(n),1))
    attach(trim,points.reshape(-1,3),normals.reshape(-1,3),tri.reshape(-1,3),uv,
           joint.repeat(around*2,axis=0),weight.repeat(around*2,axis=0),192)



def turned_edge(trim,rings,bones,loads,height,mark):
    """Turn the lip inwards so a look down the leg never sees an open tube."""
    rows,arcs = rings.shape[:2]
    up = np.gradient(rings,axis=0)
    along = np.roll(rings,-1,1)-np.roll(rings,1,1)
    n = geo.unit(np.cross(along,up))
    uv = np.c_[np.tile(np.arange(arcs)/arcs,rows),np.repeat(np.linspace(0,1,rows),arcs)]
    attach(trim,rings.reshape(-1,3),n.reshape(-1,3),bands(rows,arcs),
           uv,bones.repeat(arcs,0),loads.repeat(arcs,0),255,SHAFT)
    shade = trim.parts[-1][6]
    shade[:,1] = mark
    shade[:,2] = int(round((height-1.10)*255))


def trim_boot(trim,m,height,side,detail):
    """Round off the shin guard and fit a folded cuff over the opening."""
    scale = height/1.72
    mask = (m.slot==SHAFT)&(m.xyz[:,0]*side>.0)&(m.xyz[:,1]<height*.38)
    p = m.xyz[mask].astype(float)
    if len(p)<12:
        return
    top = p[:,1].max()
    # Four coats already have tall boots with a separate plush turn-down.
    # Tuck their shaft into that piece instead of adding a second rim.
    fur = (m.slot==8)&(m.mat[:,0]==15.)&(m.xyz[:,1]<height*.375)
    fur &= m.xyz[:,0]*side>.0
    if fur.any():
        cuff = m.xyz[fur].astype(float)
        centre = (cuff.min(0)+cuff.max(0))*.5
        fit = np.clip((p[:,1]-top+.079*scale)/(.052*scale),0.,1.)
        p[:,[0,2]] += .091*fit[:,None]*(centre[[0,2]]-p[:,[0,2]])
        m.xyz[mask] = p
        return
    rim = p[p[:,1]>top-.045*scale]
    if len(rim)<7:
        return
    centre = (rim.min(0)+rim.max(0))*.5
    radii = np.ptp(rim,axis=0)*.5
    if radii[0]<.021*scale or radii[2]<.023*scale:
        return
    # The boundary can be stepped after decimation. Seat the rolled band
    # just below its highest vertex and hide the doubly exposed inner faces.
    centre[1] = np.median(rim[:,1])
    top_pad = max(.009*scale,top-centre[1]+.003*scale)
    count = 18 if detail==0 else 10
    a = np.arange(count)*2.*np.pi/count
    # Rounding the cross section, rather than copying the ragged polygon,
    # leaves a few mm of lining on the outside of fabric worn underneath.
    radius = np.hypot((rim[:,0]-centre[0])/radii[0],(rim[:,2]-centre[2])/radii[2])
    outside = min(1.118,max(1.035,np.quantile(radius,.92)+.014))
    profile = [(.0,.91),(.004,outside),(.020,outside+.014),
               (.023,outside),(.025,.73),(.015,.63)]
    if detail==1:
        profile = [profile[i] for i in (0,1,3,4)]
    rim_height = top_pad+.016*scale
    rings = []
    for h,ratio in profile:
        x = ratio*radii[0]*np.sin(a)
        y = np.full(count,(h/.025-1.)*rim_height+top_pad)
        z = ratio*radii[2]*np.cos(a)
        rings.append(centre+np.c_[x,y,z])
    # At the knee the original leather uses a fraction of the thigh bone.
    layer = mask & (m.xyz[:,1]>top-.045*scale)
    influence = (m.weight[layer]*(m.joint[layer]==(9 if side==1 else 17))).sum(1)
    thigh = int(round(np.mean(influence))) if len(influence) else 0
    leg = 10 if side==1 else 18
    joints = np.tile([leg,leg-1,0,0],(len(rings),1))
    loads = np.tile([255-thigh,thigh,0,0],(len(rings),1))
    turned_edge(trim,np.stack(rings),joints,loads,height,242)


def ankle(trim,m,height,side,vamp,detail):
    """Cover the lifted trouser hem in a winter stride with a padded collar."""
    count = 16 if detail==0 else 10
    scale = height/1.72
    a = np.arange(count)*2.*np.pi/count
    leg = 10 if side==1 else 18
    # Position the heel relative to the real shoe, then lean back into
    # the calf. Each ring bridges the shin and ankle instead of the world.
    start = vamp.lo[2]+.072*scale
    centre = vamp.offset
    profile = [(.054,.034,.054,.107),(.072,.042,.063,.149),
               (.102,.044,.058,.54),(.111,.046,.057,.69),
               (.122,.048,.057,.77),(.125,.042,.052,.77),(.121,.026,.037,.77)]
    if detail==1:
        profile = [profile[i] for i in (0,1,3,4,6)]
    rings = []
    weights = []
    for h,rx,rz,influence in profile:
        ramp = np.clip((h-.057)/.065,0.,1.)
        x = centre+scale*(rx*(1.-.216*ramp)*np.sin(a)+.004*side*ramp)
        heel = np.maximum(.0,-np.cos(a))
        z = start+scale*(rz*(1.-.103*ramp)*np.cos(a)-.011*ramp+.015*heel*ramp)
        # Curve under the exposed throat to leave room for the first lace.
        y = np.maximum(.0522,scale*(h-.012*np.maximum(.0,np.cos(a))**4))
        rings.append(np.c_[x,y,z])
        shin = int(round(influence*255))
        weights.append([255-shin,shin,0,0])
    joints = np.tile([leg+1,leg,0,0],(len(rings),1))
    turned_edge(trim,np.stack(rings),joints,np.asarray(weights),height,175)


def trousers(m,height):
    """Lengthen only the back and sides of winter trousers over the heel."""
    mask = (m.slot==4)&(m.xyz[:,1]<.14*height)
    p = m.xyz[mask].astype(float)
    if not len(p):
        return
    scale = height/1.72
    z = p[:,2]/scale
    y = p[:,1]/scale
    u = np.clip((.181-y)/.084,0.,1.)
    leg = u*u*(3.-2.*u)
    k = np.clip((.055-z)/.067,0.,1.)
    # Keep clearance above the sole even on the shortest children's trousers.
    fall = min(.012,max(0.,np.min(y)-.065))
    p[:,1] -= scale*fall*(.23+.77*k)*leg
    for side in (-1,1):
        cuff = (p[:,0]*side>.0) & (leg>.0)
        if cuff.any():
            centre = np.mean(p[cuff,0])
            axis = np.column_stack((p[cuff,0]-centre,p[cuff,2]+.005*scale))
            facing = (geo.unit(axis)*m.normal[mask][cuff][:,[0,2]]).sum(1)
            # On the inner return the low-poly zig-zag can cross the outside
            # during the step. Press that hidden edge into the turned hem.
            turn = np.clip(-1.5*facing-.15,.0,1.)
            taper = (.062-.17*turn)*leg[cuff]
            p[cuff,0] += taper*axis[:,0]
            p[cuff,2] += (.025-.165*turn)*leg[cuff]*axis[:,1]
    m.xyz[mask] = p
    # Decimation sometimes retains a hidden return vertex as the corner
    # between two outer panels, leaving a V-shaped notch. Find those cases
    # through the topology and re-seat the corner on the visible edge.
    for side in (-1,1):
        ids = np.flatnonzero(mask & (m.xyz[:,0]*side>.0))
        if not len(ids):
            continue
        coords = m.xyz[ids]
        centre = (coords.min(0)+coords.max(0))*.5
        sideway = (m.xyz-centre)[:,[0,2]]
        facing = (geo.unit(sideway)*m.normal[:,[0,2]]).sum(1)
        bottom = coords[:,1].min()
        for i in ids[(facing[ids]<-.42)&(coords[:,1]<bottom+.047*scale)]:
            neighbours = np.unique(m.tri[(m.tri==i).any(1)])
            outer = neighbours[facing[neighbours]>.4]
            if len(outer)<3 or m.xyz[outer,1].max()<bottom+.045*scale:
                continue
            rim = outer[m.xyz[outer,1]<bottom+.031*scale]
            if len(rim)<2:
                continue
            ids2 = rim[np.argsort(np.linalg.norm(sideway[rim]-sideway[i],axis=1))[:2]]
            v = np.mean(m.xyz[ids2],axis=0)
            outward = geo.unit(np.mean(m.normal[ids2],axis=0))
            v[[0,2]] += outward[[0,2]]*.003*scale
            m.xyz[i] = v
            m.normal[i] = outward
            m.shade[i] = np.rint(m.shade[ids2].mean(0))
            m.uv[i] = m.uv[ids2].mean(0)
            m.joint[i] = m.joint[ids2[0]]
            m.weight[i] = m.weight[ids2[0]]


def finish(mesh,height,winter,detail):
    if detail==0 and winter:
        unthread(mesh)
    trim = geo.Trim(mesh)
    shafts = winter and ((mesh.slot==SHAFT)&(mesh.xyz[:,1]<height*.25)).any()
    if winter and not shafts:
        trousers(mesh,height)
    for side in (-1,1):
        boot = (mesh.slot==SHOE) & (side*mesh.xyz[:,0]>.0)
        vamp = Vamp(mesh,boot)
        if detail==0:
            lace(trim,vamp,winter)
        if shafts:
            trim_boot(trim,mesh,height,side,detail)
        elif winter:
            ankle(trim,mesh,height,side,vamp,detail)
    trim.flush()


def far_boots(m, height, kind, palette):
    """Match the texture-free LOD to the winter leather and sock swatches."""
    # The far shader multiplies each RGB vertex by one of sixteen tints.
    # Fit the single stored multiplier against all tints in display light.
    dye = palette[:,:,:3].astype(float)/255.
    dye = np.where(dye<=.04045,dye/12.92,((dye+.055)/1.055)**2.4)
    gamma = 1./2.2
    def pigment(slot, target):
        x = dye[:,slot]**gamma
        a = (x*target**gamma).sum(0)/np.maximum((x*x).sum(0),1.e-7)
        return np.clip(a*255.,0.,255.)

    # Same six colours and dye order as boot_colour in walker.gdshader.
    swatch = np.array([[.069,.046,.032],[.055,.058,.065],[.16,.075,.038],
                       [.10,.063,.046],[.054,.044,.042],[.087,.077,.069]])
    leather = swatch[((kind*16+np.arange(16))*7+kind*3)%6]
    y = m.xyz[:,1]
    shoes = m.slot==SHOE
    sole = pigment(SHOE,np.array([.024,.022,.021]))
    upper = pigment(SHOE,.92*leather)
    band = np.clip((y[shoes,None]-.018)/.028,0.,1.)
    m.shade[shoes,1:] = np.rint(sole+(upper-sole)*band)
    socks = (m.slot==0)&(y<height*.214)
    m.shade[socks,1:] = np.rint(pigment(0,np.array([.039,.032,.029])))

    # The shaft is a fabric slot: one channel gives its value, the
    # other blends the two available cloth tints. Use a single blend
    # around the calf, preserving the existing occlusion and rolled edge.
    shaft = (m.slot==SHAFT)&(y<height*.385)
    if not shaft.any():
        return
    mix = np.linspace(.0,1.,32)[:,None,None]
    x = ((1.-mix)*dye[:,SHAFT]+mix*dye[:,1])**gamma
    target = (.94*leather)**gamma
    gain = (target*x).sum((1,2))/np.maximum((x*x).sum((1,2)),1.e-7)
    gain = np.minimum(gain,2.**gamma)
    error = np.square(x*gain[:,None,None]-target).sum((1,2))
    index = np.argmin(error)
    m.shade[shaft,1:3] = np.rint([gain[index]**2.2*127.5,mix[index,0,0]*255.])


def check(m,winter):
    """The laces and rolled collars have consistent clockwise front faces."""
    tags = m.shade[:,3]
    shoes = m.slot==SHOE
    cords = shoes & (tags==(238 if winter else 73))
    rings = shoes & (tags==192)
    cuff = (m.slot==SHAFT) & np.isin(m.shade[:,1],(175,242))
    for sign in (-1,1):
        right = m.xyz[:,0]*sign>.0
        if not (cords&right).any() or (winter and not (rings&right).any()):
            raise ValueError('Missing lace or eyelet')
    visible = cords | rings | cuff
    triangles = m.tri[visible[m.tri].all(1)]
    a,b,c = m.xyz[triangles.T]
    n = np.cross(b-a,c-a)
    area = np.linalg.norm(n,axis=1)
    if area.min()<1.e-9 or (n*m.normal[triangles].mean(1)).sum(1).max()>=0.:
        raise ValueError('Inverted or flat shoe detail')
