// Fills a test backend with a pretend player's discoveries. Usage: node seed.js URL SERVER_KEY PLAYER_ID
const [url, key, player] = process.argv.slice(2);
const send = async (method, path, body) => {
  const r = await fetch(url + path, { method, headers: { Authorization: `Bearer ${key}` }, body: JSON.stringify(body) });
  if (!r.ok) throw new Error(`${path}: ${r.status} ${await r.text()}`);
};
await send('PUT', '/v1/server/worlds/earth', { name: 'Earth', width: 315392, depth: 157696, wraps_x: true, order: 1 });
await send('PUT', '/v1/server/worlds/luna', { name: 'Luna', width: 78848, depth: 39424, wraps_x: true, order: 2 });
const pal = [[38, 98, 168], [52, 126, 190], [226, 205, 142], [98, 162, 72], [66, 128, 58], [122, 118, 124], [240, 244, 248]];
const h = (x, z) => Math.sin(x / 41) * 0.6 + Math.sin(z / 33 + 1) * 0.6 + Math.sin((x + z) / 17) * 0.3 + Math.sin(x / 7 - z / 9) * 0.12;
const cells = [];
let cx = 1170, cz = 890;
for (let i = 0; i < 260; i++) { // a wandering walk that sees 2 cells around
  cx += [1, 0, 1, 0, -1][(i * 7) % 5]; cz += [0, 1, 0, -1, 0, 1][(i * 11) % 6];
  for (let x = -2; x <= 2; x++) for (let z = -2; z <= 2; z++) if (x * x + z * z < 7) cells.push(`${cx + x},${cz + z}`);
}
const list = [...new Set(cells)].map((s) => s.split(',').map(Number));
const tile = (x, z) => {
  const b = Buffer.alloc(768);
  for (let j = 0; j < 16; j++) for (let i = 0; i < 16; i++) {
    const X = x * 16 + i, Z = z * 16 + j, v = h(X, Z), c = pal[Math.max(0, Math.min(6, Math.floor((v + 1.1) * 3.1)))];
    const s = 1 + (h(X, Z) - h(X - 1, Z - 1)) * 1.4;
    c.forEach((q, n) => { b[(j * 16 + i) * 3 + n] = Math.max(0, Math.min(255, q * s)); });
  }
  return { x, z, rgb: b.toString('base64') };
};
for (let i = 0; i < list.length; i += 200) {
  await send('POST', '/v1/server/worlds/earth/tiles', { tiles: list.slice(i, i + 200).map(([x, z]) => tile(x, z)) });
  await send('POST', `/v1/server/players/${player}/discoveries`, { world: 'earth', cells: list.slice(i, i + 200) });
}
await send('POST', '/v1/server/worlds/luna/tiles', { tiles: [tile(10, 10)] });
await send('POST', `/v1/server/players/${player}/discoveries`, { world: 'luna', cells: [[10, 10]] });
await send('POST', `/v1/server/players/${player}/discoveries`, { world: 'earth', places: [
  { id: 'crash', name: 'Crash site 31', kind: 'crash', x: 1172 * 64, z: 891 * 64 }, { id: 'harbor', name: 'Old Harbor', kind: 'structure', x: (cx - 6) * 64, z: (cz - 1) * 64 }] });
await send('PUT', `/v1/server/players/${player}/summary`, { world: 'earth', x: cx * 64, z: cz * 64, credits: 1250, nation: 'Atlantis', nation_id: '7', bed: { world: 'earth', x: (cx - 3) * 64 + 20, z: (cz - 2) * 64 + 30 }, playtime_s: 9420 });
// Land: the player's nation, their plot, a neighbour, and a nation they have never seen.
const shield = (a, b) => Array.from({ length: 16 }, (_, y) => Array.from({ length: 16 }, (_, x) => (y > 9 && (x < y - 9 || x > 24 - y) ? '------' : Math.abs(x - 7.5) + Math.abs(y - 6.5) < 5 ? b : a)).join(''));
const block = (x, z, w, h) => Array.from({ length: w * h }, (_, i) => [x + (i % w), z + Math.floor(i / w), 15]);
const land = (id, name, color, cells, emblem) => send('PUT', `/v1/server/land/${id}`, { name, color, emblem, land: { earth: cells } });
await send('PUT', '/v1/server/land', { holders: [] });
await land('n:7', 'Atlantis', '#3f86d8', block(cx - 9, cz - 10, 5, 6), shield('3f86d8', 'f2f2ee'));
await land('n:8', 'Farawayland', '#b03a3a', block(200, 200, 6, 6), shield('b03a3a', 'f0c040'));
await land(`p:${player}`, "Jose's land", '#e8923c', block(cx - 3, cz - 2, 1, 1));
await land('p:p_ben', "Ben's land", '#e8923c', [...block(cx, cz + 1, 1, 1), [cx + 1, cz + 1, 5]]);
await send('POST', '/v1/server/heartbeat', { players: 3, max_players: 40, time: 4000 });
console.log(list.length, 'cells');
