// Hidden places: rare natural ones that no map shows, scattered over every world by chance. planets.json lists them under
// "hidden": which kind, how often, in which landscapes and of which blocks. A place here has two parts: `secret_ground` shapes
// the surface (part of Generator::sculpt), `secret_blocks` builds what stands on it or lies below. Both only look at the
// record, so every column makes its own share of the same thing.
// To add one: FeatKind in worldgen.h, WONDERS in data.gd, a case in both functions, then "hidden" in build_data.py.
#pragma once

namespace globe {

// Sixteen ways round, for steps and roots.
static const float ROUND[16][2] = { { 1, 0 }, { 0.924f, 0.383f }, { 0.707f, 0.707f }, { 0.383f, 0.924f }, { 0, 1 }, { -0.383f, 0.924f }, { -0.707f, 0.707f }, { -0.924f, 0.383f },
	{ -1, 0 }, { -0.924f, -0.383f }, { -0.707f, -0.707f }, { -0.383f, -0.924f }, { 0, -1 }, { 0.383f, -0.924f }, { 0.707f, -0.707f }, { 0.924f, -0.383f } };

// How far round a spot lies, 0 to 1, without any angle functions: all machines must agree.
inline float turn_of(float dx, float dz) {
	float s = std::fabs(dx) + std::fabs(dz);
	if (s <= 0) return 0;
	float q = dz / s;
	q = dx < 0 ? 2.0f - q : (dz < 0 ? 4.0f + q : q);
	float part = std::floor(std::min(q, 3.999f)), u = q - part - 0.5f; // evens out how fast it grows, so that paths are equally steep all the way
	return (part + 0.5f + u * (1.273f - 1.092f * u * u)) * 0.25f;
}

inline float secret_reach(const Feat &f) {
	switch (f.kind) {
		case F_GIANT: return f.r * 1.4f + 4;
		case F_GARDEN: case F_HEART: case F_MINE: case F_POOL: case F_CITY: return f.r + 120; // the tunnel out
		default: return f.r * 1.9f + 14;
	}
}

inline void secret_ground(const Generator &g, const Feat &f, float dx, float dz, float d, double fx, double fz, float &h, Surface &s) {
	const float n8 = g.n2(fx, fz, 8, 131), base = std::floor(f.base) + 0.5f;
	switch (f.kind) {
		case F_GIANT: { // level ground for the roots, and no other trees in its shade
			if (d > 1.1f) return;
			h = lerpf(h, base, 1 - smooth(0.35f, 0.8f, d));
			if (d < 0.75f) s.clear = true;
			if (d < 0.5f) s.solid = true;
			s.crown = d < 0.9f ? uint8_t(f.H * (1 - d * d * 0.5f)) : 0; // seen from far away
		} break;
		case F_SINK: { // a round shaft with a path winding down its wall. Under the sea it is a blue hole.
			if (d > 1.9f) return;
			const bool sea = g.has_liquid && f.base < SEA;
			d += n8 * 0.025f;
			s.solid = true;
			if (d > 1) { // a lip, so nobody walks into it unwarned
				if (d < 1.9f) { h = lerpf(base + (d < 1.12f ? 0 : 1), h, smooth(1.12f, 1.9f, d)); s.clear = d < 1.35f; if (f.a && d < 1.22f + n8 * 0.2f) s.paint = f.a; }
				return;
			}
			s.clear = true;
			const float low = base - f.H;
			if (d > 0.66f) h = base - f.H * std::min(1.0f, turn_of(dx, dz) * 1.04f); // the path
			else { h = low - 2 - 6 * (1 - d / 0.66f); s.plants = false; }
			if (f.a) s.paint = f.a;
			if (f.b && !sea && d <= 0.66f) { s.wet = int16_t(low - 1); s.fluid = f.b; }
			if (sea) h = std::max(h, 8.0f);
		} break;
		case F_GARDEN: // a hole in the roof of a hall
			if (d < 1.4f) s.solid = true;
			if (d < 0.6f) s.clear = true;
			break;
		case F_HEART: case F_MINE: case F_POOL: case F_CITY:
			if (d < 1.4f) s.solid = true;
			if (d < 0.6f) s.clear = true;
			break;
		case F_BONES: case F_RING:
			if (d > 1.5f) return;
			h = lerpf(h, base, 1 - smooth(0.95f, 1.5f, d));
			if (d < 1.15f) s.clear = true;
			if (f.kind == F_RING && f.b && d < 0.55f + n8 * 0.2f) s.paint = f.b;
			break;
		case F_STAR: { // it came in low from one side, and ploughed the ground before it stopped
			float u = dx * f.ux + dz * f.uz, w = dx * f.uz - dz * f.ux, q = d;
			if (u < 0) { float a = u / 2.6f; q = std::sqrt(a * a + w * w * (1 + (-u / f.r) * 0.9f)) / f.r; }
			q += n8 * 0.05f;
			if (q > 1.5f) return;
			float flat = lerpf(h, base, 1 - smooth(1.0f, 1.5f, q));
			h = q < 1 ? flat + 2.0f * smooth(0.6f, 1.0f, q) - f.H * (1 - smooth(0.35f, 0.95f, q)) : flat + 2.0f * (1 - smooth(1.0f, 1.4f, q));
			if (g.has_liquid) h = std::max(h, SEA + 1.0f);
			s.clear = s.solid = true;
			if (q < 0.9f + n8 * 0.3f) { s.paint = f.b; s.plants = false; }
		} break;
		case F_ARCHES: case F_TOWER: case F_HALL: case F_HOME: case F_WRECK: case F_CRASH: // ruins stand on level ground
			if (d > 1.6f) return;
			h = lerpf(h, base, 1 - smooth(0.95f, 1.6f, d));
			if (d < 1.1f) s.clear = true;
			if (d < 1) s.solid = true;
			if (f.kind == F_CRASH && f.b && std::fabs(dx * f.uz - dz * f.ux) < 4 + n8 * 3 && d < 1) { s.paint = f.b; s.plants = false; } // the furrow it ploughed
			break;
		default: break;
	}
}

struct SecretBrush {
	const Generator &g; std::vector<uint16_t> &b; int ox, oz; // the middle of the place, seen from this column
	bool in(int dx, int y, int dz) const { return ox + dx >= 0 && oz + dz >= 0 && ox + dx < CS && oz + dz < CS && y > 4 && y < WH - 1; }
	uint16_t *at(int dx, int y, int dz) const { return in(dx, y, dz) ? &b[sidx(ox + dx, y, oz + dz)] : nullptr; }
	enum { ALL, AIR, ROCK }; // replace anything, only what is empty, only what is solid
	void put(int dx, int y, int dz, uint16_t id, int what = ALL) const {
		uint16_t *c = at(dx, y, dz);
		if (c && (what == ALL || (what == AIR ? !REG[*c].solid : REG[*c].solid))) *c = id;
	}
	// A round bar from one spot to another that changes its thickness on the way.
	void bar(float ax, float ay, float az, float bx, float by, float bz, float ra, float rb, uint16_t id, int what = ALL) const {
		const float m = std::max(ra, rb) + 1, vx = bx - ax, vy = by - ay, vz = bz - az, len = vx * vx + vy * vy + vz * vz + 0.0001f;
		const int x0 = std::max(-ox, int(std::floor(std::min(ax, bx) - m))), x1 = std::min(CS - 1 - ox, int(std::floor(std::max(ax, bx) + m)));
		const int z0 = std::max(-oz, int(std::floor(std::min(az, bz) - m))), z1 = std::min(CS - 1 - oz, int(std::floor(std::max(az, bz) + m)));
		if (x0 > x1 || z0 > z1) return;
		const int y0 = std::max(5, int(std::floor(std::min(ay, by) - m))), y1 = std::min(WH - 2, int(std::floor(std::max(ay, by) + m)));
		for (int y = y0; y <= y1; y++)
			for (int z = z0; z <= z1; z++)
				for (int x = x0; x <= x1; x++) {
					float k = clampf(((x - ax) * vx + (y - ay) * vy + (z - az) * vz) / len, 0, 1), r = lerpf(ra, rb, k) + 0.25f;
					float ex = x - ax - vx * k, ey = y - ay - vy * k, ez = z - az - vz * k;
					if (ex * ex + ey * ey + ez * ez <= r * r) put(x, y, z, id, what);
				}
	}
	// A cloud of leaves with a flat underside; bites three blocks wide.
	void crown(int cx, int cy, int cz, float rad, int up, int down, uint16_t id, uint32_t salt) const {
		const int q = int(rad) + 1;
		for (int z = std::max(-oz, cz - q); z <= std::min(CS - 1 - oz, cz + q); z++)
			for (int x = std::max(-ox, cx - q); x <= std::min(CS - 1 - ox, cx + q); x++)
				for (int dy = -down; dy <= up; dy++) {
					float k = dy > 0 ? float(dy) / (up + 1) : float(-dy) / (down * 1.6f + 1), rr = rad * std::sqrt(1 - k * k);
					float reach = rr - float(hash3((x + 300) / 3, (cy + dy) / 2, (z + 300) / 3, salt) & 3) * 0.6f + 0.4f, ex = float(x - cx), ez = float(z - cz);
					if (reach > 0 && ex * ex + ez * ez <= reach * reach) put(x, cy + dy, z, id, AIR);
				}
	}
	// The reward, on firm ground and with room above it.
	void chest(int dx, int y, int dz, uint16_t id, uint16_t floor, uint16_t air = 0) const {
		if (!id) return;
		put(dx, y - 1, dz, floor);
		put(dx, y, dz, id);
		put(dx, y + 1, dz, air); put(dx, y + 2, dz, air);
	}
};

// Where the chest of a hidden place stands, from its middle.
inline void secret_chest(const Feat &f, int &x, int &y, int &z) {
	const int base = int(std::floor(f.base + 0.0f));
	x = z = 0; y = base + 1;
	switch (f.kind) {
		case F_GIANT: x = -int(f.ux * 11.4f); z = -int(f.uz * 11.4f); y = base + int(f.H * 0.52f) + 1; break;
		case F_SINK: x = int(f.r * 1.42f); z = -int(f.r * 0.28f); y = base - int(f.H) + 1; break;
		case F_GARDEN: x = -int(f.r * 0.72f * f.ux); z = -int(f.r * 0.72f * f.uz); y = f.y + 1; break;
		case F_HEART: x = -int(f.r * 0.6f * f.ux); z = -int(f.r * 0.6f * f.uz); y = f.y - int(f.r * 0.5f) + 1; break;
		case F_BONES: x = int(f.ux * (f.r * 0.86f)); z = int(f.uz * (f.r * 0.86f)); y = base + 2; break;
		case F_STAR: x = int(f.ux * f.r * 0.5f); z = int(f.uz * f.r * 0.5f); break;
		case F_TOWER: x = -int(f.ux * 1); z = -int(f.uz * 1); y = base + int(f.H * 0.5f) + 1; break;
		case F_HALL: x = -int(f.ux * (f.r - 5)); z = -int(f.uz * (f.r - 5)); y = base + 3; break;
		case F_HOME: x = -int(f.ux * 3); z = -int(f.uz * 3); break;
		case F_ARCHES: y = base + 2; break;
		case F_MINE: x = -int(f.ux * (f.r + 20)); z = -int(f.uz * (f.r + 20)); y = f.y + 1; break;
		case F_POOL: x = -int(f.ux * 3); z = -int(f.uz * 3); y = f.y + 2; break;
		case F_CITY: x = -int(f.ux * f.r * 0.62f); z = -int(f.uz * f.r * 0.62f); y = f.y + 2; break;
		case F_WRECK: x = -int(f.ux * f.r * 0.62f); z = -int(f.uz * f.r * 0.62f); y = base + 1; break;
		case F_CRASH: x = int(f.ux * 2); z = int(f.uz * 2); y = base + 1; break;
		default: break;
	}
}

// ---- ruins: what forgotten peoples built. a walls, b trim or roof, c what still shines, leaves what grows over it.
struct Ruin {
	const SecretBrush &w; const Feat &f; uint32_t salt; int base; uint16_t air;
	// u runs along the place, away from its back; v across it
	void set(int u, int y, int v, uint16_t id, int what = SecretBrush::ALL) const {
		w.put(int(f.ux) * u - int(f.uz) * v, base + y, int(f.uz) * u + int(f.ux) * v, id, what);
	}
	float luck(int u, int y, int v) const { return float(hash3(u + 90, y + 7, v + 90, salt) & 255) / 256.0f; }
	uint16_t wall(int u, int y, int v) const { return f.b && luck((u + 90) >> 1, (y + 8) >> 1, (v + 90) >> 1) < 0.22f ? f.b : f.a; } // patches, not speckles
	// How much of a wall still stands here: whole columns, so nothing hangs in the air.
	int stands(int u, int v, int full, float lost) const { return std::max(1, full - int(full * lost * (0.6f * luck((u + 90) / 3, 1, (v + 90) / 3) + 0.4f * luck(u, 2, v)))); }
	void column(int u, int v, int full, float lost) const { const int n = stands(u, v, full, lost); for (int y = 1; y <= n; y++) set(u, y, v, wall(u, y, v)); }
	void foot(int u0, int u1, int v0, int v1, int top, uint16_t id) const { // a floor, down into the ground
		for (int u = u0; u <= u1; u++) for (int v = v0; v <= v1; v++) for (int y = -2; y <= top; y++) set(u, y, v, id);
	}
	void hang(int u, int y, int v, int n) const { if (f.tree.leaves) for (int i = 0; i < n; i++) set(u, y - i, v, f.tree.leaves, SecretBrush::AIR); }
	void rubble(float r0, float r1, int n) const {
		for (int k = 0; k < n; k++) {
			const float *v = ROUND[int(luck(k, 50, 1) * 16) & 15];
			const float out = lerpf(r0, r1, luck(k, 51, 2));
			const int x = int(v[0] * out), z = int(v[1] * out);
			w.put(x, base + 1, z, wall(k * 5, 1, k * 3), SecretBrush::AIR);
			if (k % 3 == 0) w.put(x + 1, base + 1, z, f.a, SecretBrush::AIR);
		}
	}
};

inline void ruin_blocks(const SecretBrush &w, const Feat &f, uint32_t salt, int base, uint16_t air) {
	const Ruin q{ w, f, salt, base, air };
	switch (f.kind) {
		case F_ARCHES: { // ribs that lean in over a round floor
			const float R = f.r * 0.86f;
			const int fl = int(R * 0.62f), n = f.r > 14 ? 7 : 6;
			for (int z = -fl; z <= fl; z++)
				for (int x = -fl; x <= fl; x++) {
					const float d = std::sqrt(float(x * x + z * z)) / fl;
					if (d > 1 || q.luck(x >> 1, 9, z >> 1) < (d - 0.55f) * 1.2f) continue;
					w.put(x, base, z, d > 0.72f || d < 0.3f ? f.b : f.a);
				}
			for (int k = 0; k < n; k++) {
				const float *v = ROUND[(k * 16 / n + int(salt & 15)) & 15];
				const int stop = q.luck(k, 3, 0) < 0.36f ? 4 + int(q.luck(k, 4, 0) * 3) : 10; // some are broken
				float ax = v[0] * R, ay = base - 2.0f, az = v[1] * R;
				w.bar(ax, ay, az, ax, base + 1.5f, az, 2.2f, 2.0f, f.b);
				for (int i = 1; i <= stop; i++) {
					const float a = i / 10.0f, out = R * (1 + 0.5f * a * (1 - a) - 0.62f * a * a), y = base + f.H * (1 - (1 - a) * (1 - a));
					w.bar(ax, ay, az, v[0] * out, y, v[1] * out, 1.5f - a * 0.7f, 1.45f - a * 0.7f, i % 4 == 0 ? f.b : f.a);
					ax = v[0] * out; ay = y; az = v[1] * out;
				}
				if (stop < 10) w.bar(v[0] * R * 1.0f + v[1] * 3, base + 1.0f, v[1] * R - v[0] * 3, v[0] * R * 0.8f + v[1] * 7, base + 1.0f, v[1] * R * 0.8f - v[0] * 7, 0.9f, 0.7f, f.a, SecretBrush::AIR); // and the end lies beside it
				if (f.c) w.put(int(std::floor(v[0] * (R - 3) + 0.5f)), base, int(std::floor(v[1] * (R - 3) + 0.5f)), f.c);
			}
			for (int z = -2; z <= 2; z++) for (int x = -2; x <= 2; x++) if (std::abs(x) + std::abs(z) < 4) w.put(x, base + 1, z, f.b);
		} break;
		case F_TOWER: { // round, broken on one side, with steps up to what is left of a floor
			const int H = int(f.H), deck = int(f.H * 0.5f);
			const float open = q.luck(1, 1, 1);
			for (int z = -7; z <= 7; z++)
				for (int x = -7; x <= 7; x++) {
					const float d = std::sqrt(float(x * x + z * z));
					if (d > 6.6f) continue;
					for (int y = -3; y <= 0; y++) w.put(x, base + y, z, d > 5.6f ? f.b : f.a);
					if (d > 6.6f || d <= 4.5f) { for (int y = 1; y <= H && d <= 4.5f; y++) w.put(x, base + y, z, 0); continue; }
					if (d > 5.8f) { if (q.luck(x >> 1, 1, z >> 1) > 0.25f) w.put(x, base + 1, z, f.b); continue; } // the plinth
					float t = turn_of(float(x), float(z)) - open; t = std::fabs(t - std::floor(t + 0.5f)) * 2; // 0 on the broken side, 1 across from it
					const int top = std::max(deck + 2, int(H * (0.5f + 0.5f * smooth(0.1f, 0.65f, t)) - q.luck(x >> 1, 2, z >> 1) * 3));
					for (int y = 1; y <= top; y++) w.put(x, base + y, z, y == deck || (y == H - 2 && t > 0.6f) ? f.b : q.wall(x, y, z));
					if (top >= H - 2 && t > 0.6f && ((x + z) & 1)) w.put(x, base + top + 1, z, f.a);
				}
			for (int i = 0; i < deck; i++) { // steps along the wall, two deep
				const float *v = ROUND[(i + 32 - deck + 1 + int(turn_of(-f.ux, -f.uz) * 16) + 6) & 15];
				for (int e = 0; e < 3; e++) w.put(int(std::floor(v[0] * (4.2f - e * 0.9f) + 0.5f)), base + 1 + i, int(std::floor(v[1] * (4.2f - e * 0.9f) + 0.5f)), f.b);
			}
			for (int u = -4; u <= 1; u++) for (int v = -4; v <= 4; v++) if (u * u + v * v < 21 && (u < 1 || q.luck(u, 5, v) > 0.5f)) { // half a floor, on the side away from the door
				q.set(u, deck, v, f.b);
				if (u < 0 || std::abs(v) < 3) for (int y = 1; y < 4; y++) q.set(u, deck + y, v, 0);
			}
			for (int i = std::max(0, deck - 4); i < deck; i++) { // the last steps need room for a head
				const float *v = ROUND[(i + 32 - deck + 1 + int(turn_of(-f.ux, -f.uz) * 16) + 6) & 15];
				for (int e = 0; e < 3; e++) for (int y = 2; y < 5; y++) w.put(int(std::floor(v[0] * (4.2f - e * 0.9f) + 0.5f)), base + i + y, int(std::floor(v[1] * (4.2f - e * 0.9f) + 0.5f)), 0);
			}
			for (int y = 1; y < 4; y++) for (int u = 3; u < 8; u++) for (int v = -1; v <= 1; v++) if (y < 3 || !v) q.set(u, y, v, 0); // the door
			for (int y = deck + 2; y < H - 3; y += 4) for (int k = 0; k < 4; k++) w.put(int(ROUND[k * 4][0] * 5), base + y, int(ROUND[k * 4][1] * 5), 0, SecretBrush::ROCK); // slits
			if (f.c) { q.set(-3, deck + 1, 2, f.a); q.set(-3, deck + 2, 2, f.c); q.set(-2, 1, -3, f.c); }
			for (int k = 0; k < 12; k++) w.put(int(ROUND[k][0] * 7), base + H / 2, int(ROUND[k][1] * 7), 0, SecretBrush::ROCK);
			if (f.tree.leaves) for (int k = 0; k < 16; k++) for (int i = 0, n = 3 + int(q.luck(k, 6, 0) * 7); i < n && q.luck(k, 7, 0) < 0.4f; i++)
				w.put(int(std::floor(ROUND[k][0] * 6.4f + 0.5f)), base + deck + 2 - i, int(std::floor(ROUND[k][1] * 6.4f + 0.5f)), f.tree.leaves, SecretBrush::AIR);
			q.rubble(8, f.r, 10);
		} break;
		case F_HALL: { // two rows of pillars on a platform, a wall at the back
			const int L = int(f.r) - 3, W = 7, H = int(f.H);
			q.foot(-L - 1, L + 1, -W - 1, W + 1, 1, f.a);
			q.foot(-L, L, -W, W, 2, f.a);
			for (int u = -L; u <= L; u++) for (int v = -1; v <= 1; v++) q.set(u, 2, v, f.b); // the way to the back
			auto high = [&](int u, int side) { return u < -L + 6 || q.luck(u, 11, side) > 0.42f ? H : 2 + int(q.luck(u, 12, side) * (H - 4)); };
			for (int side = -1; side <= 1; side += 2)
				for (int u = -L + 1; u <= L - 1; u += 4) {
					const int n = high(u, side), v = side * (W - 2);
					for (int y = 3; y < 3 + n; y++) for (int e = 0; e < 2; e++) for (int g = 0; g < 2; g++) q.set(u + e, y, v - side * g, y == 3 || y == 2 + H ? f.b : f.a);
					if (n < H) { q.set(u + 1, 3, side * (W + 0), f.a, SecretBrush::AIR); q.hang(u, 2 + n, v + side, n); }
					else if (u + 4 <= L - 1 && high(u + 4, side) == H) for (int e = -1; e < 7; e++) for (int g = 0; g < 2; g++) { q.set(u + e, 3 + H, v - side * g, f.a); if (g == 0) q.set(u + e, 4 + H, v, f.b); } // a beam from pillar to pillar
				}
			for (int v = -W + 1; v <= W - 1; v++) { // the wall, highest in the middle
				const int n = std::max(3, H + 2 - std::abs(v) / 2 - int(q.luck(v >> 1, 13, 0) * 3));
				for (int y = 3; y < 3 + n; y++) q.set(-L, y, v, std::abs(v) == 2 && y < 8 ? f.b : q.wall(0, y, v));
				if (std::abs(v) > 3) q.hang(-L + 1, 2 + n, v, 2 + int(q.luck(v, 14, 0) * 4));
			}
			if (f.c) { for (int s = -1; s <= 1; s += 2) { q.set(-L + 1, 3, s * 3, f.b); q.set(-L + 1, 4, s * 3, f.c); } q.set(-L, 7, 0, f.c); }
			for (int v = -4; v <= 4; v++) q.set(L + 2, 1, v, f.a); // steps
			for (int i = 0; i < 6; i++) if (q.luck(1, 15, 1) < 0.7f) q.set(L + 4 + i / 3, 1, W - 1 - i, f.a, SecretBrush::AIR); // a pillar that fell
		} break;
		case F_HOME: { // a small house with its hearth, a well, and a bed for vegetables
			const int U = 5, V = 4, H = 4;
			q.foot(-U, U, -V, V, 0, f.a);
			for (int u = -U; u <= U; u++) for (int v = -V; v <= V; v++) for (int y = 1; y < 11; y++) q.set(u, y, v, 0);
			for (int u = -U; u <= U; u++)
				for (int v = -V; v <= V; v++) {
					const bool edge = std::abs(u) == U || std::abs(v) == V, corner = std::abs(u) == U && std::abs(v) == V;
					const float lost = u > 0 ? 0.8f : 0.0f;
					if (edge) {
						const int n = q.stands(u, v, H, lost);
						for (int y = 1; y <= n; y++) q.set(u, y, v, corner ? f.b : f.a);
						if (std::abs(u) == U) for (int y = H + 1; u < 0 && y <= H + V - std::abs(v); y++) q.set(u, y, v, f.a); // the gable that still stands
					}
					if (u < 1 - int(q.luck(0, 21, v) * 3)) q.set(u, H + 1 + V - std::abs(v), v, f.b); // half of the roof
				}
			for (int u = -U - 1; u < -U; u++) for (int v = -V - 1; v <= V + 1; v++) q.set(u, H + 1 + V - std::abs(v), v, f.b);
			for (int u = -U - 1; u < 0; u++) for (int s = -1; s <= 1; s += 2) q.set(u, H, s * (V + 1), f.b);
			for (int s = -1; s <= 1; s += 2) for (int y = 2; y < 4; y++) q.set(-2, y, s * V, 0); // windows
			for (int y = 1; y < 3; y++) q.set(U, y, 0, 0); // the door
			for (int y = 1; y < 12; y++) for (int v = -1; v <= 1; v++) if (y < 4 || !v) q.set(-U - 1 + (y < 4 ? 1 : 0), y, v, f.tree.log ? f.tree.log : f.a); // hearth and chimney
			q.set(-U + 1, 1, 0, 0);
			if (f.c) q.set(-U, 1, 0, f.c);
			for (int u = -1; u <= 1; u++) for (int v = -1; v <= 1; v++) { // the well
				const bool rim = u || v;
				for (int y = -4; y <= 1; y++) q.set(u + 3, y, v + V + 6, rim ? (f.tree.log ? f.tree.log : f.a) : (y < 0 && w.g.has_liquid ? w.g.water : uint16_t(y < -3 ? f.a : 0)));
			}
			for (int s = -1; s <= 1; s += 2) for (int y = 2; y < 4; y++) q.set(3 + s, y, V + 6, f.b);
			for (int s = -1; s <= 1; s++) q.set(3 + s, 4, V + 6, f.b);
			for (int u = -5; u <= 2; u++) for (int v = -V - 9; v <= -V - 4; v++) { // vegetables in rows, gone wild, with a post at each corner
				if ((u == -5 || u == 2) && (v == -V - 9 || v == -V - 4)) { q.set(u, 1, v, f.b); q.set(u, 2, v, f.b); }
				else if (f.tree.leaves && (v & 1) && q.luck(u, 32, v) < 0.75f) q.set(u, 1, v, f.tree.leaves, SecretBrush::AIR);
			}
			q.rubble(8, f.r, 5);
		} break;
		case F_WRECK: { // a wooden ship, broken in two
			const int L = int(f.r) - 1;
			for (int u = -L; u <= L; u++) {
				const float k = float(u) / L, half = 4.6f * std::sqrt(std::max(0.0f, k > 0 ? 1 - k * k * 0.96f : 1 - k * k * 0.35f));
				const bool gap = u > 1 && u < 5; // where it broke, and where one gets in
				const int up = u < -L + 6 ? 9 : 6, sink = u > 3 ? 1 : 0;
				for (int v = -5; v <= 5; v++)
					for (int y = 0; y <= up; y++) {
						const float wide = half * std::sqrt(std::min(1.0f, (y + 1.2f) / 4.0f)), a = std::fabs(float(v));
						if (a > wide + 0.3f) continue;
						const bool shell = a > wide - 0.8f || y == 0 || u == -L, deck = y == 5 || (u < -L + 6 && y == 8);
						uint16_t id = air;
						if (shell) id = u % 4 == 0 ? f.b : f.a;
						else if (deck && q.luck(u >> 1, y, v >> 1) > 0.3f) id = f.a;
						if (gap && y > 0) id = air;
						if (shell && y > 1 && u > 5 && q.luck((u + 90) >> 1, y >> 1, v > 0) < 0.3f) id = air;
						q.set(u, y - sink, v, id);
					}
			}
			for (int y = 1; y < 16; y++) q.set(-L + 9, y, 0, f.b); // the mast, and one that fell
			for (int v = -5; v <= 5; v++) q.set(-L + 9, 13, v, f.b);
			if (f.tree.leaves) for (int v = -4; v <= 4; v++) for (int y = 0, n = 2 + int(q.luck(v >> 1, 31, 0) * 6); y < n; y++) q.set(-L + 10, 13 - y, v, f.tree.leaves); // a torn sail
			for (int v = -1; v <= 1; v++) q.set(-L + 9, 16, v, f.a);
			for (int u = 0; u < 5; u++) q.set(L + u, 5 + u / 2, 0, f.b); // the bowsprit
			for (int i = 0; i < 11; i++) q.set(6 + i / 2, 6 - i / 3, 2 + i, f.b, SecretBrush::AIR);
			if (f.c) { q.set(-L + 2, 1, 2, f.c); q.set(-L + 8, 4, -2, f.c); }
		} break;
		case F_CRASH: { // a courier that came down nose first
			const float L = f.r - 3;
			auto at = [&](float u, float y, float v, float &x, float &z) { x = f.ux * u - f.uz * v; z = f.uz * u + f.ux * v; return base + y; };
			float x0, z0, x1, z1;
			float y0 = at(L * 0.75f, 0.5f, 0, x0, z0), y1 = at(-L * 0.9f, 7.5f, 0, x1, z1);
			w.bar(x0, y0, z0, x1, y1, z1, 3.4f, 4.6f, f.a);
			for (int k = 1; k < 3; k++) { // two bands round the hull
				const float t = k * 0.62f - 0.4f, u = lerpf(L * 0.75f, -L * 0.9f, t);
				float xa, za, xb, zb;
				const float ya = at(u, lerpf(0.5f, 7.5f, t), 0, xa, za), yb = at(u - 0.2f, lerpf(0.5f, 7.5f, t), 0, xb, zb);
				w.bar(xa, ya, za, xb, yb, zb, lerpf(3.4f, 4.6f, t) + 0.35f, lerpf(3.4f, 4.6f, t) + 0.35f, f.tree.log ? f.tree.log : f.a);
			}
			w.bar(lerpf(x0, x1, 0.2f), lerpf(y0, y1, 0.2f), lerpf(z0, z1, 0.2f), x1 + (x1 - x0) * 0.1f, y1 + (y1 - y0) * 0.1f, z1 + (z1 - z0) * 0.1f, 2.4f, 3.5f, air);
			for (int s = -1; s <= 1; s += 2) { // wings: one whole, one torn off
				float ax, az, bx, bz;
				const float ya = at(-L * 0.35f, 4.5f, s * 4.0f, ax, az), yb = at(-L * 0.62f, s > 0 ? 6.5f : 3.0f, s * (s > 0 ? 11.0f : 6.5f), bx, bz);
				w.bar(ax, ya, az, bx, yb, bz, 1.4f, 0.6f, f.a);
			}
			// a flat floor inside, reached through the torn side
			for (int u = -5; u <= 5; u++) for (int v = -2; v <= 2; v++) { q.set(u, 0, v, f.a); for (int y = 1; y < 4; y++) q.set(u, y, v, air); }
			for (int u = -1; u <= 1; u++) for (int v = -8; v < 0; v++) for (int y = 1; y < 4; y++) if (y < 3 || !u) q.set(u, y, v, air);
			if (f.c) { q.set(4, 2, 2, f.c); q.set(-5, 1, 1, f.c); q.set(int(L * 0.75f) + 2, 1, 1, f.c); }
			q.rubble(7, f.r, 9);
		} break;
		default: break;
	}
}

// ---- halls under the ground with a tunnel out: a mine nobody works any more, a lake with a tree of crystal, a settlement.
template <class S> void hall_blocks(const SecretBrush &w, const Feat &f, uint32_t salt, int bx, int bz, S surf) {
	const Generator &g = w.g;
	std::vector<uint16_t> &b = w.b;
	const int fl = f.y;
	const Ruin q{ w, f, salt, fl, 0 };
	auto carve = [&](auto floor_at) { // floor_at(d, dx, dz, id, under) says how high the floor is and what it is made of
		for (int z = 0; z < CS; z++)
			for (int x = 0; x < CS; x++) {
				const int dx = x - w.ox, dz = z - w.oz;
				float d = std::sqrt(float(dx * dx + dz * dz)) / f.r;
				if (d > 1.2f) continue;
				const double fx = imod(bx + x, g.W) + 0.5, fz = bz + z + 0.5;
				const float even = d;
				d += g.n2(fx, fz, 16, 133) * 0.10f + g.n2(fx, fz, 8, 134) * 0.05f;
				if (d >= 1) continue;
				const int up = std::min(int(surf(x, z).h) - 4, fl + 4 + int((f.H - 4) * std::sqrt(1 - d * d) + g.n2(fx, fz, 8, 135) * 2.5f));
				uint16_t id = 0, wet = 0;
				const int y0 = floor_at(d, even, dx, dz, id, wet);
				for (int y = y0 + 1; y <= up; y++) b[sidx(x, y, z)] = y <= fl ? wet : uint16_t(0);
				for (int y = y0; y > y0 - 4; y--) if (id && (y == y0 || !REG[b[sidx(x, y, z)]].solid)) b[sidx(x, y, z)] = id;
			}
	};
	int cx, cy, cz;
	secret_chest(f, cx, cy, cz);
	const uint16_t post = f.tree.log ? f.tree.log : f.a, lamp = f.tree.leaves;
	if (f.kind == F_MINE) {
		carve([&](float d, float, int dx, int dz, uint16_t &id, uint16_t &) { if (q.luck((dx + 90) >> 1, 1, (dz + 90) >> 1) < 0.3f) id = f.a; else id = g.stone; return fl + int(smooth(0.8f, 1.0f, d) * 2); });
		const int R = int(f.r), far = R + 22;
		auto dig = [&](int au, int av) { // a gallery out of the hall, one of three ways
			auto put = [&](int u, int y, int v, uint16_t id, int what = SecretBrush::ALL) { q.set(au * u - av * v, y, av * u + au * v, id, what); };
			for (int u = int(R * 0.6f); u <= far; u++) {
				const int wide = u > far - 6 ? 3 : 1;
				for (int v = -wide - 2; v <= wide + 2; v++) for (int y = -1; y <= 5; y++) if (q.luck(u >> 1, y >> 1, (v + av * 9) >> 1) < (u > R + 8 ? 0.24f : 0.06f)) put(u, y, v, f.c, SecretBrush::ROCK); // the seam they followed
				for (int v = -wide; v <= wide; v++) {
					for (int y = 1; y <= (wide > 1 && std::abs(v) < 3 ? 4 : 3); y++) put(u, y, v, 0);
					for (int y = -1; y <= 0; y++) put(u, y, v, y == 0 && !v ? f.a : g.stone); // planks to push carts on
				}
				if (wide == 1 && u > R && u % 5 == 0) {
					for (int s = -2; s <= 2; s += 4) for (int y = 0; y <= 3; y++) put(u, y, s, post);
					for (int v = -2; v <= 2; v++) put(u, 4, v, post);
					if (lamp && u % 10 == 0) put(u, 3, 1, lamp);
				}
			}
			for (int k = 0; k < 5; k++) put(far - 1 - k % 3, 1 + k / 4, k & 1 ? 2 : -2, k < 3 ? f.c : f.b);
		};
		dig(-1, 0); dig(0, 1); dig(0, -1);
		for (int s = -1; s <= 1; s += 2) { // a wooden landing along each side, goods below it
			const int v0 = int(R * 0.45f);
			for (int u = -int(R * 0.5f); u <= int(R * 0.4f); u++) for (int v = v0; v < v0 + 3; v++) {
				if (v < v0 + 2 && u % 4 == 0) for (int y = 1; y < 4; y++) q.set(u, y, s * v0, post);
				if (q.luck(u >> 1, 40 + s, v) > 0.12f) q.set(u, 4, s * v, f.a);
			}
			for (int k = 0; k < 4; k++) q.set(int(R * 0.4f) + 1 + k, 4 - k, s * (v0 + 1), f.a); // steps up to it
			for (int k = 0; k < 7; k++) q.set(-int(q.luck(k, 41, s) * R * 0.5f), 1, s * (v0 + 1), k & 1 ? f.b : f.a, SecretBrush::AIR);
			if (lamp) { q.set(-1, 5, s * v0, post); q.set(-1, 6, s * v0, lamp); q.set(int(R * 0.35f), 1, s * (v0 - 2), post); q.set(int(R * 0.35f), 2, s * (v0 - 2), lamp); }
		}
		g.way_out(b, f, bx, bz, float(fl) + 1.0f, 0.62f, surf, g.stone);
		w.chest(cx, cy, cz, f.box, f.a);
	} else if (f.kind == F_POOL) {
		carve([&](float d, float even, int dx, int dz, uint16_t &id, uint16_t &wet) {
			const float u = dx * f.ux + dz * f.uz, v = std::fabs(dx * f.uz - dz * f.ux);
			id = f.a; wet = f.b;
			if (even < 0.22f) return fl + (even < 0.18f ? 1 : 0); // the island
			if (u > 0 && v < 1.3f) return fl; // stones to walk over
			if (d > 0.74f) return fl + int(smooth(0.8f, 1.0f, d) * 3);
			return fl - 1 - int(smooth(0, 0.2f, std::min(0.74f - d, even - 0.22f)) * 4);
		});
		const float tall = f.H * 0.5f;
		w.bar(0, float(fl), 0, 0, fl + tall, 0, 1.5f, 0.7f, post); // a tree of crystal on the island
		for (int k = 0; k < 9; k++) {
			const float *v = ROUND[(k * 7 + int(salt & 15)) & 15];
			const float y0 = fl + tall * (0.45f + 0.06f * k), out = f.r * (0.30f - 0.018f * k), y1 = y0 + 3;
			w.bar(0, y0, 0, v[0] * out, y1, v[1] * out, 0.7f, 0.4f, post);
			if (lamp) {
				w.crown(int(v[0] * out), int(y1), int(v[1] * out), 2.6f, 1, 1, lamp, salt + k);
				for (int i = 0, n = 2 + int(q.luck(k, 42, 0) * 4); i < n; i++) w.put(int(v[0] * (out + 1)), int(y1) - i, int(v[1] * (out + 1)), lamp, SecretBrush::AIR);
			}
		}
		if (lamp) w.crown(0, int(fl + tall) + 1, 0, 3.4f, 2, 1, lamp, salt + 50);
		if (f.c) for (int k = 0; k < 22; k++) { // crystals round the shore
			const float *v = ROUND[int(q.luck(k, 43, 0) * 16) & 15];
			const float out = f.r * (0.80f + 0.12f * q.luck(k, 44, 0));
			if (v[0] * f.ux + v[1] * f.uz > 0.85f) continue; // the way out stays free
			for (int i = -1, n = 1 + int(q.luck(k, 45, 0) * 4); i <= n; i++) w.put(int(v[0] * out + q.luck(k, 46, 0) * 3), fl + 1 + i, int(v[1] * out + q.luck(k, 47, 0) * 3), f.c);
		}
		g.way_out(b, f, bx, bz, float(fl) + 1.0f, 0.62f, surf, f.a);
		w.chest(cx, cy, cz, f.box, f.a);
	} else { // F_CITY
		carve([&](float d, float even, int dx, int dz, uint16_t &id, uint16_t &) {
			const float v = std::fabs(dx * f.uz - dz * f.ux), u = dx * f.ux + dz * f.uz;
			id = even < 0.4f ? ((dx & 3) && (dz & 3) ? f.b : f.a) : (v < 1.6f || even < 0.44f ? f.b : g.stone); // a square, and streets
			if (u > 0 && v < 3) return fl + int(smooth(0.88f, 1.0f, d) * 2);
			return fl + (even > 0.4f) + int(smooth(0.68f, 0.8f, even) * 4.0f); // the upper houses stand on a terrace
		});
		g.way_out(b, f, bx, bz, float(fl) + 1.0f, 0.62f, surf, f.a);
		for (int k = 0; k < 4; k++) { // pillars that carry the roof
			const int x = (k & 1 ? 1 : -1) * int(f.r * 0.33f), z = (k & 2 ? 1 : -1) * int(f.r * 0.33f);
			for (int a = -1; a <= 1; a++) for (int c = -1; c <= 1; c++) for (int y = 0; y < int(f.H) + 4; y++) if (!(a && c) || y < 3 || y > int(f.H * 0.8f)) w.put(x + a, fl + y, z + c, y == 3 || (y > int(f.H * 0.8f) && a && c) ? f.b : f.a);
			for (int s = -1; s <= 1; s += 2) { w.put(x + 2 * s, fl + 6, z, f.b, SecretBrush::AIR); w.put(x + 2 * s, fl + 5, z, f.c, SecretBrush::AIR); w.put(x, fl + 6, z + 2 * s, f.b, SecretBrush::AIR); w.put(x, fl + 5, z + 2 * s, f.c, SecretBrush::AIR); } // lamps on arms
		}
		for (int k = 0; k < 16; k++) { // houses round the square, their doors towards it, and a second ring above them
			const float *v = ROUND[k];
			const bool outer = k & 1;
			if (v[0] * f.ux + v[1] * f.uz > (outer ? 0.9f : 0.6f)) continue; // the street out
			const int hx = int(v[0] * f.r * (outer ? 0.83f : 0.62f)), hz = int(v[1] * f.r * (outer ? 0.83f : 0.62f)), up = 4 + int(q.luck(k, 48, 0) * 4), e = outer ? 2 : 3, y0 = fl + (outer ? 5 : 1);
			const bool side = std::abs(hx) >= std::abs(hz);
			const int px = side ? (hx > 0 ? -1 : 1) : 0, pz = side ? 0 : (hz > 0 ? -1 : 1); // towards the square
			const bool own = v[0] * f.ux + v[1] * f.uz < -0.95f; // the one with the chest
			for (int a = -e - 1; a <= e + 1; a++) for (int c = -e - 1; c <= e + 1; c++) {
				const bool edge = std::abs(a) == e || std::abs(c) == e, corner = std::abs(a) == e && std::abs(c) == e, eaves = std::abs(a) > e || std::abs(c) > e;
				const int across = std::abs(side ? c : a), ridge = up + e + 1 - across; // the gable looks at the square
				if (!eaves) for (int y = outer ? -5 : -1; y < ridge; y++) w.put(hx + a, y0 + y, hz + c, y <= 0 ? f.b : (edge ? (corner ? f.b : q.wall(hx + a, y, hz + c)) : uint16_t(0)));
				w.put(hx + a, y0 + ridge, hz + c, post);
			}
			for (int y = 1; y < 3; y++) for (int u = e; u <= e + 1; u++) w.put(hx + px * u, y0 + y, hz + pz * u, 0); // the door
			for (int s = -1; s <= 1; s += 2) { // light behind the windows
				w.put(hx + px * e + pz * s * (e - 1), y0 + 3, hz + pz * e + px * s * (e - 1), 0);
				w.put(hx + px * (e - 1) + pz * s * (e - 1), y0 + 3, hz + pz * (e - 1) + px * s * (e - 1), f.c);
			}
			if (up > 5) w.put(hx + px * e, y0 + up, hz + pz * e, f.c); // and one in the gable
			if (!own) for (int s = -1; s <= 1; s++) w.put(hx - px * (e - 1) + pz * s, y0 + 1, hz - pz * (e - 1) + px * s, f.a); // a bench at the back
		}
		for (int a = -2; a <= 2; a++) for (int c = -2; c <= 2; c++) { // a well of light in the middle
			const bool rim = std::abs(a) == 2 || std::abs(c) == 2;
			w.put(a, fl, c, rim ? f.b : f.c); w.put(a, fl + 1, c, rim ? f.b : uint16_t(0));
		}
		for (int y = 1; y < 3; y++) for (int s = -2; s <= 2; s += 4) for (int t = -2; t <= 2; t += 4) w.put(s, fl + 1 + y, t, f.a);
		w.chest(cx, cy, cz, f.box, f.b);
	}
}

template <class S> void secret_blocks(const Generator &g, std::vector<uint16_t> &b, const Feat &f, int bx, int bz, S surf) {
	const SecretBrush w{ g, b, g.gap_x(f.x, imod(bx, g.W)), f.z - bz };
	const float far = secret_reach(f);
	if (w.ox < -far || w.oz < -far || w.ox > CS + far || w.oz > CS + far) return;
	const uint32_t salt = hash2(f.x, f.z, g.seed ^ 6161);
	Rng r{ salt };
	const int base = int(std::floor(f.base)); // the ground block in the middle
	int cx, cy, cz;
	secret_chest(f, cx, cy, cz);
	switch (f.kind) {
		case F_GIANT: { // hollow, with steps inside that lead out onto a limb high up
			const float H = f.H, thick = 5.6f, hollow = 3.4f;
			const int deck = int(H * 0.52f); // where one steps out
			for (int k = 0; k < 8; k++) { // roots
				const float *v = ROUND[(k * 2 + int(salt & 1)) & 15];
				float out = 9 + r.f() * 5;
				if (v[0] * f.ux + v[1] * f.uz > 0.8f) { r.next(); continue; } // the door
				w.bar(v[0] * 4, float(base + 5), v[1] * 4, v[0] * out * 0.7f, float(base + 1), v[1] * out * 0.7f, 2.0f, 1.3f, f.a);
				w.bar(v[0] * out * 0.7f, float(base + 1), v[1] * out * 0.7f, v[0] * out, float(base - 2), v[1] * out, 1.3f, 0.8f, f.a);
			}
			w.bar(0, float(base - 3), 0, 0, base + H * 0.5f, 0, thick + 0.8f, thick - 0.6f, f.a);
			w.bar(0, base + H * 0.5f, 0, 0, base + H * 0.9f, 0, thick - 0.6f, 1.6f, f.a);
			for (int k = 0; k < 9; k++) { // limbs, each with its own cloud
				const float *v = ROUND[(k * 7 + int(salt >> 4 & 15)) & 15];
				float y0 = base + H * (0.56f + 0.035f * k), out = f.r * (0.86f - 0.055f * k) * (0.85f + 0.3f * r.f()), y1 = y0 + 4 + r.range(5);
				w.bar(v[0] * 2, y0, v[1] * 2, v[0] * out * 0.55f, y1 - 1, v[1] * out * 0.55f, 1.7f, 1.2f, f.a);
				w.bar(v[0] * out * 0.55f, y1 - 1, v[1] * out * 0.55f, v[0] * out, y1 + 1, v[1] * out, 1.2f, 0.6f, f.a);
				if (f.b) w.crown(int(v[0] * out * 0.5f), int(y1) + 2, int(v[1] * out * 0.5f), f.r * 0.32f, 4, 1, f.b, salt + 40 + k);
				if (f.b) w.crown(int(v[0] * out * 0.9f), int(y1) + 2, int(v[1] * out * 0.9f), f.r * (0.44f - 0.012f * k), 5, 1, f.b, salt + k);
			}
			if (f.b) w.crown(0, base + int(H * 0.92f), 0, f.r * 0.5f, 7, 1, f.b, salt + 77);
			w.bar(0, float(base + 4), 0, 0, float(base + deck + 3), 0, hollow, hollow, 0);
			for (int dy = 1; dy < 4; dy++) for (int e = 0; e < 11; e++) for (int s = -1; s <= 1; s++) if (dy < 3 || !s) // the door
				w.put(int(std::floor(f.ux * e - f.uz * s + 0.5f)), base + dy, int(std::floor(f.uz * e + f.ux * s + 0.5f)), 0);
			for (int z = -4; z <= 4; z++) for (int x = -4; x <= 4; x++) if (x * x + z * z < 14) { w.put(x, base, z, f.a); for (int y = 1; y < 5; y++) w.put(x, base + y, z, 0); }
			for (int i = 0; i < deck; i++) { // steps, two blocks wide
				const float *v = ROUND[(i + int(turn_of(-f.ux, -f.uz) * 16) - deck + 64) & 15];
				for (int q = 0; q < 2; q++) w.put(int(std::floor(v[0] * (3.1f - q) + 0.5f)), base + 1 + i, int(std::floor(v[1] * (3.1f - q) + 0.5f)), f.a);
				if (f.c && i % 5 == 2) w.put(int(std::floor(v[0] * 4.1f + 0.5f)), base + 4 + i, int(std::floor(v[1] * 4.1f + 0.5f)), f.c);
			}
			// the look-out, away from the door
			w.bar(-f.ux * 2, base + deck + 0.0f, -f.uz * 2, -f.ux * 11, base + deck + 0.0f, -f.uz * 11, 1.0f, 1.0f, f.a);
			for (int z = -3; z <= 3; z++) for (int x = -3; x <= 3; x++) if (x * x + z * z < 11) w.put(x - int(f.ux * 9), base + deck, z - int(f.uz * 9), f.a);
			for (int e = 3; e < 12; e++) for (int s = -1; s <= 1; s++) for (int dy = 1; dy < 4; dy++) w.put(int(std::floor(-f.ux * e - f.uz * s + 0.5f)), base + deck + dy, int(std::floor(-f.uz * e + f.ux * s + 0.5f)), 0);
			w.chest(cx, cy, cz, f.box, f.a);
		} break;
		case F_SINK: { // a chamber behind the lowest turn of the path
			const bool sea = g.has_liquid && f.base < SEA;
			const uint16_t air = sea ? g.water : uint16_t(0);
			const float mx = f.r * 1.28f, mz = -f.r * 0.22f, fl = float(cy);
			w.bar(mx, fl + 1, mz, mx, fl + 2, mz, 6.4f, 5.4f, f.a ? f.a : g.stone, SecretBrush::ROCK);
			for (int z = -6; z <= 6; z++) for (int x = -6; x <= 6; x++) for (int y = 0; y < 6; y++) if (x * x + z * z + y * y * 1.3f < 27) w.put(int(mx) + x, cy + y, int(mz) + z, air);
			for (int z = -6; z <= 6; z++) for (int x = -6; x <= 6; x++) for (int y = 1; y < 4; y++) if (x * x + z * z < 34) w.put(int(mx) + x, cy - y, int(mz) + z, f.a ? f.a : g.stone); // no cave runs under it
			for (int e = int(f.r * 0.7f); e < int(mx); e++) for (int s = -1; s <= 1; s++) for (int y = 0; y < 4; y++) if (y < 3 || !s) w.put(e, cy + y, int(mz * e / mx) + s, air, SecretBrush::ROCK);
			if (f.c) for (int k = 0; k < 7; k++) { // what shines in the dark
				const float *v = ROUND[(k * 2 + 1) & 15];
				int x = int(mx + v[0] * 4.4f), z = int(mz + v[1] * 4.4f), n = 1 + r.range(3);
				if (v[0] < -0.8f) continue;
				for (int i = 0; i < n; i++) w.put(x, cy + i, z, f.c);
			}
			w.chest(cx, cy, cz, f.box, f.a ? f.a : g.stone, air);
			if (sea && !f.box) break;
			for (int k = 0; k < 14; k++) { // vines on the wall
				const float *v = ROUND[k];
				if (sea || !f.tree.leaves || r.range(3) == 0) { r.next(); continue; }
				int n = 2 + r.range(6), x = int(v[0] * f.r * 1.0f), z = int(v[1] * f.r * 1.0f);
				for (int i = 0; i < n; i++) w.put(x, base + 2 - i, z, f.tree.leaves, SecretBrush::AIR);
			}
		} break;
		case F_GARDEN: { // a hall with a hole in its roof, and under the light a wood of its own
			const BiomeDef &bd = g.biomes[f.biome >= 0 ? f.biome : 0];
			const uint16_t top = f.a ? f.a : bd.top;
			const int fl = f.y;
			for (int z = 0; z < CS; z++)
				for (int x = 0; x < CS; x++) {
					float dx = float(x - w.ox), dz = float(z - w.oz), d = std::sqrt(dx * dx + dz * dz) / f.r;
					if (d > 1.2f) continue;
					double fx = imod(bx + x, g.W) + 0.5, fz = bz + z + 0.5;
					d += g.n2(fx, fz, 16, 133) * 0.12f + g.n2(fx, fz, 8, 134) * 0.05f;
					if (d >= 1) continue;
					const int h = int(surf(x, z).h);
					const bool hole = d < 0.36f;
					int up = hole ? h + 1 : std::min(h - 4, fl + 3 + int((f.H - 3) * std::sqrt(1 - d * d) + g.n2(fx, fz, 8, 135) * 3));
					int y0 = fl + int(std::floor(smooth(0.6f, 1.0f, d) * 4 + g.n2(fx, fz, 16, 136) * 1.6f));
					float ex = dx - f.uz * f.r * 0.42f, ez = dz + f.ux * f.r * 0.42f, pond = std::sqrt(ex * ex + ez * ez) / (f.r * 0.26f) + g.n2(fx, fz, 8, 137) * 0.2f;
					const bool wet = f.b && pond < 1;
					// level around the pond and the chest, and from there up in steps
					if (f.b) y0 = std::min(y0, fl + std::max(0, int((pond - 1.2f) * f.r * 0.2f)));
					y0 = std::min(y0, fl + std::max(0, int(std::max(std::fabs(dx - cx), std::fabs(dz - cz))) - 1));
					y0 = std::max(y0, wet ? fl : fl - 1);
					for (int y = y0 + 1; y <= up; y++) b[sidx(x, y, z)] = 0;
					if (hole) for (int y = up; y < std::min(WH - 1, up + 6); y++) if (REG[b[sidx(x, y, z)]].shape == SHAPE_CROSS) b[sidx(x, y, z)] = 0;
					b[sidx(x, y0, z)] = wet ? f.b : top;
					b[sidx(x, y0 - 1, z)] = wet && pond < 0.7f ? f.b : bd.under;
					b[sidx(x, y0 - 2, z)] = b[sidx(x, y0 - 3, z)] = bd.under;
					if (!wet && up > y0 + 4) g.grow(b, bd.plants, x, y0 + 1, z, imod(bx + x, g.W), bz + z, 4, 1, Rng{ hash3(imod(bx + x, g.W), 3, bz + z, salt) }, false);
					if (f.c && !hole && up > y0 + 8 && (hash3(imod(bx + x, g.W) >> 1, 9, (bz + z) >> 1, salt) & 63) == 0) for (int y = up + 1; y < up + 3; y++) b[sidx(x, y, z)] = f.c; // lights in the roof
				}
			g.way_out(b, f, bx, bz, float(fl) + 1.0f, 0.62f, surf, bd.rock);
			for (int k = 0; k < 6; k++) { // one tall tree under the hole, small ones around it
				const float *v = ROUND[(k * 3 + int(salt >> 8 & 15)) & 15];
				float out = k ? f.r * (0.42f + 0.2f * r.f()) : 0;
				uint32_t own = r.next();
				if (!f.tree.log || (k && v[0] * f.ux + v[1] * f.uz > 0.75f) || (k && v[0] * f.uz - v[1] * f.ux > 0.5f && f.b)) continue; // the tunnel and the pond stay free
				int x = w.ox + int(v[0] * out), z = w.oz + int(v[1] * out);
				if (x < -SPAN || z < -SPAN || x >= CS + SPAN || z >= CS + SPAN) continue;
				grow_tree(Generator::Brush{ b, false }, x, fl + 1, z, f.tree, Rng{ own }, Stand{ 0, 0, k > 0 });
			}
			w.chest(cx, cy, cz, f.box, bd.under);
		} break;
		case F_HEART: { // a ball of crystal in the rock, large enough to stand in
			const float R = f.r;
			const int fl = f.y - int(R * 0.5f);
			for (int z = 0; z < CS; z++)
				for (int x = 0; x < CS; x++) {
					float dx = float(x - w.ox), dz = float(z - w.oz), q2 = dx * dx + dz * dz;
					if (q2 > (R + 3) * (R + 3)) continue;
					const int h = int(surf(x, z).h);
					for (int y = std::max(5, int(f.y - R - 3)); y <= std::min(h - 3, int(f.y + R + 3)); y++) {
						float dy = float(y - f.y), q = std::sqrt(q2 + dy * dy) + float(hash3(imod(bx + x, g.W) >> 1, y >> 1, (bz + z) >> 1, salt) & 3) * 0.35f;
						if (q > R + 2) continue;
						// plain rock with a few small beds of crystal in it, or there is nothing to look at
						const bool bed = g.n3(imod(bx + x, g.W) + 0.5, y + 0.5, bz + z + 0.5, 8, 138) > 0.5f;
						b[sidx(x, y, z)] = y <= fl || q > R - 0.8f ? (bed && y != fl ? f.a : f.b) : 0;
					}
				}
			g.way_out(b, f, bx, bz, float(fl) + 1.0f, 0.62f, surf, f.b);
			for (int k = 0; k < 13; k++) { // prisms from the wall towards the middle
				const float *v = ROUND[(k * 5 + int(salt & 15)) & 15];
				float lift = -0.4f + 0.1f * k, out = std::sqrt(1 - std::min(0.95f, lift * lift)), len = R * (0.35f + 0.35f * r.f());
				if (v[0] * f.ux + v[1] * f.uz > 0.7f && lift < 0.4f) continue;
				if (v[0] * f.ux + v[1] * f.uz < -0.8f && lift < 0.2f) continue; // room for the chest
				w.bar(v[0] * out * R, f.y + lift * R, v[1] * out * R, v[0] * out * (R - len), f.y + lift * (R - len) + (lift < 0 ? 2.5f : -1.0f), v[1] * out * (R - len), 1.5f, 0.35f, k % 3 ? f.a : f.c);
			}
			for (int k = 0; k < 3; k++) { // a hint above: crystals that found their way out
				const float *v = ROUND[(k * 5 + int(salt >> 3 & 15)) & 15];
				TreeDef t; t.kind = T_SHARDS; t.log = f.a; t.leaves = f.c;
				int x = w.ox + int(v[0] * (2 + k * 2)), z = w.oz + int(v[1] * (2 + k * 2));
				Rng own{ r.next() };
				if (x < -SPAN || z < -SPAN || x >= CS + SPAN || z >= CS + SPAN) continue;
				grow_tree(Generator::Brush{ b, false }, x, int(g.shape(imod(bx + x, g.W), bz + z).h) + 1, z, t, own, Stand());
			}
			w.chest(cx, cy, cz, f.box, f.b);
		} break;
		case F_BONES: { // it lay down on its side of the river and never got up
			const float L = f.r, tall = L * 0.42f;
			auto P = [&](float u, float s, float &x, float &z) { x = f.ux * u + f.uz * s; z = f.uz * u - f.ux * s; };
			float px = 0, py = 0, pz = 0;
			for (int i = 0; i <= 18; i++) { // the back, from the tail to the neck
				float k = i / 18.0f, u = -L + k * L * 1.72f, y = base + 1 + tall * (1 - (k - 0.62f) * (k - 0.62f) * 2.6f), x, z, s = (k - 0.5f) * (k - 0.5f) * 6 - 1.5f * k;
				P(u, s, x, z);
				if (i && (i > 5 || (i & 1))) w.bar(px, py, pz, x, y, z, 0.55f + k * 0.5f, 0.6f + k * 0.5f, f.a);
				if (i > 3) w.put(int(std::floor(x + 0.5f)), int(y + 1.9f + (i > 7 && i < 15)), int(std::floor(z + 0.5f)), f.a);
				px = x; py = y; pz = z;
				if (i < 6 || i > 15 || (i & 1)) continue;
				for (int side = -1; side <= 1; side += 2) { // ribs, some of them broken
					float wide = tall * (0.95f - (k - 0.6f) * (k - 0.6f) * 6), ax = x, ay = y, az = z;
					int stop = r.range(4) == 0 ? 3 : 6;
					for (int q = 1; q <= stop; q++) {
						float a = q / 6.0f, o = std::sqrt(1 - (1 - a) * (1 - a)) * wide * (a > 0.8f ? 0.86f : 1.0f), ex, ez;
						P(u, s + side * o, ex, ez);
						float ey = y - (y - base) * a * a;
						w.bar(ax, ay, az, ex, ey, ez, 0.45f, 0.45f, f.a);
						ax = ex; ay = ey; az = ez;
					}
				}
			}
			// the skull: a hollow box with a jaw, eyes and teeth
			for (int u = -5; u <= 6; u++)
				for (int s = -4; s <= 4; s++)
					for (int y = 0; y <= 7; y++) {
						float half = u > 1 ? 4.2f - (u - 1) * 0.45f : 4.2f, roof = u > 1 ? 6.4f - (u - 1) * 0.6f : 6.6f;
						bool out = std::fabs(float(s)) <= half && y <= roof && u >= -5 && !(u == -5 && (std::abs(s) > 2 || y > 5));
						if (!out) continue;
						bool in = std::fabs(float(s)) <= half - 1.2f && y <= roof - 1.2f && y > 0 && u > -5;
						bool eye = u >= 0 && u <= 1 && std::abs(s) >= 3 && (y == 4 || y == 5), mouth = u >= 3 && y >= 1 && y <= 2 && !(y == 2 && ((u + s) & 1)), nose = u == 6 && y == 4 && std::abs(s) == 1;
						float x, z;
						P(L * 0.86f + u, float(s), x, z);
						w.put(int(std::floor(x + 0.5f)), base + 1 + y, int(std::floor(z + 0.5f)), in || eye || mouth || nose ? (g.has_liquid && f.base < SEA ? g.water : uint16_t(0)) : f.a);
					}
			if (f.c) { float x, z; P(L * 0.86f - 3, 2, x, z); w.put(int(std::floor(x + 0.5f)), base + 2, int(std::floor(z + 0.5f)), f.c); }
			w.chest(cx, cy, cz, f.box, f.a, g.has_liquid && f.base < SEA ? g.water : uint16_t(0));
		} break;
		case F_STAR: { // the stone that fell, half in the ground, still warm
			const int fl = base - int(f.H) + 1;
			for (int z = -5; z <= 5; z++)
				for (int x = -5; x <= 5; x++)
					for (int y = -4; y <= 5; y++) {
						uint32_t q = hash3((x + 9) >> 1, (y + 9) >> 1, (z + 9) >> 1, salt);
						if (x * x + z * z * 1.2f + y * y * 1.1f > 17.5f - float(q & 3) * 2.2f) continue;
						w.put(x, fl + 2 + y, z, q % 5 < 2 ? f.c : f.a);
					}
			for (int k = 0; k < 10; k++) { // splinters
				const float *v = ROUND[r.range(16)];
				float out = f.r * (0.4f + 0.5f * r.f());
				int x = int(v[0] * out), z = int(v[1] * out), n = 1 + r.range(2);
				uint16_t id = r.range(3) ? f.a : f.c;
				if (!w.in(x, 10, z)) continue;
				int h = int(surf(w.ox + x, w.oz + z).h);
				for (int i = 0; i < n; i++) w.put(x, h + 1 + i, z, id, SecretBrush::AIR);
			}
		} break;
		case F_RING: { // somebody, or nobody, set them in a circle
			const int n = f.r > 11 ? 9 : 7;
			for (int k = 0; k < n; k++) {
				int at = (k * 16 / n + int(salt & 15)) & 15;
				Rng own{ r.next() };
				int x = w.ox + int(std::floor(ROUND[at][0] * f.r * 0.9f + 0.5f)), z = w.oz + int(std::floor(ROUND[at][1] * f.r * 0.9f + 0.5f));
				if (x < -SPAN || z < -SPAN || x >= CS + SPAN || z >= CS + SPAN) continue;
				grow_tree(Generator::Brush{ b, false }, x, base + 1, z, f.tree, own, Stand{ 0, 0, true });
			}
			if (f.c) for (int k = 0; k < 4; k++) w.put(int(ROUND[k * 4 + 2][0] * 3), base, int(ROUND[k * 4 + 2][1] * 3), f.c);
			w.chest(cx, cy, cz, f.box, f.a ? f.a : g.stone);
		} break;
		case F_MINE: case F_POOL: case F_CITY: hall_blocks(w, f, salt, bx, bz, surf); break;
		default: { // ruins
			const uint16_t air = g.has_liquid && f.base < SEA ? g.water : uint16_t(0);
			ruin_blocks(w, f, salt, base, air);
			w.chest(cx, cy, cz, f.box, f.kind == F_WRECK || f.kind == F_CRASH ? f.a : f.b ? f.b : f.a, air);
		} break;
	}
}

// Does the tunnel of a hall come out on dry land, before it gets too long?
inline bool leads_out(const Generator &g, const Feat &f) {
	const float y0 = float(f.kind == F_HEART ? f.y - int(f.r * 0.5f) : f.y) + 1;
	for (float u = 0; u < 110; u += 4) {
		const float at = u + f.r * 0.7f;
		for (int side = -1; side <= 1; side++) {
			const Surface s = g.shape(imod(f.x + int(f.ux * at - f.uz * side * 9), g.W), f.z + int(f.uz * at + f.ux * side * 9));
			if (s.wet != 0 || s.volcano || (g.has_liquid && s.h < SEA + 3)) return false;
			if (side == 1 && y0 + u * 0.62f > s.h + 3) { // and not onto a ledge or into a pit
				for (int k = 0; k < 8; k++) if (std::fabs(g.shape(imod(f.x + int(f.ux * at + ROUND[k * 2][0] * 14), g.W), f.z + int(f.uz * at + ROUND[k * 2][1] * 14)).h - s.h) > 10) return false;
				return true;
			}
		}
	}
	return false;
}

// At most one in each cell that has no other wonder, and only where the ground suits it.
inline void scatter_secrets(Generator &g) {
	if (g.hidden.empty()) return;
	constexpr int C = 1024;
	std::vector<Feat> out;
	std::vector<uint8_t> busy(size_t(g.W / C) * (g.D / C), 0);
	for (const Feat &f : g.feats) {
		const float q = f.kind == F_CAVERN ? f.r : Generator::reach(f); // the way out of a hall may pass by
		if (f.kind != F_REGION) for (float a = -q; ; a = std::min(a + C / 2, q)) {
			for (float b = -q; ; b = std::min(b + C / 2, q)) {
				const int z = std::min(std::max(f.z + int(b), 0), g.D - 1) / C;
				if (z < g.D / C) busy[size_t(z) * (g.W / C) + imod(f.x + int(a), g.W) / C] = 1;
				if (b >= q) break;
			}
			if (a >= q) break;
		}
	}
	for (int cz = 1; cz < g.D / C - 1; cz++)
		for (int cx = 0; cx < g.W / C; cx++) {
			uint32_t q = hash2(cx, cz, g.seed ^ 4711);
			if (busy[size_t(cz) * (g.W / C) + cx]) continue;
			const int x = cx * C + 200 + int(q % 624), z = cz * C + 200 + int(mix32(q) % 624), b = g.biome_at(x, z);
			float roll = h01(mix32(q + 1));
			for (const ScatterDef &d : g.hidden) {
				if (!(d.biomes >> b & 1)) continue;
				if (roll >= d.chance) { roll -= d.chance; continue; }
				Feat f = d.f;
				f.x = x; f.z = z;
				f.r = lerpf(d.f.r, d.r2, h01(mix32(q + 2))); f.H = lerpf(d.f.H, d.H2, h01(mix32(q + 3)));
				if (g.site_dist(x, z) < f.r + 300) break;
				bool built = false;
				for (const Pad &p : g.pads) if (std::abs(g.gap_x(x, p.x)) < p.r + p.edge + f.r + 60 && std::abs(z - p.z) < p.r + p.edge + f.r + 60) { built = true; break; }
				if (built) break;
				const Surface s = g.shape(x, z);
				f.base = s.h;
				float lo = s.h, hi = s.h; bool fits = s.wet <= s.h;
				const int e = int(f.kind == F_GIANT ? f.r * 0.5f : (f.kind == F_SINK ? f.r * 1.5f : f.r));
				for (int k = 0; k < 8 && fits; k++) {
					const Surface t = g.shape(imod(x + int(ROUND[k * 2][0] * e), g.W), z + int(ROUND[k * 2][1] * e));
					lo = std::min(lo, t.h); hi = std::max(hi, t.h); fits = t.wet <= t.h && t.volcano == 0;
				}
				const bool sea = f.sharp, deep = under_ground(f.kind);
				if (g.has_liquid && (sea ? hi > SEA - (f.kind == F_WRECK ? 14 : f.kind == F_BONES ? 16 : 5) || (f.kind == F_SINK && f.base < SEA - 34) : lo < SEA + 3)) fits = false;
				if (hi - lo > (deep ? 16.0f : (f.kind == F_GIANT ? 11.0f : f.kind > F_RING ? 9.0f : 8.0f))) fits = false;
				if (deep) {
					f.y = int(lo - 6 - (f.kind == F_HEART ? f.r + 3 : f.H));
					if (f.y - (f.kind == F_HEART ? f.r : 0.0f) < 12) fits = false;
				}
				if (f.kind == F_SINK) f.H = std::min(std::min(f.H, f.base - 18), f.r * 2.8f); // no steeper than one can walk
				if (f.H < 0 || (f.kind == F_SINK && f.H < 14)) fits = false;
				if (f.kind == F_GIANT && f.base + f.H * 1.1f + 12 > WH) fits = false;
				static const float DIR[8][2] = { { 1, 0 }, { 0, 1 }, { 0.7071f, 0.7071f }, { 0.7071f, -0.7071f }, { -1, 0 }, { 0, -1 }, { -0.7071f, 0.7071f }, { -0.7071f, -0.7071f } };
				if (f.kind > F_RING && f.kind != F_POOL) { const int k = int(q >> 9 & 3); f.ux = float(k == 0) - (k == 2); f.uz = float(k == 1) - (k == 3); } // built square to the blocks
				if (f.kind > F_RING && f.kind != F_POOL && deep) { fits = fits && leads_out(g, f); }
				else if (f.kind <= F_RING || f.kind == F_POOL) for (int k = 0; k < 8; k++) {
					f.ux = DIR[((q >> 9) + k) & 7][0]; f.uz = DIR[((q >> 9) + k) & 7][1];
					if (!deep || !fits || leads_out(g, f)) break;
					if (k == 7) fits = false;
				}
				if (fits) out.push_back(f);
				break;
			}
		}
	for (const Feat &f : out) if (g.feats.size() < 65000) g.feats.push_back(f);
	g.index_feats();
}

} // namespace globe
