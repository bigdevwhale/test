"""Fit final garment edges, hood proportions and the recessed mouth lining.

This pass runs after all animation measurements, using bind-space metres.
It changes only positions and smooth normals. Rigs, UV islands, joint weights,
material slots and all gameplay dimensions remain shared by the three LODs.
"""
import numpy as np

if __package__:
    from . import folk_shoes
else:
    import folk_shoes


def radius(p, tri, mask, h, angles):
    """Ray-cast an array of horizontal spokes against the shirt at the waist."""
    a,b,c = p[tri[mask[tri].all(1)].T]
    near = (np.minimum(np.minimum(a[:,1],b[:,1]),c[:,1]) <= h.max())
    near &= (np.maximum(np.maximum(a[:,1],b[:,1]),c[:,1]) >= h.min())
    a,b,c = a[near],b[near],c[near]
    x,y,z = np.sin(angles),h,np.cos(angles)
    ray = np.column_stack((x, np.zeros(len(x)), z))[:,None,:]
    d = (np.column_stack((np.zeros(len(x)), y, np.full(len(x),.019)))[:,None,:]-a)
    b = b-a
    c = c-a
    normal = np.cross(b,c)
    den = (ray*normal).sum(-1)
    det = np.where(abs(den) < 1.e-10,1.e-10, den)
    u = (np.cross(d,c)*ray).sum(-1)/det
    v = (np.cross(b,d)*ray).sum(-1)/det
    distance = -(normal*d).sum(-1)/det
    keep = (u>-.0002) & (v>-.0002) & (u+v<1.0002) & (distance>.04) & (distance<.217)
    return np.where(keep, distance, 0).max(1)


def waistband(lods, warp, smooth):
    """Pin the turned edge of each skirt just outside its own tucked shirt."""
    near = lods[0][0]
    skirt = near.slot == 4
    top = skirt & (near.uv[:,1] < near.uv[skirt,1].min()+.0005)
    x,y,z = near.xyz[top].astype(float).T
    # The doubled seam and the folded return use the same UV row. A periodic
    # smooth outline avoids seams along the zip or at simplified vertices.
    angle = np.arctan2(x,z-.019)
    shirt = (near.slot == 2) & (near.joint[:,0] <= 2)
    inner = radius(near.xyz, near.tri, shirt, y, angle)
    r = np.hypot(x,z-.019)
    keep = (inner>.065) & (y > y.max()-.046)
    if keep.sum() < 36:
        raise ValueError('Missing tucked shirt at waistband')
    theta = np.linspace(-np.pi,np.pi,128,endpoint=False)
    score = np.cos(theta[:,None]-angle[keep])
    weights = np.exp(135.*(score-1.))
    weights /= weights.sum(1,keepdims=True)
    gap = weights @ (r[keep]-inner[keep])
    height = weights @ y[keep]
    # The inner and outer walls differ by 3–4 mm. Fit the average radius,
    # leaving give for spine flex and the shirt's second skinning influence.
    draw = np.clip(gap-.0053,.0,.036)
    def fit(points):
        x,y,z = points.T
        a = np.arctan2(x,z-.019)
        top = np.interp(a,theta,height,period=2*np.pi)
        adjust = np.interp(a,theta,draw,period=2*np.pi)*smooth(y-top,-.108,-.002)
        return points-np.column_stack((adjust*np.sin(a),np.zeros(len(x)),adjust*np.cos(a)))
    for surfaces in lods:
        mesh = surfaces[0]
        area = (mesh.slot == 4) & (mesh.xyz[:,1] > height.min()-.115)
        warp(mesh, area, fit)


def lower_face(lods, amount, warp, smooth):
    """Ease broad jaw corners into the chin without changing the oral rim."""
    head = lods[0][0]
    eye = head.xyz[head.slot==9].astype(float).mean(0)
    def shape(points):
        x,y,z = (points-eye).T
        jaw = smooth(-y,.025,.085)*smooth(-y,.152,.113)
        jaw *= smooth(abs(x),.024,.055)*smooth(abs(x),.098,.074)*smooth(z,-.10,-.032)
        chin = np.exp(-((y+.115)/.019)**2-(x/.046)**2)*smooth(z,-.059,-.012)
        dx = -.0064*np.tanh(x*83.)*jaw
        return points+amount*np.column_stack((dx,.0027*jaw+.0025*chin,.0019*chin))
    for surfaces in lods:
        mesh = surfaces[0]
        face = (mesh.slot==0) & (mesh.xyz[:,1] > eye[1]-.17)
        warp(mesh,face,shape)


def parka(lods, warp, smooth):
    """Lower the front edge of the zipped collar just beneath the chin."""
    near = lods[0][0]
    eye = near.xyz[near.slot==9,1].astype(float).mean()
    def throat(points):
        x,y,z = points.T
        amount = smooth(y-eye,-.264,-.120)*smooth(y-eye,-.024,-.087)
        amount *= smooth(z,.011,.088)*smooth(abs(x),.135,.059)
        upper = smooth(y-eye,.043,.115)*smooth(z,.018,.104)
        return points+np.column_stack((x*.036*upper,.005*upper-amount*.020,.004*upper-amount*.001))
    for surfaces in lods:
        mesh = surfaces[0]
        area = np.isin(mesh.slot,(6,7,8)) & (mesh.xyz[:,1]>eye-.27)
        warp(mesh,area,throat)


def shoes(mesh, height, winter):
    """Store metric toe, sole and tongue coordinates in spare shoe channels."""
    slot = mesh.slot
    p = mesh.xyz
    for side in (-1,1):
        boot = (slot==5) & (side*p[:,0]>.0)
        x,y,z = p[boot].astype(float).T
        left,right = x.min(),x.max()
        heel,toe = z.min(),z.max()
        # A separate set of four lace strips sits above the winter vamp.
        u,v = mesh.uv[boot].T
        laces = (u>.51) & (u<.55) & (v>.44) & (v<.47)
        mesh.shade[boot,1] = np.rint((x-left)*255./(right-left))
        mesh.shade[boot,2] = np.rint((z-heel)*255./(toe-heel))
        mesh.shade[boot,3] = np.where(laces,246,128) if winter else 32
    # Cover any exposed ankle by a dark wool sock under the trousers.
    if winter:
        # Some coats retain a strip of the old wrist under the glove.
        # Its UV island is hidden in the neutral pose. Tag it as the glove
        # lining so a raised cup does not uncover isolated patches of skin.
        wrist = (slot==0) & np.isin(mesh.joint[:,0],(7,8,15,16))
        mesh.uv[wrist,1] = -3.
        ankle = (slot==0) & (p[:,1]<height*.214)
        mesh.shade[ankle,2] = 255
        calf = (slot==11) & (p[:,1]<height*.385)
        mesh.shade[calf,2] = np.rint((height-1.10)*255)
        mesh.shade[calf,3] = 255


def lower_lining(mesh,height,smooth):
    """Keep the back of the lining tucked into the front hem of the parka."""
    area = (mesh.slot==6) & (mesh.xyz[:,1]<height*.44)
    area &= (mesh.xyz[:,2]>.115)
    # The fastener follows the moving hem. Leave its lower teeth on the
    # exterior instead of letting the loose front overlap their last row.
    zip_line = (mesh.slot==8) & (abs(mesh.xyz[:,0])<.025)
    zip_line &= (mesh.xyz[:,2]>.115) & (mesh.xyz[:,1]<height*.485)
    mesh.xyz[zip_line,2] += .009*smooth(mesh.xyz[zip_line,1]/height,.485,.431)
    # The upper row is shared with the work vest. Keep its skinned edge exact.
    coat = mesh.slot==6
    vest = coat & (mesh.xyz[:,1]>height*.5)
    area[mesh.tri[vest[mesh.tri].any(1)&coat[mesh.tri].all(1)]] = False
    if not area.any():
        return
    p = mesh.xyz[area].astype(float)
    n = mesh.normal[area].astype(float)
    x,y,z = p.T
    influence = smooth(y/height,.44,.416)*smooth(z,.115,.184)
    # The bottom three centimetres curve inwards. Drop the hidden lining
    # behind the outer layer rather than flattening the overhang.
    inner = smooth(n[:,2],-.11,-.72)*influence
    p[:,2] -= .009*inner
    p[:,1] += .004*inner
    pressure = smooth(abs(x),.15,.095)*influence
    outer = smooth(n[:,2],-.22,.2)
    n[:,2] += pressure*(outer*.78-.15)
    mesh.normal[area] = n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1.e-6)
    mesh.xyz[area] = p


def finish(cast, warp, smooth):
    for season, people in enumerate(cast.figures):
        for kind, lods in enumerate(people):
            # The backing has no UV seam to the lips. Keep its lower ends
            # behind the recess on either side of the chin even in profile.
            for surfaces in lods[:2]:
                mesh = surfaces[0]
                back = mesh.xyz[-26:]
                if (mesh.uv[-26:,0] < 1.5).any() or (mesh.slot[-26:] != 0).any():
                    raise ValueError('Expected curved oral backing')
                side = smooth(abs(back[:,0]),.017,.032)
                back[:,2] -= .00072+.00252*side
                back[::2,2] -= .00227+.00069*side[::2]
            if kind in (1,15):
                lower_face(lods,1. if kind==15 else .48,warp,smooth)
            if kind in (1,15) and season==2:
                parka(lods,warp,smooth)
            for detail,surfaces in enumerate(lods[:2]):
                mesh = surfaces[0]
                height = float(cast.height[kind])
                if season==2 and kind in (8,20):
                    lower_lining(mesh,height,smooth)
                shoes(mesh,height,season==2)
                folk_shoes.finish(mesh,height,season==2,detail)
            if season==2:
                folk_shoes.far_boots(lods[2][0],height,kind,cast.dyes[kind])
            if season==0 and kind in (6,7,9,18,19):
                waistband(lods,warp,smooth)
