"""Draws the fieldstone facing of the retaining wall opposite the embankment.

Everything is generated: no photograph goes into the game. Stone sizes, the
course of squared blocks on top and the colours follow
photogoroda.com/foto-98467 (date unknown). One tile is 10.24 x 2.56 m at
400 px/m. It repeats along the wall only. The lower 2.24 m is random rubble,
the band from 2.28 to 2.54 m is the top course.

tex/bankstone_d.png  colour
tex/bankstone_n.png  R, G slope of the face, B 0 in the mortar and 1 on a stone
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
from scipy.ndimage import label as label_

PX=400
W,H=4096,1024
BODY=896
rng=np.random.default_rng(98467)
MODE=('nearest','wrap')


def noise(h,sigma):
    a=gaussian_filter(rng.standard_normal((h,W)),sigma,mode=MODE)
    return a/a.std()


def fractal(h,start,octaves,fall=.55):
    out=np.zeros((h,W))
    for k in range(octaves):out+=noise(h,start/2**k)*fall**k
    return out/out.std()


def rubble(h):
    """Labels of random stones. Large ones are laid first, small ones fill in."""
    placed=[]
    for r in np.concatenate((np.linspace(.225,.15,1500),np.linspace(.15,.092,6400),np.linspace(.092,.055,13000))):
        x,y=rng.uniform(0,W/PX),rng.uniform(-.1,h/PX+.1)
        if placed:
            p=np.array(placed)
            dx=np.abs(p[:,0]-x)
            dx=np.minimum(dx,W/PX-dx)
            # A bed joint is tighter than an upright one: stones lie flat.
            if (np.hypot(dx,(p[:,1]-y)*1.27)<(p[:,2]+r)*.93).any():continue
        placed.append((x,y,r))
    yy,xx=np.mgrid[0:h,0:W]/PX
    xx=xx+.013*fractal(h,34,2)
    yy=yy+.011*fractal(h,34,2)
    first=np.full((h,W),9.)
    second=first.copy()
    label=np.zeros((h,W),int)
    for i,(x,y,r) in enumerate(placed):
        a=rng.normal(0,.21)
        dx=(xx-x+W/PX/2)%(W/PX)-W/PX/2
        dy=yy-y
        u=dx*np.cos(a)+dy*np.sin(a)
        v=dy*np.cos(a)-dx*np.sin(a)
        u/=rng.uniform(1.,1.32)
        v*=rng.uniform(1.03,1.3)
        # Between a circle and a square, so that corners meet squarely.
        d=(np.abs(u)**5+np.abs(v)**5)**.2-r*.93
        near=d<first
        second=np.where(near,first,np.minimum(second,d))
        label=np.where(near,i,label)
        first=np.minimum(first,d)
    return label,(second-first)*.5


def course(h):
    edges=[0.]
    while edges[-1]<W/PX-.62:edges.append(edges[-1]+rng.uniform(.21,.47))
    edges=np.array(edges)
    yy,xx=np.mgrid[0:h,0:W]/PX
    xx=xx+.006*fractal(h,26,2)+.02*(yy-.13)*np.sin(xx*11.)
    xx%=W/PX
    label=np.clip(np.searchsorted(edges,xx,'right')-1,0,len(edges)-1)
    left=edges[label]
    right=np.append(edges[1:],W/PX)[label]
    side=np.minimum(xx-left,right-xx)
    lie=np.minimum(yy,h/PX-yy)+.003*fractal(h,18,2)
    return label,np.minimum(side,lie)


def face(label,gap,mortar,palette,relief):
    h=label.shape[0]
    stone=gap>mortar*(1.+.35*noise(h,15))
    # Blur and cut again: every corner becomes round, chips stay.
    soft=gaussian_filter(stone.astype(float),5.2,mode=MODE)
    stone=(soft+.05*noise(h,3.1)>.55)&(gap>mortar*(.86+.17*noise(h,9)))
    # Crumbs left at the ends of a joint become pointing.
    marks,_=label_(stone)
    area=np.bincount(marks.ravel())
    stone&=area[marks]>900
    pad=128
    wide=np.pad(stone,((0,0),(pad,pad)),mode='wrap')
    inside=distance_transform_edt(wide)[:,pad:-pad]/PX
    n=label.max()+1
    big,mid,fine=fractal(h,42,3),fractal(h,11,3),fractal(h,2.6,2)
    yy,xx=np.mgrid[0:h,0:W]/PX
    # Each split face leans its own way.
    weight=np.maximum(np.bincount(label.ravel(),minlength=n),1)
    cy=np.bincount(label.ravel(),yy.ravel(),n)/weight
    turn=2*np.pi*xx/(W/PX)
    cx=np.arctan2(np.bincount(label.ravel(),np.sin(turn).ravel(),n),np.bincount(label.ravel(),np.cos(turn).ravel(),n))*W/PX/2/np.pi
    dx=(xx-cx[label]+W/PX/2)%(W/PX)-W/PX/2
    tilt=dx*rng.normal(0,.06,n)[label]+(yy-cy[label])*rng.normal(0,.07,n)[label]
    round_=1.-np.exp(-inside/.0125)
    height=np.where(stone,.0145*round_+tilt*round_+relief*(.0026*big+.00135*mid+.00033*fine)*round_
                    +rng.uniform(-.0035,.005,n)[label]*round_,.0009*mid+.0003*fine)
    height=gaussian_filter(height,.85,mode=MODE)
    gy,gx=np.gradient(np.pad(height,((0,0),(2,2)),mode='wrap'))
    gx,gy=gx[:,2:-2]*PX,gy[:,2:-2]*PX
    tone=np.array(palette,float)/255.
    pick=rng.choice(len(tone),n,p=[.27,.24,.17,.15,.1,.07])
    colour=(tone[pick]*rng.normal(1.,.052,(n,1)))[label]
    grit=noise(h,.75)
    colour=colour*(1.+.045*big+.021*mid+.021*fine+.026*grit)[...,None]
    # Ochre stains and pale scratches of the split face.
    stain=np.clip(big*.42+mid*.2-.45,0,1)[...,None]
    colour=colour*(1-stain*(1-np.array([.99,.93,.85])))
    pale=np.clip(mid*.55+fine*.6-1.5,0,1)[...,None]
    colour+=pale*.06
    colour*=(.8+.2*np.clip(inside/.022,0,1))[...,None]
    joint=np.array([137,119,101])/255.*(1.+.07*mid+.09*fine)[...,None]
    # Pointing lies back from the stones and collects dirt at their feet.
    outside=distance_transform_edt(~wide)[:,pad:-pad]/PX
    joint*=(.7+.22*np.clip(outside/.007,0,1))[...,None]
    cover=np.clip(gaussian_filter(stone.astype(float),.9,mode=MODE),0,1)
    out=joint*(1-cover[...,None])+colour*cover[...,None]
    normal=np.stack((.5-.5*np.clip(gx,-1.2,1.2)/1.2,.5-.5*np.clip(gy,-1.2,1.2)/1.2,cover),-1)
    return out,normal


def main():
    out=Path(__file__).resolve().parents[1]/'tex'
    colour=np.zeros((H,W,3))
    normal=np.zeros((H,W,3))
    warm=[(196,163,138),(205,175,152),(181,148,124),(199,166,149),(182,163,148),(192,158,125)]
    label,gap=rubble(BODY)
    print('stones',len(np.unique(label)))
    colour[H-BODY:],normal[H-BODY:]=face(label,gap,.0055,warm,1.)
    pale=[(212,187,166),(219,198,181),(200,173,152),(211,186,172),(198,183,170),(206,177,147)]
    label,gap=course(104)
    a,b=face(label,gap,.0062,pale,1.25)
    # y = 2.28 .. 2.54 m from the lower edge. The gaps continue the last row.
    top,bottom=H-1016,H-912
    colour[top:bottom],normal[top:bottom]=a,b
    colour[:top],normal[:top]=a[0],b[0]
    colour[bottom:H-BODY]=a[-1]
    normal[bottom:H-BODY]=b[-1]
    for name,im in (('d',colour),('n',normal)):
        Image.fromarray((np.clip(im,0,1)*255+.5).astype('u1')).save(out/f'bankstone_{name}.png',optimize=True)


if __name__=='__main__':main()
