"""Makes every sound and the music loop for Wrong Bag from scratch (numpy + ffmpeg).

Run from the project folder:  python tools/make_audio.py
All output is original and synthesised here, so nothing needs a licence or credit.
"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")
rng = np.random.default_rng(7)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def tt(d):
    return np.arange(int(SR * d)) / SR


def soft(x, attack=0.003, release=0.02):
    """Short fades so nothing clicks."""
    a, r = int(SR * attack), int(SR * release)
    x = x.copy()
    x[:a] *= np.linspace(0, 1, a)
    x[-r:] *= np.linspace(1, 0, r)
    return x


def lowpass(x, cut):
    f = np.fft.rfft(x)
    w = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(f / (1 + (w / cut) ** 4), len(x))


def highpass(x, cut):
    return x - lowpass(x, cut)


def mallet(f, d=0.6, bright=0.35):
    t = tt(d)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 6)
    x += bright * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 22)
    x += 0.12 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 9)
    return soft(x)


def keys(f, d=0.5):
    t = tt(d)
    mod = 1.3 * np.exp(-t * 9) * np.sin(2 * np.pi * f * t)
    return soft(np.sin(2 * np.pi * f * t + mod) * np.exp(-t * 5), 0.005, 0.05)


def bass(f, d=0.45):
    t = tt(d)
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) + 0.12 * np.sin(6 * np.pi * f * t)
    return soft(x * np.exp(-t * 3.5), 0.006, 0.06)


def chime(f, d=1.2):
    t = tt(d)
    x = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * k) for m, a, k in [(1, 1, 3), (2, .3, 5), (3, .12, 8)])
    return soft(x, 0.006, 0.1)


def noise(d):
    return rng.standard_normal(int(SR * d))


def sweep(f0, f1, d, curve=1.0):
    t = tt(d)
    f = f0 + (f1 - f0) * (t / d) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def mix(d, parts):
    x = np.zeros(int(SR * d))
    for at, gain, s in parts:
        i = int(SR * at)
        n = min(len(s), len(x) - i)
        x[i:i + n] += gain * s[:n]
    return soft(x, 0.001, 0.02)


def save(name, x, peak):
    x = x / np.max(np.abs(x)) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def whoosh(d=0.2):
    t = tt(d) / d
    return highpass(lowpass(noise(d), 2600), 500) * np.sin(np.pi * t ** 0.6) ** 2


def effects():
    # The game raises the pitch of "right" as the combo grows.
    save("right", mix(0.5, [(0, 0.16, whoosh()), (0.03, 1, mallet(hz(84), 0.45)), (0.09, 0.7, mallet(hz(91), 0.4))]), 0.6)
    save("wrong", mix(0.5, [(0, 1, soft(lowpass(np.sign(np.sin(2 * np.pi * 185 * tt(.16))), 1100), .004, .03)),
                            (0.18, 1, soft(lowpass(np.sign(np.sin(2 * np.pi * 131 * tt(.28))), 900), .004, .12))]), 0.5)
    save("slow", soft(sweep(420, 140, 0.5, 0.7) * np.exp(-tt(0.5) * 3) * (1 + .3 * np.sin(2 * np.pi * 11 * tt(0.5)))), 0.6)
    save("sleeper", mix(0.4, [(0, 1, mallet(hz(72), 0.35, 0.1)), (0.1, 0.8, mallet(hz(79), 0.3, 0.1))]), 0.5)
    # Airport announcement.
    save("rule", mix(1.5, [(0, 1, chime(hz(79))), (0.24, 1, chime(hz(76))), (0.48, 1, chime(hz(84), 1.0))]), 0.62)
    save("levelup", mix(0.6, [(i * 0.05, 0.8, mallet(hz(m), 0.35)) for i, m in enumerate([84, 88, 91, 96])]), 0.5)
    save("over", mix(1.5, [(0, 1, keys(hz(72), .5)), (0.2, 1, keys(hz(68), .5)), (0.4, 1, keys(hz(65), .5)),
                           (0.62, 1, keys(hz(60), .85)), (0.62, 0.7, bass(hz(36), .8))]), 0.6)
    save("best", mix(1.5, [(0, .8, mallet(hz(79), .4)), (.12, .8, mallet(hz(84), .4)), (.24, .8, mallet(hz(88), .4)),
                           (.4, 1, chime(hz(91), 1.0)), (.4, .7, chime(hz(84), 1.0)), (.4, .6, chime(hz(88), 1.0))]), 0.6)
    save("tap", mix(0.12, [(0, 1, mallet(hz(76), 0.1, 0.5))]), 0.45)


CHORDS = {"C": (48, [64, 67, 71]), "A7": (45, [61, 64, 67]), "Dm": (50, [65, 69, 72]), "G7": (43, [62, 65, 71]),
          "Am": (45, [60, 64, 67]), "F": (41, [64, 65, 69]), "Em": (40, [62, 67, 71])}
SONG = [
    ("C", [(0, 76), (1, 79), (3, 84), (5, 83), (6, 79)]), ("A7", [(0, 81), (2, 76), (3, 73), (6, 76)]),
    ("Dm", [(0, 77), (1, 81), (3, 84), (5, 81), (6, 77)]), ("G7", [(0, 79), (2, 74), (3, 71), (6, 74), (7, 77)]),
    ("C", [(0, 76), (1, 79), (3, 84), (5, 88), (6, 86)]), ("Am", [(0, 84), (2, 81), (3, 79), (6, 76)]),
    ("F", [(0, 77), (1, 81), (3, 84), (4, 83), (6, 81)]), ("G7", [(0, 79), (3, 83), (4, 86), (6, 83)]),
    ("F", [(0, 84), (3, 81), (4, 84), (6, 88)]), ("Em", [(0, 86), (2, 83), (3, 79)]),
    ("Dm", [(0, 81), (3, 77), (4, 81), (6, 84)]), ("G7", [(0, 83), (2, 79), (3, 74)]),
    ("Em", [(0, 79), (1, 83), (3, 86), (5, 83)]), ("A7", [(0, 85), (2, 81), (3, 79), (6, 76)]),
    ("Dm", [(0, 77), (2, 81), (3, 84), (5, 86), (6, 84)]), ("G7", [(0, 83), (2, 79), (4, 77), (6, 74)]),
]


def music():
    eighth = 0.25                       # 120 bpm, 2 s per bar, 32 s loop
    n = int(SR * eighth * 8 * len(SONG))
    left, right = np.zeros(n), np.zeros(n)

    def put(at, s, gain, pan=0.0):
        # Wraps around the end, so note tails carry over the loop point.
        idx = (int(SR * at) + np.arange(len(s))) % n
        left[idx] += s * gain * (1 - max(pan, 0))
        right[idx] += s * gain * (1 + min(pan, 0))

    kick = soft(sweep(120, 45, 0.16, 0.5) * np.exp(-tt(0.16) * 18), 0.002)
    hat = soft(highpass(noise(0.05), 7000) * np.exp(-tt(0.05) * 70), 0.001, 0.01)
    rim = soft(mallet(1750, 0.06, 0.6) + 0.2 * highpass(noise(0.06), 3000) * np.exp(-tt(0.06) * 80), 0.001, 0.01)
    for b, (name, tune) in enumerate(SONG):
        t0 = b * 8 * eighth
        root, notes = CHORDS[name]
        for e, m in [(0, root), (3, root + 7), (4, root + 7), (7, root)]:
            put(t0 + e * eighth, bass(hz(m)), 0.30)
        for e in ([0, 3, 6] if b % 2 == 0 else [2, 5]):
            for j, m in enumerate(notes):
                put(t0 + e * eighth, keys(hz(m)), 0.075, -0.35 + 0.2 * j)
        for e, m in tune:
            put(t0 + e * eighth, mallet(hz(m), 0.7, 0.25), 0.17, 0.2)
            put(t0 + (e + 1.5) * eighth, mallet(hz(m), 0.5, 0.1), 0.035, -0.5)     # light echo
        for e in (0, 4):
            put(t0 + e * eighth, kick, 0.34)
        for e in range(8):
            put(t0 + e * eighth, hat, 0.05 if e % 2 else 0.03, 0.3)
        for e in ([0, 3, 6] if b % 2 == 0 else [2, 4]):
            put(t0 + e * eighth, rim, 0.06, -0.3)
    x = np.stack([left, right], 1)
    x = np.tanh(x * 1.1)
    x = x / np.max(np.abs(x)) * 0.7
    raw = (x * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, "music.ogg")], input=raw, check=True)
    return n, x


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    effects()
    n, x = music()
    step = np.abs(x[0] - x[-1]).max()
    usual = np.percentile(np.abs(np.diff(x, axis=0)), 99)
    print("music: %d samples, jump at the loop point %.4f (99%% of normal steps are under %.4f)" % (n, step, usual))
    sys.exit(0)
