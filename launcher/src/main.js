import { app, BrowserWindow, ipcMain, net, protocol, safeStorage, session, shell } from 'electron';
import { spawn } from 'node:child_process';
import { readFileSync } from 'node:fs';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { Account, ApiError, checkBackendUrl } from './account.js';
import { Updater, UpdateError, hashFile, newer, writeAtomic } from './updater.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const config = JSON.parse(readFileSync(path.join(here, 'config.json'), 'utf8'));
const platform = process.platform === 'win32' ? 'windows' : 'linux';
const ORIGIN = 'globe://app';

protocol.registerSchemesAsPrivileged([{ scheme: 'globe', privileges: { standard: true, secure: true, supportFetchAPI: true } }]);
app.commandLine.appendSwitch('disable-component-update'); // no background calls to Google
if (!app.requestSingleInstanceLock()) app.exit(0);

let win = null, settings, account, game, launcherUpdate, child = null, job = null, launcherReady = null, quitting = false;
let update = { phase: 'checking' };
const send = (channel, value) => { if (win && !win.isDestroyed()) win.webContents.send(channel, value); };
const setUpdate = (u) => { update = u; send('update', u); };

const settingsFile = () => path.join(app.getPath('userData'), 'settings.json');
const baseUrl = () => settings.backendUrl;

async function loadSettings() {
  settings = { backendUrl: checkBackendUrl(config.backendUrl) };
  try { settings.backendUrl = checkBackendUrl(JSON.parse(await fs.readFile(settingsFile(), 'utf8')).backendUrl); } catch { /* defaults */ }
}

// "basic_text" means Linux has no key store, and the text would be readable by anyone with the file.
const canSeal = () => safeStorage.isEncryptionAvailable() && (process.platform !== 'linux' || safeStorage.getSelectedStorageBackend() !== 'basic_text');

function describe(m) { return m && { version: m.version, build: m.build, notes: m.notes, released: m.released }; }

async function checkForUpdate() {
  if (job || child) return;
  const have = await game.installed();
  setUpdate({ phase: 'checking', installed: describe(have) });
  try {
    const latest = await game.latest();
    if (job) return;
    if (!latest) return setUpdate({ phase: have ? 'ready' : 'none', installed: describe(have) });
    if (have && latest.manifest.build === have.build) return setUpdate({ phase: 'ready', installed: describe(have) });
    setUpdate({ phase: 'available', installed: describe(have), next: describe(latest.manifest) });
    if (have) install(); // updates are automatic; the first download waits for a click because it's big
  } catch (e) {
    const message = e instanceof UpdateError ? e.message : "Can't check for updates right now.";
    setUpdate({ phase: have ? 'ready' : 'error', installed: describe(have), message, offline: !(e instanceof UpdateError) });
  }
}

function install(repair = false) {
  if (job || child) return;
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

async function play() {
  if (child || job) throw new ApiError(0, 'busy', 'Globe is already starting.');
  const m = await game.installed();
  if (!m) throw new ApiError(0, 'not_installed', 'Install Globe first.');
  job = { stop: new AbortController() };
  try {
    if (!(await game.verify(m))) {
      setUpdate({ phase: 'damaged', installed: describe(m), message: "Some game files are missing or changed. Repair them to play." });
      return;
    }
    const p = await account.call('POST', '/v1/play', {});
    const exe = game.exePath(m);
    child = spawn(exe, [], {
      cwd: game.versionDir(m), stdio: 'ignore', detached: true,
      env: { ...gameEnv(), GLOBE_LAUNCHED: '1', GLOBE_SERVER: p.address, GLOBE_SERVER_ID: p.server_id, GLOBE_PLAY_TOKEN: p.play_token,
        GLOBE_PLAYER_ID: p.player_id, GLOBE_PLAYER_NAME: p.username, GLOBE_BUILD: String(m.build) },
    });
    const started = Date.now();
    const ended = (message) => { child = null; send('game', { running: false, message }); win?.restore(); checkForUpdate(); };
    child.once('error', (e) => ended(`Globe couldn't start (${e.code ?? e.message}). Try repairing the files in Settings.`));
    child.once('exit', (code) => ended(code ? (Date.now() - started < 15000 ? "Globe closed while starting. Try repairing the files in Settings." : 'Globe closed unexpectedly.') : null));
    child.once('spawn', () => { send('game', { running: true }); win?.minimize(); });
    child.unref();
  } finally { job = null; }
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

// ---- calls the window may make ----

const text = (v, max = 300) => { if (typeof v !== 'string' || v.length > max) throw new ApiError(0, 'bad_input', 'That text is too long.'); return v; };
const api = {
  start: async () => ({
    signedIn: account.signedIn, username: account.username, remembers: canSeal(), update, launcher: launcherReady && { version: launcherReady.version },
    running: !!child, version: app.getVersion(), backendUrl: settings.backendUrl,
  }),
  signIn: (u, p) => account.signIn(text(u), text(p)),
  register: (u, p) => account.register(text(u), text(p)),
  recover: (u, c, p) => account.recover(text(u), text(c), text(p)),
  signOut: (everywhere) => account.signOut(everywhere === true),
  news: () => account.request('GET', '/v1/news'),
  servers: () => account.request('GET', '/v1/servers'),
  me: () => account.call('GET', '/v1/me'),
  worlds: () => account.call('GET', '/v1/me/map'),
  map: (world, since) => account.call('GET', `/v1/me/map/${encodeURIComponent(text(world))}?since=${Number(since) || 0}`),
  checkForUpdate: () => checkForUpdate(),
  install: () => install(),
  repair: () => install(true),
  pause: () => { job?.stop.abort(); },
  play,
  applyLauncher: async () => { if (launcherReady) { await applyLauncher(true); app.quit(); } },
  openGameFolder: async () => { await fs.mkdir(game.dir, { recursive: true }); await shell.openPath(game.dir); },
  openLink: async (url) => { if (/^https:\/\//i.test(text(url, 2000))) await shell.openExternal(new URL(url).href); },
  setBackend: async (url) => {
    const next = checkBackendUrl(text(url));
    if (next !== settings.backendUrl) {
      if (job || child) throw new ApiError(0, 'busy', 'Wait for the current download or game to finish first.');
      await account.signOut().catch(() => {});
      settings.backendUrl = next;
      await writeAtomic(settingsFile(), JSON.stringify(settings));
      checkForUpdate();
    }
    return next;
  },
};

function createWindow() {
  win = new BrowserWindow({
    width: 1120, height: 720, minWidth: 900, minHeight: 600, show: false, title: 'Globe', backgroundColor: '#b7a6e6', autoHideMenuBar: true,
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
  protocol.handle('globe', (req) => {
    const u = new URL(req.url);
    const file = path.normalize(path.join(ui, decodeURIComponent(u.pathname)));
    if (u.host !== 'app' || !file.startsWith(ui + path.sep)) return new Response('Not found', { status: 404 });
    return net.fetch(pathToFileURL(file).href);
  });
  session.defaultSession.setPermissionRequestHandler((_w, permission, done) => done(permission === 'clipboard-sanitized-write'));

  session.defaultSession.setSpellCheckerLanguages([]); // otherwise it fetches dictionaries from Google
  session.defaultSession.setSpellCheckerEnabled(false);
  await loadSettings();
  const data = app.getPath('userData');
  account = new Account({
    file: path.join(data, 'session.json'), baseUrl,
    seal: (t) => (canSeal() ? safeStorage.encryptString(t) : null),
    unseal: (b) => { if (!canSeal()) throw new Error('no key store'); return safeStorage.decryptString(b); },
    onSignedOut: (message) => send('signed-out', { message }),
  });
  await account.load();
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
