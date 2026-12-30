import { Scene } from './space/scene.js';
import { Discoveries } from './space/discoveries.js';
import { height } from './space/ship.js';
import { LANGUAGES, language, locale, setLanguage, translatePage } from './words.js';

const $ = (id) => document.getElementById(id);
const el = (tag, text, ...kids) => { const e = document.createElement(tag); if (text != null) e.textContent = text; e.append(...kids); return e; };
const call = async (name, ...args) => { const r = await window.globe.call(name, ...args); if (r.error) throw r.error; return r.ok; };
const num = { format: (n) => new Intl.NumberFormat(locale()).format(n) };
const day = (s, year) => new Date(s).toLocaleDateString(locale(), { month: 'short', day: 'numeric', ...(year && { year: 'numeric' }) });

let homes = {}; // where the bed, the own plot and the nation are
let S, page = null, seen = new Map(), running = false, visit = 0, scene = null;

// ---- pages ----
const pages = ['home', 'map', 'news', 'profile', 'settings'];
function go(to) {
  page = to;
  for (const p of pages) $(`page-${p}`).hidden = p !== to;
  for (const b of document.querySelectorAll('header [data-page]')) if (b.dataset.page === to) b.setAttribute('aria-current', 'page'); else b.removeAttribute('aria-current');
  document.body.classList.toggle('on-map', to === 'map');
  $('space').tabIndex = to === 'map' ? 0 : -1;
  if (scene) {
    if (to === 'map') { $('space').setAttribute('role', 'application'); $('space').setAttribute('aria-label', 'Map of the worlds. Arrow keys turn the view, plus and minus zoom, Escape goes further out.'); $('space').removeAttribute('aria-hidden'); scene.map(); } else { $('space').setAttribute('aria-hidden', 'true'); scene.home(to && to !== 'home' ? 'aside' : 'home'); }
  }
  $('page-settings').classList.toggle('in', S.signedIn);
  $('settings-back').hidden = S.signedIn;
  $('gate').hidden = S.signedIn || to === 'settings';
  $('shell').hidden = !S.signedIn;
  if (to) document.querySelector(`#page-${to} h1`)?.focus();
  if (to === 'home') { loadServer(); loadNews(); loadMap(); }
  if (to === 'map') loadMap();
  if (to === 'news') loadNews();
  if (to === 'profile') loadProfile();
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
    showCode(r.recoveryCode);
  } catch (x) { err.textContent = x.message; $('f-pass').select(); } finally { $('auth-go').disabled = false; }
});
function showCode(code) { if (code) { $('code').textContent = code; $('copy-code').textContent = 'Copy code'; $('code-dialog').showModal(); } }
$('copy-code').onclick = async () => { await navigator.clipboard.writeText($('code').textContent); $('copy-code').textContent = 'Copied'; };
$('code-done').onclick = () => { $('code').textContent = ''; $('code-dialog').close(); };
$('code-dialog').addEventListener('cancel', (e) => e.preventDefault()); // it is shown once, so Escape must not lose it

function enter() {
  $('who').textContent = S.username;
  $('hello').textContent = `Welcome, ${S.username}`;
  seen = new Map(); homes = {}; scene?.setData(seen); scene?.setHomes(homes);
  go('home');
}
function leave(message) {
  Object.assign(S, { signedIn: false, username: null });
  $('split-dialog').close();
  seen = new Map(); homes = {}; scene?.setData(seen); scene?.setHomes(homes); scene?.setShip(null); showWhere(null);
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
  $('split').hidden = act !== 'play' || !u.installed.split;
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

// ---- split screen: a second player with an account of their own ----
let second = null, creating = false;
function showSecond(name, message = '') {
  second = name; $('d-in').hidden = !name; $('d-form').hidden = !!name; $('d-two').textContent = name ?? '';
  $('d-play').disabled = !name; $('d-error').textContent = message;
}
function setCreating(on) {
  const t = modes[on ? 'new' : 'in']; creating = on;
  $('d-go').textContent = t.go; $('d-swap').textContent = t.swap; $('d-lpass').textContent = t.pass; $('d-pass').value = ''; $('d-error').textContent = '';
}
$('split').onclick = async () => {
  const r = await call('split');
  $('d-one').textContent = S.username; $('d-weak').textContent = r.weak ?? ''; $('d-weak').hidden = !r.weak;
  $('d-user').value = ''; setCreating(false); showSecond(r.second); $('split-dialog').showModal();
  $(r.second ? 'd-play' : 'd-user').focus();
};
$('d-swap').onclick = () => { setCreating(!creating); $($('d-user').value ? 'd-pass' : 'd-user').focus(); };
$('d-form').addEventListener('submit', async (e) => {
  e.preventDefault();
  const u = $('d-user').value.trim(), p = $('d-pass').value;
  if (!u || !p) { $('d-error').textContent = 'Fill in every field to continue.'; return; }
  $('d-go').disabled = true; $('d-error').textContent = '';
  try {
    const r = await call(creating ? 'registerSecond' : 'signInSecond', u, p);
    $('d-pass').value = ''; showSecond(r.username); $('d-play').focus(); showCode(r.recoveryCode);
  } catch (x) { $('d-error').textContent = x.message; $('d-pass').select(); } finally { $('d-go').disabled = false; }
});
$('d-change').onclick = async () => { await call('signOutSecond').catch(() => {}); setCreating(false); showSecond(null); $('d-user').focus(); };
$('d-close').onclick = () => $('split-dialog').close();
$('d-play').onclick = async () => {
  $('d-play').disabled = true; $('d-error').textContent = '';
  try { await call('play', true); $('split-dialog').close(); } catch (x) { $('d-error').textContent = x.message; } finally { $('d-play').disabled = !second; }
};
window.globe.on('second', (e) => showSecond(null, e.message));

$('pause').onclick = () => call('pause');
$('repair').onclick = async () => { await call('repair'); if (S.signedIn) go('home'); };
$('open-folder').onclick = () => call('openGameFolder');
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
    b.translate = false; b.onclick = () => { go('news'); document.getElementById(`n-${p.id}`)?.scrollIntoView(); };
    return b;
  }));
  $('posts').replaceChildren(...(posts.length ? posts.map((p) => {
    const a = el('article', null, el('time', day(`${p.date}T12:00`, true)), el('h2', p.title), ...rich(p.body)); a.id = `n-${p.id}`; a.translate = false; return a;
  }) : [el('p', 'No news yet.')]));
}

// ---- the worlds ----
const body = (id) => scene?.body(id);
/** The solar system from the backend: where everything is, how far it has turned, and pictures of it. */
function showSpace(d) {
  if (!scene || !d) return;
  if (d.universe && scene.setUniverse(d.universe)) buildDock();
  scene.setTime(d.time);
  for (const [id, sha] of Object.entries(d.orbits ?? {})) scene.setPicture(id, `orbit/${sha}.png`);
  for (const [id, sha] of Object.entries(d.glows ?? {})) scene.setGlow(id, `orbit/${sha}.png`);
}
const loadSpace = async () => { try { showSpace(await call('space')); } catch { /* the last known one stays */ } };

async function loadMap() {
  const me = ++visit, name = S.username;
  try {
    const [r, profile] = await Promise.all([call('worlds'), call('me')]);
    if (S.username !== name || me !== visit) return;
    const next = new Map(r.worlds.map((w) => {
      const old = seen.get(w.id);
      return [w.id, Object.assign(old && old.width === w.width && old.depth === w.depth ? old : new Discoveries(w, r.cell_blocks), { cells: w.cells, name: w.name })];
    }));
    await Promise.all([...next.values()].map((w) => w.refresh()));
    if (S.username !== name || me !== visit) return;
    seen = next; scene?.setData(seen);
    scene?.setShip(profile.ship); homes = profile.homes ?? {}; scene?.setHomes(homes);
    if (profile.globe && scene?.homeId !== profile.globe && page !== 'map') scene?.home(page && page !== 'home' ? 'aside' : 'home', profile.globe);
    showWhere(profile); $('map-note').textContent = '';
  } catch (x) { if (S.signedIn) $('map-note').textContent = x.message; }
  showCard();
}
const areas = (w) => `${num.format(w.cells)} ${w.cells === 1 ? 'area' : 'areas'}`;
function showWhere(profile) {
  const b = body(profile?.globe ?? scene?.homeId), w = b && seen.get(b.id), at = profile?.world && profile.world !== b?.id ? body(profile.world) : null;
  const s = profile?.ship, near = s && body(s.near);
  if (near) {
    $('w-name').textContent = near.name;
    $('mapped').textContent = near.kind === 'station' ? `You're aboard the ${s.name}, ${num.format(height(s, near))} blocks from the station.` : `You're aboard the ${s.name}, ${num.format(height(s, near))} blocks up.`;
    return;
  }
  $('w-name').textContent = b?.name ?? 'Your map';
  $('mapped').textContent = at ? `You're docked at ${at.name}.` : w ? `You've uncovered ${areas(w)} here.` : "You haven't landed anywhere yet.";
}

let current = null; // the world the map is on, or null for all of them
function showCard() {
  const b = body(current), w = b && seen.get(b.id), spots = w ? w.places.filter((p) => p.kind !== 'planet').length : 0;
  $('c-name').textContent = b ? b.name : 'All worlds';
  $('c-tag').textContent = b ? b.tagline : 'Pick a world to fly to it.';
  $('c-seen').textContent = !b ? '' : w ? `You've uncovered ${areas(w)}${spots ? ` and found ${spots} ${spots === 1 ? 'place' : 'places'}` : ''}.` : "You haven't been here yet.";
  for (const k of ['bed', 'plot', 'nation']) $(`to-${k}`).hidden = !scene || !homes[k] || !body(homes[k].world);
  $('find-me').hidden = !scene?.shipHere && ![...seen.values()].some((x) => x.you);
  for (const n of $('dock').querySelectorAll('[data-id]')) {
    n.setAttribute('aria-current', n.dataset.id === (current ?? '')); n.classList.toggle('you', !!seen.get(n.dataset.id)?.you);
  }
  const top = b?.home ?? b?.id;
  for (const n of $('dock').querySelectorAll('.system')) n.classList.toggle('open', n.dataset.system === top);
}
function buildDock() {
  const orbs = [], orb = (b, px) => {
    const c = el('canvas'), k = Math.ceil(px * Math.max(1.5, devicePixelRatio)), n = el('button', null, Object.assign(el('span', null, c), { className: 'ball' }), el('span', b.kind === 'station' ? b.name.replace(/ Station$/, '') : b.name));
    c.width = c.height = k; n.dataset.id = b.id; n.onclick = () => scene.goTo(b.id); orbs.push({ id: b.id, canvas: c });
    return n;
  };
  const all = el('button'); all.dataset.id = ''; all.onclick = () => scene.universe();
  all.innerHTML = '<span class="ball"><svg viewBox="0 0 44 44" aria-hidden="true"><circle cx="22" cy="22" r="4.5" fill="#ffb14a" stroke="none"/><ellipse cx="22" cy="22" rx="11.5" ry="6"/><ellipse cx="22" cy="22" rx="19" ry="11"/><circle cx="33" cy="20.4" r="2.4" fill="#6fd6ff" stroke="none"/><circle cx="7.5" cy="29" r="2.8" fill="#a6b9de" stroke="none"/></svg></span><span>All worlds</span>';
  $('dock').replaceChildren(all, ...scene.u.planets.map((p) => {
    const s = el('div', null, orb(p, 44)); s.className = 'system'; s.dataset.system = p.id;
    if (p.children.length) { const m = el('div', null, el('div', null, ...p.children.map((c) => orb(c, 28)))); m.className = 'moons'; s.append(m); }
    return s;
  }));
  scene.setOrbs(orbs); showCard();
}
$('zoom-in').onclick = () => scene?.zoom(0.55);
$('zoom-out').onclick = () => scene?.zoom(1 / 0.55);
$('find-me').onclick = () => scene?.findMe();
for (const k of ['bed', 'plot', 'nation']) $(`to-${k}`).onclick = () => scene?.goOver(homes[k].world, () => homes[k]);
$('open-map').onclick = () => go('map');
addEventListener('keydown', (e) => { if (e.key === 'Escape' && page === 'map' && !scene?.back()) go('home'); });

// ---- donations: the button in the corner, and the welcome on the first start ----
/** The button is there as soon as the server names a donation page, also when it could not be reached at the start. */
async function loadDonate() {
  if (!$('give').hidden) return;
  const donate = await call('donatePage').catch(() => null);
  if (!donate) return;
  $('give').onclick = () => { call('openLink', donate).catch(() => {}); };
  $('give').hidden = false;
}
async function showWelcome() {
  const donate = await call('welcome').catch(() => null);
  if (!donate) return;
  $('welcome-help').onclick = () => { call('openLink', donate).catch(() => {}); $('welcome').close(); };
  $('welcome-done').onclick = () => $('welcome').close();
  $('welcome').showModal();
}

// ---- profile ----
async function loadProfile() {
  $('p-name').textContent = S.username; $('p-error').textContent = '';
  try {
    const on = (p) => (p && body(p.world) ? `On ${body(p.world).name}` : null);
    const m = await call('me'), h = Math.floor(m.playtime_s / 3600), min = Math.floor(m.playtime_s / 60) % 60;
    const facts = [['Joined', day(m.created_at * 1000, true)], ['Time played', m.playtime_s ? (h ? `${h} h ${min} min` : `${min} min`) : 'Not played yet'],
      ['Last seen on', m.world_name], ['Nation', m.nation || null], ['Home|bed', on(m.homes?.bed)], ['Own plot', on(m.homes?.plot)], ['Credits', m.credits == null ? null : num.format(m.credits)],
      ['Areas uncovered', num.format(m.cells)], ['Places found', num.format(m.places)], ['Role', m.role === 'admin' ? 'Admin' : null]];
    $('p-facts').replaceChildren(...facts.filter(([, v]) => v).flatMap(([k, v]) => [el('dt', k), Object.assign(el('dd', v), { translate: k !== 'Nation' })]));
  } catch (x) { $('p-error').textContent = x.message; }
}

// ---- language ----
function showLanguage() {
  $('lang').replaceChildren(...Object.entries(LANGUAGES).map(([id, name]) => Object.assign(el('option', name), { value: id, selected: id === language() })));
}

// ---- start ----
S = (await window.globe.call('start')).ok;
setLanguage(S.language); showLanguage();
const translateAgain = translatePage(document);
$('lang').onchange = async () => {
  await call('setLanguage', $('lang').value).catch(() => {});
  setLanguage($('lang').value); translateAgain();
  if (page === 'home') { loadServer(); loadNews(); loadMap(); } // numbers and dates
};
running = S.running;
try {
  scene = new Scene($('space'), $('tags'), {
    focus: (id) => { current = id; if (scene) showCard(); },
    pick: (id) => { if (page === 'map') scene.goTo(id); else if (page === 'home') { go('map'); if (id !== scene.focus) scene.goTo(id); } },
  });
  buildDock(); showSpace(S.space); if (S.signedIn) scene.setShip(S.space.ship, true); if (S.space.globe) scene.home('home', S.space.globe, true);
} catch (e) { console.error(e); scene = null; document.body.classList.add('no-3d'); $('c-tag').textContent = "This computer can't draw the map. Updating your graphics driver may help."; $('dock').hidden = $('map-tools').hidden = true; }
$('s-version').textContent = `Launcher ${S.version}.${S.remembers ? '' : " This computer has no secure key store, so you'll sign in each time you open the launcher."}`;
$('s-test').textContent = S.testing ? `Testing with Globe at ${S.testing}` : ''; $('s-test').hidden = !S.testing;
showUpdate(S.update); showLauncher(S.launcher); showWhere(null);
if (S.signedIn) enter(); else { go(null); setMode('in'); }
loadSpace(); loadDonate(); showWelcome();
setInterval(() => { if (!document.hidden && S.signedIn && page === 'map') loadMap(); }, 5000);
setInterval(() => { if (!document.hidden && S.signedIn && page === 'home') { loadServer(); loadMap(); } }, 30000);
setInterval(() => { if (!document.hidden) { loadSpace(); loadDonate(); } }, 60000);
