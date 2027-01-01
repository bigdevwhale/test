"""Bake facial controls from the actual neighbourhood recordings.

Run from anywhere with Python, numpy and soundfile. No remote services or
original studio files are needed. Assets are sampled at 50 Hz. The jaw
follows voiced energy and pauses, the lip corners follow a soft spectral
balance. Secondary controls carry relative intonation, emphasis, air
noise and lip pressure. No phonetic transcription is needed.
"""
import argparse
import base64
import json
from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data/voice_motion.json"
FPS = 50


def smooth(points, weights):
    kernel = np.array(weights, dtype=float)
    return np.convolve(points, kernel / kernel.sum(), mode="same")


def contour(windows, sr, strength):
    """Estimate relative intonation, ignoring unvoiced and octave errors.

    Correct the autocorrelation for tapering. Select the first strong local
    peak near the best candidate, so a double period isn't preferred just
    because it is a better match. We only need a slow change relative to
    this person's register, never a sequence of absolute pitches.
    """
    lo, hi = round(sr / 385), round(sr / 76)
    size = 1 << (windows.shape[1] * 2 - 1).bit_length()
    fft = np.fft.rfft(windows, n=size, axis=1)
    ac = np.fft.irfft(fft.real**2 + fft.imag**2, axis=1)[:, :hi + 2]
    taper = np.hanning(windows.shape[1])
    weight = np.correlate(taper, taper, "full")[len(taper) - 1:][:hi + 2]
    ac /= np.maximum(ac[:, :1], 1e-14)
    ac *= weight[0] / weight
    mid = ac[:, lo:hi + 1]
    peaks = (mid > ac[:, lo - 1:hi]) & (mid >= ac[:, lo + 1:hi + 2])
    quality = np.max(np.where(peaks, mid, 0), axis=1)
    lag = lo + np.argmax(peaks & (mid >= .883 * quality[:, None]), axis=1)
    confidence = np.clip((quality - .49) / .31, 0., 1.) * strength
    voiced = confidence > .41
    if not voiced.any():
        return np.zeros_like(strength)
    relative = np.log2(np.median(lag[voiced]) / lag)
    confidence *= np.clip((.91 - np.abs(relative)) / .30, 0, 1)
    # A slow brow arc anticipates the inflection and bridges the consonants.
    kernel = np.hanning(15)
    pitch = smooth(np.tanh(relative * 3.8) * confidence, kernel)
    return pitch / np.maximum(.44, smooth(confidence, kernel))


def inflection(windows, sr, bands, strength, opening, reference):
    chest, vowel, front, noise = bands
    pitch = contour(windows, sr, strength)
    swell = smooth(opening, np.hanning(13))
    stress = np.clip(2.42 * swell - 1.53 * smooth(opening, np.hanning(33)), 0, 1)
    # A narrow, teeth-visible aperture for air noise. Conversely, sustained
    # low resonances and brief closures between syllables soften/seal lips.
    air = np.sqrt(noise / (noise + vowel + chest + .44 * front))
    sibilance = air * np.clip((10 * np.log10(noise / reference) + 35) / 22, 0, 1)
    sibilance = smooth(sibilance, [.16, .43, .32, .09])
    bass = np.clip((chest / (chest + vowel + front) - .70) / .26, 0, 1)
    gap = np.clip(2.35 * (swell - opening), 0, 1)
    press = smooth(np.maximum(bass * strength, gap), [.12, .43, .34, .11])
    press *= 1 - sibilance
    # Store control values only. All four tracks share the jaw's last
    # rest sample, playback clock and interpolation boundaries.
    controls = np.column_stack((128 + 127 * pitch, 255 * stress, 255 * sibilance, 255 * press))
    return np.vstack((np.rint(controls).clip(0, 255), [128, 0, 0, 0])).astype("uint8")


def movement(path):
    samples, sr = sf.read(path, dtype="float64", always_2d=True)
    samples = samples.mean(axis=1)
    # Centre frames on their samples. A slightly asymmetric smoothing
    # kernel starts opening the lips just before an audible vowel.
    radius = round(sr * 0.019)
    centers = np.arange(0, len(samples), sr / FPS).round().astype(int)
    pad = np.pad(samples, (radius, radius))
    windows = pad[centers[:, None] + np.arange(2 * radius)[None, :]]
    windows *= np.hanning(2 * radius)
    spec = np.abs(np.fft.rfft(windows, axis=1)) ** 2
    frequencies = np.fft.rfftfreq(2 * radius, 1 / sr)

    def energy(lo, hi):
        pick = (frequencies >= lo) & (frequencies < hi)
        return spec[:, pick].sum(axis=1) + 1e-14

    chest = energy(110, 340)
    vowel = energy(340, 1070)
    front = energy(1070, 3180)
    noise = energy(3180, 8700)
    power = 0.28 * chest + vowel + 0.5 * front
    reference = np.percentile(power, 95)
    assert reference > 1e-6, f"silent recording {path.name}"
    db = 10 * np.log10(power / reference)
    strength = np.clip((db + 29.0) / 30.0, 0, 1)
    # Sibilants have plenty of energy, but never call for a wide jaw.
    voiced = np.sqrt(power / (power + 0.92 * noise))
    open_vowel = np.sqrt(vowel / (chest + vowel + 0.5 * front))
    opening = strength**1.25 * (0.50 + 0.50 * open_vowel) * (0.25 + 0.75 * voiced)
    opening = smooth(opening, [0.07, 0.30, 0.41, 0.20, 0.02])
    opening = np.clip(opening * 1.035, 0, 1)
    ratio = 10 * np.log10(front / (vowel + 0.44 * chest))
    centre = np.median(ratio[strength > 0.5])
    width = np.tanh((ratio - centre) / 8.5) * strength * voiced
    width = smooth(width, [0.08, 0.24, 0.36, 0.24, 0.08])
    # End at rest even if the recording ends immediately after a word.
    controls = np.column_stack((opening * 255, width * 127 + 128))
    encoded = np.rint(controls).clip(0, 255).astype("uint8")
    encoded = np.vstack((encoded, [[0, 128]])).astype("uint8")
    silent = np.convolve((db < -34).astype(float), np.ones(5), "same") == 5
    assert (not silent.any() or opening[silent].max() < 0.015), path
    assert opening.max() > 0.34 and np.std(opening) > 0.059, path
    cues = inflection(windows, sr, (chest, vowel, front, noise), strength, opening, reference)
    return encoded, cues, silent.sum()


def build():
    index = json.loads((ROOT / "data/street_voices.json").read_text(encoding="utf-8"))
    channels = {}
    prosody = {}
    count = 0
    pauses = 0
    for voice, phrases in index.items():
        if voice in ("pets", "dogs"):
            continue
        for key in phrases:
            name = voice + "_" + key
            frames, cues, spaces = movement(ROOT / "snd/neighbours" / (name + ".ogg"))
            count += len(frames)
            pauses += int(spaces)
            channels[name] = base64.b64encode(frames.tobytes()).decode("ascii")
            prosody[name] = base64.b64encode(cues.tobytes()).decode("ascii")
    print(f"Speech motion: {len(channels)} lines, {count} samples, {pauses} silent samples")
    return (json.dumps({"rate": FPS, "clips": channels, "prosody": prosody}, sort_keys=True, indent=1) + "\n").encode()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    payload = build()
    if args.check:
        if not OUT.exists() or OUT.read_bytes() != payload:
            raise SystemExit("Voice motion data is out of date")
    else:
        OUT.write_bytes(payload)
