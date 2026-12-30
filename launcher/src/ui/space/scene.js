// One view of the solar system behind every page. The home screen, the globe and the whole universe are
// the same scene seen from different places, so moving between them is a flight and never a cut.
import { say } from '../words.js';
import { Renderer } from './renderer.js';
import { arrange, BUNDLED, DEFAULT } from './universe.js';
import { bestLook, look, SHIPS, whereIs } from './ship.js';

const TAU = Math.PI * 2, TAN = Math.tan((19 * Math.PI) / 180), MAX_EL = 1.45, CHUNK_CELLS = 8;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const mix = (a, b, t) => a + (b - a) * t;
const step = (a, b, v) => { const t = clamp((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const len = (a) => Math.hypot(a[0], a[1], a[2]);
const turn = (a) => { a = (a + Math.PI) % TAU; return (a < 0 ? a + TAU : a) - Math.PI; }; // shortest way round
const toward = (az, el) => [Math.cos(el) * Math.cos(az), Math.sin(el), -Math.cos(el) * Math.sin(az)];
/** How far away a ball has to be to look r pixels big on a screen h pixels high. */
const distFor = (r, px, h) => r * Math.sqrt((h / 2 / TAN / px) ** 2 + 1);

/** The smoothest zoom-and-pan between two views (van Wijk and Nuij): far trips rise, cross and come down. */
function route(L, w0, w1) {
  const p = 1.25, p2 = p * p;
  if (L < 1e-3 * Math.min(w0, w1)) { const k = Math.log(w1 / w0); return { S: Math.abs(k) / p, at: (t) => [t, w0 * Math.exp(k * t)] }; }
  const b = (w, s) => (w1 * w1 - w0 * w0 + s * p2 * p2 * L * L) / (2 * w * p2 * L), r = (q) => Math.log(Math.sqrt(q * q + 1) - q);
  const r0 = r(b(w0, 1)), r1 = r(b(w1, -1)), S = (r1 - r0) / p, c = Math.cosh(r0);
  return { S, at: (t) => [w0 / (p2 * L) * (c * Math.tanh(p * t * S + r0) - Math.sinh(r0)), w0 * c / Math.cosh(p * t * S + r0)] };
}

/** A nation's emblem from its rows of colours. */
function emblem(rows) {
  const c = document.createElement('canvas'), g = c.getContext('2d'); c.width = c.height = rows.length;
  rows.forEach((row, y) => { for (let x = 0; x < rows.length; x++) { const v = row.slice(x * 6, x * 6 + 6); if (v[0] !== '-') { g.fillStyle = `#${v}`; g.fillRect(x, y, 1, 1); } } });
  return c;
}

export class Scene {
  /** on: { focus(id), pick(id), label(node, item) } */
  constructor(canvas, labels, on) {
    Object.assign(this, { canvas, labels, on, mode: 'home', data: new Map(), pictures: new Map(), glows: new Map(), nodes: new Map(), models: new Map(), orbs: [], still: matchMedia('(prefers-reduced-motion: reduce)') });
    this.clock = { t: Date.now() / 1000, at: performance.now() };
    this.quality = 1; this.slow = 0; this.homeId = 'earth'; this.focus = 'earth'; this.vel = [0, 0]; this.pose = 'home'; this.drawn = [];
    this.setUniverse(DEFAULT); this.born = performance.now() / 1000;
    this.renderer = new Renderer(canvas);
    for (const id of BUNDLED) this.setPicture(id, `worlds/${id}.webp`, true);
    canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); this.lost = true; });
    canvas.addEventListener('webglcontextrestored', () => { this.renderer = new Renderer(canvas); this.lost = false; for (const [item, m] of this.models) this.renderer.setShip(item, m, this.plates); for (const [id, p] of this.pictures) this.#apply(id, p.img); });
    this.#input();
    addEventListener('resize', () => { this.slow = 0; this.busyUntil = performance.now() + 400; });
    this.cam = this.#homeState(); this.last = performance.now();
    requestAnimationFrame((t) => this.#tick(t));
  }

  // ---- what there is to show ----
  setUniverse(raw) {
    const json = JSON.stringify(raw);
    if (json === this.json) return false;
    this.json = json; this.u = arrange(raw); this.angles = new Map(); this.wideAngle = null;
    if (!this.u.byId.has(this.homeId)) this.homeId = this.u.planets[0]?.id ?? this.u.bodies[0].id;
    if (!this.u.byId.has(this.focus)) this.focus = this.homeId;
    if (this.renderer) for (const [id, p] of this.pictures) this.#apply(id, p.img);
    return true;
  }
  setTime(t) { if (t != null) this.clock = { t, at: performance.now() }; }
  time() { return this.clock.t + (performance.now() - this.clock.at) / 1000; }
  setPicture(id, url, bundled = false) {
    const have = this.pictures.get(id);
    if (have?.url === url || (bundled && have)) return;
    const img = new Image();
    img.onload = () => { if (bundled && this.pictures.has(id)) return; this.pictures.set(id, { url, img }); this.#apply(id, img); };
    img.src = url;
  }
  /** What shines by itself after dark: lights and lava, black everywhere else. */
  setGlow(id, url) {
    const p = this.glows.get(id);
    if (p?.url === url) return;
    const img = new Image(), mine = { url, img: p?.img };
    this.glows.set(id, mine);
    img.onload = () => { if (this.glows.get(id) !== mine) return; mine.img = img; if (!this.lost) this.renderer.setGlow(id, img); };
    img.onerror = () => { if (this.glows.get(id) === mine) this.glows.delete(id); };
    img.src = url;
  }
  #apply(id, img) {
    const b = this.u.byId.get(id);
    if (b && b.kind !== 'station' && !this.lost) { const own = this.pictures.get(id).url.startsWith('orbit/'), g = this.glows.get(id)?.img;
      this.renderer.setWorld(id, img, own && b.look ? 4 : b.look, b.air); if (g) this.renderer.setGlow(id, g); this.loaded = true; this.on.ready?.(); }
  }
  /** The ship the player left the game in, or null. The home screen shows it instead of a world. */
  setShip(s, cut = false) {
    const json = JSON.stringify(s ?? null);
    if (json === this.shipJson) return;
    this.shipJson = json; const had = this.shipHere;
    this.ship = s && SHIPS.includes(s.item) ? s : null; this.shipView = null; this.shipTurn = [0, 0];
    if (this.ship) this.#model(s.item);
    if (this.mode === 'home' && (had || this.shipHere)) this.home(this.pose, this.homeId, cut, true);
  }
  async #model(item) {
    if (this.models.has(item)) return;
    const plates = new Image(); plates.src = 'ships/plates.png';
    const [model] = await Promise.all([import(`../ships/${item}.js`), plates.decode()]);
    this.models.set(item, model); this.plates = plates; if (!this.lost) this.renderer.setShip(item, model, plates);
  }
  /** True while there is a ship to show at a place this solar system has. */
  get shipHere() { return !!this.ship && this.u.byId.has(this.ship.near); }
  #shipAt() { const b = this.body(this.ship.near); return { ...whereIs(this.ship, b, this.spin(b)), b }; }

  /** Everything the player has discovered, by world. */
  setData(map) { this.data = map; }
  setHomes(homes) { this.homes = homes; }

  // ---- places to look from ----
  body(id = this.focus) { return this.u.byId.get(id); }
  spin(b) { return b.day_minutes ? ((TAU * this.time()) / (b.day_minutes * 60)) % TAU : 0; }
  get H() { return Math.max(1, this.canvas.clientHeight); }
  get W() { return Math.max(1, this.canvas.clientWidth); }
  /** 1 on a phone held upright, which only the website meets: there the worlds sit above the words instead of beside them. */
  get tall() { return clamp((0.95 - this.W / this.H) / 0.2, 0, 1); }

  /** The angle that shows a world three quarters lit with its neighbours behind it. */
  #angle(b) {
    let a = this.angles.get(b.id);
    if (a) return a;
    const s = this.u.sun; let best = -1e9;
    for (let i = 0; i < 120; i++) for (const el of [0.06, 0.16, 0.26, -0.08, -0.2]) {
      const az = (i / 120) * TAU, d = toward(az, el), lit = dot(d, s), F = d.map((v) => -v), R = [-Math.sin(az), 0, -Math.cos(az)], U = [-Math.sin(el) * Math.cos(az), Math.cos(el), Math.sin(el) * Math.sin(az)];
      let score = -Math.abs(lit - 0.4) * 2.2 - (lit < 0.02 ? 6 : 0);
      for (const o of this.u.bodies) if (o !== b) {
        const v = sub(o.pos, b.pos.map((p, k) => p + d[k] * b.radius * 3.4)), z = dot(v, F), x = dot(v, R) / z / TAN, y = dot(v, U) / z / TAN;
        if (z <= 0 || Math.hypot(x, y) < 1.05) continue; // behind the camera, or behind the world itself
        score += (o.id === b.home ? 1.6 : 1) * Math.min(3, 0.5 + 34 * o.radius / z) * Math.max(0, 1 - Math.hypot((x + 1.1) / 0.9, (y - 0.45) / 0.8));
      }
      if (score > best) { best = score; a = { az, el }; }
    }
    this.angles.set(b.id, a);
    return a;
  }
  /** Beside the ship, its wings level, swaying a little. */
  #shipState() {
    const at = this.#shipAt(), t = this.still.matches ? 0 : performance.now() / 1000 - this.born, aside = this.pose === 'aside', asp = this.W / this.H;
    const narrow = clamp((asp - 1.25) / 0.45, 0, 1), ox = aside ? mix(0.78, 0.66, narrow) : mix(0.46, 0.36, narrow), size = aside ? 0.34 : 0.54, r = { ship_heron: 8.6, ship_pelican: 11, taxi_cab: 7.4, taxi_liner: 10.2, post_courier: 7.4, post_freighter: 10.2, medic_ambulance: 7.4, repair_tug: 7.6, survey_scout: 7.6 }[this.ship.item] ?? 6.4;
    this.shipView ??= bestLook(at, at.b, this.u.sun, TAN, asp, ox, size * 1.15);
    const v = look(at.m, this.shipView[0] + this.shipTurn[0] + 0.2 * Math.sin(t / 13), clamp(this.shipView[1] + this.shipTurn[1] + 0.045 * Math.sin(t / 19), -1.3, 1.3));
    const same = (k, x) => (this.steady?.ship === this.ship ? this.steady[k] + turn(x - this.steady[k]) : x), az = same('az', v.az), roll = same('roll', v.roll); // never a full turn between two frames
    this.steady = { ship: this.ship, az, roll };
    return { c: at.pos.map((p, i) => p + at.m[1][i] * r * 0.24), az, el: v.el, roll, d: distFor(r, mix(this.H * size, Math.min(this.H * size, this.W * 0.52), this.tall), this.H), ox: mix(ox, 0, this.tall), oy: mix(aside ? 0 : 0.1, 0.42, this.tall) };
  }
  #homeState() {
    if (this.shipHere) return this.#shipState();
    const b = this.body(this.homeId), a = this.#angle(b), t = this.still.matches ? 0 : performance.now() / 1000, aside = this.pose === 'aside';
    const narrow = clamp((this.W / this.H - 1.25) / 0.45, 0, 1);
    return { c: b.pos, az: a.az - (this.still.matches ? 0 : (t - this.born) * 0.0105), el: a.el + 0.06 * Math.sin((t - this.born) / 61), d: distFor(b.radius, mix(this.H * (aside ? 0.36 : 0.45), Math.min(this.H * 0.45, this.W * 0.62), this.tall), this.H), ox: mix(aside ? mix(0.78, 0.66, narrow) : mix(0.58, 0.46, narrow), 0.3, this.tall), oy: mix(0.02, 0.46, this.tall) };
  }
  #centre(b, d) { const k = this.#wide(d); return b.pos.map((v, i) => mix(v, this.u.mid[i], k)); }
  /** 0 close to a world, 1 when the whole universe is in view. */
  #wide(d) { return step(Math.log(this.u.reach * 0.3), Math.log(this.u.reach * 1.7), Math.log(d)); }
  #far() { return this.u.reach * 2.15 * Math.max(1, 1.5 / (this.W / this.H)); }
  #lonLat(b, p) {
    const w = this.data.get(b.id);
    if (!p || !w || b.kind === 'station') return null;
    return [(TAU * p.x) / w.width, Math.PI * (0.5 - p.z / w.depth)];
  }
  #spot(b) {
    const w = this.data.get(b.id), first = w?.chunks.values().next().value;
    return this.#lonLat(b, w?.you ?? w?.places.find((p) => p.kind !== 'planet') ?? (first && { x: (first.x + 0.5) * CHUNK_CELLS * w.cellBlocks, z: (first.z + 0.5) * CHUNK_CELLS * w.cellBlocks }));
  }
  /** Over a world, looking at the player's spot when there is one. */
  #overState(b) {
    const at = this.#spot(b), a = this.#angle(b);
    const az = at ? at[0] + this.spin(b) : a.az, el = at ? clamp(at[1] * 0.75, -0.9, 0.9) : 0.18;
    return { c: b.pos, az, el, d: distFor(b.radius, Math.min(this.H, mix(this.H, this.W * 0.86, this.tall)) * (b.kind === 'station' ? 0.3 : 0.52), this.H), ox: 0, oy: mix(b.kind === 'station' ? 0.02 : 0.03, 0.2, this.tall) };
  }
  #universeState() {
    const { mid, sunPos, planets } = this.u, d = this.#far(), all = [sunPos, ...planets.map((p) => p.pos)];
    if (!this.wideAngle) { // the turn that spreads the sun and planets best across the window
      let best = -1e9;
      for (let i = 0; i < 180; i++) {
        const az = (i / 180) * TAU, dir = toward(az, 0.4), R = [-Math.sin(az), 0, -Math.cos(az)], U = [-Math.sin(0.4) * Math.cos(az), Math.cos(0.4), Math.sin(0.4) * Math.sin(az)];
        const at = all.map((p) => { const v = sub(p, mid.map((m, k) => m + dir[k] * d)), z = -dot(v, dir); return z > 0 ? [dot(v, R) / z / TAN / 1.55, dot(v, U) / z / TAN] : [9, 9]; });
        let score = 2;
        for (const [k, [x, y]] of at.entries()) { score -= 5 * Math.max(0, Math.abs(x) - 0.72, y - 0.6, -0.42 - y); for (const o of at.slice(k + 1)) score = Math.min(score, Math.hypot((x - o[0]) * 1.55, y - o[1]) - (k ? 0 : 0.35)); }
        if (score > best) { best = score; this.wideAngle = az; }
      }
    }
    return { c: mid, az: this.wideAngle, el: 0.4, d, ox: 0, oy: mix(0.06, 0.2, this.tall) };
  }

  // ---- flights ----
  #fly(to, slow = 1) {
    const from = { ...this.cam, c: [...this.cam.c] }, end = to(), L = len(sub(end.c, from.c)), r = route(L, from.d * 1.5, end.d * 1.5);
    const bend = Math.abs(turn(end.az - from.az)) * 0.5;
    this.vel = [0, 0]; this.want = null; this.slip = null;
    this.flight = { from, to, at: performance.now(), r, roll: turn((from.roll ?? 0) - (end.roll ?? 0)), ms: this.still.matches ? 1 : clamp((Math.max(r.S, bend) * 620 + 500) * slow, 1500 * Math.min(1, slow), 3200), az: from.az + turn(end.az - from.az) - end.az };
  }
  /** Hands over in the middle of a flight. The view drifts on to where it was heading instead of jumping there. */
  #stop() {
    if (!this.flight) return true;
    const slip = sub(this.cam.c, this.#centre(this.body(), this.cam.d));
    if (len(slip) > this.cam.d * 0.5) return false; // still on the way there
    this.flight = null; this.slip = slip;
    return true;
  }
  /** pose: 'home', or 'aside' when a page covers most of the window */
  home(pose = 'home', id = this.homeId, cut = false, again = false) {
    if (!this.u.byId.has(id) || this.body(id).kind === 'station') id = this.homeId;
    const moved = again || this.mode !== 'home' || this.pose !== pose || id !== this.homeId;
    this.mode = 'home'; this.pose = pose; this.homeId = id; this.#setFocus(this.shipHere ? this.ship.near : id); this.shipTurn = [0, 0];
    if (cut) { this.flight = null; this.cam = this.#homeState(); } else if (moved) this.#fly(() => this.#homeState(), pose === 'aside' ? 0.8 : 1);
  }
  map() { if (this.mode === 'map') return; this.mode = 'map'; if (this.shipHere) this.findMe(); else this.goTo(this.homeId); }
  goTo(id) { const b = this.body(id); if (!b) return; this.#setFocus(id); this.#fly(() => this.#overState(b)); }
  universe() { this.#fly(() => this.#universeState()); this.#tell(null); }
  findMe() {
    if (this.shipHere) {
      const b = this.body(this.ship.near); this.#setFocus(b.id);
      return this.#fly(() => { // over the ship, with its world behind it
        const { off } = this.#shipAt(), d = len(off), o = this.#overState(b);
        return { ...o, az: Math.atan2(-off[2], off[0]) + 0.12, el: clamp(Math.asin(off[1] / d) + 0.1, -MAX_EL, MAX_EL), d: Math.max(o.d, d * 1.3) };
      });
    }
    for (const b of this.u.bodies) if (this.data.get(b.id)?.you) return this.goOver(b.id, () => this.data.get(b.id)?.you);
  }
  /** Down to a spot on a world, given as a function because it can move on the way. */
  goOver(id, at) {
    const b = this.body(id); if (!b) return;
    this.#setFocus(b.id);
    this.#fly(() => { const p = this.#lonLat(b, at()), o = this.#overState(b); return p ? { ...o, az: p[0] + this.spin(b), el: clamp(p[1], -MAX_EL, MAX_EL), d: b.radius + 2800, oy: 0 } : o; });
  }
  /** Back out one level. False when there is nowhere further out. */
  back() {
    if (this.#wide(this.cam.d) > 0.6 || this.said === null) return false;
    const b = this.body(), over = distFor(b.radius, this.H * 0.52, this.H);
    if (this.cam.d < over * 0.6) this.goTo(this.focus); else this.universe();
    return true;
  }
  zoom(f, x, y) {
    const b = this.body(); if (this.flight && (performance.now() - this.flight.at < 350 || !this.#stop())) return;
    const alt = this.want ?? this.cam.d - b.radius, min = b.kind === 'station' ? b.radius * 1.6 : 650;
    if (f < 1 && this.#wide(this.cam.d) > 0.35) { // zooming in from far away goes to the world under the pointer
      const near = x == null ? null : this.drawn.filter((q) => Math.hypot(q.x - x, q.y - y) < Math.max(q.px, 90)).sort((p, q) => Math.hypot(p.x - x, p.y - y) - Math.hypot(q.x - x, q.y - y))[0];
      if (near) return this.goTo(near.id);
    }
    this.want = clamp(alt * f, min, this.#far() - b.radius); this.aim = x == null ? null : [x - this.W / 2, y - this.H / 2];
  }

  #setFocus(id) { this.focus = id; this.#tell(id); }
  #tell(id) { if (this.said !== id) { this.said = id; this.on.focus?.(id); } }

  // ---- hands on ----
  #perPixel(b, d) { return Math.min(0.0045, ((d - b.radius) * 2 * TAN) / this.H / b.radius); }
  #turn(dx, dy) {
    const k = this.#perPixel(this.body(), this.cam.d);
    this.cam.az -= (dx * k) / Math.max(0.12, Math.cos(this.cam.el)); this.cam.el = clamp(this.cam.el + dy * k, -MAX_EL, MAX_EL);
  }
  #under(x, y) { return this.drawn.filter((b) => Math.hypot(b.x - x, b.y - y) < Math.max(b.px, 14) + 4 && !b.hidden).sort((p, q) => p.d - q.d)[0]?.id ?? null; }
  #input() {
    const c = this.canvas, down = new Map(); let moved = 0, spread = 0;
    const gap = () => { const [a, b] = [...down.values()]; return Math.hypot(a[0] - b[0], a[1] - b[1]); };
    c.addEventListener('pointerdown', (e) => { c.setPointerCapture(e.pointerId); down.set(e.pointerId, [e.clientX, e.clientY]); if (down.size === 1) moved = 0; else spread = gap(); this.vel = [0, 0]; });
    c.addEventListener('pointermove', (e) => {
      const p = down.get(e.pointerId);
      if (!p) { this.hover = this.#under(e.clientX, e.clientY); c.classList.toggle('over', !!this.hover && (this.mode === 'home' || this.hover !== this.focus || this.said === null)); return; }
      const dx = e.clientX - p[0], dy = e.clientY - p[1]; down.set(e.pointerId, [e.clientX, e.clientY]); moved += Math.abs(dx) + Math.abs(dy);
      if (this.mode === 'home' && this.shipHere && moved >= 5 && !this.flight) { this.shipTurn = [this.shipTurn[0] + dx * 0.006, clamp(this.shipTurn[1] + dy * 0.005, -1.1 - this.shipView[1], 1.1 - this.shipView[1])]; c.classList.add('grab'); }
      if (this.mode !== 'map') return;
      if (down.size === 2) { const g = gap(); this.zoom(clamp(spread / g, 0.8, 1.25), e.clientX, e.clientY); spread = g; return; }
      if (moved < 5) return;
      if (!this.#stop()) return; this.#turn(dx, dy); this.vel = [mix(this.vel[0], dx, 0.5), mix(this.vel[1], dy, 0.5)]; this.moveAt = performance.now(); c.classList.add('grab');
    });
    const up = (e) => {
      if (!down.delete(e.pointerId)) return;
      c.classList.remove('grab'); if (performance.now() - (this.moveAt ?? 0) > 60) this.vel = [0, 0];
      if (e.type !== 'pointerup' || moved >= 5 || down.size) return;
      const id = this.#under(e.clientX, e.clientY);
      if (id && (this.mode === 'home' || id !== this.focus || this.said === null)) this.on.pick?.(id);
    };
    c.addEventListener('pointerup', up); c.addEventListener('pointercancel', up);
    c.addEventListener('pointerleave', () => { this.hover = null; });
    c.addEventListener('dblclick', (e) => { if (this.mode === 'map' && this.#under(e.clientX, e.clientY) === this.focus) this.zoom(0.35, e.clientX, e.clientY); });
    c.addEventListener('wheel', (e) => { e.preventDefault(); if (this.mode === 'map') this.zoom(Math.exp(clamp(e.deltaY * (e.deltaMode === 1 ? 30 : 1), -200, 200) * 0.0022), e.clientX, e.clientY); }, { passive: false });
    c.addEventListener('keydown', (e) => {
      if (this.mode !== 'map') return;
      const k = { ArrowLeft: [70, 0], ArrowRight: [-70, 0], ArrowUp: [0, 70], ArrowDown: [0, -70] }[e.key];
      if (k) { if (!this.#stop()) return; this.vel = this.still.matches ? [0, 0] : k.map((v) => v / 6); this.#turn(...k.map((v) => v * (this.still.matches ? 1 : 0.15))); }
      else if (e.key === '+' || e.key === '=') this.zoom(0.6); else if (e.key === '-') this.zoom(1 / 0.6); else return;
      e.preventDefault();
    });
  }

  // ---- every frame ----
  #move(now, dt) {
    const f = this.flight, b = this.body();
    if (f) {
      const t = clamp((now - f.at) / f.ms, 0, 1), e = t * t * t * (t * (6 * t - 15) + 10), to = f.to(), [u, w] = f.r.at(e), a = f.from;
      if (t >= 1) { this.cam = { ...to, c: [...to.c] }; this.flight = null; return; }
      this.cam = { c: a.c.map((v, i) => mix(v, to.c[i], u)), az: mix(a.az, to.az + f.az, e), el: mix(a.el, to.el, e), roll: (to.roll ?? 0) + f.roll * (1 - e), d: (w / 1.5) * mix(1, to.d / Math.max(1e-9, f.r.at(1)[1] / 1.5), e), ox: mix(a.ox, to.ox, e), oy: mix(a.oy, to.oy, e) };
      return;
    }
    if (this.mode === 'home') { this.cam = this.#homeState(); return; }
    const c = this.cam;
    c.az += (this.spin(b) - (this.spun?.id === b.id ? this.spun.a : this.spin(b))) * (1 - step(4, 11, c.d / b.radius)); // the view stays over the same ground
    if (this.want != null) {
      const old = c.d - b.radius, pull = Math.log(this.want / old) * (1 - Math.exp(-dt * 11)), next = this.still.matches ? this.want : old * Math.exp(clamp(pull, -dt * 5, dt * 5)), k = this.#perPixel(b, c.d);
      c.d = b.radius + next;
      if (this.aim && next < b.radius * 2.2) { const g = k - this.#perPixel(b, c.d); c.az += (this.aim[0] * g) / Math.max(0.12, Math.cos(c.el)); c.el = clamp(c.el - this.aim[1] * g, -MAX_EL, MAX_EL); }
      if (Math.abs(this.want / next - 1) < 0.002) this.want = null;
      this.#tell(this.#wide(c.d) > 0.6 ? null : this.focus);
    }
    if (Math.hypot(...this.vel) > 0.05) { this.#turn(...this.vel.map((v) => v * dt * 60)); this.vel = this.vel.map((v) => v * Math.exp(-dt * 4.5)); }
    const settle = 1 - Math.exp(-dt * 5), far = this.#wide(c.d);
    c.ox -= c.ox * settle; c.oy += (mix(mix(0.03, 0.06, far), 0.2, this.tall) - c.oy) * settle;
    if (this.slip) { this.slip = this.slip.map((v) => v * (1 - settle)); if (len(this.slip) < c.d * 1e-5) this.slip = null; }
    c.c = this.#centre(b, c.d).map((v, i) => v + (this.slip?.[i] ?? 0));
  }

  #tick(now) {
    requestAnimationFrame((t) => this.#tick(t));
    if (document.hidden || this.lost || this.paused) { this.last = now; return; }
    const lively = this.flight || this.want != null || this.mode === 'map' || now < (this.busyUntil ?? 0), gap = now - this.last;
    if (gap < (lively ? 6 : this.still.matches ? 450 : 30)) return;
    if (lively && gap < 250) { // draw fewer pixels on a slow graphics card
      this.slow = this.slow * 0.94 + gap * 0.06;
      if (this.slow > 25 && this.quality > 0.45 && now > (this.judged ?? 0)) { this.quality *= 0.8; this.slow = 16; this.judged = now + 700; }
    }
    this.last = now; this.#move(now, Math.min(0.1, gap / 1000));
    const b = this.body(); this.spun = { id: b.id, a: this.spin(b) };
    this.draw(now);
  }

  draw(now = performance.now()) {
    const { canvas, renderer: r, cam, u } = this, W = this.W, H = this.H, dpr = Math.max(1, devicePixelRatio);
    const k = Math.min(dpr === 1 ? 1.3 : dpr, Math.sqrt(3.2e6 / (W * H))) * this.quality, w = Math.round(W * k), h = Math.round(H * k);
    if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
    r.t = this.still.matches ? 3 : now / 1000;
    this.#orbs(now, k);
    const dir = toward(cam.az, cam.el), eye = cam.c.map((v, i) => v + dir[i] * cam.d);
    const R0 = [-Math.sin(cam.az), 0, -Math.cos(cam.az)], U0 = [-Math.sin(cam.el) * Math.cos(cam.az), Math.cos(cam.el), Math.sin(cam.el) * Math.sin(cam.az)], rc = Math.cos(cam.roll ?? 0), rs = Math.sin(cam.roll ?? 0);
    const lens = { F: dir.map((v) => -v), R: R0.map((v, i) => v * rc + U0[i] * rs), U: U0.map((v, i) => v * rc - R0[i] * rs), tan: TAN, off: [cam.ox, cam.oy] };
    const view = { x: 0, y: 0, W: w, H: h }, f = H / 2 / TAN, wide = this.mode === 'map' ? this.#wide(cam.d) : 0, focus = this.body(), onMap = this.mode === 'map' ? 1 : 0;
    this.mapped = mix(this.mapped ?? 0, onMap, 0.08);
    const ship = this.shipHere ? this.#shipAt() : null, alt = ship && this.mode === 'home' ? len(sub(eye, focus.pos)) - focus.radius : cam.d - focus.radius;
    // From close by the sun is a direction, as in the game. Seen from outside it is a place.
    const near = u.sun.map((v) => v * u.reach * 6), sunAt = sub(u.sunPos, eye).map((v, i) => mix(near[i], v, wide));
    r.begin(view, lens, sunAt, mix(u.reach * 0.62, u.sunRadius, wide), mix(1, 0.8, wide));
    const px = (p) => { const z = dot(p, lens.F); return z <= 0 ? null : { x: W / 2 * (1 + cam.ox) + (dot(p, lens.R) / z) * f, y: H / 2 * (1 - cam.oy) - (dot(p, lens.U) / z) * f, z }; };
    if (wide > 0.02) this.#orbits(view, lens, eye, wide);

    const list = u.bodies.map((b) => {
      const at = sub(b.pos, eye), d = len(at), least = (b.kind === 'planet' ? 34 : b.kind === 'moon' ? 13 : 15) * mix(b.kind === 'station' ? 0.8 : 0.25, 1, wide);
      return { b, at, d, R: Math.max(b.radius, (least * d) / f) };
    }).sort((p, q) => q.d - p.d);
    this.drawn = [];
    for (const { b, at, d, R } of list) {
      const s = px(at), size = d > R ? (R / Math.sqrt(d * d - R * R)) * f : 1e5, mine = b === focus;
      const light = wide > 0 ? sub(u.sunPos, b.pos).map((v, i) => mix(u.sun[i], v / len(sub(u.sunPos, b.pos)), wide)) : u.sun;
      if (b.kind === 'station') { if (size > 2) r.box(view, lens, { at, r: R * 1.15 }, light); } else {
        const a = d - b.radius, fog = mine ? step(Math.log(b.radius * 0.36), Math.log(b.radius * 0.085), Math.log(Math.max(1, a))) * (ship ? this.mapped : onMap) : 0, low = ship ? 1 - this.mapped : 0;
        r.world(view, lens, { id: b.id, at, r: R, spin: this.spin(b), fog, fill: mix(0.012, mix(0.16, 0.34, Math.max(wide, fog)), mine || wide > 0 ? this.mapped : 0), cell: 5.6 * k, clouds: mine ? Math.max(low, step(0.2, 0.75, a / b.radius)) * mix(1, 0.6, this.mapped) : step(0.2, 1.2, a / b.radius) }, light);
        if (mine && size > H * 0.2) this.#ground(view, lens, b, at, f, light);
      }
      if (s) this.drawn.push({ id: b.id, x: s.x, y: s.y, px: size, d });
    }
    for (const q of this.drawn) q.hidden = this.drawn.some((o) => o !== q && o.d < q.d && Math.hypot(o.x - q.x, o.y - q.y) < o.px - q.px * 0.5);
    if (ship) this.#ship(ship, view, lens, eye, px, f);
    this.#label(px, eye, focus, alt, wide, f, ship);
  }
  #ship(ship, view, lens, eye, px, f) {
    const t = this.still.matches ? 0 : performance.now() / 1000, bob = Math.sin(t * 0.9) * 0.07, at = sub(ship.pos.map((v, i) => v + ship.m[1][i] * bob), eye), d = len(at), sun = this.u.sun;
    const b = ship.b, to = sub(b.pos, ship.pos), D = len(to), world = to.map((v) => v / D), e = sub(b.pos, eye), along = clamp(dot(e, at) / (d * d), 0, 1);
    Object.assign(ship, px(at), { size: (8 * f) / d, hidden: along > 0 && along < 1 && len(e.map((v, i) => v - at[i] * along)) < b.radius });
    if (ship.hidden || ship.size < 1.5) return;
    // The day side of a world lights the ship from below.
    const near = b.kind === 'station' ? 0 : Math.min(1, (b.radius / D) ** 2) * (0.12 + 0.88 * step(-0.2, 0.7, -dot(world, sun))), air = b.air ? [0.34, 0.5, 0.72] : [0.42, 0.4, 0.38];
    const c = Math.cos(Math.sin(t * 0.6) * 0.025), s = Math.sin(Math.sin(t * 0.6) * 0.025), [x, y, z] = ship.m, dark = b.kind !== 'station' && D > b.radius && dot(world, sun) > 0 && len(world.map((v, i) => v * D - sun[i] * dot(to, sun))) < b.radius;
    this.shade = mix(this.shade ?? 1, dark ? 0 : 1, 0.05);
    this.renderer.ship(view, lens, { item: this.ship.item, at, m: [x.map((v, i) => v * c + y[i] * s), y.map((v, i) => v * c - x[i] * s), z], thrust: 0.42 + 0.03 * Math.sin(t * 1.7), alpha: step(1.5, 4, ship.size) }, sun, world, air.map((v) => v * near), 0.16 + 0.84 * this.shade);
  }

  #orbits(view, lens, eye, wide) {
    const ring = (centre, p, col, floor) => {
      const v = sub(p, centre), r = len(v), up = [0, 1, 0], a = v.map((x) => x / r), n = sub(up, a.map((x) => x * dot(a, up))), m = n.map((x) => x / len(n));
      const c = [m[1] * a[2] - m[2] * a[1], m[2] * a[0] - m[0] * a[2], m[0] * a[1] - m[1] * a[0]], N = 192, out = new Float32Array((N + 1) * 4);
      for (let i = 0; i <= N; i++) {
        const t = (i / N) * TAU, x = Math.cos(t) * r, y = Math.sin(t) * r;
        out.set([0, 1, 2].map((j) => centre[j] + a[j] * x + c[j] * y - eye[j]), i * 4); out[i * 4 + 3] = floor + (1 - floor) * (0.5 + 0.5 * Math.cos(t)) ** 2;
      }
      this.renderer.path(view, lens, out, col);
    };
    for (const p of this.u.planets) {
      ring(this.u.sunPos, p.pos, [0.12 * wide, 0.2 * wide, 0.42 * wide, 0], 0.35);
      for (const m of p.children) if (m.kind === 'moon') ring(p.pos, m.pos, [0.1 * wide, 0.26 * wide, 0.5 * wide, 0], 0.5);
    }
  }

  #ground(view, lens, b, at, f, sun) {
    const w = this.data.get(b.id);
    if (!w?.chunks.size) return;
    const R = b.radius, S = this.spin(b), size = CHUNK_CELLS * w.cellBlocks, list = [], margin = 1.15;
    const dim = mix(0.16, mix(0.92, 0.6, step(0.06, 0.4, (this.cam.d - R) / R)), this.mapped); // by night too, a map has to be readable
    const spot = (x, z) => { const l = (TAU * x) / w.width + S, p = Math.PI * (0.5 - Math.min(z, w.depth) / w.depth); return toward(l, p); };
    for (const c of w.chunks.values()) {
      const x = c.x * size, z = c.z * size, n = spot(x + size / 2, z + size / 2), p = n.map((v, i) => v * R + at[i]);
      const depth = dot(p, lens.F);
      if (dot(p, n) > 0 || depth <= 0) continue;
      const edge = (size * f) / depth / Math.min(this.W, this.H) * 2 + margin;
      if (Math.abs(dot(p, lens.R) / depth / TAN / (this.W / this.H) + this.cam.ox) > edge || Math.abs(dot(p, lens.U) / depth / TAN + this.cam.oy) > edge) continue;
      const day = step(-0.1, 0.35, dot(n, sun)), q = [[x, z], [x + size, z], [x + size, z + size], [x, z + size]].map(([i, j]) => spot(i, j).map((v, k) => v * R * 1.0003 + at[k]));
      list.push({ c, q, px: (size * f) / depth, light: mix(dim, 1, day) });
      if (list.length >= 4000) break;
    }
    this.renderer.ground(view, lens, list, 1);
  }

  /** Live little globes on the page. Each is drawn small, copied out, then the real frame covers it. */
  setOrbs(list) { this.orbs = list; }
  #orbs(now) {
    if (!this.orbs.length || this.mode !== 'map' || !this.loaded) return;
    const all = this.orbs.some((o) => !o.done), todo = all ? this.orbs : [this.orbs[(this.turnOf = (this.turnOf ?? 0) + 1) % this.orbs.length]];
    const gl = this.renderer.gl, H = this.canvas.height;
    for (const o of todo) {
      const b = this.body(o.id), s = o.canvas.width, view = { x: 0, y: 0, W: s, H: s };
      if (!b || s > H || s > this.canvas.width) continue;
      gl.enable(gl.SCISSOR_TEST); gl.scissor(0, 0, s, s); gl.clearColor(0.016, 0.03, 0.075, 1); gl.clear(gl.COLOR_BUFFER_BIT); gl.disable(gl.SCISSOR_TEST);
      const st = b.kind === 'station', el = st ? 0.42 : 0.2, dir = toward(0, el), d = distFor(1, s * (st ? 0.36 : 0.42), s);
      const lens = { F: dir.map((v) => -v), R: [0, 0, -1], U: [-Math.sin(el), Math.cos(el), 0], tan: TAN, off: [0, 0] }, sun = [0.62, 0.46, 0.63], a = this.still.matches ? 1 : now / 9000;
      const ball = { id: b.id, at: dir.map((v) => -v * d), r: 1, spin: a, fog: 0, fill: 0.1, cell: 3.2 * s / 88, clouds: 1 };
      if (st) this.renderer.box(view, lens, ball, sun); else if (this.renderer.hasWorld(b.id)) this.renderer.world(view, lens, ball, sun); else continue;
      o.g ??= o.canvas.getContext('2d'); o.g.drawImage(this.canvas, 0, H - s, s, s, 0, 0, s, s); o.done = true;
    }
  }

  #label(px, eye, focus, alt, wide, f, ship) {
    const items = [], W = this.W, H = this.H, map = this.mode === 'map', near = map && alt < focus.radius * 0.5;
    for (const q of this.drawn) {
      const b = this.body(q.id), mine = b === focus && wide < 0.5;
      if (q.hidden || (mine && (map || !ship || q.px > H * 0.22)) || near || (this.pose === 'aside' && !map) || (!map && (this.tall || q.x < W * 0.42))) continue;
      if (b.kind !== 'planet' && b.home !== focus.id && wide < 0.5 && q.px < 3 && map) continue;
      items.push({ id: `b:${b.id}`, x: q.x, y: q.y + q.px + 6, kind: 'body', name: b.name, b: b.id, rank: b.kind === 'planet' ? 3 : 2, here: !!this.data.get(b.id)?.you });
    }
    if (ship && map && !ship.hidden && ship.z > 0 && ship.size < 60) items.push({ id: 'you', x: ship.x, y: ship.y, kind: 'you', name: say('Your ship'), rank: 9 });
    const w = this.data.get(focus.id);
    if (map && w && wide < 0.4 && focus.kind !== 'station') {
      const S = this.spin(focus), add = (p, kind, name, rank, id, art) => {
        const [lon, lat] = this.#lonLat(focus, p), n = toward(lon + S, lat), q = n.map((v, i) => focus.pos[i] + v * focus.radius - eye[i]), s = px(q);
        if (s && dot(q, n) < -0.04 * len(q)) items.push({ id, x: s.x, y: s.y, kind, name, rank, art });
      };
      if (w.you && !ship) add(w.you, 'you', say('You'), 9, 'you');
      const r = (focus.radius * f) / Math.max(1, alt); // pixels per radius on the ground
      if (this.homes?.bed?.world === focus.id) add(this.homes.bed, 'bed', say('Home|bed'), 8, 'bed');
      if (r > H * 0.3) for (const h of w.land) if (h.own || r > H * 3) add(h.at, h.emblem ? 'nation' : h.own ? 'plot mine' : 'plot', h.own === 'me' ? say('Your plot') : h.name, h.own ? 7 : h.emblem ? 6 : 4, `l:${h.id}`, h.emblem);
      if (r > H * 0.3) for (const p of w.places) if (p.kind !== 'planet') add(p, 'place', p.name, 5, `p:${p.id}`);
    }
    items.sort((a, b) => b.rank - a.rank);
    const taken = ship && !ship.hidden && ship.z > 0 && ship.size >= 60 ? [[ship.x - ship.size, ship.y - ship.size * 0.5, ship.size * 2, ship.size]] : [], seen = new Set(); // no names across the ship
    for (const it of items) {
      if (it.x < -40 || it.y < -20 || it.x > W + 40 || it.y > H + 20 || items.length > 400 && taken.length > 200) continue;
      const wide_ = it.name.length * 7.5 + 22, box = it.kind === 'body' ? [it.x - wide_ / 2, it.y, wide_, 20] : [it.x - 8, it.y - 10, wide_ + 8, 20];
      const hits = () => taken.some((t) => box[0] < t[0] + t[2] && t[0] < box[0] + box[2] && box[1] < t[1] + t[3] && t[1] < box[1] + box[3]);
      it.bare = hits(); it.left = false;
      if (it.bare && it.kind !== 'body' && it.kind !== 'you') { box[0] = it.x - wide_; it.left = !(it.bare = hits()); } // no room on the right: write it on the left
      if (it.bare && it.kind === 'body') continue;
      if (!it.bare) taken.push(box);
      let n = this.nodes.get(it.id);
      if (!n) { n = document.createElement(it.kind === 'body' && map ? 'button' : 'div'); n.className = `tag ${it.kind}`; n.append(document.createElement('i'), document.createElement('span')); if (it.art) n.firstChild.append(emblem(it.art)); if (it.kind === 'body') { n.tabIndex = -1; n.addEventListener('click', () => this.on.pick?.(it.b)); } this.nodes.set(it.id, n); this.labels.append(n); }
      if (n.lastChild.textContent !== it.name) n.lastChild.textContent = it.name;
      n.classList.toggle('bare', !!it.bare); n.classList.toggle('left', !!it.left); n.classList.toggle('here', !!it.here);
      n.style.transform = `translate(${it.x.toFixed(1)}px,${it.y.toFixed(1)}px)`; seen.add(it.id);
    }
    for (const [id, n] of this.nodes) if (!seen.has(id)) { n.remove(); this.nodes.delete(id); }
  }
}
