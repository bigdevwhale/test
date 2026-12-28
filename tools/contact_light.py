"""Bake diffuse contact shadows from the game's own static geometry.

The camera samples a moving square of tiles instead of allocating a texture
the size of the city. Distances are in metres. Four ranges of object height
use different penumbra radii. Neither sunlight nor moving vehicles are baked.
Run the Godot "shots=obstacles" test first.
"""
from pathlib import Path
import math
import os
import struct
import time
import zlib
import cv2
import numpy as np
from numba import njit

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'data'
TILE=24
DENSITY=16
EXTENT=TILE*DENSITY
GUTTER=48
PAD=GUTTER/DENSITY
SIZE=EXTENT+GUTTER*2
MIN=-256
N=512


@njit(cache=True)
def ground(x,z,core,outer):
    h=core
    if -1100<=x<=1500 and -1250<=z<=950:
        col=(x+1100)*.5
        row=(z+1250)*.5
    else:
        h=outer
        col=(x+3100)*.25
        row=(z+1850)*.25
    col=max(0.,min(col,h.shape[1]-1.001))
    row=max(0.,min(row,h.shape[0]-1.001))
    i,j=int(col),int(row)
    u,v=col-i,row-j
    return ((1.-v)*(h[j,i]*(1.-u)+h[j,i+1]*u)+
            v*(h[j+1,i]*(1.-u)+h[j+1,i+1]*u))


@njit(cache=True)
def project(pos,ids,models,core,outer):
    out=np.empty((len(models)*len(ids),3,3),np.float32)
    count=0
    relative=np.empty_like(pos)
    for m in models:
        # A repeated shape often contains small, expensive objects high up.
        # Reject the entire placement before transforming all of its vertices.
        if len(models)>1:
            y0=m[1,3]-ground(m[0,3],m[2,3],core,outer)
            if y0>10. or y0< -10.:continue
        for i in range(len(pos)):
            a,b,c=pos[i]
            x=m[0,0]*a+m[0,1]*b+m[0,2]*c+m[0,3]
            y=m[1,0]*a+m[1,1]*b+m[1,2]*c+m[1,3]
            z=m[2,0]*a+m[2,1]*b+m[2,2]*c+m[2,3]
            relative[i,0]=x
            relative[i,1]=z
            relative[i,2]=y-ground(x,z,core,outer)
        for ia,ib,ic in ids:
            ax,az,ah=relative[ia]
            bx,bz,bh=relative[ib]
            cx,cz,ch=relative[ic]
            lo=min(ah,bh,ch)
            hi=max(ah,bh,ch)
            if hi<.064 or lo>3.64:continue
            w=max(ax,bx,cx)-min(ax,bx,cx)
            d=max(az,bz,cz)-min(az,bz,cz)
            if max(w,d)<.022 and hi-lo<.074:continue
            if max(w,d)>212 or not math.isfinite(w+d+hi+lo):continue
            if hi<.181 and hi-lo<.068 and w+d>.92:continue
            if abs((bx-ax)*(cz-az)-(bz-az)*(cx-ax))>14. and hi<.48:continue
            for k in range(3):
                out[count,0,k]=relative[ia,k]
                out[count,1,k]=relative[ib,k]
                out[count,2,k]=relative[ic,k]
            count+=1
    return out[:count].copy()


def triangles():
    core=np.fromfile(OUT/'height.bin','<f').reshape(1101,1301)
    outer=np.fromfile(OUT/'city_h.bin','<f').reshape(1751,2101)
    with (ROOT/'build/contact.tmp').open('rb') as f:
        while h:=f.read(12):
            n,m,k=struct.unpack('<III',h)
            xyz=np.frombuffer(f.read(n),'<f').reshape(-1,3)
            ids=np.frombuffer(f.read(m),'<i').reshape(-1,3)
            transforms=np.frombuffer(f.read(k),'<f').reshape(-1,3,4)
            assert len(ids) and ids.min()>=0 and ids.max()<len(xyz)
            # Avoid a large allocation on the many identical window frames.
            step=max(1,269000//len(ids))
            for a in range(0,len(transforms),step):
                rows=project(xyz,ids,transforms[a:a+step],core,outer)
                if len(rows):yield rows


@njit(cache=True)
def distribute(tris):
    # A compact inverted index avoids materialising triangles several times.
    windows=np.empty((len(tris),4),np.int16)
    counts=np.zeros(N*N,np.int32)
    for i,tri in enumerate(tris):
        ax,az,_=tri[0]
        bx,bz,_=tri[1]
        cx,cz,_=tri[2]
        x1=max(MIN,math.floor((min(ax,bx,cx)-PAD)/TILE))
        x2=min(MIN+N-1,math.floor((max(ax,bx,cx)+PAD)/TILE))
        z1=max(MIN,math.floor((min(az,bz,cz)-PAD)/TILE))
        z2=min(MIN+N-1,math.floor((max(az,bz,cz)+PAD)/TILE))
        windows[i]=x1,x2,z1,z2
        for z in range(z1,z2+1):
            for x in range(x1,x2+1):
                counts[(z-MIN)*N+x-MIN]+=1
    starts=np.empty(N*N+1,np.int32)
    starts[0]=0
    for i in range(N*N):
        starts[i+1]=starts[i]+counts[i]
    table=np.empty(starts[-1],np.int32)
    counts[:]=starts[:-1]
    for i in range(len(tris)):
        x1,x2,z1,z2=windows[i]
        for z in range(z1,z2+1):
            for x in range(x1,x2+1):
                k=(z-MIN)*N+x-MIN
                table[counts[k]]=i
                counts[k]+=1
    return starts,table


@njit(inline="always")
def ink(m,z,x,y,alpha):
    if y<.036 or y>3.63:return
    layer=0 if y<.262 else 1 if y<.824 else 2 if y<1.817 else 3
    if layer==0 and y<.12:alpha*=.39+5.08*y
    if alpha>m[layer,z,x]:
        m[layer,z,x]=min(255,int(alpha+.5))


@njit(cache=True)
def line(m,x1,z1,y1,x2,z2,y2):
    # Project nearly vertical triangles as line segments, in particular on
    # narrow fences and the feet of furniture. Coverage follows subpixels.
    dx=x2-x1
    dz=z2-z1
    dy=y2-y1
    steps=max(1,min(3200,math.ceil(max(abs(dx),abs(dz),abs(dy)*3.1))))
    for i in range(steps+1):
        u=i/steps
        y=y1+dy*u
        if y<.036 or y>3.63:continue
        x=x1+u*dx
        z=z1+u*dz
        a,b=math.floor(x),math.floor(z)
        if a<0 or a>=SIZE-1 or b<0 or b>=SIZE-1:continue
        fx,fz=x-a,z-b
        ink(m,b,a,y,302*(1.-fx)*(1.-fz))
        ink(m,b,a+1,y,302*fx*(1.-fz))
        ink(m,b+1,a,y,302*(1.-fx)*fz)
        ink(m,b+1,a+1,y,302*fx*fz)


@njit(cache=True)
def bake(faces,indices,x0,z0):
    masks=np.zeros((4,SIZE,SIZE),np.uint8)
    for i in indices:
        f=faces[i]
        ax,az,ah=f[0]
        bx,bz,bh=f[1]
        cx,cz,ch=f[2]
        ax,az=(ax-x0)*DENSITY-.5,(az-z0)*DENSITY-.5
        bx,bz=(bx-x0)*DENSITY-.5,(bz-z0)*DENSITY-.5
        cx,cz=(cx-x0)*DENSITY-.5,(cz-z0)*DENSITY-.5
        x1,x2=max(0,math.ceil(min(ax,bx,cx))),min(SIZE-1,math.floor(max(ax,bx,cx)))
        z1,z2=max(0,math.ceil(min(az,bz,cz))),min(SIZE-1,math.floor(max(az,bz,cz)))
        dx,dz=bx-ax,bz-az
        ux,uz=cx-ax,cz-az
        area=dx*uz-ux*dz
        if abs(area)<2.82 or max(ah,bh,ch)-min(ah,bh,ch)>.094:
            line(masks,ax,az,ah,bx,bz,bh)
            line(masks,bx,bz,bh,cx,cz,ch)
            line(masks,cx,cz,ch,ax,az,ah)
        if abs(area)<.00001:continue
        for z in range(z1,z2+1):
            for x in range(x1,x2+1):
                u=((x-ax)*uz-(z-az)*ux)/area
                v=((z-az)*dx-(x-ax)*dz)/area
                if u>=-.00001 and v>=-.00001 and u+v<=1.00001:
                    ink(masks,z,x,ah+u*(bh-ah)+v*(ch-ah),255.)
    return masks

def softness(layers):
    # The first portion is the ground socket. Wider, lower-frequency terms
    # stand in for the solid angle blocked by material up to head height.
    close=cv2.GaussianBlur(layers[0],(5,5),.786)
    narrow=cv2.GaussianBlur(cv2.dilate(layers[0],None),(13,13),2.25)
    def soft(a,r):
        b=cv2.resize(a,(SIZE//r,SIZE//r),interpolation=cv2.INTER_AREA)
        b=cv2.GaussianBlur(b,(19,19),2.93)
        return cv2.resize(b,(SIZE,SIZE),interpolation=cv2.INTER_LINEAR)
    low=cv2.max(layers[0],layers[1])
    middle=soft(cv2.dilate(low,None),2)
    high=soft(cv2.max(low,layers[2]),4)
    broad=soft(cv2.max(layers[2],layers[3]),6)
    out=cv2.addWeighted(close,.56,narrow,.31,0.)
    out=cv2.addWeighted(out,1.,middle,.434,0.)
    out=cv2.addWeighted(out,1.,high,.287,0.)
    out=cv2.addWeighted(out,1.,broad,.208,0.)
    # Quantisation improves compression of the smooth, very dim tails.
    return ((out[GUTTER:-GUTTER,GUTTER:-GUTTER]+np.uint16(2)).clip(0,255).astype('u1') & 252)


def main():
    cv2.setNumThreads(1)
    start=time.monotonic()
    faces=np.concatenate(list(triangles()))
    print('Contact caster triangles',len(faces),round(time.monotonic()-start,1),flush=True)
    offsets,table=distribute(faces)
    tiles=np.flatnonzero(np.diff(offsets))
    print('Covering',len(tiles),'cells and',len(table),'face visits',flush=True)
    records=[]
    tmp=ROOT/'build/contact_light.tmp'
    with tmp.open('wb') as f:
        f.write(struct.pack('<4sHHI',b'SHD1',TILE,DENSITY,len(tiles)))
        f.seek(12+12*len(tiles))
        for i,k in enumerate(tiles):
            x,z=k%N+MIN,k//N+MIN
            indices=table[offsets[k]:offsets[k+1]]
            layers=bake(faces,indices,x*TILE-PAD,z*TILE-PAD)
            if layers.max()<6:continue
            image=softness(layers)
            if image.max()<8:continue
            content=zlib.compress(image.tobytes(),4)
            records.append((x,z,f.tell(),len(content)))
            f.write(content)
            if i%1500==1:print('Tiles',i,'time',round(time.monotonic()-start,1),flush=True)
        f.seek(8)
        f.write(struct.pack('<I',len(records)))
        for row in records:f.write(struct.pack('<hhII',*row))
    assert len(records)>300
    result=OUT/'contact_light.bin'
    os.replace(tmp,result)
    print('Contact atlas',len(records),'tiles',round(result.stat().st_size/1e6,2),'MB',round(time.monotonic()-start,1),'s')


if __name__=='__main__':
    main()
