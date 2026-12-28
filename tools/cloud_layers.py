"""Additional periodic fields for the Leninogorsk atmosphere.

Detail repeats inside each billow. The lower deck is independent of the
fair-weather field, with denser air at low condensation levels. The high
ice veil has elongated filaments stretched by the wind.
"""
import struct
import zlib
from pathlib import Path

import numpy as np
from scipy import ndimage as nd


OUT = Path(__file__).resolve().parents[1] / 'data'


def normal(field):
    return (field-field.mean())/max(1.e-6, field.std())


def ramp(x):
    t = np.clip(x, 0., 1.)
    return t*t*(3.-2*t)


def noise(rng, grid, shape):
    a = rng.standard_normal(grid, dtype='f')
    ratio = [s/g for s, g in zip(shape, grid)]
    return normal(nd.zoom(a, ratio, grid_mode=True, mode="grid-wrap", order=3))


def cellular(rng, n, size):
    assert n % size == 0
    count = n//size
    centres = np.indices((count,)*3).reshape(3,-1)
    centres = centres*size + rng.integers(0,size,centres.shape)
    sites = np.ones((n,)*3, bool)
    sites[tuple(centres)] = False
    margin = (slice(size,size+n),)*3
    d = nd.distance_transform_edt(np.pad(sites,size,mode="wrap"))[margin]
    return normal(-d.astype('f'))


def pack(name, rg):
    assert np.isfinite(rg).all()
    raw = np.rint(255*np.clip(rg,0.,1.)).astype('u1')
    depth = raw.shape[0] if raw.ndim == 4 else 1
    assert raw.shape[-3] == raw.shape[-2] and raw.shape[-1] == 2
    blob = struct.pack("<4sHH", b'ATM1', raw.shape[-2], depth) + zlib.compress(raw.tobytes(),7)
    (OUT / (name+'.bin')).write_bytes(blob)
    print(name, raw.shape, len(blob), "bytes")


def erosion():
    rng = np.random.default_rng(79516)
    n = 96
    def f(j):
        return noise(rng,(j,)*3,(n,)*3)
    # Smoother eddies on the dense side of the interface. On its dry
    # side fine cooling filaments experience a second level of shearing.
    flow = .52*f(6) + .38*f(15) + .17*f(36)
    cellular_field = cellular(rng,n,16)+.616*cellular(rng,n,8)+.316*cellular(rng,n,4)
    detail = normal(cellular_field*.81+flow*.734+f(73)*.21)
    pack("cloud_erosion",np.stack([.50+.171*detail, .50+.183*normal(flow)],axis=-1))


def scud():
    rng = np.random.default_rng(1985917)
    n, h = 224, 28
    shape = (h,n,n)
    alt = ((np.arange(h,dtype='f')+.5)/h)[:,None,None]
    def f(k,j=None):
        return noise(rng,(k,j or k),(n,n))
    def t(k,z):
        return noise(rng,(z,k,k),shape)
    pressure = .68*f(4,3)+.348*f(7,6)+.229*f(13,11)
    curl = .686*f(24,16)+.414*f(43,27)+.197*f(117,63)
    turbulence = .597*t(13,3)+.292*t(34,7)+.143*t(83,14)
    mass = .743*pressure+.269*curl+.237*turbulence
    # Local condensation level and top of the deck both vary with the
    # pressure field. Under a front, torn low fragments precede the rain.
    base = .367-.17*np.tanh(pressure)-.049*curl
    lift = alt-base+.097*turbulence
    envelope = ramp((alt-.02)/.109)*ramp((.968-alt)/.173)
    ceiling = .725+.164*np.tanh(pressure)+.085*turbulence
    bank = ramp((mass+1.24)/1.352)*ramp((lift+.034)/.217)*ramp((ceiling-alt)/.138)
    wisps = ramp((mass+.143)/1.038)*ramp((turbulence-.13)/.711)
    wisps *= ramp((lift+.214)/.063)*ramp((.02-lift)/.131)
    rho = np.maximum(bank, .43*wisps)*envelope
    blurred = nd.gaussian_filter(rho,sigma=(1.34,2.1,2.1),mode=("constant","wrap","wrap"))
    pack("rain_deck",np.stack([rho,blurred],axis=-1))


def ice():
    rng = np.random.default_rng(7135461)
    n = 1024
    def f(x,y):
        return noise(rng,(y,x),(n,n))
    row,col = np.indices((n,n),dtype='f')
    # Curl elongated streaks around the boundary of each high-altitude band.
    # Small vortices break the band into wisps even close to the zenith.
    side = .037*f(4,4)+.011*f(13,11)+.0042*f(34,28)+.00161*f(81,66)+.00086*f(201,176)
    up = .058*f(6,4)+.017*f(13,9)+.0053*f(32,27)+.0023*f(67,49)+.00099*f(164,139)
    coords = np.array([row+side*n,col+up*n])
    def bent(a):
        return nd.map_coordinates(a,coords,mode='grid-wrap',order=1)
    body = .54*f(5,9)+.373*f(14,32)+.286*f(47,57)
    fibres = .559*f(14,78)+.326*f(39,183)+.214*f(78,366)+.117*f(171,628)
    cloud = bent(body+.76*fibres)
    # A delicate ripple train at the north horizon on short summer nights.
    amplitude = bent(f(13,6))
    wave = np.sin((row/n+side*.132)*np.pi*104+amplitude*1.38)
    fine = np.sin((row/n+side*.173)*np.pi*173+amplitude*3.44)
    ribbons = .471*cloud+.34*bent(fibres)+wave*(.215+.035*amplitude)+fine*.135
    pack("ice_filaments",np.stack([ramp((cloud-.394)/1.524),
                                  ramp((ribbons-.071)/1.284)],axis=-1))


if __name__ == '__main__':
    erosion()
    scud()
    ice()
