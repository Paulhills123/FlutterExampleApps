// UNN Campus Life: the online server. Every phone sends where its player is; this passes it on to the players nearby.
// Nothing is stored and no address is written down. Rules are in README.md. The same rules for a game on one Wi-Fi are in ../android/relay.gd.
const http = require('http'), { WebSocketServer } = require('ws');
const PORT = process.env.PORT || 8080, BEAT = 125, NEAR = 260, SEEN = 24, ROOM = 40, ALL = +process.env.MAX_PLAYERS || 200, PER_HOME = 100, SIZE = 16, SAYINGS = 8;
const RUDE = /fuck|shit|bitch|cunt|nigg|pussy|dick|porn|rape|slut|whore|ashawo|olosho/i;
const rooms = new Map(), homes = new Map(), live = new Set(); let count = 0;

const web = http.createServer((q, r) => { r.writeHead(q.url === '/' ? 200 : 404, { 'content-type': 'text/plain; charset=utf-8', 'cache-control': 'no-store' }); r.end(q.url === '/' ? `UNN Campus Life server is on. Players now: ${count}\n` : 'Nothing here\n'); });
const wss = new WebSocketServer({ server: web, maxPayload: 400, perMessageDeflate: false });
const tell = (p, o) => { if (p.ws.readyState === 1) p.ws.send(typeof o === 'string' ? o : JSON.stringify(o)); };
const all = (room, o, but) => { const s = JSON.stringify(o); for (const p of room.players.values()) if (p !== but) tell(p, s); };
const refuse = (p, why) => { tell(p, { t: 'no', why }); p.ws.close(); };

function name(s) { s = String(s ?? '').normalize('NFKC').replace(/[^\p{L}\p{M}\p{N} ._-]/gu, '').replace(/\s+/g, ' ').trim(); s = [...s].slice(0, 14).join('').trim(); return !s || RUDE.test(s.replace(/[^\p{L}]/gu, '')) ? 'Student' : s; }
function find(code, world) { // a private room for a code, otherwise the first public campus with space
  if (code) { const k = 'code ' + code; if (!rooms.has(k)) rooms.set(k, { k, world, players: new Map(), next: 1 }); return rooms.get(k); }
  for (let i = 1; ; i++) { const k = `campus ${world} ${i}`; if (!rooms.has(k)) rooms.set(k, { k, world, players: new Map(), next: 1 }); if (rooms.get(k).players.size < ROOM) return rooms.get(k); }
}
function join(p, m) {
  const code = String(m.room ?? '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 10), world = String(m.world ?? '').replace(/[^0-9.]/g, '').slice(0, 12);
  if (m.v !== 1) return refuse(p, 'Please get the newest version of the game.');
  if (count >= ALL) return refuse(p, 'The campus is full right now. Try again soon.');
  const room = find(code, world);
  if (room.world !== world) return refuse(p, 'Your friends have another version of the game. Everybody needs the same one.');
  if (room.players.size >= ROOM) return refuse(p, 'That game is full.');
  while (room.players.has(room.next)) room.next = room.next % 65000 + 1;
  p.id = room.next; room.next = room.next % 65000 + 1; p.name = name(m.name); p.look = [0, 1].map(i => Math.max(0, Math.min(i ? 13 : 4, Math.floor(Number(m.look?.[i])) || 0)));
  tell(p, { t: 'you', id: p.id, players: [...room.players.values()].map(q => [q.id, q.name, ...q.look]) });
  room.players.set(p.id, p); p.room = room; count++; all(room, { t: 'in', p: [p.id, p.name, ...p.look] }, p);
}
function leave(p) { const r = p.room; if (!r) return; p.room = null; count--; r.players.delete(p.id); all(r, { t: 'out', id: p.id }); if (!r.players.size) rooms.delete(r.k); }

wss.on('connection', (ws, q) => {
  // the address is only counted while the player is connected, so that one computer cannot fill the server
  const home = String(q.headers['x-forwarded-for'] || q.socket.remoteAddress).split(',')[0].trim(), n = (homes.get(home) || 0) + 1; homes.set(home, n);
  const p = { ws, room: null, at: null, fresh: false, heard: Date.now(), n: 0 }; live.add(p);
  ws.on('error', () => {}); ws.on('close', () => { live.delete(p); leave(p); const k = homes.get(home) - 1; if (k > 0) homes.set(home, k); else homes.delete(home); });
  if (n > PER_HOME) return refuse(p, 'Too many players from one place.');
  p.born = setTimeout(() => { if (!p.room) ws.terminate(); }, 10000);
  ws.on('message', (d, binary) => {
    p.heard = Date.now(); if (++p.n > 30) return ws.terminate(); // reset every second
    if (binary) {
      if (!p.room || d.length !== SIZE) return; const x = d.readFloatLE(0), y = d.readFloatLE(4); if (!(Math.abs(x) < 9999 && Math.abs(y) < 9999)) return;
      p.at = Buffer.from(d); p.x = x; p.y = y; p.fresh = true; return;
    }
    let m; try { m = JSON.parse(d); } catch { return; } if (!m || typeof m !== 'object') return;
    if (m.t === 'hi' && !p.room) { clearTimeout(p.born); join(p, m); }
    else if (m.t === 'say' && p.room && Number.isInteger(m.k) && m.k >= 0 && m.k < SAYINGS && Date.now() - (p.said || 0) > 900) { p.said = Date.now(); all(p.room, { t: 'say', id: p.id, k: m.k }, p); }
  });
});

let beat = 0;
setInterval(() => {
  beat++; const again = beat % 16 === 0, far = beat % 24 === 0; // again: also those who stand still. far: a list of where everybody is
  for (const room of rooms.values()) {
    const on = [...room.players.values()].filter(p => p.at);
    if (far && room.players.size > 1) { const b = Buffer.alloc(1 + on.length * 6); b[0] = 2; on.forEach((p, i) => { b.writeUInt16LE(p.id, 1 + i * 6); b.writeInt16LE(Math.round(p.x), 3 + i * 6); b.writeInt16LE(Math.round(p.y), 5 + i * 6); }); for (const p of room.players.values()) if (p.ws.readyState === 1) p.ws.send(b); }
    for (const p of on) {
      if (p.ws.readyState !== 1 || p.ws.bufferedAmount > 20000) continue; // a slow phone skips a beat
      let l = []; for (const q of on) if (q !== p) { const e = (q.x - p.x) ** 2 + (q.y - p.y) ** 2; if (e < NEAR * NEAR) l.push([e, q]); }
      if (l.length > SEEN) l = l.sort((a, b) => a[0] - b[0]).slice(0, SEEN);
      l = l.filter(e => again || e[1].fresh); if (!l.length) continue;
      const b = Buffer.alloc(1 + l.length * (SIZE + 2)); b[0] = 1; l.forEach(([, q], i) => { b.writeUInt16LE(q.id, 1 + i * (SIZE + 2)); q.at.copy(b, 3 + i * (SIZE + 2)); }); p.ws.send(b);
    }
    for (const p of on) p.fresh = false;
  }
  if (beat % 8 === 0) for (const p of live) { p.n = 0; if (Date.now() - p.heard > 30000) p.ws.terminate(); } // drop phones that went silent
}, BEAT);
web.listen(PORT, () => console.log('ready on port ' + PORT));
