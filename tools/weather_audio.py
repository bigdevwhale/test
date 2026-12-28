"""Prepare in-game loops and transient cuts from the original Sound ambience."""
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt, find_peaks
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
RATE = 48000


def emit(name, x, target):
    power = np.sqrt((x*x).mean())
    assert power>1e-6
    x = .90*np.tanh(x*target/(.90*power))
    path = ROOT/"snd"/(name+".ogg")
    with sf.SoundFile(path, "w", RATE, 2, format="OGG", subtype="VORBIS") as dest:
        for i in range(0,len(x),24000):
            dest.write(x[i:i+24000])
    wave,sr = sf.read(path)
    assert sr==RATE and len(x)==len(wave) and np.isfinite(wave).all()
    peak = np.max(abs(wave))
    rms = np.sqrt((wave*wave).mean())
    print(name,len(wave),round(peak,3),round(rms,4))
    assert .006<rms<.107 and peak<1.
    return wave


def build(sound):
    raw,r = sf.read(ROOT/"art/sound"/(sound+".wav"),always_2d=True)
    assert r==RATE and raw.shape[1]==2
    step=sound.startswith("step_")
    wave=sosfilt(butter(2,67 if step else 38, "highpass",fs=RATE,output='sos'),raw,axis=0)
    if not step:
        # Cross-fade two seconds at constant power and rotate the seam away
        # from the join. Keep any dry crack at the end out of the wind loop.
        a = wave[int(RATE*.52):-int(RATE*(2.43 if sound=="amb_snow" else .23))]
        k = 2*RATE
        angle = np.linspace(0,np.pi/2,k)[:,None]
        loop = a[:-k].copy()
        loop[:k] = a[:k]*np.sin(angle)+a[-k:]*np.cos(angle)
        loop = np.roll(loop,len(loop)//3,axis=0)
        check=emit(sound,loop,.047)
        print("join",np.max(abs(check[0]-check[-1])))
        return
    e=np.sqrt(np.mean(wave.reshape(-1,240,2)**2,axis=(1,2)))
    e=np.convolve(e,np.ones(10)*.1,"same")
    peaks=find_peaks(e,distance=125,height=e.max()*.057)[0]
    best=sorted(sorted(peaks,key=lambda i:-e[i])[:8])
    assert len(best)>=4
    for i,p in enumerate(best):
        begin=max(0,p-29)
        while begin<p-11 and e[begin]<e[p]*.028:
            begin+=1
        a=max(0,(begin-3)*240)
        b=min(len(wave),(p+92)*240)
        clip=wave[a:b].copy()
        clip[:240]*=np.linspace(.0,1.,240)[:,None]
        clip[-3600:]*=np.linspace(1.,.0,3600)[:,None]
        emit(f"{sound}_{i}",clip,.066)


if __name__=="__main__":
    for key in ["amb_snow","amb_rain","step_snow","step_wet"]:
        build(key)
