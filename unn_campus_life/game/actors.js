// UNN Campus Life: the student and the vehicles. Loaded before main.js.
// The models are made by tools/build_student.py and tools/build_cars.py and live in models/.
//   load(R, glow, night)  reads every model and returns { student, rides }
//   student               one person with bones: animate(dt, speed, airborne) or sit()
//   rides[type]           near / far shapes for parked ones, and make(colour) for one that can be driven
window.Actors = (() => {
const T = THREE, PI = Math.PI;
const picture = (file, colour, soft) => new Promise((ok, no) => new T.TextureLoader().load('models/' + file, t => {
  t.flipY = false; t.anisotropy = 8; if (colour) t.colorSpace = T.SRGBColorSpace; ok(t);
}, undefined, no));
const model = name => new T.GLTFLoader().loadAsync('models/' + name + '.glb');

// size: metres long and wide. top: fastest speed on tar, m/s. eye: camera for the driver's view, forward / left / up from the middle on the ground. high: height of the roof.
const RIDES = {
  sedan: { long: 4.6, wide: 1.8, top: 24, pull: 5.5, base: 2.69, high: 1.47, eye: [.98, 0, 1.36] },
  suv: { long: 4.6, wide: 1.88, top: 23, pull: 5, base: 2.74, high: 1.77, eye: [1.02, 0, 1.55] },
  bus: { long: 5.25, wide: 1.88, top: 18, pull: 3.4, base: 3.18, high: 2.23, eye: [2.05, 0, 1.75] },
  keke: { long: 2.75, wide: 1.32, top: 11, pull: 2.8, base: 1.9, high: 1.8, eye: [.45, 0, 1.45], open: true, seat: [.08, 0, .83] },
};

// several copies of shapes joined into one, so a parked car is a single draw
function join(list) {
  const P = [], N = [], U = [], I = [];
  for (const [geo, m] of list) {
    const g = geo.clone().applyMatrix4(m), at = P.length / 3;
    P.push(...g.attributes.position.array); N.push(...g.attributes.normal.array); U.push(...g.attributes.uv.array);
    for (const i of g.index.array) I.push(i + at);
  }
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(N, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(U, 2)); g.setIndex(I);
  return g;
}

// what shiny paint and glass mirror: sky, tree line and red earth
function mirror(R) {
  const c = document.createElement('canvas'); c.width = 256; c.height = 128;
  const g = c.getContext('2d'), l = g.createLinearGradient(0, 0, 0, 128);
  for (const [k, v] of [[0, '#5d8fca'], [.4, '#d5e3ec'], [.47, '#e4ebee'], [.5, '#52613c'], [.55, '#6b5a48'], [1, '#4a382c']]) l.addColorStop(k, v);
  g.fillStyle = l; g.fillRect(0, 0, 256, 128);
  g.fillStyle = '#4c5b39'; for (let x = 0; x < 256; x += 7) g.fillRect(x, 58 - (x * 37 % 11) * .8, 7, 9);
  const t = new T.CanvasTexture(c); t.mapping = T.EquirectangularReflectionMapping; t.colorSpace = T.SRGBColorSpace;
  const p = new T.PMREMGenerator(R), e = p.fromEquirectangular(t).texture; p.dispose(); t.dispose(); return e;
}

async function ride(type, env, glow, shiny) {
  const [g, map, mat] = await Promise.all([model(type), picture(type + '.jpg', true), picture(type + '_mat.jpg')]), get = n => g.scene.getObjectByName(n).geometry, info = g.scene.getObjectByName(type).userData;
  // picture + paint colour x red channel of the second picture. lit: lamps shine (only on the one being driven)
  const material = lit => {
    const m = glow(new T.MeshStandardMaterial({ map, roughnessMap: mat, metalnessMap: mat, roughness: 1, metalness: 1, envMap: env })), before = m.onBeforeCompile;
    m.onBeforeCompile = s => {
      before(s);
      s.fragmentShader = s.fragmentShader.replace('vec4 diffuseColor = vec4( diffuse, opacity );', 'vec4 diffuseColor=vec4(1.);')
        .replace('#include <map_fragment>', '#include <map_fragment>\nvec4 kind=texture2D(roughnessMap,vRoughnessMapUv);\n#ifdef USE_COLOR\ndiffuseColor.rgb+=vColor*kind.r;\n#else\ndiffuseColor.rgb+=diffuse*kind.r;\n#endif')
        .replace('#include <color_fragment>', '');
      if (lit) s.fragmentShader = s.fragmentShader.replace('#include <lights_physical_fragment>', 'if(uNight>.3)totalEmissiveRadiance+=diffuseColor.rgb*step(kind.g,.2)*step(kind.b,.3)*step(.25,diffuseColor.r)*(1.-step(.1,kind.r))*2.5;\n#include <lights_physical_fragment>');
    };
    m.customProgramCacheKey = () => 'ride' + (lit ? 1 : 0); shiny.push(m); return m;
  };
  const spots = []; for (let i = 0; i < info.wheels.length; i += 2) spots.push([info.wheels[i], info.wheels[i + 1]]);
  const place = ([x, y]) => new T.Matrix4().makeRotationY(y < 0 ? PI : 0).setPosition(x, info.radius, -y);
  const whole = far => join([[get(type + far), new T.Matrix4()], ...spots.map(p => [get(type + '_wheel' + far), place(p)])]);
  let own; // the driving material is shared: only one vehicle is driven at a time
  return {
    ...RIDES[type], type, near: whole(''), far: whole('_far'), material: material(false),
    make(colour) {
      own = own || material(true); own.color.set(colour);
      const g = new T.Group(), body = new T.Mesh(get(type), own), wheels = spots.map(p => {
        const hub = new T.Group(), spin = new T.Group(), w = new T.Mesh(get(type + '_wheel'), own);
        hub.position.set(p[0], info.radius, -p[1]); if (p[1] < 0) w.rotation.y = PI; spin.add(w); hub.add(spin); g.add(hub);
        return { hub, spin, front: p[0] > 0 };
      });
      g.add(body); g.traverse(o => { if (o.isMesh) o.castShadow = o.receiveShadow = true; });
      return { g, body, roll(d) { for (const w of wheels) w.spin.rotation.z -= d / info.radius; }, steer(a) { for (const w of wheels) if (w.front) w.hub.rotation.y = a; } };
    },
  };
}

async function person(glow) {
  const [g, skin, clothes, folds, shoes, eyes, hair, lashes] = await Promise.all([model('student'), ...['student_skin.jpg', 'student_clothes.jpg'].map(f => picture(f, true)), picture('student_clothes_normal.jpg'), ...['student_shoes.jpg', 'student_eyes.jpg', 'student_hair.png', 'student_lashes.png'].map(f => picture(f, true))]);
  const L = o => glow(new T.MeshLambertMaterial(o));
  const mats = { skin: L({ map: skin }), clothes: L({ map: clothes, normalMap: folds }), shoes: L({ map: shoes }), eyes: L({ map: eyes }), hair: L({ map: hair, alphaTest: .3, side: 2 }), lashes: L({ map: lashes, alphaTest: .3, side: 2 }) };
  const root = new T.Group(), body = g.scene, bone = {}; body.rotation.y = PI / 2; root.add(body); // the model looks along +z, the game along +x
  body.traverse(o => { if (o.isBone) bone[o.name] = o; if (o.isMesh) { o.material = mats[o.name.replace('student_', '')]; o.castShadow = o.receiveShadow = !/lashes|hair|eyes/.test(o.name); o.frustumCulled = false; } });
  const mixer = new T.AnimationMixer(body), clip = {};
  for (const a of g.animations) { const c = clip[a.name] = mixer.clipAction(a); c.play(); c.weight = 0; }
  // speeds at which each recorded movement keeps the feet still on the ground
  const G = ['idle', 'walk', 'jog', 'run'].map(n => ({ c: clip[n], v: n == 'idle' ? 0 : g.animations.find(a => a.name == n).userData?.speed || { walk: 1.4, jog: 3.36, run: 5.58 }[n], d: clip[n].getClip().duration }));
  let phase = 0, still = 0, v = 0, air = 0, lean = 0;
  const turn = (n, x, z = 0) => { const b = bone[n]; if (b) b.quaternion.setFromEuler(new T.Euler(x, 0, z)); };
  return {
    root, bone, G,
    animate(dt, speed, airborne, turning = 0) {
      v += (speed - v) * Math.min(1, dt * 10); if (v < .03) v = 0;
      air += ((airborne ? 1 : 0) - air) * Math.min(1, dt * 9);
      let i = 0; while (i < 2 && v > G[i + 1].v) i++;
      const a = G[i], b = G[i + 1], k = Math.min(1, (v - a.v) / (b.v - a.v)), w = [0, 0, 0, 0]; w[i] = 1 - k; w[i + 1] = k;
      // the stride keeps time with the ground: from standing to walking the steps are short, above that the clips blend
      const beat = i == 0 ? Math.max(.55, k) / b.d : (1 - k) / a.d + k / b.d, stretch = v > G[3].v ? v / G[3].v : 1;
      if (v > 0) phase = (phase + dt * beat * stretch * (1 - air * .8)) % 1; else phase *= 1 - Math.min(1, dt * 3);
      still += dt;
      for (let j = 0; j < 4; j++) { w[j] *= 1 - air; if (j == 3) w[j] += air; G[j].c.enabled = w[j] > .001; G[j].c.weight = w[j]; G[j].c.time = j ? phase * G[j].d : still % G[0].d; }
      mixer.update(0);
      lean += (Math.max(-.16, Math.min(.16, turning * v * .012)) - lean) * Math.min(1, dt * 6); root.rotation.order = 'YXZ'; root.rotation.x = -lean;
    },
    // both hands on the handlebar, knees bent: used in the open keke
    sit() {
      for (let j = 0; j < 4; j++) { G[j].c.enabled = j == 0; G[j].c.weight = j ? 0 : 1; G[j].c.time = 0; } mixer.update(0); root.rotation.x = 0;
      for (const s of ['L', 'R']) { const o = s == 'L' ? 1 : -1; turn('thigh' + s, -1.42, o * .12); turn('shin' + s, 1.35); turn('foot' + s, .05); bone['arm' + s].quaternion.premultiply(new T.Quaternion().setFromEuler(new T.Euler(-.75, 0, 0))); bone['fore' + s].quaternion.premultiply(new T.Quaternion().setFromEuler(new T.Euler(-.45, 0, 0))); }
    },
    hips: () => bone.hips.position.y,
  };
}

async function load(R, glow, night) {
  const env = mirror(R), shiny = [], names = Object.keys(RIDES);
  const [student, ...list] = await Promise.all([person(glow), ...names.map(n => ride(n, env, glow, shiny))]);
  night.push(() => { const l = time(); for (const m of shiny) m.envMapIntensity = l; });
  let time = () => 1;
  return { student, rides: Object.fromEntries(names.map((n, i) => [n, list[i]])), light: f => { time = f; } };
}
return { load };
})();
