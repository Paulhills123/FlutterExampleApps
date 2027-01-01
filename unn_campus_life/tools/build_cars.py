"""Builds game/models/<vehicle>.glb and its two pictures: the cars, SUVs and minibuses. Run with Blender's Python:

  blender --background --python build_cars.py -- <out folder> [preview.png]      (or a Python that has the bpy package)

The shapes are drawn from scratch and follow no maker's model or badge. Each vehicle has one body at two
levels of detail (near, far) and one wheel, all sharing one picture, so a parked car is a single draw call.
  <vehicle>.jpg       colours of everything except the paint, plus road dust
  <vehicle>_mat.jpg   red = painted here (the game adds each car's own colour), green = roughness, blue = metal
Blender: x forward, y left, z up, metres.
"""
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
OUT = args[0]
# colour (as seen), roughness, metal
SW = {'glass': ((22, 28, 33), .06, 0), 'trim': ((24, 24, 26), .7, 0), 'chrome': ((190, 192, 196), .18, 1), 'lamp': ((235, 238, 240), .1, 0), 'tail': ((150, 12, 14), .15, 0), 'plate': ((226, 228, 224), .5, 0), 'tyre': ((27, 27, 29), .9, 0), 'rim': ((168, 170, 175), .3, .7), 'under': ((9, 9, 10), .95, 0), 'paint': ((255, 255, 255), .28, 0), 'canvas': ((30, 30, 33), .85, 0), 'seat': ((92, 40, 30), .6, 0)}
SI = {n: i for i, n in enumerate(SW)}
W, H = 1024, 1024; BODY = 640                                 # body chart: full width, top 640 rows; ends and swatches below

def curve(tab):
    """rounds the corners of a point list a little"""
    out = [tab[0]]
    for a, b, c in zip(tab, tab[1:], tab[2:]):
        r = min(.35, .18 / max(.01, math.dist(a, b)), .18 / max(.01, math.dist(b, c)))
        p = [b[k] + (a[k] - b[k]) * r for k in (0, 1)]; q = [b[k] + (c[k] - b[k]) * r for k in (0, 1)]
        out += [p, [(p[k] + 2 * b[k] + q[k]) / 4 for k in (0, 1)], q]
    out.append(tab[-1]); return [p[0] for p in out], [p[1] for p in out]

# every shape is a set of side-view and top-view curves.  top: roof line, belt: bottom of the windows,
# side: half width at the widest, sill: bottom edge, glass: windows as side-view polygons.
CARS = {
 'sedan': dict(L=(-2.28, 2.27), wheel=.325, axles=(-1.36, 1.33), track=.76,
   top=[(-2.28, .70), (-2.22, .98), (-1.72, 1.06), (-1.55, 1.07), (-.95, 1.40), (-.35, 1.465), (.2, 1.44), (.42, 1.40), (1.22, .985), (1.75, .90), (2.12, .78), (2.27, .60)],
   belt=[(-2.28, .68), (-2.1, .90), (-1.4, .955), (0, .92), (1.2, .885), (1.8, .82), (2.27, .56)],
   side=[(-2.28, .70), (-2.12, .80), (-1.5, .875), (0, .89), (1.4, .875), (1.95, .80), (2.18, .68), (2.27, .55)],
   sill=[(-2.28, .42), (-2.0, .27), (-1.0, .2), (1.0, .2), (1.95, .22), (2.27, .3)], tuck=.70, roofw=.56,
   screen=((.44, 1.18), (-1.5, -.98)), glass=[[(-1.27, 1.0), (-.86, 1.335), (-.42, 1.375), (-.42, .965)], [(-.36, .965), (-.36, 1.38), (.22, 1.355), (.40, 1.32), (.86, 1.08), (.92, .945)]],
   seams=(-.39, .98, -1.12), grille=(.42, .60, .52), lamps=(.60, .74, .40, .66), tails=(.74, .93, .36, .72)),
 'suv': dict(L=(-2.3, 2.3), wheel=.375, axles=(-1.36, 1.38), track=.8,
   top=[(-2.3, .8), (-2.26, 1.12), (-2.1, 1.5), (-1.85, 1.70), (-1.0, 1.77), (0, 1.75), (.3, 1.70), (1.05, 1.17), (1.8, 1.07), (2.18, .92), (2.3, .68)],
   belt=[(-2.3, .78), (-2.2, 1.09), (-1.4, 1.12), (0, 1.09), (1.1, 1.05), (1.85, .97), (2.3, .64)],
   side=[(-2.3, .76), (-2.15, .87), (-1.5, .925), (0, .93), (1.5, .92), (2.0, .85), (2.2, .74), (2.3, .62)],
   sill=[(-2.3, .48), (-2.0, .34), (-1.0, .27), (1.0, .27), (1.95, .3), (2.3, .38)], tuck=.76, roofw=.64,
   screen=((.32, 1.0), (-2.2, -1.9)), glass=[[(-2.0, 1.19), (-1.8, 1.55), (-1.24, 1.62), (-1.24, 1.16)], [(-1.18, 1.16), (-1.18, 1.625), (-.30, 1.64), (-.30, 1.135)], [(-.24, 1.135), (-.24, 1.64), (.12, 1.625), (.28, 1.58), (.78, 1.24), (.84, 1.11)]],
   seams=(-.27, .92, -1.21), grille=(.52, .78, .56), lamps=(.76, .92, .44, .74), tails=(.9, 1.18, .5, .8)),
 'bus': dict(L=(-2.62, 2.6), wheel=.345, axles=(-1.52, 1.66), track=.8,
   top=[(-2.62, .7), (-2.58, 1.7), (-2.45, 2.1), (-2.1, 2.2), (0, 2.23), (1.0, 2.2), (1.35, 2.1), (2.12, 1.25), (2.45, 1.02), (2.6, .72)],
   belt=[(-2.62, .68), (-2.58, 1.14), (0, 1.12), (1.5, 1.1), (2.2, 1.04), (2.6, .66)],
   side=[(-2.62, .84), (-2.5, .9), (0, .93), (1.6, .92), (2.25, .84), (2.5, .72), (2.6, .6)],
   sill=[(-2.62, .42), (-2.3, .3), (-1.0, .24), (1.0, .24), (2.2, .26), (2.6, .36)], tuck=.86, roofw=.76,
   screen=((1.34, 2.1), (-2.62, -2.4)), glass=[[(-2.35, 1.2), (-2.32, 1.86), (-1.24, 1.9), (-1.24, 1.2)], [(-1.16, 1.2), (-1.16, 1.9), (.18, 1.9), (.18, 1.2)], [(.26, 1.2), (.26, 1.9), (1.06, 1.88), (1.3, 1.78), (1.86, 1.2)]],
   seams=(.22, 1.28, -1.2), grille=(.5, .72, .5), lamps=(.72, .92, .42, .72), tails=(.95, 1.4, .68, .84)),
}


def at(C, k, x): return np.interp(x, *C[k + '_'])
def surface(C, x, v):
    """v: 0 sill, .5 belt, 1 middle of the roof -> y, z on the left half (works on whole arrays)"""
    x, v = np.broadcast_arrays(np.asarray(x, float), np.asarray(v, float))
    zb, zt, zl, w = (at(C, k, x) for k in ('belt', 'top', 'sill', 'side')); zt = np.maximum(zt, zb + .012)
    t = np.clip(v / .5, 0, 1); z0 = zl + (zb - zl) * t
    y0 = w * (1 - .10 * np.maximum(0, 1 - t / .35) ** 2 - .035 * np.maximum(0, (t - .55) / .45) ** 1.6) + .012 * np.exp(-((t - .78) / .05) ** 2)
    t = np.clip((v - .5) / .5, 0, 1); yb = w * .965; house = np.clip((zt - zb - .1) / .3, 0, 1); a = t * math.pi / 2
    y1, z1 = yb * np.maximum(0, np.cos(a)) ** .55, zb + (zt - zb) * np.sin(a) ** .8
    yr = C['roofw'] * w / .9; q = t / .52; r = np.clip((t - .52) / .48, 0, 1)
    y2 = np.where(t < .52, yb + (yr - yb) * q ** 1.15, yr * (1 - r) ** .8); z2 = np.where(t < .52, zb + (zt - zb) * .93 * q, zb + (zt - zb) * (.93 + .07 * np.sin(r * math.pi / 2) ** .7))
    return np.where(v <= .5, y0, y1 + (y2 - y1) * house), np.where(v <= .5, z0, z1 + (z2 - z1) * house)

def sd(poly, x, z, r=.03):
    """distance to a polygon with rounded corners, negative inside"""
    P = np.array(poly, float); c = P.mean(0); e = np.roll(P, -1, 0) - P
    area = (P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]).sum()
    d = np.full(np.broadcast(x, z).shape, 1e9); ins = np.zeros(d.shape, bool)
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]; ex, ez = b - a; px, pz = x - a[0], z - a[1]
        t = np.clip((px * ex + pz * ez) / (ex * ex + ez * ez), 0, 1); d = np.minimum(d, np.hypot(px - ex * t, pz - ez * t))
        ins ^= ((a[1] > z) != (b[1] > z)) & (x < ex * (z - a[1]) / (ez or 1e-9) + a[0])
    return np.where(ins, -d, d)

def look(name, C, x, y, z, q, cap):
    """the picture: what every point of the body is made of.  q: 0 middle of the car .. 1 edge of the roof"""
    (x0, x1), R = C['L'], C['wheel']; n = np.broadcast(x, y, z).shape; col = np.ones(n + (3,)) * 255.; mat = np.stack([np.ones(n), np.full(n, .28), np.zeros(n)], -1)
    def put(m, sw, k=1.):
        c, r, me = SW[sw] if isinstance(sw, str) else sw; col[m] = np.array(c) * k; mat[m] = (0, r, me)
    zb, zt, zl = at(C, 'belt', x), at(C, 'top', x), at(C, 'sill', x); rng = np.random.default_rng(4)
    # shading and red campus dust low on the body
    col *= (1 - .10 * np.clip((.55 - z) / .3, 0, 1))[..., None]
    side = z < zb
    for sx in C['seams']:
        put(side & (abs(x - sx) < .0055) & (z > zl + .10), 'under')
        put((abs(x - sx) < .0055) & (z > zb) & (z < zb + .06) & (q > 1), 'under')
    (f0, f1), (r0, r1) = C['screen']; ew = at(C, 'side', x)
    put(~cap & (x > f1 + .02) & (z > zb) & (abs(y - ew * .80) < .005) & (x < x1 - .2), 'under')              # bonnet edges
    if name == 'sedan': put(~cap & (x < r0 - .03) & (z > zb) & (abs(y - ew * .82) < .005), 'under'); put((x < x0 + .3) & (abs(z - .60) < .005) & (y < .62), 'under')
    else: put((x < x0 + .5) & (abs(q - .985) < .008) & (z > .55), 'under'); put((x < x0 + .3) & (abs(z - .56) < .005), 'under')
    # windows
    house = zt - zb > .1
    for p in C['glass']:
        d = sd(p, x, z) if name else 0; m = house & (q > .9)
        put(m & (d < .022), 'trim'); put(m & (d < .0), 'glass'); g = m & (d < 0); col[g] *= (.75 + .9 * np.clip((z - zb) / .45, 0, 1))[g][:, None]
    def screen(a, b, wide, front):
        m = ~cap & (z > zb + (.025 if front else .05)) & (x > a) & (x < b); e = np.minimum(np.minimum(x - a, b - x) * 1.1, (wide - q) * .6)
        put(m & (e > 0), 'trim'); g = m & (e > .028); put(g, 'glass')
        t = (x - a) / (b - a) if front else (b - x) / (b - a); col[g] *= (1.5 - .8 * t)[g][:, None]
    screen(f0, f1, .93, True)
    if name == 'sedan': screen(r0, r1, .93, False)
    else:
        lo = C['tails'][1] + (.03 if name == 'bus' else .0); hi = max(C['top'][3][1], 1.6) - .14
        e = np.minimum(np.minimum(z - lo, hi - z), (.93 - q) * .7); m = x < r1 + .25; put(m & (e > 0), 'trim'); put(m & (e > .025), 'glass')
    # nose: t runs from the middle of the grille round the corner to the wing
    lo, hi, wd = C['grille']; l0, l1, a, b = C['lamps']; t = y + (x1 - x) * 1.15; nose = x > x1 - .62
    e = np.minimum(np.minimum(z - lo, hi - z), wd - y - (hi - z) * .35); put(nose & (e > -.014), 'chrome'); g = nose & (e > 0); put(g, 'trim', .6)
    put(g & (np.abs(((z - lo) / .042) % 1 - .5) < .17), 'chrome', .55)
    e = np.minimum(np.minimum(z - (lo - .17), lo - .055 - z), wd + .12 - y + (z - lo) * .6); put(nose & (e > 0), 'trim', .8)
    d = sd([(a, l0 + .02), (a + .02, l1), (a + .62, l1 + .035), (a + .56, l1 - .035), (a + .30, l0)], t, z); m = nose & (y > .2)
    put(m & (d < .008), 'under'); put(m & (d < 0), ((120, 126, 132), .12, .4)); zc = (l0 + l1) / 2
    for c, r in ((a + .12, .052), (a + .27, .046)): k = m & (d < -.004); h = np.hypot(t - c, z - zc); put(k & (h < r), 'chrome', .5); put(k & (h < r * .8), 'lamp')
    put(m & (d < -.01) & (z < l0 + .032), 'lamp'); put(m & (d < -.01) & (t > a + .47), ((205, 120, 40), .2, 0))
    put(nose & (np.hypot(t - wd - .02, z - lo + .10) < .035), 'lamp')
    # tail
    l0, l1, a, b = C['tails']; t = y + (x - x0) * 1.15; tail = x < x0 + .62; tall = name == 'bus'
    d = sd([(a + .1, l0), (a, l0 + .5 * (l1 - l0)), (a + .03, l1), (a + .55 - .25 * tall, l1), (a + .42 - .15 * tall, l0)], t, z); m = tail & (y > .2)
    put(m & (d < .007), 'under'); put(m & (d < 0), 'tail'); f = (z - l0) / (l1 - l0); put(m & (d < -.015) & (f < .4) & (t < a + .26), ((215, 210, 205), .15, 0)); put(m & (d < -.015) & (f > .72), ((196, 92, 30), .15, 0)); put(m & (d < -.012) & (abs(f - .56) < .06), ((225, 40, 36), .15, 0))
    if name == 'sedan': put(tail & (y < a + .02) & (abs(z - l1 + .035) < .016), 'chrome')
    # bumpers, sills, handles, arches
    put(z < zl + .075, 'trim')
    for hx in (C['seams'][0], C['seams'][2]): put(side & (abs(x - hx - .15) < .115) & (abs(z - at(C, 'belt', x) + .095) < .032), ((70, 70, 72), .4, 0), .8); 
    for ax in C['axles']: h = np.hypot(x - ax, z - R); put(side & (y > .35) & (h < R * 1.21), 'trim', 1.3); put(side & (y > .35) & (h < R * 1.155), 'under')
    p = mat[..., 0] > .5; k = np.clip((.62 - z) / .4, 0, 1) ** 1.5 * .55; dust = np.array([150, 98, 62.])
    mat[..., 1][p] = (.26 + .5 * k)[p]; mat[..., 0][p] = (np.minimum(1, col[..., 0] / 255) * (1 - k))[p]; col[p] = (dust * k[..., None])[p]   # colour on screen = picture + paint x red
    return col, mat

def charts(C):
    """where a point of the body sits in the picture"""
    (x0, x1) = C['L']; xs = np.linspace(x0, x1, 900); d = np.sqrt(np.diff(xs) ** 2 + .6 * np.diff(at(C, 'top', xs)) ** 2 + np.diff(at(C, 'side', xs)) ** 2); C['ux'] = xs, np.r_[0, np.cumsum(d)] / d.sum()
    vs = np.linspace(0, 1, 500); y, z = surface(C, 0 * vs - .2, vs); d = np.hypot(np.diff(y), np.diff(z)); C['uv'] = vs, np.r_[0, np.cumsum(d)] / d.sum()
CAP = {1: (8, 656, 300, 352), 0: (328, 656, 300, 352)}         # x, y, width, height in the picture; 0.95 m wide, 1.95 m high at most
def capuv(k, y, z, C):
    X, Y, w, h = CAP[k]; return (X + w * np.clip(y / .95, .006, 1)) / W, 1 - (Y + h * (1 - np.clip((z - .2) / C['ch'], 0, 1))) / H
def sw(n): i = SI[n]; return (680 + (i % 4) * 80 + 32) / W, 1 - (700 + i // 4 * 80 + 32) / H

def swatches(img, mt):
    for n, i in SI.items():
        X, Y = 680 + (i % 4) * 80, 700 + i // 4 * 80; img[Y:Y + 64, X:X + 64] = 0 if n == 'paint' else SW[n][0]; mt[Y:Y + 64, X:X + 64] = (1 if n == 'paint' else 0, *SW[n][1:])

def store(name, img, mt):
    for f, a in ((name + '.jpg', img), (name + '_mat.jpg', mt * 255)):
        k = 1 if name != 'keke' else 4; a = a[k // 2::k, k // 2::k]; im = bpy.data.images.new(f, W // k, H // k); px = np.ones((H // k, W // k, 4), 'f4'); px[..., :3] = np.clip(a[::-1] / 255, 0, 1); im.pixels.foreach_set(px.ravel())
        im.filepath_raw = os.path.join(OUT, f); im.file_format = 'JPEG'; im.save(quality=88)

def picture(name, C):
    ss = 2; (x0, x1) = C['L']; img = np.zeros((H, W, 3)); mt = np.zeros((H, W, 3)); C['ch'] = max(C['top_'][1]) - .15
    def paint(X, Y, w, h, f):
        r, c = (np.arange(h * ss) + .5) / ss / h, (np.arange(w * ss) + .5) / ss / w; a, b = f(*np.meshgrid(c, 1 - r))
        for o, s in ((img, a), (mt, b)): o[Y:Y + h, X:X + w] = s.reshape(h, ss, w, ss, 3).mean((1, 3))
    def main(u, v):
        x = np.interp(u, C['ux'][1], C['ux'][0]); v = np.interp(v, C['uv'][1], C['uv'][0]); y, z = surface(C, x, v); ye, _ = surface(C, x, .76); q = np.where(v <= .5, 2, y / np.maximum(ye, .01)); return look(name, C, x, y, z, q, np.zeros(x.shape, bool))
    paint(0, 0, W, BODY, main)
    for k in (0, 1):
        def cap(u, v):
            y = u * .95; z = .2 + v * C['ch']; x = np.full(y.shape, C['L'][k]); ye, _ = surface(C, x, .76); return look(name, C, x, y, z, y / ye, np.ones(x.shape, bool))
        paint(*CAP[k], cap)
    swatches(img, mt); store(name, img, mt)

def finish(bm, name):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob); return ob

def body(name, C, fine):
    (x0, x1), R = C['L'], C['wheel']; arch = R * 1.15
    xs = {x0, x1, *C['top_'][0], *C['side_'][0]}; n = 46 if fine else 13; xs |= {x0 + (x1 - x0) * i / n for i in range(n + 1)}
    for a in C['axles']: xs |= {a + arch * .97 * math.cos(t * math.pi / 10) for t in range(11)} if fine else {a - arch * .9, a, a + arch * .9}
    xs = sorted(xs); keep = [xs[0]]
    for x in xs[1:]:
        if x - keep[-1] > (.03 if fine else .1) or x == x1: keep.append(x)
    vs = [0, .06, .12, .18, .24, .3, .36, .395, .425, .46, .5, .54, .6, .66, .71, .74, .765, .79, .83, .89, .95, 1] if fine else [0, .14, .3, .4, .5, .62, .74, .79, .88, 1]
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new('UVMap'); G = []
    for x in keep: y, z = surface(C, x, np.array(vs)); G.append([bm.verts.new((x, a, b)) for a, b in zip(y, z)])
    U = [np.interp(x, *C['ux']) for x in keep]; V = [1 - BODY / H * (1 - np.interp(v, *C['uv'])) for v in vs]
    def face(q, uv, smooth=True):
        f = bm.faces.new(q); f.smooth = smooth
        for l, t in zip(f.loops, uv): l[uvl].uv = t
        return f
    for i in range(len(G) - 1):
        for j in range(len(vs) - 1): face((G[i][j], G[i][j + 1], G[i + 1][j + 1], G[i + 1][j]), [(U[i], V[j]), (U[i], V[j + 1]), (U[i + 1], V[j + 1]), (U[i + 1], V[j])])
    dead = [f for f in bm.faces if f.calc_center_median().y > .4 and any(all(math.hypot(v.co.x - a, v.co.z - R) < arch for v in f.verts) and all(v.co.z < at(C, 'belt', v.co.x) for v in f.verts) for a in C['axles'])]
    bmesh.ops.delete(bm, geom=dead, context='FACES')
    for i, k in ((0, 0), (-1, 1)):                            # nose and tail are closed, a little domed
        r = G[i]; mid = [bm.verts.new((r[0].co.x + (.012 if k else -.012), 0, v.co.z)) for v in r[:-1]]; c = lambda v: capuv(k, abs(v.co.y), v.co.z, C)
        for j in range(len(vs) - 1):
            q = list(dict.fromkeys([r[j], r[j + 1], mid[j + 1] if j < len(vs) - 2 else r[-1], mid[j]])); q = q if k else q[::-1]; face(q, [c(v) for v in q])
    g = bmesh.ops.duplicate(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:])['geom']
    for v in g:
        if isinstance(v, bmesh.types.BMVert): v.co.y = -v.co.y
    bmesh.ops.reverse_faces(bm, faces=[f for f in g if isinstance(f, bmesh.types.BMFace)]); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0008)
    def slab(x, y, z, l, w, h, m, r=0, seg=1):
        t = bmesh.new(); t.loops.layers.uv.new('UVMap'); bmesh.ops.create_cube(t, size=1)
        for v in t.verts: v.co = (v.co.x * l, v.co.y * w, v.co.z * h)
        if r: bmesh.ops.bevel(t, geom=t.edges[:], offset=r, segments=seg, affect='EDGES')
        for v in t.verts: v.co += Vector((x, y, z))
        me = bpy.data.meshes.new('t'); t.to_mesh(me); k = len(bm.faces); bm.from_mesh(me); bm.faces.ensure_lookup_table()
        for f in bm.faces[k:]:
            f.smooth = bool(r)
            for q in f.loops: q[uvl].uv = sw(m)
    slab((x0 + x1) / 2, 0, .36, x1 - x0 - .5, 1.0, .1, 'under')
    N = 10 if fine else 4
    for a in C['axles']:                                      # dark wheel wells
        for s in (-1, 1):
            p = [(a + arch * 1.02 * math.cos(math.pi * i / N), R + arch * 1.02 * math.sin(math.pi * i / N)) for i in range(N + 1)]; p = [(p[0][0], .24)] + p + [(p[-1][0], .24)]
            o = [bm.verts.new((x, s * (at(C, 'side', x) * .955 - .02), z)) for x, z in p]; q = [bm.verts.new((x, s * .5, z)) for x, z in p]; u = [sw('under')] * 20
            for i in range(len(p) - 1): face((o[i], q[i], q[i + 1], o[i + 1]) if s < 0 else (o[i + 1], q[i + 1], q[i], o[i]), u)
            face(q[::-1] if s < 0 else q, u)
    lo, hi, wd = C['grille']; slab(x1 + .02, 0, lo - .06, .02, .5, .12, 'plate'); slab(x0 - .018, 0, C['tails'][0] - .09, .02, .5, .12, 'plate')
    if fine:
        mx = C['glass'][-1][-1][0] - .03; mz = at(C, 'belt', mx) + .1; w = at(C, 'side', mx)
        for s in (-1, 1):
            slab(mx, s * (w + .10), mz, .12, .2, .135, 'paint', .03, 2); slab(mx - .061, s * (w + .10), mz, .006, .15, .09, 'chrome'); slab(mx + .01, s * (w - .01), mz - .05, .05, .1, .03, 'trim')
            for hx in (C['seams'][0], C['seams'][2]): q = hx + .15; y, z = surface(C, q, .42); slab(q, s * (float(y) + .012), at(C, 'belt', q) - .09, .18, .022, .026, 'chrome' if name != 'bus' else 'trim', .009, 1)
    ob = finish(bm, name + ('' if fine else '_far'))
    if fine: ob.data.set_sharp_from_angle(angle=math.radians(50))
    return ob

def wheel(name, R, fine=True):
    bm = bmesh.new(); N = 28 if fine else 10; W = .1; MI = SI
    prof = [(R * .62, W * .93, 'tyre'), (R * .92, W, 'tyre'), (R, W * .72, 'tyre'), (R, -W * .72, 'tyre'), (R * .92, -W, 'tyre'), (R * .62, -W * .8, 'under')]
    rings = [[bm.verts.new((r * math.cos(2 * math.pi * i / N), y, r * math.sin(2 * math.pi * i / N))) for i in range(N)] for r, y, _ in prof]
    for a, b, p in zip(rings, rings[1:], prof[1:]):
        for i in range(N): f = bm.faces.new((a[i], a[(i + 1) % N], b[(i + 1) % N], b[i])); f.material_index = MI[p[2]]; f.smooth = True
    def disc(r0, r1, y0, y1, m, k=N, off=0, sweep=1):
        A = [bm.verts.new((r0 * math.cos(off + sweep * 2 * math.pi * i / k), y0, r0 * math.sin(off + sweep * 2 * math.pi * i / k))) for i in range(k + (sweep < 1))]
        B = [bm.verts.new((r1 * math.cos(off + sweep * 2 * math.pi * i / k), y1, r1 * math.sin(off + sweep * 2 * math.pi * i / k))) for i in range(k + (sweep < 1))]
        for i in range(k):
            j = (i + 1) % len(A); f = bm.faces.new((A[i], B[i], B[j], A[j])[::-1]); f.material_index = MI[m]
    disc(R * .56, R * .64, W * .8, W * .95, 'rim'); disc(R * .56, R * .55, W * .8, W * .2, 'rim'); disc(.001, R * .56, W * .2, W * .2, 'under')
    disc(.001, R * .15, W * .78, W * .74, 'rim', 12)
    if not fine: disc(R * .1, R * .52, W * .7, W * .5, 'rim', 10)
    for s in range(5 if fine else 0):                                       # five double spokes
        a = s * 2 * math.pi / 5
        for o in (-.17, .17):
            c, d = a + o * .5, a + o; w = R * .055
            p = []
            for r, t, y in ((R * .1, c, W * .74), (R * .58, d, W * .84)):
                for e in (-1, 1): p.append(bm.verts.new((r * math.cos(t) - e * w * math.sin(t), y, r * math.sin(t) + e * w * math.cos(t))))
            q = [bm.verts.new((v.co.x, v.co.y - .035, v.co.z)) for v in p]
            for f in ((p[0], p[2], p[3], p[1]), (p[0], q[0], q[2], p[2]), (p[1], p[3], q[3], q[1])): bm.faces.new(f[::-1] if f[0] is p[0] and f[1] is p[2] else f).material_index = MI['rim']
    uvl = bm.loops.layers.uv.new('UVMap')
    for f in bm.faces:
        for l in f.loops: l[uvl].uv = sw(list(SW)[f.material_index])
        f.material_index = 0
    bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f.smooth])
    for f in bm.faces:                                        # flat parts face outwards
        f.normal_update()
        if not f.smooth and f.normal.y < -.3: f.normal_flip()
    ob = finish(bm, name); ob.data.set_sharp_from_angle(angle=math.radians(40)); return ob

def keke():
    """the three-wheeled taxi: yellow shell and cowl, black canvas roof, open sides"""
    def make(name, fine):
        bm = bmesh.new(); uvl = bm.loops.layers.uv.new('UVMap')
        def add(t, m, r, seg, smooth=True):
            if r: bmesh.ops.bevel(t, geom=[e for e in t.edges], offset=r, segments=seg if fine else 1, affect='EDGES')
            me = bpy.data.meshes.new('t'); t.to_mesh(me); k = len(bm.faces); bm.from_mesh(me); bm.faces.ensure_lookup_table()
            for f in bm.faces[k:]:
                f.smooth = bool(r)
                for q in f.loops: q[uvl].uv = sw(m)
        def slab(x, y, z, l, w, h, m, r=0, tilt=0):
            t = bmesh.new(); bmesh.ops.create_cube(t, size=1)
            for v in t.verts: v.co = (v.co.x * l, v.co.y * w, v.co.z * h)
            c, s = math.cos(tilt), math.sin(tilt)
            for v in t.verts: v.co = Vector((x + v.co.x * c + v.co.z * s, y + v.co.y, z - v.co.x * s + v.co.z * c))
            add(t, m, r, 2)
        def shape(o, w, m, r, w2=None):
            t = bmesh.new(); a = [t.verts.new((x, -w / 2, z)) for x, z in o]; b = [t.verts.new((x, w / 2, z)) for x, z in o]; n = len(o)
            t.faces.new(a); t.faces.new(b[::-1])
            for i in range(n): t.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
            bmesh.ops.recalc_face_normals(t, faces=t.faces[:]); add(t, m, r, 3)
        shape([(-1.32, .34), (-.3, .34), (-.26, .5), (-.36, .74), (-1.02, .8), (-1.36, .78)], 1.24, 'paint', .05)
        for s in (-1, 1): shape([(-1.36, .7), (-.4, .7), (-.55, .92), (-1.05, 1.08), (-1.38, 1.1)], .07, 'paint', .015) if False else slab(-.92, s * .59, .86, .86, .07, .3, 'paint', .03)
        slab(.25, 0, .34, 1.2, 1.08, .07, 'trim'); slab(-1.35, 0, .86, .06, 1.24, .36, 'paint', .025)
        shape([(.68, .36), (1.0, .46), (1.2, .74), (1.16, .98), (1.0, 1.08), (.82, 1.04), (.78, .7)], .84, 'paint', .09)
        slab(1.12, 0, .47, .5, .17, .07, 'paint', .03, .12)
        slab(.86, 0, 1.36, .025, 1.06, .62, 'glass', 0, -.32); slab(.955, 0, 1.06, .05, 1.1, .05, 'trim', .015); slab(.765, 0, 1.65, .05, 1.1, .05, 'trim', .015)
        shape([(.86, 1.62), (.5, 1.73), (-.35, 1.79), (-1.15, 1.74), (-1.42, 1.58), (-1.38, 1.54), (-1.12, 1.68), (-.35, 1.73), (.5, 1.67), (.84, 1.57)], 1.28, 'canvas', 0)
        slab(-1.39, 0, 1.3, .03, 1.22, .56, 'canvas', 0, .03); slab(-1.41, 0, 1.36, .012, .6, .2, 'glass', 0, .03)
        for s in (-1, 1):
            slab(-.34, s * .6, 1.25, .04, .04, .98, 'trim'); slab(.86, s * .54, 1.36, .045, .045, .64, 'trim', 0, -.32); slab(-.9, s * .62, 1.46, .95, .015, .36, 'canvas')
            slab(1.17, s * .27, .84, .07, .17, .15, 'lamp', .03); slab(-1.385, s * .5, .8, .03, .14, .2, 'tail', .01); slab(.92, s * .66, 1.3, .03, .1, .14, 'trim', .01)
        slab(-.92, 0, .88, .52, 1.08, .14, 'seat', .04); slab(-1.24, 0, 1.18, .12, 1.08, .52, 'seat', .04, -.1)
        slab(.12, 0, .56, .34, .5, .4, 'paint', .03); slab(.1, 0, .8, .4, .46, .1, 'seat', .035)
        slab(.74, 0, 1.12, .035, .72, .035, 'trim'); slab(-1.395, 0, .62, .02, .4, .11, 'plate')
        ob = finish(bm, name); return ob
    made['keke'] = [make('keke', True), make('keke_far', False), wheel('keke_wheel', .235), wheel('keke_wheel_far', .235, False)]
    made['keke'][0]['wheels'], made['keke'][0]['radius'] = [1.08, 0., -.82, .53, -.82, -.53], .235
    img = np.zeros((H, W, 3)); mt = np.zeros((H, W, 3)); swatches(img, mt); store('keke', img, mt); save('keke')

def save(n):
    bpy.ops.object.select_all(action='DESELECT')
    for o in made[n]: o.select_set(True); o.data.calc_loop_triangles(); print(o.name, len(o.data.loop_triangles), 'triangles')
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, n + '.glb'), use_selection=True, export_extras=True, export_materials='NONE', export_yup=True)
    print(n, [os.path.getsize(os.path.join(OUT, n + e)) // 1024 for e in ('.glb', '.jpg', '_mat.jpg')], 'KB')

bpy.ops.wm.read_factory_settings(use_empty=True)
made = {}
for n, C in CARS.items():
    for k in ('top', 'belt', 'side', 'sill'): C[k + '_'] = curve(C[k])
    charts(C); picture(n, C); made[n] = [body(n, C, True), body(n, C, False), wheel(n + '_wheel', C['wheel']), wheel(n + '_wheel_far', C['wheel'], False)]
    made[n][0]['wheels'], made[n][0]['radius'] = [float(q) for a in C['axles'] for s in (1, -1) for q in (a, s * C['track'])], C['wheel']   # x, y of each wheel
    save(n)
keke()
