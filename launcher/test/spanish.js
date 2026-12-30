// The launcher on a Spanish computer, and the choice in the settings. Needs a display (xvfb-run) and BACKEND=path to globe-backend.
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { _electron } from 'playwright-core';

const root = path.resolve(import.meta.dirname, '..'), be = process.env.BACKEND, shots = process.env.SHOTS, tmp = await fs.mkdtemp(path.join(os.tmpdir(), 'globe-es-')), data = path.join(tmp, 'data'), url = 'http://127.0.0.1:8797';
const cli = (...a) => execFileSync(be, ['--data', data, ...a]).toString().trim(), pause = (ms) => new Promise((r) => setTimeout(r, ms));
await fs.cp(path.join(root, 'src'), path.join(tmp, 'app/src'), { recursive: true });
await fs.copyFile(path.join(root, 'package.json'), path.join(tmp, 'app/package.json'));
await fs.writeFile(path.join(tmp, 'app/src/config.json'), JSON.stringify({ backendUrl: url, publicKeys: [cli('public-key')] }));
const game = path.join(tmp, 'game'), out = path.join(tmp, 'ran.txt');
await fs.mkdir(game); await fs.writeFile(path.join(game, 'Globe.x86_64'), `#!/bin/sh\nenv | grep GLOBE_LANG > "${out}.tmp"; mv "${out}.tmp" "${out}"\n`);
cli('release', '--platform', 'linux', '--version', '0.9.0', '--exe', 'Globe.x86_64', '--dir', game, '--notes', '');
await fs.mkdir(path.join(tmp, 'profile')); await fs.writeFile(path.join(tmp, 'profile/welcome.json'), '{}');
const server = spawn(be, ['--data', data, 'serve', '--addr', '127.0.0.1:8797'], { stdio: 'ignore' });
for (let i = 0; i < 50 && !(await fetch(`${url}/v1/health`).catch(() => null)); i++) await pause(100);
const start = async (lang) => {
  const app = await _electron.launch({ executablePath: path.join(root, 'node_modules/electron/dist/electron'), env: { ...process.env, LANGUAGE: lang, LANG: `${lang}.UTF-8` },
    args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', `--user-data-dir=${path.join(tmp, 'profile')}`, path.join(tmp, 'app')] });
  const w = await app.firstWindow(); w.setDefaultTimeout(8000);
  w.on('pageerror', (e) => { console.error('PAGE ERROR', e); process.exitCode = 1; });
  return [app, w];
};
const shot = async (w, n) => { if (shots) { await pause(900); await w.screenshot({ path: path.join(shots, `es-${n}.png`) }); } };
const button = (w, name) => w.getByRole('button', { name, exact: true });
let [app, w] = await start('es_MX');
try {
  await w.getByRole('heading', { name: 'Iniciar sesión' }).waitFor(); await shot(w, '1-signin');
  await w.locator('#f-user').fill('Mapa'); await w.locator('#f-pass').fill('wrong password'); await w.keyboard.press('Enter');
  await w.getByText('no coinciden').waitFor();
  await button(w, 'Crear una cuenta').click(); await w.locator('#f-user').fill('News'); await w.locator('#f-pass').fill('voxel planet 9'); await button(w, 'Crear cuenta').click();
  await w.getByText('Guarda tu código').waitFor(); await shot(w, '2-code'); await button(w, 'Ya lo guardé').click();
  await w.getByText('Hola, News').waitFor(); assert.equal(await w.locator('#who').textContent(), 'News'); // names are never translated
  await button(w, 'Instalar').click(); await button(w, 'Jugar').waitFor({ timeout: 20000 });
  const key = await fs.readFile(path.join(data, 'main-server.key'), 'utf8');
  execFileSync(process.execPath, [path.join(root, 'test/seed.js'), url, key, cli('user', 'list').split(/\s+/)[2]]);
  const plays = async () => { await fs.rm(out, { force: true }); await button(w, await w.locator('html').getAttribute('lang') === 'es' ? 'Jugar' : 'Play').click(); for (let i = 0; i < 80; i++) { const t = await fs.readFile(out, 'utf8').catch(() => null); if (t) return t.trim(); await pause(100); } };
  assert.equal(await plays(), 'GLOBE_LANG=es');
  await button(w, 'Noticias').click(); await button(w, 'Inicio').click(); await w.locator('#mapped', { hasText: /Descubriste/ }).waitFor(); await shot(w, '3-home');
  await button(w, 'Mapa').click(); await w.locator('.tag.you span', { hasText: 'Tú' }).waitFor(); await pause(3000); await shot(w, '4-map');
  await w.locator('#who').click(); await w.getByText('Tiempo jugado').waitFor(); await shot(w, '5-profile');
  await button(w, 'Inicio').click(); await button(w, 'Pantalla dividida').click(); await shot(w, '6-split'); await button(w, 'Cerrar').click();
  await button(w, 'Ajustes').click(); await shot(w, '7-settings');
  // Every word on the page has a translation, or is a name.
  const english = await w.evaluate(async () => { const { ES } = await import('./es.js'), all = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT), out = []; while (all.nextNode()) { const t = all.currentNode.data.trim(); if (t in ES && ES[t] !== t && !all.currentNode.parentElement.closest('[translate="no"]')) out.push(t); } return out; });
  assert.deepEqual(english, []);
  await w.locator('#lang').selectOption('en'); await w.getByRole('heading', { name: 'Settings' }).waitFor(); await w.getByText('Game files').waitFor();
  await button(w, 'Home').click(); await w.getByText('Welcome, News').waitFor(); assert.equal(await plays(), 'GLOBE_LANG=en');
  await app.close(); [app, w] = await start('es_MX'); await w.getByText(/Sign in|Welcome, News/).first().waitFor(); // what was chosen stays
  console.log('SPANISH PASSED');
} catch (e) { console.error(e); await shot(w, 'fail').catch(() => {}); process.exitCode = 1; } finally {
  await app.close().catch(() => {}); server.kill(); await fs.rm(tmp, { recursive: true, force: true });
}
