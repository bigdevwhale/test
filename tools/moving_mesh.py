"""Small offline mesh builder for original, articulated street objects.

Godot expects clockwise winding. Each patch has a row axis V and a column
axis U. UV2 is reserved for joint information. Different materials can share
one surface and one draw call by storing their selectors in the colour.
"""
from pathlib import Path
import math
import struct
import numpy as np

OUT=Path(__file__).resolve().parents[1]/'data'
X,Y,Z=np.eye(3)
def vec(x,y,z):
    return np.array([x,y,z],float)

def normal(x):
    return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1.e-10)

def colour(s,kind=1.):
    return np.array([*(k/255 for k in bytes.fromhex(s)),kind],float)

def coords(*args):
    return np.stack(np.broadcast_arrays(*args),axis=-1)

def rotation(axis,theta):
    x,y,z=normal(np.array(axis))
    k=np.array([[0,-z,y],[z,0,-x],[-y,x,0]])
    return np.eye(3)+np.sin(theta)*k+(1-np.cos(theta))*(k@k)

def frame(d):
    # Right-handed orthonormal basis with the given normal.
    d=normal(np.array(d))
    x=normal(np.cross(Y if abs(d[1])<.9 else Z,d))
    return x,np.cross(d,x),d

def uvgrid(cols,rows):
    return np.linspace(0,1,cols+1)[None,:],np.linspace(0,1,rows+1)[:,None]

class Mesh:
    def __init__(self):
        self.v=[]
        self.t=[]
        self.n=0
        self.joint=(0,0)

    def patch(self,points,col,out=None,seam=False,uv=None,normals=None,axis=None,flip=False):
        p=np.asarray(points,float)
        rows,cols,_=p.shape
        if not (rows>1 and cols>1):raise ValueError(p.shape)
        if normals is None:
            v,u=np.gradient(p,axis=(0,1))
            if seam:
                u[:,0]=u[:,-1]=.5*(p[:,1]-p[:,-2])
            normals=np.cross(u,v)
        else:normals=np.array(normals,float)
        if out is not None:
            if np.ndim(out)==1:flip=bool(np.sum(normals*np.array(out))<0)
            else:flip=bool(np.sum(normals*np.asarray(out))<0)
        if flip:normals=-normals
        n=normal(normals)
        if uv is None:
            u0,v0=uvgrid(cols-1,rows-1)
            uv=coords(u0,v0)
        def spread(attribute,d):
            return np.broadcast_to(np.asarray(attribute,float),(rows,cols,d))
        if axis is None:axis=self.joint
        data=np.concatenate([p,n,spread(uv,2),spread(axis,2),spread(col,4)],axis=2)
        self.v.append(data.reshape(-1,14))
        i=np.arange(rows*cols).reshape(rows,cols)[:-1,:-1].ravel()+self.n
        a=np.stack([i,i+cols,i+1,i+1,i+cols,i+cols+1],axis=1).reshape(-1,3)
        self.t.append(a[:,::-1] if flip else a)
        self.n+=rows*cols

    def quad(self,a,b,c,d,col,out=None):
        self.patch([[a,b],[d,c]],col,out)

    def box(self,m,sizes,col,basis=np.eye(3)):
        u,v,w=np.array(sizes)*.5
        a,b,c=np.array(basis).T*np.array([[u],[v],[w]])
        for i,j,k in [(a,b,c),(b,c,a),(c,a,b)]:
            for d in (-1,1):
                f=np.asarray(m)+d*k
                self.quad(f-i-j,f+i-j,f+i+j,f-i+j,col,d*k)

    def tube(self,path,r,col,sides=8,close=False,caps=False):
        p=np.array(path,float)
        if close and np.linalg.norm(p[0]-p[-1])>.000001:p=np.vstack([p,p[:1]])
        if np.isscalar(r):r=np.full(len(p),r)
        r=np.array(r)[:,None,None]
        tangent=np.gradient(p,axis=0)
        if close:tangent[0]=tangent[-1]=p[1]-p[-2]
        tangent=normal(tangent)
        up=np.zeros_like(tangent)
        up[0]=frame(tangent[0])[0]
        for j in range(1,len(p)):
            up[j]=normal(up[j-1]-tangent[j]*np.dot(tangent[j],up[j-1]))
        side=np.cross(tangent,up)
        theta=np.linspace(0,math.tau,sides+1)[None,:,None]
        normals=up[:,None,:]*np.cos(theta)+side[:,None,:]*np.sin(theta)
        q=p[:,None,:]+normals*r
        self.patch(q,col,normals,seam=True)
        if caps:
            for side,index in [(-1,0),(1,-1)]:
                self.disk(p[index],tangent[index]*side,float(r[index,0,0]),col,sides)

    def disk(self,center,direction,r,col,n=12):
        a,b,d=frame(direction)
        t=np.linspace(0,math.tau,n+1)[:,None]
        outer=center+r*(a*np.cos(t)+b*np.sin(t))
        ring=np.stack([outer,np.broadcast_to(center,outer.shape)])
        self.patch(ring,col,normals=np.broadcast_to(d,ring.shape))

    def ellipsoid(self,m,r,col,cols=12,rows=6,basis=np.eye(3)):
        u,v=uvgrid(cols,rows)
        a,b=math.tau*u,(v-.5)*math.pi
        surf=coords(np.sin(a)*np.cos(b),np.sin(b),np.cos(a)*np.cos(b))
        self.patch(m+(surf*r)@basis.T,col,normals=(surf/np.array(r))@basis.T,seam=True)

    def arrays(self):
        v=np.vstack(self.v).astype('<f4')
        tri=np.vstack(self.t).astype('<i4')
        # Omit collapsed triangles on the axis and at ellipsoid poles.
        a,b,c=v[tri,:3].transpose(1,0,2)
        tri=tri[np.linalg.norm(np.cross(b-a,c-a),axis=1)>1.e-9]
        assert np.isfinite(v).all() and len(tri)>0 and tri.min()>=0 and tri.max()<len(v)
        lengths=np.linalg.norm(v[:,3:6],axis=1)
        if np.any(lengths<.1):
            # A normal on a collapsed ring uses the adjacent triangles.
            bad=lengths<.1
            g=np.zeros_like(v[:,:3])
            a,b,c=v[tri,:3].transpose(1,0,2)
            fn=normal(np.cross(c-a,b-a))
            for j in range(3):np.add.at(g,tri[:,j],fn)
            v[bad,3:6]=normal(g[bad])
            v[np.linalg.norm(v[:,3:6],axis=1)<.25,3:6]=Y
        return v,tri

    def save(self,file):
        v,tri=self.arrays()
        file.write(struct.pack('<II',len(v),tri.size))
        for lo,hi in [(0,3),(3,6),(6,8),(8,10),(10,14)]:file.write(v[:,lo:hi].tobytes())
        file.write(tri.tobytes())
        return (len(v),len(tri))
