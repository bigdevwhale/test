"""art/sound/*.wav -> snd/*.ogg: seamless loops, single footsteps, equal loudness. Also light copies of the plaster textures."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np, soundfile as sf
from PIL import Image
from scipy.signal import butter, sosfilt
R = Path(__file__).resolve().parent.parent
def out(n, x, rms, peak=.85):
    x = x * rms / max(np.sqrt((x ** 2).mean()), 1e-6); x *= min(1, peak / max(abs(x).max(), 1e-6)); f = sf.SoundFile(R / "snd" / f"{n}.ogg", "w", 48000, x.shape[1], format="OGG", subtype="VORBIS")
    for i in range(0, len(x), 24000): f.write(x[i:i + 24000])          # one long write crashes libvorbis
    f.close()
def go(f):
    x, sr = sf.read(f, always_2d=True); n = f.stem
    if sr != 48000: t = np.arange(0, len(x) / sr, 1 / 48000); x = np.column_stack([np.interp(t, np.arange(len(x)) / sr, c) for c in x.T])
    x = sosfilt(butter(2, 90 if n.startswith(("step", "sit", "stand")) else 35, "highpass", fs=48000, output="sos"), x, axis=0)
    lv = np.sqrt((x ** 2).mean()); info = f"{n} {len(x) / 48000:.1f}s rms {lv:.4f}"
    if n.startswith("amb") or n in ("spring", "leaves"):
        x = x[4800:-4800]; k = 48000 * 2; u = np.linspace(0, np.pi / 2, k)[:, None]; y = x[:-k].copy(); y[:k] = x[:k] * np.sin(u) + x[-k:] * np.cos(u); out(n, y, .06)
    elif n.startswith("step"):
        m = (x ** 2).mean(1); w = 480; e = np.sqrt(np.convolve([m[i:i + w].mean() for i in range(0, len(m) - w, w)], np.ones(3) / 3, "same")); on = e > np.sort(e)[-12] * .2; i = 0; parts = []
        while i < len(on):
            if on[i]:
                j = i; last = i
                while j < len(on) and j - last < 18: last = j if on[j] else last; j += 1
                if last - i > 2: parts.append((max(i - 1, 0) * w, (last + 6) * w))
                i = last + 18
            else: i += 1
        for q, (a, b) in enumerate(parts[:8]): y = x[a:min(b, a + 26000)].copy(); k = min(2400, len(y) // 3); y[-k:] *= np.linspace(1, 0, k)[:, None]; out(f"{n}_{q}", y, .07)
        info += f" steps {len(parts)}"
    elif n.startswith("music"): out(n, x, .075)
    else: out(n, x, .07)
    return info
with ThreadPoolExecutor(8) as ex: print("\n".join(ex.map(go, sorted((R / "art/sound").glob("*.wav")))))
for n in ("white_plaster_02", "concrete_wall_006", "brown_planks_09"):
    a = np.asarray(Image.open(R / f"tex/{n}_d.jpg").convert("RGB")).astype(float) / 255; l = a.mean((0, 1)); b = a / l * .88; Image.fromarray((b.clip(0, 1) * 255).astype(np.uint8)).save(R / f"tex/{n}_l.jpg", quality=92)
