"""Two stepped blocks and the junction at the old blue city marker."""
import math
import numpy as np

# x,z, footprint, axis, level of each entrance (west to east), side toward avenue
TOWERS={
    28936727:(898.4323,949.89,156.2926,11.9443,.7549,(-8.04,-5.51,-3.02,-1.23,.035,.272),1),
    28937028:(841.2779,1005.6038,157.2252,11.6189,.7287,(-7.65,-5.38,-2.53,-.42,.84,.891),-1)
}
STORES=(95610136,95610139,298751146,303943084)

def at(block,u,v):
    x,z,_,_,angle,_,_=block
    return (x+u*math.cos(angle)-v*math.sin(angle),z+u*math.sin(angle)+v*math.cos(angle))

def outlines():
    return [[at(b,s*b[2]*.5,t*b[3]*.5) for s,t in ((-1,-1),(-1,1),(1,1),(1,-1))]
            for b in TOWERS.values()]

def grade(g,x0,z0,res,outer=False):
    # The north ends cross the 2 m / 4 m terrain join. Fit the same cubic
    # inside both domains. Preserve the existing common row at the seam.
    for block in TOWERS.values():
        x,z,w,h,ang,levels,side=block
        i,j=int((x-x0)/res),int((z-z0)/res)
        r=114//res
        sl=np.s_[max(j-r,0):min(j+r,g.shape[0]),max(i-r,0):min(i+r,g.shape[1])]
        zz,xx=np.ogrid[sl]
        dz,dx=zz*res+z0-z,xx*res+x0-x
        c,s=math.cos(ang),math.sin(ang)
        u=dx*c+dz*s
        v=dz*c-dx*s
        dist=np.hypot(np.maximum(abs(u)-w*.5-.34,0),np.maximum(abs(v)-h*.5-2.,0))
        k=np.clip(1.-dist/11.48,0,1)
        if outer:k*=np.clip((zz*res+z0-950.)/1.,0,1)
        cell=w/len(levels)
        # Gentle ramps at the party walls, almost level aprons before doors.
        coord=np.clip(u/cell+2.5,0.,4.99999)
        a=coord.astype(int)
        blend=np.clip(((coord-a)-.278)/.444,0.,1.)
        y=np.array(levels)[a]+np.diff(levels)[a]*blend*blend*(3.-2*blend)
        g[sl]+=(y-g[sl])*k*k*(3.-2*k)

def walks():
    for b in TOWERS.values():
        w=b[2]
        side=b[-1]
        yield [at(b,-w*.5-3.1,-side*10.1),at(b,w*.5+3.1,-side*10.1)],3.
        yield [at(b,-w*.5-1.6,side*10.4),at(b,w*.5+1.6,side*10.4)],2.3
        for j in range(6):
            u=(j-2.5)*w/6.
            yield [at(b,u,-side*5.7),at(b,u,-side*15.)],3.08

def paving(aprons,entries,drives,parking):
    entries.extend(walks())
    # The walk by No. 33 leaves the detailed area half way along the house
    # (pan:kb33, May 2025, and the owner). In front of No. 35 it is estimated.
    entries.append(([(481.1,600.8),(510.4,627.8),(546.5,661.),(583.,694.9),(616.7,726.6),(618.8,731.2)],2.1))
    parking.extend([
        [(892.2,1082.4),(921.7,1057.6),(947.1,1083.4),(952.2,1093.),
         (930.5,1095.3),(920.,1105.),(910.,1115.),(901.,1099.)],
        [(964.2,1049.3),(1010.7,1012.4),(1024.1,1015.2),(1034.7,1056.6),
         (1021.3,1072.3),(1003.8,1079.2),(991.6,1068.),(995.,1060.),(985.,1048.),
         (972.6,1057.6)]
    ])
    aprons.extend([[(948.1,1009.),(971.,1029.7),(963.,1038.7),(939.7,1017.)],
                   [(984.2,1037.),(1001.1,1054.5),(987.,1067.),(971.,1050.7)]])
    drives.extend([([(1020.,1066.),(1045.,1072.)],6.4), ([(992.,1056.),(994.,1076.)],5.3),
                   ([(915.,1098.),(889.,1119.)],5.9)])

def clear_trees(trees):
    keep=np.ones(len(trees),bool)
    for x,z,w,h,a,*_ in TOWERS.values():
        dx=trees[:,0]-x;dz=trees[:,2]-z
        u=dx*math.cos(a)+dz*math.sin(a)
        v=dz*math.cos(a)-dx*math.sin(a)
        keep&=~((abs(u)<w*.5+2.6)&(abs(v)<h*.5+5.9))
    return trees[keep]

def tower(m,bid,add,rng):
    # Bake stepped, warm white masonry with a vertical terracotta end motif,
    # recessed stair glazing and two banks of alternating enclosed loggias.
    block=TOWERS[bid]
    x,z,w,h,angle,levels,street=block
    axis=complex(math.cos(angle),math.sin(angle))
    size=w/6.
    for i,base in enumerate(levels):
        middle=complex(x,z)+axis*((i-2.5)*size)
        top=base+26.729
        def pos(a,c):return middle+axis*complex(a,c)
        def prism(center,u,width,depth,low,high,c,roof='787376',kind=5):
            p=[center+u*complex(width*s*.5,depth*t*.5) for s,t in [(-1,-1),(-1,1),(1,1),(1,-1)]]
            for a,b in zip(p,p[1:]+p[:1]):m.wall(a,b,low,high-low,c,kind)
            m.roof(p,high,roof)
        outline=[pos(s*size*.5,t*h*.5) for s,t in [(-1,-1),(-1,1),(1,1),(1,-1)]]
        for j,(a,b) in enumerate(zip(outline,outline[1:]+outline[:1])):
            u=(b-a)/abs(b-a)
            out=u*1j
            center=(a+b)*.5
            m.wall(a,b,base-2.72,3.54,'897d70',5)
            if j in (0,2):
                m.wall(a,b,base+.82,25.909,'e4d7bf',1)
                if (i==0 and j==0) or (i==5 and j==2):
                    # Blind gables with a stepped crest and inlaid brick ribs.
                    for k in range(-2,3):
                        line=center+u*(1.674*k)+out*.062
                        half=.156 if abs(k)<2 else .294
                        m.wall(line-u*half,line+u*half,base+3.42,19.5,'a55d4b',0)
                    for k in range(12):
                        line=center+out*.067
                        half=3.745-.303*k
                        m.wall(line-u*half,line+u*half,base+22.9+k*.146,.146,'b56854',0)
                    for k in range(3):
                        line=center+out*.126
                        half=.277-.075*k
                        m.wall(line-u*half,line+u*half,base+23.234+k*.109,.108,'efe5cf',0)
            else:
                street_face=(1 if j==1 else -1)==street
                step=size/9.
                for k in range(9):
                    line=a+u*(k+.5)*step
                    paint='eadfc7' if k not in (0,8) else 'e4d5b9'
                    if k==4 and not street_face:paint='9d604e'
                    m.wall(line-u*step*.5,line+u*step*.5,base+.82,25.909,paint,1,step)
                    if k in ((1,2,6,7) if street_face else (1,7)):
                        for level in range(1,9):
                            add(0 if rng.random()<.196 else 1,line+out*.018,base+.82+level*2.88,u,1.097,1.054,.94)
                    elif k==4 and not street_face:
                        add(2,line+out*.018,base, u,1.125)
                        prism(line, u,4.14,3.927,top+.212,top+2.267,'cabda5')
                    elif rng.random()<.41:
                        add(5,line+u*1.164+out*.051,base+2.56+rng.randint(0,8)*2.88,u)
                for k in (0,3,6,9):
                    line=a+u*(k*step+(.141 if k==0 else -.141 if k==9 else 0))+out*.034
                    m.wall(line-u*.125,line+u*.125,base+.82,25.909,'aa6652',0)
                    if k in (0,9):add(8,line+out*.07,base,u,1,26.76)
            m.wall(a,b,top,.511,'d3c7b9',5)
        m.roof(outline,top+.501,'78746f')
        for s in (-1,1):
            prism(middle+axis*(s*7.14+street*1.872j),axis,1.89,.831,top+.316,top+1.454,'aa8974')
