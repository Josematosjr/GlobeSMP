import * as S from './shaders.js';

const LAYERS = 192, CHUNK_PX = 128, LEVELS = 8, UPLOADS = 6;
const scale = (v, s) => [v[0] * s, v[1] * s, v[2] * s];
/** From the scene into a world's own turning frame. */
const unspin = (v, s) => { const c = Math.cos(s), n = Math.sin(s); return [v[0] * c - v[2] * n, v[1], v[0] * n + v[2] * c]; };
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const hex = (h) => [1, 3, 5].map((i) => (parseInt(h.slice(i, i + 2), 16) / 255) ** 2.1);

export class Renderer {
  constructor(canvas) {
    const gl = canvas.getContext('webgl2', { alpha: false, antialias: false, depth: true, powerPreference: 'high-performance', failIfMajorPerformanceCaveat: false });
    if (!gl) throw new Error('no WebGL2');
    this.gl = gl; this.canvas = canvas; this.worlds = new Map(); this.t = 0;
    this.maxTexture = gl.getParameter(gl.MAX_TEXTURE_SIZE);
    this.p = {
      cells: this.#program(S.FULL, S.CELLS), clouds: this.#program(S.FULL, S.CLOUDS), world: this.#program(S.FULL, S.WORLD), sun: this.#program(S.FULL, S.SUN),
      nebula: this.#program(S.FULL, S.NEBULA), sky: this.#program(S.FULL, S.SKY), star: this.#program(S.STAR_V, S.STAR_F), line: this.#program(S.LINE_V, S.LINE_F),
      land: this.#program(S.LAND_V, S.LAND_F), box: this.#program(S.BOX_V, S.BOX_F),
      ship: this.#program(S.SHIP_V, S.SHIP_F), flame: this.#program(S.FLAME_V, S.FLAME_F), paste: this.#program(S.FULL, S.PASTE),
    };
    this.ships = new Map();
    this.none = gl.createVertexArray(); this.fbo = gl.createFramebuffer();
    this.clouds = this.#texture(gl.R8, 768, 128, gl.NEAREST); this.cloudsAt = -1;
    this.black = this.#texture(gl.RGBA8, 1, 1, gl.NEAREST);
    this.#nebula(); this.#stars(); this.#station();
    this.line = this.#buffer([[0, 4, gl.FLOAT, false, 16, 0]]);
    this.land = this.#buffer([[0, 3, gl.FLOAT, false, 28, 0], [1, 3, gl.FLOAT, false, 28, 12], [2, 4, gl.UNSIGNED_BYTE, true, 28, 24]]);
    this.layers = gl.createTexture(); this.slots = new Map(); this.free = Array.from({ length: LAYERS }, (_, i) => i);
    gl.bindTexture(gl.TEXTURE_2D_ARRAY, this.layers);
    gl.texStorage3D(gl.TEXTURE_2D_ARRAY, LEVELS, gl.RGBA8, CHUNK_PX, CHUNK_PX, LAYERS);
    gl.texParameteri(gl.TEXTURE_2D_ARRAY, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR); gl.texParameteri(gl.TEXTURE_2D_ARRAY, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
    gl.texParameteri(gl.TEXTURE_2D_ARRAY, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D_ARRAY, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    if (gl.getError()) throw new Error('graphics setup failed');
  }

  #program(vs, fs) {
    const gl = this.gl, p = gl.createProgram();
    for (const [type, src] of [[gl.VERTEX_SHADER, vs], [gl.FRAGMENT_SHADER, fs]]) {
      const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); gl.attachShader(p, s);
      if (!gl.getShaderParameter(s, gl.COMPILE_STATUS) && !gl.isContextLost()) throw new Error(gl.getShaderInfoLog(s));
    }
    gl.linkProgram(p);
    if (!gl.getProgramParameter(p, gl.LINK_STATUS) && !gl.isContextLost()) throw new Error(gl.getProgramInfoLog(p));
    const u = {};
    for (let i = 0; i < gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS); i++) { const a = gl.getActiveUniform(p, i); u[a.name] = { at: gl.getUniformLocation(p, a.name), type: a.type }; }
    return { p, u };
  }
  #use(p, values) {
    const gl = this.gl; gl.useProgram(p.p);
    for (const [k, v] of Object.entries(values)) {
      const u = p.u[k]; if (!u) continue;
      switch (u.type) {
        case gl.FLOAT: gl.uniform1f(u.at, v); break;
        case gl.FLOAT_VEC3: gl.uniform3fv(u.at, v); break;
        case gl.FLOAT_VEC4: gl.uniform4fv(u.at, v); break;
        default: gl.uniform1i(u.at, v);
      }
    }
  }
  #texture(format, w, h, filter, levels = 1) {
    const gl = this.gl, t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); gl.texStorage2D(gl.TEXTURE_2D, levels, format, w, h);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, levels > 1 ? gl.LINEAR_MIPMAP_LINEAR : filter); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, filter);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, levels > 1 ? gl.REPEAT : gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    return t;
  }
  #buffer(attrs) {
    const gl = this.gl, vao = gl.createVertexArray(), b = gl.createBuffer();
    gl.bindVertexArray(vao); gl.bindBuffer(gl.ARRAY_BUFFER, b);
    for (const [i, n, type, norm, stride, off] of attrs) { gl.enableVertexAttribArray(i); gl.vertexAttribPointer(i, n, type, norm, stride, off); }
    gl.bindVertexArray(null);
    return { vao, b, n: 0 };
  }
  #fill(buf, data, count, usage = this.gl.DYNAMIC_DRAW) { const gl = this.gl; gl.bindBuffer(gl.ARRAY_BUFFER, buf.b); gl.bufferData(gl.ARRAY_BUFFER, data, usage); buf.n = count; }
  #bind(unit, tex, target = this.gl.TEXTURE_2D) { this.gl.activeTexture(this.gl.TEXTURE0 + unit); this.gl.bindTexture(target, tex); }
  /** Draws a full-screen pass into a texture. */
  #into(tex, w, h, p, values, target = this.gl.TEXTURE_2D) {
    const gl = this.gl;
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.fbo); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, target, tex, 0);
    gl.viewport(0, 0, w, h); gl.disable(gl.BLEND); gl.disable(gl.SCISSOR_TEST); gl.disable(gl.DEPTH_TEST);
    this.#use(p, values); gl.bindVertexArray(this.none); gl.drawArrays(gl.TRIANGLES, 0, 3);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  }

  // ---- things made once ----
  #nebula() {
    const gl = this.gl, n = 1024; this.sky = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_CUBE_MAP, this.sky); gl.texStorage2D(gl.TEXTURE_CUBE_MAP, 1, gl.RGBA8, n, n);
    gl.texParameteri(gl.TEXTURE_CUBE_MAP, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.texParameteri(gl.TEXTURE_CUBE_MAP, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    [[[1, 0, 0], [0, 0, -1], [0, -1, 0]], [[-1, 0, 0], [0, 0, 1], [0, -1, 0]], [[0, 1, 0], [1, 0, 0], [0, 0, 1]], [[0, -1, 0], [1, 0, 0], [0, 0, -1]], [[0, 0, 1], [1, 0, 0], [0, -1, 0]], [[0, 0, -1], [-1, 0, 0], [0, -1, 0]]]
      .forEach(([az, ax, ay], i) => this.#into(this.sky, n, n, this.p.nebula, { ax, ay, az }, gl.TEXTURE_CUBE_MAP_POSITIVE_X + i));
  }
  #stars() {
    const gl = this.gl, N = 1500, d = new Float32Array(N * 7); let s = 9;
    const r = () => (s = (s * 16807) % 2147483647) / 2147483647;
    for (let i = 0; i < N; i++) {
      const y = r() * 2 - 1, a = r() * 6.2832, k = Math.sqrt(1 - y * y), b = r() ** 7, tint = r();
      const c = tint < 0.16 ? [1, 0.72, 0.45] : tint < 0.5 ? [0.62, 0.76, 1] : [1, 1, 1], g = 0.25 + 0.75 * r();
      d.set([k * Math.cos(a), y, k * Math.sin(a), 1.4 + b * 5, c[0] * g, c[1] * g, c[2] * g], i * 7);
    }
    this.stars = this.#buffer([[0, 4, gl.FLOAT, false, 28, 0], [1, 3, gl.FLOAT, false, 28, 16]]);
    this.#fill(this.stars, d, N, gl.STATIC_DRAW);
  }
  /** The station's silhouette in boxes: a ring on four arms around a tower with masts, amber windows. */
  #station() {
    const gl = this.gl, v = [];
    const box = (x, y, z, sx, sy, sz, turn, col, lit = 0) => {
      const c = Math.cos(turn), s = Math.sin(turn), at = (a, b, e) => [x + a * c + e * s, y + b, z - a * s + e * c];
      for (const [n, u, w] of [[[1, 0, 0], [0, 1, 0], [0, 0, 1]], [[0, 1, 0], [0, 0, 1], [1, 0, 0]], [[0, 0, 1], [1, 0, 0], [0, 1, 0]]]) for (const g of [1, -1]) {
        const p = [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]], nn = [n[0] * g * c + n[2] * g * s, n[1] * g, -n[0] * g * s + n[2] * g * c];
        for (const [i, j] of p) v.push(...at((n[0] * g + u[0] * i + w[0] * j) * sx, (n[1] * g + u[1] * i + w[1] * j) * sy, (n[2] * g + u[2] * i + w[2] * j) * sz), ...nn, ...col, lit);
      }
    };
    const hull = [0.42, 0.42, 0.47], dark = [0.2, 0.21, 0.27], amber = [1, 0.62, 0.22], blue = [0.2, 0.6, 1];
    for (let i = 0; i < 28; i++) {
      const a = (i / 28) * Math.PI * 2, x = Math.cos(a), z = Math.sin(a);
      box(x, 0, z, 0.075, 0.05, 0.118, -a, i % 7 ? hull : dark);
      if (i % 7) { box(x * 1.078, 0, z * 1.078, 0.004, 0.014, 0.09, -a, amber, 1); box(x * 0.922, 0, z * 0.922, 0.004, 0.014, 0.09, -a, amber, 1); }
      else box(x, 0.075, z, 0.05, 0.05, 0.06, -a, hull);
      if (i % 4 === 0) box(x * 1.02, -0.11, z * 1.02, 0.02, 0.07, 0.02, -a, dark);
    }
    for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4; box(Math.cos(a) * 0.6, 0, Math.sin(a) * 0.6, 0.36, 0.028, 0.05, -a, dark); box(Math.cos(a) * 0.6, 0.032, Math.sin(a) * 0.6, 0.34, 0.005, 0.012, -a, blue, 1); }
    [[0.3, -0.02, 0.05], [0.27, 0.07, 0.05], [0.22, 0.15, 0.04], [0.16, 0.22, 0.035], [0.1, 0.28, 0.03], [0.2, -0.13, 0.06], [0.14, -0.25, 0.07], [0.08, -0.38, 0.07]].forEach(([r, y, h], i) => {
      box(0, y, 0, r, h, r, 0, i % 2 ? hull : dark); box(0, y, 0, r * 0.98, h, r * 0.98, Math.PI / 4, hull);
      if (i < 7) for (const k of [0, 1]) { box(0, y, 0, r * 1.012, h * 0.3, r * 0.62, k * Math.PI / 2, amber, 1); }
    });
    for (const [x, z, h] of [[0, 0, 0.17], [0.11, 0.07, 0.08], [-0.1, 0.09, 0.11], [0.06, -0.12, 0.07]]) box(x, 0.28 + h, z, 0.014, h, 0.014, 0, hull);
    this.station = this.#buffer([[0, 3, gl.FLOAT, false, 40, 0], [1, 3, gl.FLOAT, false, 40, 12], [2, 4, gl.FLOAT, false, 40, 24]]);
    this.#fill(this.station, new Float32Array(v), v.length / 10, gl.STATIC_DRAW);
  }

  // ---- worlds ----
  /** picture: a wrap-around image, colour with height in alpha. */
  setWorld(id, picture, look, air) {
    const probe = Object.assign(document.createElement('canvas'), { width: 32, height: 16 }).getContext('2d'); probe.drawImage(picture, 0, 0, 32, 16);
    const plain = probe.getImageData(0, 0, 32, 16).data.every((v, i) => i % 4 !== 3 || v === 255); // no heights in it
    const gl = this.gl, w = picture.width, h = picture.height;
    const old = this.worlds.get(id);
    for (const o of [old, old?.glow]) if (o) { gl.deleteTexture(o.map); for (const t of o.cells.values()) gl.deleteTexture(t); }
    const map = this.#texture(gl.RGBA8, w, h, gl.LINEAR, Math.floor(Math.log2(w)) + 1);
    gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false); gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE);
    gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, gl.RGBA, gl.UNSIGNED_BYTE, picture); gl.generateMipmap(gl.TEXTURE_2D);
    this.worlds.set(id, { map, cells: new Map(), look, plain, air: air ? hex(air) : null });
  }
  setGlow(id, picture) {
    const gl = this.gl, w = this.worlds.get(id), W = picture.width;
    if (!w) return;
    if (w.glow) { gl.deleteTexture(w.glow.map); for (const t of w.glow.cells.values()) gl.deleteTexture(t); }
    const map = this.#texture(gl.RGBA8, W, picture.height, gl.LINEAR, Math.floor(Math.log2(W)) + 1);
    gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, gl.RGBA, gl.UNSIGNED_BYTE, picture); gl.generateMipmap(gl.TEXTURE_2D);
    w.glow = { map, cells: new Map() };
  }
  hasWorld(id) { return this.worlds.has(id); }
  #cells(w, n, look = w.look, plain = w.plain) {
    let t = w.cells.get(n);
    if (!t) {
      t = this.#texture(this.gl.RGBA8, n * 6, n, this.gl.NEAREST); w.cells.set(n, t);
      this.#bind(0, w.map); this.#into(t, n * 6, n, this.p.cells, { map: 0, n, sea: 96, look, plain });
    }
    return t;
  }

  /** view: { W, H, x, y } in pixels of the canvas; cam: { R, U, F, tan, off } */
  #lens(view, cam) {
    const asp = view.W / view.H, ax = scale(cam.R, cam.tan * asp), ay = scale(cam.U, cam.tan), [ox, oy] = cam.off;
    return { asp, ax, ay, az: cam.F.map((f, i) => f - ox * ax[i] - oy * ay[i]), lens: [1 / (cam.tan * asp), 1 / cam.tan, ox, oy] };
  }
  /** Limits drawing to the part of the screen a ball can touch. False when it is out of view. */
  #clip(view, cam, L, at, r) {
    const gl = this.gl, d = Math.hypot(...at), x = dot(at, cam.R), y = dot(at, cam.U), z = dot(at, cam.F);
    let box = [view.x, view.y, view.W, view.H];
    if (d > r * 1.05) {
      const px = (side, k, off, size) => {
        const D = Math.hypot(side, z); if (D <= r) return [0, size]; // seen along this axis the eye is inside the ball
        const a = Math.asin(r / D), t = Math.atan2(side, z), lo = t - a, hi = t + a, lim = 1.5;
        if (lo > lim || hi < -lim) return null;
        const f = (q) => (Math.tan(Math.max(-lim, Math.min(lim, q))) * k + off + 1) / 2 * size;
        return [Math.max(0, Math.floor(f(lo))), Math.min(size, Math.ceil(f(hi)))];
      };
      const h = px(x, L.lens[0], L.lens[2], view.W), v = px(y, L.lens[1], L.lens[3], view.H);
      if (!h || !v || h[1] <= h[0] || v[1] <= v[0]) return false;
      box = [view.x + h[0], view.y + v[0], h[1] - h[0], v[1] - v[0]];
    }
    gl.enable(gl.SCISSOR_TEST); gl.scissor(...box);
    return true;
  }

  world(view, cam, b, sun) {
    const gl = this.gl, w = this.worlds.get(b.id), L = this.#lens(view, cam);
    if (!w || !this.#clip(view, cam, L, b.at, b.r * (w.air ? 1.4 : 1.06))) return;
    const d = Math.hypot(...b.at), per = view.H / 2 / cam.tan * b.r / Math.max(d - b.r, b.r * 0.004); // pixels per radius at the nearest ground
    const lod = Math.max(6, Math.min(9, Math.log2(Math.max(1, per * 1.5708 / b.cell)))), n = 2 ** Math.max(7, Math.ceil(lod)), blend = Math.max(0, 1 - (Math.log2(n) - lod));
    const eye = scale(unspin(b.at, b.spin), -1 / b.r);
    const fine = this.#cells(w, n), coarse = this.#cells(w, n / 2);
    if (w.glow) this.#bind(4, this.#cells(w.glow, n, 9, false)); else this.#bind(4, this.black);
    this.#bind(0, fine); this.#bind(1, coarse); this.#bind(2, this.clouds);
    this.#use(this.p.world, { cells: 0, coarse: 1, clouds: 2, glow: 4, glows: !!w.glow, n, blend, stepH: 0.21 * 1.5708 / n * (1 - b.fog), cloudAmt: w.air ? b.clouds : 0, fog: b.fog, fill: b.fill, rough: w.look ? 0 : 1, wild: w.look === 0 && w.air && !w.glow ? 1 : 0,
      glowK: w.air ? 1 : 0, lava: w.look === 2 ? 1 : 0, far: per < 26, eye, gap: (d / b.r - 1) * (d / b.r + 1),
      ax: unspin(L.ax, b.spin), ay: unspin(L.ay, b.spin), az: unspin(L.az, b.spin), sun: unspin(sun, b.spin), air: w.air ?? [0, 0, 0] });
    gl.viewport(view.x, view.y, view.W, view.H); gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); gl.disable(gl.DEPTH_TEST);
    gl.bindVertexArray(this.none); gl.drawArrays(gl.TRIANGLES, 0, 3); gl.disable(gl.SCISSOR_TEST);
  }

  #sunBall(view, cam, at, r) {
    const gl = this.gl, L = this.#lens(view, cam);
    if (!this.#clip(view, cam, L, at, r * 5)) return;
    this.#use(this.p.sun, { eye: scale(at, -1 / r), ax: L.ax, ay: L.ay, az: L.az, t: this.t });
    gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); gl.bindVertexArray(this.none); gl.drawArrays(gl.TRIANGLES, 0, 3); gl.disable(gl.SCISSOR_TEST);
  }

  box(view, cam, b, sun) {
    const gl = this.gl, L = this.#lens(view, cam);
    if (!this.#clip(view, cam, L, b.at, b.r * 1.5)) return;
    gl.viewport(view.x, view.y, view.W, view.H); gl.disable(gl.BLEND); gl.enable(gl.DEPTH_TEST); gl.depthFunc(gl.LESS); gl.clear(gl.DEPTH_BUFFER_BIT);
    this.#use(this.p.box, { at: b.at, ax: cam.R, ay: cam.U, az: cam.F, lens: L.lens, sun, size: b.r });
    gl.bindVertexArray(this.station.vao); gl.drawArrays(gl.TRIANGLES, 0, this.station.n); gl.disable(gl.DEPTH_TEST); gl.disable(gl.SCISSOR_TEST);
  }

  // ---- the player's ship ----
  /** model: { mesh, jets, min, max } from ships/; plates: the paint's panel lines */
  setShip(item, { mesh, jets, min, max }, plates) {
    const gl = this.gl, data = Uint8Array.from(atob(mesh), (c) => c.charCodeAt(0));
    if (!this.plates) {
      this.plates = this.#texture(gl.RGBA8, plates.width, plates.height, gl.NEAREST, Math.floor(Math.log2(plates.width)) + 1);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, gl.RGBA, gl.UNSIGNED_BYTE, plates); gl.generateMipmap(gl.TEXTURE_2D);
    }
    const hull = this.#buffer([[0, 3, gl.SHORT, true, 14, 0], [1, 3, gl.BYTE, true, 14, 6], [2, 1, gl.UNSIGNED_BYTE, true, 14, 9], [3, 3, gl.UNSIGNED_BYTE, true, 14, 10]]);
    this.#fill(hull, data, data.length / 14, gl.STATIC_DRAW);
    const v = [], A = 14, R = [[0, 1], [0.06, 1.06], [0.3, 0.86], [1, 0.3]];
    for (const [x, y, z, r] of jets) for (let k = 0; k < 3; k++) for (let i = 0; i < A; i++) for (const [a, b] of [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]) {
      const [l, w] = R[k + a], t = ((i + b) / A) * Math.PI * 2, c = Math.cos(t), s = Math.sin(t); v.push(x + c * w * r, y + s * w * r, z, c, s, 0, l, r);
    }
    const flame = this.#buffer([[0, 3, gl.FLOAT, false, 32, 0], [1, 3, gl.FLOAT, false, 32, 12], [2, 2, gl.FLOAT, false, 32, 24]]);
    this.#fill(flame, new Float32Array(v), v.length / 8, gl.STATIC_DRAW);
    this.ships.set(item, { hull, flame, r: Math.hypot(...max.map((m, i) => Math.max(m, -min[i]))) + 8 });
  }
  /** A canvas-sized layer with smooth edges for the ship. */
  #smooth(W, H) {
    const gl = this.gl, s = this.soft;
    if (s?.W === W && s.H === H) return s;
    if (s) { gl.deleteFramebuffer(s.many); gl.deleteFramebuffer(s.one); gl.deleteRenderbuffer(s.col); gl.deleteRenderbuffer(s.dep); gl.deleteTexture(s.tex); }
    const samples = Math.min(4, gl.getParameter(gl.MAX_SAMPLES)), n = { W, H, many: gl.createFramebuffer(), one: gl.createFramebuffer(), col: gl.createRenderbuffer(), dep: gl.createRenderbuffer(), tex: this.#texture(gl.RGBA8, W, H, gl.NEAREST) };
    gl.bindFramebuffer(gl.FRAMEBUFFER, n.many);
    for (const [r, f, a] of [[n.col, gl.RGBA8, gl.COLOR_ATTACHMENT0], [n.dep, gl.DEPTH_COMPONENT24, gl.DEPTH_ATTACHMENT]]) { gl.bindRenderbuffer(gl.RENDERBUFFER, r); gl.renderbufferStorageMultisample(gl.RENDERBUFFER, samples, f, W, H); gl.framebufferRenderbuffer(gl.FRAMEBUFFER, a, gl.RENDERBUFFER, r); }
    gl.bindFramebuffer(gl.FRAMEBUFFER, n.one); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, n.tex, 0); gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    return (this.soft = n);
  }
  /** s: { item, at, m: three axes, thrust, alpha }; world: which way the closest world is, shine: the light it throws back */
  ship(view, cam, s, sun, world, shine, day) {
    const gl = this.gl, k = this.ships.get(s.item), L = this.#lens(view, cam);
    if (!k || s.alpha <= 0 || dot(s.at, cam.F) < 0.5 || !this.#clip(view, cam, L, s.at, k.r)) return;
    const box = gl.getParameter(gl.SCISSOR_BOX), layer = this.#smooth(view.W, view.H), [x, y, w, h] = box;
    gl.bindFramebuffer(gl.FRAMEBUFFER, layer.many); gl.viewport(0, 0, view.W, view.H);
    gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT); gl.disable(gl.BLEND); gl.enable(gl.DEPTH_TEST); gl.depthFunc(gl.LESS);
    const same = { at: s.at, m0: s.m[0], m1: s.m[1], m2: s.m[2], ax: cam.R, ay: cam.U, az: cam.F, lens: L.lens, size: k.r * 2 };
    this.#bind(0, this.plates); this.#use(this.p.ship, { ...same, plates: 0, sun, world, shine, day });
    gl.bindVertexArray(k.hull.vao); gl.drawArrays(gl.TRIANGLES, 0, k.hull.n);
    gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); gl.depthMask(false);
    this.#use(this.p.flame, { ...same, t: this.t, len: (5 + 9 * s.thrust) * s.thrust, power: 0.45 + 0.75 * s.thrust });
    gl.bindVertexArray(k.flame.vao); gl.drawArrays(gl.TRIANGLES, 0, k.flame.n); gl.depthMask(true); gl.disable(gl.DEPTH_TEST);
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, layer.many); gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, layer.one);
    gl.blitFramebuffer(x, y, x + w, y + h, x, y, x + w, y + h, gl.COLOR_BUFFER_BIT, gl.NEAREST); gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    this.#bind(0, layer.tex); this.#use(this.p.paste, { pic: 0, alpha: s.alpha }); gl.bindVertexArray(this.none); gl.drawArrays(gl.TRIANGLES, 0, 3); gl.disable(gl.SCISSOR_TEST);
  }

  // ---- discovered ground ----
  /** Gives a chunk a place on the graphics card; false while it waits for its turn. */
  #slot(c, budget) {
    let s = this.slots.get(c);
    if (s && s.v === c.v) { this.slots.delete(c); this.slots.set(c, s); s.used = this.frame; return s.i; }
    if (budget.n <= 0) return s ? s.i : -1;
    if (!s) {
      let i = this.free.pop();
      if (i === undefined) { const [k, o] = this.slots.entries().next().value; if (o.used === this.frame) return -1; this.slots.delete(k); i = o.i; }
      s = { i }; this.slots.set(c, s);
    }
    budget.n--; s.v = c.v; s.used = this.frame;
    const gl = this.gl; this.#bind(3, this.layers, gl.TEXTURE_2D_ARRAY); gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false);
    let n = CHUNK_PX, d = c.data;
    for (let l = 0; l < LEVELS; l++) {
      gl.texSubImage3D(gl.TEXTURE_2D_ARRAY, l, 0, 0, s.i, n, n, 1, gl.RGBA, gl.UNSIGNED_BYTE, d);
      if (n === 1) break;
      const m = n / 2, e = new Uint8Array(m * m * 4);
      for (let y = 0; y < m; y++) for (let x = 0; x < m; x++) for (let k = 0; k < 4; k++) {
        const o = (y * 2 * n + x * 2) * 4 + k; e[(y * m + x) * 4 + k] = (d[o] + d[o + 4] + d[o + n * 4] + d[o + n * 4 + 4] + 2) >> 2;
      }
      d = e; n = m;
    }
    return s.i;
  }
  /** list: { c: chunk, q: four corners from the camera, px: size on screen, light } */
  ground(view, cam, list, alpha) {
    if (!list.length || alpha <= 0) return;
    const gl = this.gl, L = this.#lens(view, cam), buf = new ArrayBuffer(list.length * 6 * 28), f = new Float32Array(buf), u8 = new Uint8Array(buf), budget = { n: UPLOADS }; let n = 0;
    for (const { c, q, px, light } of list) {
      const s = px > 5 ? this.#slot(c, budget) : -1; if (s < 0 && budget.n <= 0) this.waiting = true;
      for (const i of [0, 1, 2, 0, 2, 3]) {
        f.set(q[i], n * 7); f.set([i === 1 || i === 2 ? 1 : 0, i > 1 ? 1 : 0, s], n * 7 + 3);
        const l = Math.round(light * 255); u8.set(s < 0 ? [c.avg[0] * light, c.avg[1] * light, c.avg[2] * light, Math.round(c.share * 255)] : [255, 255, 255, l], n * 28 + 24); n++;
      }
    }
    this.#fill(this.land, buf, n); this.#bind(3, this.layers, gl.TEXTURE_2D_ARRAY);
    this.#use(this.p.land, { land: 3, alpha, ax: cam.R, ay: cam.U, az: cam.F, lens: L.lens });
    gl.viewport(view.x, view.y, view.W, view.H); gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
    gl.bindVertexArray(this.land.vao); gl.drawArrays(gl.TRIANGLES, 0, n);
  }

  // ---- a frame ----
  begin(view, cam, sunAt, sunR, dim) {
    const gl = this.gl; this.frame = (this.frame ?? 0) + 1; this.waiting = false;
    if (this.cloudsAt < 0 || this.t - this.cloudsAt > 0.2) { this.cloudsAt = this.t; this.#into(this.clouds, 768, 128, this.p.clouds, { n: 128, t: this.t }); }
    const L = this.#lens(view, cam);
    gl.viewport(view.x, view.y, view.W, view.H); gl.disable(gl.BLEND); gl.disable(gl.DEPTH_TEST); gl.disable(gl.SCISSOR_TEST);
    this.#bind(0, this.sky, gl.TEXTURE_CUBE_MAP); this.#use(this.p.sky, { sky: 0, ax: L.ax, ay: L.ay, az: L.az, dim });
    gl.bindVertexArray(this.none); gl.drawArrays(gl.TRIANGLES, 0, 3); gl.bindTexture(gl.TEXTURE_CUBE_MAP, null);
    gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE);
    this.#use(this.p.star, { ax: cam.R, ay: cam.U, az: cam.F, lens: L.lens, px: Math.max(1, view.H / 760), t: this.t });
    gl.bindVertexArray(this.stars.vao); gl.drawArrays(gl.POINTS, 0, this.stars.n);
    this.#sunBall(view, cam, sunAt, sunR);
  }
  /** points: xyz from the camera and strength, for one connected line */
  path(view, cam, points, col) {
    const gl = this.gl, L = this.#lens(view, cam); this.#fill(this.line, points, points.length / 4);
    this.#use(this.p.line, { ax: cam.R, ay: cam.U, az: cam.F, lens: L.lens, col });
    gl.viewport(view.x, view.y, view.W, view.H); gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE); gl.bindVertexArray(this.line.vao); gl.drawArrays(gl.LINE_STRIP, 0, this.line.n);
  }
}
