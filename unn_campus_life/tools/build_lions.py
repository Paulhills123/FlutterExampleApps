#!/usr/bin/env python3
"""Sculpts the lion and lioness for the Main Gate and writes game/lions.js.

They are our own simple design, built here from rounded shapes. What is known of the real pair (a bronze-coloured lion and lioness sitting
side by side on a round brick fountain) comes from written descriptions only: no picture of them was opened or copied.

    pip install numpy scikit-image fast-simplification
    python3 tools/build_lions.py [picture.png]
"""
import base64, sys
from pathlib import Path
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification

STEP = .016
LO, HI = np.array([-1.32, -.86, -.06]), np.array([1.12, .86, 2.36])
X, Y, Z = np.meshgrid(*[np.arange(a, b, STEP, dtype=np.float32) for a, b in zip(LO, HI)], indexing='ij')

def ball(c, r, x=None, y=None, z=None, tilt=0):
    """ellipsoid, leaning forward by tilt"""
    x, y, z = (X if x is None else x) - c[0], (Y if y is None else y) - c[1], (Z if z is None else z) - c[2]
    if tilt: x, z = x * np.cos(tilt) - z * np.sin(tilt), x * np.sin(tilt) + z * np.cos(tilt)
    k = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2); g = np.sqrt((x / r[0] ** 2) ** 2 + (y / r[1] ** 2) ** 2 + (z / r[2] ** 2) ** 2) + 1e-6
    return k * (k - 1) / g
def rod(a, b, ra, rb, x=None, y=None, z=None):
    x, y, z = X if x is None else x, Y if y is None else y, Z if z is None else z
    a, b = np.array(a, float), np.array(b, float); d = b - a
    t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / (d @ d), 0, 1)
    return np.sqrt((x - a[0] - d[0] * t) ** 2 + (y - a[1] - d[1] * t) ** 2 + (z - a[2] - d[2] * t) ** 2) - (ra + (rb - ra) * t)
def join(a, b, k=.08):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def cut(a, b, k=.02): return -join(-a, b, k)

def cat(male):
    w = 1.08 if male else 1.
    f = ball((-.55, 0, .44), (.46, .36 * w, .42)); f = join(f, rod((-.5, 0, .55), (.12, 0, 1.12), .33 * w, .31 * w), .16)
    f = join(f, ball((.17, 0, 1.0), (.26, .3 * w, .4), tilt=-.12), .12)
    for s in (-1, 1):
        f = join(f, ball((.1, s * .23 * w, .98), (.2, .15, .3), tilt=.25), .09)                      # shoulder
        f = join(f, rod((.17, s * .215 * w, .9), (.21, s * .205 * w, .5), .145 * w, .112 * w), .07)          # front leg
        f = join(f, rod((.21, s * .205 * w, .5), (.245, s * .2 * w, .12), .108 * w, .088 * w), .04)
        f = join(f, ball((.33, s * .2 * w, .075), (.17, .115, .085)), .05)
        g = ball((-.44, s * .31 * w, .42), (.4, .17, .35), tilt=-.35)                               # thigh, folded
        f = join(f, g, .06); f = join(f, rod((-.2, s * .37 * w, .2), (.02, s * .37 * w, .1), .12, .085), .06); f = join(f, ball((.1, s * .37 * w, .072), (.16, .1, .08)), .05)
        for px, py in ((.47, .2 * w), (.23, .37 * w)):                                                # toes and claws' grooves
            for j in (-1.5, -.5, .5, 1.5): f = join(f, ball((px - abs(j) * .018, s * py + j * .05, .058), (.062, .031, .052)), .018)
    pts = [(-.9, 0, .2), (-1.08, -.14, .1), (-1.04, -.38, .07), (-.82, -.56, .065), (-.5, -.63, .06), (-.22, -.64, .06)]                              # tail lies round the right side
    for i in range(5): f = join(f, rod(pts[i], pts[i + 1], .066 - i * .005, .061 - i * .005), .03)
    f = join(f, ball((-.12, -.64, .075), (.17, .08, .078)), .04)
    # head: its own turned grid
    a = -.05 if male else .3; hx, hy = .2, 0.; c, s_ = np.cos(a), np.sin(a); x = (X - hx) * c + (Y - hy) * s_ + hx; y = -(X - hx) * s_ + (Y - hy) * c + hy; big = 1.2; x = (x - hx) / big + hx; y = y / big; z = (Z - 1.5) / big + 1.63; G = dict(x=x, y=y, z=z)
    q = join(rod((.08, 0, 1.2), (.26, 0, 1.68), .27 * w, .2 * w, **G), ball((.33, 0, 1.79), (.24, .195, .2), **G), .08)
    q = join(q, ball((.41, 0, 1.69), (.18, .17, .13), **G), .06); q = join(q, ball((.55, 0, 1.685), (.155, .105, .088), **G), .05); q = join(q, rod((.42, 0, 1.87), (.64, 0, 1.755), .062, .044, **G), .04); q = join(q, ball((.53, 0, 1.6), (.11, .075, .055), **G), .03)
    for s in (-1, 1):
        q = join(q, ball((.61, s * .05, 1.675), (.085, .06, .057), **G), .02); q = join(q, ball((.42, s * .098, 1.875), (.085, .058, .036), tilt=.35, **G), .035)
        q = cut(q, ball((.517, s * .098, 1.812), (.036, .043, .027), **G), .015); q = np.minimum(q, ball((.487, s * .092, 1.812), (.035, .032, .025), **G))
        e = cut(ball((.235, s * .152, 1.945), (.05, .083, .085), **G), ball((.285, s * .16, 1.95), (.035, .048, .055), **G), .015); q = join(q, e, .045)
    q = join(q, ball((.69, 0, 1.728), (.027, .047, .027), **G), .012); groove = np.minimum(np.maximum(np.abs(z - 1.636 - .35 * np.abs(y) ** 1.4) - .0065, .5 - x), np.maximum(np.maximum(np.abs(y) - .006, z - 1.705), np.maximum(1.636 - z, .6 - x)))
    q = np.maximum(q, -np.maximum(groove, -q - .016))  # the line of the mouth, only skin deep
    if male:  # mane in long locks that fall back and down
        an = np.arctan2(y, z - 1.74); m = ball((.13, 0, 1.74), (.27, .36, .39), **G)
        m = join(m, ball((.09, 0, 1.4), (.34, .36, .46), **G), .14); m = join(m, ball((.27, 0, 1.18), (.23, .25, .4), tilt=-.1, **G), .12)
        r = np.sqrt(y * y + (z - 1.74) ** 2); flow = np.where(z > 1.6, an * 15, y * 34 + np.sin(z * 9) * .7) ; blend = np.clip((1.72 - z) / .3, 0, 1); lock = np.sin(an * 15 + np.sin(r * 17) * 1.1) * (1 - blend) + np.sin(y * 36 + np.sin(z * 11 + y * 9) * 1.5) * blend
        m = m - .019 * lock - .007 * np.sin(z * 34 + 3 * np.sin(y * 21)); m = cut(m, ball((.5, 0, 1.77), (.19, .185, .2), **G), .05); q = join(q, m, .022)
        q = join(q, ball((.5, 0, 1.55), (.07, .05, .07), **G), .05)
    f = join(f, q * big, .05)
    return np.maximum(f, -Z)  # flat underneath

def bake(male, target):
    f = cat(male); v, t, n, _ = marching_cubes(f, 0, spacing=(STEP,) * 3); v = v + LO
    # keep the largest piece only
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    k, lab = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), shape=(len(v),) * 2), directed=False); t = t[lab[t[:, 0]] == np.bincount(lab).argmax()]
    v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_reduction=1 - target / len(t), agg=5)
    from scipy.ndimage import map_coordinates, gaussian_filter
    s = gaussian_filter(f, .7); at = lambda g, p: map_coordinates(g, ((p - LO) / STEP).T, order=1, mode='nearest')
    nn = np.stack([at(g, v) for g in np.gradient(s)], 1); nn /= np.linalg.norm(nn, axis=1)[:, None] + 1e-9; nn[v[:, 2] < .004] = 0, 0, -1
    ao = np.zeros(len(v)); 
    for d in (.03, .07, .14, .24): ao += np.clip((d - at(f, v + nn * d)) / d, 0, 1) / 4                 # hollows are darker, like old bronze
    e1, e2 = v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]; flip = (np.cross(e1, e2) * nn[t].sum(1)).sum(1) < 0; t[flip] = t[flip][:, ::-1]
    print('lion' if male else 'lioness', len(v), 'corners', len(t), 'triangles', v.min(0).round(2), v.max(0).round(2)); return v, nn, 1 - ao, t

def main():
    out = {}; made = {}
    for name, male, target in (('lion', 1, 5200), ('lioness', 0, 4000)):
        v, n, a, t = made[name] = bake(male, target); raw = np.round(v * 1000).astype('<i2').tobytes() + t.astype('<u2').tobytes() + np.round(n * 127).astype('i1').tobytes() + np.round(a * 255).astype('u1').tobytes()
        out[name] = (len(v), len(t), base64.b64encode(raw).decode())
    (Path(__file__).parent.parent / 'game/lions.js').write_text('// The lion and lioness of the Main Gate: our own design, made by tools/build_lions.py. Corners (mm), triangles, directions, shade.\nwindow.LIONS = {' + ', '.join(f"{k}: [{a}, {b}, '{c}']" for k, (a, b, c) in out.items()) + '};\n')
    if len(sys.argv) > 1: picture(made, sys.argv[1])
def picture(made, path):
    from PIL import Image; W = 700; im = np.zeros((W, W * 3, 3))
    for i, (ang, ay) in enumerate(((.55, 0), (0, 0), (1.45, 0))):
        zb = np.full((W, W), -1e9)
        for k, (name, off) in enumerate((('lion', .5), ('lioness', -.5))):
            v, n, a, t = made[name]; v = v + [0, off, 0]; c, s = np.cos(ang), np.sin(ang); p = np.stack([-v[:, 0] * s + v[:, 1] * c, v[:, 2], v[:, 0] * c + v[:, 1] * s], 1); px = np.stack([W / 2 - p[:, 0] * -270 * 1, W - 40 - p[:, 1] * 285], 1); L = np.array([.62, .35, .7]); L /= np.linalg.norm(L); sh = (.3 + .8 * np.clip(n @ L, 0, 1)) * (.35 + .65 * a)
            for tr in t:
                q = px[tr]; x0, y0 = np.floor(q.min(0)).astype(int); x1, y1 = np.ceil(q.max(0)).astype(int) + 1; x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, W), min(y1, W)
                if x1 <= x0 or y1 <= y0: continue
                gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); d = (q[1, 0] - q[0, 0]) * (q[2, 1] - q[0, 1]) - (q[2, 0] - q[0, 0]) * (q[1, 1] - q[0, 1])
                if abs(d) < 1e-9: continue
                b = ((gx - q[0, 0]) * (q[2, 1] - q[0, 1]) - (q[2, 0] - q[0, 0]) * (gy - q[0, 1])) / d; g = ((q[1, 0] - q[0, 0]) * (gy - q[0, 1]) - (gx - q[0, 0]) * (q[1, 1] - q[0, 1])) / d; al = 1 - b - g; ok = (al > -.01) & (b > -.01) & (g > -.01)
                z = al * p[tr[0], 2] + b * p[tr[1], 2] + g * p[tr[2], 2]; S = al * sh[tr[0]] + b * sh[tr[1]] + g * sh[tr[2]]; ok &= z > zb[y0:y1, x0:x1]; zb[y0:y1, x0:x1][ok] = z[ok]; im[y0:y1, i * W + x0:i * W + x1][ok] = np.outer(S[ok], [205, 150, 84])
    im[(im == 0).all(2)] = 200, 215, 225; Image.fromarray(np.clip(im, 0, 255).astype('u1')).save(path)
if __name__ == '__main__': main()
