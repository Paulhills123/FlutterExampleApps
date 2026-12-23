"""Builds game/models/student.glb and its textures: the player character.

  python3 -I build_student.py <ara3d-data/assets> <cmu-mocap/data> <out folder>

Body, clothes and skin: MakeHuman data, CC0 (as repacked by the npm package "ara3d-data").
Movement: Carnegie Mellon Graphics Lab motion capture (mocap.cs.cmu.edu), free to use in
products, not to be resold as data. Needs numpy and Pillow. All units here are metres,
y up, facing +z, the person's left is +x.
"""
import gzip, json, struct, sys, os, math
import numpy as np
from PIL import Image, ImageFilter

A, M, OUT = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)

# ---------- reading the packs ----------
def pack(f):
    b = gzip.decompress(open(os.path.join(A, f), 'rb').read())
    n = struct.unpack('<I', b[4:8])[0]
    j = json.loads(b[8:8 + n].rstrip(b' \0')); o = 8 + n
    return j['meta'], {a['name']: np.frombuffer(b, np.dtype(a['type'][:-5].lower()), a['length'], o + a['offset']) for a in j['arrays']}

meta, B = pack('base.pack')
V = B['positions'].reshape(-1, 3).astype(float).copy()
tm, T = pack('targets.pack')
def target(name, w):
    s, n, q = tm['targets'][name]; i = T['idx'][s:s + n]
    for k, c in enumerate('xyz'):
        d = (T[c + 'lo'][s:s + n].astype(int) | T[c + 'hi'][s:s + n].astype(int) << 8)
        d = np.where(d > 32767, d - 65536, d)
        V[i, k] += d * q * w
# a slim, fit young man
target('macrodetails/african-male-young', 1)
for mus, a in (('averagemuscle', .7), ('maxmuscle', .3)):
    for wt, b in (('averageweight', .75), ('minweight', .25)):
        target(f'macrodetails/universal-male-young-{mus}-{wt}', a * b)
        target(f'macrodetails/proportions/male-young-{mus}-{wt}-idealproportions', a * b * .5)

# ---------- meshes ----------
def tris(verts, uvs, sizes=None):
    out, k = [], 0
    sizes = np.full(len(verts) // 4, 4) if sizes is None else sizes
    for n in sizes:
        f, t = verts[k:k + 4], uvs[k:k + 4]; k += 4      # every face takes four slots
        out.append([(f[0], t[0]), (f[1], t[1]), (f[2], t[2])])
        if n == 4 and f[3] != f[2] and f[3] != f[0]: out.append([(f[0], t[0]), (f[2], t[2]), (f[3], t[3])])
    return out

bones0 = meta['bones']; BN = [b['name'] for b in bones0]
W0 = np.zeros((len(V), len(BN)))
for v in range(len(V)):
    s, e = B['wOff'][v], B['wOff'][v + 1]
    W0[v, B['wBone'][s:e]] += B['wVal'][s:e]

def proxy(f):
    m, P = pack(f); n = m['vertexCount']
    r, w, o = P['refs'].reshape(n, 3), P['weights'].reshape(n, 3), P['offsets'].reshape(n, 3)
    sc = [abs(V[a, k] - V[b, k]) / d for k, (a, b, d) in enumerate(m['scale'])]
    p = np.einsum('ij,ijk->ik', w, V[r]) + o * np.array(sc)
    wt = np.clip(np.einsum('ij,ijk->ik', w, W0[r]), 0, None)
    return dict(p=p, w=wt, uv=P['uvs'].reshape(-1, 2), t=tris(P['faceVerts'], P['faceUVs'], P['faceSizes']), kill=set(P['deleteVerts'].tolist()))

shirt = proxy('proxies/outfit_male_casualsuit06.pack')
shoes = proxy('proxies/shoes_shoes05.pack')
eyes = proxy('proxies/eyes_high-poly.pack')
brows = proxy('proxies/eyebrows_eyebrow001.pack')
lash = proxy('proxies/eyelashes_eyelashes01.pack')
hide = shirt['kill'] | shoes['kill']
bt = [t for t in tris(B['faceVerts'], B['faceUVs']) if all(v < 13380 for v, _ in t) and not any(v in hide for v, _ in t)]
body = dict(p=V, w=W0, uv=B['uvs'].reshape(-1, 2), t=bt)

# ---------- skeleton: keep the bones a game needs ----------
KEEP = {'hips': 'root', 'spine': 'spine04', 'chest': 'spine02', 'neck': 'neck01', 'head': 'head'}
for s in 'LR':
    KEEP.update({f'clav{s}': f'clavicle.{s}', f'arm{s}': f'upperarm01.{s}', f'fore{s}': f'lowerarm01.{s}', f'hand{s}': f'wrist.{s}',
                 f'thigh{s}': f'upperleg01.{s}', f'shin{s}': f'lowerleg01.{s}', f'foot{s}': f'foot.{s}', f'toe{s}': f'toe1-1.{s}'})
PAR = {'hips': None, 'spine': 'hips', 'chest': 'spine', 'neck': 'chest', 'head': 'neck'}
for s in 'LR':
    PAR.update({f'clav{s}': 'chest', f'arm{s}': f'clav{s}', f'fore{s}': f'arm{s}', f'hand{s}': f'fore{s}',
                f'thigh{s}': 'hips', f'shin{s}': f'thigh{s}', f'foot{s}': f'shin{s}', f'toe{s}': f'foot{s}'})
NAMES = list(PAR); IDX = {n: i for i, n in enumerate(NAMES)}
par0 = {b['name']: b['parent'] for b in bones0}
inv = {v: k for k, v in KEEP.items()}
def owner(n):
    if n.startswith('toe'): return 'toe' + n[-1]
    while n and n not in inv: n = par0[n]
    return inv.get(n, 'hips')
own = [IDX[owner(n)] for n in BN]
def head_of(n):
    b = bones0[BN.index(n)]; return V[meta['joints'][b['head']]].mean(0)
J = np.array([head_of(KEEP[n]) for n in NAMES])

def rot(axis, a):
    x, y, z = np.asarray(axis, float) / np.linalg.norm(axis); c, s = math.cos(a), math.sin(a); C = 1 - c
    return np.array([[c + x*x*C, x*y*C - z*s, x*z*C + y*s], [y*x*C + z*s, c + y*y*C, y*z*C - x*s], [z*x*C - y*s, z*y*C + x*s, c + z*z*C]])

# relax the hands: curl the fingers a little before the finger bones are dropped
def curl(mesh):
    p = mesh['p'].copy()
    for s, side in (('L', 1), ('R', -1)):
        for f in range(1, 6):
            for k in (3, 2, 1):                              # tip first, so each joint still sits where it was
                n = f'finger{f}-{k}.{s}'; h = head_of(n)
                d = head_of(f'finger{f}-{min(3, k + 1)}.{s}') - h if k < 3 else h - head_of(f'finger{f}-2.{s}')
                across = head_of(f'finger2-1.{s}') - head_of(f'finger5-1.{s}')
                R = rot(across, side * (-.12 if f == 1 else -.42 - .05 * f) * (1 if k > 1 else .7))
                w = sum(mesh['w'][:, BN.index(f'finger{f}-{q}.{s}')] for q in range(k, 4))[:, None]
                p = p + w * ((p - h) @ R.T + h - p)
    mesh['p'] = p
curl(body)

def merge(w):
    o = np.zeros((len(w), len(NAMES)))
    for i, k in enumerate(own): o[:, k] += w[:, i]
    top = np.argsort(-o, 1)[:, :4]; v = np.take_along_axis(o, top, 1)
    s = v.sum(1, keepdims=True); v = np.where(s > 0, v / np.where(s > 0, s, 1), [1, 0, 0, 0])
    return top, v

def tidy(m, f):
    """drops faces that the picture leaves see-through, and the odd face with a stray corner"""
    al = np.asarray(Image.open(os.path.join(A, 'textures', f)).convert('RGBA'))[..., 3]; h, w = al.shape; keep = []
    lim = 9 * np.median([np.linalg.norm(m['p'][t[0][0]] - m['p'][t[1][0]]) for t in m['t']])
    for t in m['t']:
        u = m['uv'][[k[1] for k in t]].mean(0); q = m['p'][[k[0] for k in t]]
        if f[:4] == 'eyes' and al[int((1 - u[1]) % 1 * (h - 1)), int(u[0] % 1 * (w - 1))] < 128: continue
        if max(np.linalg.norm(q[i] - q[i - 1]) for i in range(3)) > lim: continue
        keep.append(t)
    print(f, 'kept', len(keep), 'of', len(m['t'])); m['t'] = keep
tidy(eyes, 'eyes_darkbrown.png'); tidy(brows, 'eyebrows_eyebrow001.png'); tidy(lash, 'eyelashes_eyelashes01.png')
E = np.array([[t[i][0], t[i - 1][0]] for t in body['t'] for i in range(3)]); el = np.linalg.norm(body['p'][E[:, 0]] - body['p'][E[:, 1]], axis=1)
for v in {int(a) for e, l in zip(E, el) if l > 12 * np.median(el) for a in e}:   # one stray point sticks out of the forehead: put it back among its neighbours
    m = (E == v).any(1)
    if el[m].min() > 6 * np.median(el): n = E[m]; body['p'][v] = body['p'][n[n != v]].mean(0); print('moved stray point', v)
parts = [('skin', body), ('clothes', shirt), ('shoes', shoes), ('eyes', eyes), ('hair', brows), ('lashes', lash)]
sole = shoes['p'][:, 1].min(); S = .1                       # MakeHuman works in decimetres
for _, m in parts: m['p'] = (m['p'] - [0, sole, 0]) * S
J = (J - [0, sole, 0]) * S
high = max(body['p'][sorted({v for t in bt for v, _ in t}), 1]); print('height %.2f m' % high)
K = 1.78 / high
for _, m in parts: m['p'] = m['p'] * K
J = J * K

prims = []
for name, m in parts:
    used, idx = {}, []
    for t in m['t']:
        for k in t:
            k = (int(k[0]), int(k[1])); idx.append(used.setdefault(k, len(used)))
    ks = np.array(list(used)); p = m['p'][ks[:, 0]]
    N = np.zeros_like(m['p']); I = np.array([[a[0] for a in t] for t in m['t']])
    n = np.cross(m['p'][I[:, 1]] - m['p'][I[:, 0]], m['p'][I[:, 2]] - m['p'][I[:, 0]])
    for k in range(3): np.add.at(N, I[:, k], n)
    N = N[ks[:, 0]]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    uv = m['uv'][ks[:, 1]] * [1, -1] + [0, 1]
    j, w = merge(m['w'][ks[:, 0]])
    prims.append((name, p, N, uv, j, w, np.array(idx)))
    print(name, len(p), 'points', len(idx) // 3, 'triangles')

# ---------- movement ----------
def bvh(f):
    L = open(f).read().split('\n'); k = next(i for i, l in enumerate(L) if l.startswith('MOTION'))
    names, par, off, st, order = [], [], [], [], []
    for l in L[:k]:
        w = l.split()
        if not w: continue
        if w[0] in ('ROOT', 'JOINT', 'End'): names.append(w[1] + ('_end%d' % len(names) if w[0] == 'End' else '')); par.append(st[-1] if st else -1); off.append(None)
        elif w[0] == '{': st.append(len(names) - 1)
        elif w[0] == '}': st.pop()
        elif w[0] == 'OFFSET': off[-1] = [float(x) for x in w[1:4]]
        elif w[0] == 'CHANNELS': order.append((len(names) - 1, w[2:]))
    dt = float(L[k + 2].split()[2]); D = np.array([[float(x) for x in l.split()] for l in L[k + 3:] if l.strip()])[1:]  # frame 0 is the T-pose
    F = len(D); R = np.tile(np.eye(3), (F, len(names), 1, 1)); root = np.zeros((F, 3)); c = 0
    for j, ch in order:
        for q in ch:
            v = D[:, c]; c += 1
            if q[1:] == 'position': root[:, 'XYZ'.index(q[0])] = v; continue
            a = np.radians(v); C, s = np.cos(a), np.sin(a); m = np.zeros((F, 3, 3)); i = 'XYZ'.index(q[0]); u, w = (i + 1) % 3, (i + 2) % 3
            m[:, i, i] = 1; m[:, u, u] = C; m[:, w, w] = C; m[:, u, w] = -s; m[:, w, u] = s
            R[:, j] = R[:, j] @ m
    P = np.zeros((F, len(names), 3)); G = R.copy()
    for j in range(len(names)):
        if par[j] < 0: P[:, j] = root
        else: G[:, j] = G[:, par[j]] @ R[:, j]; P[:, j] = P[:, par[j]] + np.einsum('fij,j->fi', G[:, par[j]], np.array(off[j]))
    return dict(n={n: i for i, n in enumerate(names)}, G=G, P=P, off=np.array(off), dt=dt)

SRC = {'hips': 'Hips', 'spine': 'LowerBack', 'chest': 'Spine1', 'neck': 'Neck1', 'head': 'Head'}
for s, l in (('L', 'Left'), ('R', 'Right')):
    SRC.update({f'clav{s}': f'{l}Shoulder', f'arm{s}': f'{l}Arm', f'fore{s}': f'{l}ForeArm', f'hand{s}': f'{l}Hand',
                f'thigh{s}': f'{l}UpLeg', f'shin{s}': f'{l}Leg', f'foot{s}': f'{l}Foot', f'toe{s}': f'{l}ToeBase'})
NEXT = {f'{a}{s}': f'{b}{s}' for s in 'LR' for a, b in (('arm', 'fore'), ('fore', 'hand'), ('thigh', 'shin'), ('shin', 'foot'))}
def unit(v): return v / np.linalg.norm(v)
def between(a, b):
    a, b = unit(a), unit(b); c = np.cross(a, b); s = np.linalg.norm(c)
    return np.eye(3) if s < 1e-8 else rot(c, math.atan2(s, a @ b))

def fk(G, hips):
    P = np.zeros((len(G), len(NAMES), 3))
    for n in NAMES:
        i, p = IDX[n], PAR[n]
        P[:, i] = hips if p is None else P[:, IDX[p]] + np.einsum('fij,j->fi', G[:, IDX[p]], J[i] - J[IDX[p]])
    return P

def quat(R):
    out = []
    for m in R:
        w = math.sqrt(max(0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
        if w > .1: q = [(m[2, 1] - m[1, 2]) / (4*w), (m[0, 2] - m[2, 0]) / (4*w), (m[1, 0] - m[0, 1]) / (4*w), w]
        else:
            e, v = np.linalg.eigh((m + m.T) / 2); x = v[:, 2]; q = [*x * math.sqrt(max(0, 1 - w*w)), w]
        q = np.array(q); q /= np.linalg.norm(q)
        if out and q @ out[-1] < 0: q = -q
        out.append(q)
    return np.array(out)

def qslerp(a, b, t):
    d = a @ b
    if d < 0: b, d = -b, -d
    if d > .9995: return unit(a + (b - a) * t)
    o = math.acos(d); return (math.sin((1 - t) * o) * a + math.sin(t * o) * b) / math.sin(o)
def qmul(a, b):
    x, y, z, w = a; X, Y, Z, W = b
    return np.array([w*X + x*W + y*Z - z*Y, w*Y - x*Z + y*W + z*X, w*Z + x*Y - y*X + z*W, w*W - x*X - y*Y - z*Z])

soles = {s: J[IDX['foot' + s]] * [0, -1, 0] for s in 'LR'}
def finish(G, hips, T, name):
    """world turns -> local turns, feet on the ground"""
    P = fk(G, hips); low = 9
    for s in 'LR':
        f = 'foot' + s; heel = [0, -J[IDX[f]][1], -.05]; ball = J[IDX['toe' + s]] - J[IDX[f]]; ball[1] = -J[IDX[f]][1]
        for o in (heel, ball): low = min(low, (P[:, IDX[f]] + np.einsum('fij,j->fi', G[:, IDX[f]], np.array(o)))[:, 1].min())
    hips = hips - [0, low, 0]
    rots = {n: quat(np.einsum('fji,fjk->fik', G[:, IDX[PAR[n]]], G[:, IDX[n]]) if PAR[n] else G[:, IDX[n]]) for n in NAMES}
    for n in NAMES:                                        # close the loop: spread what is left over the whole cycle
        q = rots[n]; F = len(q) - 1; e = qmul(q[0], q[-1] * [-1, -1, -1, 1])
        rots[n] = np.array([qmul(qslerp(np.array([0, 0, 0, 1.]), e if e[3] >= 0 else -e, i / F), q[i]) for i in range(F + 1)])
    hips = hips + np.linspace(0, 1, len(hips))[:, None] * (hips[0] - hips[-1])
    return dict(name=name, t=np.linspace(0, T, len(hips)), hips=hips, rot=rots)

def gait(f, name, frames, reach=1, lean=0, pace=1):
    b = bvh(os.path.join(M, f)); n = b['n']; G0, P0 = b['G'], b['P']
    go = P0[-1, 0] - P0[0, 0]; yaw = math.atan2(go[0], go[2]); Y = rot([0, 1, 0], -yaw)
    P0 = P0 @ Y.T; G0 = Y @ G0
    fwd = P0[:, n['LeftFoot'], 2] - P0[:, n['Hips'], 2]
    hs = [i for i in range(3, len(fwd) - 3) if fwd[i] == fwd[max(0, i - 8):i + 9].max() and fwd[i] > np.percentile(fwd, 80)]
    use = [n[SRC[k]] for k in NAMES]; best = None
    for i, a in enumerate(hs):
        for c in hs[i + 1:i + 6]:
            if not .45 < (c - a) * b['dt'] < 1.3: continue
            d = np.linalg.norm(G0[a][use] - G0[c][use])
            if best is None or d < best[0]: best = (d, a, c)
    if best is None: print(name, f, 'holds no whole stride'); return None
    _, a, c = best; T = (c - a) * b['dt']
    leg = np.linalg.norm(b['off'][n['LeftLeg']]) + np.linalg.norm(b['off'][n['LeftFoot']])
    k = (np.linalg.norm(J[IDX['shinL']] - J[IDX['thighL']]) + np.linalg.norm(J[IDX['footL']] - J[IDX['shinL']])) / leg
    at = np.linspace(a, c, frames + 1); i0 = np.floor(at).astype(int); fr = at - i0
    Gt = np.zeros((frames + 1, len(NAMES), 3, 3))
    for t in NAMES:
        s = n[SRC[t]]; R = np.eye(3)
        if t in NEXT: R = between(J[IDX[NEXT[t]]] - J[IDX[t]], b['off'][n[SRC[NEXT[t]]]])
        if t[:4] == 'hand': R = between(J[IDX[t]] - J[IDX['fore' + t[-1]]], b['off'][s])
        for x in range(frames + 1):
            m = G0[i0[x], s] * (1 - fr[x]) + G0[min(i0[x] + 1, len(G0) - 1), s] * fr[x]
            u, _, v = np.linalg.svd(m); Gt[x, IDX[t]] = (u @ v) @ R
    if reach != 1:                                         # a faster run: longer reach of legs and arms, body leaning in
        for t in NAMES:
            if t[:-1] in ('thigh', 'shin', 'arm', 'fore', 'foot', 'toe'):
                i = IDX[t]; u, _, v = np.linalg.svd(Gt[:-1, i].mean(0)); mean = u @ v
                for x in range(frames + 1):
                    q = quat([Gt[x, i] @ mean.T])[0]; q = q if q[3] >= 0 else -q; a = 2 * math.acos(min(1, q[3]))
                    if a > 1e-4: Gt[x, i] = rot(q[:3], a * reach) @ mean
            if t[:-1] not in ('thigh', 'shin', 'foot', 'toe') and t != 'head': Gt[:, IDX[t]] = rot([1, 0, 0], lean) @ Gt[:, IDX[t]]
    T /= pace
    H = np.array([P0[i0[x], 0] * (1 - fr[x]) + P0[min(i0[x] + 1, len(P0) - 1), 0] * fr[x] for x in range(frames + 1)]) * k
    speed = (H[-1, 2] - H[0, 2]) / T * reach
    lin = np.linspace(0, 1, frames + 1)[:, None] * (H[-1] - H[0]) + H[0]; lin[:, 1] = 0; H = H - lin
    print(name, f, 'cycle %.2f s, %.2f m/s, seam %.2f' % (T, speed, best[0]))
    c = finish(Gt, H + [0, 0, 0], T, name); c['speed'] = speed; return c

def idle(T=6, F=48):
    """standing, breathing and shifting weight; the feet stay planted"""
    G = np.tile(np.eye(3), (F + 1, len(NAMES), 1, 1)); hips = np.zeros((F + 1, 3))
    for x in range(F + 1):
        a = 2 * math.pi * x / F; br = math.sin(2 * a); sh = math.sin(a)
        hips[x] = J[0] + [.014 * sh, -.004 - .002 * br + .012, 0]
        tilt = rot([0, 0, 1], -.02 * sh); G[x, 0] = tilt
        G[x, IDX['spine']] = rot([1, 0, 0], .03) @ rot([0, 0, 1], .012 * sh)
        G[x, IDX['chest']] = rot([1, 0, 0], .02 - .014 * br) @ rot([0, 0, 1], .02 * sh)
        look = rot([0, 1, 0], .16 * math.sin(a + 1) * abs(math.sin(a / 2)))
        G[x, IDX['neck']] = rot([1, 0, 0], .05) @ rot([0, 1, 0], .05 * math.sin(a + 1)); G[x, IDX['head']] = look
        for s, q in (('L', 1), ('R', -1)):
            G[x, IDX['clav' + s]] = G[x, IDX['chest']] @ rot([0, 0, 1], q * .012 * br)
            down = lambda t, dx, dz: between(J[IDX[NEXT[t + s]]] - J[IDX[t + s]], np.array([q * dx, -1, dz]))
            G[x, IDX['arm' + s]] = rot([1, 0, 0], .02 * math.sin(a + q)) @ down('arm', .17, -.05)
            G[x, IDX['fore' + s]] = rot([0, 1, 0], -q * .5) @ down('fore', .09, .2)
            G[x, IDX['hand' + s]] = G[x, IDX['fore' + s]]
            foot = J[IDX['foot' + s]] * [.5, 1, 1]; hip = hips[x] + G[x, 0] @ (J[IDX['thigh' + s]] - J[0])
            l1, l2 = np.linalg.norm(J[IDX['shin' + s]] - J[IDX['thigh' + s]]), np.linalg.norm(foot - J[IDX['shin' + s]])
            d = foot - hip; L = min(np.linalg.norm(d), (l1 + l2) * .9995); d = unit(d)
            u = (l1*l1 + L*L - l2*l2) / (2 * L); fw = unit(np.array([q * .12, 0, 1]) - d * (np.array([q * .12, 0, 1]) @ d))
            knee = hip + d * u + fw * math.sqrt(max(0, l1*l1 - u*u))
            G[x, IDX['thigh' + s]] = between(J[IDX['shin' + s]] - J[IDX['thigh' + s]], knee - hip)
            G[x, IDX['shin' + s]] = between(J[IDX['foot' + s]] - J[IDX['shin' + s]], foot - knee)
            G[x, IDX['foot' + s]] = G[x, IDX['toe' + s]] = rot([0, 1, 0], q * .1)
    c = finish(G, hips, T, 'idle'); c['speed'] = 0; return c

if len(sys.argv) > 4:                                      # compare other recordings
    for f in sys.argv[4:]: gait(f, 'try', 24)
    sys.exit()
clips = [idle(), gait('007/07_01.bvh', 'walk', 32), gait('009/09_09.bvh', 'jog', 24), gait('009/09_09.bvh', 'run', 24, 1.22, .1, 1.36)]   # no whole sprint in the recordings, so the run is the jog, stretched and quickened

# ---------- GLB ----------
buf, views, acc = bytearray(), [], []
def add(a, ctype, typ, tgt=None, mm=False):
    while len(buf) % 4: buf.append(0)
    views.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': a.nbytes, **({'target': tgt} if tgt else {})})
    buf.extend(a.tobytes()); x = {'bufferView': len(views) - 1, 'componentType': ctype, 'count': len(a), 'type': typ}
    if mm: x['min'], x['max'] = np.atleast_1d(a.min(0)).tolist(), np.atleast_1d(a.max(0)).tolist()
    acc.append(x); return len(acc) - 1
F4 = lambda a: np.asarray(a, '<f4')
kids = {n: [IDX[c] for c in NAMES if PAR[c] == n] for n in NAMES}
nodes = [{'name': n, 'translation': (J[IDX[n]] - (J[IDX[PAR[n]]] if PAR[n] else 0)).tolist(), **({'children': kids[n]} if kids[n] else {})} for n in NAMES]
ibm = np.tile(np.eye(4), (len(NAMES), 1, 1)); ibm[:, :3, 3] = -J
skin = {'joints': list(range(len(NAMES))), 'skeleton': 0, 'inverseBindMatrices': add(F4(ibm.transpose(0, 2, 1).reshape(-1, 16)), 5126, 'MAT4')}
G = {'asset': {'version': '2.0', 'generator': 'UNN Campus Life tools/build_student.py',
     'copyright': 'Body and clothes: MakeHuman, CC0. Movement: mocap.cs.cmu.edu, funded by NSF EIA-0196217.'},
     'materials': [{'name': p[0]} for p in prims], 'meshes': [], 'skins': [skin]}
for i, (name, p, N, uv, j, w, ix) in enumerate(prims):
    G['meshes'].append({'name': name, 'primitives': [{'material': i, 'indices': add(ix.astype('<u2'), 5123, 'SCALAR', 34963), 'attributes': {
        'POSITION': add(F4(p), 5126, 'VEC3', 34962, True), 'NORMAL': add(F4(N), 5126, 'VEC3', 34962), 'TEXCOORD_0': add(F4(uv), 5126, 'VEC2', 34962),
        'JOINTS_0': add(j.astype('u1'), 5121, 'VEC4', 34962), 'WEIGHTS_0': add(F4(w), 5126, 'VEC4', 34962)}}]})
    nodes.append({'name': 'student_' + name, 'mesh': i, 'skin': 0})
top = len(nodes); nodes.append({'name': 'student', 'children': [0] + list(range(len(NAMES), top))})
G['animations'] = []
for c in clips:
    t = add(F4(c['t']), 5126, 'SCALAR', None, True); s, ch = [], []
    def track(node, path, data, typ): s.append({'input': t, 'output': add(F4(data), 5126, typ)}); ch.append({'sampler': len(s) - 1, 'target': {'node': node, 'path': path}})
    track(0, 'translation', c['hips'], 'VEC3')
    for n in NAMES: track(IDX[n], 'rotation', c['rot'][n], 'VEC4')
    G['animations'].append({'name': c['name'], 'samplers': s, 'channels': ch, 'extras': {'speed': round(float(c['speed']), 3)}})
G.update(nodes=nodes, scenes=[{'nodes': [top]}], scene=0, bufferViews=views, accessors=acc)
while len(buf) % 4: buf.append(0)
G['buffers'] = [{'byteLength': len(buf)}]
js = json.dumps(G, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
open(os.path.join(OUT, 'student.glb'), 'wb').write(struct.pack('<4sIIII', b'glTF', 2, 28 + len(js) + len(buf), len(js), 0x4E4F534A) + js + struct.pack('<II', len(buf), 0x004E4942) + buf)

# ---------- textures ----------
tex = lambda f: Image.open(os.path.join(A, 'textures', f))
tex('skin_young_african_male.jpg').convert('RGB').resize((1024, 1024), 3).save(OUT + '/student_skin.jpg', quality=86)
c = tex('outfit_male_casualsuit06.jpg').convert('RGB').resize((1024, 1024), 3); a = np.asarray(c).astype(float); h = 440
g = a[:h].min(2); g = np.where(np.abs(a[:h].max(2) - g) > 14, 215, g); g = np.asarray(Image.fromarray(g.clip(0, 255).astype('u1')).filter(ImageFilter.MedianFilter(25)).filter(ImageFilter.GaussianBlur(5))).astype(float); shade = np.clip(g / 215, .8, 1.08)[..., None]   # drops the printed logo
a[:h] = np.array([38, 104, 62]) * shade; Image.fromarray(a.clip(0, 255).astype('u1')).save(OUT + '/student_clothes.jpg', quality=86)
nm = tex('outfit_male_casualsuit06_normal.jpg').convert('RGB').resize((512, 512), 3)
nm.paste(nm.crop((0, 0, 512, 222)).filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.GaussianBlur(9)), (0, 0)); nm.save(OUT + '/student_clothes_normal.jpg', quality=84)
tex('outfit_shoes05.jpg').convert('RGB').resize((512, 512), 3).save(OUT + '/student_shoes.jpg', quality=84)
tex('eyes_darkbrown.png').convert('RGB').resize((256, 256), 3).save(OUT + '/student_eyes.jpg', quality=88)
for n, f in (('hair', 'eyebrows_eyebrow001.png'), ('lashes', 'eyelashes_eyelashes01.png')): tex(f).convert('RGBA').resize((256, 256), 3).save(f'{OUT}/student_{n}.png', optimize=True)
print({f: os.path.getsize(os.path.join(OUT, f)) // 1024 for f in sorted(os.listdir(OUT))}, 'KB')
