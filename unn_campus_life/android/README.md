# UNN Campus Life for Android (Godot 4.6)

The same campus, student and vehicles as the browser game in `../game`, as an app for Android 7 or newer.

- `game.gd` runs the game (moving, driving, camera, time of day, picture quality), `campus.gd` holds heights, walls and names, `student.gd` the body and movement, `hud.gd` the buttons, map, menu, keyboard and gamepad. `moves.gd` is what the player can do besides walking (crouch, roll, climb over hedges and low walls, sit, wave, phone, talk, dance, getting tired). `crowd.gd` is the other students, `traffic.gd` the moving vehicles (they follow the road network `net` in `data.bin`, keep right and stop for people), `life.gd` birds in the air, bats at dusk, butterflies, leaves, dust and the flag, `animals.gd` the birds on the ground (egrets, doves, crows). `doors.gd` is getting in and out of vehicles through the driver's door, `crash.gd` is vehicles hitting things (pushing, turning, dents, glass, smoke), `rooms.gd` the inside of every building, made when its door is opened (**all of it is a guess**: rooms and furniture follow the name and kind of the building), `fx.gd` halos and pools of light round lamps, soft shadows, the mirror on wet roads, sparks and colour grading. Colours and light are in `shaders/`.
- `world.scn`, `data.bin`, `art/` and `models/*.res` are made from the browser game. Do not edit them by hand.

- `models/crowd_*` and `crowd.dat` are the other students. `../tools/build_student.py` makes them, then `godot --headless --path . -s build_crowd.gd -- <its crowd folder>`. How many people and vehicles show depends on the quality level: `folk` and `cars` in `LEVELS` (`game.gd`).

## After changing the campus in `../game`
1. `python3 -m http.server 8123` inside `../game`
2. `node ../tools/export_android.js http://localhost:8123/` writes `art/` and `build_src/`
3. `godot --headless --path . --import`, then `godot --headless --path . -s build_world.gd`

## Checks
- `godot --headless --path . -s res://tests/play.gd -- walk` (or `drive`): two dead ends are expected when walking, none when driving
- `-s res://tests/life.gd -- moves` (or `mash`, `crowd`, `traffic`, `animals`, `cars`, `rooms0`, `rooms1`, `rooms2`): climbing, benches, random button pressing, people and vehicles, car doors and crashes, and a walk to every room and up every stair (a third of the buildings each)
- `-s res://tests/cost.gd`: time taken by each part of the game's own code
- `-s res://tests/touch.gd` plays with simulated fingers; `-s res://tests/look.gd -- <folder> library,sedan,drive` takes pictures. Both need a screen (`xvfb-run`). Add `--rendering-driver opengl3_es` to use the phone's graphics mode.

- `tests/online.gd` (two copies at once) and `tests/friends.gd` (pictures) check playing together; see `../server/README.md`

## Making the APK
Needs the Godot export templates, Java, and an "Android SDK" folder holding `platform-tools/adb` and `build-tools/<version>/apksigner` (links to the Ubuntu packages are enough). Set both paths in Godot's editor settings, set `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` (unn) and `_PASSWORD`, raise `version/code` in `export_presets.cfg`, then `godot --headless --path . --export-release Android out.apk`.

`signing.keystore` is not in Git. It is in the backup ZIP. An update installs over the old app only if it is signed with the same file; otherwise the old app must be removed first. Make a new, private key before putting the game on the Play Store.

## Browser build
`godot --headless --path . --export-release Web <folder>/index.html` makes the full game for iPhones and computers (about 134 MB, 54 MB when the web host compresses it). Tried with touch in Chromium on a computer only. It needs a real web host: Claude's artifact pages do not accept packed game files, so that link has the lighter `../game` version, which has no other people or traffic.

## Computers
- Windows: `--export-release Windows "<folder>/UNN Campus Life.exe"`, then `makensis -DEXE=<that file> -DICO=<icon.ico made from icon.png> -DOUT=<UNN_Campus_Life_Setup.exe> windows/installer.nsi` (Ubuntu package `nsis`). It installs for one person, with desktop and Start menu icons and an uninstaller. Raise the version there, in `project.godot` and in `export_presets.cfg` together.
- Linux: `--export-release Linux <file>`, one file. Mac: `--export-release macOS <file>.zip`, needs `macos.zip` from the export templates.
- None is signed with a paid certificate, so Windows and Mac show a warning the first time. Linux was played here. The Windows installer and game were run in Wine 9 only, which crashes on every Godot 4.6 game (`VirtualProtect` with a null last argument) unless a test copy is patched at file offset 0x432b from `45 31 c9` to `49 89 e1`; never ship that copy. The Mac app has never been opened.
- Builds with the feature `installed` start in full screen. F11 changes it. Everything runs without internet.
- To test with a real mouse on a computer without a screen, start a window manager (`openbox`) inside `xvfb-run`. Without one, clicks on buttons are lost.

## Graphics (0.11.0)
Phones use the compatibility renderer, which has no screen reflections or true volumetric light, so these are done in the game's own shaders and grow with the quality level: lit road grain, cracks and puddles (`lay.gdshader`), a second camera that mirrors wet roads from "level 5 of 6" up (`fx.gd`), clear coat on cars with dents (`car.gdshader`), lamp halos and light cones (`glow.gdshader`), warm and cool grading by the height of the sun (`Fx.grade`), lit windows at night (`world.gdshaderinc`). `room.gdshader` is the inside of buildings; while one is open, `world_open.gdshader` leaves its outer walls out. Room surfaces (plaster, terrazzo, tiles, wood) are layers of `art/room.png`, read by `room.gdshaderinc`. Night has a real moon disc in `sky.gdshader` and lit shop doors in `Fx.street`.

## Good to know
- In GDScript, do not follow a `;` on one line with `for`, `if` or `while` that has a block below it.
- In this renderer, colours given to `ALBEDO` and `EMISSION`, and colours read from pictures, are ordinary screen colours. Use `lin()` and `scr()` from `light.gdshaderinc` around any lighting sums.
- A computer without a screen cannot store tree positions in a scene, so the game sets the near trees out itself while loading.
- Anything new must be loaded and shown once in `warm_up()`, or it causes a pause the first time it is seen.

## Time and weather (`weather.gd`)

- The sky follows Nsukka's clock (device clock, one hour ahead of world time) with the true sun and moon positions. `LOOKS` holds the colours for each height of the sun.
- Clouds, rain, thunder and dust come from Open-Meteo every 10 minutes (free for non-commercial use, CC BY 4.0, 10,000 calls a day for each internet address; keep the credit in the menu). Only the campus position is sent. Before any paid release, get a paid plan or another source.
- It is model weather, not a rain gauge. If it cannot be fetched, the last answer is used for 2 hours, then a plain fair sky, and the menu says so.
- Values the sky needs are shared shader values, because changing an ordinary sky value redraws the slow mirror picture.
- Test pictures: `library@18.1@Rain` in `tests/look.gd` sets hour and weather. `live` uses the real sky.
