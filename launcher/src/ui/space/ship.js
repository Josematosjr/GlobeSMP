// The ship a player left the game in: where it is now, and the best place to look at it from.
const TAU = Math.PI * 2;
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const unit = (a) => { const l = Math.hypot(...a) || 1; return a.map((v) => v / l); };
const add = (...v) => [0, 1, 2].map((i) => v.reduce((t, x) => t + x[i], 0));
const mul = (a, k) => a.map((v) => v * k);
export const SHIPS = ['ship_wren', 'ship_heron', 'ship_pelican', 'taxi_cab', 'taxi_liner', 'post_courier', 'post_freighter', 'medic_ambulance', 'repair_tug', 'survey_scout'];

/** The ship's own axes (right, up, back) in space. */
export function axes([x, y, z, w]) {
  const l = Math.hypot(x, y, z, w) || 1; x /= l; y /= l; z /= l; w /= l;
  return [[1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w)], [2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w)], [2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y)]];
}
/** Around the poles, the way the worlds turn. */
const spun = (v, s) => { const c = Math.cos(s), n = Math.sin(s); return [v[0] * c + v[2] * n, v[1], -v[0] * n + v[2] * c]; };

/** Where the ship is: `ship` as the backend reports it, b the closest world, spin how far that has turned. */
export function whereIs(ship, b, spin) {
  const turn = ship.frame === 'world' ? spin : 0, m = axes(ship.q).map((a) => spun(a, turn));
  let off = spun(ship.pos, turn);
  // Close to the ground the picture of a world is much coarser than the game's, so the view stays a little above it.
  const least = b.radius * (b.kind === 'station' ? 1.9 : 1.045), d = Math.hypot(...off);
  if (d < least) off = d > 1 ? mul(off, least / d) : [0, least, 0];
  return { m, off, pos: add(b.pos, off) };
}
/** Blocks above the ground, or from the station's hull. */
export const height = (ship, b) => Math.max(0, Math.round(Math.hypot(...ship.pos) - b.radius));

/** The way from the ship to an eye that is a round from the nose and e above the wings, and the view's turn that keeps the ship level. */
export function look(m, a, e) {
  const c = Math.cos(e), dir = add(mul(m[0], Math.sin(a) * c), mul(m[1], Math.sin(e)), mul(m[2], -Math.cos(a) * c));
  const F = mul(dir, -1), R = unit(cross(F, m[1])), U = cross(R, F);
  const az = Math.atan2(-dir[2], dir[0]), el = Math.asin(Math.max(-1, Math.min(1, dir[1])));
  const R0 = [-Math.sin(az), 0, -Math.cos(az)], U0 = [-Math.sin(el) * Math.cos(az), Math.cos(el), Math.sin(el) * Math.sin(az)];
  return { dir, F, R, U, az, el, roll: Math.atan2(dot(R, U0), dot(R, R0)) };
}
/** The angle with the ship lit, its world in the picture beside it, and its nose towards us. */
export function bestLook(at, b, sun, tan, asp, ox, size) {
  let best = -1e9, out = [0.8, 0.18];
  for (let i = 0; i < 48; i++) for (const e of [-0.22, -0.08, 0.08, 0.2, 0.34, 0.5]) {
    const a = (i / 48) * TAU, v = look(at.m, a, e), lit = dot(v.dir, sun), front = Math.cos(a), side = Math.abs(Math.sin(a));
    let score = -Math.abs(lit - 0.45) * 2.2 - (lit < 0 ? 1.5 : 0) + front * 0.35 + side * 0.5 - Math.abs(e - 0.16) * 0.8;
    const to = mul(at.off, -1), D = Math.hypot(...to), R = b.radius; let seen = 0, day = 0, n = 0;
    for (let y = -0.9; y <= 0.91; y += 0.3) for (let x = -0.95; x <= 0.96; x += 0.19) {
      const d = unit(add(v.F, mul(v.R, (x - ox) * tan * asp), mul(v.U, y * tan))), k = dot(d, to), q = k * k - (D * D - R * R); n++;
      if (k <= 0 || q < 0) continue;
      const p = unit(add(mul(d, k - Math.sqrt(q)), mul(to, -1))), clear = (Math.hypot((x - ox) * asp, y) > size ? 1 : 0.6) * (x < -0.35 ? 0.25 : 1); // the words are on the left
      seen++; day += dot(p, sun) > 0.05 ? clear : clear * 0.75; // on the night side a dark world still says where the ship is
    }
    score += Math.min(0.3, day / n) * 9 - Math.max(0, seen / n - 0.6) * 4;
    const z = dot(to, v.F); // a world too small to fill the picture belongs in clear sky
    if (z > 0 && R / D < 0.25) { const x = dot(to, v.R) / z / tan / asp + ox, y = dot(to, v.U) / z / tan; score += Math.max(0, 1 - Math.hypot((x + 0.05) / 0.6, (y - 0.3) / 0.8)) * 4 - (Math.hypot((x - ox) * asp, y) < size + 0.08 ? 1.5 : 0); }
    if (score > best) { best = score; out = [a, e]; }
  }
  return out;
}
