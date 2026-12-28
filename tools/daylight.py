"""Spectral atmosphere with diffuse multiple-scattering lookup table for a spherical atmosphere.

All lengths are in km. Tabulated coordinates are azimuth from the sun, the
sine of the elevation of the viewing ray, and the sine of the sun elevation.
The parameterisation reserves more precision around the horizon and twilight.
The sun disc, clouds, day/night adaptation and local weather remain dynamic.
"""
from pathlib import Path
import math
import struct
import zlib
import numpy as np
from numba import njit, prange, set_num_threads

BASE, TOP, EYE = 6360.,6460.,6360.28
# Earth-like medium as in Hillaire 2020, table 1.
MOLECULE = np.array([.005802,.013558,.033100])
AEROSOL = .003996
HAZE = .004440
OZONE = np.array([.000650,.001881,.000085])
NS, NA = 1536, 384
NX, NY, NZ = 120, 96, 80
ZENITH_SHIFT = -.25


@njit(inline="always")
def profile(h):
    return math.exp(-h/8.), math.exp(-h/1.2), max(0.,1.-abs(h-25.)/15.)


@njit(inline="always")
def distance_to_space(origin, y):
    p = origin*y
    return math.sqrt(p*p+TOP*TOP-origin*origin)-p


@njit(parallel=True, cache=True)
def sun_filter():
    """Light from outside the atmosphere. The planet casts a shadow at dusk."""
    result = np.zeros((NA,NS,3))
    for j in prange(NA):
        h = (j/(NA-1))**2*100.
        radius = BASE+h
        for i in range(NS):
            y = ZENITH_SHIFT+(1.-ZENITH_SHIFT)*i/(NS-1)
            if y < 0 and radius**2*(1.-y*y) < BASE**2:
                continue
            length = distance_to_space(radius,y)
            mol = aer = ozo = 0.
            for k in range(96):
                a, b = length*(k/96.)**2, length*((k+1)/96.)**2
                t = (a+b)*.5
                altitude = math.sqrt(radius**2+t*t+2.*radius*t*y)-BASE
                r, m, o = profile(altitude)
                mol += r*(b-a)
                aer += m*(b-a)
                ozo += o*(b-a)
            for c in range(3):
                result[j,i,c] = math.exp(-MOLECULE[c]*mol-HAZE*aer-OZONE[c]*ozo)
    return result


@njit(inline="always")
def interpolate(through, altitude, up, channel):
    a = min(NA-1.00001, math.sqrt(altitude*.01)*(NA-1))
    b = max(0.,min(NS-1.00001,(up-ZENITH_SHIFT)/(1.-ZENITH_SHIFT)*(NS-1)))
    i,j = int(a),int(b)
    da,db = a-i,b-j
    return ((1.-da)*((1.-db)*through[i,j,channel]+db*through[i,j+1,channel])
            +da*((1.-db)*through[i+1,j,channel]+db*through[i+1,j+1,channel]))


# The mean incident sky radiance for secondary scattering.  The lookup is
# over local sun elevation and altitude, not tied to any ground camera.
AM, SM = 53, 121
GROUND = np.array([.146, .168, .143])


@njit(inline="always")
def sky_source(a, h, sun_up, channel):
    y = min(AM-1.00001, math.sqrt(max(.0, h*.01))*(AM-1))
    v = math.copysign(math.sqrt(abs(sun_up)), sun_up)
    x = max(.0, min(SM-1.00001, (.37+.63*v)*(SM-1)))
    i, j = int(y), int(x)
    w, f = y-i, x-j
    return ((1.-w)*((1.-f)*a[i,j,channel]+f*a[i,j+1,channel])
            +w*((1.-f)*a[i+1,j,channel]+f*a[i+1,j+1,channel]))


@njit(parallel=True, cache=True, fastmath=True)
def secondary(through):
    result = np.zeros((AM, SM, 3))
    # Equal areas on the incident sphere. Only half the azimuth is needed
    # because the radiation field is symmetric about the solar plane.
    ny, nx, steps = 22, 10, 25
    for j in prange(AM):
        altitude = 100.*(j/(AM-1))**2
        origin = BASE+altitude
        for k in range(SM):
            v = (k/(SM-1)-.37)/.63
            sy = math.copysign(v*v,v)
            sx = math.sqrt(max(.0,1-sy*sy))
            for c in range(3):
                incident, recycled = 0., 0.
                for i in range(ny):
                    dy = (i+.5)*2./ny-1.
                    dx = math.sqrt(1.-dy*dy)
                    projection = origin*dy
                    gap = BASE*BASE-origin*origin*(1.-dy*dy)
                    terrain = dy < 0 and gap >= 0
                    if terrain:
                        length = max(.0,-projection-math.sqrt(gap))
                    else:
                        length = distance_to_space(origin,dy)
                    for a in range(nx):
                        align = sy*dy+sx*dx*math.cos((a+.5)*math.pi/nx)
                        rayleigh = 3.*(1.+align*align)/(16.*math.pi)
                        g = .798
                        mie = 3.*(1.-g*g)*(1.+align*align)/(8.*math.pi*(2.+g*g)*(1.+g*g-2*g*align)**1.5)
                        visibility = 1.
                        for step in range(steps):
                            # Refine the intervals near either end of the
                            # ray, as down-going segments end in dense air.
                            t0=length*(.5-.5*math.cos(step*math.pi/steps))
                            t1=length*(.5-.5*math.cos((step+1)*math.pi/steps))
                            t=(t0+t1)*.5
                            d=math.sqrt(origin*origin+t*t+2.*t*projection)
                            h=max(.0,d-BASE)
                            sunlight=interpolate(through,h,(origin*sy+align*t)/d,c)
                            r,m,o=profile(h)
                            extinction=MOLECULE[c]*r+HAZE*m+OZONE[c]*o
                            atten=math.exp(-(t1-t0)*extinction)
                            segment=visibility*(1.-atten)/extinction
                            incident+=segment*sunlight*(rayleigh*MOLECULE[c]*r+mie*AEROSOL*m)
                            recycled+=segment*(MOLECULE[c]*r+AEROSOL*m)
                            visibility*=atten
                        if terrain:
                            ground_up=(origin*sy+align*length)/BASE
                            sun_at_ground=interpolate(through,0.,ground_up,c)
                            incident+=visibility*GROUND[c]*sun_at_ground*max(.0,ground_up)/math.pi
                            recycled+=visibility*GROUND[c]
                ratio=min(.96,recycled/(ny*nx))
                result[j,k,c]=incident/(ny*nx)/(1.-ratio)
    return result


@njit(parallel=True, cache=True, fastmath=True)
def table(through, diffuse):
    result = np.zeros((NZ,NY,NX,3),np.float32)
    for k in prange(NZ):
        v = (k/(NZ-1)-.37)/.63
        sy = math.copysign(v*v,v)
        sx = math.sqrt(max(.0,1-sy*sy))
        for j in range(NY):
            dy = (j/(NY-1))**2
            dx = math.sqrt(1.-dy*dy)
            length = distance_to_space(EYE,dy)
            for i in range(NX):
                cos_angle = math.cos(i*math.pi/(NX-1))
                alignment = sx*dx*cos_angle + sy*dy
                g = .798
                rayleigh = 3.*(1.+alignment**2)/(16.*math.pi)
                mie = 3.*(1.-g*g)*(1.+alignment**2)/(8.*math.pi*(2.+g*g)*(1.+g*g-2*g*alignment)**1.5)
                for c in range(3):
                    absorption = 1.
                    energy = 0.
                    for q in range(56):
                        a, b = length*(q/56.)**2, length*((q+1)/56.)**2
                        t = (a+b)*.5
                        radius = math.sqrt(EYE*EYE+t*t+2.*EYE*t*dy)
                        h = radius-BASE
                        sunlight = interpolate(through,h,(EYE*sy + alignment*t)/radius,c)
                        r,m,o = profile(h)
                        extinction = MOLECULE[c]*r+HAZE*m+OZONE[c]*o
                        phase = rayleigh*MOLECULE[c]*r+mie*AEROSOL*m
                        transmission = math.exp(-(b-a)*extinction)
                        source = sky_source(diffuse,h,(EYE*sy + alignment*t)/radius,c)
                        extra = source*(MOLECULE[c]*r+AEROSOL*m)
                        energy += absorption*(sunlight*phase+extra)*(1.-transmission)/extinction
                        absorption *= transmission
                    result[k,j,i,c] = energy
    return result


def main():
    set_num_threads(3)
    filtered = sun_filter()
    diffuse = secondary(filtered)
    assert np.isfinite(diffuse).all() and diffuse.min()>=0.
    sky = table(filtered,diffuse)
    assert np.isfinite(sky).all() and sky.min()>=0.
    # Logarithmic encoding retains both dim twilight and the aureole in 8 bits.
    packed = np.rint(255.0*np.clip(np.log2(1.+sky*8192.)/13.,0.,1.)).astype("u1")
    out = Path(__file__).resolve().parents[1]/"data"/"daylight.bin"
    out.write_bytes(b"RAY1"+struct.pack("<HHH",NX,NY,NZ)+zlib.compress(packed.tobytes(),8))
    print(out.name,out.stat().st_size,"bytes")
    for deg in [-8.,-3.,0.,5.,23.,61.]:
        s = math.sin(math.radians(deg))
        z = round((NZ-1)*(.37+.63*math.copysign(math.sqrt(abs(s)),s)))
        print(deg,"zenith",(sky[z,-1,0]*24).round(3),"horizon",(sky[z,8,NX//2]*24).round(3))


if __name__=="__main__":
    main()
