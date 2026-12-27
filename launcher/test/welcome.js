// The welcome window in the real launcher: shown once, easy to close, and only when there is a donation page. Needs a display (xvfb-run).
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { _electron } from 'playwright-core';

const root = path.resolve(import.meta.dirname, '..'), tmp = await fs.mkdtemp(path.join(os.tmpdir(), 'globe-welcome-')), at = path.join(tmp, 'app'), donate = 'https://ko-fi.com/globesmp';
let links = null, wait = 0;
const server = http.createServer((q, r) => setTimeout(() => {
  const ok = q.url === '/v1/links' && links;
  r.writeHead(ok ? 200 : 404, { 'Content-Type': 'application/json' }); r.end(JSON.stringify(ok ? links : { error: { code: 'none', message: 'None' } }));
}, wait));
await new Promise((r) => server.listen(0, '127.0.0.1', r));
await fs.cp(path.join(root, 'src'), path.join(at, 'src'), { recursive: true });
await fs.copyFile(path.join(root, 'package.json'), path.join(at, 'package.json'));
await fs.writeFile(path.join(at, 'src/config.json'), JSON.stringify({ backendUrl: `http://127.0.0.1:${server.address().port}`, publicKeys: [] }));
const run = async (who, look) => {
  const app = await _electron.launch({ executablePath: path.join(root, 'node_modules/electron/dist/electron'), args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', `--user-data-dir=${path.join(tmp, who)}`, at] });
  try {
    const w = await app.firstWindow(); w.setDefaultTimeout(15000);
    w.on('pageerror', (e) => { console.error('PAGE ERROR', e); process.exitCode = 1; });
    await w.getByRole('heading', { name: 'Sign in' }).waitFor({ state: 'attached' });
    await look(w, app, w.locator('#welcome'));
  } finally { await app.close(); }
};
const seen = (who) => fs.stat(path.join(tmp, who, 'welcome.json')).then(() => true, () => false);
const never = (who, ms = 2000) => run(who, async (w, _app, box) => { await w.waitForTimeout(ms); assert.ok(await box.isHidden(), who); assert.equal(await w.locator('#give').isVisible(), !!links && String(links.donate).startsWith('https:'), 'the button in the corner'); });
try {
  // An older backend, no address yet, a wrong one, or a slow answer: nothing shows, and it still comes another day.
  await never('a');
  for (links of [{ donate: null, youtube: null }, { donate: 'http://example.com' }]) await never('a');
  links = { donate, youtube: null }; wait = 4500; await never('a', 6000); wait = 0;
  assert.equal(await seen('a'), false);
  await Promise.all([
    run('a', async (w, app, box) => {
      await app.evaluate(({ shell }) => { shell.openExternal = async (u) => { globalThis.opened = u; }; });
      await box.waitFor(); await w.waitForTimeout(2500); if (process.env.SHOTS) await w.screenshot({ path: path.join(process.env.SHOTS, 'welcome.png') });
      await w.getByRole('button', { name: 'Donate on Ko-fi' }).click(); await box.waitFor({ state: 'hidden' });
      assert.equal(await app.evaluate(() => globalThis.opened), donate);
      await app.evaluate(() => { globalThis.opened = null; }); await w.getByRole('button', { name: 'Donate', exact: true }).click(); await w.waitForTimeout(200);
      assert.equal(await app.evaluate(() => globalThis.opened), donate);
    }),
    run('b', async (w, _app, box) => { await box.waitFor(); await w.keyboard.press('Enter'); await box.waitFor({ state: 'hidden' }); }),
    run('c', async (w, _app, box) => { await box.waitFor(); await w.keyboard.press('Escape'); await box.waitFor({ state: 'hidden' }); }),
    run('d', async (_w, _app, box) => { await box.waitFor(); }), // closes the launcher without an answer
  ]);
  await Promise.all(['a', 'b', 'c', 'd'].map((who) => never(who)));
  console.log('WELCOME PASSED');
} catch (e) { console.error(e); process.exitCode = 1; } finally { server.close(); await fs.rm(tmp, { recursive: true, force: true }); }
