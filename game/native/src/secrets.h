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
		case F_GARDEN: case F_HEART: return f.r + 120; // the tunnel out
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
		case F_HEART:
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
	void chest(int dx, int y, int dz, uint16_t id, uint16_t floor) const {
		if (!id) return;
		put(dx, y - 1, dz, floor);
		put(dx, y, dz, id);
		put(dx, y + 1, dz, 0); put(dx, y + 2, dz, 0);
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
		default: break;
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
			w.chest(cx, cy, cz, f.box, f.a ? f.a : g.stone);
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
						w.put(int(std::floor(x + 0.5f)), base + 1 + y, int(std::floor(z + 0.5f)), in || eye || mouth || nose ? uint16_t(0) : f.a);
					}
			if (f.c) { float x, z; P(L * 0.86f - 3, 2, x, z); w.put(int(std::floor(x + 0.5f)), base + 2, int(std::floor(z + 0.5f)), f.c); }
			w.chest(cx, cy, cz, f.box, f.a);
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
		default: break;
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
				const bool sea = f.kind == F_SINK && f.sharp, deep = f.kind == F_GARDEN || f.kind == F_HEART;
				if (g.has_liquid && (sea ? hi > SEA - 5 || f.base < SEA - 34 : lo < SEA + 3)) fits = false;
				if (hi - lo > (deep ? 16.0f : (f.kind == F_GIANT ? 11.0f : 8.0f))) fits = false;
				if (deep) {
					f.y = int(lo - 6 - (f.kind == F_HEART ? f.r + 3 : f.H));
					if (f.y - (f.kind == F_HEART ? f.r : 0.0f) < 12) fits = false;
				}
				if (f.kind == F_SINK) f.H = std::min(std::min(f.H, f.base - 18), f.r * 2.8f); // no steeper than one can walk
				if (f.H < 0 || (f.kind == F_SINK && f.H < 14)) fits = false;
				if (f.kind == F_GIANT && f.base + f.H * 1.1f + 12 > WH) fits = false;
				static const float DIR[8][2] = { { 1, 0 }, { 0, 1 }, { 0.7071f, 0.7071f }, { 0.7071f, -0.7071f }, { -1, 0 }, { 0, -1 }, { -0.7071f, 0.7071f }, { -0.7071f, -0.7071f } };
				for (int k = 0; k < 8; k++) {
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
