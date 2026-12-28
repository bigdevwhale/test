"""Transverse street grades and continuous approaches over the DEM.

Smooth centre-line heights, join their levels at intersections, then blend
across a shoulder. The inner map already grades its main routes. In the
outer city the road bed overrides abrupt changes at house foundations.
"""
from math import ceil, hypot
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree

def road_width(tags,default):
    """Pairs of traffic lanes by both footbridges on Chaikovskogo."""
    if tags.get("highway")=="secondary" and tags.get("lanes")=="4" and tags.get("oneway") not in ("yes","-1"):
        return 13.2
    # One narrow lane between the grass by No. 7 and the cars at the market.
    if tags.get("name")=="улица Гафиатуллина":
        return 6.2
    return default

def apply(g,x0,z0,resolution,lines,core=None):
    rows,cols=g.shape
    scale=float(resolution)
    source=nd.gaussian_filter(g,14./resolution)
    points=[]
    widths=[]
    for path,width in lines:
        if width<5.4:continue
        for (x,z),(b,e) in zip(path,path[1:]):
            if max(x,b)<x0-18 or max(z,e)<z0-18 or min(x,b)>x0+cols*scale+18 or min(z,e)>z0+rows*scale+18:continue
            n=max(1,ceil(hypot(b-x,e-z)/2.))
            points.extend((x+(b-x)*i/n,z+(e-z)*i/n)for i in range(n+1))
            widths.extend([width*.5]*(n+1))
    v=np.asarray(points)
    w=np.array(widths)
    # From a single smoothed height field at junctions. No ordering advantage
    # for the last side street processed.
    h=nd.map_coordinates(source,[(v[:,1]-z0)/scale,(v[:,0]-x0)/scale],order=1,mode='nearest')
    if core is not None:
        # Match the actual heights at the inner seam during interpolation.
        cx,cz,right,bottom=core
        dist=np.hypot(np.maximum(np.maximum(cx-v[:,0],v[:,0]-right),0),
                      np.maximum(np.maximum(cz-v[:,1],v[:,1]-bottom),0))
        bias=np.clip((26-dist)/24.,0,1)
        h+=bias*(nd.map_coordinates(g,[(v[:,1]-z0)/scale,(v[:,0]-x0)/scale],
                                   order=1,mode='nearest')-h)
    tree=cKDTree(v)
    for begin in range(0,rows,72):
        end=min(rows,begin+72)
        z,x=np.mgrid[begin:end,0:cols]
        q=np.column_stack([x.ravel()*resolution+x0,z.ravel()*resolution+z0])
        distance,idx=tree.query(q,k=1,distance_upper_bound=16.)
        select=np.isfinite(distance)
        if core is not None:
            inside=(q[:,0]>=cx)&(q[:,0]<=right)&(q[:,1]>=cz)&(q[:,1]<=bottom)
            select&=~inside
            edge_dist=np.hypot(np.maximum(np.maximum(cx-q[:,0],q[:,0]-right),0),
                               np.maximum(np.maximum(cz-q[:,1],q[:,1]-bottom),0))
        if not select.any():continue
        ds,idx=tree.query(q[select],k=8)
        blend=np.clip(1.-(ds-w[idx]-1.12)/9.21,0,1)
        k=blend.max(axis=1)
        k=k*k*(3.-2*k)
        weights=blend*blend/np.maximum(ds,2.38)
        target=np.sum(weights*h[idx],axis=1)/np.maximum(weights.sum(axis=1),1e-12)
        strip=g[begin:end].reshape(-1)
        if core is not None:k*=np.clip(edge_dist[select]/15.,0,1)
        strip[select]+=k*(target-strip[select])
