// Drives the real launcher window against a real backend. Needs a display (xvfb-run) and BACKEND=path to globe-backend.
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import { _electron } from 'playwright-core';

const root = path.resolve(import.meta.dirname, '..'), be = process.env.BACKEND, shots = process.env.SHOTS;
const tmp = await fs.mkdtemp(path.join(os.tmpdir(), 'globe-e2e-')), data = path.join(tmp, 'data'), url = 'http://127.0.0.1:8799';
const cli = (...a) => execFileSync(be, ['--data', data, ...a]).toString().trim();
await fs.cp(path.join(root, 'src'), path.join(tmp, 'app/src'), { recursive: true });
await fs.copyFile(path.join(root, 'package.json'), path.join(tmp, 'app/package.json'));
await fs.writeFile(path.join(tmp, 'app/src/config.json'), JSON.stringify({ backendUrl: url, publicKeys: [cli('public-key')] }));
await fs.mkdir(path.join(data, 'news'), { recursive: true });
await fs.writeFile(path.join(data, 'news/2026-12-25-hello.md'), '# The prototype is on its way\n\nGlobe is now **its own game**. <img src=x onerror=alert(1)>\n\n- Two planets\n- One server\n\n[Read more](https://example.com) or [not this](javascript:alert(1))');
const game = path.join(tmp, 'game'), out = path.join(tmp, 'ran.txt'), crash = path.join(tmp, 'crash');
await fs.mkdir(game);
const release = async (v) => {
  await fs.writeFile(path.join(game, 'Globe.x86_64'), `#!/bin/sh\n# ${v}\nt="${out}.tmp$$"; env | grep GLOBE_ > "$t"; pwd >> "$t"; echo "args:$*" >> "$t"; case "$*" in *--split*) mv "$t" "${out}.$4";; *) mv "$t" "${out}";; esac; [ -e "${crash}" ] && kill -SEGV $$; sleep 1\n`);
  cli('release', '--platform', 'linux', '--version', v, '--exe', 'Globe.x86_64', '--dir', game, '--notes', 'Swimming is in.');
};
await fs.writeFile(path.join(game, 'Globe.pck'), Buffer.alloc(300e6, 'voxels'));
await release('0.1.0');
await fs.mkdir(path.join(tmp, 'profile')); await fs.writeFile(path.join(tmp, 'profile/welcome.json'), '{}'); // the welcome has its own test, welcome.js
let server;
const up = async () => { server = spawn(be, ['--data', data, 'serve', '--addr', '127.0.0.1:8799'], { stdio: ['ignore', 'ignore', process.env.VERBOSE ? 'inherit' : 'ignore'] });
  for (let i = 0; i < 50; i++) { try { await fetch(`${url}/v1/health`); return; } catch { await new Promise((r) => setTimeout(r, 100)); } } throw new Error('backend'); };
await up();
const gl = ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']; // draws without a graphics card
const start = async (...extra) => {
  const app = await _electron.launch({ executablePath: path.join(root, 'node_modules/electron/dist/electron'), args: ['--no-sandbox', ...gl, `--user-data-dir=${path.join(tmp, 'profile')}`, path.join(tmp, 'app'), ...extra] });
  app.process().stderr.on('data', (d) => { if (process.env.VERBOSE) process.stderr.write(d); });
  const w = await app.firstWindow();
  w.setDefaultTimeout(8000);
  w.on('console', (m) => { if (m.type() === 'error' && !m.text().includes('Failed to load resource')) { console.error('CONSOLE', m.text()); process.exitCode = 1; } });
  w.on('pageerror', (e) => { console.error('PAGE ERROR', e); process.exitCode = 1; });
  return [app, w];
};
/** A plain colour PNG, like the ones the game sends. */
const png = (width, height, at) => {
  const rows = Buffer.concat(Array.from({ length: height }, (_, y) => Buffer.from([0, ...Array.from({ length: width }, (_, x) => at(x, y)).flat()])));
  const part = (type, d) => { const b = Buffer.concat([Buffer.from(type), d]), n = Buffer.alloc(4), c = Buffer.alloc(4); n.writeUInt32BE(d.length); c.writeUInt32BE(zlib.crc32(b)); return Buffer.concat([n, b, c]); };
  const h = Buffer.alloc(13); h.writeUInt32BE(width); h.writeUInt32BE(height, 4); h.set([8, 2], 8);
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', h), part('IDAT', zlib.deflateSync(rows)), part('IEND', Buffer.alloc(0))]);
};
const pause = (ms) => new Promise((r) => setTimeout(r, ms));
const shot = async (w, n) => { if (shots) await w.screenshot({ path: path.join(shots, `${n}.png`) }); };
let [app, w] = await start();
try {
  await w.getByRole('heading', { name: 'Sign in' }).waitFor(); await shot(w, '1-signin');
  await w.locator('#auth').getByLabel('Username').fill('Jose'); await w.locator('#auth').getByLabel('Password').fill('wrong password'); await w.keyboard.press('Enter');
  await w.getByText("don't match").waitFor();
  await w.getByRole('button', { name: 'Create an account' }).click();
  await w.locator('#auth').getByLabel(/Password/).fill('voxel planet 9'); await w.getByRole('button', { name: 'Create account' }).click();
  await w.getByText('Save your recovery code').waitFor(); await shot(w, '2-code');
  const code = await w.locator('#code').textContent();
  await w.keyboard.press('Escape'); assert.ok(await w.locator('#code-dialog').isVisible());
  await w.getByRole('button', { name: 'I saved it' }).click();
  await w.getByText("haven't landed").first().waitFor(); await pause(1500); await shot(w, '3-new-player');

  await w.getByRole('button', { name: 'Install' }).click();
  await w.getByRole('button', { name: 'Pause' }).click({ timeout: 4000 });
  await w.getByRole('button', { name: 'Resume download' }).waitFor(); await shot(w, '4-paused');
  await w.getByRole('button', { name: 'Resume download' }).click();
  await w.locator('#bar-text', { hasText: ' of ' }).waitFor({ state: 'attached' }); // a fast disk is done before anybody sees it
  await shot(w, '5-download');
  await w.getByRole('button', { name: 'Play', exact: true }).waitFor({ timeout: 30000 });

  const id = cli('user', 'list').split(/\s+/)[2], key = await fs.readFile(path.join(data, 'main-server.key'), 'utf8');
  execFileSync(process.execPath, [path.join(root, 'test/seed.js'), url, key, id]);
  const cert = execFileSync('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', '/dev/null', '-subj', '/CN=globe-server'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] });
  assert.equal((await fetch(`${url}/v1/server/cert`, { method: 'PUT', headers: { Authorization: `Bearer ${key}` }, body: JSON.stringify({ pem: cert }) })).status, 200);
  await w.getByRole('button', { name: 'Play', exact: true }).click();
  let env;
  for (let i = 0; i < 80 && !env; i++) { env = await fs.readFile(out, 'utf8').catch(() => null); await new Promise((r) => setTimeout(r, 100)); }
  const token = env.match(/GLOBE_PLAY_TOKEN=(\S+)/)[1];
  assert.equal(await fs.readFile(env.match(/GLOBE_SERVER_CERT=(.+)/)[1], 'utf8'), cert);
  assert.match(env, /GLOBE_SERVER=127\.0\.0\.1:24565/); assert.match(env, /versions\/1\nargs:\n$/); assert.doesNotMatch(env, /gr_|ga_/);
  const red = await (await fetch(`${url}/v1/server/redeem`, { method: 'POST', headers: { Authorization: `Bearer ${key}` }, body: JSON.stringify({ token }) })).json();
  assert.deepEqual(red, { player_id: id, username: 'Jose', role: 'player' });
  await w.getByRole('button', { name: 'Play', exact: true }).waitFor();
  await w.getByText('3 players').waitFor(); await w.locator('#mapped', { hasText: /uncovered \d+ areas/ }).waitFor(); await w.locator('#w-name', { hasText: 'Earth' }).waitFor(); await pause(1500); await shot(w, '6-home');

  // The map: the same world, then its moon, everything, and back down to the ground.
  const card = (name) => w.locator('#c-name', { hasText: name }).waitFor(), dock = w.locator('#dock');
  await w.getByRole('button', { name: 'Map', exact: true }).click(); await card('Earth'); await pause(700); await shot(w, '7a-map-flying'); await pause(3500); await shot(w, '7b-map');
  await w.locator('.tag.you').waitFor();
  assert.ok(await dock.getByRole('button', { name: 'Luna' }).isVisible()); assert.ok(!(await dock.getByRole('button', { name: 'Ashka' }).isVisible()));
  await w.getByRole('button', { name: 'Find me' }).click(); await pause(4500); await w.locator('.tag.place span', { hasText: 'Old Harbor' }).waitFor(); await shot(w, '8-ground');
  // Land: the own nation, plot and bed, and a neighbour whose land was explored. Never a word about land nobody has shown them.
  await w.getByRole('button', { name: 'My nation' }).click(); await pause(3500); await w.locator('.tag.nation span', { hasText: 'Atlantis' }).waitFor(); assert.equal(await w.locator('.tag.nation canvas').count(), 1); await shot(w, '8b-nation');
  await w.getByRole('button', { name: 'My plot' }).click(); await pause(3000); await w.locator('.tag.plot span', { hasText: 'Your plot' }).waitFor({ state: 'attached' }); await w.locator('.tag.bed span', { hasText: 'Home' }).waitFor({ state: 'attached' }); await w.locator('.tag.plot span', { hasText: "Ben's land" }).waitFor(); await shot(w, '8c-plot');
  await w.getByRole('button', { name: 'My home' }).click(); await card('Earth');
  assert.ok(!JSON.stringify(await w.evaluate(() => window.globe.call('map', 'earth', 0, ''))).includes('Faraway'));
  await dock.getByRole('button', { name: 'Luna' }).click(); await card('Luna'); await w.getByText('uncovered 1 area').first().waitFor(); await pause(4000); await shot(w, '9-luna');
  await dock.getByRole('button', { name: 'Oruna' }).click(); await card('Oruna'); await w.locator('#c-seen', { hasText: "haven't been here" }).waitFor(); await pause(4500); await shot(w, '9b-oruna');
  assert.ok(await dock.getByRole('button', { name: 'Ashka' }).isVisible());
  await w.keyboard.press('Escape'); await card('All worlds'); await pause(4500); await shot(w, '9c-universe');
  await w.locator('.tag.body', { hasText: 'Mirel' }).click(); await card('Mirel');
  await dock.getByRole('button', { name: 'Earth' }).click(); await card('Earth'); await pause(4000);
  const box = await w.locator('#space').boundingBox(); await w.mouse.move(box.width / 2, box.height / 2); await w.mouse.down(); await w.mouse.move(box.width / 2 + 160, box.height / 2 + 40, { steps: 5 }); await w.mouse.up();
  for (let i = 0; i < 14; i++) { await w.mouse.wheel(0, 400); await pause(120); }
  await card('All worlds'); await w.keyboard.press('Escape'); await w.locator('#play').waitFor();
  await w.getByRole('button', { name: 'News' }).click(); await w.getByText('Two planets').waitFor(); await pause(1500); await shot(w, '10-news');
  assert.equal(await w.locator('article img').count(), 0); assert.equal(await w.locator('article .link').count(), 1);
  await w.getByRole('button', { name: 'Jose' }).click(); await w.getByText('Atlantis').waitFor(); await shot(w, '11-profile');
  await w.getByRole('button', { name: 'Settings' }).click(); await pause(1200); await shot(w, '12-settings');
  assert.equal(await w.locator('#page-settings input').count(), 0); assert.equal((await w.evaluate(() => window.globe.call('setBackend', 'http://127.0.0.1:1').catch(() => 'refused'))), 'refused');
  // The window has no way to reach tokens or Node.
  assert.deepEqual(await w.evaluate(() => [typeof require, typeof process, Object.keys(window.globe)]), ['undefined', 'undefined', ['call', 'on']]);
  assert.ok(!(await w.evaluate(async () => JSON.stringify(await window.globe.call('start')))).includes('gr_'));
  await app.close();

  // An address saved by an older launcher is ignored; the switch for testing gets its own sign-in.
  await fs.writeFile(path.join(tmp, 'profile/settings.json'), JSON.stringify({ backendUrl: 'http://127.0.0.1:1' }));
  [app, w] = await start('--globe-address=http://127.0.0.1:8798');
  assert.deepEqual(await w.evaluate(async () => { const s = (await window.globe.call('start')).ok; return [s.testing, s.signedIn]; }), ['http://127.0.0.1:8798', false]);
  await app.close();

  // Damage a file, publish an update, start again: signs in, updates by itself, repairs.
  await release('0.1.1');
  [app, w] = await start();
  const stays = await w.evaluate(async () => (await window.globe.call('start')).ok.signedIn);
  console.log('stays signed in on this machine:', stays);
  if (!stays) { await w.locator('#auth').getByLabel('Username').fill('jose'); await w.locator('#auth').getByLabel('Password').fill('voxel planet 9'); await w.keyboard.press('Enter'); }
  await w.locator('#status', { hasText: 'Version 0.1.1' }).waitFor({ timeout: 20000 });
  await fs.appendFile(path.join(tmp, 'profile/game/versions/2/Globe.x86_64'), 'echo evil');
  await fs.rm(out);
  await w.getByRole('button', { name: 'Play', exact: true }).click();
  await w.getByRole('button', { name: 'Repair', exact: true }).click();
  await w.getByRole('button', { name: 'Play', exact: true }).waitFor({ timeout: 20000 });
  await assert.rejects(fs.stat(out));

  // The game crashes before its own code runs: the player is told, and the next start is in the simpler graphics mode until that doesn't help.
  const playButton = w.getByRole('button', { name: 'Play', exact: true }), runs = async (says) => {
    await fs.rm(out, { force: true }); await playButton.click(); for (let i = 0; i < 80 && !(await fs.stat(out).catch(() => null)); i++) await pause(100);
    await pause(1800); await playButton.waitFor(); await w.locator('#status', { hasText: says }).waitFor(); return (await fs.readFile(out, 'utf8')).match(/args:(.*)\n/)[1];
  };
  await fs.writeFile(crash, '');
  assert.equal(await runs('Press Play to try again with simpler graphics.'), ''); await shot(w, '12a-crashed'); await fs.rm(crash);
  assert.equal(await runs('Version 0.1.1'), '--rendering-method gl_compatibility'); await fs.writeFile(crash, '');
  assert.equal(await runs('Try repairing'), '--rendering-method gl_compatibility'); await fs.rm(crash);
  assert.equal(await runs('Version 0.1.1'), '');

  // Split screen: hidden for a game that is too old for it, then two games start, each with its own player's pass.
  assert.ok(await w.locator('#split').isHidden());
  await release('0.8.0'); await fs.rm(out, { force: true }); await playButton.click(); // out while the window was open: Play brings it first
  await w.locator('#status', { hasText: 'Version 0.8.0' }).waitFor({ timeout: 20000 }); await assert.rejects(fs.stat(out));
  await app.close(); [app, w] = await start();
  const again = async () => { if (!stays) { await w.locator('#auth').getByLabel('Username').fill('jose'); await w.locator('#auth').getByLabel('Password').fill('voxel planet 9'); await w.keyboard.press('Enter'); } };
  await again(); await w.locator('#status', { hasText: 'Version 0.8.0' }).waitFor({ timeout: 20000 });
  const both = w.locator('#split-dialog'), open = () => w.getByRole('button', { name: 'Split screen' }).click();
  await open(); await pause(300); await shot(w, '12g-split-new'); assert.ok(await both.getByRole('button', { name: 'Play together' }).isDisabled());
  await both.getByLabel('Username').fill('JOSE'); await both.getByLabel('Password').fill('voxel planet 9'); await w.keyboard.press('Enter');
  await both.getByText('needs their own account').waitFor();
  await both.getByRole('button', { name: 'Create an account' }).click();
  await both.getByLabel('Username').fill('Robin'); await both.getByLabel(/Password/).fill('second planet 8'); await w.keyboard.press('Enter');
  await w.getByText('Save your recovery code').waitFor(); await w.getByRole('button', { name: 'I saved it' }).click();
  await both.locator('#d-two', { hasText: 'Robin' }).waitFor(); await shot(w, '12h-split-ready');
  for (const how of ['both', 'one']) { // the second time the games crash, and the player is told once
    for (const n of [1, 2]) await fs.rm(`${out}.${n}`, { force: true });
    if (how === 'one') { await fs.writeFile(crash, ''); await open(); }
    await both.getByRole('button', { name: 'Play together' }).click();
    const envs = [];
    for (const n of [1, 2]) { for (let i = 0; i < 80 && !(await fs.stat(`${out}.${n}`).catch(() => null)); i++) await pause(100); await pause(50); envs.push(await fs.readFile(`${out}.${n}`, 'utf8')); }
    const get = (k) => envs.map((e) => e.match(new RegExp(`${k}=(\\S+)`))[1]), names = [];
    assert.deepEqual(get('GLOBE_PLAYER_NAME'), ['Jose', 'Robin']);
    for (const t of get('GLOBE_PLAY_TOKEN')) names.push((await (await fetch(`${url}/v1/server/redeem`, { method: 'POST', headers: { Authorization: `Bearer ${key}` }, body: JSON.stringify({ token: t }) })).json()).username);
    assert.deepEqual(names, ['Jose', 'Robin']);
    const args = envs.map((e) => e.match(/args:(.*)\n/)[1]);
    args.forEach((a, i) => assert.match(a, new RegExp(`^--windowed -- --split ${i + 1} --split-link \\d+,\\d+ --share 2$`)));
    assert.equal(args[0].split(' ')[5], args[1].split(' ')[5]); assert.doesNotMatch(args.join(), /gp_|gr_|ga_/);
    await w.getByRole('button', { name: 'Play', exact: true }).waitFor(); await w.locator('#status', { hasText: how === 'one' ? 'Globe closed while starting' : 'Version 0.8.0' }).waitFor();
  }
  await fs.rm(crash); await fs.rm(path.join(tmp, 'profile/simple-graphics.json'), { force: true });
  assert.ok(!(await fs.readFile(path.join(tmp, 'profile/session-2.json'), 'utf8').catch(() => '')).match(/gr_|ga_/));
  await open(); await both.getByRole('button', { name: 'Use another account' }).click(); await both.getByLabel('Username').waitFor(); await both.getByRole('button', { name: 'Close' }).click();

  // The game server describes its worlds itself: a new name, a new picture, and a player docked at the station.
  const put = async (p, body, method = 'PUT') => { const r = await fetch(url + p, { method, headers: { Authorization: `Bearer ${key}` }, body: Buffer.isBuffer(body) ? body : JSON.stringify(body) }); assert.equal(r.status, 200, await r.text()); };
  const { DEFAULT } = await import('../src/ui/space/universe.js');
  await put('/v1/server/universe', { ...DEFAULT, bodies: DEFAULT.bodies.map((b) => (b.id === 'oruna' ? { ...b, name: 'New Oruna' } : b)) });
  await put('/v1/server/worlds/luna/orbit', png(256, 128, (x, y) => ((x >> 4) + (y >> 4)) % 2 ? [230, 60, 60] : [250, 240, 230]));
  await put('/v1/server/worlds/luna/glow', png(256, 128, (x, y) => (x % 32 === 8 && y % 32 === 8 ? [255, 190, 90] : [0, 0, 0])));
  await put('/v1/server/worlds/meridian', { name: 'Meridian Station', width: 256, depth: 256, wraps_x: false, order: 9 });
  await put(`/v1/server/players/${id}/summary`, { world: 'luna', x: 5000, z: 9000 }); await put(`/v1/server/players/${id}/summary`, { world: 'meridian', x: 1, z: 1 });
  await app.close(); [app, w] = await start();
  if (!stays) { await w.locator('#auth').getByLabel('Username').fill('jose'); await w.locator('#auth').getByLabel('Password').fill('voxel planet 9'); await w.keyboard.press('Enter'); }
  await w.locator('#w-name', { hasText: 'Luna' }).waitFor(); await w.getByText("You're docked at Meridian Station.").waitFor();
  await w.locator('#dock button', { hasText: 'New Oruna' }).waitFor({ state: 'attached' }); await pause(3500); await shot(w, '12b-server-worlds');

  // They leave the game in the middle of a flight: the ship is on the home screen, where it was.
  const news = w.getByRole('button', { name: 'News' }), home = w.getByRole('button', { name: 'Home', exact: true }), flying = { item: 'ship_heron', name: 'Heron', near: 'luna', frame: 'space', pos: [-19000, 9000, 14000], q: [0, 0.6, 0, 0.8] };
  await put(`/v1/server/players/${id}/summary`, { ship: flying });
  await news.click(); await home.click(); await w.getByText("You're aboard the Heron, 12,710 blocks up.").waitFor(); await pause(4500); await shot(w, '12c-ship');
  await w.mouse.move(850, 380); await w.mouse.down(); await w.mouse.move(700, 330, { steps: 6 }); await w.mouse.up(); await pause(300); await shot(w, '12d-ship-turned');
  await w.getByRole('button', { name: 'Map', exact: true }).click(); await w.locator('#c-name', { hasText: 'Luna' }).waitFor(); await pause(4500);
  await w.locator('.tag.you', { hasText: 'Your ship' }).waitFor({ state: 'attached' }); await shot(w, '12e-ship-on-map');
  await put(`/v1/server/players/${id}/summary`, { ship: null }); await home.click(); await w.getByText("You're docked at Meridian Station.").waitFor(); await pause(3500); await shot(w, '12f-ship-gone');

  // Backend down, then recovery from another computer signs this one out.
  server.kill(); await new Promise((r) => server.once('exit', r));
  await w.getByRole('button', { name: 'News' }).click(); await w.getByRole('button', { name: 'Home', exact: true }).click();
  await w.locator('#server', { hasText: "Can't reach" }).waitFor(); await shot(w, '13-offline');
  await up();
  const rec = await fetch(`${url}/v1/auth/recover`, { method: 'POST', body: JSON.stringify({ username: 'Jose', recovery_code: code, new_password: 'another pass 1' }) });
  assert.equal(rec.status, 200);
  await w.getByRole('button', { name: 'Jose' }).click();
  await w.getByRole('heading', { name: 'Sign in' }).waitFor(); await shot(w, '14-signed-out');
  console.log('E2E PASSED');
} catch (e) { console.error(e); await shot(w, 'fail').catch(() => {}); process.exitCode = 1; } finally {
  await app.close().catch(() => {}); server.kill(); await fs.rm(tmp, { recursive: true, force: true });
}
