# Online server

Passes players' positions between phones. The app's side is `../android/net.gd` (joining, sending, drawing others), `page.gd` (the "Play together" page) and `relay.gd` (the same server inside the app, for one Wi-Fi or hotspot, up to 12 players).

## Switching it on
1. Run it anywhere that gives a public `wss://` address: `npm ci`, `npm start` (Node 20 or newer, port from `PORT`). `/render.yaml` in the root of this repository describes it for Render's free plan.
2. Write the address in `online.json` as `"server": "wss://..."` and push. The app reads that file from GitHub each time somebody joins, so no new APK is needed. If the branch changes, change `WHERE` in `net.gd` and make a new APK.
3. `latest` in `online.json` is the newest version of the app; older ones are told so.

## Rules
- `hi` (version, code, nickname, look) puts a player in a private room for a code, or in the first public campus with space (40 each, 200 in all). Only the same app version meets.
- Every phone sends 16 bytes, 8 times a second, only while something changes. The server passes them to at most 24 players within 260 m. Everybody's rough place goes out every 3 seconds.
- Players can only say the ready phrases (`SAY` in `net.gd`, their number in `SAYINGS`). No free chat, on purpose: nobody is there to moderate it. Nicknames are cut to 14 letters and a short list of rude words is refused.
- Nothing is stored. Internet addresses are only counted while a player is connected (100 at most from one).
- Positions are believed, not checked. Do not build scores or money on them.
- A parked vehicle that a friend drives moves for everybody nearby. Someone who comes later sees it in its old place. Traffic, other students and animals differ on each phone.

## Checks
- `npm test`: the rules, then 80 pretend players.
- `../android/tests/online.gd`: two real copies of the game play together. `../android/tests/friends.gd`: pictures.
