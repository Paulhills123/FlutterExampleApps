// UNN Campus Life: real buildings shaped one by one from photos, starting with the Faculty of Engineering.
// Loaded before main.js, which calls: prepare() before anything is built, paint/dress/own while building walls, yards() for
// hedges, signs and loose objects, plants for trees, places for the "Go to" menu.
//
// All photos were looked at only, nothing was copied from them. They are in a 2020 thread of campus photos on nairaland.com
// (topic 5901874) and on unnengineeringalumni.org.
//   B0489 Mechanical Engineering      photo captioned "Department of Mechanical Engineering". The hall that stands forward at the
//                                     right-hand end matches this outline seen from the south. Sizes are estimates.
//   B0544 Faculty of Engineering      photo captioned "Faculty of engineering building". Same sloping sheets as the Civil Engineering
//                                     photo, so it is taken to be the same block. Which end the tall tower stands at is a GUESS.
//   B0492 Biomedical Engineering      two clear photos of the building. Its place is a GUESS: this outline has the right length.
//   B0555 Abuja building              photo captioned "Abuja building": four floors round an open lawn. The map only has a plain
//                                     rectangle, so how far the court reaches is an ESTIMATE.
//   B0490, B0491                      not seen. They get the look of the old workshops as a GUESS.
window.Landmarks = (() => {
const PI = Math.PI;

// ---------- better outlines, in metres, anticlockwise. front: which side is the front
const SHAPE = {
  B0489: [[287.5, 321.6], [204.5, 321.6], [204.5, 328.6], [200.3, 328.6], [200.3, 321.6], [192, 321.6], [192, 299.8], [272.6, 299.8], [272.6, 295.2], [287.5, 295.2]],
  B0555: [[543.8, 318], [503.2, 318], [503.2, 231.5], [543.8, 231.5], [543.8, 246], [520.5, 246], [520.5, 296], [543.8, 296]],
  B0544: null, B0492: null };
const front = { B0489: 6, B0555: 5, B0492: 0 };
// [floors, floors seen in a photo, wall picture, roof colour, wall colour], as PHOTO in main.js
const photo = { B0489: [1, 1, 'mech', 2, 0xe9e6da], B0490: [1, 0, 'mech', 2, 0xe9e6da], B0491: [1, 0, 'mech', 2, 0xe9e6da], B0492: [3, 3, 'bio', 1, 0xdfcd9d], B0555: [4, 4, 'abuja', 1, 0xa39b8c] };
const names = { B0489: 'Mechanical Engineering', B0544: 'Faculty of Engineering, Civil Engineering', B0492: 'Biomedical Engineering (likely spot)', B0490: 'Engineering workshops (likely spot)' };
// level ground under a building and its yard: x0, x1, y0, y1, height, and how far the edge runs out
const PADS = [[188, 291, 292, 325, 6.9, 14], [501, 552, 229, 322, 10.3, 24], [286, 312, 324, 358, 5.1, 12]];

// open ground in front of the buildings, clear in the photos: trees guessed from the satellite picture are taken away here
const OPEN = [[184, 292, 274, 299], [194, 262, 226, 262], [279, 298, 322, 360], [519, 553, 245, 297]];

function prepare(D) {
  { const t = []; for (let i = 0; i < D.trees.length; i += 3) { const x = D.trees[i] / 10, y = D.trees[i + 1] / 10; if (!OPEN.some(o => x > o[0] && x < o[1] && y > o[2] && y < o[3])) t.push(D.trees[i], D.trees[i + 1], D.trees[i + 2]); } D.trees = t; }
  for (const row of D.b) {
    const s = SHAPE[row[0]]; if (s) { row[6] = s.flat().map(v => Math.round(v * 10)); row[7] = []; row[8] = []; }
    if (names[row[0]]) row[1] = names[row[0]];
    if (row[0] == 'B0544') { const f = row[6]; for (let i = 0; i < f.length; i += 2) if (f[i] == 1982 && f[i + 1] == 2606) { f.splice(i + 2, 0, 2047, 2608); break; } } // the tower takes the first 6.5 m of the front
  }
  for (const [x0, x1, y0, y1, h, run] of PADS) for (let i = 0; i < D.ny; i++) for (let j = 0; j < D.nx; j++) {
    const x = D.gx0 + j * D.gs, y = D.gy0 - i * D.gs, d = Math.hypot(Math.max(x0 - x, 0, x - x1), Math.max(y0 - y, 0, y - y1)); if (d >= run) continue;
    const t = d / run, k = i * D.nx + j; D.z[k] = h * 10 + (D.z[k] - h * 10) * t * t * (3 - 2 * t);
  }
}

// ---------- wall pictures: one bay 3.6 m wide and one floor 3.3 m high in 512 x 512
const paint = {
  mech({ wall, win, door, r, lg }) { // white wall, dark green foot, dark wooden windows and doors under the verandah
    wall('#ebe8dd'); r('#2f5d4b', 0, 368, 512, 144); r('rgba(255,255,255,.18)', 0, 368, 512, 3);
    win(44, 112, 206, 206, { n: 3, m: 2, fr: '#5b4230', fw: 8, cur: .3 }); door(318, 84, 126, 428, '#4b3123', 50); r(lg(0, 400, 0, 512, 'rgba(120,60,30,0)', 'rgba(120,60,30,.35)'), 0, 400, 512, 112); },
  bio({ wall, win }) { wall('#dfcd9d', .6); win(128, 150, 256, 232, { n: 2, m: 2, fr: '#23282b', fw: 9, cur: .12, sill: 0, glass: ['#0f1518', '#1d272c', '#2c3a41'] }); },
  abuja({ wall, win, r, lg }) { // stained concrete beams, a yellow panel, two four-pane windows in deep concrete boxes
    wall('#968e80'); r('#c79f4c', 34, 306, 444, 150); r(lg(0, 306, 0, 456, 'rgba(60,40,20,.42)', 'rgba(60,40,20,.05)', 'rgba(60,40,20,.28)'), 34, 306, 444, 150);
    for (const x of [40, 270]) { r('#b9b1a2', x - 12, 74, 226, 222); r('rgba(20,16,12,.55)', x - 2, 84, 206, 24); win(x, 90, 202, 188, { n: 2, m: 2, fr: '#e6e4dc', fw: 8, cur: .4, sill: 0 }); }
    for (let i = 0; i < 26; i++) { const x = (i * 97) % 512, h = 40 + (i * 53) % 150; r(lg(0, 456, 0, 456 + h * .37, 'rgba(38,32,26,.5)', 'rgba(38,32,26,0)'), x, 456, 7, h * .37); r(lg(0, 0, 0, h * .5, 'rgba(38,32,26,.45)', 'rgba(38,32,26,0)'), x, 0, 9, h * .5); } },
  abuja2({ wall, r, lg }) { // the cross block: open rails over yellow panels
    wall('#968e80'); r('#17191a', 26, 60, 460, 150); for (let y = 66; y < 206; y += 36) { r('rgba(0,0,0,.6)', 26, y + 16, 460, 6); r('#d9d5c8', 26, y, 460, 16); } for (const x of [26, 180, 334, 474]) r('#c9c4b6', x, 60, 12, 150);
    r('#cba552', 26, 216, 460, 236); r(lg(0, 216, 0, 452, 'rgba(60,40,20,.4)', 'rgba(60,40,20,.02)', 'rgba(60,40,20,.25)'), 26, 216, 460, 236); r('#8a5f3a', 206, 262, 104, 26); } };
// where the glass is, for reflections and for light at night: [x, y, w, h]
const glass = { mech: [[44, 112, 206, 206]], bio: [[128, 150, 256, 232]], abuja: [[40, 90, 202, 188], [270, 90, 202, 188]], abuja2: [] };
const kinds = Object.keys(paint);
const face = (id, i, k) => id == 'B0555' && i > 5 ? 'abuja2' : k;

// ---------- parts that stand out from each wall
const dress = {
  mech({ bar, zb, z0, PL, col }) { bar(.08, zb, z0 + PL - zb, .16, col(0x2f5d4b)); },
  bio({ bar, box, F, at2, an, L, zb, z0, top, PL, FH, front, col }) {
    const w = col(0xe3d2a4), dk = col(0x3b4145); bar(.1, zb, z0 + PL - zb, .2, col(0xc9b98f)); bar(.2, top, .16, 1.3, dk, 1.2); if (!front) return;
    const n = 9, b = L / n, put = (s, o, z, h, l, d, q) => { const p = at2(s, o); box(F, p[0], p[1], z, z + h, l, d, an, q); };
    for (const s of [0, 9]) put(s * b + (s ? -.35 : .35), .16, zb, top - zb, .7, .34, w);
    for (const s of [1, 2, 7, 8]) put(s * b, .13, zb, top - zb, .42, .28, w);
    for (const s of [3.5, 5.5]) put(s * b, .16, zb, top - zb, b, .34, w); // plain walls on both sides of the door bay, so that the bay looks sunk
    put(4.5 * b, .16, top - .75, .75, b, .34, w); put(4.5 * b, .06, zb, z0 + PL + FH - zb, b, .1, w);
    put(4.5 * b, .12, z0 + .1, 2.75, 1.9, .12, dk); put(4.5 * b, .19, z0 + .15, 2.6, 1.7, .04, col(0x11181b)); for (const s of [-.85, 0, .85]) put(4.5 * b + s, .22, z0 + .15, 2.6, .07, .06, col(0x59636a));
    for (const s of [-1.35, 1.35]) { put(4.5 * b + s, .13, z0 + 1.2, 1.1, .5, .06, col(0x1b2428)); }
    put(4.5 * b, 1.1, zb, z0 + .1 - zb, 3.4, 2, col(0xb9b1a0));
    for (const s of [0, 1, 2, 6, 7, 8]) for (const e of [-.55, .45]) { const q = (s + .5) * b + e; put(q, .55, z0 + .28, .62, .86, .34, col(0xc4c8c7)); put(q - .1, .735, z0 + .33, .52, .52, .03, col(0x3a3f42)); } },
  abuja({ bar, posts, z0, top, PL, FH, lv, zb, L, col }) {
    const q = col(0x81796c), e = col(0x9c9485); posts(L > 30 ? 3.62 : 4.6, .3, .42, .62, top + .2, q); for (let f = 1; f <= lv; f++) { bar(.32, z0 + PL + f * FH - .3, .3, .66, e); }
    for (let f = 0; f < lv; f++) bar(.34, z0 + PL + f * FH + 1.36, .1, .7, e); bar(.2, top - .05, 1.15, .42, q, .4); bar(.24, top + 1.1, .14, .62, e, .6); bar(.1, zb, z0 + PL - zb, .24, q); } };
dress.abuja2 = dress.abuja;

// ---------- roofs and whole parts of one building. kit: tools from main.js
const gable = (k, x0, x1, y0, y1, along, ze, h, rc, wall) => { // ridge along x or y, iron sheets, with closed ends
  const { quad, tri, buf, col } = k, R = buf('roof', (x0 + x1) / 2, (y0 + y1) / 2), F = buf('flat', (x0 + x1) / 2, (y0 + y1) / 2), X = along == 'x', o = .55, A = X ? [x0, x1, y0, y1] : [y0, y1, x0, x1], P = (u, v, z) => X ? [u, v, z] : [v, u, z];
  const [u0, u1, v0, v1] = A, m = (v0 + v1) / 2, l = u1 - u0 + 2 * o, s = Math.hypot(m - v0 + o, h) / 2, dz = h * o / (m - v0);
  for (const e of [v0 - o, v1 + o]) { quad(R, P(u0 - o, e, ze - dz), P(u1 + o, e, ze - dz), P(u1 + o, m, ze + h), P(u0 - o, m, ze + h), rc, [[0, 0], [l, 0], [l, s], [0, s]]); quad(F, P(u0 - o, e, ze - dz - .2), P(u1 + o, e, ze - dz - .2), P(u1 + o, e, ze - dz), P(u0 - o, e, ze - dz), col(0x6d4a36)); }
  for (const u of [u0, u1]) tri(F, P(u, v0, ze), P(u, v1, ze), P(u, m, ze + h), [0, 0], [0, 0], [0, 0], wall); };
const own = {
  B0489(k) {
    const { z0, top, zb, F, box, quad, buf, col, cap, r, seg, hz } = k, rust = col(0x8c6a50), rust2 = col(0x7b5a45), wh = col(0xe9e6da), gn = col(0x2f5d4b), st = col(0x4c5a55);
    cap(F, [r], top - .1, col(0x8a8172)); gable(k, 192, 273, 299.8, 321.6, 'x', top, 3.1, rust, wh);
    // the hall is taller, with a green lattice in the gable
    const t = top + 1; for (const [a, c] of [[[272.6, 295.2], [287.5, 295.2]], [[287.5, 295.2], [287.5, 321.6]], [[287.5, 321.6], [272.6, 321.6]], [[272.6, 321.6], [272.6, 295.2]]]) quad(F, [...a, top - .05], [...c, top - .05], [...c, t], [...a, t], wh);
    gable(k, 272.6, 287.5, 295.2, 321.6, 'y', t, 2.5, rust, wh);
    { const L = buf('lattice', 280, 295), m = 280.05, q = [[-5.4, -.35], [5.4, -.35], [5.4, .5], [2.1, 1.55], [-2.1, 1.55], [-5.4, .5]].map(([u, v]) => [m + u, 295.13, t + v, u * .55, v * .55]), g = col(0x4f8a72); for (let i = 1; i < 5; i++) k.tri(L, ...[q[0], q[i], q[i + 1]].map(p => p.slice(0, 3)), ...[q[0], q[i], q[i + 1]].map(p => p.slice(3)), g);
      for (let i = 0; i < 6; i++) { const a = q[i], c = q[(i + 1) % 6]; for (const y of [295.1]) quad(F, [a[0], y - .03, a[2] - .09], [c[0], y - .03, c[2] - .09], [c[0], y - .03, c[2] + .09], [a[0], y - .03, a[2] + .09], col(0xf4f2ea)); } }
    // verandah: a second, lower roof on thin iron posts
    const R = buf('roof', 232, 298), lean = (x0, x1, yw, ye) => { const h1 = top - .3, h2 = top - .98, l = x1 - x0; quad(R, [x0, ye, h2], [x1, ye, h2], [x1, yw, h1], [x0, yw, h1], rust2, [[0, 0], [l, 0], [l, .8], [0, .8]]); quad(F, [x0, ye, h2 - .2], [x1, ye, h2 - .2], [x1, ye, h2 + .02], [x0, ye, h2 + .02], col(0x34493f));
      box(F, (x0 + x1) / 2, (yw + ye) / 2, zb, z0 + .07, l, Math.abs(yw - ye), 0, col(0xb3a894)); const n = Math.round(l / 3.6); for (let i = 0; i <= n; i++) { const x = x0 + .15 + (l - .3) * i / n; box(F, x, ye + .14, z0, h2, .1, .1, 0, st); seg([x, ye + .14], [x + .01, ye + .14]); } };
    lean(191.6, 272.6, 299.8, 296.9); lean(272.4, 287.9, 295.2, 292.4); },
  B0555(k) {
    const { top, z0, F, cap, r, box, col, ringSeg } = k, q = col(0x81796c), e = col(0x9c9485); cap(F, [r], top, col(0x8f8879));
    for (const [x, y, l, w, h] of [[511, 306, 9, 6, 2.6], [512, 262, 5, 5, 2.2], [533, 307, 7, 5, 2.4]]) { box(F, x, y, top, top + h, l, w, 0, e); box(F, x, y, top + h, top + h + .2, l + .8, w + .8, 0, q); }
    // entrance porch on the court side
    box(F, 522.4, 271, z0 + 3.1, z0 + 3.45, 3.8, 9, 0, e); for (const y of [267, 275]) ringSeg(box(F, 523.9, y, z0 - .5, z0 + 3.1, .4, .4, 0, q)); box(F, 520.62, 271, z0, z0 + 2.7, .16, 5, 0, col(0x20272a)); for (const y of [268.6, 271, 273.4]) box(F, 520.72, y, z0, z0 + 2.7, .1, .12, 0, col(0xd8d5cb)); },
  B0492(k) { const { top, F, cap, r, col } = k; cap(F, [r], top + .17, col(0x8b9092)); } };
const extra = {
  // the tall plain tower at the end of the block, with narrow windows beside the balconies
  B0544(k) { const { F, box, quad, col, z0, zb, top, PL, FH } = k, or = col(0xdb9b52), c = [201.3, 267], l = 6.9, w = 13.2, x0 = c[0] - l / 2, x1 = c[0] + l / 2, y0 = c[1] - w / 2, y1 = c[1] + w / 2, lo = top + 1.3, hi = top + 3.3, dk = col(0x1c2427), wh = col(0xe9dfc8);
    const P = [[x0, y0, lo], [x1, y0, hi], [x1, y1, hi], [x0, y1, lo]]; for (let i = 0; i < 4; i++) { const a = P[i], b = P[(i + 1) % 4]; quad(F, [a[0], a[1], zb], [b[0], b[1], zb], [b[0], b[1], b[2]], [a[0], a[1], a[2]], or); } quad(F, ...P, col(0x9b8f7c));
    for (let i = 0; i < 4; i++) { const a = P[i], b = P[(i + 1) % 4]; quad(F, [a[0], a[1], a[2] - .16], [b[0], b[1], b[2] - .16], [b[0], b[1], b[2] + .1], [a[0], a[1], a[2] + .1], col(0x6f675b)); }
    for (let f = 0; f < 4; f++) { const z = z0 + PL + f * FH + .9; box(F, x1 - .9, y0 - .01, z - .08, z + 1.78, .86, .1, 0, wh); box(F, x1 - .9, y0 - .05, z, z + 1.7, .7, .08, 0, dk); for (const y of [y0 + 2.2, y1 - 2.2]) { box(F, x0 - .01, y, z + .5, z + 1.6, .1, 1.1, 0, wh); box(F, x0 - .05, y, z + .58, z + 1.52, .08, .94, 0, dk); } } } };

// ---------- yards: hedges, signs, tanks, masts
function yards({ buf, box, quad, cap, col, hz, hedge, sign, patchDone, seg, ringSeg, plane, by }) {
  const cyl = (F, x, y, r, a, b, k, n = 12) => { const q = Array.from({ length: n }, (_, i) => [x + Math.cos(i * 2 * PI / n) * r, y + Math.sin(i * 2 * PI / n) * r]); q.forEach((p, i) => { const d = q[(i + 1) % n]; quad(F, [...p, a], [...d, a], [...d, b], [...p, b], k); }); cap(F, [q], b, k); return q; };
  { // Mechanical Engineering: clipped hedge, red and white radio mast and a satellite dish, all in the photo
    const F = buf('flat', 230, 294), z = 6.9, red = col(0xb5342a), wh = col(0xf2f1ec);
    hedge([188, 293.3], [212, 293.3], 1.25, 1.2, 0xb4bda6); hedge([216.5, 293.3], [246, 293.3], 1.25, 1.2, 0xb4bda6); hedge([267.5, 290.6], [277.5, 290.6], 1.1, 1.1); hedge([282.5, 290.6], [288, 290.6], 1.1, 1.1);
    for (let i = 0; i < 9; i++) for (const [u, v] of [[-.22, -.13], [.22, -.13], [0, .25]]) box(F, 224 + u, 295.1 + v, z + i * 1.9, z + i * 1.9 + 1.9, .06, .06, 0, i % 2 ? wh : red); for (let i = 0; i < 30; i++) box(F, 224, 295.05 + (i % 2 ? .1 : -.1), z + i * .57, z + i * .57 + .05, .44, .05, 0, i / 3.34 % 2 < 1 ? red : wh); seg([223.8, 295], [224.2, 295.2]);
    cyl(F, 231, 295, .07, z, z + 1.5, col(0x8b9092)); const n = 16, c = [231, 294.8, z + 1.9]; for (let j = 0; j < 2; j++) for (let i = 0; i < n; i++) { const f = (i, j) => { const a = i * 2 * PI / n, r = [0, .62, 1.05][j], d = [0, .12, .34][j], u = Math.cos(a) * r, w = Math.sin(a) * r; return [c[0] + u, c[1] - d * .8 - w * .5, c[2] + w * .86 + d * .3]; }; quad(F, f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1), wh); }
    plane(sign('DEPARTMENT  OF  MECHANICAL  ENGINEERING', 9.6, .62, '#f1efe6', '#26352e'), 9.6, .62, 214.2, 296.72, z + 3.12, 0);
    plane(sign('MECHANICAL  ENGINEERING', 6.2, .6, '#e9e6da', '#24503f'), 6.2, .6, 280.05, 292.22, z + 3.1, 0); }
  { // Biomedical Engineering: red paving, round bushes behind a black and white kerb, name over the door
    const x = 292.9; for (const [a, b] of [[324.5, 338.8], [343.6, 358]]) { hedge([x, a], [x, b], .8, 1.1); const F = buf('kerb', x, a); for (let y = a, i = 0; y < b - .4; y += 1, i++) box(F, x - 1, y + .5, hz(x, y) - .2, hz(x, y) + .24, .22, 1, 0, col(i % 2 ? 0x26262a : 0xe6e3d8)); }
    const o = by('B0492'), z = 5.1; plane(sign('Biomedical Engineering', 3.3, .5, '#dfcd9d', '#1d1d1b'), 3.3, .5, 296.72, 341.2, z + 3.55, -PI / 2); }
  { // Faculty of Engineering: fuel tank and generator in a wire yard beside the tower, mast on the roof
    const x = 204, y = 253.5, z = hz(x, y), F = buf('flat', x, y), g = col(0x9fb0b8), o = by('B0544'), T = o.top; for (let i = 0; i < 12; i++) { const f = i => [Math.cos(i * PI / 6) * .95, Math.sin(i * PI / 6) * .95], a = f(i), b = f(i + 1); quad(F, [x - 1.9, y + a[0], z + 1.5 + a[1]], [x + 1.9, y + a[0], z + 1.5 + a[1]], [x + 1.9, y + b[0], z + 1.5 + b[1]], [x - 1.9, y + b[0], z + 1.5 + b[1]], g); for (const e of [-1.9, 1.9]) k3(F, quad, [x + e, y, z + 1.5], [x + e, y + a[0], z + 1.5 + a[1]], [x + e, y + b[0], z + 1.5 + b[1]], g); }
    for (const e of [-1.2, 1.2]) box(F, x + e, y, z - .3, z + .7, .3, 1.5, 0, col(0x8d8778)); box(F, x + 5.2, y, z - .3, z + 1.9, 4.2, 1.7, 0, col(0xd9d8d0)); box(F, x + 6.4, y - .87, z + .3, z + 1.5, 1.2, .04, 0, col(0x4a4f52)); ringSeg([[x - 2.2, y - 1.2], [x + 7.5, y - 1.2], [x + 7.5, y + 1.2], [x - 2.2, y + 1.2]]);
    for (let u = -4; u <= 9.1; u += 2.18) for (const v of [-3, 3]) box(F, x + u, y + v, z - .5, z + 1.9, .09, .09, 0, col(0xb9bdbb)); const M = buf('flat', 224, 267); for (let i = 0; i < 7; i++) for (const e of [-.18, .18]) box(M, 224 + e, 267, T + i * 1.7, T + i * 1.7 + 1.7, .06, .06, 0, col(i % 2 ? 0xf2f1ec : 0xb5342a)); for (let i = 0; i < 20; i++) box(M, 224, 267, T + i * .58, T + i * .58 + .05, .4, .05, 0, col(0x9a9c9a));
    hedge([196, 249.4], [218, 249.4], .95, 1.2, 0xffe9a0); hedge([224, 249.4], [240, 249.4], .95, 1.2, 0xffe9a0); }
  { // Abuja building: concrete seats along the path by the lawn
    const e = col(0xa39b8c); for (const y of [251, 256, 261, 281, 286, 291]) { const x = 527, z = hz(x, y), F = buf('flat', x, y); box(F, x, y, z - .2, z + .42, .5, 2, 0, col(0x81796c)); box(F, x, y, z + .42, z + .52, .7, 2.3, 0, e); } hedge([548, 247], [548, 264], .8, 1); hedge([548, 278], [548, 295], .8, 1); }
}
const k3 = (F, quad, a, b, c, k) => quad(F, a, b, c, c, k);
// lawns, earth and paving: outline, height over the ground, kind (see lay in main.js)
const ground = [[[[186, 277], [250.5, 277], [250.5, 292.3], [186, 292.3]], .07, 'dirt'], [[[266.5, 285], [291, 285], [291, 292.2], [266.5, 292.2]], .07, 'dirt'], [[[284.5, 324], [296.6, 324], [296.6, 358], [284.5, 358]], .1, 'track'],
  [[[520.8, 246.3], [526, 246.3], [526, 295.7], [520.8, 295.7]], .1, 'pave'], [[[528.3, 247], [547, 247], [547, 268.6], [528.3, 268.6]], .07, 'lawn'], [[[528.3, 273.4], [547, 273.4], [547, 295], [528.3, 295]], .07, 'lawn'], [[[526, 269.4], [552, 269.4], [552, 272.6], [526, 272.6]], .1, 'pave']];
// trees seen in the photos: x, y, kind (4 palm, 5 flame tree, 0 and 3 broad, 2 bush), width, height
const plants = [[217, 246.2, 4, 1.05, .8], [221.5, 247, 4, .95, .7], [211.5, 250.8, 3, 1.3, 4.6], [246, 247.5, 0, 5.4, 5], [251, 243, 3, 4.6, 5],
  [532, 252, 5, 4.6, 3.1], [538.5, 262.5, 0, 5.2, 6.4], [530.5, 288, 3, 4.4, 5.6], [541, 281, 0, 4, 5.2],
  ...[345, 349.5, 354].map(y => [288.2, y, 2, .9, .9])];
const noCars = { B0555: 1 }; // no cars on the lawn
const places = [['Mechanical Engineering', 289, 281.5, 2.15], ['Faculty of Engineering', 233, 238, 2.45], ['Biomedical', 281.5, 330, .62], ['Abuja building', 543, 251, 2.05]];
return { prepare, front, photo, paint, glass, kinds, face, dress, own, extra, yards, ground, plants, places, noCars };
})();
