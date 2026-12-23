# UNN Campus Life for Android (Godot 4.6)

The same campus, student and vehicles as the browser game in `../game`, as an app for Android 7 or newer.

- `game.gd` runs the game (moving, driving, camera, time of day, picture quality), `campus.gd` holds heights, walls and names, `student.gd` the body and movement, `hud.gd` the buttons, map and menu. Colours and light are in `shaders/`.
- `world.scn`, `data.bin`, `art/` and `models/*.res` are made from the browser game. Do not edit them by hand.

## After changing the campus in `../game`
1. `python3 -m http.server 8123` inside `../game`
2. `node ../tools/export_android.js http://localhost:8123/` writes `art/` and `build_src/`
3. `godot --headless --path . --import`, then `godot --headless --path . -s build_world.gd`

## Checks
- `godot --headless --path . -s res://tests/play.gd -- walk` (or `drive`): two dead ends are expected when walking, none when driving
- `-s res://tests/cost.gd`: time taken by each part of the game's own code
- `-s res://tests/touch.gd` plays with simulated fingers; `-s res://tests/look.gd -- <folder> library,sedan,drive` takes pictures. Both need a screen (`xvfb-run`). Add `--rendering-driver opengl3_es` to use the phone's graphics mode.

## Making the APK
Needs the Godot export templates, Java, and an "Android SDK" folder holding `platform-tools/adb` and `build-tools/<version>/apksigner` (links to the Ubuntu packages are enough). Set both paths in Godot's editor settings, set `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` (unn) and `_PASSWORD`, raise `version/code` in `export_presets.cfg`, then `godot --headless --path . --export-release Android out.apk`.

`signing.keystore` is not in Git. It is in the backup ZIP. An update installs over the old app only if it is signed with the same file; otherwise the old app must be removed first. Make a new, private key before putting the game on the Play Store.

## Good to know
- In this renderer, colours given to `ALBEDO` and `EMISSION`, and colours read from pictures, are ordinary screen colours. Use `lin()` and `scr()` from `light.gdshaderinc` around any lighting sums.
- A computer without a screen cannot store tree positions in a scene, so the game sets the near trees out itself while loading.
- Anything new must be loaded and shown once in `warm_up()`, or it causes a pause the first time it is seen.
