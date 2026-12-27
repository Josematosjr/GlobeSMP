// Plays a made-up welcome film in the real launcher window: shown once, skippable, with and without a donation page.
// Needs a display (xvfb-run) and ffmpeg. FILM=path to another .mp4 (its .vtt beside it), SHOTS=folder for pictures.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs/promises';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { _electron } from 'playwright-core';

const root = path.resolve(import.meta.dirname, '..'), tmp = await fs.mkdtemp(path.join(os.tmpdir(), 'globe-film-')), at = path.join(tmp, 'app'), dir = path.join(at, 'src/ui/welcome');
let donate = 'https://example.com/globe', links = 200;
const server = http.createServer((q, r) => { const ok = q.url === '/v1/links' && links === 200; r.writeHead(ok ? 200 : 404, { 'Content-Type': 'application/json' }); r.end(JSON.stringify(ok ? { donate, youtube: null } : { error: { code: 'none', message: 'None' } })); });
await new Promise((r) => server.listen(0, '127.0.0.1', r));
await fs.cp(path.join(root, 'src'), path.join(at, 'src'), { recursive: true });
await fs.copyFile(path.join(root, 'package.json'), path.join(at, 'package.json'));
await fs.writeFile(path.join(at, 'src/config.json'), JSON.stringify({ backendUrl: `http://127.0.0.1:${server.address().port}`, publicKeys: [] }));
await fs.rm(dir, { recursive: true, force: true });
const film = process.env.FILM ?? path.join(tmp, 'film.mp4');
if (!process.env.FILM) {
  execFileSync('ffmpeg', ['-v', 'error', '-f', 'lavfi', '-i', 'testsrc2=s=1280x720:r=30:d=4', '-f', 'lavfi', '-i', 'sine=440:d=4', '-c:v', 'libx264', '-preset', 'ultrafast', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-movflags', '+faststart', film]);
  await fs.writeFile(path.join(tmp, 'film.vtt'), 'WEBVTT\n\n00:00.000 --> 00:04.000\nHello and welcome.\n');
}
const add = async () => { await fs.mkdir(dir, { recursive: true }); await fs.copyFile(film, path.join(dir, 'film.mp4')); await fs.copyFile(film.replace(/mp4$/, 'vtt'), path.join(dir, 'film.vtt')); };
const shot = async (w, n) => { if (process.env.SHOTS) await w.screenshot({ path: path.join(process.env.SHOTS, `${n}.png`) }); };
const run = async (who, look) => {
  const app = await _electron.launch({ executablePath: path.join(root, 'node_modules/electron/dist/electron'), args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', `--user-data-dir=${path.join(tmp, who)}`, at] });
  try {
    const w = await app.firstWindow(); w.setDefaultTimeout(15000);
    w.on('pageerror', (e) => { console.error('PAGE ERROR', e); process.exitCode = 1; });
    await look(w, app);
  } finally { await app.close(); }
};
const signIn = (w) => w.getByRole('heading', { name: 'Sign in' }).waitFor(), seen = (who) => fs.stat(path.join(tmp, who, 'welcome.json')).then(() => true, () => false);
const time = (w) => w.evaluate(() => document.getElementById('w-film')?.currentTime ?? -1);
const playing = async (w) => { for (let i = 0; i < 100 && (await time(w)) < 0.5; i++) await w.waitForTimeout(100); assert.ok((await time(w)) >= 0.5); };
const never = (who) => run(who, async (w) => { await signIn(w); assert.equal(await w.locator('#welcome').count(), 0); });
try {
  // A launcher without a film shows nothing and remembers nothing, so the player gets it with a later update.
  await never('a'); assert.equal(await seen('a'), false);
  await add();
  await Promise.all([
    run('a', async (w, app) => { // to the end, with a look at the donation page
      await app.evaluate(({ shell }) => { shell.openExternal = async (u) => { globalThis.opened = u; }; });
      await playing(w); await shot(w, '1-film');
      assert.equal(await w.evaluate(() => { const v = document.getElementById('w-film'); return !v.muted && v.textTracks[0].activeCues.length === 1; }), true);
      await w.getByRole('button', { name: 'Support Globe' }).click(); await w.waitForTimeout(300);
      assert.equal(await app.evaluate(() => globalThis.opened), donate); assert.ok(await w.evaluate(() => document.getElementById('w-film').paused));
      await w.evaluate(() => window.dispatchEvent(new Event('focus'))); // back from the browser: it goes on
      assert.ok(!(await w.evaluate(() => document.getElementById('w-film').paused)));
      await w.evaluate(() => { const v = document.getElementById('w-film'); if (v.duration > 6) v.playbackRate = 8; });
      await w.getByRole('heading', { name: 'Welcome to Globe' }).waitFor({ timeout: 60000 }); await w.waitForTimeout(700); await shot(w, '2-end');
      await w.getByRole('button', { name: 'Start exploring' }).click(); await signIn(w);
    }),
    run('b', async (w) => { await playing(w); await w.keyboard.press('Enter'); await signIn(w); }), // the button has the focus
    run('c', async (w) => { await playing(w); }), // closes the launcher in the middle of it
  ]);
  for (const who of ['a', 'b', 'c']) assert.ok(await seen(who), who);
  await Promise.all(['a', 'b', 'c'].map(never));
  links = 404; // no donation page, or an older backend: no button, and the end leads straight on
  await run('d', async (w) => { await playing(w); assert.ok(await w.locator('#w-help').isHidden()); await shot(w, '3-no-page'); await w.keyboard.press('Escape'); await signIn(w); });
  await run('e', async (w) => { await playing(w); await w.evaluate(() => { document.getElementById('w-film').playbackRate = 8; }); await w.locator('#auth-title').waitFor({ timeout: 60000 }); });
  await fs.writeFile(path.join(dir, 'film.mp4'), 'broken');
  await run('f', async (w) => { await signIn(w); }); assert.equal(await seen('f'), false);
  console.log('FILM PASSED');
} catch (e) { console.error(e); process.exitCode = 1; } finally { server.close(); await fs.rm(tmp, { recursive: true, force: true }); }
