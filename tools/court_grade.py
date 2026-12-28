"""Keep play pads and parking on a usable grade in the two city grids.

All work is offline. The raster constraints follow the footprint of a vehicle
(including the air between its front and rear contacts), not its centre pixel.
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd


def support(height,x,z,dx,dz):
    """Gradient at the axle centres, crossfall and residual at all four tyres."""
    f=complex(dx,dz)
    s=-1j*f
    p=complex(x,z)
    a=1.34*f
    b=.806*s
    front,back=height(p+a),height(p-a)
    pitch=(front-back)/2.68
    roll=(height(p+b)-height(p-b))/1.612
    mismatch=max(abs(height(p+i+b*j)-v-j*.806*roll)
                 for i,v in ((a,front),(-a,back)) for j in (-1,1))
    return math.hypot(pitch,roll),mismatch


def viable(height,x,z,a):
    grade,error=support(height,x,z,-math.sin(a),math.cos(a))
    return grade<.104 and error<.065

def fit(terrain,x0,z0,step,houses,layouts=None):
    """Relax the surface through each marked bay and play pad.

    Buildings, the city seam and areas outside the narrow apron stay fixed.
    A smooth falloff between the apron and the unchanged grid prevents the
    visible steps that occur with independently flattened parking boxes.
    """
    if layouts is None:
        from yard_surfaces import load
        layouts=load()
    rows,cols=terrain.shape
    scale=2
    factor=scale/step
    def canvas():
        im=Image.new("L",(cols*scale,rows*scale))
        return im,ImageDraw.Draw(im)
    field,ink=canvas()
    def outline(points):
        return [(round((x-x0)*factor),round((z-z0)*factor)) for x,z in points]
    def plate(x,z,w,d,a):
        c,s=math.cos(a),math.sin(a)
        return outline([(x+i*c-j*s,z+j*c+i*s) for i,j in
                        ((-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2))])
    for key,site in layouts.items():
        # Leave the hand-graded pocket park and its photo positions alone.
        if key=='8587':continue
        for kind,intensity in (('drive',43),('walk',30),('parking',210),('sand',240),('sport',240)):
            for points in site['layers'].get(kind,[]):
                if len(points)>2:ink.polygon(outline(points),intensity)
        for x,z,a in site.get('slots',[]):
            ink.polygon(plate(x,z,2.77,5.95,a),255)
    influence=nd.maximum_filter(np.asarray(field),size=3,mode='constant')[::scale,::scale].astype('f')/255.
    solids,pen=canvas()
    for b in houses:
        if b.get("poly"):pen.polygon(outline(b['poly']),255)
        else:pen.polygon(plate(*b['rect']),255)
    footprint=nd.maximum_filter(np.asarray(solids),size=3)[::scale,::scale]>0
    reach=nd.maximum_filter(influence,size=2*int(11.9/step)+1)
    free=(reach>0)&(~footprint)
    if step==4:
        # The 4 m grid shares boundary vertices with the detailed centre.
        free[int((-1250-z0)/step):int((950-z0)/step)+1,int((-1100-x0)/step):int((1500-x0)/step)+1]=False
    free[:2]=False
    free[-2:]=False
    free[:,:2]=False
    free[:,-2:]=False
    p=np.flatnonzero(free)
    if not len(p):return
    force=influence.ravel()
    reach=reach.ravel()[p]
    h=terrain.ravel().astype('f',copy=True)
    base=h[p].copy()
    # Discrete weighted membrane. Slope changes outside the new paved areas
    # are kept small and the existing street network remains continuous.
    damping=np.where(force[p]>.0,.013+(1.-force[p])*.088,.24).astype('f')
    limit=np.minimum(3.36,.29+reach*.83+force[p]*2.33)
    w=nd.gaussian_filter(influence,.68).ravel()
    edge=np.maximum(w,force)
    neighbors=[]
    total=damping.copy()
    for move in [1,-1,cols,-cols,cols+1,cols-1,-cols+1,-cols-1]:
        k=p+move
        intensity=.046+np.minimum(edge[p],edge[k])*1.15
        if abs(move)not in (1,cols):intensity*=.308
        neighbors.append((k,intensity))
        total+=intensity
    h0=damping*base
    for _ in range(72):
        value=h0.copy()
        for where,strength in neighbors:
            value+=h[where]*strength
        change=np.clip(value/total-base,-limit,limit)
        h[p]=.23*h[p]+.77*(base+change)
    terrain.flat[p]=h[p]
    print('Graded courtyards',step,'m grid',len(p),'height change',
          np.round(np.percentile(abs(h[p]-base),[50,95,100]),3),flush=True)
