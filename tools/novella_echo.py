"""Original location sounds for the field recorder. No external recordings.

python -B tools/novella_echo.py [--check] [--listen]
The seven mono stems loop over 6.4 s. The recorder mixes them live in stereo.
"""
from pathlib import Path
import argparse
import struct
import numpy as np
from scipy import signal
from scipy.io.wavfile import write

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data/story_echo.bin"
RATE = 24000
N = int(RATE * 6.4)
R = np.random.default_rng(19960822)


def seconds(t):
    return np.arange(round(t * RATE)) / RATE


def noise(n, low, high):
    sos = signal.butter(3, [low, high], btype="bandpass", fs=RATE, output="sos")
    out = signal.sosfilt(sos, R.normal(size=n))
    return out / np.std(out)


def norm(x, peak):
    return x * (peak / np.max(np.abs(x)))


def stamp(sound, at, clip):
    start = round(at * RATE) % len(sound)
    count = min(len(clip), len(sound) - start)
    sound[start:start + count] += clip[:count]
    if count < len(clip):
        sound[:len(clip) - count] += clip[count:]


def bed(low, high):
    # Cross-fade filtered noise with its own tail to hide the loop boundary.
    pad = RATE // 4
    x = noise(N + pad, low, high)
    x[:pad] += (x[-pad:] - x[:pad]) * np.linspace(1., 0., pad)
    return x[:N]


def breeze():
    t = np.arange(N) / N
    flow = .52 + .23 * np.sin(np.pi * 6 * t) + .17 * np.cos(np.pi * 10 * t)
    leaves = bed(1470, 7700) * (.44 + .55 * np.abs(bed(5, 23)))
    return norm(flow * (bed(246, 1084) + 1.4 * bed(84, 317) + .39 * leaves), .49)


def fountain():
    x = .39 * bed(812, 6617) + .26 * bed(185, 477)
    # A thin falling jet has a broad hiss over resonating air bubbles.
    for j in range(1910):
        at = R.uniform(0., 6.4)
        f = R.uniform(306, 1790) if j % 4 else R.uniform(124, 563)
        t = seconds(.094)
        bend = R.uniform(1., 7.)
        y = np.sin(2 * np.pi * f * t * (1. + bend * t))
        pulse = np.exp(-t * R.uniform(72, 254)) * (1. - np.exp(-2060 * t))
        stamp(x, at, y * pulse * R.uniform(.02, 1.43))
    ripple = np.arange(N) / N * np.pi * 2
    return norm(np.tanh(x * (.42 + .08 * np.sin(11 * ripple) + .043 * np.sin(27 * ripple))), .62)


def creak():
    x = bed(130, 1130) * .003
    for at, duration in [(1.31, .75), (2.37, .31), (4.11, .46), (5.16, .91)]:
        t = seconds(duration)
        u = t / duration
        pressure = np.sin(np.pi * u) ** 2
        f = R.uniform(126, 238) + 100 * pressure + 31 * np.sin(5.2 * u)
        phase = np.cumsum(2 * np.pi * (f + 19 * R.normal(size=len(t))) / RATE)
        stick = np.maximum(0., np.sin(2 * np.pi * (7. * t + 10. * t * t)))
        y = .37 * np.sin(phase) + .18 * np.sin(2.07 * phase) + .45 * np.sin(4.14 * phase)
        stamp(x, at, y * pressure * (.47 + stick) + .055 * noise(len(t), 860, 5140) * pressure)
    return norm(x, .41)


def strike(kind):
    t = seconds(.84 if kind == "tin" else .62)
    modes = {
        "tin": [(411, .38, 21), (749, .35, 18), (1103, 1., 7), (1506, .69, 10),
                (2154, .58, 12), (3377, .55, 19), (5019, .22, 38)],
        "pole": [(166, .81, 37), (413, .76, 25), (867, .76, 19), (1315, 1., 36),
                 (1712, .56, 23), (2953, .46, 34), (4132, .32, 52)],
        "tap": [(132, .76, 51), (274, 1., 36), (506, .56, 51), (793, .63, 45),
                (1462, .57, 57), (3276, .3, 103)],
    }[kind]
    y = noise(len(t), 241, 6940) * np.exp(-260 * t)
    for f, m, d in modes:
        freq = f * R.uniform(.978, 1.022)
        y += m * np.exp(-t * d) * np.sin(2 * np.pi * freq * t + R.uniform(0, 2))
    y *= 1. - np.exp(-8500 * t)
    return norm(y, .91)


def buckets():
    x = bed(626, 1786) * .004
    for at in [.24, 1.4, 2.67, 3.05, 4.81, 5.85]:
        # A gust catches the wire bail and it falls back against the cone.
        stamp(x, at, strike("tin") * R.uniform(.65, 1.))
        stamp(x, at + R.uniform(.055, .188), strike("tin") * R.uniform(.25, .48))
    return norm(x, .91)


def rumble():
    t = np.arange(N) / RATE
    turbine = np.sin(2 * np.pi * (112.5 * t + .5 * np.sin(t * np.pi * 2 / 3.2)))
    x = .84 * bed(67, 263) + .25 * bed(175, 613) + .23 * turbine
    return norm(x * (.74 + .26 * np.cos(4 * np.pi * t / 6.4)), .57)


def knocks():
    x = bed(620, 2277) * .003
    dust = noise(RATE * 2, 180, 4000)
    # Three distinct attacks. The slope returns a weaker diffuse reflection.
    for base in [0., 3.2]:
        for dt, gain in [(.38, .94), (.68, .87), (1.56, 1.)]:
            dry = strike("pole") * gain
            stamp(x, base + dt, dry)
            stamp(x, base + dt + .099, dry * .17)
            stamp(x, base + dt + .156, dry * .08)
            tail = signal.fftconvolve(dry, dust[:RATE // 2] * np.exp(-seconds(.5) * 11.))
            stamp(x, base + dt + .05, norm(tail, .071 * gain))
    return norm(x, .93)


def sliding():
    x = bed(470, 4320) * .014
    for at in [1.71, 4.5]:
        t = seconds(1.34)
        rub = noise(len(t), 628, 7583) * .47 + noise(len(t), 146, 813)
        grooves = .87 + .13 * np.sin(2 * np.pi * (19.8 * t + 5. * t**2))
        stamp(x, at, rub * grooves * np.sin(np.pi * t / 1.34) ** 3)
    return norm(x, .44)


def click(release=False, tick=False):
    t = seconds(.19)
    y = noise(len(t), 642, 4940) * np.exp(-343 * t)
    y += .72 * np.sin(2 * np.pi * 978 * t) * np.exp(-130 * t)
    if tick:
        return norm(y, .32)
    snap = strike("tap")[:len(t)] * 4
    at = round(RATE * (.049 if release else .031))
    y[at:] += snap[:-at]
    return norm(y, .47)


def build(listen):
    rows = [fountain(), buckets(), knocks(), breeze(), creak(), rumble(), sliding(),
            click(), click(True), click(tick=True), strike("tap")]
    data = bytearray(struct.pack("<4sII", b"EC96", RATE, N))
    for k, row in enumerate(rows):
        if listen:
            out = ROOT / "build/novellas/echo"
            out.mkdir(parents=True, exist_ok=True)
            write(out / f"stem_{k}.wav", RATE, row.astype("f4"))
        pcm = np.rint(row * 32767.).astype("<i2")
        data.extend(struct.pack("<I", len(pcm)))
        data.extend(pcm.tobytes())
    return bytes(data)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--listen", action="store_true")
    opts = parser.parse_args()
    tape = build(opts.listen)
    if opts.check:
        if tape != OUT.read_bytes():
            raise SystemExit("Run python tools/novella_echo.py")
    else:
        OUT.write_bytes(tape)
    print("7 field stems and 4 mechanical effects,", len(tape), "bytes")
