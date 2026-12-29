// Turns the browser campus into files for the Android (Godot) game. Run it after changing campus.json, main.js or scenery.js.
//   1. serve game/:   python3 -m http.server 8123   (inside game/)
//   2. node tools/export_android.js http://localhost:8123/
// Then follow android/README.md to rebuild the app. Needs Playwright.
// It opens the browser game, reads the finished shapes and writes:
//   android/build_src/world.bin + world.json   every shape, joined per map square, and all data (heights, walls, names)
//   android/art/*.png, *.jpg                   pictures, partly repainted at higher quality here
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const OUT = path.join(__dirname, '../android');

function inPage() {
  const X = window.__X, T = THREE, PI = Math.PI, meshes = [], bins = []; let off = 0;
  const { D, cells, LG, lay, S, tcell, treeGeo, near, far, hz, busy, at, list, roads, stands, grid, placed, actors, M, CG } = X;
  const send = (name, body) => fetch('/save/' + name, { method: 'POST', body });
  const srgb = v => Math.pow(Math.max(0, Math.min(1, v)), 1 / 2.2);
  // ---- shape writer: joins equal corners, keeps position, normal, uv, colour (alpha carries a layer number)
  class Out {
    constructor() { this.p = []; this.n = []; this.u = []; this.c = []; this.i = []; this.h = new Map(); }
    v(p, n, u, c, a) {
      const k = `${Math.round(p[0] * 200)},${Math.round(p[1] * 200)},${Math.round(p[2] * 200)},${Math.round(n[0] * 60)},${Math.round(n[1] * 60)},${Math.round(n[2] * 60)},${Math.round(u[0] * 500)},${Math.round(u[1] * 500)},${Math.round(c[0] * 255)},${Math.round(c[1] * 255)},${Math.round(c[2] * 255)},${a}`;
      let i = this.h.get(k); if (i == null) { i = this.p.length / 3; this.h.set(k, i); this.p.push(...p); this.n.push(...n); this.u.push(...u); this.c.push(srgb(c[0]), srgb(c[1]), srgb(c[2]), a / 255); } return i;
    }
    t(a, b, c) { if (a != b && b != c && a != c) this.i.push(a, c, b); } // Godot's front faces wind the other way
    save(name, extra = {}) {
      if (!this.i.length) return; const m = { name, v: this.p.length / 3, i: this.i.length, at: off, ...extra };
      for (const a of [new Float32Array(this.p), new Float32Array(this.n), new Float32Array(this.u), new Float32Array(this.c), new Int32Array(this.i)]) { bins.push(a); off += a.byteLength; } meshes.push(m);
    }
  }
  const outs = new Map(), out = k => { let o = outs.get(k); if (!o) outs.set(k, o = new Out); return o; };
  const SQ = 256, sq = (x, y) => Math.floor((x - D.gx0) / SQ) + '_' + Math.floor((D.gy0 - y) / SQ);
  const geoInto = (o, g, m, tint, layer, uvf) => {
    const P = g.attributes.position, N = g.attributes.normal, U = g.attributes.uv, C = g.attributes.color, nm = m && new T.Matrix3().getNormalMatrix(m), v = new T.Vector3, id = [];
    for (let i = 0; i < P.count; i++) {
      v.fromBufferAttribute(P, i); if (m) v.applyMatrix4(m); const p = [v.x, v.y, v.z]; v.fromBufferAttribute(N, i); if (nm) v.applyMatrix3(nm); v.normalize();
      const u = U ? [U.getX(i), U.getY(i)] : [0, 0], c = C ? [C.getX(i), C.getY(i), C.getZ(i)] : [1, 1, 1];
      id.push(o.v(p, [v.x, v.y, v.z], uvf ? uvf(u) : u, c.map((q, k) => q * (tint ? tint[k] : 1)), layer));
    }
    const I = g.index, n = I ? I.count : P.count; for (let i = 0; i < n; i += 3) o.t(...[0, 1, 2].map(k => id[I ? I.getX(i + k) : i + k]));
  };
  // ---- buildings, walls, kerbs. Small parts (rails, posts, kerbs) go to a second shape that is only drawn nearby.
  const LAYER = ['flat', 'wall', 'wall2', 'rail', 'lib', 'arts', 'pharm', 'pharm0', 'admin', 'ias', 'gs', 'louvre', 'fins', 'roof', 'grille', 'lamp', 'eng', 'hostel', 'brick', 'lattice', 'chapel', 'stone', 'hedge', ...Landmarks.kinds];
  for (const b of cells) {
    const l = Math.max(0, LAYER.indexOf(b.m));
    for (let i = 0; i < b.p.length / 9; i++) {
      const P = [0, 1, 2].map(k => b.p.slice(i * 9 + k * 3, i * 9 + k * 3 + 3)), a = new T.Vector3(...P[0]), e = new T.Vector3(...P[1]).sub(a), f = new T.Vector3(...P[2]).sub(a), area = e.cross(f).length() / 2; if (area < 1e-5) continue;
      const cx = (P[0][0] + P[1][0] + P[2][0]) / 3, cy = -(P[0][2] + P[1][2] + P[2][2]) / 3, o = out((l == 0 && b.m != 'statue' && (area < .9 || b.m == 'kerb') ? 'fine_' : 'main_') + sq(cx, cy));
      o.t(...[0, 1, 2].map(k => o.v(P[k], b.n.slice(i * 9 + k * 3, i * 9 + k * 3 + 3), (l == 13 ? [b.u[i * 6 + k * 2] / 4, -b.u[i * 6 + k * 2 + 1] / 4] : [b.u[i * 6 + k * 2], 1 - b.u[i * 6 + k * 2 + 1]]), b.c.slice(i * 9 + k * 3, i * 9 + k * 3 + 3), l)));
    }
  }
  // ---- ground layers. alpha: 1 tar, 2 earth, 3 grass, 4 concrete, 5 paint, 6 water
  const KIND = { path: 2, tar: 1, dirt: 2, foot: 2, edge: 4, court: 4, grass: 3, lawn: 3, track: 2, water: 6, mark: 5, pave: 4, fresh: 1, gold: 5, block: 4 };
  for (const k in LG) { const c = new T.Color(lay[k]), a = LG[k]; for (let i = 0; i < a.length; i += 9) { const cx = (a[i] + a[i + 3] + a[i + 6]) / 3, cy = -(a[i + 2] + a[i + 5] + a[i + 8]) / 3, o = out('lay_' + sq(cx, cy)); const ax = a[i + 3] - a[i], az = a[i + 5] - a[i + 2], bx = a[i + 6] - a[i], bz = a[i + 8] - a[i + 2], up = az * bx - ax * bz > 0, id = [0, 3, 6].map(q => o.v([a[i + q], a[i + q + 1], a[i + q + 2]], [0, 1, 0], [0, 0], [c.r, c.g, c.b], KIND[k])); up ? o.t(...id) : o.t(id[0], id[2], id[1]); } }
  // ---- terrain squares
  { const G = D.gs, n = SQ / G, Z = (i, j) => D.z[Math.min(D.ny - 1, Math.max(0, i)) * D.nx + Math.min(D.nx - 1, Math.max(0, j))] / 10;
    for (let I = 0; I < D.ny - 1; I += n) for (let J = 0; J < D.nx - 1; J += n) { const o = new Out, id = (i, j) => { const N = new T.Vector3(Z(i, j - 1) - Z(i, j + 1), 2 * G, Z(i - 1, j) - Z(i + 1, j)).normalize(), x = j * G, y = i * G; return o.v([D.gx0 + x, Z(i, j), -(D.gy0 - y)], [N.x, N.y, N.z], [x / 2884.7, y / 2240.4], [1, 1, 1], 0); };
      for (let i = I; i < Math.min(I + n, D.ny - 1); i++) for (let j = J; j < Math.min(J + n, D.nx - 1); j++) { const a = id(i, j), b = id(i + 1, j), c = id(i, j + 1), d = id(i + 1, j + 1); o.t(a, b, c); o.t(b, d, c); } o.save(`land_${J / n}_${I / n}`); } }
  // ---- street furniture, joined per square
  const mk = window.__kit, one = [1, 1, 1], col = h => { const c = new T.Color(h); return [c.r, c.g, c.b]; };
  for (const pool of window.__pools) {
    if (pool.items[0].type) continue; // vehicles are separate
    const lamp = pool.mesh.material.isMeshBasicMaterial;
    pool.items.forEach((o, i) => geoInto(out('props_' + sq(o.x, o.y)), pool.mesh.geometry, pool.mats[i], o.c != null ? col(o.c) : one, lamp ? 15 : 0));
  }
  for (const [k, o] of outs) o.save(k);
  // ---- signs with their own picture
  let sn = 0; const pics = new Map; const saves = [];
  const png = (name, c, type, q) => saves.push(new Promise(r => c.toBlob(b => send(name, b).then(r), type || 'image/png', q)));
  for (const m of S.children) if (m.isMesh && !m.isInstancedMesh && m.material.map?.image?.getContext && [1024, 2048].includes(m.material.map.image.width)) { const c = m.material.map.image; if (!pics.has(c)) { pics.set(c, sn); png(`sign${sn++}.png`, c); } m.updateMatrixWorld(); const o = new Out; geoInto(o, m.geometry, m.matrixWorld, one, 0, u => [u[0], 1 - u[1]]); o.save('sign_' + meshes.length, { pic: pics.get(c) }); }
  // wires
  for (const m of S.children) if (m.isLineSegments) { const a = m.geometry.attributes.position.array; bins.push(new Float32Array(a)); meshes.push({ name: 'wires', v: a.length / 3, i: 0, at: off }); off += a.length * 4; }

  // ---- trees. One picture for all leaves: 1024 x 1024, leaf top left, broad leaf top right, palm frond, grass, white corner
  const cv = (w, h = w) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return [c, c.getContext('2d', { willReadFrequently: true })]; };
  let seed = 5; const R = () => (seed = seed * 16807 % 2147483647) / 2147483647;
  const [at1, g] = cv(1024);
  const leaves = (X0, n, len, wide) => { for (let i = 0; i < n; i++) { const f = i / n, a = R() * 7, r = Math.pow(R(), .58) * (240 - len) * (.52 + .48 * Math.pow(Math.abs(Math.sin(a * 3.5 + X0)), .7)), l = 70 + f * 120 + R() * 50; g.save(); g.translate(X0 + 256 + Math.cos(a) * r, 256 + Math.sin(a) * r); g.rotate(R() * 7); g.fillStyle = `rgb(${l * .84 | 0},${l | 0},${l * .56 | 0})`; const L = len * (.7 + R() * .5), W = wide * (.8 + R() * .4); g.beginPath(); g.moveTo(-L, 0); g.quadraticCurveTo(-L * .1, -W, L, 0); g.quadraticCurveTo(-L * .1, W, -L, 0); g.fill(); g.strokeStyle = `rgba(235,245,190,${.18 + f * .25})`; g.lineWidth = 1; g.beginPath(); g.moveTo(-L, 0); g.lineTo(L, 0); g.stroke(); g.restore(); } };
  leaves(0, 560, 27, 11); leaves(512, 380, 38, 15);
  { g.strokeStyle = '#cfe08a'; g.lineWidth = 9; g.beginPath(); g.moveTo(4, 640); g.lineTo(760, 640); g.stroke(); for (let x = 12; x < 752; x += 6) { const l = 112 * Math.sin(Math.min(1, (764 - x) / 450) * 1.57) * Math.min(1, .35 + x / 210); g.strokeStyle = `rgb(${120 + R() * 60 | 0},${165 + R() * 80 | 0},76)`; g.lineWidth = 5; for (const s of [-1, 1]) { g.beginPath(); g.moveTo(x, 640); g.quadraticCurveTo(x + 22, 640 + s * l * .5, x + 48, 640 + s * l * (.85 + R() * .15)); g.stroke(); } } }
  for (let i = 0; i < 170; i++) { const x = 30 + R() * 450, h = 90 + R() * 130, b = (R() - .5) * 90, l = 24 + R() * 30; g.fillStyle = `hsl(${50 + R() * 34},${34 + R() * 16}%,${l}%)`; g.beginPath(); g.moveTo(x - 4, 1022); g.quadraticCurveTo(x + b * .2 - 3, 1022 - h * .6, x + b, 1022 - h); g.quadraticCurveTo(x + b * .2 + 5, 1022 - h * .55, x + 5, 1022); g.fill(); }
  g.fillStyle = '#fff'; g.fillRect(832, 768, 192, 256);
  png('leaves.png', at1);
  const WHITE = [.91, .87], leafUV = q => u => u[0] < .05 ? WHITE : [q * .5 + .008 + (u[0] - .06) / .88 * .484, .008 + (1 - u[1] - .06) / .88 * .484], palmUV = u => u[0] == .5 && u[1] == .5 ? WHITE : [.004 + u[0] * .742, .508 + (1 - u[1]) * .234];
  const red = (i, s, h) => i % 5 && h > -.35 ? [s, (.15 + .1 * (i % 3)) * s, .05 * s] : [.24 * s, .36 * s, .12 * s];
  // kind: near shape, far shape, uv map, colour gain
  const K = [[treeGeo(11, 8, .62, 0, 3), treeGeo(7, 1, 1.2, 0, 5), leafUV(0), 1], [treeGeo(9, 8, .68, 0, 71), treeGeo(7, 1, 1.25, 0, 9), leafUV(1), 1], [treeGeo(4, 6, .66, 1, 19), treeGeo(3, 1, 1.3, 1, 8), leafUV(0), 1], [treeGeo(12, 7, .6, 0, 29), treeGeo(8, 1, 1.1, 0, 31), leafUV(0), 1], [near[4], far[4], palmUV, 1], [treeGeo(12, 7, .74, 0, 43, red, .36), treeGeo(9, 1, 1.15, 0, 43, red, .36), leafUV(0), 2.3], [near[6], far[6], () => WHITE, 1]];
  // brown trunks: corners that use the white patch of a leafy shape
  K.forEach(([n, f, uv, gain], k) => { if (k == 4 || k == 6) return; for (const q of [n, f]) { const U = q.attributes.uv, C = q.attributes.color; for (let i = 0; i < U.count; i++) if (U.getX(i) < .05) C.setXYZ(i, .42 / gain, .3 / gain, .2 / gain); } });
  K.forEach(([n, , uv], k) => { const o = new Out; geoInto(o, n, null, one, 0, uv); o.save('tree_' + k); });
  const TQ = 96, trees = {}, farO = new Map, dm = new T.Object3D, tc = new T.Color, inst = [];
  for (const [key, a] of tcell) { const k = +key.split(',')[2]; for (const [x, y, r, h] of a) {
    const ro = R() * 7; dm.position.set(x, hz(x, y) - .05, -y); dm.rotation.y = ro; dm.scale.set(r, h, r); dm.updateMatrix();
    k > 4 ? tc.setScalar(.75 + R() * .25) : k == 4 ? tc.setHSL(.23 + R() * .04, .4, .38 + R() * .08) : k == 3 ? tc.setHSL(.27 + R() * .03, .42, .22 + R() * .05) : tc.setHSL(.2 + R() * .1, .34 + R() * .18, .3 + R() * .13);
    const gain = K[k][3], c = [tc.r * gain, tc.g * gain, tc.b * gain], q = Math.floor((x - D.gx0) / TQ) + '_' + Math.floor((D.gy0 - y) / TQ);
    (trees[q + '_' + k] || (trees[q + '_' + k] = [])).push(x, hz(x, y) - .05, -y, ro, r, h, ...c.map(v => v));
    if (!farO.has(q)) farO.set(q, new Out); geoInto(farO.get(q), K[k][1], dm.matrix, c, 0, K[k][2]); } }
  for (const [q, o] of farO) o.save('far_' + q);
  // ---- vehicles
  for (const [t, r] of Object.entries(actors.rides)) { const car = r.make(0xffffff), w = car.g.children.find(q => q.isGroup).children[0].children[0]; for (const [n, geo] of [['near', r.near], ['far', r.far], ['body', car.body.geometry], ['wheel', w.geometry]]) { const o = new Out; geoInto(o, geo, null, one, 255); o.save(`ride_${t}_${n}`); }
    inst.push({ type: t, wheels: car.g.children.filter(q => q.isGroup).map(q => [q.position.x, q.position.y, q.position.z]), ...Object.fromEntries(['long', 'wide', 'top', 'pull', 'base', 'high', 'eye', 'open', 'seat'].map(k => [k, r[k]])) }); }

  // ---- pictures of walls: 4 x 9 grid. alpha 128 marks glass, for reflections by day and light at night
  const [fc, fg] = cv(2048, 4608); fg.fillStyle = '#fff'; fg.fillRect(0, 0, 2048, 4608);
  const WIN = { ...Landmarks.glass, chapel: [[40, 110, 190, 250], [282, 110, 190, 250]], wall: [[128, 146, 256, 212]], wall2: [[128, 146, 256, 212]], rail: [[52, 150, 210, 170]], hostel: [[70, 116, 372, 214]], eng: [[36, 110, 282, 206]], lib: [[60, 130, 162, 230], [290, 130, 162, 230]], admin: [[112, 132, 288, 188]], arts: [[52, 110, 172, 258], [288, 110, 172, 258]], ias: [[60, 160, 162, 150], [280, 160, 162, 150]], gs: [[56, 106, 400, 150]], louvre: [[58, 92, 184, 236], [274, 92, 184, 236]], fins: [[92, 92, 328, 250]], pharm0: [[90, 70, 112, 90], [300, 70, 112, 90], [90, 190, 112, 90], [300, 190, 112, 90], [90, 310, 112, 90], [300, 310, 112, 90]] };
  LAYER.forEach((k, i) => { const src = M[k]?.map?.image; if (!src) return; const x = i % 4 * 512, y = (i >> 2) * 512, [c, q] = cv(512); if (k == 'roof') { for (let a = 0; a < 4; a++) for (let b = 0; b < 4; b++) q.drawImage(src, a * 128, b * 128); } else q.drawImage(src, 0, 0, 512, 512);
    const d = q.getImageData(0, 0, 512, 512), e = d.data;
    for (const [wx, wy, ww, wh] of WIN[k] || []) for (let v = wy; v < wy + wh; v++) for (let u = wx; u < wx + ww; u++) { const j = (v * 512 + u) * 4; if (e[j] * .3 + e[j + 1] * .59 + e[j + 2] * .11 < 125) e[j + 3] = 128; }
    // soft shadow under sills and slabs, streaks where rain runs down
    if (!/roof|grille|brick|lattice|stone|hedge/.test(k)) for (let u = 0; u < 512; u++) { const s = Math.max(0, Math.sin(u * .11) * Math.sin(u * .037 + 1) * Math.sin(u * .47)); for (let v = 0; v < 512; v++) { const j = (v * 512 + u) * 4; if (e[j + 3] < 255) continue; const m = 1 - s * .06 * (1 - v / 512) - .1 * Math.exp(-v / 26); e[j] *= m; e[j + 1] *= m; e[j + 2] *= m * (1 - s * .02); } }
    fg.clearRect(x, y, 512, 512); fg.putImageData(d, x, y); });
  png('walls.png', fc);
  // ---- repeating close-up pictures: tar, earth, grass, plaster. Middle grey means "no change".
  const lat = new Map, val = (x, y, p, s) => { const k = ((x % p + p) % p) + ((y % p + p) % p) * p + s * 1e6; let v = lat.get(k); if (v == null) { const q = Math.sin(k * 12.9898 + 4.1) * 43758.5453; lat.set(k, v = q - Math.floor(q)); } return v; };
  const ns = (x, y, p, s) => { const i = Math.floor(x), j = Math.floor(y); let u = x - i, v = y - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); return (val(i, j, p, s) * (1 - u) + val(i + 1, j, p, s) * u) * (1 - v) + (val(i, j + 1, p, s) * (1 - u) + val(i + 1, j + 1, p, s) * u) * v; };
  const fb = (x, y, p, o, s) => { let a = 0, w = .5, t = 0; for (let i = 0; i < o; i++) { a += ns(x * p, y * p, p, s + i) * w; t += w; w *= .55; p *= 2; } return a / t - .5; };
  const [dc, dg] = cv(1024), W = 512;
  [0, 1, 2, 3].forEach(k => { const im = dg.createImageData(W, W), e = im.data; for (let y = 0; y < W; y++) for (let x = 0; x < W; x++) { const u = x / W, v = y / W, j = (y * W + x) * 4; let r, G, b; if (k == 0) { const q = 128 + fb(u, v, 4, 4, 1) * 70 + (val(x, y, W, 9) - .5) * 70 + (val(x >> 1, y >> 1, 256, 12) > .93 ? 34 : 0); r = q; G = q; b = q * 1.01; } else if (k == 1) { const q = 128 + fb(u, v, 5, 6, 20) * 150 + (val(x, y, W, 29) - .5) * 26, st = fb(u, v, 48, 2, 33) > .2 ? 26 : 0; r = q + st * .8; G = q * .98 + st; b = q * .95 + st * 1.1; } else if (k == 3) { const q = 128 + fb(u, v, 3, 5, 60) * 74 + (val(x, y, W, 69) - .5) * 14; r = q; G = q * .995; b = q * .98; } else { r = 82; G = 88; b = 70; } e[j] = r; e[j + 1] = G; e[j + 2] = b; e[j + 3] = 255; } dg.putImageData(im, k % 2 * W, (k >> 1) * W); });
  { const [c, q] = cv(W); q.fillStyle = 'rgb(78,82,60)'; q.fillRect(0, 0, W, W); for (let i = 0; i < 15000; i++) { const f = i / 15000, x = R() * W, y = R() * W, a = -PI / 2 + (R() - .5) * 2.2, l = 9 + R() * 17, t = 62 + f * 88 + R() * 52, dry = fb(x / W, y / W, 4, 3, 80) > .06 ? 1.07 : .97; q.strokeStyle = `rgb(${t * dry | 0},${t * 1.04 | 0},${t * .72 | 0})`; q.lineWidth = 1.6; for (const ox of [-W, 0, W]) for (const oy of [-W, 0, W]) { if (x + ox < -30 || x + ox > W + 30 || y + oy < -30 || y + oy > W + 30) continue; q.beginPath(); q.moveTo(x + ox, y + oy); q.lineTo(x + ox + Math.cos(a) * l, y + oy + Math.sin(a) * l); q.stroke(); } } dg.drawImage(c, 0, W); }
  png('close.png', dc);
  // clouds seen from below: red = thickness, green = light on top edges. Left edge meets right edge.
  { const w = 2048, h = 512, [c, q] = cv(w, h), im = q.createImageData(w, h), e = im.data; for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const el = (1 - y / h) * PI / 2, k = 1 / (Math.sin(el) + .16), a = x / w * 2 * PI, X = Math.cos(a) * Math.cos(el) * k * .1 + .5, Y = Math.sin(a) * Math.cos(el) * k * .1 + .5; const n = fb(X, Y, 7, 7, 200), n2 = fb(X + .006, Y + .004, 7, 5, 200), t = Math.max(0, Math.min(1, (n + .012) / .17)), j = (y * w + x) * 4; e[j] = t * t * (3 - 2 * t) * 255 * Math.min(1, el / .12); e[j + 1] = Math.max(0, Math.min(255, 175 + (n - n2) * 1500 - t * 45)); e[j + 2] = 0; e[j + 3] = 255; } q.putImageData(im, 0, 0); png('clouds.png', c); }
  png('map.jpg', X.mapC, 'image/jpeg', .9);
  // hills ring
  { const o = new Out, N = 180, shape = (a, s) => Math.sin(a * 3 + s) * .4 + Math.sin(a * 7 + s * 2.3) * .28 + Math.sin(a * 13 + s * 5) * .13 + Math.sin(a * 29 + s) * .05; for (const [r, base, amp, s, tone] of [[3600, 270, 190, 1.7, .4], [2900, 150, 130, 4.1, .8]]) for (let i = 0; i < N; i++) { const V = [i, i + 1].map(k => { const a = k / N * 2 * PI, h = Math.max(20, base + amp * shape(a, s)), C = Math.cos(a) * r * .28, Z = Math.sin(a) * r * .28; return [o.v([C, -73, Z], [0, 1, 0], [0, 0], one, 0), o.v([C, h * .28, Z], [0, 1, 0], [tone, 0], one, 0)]; }); o.t(V[0][0], V[1][0], V[1][1]); o.t(V[0][0], V[1][1], V[0][1]); } o.save('hills'); }

  // ---- walls to bump into, listed for every 8 m square, so the phone looks at one short list per step
  const skip = new Set(placed.rides.flatMap(o => o.segs)), uniq = new Set; for (const a of grid.values()) for (const s of a) if (!skip.has(s)) uniq.add(s);
  const GS = 8, gw = Math.ceil(2884.7 / GS), gh = Math.ceil(2240.4 / GS), segs = [], tops = [], lists = Array.from({ length: gw * gh }, () => []);
  for (const s of uniq) { const id = segs.length / 5; segs.push(s[0], s[1], s[2], s[3], s[4] || 0); tops.push(+(s.h || 0).toFixed(2)); const pad = 2.6 + (s[4] || 0), L = Math.hypot(s[2] - s[0], s[3] - s[1]), n = Math.ceil(L / 3) + 1, seen = new Set; for (let i = 0; i <= n; i++) { const x = s[0] + (s[2] - s[0]) * i / n - D.gx0, y = D.gy0 - (s[1] + (s[3] - s[1]) * i / n); for (let a = Math.floor((x - pad) / GS); a <= Math.floor((x + pad) / GS); a++) for (let b = Math.floor((y - pad) / GS); b <= Math.floor((y + pad) / GS); b++) if (a >= 0 && b >= 0 && a < gw && b < gh) seen.add(b * gw + a); } for (const c of seen) lists[c].push(id); }
  const start = [0], items = []; for (const l of lists) { items.push(...l); start.push(items.length); }
  // solid[] : 0 free, 1 road or paved, 2 inside a building. One value per 1.25 m
  // no grass on the paved and earth yards
  const yard = Landmarks.ground.filter(g => g[2] != 'lawn').map(g => g[0]).concat([[[8, -4], [16, -11], [62, -11], [62, 11], [16, 11], [8, 4]].map(([u, v]) => { const g = D.gates[0], c = Math.cos(g.a), s = Math.sin(g.a); return [g.p[0] + u * c - v * s, g.p[1] + u * s + v * c]; })]), bareG = (x, y) => yard.some(p => { let c = false; for (let i = 0, j = p.length - 1; i < p.length; j = i++) if ((p[i][1] > y) != (p[j][1] > y) && x < (p[j][0] - p[i][0]) * (y - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]) c = !c; return c; });
  const RS = 1.25, rw = Math.floor(2884.7 / RS), rh = Math.floor(2240.4 / RS), solid = new Uint8Array(rw * rh); const gi = X.green;
  for (let j = 0; j < rh; j++) for (let i = 0; i < rw; i++) { const x = D.gx0 + (i + .5) * RS, y = D.gy0 - (j + .5) * RS; solid[j * rw + i] = at(x, y) ? 2 : busy(x, y) ? 1 : gi(x, y) && !bareG(x, y) ? 3 : 0; }
  const B = list.map(o => ({ id: o.id, n: o.name || '', k: D.cats[o.cat], lv: o.lv, known: o.known, x: o.x, y: o.y, a: o.area, r: o.r.flat(), dep: o.dep || [], z0: +o.z0.toFixed(2), H: +(o.H || 0).toFixed(2), f: o.front && !/unfinished|under|amphi/.test(D.cats[o.cat]) && o.H >= 2.7 ? [...o.front[0], ...o.front[1]] : null }));
  const places = []; { const P = game.P; for (const [n, f] of game.PL) { f(); places.push([n, P.x, P.y, P.yaw]); } }
  const doc = { meshes, trees, rides: inst, parked: placed.rides.map(o => [o.type, o.x, o.y, o.z, o.a, o.c]), lamps: placed.posts.map(o => [o.lx, o.ly, o.z + 7.2]), segs, gw, gh, GS, start, items, rw, rh, RS, hx: D.nx, hy: D.ny, hs: D.gs, gx0: D.gx0, gy0: D.gy0, z: D.z, stands: stands.map(s => ({ a: s.a.flat(), b: s.b.flat(), k: s.k, z: s.z, h0: s.h0, dh: s.dh })), buildings: B, roads: roads.map(r => ({ n: r.n || '', p: r.p.flat(), w: r.w, s: r.s, one: r.one })), tops, flags: X.flags, benches: placed.benches.map(o => [o.x, o.y, o.z, o.a]), stalls: placed.stalls.map(o => [o.x, o.y, o.z, o.a]), extra: X.extra.map(e => [e.name, e.x, e.y]), places, sc: D.sc, tris: meshes.reduce((a, m) => a + m.i / 3, 0) };
  return Promise.all([...saves, send('solid.bin', solid), send('world.json', JSON.stringify(doc)), send('world.bin', new Blob(bins))]).then(() => ({ tris: doc.tris, meshes: meshes.length, MB: off / 1e6, treeSets: Object.keys(trees).length, segs: segs.length / 5, items: items.length, signs: sn }));
}

(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), p = await b.newPage();
  p.on('pageerror', e => console.log('ERR', e.stack)); p.on('console', m => m.type() == 'error' && console.log(m.text()));
  const swap = (file, pairs) => p.route('**/' + file, async r => { const x = await r.fetch(); let t = await x.text(); for (const [a, c] of pairs) { if (!t.includes(a)) throw Error('main code changed, not found: ' + a); t = t.replace(a, () => c); } r.fulfill({ response: x, body: t }); });
  await swap('main.js', [['for(const b of cells.values()){const g=new', 'const savedCells=[...cells.values()].map(b=>({...b}));for(const b of cells.values()){const g=new'], ['window.game={P,', 'window.__X={D,cells:savedCells,LG,lay,S,tcell,treeGeo,near,far,hz,busy,at,list,roads,stands,grid,placed,actors,M,CG,mapC,green,extra,flags};window.game={P,']]);
  await swap('scenery.js', [['const pools = [];', 'const pools = window.__pools = [];']]);
  await p.route('**/save/*', r => { const n = decodeURIComponent(r.request().url().split('/save/')[1]), f = path.join(OUT, /\.(bin|json)$/.test(n) ? 'build_src' : 'art', n); fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f, r.request().postDataBuffer()); r.fulfill({ body: 'ok' }); });
  await p.goto(process.argv[2] || 'http://localhost:8123/'); await p.waitForFunction(() => window.game, null, { timeout: 60000 });
  await p.evaluate(() => game.pause(true)); console.log(await p.evaluate(inPage)); await b.close();
})();
