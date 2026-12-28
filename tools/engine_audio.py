"""Short seamless spatial sources for petrol engines, diesel and tyre noise."""
import numpy as np
from scipy.signal import butter,sosfilt,stft,istft
from scipy.ndimage import gaussian_filter1d
import soundfile as sf
from weather_audio import ROOT, RATE, emit

def band(wave,low,high):
    return sosfilt(butter(3,(low,high),"bandpass",fs=RATE,output="sos"),wave,axis=0)

def level(wave):
    return wave/np.maximum(np.mean(wave**2)**.5,1.e-10)

def build(sound):
    src,r=sf.read(ROOT/"art/sound"/(sound+".wav"),always_2d=True)
    assert r==RATE
    # A single point emitter is spatialized in the engine, so work in mono.
    m=src.mean(axis=-1)
    if sound=="petrol":
        a=level(band(m,38,461))*.68+level(band(m,216,2841))*.29
        a+=.086*level(band(m,1580,6300))
        a=a[int(.3*r):int(9.8*r)]
    if sound=="diesel":
        a=level(band(m,47,2740))*.78+level(band(m,550,4360))*.179
        a=a[int(.41*r):int(12.4*r)]
    if sound=="tire":
        # Remove isolated bass impacts from the arch and soften the remaining clicks.
        clean=level(band(m,434,3863))
        clean=np.tanh(.724*clean)
        a=level(band(clean,538,3780))*.653+level(band(clean,378,839))*.397
        a=a[int(1.23*r):int(10.98*r)]
    if sound=="spray":
        a=level(band(m,108,2820))*.64+level(band(m,1580,7612))*.251
        a=a[int(.77*r):int(11.62*r)]
    if sound in ("tire","spray"):
        # Smooth the rolling noise in time and frequency. The short impacts
        # on the tyre track should not recur audibly every few seconds.
        f,t,s=stft(a,RATE,nperseg=768,noverlap=576)
        power=abs(s)
        median=np.median(power,axis=1,keepdims=True)
        if sound=="tire":
            colour0=gaussian_filter1d(median,1.56,axis=0)
            gain=np.minimum(1.,colour0*1.6/np.maximum(power,.00001))
        else:
            colour0=gaussian_filter1d(median,1.74,axis=0)
            gain=np.minimum(1.,colour0*2.7/np.maximum(power,.00001))
        # Mix independent periods of the same recording without creating
        # a repeated beat. No listener motion is present in the input.
        _,smooth=istft(s*gain,RATE,nperseg=768,noverlap=576)
        if sound=="tire":
            grain=level(smooth)
            thin=np.arctan(grain*.742)
            a=level(band(thin+np.roll(thin,112183)-np.roll(thin,241722),320,3927))
        else:
            a=level(smooth+.61*np.roll(smooth,107203))
    window=480
    a=a[:len(a)//window*window]
    track=(a.reshape((-1,window))**2).mean(axis=1)
    window_power=gaussian_filter1d(track,8. if sound=="tire" else 23.)**.5
    scale=np.interp(np.arange(len(a))/window,np.arange(len(track)),window_power)
    x=a/np.maximum(.17,scale)
    # Equal power loop, phase matched for the engine firing cycle where possible.
    k=int(1.37*r)
    search=np.arange(-1080,1100,12)+len(x)-k
    best=max((np.mean(x[:k]*x[i:i+k]),i) for i in search if i+k<=len(x))[1]
    angle=np.linspace(.0,np.pi/2,k)
    loop=x[:best].copy()
    loop[:k]=x[:k]*np.sin(angle)+x[best:best+k]*np.cos(angle)
    loop=np.roll(loop,best//2)
    wave=emit("drive_"+sound,np.tile(loop[:,None],(1,2)),.063)
    seam=np.max(abs(wave[0]-wave[-1]))
    assert seam<.077
    print("loop",round(float(seam),6))
    return wave[:,0]

if __name__=="__main__":
    waves=[build(key) for key in ["petrol","diesel","tire","spray"]]
    # Listen across each loop point, with the transition in the middle.
    review=[]
    for w in waves:
        clip=np.r_[w[-RATE*2:],w[:RATE*2]]
        clip[:960]*=np.linspace(.0,1.,960)
        clip[-960:]*=np.linspace(1.,.0,960)
        review.append(clip)
    sf.write(ROOT/"build"/"review_drive.wav",np.hstack(review),RATE)
