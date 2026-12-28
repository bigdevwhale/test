"""Large pale stones, for the low wall by the pitch and the slope of the Lower Pond.

Generated like tools/bankstone.py, no photograph goes into the game. Sizes and
colours follow the panoramas of 25 May 2025 (cars at 627.9,-86 and 659.5,-85.4):
buff grey blocks 0.4-0.9 m wide, uneven, partly smeared with mortar.
One tile is 10.24 x 5.12 m at 200 px/m and repeats along the wall only.
"""
from pathlib import Path
import numpy as np
from PIL import Image
import bankstone as b

b.PX,b.W=200,2048
b.rng=np.random.default_rng(6595854)
H=1024


def rubble(h):
    placed=[]
    for r in np.concatenate((np.linspace(.46,.3,900),np.linspace(.3,.19,3000),np.linspace(.19,.1,6000))):
        x,y=b.rng.uniform(0,b.W/b.PX),b.rng.uniform(-.2,h/b.PX+.2)
        if placed:
            p=np.array(placed)
            dx=np.abs(p[:,0]-x)
            dx=np.minimum(dx,b.W/b.PX-dx)
            if (np.hypot(dx,(p[:,1]-y)*1.3)<(p[:,2]+r)*.93).any():continue
        placed.append((x,y,r))
    yy,xx=np.mgrid[0:h,0:b.W]/b.PX
    xx=xx+.021*b.fractal(h,30,3)
    yy=yy+.019*b.fractal(h,30,3)
    first=np.full((h,b.W),9.)
    second=first.copy()
    label=np.zeros((h,b.W),int)
    span=b.W/b.PX
    for i,(x,y,r) in enumerate(placed):
        a=b.rng.normal(0,.13)
        dx=(xx-x+span/2)%span-span/2
        dy=yy-y
        u=(dx*np.cos(a)+dy*np.sin(a))/b.rng.uniform(1.,1.35)
        v=(dy*np.cos(a)-dx*np.sin(a))*b.rng.uniform(1.05,1.35)
        d=(np.abs(u)**6+np.abs(v)**6)**(1/6)-r*.93
        near=d<first
        second=np.where(near,first,np.minimum(second,d))
        label=np.where(near,i,label)
        first=np.minimum(first,d)
    return label,(second-first)*.5


def main():
    label,gap=rubble(H)
    print('stones',len(np.unique(label)))
    tones=[(196,186,168),(184,175,158),(207,197,178),(182,172,154),(200,184,160),(194,183,164)]
    colour,normal=b.face(label,gap,.011,tones,1.5)
    # The joint is nearly as pale as the stone, and mortar has run over it.
    cover=normal[...,2]
    joint=np.array((168,157,138))/255.*(1+.05*b.fractal(H,6,3))[...,None]
    smear=np.clip((b.fractal(H,46,4)+.35*b.fractal(H,9,2)-.72)*2.2,0,1)
    k=np.maximum((1-cover)*.72,smear*.8)[...,None]
    colour=colour*(1-k)+joint*k
    flat=(smear*.75)[...,None]
    normal[...,:2]=normal[...,:2]*(1-flat)+.5*flat
    normal[...,2]=np.maximum(cover,smear*.7)
    out=Path(__file__).resolve().parents[1]/'tex'
    for name,im in(('d',colour),('n',normal)):
        Image.fromarray((np.clip(im,0,1)*255+.5).astype('u1')).save(out/f'palestone_{name}.png',optimize=True)


if __name__=='__main__':main()
