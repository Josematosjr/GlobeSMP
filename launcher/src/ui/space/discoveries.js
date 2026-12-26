// The player's own ground: only what the backend says they have discovered, and whose land it is.
export const TILE = 16, CELLS = 8, CHUNK_PX = TILE * CELLS;
const HALF = TILE / 2, MINE = '#5fd08a'; // one's own plot is green on every map
const rgb = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));

export class Discoveries {
  constructor(info, cellBlocks) {
    Object.assign(this, info);
    this.cellBlocks = cellBlocks; this.w = Math.ceil(info.width / cellBlocks); this.h = Math.ceil(info.depth / cellBlocks);
    this.chunks = new Map(); this.cursor = 0; this.places = []; this.you = null; this.busy = null;
    this.stamp = ''; this.land = []; this.held = new Map(); // quarter of a cell -> index in land
  }
  refresh() { return (this.busy ??= this.#load().finally(() => { this.busy = null; })); }
  async #load() {
    const touched = new Set();
    try {
      for (let more = true; more;) {
        const r = await window.globe.call('map', this.id, this.cursor, this.stamp);
        if (r.error) throw r.error;
        const d = r.ok;
        for (const t of d.tiles) touched.add(this.#put(t));
        if (d.land) { this.stamp = d.stamp; for (const c of this.#settle(d.land)) touched.add(c); }
        this.cursor = d.cursor; this.places = d.places; this.you = d.you; more = d.more;
      }
    } finally { for (const c of touched) { this.#tint(c); this.#average(c); } }
  }
  #put(t) {
    const x = Math.floor(t.x / CELLS), z = Math.floor(t.z / CELLS), key = `${x},${z}`;
    let c = this.chunks.get(key);
    if (!c) this.chunks.set(key, c = { x, z, raw: new Uint8Array(CHUNK_PX * CHUNK_PX * 4), data: new Uint8Array(CHUNK_PX * CHUNK_PX * 4), avg: [0, 0, 0], share: 0, v: 0 });
    const s = atob(t.rgb), ox = (t.x % CELLS) * TILE, oz = (t.z % CELLS) * TILE;
    for (let j = 0, i = 0; j < TILE; j++) for (let k = 0, o = ((oz + j) * CHUNK_PX + ox) * 4; k < TILE; k++, i += 3, o += 4) {
      c.raw[o] = s.charCodeAt(i); c.raw[o + 1] = s.charCodeAt(i + 1); c.raw[o + 2] = s.charCodeAt(i + 2); c.raw[o + 3] = 255;
    }
    return c;
  }
  #quarter(x, z) { const n = this.w * 2; return (((x % n) + n) % n) * 65536 + z; }
  /** Takes over who holds what. Returns the chunks that look different now, with those beside them for the border line. */
  #settle(land) {
    const before = this.held, now = new Map();
    this.land = land.map((h, i) => {
      let sx = 0, sz = 0;
      const x0 = h.cells[0][0], near = (x) => x0 + ((x - x0 + this.w * 1.5) % this.w) - this.w / 2; // land across the seam stays together
      for (const [x, z, part] of h.cells) {
        for (let q = 0; q < 4; q++) if (part >> q & 1) now.set(this.#quarter(x * 2 + (q & 1), z * 2 + (q >> 1)), i);
        sx += near(x); sz += z;
      }
      const mx = sx / h.cells.length, mz = sz / h.cells.length, far = ([x, z]) => (near(x) - mx) ** 2 + (z - mz) ** 2;
      const [x, z] = h.cells.reduce((a, b) => (far(b) < far(a) ? b : a)), k = this.cellBlocks;
      return { ...h, id: `${i}:${this.stamp}`, rgb: rgb(h.own === 'me' ? MINE : h.color), at: { x: (x + 0.5) * k, z: (z + 0.5) * k } };
    });
    this.held = now;
    const out = new Set(), n = this.w * 2;
    for (const k of new Set([...before.keys(), ...now.keys()])) {
      const x = Math.floor(k / 65536), z = k % 65536;
      for (const [i, j] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const c = this.chunks.get(`${Math.floor(((x + i + n) % n) / 2 / CELLS)},${Math.floor((z + j) / 2 / CELLS)}`);
        if (c) out.add(c);
      }
    }
    return out;
  }
  /** The ground with a wash of the holder's colour, stronger along the border. */
  #tint(c) {
    c.data.set(c.raw);
    if (!this.held.size) return;
    const N = CELLS * 2, at = (i, j) => this.held.get(this.#quarter(c.x * N + i, c.z * N + j)) ?? -1;
    for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) {
      const h = at(i, j);
      if (h < 0) continue;
      const col = this.land[h].rgb, W = at(i - 1, j) !== h, E = at(i + 1, j) !== h, S = at(i, j + 1) !== h, U = at(i, j - 1) !== h;
      for (let y = 0; y < HALF; y++) for (let x = 0, o = ((j * HALF + y) * CHUNK_PX + i * HALF) * 4; x < HALF; x++, o += 4) {
        if (!c.raw[o + 3]) continue; // never been there
        const k = (W && !x) || (E && x === HALF - 1) || (U && !y) || (S && y === HALF - 1) ? 0.85 : 0.3;
        for (let n = 0; n < 3; n++) c.data[o + n] += (col[n] - c.data[o + n]) * k;
      }
    }
  }
  #average(c) {
    let r = 0, g = 0, b = 0, n = 0;
    for (let o = 0; o < c.data.length; o += 4) if (c.data[o + 3]) { r += c.data[o]; g += c.data[o + 1]; b += c.data[o + 2]; n++; }
    c.avg = [r / n, g / n, b / n]; c.share = n / (CHUNK_PX * CHUNK_PX); c.v++;
  }
}
