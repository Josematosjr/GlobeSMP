// Drives the website in a real browser against a real backend: BACKEND=path/to/globe-backend node test/site.js
// SHOTS=folder keeps pictures of every page. Needs Playwright (CHROMIUM=path to use a certain browser).
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import { createRequire } from 'node:module';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';

const require = createRequire(import.meta.url);
let pw; try { pw = require('playwright-core'); } catch { pw = require('playwright'); }
const root = path.resolve(import.meta.dirname, '..'), be = process.env.BACKEND, shots = process.env.SHOTS, url = 'http://127.0.0.1:8798';
const tmp = await fs.mkdtemp(path.join(os.tmpdir(), 'globe-site-')), data = path.join(tmp, 'data');
const cli = (...a) => execFileSync(be, ['--data', data, ...a]).toString().trim();
await fs.mkdir(path.join(tmp, 'win')); await fs.mkdir(path.join(tmp, 'lin'));
await fs.writeFile(path.join(tmp, 'win/Globe-Launcher-Setup-0.6.1.exe'), Buffer.alloc(3e6)); await fs.writeFile(path.join(tmp, 'lin/Globe-Launcher-0.6.1.AppImage'), Buffer.alloc(3e6));
cli('release', '--product', 'launcher', '--platform', 'windows', '--version', '0.6.1', '--exe', 'Globe-Launcher-Setup-0.6.1.exe', '--dir', path.join(tmp, 'win'));
cli('release', '--product', 'launcher', '--platform', 'linux', '--version', '0.6.1', '--exe', 'Globe-Launcher-0.6.1.AppImage', '--dir', path.join(tmp, 'lin'));
await fs.cp(path.join(root, '../release/news'), path.join(data, 'news'), { recursive: true });
await fs.writeFile(path.join(data, 'news/2025-01-01-old.md'), '# Old\n\n<img src=x onerror=alert(1)> [good](https://example.com) [bad](javascript:alert(1))');
const server = spawn(be, ['--data', data, 'serve', '--addr', '127.0.0.1:8798'], { stdio: 'ignore' });
const post = async (p, body, method = 'POST', key = '') => { const r = await fetch(url + p, { method, body: JSON.stringify(body), headers: { Authorization: `Bearer ${key}` } }); assert.ok(r.ok, `${p} ${r.status}`); return r.json(); };
let browser, beat, bad = 0;
try {
  for (let i = 0; ; i++) { try { await fetch(`${url}/v1/health`); break; } catch { assert.ok(i < 50, 'backend'); await new Promise((r) => setTimeout(r, 100)); } }
  const key = (await fs.readFile(path.join(data, 'main-server.key'), 'utf8')).trim(), t = await post('/v1/auth/register', { username: 'Jose', password: 'correct horse' });
  const id = (await (await fetch(`${url}/v1/me`, { headers: { Authorization: `Bearer ${t.access_token}` } })).json()).id;
  execFileSync('node', [path.join(root, 'test/seed.js'), url, key, id]);

  beat = setInterval(() => post('/v1/server/heartbeat', { players: 3, max_players: 40 }, 'POST', key).catch(() => {}), 10000); // the server stays up

  browser = await pw.chromium.launch({ executablePath: process.env.CHROMIUM, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const open = async (o = {}) => {
    const c = await browser.newContext({ viewport: { width: 1280, height: 800 }, reducedMotion: 'reduce', ...o }), p = await c.newPage();
    p.setDefaultTimeout(20000);
    p.on('console', (m) => { if (m.type() === 'error') { console.error('CONSOLE', m.text()); bad++; } }); p.on('pageerror', (e) => { console.error('PAGE ERROR', e); bad++; });
    return p;
  };
  const shot = async (p, n) => { if (shots) { await p.waitForTimeout(1500); await p.screenshot({ path: path.join(shots, `${n}.png`), timeout: 60000 }); } };
  const fits = async (p, what) => assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth), `${what} is wider than the window`);

  const p = await open();
  await p.goto(url); await p.waitForSelector('body:not(.no-3d)');
  assert.equal(await p.textContent('#state'), '3 people are playing right now.');
  assert.ok(await p.isHidden('#together'), 'few accounts are not shown');
  await shot(p, '01-home');
  const support = p.locator('header .give');
  assert.equal(await support.getAttribute('href'), JSON.parse(await fs.readFile(path.join(root, 'backend/links.json'), 'utf8')).donate);
  const [d] = await Promise.all([p.waitForEvent('download'), p.click('[data-system=windows]')]);
  assert.match(d.suggestedFilename(), /^Globe-Launcher-Setup/);
  await p.waitForSelector('#started[open]'); assert.ok(await p.isVisible('#started [data-for=windows]')); assert.ok(await p.isHidden('#started [data-for=linux]'));
  await shot(p, '02-after-download'); await p.click('#started [data-close]');

  await p.click('header [data-page=worlds]'); await p.click('#dock [data-id=aeris]');
  await p.waitForFunction(() => document.querySelector('#c-name').textContent === 'Aeris'); assert.match(p.url(), /#worlds\/aeris$/);
  assert.equal(await p.locator('#c-shots img').count(), 3); await shot(p, '03-worlds-aeris');
  await p.click('#c-shots button >> nth=1'); await p.keyboard.press('ArrowRight'); await p.waitForFunction(() => document.querySelector('#ph-img').naturalWidth === 1280); await shot(p, '04-picture');
  await p.keyboard.press('Escape'); assert.match(p.url(), /aeris$/, 'closing a picture stays on the world');
  for (const b of ['earth', 'oruna', 'luna', 'ashka', 'mirel', 'meridian']) { await p.goto(`${url}/#worlds/${b}`); await p.waitForFunction((x) => document.querySelector(`#dock [data-id=${x}]`)?.getAttribute('aria-current') === 'true', b); await p.waitForFunction(() => { const i = [...document.querySelectorAll('#c-shots img')]; return i.length > 1 && i.every((x) => x.naturalWidth); }); if (b === 'oruna' || b === 'meridian') await shot(p, `05-worlds-${b}`); }
  await p.goto(`${url}/#worlds/earth`); await p.click('#dock [data-id=""]'); await p.waitForFunction(() => document.querySelector('#c-name').textContent === 'All worlds'); await shot(p, '06-all-worlds');

  await p.click('header [data-page=ships]'); await p.click('#s-pick [data-item=ship_heron]'); assert.equal(await p.textContent('#s-name'), 'Heron'); await p.waitForTimeout(1500); await shot(p, '07-ships');
  await p.click('header [data-page=nations]'); assert.deepEqual(await p.locator('#nations span').allTextContents(), ['Atlantis', 'Farawayland']); await shot(p, '08-nations');
  await p.click('header [data-page=news]'); assert.equal(await p.locator('#posts img').count(), 0); assert.equal(await p.locator('#posts a').count(), 1); await shot(p, '09-news');

  await p.click('#who'); await p.fill('#f-user', 'Jose'); await p.fill('#f-pass', 'wrong wrong'); await p.click('#auth-go');
  await p.waitForFunction(() => /don't match/.test(document.querySelector('#auth-error').textContent)); bad = Math.max(0, bad - 1); // the browser logs the 401 itself
  await p.fill('#f-pass', 'correct horse'); await p.click('#auth-go'); await p.waitForSelector('#p-name:has-text("Jose")');
  assert.equal(await p.textContent('#who'), 'Jose'); await shot(p, '10-account');
  await p.click('#y-in a[href="#worlds"]'); await p.waitForSelector('#to-plot:visible'); await shot(p, '11-my-map'); await p.click('#to-plot'); await shot(p, '12-my-plot');
  await p.goto(`${url}/#`); await p.reload(); await p.waitForSelector('#w-name:has-text("Welcome back, Jose")'); await shot(p, '13-home-signed-in'); // the tab remembers
  await post(`/v1/server/players/${id}/summary`, { ship: { item: 'ship_wren', name: 'Wren', near: 'earth', frame: 'space', pos: [-60000, 22000, 62000], q: [0, 0.38, 0, 0.92] } }, 'PUT', key);
  await p.reload(); await p.waitForSelector('#w-text:has-text("aboard the Wren")'); await p.waitForTimeout(1500); await shot(p, '14-home-in-flight');
  await p.click('#who'); await p.click('#sign-out'); await p.waitForSelector('#auth:visible'); assert.equal(await p.evaluate(() => sessionStorage.length), 0);

  const { defaultBrowserType, ...phone } = pw.devices['Pixel 7'], m = await open(phone);
  await m.goto(url); await m.waitForSelector('body:not(.no-3d)'); assert.ok(await m.isVisible('#send')); await fits(m, 'home'); await shot(m, '20-phone-home');
  await m.evaluate(() => { const h = document.querySelector('#page-home'); h.scrollTop = h.scrollHeight; }); await shot(m, '21-phone-home-below');
  for (const x of ['worlds/oruna', 'ships/pelican', 'nations', 'news', 'you']) { await m.goto(`${url}/#${x}`); await m.waitForTimeout(500); await fits(m, x); await shot(m, `22-phone-${x.replace('/', '-')}`); }

  const n = await open({ javaScriptEnabled: false }); await n.goto(url); assert.ok(await n.isVisible('.go')); assert.ok(await n.isHidden('#page-worlds')); await shot(n, '30-no-script');
  assert.equal(bad, 0, 'errors in the browser');
  console.log('The website works.');
} finally { clearInterval(beat); await browser?.close(); server.kill(); await fs.rm(tmp, { recursive: true, force: true }); }
