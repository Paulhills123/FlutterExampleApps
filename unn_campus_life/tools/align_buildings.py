"""Slides building outlines in game/campus.json onto the roofs in a satellite picture.
python3 align_buildings.py fit.json      fit.json: {building id: [metres east, metres north, strength, strength without moving, clearness]}
The fit looks for the shift (up to 10 m) where the outline lies on the strongest edges of an Esri World Imagery picture (zoom 18, 0.6 m a dot).
Only clear fits of 1.2 to 6 m are used, and never one that pushes a building into another or onto a road. Already applied on 24 December 2026: do not run twice with the same file."""
import json, sys, math, os, re
from shapely.geometry import Polygon, LineString
from shapely.affinity import translate
from shapely.strtree import STRtree
F = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'campus.json'); d = json.load(open(F)); fit = json.load(open(sys.argv[1]))
pr = lambda f: [(f[i] / 10, f[i + 1] / 10) for i in range(0, len(f), 2)]
B = [Polygon(pr(r[6])).buffer(0) for r in d['b']]; R = [LineString(pr(r[0])).buffer(r[1] / 2) for r in d['roads']]; tb = STRtree(B); tr = STRtree(R)
hit = lambda g, i: (sum(B[j].intersection(g).area for j in tb.query(g) if j != i), sum(R[j].intersection(g).area for j in tr.query(g)))
n = 0; far = 0.; skip = 0
for i, r in enumerate(d['b']):
    q = fit.get(r[0]); D = math.hypot(*q[:2]) if q else 0
    if not q or q[4] < 4 or not 1.2 <= D <= 6 or q[2] < 1.3 * q[3] or r[10] < 40: continue
    g = translate(B[i], q[0], q[1]); a, b = hit(B[i], i), hit(g, i)
    if b[0] > a[0] + 1 or b[1] > a[1] + 2: skip += 1; continue
    B[i] = g; dx, dy = round(q[0] * 10), round(q[1] * 10); mv = lambda f: [v + (dy if k % 2 else dx) for k, v in enumerate(f)]
    r[6] = mv(r[6]); r[7] = [mv(h) for h in r[7]]; r[8] = [[round(w[0] + dx / 10, 2), round(w[1] + dy / 10, 2), *w[2:]] for w in r[8]]; n += 1; far = max(far, D)
open(F, 'w').write(re.sub(r'\],(?=[\["])', '],\n', json.dumps(d, separators=(',', ':'), ensure_ascii=False))); print(n, 'moved, furthest', round(far, 1), 'm.', skip, 'left because they would touch something')
