// Drives the real launcher window against a real backend. Needs a display (xvfb-run) and BACKEND=path to globe-backend.
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { _electron } from 'playwright-core';

const root = path.resolve(import.meta.dirname, '..'), be = process.env.BACKEND, shots = process.env.SHOTS;
const tmp = await fs.mkdtemp(path.join(os.tmpdir(), 'globe-e2e-')), data = path.join(tmp, 'data'), url = 'http://127.0.0.1:8799';
const cli = (...a) => execFileSync(be, ['--data', data, ...a]).toString().trim();
await fs.cp(path.join(root, 'src'), path.join(tmp, 'app/src'), { recursive: true });
await fs.copyFile(path.join(root, 'package.json'), path.join(tmp, 'app/package.json'));
await fs.writeFile(path.join(tmp, 'app/src/config.json'), JSON.stringify({ backendUrl: url, publicKeys: [cli('public-key')] }));
await fs.mkdir(path.join(data, 'news'), { recursive: true });
await fs.writeFile(path.join(data, 'news/2026-12-25-hello.md'), '# The prototype is on its way\n\nGlobe is now **its own game**. <img src=x onerror=alert(1)>\n\n- Two planets\n- One server\n\n[Read more](https://example.com) or [not this](javascript:alert(1))');
const game = path.join(tmp, 'game'), out = path.join(tmp, 'ran.txt');
await fs.mkdir(game);
const release = async (v) => {
  await fs.writeFile(path.join(game, 'Globe.x86_64'), `#!/bin/sh\n# ${v}\nenv | grep GLOBE_ > "${out}.tmp"; pwd >> "${out}.tmp"; mv "${out}.tmp" "${out}"; sleep 1\n`);
  cli('release', '--platform', 'linux', '--version', v, '--exe', 'Globe.x86_64', '--dir', game, '--notes', 'Swimming is in.');
};
await fs.writeFile(path.join(game, 'Globe.pck'), Buffer.alloc(300e6, 'voxels'));
await release('0.1.0');
let server;
const up = async () => { server = spawn(be, ['--data', data, 'serve', '--addr', '127.0.0.1:8799'], { stdio: ['ignore', 'ignore', process.env.VERBOSE ? 'inherit' : 'ignore'] });
  for (let i = 0; i < 50; i++) { try { await fetch(`${url}/v1/health`); return; } catch { await new Promise((r) => setTimeout(r, 100)); } } throw new Error('backend'); };
await up();
const start = async () => {
  const app = await _electron.launch({ executablePath: path.join(root, 'node_modules/electron/dist/electron'), args: ['--no-sandbox', `--user-data-dir=${path.join(tmp, 'profile')}`, path.join(tmp, 'app')] });
  app.process().stderr.on('data', (d) => { if (process.env.VERBOSE) process.stderr.write(d); });
  const w = await app.firstWindow();
  w.setDefaultTimeout(8000);
  w.on('pageerror', (e) => { console.error('PAGE ERROR', e); process.exitCode = 1; });
  return [app, w];
};
const shot = async (w, n) => { if (shots) await w.screenshot({ path: path.join(shots, `${n}.png`) }); };
let [app, w] = await start();
try {
  await w.getByRole('heading', { name: 'Sign in' }).waitFor(); await shot(w, '1-signin');
  await w.getByLabel('Username').fill('Jose'); await w.getByLabel('Password').fill('wrong password'); await w.keyboard.press('Enter');
  await w.getByText("don't match").waitFor();
  await w.getByRole('button', { name: 'Create an account' }).click();
  await w.getByLabel(/Password/).fill('voxel planet 9'); await w.getByRole('button', { name: 'Create account' }).click();
  await w.getByText('Save your recovery code').waitFor(); await shot(w, '2-code');
  const code = await w.locator('#code').textContent();
  await w.keyboard.press('Escape'); assert.ok(await w.locator('#code-dialog').isVisible());
  await w.getByRole('button', { name: 'I saved it' }).click();
  await w.getByText('all clouds').first().waitFor(); await shot(w, '3-new-player');

  await w.getByRole('button', { name: 'Install' }).click();
  await w.getByRole('button', { name: 'Pause' }).click({ timeout: 4000 });
  await w.getByRole('button', { name: 'Resume download' }).waitFor(); await shot(w, '4-paused');
  await w.getByRole('button', { name: 'Resume download' }).click();
  await w.locator('#bar-text', { hasText: ' of ' }).waitFor(); await shot(w, '5-download');
  await w.getByRole('button', { name: 'Play', exact: true }).waitFor({ timeout: 30000 });

  const id = cli('user', 'list').split(/\s+/)[2], key = await fs.readFile(path.join(data, 'main-server.key'), 'utf8');
  execFileSync(process.execPath, [path.join(root, 'test/seed.js'), url, key, id]);
  await w.getByRole('button', { name: 'Play', exact: true }).click();
  let env;
  for (let i = 0; i < 80 && !env; i++) { env = await fs.readFile(out, 'utf8').catch(() => null); await new Promise((r) => setTimeout(r, 100)); }
  const token = env.match(/GLOBE_PLAY_TOKEN=(\S+)/)[1];
  assert.match(env, /GLOBE_SERVER=127\.0\.0\.1:24565/); assert.match(env, /versions\/1\n$/); assert.doesNotMatch(env, /gr_|ga_/);
  const red = await (await fetch(`${url}/v1/server/redeem`, { method: 'POST', headers: { Authorization: `Bearer ${key}` }, body: JSON.stringify({ token }) })).json();
  assert.deepEqual(red, { player_id: id, username: 'Jose', role: 'player' });
  await w.getByRole('button', { name: 'Play', exact: true }).waitFor();
  await w.getByText('3 players').waitFor(); await w.getByText(/uncovered \d+ areas/).waitFor(); await shot(w, '6-home');

  await w.getByRole('button', { name: 'Map' }).click(); await w.getByRole('button', { name: 'Find me' }).waitFor(); await new Promise((r) => setTimeout(r, 400)); await shot(w, '7-map');
  for (let i = 0; i < 6; i++) await w.getByRole('button', { name: 'Zoom out' }).click();
  await new Promise((r) => setTimeout(r, 300)); await shot(w, '8-map-far');
  for (let i = 0; i < 8; i++) await w.getByRole('button', { name: 'Zoom out' }).click();
  await new Promise((r) => setTimeout(r, 300)); await shot(w, '8b-map-world');
  await w.getByRole('button', { name: 'Luna' }).click(); await new Promise((r) => setTimeout(r, 400)); await shot(w, '9-luna');
  await w.getByRole('button', { name: 'News' }).click(); await w.getByText('Two planets').waitFor(); await shot(w, '10-news');
  assert.equal(await w.locator('article img').count(), 0); assert.equal(await w.locator('article .link').count(), 1);
  await w.getByRole('button', { name: 'Jose' }).click(); await w.getByText('Atlantis').waitFor(); await shot(w, '11-profile');
  await w.getByRole('button', { name: 'Settings' }).click(); await shot(w, '12-settings');
  await w.locator('#f-url').fill('http://example.com'); await w.getByRole('button', { name: 'Save address' }).click(); await w.getByText('https://').waitFor();
  // The window has no way to reach tokens or Node.
  assert.deepEqual(await w.evaluate(() => [typeof require, typeof process, Object.keys(window.globe)]), ['undefined', 'undefined', ['call', 'on']]);
  assert.ok(!(await w.evaluate(async () => JSON.stringify(await window.globe.call('start')))).includes('gr_'));
  await app.close();

  // Damage a file, publish an update, start again: signs in, updates by itself, repairs.
  await release('0.1.1');
  [app, w] = await start();
  const stays = await w.evaluate(async () => (await window.globe.call('start')).ok.signedIn);
  console.log('stays signed in on this machine:', stays);
  if (!stays) { await w.getByLabel('Username').fill('jose'); await w.getByLabel('Password').fill('voxel planet 9'); await w.keyboard.press('Enter'); }
  await w.locator('#status', { hasText: 'Version 0.1.1' }).waitFor({ timeout: 20000 });
  await fs.appendFile(path.join(tmp, 'profile/game/versions/2/Globe.x86_64'), 'echo evil');
  await fs.rm(out);
  await w.getByRole('button', { name: 'Play', exact: true }).click();
  await w.getByRole('button', { name: 'Repair', exact: true }).click();
  await w.getByRole('button', { name: 'Play', exact: true }).waitFor({ timeout: 20000 });
  await assert.rejects(fs.stat(out));

  // Backend down, then recovery from another computer signs this one out.
  server.kill(); await new Promise((r) => server.once('exit', r));
  await w.getByRole('button', { name: 'News' }).click(); await w.getByRole('button', { name: 'Home' }).click();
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
