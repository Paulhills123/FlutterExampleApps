// UNN Campus Life: ICT Centre, the renewed road from ICT to Odim gate, and Odim gate. Adds to landmarks.js, loaded after it. Version 0.9.8.
// Everything here was looked at only, no picture was copied.
//   B0486 ICT Centre       SURE. Captioned photo on vicilook.com (2020). From above (Esri World Imagery) the same white block with a round-backed
//                          roof strip, a paved fenced yard facing west, a green shelter to its left and a long low bank building to its right.
//                          The page's map point is in that yard too. The sides and back were not seen: a GUESS.
//   The road               UNN's own news page of 14 December 2026 shows how its renewed roads look: dark new tar, yellow edge lines, white dashes and
//                          arrows, black and white kerbs. A public post says the way from Engineering to Odim gate is being resurfaced. That this road
//                          has the same paint and kerbs, and that the work reaches back to ICT, is a GUESS.
//   Odim gate              look from a captioned photo on vicilook.com (2020). The spot is LIKELY: the one road past Jimbaz and Engineering leaves the campus
//                          here, and a video caption names those two on the way from the gate. The guard room stands where the side street leaves room.
(() => {
const L = Landmarks, PI = Math.PI, R4 = (x0, x1, y0, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]], flat = p => p.flat().map(v => Math.round(v * 10));
const WAY = [
  ['ICT road', [[61.3, 81.4], [62.9, 150.3], [67.7, 244], [69.7, 319], [73, 390.1], [151.1, 390.1], [157.2, 389.8], [163.6, 389.2]]],
  ['Odim lane', [[160.1, 78.8], [164.2, 252.3], [165.2, 316], [163.6, 389.2], [163.7, 398.9], [164, 527.5], [163.9, 633.8], [164.6, 675.3], [165.1, 719.2], [167.3, 834.2], [168.5, 939.7], [168.4, 952]]]];
const OPEN = [[70, 116, 298, 333], [172, 185, 924, 938], [158, 180, 941, 952], [160, 176, 80, 940], [61, 77, 82, 392]]; // no guessed trees here: seen open, or on the road's edge
const GATE = [168.4, 945.4];

const prepare = L.prepare;
L.prepare = D => {
  prepare(D);
  { const t = []; for (let i = 0; i < D.trees.length; i += 3) { const x = D.trees[i] / 10, y = D.trees[i + 1] / 10; if (!OPEN.some(o => x > o[0] && x < o[1] && y > o[2] && y < o[3])) t.push(D.trees[i], D.trees[i + 1], D.trees[i + 2]); } D.trees = t; }
  const on = ([x, y]) => WAY.some(([, p]) => p.slice(0, -1).some((a, i) => { const c = p[i + 1], dx = c[0] - a[0], dy = c[1] - a[1], t = Math.max(0, Math.min(1, ((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy))); return Math.hypot(x - a[0] - dx * t, y - a[1] - dy * t) < .6; }));
  D.roads = D.roads.filter(r => { for (let i = 0; i < r[0].length; i += 2) if (!on([r[0][i] / 10, r[0][i + 1] / 10])) return true; return false; }); // the short pieces it is made of
  for (const [n, p] of WAY) D.roads.push([flat(p), 7, 0, n, 0, 1]);
  const row = id => D.b.find(r => r[0] == id), set = (id, s, name, cat) => { const r = row(id), X = s.map(p => p[0]), Y = s.map(p => p[1]); r[6] = flat(s); r[7] = []; r[8] = []; r[9] = 0; if (name) r[1] = name; if (cat != null) r[2] = cat; r[10] = Math.round((Math.max(...X) - Math.min(...X)) * (Math.max(...Y) - Math.min(...Y))); };
  set('B0486', R4(114, 140.4, 309, 326), 'ICT Centre'); set('B0481', R4(75.6, 91.4, 301.4, 307.4)); set('B0483', R4(92, 102.4, 301.8, 307.4), 'ICT Centre, bank machines (ATM)'); set('B0482', R4(91.6, 100.4, 321.8, 327));
  D.b.push(['B1336', '', 3, 1, 0, 0, flat(R4(116, 138.6, 299.6, 309)), [], [], 0, 212, '']); // the lower part on its south side
  const g = D.gates.find(g => Math.hypot(g.p[0] - GATE[0], g.p[1] - GATE[1]) < 3); g.n = 'Odim Gate (likely spot)'; g.p = [...GATE]; g.a = PI / 2; g.ok = 1;
  // level ground under the ICT yard, as the paving is flat in the photo
  for (let i = 0; i < D.ny; i++) for (let j = 0; j < D.nx; j++) { const x = D.gx0 + j * D.gs, y = D.gy0 - i * D.gs, d = Math.hypot(Math.max(76 - x, 0, x - 142), Math.max(300 - y, 0, y - 332)); if (d < 6) { const t = d / 6, k = i * D.nx + j; D.z[k] = 45 + (D.z[k] - 45) * t * t * (3 - 2 * t); } }
};
Object.assign(L.front, { B0486: 3, B0481: 2, B0483: 2, B1336: 3 });
Object.assign(L.photo, { B0486: [2, 2, 'ict', 1, 0xf1efe8], B0481: [1, 0, 'flat', 1, 0xf1efe8], B0483: [1, 1, 'flat', 1, 0xf1efe8], B1336: [1, 1, 'flat', 1, 0xf1efe8] });
L.bare.B0482 = 1; for (const id of ['B0486', 'B0481', 'B0482', 'B0483', 'B1336']) L.noTank[id] = L.noCars[id] = 1;
const noSign = L.noSign; L.noSign = { test: id => noSign.test(id) || /B0486|B0483/.test(id) };

// ---------- the wall picture: white wall, one square window of mirror glass to a bay. The front uses only the glass of it
L.kinds.push('ict'); L.glass.ict = [[146, 120, 220, 220]];
L.paint.ict = ({ g, wall, win, r, lg }) => { wall('#f1efe8', 0); win(146, 120, 220, 220, { n: 3, m: 4, fr: '#c9d0d2', fw: 5, cur: 0, sill: 0, glass: ['#4a6476', '#35505f', '#1f323d'] }); for (let i = 0; i < 9; i++) { const x = (i * 61 + 20) % 512; r(lg(0, 0, 0, 90 + i * 14, 'rgba(120,112,98,.22)', 'rgba(120,112,98,0)'), x, 0, 5, 90 + i * 14); } r(lg(0, 430, 0, 512, 'rgba(150,80,44,0)', 'rgba(150,80,44,.3)'), 0, 430, 512, 82); };
const face = L.face; L.face = (id, i, k) => id == 'B0486' && i == 3 ? 'flat' : face(id, i, k);
L.dress.ict = () => {};

const WH = 0xf4f2ec, slabRoof = (k, h = .5) => { const { r, F, top, cap, box, col } = k; cap(F, [r], top, col(0xb9b7ae)); r.forEach((a, i) => { const c = r[(i + 1) % r.length]; box(F, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2, top - .1, top + h, Math.hypot(c[0] - a[0], c[1] - a[1]) + .24, .24, Math.atan2(c[1] - a[1], c[0] - a[0]), col(WH)); }); };
Object.assign(L.own, {
  B0486(k) { // the front, measured on the photo: five tall panes of mirror glass, small square windows under them, a thin canopy on rods, a sign band
    const { F, box, quad, buf, col, z0, zb, top, cap, r } = k, w = col(WH), sh = col(0xd9d6cc), dk = col(0x23282b), H = z0 + 9.2, W = 17, B = -PI / 2, at = (s, o) => [114 - o, 326 - s];
    const put = (s, o, za, zc, l, t, c) => box(F, ...at(s, o), za, zc, l, t, B, c);
    cap(F, [r], top, col(0xc9c7be)); r.forEach((a, i) => { const c = r[(i + 1) % 4], h = i == 3 ? H : z0 + 8.3; box(F, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2, top - .1, h, Math.hypot(c[0] - a[0], c[1] - a[1]) + .3, .3, Math.atan2(c[1] - a[1], c[0] - a[0]), w); });
    put(W / 2, .1, H - .16, H + .04, W + .5, .5, w); put(W / 2, .06, zb, z0 + .32, W + .1, .16, col(0xc9b39c));
    const pane = (s0, s1, a, b, o = .1) => { put((s0 + s1) / 2, o - .02, a - .1, b + .1, s1 - s0 + .2, .1, sh); const m = Math.max(2, Math.round((s1 - s0) / 1.2)), n = 4, q = buf('ict', 127, 318), I = Math.round(s0 * 7), U = [I + 146 / 512, I + 366 / 512], V = [1 - 340 / 512, 1 - 120 / 512]; quad(q, [...at(s0, o + .05), a], [...at(s1, o + .05), a], [...at(s1, o + .05), b], [...at(s0, o + .05), b], col(0xffffff), [[U[0], V[0]], [U[1], V[0]], [U[1], V[1]], [U[0], V[1]]]); };
    for (const [a, b] of [[.4, 2.7], [3.15, 5.45], [11.6, 13.9], [14.4, 16.6]]) { pane(a, b, z0 + 3.2, z0 + 7.6); for (const s of [a + .5, b - .5]) for (const h of [1.5, 2.5]) { put(s, .03, z0 + h - .06, z0 + h + .48, .54, .12, sh); put(s, .06, z0 + h, z0 + h + .42, .42, .12, dk); } }
    for (const s of [5.85, 11.2]) put(s, .16, z0 + 2.9, z0 + 7.8, .3, .34, w); put(8.5, .16, z0 + 7.6, z0 + 7.84, 5.6, .34, w); pane(6.9, 10.2, z0 + 3.1, z0 + 7.55, .06);
    put(8.5, 1, z0 + 2.9, z0 + 3.06, 6.1, 2.1, sh); for (const e of [-1.6, 1.6]) { const a = at(8.5 + e * .55, .14), b = at(8.5 + e * 1.5, 1.9); quad(F, [...a, z0 + 4.2], [a[0], a[1] + .05, z0 + 4.2], [b[0], b[1] + .05, z0 + 3.05], [...b, z0 + 3.05], dk); }
    put(8.5, .1, z0 + .45, z0 + 2.75, 3.4, .16, col(0x4c4a45)); for (const e of [-1.24, -.42, .42, 1.24]) put(8.5 + e, .16, z0 + .5, z0 + 2.62, .72, .12, dk); for (let i = 0; i < 3; i++) put(8.5, 1 + (2 - i) * .4, z0 - .6, z0 + .15 * (i + 1), 7 + (2 - i) * .8, 2 + (2 - i) * .8, col(i % 2 ? 0xd9c2a4 : 0xcdb394));
    put(5.2, .14, z0 + 7.98, z0 + 9.1, 1.1, .1, col(0x1f6b43)); // plain green square, no crest
    // the roof strip with a round back, running from front to back
    const R = buf('roof', 122, 318), N = 12, c = 317.5, f = i => { const t = PI * i / N; return [c - 2.55 * Math.cos(t), 8.2 + 1.9 * Math.sin(t)]; }; for (let i = 0; i < N; i++) { const [y, h] = f(i), [Y, G] = f(i + 1); quad(R, [113.9, y, z0 + h], [129, y, z0 + h], [129, Y, z0 + G], [113.9, Y, z0 + G], col(0xa9a69c), [[0, 0], [0, 7], [.5, 7], [.5, 0]]); for (const x of [113.9, 129]) k.tri(F, [x, y, z0 + h], [x, Y, z0 + G], [x, c, z0 + 8.2], [0, 0], [0, 0], [0, 0], col(0x8f9390)); }
    for (const [x, y] of [[116.4, 324.4], [118, 311]]) { for (let i = 0; i < 16; i++) box(F, x, y, H - 1 + i, H + i, .22 - i * .008, .22 - i * .008, i * .3, col(i % 4 < 2 ? 0xb5342a : 0xf2f1ec)); }
    for (const x of [122, 130, 136]) box(F, x, 311.2, top, top + .9, 1.1, .8, 0, col(0xe4e4de)); },
  B1336(k) { slabRoof(k, .3); const { F, top, col, quad, cap } = k; for (const x of [118.4, 123.4]) { const q = Array.from({ length: 12 }, (_, i) => [x + Math.cos(i * PI / 6) * 1, 305.6 + Math.sin(i * PI / 6) * 1]); q.forEach((p, i) => { const d = q[(i + 1) % 12]; quad(F, [...p, top], [...d, top], [...d, top + 1.7], [...p, top + 1.7], col(0x23272b)); }); cap(F, [q], top + 1.7, col(0x2d3236)); } },
  B0481(k) { slabRoof(k); const { F, box, col, z0 } = k; for (const x of [78, 81.6, 85.2, 88.8]) box(F, x, 301.36, z0 + 1, z0 + 2.2, 1.3, .1, 0, col(0x2a2f33)); for (const y of [303, 305.8]) box(F, 75.56, y, z0 + 1, z0 + 2.2, .1, 1.2, 0, col(0x2a2f33)); for (const x of [79, 83.5, 88]) { box(F, x, 307.44, z0 + 1, z0 + 2.3, 1.5, .1, 0, col(0x2a2f33)); box(F, x, 307.5, z0 + 1.62, z0 + 1.68, 1.5, .06, 0, col(0xdedbd2)); } },
  B0483(k) { // the bank machines stand in a niche that faces the yard
    slabRoof(k, .75); const { F, box, col, z0, zb } = k; box(F, 97.4, 307.46, z0 + .3, z0 + 2.5, 7.4, .1, 0, col(0xd8d4c9)); box(F, 97.2, 308.3, zb, z0 + .28, 9.6, 1.9, 0, col(0xb8a48e)); box(F, 97.2, 309.5, zb, z0 + .14, 9.6, .7, 0, col(0xa8937c)); box(F, 97.2, 308.2, z0 + 2.62, z0 + 2.85, 10, 1.7, 0, col(WH));
    for (const x of [95.2, 96.7, 98.2]) { box(F, x, 307.62, z0 + .55, z0 + 2.15, 1, .3, 0, col(0xb8231f)); box(F, x, 307.79, z0 + 1.5, z0 + 1.95, .62, .04, 0, col(0x1c2529)); box(F, x, 307.8, z0 + 1.2, z0 + 1.34, .6, .06, 0, col(0xd6d9da)); } box(F, 100.4, 307.52, z0 + .3, z0 + 2.3, .95, .1, 0, col(0x2a2f33)); box(F, 93.3, 307.52, z0 + 1, z0 + 2.1, 1.2, .1, 0, col(0x2a2f33)); },
  B0482(k) { // the open green shelter
    const { F, buf, quad, box, col, seg, hz, z0 } = k, R = buf('roof', 96, 324), g = col(0x2f6f57), y0 = 321.4, y1 = 327.4, x0 = 91.2, x1 = 100.8, m = 324.4, e = z0 + 2.5; for (const [y, Y] of [[y0, m], [y1, m]]) quad(R, [x0, y, e], [x1, y, e], [x1, Y, e + 1], [x0, Y, e + 1], g, [[0, 0], [9, 0], [9, 2], [0, 2]]); for (const x of [x0, x1]) k.tri(F, [x, y0, e], [x, y1, e], [x, m, e + 1], [0, 0], [0, 0], [0, 0], g);
    for (const x of [91.8, 96, 100.2]) for (const y of [322, 326.8]) { box(F, x, y, hz(x, y) - .3, e, .12, .12, 0, col(0x24403b)); seg([x, y], [x + .01, y]); } } });

const yards = L.yards;
L.yards = T => {
  yards(T); const { buf, box, quad, cap, col, hz, sign, seg, ringSeg, plane, by } = T;
  { const t = by('B0543').top, F = buf('flat', 206, 224); box(F, 206, 224.95, t + 1.1, t + 2.1, 5.2, .1, 0, col(0x2c3b55)); plane(sign('DEPARTMENT OF CIVIL ENGINEERING', 5, .85, '#f0efe9', '#22304a'), 5, .85, 206, 225.02, t + 1.6, PI); } // board on the roof edge, as in the photo
  { // ICT Centre: sign, brown iron railing with a gate, flag poles, white side walls
    const z0 = Math.max(...by('B0486').r.map(p => hz(...p))), br = col(0x4a332a), wh = col(0xf1efe8);
    plane(sign('I.C.T.  CENTRE', 5.4, .66, '#f4f2ec', '#3a3a3c'), 5.4, .66, 113.74, 317.5, z0 + 8.72, -PI / 2); plane(sign('INFORMATION AND COMMUNICATION TECHNOLOGY CENTRE', 5.4, .34, '#f4f2ec', '#3a3a3c'), 5.4, .34, 113.74, 317.5, z0 + 8.18, -PI / 2);
    const X = 102.9, rail = (y0, y1) => { const n = Math.round((y1 - y0) / .24); for (let i = 0; i <= n; i++) { const y = y0 + (y1 - y0) * i / n, z = hz(X, y), F = buf('flat', X, y); box(F, X, y, z + .1, z + (i % 14 ? 1.95 : 2.15), i % 14 ? .035 : .09, i % 14 ? .035 : .09, 0, br); } const m = (y0 + y1) / 2, z = hz(X, m), F = buf('flat', X, m); for (const h of [.3, 1.7]) box(F, X, m, z + h, z + h + .06, .05, y1 - y0, 0, br); box(F, X, m, z - .5, z + .2, .3, y1 - y0, 0, wh); seg([X, y0], [X, y1]); };
    rail(309.4, 314.2); rail(320.8, 330.8);
    for (const [y, s] of [[314.2, 1], [320.8, -1]]) { const z = hz(X, y), F = buf('flat', X, y); for (let i = 1; i < 14; i++) box(F, X + .1 + i * .23, y + s * .04, z + .1, z + 1.95, .035, .035, 0, br); for (const h of [.3, 1.7]) box(F, X + 1.65, y + s * .04, z + h, z + h + .06, 3.2, .05, 0, br); seg([X, y], [X + 3.2, y]); }
    const F = buf('flat', 104, 324); for (const [y, c] of [[323, 0x1f7a4d], [325, 0xffffff], [327, 0x1f6b43]]) { const z = hz(105, y); box(F, 105, y, z - .3, z + 7.6, .09, .09, 0, col(0xdedfdc)); quad(F, [105.05, y, z + 6.4], [105.3, y + .34, z + 5.9], [105.32, y + .4, z + 7.1], [105.05, y, z + 7.5], col(c)); seg([105, y], [105.01, y]); }
    for (const [a, b] of [[[103, 331], [141, 331]], [[141, 331], [141, 299]], [[102.5, 302.4], [116, 302.4]]]) { const l = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.ceil(l / 4), an = Math.atan2(b[1] - a[1], b[0] - a[0]); for (let i = 0; i < n; i++) { const t = (i + .5) / n, x = a[0] + (b[0] - a[0]) * t, y = a[1] + (b[1] - a[1]) * t, z = hz(x, y), G = buf('flat', x, y); box(G, x, y, z - .8, z + 2.1, l / n + .05, .2, an, wh); box(G, x, y, z + 2.1, z + 2.2, l / n + .05, .32, an, col(0xb9b3a6)); } seg(a, b); } }
};
// ---------- Odim gate, seen from inside the campus: u to the east, v to the north, out of the campus
L.gates = { 'Odim Gate (likely spot)'(T, bnd) {
  const { buf, box, quad, tri, cap, col, hz, seg, ringSeg } = T, [X, Y] = GATE, F = buf('flat', X, Y), z = hz(X, Y), gn = col(0x1d3b33), bk = col(0x1b2221), pl = col(0x6f675c), wl = col(0x8f8069), cp = col(0xa7977c), P = (u, v) => [X + u, Y + v];
  const pillar = (u, h) => { const p = P(u, 0); ringSeg(box(F, ...p, z - 1, z + h, .62, .62, 0, pl)); box(F, ...p, z + h, z + h + .12, .78, .78, 0, cp); }; pillar(-4.5, 2.7); pillar(4.5, 2.95); pillar(6.3, 2.95);
  // the two leaves stand open: dark green sheet below, a quarter of a circle with rays, curls and spikes above
  for (const s of [-1, 1]) { const th = s < 0 ? -1.25 : -PI + 1.4, dx = Math.cos(th), dy = Math.sin(th), W = 3.75, o = [s * 4.12, -.1], at = t => P(o[0] + dx * t, o[1] + dy * t), rod = (t0, h0, t1, h1, w, k = bk) => { const a = at(t0), b = at(t1), l = Math.hypot(t1 - t0, h1 - h0) || 1, nt = -(h1 - h0) / l * w / 2, nh = (t1 - t0) / l * w / 2; for (const e of [-.03, .03]) { const q = (t, h) => { const p = at(t); return [p[0] - dy * e, p[1] + dx * e, z + h]; }; quad(F, q(t0 - nt, h0 - nh), q(t1 - nt, h1 - nh), q(t1 + nt, h1 + nh), q(t0 + nt, h0 + nh), k); } };
    const m = at(W / 2); box(F, ...m, z + .12, z + 2.45, W, .06, th, gn); for (let i = 0; i <= 12; i++) box(F, ...at(W * i / 12), z + .12, z + 2.45, .05, .12, th, col(0x16302a)); for (const h of [.12, 1.25, 2.4]) box(F, ...m, z + h, z + h + .08, W, .13, th, bk);
    const C = [W, 2.45], R = 2.75, f = (a, r = 1) => [C[0] - Math.cos(a) * W * r, C[1] + Math.sin(a) * R * r]; for (let i = 0; i < 14; i++) rod(...f(i / 14 * PI / 2), ...f((i + 1) / 14 * PI / 2), .1); rod(W, 2.45, W, 5.4, .1); for (let i = 1; i < 10; i++) { const a = i / 10 * PI / 2; rod(...f(a, .12), ...f(a, i % 2 ? .99 : .66), .035); if (!(i % 2)) for (let j = 0; j < 8; j++) { const c = f(a, .8), r = t => [c[0] + Math.cos(t) * .2, c[1] + Math.sin(t) * .2]; rod(...r(j * PI / 4), ...r((j + 1) * PI / 4), .035); } } for (let i = 0; i < 15; i++) { const a = (i + .5) / 15 * PI / 2; rod(...f(a, 1), ...f(a, 1.08), .05); }
    seg(P(...o), at(W)); }
  // old plastered wall on both sides, joined to the fence
  for (const [a, b, h] of [[[-4.8, 0], [-13, 6], 2], [[6.6, 0], [13, -1.6], 2.1]]) { const n = 3, l = Math.hypot(b[0] - a[0], b[1] - a[1]), an = Math.atan2(b[1] - a[1], b[0] - a[0]); for (let i = 0; i < n; i++) { const p = P(a[0] + (b[0] - a[0]) * (i + .5) / n, a[1] + (b[1] - a[1]) * (i + .5) / n), g = hz(...p); box(F, ...p, g - .8, g + h, l / n + .04, .22, an, wl); box(F, ...p, g + h, g + h + .1, l / n + .04, .34, an, cp); } seg(P(...a), P(...b)); }
  { const p = P(5.4, 0); box(F, ...p, z + 2.2, z + 2.3, 1.2, .1, 0, bk); }
  { // guard room with a hipped roof, a door to the road and a wide window
    const c = P(9.4, -14.6), g = hz(...c), w = col(0xb59c84), rc = col(0xc9b696), R = buf('roof', ...c), H = 2.75, q = [[-2.1, -1.3], [-1.2, -2], [2.1, -2], [2.1, 2], [-1.2, 2], [-2.1, 1.3]].map(([u, v]) => [c[0] + u, c[1] + v]); q.forEach((a, i) => { const b = q[(i + 1) % 6]; quad(F, [...a, g - .6], [...b, g - .6], [...b, g + H], [...a, g + H], w); }); ringSeg(q);
    const e = q.map(p => [c[0] + (p[0] - c[0]) * 1.36, c[1] + (p[1] - c[1]) * 1.36, g + H - .15]), A = [c[0] + .1, c[1], g + H + 1.75]; e.forEach((a, i) => { const b = e[(i + 1) % 6], l = Math.hypot(b[0] - a[0], b[1] - a[1]); tri(R, a, b, A, [0, 0], [l, 0], [l / 2, 2], rc); quad(F, [a[0], a[1], a[2] - .2], [b[0], b[1], b[2] - .2], b, a, col(0x9d8a6c)); }); cap(F, [e.map(p => p.slice(0, 2))], g + H - .2, col(0x8b7763));
    box(F, c[0] - 2.1, c[1], g, g + 2.1, .12, .85, 0, col(0x241d1a)); box(F, c[0] + .5, c[1] - 2, g + 1, g + 2.2, 1.7, .12, 0, col(0x1d2326)); for (let i = 0; i < 5; i++) box(F, c[0] - .2 + i * .35, c[1] - 2.07, g + 1, g + 2.2, .04, .05, 0, col(0x6b6257)); box(F, c[0] - 3.2, c[1], g - .3, g + .16, 2.6, 1.5, 0, col(0x9f9484)); }
  { // the stone-lined drain along the east side, dark inside
    for (let v = -9; v > -44; v -= 3) { const a = P(6.35, v - 1.5), g = hz(...a), G = buf('flat', ...a); for (const e of [-.55, .55]) box(G, a[0] + e, a[1], g - .4, g + .24, .24, 3.02, 0, col(0x8d8272)); box(G, a[0], a[1], g - .3, g + .11, .86, 3.02, 0, col(0x2f2a24)); } }
  { // two wooden poles with a beam, beside the wall
    for (const v of [-9, -10.8]) { const p = P(-7.2, v), g = hz(...p); box(F, ...p, g - .5, g + 7.4, .24, .24, .3, col(0x5d4a3b)); seg(p, [p[0] + .01, p[1]]); } const p = P(-7.2, -9.9), g = hz(...p); box(F, ...p, g + 6.5, g + 6.7, .18, 2.6, 0, col(0x5d4a3b)); } } };
L.ground.push([[[71, 311.4], [102.6, 311.4], [102.6, 331], [75.4, 331], [71.6, 325]], .1, 'block'], [[[103, 314.4], [114, 311], [114, 324.6], [103, 320.6]], .1, 'block'], [[[103.4, 321.4], [113.6, 325], [113.6, 330.6], [103.4, 330.6]], .08, 'lawn'], [[[103.4, 303], [113.6, 303], [113.6, 310.4], [103.4, 313.6]], .08, 'lawn']);
L.gaps = [[72, 75, 312, 323]]; // where the ICT yard opens to the road
L.plants.push([223, 229.4, 3, 7.6, 9.4], [106.4, 329, 2, 1.3, 1.2], [109, 329.2, 2, 1.2, 1.1], [111.4, 329, 2, 1.3, 1.2], [106, 307, 2, 1.2, 1.1], [109, 306.4, 2, 1.3, 1.2], [104.8, 327.9, 0, 3.4, 3.6], [146.6, 322, 0, 6.6, 7.4], [146.4, 308, 1, 5.6, 7], [84, 335.4, 0, 5.6, 5.4], [158, 953.6, 4, 1.05, .9], [154.4, 950.6, 0, 5.2, 5.6], [182.8, 936.4, 0, 5, 6], [185.6, 928, 1, 4, 5]);
L.cars.push([80.4, 328, PI / 2, 'sedan', 0x9fa4a9], [83.4, 328, PI / 2, 'suv', 0x0b0c0e], [89.4, 328, PI / 2, 'sedan', 0x5c0a0e], [79, 312.8, 0, 'sedan', 0xc9cac8]);
L.places.unshift(['Lion and lioness', -1044.4, -605.4, .11], ['ICT Centre', 84, 318.4, 0], ['Odim Gate', 167, 922, 1.55]);
})();
