import { Planet, paintSky } from './planet.js';
import { WorldMap } from './world.js';
import { MapView } from './mapview.js';

const $ = (id) => document.getElementById(id);
const el = (tag, text, ...kids) => { const e = document.createElement(tag); if (text != null) e.textContent = text; e.append(...kids); return e; };
const call = async (name, ...args) => { const r = await window.globe.call(name, ...args); if (r.error) throw r.error; return r.ok; };
const num = new Intl.NumberFormat();
const day = (s, year) => new Date(s).toLocaleDateString(undefined, { month: 'short', day: 'numeric', ...(year && { year: 'numeric' }) });

const planet = new Planet($('planet'));
const view = new MapView($('map'));
let S, page = null, worlds = [], worldId = null, running = false, visit = 0;

const sky = () => paintSky($('sky'));
sky();
let skyTimer; addEventListener('resize', () => { clearTimeout(skyTimer); skyTimer = setTimeout(sky, 80); });

// ---- pages ----
const pages = ['home', 'map', 'news', 'profile', 'settings'];
function go(to) {
  page = to;
  for (const p of pages) $(`page-${p}`).hidden = p !== to;
  for (const b of document.querySelectorAll('header [data-page]')) if (b.dataset.page === to) b.setAttribute('aria-current', 'page'); else b.removeAttribute('aria-current');
  $('planet').hidden = to !== 'home' && to !== null; planet.shown = !$('planet').hidden;
  $('page-settings').classList.toggle('in', S.signedIn);
  $('settings-back').hidden = S.signedIn;
  $('gate').hidden = S.signedIn || to === 'settings';
  $('shell').hidden = !S.signedIn;
  if (to) document.querySelector(`#page-${to} h1`)?.focus();
  if (to === 'home') { loadServer(); loadNews(); loadMap(); }
  if (to === 'map') loadMap();
  if (to === 'news') loadNews();
  if (to === 'profile') loadProfile();
  if (to === 'settings') { $('f-url').value = S.backendUrl; $('s-note').textContent = ''; $('s-note').className = ''; }
}
for (const b of document.querySelectorAll('[data-page]')) b.addEventListener('click', () => go(b.dataset.page));

// ---- signing in ----
const modes = {
  in: { title: 'Sign in', go: 'Sign in', swap: 'Create an account', help: '', pass: 'Password', auto: 'current-password' },
  new: { title: 'Create your account', go: 'Create account', swap: 'Sign in instead', help: 'Your username is the name other players see.', pass: 'Password, 8 characters or more', auto: 'new-password' },
  forgot: { title: 'Reset your password', go: 'Set new password', swap: 'Back to sign in', help: 'Use the recovery code you saved when you created your account.', pass: 'New password, 8 characters or more', auto: 'new-password' },
};
let mode;
function setMode(m) {
  mode = m; const t = modes[m];
  $('auth-title').textContent = t.title; $('auth-go').textContent = t.go; $('auth-swap').textContent = t.swap; $('l-pass').textContent = t.pass;
  $('auth-help').textContent = t.help; $('auth-help').hidden = !t.help;
  $('l-code').hidden = m !== 'forgot'; $('auth-forgot').hidden = m !== 'in';
  $('f-pass').autocomplete = t.auto; $('f-pass').value = ''; $('f-code').value = ''; $('auth-error').textContent = '';
  ($('f-user').value ? $(m === 'forgot' ? 'f-code' : 'f-pass') : $('f-user')).focus();
}
$('auth-swap').onclick = () => setMode(mode === 'in' ? 'new' : 'in');
$('auth-forgot').onclick = () => setMode('forgot');
$('auth-settings').onclick = () => go('settings');
$('settings-back').onclick = () => { go(null); setMode('in'); };
$('auth').addEventListener('submit', async (e) => {
  e.preventDefault();
  const u = $('f-user').value.trim(), p = $('f-pass').value, c = $('f-code').value.trim(), err = $('auth-error');
  if (!u || !p || (mode === 'forgot' && !c)) { err.textContent = 'Fill in every field to continue.'; return; }
  $('auth-go').disabled = true; err.textContent = '';
  try {
    const r = await (mode === 'in' ? call('signIn', u, p) : mode === 'new' ? call('register', u, p) : call('recover', u, c, p));
    $('f-pass').value = $('f-code').value = '';
    S.signedIn = true; S.username = r.username;
    enter();
    if (r.recoveryCode) { $('code').textContent = r.recoveryCode; $('copy-code').textContent = 'Copy code'; $('code-dialog').showModal(); }
  } catch (x) { err.textContent = x.message; $('f-pass').select(); } finally { $('auth-go').disabled = false; }
});
$('copy-code').onclick = async () => { await navigator.clipboard.writeText($('code').textContent); $('copy-code').textContent = 'Copied'; };
$('code-done').onclick = () => { $('code').textContent = ''; $('code-dialog').close(); };
$('code-dialog').addEventListener('cancel', (e) => e.preventDefault()); // it is shown once, so Escape must not lose it

function enter() {
  $('who').textContent = S.username;
  $('hello').textContent = `Welcome, ${S.username}`;
  worlds = []; worldId = null; planet.show(null);
  go('home');
}
function leave(message) {
  Object.assign(S, { signedIn: false, username: null });
  worlds = []; worldId = null; view.open(null); view.places.clear(); planet.show(null);
  go(null); setMode('in');
  $('auth-error').textContent = message ?? '';
}
window.globe.on('signed-out', (e) => leave(e.message));
$('sign-out').onclick = async () => { await call('signOut').catch(() => {}); leave(); };
$('sign-out-all').onclick = async () => {
  try { await call('signOut', true); leave(); } catch (x) { $('p-error').textContent = x.message; }
};

// ---- play and updates ----
const size = (n) => (n >= 1e9 ? `${(n / 1e9).toFixed(2)} GB` : `${Math.max(0, n / 1e6).toFixed(n < 1e7 ? 1 : 0)} MB`);
function showUpdate(u) {
  S.update = u;
  const b = $('play'), busy = ['installing', 'preparing', 'repairing'].includes(u.phase), v = u.installed?.version;
  const [label, act, off] = running ? ['Playing', null, true]
    : u.phase === 'ready' ? ['Play', 'play'] : u.phase === 'available' ? [u.installed ? 'Update' : 'Install', 'install']
    : u.phase === 'paused' ? ['Resume download', 'install'] : u.phase === 'damaged' ? ['Repair', 'repair']
    : u.phase === 'error' ? ['Try again', u.offline ? 'checkForUpdate' : 'install'] : u.phase === 'none' ? ['Check again', 'checkForUpdate']
    : u.phase === 'checking' && v ? ['Play', null, true] : ['Checking', null, true];
  b.textContent = label; b.disabled = !!off; b.dataset.act = act ?? ''; b.hidden = busy;
  $('progress').hidden = !busy;
  if (busy) {
    const p = u.total ? u.done / u.total : 0, left = u.speed > 0 ? (u.total - u.done) / u.speed : 0;
    if (u.total) $('bar').value = p; else $('bar').removeAttribute('value');
    $('bar-text').textContent = !u.total ? (u.phase === 'repairing' ? 'Checking files' : 'Getting ready')
      : `${size(u.done)} of ${size(u.total)}${left > 5 ? `, ${left > 90 ? `${Math.round(left / 60)} min` : `${Math.round(left)} s`} left` : ''}`;
  }
  $('status').textContent = u.message ?? (running ? 'Globe is running.'
    : u.phase === 'ready' ? (u.justUpdated && u.installed.notes ? `Version ${v} installed. ${u.installed.notes}` : `Version ${v} is up to date.`)
    : u.phase === 'none' ? "Globe hasn't been released for your system yet." : u.phase === 'available' ? `Version ${u.next.version} is ready to download.`
    : u.phase === 'paused' ? 'Paused. It will continue where it left off.' : busy && u.next && u.installed ? `Updating to version ${u.next.version}.` : '');
  $('s-game').textContent = v ? `Version ${v} is installed.` : 'Globe is not installed yet.';
  $('repair').disabled = busy || running || !v; 
}
window.globe.on('update', showUpdate);
window.globe.on('game', (g) => {
  running = g.running; showUpdate({ ...S.update, message: g.message });
  if (!running && page === 'home') { loadServer(); loadMap(); }
});
$('play').onclick = async () => {
  const act = $('play').dataset.act;
  if (!act) return;
  $('play').disabled = true;
  try { await call(act); } catch (x) { if (S.signedIn) showUpdate({ ...S.update, message: x.message }); }
  if (act === 'play' && !running && S.update.phase === 'ready') $('play').disabled = false;
};
$('pause').onclick = () => call('pause');
$('repair').onclick = async () => { await call('repair'); if (S.signedIn) go('home'); };
$('open-folder').onclick = () => call('openGameFolder');
$('backend').addEventListener('submit', async (e) => {
  e.preventDefault();
  const n = $('s-note');
  try {
    const next = await call('setBackend', $('f-url').value), changed = next !== S.backendUrl;
    S.backendUrl = next; $('f-url').value = next;
    if (changed && S.signedIn) return leave();
    n.className = ''; n.textContent = 'Address saved.';
  } catch (x) { n.className = 'error'; n.textContent = x.message; }
});
const showLauncher = (l) => { $('banner').hidden = !l; if (l) $('banner').firstElementChild.textContent = `Launcher ${l.version} is ready.`; };
window.globe.on('launcher', showLauncher);
$('banner-go').onclick = async () => { try { await call('applyLauncher'); } catch (x) { $('banner').firstElementChild.textContent = x.message; } };

// ---- home ----
async function loadServer() {
  let t;
  try {
    const s = (await call('servers')).servers.find((x) => x.default);
    t = !s?.online ? 'The server is offline right now.' : s.players === 0 ? 'The server is up. Be the first one on.' : s.players === 1 ? '1 player is on right now.' : `${num.format(s.players)} players are on right now.`;
  } catch (x) { t = x.message; }
  $('server').textContent = t;
}

/** Turns simple news text into page elements. Everything goes in as text, never as HTML. */
function rich(body) {
  const out = [], inline = (node, s) => {
    let i = 0;
    for (const m of s.matchAll(/\*\*([^*]+)\*\*|\[([^\]]+)\]\((https:\/\/[^\s)]+)\)/g)) {
      node.append(s.slice(i, m.index)); i = m.index + m[0].length;
      if (m[1]) node.append(el('strong', m[1]));
      else { const b = el('button', m[2]); b.className = 'link'; b.title = m[3]; b.onclick = () => call('openLink', m[3]); node.append(b); }
    }
    node.append(s.slice(i));
    return node;
  };
  for (const block of body.split(/\n\s*\n/)) {
    const lines = block.split('\n').map((l) => l.trim()).filter(Boolean);
    if (!lines.length) continue;
    if (/^#+ /.test(lines[0])) out.push(el('h3', lines.shift().replace(/^#+ /, '')));
    if (lines.length && lines.every((l) => /^[-*] /.test(l))) out.push(el('ul', null, ...lines.map((l) => inline(el('li'), l.slice(2)))));
    else if (lines.length) out.push(inline(el('p'), lines.join(' ')));
  }
  return out;
}
async function loadNews() {
  let posts;
  try { posts = (await call('news')).posts; } catch (x) { if (page === 'news') $('posts').replaceChildren(el('p', x.message)); return; }
  $('latest').replaceChildren(...posts.slice(0, 2).map((p) => {
    const b = el('button', null, el('span', day(`${p.date}T12:00`)), el('b', p.title));
    b.onclick = () => { go('news'); document.getElementById(`n-${p.id}`)?.scrollIntoView(); };
    return b;
  }));
  $('posts').replaceChildren(...(posts.length ? posts.map((p) => {
    const a = el('article', null, el('time', day(`${p.date}T12:00`, true)), el('h2', p.title), ...rich(p.body)); a.id = `n-${p.id}`; return a;
  }) : [el('p', 'No news yet.')]));
}

// ---- map ----
async function loadMap() {
  const me = ++visit, name = S.username;
  try {
    const r = await call('worlds'), profile = await call('me');
    if (S.username !== name) return;
    worlds = r.worlds.map((w) => Object.assign(worlds.find((x) => x.id === w.id && x.width === w.width && x.depth === w.depth) ?? new WorldMap(w, r.cell_blocks), { cells: w.cells, name: w.name }));
    worldId = worlds.some((w) => w.id === worldId) ? worldId : (worlds.find((w) => w.id === profile.world) ?? worlds[0])?.id ?? null;
    const w = worlds.find((x) => x.id === worldId);
    if (w) { const v = w.version; await w.refresh(); if (S.username !== name || me !== visit) return; if (w.version !== v || planet.world !== w) { planet.world = w; planet.show(w); } }
    $('mapped').textContent = w ? `You've uncovered ${num.format(w.cells)} ${w.cells === 1 ? 'area' : 'areas'} of ${w.name}.` : 'Your map is all clouds. Explore to clear it.';
    if (page === 'map') showWorlds();
    $('map-note').textContent = w ? '' : 'Your map is all clouds. Places appear here as you discover them in the game.';
  } catch (x) {
    if (S.signedIn) { $('map-note').textContent = x.message; $('mapped').textContent = ''; }
  }
  $('map-note').hidden = !$('map-note').textContent; $('mapped').hidden = !$('mapped').textContent;
}
function showWorlds() {
  const w = worlds.find((x) => x.id === worldId) ?? null;
  $('worlds').hidden = !w; $('map-tools').hidden = !w;
  $('worlds').replaceChildren(...worlds.map((x) => {
    const b = el('button', x.name); b.setAttribute('aria-pressed', x.id === worldId);
    b.onclick = () => { worldId = x.id; loadMap(); };
    return b;
  }));
  $('find-me').hidden = !w?.you;
  if (view.world !== w) view.open(w); else view.draw();
}
$('zoom-in').onclick = () => view.zoom(1.5);
$('zoom-out').onclick = () => view.zoom(1 / 1.5);
$('find-me').onclick = () => view.home();

// ---- profile ----
async function loadProfile() {
  $('p-name').textContent = S.username; $('p-error').textContent = '';
  try {
    const m = await call('me'), h = Math.floor(m.playtime_s / 3600), min = Math.floor(m.playtime_s / 60) % 60;
    const facts = [['Joined', day(m.created_at * 1000, true)], ['Time played', m.playtime_s ? (h ? `${h} h ${min} min` : `${min} min`) : 'Not played yet'],
      ['Last seen on', m.world_name], ['Nation', m.nation || null], ['Credits', m.credits == null ? null : num.format(m.credits)],
      ['Areas uncovered', num.format(m.cells)], ['Places found', num.format(m.places)], ['Role', m.role === 'admin' ? 'Admin' : null]];
    $('p-facts').replaceChildren(...facts.filter(([, v]) => v).flatMap(([k, v]) => [el('dt', k), el('dd', v)]));
  } catch (x) { $('p-error').textContent = x.message; }
}

// ---- start ----
S = (await window.globe.call('start')).ok;
running = S.running;
$('s-version').textContent = `Launcher ${S.version}.${S.remembers ? '' : " This computer has no secure key store, so you'll sign in each time you open the launcher."}`;
showUpdate(S.update); showLauncher(S.launcher);
if (S.signedIn) enter(); else { go(null); setMode('in'); }
setInterval(() => { if (!document.hidden && S.signedIn && page === 'map') loadMap(); }, 5000);
setInterval(() => { if (!document.hidden && S.signedIn && page === 'home') { loadServer(); loadMap(); } }, 30000);
