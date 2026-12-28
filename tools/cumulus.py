"""Bake a looping summer cumulus volume for the Godot sky.

Axes are altitude / north-south / east-west. Physical step is 25 m.
The first channel holds droplets and the second a wide optical-density
estimate used for soft self-shadows. Used at all times of day.
"""
from pathlib import Path
import zlib
import struct
import numpy as np
from scipy import ndimage as nd

W,H=384,48
RNG=np.random.default_rng(539614)

def smooth(x):
    k=np.clip(x,0.,1.)
    return k*k*(3.-2*k)

def field(n,height=1):
    a=RNG.standard_normal((height,n,n)).astype(np.float32)
    b=nd.zoom(a,[H/height if height>1 else 1,W/n,W/n],mode='grid-wrap',grid_mode=True,order=3)
    return (b-b.mean())/b.std()

def cells(size):
    # A periodic cellular field formed from one jittered seed per cell.
    assert W%size==0
    ny=int(np.ceil(H/size))+2
    shape=(ny,W//size,W//size)
    centers=np.indices(shape).reshape(3,-1)
    centers=centers*size+RNG.integers(0,size,centers.shape)
    seeds=np.ones((ny*size,W,W),bool)
    seeds[tuple(centers)]=False
    padded=np.pad(seeds,[(0,0),(size,size),(size,size)],mode='wrap')
    d=nd.distance_transform_edt(padded)[size:size+H,size:size+W,size:size+W]
    return np.clip(.51-d.astype(np.float32)/size,-.636,.5)

def cumulus():
    alt=((np.arange(H,dtype=np.float32)+.5)/H)[:,None,None]
    mass=.62*field(5)+.661*field(11)+.34*field(24)+.136*field(54)
    band=.079+.017*field(7)+.012*field(31)
    turbulence=.205*field(19,3)+.101*field(39,5)+.054*field(87,11)
    billows=.945*cells(16)+.539*cells(8)+.316*cells(4)
    shape=mass*.585+turbulence+billows*(.86+.44*alt)-.278-np.power(alt,1.36)*1.642
    # Rolls at several scales interrupt the spherical edge of each billow.
    # Advect the field, not the sampled texture coordinates. This is free
    # at runtime and sunlight and shadow rays then see the very same folds.
    shape+=field(131,19)*.037
    coords=np.indices((H,W,W),dtype='f')
    for axis in (0,1,2):
        shift=1.86*field(16,3)+.61*field(39,8)+.304*field(81,14)+.149*field(174,24)
        if axis==0:
            shift*=.274+smooth(alt*4.)*.569
            coords[axis]=np.clip(coords[axis]+shift,0.,H-1.)
        else:
            coords[axis]+=shift
    folded=nd.map_coordinates(shape,coords,mode="grid-wrap",order=1)
    del coords
    # A thin condensation layer keeps the bases nearly level, while small
    # cellular rolls leave pockets of wet, sunlit air underneath.
    rainless=smooth((alt-band+billows*.056)/.112)*smooth((.982-alt)/.116)
    density=smooth((folded+.049)/.294)*rainless
    for gap in (0.,.14,.28,.62,.86):
        print(f'{gap:.2f} km   cover {(density[int(gap*(H-1))]>.10).mean():.3f}')
    print('Fraction covered viewed vertically',round(float((density.sum(axis=0)>1.8).mean()),3))
    smooth_density=nd.gaussian_filter(density,sigma=(1.11,1.17,1.17),mode=('constant','wrap','wrap'))
    under=nd.gaussian_filter(density,sigma=(3.19,3.54,3.54),mode=('constant','wrap','wrap'))
    body=smooth_density*.791+under*.209
    values=np.stack([density,body],axis=-1)
    out=np.rint(np.clip(values*255.,0,255)).astype('u1')
    blob=zlib.compress(out.tobytes(),7)
    print('Expanded',out.size,'stored',len(blob))
    p=Path(__file__).resolve().parents[1]/'data'/'cumulus.bin'
    p.write_bytes(b'VAP1'+struct.pack('<HH',W,H)+blob)

if __name__=='__main__':
    cumulus()
