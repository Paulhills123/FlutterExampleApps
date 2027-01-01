# UNN Campus Life

Goal: an open-world game about student life at the University of Nigeria, Nsukka (UNN). The environment comes first, then the gameplay. The owner is Paul, a student there. He will add photos of real buildings; use them to correct the models.

## Start here
- `game/` is a working browser version (three.js r160, plain JavaScript, no build step). Run `python3 -m http.server` inside `game/` and open http://localhost:8000. It works offline: three.js and the Overpass font are in `game/lib/`.
- `game/main.js` is the engine: ground, buildings, roads, trees, player, camera, map. `game/landmarks.js` holds buildings shaped one by one from photos. `game/odim.js` adds the ICT to Odim side to it. `game/scenery.js` is everything that dresses the campus: lane markings, parking bays, street lights, power lines, signboards, water tanks, vehicles, benches, bins, snack stalls and the distant hills. Each kind has its own block there.
- `game/actors.js` is the student and the vehicles: loading, walking and running, sitting, paint, and `RIDES` (size and speed of each vehicle). Driving itself is `steer()` in `main.js`; `board()` and `leave()` get in and out.
- `game/models/` holds the finished models. Do not edit them by hand: `tools/build_student.py` (Python with numpy and Pillow) makes the student, `tools/build_cars.py` (Blender, or Python with the `bpy` package) makes the sedan, jeep, minibus and keke. Each file explains its inputs at the top. Paul works on a phone and has no Blender, so build models in the session.
- Vehicle pictures: `<name>.jpg` is everything but the paint, `<name>_mat.jpg` is red = painted here, green = roughness, blue = metal. The vehicles copy no real maker's design or badge. Keep it so.
- `tools/drive_check.js` drives every kind of vehicle at random and reports any that ends up inside a building. Run it after changing driving, walls or anything solid.
- `tools/walk_check.js` walks the player along every road and lists where it gets stuck. Run it after adding anything solid.
- `map/UNN_campus_map.png` shows the whole campus with its boundary, gates and building types.
- `map/UNN_campus.geojson` holds everything in longitude and latitude. Filter by `properties.layer`: boundary (1), building (1307), road (375), gate (5), stadium (5), arena (1), sports (11), car_park (3), tree (17395).
- `map/UNN_building_list.csv` lists the 1307 buildings. The IDs (such as B0365) match the GeoJSON and the on-screen label in the game.
- `map/UNN_departments.json` lists 64 departments in the 10 faculties of the Nsukka campus. `status` says how sure the location is: 7 have a building named on the map, 14 have no known location, and the rest point to their faculty building only. Department names come from unn.edu.ng/academics/faculties. That page may be out of date and its Agriculture list looks short. Political Science was added from the map, and Computer Education, Home Economics and Vocational Teacher Education were moved to the Faculty of VTE by us. Ask Paul to check.
- `photos/` is where Paul puts his own photos and videos, named after building IDs. `FILMING_CHECKLIST.csv` shows what is still needed. Read it at the start of each session. For videos, pull still frames with ffmpeg and study those.

## Android app
- Time and weather in the app follow the real Nsukka (`android/weather.gd`, notes in `android/README.md`). Keep the Open-Meteo credit.
- `android/` is the same campus as a Godot 4.6 app. Read `android/README.md` first: it has the rebuild steps, checks and how to make the APK. The campus itself is still changed in `game/` and `campus.json`, then brought over with `tools/export_android.js` and `android/build_world.gd`.
- It has only been run on a computer so far, in the phone's graphics mode. Ask Paul how it runs, on which phone, and what the menu shows under Graphics.
- Walls: `facade()` in `main.js` paints one 3.6 m bay per style. In the app the glass sits 16 cm inside the wall; if a window moves in the picture, change `WIN` in `tools/export_android.js` and `hole` in `android/shaders/world.gdshaderinc` too. A building on a steep slope gets lower floors with windows on its open side (a guess).
- Keep it light: about 100 draws at "Smoothest", under 300 at level 5 of 6. No single step of the game's own code should take over 1 millisecond here.

## Insides, doors, crashes (version 0.10.0)
- 1284 of the 1335 buildings can be entered in the app (`android/rooms.gd`); the rest are unfinished, very small or open shelters. EVERY inside is a GUESS made from the building's name and kind, and the game says so on screen. If Paul sends pictures or a plan of a real room, make that building its own plan in `plan()`.
- Vehicles are entered through the driver's door (`doors.gd`), and push, turn and dent each other (`crash.gd`). Animals on the ground are birds only: Paul asked for that.
- Run `cars` and `rooms0` to `rooms2` in `android/tests/life.gd` after changing any of these.

## Rooms with names, bicycle, falls (version 0.11.0)
- `android/plans.gd` says which rooms a building has, on each floor: `ENG` for the engineering buildings by ID, `LIKE` for other faculties by words in the name. ALL of it is a GUESS. Correct it there when Paul describes a real room. People in rooms have a job, never a real person's name.
- `android/kit.gd` draws the machines and lab things. `tools/build_kit.py` and `android/build_kit.gd` make the room surfaces and soft furniture from Poly Haven models (CC0, npm package `fitout-assets`): keep the credit in the menu.
- `android/bike.gd` is the bicycle; `moves.gd` has falling down, getting up and going over low walls while running.
- Run `fall`, `moves`, `cars` and `rooms0` to `rooms2` in `android/tests/life.gd` after changing these. In GDScript an `else` line belongs to the LAST `if` on the line above it.

## Student life (version 0.12.0)
- `android/tasks.gd` holds what there is to do: five levels of tasks, questions, races, food. `study.gd` holds the rules (naira, energy, levels, keke rides, parcels, races, the way to a place), `desk.gd` the pages. Money and progress are kept in `user://settings.cfg` under `study`, never changed by online play.
- ALL tasks, courses and prices are MADE UP and the pages say so. Replace them when Paul gives real ones. The questions must have one right answer, written first.
- Run `study` (plays every level to the end) and `work` in `android/tests/life.gd` after changing tasks, room plans or roads: a task whose room is missing cannot be finished.

## Football (version 0.13.0)
- `android/football.gd`: seven against seven, five penalties, or kicking the ball about on the stadium pitch. The two teams, Green and Gold, are made up. Friends online do not see the match yet.
- The two end canopies in `campus.json` (`stad.tents`, first and third) stood on the goal lines in the satellite picture. They were moved 5 m outwards to free the goals: a choice for the game, not a correction.
- Run `football` in `android/tests/life.gd` after changing it: it plays six matches and 100 penalties. In GDScript `if a: if b: ...` on one line takes the next `elif` or `else` for itself.

## Playing together (version 0.9.7)
- `server/README.md` explains it all. `android/net.gd` is the app's side. `server/online.json` holds the address of the internet server, on since 1 January 2027 on the free plan of Paul's Render account (it sleeps when nobody plays; new server code must be deployed by Paul, as automatic deploys are off). Playing on one Wi-Fi or hotspot needs no server.
- Words are ready phrases only. Do not add free chat without a way to report and moderate, as students of any age may play.
- Every online player is drawn by `crowd.gd` (5 bodies, 14 shirts). The player still sees their own old student body, whatever look they chose for others.

## `game/campus.json`
Local metres: x is east, y is north. Origin is longitude 7.4073165, latitude 6.864522. In three.js a point is (x, height, -y).
Coordinates in flat arrays are in tenths of a metre: [x1, y1, x2, y2, ...]. `gates[].p`, `gs`, `gx0`, `gy0`, `gw` and `gh` are in whole metres.
- `b`: buildings, each [id, name, index into `cats`, floors, floor count source: 0 estimate / 1 map / 2 ground photo, index into `roofs`, outline, courtyard outlines, roof wings, 1 if cone roof, footprint m2, facade style: '' generic, or lib / arts / pharm / gs / admin / ias / shade]. A roof wing is [centre x, centre y, length, width, angle in radians], in metres.
- `trees`: flat [x, y, crown radius, ...]. `roads`: [points, width in metres, 0 tarred / 1 dirt / 2 footpath, name].
- `stad`: `inn` and `out` are matching inner and outer edges of the stadium seating; `west` stands (the second is covered); `aro` and `ari` are the arena's outer and inner edges; `pitch`, `ground` and `tents`.
- `lei`: sports areas and pools. `park`: car parks. `bnd`: boundary. `town`: buildings outside. `gates`: p position, a heading in radians, w width, ok 1 if the position is confirmed.
- `z`: ground heights in tenths of a metre relative to the Main Gate (about 410 m above sea level). Grid of `ny` rows by `nx` columns, `gs` metres apart, starting at the north-west corner (`gx0`, `gy0`), going east then south.
- `ground.jpg` covers 2884.7 m east by 2240.4 m south from that same corner.

## Placement (version 0.9.4)
- One degree is 110520.5 m east and 111303.1 m north here. Any other scale puts buildings several metres off.
- `tools/align_buildings.py` slid 190 outlines in `campus.json` (furthest 5.8 m) onto roofs measured from the satellite picture. It has been run; do not run it again with the same measurements. The files in `map/` still hold the older positions.
- 27 buildings that were missing have IDs from B1308 (`EXTRA` in `landmarks.js`; B1335 is half of B0490). 17 of them come from Google Open Buildings (CC BY 4.0) or OpenStreetMap through Overture Maps: keep that credit on the start screen and in the menu.
- Animals (`android/animals.gd`, `life.gd`) are kinds common around Nigerian campuses. Which ones stand where is made up.

## What is real and what is a guess
- From OpenStreetMap: most building outlines, roads and names.
- Traced from a satellite photo: 80 or so extra buildings, the stadium seating, the arena, trees and the boundary. The boundary is not from an official plan.
- Estimates: nearly all floor counts, all wall designs, windows and doors, the look of every gate, and the positions of any gate marked "estimated".
- Also guesses: the spot and look of every street light, power pole, water tank, signboard, bench, bin, stall and parked vehicle, which trees are flame trees or plantains, and the shape of the hills. Signboard and street names are from the map, with obvious spelling slips corrected on screen (`spell` in `main.js`); the raw names in `campus.json` are unchanged.
- Tree crowns are traced. A trunk that would stand on a road or in a wall is moved up to 5 m, or left out.
- The part-built blocks in the north-west follow the photo and may be finished now. Ask Paul.
- Do not present a guess as fact. Ask Paul or use his photos.

## Landmarks already matched to photos (viewed on Wikimedia Commons, as reference only)
- Main Gate: rebuilt and opened in 2026. White curved ribs over two lanes, a brick middle pillar under a white shell with a shield, brick wings with slanting white screens, black gates, a round brick pedestal in front, and a white wall with green pillars. Shaped by eye from YouTube video thumbnails (looked at, not copied). Sizes, its place 58 m inside the mapped gate point, and how far the green and white wall runs are ESTIMATES. The real pedestal is a brick fountain that carries a bronze-coloured lion and lioness side by side, looking at people who arrive (written posts only; no picture of them was opened). Since 0.9.8 the game has its own lion and lioness there, sculpted by `tools/build_lions.py` into `game/lions.js` at Paul's request: our own design, not a copy of the artwork. Keep it that way, and ask UNN before a public or paid release. The shield is plain: no university crest. The old gate (2021) is in Git history before version 0.8.0.
- Faculty of Engineering and the Abuja building live in `game/landmarks.js`: outlines, wall pictures, stand-out parts, roofs, yards, fences, moved and added roads, trees, level ground (`PADS`) and "Go to" places. Its first lines say what each one is based on. Outlines, roads, walls and yards were traced again in version 0.9.4 from the satellite picture and the outlines now lie on the roofs. The looks come from captioned photos in a 2020 thread on nairaland.com (topic 5901874), on unnengineeringalumni.org and vicilook.com, all copyright, looked at only:
  - Mechanical Engineering (B0544): one floor, white with a dark green foot, long rusty iron roof, a lower verandah roof on thin posts, a gabled hall with a green lattice at the right-hand end, clipped hedge, radio mast, dish, red earth. The long wing, the hall and the hedge fit the outline and the shadow in the satellite picture. Two captioned photos confirm it, although OpenStreetMap calls this block "civil engineering building". The name boards are ours.
  - Faculty of Engineering / Civil Engineering (B0543): 3 floors, ochre ribbed sheets sloping out between the floors, tall band at the roof, red dwarf wall, tall plain orange tower at the south-east corner, where the satellite picture shows a higher roof.
  - Mechanical lecture room and workshop (B0489) and the workshop (B0491): outlines traced, walls are a GUESS. Low rooms stand against them (B1332 to B1334) and covered walks link B0544, B0489, B0491 and B0490.
  - Abuja building: B0496 and B0497 stand in an L round an open lawn with a flame tree: 4 floors, stained concrete, yellow panels, four-pane windows. B0555 is the large hall behind it (3 floors is an ESTIMATE). Paul said two buildings here are joined (no names given; the satellite picture shows this pair is): B1331 is the joining block, with five light wells that show as dark squares in the satellite picture (its walls and floor count are an ESTIMATE). A white sculpture on the lawn is left out, as it is an artwork.
  - Added in version 0.9.6. The look comes from captioned photos (vicilook.com, unnengineeringalumni.org, unnconsult.unn.edu.ng, ece.unn.edu.ng). How sure the SPOT is:
    - New Annex lecture hall (B0551): CERTAIN. Cream with salmon arches and canopy, wide steps, high window band, signboard.
    - Old Annex lecture hall (B0549): LIKELY, pink louvred wall seen beside the New Annex. B0615 behind Civil has the New Annex's plan; its name and colours are unknown (perhaps the "PLT" students speak of). ASK PAUL.
    - Electrical Engineering (B0490 west and B1335 east of a passage under one roof): LIKELY. White wall, green iron sheets above, red roller doors, passage to a covered walk.
    - Biomedical Engineering (B0438, 3 floors, cream): LIKELY. NLNG Engineering Laboratory (B0439) and Electronic Engineering (B0431: 2 floors, cream, wavy red foot, half-round porch): the spot is a GUESS.
    - Still not placed: Class of 1979 and Class of 1985 buildings (3 levels each), Metallurgical, Agric and Bioresources.
- `game/odim.js` (version 0.9.8) adds the ICT Centre, the renewed road to Odim gate and Odim gate to `landmarks.js`. Its first lines give the sources:
  - ICT Centre: B0486, facing west. SURE (captioned 2020 photo and the roof seen from above agree). Sides and back are a GUESS. The bank's logo and the crest on the real front are left out.
  - The road: 7 m, dark new tar, yellow edge lines, arrows, kerbs, after UNN's news page of 14 December 2026. That this road has that same paint, and where the work starts and ends, is a GUESS. The names "ICT road" and "Odim lane" are Paul's words, not official.
  - Odim gate at (168, 945): the spot is SURE (Paul confirmed it: the end of the straight road past Jimbaz and Engineering), the look is from a 2020 photo. It may have been rebuilt since.
  - Open street-level sites (Panoramax, KartaView, Mapillary) gave nothing usable for UNN in December 2026.
- Nnamdi Azikiwe Library (B0713): 3 visible floors, cream walls behind a blue sun-shade grid, two courtyards, white and green fence, tall narrow trees in front.
- Faculty of Arts (B0797, B0798): 4 floors, red-brown concrete, deep vertical fins, wide sloping canopy at the roof.
- Pharmaceutical Sciences (B0726): 4 floors, brown columns, khaki walls, honeycomb grilles, blue roof edge. A second photo shows the same blue roof beside the main dual carriageway, which fits this footprint.
- General Studies (B0851): 3 floors, green panels, cream frame. Still missing: the curved cream tower, golden lions monument and teal car shades. Their exact spots are unknown.
- Administration building (B0860): 2 floors, white, arched bays, rounded porch on the south side, teal car shades beside it. OpenStreetMap calls it the VC building and says 6 floors.
- Institute of African Studies (B0876): 3 floors, white with cream-yellow bands, curved front, wide flat canopy on round white columns, carved brown wall beside the door. The photo shows a curved building in open land. This footprint is the best match, but it is NOT confirmed. OpenStreetMap puts the institute at B0912.
- Christ Church Chapel (B0896): 2 floors, white, stone corners, sun-shade ledges, coloured lower panes, green-grey box on the roof, clipped hedges in front. Saint Peter's Chaplaincy (B1224): statue of the saint in a gold cloth over a green robe on a dark plinth, with a low rubble-stone wall; a simple likeness and its exact spot is an ESTIMATE. Both from open Commons photos.
- GUESSES added with version 0.9.0: hedges at the library, administration, Princess Alexandra, Mary Slessor, General Studies and the PG building; the flag pole at the administration; where students gather and which roads are busy. The people are made up, none is a real person.
- Fountain garden in front of the administration building: a round pool with a stone pedestal. A lion statue stands on the real one. It is an artwork, so the game has a plain pedestal. Ask UNN before copying the statue or the university logo.
- Stadium: weathered dark concrete terraces with rails on top, worn red track, bare red earth, hills behind. Students exercise and play football there in the morning.
- Kerbs are raised and painted black and white. Main roads have white edge lines, a dashed centre line, red-earth footpaths and zebra crossings (their exact spots are a guess). `ground()` in `scenery.js` draws them. The photos also show double-arm lamps on the median, and a low brown stone wall on the uphill side: not modelled yet.
- Balewa hostel (B0975): 3 floors, cream, square pilasters, wide dark four-pane windows, brown pitched roof, red dust at the base. Mary Slessor (B0865): 2 floors, cream. Akintola (B0920): yellow with open balconies, floor count still an estimate. From captioned photos on studentship.com.ng (copyright, looked at only). See `PHOTO` in `main.js`. The same page shows Okeke (grey-white, 3 floors, green roof), which is not named on our map.
- White two-storey blocks with rounded concrete fins stand on a main road in open photos, but we do not know which buildings they are. The `fins` look on 2-floor named buildings is a GUESS. Ask Paul.

## Rules
- Keep the credit "(c) OpenStreetMap contributors" visible in the game. The data is under the ODbL licence, which has share-alike terms for adapted databases.
- Check Esri's World Imagery terms before a commercial release, because some features were traced from it.
- Do not build from Google Street View or Google Maps pictures: Google's terms do not allow tracing or 3D models from them. Use Paul's own photos and videos, or openly licensed photos.
- Keep the credits for the body model (MakeHuman data, CC0) and the movement data (mocap.cs.cmu.edu, NSF EIA-0196217) on the start screen. The movement data may be used in products but not resold as data.
- Keep building IDs stable, since Paul reports corrections by ID.
- It must run well on a phone. Test at 430 x 860. Put repeated objects through `pool()` in `scenery.js`, which draws only the ones near the player.

## Student life: confirmed facts to build on
- The university calls its students Lions and Lionesses, and the campus "the Den" (from public reviews).
- The Nsukka campus has 10 faculties. Law, Business Administration, Environmental Studies and the medical faculties are at other campuses, so do not place them here.
- There are many campus fellowships. Christ Church Chapel and St Peter's Chaplaincy are on the map.
- Do not invent real staff, real students or prices. Use fictional characters. Ask Paul about hostel rooms, shuttle routes, food, slang, exams and daily routine.
- UNN's name, logo and statues belong to others. Ask the university before a public or paid release.

## Work in stages
Finish and test one stage before starting the next: (1) correct buildings from photos, (2) one hostel room and one lecture hall inside, (3) other students and shuttles, (4) day clock, lectures, food, money and energy, (5) tasks and story.

## Good next steps
1. Replace the Main Gate, library, a hostel and a staff house with models based on Paul's photos.
2. Add interiors for a hostel room and a lecture hall.
3. Online play works (see above). Next: ride along in a friend's car, races, the chosen look for the player's own body.
4. Lectures, food, money and energy exist (`study.gd`). Football exists (`football.gd`). Next: races and football against friends online, real timetable and prices from Paul.

## Trial copy (1 January 2027)

- Export preset `Trial` makes a second APK with the feature `trial` (same package, version and signature as the full one): `godot --headless --path android --export-release Trial <file>.apk`. Only then does `hud.gd` add `android/trial.gd`, which lets the game open for `DAYS` (.5, so 12 hours) from the first opening and then shows a lock with a number. A code made from that number opens it for 1, 2, 7 or 30 days or for ever, once, on that phone.
- `android/trial.key` makes the codes. It is not in Git (this repository is public) and must stay the same, or codes for copies already sent stop working. Paul's private page "Trial unlock codes" holds it too. Never put it in a full version, a commit or a public page.
- Known limits: clearing the app's data or reinstalling starts the 12 hours again. Turning the clock back does not help.
- `tests/trial.gd` checks all of this.
