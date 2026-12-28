"""Directional occlusion and local metal wear for static public sculptures.

Rebuild after running the sculptors. All 64 depth maps are temporary. Runtime
uses two interpolated pairs per vertex and no extra render pass.
"""
from pathlib import Path
import math
import struct
import numpy as np
from numba import njit

DATA=Path(__file__).resolve().parents[1]/"data"
SIZE=790

@njit(cache=True)
def raster(points,faces,depth):
    res=len(depth)
    depth[:,:]=-10000.
    for i,j,k in faces:
        ax,ay,az=points[i]
        bx,by,bz=points[j]
        cx,cy,cz=points[k]
        area=(bx-ax)*(cy-ay)-(cx-ax)*(by-ay)
        if abs(area)<1.e-7: continue
        x1=max(0,math.ceil(min(ax,bx,cx)))
        x2=min(res-1,math.floor(max(ax,bx,cx)))
        y1=max(0,math.ceil(min(ay,by,cy)))
        y2=min(res-1,math.floor(max(ay,by,cy)))
        du=(cy-ay)/area
        dv=(ay-by)/area
        for y in range(y1,y2+1):
            u=(x1-ax)*du-(y-ay)*(cx-ax)/area
            v=(x1-ax)*dv+(y-ay)*(bx-ax)/area
            for x in range(x1,x2+1):
                if u>=-.00001 and v>=-.00001 and u+v<=1.00001:
                    z=az+u*(bz-az)+v*(cz-az)
                    if z>depth[y,x]: depth[y,x]=z
                u+=du
                v+=dv

@njit(cache=True)
def neighbors(vertices,normals,faces):
    n=len(vertices)
    ridge=np.zeros(n)
    wt=np.zeros(n)
    for i,j,k in faces:
        for a,b in ((i,j),(j,k),(k,i)):
            d=vertices[b]-vertices[a]
            slope=np.dot(normals[b]-normals[a],d)/max(math.sqrt(np.dot(d,d)),.00001)
            ridge[a]+=slope
            ridge[b]+=slope
            wt[a]+=1.
            wt[b]+=1.
    ridge/=np.maximum(wt,1.)
    return ridge

@njit(cache=True)
def diffuse(x,faces,steps):
    for _ in range(steps):
        out=x*4.
        wt=np.ones(len(x))*4.
        for a,b,c in faces:
            for i,j in ((a,b),(b,c),(c,a)):
                for k in range(x.shape[1]):
                    out[i,k]+=x[j,k]
                    out[j,k]+=x[i,k]
                wt[i]+=1.
                wt[j]+=1.
        for i in range(len(x)):
            for k in range(x.shape[1]):
                x[i,k]=out[i,k]/wt[i]


def finish(p,n,faces):
    middle=.5*(p.max(axis=0)+p.min(axis=0))
    scale=(SIZE*.5-3)/np.linalg.norm(p-middle,axis=1).max()
    pts=(p-middle)*scale
    samples=64
    score=np.zeros((len(p),3))
    total=np.zeros_like(score)
    zmap=np.empty((SIZE,SIZE),np.float32)
    for i in range(samples):
        y=2*(i+.5)/samples-1.
        a=i*math.pi*(3-math.sqrt(5))
        r=math.sqrt(max(.0,1.-y*y))
        w=np.array([math.cos(a)*r,y,math.sin(a)*r])
        u=np.array([-math.sin(a),0,math.cos(a)])
        v=np.cross(w,u)
        q=np.ascontiguousarray(pts@np.stack([u,v,w]).T+SIZE*.5)
        raster(q,faces,zmap)
        xy=np.rint(q[:,:2]).astype(np.int32)
        d=zmap[xy[:,1],xy[:,0]]-q[:,2]
        cos=np.maximum(n@w,0.)
        # Discard raster footprint and self-shadow bias on tilted surfaces.
        bias=.955/np.maximum(cos,.083)
        blocked=np.clip((d-bias)*1.47,0,1)
        w0=cos*(.84+y*.44)
        w1=cos*(max(y,.0)**2)
        w2=cos*(.35+.65*abs(y))
        total[:,0]+=w0
        total[:,1]+=w1
        total[:,2]+=w2
        score[:,0]+=w0*blocked
        score[:,1]+=w1*blocked
        score[:,2]+=w2*blocked*(1.-np.exp(-np.maximum(d-bias,0.)/(.024*scale)))
    amount=score/np.maximum(total,.001)
    detail=neighbors(p,n,faces)
    result=np.column_stack([1.-amount[:,0],np.clip(.5+detail*.913,0.,1.),
                            1.-amount[:,1],amount[:,2]])
    diffuse(result,faces,3)
    result[:,1]=np.clip(.65*result[:,1]+.35*(.5+detail*1.07),0.,1.)
    assert np.isfinite(result).all() and result.max()<1.001 and result.min()>=-.0001
    return result.astype("<f4")


def main():
    records=sorted(DATA.glob("*.meshbin"))
    output=DATA/"bronze.tmp"
    with output.open("wb") as stream:
        stream.write(b"OXI1")
        stream.write(struct.pack("<I",len(records)))
        for item in records:
            with item.open("rb") as f:
                count,index_count=struct.unpack("<II",f.read(8))
                p=np.fromfile(f,"<f4",count*3).reshape(-1,3).astype(float)
                n=np.fromfile(f,"<f4",count*3).reshape(-1,3).astype(float)
                faces=np.fromfile(f,"<i4",index_count).reshape(-1,3)
            assert np.max(faces)<count and np.min(faces)>=0
            name=item.stem.encode("utf8")
            stream.write(struct.pack("<II",len(name),count))
            stream.write(name)
            data=finish(p,n,faces)
            print(item.stem,count,np.round(np.percentile(data[:,0],[2.,50.,98.]),3),flush=True)
            data[:,:2].copy().tofile(stream)
            data[:,2:].copy().tofile(stream)
    output.replace(DATA/"bronze.bin")

if __name__=="__main__":
    main()
