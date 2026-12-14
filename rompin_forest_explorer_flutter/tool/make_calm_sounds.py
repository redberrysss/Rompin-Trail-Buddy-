"""Generates the three calming loops in assets/sounds (original, no licence needed).

Everything is built on a circular timeline, so each file loops without a gap.
Run from the Flutter folder: python3 tool/make_calm_sounds.py
"""
import numpy as np
from scipy.io import wavfile

RATE, SECONDS = 32000, 40
N = RATE * SECONDS
t = np.arange(N) / RATE
rng = np.random.default_rng(7)


def noise(low, high, slope):
    """Periodic noise between low and high Hz; a larger slope sounds darker."""
    f = np.fft.rfftfreq(N, 1 / RATE)
    gain = np.maximum(f, 20.0) ** -slope
    gain *= 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(N)) * gain, N)
    return x / x.std()


def save(name, x, rms_db, peak_db=-3.0):
    x = x - x.mean()
    x *= 10 ** (rms_db / 20) / x.std()
    limit = 10 ** (peak_db / 20)
    x = limit * np.tanh(x / limit)
    wavfile.write(f"assets/sounds/{name}.wav", RATE, (x * 32767).astype(np.int16))


def rain():
    bed = noise(250, 4200, 0.55) * (1 + 0.10 * np.sin(2 * np.pi * t * 2 / SECONDS))
    drops = np.zeros(N)
    length = int(0.05 * RATE)
    d = np.arange(length) / RATE
    for _ in range(700):
        freq = rng.uniform(700, 1900)
        drop = np.sin(2 * np.pi * freq * d) * np.exp(-d * 110) * np.minimum(1, d * 500)
        at = (rng.integers(N) + np.arange(length)) % N
        drops[at] += drop * rng.uniform(0.15, 0.6)
    save("rain", bed + drops, -21)


def waves():
    # Four slow waves in 40 s: about one calm breath each.
    phase = 2 * np.pi * t / 10
    swell = (0.5 + 0.5 * np.sin(phase - 0.35 * np.sin(phase))) ** 1.6
    save("waves", noise(180, 1100, 0.5) * (0.30 + 0.70 * swell)
         + noise(400, 3000, 0.6) * 0.45 * swell ** 2, -21)


def music():
    out = np.zeros(N)

    def note(freq, start, hold, attack, decay, level):
        d = np.arange(int(hold * RATE)) / RATE
        env = (1 - np.exp(-d / attack)) * np.exp(-d / decay)
        env *= np.clip((hold - d) / 1.0, 0, 1)
        tone = np.sin(2 * np.pi * freq * d) + 0.18 * np.sin(4 * np.pi * freq * d)
        at = (int(start * RATE) + np.arange(len(d))) % N
        out[at] += level * env * tone

    c, dd, e, g, a = 261.63, 293.66, 329.63, 392.00, 440.00
    chords = [(c / 2, g / 2, e), (a / 2, e, c), (174.61, c, a), (g / 2, dd, g)]
    for i, chord in enumerate(chords):
        for f in chord:
            note(f, i * 10, 13, 2.0, 9.0, 0.30)
    melody = [g, e, c, dd, e, g, a, g, e, dd, c, e, dd, g, e, c]
    for i, f in enumerate(melody):
        note(f, 1 + i * 2.5, 5, 0.05, 1.5, 0.28)
    save("music", out, -20)


rain(), waves(), music()
