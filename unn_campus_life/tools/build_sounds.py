"""Makes the small sound files of the Android game from nothing (no recordings). python3 build_sounds.py ../android/sound"""
import sys, wave, numpy as np
R = 22050; r = np.random.default_rng(4); out = sys.argv[1]
def save(n, x, loop=False):
    x = np.clip(x / np.abs(x).max() * .8, -1, 1)
    with wave.open(f'{out}/{n}.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype('<i2').tobytes())
def band(n, lo, hi):  # noise that repeats without a click
    f = np.fft.rfftfreq(n, 1 / R); s = np.exp(2j * np.pi * r.random(len(f))) * ((f > lo) & (f < hi)); return np.fft.irfft(s, n) / 1e-9 if False else np.fft.irfft(s, n) * np.sqrt(n)
def unit(x): return x / np.abs(x).max()
n = R * 2; t = np.arange(n) / R
fire = sum(np.sin(2 * np.pi * 27 * k * t + p) / k ** .8 for k, p in zip(range(1, 14), r.random(13) * 6))
save('engine', unit(fire) * (.8 + .2 * np.sin(2 * np.pi * 13.5 * t)) + unit(band(n, 60, 900)) * .22)
for i in (1, 2):
    m = int(R * .16); u = np.arange(m) / R; save(f'step{i}', unit(band(m, 90, 1500 + i * 500)) * np.exp(-u * 38) + .6 * np.sin(2 * np.pi * (75 + i * 9) * u) * np.exp(-u * 45))
m = int(R * .4); u = np.arange(m) / R; save('bump', unit(band(m, 40, 1800)) * np.exp(-u * 16) + np.sin(2 * np.pi * 62 * u) * np.exp(-u * 12))
n = R * 16; t = np.arange(n) / R; wind = unit(band(n, 120, 700)) * (.5 + .5 * np.sin(2 * np.pi * t / 16)) * .22
b = wind.copy()
for _ in range(26):
    f0, a, s = r.uniform(2300, 4600), r.uniform(.08, .3), r.uniform(0, 14.6)
    for k in range(r.integers(2, 6)):
        d = r.uniform(.05, .13); q = np.arange(int(d * R)) / R; i = int((s + k * d * 1.7) * R)
        if i + len(q) < n: b[i:i + len(q)] += a * np.sin(2 * np.pi * (f0 * q + r.uniform(-4000, 4000) * q * q)) * np.sin(np.pi * q / d) ** 2
save('birds', b)
c = wind * .7
for f, p, a in ((4300, 2.5, .25), (3900, 3.125, .18), (4700, 1.875, .14)): c += a * np.sin(2 * np.pi * f * t) * np.clip(np.sin(2 * np.pi * 26 * t), 0, 1) * (np.sin(2 * np.pi * t * p / 2) > .2)
save('night', c)
