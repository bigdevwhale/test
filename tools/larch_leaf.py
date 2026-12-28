"""Draw the four shoots of the larch foliage atlas, tex/larch.png.

Thin arching twigs with short tufts of soft needles. Everything is drawn
here, no photograph is used. The stem of each cell stands at the bottom.
"""
from pathlib import Path
import math
import random
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import uniform_filter

CELL=512
BIG=3

def shoot(rng):
    n=CELL*BIG
    im=Image.new('RGBA',(n,n),(0,0,0,0))
    d=ImageDraw.Draw(im)
    def tuft(x,y,ang,size):
        for _ in range(rng.randint(20,28)):
            a=ang+rng.gauss(0,.85)
            l=size*rng.uniform(.62,1.12)
            g=rng.random()
            c=(int(96+52*g),int(134+42*g),int(48+26*g),255)
            d.line([(x,y),(x+math.cos(a)*l,y+math.sin(a)*l)],fill=c,width=rng.choice((3,4,5)))
    def twig(x,y,ang,length,width,level):
        step=n*.0115
        bend=rng.uniform(-.018,.018) if level else 0.
        k=int(length/step)
        pts=[(x,y)]
        for i in range(k):
            ang+=bend+rng.gauss(0,.03)
            if level==0:ang+=(-math.pi/2-ang)*.12+(n*.5-x)/n*.05
            x+=math.cos(ang)*step;y+=math.sin(ang)*step
            pts.append((x,y))
        for i,(a,b) in enumerate(zip(pts,pts[1:])):
            w=max(4,int(width*(1-.75*i/max(k,1))))
            d.line([a,b],fill=(118,96,64,255),width=w)
        for i,p in enumerate(pts):
            f=i/max(k,1)
            if level==0 and i>4 and i%8==0 and f<.92:
                for s in (-1,1):
                    if rng.random()<.8:
                        twig(*p,ang+s*rng.uniform(.5,.95),length*(.5-.28*f)*rng.uniform(.6,1.08),width*.55,1)
            if i>2 and i%4==(level*2)%4 and rng.random()<.9:
                tuft(*p,ang+rng.choice((-1,1))*rng.uniform(.5,1.4),n*.033)
        tuft(*pts[-1],ang,n*.03)
    twig(n*.5,n*.995,-math.pi/2+rng.uniform(-.06,.06),n*.9,19,0)
    return im.resize((CELL,CELL),Image.LANCZOS)

def main():
    out=Image.new('RGBA',(CELL*2,CELL*2),(0,0,0,0))
    for i in range(4):
        cell=np.array(shoot(random.Random(410+i*7)))
        cell[:5]=0;cell[:,:5]=0;cell[:,-5:]=0
        out.paste(Image.fromarray(cell),(i%2*CELL,i//2*CELL))
    # Bleed the colour outwards, so mipmaps do not get a dark fringe.
    a=np.asarray(out).astype(float)
    rgb,w=a[...,:3]*(a[...,3:]/255),a[...,3:]/255
    for r in (4,16,48):
        blur=lambda q:uniform_filter(q,2*r+1,mode='constant')
        ww=blur(w[...,0])
        fill=np.stack([blur(rgb[...,i]) for i in range(3)],-1)/np.maximum(ww,1e-5)[...,None]
        m=(w[...,0]<.02)&(ww>1e-4)
        rgb[m]=fill[m];w[m]=1
    colour=np.where(w>0,rgb/np.maximum(w,1e-5),(110,140,60))
    a[...,:3]=np.where(a[...,3:]>250,a[...,:3],colour)
    Image.fromarray(a.clip(0,255).astype('uint8')).save(Path(__file__).resolve().parents[1]/'tex/larch.png')

if __name__=='__main__':main()
