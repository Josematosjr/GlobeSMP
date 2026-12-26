// The solar system as the game ships it. The backend sends a newer one when the game server has one.
export const DEFAULT = {
  sun: [-0.8, 0, 0.6],
  bodies: [
    { id: 'earth', name: 'Earth', kind: 'planet', parent: null, radius: 50196.2, pos: [0, 0, 0], day_minutes: 20, air: '#7db8f0', tagline: 'Green, generous and familiar.' },
    { id: 'meridian', name: 'Meridian Station', kind: 'station', parent: null, radius: 128, pos: [-18000, 9000, 66500], day_minutes: 0, tagline: 'Neutral ground between worlds.' },
    { id: 'luna', name: 'Luna', kind: 'moon', parent: 'earth', radius: 12549, pos: [150000, 24000, 170000], day_minutes: 40, tagline: 'Silent, grey, full of fuel.' },
    { id: 'oruna', name: 'Oruna', kind: 'planet', parent: null, radius: 50196.2, pos: [-700000, 60000, 1250000], day_minutes: 28, air: '#58c4c0', tagline: 'Amber plains under two moons.' },
    { id: 'ashka', name: 'Ashka', kind: 'moon', parent: 'oruna', radius: 12549, pos: [-560000, 75000, 1120000], day_minutes: 14, tagline: 'The burning moon.' },
    { id: 'mirel', name: 'Mirel', kind: 'moon', parent: 'oruna', radius: 8474.7, pos: [-860000, 20000, 1090000], day_minutes: 32, tagline: 'The frozen moon.' },
    { id: 'aeris', name: 'Aeris', kind: 'planet', parent: null, radius: 26076, pos: [620000, 140000, 760000], day_minutes: 24, air: '#a9b4ee', tagline: 'A land above the clouds, another below.' },
  ],
};
const TAGLINES = Object.fromEntries(DEFAULT.bodies.map((b) => [b.id, b.tagline]));
/** How a world's ground is dressed when seen from space. */
export const LOOKS = { luna: 1, ashka: 2, mirel: 3 };
/** Worlds whose picture comes with the launcher. */
export const BUNDLED = ['earth', 'oruna', 'luna', 'ashka', 'mirel', 'aeris'];

const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);

/** Adds what the scene needs: who belongs to whom, and where the middle of everything is. */
export function arrange(raw) {
  const bodies = raw.bodies.map((b) => ({ ...b, tagline: b.tagline ?? TAGLINES[b.id] ?? '', look: b.kind === 'moon' ? LOOKS[b.id] ?? 1 : 0, children: [] }));
  const byId = new Map(bodies.map((b) => [b.id, b]));
  const planets = bodies.filter((b) => b.kind === 'planet');
  for (const b of bodies) if (b.kind !== 'planet') {
    const p = byId.get(b.parent) ?? planets.toSorted((x, y) => dist(x.pos, b.pos) - dist(y.pos, b.pos))[0];
    b.home = p?.id ?? null; p?.children.push(b);
  }
  for (const p of planets) p.children.sort((x, y) => (x.kind === 'station') - (y.kind === 'station'));
  const s = raw.sun, l = Math.hypot(...s), mid = [0, 1, 2].map((i) => planets.reduce((t, p) => t + p.pos[i], 0) / (planets.length || 1));
  const reach = Math.max(4e5, ...bodies.map((b) => dist(b.pos, mid) + b.radius));
  const sun = s.map((v) => v / l);
  return { bodies, byId, planets, mid, reach, sun, sunPos: mid.map((v, i) => v + sun[i] * reach * 1.7), sunRadius: reach * 0.3 };
}
