"""Extract hand motion timing from the game's three original guitar recordings.

Run from anywhere with Python, numpy, scipy and soundfile. Only animation is
generated. The recorded sounds are the source of truth for rhythm and pitch.
"""
from pathlib import Path
import argparse
import json

import numpy as np
from scipy.signal import find_peaks, resample_poly
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data/guitar_beats.json"
NAMES = ("sunpath", "round", "dusk")
RATE = 14700
OPEN = np.array([40, 45, 50, 55, 59, 64])
GRIPS = {
    # Six strings from low to high. Muted strings use -1.
    "G": [3, 2, 0, 0, 0, 3], "C": [-1, 3, 2, 0, 1, 0],
    "D": [-1, -1, 0, 2, 3, 2], "Em": [0, 2, 2, 0, 0, 0],
    "A": [-1, 0, 2, 2, 2, 0], "Am": [-1, 0, 2, 2, 1, 0],
    "Dm": [-1, -1, 0, 2, 3, 1], "E": [0, 2, 2, 1, 0, 0],
}


def attacks(x):
    # Positive spectral flux in four bands. Detect a bright pick as well
    # as a single quietly plucked bass note after a loud chord.
    n, hop = 576, 70
    block = np.lib.stride_tricks.sliding_window_view(np.pad(x, n // 2), n)[::hop]
    mag = abs(np.fft.rfft(block * np.hanning(n), axis=1))
    rising = np.maximum(0, np.diff(np.log1p(2.6 * mag), n=1, axis=0, prepend=0))
    score = np.zeros(len(block))
    for a, b in ((2, 12), (12, 38), (38, 90), (90, 275)):
        channel = rising[:, a:b].sum(axis=1)
        score += np.minimum(2., channel / np.percentile(channel, 99.3))
    score = np.convolve(score, [0.18, 0.32, 0.32, 0.18], "same")
    peaks, _ = find_peaks(score, height=0.76, prominence=0.50, distance=27)
    out = []
    for frame in peaks:
        at = max(0, frame * hop - 20)
        snd = x[at:at + 1200]
        if len(snd) < 280 or np.max(abs(snd)) < 0.048:
            continue
        force = min(1., score[frame] * .12 + .72 * np.max(abs(snd)))
        out.append((at / RATE, force))
    return np.array(out)


def chord_shape(x, hits):
    # Score the eight available open hand positions against the strings
    # audible between strokes. Aim for a stable fingering, not a new
    # grip for each note of an arpeggio.
    pitch = np.arange(40, 78)
    hz = 440 * 2.0 ** ((pitch - 69) / 12.)
    notes = []
    for t in hits:
        i = int((t + .026) * RATE)
        part = x[i:i + int(.239 * RATE)]
        mag = abs(np.fft.rfft(part * np.hanning(len(part)), RATE))
        data = np.interp(hz, np.arange(len(mag)), mag)
        notes.append(data ** .81)
    observed = np.array(notes)
    observed /= np.maximum(1e-8, observed.sum(axis=1)[:, None])
    scores = []
    for grip in GRIPS.values():
        v = (OPEN + grip)[np.array(grip) >= 0]
        is_chord_note = np.isin(pitch % 12, v % 12)
        is_string = np.isin(pitch, v)
        bass = pitch == v.min()
        score = observed @ (.58 * is_chord_note + .35 * is_string + .38 * bass)
        scores.append(score)
    evidence = np.array(scores).T
    dist = np.abs(hits[:, None] - hits)
    evidence = np.exp(-dist * 4.7) @ evidence
    # Viterbi pass with an extra penalty on changing chords between
    # rapid strokes. This also keeps an isolated bass note in context.
    best = evidence[0]
    prev = []
    for i, current in enumerate(evidence[1:]):
        bonus = .215 + .88 * max(0, .35 - (hits[i + 1] - hits[i]))
        matrix = best[:, None] + np.eye(len(GRIPS)) * bonus
        best = current + matrix.max(axis=0)
        prev.append(matrix.argmax(axis=0))
    seq = [int(best.argmax())]
    for v in reversed(prev):
        seq.append(int(v[seq[-1]]))
    return seq[::-1]


def detect(label):
    src, rate = sf.read(ROOT / "snd/busker" / (label + ".ogg"))
    assert rate == 44100 and src.ndim == 1
    x = resample_poly(src, RATE, rate)
    times, power = attacks(x).T
    grips = chord_shape(x, times)
    rows = []
    prev = -1
    changes = []
    for i, (t, strength, grip) in enumerate(zip(times, power, grips)):
        up = i and t - times[i-1] < .39 and rows[-1][2] == 1
        rows.append([int(round(t * 1000)), int(round(100 * strength)), -1 if up else 1, grip])
        if prev != grip:
            changes.append(f"{t:.2f} {list(GRIPS)[grip]}")
            prev = grip
    assert len(rows) >= 20 and .0 <= times[0] < .6
    assert np.all(np.diff(times) >= .124)
    print(label, f"{len(rows)} strokes", " / ".join(changes))
    return rows


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Compare to the committed animation data")
    args = parser.parse_args()
    payload = {"grips": list(GRIPS.values()), "tracks": {k: detect(k) for k in NAMES}}
    text = json.dumps(payload, separators=(",", ":")) + "\n"
    if args.check:
        assert OUT.read_text(encoding="utf-8") == text, "rebuild guitar_beats.json"
    else:
        OUT.write_bytes(text.encode())
