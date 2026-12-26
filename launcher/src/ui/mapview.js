import { TILE } from './world.js';
import { cloudAt } from './planet.js';

export class MapView {
  constructor(canvas) {
    this.c = canvas; this.g = canvas.getContext('2d'); this.world = null; this.places = new Map();
    const p = document.createElement('canvas');
    p.width = 256; p.height = 128;
    const g = p.getContext('2d');
    for (let y = 0; y < 128; y++) for (let x = 0; x < 256; x++) {
      const [r, gr, b] = cloudAt(x, y);
      g.fillStyle = `rgb(${r},${gr},${b})`; g.fillRect(x, y, 1, 1);
    }
    this.cloud = p;
    new ResizeObserver(() => this.draw()).observe(canvas);
    let drag = null;
    canvas.addEventListener('pointerdown', (e) => { drag = [e.clientX, e.clientY]; canvas.setPointerCapture(e.pointerId); });
    canvas.addEventListener('pointermove', (e) => { if (drag) { this.pan(drag[0] - e.clientX, drag[1] - e.clientY); drag = [e.clientX, e.clientY]; } });
    for (const n of ['pointerup', 'pointercancel']) canvas.addEventListener(n, () => { drag = null; });
    canvas.addEventListener('wheel', (e) => { e.preventDefault(); this.zoom(e.deltaY < 0 ? 1.25 : 0.8, e.offsetX - canvas.clientWidth / 2, e.offsetY - canvas.clientHeight / 2); }, { passive: false });
    canvas.addEventListener('keydown', (e) => {
      const step = { ArrowLeft: [-80, 0], ArrowRight: [80, 0], ArrowUp: [0, -80], ArrowDown: [0, 80] }[e.key];
      if (step) this.pan(...step); else if (e.key === '+' || e.key === '=') this.zoom(1.5); else if (e.key === '-') this.zoom(1 / 1.5); else return;
      e.preventDefault();
    });
  }

  open(world) {
    this.world = world;
    if (world && !this.places.has(world.id)) { this.places.set(world.id, { x: 0, z: 0, s: 2 }); this.home(); }
    this.draw();
  }
  get view() { return this.places.get(this.world.id); }

  /** Centres on the player, or on the land they have found. */
  home() {
    const w = this.world, v = this.view;
    if (!w) return;
    v.s = 3;
    if (w.you) { v.x = w.you.x / w.pxBlocks; v.z = w.you.z / w.pxBlocks; }
    else if (w.avg.size) { const k = w.avg.keys().next().value; v.x = (k % w.w) * TILE; v.z = Math.floor(k / w.w) * TILE; }
    this.draw();
  }
  pan(dx, dy) { if (!this.world) return; const v = this.view; v.x += dx / v.s; v.z += dy / v.s; this.#clamp(); this.draw(); }
  zoom(f, ox = 0, oy = 0) {
    if (!this.world) return;
    const v = this.view, min = Math.min(1, this.c.clientHeight / (this.world.h * TILE)), s = Math.min(12, Math.max(min, v.s * f));
    v.x += ox / v.s - ox / s; v.z += oy / v.s - oy / s; v.s = s;
    this.#clamp(); this.draw();
  }
  #clamp() {
    const w = this.world, v = this.view, W = w.w * TILE;
    v.x = w.wraps_x ? ((v.x % W) + W) % W : Math.max(0, Math.min(W, v.x));
    v.z = Math.max(0, Math.min(w.h * TILE, v.z));
  }

  draw() {
    if (this.queued) return;
    this.queued = true;
    requestAnimationFrame(() => { this.queued = false; this.#paint(); });
  }
  #paint() {
    const dpr = devicePixelRatio, W = this.c.clientWidth, H = this.c.clientHeight, g = this.g;
    if (!W || !H) return;
    this.c.width = W * dpr; this.c.height = H * dpr;
    g.setTransform(dpr, 0, 0, dpr, 0, 0);
    const v = this.world ? this.view : { x: 0, z: 0, s: 2 };
    const size = 5; // cloud blocks stay one size, and drift with the map
    g.save(); g.imageSmoothingEnabled = false;
    const ox = -(((v.x * v.s) % (256 * size)) + 256 * size) % (256 * size), oy = -(((v.z * v.s) % (128 * size)) + 128 * size) % (128 * size);
    for (let x = Math.round(ox); x < W; x += 256 * size) for (let y = Math.round(oy); y < H; y += 128 * size) g.drawImage(this.cloud, x, y, 256 * size, 128 * size);
    g.restore();
    const w = this.world;
    if (!w) return;
    w.draw(g, W, H, v.x, v.z, v.s);
    const at = (p) => {
      const full = w.w * TILE;
      let dx = p.x / w.pxBlocks - v.x;
      if (w.wraps_x) dx = ((dx + full / 2) % full + full) % full - full / 2;
      return [Math.round(W / 2 + dx * v.s), Math.round(H / 2 + (p.z / w.pxBlocks - v.z) * v.s)];
    };
    g.font = '500 14px Rubik'; g.textBaseline = 'middle';
    const taken = [];
    for (const p of w.places) {
      if (p.kind === 'planet') continue; // the whole world, not a spot on it
      const [x, y] = at(p);
      if (x < -100 || y < -20 || x > W + 100 || y > H + 20) continue;
      g.fillStyle = '#2c1a45'; g.fillRect(x - 6, y - 6, 12, 12);
      g.fillStyle = '#ffffff'; g.fillRect(x - 3, y - 3, 6, 6);
      const tw = g.measureText(p.name).width + 14, box = [x + 10, y - 13, tw, 26];
      if (taken.some((t) => box[0] < t[0] + t[2] && t[0] < box[0] + tw && Math.abs(t[1] - box[1]) < 28)) continue;
      taken.push(box);
      g.fillStyle = '#2c1a45'; g.fillRect(...box);
      g.fillStyle = '#ffffff'; g.fillText(p.name, x + 17, y + 1);
    }
    if (w.you) {
      const [x, y] = at(w.you);
      g.fillStyle = '#ffffff'; g.fillRect(x - 9, y - 9, 18, 18);
      g.fillStyle = '#2c1a45'; g.fillRect(x - 7, y - 7, 14, 14);
      g.fillStyle = '#ff8433'; g.fillRect(x - 5, y - 5, 10, 10);
    }
  }
}
