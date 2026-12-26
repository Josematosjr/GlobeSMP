// The player's own ground: only what the backend says they have discovered.
export const TILE = 16, CELLS = 8, CHUNK_PX = TILE * CELLS;

export class Discoveries {
  constructor(info, cellBlocks) {
    Object.assign(this, info);
    this.cellBlocks = cellBlocks; this.w = Math.ceil(info.width / cellBlocks); this.h = Math.ceil(info.depth / cellBlocks);
    this.chunks = new Map(); this.cursor = 0; this.places = []; this.you = null; this.busy = null;
  }
  refresh() { return (this.busy ??= this.#load().finally(() => { this.busy = null; })); }
  async #load() {
    for (let more = true; more;) {
      const r = await window.globe.call('map', this.id, this.cursor);
      if (r.error) throw r.error;
      const d = r.ok, touched = new Set();
      for (const t of d.tiles) touched.add(this.#put(t));
      for (const c of touched) this.#average(c);
      this.cursor = d.cursor; this.places = d.places; this.you = d.you; more = d.more;
    }
  }
  #put(t) {
    const x = Math.floor(t.x / CELLS), z = Math.floor(t.z / CELLS), key = `${x},${z}`;
    let c = this.chunks.get(key);
    if (!c) this.chunks.set(key, c = { x, z, data: new Uint8Array(CHUNK_PX * CHUNK_PX * 4), avg: [0, 0, 0], share: 0, v: 0 });
    const s = atob(t.rgb), ox = (t.x % CELLS) * TILE, oz = (t.z % CELLS) * TILE;
    for (let j = 0, i = 0; j < TILE; j++) for (let k = 0, o = ((oz + j) * CHUNK_PX + ox) * 4; k < TILE; k++, i += 3, o += 4) {
      c.data[o] = s.charCodeAt(i); c.data[o + 1] = s.charCodeAt(i + 1); c.data[o + 2] = s.charCodeAt(i + 2); c.data[o + 3] = 255;
    }
    return c;
  }
  #average(c) {
    let r = 0, g = 0, b = 0, n = 0;
    for (let o = 0; o < c.data.length; o += 4) if (c.data[o + 3]) { r += c.data[o]; g += c.data[o + 1]; b += c.data[o + 2]; n++; }
    c.avg = [r / n, g / n, b / n]; c.share = n / (CHUNK_PX * CHUNK_PX); c.v++;
  }
}
