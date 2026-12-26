// Every world is a ball cut into square cells, the way the game's art draws planets from space.
// Cells sit on a cube wrapped around the ball: their edges are flat planes through its centre,
// so a ray can be walked from cell to cell exactly, and ground steps and clouds are real shapes.
const CUBE = `
const float QP = 0.785398163;
int faceOf(vec3 p) { vec3 a = abs(p); return a.x >= a.y && a.x >= a.z ? (p.x > 0. ? 0 : 1) : a.y >= a.z ? (p.y > 0. ? 2 : 3) : (p.z > 0. ? 4 : 5); }
vec3 toFace(vec3 p, int f) { return f < 2 ? vec3(p.yz, p.x) : f < 4 ? vec3(p.zx, p.y) : p.xyz; }
vec3 fromFace(vec3 q, int f) { return f < 2 ? vec3(q.z, q.xy) : f < 4 ? vec3(q.y, q.z, q.x) : q; }
float sideOf(int f) { return (f & 1) == 0 ? 1. : -1.; }
vec3 cellDir(ivec2 px, float n) {
  int f = px.x / int(n);
  vec2 uv = tan(((vec2(px.x - f * int(n), px.y) + .5) / n * 2. - 1.) * QP);
  return normalize(fromFace(vec3(uv, sideOf(f)), f));
}`;
const NOISE = `
float hash(vec3 p) { p = fract(p * .3183099 + vec3(.71, .113, .419)); p *= 17.; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
  vec3 i = floor(x), f = fract(x); f = f * f * (3. - 2. * f);
  return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float s = 0., a = .5; for (int i = 0; i < 5; i++) { s += a * noise(p); p = p * 2.03 + 11.7; a *= .5; } return s; }`;
const HEAD = `#version 300 es
precision highp float; precision highp int; precision highp sampler2DArray;`;

export const FULL = `${HEAD}
out vec2 v; void main() { v = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 4. - 1.; gl_Position = vec4(v, 0, 1); }`;

/** Turns a wrap-around map (colour, height in alpha) into cells: colour, and how many steps high. */
export const CELLS = `${HEAD}${CUBE}${NOISE}
uniform sampler2D map; uniform float n, sea; uniform int look; uniform bool plain; out vec4 o;
float craters(vec3 p, float fr) {
  vec3 q = p * fr, b = floor(q); float h = 0.;
  for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) for (int z = -1; z < 2; z++) {
    vec3 c = b + vec3(x, y, z); float r = hash(c + 3.7);
    if (r < .45) continue;
    vec3 at = c + .2 + .6 * vec3(hash(c), hash(c + 19.1), hash(c + 47.3));
    float d = length(normalize(at) * fr - q) / (.25 + .45 * hash(c + 71.9));
    h += d < 1. ? (d * d - 1.) * .9 + .35 * smoothstep(.6, 1., d) : .35 * smoothstep(1.5, 1., d);
  }
  return h;
}
void main() {
  vec3 p = cellDir(ivec2(gl_FragCoord.xy), n);
  vec2 uv = vec2(atan(-p.z, p.x) / 6.28318531, .5 - asin(p.y) / 3.14159265);
  vec4 c = textureLod(map, uv, max(0., log2(float(textureSize(map, 0).x) / (4. * n))));
  if (look == 9) { o = vec4(min(c.rgb * 2., 1.), 1.); return; } // lights: small ones must not average away
  float h = plain ? (c.b > c.r * 1.7 && c.b > c.g * 1.12 ? 0. : sea + 5.) : c.a * 255., lv;
  if (look == 0) lv = h <= sea + .5 ? 0. : 1. + min(6., floor((h - sea) / 20.));
  else if (look == 4) lv = plain ? 1. : clamp(floor((h - 40.) / 18.), 0., 7.); // the game's own picture of a moon
  else {
    float k = craters(p, 3.1) + .6 * craters(p, 7.3) + .35 * craters(p, 15.), m = fbm(p * 1.7 + 4.);
    lv = 3. + k * 2.2 + (m - .5) * 3.;
    if (look == 1) c.rgb = c.rgb * mix(.62, 1.12, smoothstep(.38, .6, m)) * (1. + clamp(k, -.6, .4) * .3);
    if (look == 2) {
      float r = abs(fbm(p * 3.2 + 9.) - .48) + .35 * abs(fbm(p * 8. + 2.) - .48);
      c.rgb = c.rgb * vec3(1.15, .92, .85) * (1. + (m - .5) * .9);
      if (r < .032) { lv = 0.; c.rgb = mix(vec3(1., .62, .16), vec3(.93, .27, .05), smoothstep(.0, .032, r)); }
      else if (r < .05) c.rgb = mix(c.rgb, vec3(.42, .1, .05), .7);
    }
    if (look == 3) {
      float r = abs(fbm(p * 3.6 + 21.) - .47);
      c.rgb = mix(vec3(.5, .72, .93), vec3(.93, .97, 1.), smoothstep(.36, .62, m + (c.r - .6) * .5));
      if (r < .022) { lv = min(lv, 1.); c.rgb = vec3(.2, .46, .78); }
    }
    lv = clamp(floor(lv + .5), 0., 7.);
  }
  o = vec4(c.rgb, lv / 8.);
}`;

export const CLOUDS = `${HEAD}${CUBE}${NOISE}
uniform float n, t; out vec4 o;
void main() {
  vec3 p = cellDir(ivec2(gl_FragCoord.xy), n);
  vec3 q = p * vec3(3.1, 4.4, 3.1) + vec3(t * .012, 0, t * .009);
  float w = fbm(q + 1.6 * vec3(fbm(q + 3.1), fbm(q + 8.7), fbm(q + 5.3)) - .8);
  o = vec4(smoothstep(.62, .92, w + .09 * noise(p * 21.) + .05 * noise(p * 47.)));
}`;

export const WORLD = `${HEAD}${CUBE}${NOISE}
uniform sampler2D cells, coarse, clouds, glow; uniform bool glows;
uniform float n, blend, stepH, cloudAmt, fog, fill, rough, glowK, lava, wild; uniform bool far;
uniform vec3 eye, ax, ay, az, sun, air; uniform float gap; // gap = |eye|^2 - 1, worked out in doubles
in vec2 v; out vec4 o;
vec4 cell(int f, ivec2 c) {
  c = clamp(c, ivec2(0), ivec2(n) - 1);
  vec4 a = texelFetch(cells, ivec2(f * int(n) + c.x, c.y), 0), b = texelFetch(coarse, ivec2(f * int(n) / 2 + c.x / 2, c.y / 2), 0);
  b.a *= 2.; return mix(b, a, blend);
}
// Fewer clouds, not thinner ones, when they should make way.
float cloud(int f, vec2 c) { float k = texelFetch(clouds, ivec2(f * 128, 0) + clamp(ivec2((c + .5) / n * 128.), ivec2(0), ivec2(127)), 0).r; return ceil(max(0., k - 1. + cloudAmt) / max(cloudAmt, .01) * 4. - .15) / 4.; }
vec2 at(vec3 q) { return (atan(q.xy / abs(q.z)) / QP + 1.) * .5 * n; }
void main() {
  vec3 d = normalize(az + ax * v.x + ay * v.y);
  float b = dot(eye, d), hi = 1. + stepH * mix(14., 7., blend), cs = 1.5708 / n * (2. - blend), cb = 1. + clamp(cs * .8, .003, .012), ct = cb + clamp(cs, .004, .014);
  if (cloudAmt > 0.) hi = max(hi, ct + .001);
  // light in the air around the ball
  float near2 = dot(eye, eye) - b * b; vec3 pc = eye - d * b; float nr = length(pc);
  vec3 halo = vec3(0); 
  if (glowK > 0.) { // looking away from the ball, the air thins out from where the eye is
    if (b > 0.) { pc = eye; nr = length(eye); }
    float x = max(nr - 1., 0.), up = max(b, 0.) / nr, lit = smoothstep(-.35, .45, dot(pc / nr, sun));
    halo = air * (exp(-x / .016) * .85 + exp(-x / .055) * .42 + exp(-x / .16) * .1) * (lit * .97 + .03) * glowK * pow(1. - up, 3.);
  }
  float ch = gap + 1. - hi * hi, disc = b * b - ch;
  if (disc < 0. || b > 0.) { o = vec4(halo, 0); return; }
  float sq = sqrt(disc), t0 = max(0., ch / (-b + sq)), t1 = -b + sq;
  vec3 e = eye + d * t0; float be = dot(e, d), ee = dot(e, e); t1 -= t0;
  float t = 0., eps = .006 / n, hit = -1., kind = 0.; vec3 nn = vec3(0); int f = 0; ivec2 c = ivec2(0); vec4 g = vec4(0);
  if (far) {
    float s = be * be - ee + 1.;
    if (s > 0.) { hit = -be - sqrt(s); vec3 p = e + d * hit; f = faceOf(p); c = ivec2(at(toFace(p, f))); g = cell(f, c); nn = normalize(p); if (cloudAmt > 0. && cloud(f, vec2(c)) > .3) kind = 2.; }
  } else {
    vec3 wall = vec3(0);
    for (int i = 0; i < 80; i++) {
      if (t >= t1) break;
      vec3 p = e + d * (t + eps); f = faceOf(p);
      vec3 q = toFace(p, f), qo = toFace(e, f), qd = toFace(d, f); float s = sideOf(f);
      vec2 cf = clamp(floor(at(q)), vec2(0), vec2(n - 1.)); c = ivec2(cf);
      vec2 k0 = tan((cf / n * 2. - 1.) * QP), k1 = tan(((cf + 1.) / n * 2. - 1.) * QP);
      vec2 a0 = (k0 * s * qo.z - qo.xy) / (qd.xy - k0 * s * qd.z), a1 = (k1 * s * qo.z - qo.xy) / (qd.xy - k1 * s * qd.z);
      a0 = mix(a0, vec2(1e9), lessThanEqual(a0, vec2(t + eps))); a1 = mix(a1, vec2(1e9), lessThanEqual(a1, vec2(t + eps)));
      vec2 m = min(a0, a1); float nx = min(m.x, m.y);
      g = cell(f, c); float r = length(p), h = 1. + g.a * 8. * stepH;
      if (cloudAmt > 0.) {
        float k = cloud(f, cf);
        if (k > .02) {
          float top = cb + (ct - cb) * k, x = be * be - ee + top * top;
          if (r < top && r > cb && i > 0) { hit = t; nn = wall; kind = 3.; break; }
          if (x > 0.) { x = -be - sqrt(x); if (x >= t && x <= nx) { hit = x; nn = normalize(e + d * x); kind = 2.; break; } }
        }
      }
      if (r < h && i > 0) { hit = t; nn = wall; kind = 1.; break; }
      float x = be * be - ee + h * h;
      if (x > 0.) { x = -be - sqrt(x); if (x >= t && x <= nx) { hit = x; nn = normalize(e + d * x); break; } }
      vec3 wq = m.x < m.y ? vec3(1, 0, -s * (a0.x < a1.x ? k0.x : k1.x)) : vec3(0, 1, -s * (a0.y < a1.y ? k0.y : k1.y));
      wall = fromFace(normalize(wq), f); if (dot(wall, d) > 0.) wall = -wall;
      t = nx;
    }
  }
  if (hit < 0.) { float s = be * be - ee + 1.; if (s < 0.) { o = vec4(halo, 0); return; } hit = -be - sqrt(s); vec3 p = e + d * hit; nn = normalize(p); f = faceOf(p); c = ivec2(at(toFace(p, f))); g = cell(f, c); }
  vec3 p = e + d * hit, up = normalize(p); vec3 q = toFace(p + d * eps * (kind == 1. || kind == 3. ? 1. : 0.), f); vec2 fr = fract(at(q));
  float sn = dot(up, sun), day = smoothstep(-.1, .32, sn), id = hash(vec3(c, f) + .5);
  vec3 col, side = sun - up * sn;
  float wallK = kind == 1. || kind == 3. ? .5 + .5 * clamp(dot(nn, sun) * 1.4 + .15, 0., 1.) : 1.;
  bool water = lava < .5 && g.a < .01 && rough > .5 && kind == 0.;
  if (kind >= 2.) col = vec3(.93, .95, 1.) * (.94 + .06 * id) * (kind == 3. ? .82 : 1.);
  else {
    col = g.rgb * g.rgb * (.8 + .4 * id * (water ? .5 : 1.)) * (water ? .8 : 1.15);
    if (!far && kind == 0.) { // corners collect shade, ledges catch light
      vec4 hs = vec4(cell(f, c - ivec2(1, 0)).a, cell(f, c + ivec2(1, 0)).a, cell(f, c - ivec2(0, 1)).a, cell(f, c + ivec2(0, 1)).a) - g.a;
      vec4 ed = vec4(fr.x, 1. - fr.x, fr.y, 1. - fr.y);
      vec4 sh = smoothstep(.45, 0., ed) * step(.05, hs), li = smoothstep(.14, .02, ed) * step(.05, -hs);
      col *= 1. - .55 * max(max(sh.x, sh.y), max(sh.z, sh.w)); col *= 1. + .45 * max(max(li.x, li.y), max(li.z, li.w));
      vec3 sp = up + side * 1.6 / n; int sf = faceOf(sp);
      if (sf == f) { if (cell(f, ivec2(at(toFace(sp, f)))).a > g.a + .05) wallK *= .68; }
    }
    if (cloudAmt > 0.) { vec3 sp = up + side * .02; int sf = faceOf(sp); wallK *= 1. - .4 * min(1., cloud(sf, floor(at(toFace(sp, sf)))) * 1.5); }
  }
  vec3 light = vec3(1., .96, .9) * day * (.22 + .98 * max(sn, 0.)) * wallK;
  if (glowK > 0.) light = mix(light, light * vec3(1.35, .82, .6), smoothstep(.3, .02, sn) * .8);
  vec3 amb = mix(vec3(.018, .024, .05), vec3(.05, .055, .07), glowK) + fill * vec3(.5, .55, .66) * wallK;
  if (kind >= 2.) amb *= .45;
  vec3 lit = col * (light * 1.25 + amb);
  if (water) { // the sun on the sea: a small bright core, and single blocks of water that catch it around that
    vec3 r = reflect(d, up), j = vec3(id, hash(vec3(c.yx, f)), fract(id * 7.)) - .5;
    lit += vec3(1., .88, .66) * (pow(max(dot(r, sun), 0.), 420.) * .55 + pow(max(dot(normalize(r + j * .26), sun), 0.), 500.) * .75) * day;
  }
  if (lava > .5 && kind == 0. && g.r > .8 && g.b < .25) lit = max(lit, g.rgb * g.rgb * (1. + .5 * id) * 1.25);
  if (glows && kind < 2.) { vec3 s = texelFetch(glow, ivec2(f * int(n) + c.x, c.y), 0).rgb; lit += s * s * 1.3 * (1. - .85 * day) * (1. - fog); }
  if (wild > .5 && kind == 0. && !water && g.a < .3) { // towns after dark
    float town = smoothstep(.58, .7, noise(up * 9. + 5.)) * step(.8, id) * (1. - smoothstep(-.12, .06, sn)); 
    lit += vec3(1., .55, .16) * town * .85 * smoothstep(.5, .25, max(abs(fr.x - .5), abs(fr.y - .5)));
  }
  if (fog > 0.) { // ground the player hasn't seen closes up as you come near it
    float s = .5 * noise(up * 60.) + .5 * noise(up * 190.);
    lit = mix(lit, vec3(.007, .015, .046) * (.5 + 1.2 * s) + vec3(.003, .008, .02) * id, fog);
  }
  float rim = 1. - max(dot(up, -d), 0.);
  if (glowK > 0.) lit = mix(lit, air * (.1 + 1.1 * day), clamp(pow(rim, 3.2) * .85 + .015 * day, 0., 1.) * (1. - fog * .8) * glowK);
  lit = lit / (1. + lit * .22);
  o = vec4(pow(lit, vec3(1. / 2.1)), 1);
}`;

export const SUN = `${HEAD}${CUBE}${NOISE}
uniform vec3 eye, ax, ay, az; uniform float t; in vec2 v; out vec4 o;
void main() {
  vec3 d = normalize(az + ax * v.x + ay * v.y); float b = dot(eye, d), n2 = dot(eye, eye) - b * b, r = sqrt(max(n2, 0.));
  if (b > 0.) { o = vec4(0); return; }
  if (r < 1.) {
    vec3 p = eye + d * (-b - sqrt(1. - n2)); int f = faceOf(p);
    vec2 c = floor((atan(toFace(p, f).xy / abs(toFace(p, f).z)) / QP + 1.) * 30.);
    vec3 u = cellDir(ivec2(f * 60, 0) + ivec2(c), 60.);
    float h = fbm(u * 5. + vec3(0, t * .05, 0)) * .75 + .3 * hash(vec3(c, f)) + .12 * sin(t * .7 + 40. * hash(vec3(c.yx, f)));
    float lim = pow(1. - sqrt(1. - n2), 2.);
    vec3 col = mix(vec3(.72, .16, .015), vec3(1., .47, .06), smoothstep(.3, .62, h));
    col = mix(col, vec3(1., .84, .38), smoothstep(.58, .85, h + lim * .25));
    o = vec4(col * 1.12, 1); return;
  }
  vec3 pc = normalize(eye - d * b); float x = r - 1., fl = .75 + .5 * fbm(pc * 6. + vec3(0, t * .06, 0));
  vec3 g = vec3(1., .5, .12) * exp(-x / .05) * .9 * fl + vec3(1., .36, .07) * exp(-x / .28) * .42 * fl + vec3(.8, .22, .1) * exp(-x / 1.1) * .13;
  o = vec4(g * smoothstep(5., 2.5, r), 0);
}`;

export const NEBULA = `${HEAD}${NOISE}
uniform vec3 ax, ay, az; in vec2 v; out vec4 o;
void main() {
  vec3 d = normalize(az + ax * v.x + ay * v.y);
  float band = dot(d, normalize(vec3(.42, .78, .3))), w = fbm(d * 2.2 + 3.), k = exp(-pow(band + (w - .5) * .55, 2.) / .035);
  float dust = fbm(d * 5.5 + 7.), fine = fbm(d * 17. + 1.);
  vec3 c = mix(vec3(.018, .021, .055), vec3(.043, .034, .112), smoothstep(.2, .8, w));
  c += vec3(.15, .05, .27) * k * smoothstep(.3, .7, dust) * 1.15;
  c += vec3(.62, .25, .82) * k * pow(smoothstep(.4, .72, dust * .6 + fine * .45), 2.5) * .8;
  c += vec3(.03, .1, .26) * smoothstep(.42, .7, fbm(d * 1.6 + 31.)) * .45;
  c *= 1. - .5 * k * smoothstep(.5, .7, fbm(d * 8. + 41.));
  vec3 s = floor(d * 330.); float h = hash(s); // far stars, thicker along the band
  c += step(.9984 - .0035 * k, h) * vec3(.8, .85, 1.) * (.15 + .6 * fract(h * 7919.)) ;
  o = vec4(c + (hash(vec3(gl_FragCoord.xy, 1.)) - .5) / 255., 1);
}`;
export const SKY = `${HEAD}
uniform samplerCube sky; uniform vec3 ax, ay, az; uniform float dim; in vec2 v; out vec4 o;
void main() { vec3 c = texture(sky, az + ax * v.x + ay * v.y).rgb; o = vec4(c * dim + (fract(sin(dot(gl_FragCoord.xy, vec2(12.99, 78.23))) * 43758.5) - .5) / 255., 1); }`;

export const STAR_V = `${HEAD}
layout(location=0) in vec4 a; layout(location=1) in vec3 c; uniform vec3 ax, ay, az; uniform vec4 lens; uniform float px, t; out vec3 k;
void main() {
  float z = dot(a.xyz, az); gl_Position = z <= 0. ? vec4(2, 2, 2, 1) : vec4(dot(a.xyz, ax) / z * lens.x + lens.z, dot(a.xyz, ay) / z * lens.y + lens.w, 0, 1);
  gl_PointSize = max(1., floor(a.w * px)); k = c * (.82 + .18 * sin(t * (.4 + a.w * .5) + a.x * 90.));
}`;
export const STAR_F = `${HEAD}
in vec3 k; out vec4 o;
void main() { vec2 q = abs(gl_PointCoord - .5); o = vec4(k * (max(q.x, q.y) < .22 ? 1.5 : max(0., .55 - 3.2 * min(q.x, q.y)) * smoothstep(.5, .2, max(q.x, q.y))), 0); }`;

const PROJECT = `
vec4 project(vec3 p) { return vec4(dot(p, ax) * lens.x + lens.z * dot(p, az), dot(p, ay) * lens.y + lens.w * dot(p, az), 0., dot(p, az)); }`;
export const LINE_V = `${HEAD}
layout(location=0) in vec4 a; uniform vec3 ax, ay, az; uniform vec4 lens; out float k; ${PROJECT}
void main() { gl_Position = project(a.xyz); k = a.w; }`;
export const LINE_F = `${HEAD}
in float k; uniform vec4 col; out vec4 o; void main() { o = col * k; }`;

/** Ground the player has seen: one flat, slightly tilted sheet per 512 blocks. */
export const LAND_V = `${HEAD}
layout(location=0) in vec3 a; layout(location=1) in vec3 uv; layout(location=2) in vec4 c; uniform vec3 ax, ay, az; uniform vec4 lens; out vec3 w; out vec4 k; ${PROJECT}
void main() { gl_Position = project(a); w = uv; k = c; }`;
export const LAND_F = `${HEAD}
uniform sampler2DArray land; uniform float alpha; in vec3 w; in vec4 k; out vec4 o;
void main() { vec4 c = w.z < 0. ? vec4(k.rgb, 1.) : texture(land, w); c.rgb *= w.z < 0. ? 1. : k.a; o = vec4(c.rgb * alpha, c.a * alpha); if (w.z < 0.) o *= k.a; }`;

export const BOX_V = `${HEAD}
layout(location=0) in vec3 a; layout(location=1) in vec3 nrm; layout(location=2) in vec4 c; uniform vec3 at, ax, ay, az, sun; uniform float size; uniform vec4 lens; out vec3 k; ${PROJECT}
void main() {
  vec3 r = at + a * size; gl_Position = project(r);
  float z = dot(r, az), m = dot(at, az); gl_Position.z = clamp((z - m) / (size * 4.), -1., 1.) * gl_Position.w;
  k = c.a > .5 ? c.rgb * 1.5 : c.rgb * (vec3(.09, .1, .16) + vec3(1.15, 1.05, .95) * max(dot(nrm, sun), 0.) + vec3(.05, .09, .18) * max(-nrm.y, 0.) + .06 * nrm.y);
}`;
export const BOX_F = `${HEAD}
in vec3 k; out vec4 o; void main() { o = vec4(pow(k, vec3(1. / 2.1)), 1); }`;

/** A player's ship: the game's own model, painted plates, dark glass and lamps. */
export const SHIP_V = `${HEAD}
layout(location=0) in vec3 a; layout(location=1) in vec3 nrm; layout(location=2) in float kind; layout(location=3) in vec3 col;
uniform vec3 at, m0, m1, m2, ax, ay, az; uniform float size; uniform vec4 lens; out vec3 p, n, c; out vec2 uv; flat out float k; ${PROJECT}
void main() {
  vec3 l = a * (32767. / 2000.), q = abs(nrm); p = at + m0 * l.x + m1 * l.y + m2 * l.z; n = m0 * nrm.x + m1 * nrm.y + m2 * nrm.z;
  uv = (q.x > q.y && q.x > q.z ? l.zy : q.y > q.z ? l.xz : l.xy) * .25; k = kind; c = pow(col, vec3(2.2));
  gl_Position = project(p); gl_Position.z = clamp((dot(p, az) - dot(at, az)) / size, -1., 1.) * gl_Position.w;
}`;
export const SHIP_F = `${HEAD}
uniform sampler2D plates; uniform vec3 sun, world, shine; uniform float day; in vec3 p, n, c; in vec2 uv; flat in float k; out vec4 o;
void main() {
  vec3 N = normalize(n), V = -normalize(p), H = normalize(V + sun), l; float d = max(dot(N, sun), 0.) * day;
  vec3 fill = vec3(.05, .06, .095) + shine * max(dot(N, world) * .5 + .5, 0.) + vec3(.05, .07, .13) * pow(1. - max(dot(N, V), 0.), 3.);
  if (k > .75) { vec3 b = c * pow(texture(plates, uv).rgb, vec3(2.2)); l = b * (fill * 1.5 + vec3(2.5, 2.35, 2.15) * d) + vec3(1., .95, .85) * pow(max(dot(N, H), 0.), 28.) * .16 * step(.001, d); }
  else if (k > .25) { vec3 R = reflect(-V, N); l = c * (fill + 1.1 * d) + vec3(.01, .04, .07) + shine * 1.6 * smoothstep(-.2, .9, dot(R, world)) + vec3(.1, .16, .3) * smoothstep(.2, 1., R.y) * .5 + vec3(1.6, 1.5, 1.3) * pow(max(dot(N, H), 0.), 220.); }
  else l = c * 1.35;
  l = l / (1. + .28 * l) * 1.12; o = vec4(pow(l, vec3(1. / 2.2)), 1);
}`;
/** Its engine flames, as in the game. */
export const FLAME_V = `${HEAD}
layout(location=0) in vec3 a; layout(location=1) in vec3 nrm; layout(location=2) in vec2 e;
uniform vec3 at, m0, m1, m2, ax, ay, az; uniform float size, len; uniform vec4 lens; out vec3 p, n; out float l; ${PROJECT}
void main() {
  vec3 v = a + vec3(0, 0, e.x * e.y * len); p = at + m0 * v.x + m1 * v.y + m2 * v.z; n = m0 * nrm.x + m1 * nrm.y + m2 * nrm.z; l = e.x;
  gl_Position = project(p); gl_Position.z = clamp((dot(p, az) - dot(at, az)) / size, -1., 1.) * gl_Position.w;
}`;
export const FLAME_F = `${HEAD}
uniform float t, power; in vec3 p, n; in float l; out vec4 o;
void main() {
  float side = pow(clamp(abs(dot(normalize(n), normalize(p))), 0., 1.), 2.2), k = side * pow(1. - l, 1.9) * smoothstep(0., .02, l) * (.9 + .1 * sin(l * 46. - t * 60.)) * power;
  vec3 c = mix(vec3(.06, .28, 1.), vec3(.6, .88, 1.), pow(side, 1.5) * pow(1. - l, 3.)) * k * 1.5; o = vec4(pow(c, vec3(1. / 1.6)), clamp(k * .55, 0., 1.));
}`;
export const PASTE = `${HEAD}
uniform sampler2D pic; uniform float alpha; out vec4 o; void main() { o = texelFetch(pic, ivec2(gl_FragCoord.xy), 0) * alpha; }`;
