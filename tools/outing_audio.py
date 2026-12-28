"""Game foley from original Sound takes. Cuts are at 48 kHz stereo."""
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.ndimage import uniform_filter1d
import soundfile as sf
from weather_audio import ROOT, RATE, emit


def cut(source, begin, end, high_pass=105, tail=.058):
    wave, rate = sf.read(ROOT/"art/sound"/(source+".wav"), always_2d=True)
    assert rate == RATE and wave.shape[1] == 2
    clipped = sosfilt(butter(2,high_pass,fs=rate,btype="high",output="sos"),wave,axis=0)
    x = clipped[int(begin*rate):int(end*rate)].copy()
    if tail:
        x[:62]*=np.linspace(.0,1.,62)[:,None]
        length=round(rate*tail)
        x[-length:]*=np.cos(np.linspace(.0,np.pi/2,length)[:,None])**2
    return x


def loop(dest, source, start, end, overlap, hp, rms):
    # The small gear sounds in both sources are crisp. Preserve their
    # transients, but bring up the quieter chain links between the clacks.
    x=cut(source,start,end,hp,.0)
    envelope=np.sqrt(np.clip(uniform_filter1d((x*x).mean(axis=1),int(.102*RATE)),0,None))
    x/=np.maximum(envelope,np.median(envelope)*.28)[:,None]**.672
    n=int(overlap*RATE)
    a=np.linspace(.0,np.pi/2,n)[:,None]
    x[-n:]=x[:n]*np.sin(a)+x[-n:]*np.cos(a)
    out=emit(dest,x[n:],rms)
    assert np.abs(out[0]-out[-1]).max()<np.quantile(np.abs(np.diff(out,axis=0)),.9999)


if __name__=="__main__":
    loop("cycle_free","cycle_ratchet",.604,6.207,.469,178,.062)
    loop("cycle_turn","cycle_chain",2.623,3.988,.238,213,.049)
    emit("cycle_lock",cut("cycle_chain",.198,1.411,79,.211),.036)
    emit("cycle_ding",cut("cycle_bell",.398,2.24,450,.4),.036)
    emit("cast",cut("pond_plip",.246,.932,65,.164),.041)
    emit("splash",cut("pond_return",.016,1.77,75,.43),.053)
    emit("paper",cut("novel_leaf",.315,1.013,155,.085),.036)
