// The planet on the home screen. It shows the land this player has discovered; clouds cover everything else.
const hash = (x, y) => { let n = Math.imul(x, 374761393) ^ Math.imul(y, 668265263); n = Math.imul(n ^ (n >>> 13), 1274126177); return ((n ^ (n >>> 16)) >>> 0) / 2 ** 32; };
const smooth = (x, y, wrap, wrapY) => {
  const ix = Math.floor(x), iy = Math.floor(y), fx = x - ix, fy = y - iy, u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
  const h = (a, b) => hash(((a % wrap) + wrap) % wrap, b % wrapY);
  return (h(ix, iy) * (1 - u) + h(ix + 1, iy) * u) * (1 - v) + (h(ix, iy + 1) * (1 - u) + h(ix + 1, iy + 1) * u) * v;
};
const CLOUD = [[168, 148, 218], [196, 178, 235], [221, 206, 246], [246, 238, 253]];
const TW = 256, TH = 128, SIZE = 210, R = 96;
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/** Noise-shaped cloud colour, in flat steps like blocks. Repeats every wrap across and 128 down. */
export function cloudAt(x, y, wrap = TW) {
  const n = smooth(x / 16, y / 8, wrap / 16, 16) * 0.6 + smooth(x / 8 + 40, y / 4, wrap / 8, 32) * 0.28 + hash(x, y + 999) * 0.12;
  return CLOUD[n < 0.36 ? 0 : n < 0.5 ? 1 : n < 0.64 ? 2 : 3];
}

export class Planet {
  constructor(canvas) {
    canvas.width = canvas.height = SIZE;
    this.g = canvas.getContext('2d');
    this.img = this.g.createImageData(SIZE, SIZE);
    this.tex = new Uint8Array(TW * TH * 3);
    this.turn = 40; this.last = 0; this.shown = true;
    this.still = matchMedia('(prefers-reduced-motion: reduce)');
    this.px = [];
    const tilt = 0.32, L = [-0.55, 0.52, 0.65];
    for (let y = 0; y < SIZE; y++) for (let x = 0; x < SIZE; x++) {
      const nx = (x - SIZE / 2 + 0.5) / R, ny = (SIZE / 2 - y - 0.5) / R, d = Math.hypot(nx, ny);
      if (d > 1.075) continue;
      const o = (y * SIZE + x) * 4;
      if (d > 1) { // air: two flat rings, brighter on the lit side
        this.img.data.set([255, 236, 246, (nx * L[0] + ny * L[1] > -0.2 ? 1 : 0.35) * (d < 1.035 ? 190 : 90)], o);
        continue;
      }
      const z = Math.sqrt(1 - d * d);
      const X = nx * Math.cos(tilt) + ny * Math.sin(tilt), Y = -nx * Math.sin(tilt) + ny * Math.cos(tilt);
      const u = Math.atan2(X, z) / (2 * Math.PI) * TW, v = Math.min(TH - 1, Math.floor((0.5 - Math.asin(Y) / Math.PI) * TH));
      const light = nx * L[0] + ny * L[1] + z * L[2] + (BAYER[(y & 3) * 4 + (x & 3)] / 16 - 0.5) * 0.12;
      this.px.push([o, u, v, light > 0.62 ? 1.04 : light > 0.32 ? 0.93 : light > 0.05 ? 0.76 : 0.54]);
    }
    this.show(null);
    requestAnimationFrame((t) => this.#frame(t));
  }

  show(world) {
    for (let y = 0; y < TH; y++) for (let x = 0; x < TW; x++) this.tex.set(cloudAt(x, y), (y * TW + x) * 3);
    if (world) {
      const spots = new Map(); // one spot on the globe covers many map cells, so mix the ones we know
      for (const [k, c] of world.avg) {
        const i = Math.floor(Math.floor(k / world.w) / world.h * TH) * TW + Math.floor((k % world.w) / world.w * TW);
        const s = spots.get(i) ?? spots.set(i, [0, 0, 0, 0]).get(i);
        s[0] += c[0]; s[1] += c[1]; s[2] += c[2]; s[3]++;
      }
      for (const [i, s] of spots) this.tex.set([s[0] / s[3], s[1] / s[3], s[2] / s[3]], i * 3);
      if (world.you) {
        const x = Math.min(TW - 1, Math.floor(world.you.x / world.width * TW)), y = Math.min(TH - 1, Math.floor(world.you.z / world.depth * TH));
        this.tex.set([255, 132, 51], (y * TW + x) * 3);
        this.turn = x;
      }
    }
    this.#draw();
  }

  #frame(t) {
    requestAnimationFrame((n) => this.#frame(n));
    if (!this.shown || document.hidden || this.still.matches || t - this.last < 90) return;
    this.last = t;
    this.turn = (this.turn + 0.12) % TW;
    this.#draw();
  }

  #draw() {
    const d = this.img.data;
    for (const [o, u, v, light] of this.px) {
      const i = (v * TW + (Math.floor(u + this.turn + TW) % TW)) * 3;
      d[o] = this.tex[i] * light; d[o + 1] = this.tex[i + 1] * light; d[o + 2] = this.tex[i + 2] * (light < 0.9 ? light + 0.08 : light); d[o + 3] = 255;
    }
    this.g.putImageData(this.img, 0, 0);
  }
}

export function paintSky(canvas) {
  const W = canvas.width = Math.ceil(innerWidth / 5), H = canvas.height = Math.ceil(innerHeight / 5);
  const g = canvas.getContext('2d'), img = g.createImageData(W, H);
  const bands = [[177, 160, 228], [190, 171, 231], [204, 181, 231], [219, 190, 228], [233, 198, 222], [244, 207, 214]];
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const f = Math.min(bands.length - 1, Math.max(0, (y / H + (x / W) * 0.12) * (bands.length - 0.6) + (BAYER[(y & 3) * 4 + (x & 3)] / 16 - 0.5) * 0.7));
    img.data.set([...bands[Math.round(f)], 255], (y * W + x) * 4);
  }
  g.putImageData(img, 0, 0);
}
