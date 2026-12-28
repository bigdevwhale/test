"""Spatial weather data. Red is overhead clearance, green is lateral wheel
wear, blue is the signed distance from the edge of a motor road. Uses the
same triangulated roofs as the game, including small shelters and arcades.
Run tests/raincover.gd after baking the static scene and before this utility.
Alpha stores the signed plough clearance baked by drifts.py.
"""
from pathlib import Path
import math
import struct
import numpy as np
from numba import njit
import cv2
import district_mesh as district
import drifts
from skylight import blocks

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data"


def roof_samples():
    triangles = []
    with (ROOT / 'build/roofs.tmp').open('rb') as f:
        while h := f.read(8):
            n, m = struct.unpack('<II',h)
            xyz = np.frombuffer(f.read(n),'<f').reshape(-1,3)
            ids = np.frombuffer(f.read(m),'<i').reshape(-1,3)
            if not len(ids):
                continue
            t = xyz[ids]
            a, b = t[:,1]-t[:,0], t[:,2]-t[:,0]
            area = np.abs(a[:,0]*b[:,2]-b[:,0]*a[:,2])
            # Wires and pipes are long and thin: no roof, yet one may hit a cell centre.
            long_ = np.sqrt((np.stack((a,b,b-a))[:,:,[0,2]]**2).sum(2)).max(0)
            triangles.append(t[(area>.046)&(area>.12*long_)])
    return np.concatenate(triangles)


@njit(cache=True)
def raster(faces, origin_x, origin_z, pitch, model):
    rows, cols = model.shape
    for a,b,c in faces:
        ax,az = (a[0]-origin_x)/pitch-.5, (a[2]-origin_z)/pitch-.5
        bx,bz = (b[0]-origin_x)/pitch-.5, (b[2]-origin_z)/pitch-.5
        cx,cz = (c[0]-origin_x)/pitch-.5, (c[2]-origin_z)/pitch-.5
        x1, x2 = max(0,math.ceil(min(ax,bx,cx))), min(cols-1,math.floor(max(ax,bx,cx)))
        z1, z2 = max(0,math.ceil(min(az,bz,cz))), min(rows-1,math.floor(max(az,bz,cz)))
        if x1>x2 or z1>z2:
            continue
        tx,tz = bx-ax,bz-az
        ux,uz = cx-ax,cz-az
        norm = tx*uz-ux*tz
        if abs(norm) < 1.e-6:
            continue
        for z in range(z1,z2+1):
            for x in range(x1,x2+1):
                u = ((x-ax)*uz-(z-az)*ux)/norm
                v = ((z-az)*tx-(x-ax)*tz)/norm
                if u>=-.00001 and v>=-.00001 and u+v<=1.00001:
                    model[z,x] = max(model[z,x],a[1]+u*(b[1]-a[1])+v*(c[1]-a[1]))


@njit(cache=True)
def lane_field(roads, west, north, pitch, shape):
    tracks = np.zeros(shape,np.uint8)
    margin = np.zeros(shape,np.uint8)
    for x1,z1,x2,z2,width,one_way in roads:
        x1, z1, x2, z2 = x1-west,z1-north,x2-west,z2-north
        dx,dz = x2-x1,z2-z1
        length2 = dx*dx+dz*dz
        if length2 < .1:
            continue
        edge = width*.5
        pad = edge+2.7
        offset = 0. if one_way else min(2.42,max(1.38,edge*.49))
        sigma = .366 if pitch<1. else .707
        for z in range(max(0,math.floor((min(z1,z2)-pad)/pitch)),
                       min(shape[0],math.ceil((max(z1,z2)+pad)/pitch))):
            for x in range(max(0,math.floor((min(x1,x2)-pad)/pitch)),
                           min(shape[1],math.ceil((max(x1,x2)+pad)/pitch))):
                rx,rz = (x+.5)*pitch-x1,(z+.5)*pitch-z1
                t = (rx*dx+rz*dz)/length2
                f = min(1.,max(.0,t))
                d = math.hypot(rx-dx*f,rz-dz*f)
                if d>=pad:
                    continue
                value = max(0,min(255,round(126+(edge-d)*48.)))
                margin[z,x] = max(margin[z,x],value)
                side = min(abs(d-.125*width),abs(d-.375*width)) if width>11. else abs(d-offset)
                r = (side-.784)/sigma
                fade = max(.0,1.-abs(t-f)*math.sqrt(length2)/1.34)
                opacity = (.729*math.exp(-.748*r*r)+.271*math.exp(-.497*side*side))*fade
                tracks[z,x] = max(tracks[z,x],round(255*opacity))
    return tracks,margin


def generate(name, height, pitch, step, west, north, faces, roads):
    # Regular grid nodes are on corners. Use sub-cell ground heights for
    # clearance, so a steep slope is not mistaken for a roof.
    nx, nz = height.shape[1]-1,height.shape[0]-1
    w, h = round(nx*step/pitch), round(nz*step/pitch)
    x,y = np.arange(w,dtype='f'),np.arange(h,dtype='f')
    ground = cv2.remap(height,*np.meshgrid((x+.5)*pitch/step,(y+.5)*pitch/step),cv2.INTER_LINEAR)
    model = blocks(ground,district.city["houses"],west,north,pitch)
    raster(faces,west,north,pitch,model)
    clearance = model-ground
    del model,ground
    # Skip low furniture, retaining walls and bridges just above the grade.
    clearance[clearance<1.47] = 0
    above = np.rint(np.clip(clearance*6,0,255)).astype(np.uint8)
    del clearance
    wear, margin = lane_field(roads,west,north,pitch,(h,w))
    ok, packed = cv2.imencode(".png",cv2.merge([margin,wear,above,drifts.ploughed(name)]),[cv2.IMWRITE_PNG_COMPRESSION,5])
    assert ok
    path = OUT/(name+".bin")
    path.write_bytes(packed.tobytes())
    print(path.name,w,h,packed.size,"bytes; covered m²",round((above>0).sum()*pitch*pitch))
    assert above.max()>65 and wear.max()>113 and margin.max()>199


def main():
    cv2.setNumThreads(3)
    pieces = roof_samples()
    roads = []
    for way in district.ways.values():
        tags=way.get("tags",{})
        h = tags.get("highway")
        if h not in ("residential","service","tertiary","primary","secondary","unclassified"): continue
        if tags.get("surface") in ("dirt","earth","ground","unpaved","sand"): continue
        pts = [district.nodes[k] for k in way['nodes'] if k in district.nodes]
        w = district.road_width(tags,district.widths.get(h,9.5))
        for a,b in zip(pts,pts[1:]):
            roads.append((a.real,a.imag,b.real,b.imag,w,h=="service" or tags.get('oneway')=='yes'))
    print("Triangle count",len(pieces),"street segments",len(roads),flush=True)
    roads = np.array(roads)
    generate("exposure",district.ground,.5,2.,-1100.,-1250.,pieces,roads)
    generate("city_exposure",district.terrain,2.,4.,district.w0,district.z0,pieces,roads)


if __name__=="__main__":
    main()
