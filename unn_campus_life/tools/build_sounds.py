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

m = int(R * .55); u = np.arange(m) / R; save('horn', sum(np.sign(np.sin(2 * np.pi * f * u)) * .3 + np.sin(2 * np.pi * f * u) for f in (415, 523)) * np.minimum(1, np.minimum(u * 60, (m / R - u) * 40)))
m = int(R * .5); u = np.arange(m) / R; save('cloth', unit(band(m, 250, 2600)) * np.sin(np.pi * u / .5) ** 2 * (.6 + .4 * np.sin(2 * np.pi * 9 * u)))
# people talking some way off: pitched buzz through moving vowel bands, many voices at once, no words
n = R * 8; t = np.arange(n) / R; v = np.zeros(n)
for _ in range(9):
    f0 = r.choice([110, 125, 140, 200, 225]) * r.uniform(.95, 1.05); say = np.convolve((r.random(64) > .38).repeat(n // 64 + 1)[:n], np.ones(900) / 900, 'same'); tune = f0 * (1 + .08 * np.sin(2 * np.pi * r.integers(2, 6) * t / 8 + r.uniform(0, 6)))
    ph = 2 * np.pi * np.cumsum(tune) / R; F1 = 480 + 220 * np.sin(2 * np.pi * r.integers(18, 34) * t / 8 + r.uniform(0, 6)); F2 = 1400 + 500 * np.sin(2 * np.pi * r.integers(14, 30) * t / 8 + r.uniform(0, 6))
    x = sum(np.sin(k * ph) * (np.exp(-((k * tune - F1) / 130) ** 2) + .45 * np.exp(-((k * tune - F2) / 200) ** 2) + .03) for k in range(1, 18)); v += x * say * r.uniform(.4, 1)
fade = np.minimum(1, np.minimum(t * 4, (8 - t) * 4)); save('voices', v * fade)
# rain on ground and leaves, and far thunder. Last, so the sounds above stay the same.
n = R * 8; t = np.arange(n) / R; x = unit(band(n, 500, 9000)) * .5 + unit(band(n, 150, 900)) * .3
for _ in range(900):
    m = r.integers(60, 260); i = r.integers(0, n - m); x[i:i + m] += r.uniform(.05, .35) * np.sin(2 * np.pi * r.uniform(1200, 5200) * np.arange(m) / R) * np.exp(-np.arange(m) / m * 5)
save('rain', x)
n = int(R * 6); t = np.arange(n) / R; x = unit(band(n, 25, 220)) * np.minimum(1, t * 6) * np.exp(-t * .75) * (.6 + .4 * np.sin(2 * np.pi * 1.3 * t) * np.sin(2 * np.pi * .7 * t + 1)) + .5 * unit(band(n, 80, 700)) * np.minimum(1, t * 12) * np.exp(-t * 2.4)
save('thunder', x * np.minimum(1, (6 - t) * 2))
# two vehicles meeting: a thud, bending metal, then falling glass
m = int(R * 1.6); u = np.arange(m) / R; ring = sum(np.sin(2 * np.pi * f * u + i) * np.exp(-u * d) for i, (f, d) in enumerate(((231, 9), (377, 11), (612, 14), (941, 17), (1533, 20))))
save('crash', unit(band(m, 30, 260)) * np.exp(-u * 11) * 1.5 + unit(band(m, 300, 5200)) * np.exp(-u * 9) * 1.1 + ring * .16 + unit(band(m, 3500, 10000)) * np.exp(-np.abs(u - .22) * 5) * .22 * (u > .08))
# a car door: a click and a soft thump
m = int(R * .34); u = np.arange(m) / R; save('door', unit(band(m, 60, 900)) * np.exp(-u * 26) + np.sin(2 * np.pi * 88 * u) * np.exp(-u * 20) * .8 + unit(band(m, 1800, 7000)) * np.exp(-u * 140) * .6)

# football: a kick, the referee's whistle, and the people round the pitch when a goal falls
m = int(R * .22); u = np.arange(m) / R; save('kick', np.sin(2 * np.pi * (150 * u - 160 * u * u)) * np.exp(-u * 26) * 1.2 + unit(band(m, 200, 2600)) * np.exp(-u * 75) * .8)
m = int(R * .75); u = np.arange(m) / R; pea = .5 + .5 * np.sin(2 * np.pi * 34 * u); save('whistle', (np.sin(2 * np.pi * 2750 * u + 5 * np.sin(2 * np.pi * 34 * u)) + .5 * np.sin(2 * np.pi * 3120 * u)) * (.45 + .55 * pea) * np.minimum(1, np.minimum(u * 70, (m / R - u) * 14)))
n = int(R * 4.2); t = np.arange(n) / R; v = np.zeros(n)
for _ in range(34):
    f0 = r.choice([170, 200, 230, 290, 330]) * r.uniform(.9, 1.12); s = r.uniform(0, .5); d = r.uniform(1.4, 3.4); e = np.clip((t - s) * 9, 0, 1) * np.clip((s + d - t) * 1.6, 0, 1); tune = f0 * (1 + .16 * np.exp(-((t - s - .3) / .35) ** 2) + .012 * np.sin(2 * np.pi * r.uniform(4, 7) * t)); ph = 2 * np.pi * np.cumsum(tune) / R
    F1 = r.uniform(600, 820); v += e * r.uniform(.4, 1) * sum(np.sin(k * ph + k) * (np.exp(-((k * tune - F1) / 190) ** 2) + .5 * np.exp(-((k * tune - 1250) / 260) ** 2) + .02) for k in range(1, 12))
save('cheer', v + unit(band(n, 500, 4500)) * np.abs(v).max() * .16 * np.clip(t * 4, 0, 1) * np.clip((4.2 - t) * .7, 0, 1))
