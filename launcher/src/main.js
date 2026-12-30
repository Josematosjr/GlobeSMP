import { app, BrowserWindow, ipcMain, net, protocol, safeStorage, session, shell } from 'electron';
import { spawn } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { Account, ApiError, checkBackendUrl, testAddress } from './account.js';
import { SIMPLE, afterwards, noted, noteFile, startsSimple } from './safestart.js';
import { canSplit, freePorts, halfArgs, tooSmall } from './split.js';
import { Updater, UpdateError, hashFile, newer, writeAtomic } from './updater.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const config = JSON.parse(readFileSync(path.join(here, 'config.json'), 'utf8'));
const platform = process.platform === 'win32' ? 'windows' : 'linux';
const ORIGIN = 'globe://app';

protocol.registerSchemesAsPrivileged([{ scheme: 'globe', privileges: { standard: true, secure: true, supportFetchAPI: true } }]);
const wanted = process.argv.find((a) => a.startsWith('--globe-address='))?.slice(16);
const testing = testAddress(wanted, config.backendUrl, app.isPackaged);
const base = testing ?? checkBackendUrl(config.backendUrl);
if (testing) app.setPath('userData', path.join(app.getPath('userData'), `test-${new URL(testing).host.replace(/[^\w.-]/g, '_')}`)); // its own sign-in and game files
app.commandLine.appendSwitch('disable-component-update'); // no background calls to Google
if (!app.requestSingleInstanceLock()) app.exit(0);

let win = null, account, second, game, launcherUpdate, playing = false, job = null, launcherReady = null, quitting = false;
let update = { phase: 'checking' };
let notice = null; // how the game ended last time, if it ended badly
const send = (channel, value) => { if (win && !win.isDestroyed()) win.webContents.send(channel, value); };
const setUpdate = (u) => { update = u; send('update', u); };

const baseUrl = () => base;

// ---- the solar system ----
// What the launcher last knew, so the right world is there the moment the window opens, also offline.
let space = {};
const spaceFile = () => path.join(app.getPath('userData'), 'space.json');
const orbitDir = () => path.join(app.getPath('userData'), 'orbits');
const SHA = /^[0-9a-f]{64}$/;
const pictures = () => [...Object.values(space.orbits ?? {}), ...Object.values(space.glows ?? {})];
async function loadSpace() { try { space = JSON.parse(await fs.readFile(spaceFile(), 'utf8')); } catch { space = {}; } }
async function keepSpace(changes) {
  const next = { ...space, ...changes };
  if (JSON.stringify(next) === JSON.stringify(space)) return;
  space = next;
  await writeAtomic(spaceFile(), JSON.stringify(space)).catch((e) => console.error('space:', e.message));
}
async function fetchSpace() {
  const { universe, time, orbits, glows = {} } = await account.request('GET', '/v1/universe');
  const now = [...Object.values(orbits), ...Object.values(glows)], same = JSON.stringify(now) === JSON.stringify(pictures());
  await keepSpace({ universe, orbits, glows });
  if (!same) for (const f of await fs.readdir(orbitDir()).catch(() => [])) if (!now.includes(f.slice(0, 64))) await fs.rm(path.join(orbitDir(), f), { force: true });
  return { universe, time, orbits, glows };
}
/** A world's picture from space, by its checksum: from disk, or downloaded once. */
async function orbitPicture(sha) {
  if (!SHA.test(sha) || !pictures().includes(sha)) return null;
  const file = path.join(orbitDir(), `${sha}.png`), right = (b) => createHash('sha256').update(b).digest('hex') === sha;
  const have = await fs.readFile(file).catch(() => null);
  if (have && right(have)) return have;
  const res = await fetch(`${base}/v1/orbits/${sha}`, { redirect: 'error', signal: AbortSignal.timeout(60000) });
  if (!res.ok || Number(res.headers.get('content-length')) > 6 << 20) return null;
  const parts = []; let size = 0;
  for await (const p of res.body) { if ((size += p.length) > 6 << 20) return null; parts.push(p); }
  const b = Buffer.concat(parts);
  if (!right(b)) return null;
  await fs.mkdir(orbitDir(), { recursive: true }); await writeAtomic(file, b);
  return b;
}

// "basic_text" means Linux has no key store, and the text would be readable by anyone with the file.
const canSeal = () => safeStorage.isEncryptionAvailable() && (process.platform !== 'linux' || safeStorage.getSelectedStorageBackend() !== 'basic_text');

// ---- language ----
/** The one the player chose here, otherwise the computer's when Globe speaks it. The game starts in it too, unless another is chosen there. */
const LANGUAGES = ['en', 'es'], languageFile = () => path.join(app.getPath('userData'), 'language.json');
let chosen = null;
async function loadLanguage() { try { chosen = JSON.parse(await fs.readFile(languageFile(), 'utf8')).language; } catch { /* never chosen */ } }
const language = () => [chosen, ...app.getPreferredSystemLanguages().map((l) => l.slice(0, 2))].find((l) => LANGUAGES.includes(l)) ?? 'en';
async function setLanguage(to) {
  if (!LANGUAGES.includes(to)) return;
  chosen = to; await writeAtomic(languageFile(), JSON.stringify({ language: to }));
}

function describe(m) { return m && { version: m.version, build: m.build, notes: m.notes, released: m.released, split: canSplit(m) }; }

async function checkForUpdate() {
  if (job || playing) return;
  const have = await game.installed();
  setUpdate({ phase: 'checking', installed: describe(have) });
  try {
    const latest = await game.latest();
    if (job) return;
    if (!latest) return setUpdate({ phase: have ? 'ready' : 'none', installed: describe(have), message: notice });
    if (have && latest.manifest.build === have.build) return setUpdate({ phase: 'ready', installed: describe(have), message: notice });
    setUpdate({ phase: 'available', installed: describe(have), next: describe(latest.manifest) });
    if (have) install(); // updates are automatic; the first download waits for a click because it's big
  } catch (e) {
    const message = e instanceof UpdateError ? e.message : "Can't check for updates right now.";
    setUpdate({ phase: have ? 'ready' : 'error', installed: describe(have), message: notice ?? message, offline: !(e instanceof UpdateError) });
  }
}

function install(repair = false) {
  if (job || playing) return;
  const stop = new AbortController();
  job = { stop };
  (async () => {
    const have = await game.installed();
    setUpdate({ phase: repair ? 'repairing' : 'preparing', installed: describe(have) });
    try {
      const latest = await game.latest();
      if (!latest) throw new UpdateError('none', "Globe hasn't been released for this system yet.");
      let last = 0, mark = { t: Date.now(), done: null }, speed = 0;
      await game.install(latest, {
        signal: stop.signal,
        onProgress: ({ done, total }) => {
          const t = Date.now();
          mark.done ??= done;
          if (t - mark.t > 1000) { speed = (done - mark.done) / ((t - mark.t) / 1000); mark = { t, done }; }
          if (t - last > 100 || done === total) { last = t; setUpdate({ phase: 'installing', done, total, speed, installed: describe(have), next: describe(latest.manifest) }); }
        },
      });
      setUpdate({ phase: 'ready', installed: describe(latest.manifest), justUpdated: true });
    } catch (e) {
      const paused = stop.signal.aborted;
      const known = e instanceof UpdateError ? e.message : "The update couldn't finish. Check your internet connection and try again.";
      if (!paused && !(e instanceof UpdateError)) console.error('update failed:', e.message);
      setUpdate({ phase: paused ? 'paused' : 'error', message: paused ? null : known, installed: describe(await game.installed()) });
    } finally { job = null; }
  })();
}

function gameEnv() {
  const env = { ...process.env };
  const mount = env.APPDIR;
  for (const k of ['APPDIR', 'APPIMAGE', 'ARGV0', 'OWD']) delete env[k];
  // The Linux package points library paths at itself, which could feed the game the wrong libraries.
  if (mount) for (const k of ['PATH', 'LD_LIBRARY_PATH', 'XDG_DATA_DIRS', 'GSETTINGS_SCHEMA_DIR']) {
    const rest = (env[k] ?? '').split(':').filter((p) => p && !p.startsWith(mount));
    if (rest.length) env[k] = rest.join(':'); else delete env[k];
  }
  for (const k of Object.keys(env)) if (k.startsWith('ELECTRON_') || k.startsWith('GLOBE_')) delete env[k];
  return env;
}

// The build that crashed before its own code ran, most likely in the graphics driver. An update gets a normal start again.
const simpleFile = () => path.join(app.getPath('userData'), 'simple-graphics.json');
const simpleNote = async () => { try { return JSON.parse(await fs.readFile(simpleFile(), 'utf8')); } catch { return null; } };
const setSimple = (build, simple) => writeAtomic(simpleFile(), JSON.stringify({ build, simple })).catch((e) => console.error('simple graphics:', e.message));

/** Who plays the right half of split screen, or null. It has to be somebody else than the player who is signed in. */
const guest = () => (second.signedIn && second.username !== account.username ? second.username : null);
async function enterSecond(how, username, password) {
  if (username.trim().toLowerCase() === account.username?.toLowerCase()) throw new ApiError(0, 'same', 'The second player needs their own account.');
  if (second.signedIn) await second.signOut();
  return second[how](username, password);
}

/** The one certificate the game may accept for its connection. The game reads it from a file. */
async function keepCert(pem) {
  if (!pem) return {};
  const file = path.join(app.getPath('userData'), 'server.crt');
  await writeAtomic(file, pem);
  return { GLOBE_SERVER_CERT: file };
}

function start(m, p, { env, simple, half, ports, ended }) {
  const started = Date.now();
  const child = spawn(game.exePath(m), [...(simple ? SIMPLE : []), ...(half ? halfArgs(half, ports) : [])], {
    cwd: game.versionDir(m), stdio: 'ignore', detached: true,
    env: { ...env, GLOBE_LAUNCHED: '1', GLOBE_LANG: language(), GLOBE_SERVER: p.address, GLOBE_SERVER_ID: p.server_id, GLOBE_PLAY_TOKEN: p.play_token,
      GLOBE_PLAYER_ID: p.player_id, GLOBE_PLAYER_NAME: p.username, GLOBE_BUILD: String(m.build) },
  });
  child.once('error', (e) => ended(`Globe couldn't start (${e.code ?? e.message}). Try repairing the files in Settings.`));
  child.once('exit', async (code, signal) => {
    const ms = Date.now() - started, ran = await noted(noteFile(platform, env, os.homedir(), half), started - 1000);
    const next = afterwards({ code, signal, ms, ran, simple });
    if (next.simple !== simple) await setSimple(m.build, next.simple);
    ended(next.message);
  });
  child.once('spawn', () => { send('game', { running: true }); win?.minimize(); });
  child.unref();
}

/** Starts the game, or two of them for split screen, each with the pass of its own player. */
async function play(split) {
  if (playing || job) throw new ApiError(0, 'busy', 'Globe is already starting.');
  const m = await game.installed();
  if (!m) throw new ApiError(0, 'not_installed', 'Install Globe first.');
  if (split && !canSplit(m)) throw new ApiError(0, 'old', 'Update Globe to play in split screen.');
  if (split && !guest()) throw new ApiError(0, 'second', 'Sign in the second player first.');
  job = { stop: new AbortController() };
  let outdated = false;
  try {
    // The server only lets its own version in, and it may have been updated since this window last looked.
    const newest = await game.latest().catch(() => null);
    if (newest && newest.manifest.build !== m.build) { outdated = true; return; }
    if (!(await game.verify(m))) {
      setUpdate({ phase: 'damaged', installed: describe(m), message: "Some game files are missing or changed. Repair them to play." });
      return;
    }
    const passes = [];
    for (const who of split ? [account, second] : [account]) passes.push(await who.call('POST', '/v1/play', {}));
    const simple = startsSimple(await simpleNote(), m.build, platform === 'windows' && app.runningUnderARM64Translation), ports = split ? await freePorts() : null, env = { ...gameEnv(), ...await keepCert(passes[0].cert) };
    let left = passes.length;
    notice = null; playing = true;
    const ended = (message) => {
      notice ??= message;
      if (--left) return; // the other half plays on
      playing = false; send('game', { running: false, message: notice }); win?.restore(); checkForUpdate();
    };
    passes.forEach((p, i) => start(m, p, { env, simple, half: split ? i + 1 : 0, ports, ended }));
  } finally { job = null; if (outdated) install(); }
}

// ---- the launcher's own updates ----

async function checkLauncher() {
  const appImage = process.env.APPIMAGE;
  if (!app.isPackaged || launcherReady || (platform === 'linux' && !appImage)) return;
  try {
    const latest = await launcherUpdate.latest();
    if (!latest || !newer(latest.manifest.version, app.getVersion())) return;
    const have = await launcherUpdate.installed();
    if (!have || have.build !== latest.manifest.build || !(await launcherUpdate.verify(have))) await launcherUpdate.install(latest);
    launcherReady = latest.manifest;
    send('launcher', { version: launcherReady.version });
  } catch (e) { console.error('launcher update:', e.message); }
}

async function applyLauncher(relaunch) {
  const m = launcherReady, file = launcherUpdate.exePath(m);
  if (!(await launcherUpdate.verify(m))) { launcherReady = null; throw new UpdateError('corrupt', 'The launcher update was damaged. It will download again.'); }
  if (platform === 'windows') {
    spawn(file, ['--updated', '/S', ...(relaunch ? ['--force-run'] : [])], { detached: true, stdio: 'ignore' }).unref();
  } else {
    const target = process.env.APPIMAGE, tmp = `${target}.new`;
    await fs.copyFile(file, tmp);
    await fs.chmod(tmp, 0o755);
    if ((await hashFile(tmp)) !== m.files.find((f) => f.path === m.exe).sha256) throw new UpdateError('corrupt', 'The launcher update was damaged. It will download again.');
    await fs.rename(tmp, target);
    // The pause lets this copy close first, because only one launcher runs at a time.
    if (relaunch) spawn('/bin/sh', ['-c', 'sleep 1; exec "$0"', target], { detached: true, stdio: 'ignore', env: gameEnv() }).unref();
  }
  launcherReady = null;
}

// ---- donations and the welcome ----
/** Where people can help with the running costs, or null without such a page or a connection. */
async function donatePage() {
  const { donate } = await account.request('GET', '/v1/links').catch(() => ({}));
  return typeof donate === 'string' && donate.startsWith('https://') && URL.canParse(donate) ? donate : null;
}
/** The same for the welcome, but only once on a computer and never again. Without a donation page or a quick answer nothing
 *  is remembered, so the welcome comes on a later start instead of in the middle of things. */
async function welcome() {
  const file = path.join(app.getPath('userData'), 'welcome.json');
  if (existsSync(file)) return null;
  const donate = await Promise.race([donatePage(), new Promise((r) => setTimeout(r, 4000, null))]);
  if (!donate) return null;
  await writeAtomic(file, JSON.stringify({ seen: new Date().toISOString() }));
  return donate;
}

// ---- calls the window may make ----

const text = (v, max = 300) => { if (typeof v !== 'string' || v.length > max) throw new ApiError(0, 'bad_input', 'That text is too long.'); return v; };
const api = {
  start: async () => ({
    signedIn: account.signedIn, username: account.username, remembers: canSeal(), update, launcher: launcherReady && { version: launcherReady.version },
    running: playing, version: app.getVersion(), testing, space, language: language(),
  }),
  signIn: (u, p) => account.signIn(text(u), text(p)),
  register: (u, p) => account.register(text(u), text(p)),
  recover: (u, c, p) => account.recover(text(u), text(c), text(p)),
  signOut: async (everywhere) => { await account.signOut(everywhere === true); await keepSpace({ globe: null, ship: null }); },
  setLanguage: (to) => setLanguage(text(to)),
  donatePage,
  welcome,
  news: () => account.request('GET', '/v1/news'),
  servers: () => account.request('GET', '/v1/servers'),
  me: async () => { const m = await account.call('GET', '/v1/me'); await keepSpace({ globe: m.globe ?? null, ship: m.ship ?? null }); return m; },
  space: fetchSpace,
  worlds: () => account.call('GET', '/v1/me/map'),
  map: (world, since, stamp) => account.call('GET', `/v1/me/map/${encodeURIComponent(text(world))}?since=${Number(since) || 0}&stamp=${encodeURIComponent(text(stamp))}`),
  checkForUpdate: () => checkForUpdate(),
  install: () => install(),
  repair: () => install(true),
  pause: () => { job?.stop.abort(); },
  play: (split) => play(split === true),
  split: async () => ({ second: guest(), weak: tooSmall({ threads: os.availableParallelism(), memory: os.totalmem(), gpus: (await app.getGPUInfo('basic').catch(() => null))?.gpuDevice ?? [] }) }),
  signInSecond: (u, p) => enterSecond('signIn', text(u), text(p)),
  registerSecond: (u, p) => enterSecond('register', text(u), text(p)),
  signOutSecond: () => second.signOut(),
  applyLauncher: async () => { if (launcherReady) { await applyLauncher(true); app.quit(); } },
  openGameFolder: async () => { await fs.mkdir(game.dir, { recursive: true }); await shell.openPath(game.dir); },
  openLink: async (url) => { if (/^https:\/\//i.test(text(url, 2000))) await shell.openExternal(new URL(url).href); },
};

function createWindow() {
  win = new BrowserWindow({
    width: 1200, height: 760, minWidth: 900, minHeight: 600, show: false, title: 'Globe', backgroundColor: '#05070f', autoHideMenuBar: true,
    icon: path.join(here, 'icon.png'),
    webPreferences: { preload: path.join(here, 'preload.cjs'), contextIsolation: true, sandbox: true, nodeIntegration: false, spellcheck: false, devTools: !app.isPackaged },
  });
  win.setMenu(null);
  win.webContents.setWindowOpenHandler(() => ({ action: 'deny' }));
  win.webContents.on('will-navigate', (e) => e.preventDefault());
  win.once('ready-to-show', () => win.show());
  win.on('closed', () => { win = null; });
  win.loadURL(`${ORIGIN}/index.html`);
}

app.on('second-instance', () => { if (win) { if (win.isMinimized()) win.restore(); win.focus(); } });
app.on('window-all-closed', () => app.quit());
app.on('before-quit', (e) => {
  job?.stop.abort(); // a stopped download continues next time
  if (launcherReady && !quitting) {
    quitting = true;
    e.preventDefault();
    applyLauncher(false).catch((err) => console.error('launcher update:', err.message)).finally(() => app.quit());
  }
});

app.whenReady().then(async () => {
  const ui = path.join(here, 'ui');
  protocol.handle('globe', async (req) => {
    const u = new URL(req.url), orbit = u.host === 'app' && u.pathname.match(/^\/orbit\/([0-9a-f]{64})\.png$/);
    if (orbit) {
      const b = await orbitPicture(orbit[1]).catch(() => null);
      return b ? new Response(b, { headers: { 'Content-Type': 'image/png' } }) : new Response('Not found', { status: 404 });
    }
    const file = path.normalize(path.join(ui, decodeURIComponent(u.pathname)));
    if (u.host !== 'app' || !file.startsWith(ui + path.sep)) return new Response('Not found', { status: 404 });
    return net.fetch(pathToFileURL(file).href);
  });
  session.defaultSession.setPermissionRequestHandler((_w, permission, done) => done(permission === 'clipboard-sanitized-write'));

  session.defaultSession.setSpellCheckerLanguages([]); // otherwise it fetches dictionaries from Google
  session.defaultSession.setSpellCheckerEnabled(false);
  await Promise.all([loadSpace(), loadLanguage()]);
  const data = app.getPath('userData');
  const person = (file, onSignedOut) => new Account({
    file: path.join(data, file), baseUrl, onSignedOut,
    seal: (t) => (canSeal() ? safeStorage.encryptString(t) : null),
    unseal: (b) => { if (!canSeal()) throw new Error('no key store'); return safeStorage.decryptString(b); },
  });
  account = person('session.json', (message) => send('signed-out', { message }));
  second = person('session-2.json', (message) => send('second', { message })); // plays the right half of split screen
  await Promise.all([account.load(), second.load()]);
  game = new Updater({ dir: path.join(data, 'game'), baseUrl, publicKeys: config.publicKeys, platform });
  launcherUpdate = new Updater({ dir: path.join(data, 'launcher-update'), baseUrl, publicKeys: config.publicKeys, platform, product: 'launcher' });

  ipcMain.handle('call', async (e, name, args) => {
    if (new URL(e.senderFrame.url).origin !== ORIGIN && !e.senderFrame.url.startsWith(`${ORIGIN}/`)) throw new Error('refused');
    if (!Object.hasOwn(api, name) || !Array.isArray(args)) throw new Error('unknown call');
    try { return { ok: await api[name](...args) }; } catch (err) {
      if (err instanceof ApiError || err instanceof UpdateError) return { error: { code: err.code, message: err.message } };
      console.error(name, err);
      return { error: { code: 'error', message: 'Something broke in the launcher. Try again.' } };
    }
  });

  createWindow();
  checkForUpdate();
  checkLauncher();
  setInterval(() => { if (['ready', 'none', 'error'].includes(update.phase)) checkForUpdate(); checkLauncher(); }, 15 * 60 * 1000);
});
