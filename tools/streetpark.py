"""Heightfield for the 2024 skate plaza on Lyzhnaya.

The elevations are estimates. Profile vertices are in metres, not texels.
There is one baked surface for foot contact, the render model and the rails.
"""
import numpy as np
from shapely import contains_xy
from shapely.geometry import Polygon
from scipy import ndimage as nd
import struct
from pathlib import Path

STEP=.125
z,x=np.mgrid[-12:12.01:STEP,-21:21.01:STEP]
# Western edge and gaps in the parapet towards the plaza.
border=[(-19.96,9.78),(-19.56,6.43),(-19.39,3.98),(-19.28,-7.12),(-18.93,-8.19),
        (-17.91,-8.55),(-14.97,-8.17),(-12.98,-8.75),(-7.49,-9.41),(-4.37,-10.25),
        (-2.79,-10.31),(.813,-9.491),(2.09,-11.82),(5.07,-11.82),(6.34,-9.55),
        (11.54,-9.71),(13.389,-8.26),(15.554,-5.84),(17.753,-2.61),
        (19.07,.624),(19.64,4.09),(19.78,8.981),(16.56,9.543),(11.61,9.927),
        (3.219,10.03),(-7.,9.947),(-14.,9.747)]
boundary=Polygon(border)
solid=contains_xy(boundary,x,z)
def area(points):
    return contains_xy(Polygon(points),x,z)
def on_edge(points,d,s):
    cnt=area(points)
    dist=nd.distance_transform_edt(cnt)*STEP
    return np.clip((dist-s)/d,0.,1.)
def quarter(k):
    return 1-np.sqrt(np.maximum(0,1-np.minimum(k*.958,1.)**2))
def smooth(k):
    return k*k*(3.-2*k)

# A rolled quarter pipe on the north side and a shallow bank to the south.
inward=nd.distance_transform_edt(solid)*STEP

right=np.clip((x-8.76)/3.,0.,1.)
left=np.clip((-12.6-x)/3.,0.,1.)
curb=np.clip((3.56-nd.gaussian_filter(inward,3.16))/2.94,0.,1.)
rise=quarter(curb)*1.95*left*np.clip((1.-z)*.74,0,1)
rise=np.maximum(rise,1.187*curb*right*np.clip((-z+.3)*.51,0,1))
corner=on_edge([(-21.,-1.),(-16.94,-1.),(-13.33,2.52),(-13.33,8.22),(-17.142,8.58),
                (-19.287,7.777),(-21.,6.894)],1.9,-.08)
rise=np.maximum(rise,.876*smooth(corner))
hump=on_edge([(-15.053,-4.65),(-11.574,-8.834),(-6.803,-11.8),(1.922,-8.97),
              (-1.712,-6.188),(-6.4,-5.121),(-10.52,-3.489)],1.91,.176)
rise=np.maximum(rise,.835*smooth(hump))
# Central low octagonal volcano feature and broad double inclines.
u=(x-2.97)*.901+(z+2.012)*.434
v=(z+2.012)*.901-(x-2.97)*.434
r=np.maximum.reduce([abs(u)/2.81,abs(v)/3.161,abs(u+v)/4.199,abs(u-v)/4.199])
rise=np.maximum(rise,.618*smooth(np.clip((1.13-r)*1.274,0,1)))
bank=on_edge([(-15.039,-1.654),(-7.21,-6.127),(-4.82,-4.761),
              (-1.759,2.172),(-1.85,8.417),(-10.154,8.417),(-8.04,5.46),
              (-7.503,.733),(-13.421,2.536)],1.879,.075)
rise=np.maximum(rise,.698*bank)
raised=on_edge([(4.028,-.705),(10.2,-4.064),(15.256,-1.754),(18.379,.844),
                (18.7,7.264),(15.134,8.487),(5.222,8.475)],2.016,.03)
rise=np.maximum(rise,raised*1.04)
shelf=on_edge([(7.876,.716),(11.7,-2.107),(14.897,-.125),(15.659,1.859),
               (15.538,6.01),(8.683,6.092),(8.671,3.449)],1.17,.029)
rise-=np.minimum(rise,smooth(shelf)*.757)
# Flat exit by the spectator benches. A low kerb turns into a rounded hump.
end=np.clip((z-4.555)*.351,0.,1.)
rise=np.maximum(rise,end*.213*np.clip((9.104-z)*1.019,0.,1.))
clear=np.clip((nd.gaussian_filter(inward,2.76)-.086)/1.14,0,1)
y=np.where(solid,.106+nd.gaussian_filter(rise,2.02)*smooth(clear),-.24)
dz,dx=np.gradient(y,STEP,STEP)
n=np.dstack([-dx,np.ones_like(x),-dz])
n/=np.linalg.norm(n,axis=-1)[:,:,None]
p=np.dstack([x,y,z])
i=np.arange(y.size).reshape(y.shape)
a,b,c,d=i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]
inside=solid[:-1,:-1]|solid[:-1,1:]|solid[1:,1:]|solid[1:,:-1]
triangles=np.stack((a,b,c,a,c,d),axis=-1)[inside].reshape(-1)
out=Path(__file__).resolve().parents[1]/'data'/'streetpark.bin'
with out.open('wb') as f:
    f.write(struct.pack('<IIfI',y.shape[1],y.shape[0],STEP,len(triangles)))
    for a in (p,n):f.write(a.astype('<f4').tobytes())
    f.write(triangles.astype('<i4').tobytes())
print('Skate plaza',y.shape,len(triangles)//3,'triangles, maximum height',round(np.max(y),2))
