// UNN Campus Life: everything that dresses the campus beyond the buildings, ground and trees.
// Loaded before main.js. main.js calls ground() before road meshes are built and place() after trees are planted.
//
// WHAT IS REAL: building and road names, and the roads, buildings and car parks that objects stand beside.
// WHAT IS A GUESS: the exact spot and look of every lamp, pole, tank, sign, bench, stall and vehicle.
// Correct these from Paul's photos. Each kind has its own block below, so one can be changed or removed alone.
window.Scenery = (() => {
const T = THREE, PI = Math.PI;

// ---------- small geometry kit: coloured parts merged into one shape. x is forward, y is up.
const part = (geo, colour, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) => ({ geo, colour, m: new T.Matrix4().compose(new T.Vector3(x, y, z), new T.Quaternion().setFromEuler(new T.Euler(rx, ry, rz)), new T.Vector3(1, 1, 1)) });
const box = (w, h, d, c, x, y, z, rx, ry, rz) => part(new T.BoxGeometry(w, h, d), c, x, y, z, rx, ry, rz);
const cyl = (r1, r2, h, n, c, x, y, z, rx, ry, rz) => part(new T.CylinderGeometry(r1, r2, h, n), c, x, y, z, rx, ry, rz);
function merge(parts) {
  const P = [], N = [], C = [];
  for (const { geo, colour, m } of parts) {
    const g = (geo.index ? geo.toNonIndexed() : geo.clone()).applyMatrix4(m), c = new T.Color(colour);
    P.push(...g.attributes.position.array); N.push(...g.attributes.normal.array);
    for (let i = 0; i < g.attributes.position.count; i++) C.push(c.r, c.g, c.b);
  }
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(P, 3));
  g.setAttribute('normal', new T.Float32BufferAttribute(N, 3));
  g.setAttribute('color', new T.Float32BufferAttribute(C, 3));
  return g;
}

// ---------- models
const STEEL = 0x8b9296;
const MODELS = {
  lampPost: () => merge([cyl(.06, .1, 7.4, 6, STEEL, 0, 3.7, 0), box(1.7, .07, .07, STEEL, .8, 7.3, 0, 0, 0, .12), box(.8, .05, 1.1, 0x1d2c4a, -.1, 7.75, 0, 0, 0, .3), cyl(.22, .26, .5, 6, 0xa9a294, 0, .2, 0)]),
  lampHead: () => merge([box(.62, .09, .24, 0xffffff, 1.55, 7.36, 0, 0, 0, .12)]),
  pole: () => merge([cyl(.1, .16, 9, 6, 0x7d6b58, 0, 4.4, 0), box(.1, .12, 1.9, 0x5c4a3a, 0, 8.4, 0), ...[-.8, 0, .8].map(z => cyl(.05, .07, .2, 5, 0xe8e4da, 0, 8.56, z))]),
  tankStand: () => merge([...[[-.75, -.75], [.75, -.75], [.75, .75], [-.75, .75]].map(([x, z]) => box(.1, 3.3, .1, 0x6d5a4b, x, 1.5, z)), box(1.8, .1, 1.8, 0x6d5a4b, 0, 3.15, 0), box(1.5, .06, .06, 0x6d5a4b, 0, 1.6, .75), box(1.5, .06, .06, 0x6d5a4b, 0, 1.6, -.75), box(.06, .06, 1.5, 0x6d5a4b, .75, 1.6, 0), cyl(.03, .03, 3.2, 5, 0xd5d8d8, .9, 1.5, .3)]),
  tank: () => merge([cyl(.86, .86, 1.5, 14, 0xffffff, 0, 3.95, 0), ...[3.45, 3.95, 4.45].map(y => cyl(.91, .91, .12, 14, 0xdddddd, 0, y, 0)), cyl(.26, .86, .3, 14, 0xffffff, 0, 4.85, 0), cyl(.26, .26, .1, 10, 0xbbbbbb, 0, 5.05, 0)]),
  bench: () => merge([box(1.9, .1, .5, 0xb8ad99, 0, .46, 0), box(.16, .46, .42, 0x9c917e, -.7, .2, 0), box(.16, .46, .42, 0x9c917e, .7, .2, 0)]),
  bin: () => merge([cyl(.27, .22, .8, 10, 0x2c6b46, 0, .42, 0), cyl(.29, .29, .06, 10, 0x1d4a30, 0, .84, 0)]),
  stall: () => merge([box(1.5, .06, .8, 0x8a6238, 0, .78, 0), ...[[-.65, -.3], [.65, -.3], [.65, .3], [-.65, .3]].map(([x, z]) => box(.06, .8, .06, 0x6b4a2a, x, .38, z)), box(.5, .26, .36, 0xc7432f, -.4, .94, 0), box(.4, .2, .4, 0xe6b83c, .15, .91, .05), cyl(.09, .09, .26, 8, 0x3f8f58, .55, .94, -.1), cyl(.03, .03, 2.4, 6, 0xdadada, 0, 1.2, -.55), box(.36, .42, .36, 0x2f66a8, 1.15, .22, .25), box(.36, .42, .36, 0xb93a32, -1.2, .22, .3)]),
  shade: () => merge([cyl(.05, 1.35, .5, 8, 0xffffff, 0, 2.45, -.55)]),
};

// ---------- a pool draws only the copies near the player, so thousands of objects stay cheap on a phone
const pools = [];
const dummy = new T.Object3D(), tint = new T.Color();
// from: nearer than this the item is left to another, finer pool. An item with `gone` set is not drawn (someone is driving it).
const matrix = o => { dummy.position.set(o.x, o.z, -o.y); dummy.rotation.set(0, o.a || 0, o.pitch || 0); dummy.scale.setScalar(o.k || 1); dummy.updateMatrix(); return dummy.matrix.clone(); };
function pool(S, geo, mat, items, reach, shadow = true, from = 0) {
  if (!items.length) return;
  const mesh = new T.InstancedMesh(geo, mat, items.length);
  mesh.count = 0; mesh.frustumCulled = false; mesh.castShadow = shadow; mesh.receiveShadow = true;
  const mats = items.map(matrix);
  if (items[0].c != null) mesh.setColorAt(0, tint.set(0xffffff));
  S.add(mesh); pools.push({ mesh, items, mats, reach, from });
}
function moved(o) { for (const p of pools) { const i = p.items.indexOf(o); if (i >= 0) p.mats[i] = matrix(o); } lastX = 1e9; }
let lastX = 1e9, lastY = 1e9, lastHigh = null, lamps = [];
function update(x, y, high, lampU) {
  if (high === lastHigh && Math.hypot(x - lastX, y - lastY) < 5) return;
  lastX = x; lastY = y; lastHigh = high;
  for (const p of pools) {
    const r = p.reach * (high ? 2.2 : 1); let n = 0;
    p.items.forEach((o, i) => {
      const d = (o.x - x) ** 2 + (o.y - y) ** 2; if (o.gone || d > r * r || d < p.from * p.from) return;
      p.mesh.setMatrixAt(n, p.mats[i]);
      if (o.c != null) p.mesh.setColorAt(n, tint.set(o.c));
      n++;
    });
    p.mesh.count = n; p.mesh.instanceMatrix.needsUpdate = true;
    if (p.mesh.instanceColor) p.mesh.instanceColor.needsUpdate = true;
  }
  // the nearest lamps light the ground and walls at night
  const near = lamps.map(o => [(o.lx - x) ** 2 + (o.ly - y) ** 2, o]).sort((a, b) => a[0] - b[0]);
  lampU.forEach((v, i) => near[i] ? v.set(near[i][1].lx, near[i][1].z + 7.2, -near[i][1].ly) : v.set(0, -999, 0));
}

// ---------- shared placement helpers
// points every `step` metres along a road, with the direction of travel
function along(p, step, start = step / 2) {
  const out = []; let left = start;
  for (let i = 1; i < p.length; i++) {
    const [a, b] = [p[i - 1], p[i]], l = Math.hypot(b[0] - a[0], b[1] - a[1]), h = Math.atan2(b[1] - a[1], b[0] - a[0]);
    while (left <= l) { out.push([a[0] + (b[0] - a[0]) * left / l, a[1] + (b[1] - a[1]) * left / l, h]); left += step; }
    left -= l;
  }
  return out;
}
const segDist = (x, y, a, b) => { const dx = b[0] - a[0], dy = b[1] - a[1], t = Math.max(0, Math.min(1, ((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy || 1))); return Math.hypot(x - a[0] - dx * t, y - a[1] - dy * t); };

// ---------- roads up close: raised black and white kerbs, white edge lines, centre dashes, crossings, red earth footpaths, parking bays
// The look follows open photos of the main UNN roads (Wikimedia Commons). Where each crossing sits is a guess.
function ground({ D, roads, pts, ribbon, strip, kerb, at }) {
  const tar = roads.filter(r => r.s == 0), G = 20, near = new Map();
  const key = (x, y) => Math.floor(x / G) * 10007 + Math.floor(y / G);
  for (const r of roads) r.p.forEach((c, i) => {
    if (!i) return; const a = r.p[i - 1], n = Math.ceil(Math.hypot(c[0] - a[0], c[1] - a[1]) / 8), seen = new Set();
    for (let k = 0; k <= n; k++) for (let u = -1; u < 2; u++) for (let v = -1; v < 2; v++) { const q = key(a[0] + (c[0] - a[0]) * k / n + u * G, a[1] + (c[1] - a[1]) * k / n + v * G); if (!seen.has(q)) { seen.add(q); near.has(q) ? near.get(q).push([r, a, c]) : near.set(q, [[r, a, c]]); } }
  });
  const crossed = (x, y, own, gap) => (near.get(key(x, y)) || []).some(([r, a, c]) => r != own && segDist(x, y, a, c) < r.w / 2 + gap);
  const park = D.park.map(pts), inPark = (x, y) => park.some(p => { const cx = (p[0][0] + p[2][0]) / 2, cy = (p[0][1] + p[2][1]) / 2; return Math.hypot(x - cx, y - cy) < Math.hypot(p[0][0] - cx, p[0][1] - cy) + 1; });
  // no kerbs or lines across the Main Gate fountain square, and a gap in the kerb where a yard opens to the road
  const g0 = D.gates[0], c0 = Math.cos(g0.a), s0 = Math.sin(g0.a), openAt = (x, y) => { const X = x - g0.p[0], Y = y - g0.p[1], u = X * c0 + Y * s0, v = -X * s0 + Y * c0; return u > 9 && u < 61 && Math.abs(v) < 10.4 || Landmarks.gaps.some(q => x > q[0] && x < q[1] && y > q[2] && y < q[3]); };
  for (const r of tar) {
    const main = r.w >= 7;
    if (main) {
      // kerb blocks 1.6 m long, painted in turn, missing wherever another road or a car park joins
      along(r.p, 1.6).forEach(([x, y, h], i) => {
        const c = Math.cos(h), s = Math.sin(h);
        for (const e of [-1, 1]) { const o = e * (r.w / 2 + .1), px = x - s * o, py = y + c * o; if (crossed(px, py, r, .5) || inPark(px, py) || at(px, py) || openAt(px, py) || D.gates.some(g => Math.hypot(g.p[0] - px, g.p[1] - py) < 9)) continue; kerb(px, py, h, 1.6, i % 2); }
      });
      along(r.p, 3).forEach(([x, y, h]) => { const c = Math.cos(h), s = Math.sin(h); for (const e of [-1, 1]) { const o = e * (r.w / 2 - (r.fresh ? .6 : .42)), px = x - s * o, py = y + c * o; if (!crossed(px, py, r, .6) && !openAt(px, py)) strip([px - c * 1.5, py - s * 1.5], [px + c * 1.5, py + s * 1.5], r.fresh ? .15 : .1, .23, r.fresh ? 'gold' : 'mark'); } });
      // white arrows, one to each side, on the roads renewed in 2026
      if (r.fresh) along(r.p, 58).forEach(([x, y, h]) => { if (crossed(x, y, r, 7)) return; for (const e of [-1, 1]) { const X = x - Math.sin(h) * e * 1.6, Y = y + Math.cos(h) * e * 1.6, c = -e * Math.cos(h), s = -e * Math.sin(h), q = (u, v) => [X + c * u - s * v, Y + s * u + c * v]; strip(q(-1.5, 0), q(.7, 0), .16, .23, 'mark'); for (const k of [-1, 1]) strip(q(1.5, 0), q(.4, k * .5), .22, .23, 'mark'); } });
      // zebra crossings well away from junctions
      let last = -200, run = 0; along(r.p, 6).forEach(([x, y, h]) => {
        run += 6; if (run - last < 170 || crossed(x, y, r, 12)) return; last = run; const c = Math.cos(h), s = Math.sin(h);
        for (let o = -r.w / 2 + .8; o < r.w / 2 - .4; o += 1.05) { const px = x - s * o, py = y + c * o; strip([px - c * 1.1, py - s * 1.1], [px + c * 1.1, py + s * 1.1], .55, .225, 'mark'); }
      });
    }
    if (main) for (const [x, y, h] of along(r.p, 6)) {
      if (crossed(x, y, r, 3) || openAt(x, y)) continue; // keep junctions clear
      const c = Math.cos(h), s = Math.sin(h); strip([x - c, y - s], [x + c, y + s], .14, .22, 'mark');
    }
  }
  for (const b of bays(D, pts)) for (const e of [-1.35, 1.35]) {
    const c = Math.cos(b.a), s = Math.sin(b.a), x = b.x - s * e, y = b.y + c * e;
    ribbon([[x - c * 2.4, y - s * 2.4], [x + c * 2.4, y + s * 2.4]], .1, .2, 'mark', false);
  }
}
// two rows of bays along the long sides of each mapped car park
function bays(D, pts) {
  const out = [];
  for (const f of D.park) {
    const p = pts(f), l = (a, b) => Math.hypot(b[0] - a[0], b[1] - a[1]), q = l(p[0], p[1]) > l(p[1], p[2]) ? p : [p[1], p[2], p[3], p[0]];
    const cx = (q[0][0] + q[2][0]) / 2, cy = (q[0][1] + q[2][1]) / 2;
    for (const [a, b] of [[q[0], q[1]], [q[2], q[3]]]) {
      const L = l(a, b), ux = (b[0] - a[0]) / L, uy = (b[1] - a[1]) / L; let nx = -uy, ny = ux;
      if ((cx - a[0]) * nx + (cy - a[1]) * ny < 0) { nx = -nx; ny = -ny; }
      for (let t = 3; t < L - 3; t += 2.7) out.push({ x: a[0] + ux * t + nx * 3.2, y: a[1] + uy * t + ny * 3.2, a: Math.atan2(ny, nx) });
    }
  }
  return out;
}

// ---------- place everything
function place(C) {
  const { S, D, LM, glow, roads, list, pts, hz, busy, at, inside, put, grid, cell, seg, rnd, cv, tex, night } = C;
  const bnd = pts(D.bnd), stand = [...[D.stad.ground].map(pts), pts(D.stad.aro)];
  const taken = new Map(), tk = (x, y) => Math.floor(x / 8) * 10007 + Math.floor(y / 8);
  // free ground: on campus, off roads, outside buildings and stands, and not on top of a tree or another object
  const clear = (x, y, r = .6) => {
    if (!inside(bnd, x, y) || stand.some(p => inside(p, x, y))) return false;
    for (const [dx, dy] of [[0, 0], [r, 0], [-r, 0], [0, r], [0, -r]]) if (busy(x + dx, y + dy) || at(x + dx, y + dy)) return false;
    for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) {
      for (const s of grid.get(cell(x + i * 8, y + j * 8)) || []) if (segDist(x, y, [s[0], s[1]], [s[2], s[3]]) < r + .35) return false;
      for (const o of taken.get(tk(x + i * 8, y + j * 8)) || []) if (Math.hypot(o[0] - x, o[1] - y) < r + o[2]) return false;
    }
    return true;
  };
  const claim = (x, y, r, solid = 0) => { put(taken, tk(x, y), [x, y, r]); if (solid) put(grid, cell(x, y), [x, y, x + .01, y, solid]); };
  const plain = a => a.map(({ c, ...o }) => o); // same places, without the paint colour
  const vc = glow(LM({ vertexColors: true }));

  // street lights beside the wider tarred roads
  const posts = [];
  for (const r of roads) if (r.s == 0 && r.w >= 7) along(r.p, 32, 12).forEach(([x, y, h]) => {
    search: for (const slide of [0, 5, -5, 10]) for (const side of [1, -1]) for (const out of [1.5, 2.3]) {
      const o = r.w / 2 + out, px = x + Math.cos(h) * slide - Math.sin(h) * o * side, py = y + Math.sin(h) * slide + Math.cos(h) * o * side;
      if (D.gates.some(g => Math.hypot(g.p[0] - px, g.p[1] - py) < 34) || !clear(px, py, .4) || posts.some(q => Math.hypot(q.x - px, q.y - py) < 18)) continue;
      const a = h - side * PI / 2; // the arm reaches over the road
      posts.push({ x: px, y: py, z: hz(px, py), a, lx: px + Math.cos(a) * 1.5, ly: py + Math.sin(a) * 1.5 });
      claim(px, py, .8, .32); break search;
    }
  });
  lamps = posts;
  const headM = new T.MeshBasicMaterial({ color: 0xd9d9d2 }); night.push(n => headM.color.set(n ? 0xffdc9a : 0xd9d9d2));
  pool(S, MODELS.lampPost(), vc, posts, 300); pool(S, MODELS.lampHead(), headM, posts, 700, false);

  // power poles and sagging wires beside the dirt streets
  const poles = [], wire = [];
  for (const r of roads) if (r.s == 1 && r.w >= 5) {
    let prev = null;
    for (const [x, y, h] of along(r.p, 38, 6)) {
      let o = null;
      for (const extra of [1.6, 2.6]) { const d = r.w / 2 + extra, px = x - Math.sin(h) * d, py = y + Math.cos(h) * d; if (clear(px, py, .4)) { o = { x: px, y: py, z: hz(px, py), a: h }; break; } }
      if (!o) { prev = null; continue; }
      poles.push(o); claim(o.x, o.y, .7, .3);
      if (prev) for (const w of [-.8, 0, .8]) {
        const P = q => [q.x - Math.sin(q.a) * w, q.y + Math.cos(q.a) * w, q.z + 8.66], A = P(prev), B = P(o), pt = t => [A[0] + (B[0] - A[0]) * t, A[2] + (B[2] - A[2]) * t - 4 * .7 * t * (1 - t), -(A[1] + (B[1] - A[1]) * t)];
        for (let k = 0; k < 5; k++) wire.push(...pt(k / 5), ...pt((k + 1) / 5));
      }
      prev = o;
    }
  }
  pool(S, MODELS.pole(), vc, poles, 280);
  { const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(wire, 3)); S.add(new T.LineSegments(g, new T.LineBasicMaterial({ color: 0x2a2a2a, transparent: true, opacity: .65 }))); }

  // the main side of a building: point s metres along it and o metres out
  const front = (o, s, d) => { const [a, c, L] = o.front, ux = (c[0] - a[0]) / L, uy = (c[1] - a[1]) / L; return [a[0] + ux * s + uy * d, a[1] + uy * s - ux * d]; };
  const facing = o => { const [a, c] = o.front; return Math.atan2(c[1] - a[1], c[0] - a[0]) - PI / 2; };
  const kind = o => D.cats[o.cat];

  // signboards: every named building at ground level, and street names at the ends of named roads
  const spots = [], tidy = n => n.replace(/\s*\((likely|older|VC).*?\)/, '').replace(/ UNN$/, '');
  for (const o of list) if (o.name && o.front && !/likely|guess/.test(o.name) && !Landmarks.noSign.test(o.id)) {
    const L = o.front[2], q = [];
    for (const d of [5, 7, 3.6, 9.5]) for (const s of [L / 2 + 5, L / 2 - 5, L * .2, L * .8, L / 2]) q.push([s, d]);
    for (const [s, d] of q) { const [x, y] = front(o, s, d); if (clear(x, y, 1.7)) { spots.push({ t: tidy(o.name), x, y, a: facing(o), w: 3.4, up: 1.15 }); claim(x, y, 2, 0); break; } }
  }
  for (const r of roads) if (r.n) for (const [i, j] of [[0, 1], [r.p.length - 1, r.p.length - 2]]) {
    const h = Math.atan2(r.p[j][1] - r.p[i][1], r.p[j][0] - r.p[i][0]); let done = false;
    for (const f of [9, 14, 20, 28]) for (const side of [1, -1]) {
      if (done) continue;
      const d = r.w / 2 + 2.2, x = r.p[i][0] + Math.cos(h) * f - Math.sin(h) * d * side, y = r.p[i][1] + Math.sin(h) * f + Math.cos(h) * d * side;
      if (clear(x, y, 1)) { spots.push({ t: r.n, road: 1, x, y, a: h + PI, w: 2.1, up: 1.9 }); claim(x, y, 1.4, 0); done = true; }
    }
  }
  {
    const names = [...new Set(spots.map(s => (s.road ? '1' : '0') + s.t))], CW = 512, CH = 128, rows = Math.ceil(names.length / 4), [c, g] = cv(CW * 4, CH * rows);
    g.textAlign = 'center'; g.textBaseline = 'middle';
    names.forEach((k, i) => {
      const road = k[0] == '1', text = k.slice(1), x = i % 4 * CW, y = (i >> 2) * CH;
      g.fillStyle = road ? '#f4f2ea' : '#17513a'; g.fillRect(x, y, CW, CH);
      g.strokeStyle = road ? '#17513a' : '#f4f2ea'; g.lineWidth = 6; g.strokeRect(x + 9, y + 9, CW - 18, CH - 18);
      g.fillStyle = road ? '#17513a' : '#ffffff';
      // one line if it fits, otherwise two balanced lines
      const words = text.split(' '), size = f => g.font = `700 ${f}px Overpass,Arial,sans-serif`; let lines = [text]; size(50);
      if (g.measureText(text).width > CW - 50 && words.length > 1) { let best = 1e9; for (let n = 1; n < words.length; n++) { const p = [words.slice(0, n).join(' '), words.slice(n).join(' ')], m = Math.max(...p.map(t => g.measureText(t).width)); if (m < best) { best = m; lines = p; } } }
      let f = lines.length > 1 ? 44 : 50; do size(f--); while (Math.max(...lines.map(t => g.measureText(t).width)) > CW - 50 && f > 12);
      lines.forEach((t, n) => g.fillText(t, x + CW / 2, y + CH / 2 + 4 + (n - (lines.length - 1) / 2) * 46));
    });
    const P = [], N = [], U = [], legs = [];
    for (const s of spots) {
      const i = names.indexOf((s.road ? '1' : '0') + s.t), u = i % 4 / 4, v = 1 - (i >> 2) / rows, dv = 1 / rows, z = hz(s.x, s.y) + s.up, h = s.w / 4, c = Math.cos(s.a), n = Math.sin(s.a);
      // both faces carry the name. e is which way the face looks.
      for (const e of [1, -1]) {
        const q = (k, t) => [s.x + c * .08 * e - n * k * e * s.w / 2, z + t * h, -(s.y + n * .08 * e + c * k * e * s.w / 2)], A = q(-1, 0), B = q(1, 0), Q = q(1, 1), E = q(-1, 1);
        const ua = u + .002, ub = u + .248, va = v - dv + .002, vb = v - .002;
        P.push(...A, ...B, ...Q, ...A, ...Q, ...E); U.push(ua, va, ub, va, ub, vb, ua, va, ub, vb, ua, vb);
        for (let k = 0; k < 6; k++) N.push(c * e, 0, -n * e);
      }
      for (const k of [-.44, .44]) { const x = s.x - n * k * s.w - c * .13, y = s.y + c * k * s.w - n * .13; legs.push({ x, y, z: hz(x, y) - .4, a: s.a }); put(grid, cell(x, y), [x, y, x + .01, y, .3]); }
    }
    const G = new T.BufferGeometry(); G.setAttribute('position', new T.Float32BufferAttribute(P, 3)); G.setAttribute('normal', new T.Float32BufferAttribute(N, 3)); G.setAttribute('uv', new T.Float32BufferAttribute(U, 2));
    const m = new T.Mesh(G, glow(LM({ map: tex(c, false) }))); m.castShadow = true; S.add(m);
    pool(S, merge([box(.08, 3.1, .08, 0xe9e6da, 0, 1.4, 0)]), vc, legs, 260);
  }

  // water tanks on steel stands beside hostels, blocks and some houses
  const tanks = [], benches = [], bins = [], stalls = [];
  for (const o of list) if (o.front && !/unfinished|under|shed|hall/.test(kind(o))) {
    const storey = o.lv > 1, L = o.front[2]; if (rnd() > (storey ? .85 : .38) || o.area < 100) continue;
    for (const [s, d] of [[-2.2, 1], [L + 2.2, 1], [-2.2, -5], [L + 2.2, -5]]) {
      const [x, y] = front(o, s, d); if (Landmarks.noTank[o.id] || !clear(x, y, 1.3)) continue;
      tanks.push({ x, y, z: hz(x, y) - .1, a: facing(o), c: rnd() < .72 ? 0x24262a : 0x2b62a0 }); claim(x, y, 1.6, 1.25); break;
    }
  }
  pool(S, MODELS.tankStand(), vc, plain(tanks), 260); pool(S, MODELS.tank(), vc, tanks, 420);

  // vehicles, parked until the player takes one. PAINT: common colours.
  const PAINT = [0x9fa4a9, 0xc9cac8, 0x0b0c0e, 0x4d5358, 0x5c0a0e, 0x10233f, 0x8a7a5c, 0x1f3a2c], rides = [];
  const solid = o => { const c = Math.cos(o.a), s = Math.sin(o.a), l = C.rides[o.type].long / 2, w = C.rides[o.type].wide / 2, q = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([u, v]) => [o.x + u * l * c - v * w * s, o.y + u * l * s + v * w * c]); o.segs = []; q.forEach((p, i) => seg(p, q[(i + 1) % 4], o.segs)); };
  const park = (type, x, y, a, c) => { if (type == 'car') type = rnd() < .68 ? 'sedan' : 'suv'; const o = { x, y, z: hz(x, y) + (busy(x, y) ? .13 : .02), a, c, type }; solid(o); rides.push(o); claim(x, y, 2.4); };
  for (const b of bays(D, pts)) if (rnd() < .5) { if (at(b.x, b.y)) continue; const a = b.a + (rnd() < .5 ? PI : 0); rnd() < .12 ? park('bus', b.x, b.y, a, 0xf2f1ec) : park('car', b.x, b.y, a, PAINT[rnd() * 8 | 0]); }
  for (const [x, y, a, t, c] of Landmarks.cars) if (clear(x, y, 1.2)) park(t, x, y, a, c);
  for (const o of list) if (o.front) {
    const L = o.front[2], k = kind(o);
    if (k == 'bungalow' && rnd() < .16 && !Landmarks.noCars[o.id]) { const [x, y] = front(o, L * (.2 + rnd() * .6), 5); if (clear(x, y, 2.4)) park('car', x, y, facing(o) + PI / 2, PAINT[rnd() * 8 | 0]); }
    if (o.name && o.lv > 1) {
      for (let s = 4; s < L - 3; s += 3.2) if (rnd() < .3 && !Landmarks.noCars[o.id]) { const [x, y] = front(o, s, 13); if (clear(x, y, 2.4)) park('car', x, y, facing(o) + PI, PAINT[rnd() * 8 | 0]); }
      for (let s = 5; s < L - 3; s += 11) { const [x, y] = front(o, s, 3.4); if (clear(x, y, 1)) { benches.push({ x, y, z: hz(x, y), a: facing(o) + PI / 2 }); claim(x, y, 1.2, .75); } }
      const [x, y] = front(o, L * .35, 3); if (clear(x, y, .5)) { bins.push({ x, y, z: hz(x, y) }); claim(x, y, .5, .4); }
    }
    // snack tables only where a small shop stands close to a road
    if (/shop/.test(k)) for (const d of [2.6, 3.6]) {
      if (![6, 9, 12, 15].some(e => busy(...front(o, L / 2, e)))) break;
      const [x, y] = front(o, L / 2 + 1.9, d); if (!clear(x, y, 1.2)) continue;
      stalls.push({ x, y, z: hz(x, y), a: facing(o) + PI / 2, c: [0xd23c32, 0x2f6fb5, 0xe3a92b, 0x2f8a55][rnd() * 4 | 0] }); claim(x, y, 1.6, .85); break;
    }
  }
  // tricycles and campus buses waiting beside the road just inside the two known gates
  for (const g of D.gates.slice(0, 2)) for (let i = 0, n = 0; i < 30 && n < 7; i++) {
    const u = 58 + i * 4.2, r = roads.filter(r => r.s == 0).map(r => along(r.p, 2)).flat().filter(([x, y]) => Math.abs(Math.hypot(x - g.p[0], y - g.p[1]) - u) < 1.2 && inside(bnd, x, y))[0]; if (!r) continue;
    for (const side of [-1, 1]) { const x = r[0] - Math.sin(r[2]) * 6.4 * side, y = r[1] + Math.cos(r[2]) * 6.4 * side; if (!clear(x, y, 1.6)) continue; n % 4 == 3 ? park('bus', x, y, r[2], 0xf2f1ec) : park('keke', x, y, r[2], 0xd99a12); n++; break; }
  }
  for (const [type, m] of Object.entries(C.rides)) { const all = rides.filter(o => o.type == type); pool(S, m.near, m.material, all, 20); pool(S, m.far, m.material, all, 170, true, 20); }
  pool(S, MODELS.bench(), vc, benches, 140); pool(S, MODELS.bin(), vc, bins, 120);
  pool(S, MODELS.stall(), vc, plain(stalls), 170); pool(S, MODELS.shade(), vc, stalls, 260);
  return { posts, poles, tanks, spots, rides, solid, benches, bins, stalls };
}

// ---------- the ring of green hills around Nsukka. It follows the camera, so it can never be reached.
function hills(S) {
  const U = { top: { value: new T.Color() }, low: { value: new T.Color() } }, P = [], K = [], N = 180;
  const shape = (a, s) => Math.sin(a * 3 + s) * .4 + Math.sin(a * 7 + s * 2.3) * .28 + Math.sin(a * 13 + s * 5) * .13 + Math.sin(a * 29 + s) * .05;
  for (const [r, base, amp, s, tone] of [[3600, 270, 190, 1.7, .4], [2900, 150, 130, 4.1, .8]]) for (let i = 0; i < N; i++) {
    const v = [i, i + 1].map(k => { const a = k / N * 2 * PI, h = base + amp * shape(a, s); return [[Math.cos(a) * r, -260, Math.sin(a) * r], [Math.cos(a) * r, Math.max(20, h), Math.sin(a) * r]]; });
    for (const [q, k] of [[v[0][0], 0], [v[1][0], 0], [v[1][1], tone], [v[0][0], 0], [v[1][1], tone], [v[0][1], tone]]) { P.push(...q); K.push(k); }
  }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('k', new T.Float32BufferAttribute(K, 1));
  const m = new T.Mesh(g, new T.ShaderMaterial({ side: T.DoubleSide, uniforms: U, vertexShader: 'attribute float k;varying float v;void main(){v=k;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'uniform vec3 top,low;varying float v;void main(){gl_FragColor=vec4(mix(low,top,v),1.);\n#include <colorspace_fragment>\n}' }));
  m.frustumCulled = false; S.add(m);
  return { follow: p => m.position.set(p.x, 0, p.z), colour: (haze, isNight) => { U.low.value.copy(haze); U.top.value.copy(haze).lerp(tint.set(isNight ? 0x05080f : 0x4c6a55), .62); } };
}

return { ground, place, update, moved, hills, part, merge };
})();
