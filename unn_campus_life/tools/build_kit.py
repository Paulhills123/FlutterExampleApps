"""Makes the surfaces and the finer furniture for the insides of buildings (android/rooms.gd).
Everything comes from Poly Haven (CC0, https://polyhaven.com/license), taken from the npm package fitout-assets 1.2.0 (CC0, its LICENSES.md names every author):
  npm pack fitout-assets, unpack it, then: node kit_unpack.mjs <package/models> <out> '{"chair.shell-stacking":520, ... }' (see WANT below, npm i @gltf-transform/core @gltf-transform/extensions @gltf-transform/functions meshoptimizer)
  python3 build_kit.py <out> ../android   then: godot --headless --path ../android -s build_kit.gd
Writes art/room.png (16 squares: 8 surfaces divided by their own mean colour, then bumps and roughness of the same 8), art/kit.png (furniture pictures) and build_src/kit.json."""
import sys, json, numpy as np
from PIL import Image
WANT = {"chair.shell-stacking": 520, "chair.arm-classic": 1100, "stool.bar-metal": 320, "shelf.steel-frame": 500, "plant.floor-tall": 1300, "plant.table": 600, "sofa.two-seat": 1300, "wall.plaster-white": 0, "floor.terrazzo": 0, "floor.concrete": 0, "floor.tile": 0, "floor.oak": 0, "wall.walnut": 0, "fabric.linen": 0, "floor.carpet-wool": 0}
SURF = ["wall.plaster-white", "floor.terrazzo", "floor.concrete", "floor.tile", "floor.oak", "wall.walnut", "fabric.linen", "floor.carpet-wool"]
src, app = sys.argv[1], sys.argv[2]; N = 512
def pic(p, mode="RGB"): return Image.open(f"{src}/{p}.webp").convert(mode).resize((N, N), Image.LANCZOS)
o = Image.new("RGB", (4 * N, 4 * N))
for i, s in enumerate(SURF):
    a = np.asarray(pic(s + ".0.col")).astype(float) / 255; a = a / a.reshape(-1, 3).mean(0) * .5 # .5 = exactly the colour the game gives it
    o.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")), (i % 4 * N, i // 4 * N))
    n = np.asarray(pic(s + ".0.nor")).copy()
    try: n[..., 2] = np.asarray(pic(s + ".0.orm"))[..., 1]
    except FileNotFoundError: n[..., 2] = 200
    o.paste(Image.fromarray(n), (i % 4 * N, (i // 4 + 2) * N))
o.save(f"{app}/art/room.png")
# furniture: [name, turned so that it looks along x, {part: square in the picture}]
KIT = [["chair2", "chair.shell-stacking", {}, 0], ["armchair", "chair.arm-classic", {}, 1], ["stool", "stool.bar-metal", {}, 2], ["rack", "shelf.steel-frame", {}, 3], ["plant", "plant.floor-tall", {3: 5}, 4], ["pot", "plant.table", {}, 7], ["sofa2", "sofa.two-seat", {}, 6]]
A = Image.new("RGBA", (4 * N, 2 * N)); out = {}
for name, f, other, sq in KIT:
    L = json.load(open(f"{src}/{f}.json")); v, n, u, ix, done = [], [], [], [], set()
    for k, p in enumerate(L):
        q = other.get(k, sq)
        if q not in done:
            done.add(q); m = pic(f"{f}.{k}.col", "RGBA")
            if p["alpha"] == "OPAQUE": m.putalpha(255)
            A.paste(m, (q % 4 * N, q // 4 * N))
        b = len(v); e = .004
        for a in p["v"]: v.append([round(a[2], 4), round(a[1], 4), round(-a[0], 4)])
        for a in p["n"]: n.append([round(a[2], 3), round(a[1], 3), round(-a[0], 3)])
        for a in p["u"]: u.append([round((q % 4 + min(max(a[0], e), 1 - e)) / 4, 5), round((q // 4 + min(max(a[1], e), 1 - e)) / 2, 5)])
        ix += [b + i for i in p["i"]]
    out[name] = {"v": v, "n": n, "u": u, "i": ix}; print(name, len(ix) // 3)
A.save(f"{app}/art/kit.png"); json.dump(out, open(f"{app}/build_src/kit.json", "w"))
