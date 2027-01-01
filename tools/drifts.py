"""Snow clearances and direction of existing pedestrian routes.

Positive distances are on the snow bank side of a ploughed edge. Store
directions in double-angle form so a path has the same tangent both ways.
"""
from pathlib import Path
import json
import cv2
import numpy as np

DATA = Path(__file__).resolve().parents[1] / 'data'


def image(name):
    return cv2.imdecode(np.frombuffer((DATA / (name+'.bin')).read_bytes(), 'u1'),
                        cv2.IMREAD_UNCHANGED)


def write(name, field):
    ok, raw = cv2.imencode('.png', field, [cv2.IMWRITE_PNG_COMPRESSION, 6])
    assert ok
    (DATA / (name+'.bin')).write_bytes(raw)
    print(name, field.shape, raw.size, 'bytes', flush=True)


def ploughed(name):
    return clearance(survey(name), name == 'exposure')


def survey(name):
    core = name == 'exposure'
    # Splat rasters are sampled at cell centres just like the terrain shader.
    src = image('splat1' if core else 'city_splat1')
    if core:
        src = cv2.resize(src, None, fx=2., fy=2., interpolation=cv2.INTER_LINEAR)
        # Match the two higher resolution insets including the blend between
        # the perimeter of the small pond and the south side of the park.
        for key,x0,z0,x1,z1 in (('linden',-164,-66,162,88),
                                ('park_surface',126,-240,370,-36),('park_family',-52,-392,140,-156)):
            old = src[2*(z0+1250):2*(z1+1250), 2*(x0+1100):2*(x1+1100)]
            detail = cv2.resize(image(key), (old.shape[1],old.shape[0]), interpolation=cv2.INTER_AREA)
            z,x = np.indices(old.shape[:2], dtype='f')
            edge = np.minimum(np.minimum(x,old.shape[1]-1-x),np.minimum(z,old.shape[0]-1-z))
            weight = np.clip((edge - 1.) / 7., 0, 1)
            if key == 'linden':
                old[:] = np.rint(old + (detail.astype('f')-old)*weight[:,:,None])
            else:
                if key=='park_surface':weight *= 1.-np.clip((x*.5+x0-291.)/28.,0,1)*np.clip((z*.5+z0+133.)/29.,0,1)
                old[:,:,1] = np.rint(old[:,:,1]+(detail[:,:,2].astype('f')-old[:,:,1])*weight)
    return src


def clearance(src, core):
    """Signed snow edge from a BGR survey at the exposure resolution."""
    hard = np.max(src[:,:,1:], axis=2)
    # A dirt footpath is compacted by walkers, with much less snow moved.
    hard = np.maximum(hard, (src[:,:,0]*.806).astype('u1'))
    del src
    cleared = np.uint8(hard > 109)
    inside = cv2.distanceTransform(cleared, cv2.DIST_L2, 5)
    outside = cv2.distanceTransform(1-cleared, cv2.DIST_L2, 5)
    outside -= inside
    del inside, cleared
    outside -= .5 * np.sign(outside)
    outside *= .5 if core else 2.
    # Preserve subpixel coverage at narrow paths before interpolating on GPU.
    band = (hard > 8) & (hard < 237)
    outside[band] = (109.-hard[band].astype('f'))*(.0063 if core else .0128)
    del hard, band
    return np.uint8(np.clip(outside * 48 + 127.5, 0, 255))


def footsteps():
    field = np.zeros((3500,4200,3),'f')
    routes = json.loads((DATA / 'footways.json').read_bytes())
    for route in routes:
        pts = (np.array(route['p'])+[3100,1850])*.5-.5
        for a,b in zip(pts,pts[1:]):
            dv = b-a
            l = np.linalg.norm(dv)
            if l <= .001:
                continue
            c,s = dv/l
            cv2.line(field, tuple(np.rint(a*256).astype(int)), tuple(np.rint(b*256).astype(int)),
                     (c*c-s*s,2*s*c,1.), 1, lineType=cv2.LINE_8, shift=8)
    # Convolution across nearby parallel paths. At crossings their axes
    # cancel out and individual patches use a less directional scuff.
    field = cv2.GaussianBlur(field,(7,7),.873)
    axes = np.uint8(np.clip(128+field[:,:,:2]*211.,1,255))
    write('snow_routes', np.dstack((np.zeros(field.shape[:2],'u1'),axes[:,:,1],axes[:,:,0])))


def main():
    cv2.setNumThreads(3)
    # Roads, yards and their trees are already placed. Paint only the
    # connections between the surveyed footways before clearing the snow.
    import crosswalk_aprons
    crosswalk_aprons.stamp(DATA)
    for name in ('exposure','city_exposure'):
        old = image(name)
        signed = ploughed(name)
        assert old.shape[:2] == signed.shape and signed.min()==0 and signed.max()==255
        data = np.dstack([old[:,:,:3], signed])
        write(name, data)
        del data,old,signed
    footsteps()


if __name__ == '__main__':
    main()
