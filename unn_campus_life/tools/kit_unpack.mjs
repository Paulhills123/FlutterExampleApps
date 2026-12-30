import fs from 'fs'; import {NodeIO} from '@gltf-transform/core'; import {ALL_EXTENSIONS} from '@gltf-transform/extensions'; import {MeshoptDecoder, MeshoptSimplifier} from 'meshoptimizer'; import {weld, simplify, flatten, join, dequantize} from '@gltf-transform/functions';
await MeshoptDecoder.ready; await MeshoptSimplifier.ready; const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder': MeshoptDecoder});
const src = process.argv[2], out = process.argv[3], want = JSON.parse(process.argv[4]);
for (const [id, tris] of Object.entries(want)) {
  const t = fs.readFileSync(`${src}/${id}.js`, 'utf8'), m = t.match(/["'`]([A-Za-z0-9+/=]{200,})["'`]/); if (!m) { console.log(id, 'no data', t.slice(0, 200)); continue; }
  const d = await io.readBinary(new Uint8Array(Buffer.from(m[1], 'base64'))); await d.transform(dequantize(), flatten(), weld());
  let n = 0; for (const M of d.getRoot().listMeshes()) for (const p of M.listPrimitives()) n += p.getIndices().getCount() / 3;
  if (tris && n > tris) await d.transform(simplify({simplifier: MeshoptSimplifier, ratio: tris / n, error: .03}));
  const L = []; let k = 0, tot = 0;
  for (const N of d.getRoot().listNodes()) if (N.getMesh()) for (const p of N.getMesh().listPrimitives()) {
    const W = N.getWorldMatrix(), P = p.getAttribute('POSITION'), Q = p.getAttribute('NORMAL'), U = p.getAttribute('TEXCOORD_0'), o = {v: [], n: [], u: [], i: [...p.getIndices().getArray()]}, a = [];
    for (let i = 0; i < P.getCount(); i++) { P.getElement(i, a); o.v.push([0,1,2].map(r => W[r]*a[0]+W[4+r]*a[1]+W[8+r]*a[2]+W[12+r])); Q.getElement(i, a); const q=[0,1,2].map(r => W[r]*a[0]+W[4+r]*a[1]+W[8+r]*a[2]), l=Math.hypot(...q)||1; o.n.push(q.map(x=>x/l)); U.getElement(i, a); o.u.push([a[0],a[1]]); }
    const m2 = p.getMaterial(); for (const [kk, x] of [['col', m2?.getBaseColorTexture()], ['nor', m2?.getNormalTexture()], ['orm', m2?.getMetallicRoughnessTexture()]]) if (x) { fs.writeFileSync(`${out}/${id}.${k}.${kk}.webp`, x.getImage()); o[kk] = 1; }
    o.alpha = m2?.getAlphaMode(); o.fac = m2?.getBaseColorFactor(); L.push(o); k++; tot += o.i.length / 3; }
  fs.writeFileSync(`${out}/${id}.json`, JSON.stringify(L)); const A = L.flatMap(o => o.v), mn = [0,1,2].map(i => Math.min(...A.map(v => v[i])).toFixed(2)), mx = [0,1,2].map(i => Math.max(...A.map(v => v[i])).toFixed(2)); console.log(id, n, '->', tot, 'parts', L.length, L.map(o => o.alpha).join(), mn.join(), mx.join());
}
