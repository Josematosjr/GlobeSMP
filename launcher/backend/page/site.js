// The website: the launcher's solar system in the browser, with what is going on in Globe right now. Signed in, it
// shows a player their own ship, map and home. Everything from the server goes into the page as text, never as HTML.
import { Scene } from '/space/scene.js';
import { Discoveries } from '/space/discoveries.js';
import { height } from '/space/ship.js';

const $ = (id) => document.getElementById(id);
const el = (tag, text, ...kids) => { const e = document.createElement(tag); if (text != null) e.textContent = text; e.append(...kids); return e; };
const link = (text, href, ...kids) => Object.assign(el('a', text, ...kids), { href });
const num = new Intl.NumberFormat();
const day = (s, year) => new Date(s).toLocaleDateString(undefined, { month: 'short', day: 'numeric', ...(year && { year: 'numeric' }) });
const many = (n, one, more) => `${num.format(n)} ${n === 1 ? one : more}`;

// Pictures from the game, in page/shots/.
const SHOTS = {
  earth: ['Evening in Little Harrow', 'A reef full of life', 'A lake under the ground'],
  oruna: ['The market of First Landing', 'A giant crimson tree', 'A hidden ring of trees'],
  luna: ['Earth above the grey hills', 'Ruins that nobody can explain'],
  ashka: ['Lava under a red sky', 'Pillar Town at night', 'Last Stop, the old station'],
  mirel: ['Snow over the ice fields', 'A frozen lake under the ground', 'Bones of something very large'],
  aeris: ['A cathedral above the clouds', 'Sky whales carry gardens', 'The Gloomwood in The Below'],
  meridian: ['Meridian Station over Earth', 'The concourse', 'The atrium'],
};
const SHIPS = [ // numbers from game/project/data/items.json
  { item: 'ship_wren', name: 'Wren', text: 'Small, quick and yours. It is the first ship you build.', seats: 1, cargo: 9, near: 90, far: 1500 },
  { item: 'ship_heron', name: 'Heron', text: 'Room for a crew, and the fastest of the three.', seats: 4, cargo: 27, near: 110, far: 2200 },
  { item: 'ship_pelican', name: 'Pelican', text: 'Slow, with a huge hold and seats for ten. Built for trade, with rooms to live in.', seats: 10, cargo: 81, near: 70, far: 1200 },
];

let scene = null, page = null, current = null, homes = {}, seen = new Map(), profile = null, ship = SHIPS[0], visit = 0;

// ---- talking to Globe ----
// The key to the account stays in this tab and is gone when the tab closes.
const KEY = 'globe-session', keep = { get: () => { try { return sessionStorage.getItem(KEY); } catch { return keep.v ?? null; } }, set: (v) => { keep.v = v; try { if (v) sessionStorage.setItem(KEY, v); else sessionStorage.removeItem(KEY); } catch { /* only for this page then */ } } };
let access = null, until = 0, renewing = null;
const problem = (code, message) => Object.assign(new Error(message), { code });
async function ask(method, path, body, token) {
  let r, d;
  try {
    r = await fetch(path, { method, body: body && JSON.stringify(body), headers: token ? { Authorization: `Bearer ${token}` } : {}, signal: AbortSignal.timeout(20000), credentials: 'omit' });
    d = await r.json();
  } catch { throw problem('offline', "Globe can't be reached right now. Try again in a minute."); }
  if (!r.ok) throw problem(d.error?.code, d.error?.message ?? 'Something broke on the side of Globe. Try again in a minute.');
  return d;
}
function take(t) { access = t.access_token; until = Date.now() + (t.expires_in - 60) * 1000; keep.set(t.refresh_token); }
const renew = () => (renewing ??= ask('POST', '/v1/auth/refresh', { refresh_token: keep.get() }).then(take).finally(() => { renewing = null; }));
/** A call for the signed-in player. */
async function mine(path, method = 'GET', body) {
  try {
    if (!access || Date.now() > until) await renew();
    return await ask(method, path, body, access);
  } catch (x) {
    if (x.code !== 'offline' && ['signed_out', 'sign_in', 'bad_token', 'banned'].includes(x.code)) leave(x.message);
    throw x;
  }
}
// discoveries.js asks for the map the way the launcher does.
window.globe = { call: async (_, world, since, stamp) => { try { return { ok: await mine(`/v1/me/map/${world}?since=${since}&stamp=${encodeURIComponent(stamp)}`) }; } catch (error) { return { error }; } } };
const signedIn = () => !!keep.get();

// ---- pages ----
const pages = ['home', 'worlds', 'ships', 'nations', 'news', 'you'];
function route(first = false) {
  const [to, id] = location.hash.slice(1).split('/'), was = page;
  page = pages.includes(to) ? to : 'home';
  for (const p of pages) $(`page-${p}`).hidden = p !== page;
  for (const a of document.querySelectorAll('header [data-page]')) if (a.dataset.page === page) { a.setAttribute('aria-current', 'page'); a.scrollIntoView({ block: 'nearest', inline: 'nearest' }); } else a.removeAttribute('aria-current');
  const map = page === 'worlds', c = $('space');
  document.body.classList.toggle('on-map', map); c.tabIndex = map ? 0 : -1;
  if (map) { c.setAttribute('role', 'application'); c.setAttribute('aria-label', 'Map of the worlds. Arrow keys turn the view, plus and minus zoom, Escape goes further out.'); c.removeAttribute('aria-hidden'); } else { c.removeAttribute('role'); c.setAttribute('aria-hidden', 'true'); }
  if (page === 'ships') { ship = SHIPS.find((s) => s.name.toLowerCase() === id) ?? ship; showShip(); }
  if (scene) {
    if (page !== 'ships') scene.setShip(profile?.ship ?? null, first);
    if (map) {
      if (body(id)) { scene.map(); if (current !== id || was !== 'worlds') scene.goTo(id); } else if (was === 'worlds') scene.universe(); else scene.map();
    } else scene.home(page === 'home' || page === 'ships' ? 'home' : 'aside', scene.homeId, first);
  }
  document.title = page === 'home' ? 'Globe' : `${{ worlds: 'Worlds', ships: 'Ships', nations: 'Nations', news: 'News', you: signedIn() ? 'Your account' : 'Sign in' }[page]} in Globe`;
  if (!first) [...document.querySelectorAll(`#page-${page} h1`)].find((h) => h.offsetParent)?.focus({ preventScroll: true });
  if (map) showCard();
  if (signedIn() && ['home', 'worlds', 'you'].includes(page)) loadMine();
}
addEventListener('hashchange', () => { for (const d of document.querySelectorAll('dialog[open]')) d.close(); route(); });

// ---- home ----
async function loadState() {
  try {
    const s = (await ask('GET', '/v1/servers')).servers.find((x) => x.default);
    $('state').textContent = !s?.online ? 'The server is taking a short break. Try again in a few minutes.' : s.players === 0 ? 'The server is up. Be the first one on.' : s.players === 1 ? 'One person is playing right now.' : `${num.format(s.players)} people are playing right now.`;
  } catch { /* the last known one stays */ }
}
async function loadCommunity() {
  let c;
  try { c = await ask('GET', '/v1/community'); } catch { return; }
  if (c.players >= 10) { $('together').textContent = `${num.format(c.players)} people have joined${c.hours >= 10 ? ` and played ${num.format(c.hours)} hours together` : ''} so far.`; $('together').hidden = false; }
  $('to-nations').hidden = !c.nations.length;
  $('nations').replaceChildren(...c.nations.map((n) => {
    let flag = el('i');
    if (n.emblem) {
      flag = el('canvas'); flag.width = flag.height = n.emblem.length; const g = flag.getContext('2d');
      n.emblem.forEach((row, y) => { for (let x = 0; x < n.emblem.length; x++) { const v = row.slice(x * 6, x * 6 + 6); if (v[0] !== '-') { g.fillStyle = `#${v}`; g.fillRect(x, y, 1, 1); } } });
    } else flag.style.background = n.color;
    return el('li', null, flag, el('span', n.name));
  }));
}
function rich(body) {
  const out = [], inline = (node, s) => {
    let i = 0;
    for (const m of s.matchAll(/\*\*([^*]+)\*\*|\[([^\]]+)\]\((https:\/\/[^\s)]+)\)/g)) {
      node.append(s.slice(i, m.index)); i = m.index + m[0].length;
      node.append(m[1] ? el('strong', m[1]) : Object.assign(link(m[2], m[3]), { target: '_blank', rel: 'noopener' }));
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
  try { posts = (await ask('GET', '/v1/news')).posts; } catch (x) { $('posts').replaceChildren(el('p', x.message)); return; }
  $('latest').replaceChildren(...posts.slice(0, 2).map((p) => link(null, '#news', el('span', day(`${p.date}T12:00`)), el('b', p.title))));
  $('posts').replaceChildren(...(posts.length ? posts.map((p) => el('article', null, el('time', day(`${p.date}T12:00`, true)), el('h2', p.title), ...rich(p.body))) : [el('p', 'No news yet.')]));
}
for (const a of document.querySelectorAll('[data-system]')) a.addEventListener('click', () => {
  for (const li of document.querySelectorAll('#started [data-for]')) li.hidden = li.dataset.for !== a.dataset.system;
  setTimeout(() => $('started').showModal(), 400); // the download goes first
});
if ($('send')) {
  const b = $('send'), url = `${location.origin}/`; b.hidden = false;
  if (!navigator.share) b.textContent = 'Copy the link';
  b.onclick = async () => { try { if (navigator.share) await navigator.share({ title: 'Globe', url }); else { await navigator.clipboard.writeText(url); b.textContent = 'Copied'; } } catch { /* closed again */ } };
}
for (const b of document.querySelectorAll('[data-close]')) b.onclick = () => b.closest('dialog').close();
for (const d of document.querySelectorAll('dialog')) d.addEventListener('click', (e) => { if (e.target === d) { const r = d.getBoundingClientRect(); if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom) d.close(); } });

// ---- worlds ----
const body = (id) => (id ? scene?.body(id) : undefined);
const areas = (w) => many(w.cells, 'area', 'areas');
function showCard() {
  const b = body(current), w = b && seen.get(b.id), spots = w ? w.places.filter((p) => p.kind !== 'planet').length : 0;
  $('c-name').textContent = b ? b.name : 'All worlds';
  $('c-tag').textContent = b ? b.tagline : 'Pick a world to fly to it.';
  $('c-day').textContent = b?.day_minutes ? `A day here lasts ${b.day_minutes} minutes.` : '';
  $('c-seen').textContent = !b || !signedIn() ? '' : w ? `You've uncovered ${areas(w)}${spots ? ` and found ${many(spots, 'place', 'places')}` : ''}.` : "You haven't been here yet.";
  for (const id of ['c-day', 'c-seen']) $(id).hidden = !$(id).textContent;
  if ($('c-shots').dataset.of !== (b?.id ?? '')) {
    $('c-shots').dataset.of = b?.id ?? '';
    $('c-shots').replaceChildren(...(SHOTS[b?.id] ?? []).map((text, i) => { const n = el('button', null, Object.assign(new Image(), { src: `/page/shots/${b.id}-${i + 1}-s.webp`, alt: text })); n.onclick = () => showPhoto(b.id, i); return n; }));
  }
  for (const k of ['bed', 'plot', 'nation']) $(`to-${k}`).hidden = !homes[k] || !body(homes[k].world);
  $('find-me').hidden = !scene?.shipHere && ![...seen.values()].some((x) => x.you);
  for (const n of $('dock').querySelectorAll('[data-id]')) { n.setAttribute('aria-current', n.dataset.id === (current ?? '')); n.classList.toggle('you', !!seen.get(n.dataset.id)?.you); }
  const top = b?.home ?? b?.id;
  for (const n of $('dock').querySelectorAll('.system')) n.classList.toggle('open', n.dataset.system === top);
}
let photo = null;
function showPhoto(id, i) {
  const all = SHOTS[id], n = (i + all.length) % all.length; photo = [id, n];
  $('ph-img').src = `/page/shots/${id}-${n + 1}.webp`; $('ph-img').alt = ''; $('ph-text').textContent = `${all[n]}.`;
  if (!$('photo').open) { $('photo').showModal(); $('ph-next').focus(); }
}
$('ph-back').onclick = () => showPhoto(photo[0], photo[1] - 1);
$('ph-next').onclick = () => showPhoto(photo[0], photo[1] + 1);
$('photo').addEventListener('keydown', (e) => { if (e.key === 'ArrowLeft') $('ph-back').click(); else if (e.key === 'ArrowRight') $('ph-next').click(); });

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
addEventListener('keydown', (e) => { if (e.key === 'Escape' && page === 'worlds' && !document.querySelector('dialog[open]') && !scene?.back()) location.hash = ''; });

/** Where everything is right now, and pictures of the worlds as players have changed them. */
async function loadSpace() {
  try {
    const d = await ask('GET', '/v1/universe');
    if (d.universe && scene.setUniverse(d.universe)) buildDock();
    scene.setTime(d.time);
    for (const [id, sha] of Object.entries(d.orbits ?? {})) scene.setPicture(id, `orbit/${sha}.png`);
    for (const [id, sha] of Object.entries(d.glows ?? {})) scene.setGlow(id, `orbit/${sha}.png`);
  } catch { /* the last known one stays */ }
}

// ---- ships ----
$('s-pick').append(...SHIPS.map((s) => { const b = el('button', s.name); b.className = 'plain'; b.dataset.item = s.item; b.onclick = () => { ship = s; history.replaceState(null, '', `#ships/${s.name.toLowerCase()}`); showShip(); }; return b; }));
function showShip() {
  $('s-name').textContent = ship.name; $('s-text').textContent = ship.text;
  $('s-facts').replaceChildren(...[['Seats', ship.seats], ['Cargo', `${ship.cargo} slots`], ['Near the ground', `${ship.near} m/s`], ['In space', `${(ship.far / 1000).toFixed(1)} km/s`]].flatMap(([k, v]) => [el('dt', k), el('dd', v)]));
  for (const b of $('s-pick').children) b.setAttribute('aria-pressed', b.dataset.item === ship.item);
  scene?.setShip({ item: ship.item, name: ship.name, near: 'earth', frame: 'space', pos: [-60000, 22000, 62000], q: [0, 0.38, 0, 0.92] });
}

// ---- the player ----
function showWho() {
  $('who').hidden = false; $('who').textContent = profile?.username ?? (signedIn() ? 'Your account' : 'Sign in');
  $('y-out').hidden = signedIn(); $('y-in').hidden = !signedIn();
  const s = profile?.ship, near = s && body(s.near), b = body(profile?.globe), w = b && seen.get(b.id), at = profile?.world && profile.world !== b?.id ? body(profile.world) : null;
  const where = near ? (near.kind === 'station' ? `You're aboard the ${s.name}, ${num.format(height(s, near))} blocks from ${near.name}.` : `You're aboard the ${s.name}, ${num.format(height(s, near))} blocks above ${near.name}.`)
    : at ? `You're docked at ${at.name}.` : w ? `You've uncovered ${areas(w)} on ${b.name}.` : "You haven't landed anywhere yet.";
  $('where').hidden = !scene;
  $('w-name').textContent = profile ? `Welcome back, ${profile.username}` : 'Seven places to go';
  $('w-text').textContent = profile ? where : 'Turn each world by hand and see what waits there.';
  $('w-go').textContent = profile ? 'Open my map' : 'Explore the worlds';
  if (!profile) return;
  const on = (p) => (p && body(p.world) ? `On ${body(p.world).name}` : null), h = Math.floor(profile.playtime_s / 3600), min = Math.floor(profile.playtime_s / 60) % 60;
  $('p-name').textContent = profile.username; $('p-where').textContent = where;
  $('p-facts').replaceChildren(...[['Joined', day(profile.created_at * 1000, true)], ['Time played', profile.playtime_s ? (h ? `${h} h ${min} min` : `${min} min`) : 'Not played yet'], ['Nation', profile.nation || null], ['Home', on(profile.homes?.bed)],
    ['Own plot', on(profile.homes?.plot)], ['Credits', profile.credits == null ? null : num.format(profile.credits)], ['Areas uncovered', num.format(profile.cells)], ['Places found', num.format(profile.places)]].filter(([, v]) => v).flatMap(([k, v]) => [el('dt', k), el('dd', v)]));
}
async function loadMine() {
  const me = ++visit;
  try {
    const [r, p] = await Promise.all([mine('/v1/me/map'), mine('/v1/me')]);
    const next = new Map(r.worlds.map((w) => {
      const old = seen.get(w.id);
      return [w.id, Object.assign(old && old.width === w.width && old.depth === w.depth ? old : new Discoveries(w, r.cell_blocks), { cells: w.cells, name: w.name })];
    }));
    if (scene) await Promise.all([...next.values()].map((w) => w.refresh()));
    if (me !== visit || !signedIn()) return;
    const first = !profile; profile = p; seen = next; homes = p.homes ?? {};
    scene?.setData(seen); scene?.setHomes(homes);
    if (scene && page !== 'ships') scene.setShip(p.ship);
    if (scene && first && p.globe && page !== 'worlds' && page !== 'ships') scene.home(page === 'home' ? 'home' : 'aside', p.globe);
    $('p-error').textContent = '';
  } catch (x) { $('p-error').textContent = x.message; }
  showWho(); showCard();
}
function leave(message = '') {
  keep.set(null); access = null; profile = null; seen = new Map(); homes = {}; visit++;
  scene?.setData(seen); scene?.setHomes(homes); if (page !== 'ships') scene?.setShip(null);
  $('auth-error').textContent = message; showWho(); showCard();
}
$('auth').addEventListener('submit', async (e) => {
  e.preventDefault();
  const u = $('f-user').value.trim(), p = $('f-pass').value, err = $('auth-error');
  if (!u || !p) { err.textContent = 'Fill in both fields to continue.'; return; }
  $('auth-go').disabled = true; err.textContent = '';
  try { take(await ask('POST', '/v1/auth/login', { username: u, password: p })); $('f-pass').value = ''; showWho(); await loadMine(); $('p-name').focus(); } catch (x) { err.textContent = x.message; $('f-pass').select(); } finally { $('auth-go').disabled = false; }
});
$('sign-out').onclick = async () => { await mine('/v1/auth/logout', 'POST', {}).catch(() => {}); leave(); };

// ---- start ----
document.querySelector('header nav').hidden = false;
try {
  scene = new Scene($('space'), $('tags'), {
    focus: (id) => { current = id; if (scene && page === 'worlds') { history.replaceState(null, '', id ? `#worlds/${id}` : '#worlds'); showCard(); } },
    pick: (id) => { if (page === 'worlds') scene.goTo(id); else if (page === 'home') location.hash = `worlds/${id}`; },
    ready: () => document.body.classList.remove('no-3d'),
  });
  buildDock();
} catch (e) { console.warn(e); scene = null; $('dock').hidden = $('map-tools').hidden = true; }
showWho(); route(true); if (!scene) { $('c-name').textContent = 'Worlds'; $('c-tag').textContent = "This browser can't draw the worlds in 3D. Try another one, or update it."; }
loadNews(); loadCommunity(); loadState(); if (scene) loadSpace();
setInterval(() => { if (!document.hidden) { loadState(); if (signedIn() && ['home', 'worlds'].includes(page)) loadMine(); } }, 30000);
setInterval(() => { if (!document.hidden) { loadCommunity(); if (scene) loadSpace(); } }, 60000);
