"""Bake two facial controls from the actual neighbourhood recordings.

Run from anywhere with Python, numpy and soundfile. No remote services or
original studio files are needed. Assets are sampled at 50 Hz. The jaw
follows voiced energy and pauses, the lip corners follow a soft spectral
balance. This is intentionally not an attempted phonetic transcription.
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
    return encoded, silent.sum()


def build():
    index = json.loads((ROOT / "data/street_voices.json").read_text(encoding="utf-8"))
    channels = {}
    count = 0
    pauses = 0
    for voice, phrases in index.items():
        if voice in ("pets", "dogs"):
            continue
        for key in phrases:
            name = voice + "_" + key
            frames, spaces = movement(ROOT / "snd/neighbours" / (name + ".ogg"))
            count += len(frames)
            pauses += int(spaces)
            channels[name] = base64.b64encode(frames.tobytes()).decode("ascii")
    print(f"Speech motion: {len(channels)} lines, {count} samples, {pauses} silent samples")
    return (json.dumps({"rate": FPS, "clips": channels}, sort_keys=True, indent=1) + "\n").encode()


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
