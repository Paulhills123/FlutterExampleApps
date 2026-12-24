// UNN Campus Life: real buildings shaped one by one: Mechanical and Civil Engineering, the lecture halls beside them, Abuja building.
// Loaded before main.js, which calls: prepare() before anything is built, paint/dress/own while building walls, yards() for
// hedges, walls, signs and loose objects, plants for trees, cars for parked cars, places for the "Go to" menu.
//
// Where things stand: measured on Esri World Imagery (zoom 18, 0.6 m a dot, so about 1 m exact) on 24 December 2026. Only the
// positions were read off, no picture was copied. How they look: ground photos that were looked at only, in a 2020 thread of campus
// photos on nairaland.com (topic 5901874). What is sure and what is not:
//   B0544 Mechanical Engineering      photo captioned "Department of Mechanical Engineering": long verandah wing, then a gabled hall with
//                                     a green lattice, red yard and hedge. This outline is the only one here with that shape seen from
//                                     the south, but OpenStreetMap calls it "civil engineering building", so ask the players.
//   B0543 Civil Engineering, Faculty  photo captioned "Faculty of engineering building": 3 floors, sloping sheets, tall orange tower.
//                                     The raised block on the south-east corner of the roof fits a photo taken from the north-east.
//   B0489, B0490 workshops, B0491     roofs and sizes from the picture, walls are a GUESS. OpenStreetMap: B0489 "Mechanical Engineering lecture room".
//   B0496, B0497, B0555 Abuja         photo captioned "Abuja building": two wings of four floors in an L round a lawn, and a big lower
//                                     hall behind on the right. All three roofs are in the picture. 3 floors for the hall is an ESTIMATE.
// Added in version 0.9.6. All photos were looked at only:
//   B0551 New Annex lecture hall      SURE. Photo with its own signboard on vicilook.com. The roof in the picture has the same bent front, and the
//                                     round shelter (B0548) stands in front of it in both.
//   B0544 Mechanical Engineering      SURE now: a second captioned photo on vicilook.com shows the same wing, mast, dish and gabled hall.
//   B0549 Old Annex lecture hall      LIKELY: outline from the picture. Only a pink side wall with louvre windows shows in a photo.
//   B0615 third lecture hall          outline from the picture: the same plan as the New Annex. Its name and colours are NOT known, so it wears
//                                     the New Annex colours. It may be the hall students call PLT: ask the players.
//   B0438 Biomedical Engineering      look from a photo on unnengineeringalumni.org. The spot is LIKELY: three-floor shadow, paved strip and a row of
//                                     bushes along the south side, as in the photo.
//   B0490, B1335 Electrical Engineering  look from a captioned photo on vicilook.com: white wall, green iron sheets above it, red roller doors, a
//                                     passage that leads straight on under a covered walk. LIKELY this south side: the picture shows that walk
//                                     and the big tree before the passage. Only the front was seen; the back is a GUESS.
//   B0431 Electronic Engineering      look from a captioned photo on vicilook.com. The spot is a GUESS: the front is as long and the roof as brown.
//   B0439 NLNG Engineering Laboratory look from a photo on unnconsult.unn.edu.ng (2017). The spot is a GUESS: its sign stands beside Biomedical.
window.Landmarks = (() => {
const PI = Math.PI;

// ---------- better outlines, in metres, anticlockwise. front: which side is the front
const R4 = (x0, x1, y0, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
const SHAPE = {
  B0489: R4(194.3, 287, 297.8, 320.7), B0490: R4(195, 253.6, 360.5, 384.5), B0431: [[198.5, 405.5], [228, 405.5], [228, 425.1], [210.2, 425.1], [210.2, 441], [198.5, 441]],
  B0491: [[238.9, 327.9], [249.6, 327.9], [249.6, 334.6], [263.8, 334.6], [263.8, 327.9], [275.1, 327.9], [275.1, 355.2], [263.8, 355.2], [263.8, 343], [249.6, 343], [249.6, 355.2], [238.9, 355.2]],
  B0492: R4(295.6, 307.4, 323.6, 361.4), B0493: R4(299.6, 333.8, 365.4, 391.8), B0494: R4(320, 340.4, 327.6, 339.4), B0495: [[348, 378], [364, 378], [364, 384], [359.5, 384], [359.5, 390], [348, 390]],
  B0543: [[202, 208.6], [252, 208.6], [252, 218.3], [250.4, 218.3], [250.4, 223.9], [202, 223.9]],
  B0544: [[200.7, 262.6], [245.9, 262.6], [245.9, 260.9], [256.1, 260.9], [256.1, 255], [264.9, 255], [264.9, 264.6], [281.9, 264.6], [281.9, 259.9], [286.4, 259.9], [286.4, 280.9], [281.9, 280.9], [281.9, 277.9], [265.9, 277.9], [265.9, 291.5], [256.1, 291.5], [256.1, 276.6], [245.9, 276.6], [245.9, 273.3], [200.7, 273.3]],
  B0548: Array.from({ length: 8 }, (_, i) => [286.7 + 3.5 * Math.cos((i + .5) * PI / 4), 232.2 + 3.5 * Math.sin((i + .5) * PI / 4)]),
  B0550: R4(308.1, 310.4, 278, 292.4), B0551: [[316.2, 211.4], [327.3, 219.4], [328.4, 217.8], [333.2, 219.6], [334.8, 232.2], [330.4, 235.2], [322.6, 249], [307.4, 239.8], [305.8, 229.6]],
  B0615: [[206.2, 150.4], [215.8, 160.2], [217.5, 156.8], [221, 156.8], [221, 177], [213.6, 177], [205.8, 186.2], [196, 177], [195.2, 162.5]],
  B0549: [[302.4, 184.2], [318.4, 186.4], [321, 190], [321, 200.6], [316.4, 206.3], [301.6, 206.3], [297.6, 203], [297.6, 190]],
  B0552: R4(330.4, 338.8, 255.8, 266), B0554: R4(338, 360, 188.8, 200.6),
  B0496: R4(433.6, 489.6, 317.1, 337.1), B0497: R4(478.6, 489.6, 271.3, 317.1),
  B0555: [[501, 235], [513.2, 235], [513.2, 230.7], [527, 230.7], [527, 235], [539, 235], [539, 311.5], [527, 311.5], [527, 316], [508.5, 316], [508.5, 311.5], [501, 311.5]] };
const MOVE = { B0502: [1.5, -2], B0503: [1.8, 0], B0504: [2.5, 0], B0545: [0, -2] };
const front = { B0431: 0, B1335: 0, B0438: 0, B0439: 3, B0549: 6, B0551: 7, B0615: 7, B0489: 0, B0490: 0, B0491: 4, B0543: 4, B0544: 0, B0496: 0, B0497: 3, B0555: 11, B1331: 0 };
const also = { B0543: 3 }; // the sloping sheets go round this corner
// [floors, floors seen in a photo, wall picture, roof colour, wall colour], as PHOTO in main.js
const photo = { B0438: [3, 3, 'bio', 1, 0xefdcaf], B0439: [2, 2, 'lab', 1, 0xc99d83], B0549: [1, 1, 'annexo', 2, 0xe0a58e], B0551: [1, 1, 'annex', 2, 0xf2dc9c], B0615: [1, 0, 'annex', 2, 0xf2dc9c],
  B0489: [1, 0, 'shop', 1, 0xe2dbc8], B0490: [1, 1, 'shop', 1, 0xe9e6da], B1335: [1, 1, 'shop', 1, 0xe9e6da], B0431: [2, 2, 'ece', 0, 0xf0dda6], B0491: [1, 0, 'mech', 0, 0xe9e6da], B0543: [3, 3, 'eng', 0, 0], B0544: [1, 1, 'mech', 2, 0xe9e6da], B0496: [4, 4, 'abuja', 1, 0xa39b8c], B0497: [4, 4, 'abuja', 1, 0xa39b8c], B0555: [3, 0, 'abuja', 1, 0xa39b8c], B1331: [3, 0, 'abuja', 1, 0xa39b8c] };
const names = { B0551: 'New Annex lecture hall', B0549: 'Old Annex lecture hall (likely)', B0615: 'Lecture hall (tell us its name)', B0548: 'Shelter at the New Annex', B0438: 'Biomedical Engineering (likely spot)', B0439: 'NLNG Engineering Laboratory (likely spot)',
  B0489: 'Mechanical Engineering lecture room and workshop', B0490: 'Electrical Engineering (likely spot)', B0431: 'Electronic Engineering (spot is a guess)', B0544: 'Mechanical Engineering', B0543: 'Civil Engineering, Faculty of Engineering', B0496: 'Abuja building', B0497: 'Abuja building, east wing', B0555: 'Abuja building, large hall' };
// buildings that no map had. The first come from tracing the picture here, the rest from Google Open Buildings (CC BY 4.0) and
// OpenStreetMap in Overture Maps, each checked by eye against the picture: outline in metres, category as in campus.json
const EXTRA = [
  [[318.8, 254.2, 329.8, 254.2, 329.8, 267.8, 318.8, 267.8], 2], [[342.6, 326.5, 346.2, 326.5, 346.2, 332, 342.6, 332], 3], [[342.6, 313.5, 346, 313.5, 346, 324.5, 342.6, 324.5], 3],
  [[347.6, 320.6, 352.4, 320.6, 352.4, 324, 347.6, 324], 3], [[352, 315.4, 356.8, 315.4, 356.8, 319.4, 352, 319.4], 3], [[347.4, 307.2, 352.6, 307.2, 352.6, 310.2, 347.4, 310.2], 3],
  ...[[-425.1,154.3,-409.0,154.4,-409.1,166.8,-403.9,166.8,-404.0,179.1,-407.8,179.1,-407.8,172.4,-411.5,172.4,-411.5,182.2,-425.2,182.1],[1278.8,16.1,1278.6,11.0,1283.7,10.9,1283.9,16.0],[1286.3,15.9,1286.0,11.0,1290.5,10.8,1290.8,15.6],[-813.4,580.8,-832.6,586.6,-835.6,576.1,-816.5,570.4],[813.5,-392.9,807.2,-389.4,802.1,-398.6,808.5,-402.1],[-393.7,732.3,-391.6,743.9,-396.7,744.8,-398.8,733.2],[-762.2,604.7,-762.6,614.8,-768.5,614.6,-768.0,604.4],[-1047.6,258.5,-1053.5,260.8,-1056.6,252.7,-1050.6,250.5],[-903.5,733.3,-900.9,744.0,-904.0,744.8,-904.6,742.5,-906.7,743.0,-908.7,734.6],[534.4,851.4,534.7,857.0,525.3,857.6,525.0,852.0],[824.5,-373.6,819.4,-370.8,815.3,-378.1,820.4,-380.9],[266.1,909.3,267.4,917.5,262.1,918.4,260.7,910.2],[67.7,835.1,67.6,842.5,61.8,842.4,62.0,835.0],[-285.0,-632.2,-285.1,-625.9,-291.5,-626.0,-291.4,-632.3],[-389.1,747.3,-388.0,754.4,-391.8,755.0,-392.9,747.9],[-13.4,898.6,-13.2,903.2,-18.2,903.4,-18.5,898.8],[-75.4,-803.1,-75.5,-797.6,-79.5,-797.7,-79.3,-803.2]].map(p => [p, 3]),
  // the part that joins the east wing of the Abuja building to the large hall, with five wells that let daylight down (all clear in the picture)
  [[489.7, 271.4, 500.9, 271.4, 500.9, 316, 489.7, 316], 1, 'Abuja building, joining block', [278.9, 286.4, 294.1, 301.3, 308.9].map(y => [491.5, y - 1.9, 494.6, y - 1.9, 494.6, y + 1.9, 491.5, y + 1.9])],
  // low rooms built against the engineering workshops
  [[212.4, 350.6, 225.6, 350.6, 225.6, 360.4, 212.4, 360.4], 3], [[202.2, 320.8, 210, 320.8, 210, 327, 202.2, 327], 3], [[273.6, 291.4, 287, 291.4, 287, 297.7, 273.6, 297.7], 3],
  // Electrical Engineering, the part east of the passage
  [[258.4, 360.5, 288, 360.5, 288, 384.5, 258.4, 384.5], 1, '']];
// level ground under a building and its yard: x0, x1, y0, y1, height, and how far the edge runs out
const PADS = [[355, 395, 396, 437, 3, 14], [192, 290, 296, 323, 6.4, 12], [198, 289, 253, 276, 8.3, 12], [193, 290, 359, 386, 4, 12], [430, 541, 256, 338, 10.2, 22]];

// open ground in front of the buildings, clear in the picture: trees that the computer guessed too many are taken away here
const OPEN = [[199, 228, 391, 405],[283, 304, 208, 252], [176, 204, 148, 197], [222, 232, 156, 182], [354, 394, 397, 402], [194, 291, 250, 323], [193, 291, 325, 387], [196, 262, 226, 252], [430, 500, 260, 340], [498, 543, 229, 318], [293, 310, 276, 296], [339, 358, 298, 334], [316, 342, 251, 270], [380, 420, 282, 318], [298, 336, 364, 394]];
// roads moved to where the picture shows them, or added: [first point to replace, points, width, 0 tar 1 earth 2 foot]
const ROADS = [[[302, 308], [[304.7, 265.7], [300.8, 278], [298.6, 292], [296, 306], [293, 318], [289.6, 330], [289.4, 341.3], [291, 362], [292.8, 378.7], [293.7, 401.2]], 5, 1],
  [[256.5, 248], [[164.2, 252.3], [174, 246.5], [200, 245.4], [256.5, 245.2], [270, 247.2], [282.5, 252.3], [295, 259.5], [304.7, 265.7], [310.4, 268.7], [325.6, 280.1], [337, 291], [341, 300]], 6.5, 1],
  [[411.7, 291.1], [[374, 75.3], [375.2, 102.3], [372.7, 127.6], [370, 189.4], [369.5, 226], [375, 243], [387, 252.5]], 5.5, 0],
  [null, [[387, 252.5], [394.5, 260.5], [402, 271.5], [409.2, 284], [409.6, 298], [408, 312], [411.5, 326], [419.2, 341.9]], 5.5, 1], [null, [[419.2, 341.9], [423.4, 383.7], [424.4, 526.8]], 5.5, 0],
  [null, [[325.6, 280.1], [345, 282.3], [366, 282.6], [390, 281.4], [409.2, 284]], 2, 2], [null, [[418, 283.2], [456.6, 254]], 2.4, 2], [null, [[354.6, 281.5], [354.8, 262], [343, 268], [337, 279]], 2, 2], [null, [[378, 282], [378, 262]], 1.4, 2]];

function prepare(D) {
  { const t = []; for (let i = 0; i < D.trees.length; i += 3) { const x = D.trees[i] / 10, y = D.trees[i + 1] / 10; if (!OPEN.some(o => x > o[0] && x < o[1] && y > o[2] && y < o[3])) t.push(D.trees[i], D.trees[i + 1], D.trees[i + 2]); } D.trees = t; }
  const near = (r, q) => { for (let i = 0; i < r[0].length; i += 2) if (Math.hypot(r[0][i] / 10 - q[0], r[0][i + 1] / 10 - q[1]) < 1.5) return true; };
  for (const [old, p, w, k] of ROADS) { const f = p.flat().map(v => Math.round(v * 10)), r = old && D.roads.find(r => near(r, old)); if (old && !r) console.error('road not found', old); if (r) { r[0] = f; r[1] = w; r[2] = k; } else D.roads.push([f, w, k, '']); }
  D.b = D.b.filter(r => r[0] != 'B0553'); // nothing stands there in the picture
  for (const row of D.b) {
    const s = SHAPE[row[0]], m = MOVE[row[0]]; if (s) { row[6] = s.flat().map(v => Math.round(v * 10)); row[7] = []; const X = s.map(p => p[0]), Y = s.map(p => p[1]), a = Math.min(...X), b = Math.max(...X), c = Math.min(...Y), d = Math.max(...Y), up = d - c > b - a; row[8] = /B0(492|493|494|495|550|552|554)/.test(row[0]) ? [[(a + b) / 2, (c + d) / 2, up ? d - c : b - a, up ? b - a : d - c, up ? PI / 2 : 0]] : []; row[9] = 0; }
    if (m) { row[6] = row[6].map((v, i) => v + m[i % 2] * 10); row[8] = row[8].map(w => [w[0] + m[0], w[1] + m[1], ...w.slice(2)]); }
    if (names[row[0]]) row[1] = names[row[0]];
  }
  EXTRA.forEach(([p, cat, name = '', wells = []], i) => { let a = 0; for (let j = 0; j < p.length; j += 2) { const k = (j + 2) % p.length; a += (p[j] * p[k + 1] - p[k] * p[j + 1]) / 2; } D.b.push(['B' + (1308 + i), name, cat, 1, 0, i % 3 ? 1 : 0, p.map(v => Math.round(v * 10)), wells.map(w => w.map(v => Math.round(v * 10))), [], 0, Math.round(a), '']); });
  for (const [x0, x1, y0, y1, h, run] of PADS) for (let i = 0; i < D.ny; i++) for (let j = 0; j < D.nx; j++) {
    const x = D.gx0 + j * D.gs, y = D.gy0 - i * D.gs, d = Math.hypot(Math.max(x0 - x, 0, x - x1), Math.max(y0 - y, 0, y - y1)); if (d >= run) continue;
    const t = d / run, k = i * D.nx + j; D.z[k] = h * 10 + (D.z[k] - h * 10) * t * t * (3 - 2 * t);
  }
}

// ---------- wall pictures: one bay 3.6 m wide and one floor 3.3 m high in 512 x 512
const arch = (g, k) => { g.fillStyle = k; for (const o of [0, 512]) { g.beginPath(); g.moveTo(o - 256, 0); g.lineTo(o + 256, 0); g.lineTo(o + 256, 34); g.bezierCurveTo(o + 120, 34, o + 22, 80, o + 8, 156); g.lineTo(o - 8, 156); g.bezierCurveTo(o - 22, 80, o - 120, 34, o - 256, 34); g.fill(); } };
const paint = {
  annex({ g, wall, win, r, lg }) { // New Annex: cream wall, salmon arch, dark louvre window in it. One bay here is as wide as one arch
    wall('#efd386'); arch(g, '#d98c6e'); win(128, 158, 262, 196, { n: 5, m: 2, fr: '#5b554c', fw: 6, cur: .1, sill: 0, lou: 0 }); r(lg(0, 420, 0, 512, 'rgba(140,72,36,0)', 'rgba(140,72,36,.32)'), 0, 420, 512, 92); },
  annexd({ g, wall, r, lg }) { // the same with a dark iron double door and a notice board
    wall('#efd386'); arch(g, '#d98c6e'); r('rgba(60,40,20,.3)', 152, 146, 186, 366); r('#4b3a30', 160, 154, 170, 358); r('rgba(0,0,0,.5)', 243, 154, 4, 358); for (const x of [172, 256]) { r('#251d19', x, 176, 62, 16); r('rgba(255,235,210,.12)', x, 214, 62, 120); r('rgba(0,0,0,.18)', x, 360, 62, 120); } r('#c9c2b0', 250, 330, 8, 26);
    r('#8b6a4a', 394, 176, 88, 112); r('#eceae2', 400, 182, 76, 100); for (const [x, y, w, h, k] of [[404, 188, 30, 38, '#c9d6dc'], [440, 186, 30, 44, '#f7f3d8'], [406, 234, 28, 40, '#f2d9d0'], [440, 238, 30, 34, '#ffffff']]) r(k, x, y, w, h); r(lg(0, 420, 0, 512, 'rgba(140,72,36,0)', 'rgba(140,72,36,.32)'), 0, 420, 512, 92); },
  annexo({ wall, win, r, lg }) { // Old Annex: pink wall with pairs of tall louvre windows in pale frames
    wall('#d9937a'); for (const x of [58, 290]) { r('#ecdccb', x - 10, 104, 184, 214); win(x, 114, 164, 194, { n: 2, lou: 1, fr: '#e9e2d4', fw: 7, sill: 0 }); } r(lg(0, 400, 0, 512, 'rgba(130,62,30,0)', 'rgba(130,62,30,.4)'), 0, 400, 512, 112); },
  bio({ wall, win, r, lg }) { // Biomedical Engineering: plain cream, one dark four-pane window to a bay
    wall('#efdcaf'); win(142, 126, 226, 186, { n: 2, m: 2, fr: '#24282b', fw: 8, cur: .1, sill: 0, glass: ['#0f1519', '#1c272d', '#33434a'] }); r(lg(0, 312, 0, 400, 'rgba(90,60,30,.16)', 'rgba(90,60,30,0)'), 142, 312, 226, 88); },
  lab({ wall, win, r }) { // NLNG laboratory: earth pink, white-framed windows with blue glass and white bars
    wall('#c99d83'); r('#d8b39c', 96, 112, 320, 208); win(108, 124, 296, 184, { n: 3, m: 1, fr: '#e9e7e0', fw: 8, cur: 0, sill: 0, glass: ['#24427a', '#3f64a6', '#7d9ccb'] }); for (let x = 124; x < 400; x += 24) r('rgba(240,240,236,.75)', x, 128, 3, 176); r('#e5d6c6', 88, 308, 336, 12); },
  ece({ wall, win, r }) { // Electronic Engineering: cream wall, big louvre windows in brown frames, a red band under every floor
    wall('#f0dda6'); win(120, 92, 272, 236, { n: 2, m: 3, fr: '#8a6a4c', fw: 8, cur: .15, sill: 0 }); for (let y = 116; y < 320; y += 20) r('rgba(190,205,210,.22)', 124, y, 264, 4); r('#b8503f', 0, 0, 512, 52); r('rgba(60,20,12,.35)', 0, 50, 512, 4); r('#b8503f', 0, 470, 512, 42); },
  mech({ wall, win, door, r, lg }) { // white wall, dark green foot, dark green doors with a small window above, louvre windows, as in both photos
    wall('#ebe8dd'); r('#23453f', 0, 342, 512, 170); r('rgba(255,255,255,.18)', 0, 342, 512, 3);
    win(44, 112, 206, 222, { n: 3, m: 4, fr: '#8d7a62', fw: 6, cur: .2, sill: 0 }); r('#5b4636', 322, 62, 122, 54); r('#20282b', 330, 70, 106, 38); door(322, 128, 122, 384, '#1c3a35', 0); r(lg(0, 400, 0, 512, 'rgba(120,60,30,0)', 'rgba(120,60,30,.35)'), 0, 400, 512, 112); },
  shop({ wall, win, r, lg }) { // workshop: plain cream wall, a long band of high louvre windows, dusty foot
    wall('#e2dbc8'); win(30, 92, 452, 150, { n: 4, m: 5, fr: '#76827f', fw: 7, cur: 0, sill: 0 }); r('#8d8676', 0, 420, 512, 92); r('rgba(0,0,0,.16)', 0, 418, 512, 4); r(lg(0, 300, 0, 512, 'rgba(130,62,30,0)', 'rgba(130,62,30,.45)'), 0, 300, 512, 212);
    for (let i = 0; i < 14; i++) { const x = (i * 131) % 512; r(lg(0, 0, 0, 90 + i * 9, 'rgba(70,60,48,.35)', 'rgba(70,60,48,0)'), x, 0, 8, 90 + i * 9); } },
  abuja({ wall, win, r, lg }) { // stained concrete beams, a yellow panel, in each bay a wide and a narrow window in deep concrete boxes
    wall('#968e80'); r('#bf9a50', 30, 300, 452, 156); r(lg(0, 300, 0, 456, 'rgba(60,40,20,.42)', 'rgba(60,40,20,.03)', 'rgba(60,40,20,.28)'), 30, 300, 452, 156);
    for (const [x, w, n] of [[42, 262, 3], [344, 122, 2]]) { r('#c3bbab', x - 13, 70, w + 26, 226); r('rgba(20,16,12,.55)', x - 2, 80, w + 4, 24); win(x, 86, w, 196, { n, m: 2, fr: '#e9e7df', fw: 8, cur: .4, sill: 0 }); }
    for (let i = 0; i < 30; i++) { const x = (i * 97) % 512, h = 40 + (i * 53) % 150; r(lg(0, 456, 0, 456 + h * .37, 'rgba(38,32,26,.5)', 'rgba(38,32,26,0)'), x, 456, 7, h * .37); r(lg(0, 0, 0, h * .5, 'rgba(38,32,26,.45)', 'rgba(38,32,26,0)'), x, 0, 9, h * .5); if (i % 3 == 0) r(lg(0, 300, 0, 300 + h, 'rgba(52,38,22,.4)', 'rgba(52,38,22,0)'), 34 + x * .85, 300, 6, Math.min(h, 150)); } },
  abuja2({ wall, r, lg }) { // the east wing: a narrow band of white louvres high up, then a tall yellow panel with one small vent
    wall('#968e80'); r('#17191a', 0, 60, 512, 128); for (let y = 64; y < 184; y += 40) { r('rgba(0,0,0,.6)', 0, y + 17, 512, 6); r('#dedacd', 0, y, 512, 17); } for (const x of [0, 164, 332, 500]) r('#cfcabc', x, 60, 12, 128);
    r('#c4a05a', 0, 194, 512, 262); r('rgba(80,55,25,.35)', 0, 324, 512, 4); r(lg(0, 194, 0, 456, 'rgba(60,40,20,.42)', 'rgba(60,40,20,.02)', 'rgba(60,40,20,.25)'), 0, 194, 512, 262); r('#7d5535', 214, 236, 84, 26); for (let i = 0; i < 18; i++) { const x = (i * 83) % 512, h = 50 + (i * 61) % 170; r(lg(0, 194, 0, 194 + h, 'rgba(48,36,22,.45)', 'rgba(48,36,22,0)'), x, 194, 7, h); r(lg(0, 456, 0, 512, 'rgba(38,32,26,.5)', 'rgba(38,32,26,0)'), x, 456, 9, 56); } } };
// where the glass is, for reflections and for light at night: [x, y, w, h]
const glass = { ece: [[120, 92, 272, 236]], annex: [[128, 158, 262, 196]], annexd: [], annexo: [[58, 114, 164, 194], [290, 114, 164, 194]], bio: [[142, 126, 226, 186]], lab: [[108, 124, 296, 184]], mech: [[44, 112, 206, 206]], shop: [[30, 92, 452, 150]], abuja: [[42, 86, 262, 196], [344, 86, 122, 196]], abuja2: [] };
const kinds = Object.keys(paint);
const face = (id, i, k) => k == 'annex' && i > 5 ? 'flat' : id == 'B0497' && i == 3 ? 'abuja2' : k;

// ---------- parts that stand out from each wall
const abuja = every => ({ bar, posts, z0, top, PL, FH, lv, zb, L, col }) => {
  const q = col(0x81796c), e = col(0x9c9485); posts(every, .42, every > 5 ? .62 : .46, .8, top + .35, q); for (let f = 1; f <= lv; f++) bar(.3, z0 + PL + f * FH - .34, .34, .6, e);
  if (every < 5) for (let f = 0; f < lv; f++) bar(.3, z0 + PL + f * FH + 1.3, .1, .6, e); bar(.2, top - .05, 1.15, .42, q, .4); bar(.24, top + 1.1, .14, .62, e, .6); bar(.1, zb, z0 + PL - zb, .24, q); };
const dress = {
  flat() {}, // the bent front of the lecture halls is drawn in fan()
  annex({ bar, posts, top, col }) { posts(99, .1, .5, .34, top, col(0xd98c6e)); bar(.08, top - .3, .4, .2, col(0xd98c6e)); },
  annexo({ bar, zb, z0, PL, top, col }) { bar(.08, zb, z0 + PL - zb, .16, col(0x8a4a3a)); bar(.1, top - .3, .3, .24, col(0xeccfb6)); },
  ece({ F, a, c, L, front, box, quad, bar, at2, an, zb, z0, PL, FH, top, col }) { // red foot in slow waves, a half-round porch with an arched way in, posts up to a small canopy
    const red = col(0xb8503f), cr = col(0xf0dda6), dk = col(0x2a2522), fl = z0 + PL; bar(.06, zb, fl + .25 - zb, .14, red); if (!front) return;
    for (let i = 0, n = 24; i < n; i++) { const h = t => fl + .25 + .55 * (1 - Math.cos(t * 6 * PI)) / 2, u = i / n, v = (i + 1) / n; quad(F, [...at2(L * u, .14), zb], [...at2(L * v, .14), zb], [...at2(L * v, .14), h(v)], [...at2(L * u, .14), h(u)], red); }
    const m = L * .46, r = 3.5, N = 14, P = i => { const t = PI * i / N; return at2(m - r * Math.cos(t), r * .8 * Math.sin(t) + .1); }, H = fl + FH + 1.05;
    for (let i = 0; i < N; i++) { const p = P(i), q = P(i + 1), way = i == 6 || i == 7, w = i == 3 || i == 10; const put = (x, y, k) => quad(F, [...p, x], [...q, x], [...q, y], [...p, y], k); put(zb, fl + .5, way ? dk : red); if (way) { put(fl + .5, fl + 2.15, dk); put(fl + 2.15, H, cr); } else if (w) { put(fl + .5, fl + 1, cr); put(fl + 1, fl + 2.2, dk); put(fl + 2.2, H, cr); } else put(fl + .5, H, cr); quad(F, [...p, H], [...q, H], [...at2(m, .1), H], [...at2(m, .1), H], col(0xd9c48e)); }
    { const y = r * .8 + .12, A = (t, k) => [...at2(m - .78 * Math.cos(t), y), fl + 2.1 + .55 * Math.sin(t) * k]; for (let i = 0; i < 8; i++) quad(F, A(PI * i / 8, 0), A(PI * (i + 1) / 8, 0), A(PI * (i + 1) / 8, 1), A(PI * i / 8, 1), dk); box(F, ...at2(m, y + .25), z0 - .5, fl - .05, 2.6, 1, an, col(0xb8ad9b)); }
    box(F, ...at2(m, .1), fl + FH + 1, fl + 2 * FH - .5, 6.6, .12, an, dk); for (const e of [-4.6, 4.9]) box(F, ...at2(m + e, 1.6), z0 - .5, top - .35, .14, .14, an, dk); box(F, ...at2(m + .15, .95), top - .4, top - .28, 10.6, 1.9, an, col(0x4a4038)); box(F, ...at2(m + 4.6, .1), fl, fl + 2.7, 2, .1, an, col(0x5b6a70)); for (let i = 0; i < 7; i++) box(F, ...at2(m + 3.7 + i * .3, .17), fl, fl + 2.7, .03, .03, an, col(0xe4dcc6)); },
  bio({ F, L, front, box, bar, posts, at2, an, zb, z0, PL, FH, top, lv, col }) { // thin pilasters, a deep door bay, blank ends, cooling boxes along the foot
    const w = col(0xf1dfb4), d = col(0x2a2d2f); posts(3.62, .1, .3, .26, top, w); bar(.55, top - .06, .16, 1.3, col(0x4a4038), 1); bar(.1, zb, z0 + PL - zb, .24, col(0xbfb096)); if (!front) return;
    const slab = (s, l, o, t, a = zb, b = top) => { const p = at2(s, o); box(F, ...p, a, b, l, t, an, w); }, b = L / 10; slab(b * .5, b, .1, .3); slab(b * 9.5, b, .1, .3); slab(b * 4.2, 1.7, .6, 1.3); slab(b * 5.8, 1.7, .6, 1.3); slab(b * 5, 7.4, .6, 1.3, z0 + PL + 2.82 * FH);
    for (let f = 0; f < lv; f++) { const p = at2(b * 5 + 1.35, .1); box(F, ...p, z0 + PL + f * FH + (f ? 1 : 0), z0 + PL + f * FH + 2.2, .55, .14, an, d); } { const p = at2(b * 5 - .2, .09); box(F, ...p, z0 + PL, z0 + PL + 2.3, 1.5, .14, an, d); box(F, ...at2(b * 5, 1.2), z0 - .4, z0 + PL - .1, 3.4, 1.6, an, col(0xb8ad9b)); }
    for (const s of [1.5, 1.95, 2.5, 3.3, 6.5, 7, 7.6, 8.4]) { const p = at2(b * s, .42); box(F, ...p, z0 + .12, z0 + .85, .9, .34, an, col(0xe4e4de)); box(F, ...at2(b * s - .12, .6), z0 + .2, z0 + .78, .56, .03, an, col(0x55595a)); } },
  lab({ F, L, front, box, bar, at2, an, zb, z0, PL, FH, top, col }) { // grey foot, band between the floors, a porch with a balcony on it, an open corner upstairs
    const w = col(0xd3aa91), g = col(0x77797b); bar(.08, zb, z0 + PL + .55 - zb, .18, g); bar(.1, z0 + PL + FH - .3, .22, .3, w); bar(.3, top - .22, .3, .7, col(0x5a4a40), .5); if (!front) return;
    const f2 = z0 + PL + FH, cream = col(0xefe0c8), rail = (s, l, o, turn) => { for (const h of [.32, .62, .92]) box(F, ...at2(s, o), f2 + h, f2 + h + .06, turn ? .06 : l, turn ? l : .06, an, cream); };
    box(F, ...at2(L * .3, 1.1), f2 - .25, f2 + .02, 5, 2.4, an, w); for (const e of [-2.3, 2.3]) box(F, ...at2(L * .3 + e, 2.1), z0 - .5, f2 - .2, .3, .3, an, w); rail(L * .3, 5, 2.25); for (const e of [-2.46, 2.46]) rail(L * .3 + e, 2.2, 1.15, 1); box(F, ...at2(L * .3, .08), z0 + PL, z0 + PL + 2.3, 1.8, .14, an, cream); box(F, ...at2(L * .3, 1.1), z0 - .5, z0 + PL - .04, 5, 2.4, an, col(0xb8ad9b));
    box(F, ...at2(L - 2.8, .06), f2 + .05, top - .3, 5, .12, an, col(0x4b3a33)); for (const s of [L - 5.3, L - .3]) box(F, ...at2(s, .16), f2, top - .2, .34, .34, an, w); rail(L - 2.8, 5, .14); },
  mech({ bar, zb, z0, PL, col }) { bar(.08, zb, z0 + PL - zb, .16, col(0x2f5d4b)); },
  shop({ bar, posts, zb, z0, top, PL, col }) { posts(7.2, .14, .42, .28, top - .1, col(0xd6cdb8)); bar(.08, zb, z0 + PL - zb, .16, col(0x8d8676)); },
  abuja: abuja(3.62), abuja2: abuja(11.4) };

// ---------- roofs and whole parts of one building. kit: tools from main.js
const gable = (k, x0, x1, y0, y1, along, ze, h, rc, wall, edge = 0x6d4a36) => { // ridge along x or y, iron sheets, with closed ends
  const { quad, tri, buf, col } = k, R = buf('roof', (x0 + x1) / 2, (y0 + y1) / 2), F = buf('flat', (x0 + x1) / 2, (y0 + y1) / 2), X = along == 'x', o = .55, A = X ? [x0, x1, y0, y1] : [y0, y1, x0, x1], P = (u, v, z) => X ? [u, v, z] : [v, u, z];
  const [u0, u1, v0, v1] = A, m = (v0 + v1) / 2, l = u1 - u0 + 2 * o, s = Math.hypot(m - v0 + o, h) / 2, dz = h * o / (m - v0);
  for (const e of [v0 - o, v1 + o]) { quad(R, P(u0 - o, e, ze - dz), P(u1 + o, e, ze - dz), P(u1 + o, m, ze + h), P(u0 - o, m, ze + h), rc, [[0, 0], [l, 0], [l, s], [0, s]]); quad(F, P(u0 - o, e, ze - dz - .2), P(u1 + o, e, ze - dz - .2), P(u1 + o, e, ze - dz), P(u0 - o, e, ze - dz), col(edge)); }
  for (const u of [u0, u1]) tri(F, P(u, v0, ze), P(u, v1, ze), P(u, m, ze + h), [0, 0], [0, 0], [0, 0], wall); };
// a flat or leaning iron roof on thin posts: verandahs, covered walks. z at the two long edges
const shelter = (k, x0, x1, y0, y1, za, zb, rc, step = 3.6, sides = 3) => { // za: height along y0, zb: along y1
  const { quad, box, buf, col, hz, seg } = k, R = buf('roof', x0, y0), F = buf('flat', x0, y0), X = x1 - x0 > y1 - y0, l = x1 - x0, w = y1 - y0, st = col(0x24403b), e = col(0x23453f);
  quad(R, [x0, y0, za], [x1, y0, za], [x1, y1, zb], [x0, y1, zb], rc, X ? [[0, 0], [l, 0], [l, w / 2], [0, w / 2]] : [[0, 0], [0, l / 2], [w, l / 2], [w, 0]]);
  for (const [a, b, z, d] of [[[x0, y0], [x1, y0], za, za], [[x1, y0], [x1, y1], za, zb], [[x1, y1], [x0, y1], zb, zb], [[x0, y1], [x0, y0], zb, za]]) quad(F, [...a, z - .16], [...b, d - .16], [...b, d + .02], [...a, z + .02], e);
  const [L, n] = X ? [l, Math.max(1, Math.round(l / step))] : [w, Math.max(1, Math.round(w / step))];
  for (let i = 0; i <= n; i++) for (const s of [0, 1]) if (sides & (1 << s)) { const t = .15 + (L - .3) * i / n, x = X ? x0 + t : s ? x1 - .14 : x0 + .14, y = X ? s ? y1 - .14 : y0 + .14 : y0 + t, h = X ? s ? zb : za : za + (zb - za) * t / L; box(F, x, y, hz(x, y) - .3, h, .1, .1, 0, st); seg([x, y], [x + .01, y]); } };
const CREAM = 0xcdb592, RUST = 0xa98463, GREY = 0x97978d;
const shed = (k, x0, x1, y0, y1, h, lights) => { // one wide weathered roof, with clear sheets in the south slope that let light in
  const { col, top, buf, quad, box, F, z0 } = k, m = (y0 + y1) / 2, s = h / (m - y0), R = buf('flat', (x0 + x1) / 2, m), c = col(0xddd8c0); k.cap(F, [k.r], top - .1, col(0x8a8172)); gable(k, x0, x1, y0, y1, 'x', top, h, col(GREY), col(0xd9d2bf));
  for (const x of lights) { const a = m - 5.6, b = m - 2.4, Z = y => top + (y - y0) * s + .05; quad(R, [x - .45, a, Z(a)], [x + .45, a, Z(a)], [x + .45, b, Z(b)], [x - .45, b, Z(b)], c); }
  for (let x = x0 + 6; x < x1; x += 11.4) box(F, x, m, top + h - .05, top + h + .35, 1, .7, 0, col(0x7d7d74)); };
const door = (k, x, y, w, h, a, c = 0x5b6a66) => { const { F, box, col, z0 } = k; box(F, x, y, z0 - .3, z0 + h, w, .16, a, col(c)); for (let i = -2; i <= 2; i++) { const u = i * w / 5; box(F, x + Math.cos(a) * u, y + Math.sin(a) * u, z0, z0 + h - .1, .05, .22, a, col(0x47534f)); } };
// The New Annex and the hall of the same plan: a middle block with a bent front, two lower wings slanting back, and iron roofs that fall
// towards the wing tips. Corners of the outline, anticlockwise: 0 south tip, 1 to 5 the back, 6 north tip, 7 and 8 the short middle front.
const fan = k => {
  const { r, z0, PL, top, F, buf, quad, tri, box, col } = k, fl = z0 + PL, cream = col(0xefd386), pk = col(0xd98c6e), W = col(0xffffff), dk = col(0x4b3a30), rc = col(0xbfbcb0), R = buf('roof', ...r[7]), Z = [4.7, 6, 5.9, 5.9, 5.9, 6, 4.7, 6.1, 6.1].map(v => fl + v), m = [(r[7][0] + r[1][0]) / 2, (r[7][1] + r[1][1]) / 2], q = r.map((p, i) => { const d = Math.hypot(p[0] - m[0], p[1] - m[1]), t = 1 + .95 / d; return [m[0] + (p[0] - m[0]) * t, m[1] + (p[1] - m[1]) * t, Z[i] + .62]; });
  r.forEach((a, i) => { const j = (i + 1) % 9, c = r[j], e = q[i], f = q[j], L = Math.hypot(c[0] - a[0], c[1] - a[1]), n = Math.max(1, Math.round(L * 1.4)); quad(F, [...a, top - .05], [...c, top - .05], [...c, Z[j]], [...a, Z[i]], cream);
    quad(R, [e[0], e[1], Z[i] - .06], [f[0], f[1], Z[j] - .06], f, e, col(0xc6bfab), [[0, 0], [n, 0], [n, 1], [0, 1]]); quad(F, [...a, Z[i] - .06], [...c, Z[j] - .06], [f[0], f[1], Z[j] - .06], [e[0], e[1], Z[i] - .06], col(0x8d7c66));
    if (i < 6) return; const ux = (c[0] - a[0]) / L, uy = (c[1] - a[1]) / L, an = Math.atan2(uy, ux), at = (s, o) => [a[0] + ux * s + uy * o, a[1] + uy * s - ux * o], put = (s, o, za, zb, l, t, k) => box(F, ...at(s, o), za, zb, l, t, an, k);
    if (i != 7) { // a wing: four arches, door and window by turns
      for (let b = 0; b < 4; b++) quad(buf((b + (i == 8)) % 2 ? 'annex' : 'annexd', ...at(L * b / 4, 0)), [...at(L * b / 4, .06), fl], [...at(L * (b + 1) / 4, .06), fl], [...at(L * (b + 1) / 4, .06), fl + 3.3], [...at(L * b / 4, .06), fl + 3.3], W, [[0, 0], [1, 0], [1, 1], [0, 1]]);
      const u = i == 6 ? [3.62, 4.05] : [4.05, 3.62]; quad(F, [...at(0, .06), fl + 3.29], [...at(L, .06), fl + 3.29], [...at(L, .06), fl + u[1]], [...at(0, .06), fl + u[0]], pk); put(i == 6 ? .3 : L - .3, .08, k.zb, fl + 4.6, .6, .3, pk); return; }
    quad(F, [...at(0, .05), fl], [...at(L, .05), fl], [...at(L, .05), Z[8]], [...at(0, .05), Z[7]], cream); for (const s of [.25, L - .25]) put(s, .1, fl + 3, Z[7], .5, .3, pk);
    for (const s of [L * .22, L * .78]) { put(s, .1, fl, fl + 2.45, 1.9, .12, col(0x2a211c)); for (const e of [-.46, .46]) { put(s + e, .15, fl + .03, fl + 2.4, .86, .1, dk); put(s + e, .19, fl + 1.95, fl + 2.1, .6, .06, col(0x1a1411)); } }
    // the bent balcony band, deep at both ends and shallow where the signboard hangs
    const S = 9, w = L + 1.4, shape = t => { const v = Math.abs(t * 2 - 1); return [t * w - .7, .75 + v * 1.15, fl + 3.3 - v * .14, fl + 4.12 + v * .72]; };
    for (let s = 0; s < S; s++) { const [a0, o0, l0, h0] = shape(s / S), [a1, o1, l1, h1] = shape((s + 1) / S); quad(F, [...at(a0, o0), l0], [...at(a1, o1), l1], [...at(a1, o1), h1], [...at(a0, o0), h0], pk); quad(F, [...at(a0, 0), l0], [...at(a1, 0), l1], [...at(a1, o1), l1], [...at(a0, o0), l0], col(0xb98672)); quad(F, [...at(a0, 0), h0], [...at(a1, 0), h1], [...at(a1, o1), h1], [...at(a0, o0), h0], col(0xd9a38b)); } for (const t of [0, 1]) { const [s, o, l, h] = shape(t); quad(F, [...at(s, 0), l], [...at(s, o), l], [...at(s, o), h], [...at(s, 0), h], pk); }
    // long window over it: louvres in a grid
    const ww = Math.min(5.6, L * .56), x0 = (L - ww) / 2, z = fl + 4.35; put(L / 2, .09, z - .08, z + 1.42, ww + .16, .08, col(0x6a6357)); quad(buf('annex', ...at(L / 2, 0)), [...at(x0, .16), z], [...at(x0 + ww, .16), z], [...at(x0 + ww, .16), z + 1.34], [...at(x0, .16), z + 1.34], W, [[128 / 512, 1 - 354 / 512], [390 / 512, 1 - 354 / 512], [390 / 512, 1 - 158 / 512], [128 / 512, 1 - 158 / 512]]);
    for (let n = 1; n < 9; n++) put(x0 + ww * n / 9, .19, z, z + 1.34, .05, .05, col(0xb9b2a2)); for (let n = 1; n < 4; n++) put(L / 2, .19, z + n * .335, z + n * .335 + .04, ww, .05, col(0xb9b2a2)); });
  // roof: the two wings fall outwards, the middle strip stands a little higher
  const up = i => [q[i][0], q[i][1], q[i][2] + .4], T = (a, b, c, d) => { const l = Math.hypot(b[0] - a[0], b[1] - a[1]), h = Math.hypot(d[0] - a[0], d[1] - a[1]) / 2; quad(R, a, b, c, d, rc, [[0, 0], [l, 0], [l, h], [0, h]]); }; T(up(7), up(8), up(1), up(5)); tri(R, q[7], q[5], q[6], [0, 0], [14, 0], [9, 5], rc); tri(R, q[8], q[0], q[1], [0, 0], [14, 0], [9, 5], rc); T(q[5], q[1], q[2], q[4]); tri(R, q[2], q[3], q[4], [0, 0], [4, 0], [2, 2], rc);
  for (const [a, b] of [[7, 8], [8, 1], [1, 5], [5, 7]]) quad(F, q[a], q[b], up(b), up(a), col(0xb5ad99)); };
const own = {
  B0489(k) { const { col, top } = k; shed(k, 194.3, 287, 297.8, 320.7, 3.1, [205.6, 219.7, 228, 242.7, 247.2, 250.9, 256.1, 259.8, 266.5, 271, 279, 282.8]);
    shelter(k, 272.4, 287.3, 292.9, 297.8, top - 1, top - .35, col(0x6f6a5e)); shelter(k, 245.8, 255, 291.9, 297.8, top - 1.1, top - .35, col(0x8b8d80)); shelter(k, 202.6, 208.4, 320.7, 326.8, top - .35, top - 1, col(0x8b8d80)); for (const x of [214, 262]) door(k, x, 320.8, 4, 3, 0); door(k, 230, 297.7, 4, 3, 0); door(k, 287.1, 309, 4.4, 3.2, PI / 2); },
  B0490(k) { // both halves share one roof, higher than the walls: green iron sheets close the gap. A passage runs through under it
    const { col, top, buf, quad, box, F, z0, zb, hz } = k, t = top + 1.75, g = col(0x6f9c8d), W = [195, 288, 360.5, 384.5], c4 = [[W[0], W[2]], [W[1], W[2]], [W[1], W[3]], [W[0], W[3]]], red = col(0x9e3a34), dk = col(0x2b2622);
    c4.forEach((a, i) => { const c = c4[(i + 1) % 4], ux = Math.sign(c[0] - a[0]), uy = Math.sign(c[1] - a[1]), l = Math.hypot(c[0] - a[0], c[1] - a[1]), A = [a[0] + uy * .28 - ux * .28, a[1] - ux * .28 - uy * .28], C = [c[0] + uy * .28 + ux * .28, c[1] - ux * .28 + uy * .28]; quad(buf('roof', ...a), [...A, top - .5], [...C, top - .5], [...C, t], [...A, t], g, [[0, 0], [l * 1.1, 0], [l * 1.1, 1], [0, 1]]); });
    k.cap(F, [c4], top - .45, col(0x8a8172)); gable(k, 195, 288, 360.5, 384.5, 'x', t, 2.6, col(GREY), g);
    const floor = z0 + .3; box(F, 256, 372.5, zb, floor, 4.8, 25, 0, col(0xb8a48e)); for (const y of [361.4, 366, 370.6, 375.2, 379.8, 384]) box(F, 256, y, top - .8, top - .46, 4.8, .3, 0, col(0xd9d2c0)); // floor and beams of the passage
    const roll = (x, y, w, s) => { box(F, x, y, z0 - .2, z0 + 3, w, .14, 0, red); for (let z = z0 + .2; z < z0 + 2.95; z += .26) box(F, x, y + s * .08, z, z + .04, w, .05, 0, col(0x7d2a26)); box(F, x, y, z0 + 3, z0 + 3.4, w + .2, .16, 0, dk); }; // red roller doors
    for (const x of [205, 222.4, 241.4, 270.4, 283]) roll(x, 360.36, 4.6, -1); for (const x of [212, 268, 280]) roll(x, 384.62, 4.4, 1); box(F, 249, 360.4, z0 + 1, z0 + 2.1, 5, .1, 0, dk); for (let i = 0; i < 5; i++) box(F, 249, 360.33, z0 + 1.12 + i * .2, z0 + 1.2 + i * .2, 4.9, .05, 0, col(0x6b5a4a));
    box(F, 249.2, 359.7, z0 - .4, z0 + .28, 9, 1.4, 0, col(0xb09478)); box(F, 256, 359.6, z0 - .4, z0 + .28, 4.8, 1.8, 0, col(0xb09478)); box(F, 276, 359.6, z0, z0 + 1.7, 2.4, 1.1, 0, col(0x8c8f7e));
    shelter(k, 211.6, 225, 350.8, 360.5, top - .9, top - .6, col(0x9da394)); const e = hz(256, 420); shelter(k, 254.4, 257.6, 384.7, 421, top - .8, e + 2.9, col(0xb9b39c), 4); }, // the covered walk that goes on to the north
  B1335() {}, // its roof is drawn with B0490
  B0431(k) { const { col, top, cap, F, r } = k, c = col(0x9b7a68), w = col(0xf0dda6), f = 0xcdbfa2; cap(F, [r], top - .1, col(0x8a8172)); gable(k, 198.5, 228, 405.5, 425.1, 'x', top, 1.5, c, w, f); gable(k, 198.5, 210.2, 424, 441, 'y', top - .02, 1, c, w, f); },
  B0491(k) { const { col, top, cap, F, r } = k, c = col(0xaaa68e), w = col(0xe9e6da); cap(F, [r], top - .1, col(0x8a8172)); gable(k, 238.9, 249.6, 327.9, 355.2, 'y', top, 1.7, c, w); gable(k, 263.8, 275.1, 327.9, 355.2, 'y', top, 1.8, c, w); gable(k, 246, 267, 334.6, 343, 'x', top - .02, 1.35, c, w);
    shelter(k, 254.6, 258.6, 343, 351.7, top - .5, top - .7, col(0xb9b39c)); shelter(k, 254.6, 258.6, 320.7, 334.6, top - .7, top - .5, col(0xb9b39c)); },
  B0544(k) {
    const { z0, top, zb, F, box, quad, buf, col, cap, r } = k, rust = col(RUST), cream = col(CREAM), wh = col(0xe9e6da);
    cap(F, [r], top - .1, col(0x8a8172)); gable(k, 200.7, 246.4, 262.6, 273.3, 'x', top, 1.9, rust, wh, 0x2f5346); // the long wing
    // the hall is taller, with a green lattice in the gable
    const t = top + 1.05, H = [245.9, 256.1, 260.9, 276.6], c4 = [[H[0], H[2]], [H[1], H[2]], [H[1], H[3]], [H[0], H[3]]]; c4.forEach((a, i) => { const c = c4[(i + 1) % 4]; quad(F, [...a, top - .05], [...c, top - .05], [...c, t], [...a, t], wh); });
    gable(k, ...H, 'y', t, 1.95, cream, wh);
    { const L = buf('lattice', 251, 261), m = 251, y = H[2] - .07, q = [[-3.7, -.35], [3.7, -.35], [3.7, .42], [1.5, 1.24], [-1.5, 1.24], [-3.7, .42]].map(([u, v]) => [m + u, y, t + v, u * .55, v * .55]), g = col(0x4f8a72); for (let i = 1; i < 5; i++) k.tri(L, ...[q[0], q[i], q[i + 1]].map(p => p.slice(0, 3)), ...[q[0], q[i], q[i + 1]].map(p => p.slice(3)), g);
      for (let i = 0; i < 6; i++) { const a = q[i], c = q[(i + 1) % 6]; quad(F, [a[0], y - .06, a[2] - .09], [c[0], y - .06, c[2] - .09], [c[0], y - .06, c[2] + .09], [a[0], y - .06, a[2] + .09], col(0xf4f2ea)); } }
    // the wings on the east side
    gable(k, 254, 283.5, 264.6, 277.9, 'x', top, 2.2, cream, wh); gable(k, 256.1, 264.9, 255, 268, 'y', top - .02, 1.6, cream, wh); gable(k, 256.1, 265.9, 276, 291.5, 'y', top - .02, 1.75, cream, wh); gable(k, 281.9, 286.4, 259.9, 280.9, 'y', top - .02, .85, cream, wh);
    shelter(k, 254.2, 258.2, 291.4, 297.8, top - .7, top - .5, col(0xb9b39c)); // covered walk to the workshop behind
    // verandah: a second, lower roof on thin iron posts, with a raised floor, and a white porch before the hall
    shelter(k, 200.1, 243.2, 259.7, 262.6, top - .98, top - .3, col(0x9a7458), 3.6, 1); box(F, 221.7, 261.2, zb, z0 + .07, 43.4, 2.8, 0, col(0xb3a894)); for (const h of [.62, 1.12]) box(F, 221.7, 259.86, z0 + h, z0 + h + .06, 42.9, .05, 0, col(0x24403b));
    shelter(k, 243.3, 254.6, 256.7, 260.9, top - .85, top - .35, col(0xdcdad0), 3.6, 1); box(F, 249, 259, zb, z0 + .07, 11.2, 3.8, 0, col(0xb3a894)); },
  B0551(k) { fan(k); }, B0615(k) { fan(k); },
  B0549(k) { // the wall goes up a metre over the windows; ridge roof with cut corners, a lower room at the east end, a canopy at the west end
    const { r, buf, tri, quad, box, F, col, top, zb, z0, ringSeg } = k, R = buf('roof', 309, 195), pk = col(0xd9937a), rc = col(0xbdb299), t = top + 1.1, A = [303.4, 196, t + 1.9], B = [315.6, 196, t + 1.9], q = r.map(p => [309.4 + (p[0] - 309.4) * 1.06, 195.4 + (p[1] - 195.4) * 1.07, t - .1]);
    r.forEach((a, i) => { const j = (i + 1) % 8, c = r[j], e = q[i], f = q[j], l = Math.hypot(f[0] - e[0], f[1] - e[1]); quad(F, [...a, top - .1], [...c, top - .1], [...c, t], [...a, t], pk); quad(F, [e[0], e[1], t - .42], [f[0], f[1], t - .42], f, e, col(0xcabfa8)); quad(F, [...a, t - .42], [...c, t - .42], [f[0], f[1], t - .42], [e[0], e[1], t - .42], col(0x8b7763));
      if (i % 4 == 0) quad(R, e, f, i ? A : B, i ? B : A, rc, [[0, 0], [l, 0], [l * .88, 5], [l * .12, 5]]); else tri(R, e, f, i < 4 ? B : A, [0, 0], [l, 0], [l / 2, 5], rc); });
    const P = box(F, 323.7, 194.8, zb, top - .5, 5.4, 10.2, 0, pk); ringSeg(P); box(F, 323.9, 194.8, top - .5, top - .3, 6.2, 10.9, 0, rc); box(F, 326.45, 194.8, z0, z0 + 2.2, .08, 1.2, 0, col(0x4b3a30));
    shelter(k, 293.9, 297.5, 189.4, 201, top - .75, top - .75, col(0xbfb8a6), 3.8, 3); box(F, 295.8, 195.4, zb, z0 + .3, 3.4, 12, 0, col(0xb8ad9b)); for (const y of [191.8, 199]) { box(F, 297.56, y, z0 + .3, z0 + 2.75, .12, 1.8, 0, col(0x4b3a30)); box(F, 297.5, y, z0 + .3, z0 + 2.7, .06, .05, 0, col(0x1b1512)); } },
  B0548(k) { // the shelter in front of the New Annex: dark red posts, a low yellow and brown wall to sit on with two ways in, a round seat in the middle
    const { r, buf, tri, quad, box, F, col, z0, zb, seg } = k, R = buf('roof', 286.7, 232.2), c = [286.7, 232.2], at = (i, m, z) => [c[0] + (r[i % 8][0] - c[0]) * m, c[1] + (r[i % 8][1] - c[1]) * m, z], post = col(0x5a2b22), rc = col(0xcfbf9f), e = z0 + 2.62, m = z0 + .16; k.cap(F, [r], m, col(0xb98a66));
    for (let i = 0; i < 8; i++) { const a = r[i], b = r[(i + 1) % 8], l = Math.hypot(a[0] - b[0], a[1] - b[1]), an = Math.atan2(b[1] - a[1], b[0] - a[0]), x = (a[0] + b[0]) / 2, y = (a[1] + b[1]) / 2, A = at(i, 1.3, e), B = at(i + 1, 1.3, e), top = [...c, e + 1.95]; tri(R, A, B, top, [0, 0], [3.4, 0], [1.7, 3], rc); quad(F, [A[0], A[1], e - .24], [B[0], B[1], e - .24], B, A, col(0x9d8a6c)); quad(F, at(i, 1.02, e - .08), at(i + 1, 1.02, e - .08), at(i + 1, 1.3, e - .24), at(i, 1.3, e - .24), col(0x5f4c3c));
      box(F, ...a, zb, e + .1, .1, .1, an, post); box(F, x, y, e - .1, e + .02, l, .08, an, post); if (i == 2 || i == 5) continue; box(F, x, y, zb, z0 + .62, l, .26, an, col(0x6d3f31)); box(F, x, y, z0 + .62, z0 + .98, l, .27, an, col(0xe7c86e)); box(F, x, y, z0 + .98, z0 + 1.06, l + .1, .42, an, col(0xc9b48c)); seg(a, b, null, z0 + 1.06 - k.hz(x, y)); }
    for (let i = 0; i < 8; i++) { const a = at(i, .36, m), b = at(i + 1, .36, m); quad(F, a, b, [b[0], b[1], z0 + .62], [a[0], a[1], z0 + .62], col(0xb7a284)); seg(a.slice(0, 2), b.slice(0, 2), null, .7); } k.cap(F, [r.map((p, i) => at(i, .38, 0).slice(0, 2))], z0 + .64, col(0xc4b08f)); },
  B0496(k) { // flat roof with a sunk gap in the middle and two tank rooms
    const { top, F, cap, r, box, col, quad } = k, e = col(0x9c9485), q = col(0x81796c); cap(F, [r], top, col(0xb0a68f)); box(F, 460.2, 323.4, top - .02, top + .05, 3.1, 12.4, 0, col(0x3b3a35));
    for (const [x, y, l, w, h] of [[438, 329, 5.4, 6.4, 2.6], [485.6, 322.6, 5, 7.6, 2.8]]) { box(F, x, y, top, top + h, l, w, 0, e); box(F, x, y, top + h, top + h + .2, l + .7, w + .7, 0, q); } },
  B0497(k) { const { top, F, cap, r, box, col } = k, e = col(0x9c9485), q = col(0x81796c); cap(F, [r], top, col(0xc9bda2)); box(F, 481.4, 281, top, top + 2.7, 5, 6.4, 0, e); box(F, 481.4, 281, top + 2.7, top + 2.9, 5.7, 7.1, 0, q); for (const y of [288, 299]) box(F, 484.4, y, top, top + 1.1, 1.6, 1.6, 0, col(0x24262a)); },
  B1331(k) { // flat grey roof with a low edge round every well
    const { top, F, cap, r, o, box, col } = k, e = col(0x9c9485); cap(F, [r, ...o.h], top, col(0x8f897c)); for (const h of o.h) cap(F, [h], k.z0 + .05, col(0x2c2a26)); for (const h of o.h) { const [a, , c] = h, x = (a[0] + c[0]) / 2, y = (a[1] + c[1]) / 2, l = c[0] - a[0], w = c[1] - a[1]; for (const s of [-1, 1]) { box(F, x + s * (l / 2 + .1), y, top - .1, top + .5, .2, w + .4, 0, e); box(F, x, y + s * (w / 2 + .1), top - .1, top + .5, l, .2, 0, e); } } for (const y of [271.6, 315.8]) box(F, 495.3, y, top - .1, top + .85, 11.2, .24, 0, e); },
  B0555(k) { // two long shallow roofs with a slot of shade between them, and a lower porch at each end
    const { top, F, cap, r, buf, quad, box, col } = k; cap(F, [r], top - .1, col(0x55534b)); const lean = (x0, x1, za, zb, c) => { const R = buf('roof', x0, 270), a = 234.4, b = 312.1, l = b - a, w = (x1 - x0) / 2; quad(R, [x0, a, za], [x1, a, zb], [x1, b, zb], [x0, b, za], c, [[0, 0], [0, w], [l, w], [l, 0]]); for (const y of [a, b]) quad(F, [x0, y, top - .1], [x1, y, top - .1], [x1, y, zb], [x0, y, za], col(0x9c9485)); for (const [x, z] of [[x0, za], [x1, zb]]) quad(F, [x, a, top - .1], [x, b, top - .1], [x, b, z], [x, a, z], col(0x9c9485)); };
    lean(500.6, 517.2, top + 1.2, top + 2.6, col(0xa3a294)); lean(519.8, 539.5, top + 2.4, top + 1.2, col(0xcdbd9d)); cap(F, [[[508.5, 311.5], [527, 311.5], [527, 316], [508.5, 316]]], top + 1.25, col(0xd8ccb2)); cap(F, [[[513.2, 230.7], [527, 230.7], [527, 235], [513.2, 235]]], top + 1.25, col(0xd8ccb2)); for (const [x, y] of [[507, 296], [521.8, 306], [507, 254], [521.4, 249]]) box(F, x, y, top + 1.6, top + 3.1, 1.8, 2.4, 0, col(0x77746a)); } };
const extra = {
  // the tall plain tower on the south-east corner, with a slanting top and narrow windows, and the way under the south side
  B0543(k) { const { F, box, quad, col, buf, z0, zb, top, PL, FH } = k, or = col(0xdb9b52), x0 = 242, x1 = 252.4, y0 = 208.2, y1 = 218.6, lo = top + 1.5, hi = top + 3.7, dk = col(0x1c2427), wh = col(0xe9dfc8);
    const P = [[x0, y0, lo], [x1, y0, lo], [x1, y1, hi], [x0, y1, hi]]; for (let i = 0; i < 4; i++) { const a = P[i], b = P[(i + 1) % 4]; quad(F, [a[0], a[1], zb], [b[0], b[1], zb], [b[0], b[1], b[2]], [a[0], a[1], a[2]], or); quad(F, [a[0], a[1], a[2] - .16], [b[0], b[1], b[2] - .16], [b[0], b[1], b[2] + .1], [a[0], a[1], a[2] + .1], col(0x6f675b)); } quad(F, ...P, col(0x9ba0a4));
    for (let f = 0; f < 4; f++) { const z = z0 + PL + f * FH + .9; box(F, x1 - .85, y1 + .02, z - .08, z + 1.78, .86, .1, 0, wh); box(F, x1 - .85, y1 + .05, z, z + 1.7, .7, .08, 0, dk); box(F, x1 + .02, y0 + 1.6, z + .5, z + 1.6, .1, 1.1, 0, wh); box(F, x1 + .05, y0 + 1.6, z + .58, z + 1.52, .08, .94, 0, dk); if (f && f < 4) box(F, x1 + .3, y0 + 1.6, z - .35, z + .25, .5, .9, 0, col(0xc4c8c7)); }
    // the sheets meet round the north-east corner
    const c = [250.4, 223.9], oc = col(0xd9a562), R = buf('roof', ...c); for (let f = 1; f < 3; f++) { const h = z0 + PL + f * FH, a = [...c, h + 1.12], b = [c[0] + 1.95, c[1], h + .15], d = [c[0] + 1.95, c[1] + 1.95, h + .15], e = [c[0], c[1] + 1.95, h + .15]; k.tri(R, a, b, d, [0, 1], [0, 0], [3, 0], oc); k.tri(R, a, d, e, [0, 1], [0, 0], [3, 0], oc); box(F, c[0] + 1, c[1] + 1, h - .12, h - .02, 1.9, 1.9, 0, col(0xefe6cb)); } box(F, c[0] + .38, c[1] + .38, top - .35, top + 1.35, .82, .82, 0, col(0xe4dabd));
    shelter(k, 200, 241.8, 204, 208.6, z0 + 2.9, z0 + 3.2, col(0xcfc09f), 3.6, 1); box(F, 201, 216, top - .1, top + 2.3, 2, 6.6, 0, col(0xe4dabd)); for (const [x, w] of [[228.2, .3]]) box(F, x, 216, top, top + .9, w, 15, 0, col(0xefe6cb)); } };

// ---------- yards: hedges, walls, signs, tanks, masts
function yards({ buf, box, quad, cap, col, hz, hedge, sign, seg, ringSeg, plane, by, stands }) {
  const cyl = (F, x, y, r, a, b, k, n = 12) => { const q = Array.from({ length: n }, (_, i) => [x + Math.cos(i * 2 * PI / n) * r, y + Math.sin(i * 2 * PI / n) * r]); q.forEach((p, i) => { const d = q[(i + 1) % n]; quad(F, [...p, a], [...d, a], [...d, b], [...p, b], k); }); cap(F, [q], b, k); return q; };
  // block wall with pillars and a cap, following the slope. gaps: where the gates are, in metres from the start
  const wall = (a, b, h = 2, k = 0xb9b0a0, gaps = []) => { const L = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.round(L / 3.6), an = Math.atan2(b[1] - a[1], b[0] - a[0]), at = t => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]; let run = null; const end = p => { if (run) seg(run, p); run = null; };
    for (let i = 0; i <= n; i++) { const p = at(i / n), F = buf('flat', ...p); if (i < n && !gaps.some(g => (i + .5) / n * L > g[0] && (i + .5) / n * L < g[1])) { const m = at((i + .5) / n), z = hz(...m); run = run || p; box(F, ...m, z - .8, z + h, L / n, .18, an, col(k)); box(F, ...m, z + h, z + h + .1, L / n, .3, an, col(0x8f887a)); } else end(p); box(F, ...p, hz(...p) - .8, hz(...p) + h + .25, .34, .34, an, col(0xa39b8c)); } end(b); };
  { // Mechanical Engineering: clipped hedges round the red yard, red and white radio mast and a satellite dish, all in the photo
    const F = buf('flat', 230, 260), z = hz(224, 258), red = col(0xb5342a), wh = col(0xf2f1ec);
    for (const [a, b] of [[199.6, 207.6], [212, 227.6], [231, 243], [248.4, 252.6]]) hedge([a, 251.1], [b, 251.1], 1.25, 1.2, 0xb4bda6); hedge([199.6, 251.8], [199.6, 258.6], 1.1, 1); hedge([228.4, 251.8], [228.4, 257.4], 1.1, 1); hedge([266.4, 252.8], [274, 253.8], 1, 1.1); hedge([274, 253.8], [283.4, 258.4], 1, 1.1);
    for (let i = 0; i < 9; i++) for (const [u, v] of [[-.22, -.13], [.22, -.13], [0, .25]]) box(F, 224 + u, 258.4 + v, z + i * 1.9 - .3, z + i * 1.9 + 1.9, .06, .06, 0, i % 2 ? wh : red); for (let i = 0; i < 30; i++) box(F, 224, 258.35 + (i % 2 ? .1 : -.1), z + i * .57, z + i * .57 + .05, .44, .05, 0, i / 3.34 % 2 < 1 ? red : wh); seg([223.8, 258.3], [224.2, 258.5]);
    cyl(F, 232, 257.6, .07, z - .3, z + 1.5, col(0x8b9092)); const n = 16, c = [232, 257.4, z + 1.9]; for (let j = 0; j < 2; j++) for (let i = 0; i < n; i++) { const f = (i, j) => { const a = i * 2 * PI / n, r = [0, .62, 1.05][j], d = [0, .12, .34][j], u = Math.cos(a) * r, w = Math.sin(a) * r; return [c[0] + u, c[1] - d * .8 - w * .5, c[2] + w * .86 + d * .3]; }; quad(F, f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1), wh); }
    const T = by('B0544').top; plane(sign('MECHANICAL  ENGINEERING  DEPT', 5.6, .62, '#f1efe6', '#26352e'), 5.6, .62, 214.5, 259.58, T - 1.05, 0); }
  { // Civil Engineering, Faculty of Engineering: fuel tank and generator in a wire yard below the tower, mast on the roof
    const x = 257.6, y = 222.4, z = hz(x, y), F = buf('flat', x, y), g = col(0x9fb0b8), T = by('B0543').top; for (let i = 0; i < 12; i++) { const f = i => [Math.cos(i * PI / 6) * .95, Math.sin(i * PI / 6) * .95], a = f(i), b = f(i + 1); quad(F, [x - 1.9, y + a[0], z + 1.5 + a[1]], [x + 1.9, y + a[0], z + 1.5 + a[1]], [x + 1.9, y + b[0], z + 1.5 + b[1]], [x - 1.9, y + b[0], z + 1.5 + b[1]], g); for (const e of [-1.9, 1.9]) k3(F, quad, [x + e, y, z + 1.5], [x + e, y + a[0], z + 1.5 + a[1]], [x + e, y + b[0], z + 1.5 + b[1]], g); }
    for (const e of [-1.2, 1.2]) box(F, x + e, y, z - .3, z + .7, .3, 1.5, 0, col(0x8d8778)); box(F, x, y - 4.2, z - .3, z + 1.9, 4.2, 1.7, 0, col(0xd9d8d0)); box(F, x + 1.2, y - 3.33, z + .3, z + 1.5, 1.2, .04, 0, col(0x4a4f52)); ringSeg([[x - 2.6, y - 5.6], [x + 2.8, y - 5.6], [x + 2.8, y + 1.6], [x - 2.6, y + 1.6]]);
    for (let v = -5.6; v <= 1.7; v += 1.8) for (const u of [-2.6, 2.8]) box(F, x + u, y + v, z - .5, z + 1.9, .09, .09, 0, col(0xb9bdbb)); for (const h of [.4, 1.1, 1.85]) { for (const u of [-2.6, 2.8]) box(F, x + u, y - 2, z + h, z + h + .03, .03, 7.2, 0, col(0xb9bdbb)); for (const v of [-5.6, 1.6]) box(F, x + .1, y + v, z + h, z + h + .03, 5.4, .03, 0, col(0xb9bdbb)); }
    const M = buf('flat', 222, 214); for (let i = 0; i < 7; i++) for (const e of [-.18, .18]) box(M, 222 + e, 214, T + i * 1.7, T + i * 1.7 + 1.7, .06, .06, 0, col(i % 2 ? 0xf2f1ec : 0xb5342a)); for (let i = 0; i < 20; i++) box(M, 222, 214, T + i * .58, T + i * .58 + .05, .4, .05, 0, col(0x9a9c9a));
    hedge([204, 230.6], [224, 230.6], .95, 1.2, 0xffe9a0); hedge([229, 230.6], [246, 230.6], .95, 1.2, 0xffe9a0); }
  for (const id of ['B0551', 'B0615']) { // the long flight of steps along the bent front of the lecture halls. It can be climbed
    const o = by(id), w = [6, 7, 8, 0].map(i => o.r[i]), fl = o.top - 3.45, n = w.slice(1).map((c, i) => { const a = w[i], l = Math.hypot(c[0] - a[0], c[1] - a[1]); return [(c[1] - a[1]) / l, -(c[0] - a[0]) / l]; }), out = d => w.map((p, i) => { const a = n[Math.max(0, i - 1)], b = n[Math.min(2, i)], x = a[0] + b[0], y = a[1] + b[1], s = 2 / (x * x + y * y); return [p[0] + x * s * d, p[1] + y * s * d]; });
    const lo = Math.min(...out(3.6).map(p => hz(...p))), N = Math.max(4, Math.min(9, Math.round((fl - lo) / .16))), h = (fl - lo) / N, F = buf('flat', ...w[1]), P = 1.7, D = .38, A = out(P + N * D), B = out(P);
    for (let s = 0; s < N; s++) { const a = out(P + (N - s) * D), b = out(P + (N - s - 1) * D), z = lo + h * (s + 1), dip = s ? z - h : lo - .8; for (let i = 0; i < 3; i++) { quad(F, [...a[i], dip], [...a[i + 1], dip], [...a[i + 1], z], [...a[i], z], col(0x9a8a74)); quad(F, [...a[i], z], [...a[i + 1], z], [...b[i + 1], z], [...b[i], z], col(s % 2 ? 0xbcab91 : 0xc6b69c)); } for (const i of [0, 3]) quad(F, [...a[i], lo - .8], [...b[i], lo - .8], [...b[i], z], [...a[i], z], col(0xa8977f)); }
    for (let i = 0; i < 3; i++) quad(F, [...B[i], fl], [...B[i + 1], fl], [...w[i + 1], fl], [...w[i], fl], col(0xcbbca3)); for (const i of [0, 3]) quad(F, [...B[i], lo - .8], [...w[i], lo - .8], [...w[i], fl], [...B[i], fl], col(0xa8977f));
    stands.push({ a: A, b: B, k: N, z: lo, h0: h, dh: h }, { a: B, b: w, k: 1, z: fl, h0: 0, dh: 0 });
    if (id == 'B0551') { const c = [(w[1][0] + w[2][0]) / 2, (w[1][1] + w[2][1]) / 2], v = n[1], a = Math.atan2(v[0], -v[1]), at = (d, s = 0) => [c[0] + v[0] * d, c[1] + v[1] * d]; box(F, ...at(1.24), fl + 3.26, fl + 4.42, 4.1, .1, Math.atan2(v[0], -v[1]), col(0xf4f2ea)); plane(sign('FACULTY OF ENGINEERING', 3.9, .42, '#f4f2ea', '#1f6b3f'), 3.9, .42, ...at(1.31), fl + 4.16, a); plane(sign('NEW ANNEX LECTURE HALL', 3.9, .6, '#f4f2ea', '#c4322a'), 3.9, .6, ...at(1.31), fl + 3.62, a); } }
  { // name boards of Electrical and Electronic Engineering, as in their photos
    const e = by('B0490'), z = e.top - 3.9, F = buf('flat', 262, 360); plane(sign('ELECTRICAL ENGINEERING DEPARTMENT', 3.8, .6, '#efece2', '#26282c'), 3.8, .6, 262.4, 360.2, z + 2.2, 0); plane(sign('HIGH VOLTAGE LABORATORY', 3.4, .5, '#efece2', '#26282c'), 3.4, .5, 241.4, 360.05, z + 3.55, 0);
    const o = by('B0431'), y = o.top - 6.6 - .15; box(F, 218.6, 405.36, y + 1.75, y + 2.75, 4.1, .08, 0, col(0x1b1b1d)); plane(sign('DEPT. OF ELECTRONIC ENGINEERING', 3.9, .8, '#1b1b1d', '#f1efe8'), 3.9, .8, 218.6, 405.3, y + 2.25, 0); }
  { // Biomedical Engineering: a kerbed bed of small bushes between the walk and the paved yard, and the board of the laboratory on a brown wall
    const F = buf('flat', 372, 398), an = Math.atan2(-3.8, 36.9), at = (s, d) => [355.7 + Math.cos(an) * s + Math.sin(an) * d, 406.1 + Math.sin(an) * s - Math.cos(an) * d];
    for (const d of [4.2, 5.9]) for (let s = 4; s < 34; s += 1) { const p = at(s, d), z = hz(...p); box(F, ...p, z - .3, z + .2, .98, .16, an, col(s % 2 ? 0x2a2a28 : 0xe9e7df)); }
    const p = at(1, 7.4), z = hz(...p); box(F, ...p, z - .4, z + .95, 4.2, .45, an, col(0x6b4a39)); box(F, ...at(1, 7.42), z + .95, z + 2.3, 3.9, .12, an, col(0x3a2a22)); plane(sign('ENGINEERING LABORATORY', 3.7, 1.2, '#f3f1e8', '#1f6b3f'), 3.7, 1.2, ...at(1, 7.5), z + 1.62, an); ringSeg([[-1.2, 7.1], [3.2, 7.1], [3.2, 7.8], [-1.2, 7.8]].map(q => at(...q)));
    // the water tower beside the laboratory, in its photo
    const t = [398.4, 427], G = buf('flat', ...t), g = hz(...t), st = col(0x8d9296); for (const [u, v] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) box(G, t[0] + u, t[1] + v, g - .3, g + 6.4, .12, .12, 0, st); for (let i = 1; i < 5; i++) for (const e of [-1, 1]) { box(G, t[0], t[1] + e, g + i * 1.5, g + i * 1.5 + .08, 2, .08, 0, st); box(G, t[0] + e, t[1], g + i * 1.5, g + i * 1.5 + .08, .08, 2, 0, st); } box(G, ...t, g + 6.4, g + 6.5, 3, 2.6, 0, st); for (const e of [-.72, .72]) cyl(G, t[0] + e, t[1], .66, g + 6.5, g + 8, col(0x23272b)); ringSeg([[-1.1, -1.1], [1.1, -1.1], [1.1, 1.1], [-1.1, 1.1]].map(q => [t[0] + q[0], t[1] + q[1]])); }
  { // Abuja building: low concrete seats between the paved strip and the lawn, blocks along the walk, low wire fence by the earth road
    const e = col(0xa39b8c), q = col(0x81796c); for (let x = 437; x < 474; x += 4.6) { const z = hz(x, 307.9), F = buf('flat', x, 308); box(F, x, 307.9, z - .3, z + .42, 2.4, .5, 0, q); box(F, x, 307.9, z + .42, z + .54, 2.7, .7, 0, e); seg([x - 1.3, 307.9], [x + 1.3, 307.9], null, .54); }
    for (const y of [262, 268, 274]) { const z = hz(465.4, y), F = buf('flat', 465, y); box(F, 465.4, y, z - .3, z + .42, .5, 2.2, 0, q); box(F, 465.4, y, z + .42, z + .54, .7, 2.5, 0, e); seg([465.4, y - 1.2], [465.4, y + 1.2], null, .54); }
    for (const [a, b] of [[287, 305], [311, 336]]) { const F = buf('flat', 420, a), w = col(0x8d9490); for (let y = a; y < b; y += 3) { const z = hz(420.6, y); box(F, 420.6, y, z - .3, z + 1.1, .08, .08, 0, w); if (y + 3 <= b) for (const h of [.4, .72, 1.04]) box(F, 420.6, y + 1.5, z + h, z + h + .03, .03, 3, 0, w); } seg([420.6, a], [420.6, b], null, 1.1); }
    // walled compounds east of it: the wall lines are clear in the picture, their height is not
    wall([547.6, 232], [547.6, 345.6]); wall([547.6, 345.6], [647.8, 345.6], 2, 0xb9b0a0, [[52, 60]]); wall([647.8, 345.6], [647.8, 273.6]); wall([647.8, 273.6], [547.6, 273.6]); }
}
const k3 = (F, quad, a, b, c, k) => quad(F, a, b, c, c, k);
// lawns, earth and paving: outline, height over the ground, kind (see lay in main.js)
const ground = [
  [[[198, 391], [230, 391], [230, 405.4], [198, 405.4]], .06, 'dirt'], [[[226, 352], [250, 354], [264, 354], [290, 352], [290, 360.4], [226, 360.4]], .06, 'dirt'],
  [[[283, 187], [293.4, 188], [293.4, 206], [300, 209], [313, 209.4], [303, 224], [300, 236], [303, 243], [316, 251.4], [311, 252], [300, 247], [284, 241]], .06, 'dirt'], [[[297.4, 213.4], [301, 210.6], [307, 210], [301.4, 217.4], [299, 221.4]], .1, 'lawn'], [[[285, 218], [292, 219], [293, 225], [287, 227], [284, 224]], .1, 'lawn'], [[[304, 251], [309, 249], [316, 254.4], [309, 257]], .1, 'lawn'],
  [[[180, 151], [189, 151], [198, 157], [193, 163], [193, 177], [204, 188], [190, 197], [180, 197]], .06, 'dirt'], [[[221.4, 156], [232, 156], [232, 182], [214, 182], [214, 177.6], [221.4, 177.6]], .06, 'dirt'],
  [[[353.4, 402.2], [393, 398.1], [393.2, 402.2], [355.8, 406]], .1, 'pave'], [[[336, 396], [392.6, 388.6], [393, 396.4], [353, 400.4], [336, 400.6]], .1, 'pave'], [[[354, 420], [397, 414], [400, 436], [396, 445], [354, 446]], .05, 'dirt'],
  [[[170, 238], [199, 239], [228, 241.6], [256, 240.2], [270, 243], [282, 238], [290, 228], [296, 222], [303, 234], [306, 243], [311, 252], [315, 262], [317, 271], [327, 277], [337, 277], [341, 280], [358, 280.6], [358, 285.4], [346, 298], [338, 303], [330, 300], [322, 291], [312, 276.6], [304.5, 275], [302, 284], [300, 300], [297, 312], [293, 322], [292.6, 345], [294, 366], [295.6, 400], [289.4, 400], [289, 366], [284.5, 357], [285.5, 330], [288.6, 322], [292.4, 300], [295.6, 282], [295, 270], [288, 261.4], [280, 255], [266, 250.2], [170, 250.2]], .07, 'dirt'],
  [[[200.2, 251.7], [252.6, 251.7], [252.6, 256.6], [243.2, 256.6], [243.2, 259.7], [200.2, 259.7]], .07, 'dirt'], [[[197, 278], [215, 275.4], [241, 277.4], [238, 284], [228, 290.4], [212, 291], [198, 287]], .07, 'dirt'],
  [[[180, 322.4], [286, 322.4], [286, 330], [277, 326.6], [236.5, 326.8], [231, 341], [212, 342.4], [197, 349], [180, 349]], .06, 'dirt'], [[[180, 300], [191.6, 300], [191.6, 322.4], [180, 322.4]], .06, 'dirt'],
  [[[380.6, 311], [398, 312], [404, 301], [405, 285], [413.4, 285], [413.6, 312], [414, 324], [405, 327], [396, 320.4], [380.6, 316]], .06, 'dirt'], [[[382, 288], [391, 288], [399.6, 303], [398, 310], [382, 310]], .05, 'dirt'],
  [[[414.2, 290], [416.6, 288.4], [419.6, 291], [420, 305], [418.6, 311], [416, 312.4], [413.8, 308]], .07, 'lawn'],
  [[[421.4, 287], [437.4, 284.4], [477.8, 284.4], [477.8, 307.4], [434, 307.4], [426, 311], [421.4, 311]], .07, 'lawn'], [[[424, 281.2], [457.4, 256], [457.4, 281.2]], .07, 'lawn'], [[[464.8, 257], [474.6, 257], [474.6, 262.4], [477.8, 262.4], [477.8, 281.4], [464.8, 281.4]], .07, 'lawn'], [[[406, 270], [418, 279.4], [452, 254], [440, 247], [414, 256]], .07, 'lawn'],
  [[[433, 308.6], [477.8, 308.6], [477.8, 316.8], [433, 316.8]], .1, 'pave'], [[[458, 256], [464.2, 256], [464.2, 308.6], [458, 308.6]], .11, 'pave'], [[[420, 281.8], [477.8, 281.8], [477.8, 284], [420, 284]], .09, 'pave'], [[[475, 262.6], [493, 262.6], [493, 271], [475, 271]], .1, 'pave'], [[[490, 262.6], [500.4, 262.6], [500.4, 318], [490, 318]], .09, 'tar']];
// trees seen in the picture and the photos: x, y, kind (4 palm, 5 flame tree, 0, 1 and 3 broad, 2 bush), width, height
const plants = [[251.6, 353.6, 0, 7.4, 7.6], [264.8, 351.6, 0, 5.4, 6.6], [205.4, 396.4, 0, 6.4, 6.6], [221.4, 402.6, 2, 1.5, 1.5], [225.6, 402.8, 2, 1.1, 1],...Array.from({ length: 19 }, (_, i) => { const s = 4.8 + i * 1.55, d = 5.05, a = Math.atan2(-3.8, 36.9); return [355.7 + Math.cos(a) * s + Math.sin(a) * d, 406.1 + Math.sin(a) * s - Math.cos(a) * d, 2, 1, .95]; }), [216.8, 234.6, 0, 7.4, 7], [238, 232, 3, 4.6, 5.6], [252.6, 231.4, 3, 4.4, 5], [228, 233.4, 4, 1.05, .85], [244.6, 233.4, 3, 1.2, 4.4], [291.6, 273.6, 0, 4.4, 5.2], [246, 285.6, 0, 6, 6.4], [213.5, 279, 1, 3.4, 4], [225.6, 294, 1, 3, 3.6], [280.6, 337, 0, 5.4, 6], [231, 347, 1, 4.6, 5.4], [214, 346, 1, 3.6, 4.4], [199.6, 352, 1, 3.8, 4.6],
  [326, 310.5, 0, 9.4, 8], [303, 355, 1, 4.6, 5.6], [321.6, 353.6, 0, 5, 6], [330.6, 323.4, 1, 2.8, 3.8], [271, 260.4, 2, 1.8, 1.7], [277, 261.6, 2, 1.7, 1.5],
  [452, 303.2, 5, 5.4, 3.6], [442.6, 294.4, 0, 7, 7], [456.4, 294.6, 3, 4.2, 6.8], [470.6, 297.6, 1, 3.4, 7], [448, 271, 1, 3.6, 4.6], [479.6, 347.6, 0, 7.6, 7.4], [510, 329.5, 0, 8.2, 8], [522, 326, 0, 6.4, 6.8], [537, 326, 1, 4.6, 5.4], [568.6, 337, 0, 6.6, 6.6], [587, 336, 0, 7.4, 7.2], [594.6, 329.6, 1, 5.6, 6], [621.6, 331.4, 1, 4.6, 5.2], [630.6, 330, 1, 5, 5.4], [641.6, 298.6, 0, 5, 5.6], [558.8, 300.6, 1, 3.6, 4.2]];
// parked cars: x, y, which way (radians), as in the photos and on the lines of the picture
const cars = [[234, 254.4, 0, 'suv', 0x0b0c0e], [246.6, 254.2, .1, 'sedan', 0x5c0a0e], [217, 254.6, PI, 'sedan', 0x9fa4a9], [441, 312.4, PI, 'suv', 0xc9cac8], [451, 312.6, PI, 'sedan', 0x0b0c0e], [457.4, 312.2, PI, 'sedan', 0x4d5358], [385.4, 306, 1.2, 'sedan', 0x4d5358], [385.6, 300.4, 1.3, 'suv', 0x9fa4a9], [387, 294.6, 1.1, 'sedan', 0x0b0c0e], [393.4, 306.4, .6, 'sedan', 0x10233f]];
const noSign = /B0548|B0551|B0615|B0431|B0490/; // no guessed signboard or main doors: they have their own, or no known name
const noTank = { B0490: 1, B1335: 1 }; // no guessed water tank: it would stand before the passage
const bare = { B0548: 1 }; // no walls of the usual kind: open all round
const noCars = { B1335: 1, B0431: 1, B0438: 1, B0439: 1, B0549: 1, B0551: 1, B0615: 1, B0489: 1, B0490: 1, B0543: 1, B0544: 1, B0496: 1, B0497: 1, B0555: 1, B1331: 1 }; // only the cars above
const places = [['Electrical Engineering', 259.6, 345.4, 1.62], ['Electronic Engineering', 215, 393.5, 1.5], ['New Annex lecture hall', 288.5, 245.5, -.5], ['Old Annex lecture hall', 283.5, 204.5, -.42], ['Lecture hall behind Civil', 181.5, 180, -.55], ['Biomedical Engineering', 370, 391, 1.72], ['Mechanical Engineering', 233.5, 239.5, 1.36], ['Civil Engineering', 264, 240, 3.95], ['Mechanical workshop', 222, 337, -.75], ['Abuja building', 428, 266, .74]];
return { prepare, front, also, photo, paint, glass, kinds, face, dress, own, extra, yards, ground, plants, cars, places, noCars, noTank, bare, noSign };
})();
