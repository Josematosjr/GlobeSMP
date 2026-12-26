// The player's own map: only tiles the backend says they have discovered.
export const TILE = 16;
const CHUNK = 8, CHUNK_PX = TILE * CHUNK;

export class WorldMap {
  constructor(info, cellBlocks) {
    Object.assign(this, info);
    this.pxBlocks = cellBlocks / TILE;
    this.w = Math.ceil(info.width / cellBlocks); this.h = Math.ceil(info.depth / cellBlocks);
    this.chunks = new Map(); this.avg = new Map(); this.cursor = 0; this.places = []; this.you = null; this.version = 0; this.busy = null;
  }

  refresh() { return (this.busy ??= this.#load().finally(() => { this.busy = null; })); }

  async #load() {
    for (let more = true; more;) {
      const r = await window.globe.call('map', this.id, this.cursor);
      if (r.error) throw r.error;
      const d = r.ok;
      for (const t of d.tiles) this.#put(t);
      if (d.tiles.length || d.places.length !== this.places.length || JSON.stringify(d.you) !== JSON.stringify(this.you)) this.version++;
      this.cursor = d.cursor; this.places = d.places; this.you = d.you; more = d.more;
    }
  }

  #put(t) {
    const key = `${Math.floor(t.x / CHUNK)},${Math.floor(t.z / CHUNK)}`;
    let c = this.chunks.get(key);
    if (!c) {
      c = document.createElement('canvas');
      c.width = c.height = CHUNK_PX;
      c.px = Math.floor(t.x / CHUNK) * CHUNK_PX; c.pz = Math.floor(t.z / CHUNK) * CHUNK_PX;
      this.chunks.set(key, c);
    }
    const s = atob(t.rgb), img = new ImageData(TILE, TILE);
    let r = 0, g = 0, b = 0;
    for (let i = 0, o = 0; i < 768; i += 3, o += 4) {
      r += img.data[o] = s.charCodeAt(i); g += img.data[o + 1] = s.charCodeAt(i + 1); b += img.data[o + 2] = s.charCodeAt(i + 2);
      img.data[o + 3] = 255;
    }
    c.getContext('2d').putImageData(img, (t.x % CHUNK) * TILE, (t.z % CHUNK) * TILE);
    this.avg.set(t.z * this.w + t.x, [r >> 8, g >> 8, b >> 8]);
  }

  /** scale is screen pixels per map pixel; cx, cz is the map pixel in the middle. Worlds are huge and mostly
   *  undiscovered, so this walks what the player has found, not what is on screen. */
  draw(g, W, H, cx, cz, scale) {
    const full = this.w * TILE, left = cx - W / 2 / scale, top = cz - H / 2 / scale;
    const turns = [0];
    if (this.wraps_x) { turns.length = 0; for (let t = Math.floor(left / full); t * full < left + W / scale; t++) turns.push(t); }
    const cell = TILE * scale;
    if (cell <= 4) { // far out: one flat square per discovered cell, never too small to see
      const s = Math.max(2, Math.ceil(cell));
      for (const [k, c] of this.avg) for (const t of turns) {
        const x = Math.round((t * full + (k % this.w) * TILE - left) * scale), y = Math.round((Math.floor(k / this.w) * TILE - top) * scale);
        if (x < -s || y < -s || x > W || y > H) continue;
        g.fillStyle = `rgb(${c[0]},${c[1]},${c[2]})`;
        g.fillRect(x, y, s, s);
      }
      return;
    }
    g.imageSmoothingEnabled = scale < 1;
    for (const [, c] of this.chunks) for (const t of turns) {
      // Both edges are rounded the same way, so neighbours meet without gaps.
      const x = Math.round((t * full + c.px - left) * scale), y = Math.round((c.pz - top) * scale);
      const x2 = Math.round((t * full + c.px + CHUNK_PX - left) * scale), y2 = Math.round((c.pz + CHUNK_PX - top) * scale);
      if (x2 > 0 && y2 > 0 && x < W && y < H) g.drawImage(c, x, y, x2 - x, y2 - y);
    }
  }
}
