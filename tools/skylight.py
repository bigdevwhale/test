"""Bake diffuse visibility at street level from the same world data as the game.

RGB stores cosine-weighted horizon occlusion, crown density and trunk contact.
The outskirts are sampled at 2 m and the center at 1 m. No cartography, baked
sun direction or time of day is part of these textures.
"""
from pathlib import Path
import math
import json
from time import perf_counter
import numpy as np
from numba import njit, prange, set_num_threads
import cv2

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
# Crown centre heights and projected leafy radii, in species order in canopy.py.
CENTRE = np.float32([10.3, 13.6, 8.3, 9.0, 7.8, 4.3, 2.8, 1.8, 6.3, 1.53, 6.8])
RADIUS = np.float32([3.34, 3.09, 2.61, 4.32, 4.12, 2.38, 1.79, 1.41, 3.75, 1.21, 3.17])
FILL = np.float32([.75, .68, 1., .86, .86, .63, .73, .63, .81, .67, .81])


def field(key, rows, columns):
    return np.fromfile(DATA / (key + ".bin"), "<f").reshape(rows, columns)


def on_centres(terrain):
    # Height samples sit on corners, light samples on pixel centres.
    rows, cols = terrain.shape
    x = (np.arange((cols-1)*2, dtype="f") + .5) * .5
    y = (np.arange((rows-1)*2, dtype="f") + .5) * .5
    return cv2.remap(terrain, *np.meshgrid(x, y), interpolation=cv2.INTER_LINEAR)


def blocks(ground, buildings, west, north, pitch):
    model = ground.copy()
    for b in sorted(buildings, key=lambda a: a["y"] + a["lv"] * 3):
        x, z, w, h, angle = b["rect"]
        if not (west-w-h < x < west+model.shape[1]*pitch+w+h
                and north-w-h < z < north+model.shape[0]*pitch+w+h):
            continue
        if b["poly"]:
            polygon = np.asarray(b["poly"])
        else:
            c, s = math.cos(angle), math.sin(angle)
            polygon = np.array([[-w,-h], [w,-h], [w,h], [-w,h]]) * .5
            polygon = polygon @ np.array([[c,s],[-s,c]]) + (x,z)
        pixel = ((polygon - (west, north)) / pitch - .5) * 32.
        top = b["y"] + max(3.55, b["lv"]*3.04 + (2.18 if b.get("hip") else .82))
        cv2.fillPoly(model, [np.rint(pixel).astype(np.int32)], top, shift=5)
    np.maximum(ground, model, out=model)
    return model


def polar(count, pitch):
    distances = [1,2,3,4,5,7,9,12,16,21,28,37,48,62]
    if pitch>1:
        distances = [1,2,3,4,6,8,11,15,20,27,34]
    rays = []
    for j in range(count):
        theta = math.tau*(j+.5)/count
        rays.append([(round(d*math.cos(theta)),round(d*math.sin(theta))) for d in distances])
    dx, dz = np.asarray(rays,dtype=np.int32).transpose(2,0,1).copy()
    norm = (1/(pitch*np.hypot(dx,dz))).astype(np.float32)
    return dx, dz, norm


@njit(cache=True, parallel=True, fastmath=True)
def integrate(ground, roofs, dx, dz, norm):
    """For a horizontal surface the blocked irradiance equals mean(sin(elevation)^2)."""
    height, width = ground.shape
    n, m = norm.shape
    shade = np.empty_like(ground)
    for z in prange(height):
        for x in range(width):
            y = ground[z,x]+np.float32(.24)
            blocked = np.float32(0.)
            for k in range(n):
                slope = np.float32(0.)
                for r in range(m):
                    a, b = x + dx[k,r], z + dz[k,r]
                    if 0 <= a < width and 0 <= b < height:
                        slope = max(slope,(roofs[b,a]-y)*norm[k,r])
                blocked += slope*slope/(1+slope*slope)
            shade[z,x] = blocked/n
    return shade


@njit(cache=True, fastmath=True)
def grow(x, z, h, radius, density, canopy, contact, treetops, pitch):
    """Integrate the projected solid angle of a porous crown. Near trees dominate."""
    rows, cols = canopy.shape
    for i in range(len(x)):
        ix, iz = x[i], z[i]
        # Smoothly saturating projected area, using a wider lobe near the trunk.
        hh = h[i]*h[i] + radius[i]*radius[i]*.32
        amount = radius[i]**2 * density[i] / hh
        extent = 2.60*math.sqrt(hh)
        span = extent / pitch
        cr = .47+.071*radius[i]
        for j in range(max(0,math.ceil(iz-span)),min(rows,math.floor(iz+span)+1)):
            for k in range(max(0,math.ceil(ix-span)),min(cols,math.floor(ix+span)+1)):
                d2 = ((j-iz)**2 + (k-ix)**2)*(pitch*pitch)
                if d2>=extent*extent:
                    continue
                rad = hh/(hh+d2)
                canopy[j,k] += amount * rad*rad * min(1., (extent**2-d2)/hh*.7)
                # Approximate the silhouette by the upper ellipsoid of each
                # crown. Alpha remains zero in gaps. A reflected ray can
                # pass across the street between two real trees.
                r2 = radius[i]*radius[i]
                if d2 < r2:
                    reach = min(h[i]*.91, max(h[i]*.5, radius[i]*1.18))
                    tip = h[i]+reach*math.sqrt(max(0.,1.-d2/r2))
                    treetops[j,k] = max(treetops[j,k],min(255,round(tip*8.)))
                if d2 < 9.:
                    contact[j,k] = max(contact[j,k],math.exp(-d2 / (2*cr*cr)))


def bake(heights, houses, trees, west, north, pitch, key):
    stamp = perf_counter()
    ground = on_centres(heights)
    height, width = ground.shape
    roofs = blocks(ground, houses, west, north, pitch)
    visibility = integrate(ground, roofs, *polar(24 if pitch==1 else 16, pitch))
    del roofs
    cv2.GaussianBlur(visibility,(5,5),.775,dst=visibility)
    print(key,"skyline",round(perf_counter()-stamp,2),flush=True)
    fx, fz = (trees[:,0]-west)/pitch-.5, (trees[:,2]-north)/pitch-.5
    use = (fx>=-49)&(fx<width+49)&(fz>=-49)&(fz<height+49)
    k = trees[use,3].astype(int)
    scale = trees[use,4]
    crown = np.zeros_like(ground)
    trunks = np.zeros_like(ground)
    tops = np.zeros(ground.shape,np.uint8)
    grow(fx[use],fz[use],CENTRE[k]*scale,RADIUS[k]*scale,FILL[k],crown,trunks,tops,pitch)
    np.negative(crown,out=crown)
    np.expm1(crown,out=crown)
    np.negative(crown,out=crown)
    buffers = [visibility,crown,trunks]
    for layer in buffers:
        assert np.isfinite(layer).all() and layer.min()>=0 and layer.max()<=1.00001
    print(key, "cover", [(round(float(a.mean()),3),round(float(a.max()),3)) for a in buffers])
    # The alpha channel holds metres above local ground in eighths of a metre.
    layers = np.empty((*ground.shape,4), np.uint8)
    layers[:,:,3] = tops
    for i,channel in enumerate(buffers):
        layers[:,:,2-i] = np.rint(channel*255)
    del ground,visibility,crown,trunks,buffers,channel,tops
    ok, packed = cv2.imencode(".png",layers,[cv2.IMWRITE_PNG_COMPRESSION,5])
    assert ok
    (DATA / (key+".bin")).write_bytes(packed.tobytes())
    print(key, width,height,packed.size,round(perf_counter()-stamp,2), "s",flush=True)


def main():
    set_num_threads(5)
    cv2.setNumThreads(3)
    buildings = []
    for name in ("world","city"):
        buildings.extend(json.loads((DATA/(name+".json")).read_bytes())["houses"])
    forest = np.vstack([np.fromfile(DATA/(key+".bin"),"<f").reshape(-1,6)
                        for key in ("trees","city_trees","avenue_trees")])
    core = field("height",1101,1301)
    bake(core,buildings,forest,-1100,-1250,1,"skylight")
    all_land = field("city_h",1751,2101)
    all_land[150:701,500:1151]=core[::2,::2]
    bake(all_land,buildings,forest,-3100,-1850,2,"city_light")


if __name__=="__main__":
    main()
