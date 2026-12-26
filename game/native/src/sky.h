// Worlds of floating islands (Kind SKY): land hangs in the air over a closed sea of clouds, and a dark stormy ground lies below.
// The same rules as in worldgen.h: a pure function of position, and only + - * / sqrt and floor on floats.
//
// From top to bottom: islands (y 110 to 240), the cloud sea (CLOUD_LO to CLOUD_HI), the storm ground (y 12 to 66).
// Nobody sees through the clouds, so the game draws only the half the player is in (sky_mask).
#pragma once
#include "worldgen.h"

namespace globe {

constexpr int CLOUD_LO = GLOW_AT, CLOUD_HI = 86;
constexpr int SKY_CELL = 512, SKY_MINI = 256, SKY_GIANT = 64;
constexpr float NO_LAND = -9.0f;

enum SkyWhat : uint8_t { SK_MAIN, SK_MINI, SK_ROOT, SK_STEM };
struct SkySlab { int16_t bot = 0, top = -1; uint8_t biome = 0, what = SK_MAIN; };

// One block column of such a world.
struct SkyCol {
	float low = 20, t = NO_LAND; // the storm ground; how far inside a main island: 0 at its rim, towards 1 in the middle
	int16_t top = 0, bot = 0, wet = 0, low_wet = 0; // main island and the water on it, 0: none
	uint8_t biome = 0, low_biome = 0, n = 0;
	uint8_t shaft = 0; // 1: the way up along a root stem, 2: with climbing vines
	bool clear = false, plants = true;
	SkySlab more[6]; // small islands, root bridges, stems
	bool isle() const { return top > 0; }
	void add(int bot_, int top_, uint8_t b, uint8_t what) {
		if (top_ < bot_ || n >= 6) return;
		more[n++] = { int16_t(std::max(1, bot_)), int16_t(std::min(top_, WH - 12)), b, what };
	}
	// the highest ground a player can stand on under open sky, and what it is made of
	int height(uint8_t *what = nullptr) const {
		int h = int(low);
		uint8_t w = 255;
		if (isle()) { h = top; w = SK_MAIN; }
		else for (int i = 0; i < n; i++) if (more[i].top > h) { h = more[i].top; w = more[i].what; }
		if (what) *what = w;
		return h;
	}
};

struct SkyIsle {
	bool on = false;
	double x = 0, z = 0;
	float R = 0, base = 0, H = 0;
	uint32_t q = 0;
	uint8_t biome = 0, streams = 0;
	float ux[3] = {}, uz[3] = {}, wide[3] = {}, pond = 0;
	bool stem = false;
	double sx = 0, sz = 0; // the root that stands under it
	float level() const { return std::floor(base); } // of its water
};
struct SkyRoot { double x = 0, z = 0; float ux = 1, uz = 0, len = 0, ya = 0, yb = 0, sag = 0, r = 5; uint32_t q = 0; uint8_t biome = 0; };

inline SkyIsle sky_make_main(const Generator &g, int cx, int cz) {
	SkyIsle s;
	uint32_t q = hash2(imod(cx, g.W / SKY_CELL), cz, g.seed ^ 11001);
	s.q = q;
	s.x = cx * double(SKY_CELL) + 120 + 272 * h01(mix32(q + 1));
	s.z = cz * double(SKY_CELL) + 120 + 272 * h01(mix32(q + 2));
	if (s.z < 420 || s.z > g.D - 420) return s;
	const float crowd = g.n2(s.x, s.z, 2048, 1101); // open sky here, an archipelago there
	if (h01(mix32(q + 3)) > 0.80f + crowd * 0.5f) return s;
	double wx, wz;
	g.warp(s.x, s.z, wx, wz);
	s.biome = uint8_t(g.drift(wx, wz) * g.bands);
	const float size = h01(mix32(q + 4)), *L = g.biomes[s.biome].land;
	s.R = (92.0f + 118.0f * size * size) * (L[L_KARST] > 0.4f ? 0.72f : 1.0f);
	s.base = 138.0f + 30.0f * h01(mix32(q + 5)) + g.n2(s.x, s.z, 2048, 1102) * 14.0f;
	s.H = std::min(s.base - CLOUD_LO + 6.0f, 30.0f + s.R * 0.52f);
	s.on = true;
	static const float DIR[16][2] = { { 1, 0 }, { .9239f, .3827f }, { .7071f, .7071f }, { .3827f, .9239f }, { 0, 1 }, { -.3827f, .9239f }, { -.7071f, .7071f }, { -.9239f, .3827f },
		{ -1, 0 }, { -.9239f, -.3827f }, { -.7071f, -.7071f }, { -.3827f, -.9239f }, { 0, -1 }, { .3827f, -.9239f }, { .7071f, -.7071f }, { .9239f, -.3827f } };
	if (h01(mix32(q + 6)) < L[L_RIVER]) {
		s.streams = uint8_t(1 + (s.R > 110) + (s.R > 150 && (q & 16)));
		uint32_t d = mix32(q + 7) & 15;
		for (int i = 0; i < s.streams; i++) {
			s.ux[i] = DIR[d][0]; s.uz[i] = DIR[d][1];
			s.wide[i] = 2.2f + 3.6f * h01(mix32(q + 20 + i));
			d = (d + 5 + (mix32(q + 30 + i) & 3)) & 15;
		}
		s.pond = 9.0f + s.R * 0.09f * h01(mix32(q + 8));
	}
	if (h01(mix32(q + 9)) < 0.22f + L[L_CANYON]) { // here: how rooted the land is
		const uint32_t d = mix32(q + 10) & 15;
		s.stem = true;
		s.sx = s.x + DIR[d][0] * s.R * 0.42f; s.sz = s.z + DIR[d][1] * s.R * 0.42f;
	}
	return s;
}
// Small islands: beside the large ones, above them, or on their own.
inline SkyIsle sky_make_mini(const Generator &g, int cx, int cz, const SkyIsle *mains, int n) {
	SkyIsle s;
	uint32_t q = hash2(imod(cx, g.W / SKY_MINI), cz, g.seed ^ 12002);
	s.q = q;
	s.x = cx * double(SKY_MINI) + 56 + 144 * h01(mix32(q + 1));
	s.z = cz * double(SKY_MINI) + 56 + 144 * h01(mix32(q + 2));
	if (s.z < 300 || s.z > g.D - 300) return s;
	double wx, wz;
	g.warp(s.x, s.z, wx, wz);
	s.biome = uint8_t(g.drift(wx, wz) * g.bands);
	if (h01(mix32(q + 3)) > g.biomes[s.biome].isles) return s;
	const float size = h01(mix32(q + 4));
	s.R = 13.0f + 34.0f * size * size;
	s.H = s.R * (0.85f + 0.5f * h01(mix32(q + 6)));
	s.base = 124.0f + 74.0f * h01(mix32(q + 5));
	for (int i = 0; i < n; i++) { // not inside a large one: over it, or beside it
		const SkyIsle &m = mains[i];
		if (!m.on) continue;
		const float dx = float(s.x - m.x), dz = float(s.z - m.z), d = std::sqrt(dx * dx + dz * dz);
		if (d > m.R * 1.35f + s.R) continue;
		s.biome = m.biome;
		if (s.base + 10 > m.base - m.H * 0.6f && s.base - s.H < m.base + 40.0f) s.base = m.base + 42.0f + s.H + 14.0f * h01(mix32(q + 7));
	}
	s.on = s.base + 8 < 226.0f && s.base - s.H > CLOUD_LO - 4.0f;
	return s;
}
inline void sky_link(const Generator &g, const SkyIsle &a, const SkyIsle &b, uint32_t q, std::vector<SkyRoot> &out) {
	if (!a.on || !b.on) return;
	const float dx = float(b.x - a.x), dz = float(b.z - a.z), len = std::sqrt(dx * dx + dz * dz), gap = len - (a.R + b.R) * 0.8f;
	const float will = std::max(g.biomes[a.biome].land[L_CANYON], g.biomes[b.biome].land[L_CANYON]);
	if (gap > 240.0f || gap < 8.0f || h01(q) > 0.42f + will) return;
	SkyRoot r;
	r.ux = dx / len; r.uz = dz / len;
	const float in_a = a.R * 0.5f, in_b = b.R * 0.5f;
	r.x = a.x + r.ux * in_a; r.z = a.z + r.uz * in_a;
	r.len = len - in_a - in_b;
	r.ya = a.base - 3.0f; r.yb = b.base - 3.0f;
	r.sag = 6.0f + gap * 0.10f * (0.4f + h01(mix32(q + 1)));
	r.r = 4.6f + 2.6f * h01(mix32(q + 2)) + will * 1.5f;
	r.q = q;
	r.biome = a.biome;
	out.push_back(r);
}

// Everything that can reach into a 512 block cell, remembered for the last few cells asked for.
struct SkyNear {
	const Generator *g = nullptr;
	uint32_t seed = 0;
	int cx = 0, cz = 0;
	SkyIsle mains[9];
	std::vector<SkyIsle> minis;
	std::vector<SkyRoot> roots;
};
inline const SkyNear &sky_near(const Generator &g, int cx, int cz) {
	thread_local SkyNear memo[64];
	SkyNear &m = memo[(uint32_t(cx) * 5u + uint32_t(cz) * 23u) & 63];
	if (m.g == &g && m.seed == g.seed && m.cx == cx && m.cz == cz) return m;
	m.g = &g; m.seed = g.seed; m.cx = cx; m.cz = cz;
	SkyIsle wide[25];
	for (int i = 0; i < 25; i++) wide[i] = sky_make_main(g, cx + i % 5 - 2, cz + i / 5 - 2);
	for (int i = 0; i < 9; i++) m.mains[i] = wide[(i / 3 + 1) * 5 + i % 3 + 1];
	m.minis.clear();
	m.roots.clear();
	for (int z = -1; z <= 2; z++)
		for (int x = -1; x <= 2; x++) {
			SkyIsle s = sky_make_mini(g, cx * 2 + x, cz * 2 + z, wide, 25);
			if (s.on) m.minis.push_back(s);
		}
	for (int z = 0; z < 4; z++)
		for (int x = 0; x < 4; x++) {
			const SkyIsle &a = wide[z * 5 + x];
			sky_link(g, a, wide[z * 5 + x + 1], mix32(a.q + 40), m.roots);
			sky_link(g, a, wide[(z + 1) * 5 + x], mix32(a.q + 41), m.roots);
		}
	return m;
}

// The storm ground under the clouds.
inline void sky_low(const Generator &g, int x, int z, SkyCol &c) {
	const double fx = x + 0.5, fz = z + 0.5;
	const int n = int(g.biomes.size()) - g.bands;
	c.low = 26; c.low_biome = uint8_t(g.bands);
	if (n <= 0) return;
	const double wx = fx + g.n2(fx, fz, 128, 1203) * 50.0, wz = fz + g.n2(fx, fz, 128, 1204) * 50.0;
	const float at = clampf(g.n2(wx, wz, 2048, 1201) * 0.75f + g.n2(wx, wz, 512, 1202) * 0.4f + 0.5f, 0.0f, 0.999f) * n;
	const int b = int(at);
	const float f = at - b;
	float L[L_N] = {}, to = 0;
	int o = b;
	if (f < 0.15f && b > 0) { o = b - 1; to = 0.5f - f / 0.3f; }
	else if (f > 0.85f && b < n - 1) { o = b + 1; to = 0.5f - (1 - f) / 0.3f; }
	g.add_land(g.bands + b, fx, fz, 1 - to, L);
	if (to > 0) g.add_land(g.bands + o, fx, fz, to, L);
	const float n1024 = g.n2(fx, fz, 1024, 1205), n256 = g.n2(fx, fz, 256, 1206), n64 = g.n2(fx, fz, 64, 1207), n32 = g.n2(fx, fz, 32, 1208);
	float h = 30.0f + n1024 * 9.0f + n256 * 7.0f + n64 * (2.0f + 11.0f * L[L_ROUGH]) + n32 * (0.8f + 4.0f * L[L_ROUGH]);
	if (L[L_STEP] > 0.01f) { const float t = h / 5.0f, s = std::floor(t); h = lerpf(h, (s + smooth(0.6f, 1.0f, t - s)) * 5.0f, L[L_STEP]); }
	if (L[L_SPIRE] > 0.01f) h += L[L_SPIRE] * (g.pillars(fx, fz, 64, 1210, 0.5f, 7, 15, 16, 62, true) + g.pillars(fx, fz, 32, 1211, 0.35f, 3, 7, 6, 24, true));
	if (L[L_HEX] > 0.01f) h += L[L_HEX] * std::floor(g.hexes(fx, fz, 1212) * 5.0f) * 2.0f;
	if (L[L_CRACK] > 0.01f) h -= L[L_CRACK] * (1.0f - smooth(0.012f, 0.05f, std::fabs(g.n2(fx, fz, 256, 1213) * 0.8f + n64 * 0.24f))) * 14.0f;
	h = clampf(h, 9.0f, 92.0f);
	if (L[L_RIVER] > 0.3f) { // pools that glow in the dark
		const float level = 25.0f;
		if (h < level + 1.0f) { c.low_wet = int16_t(level); h = std::min(h, level - 1.0f - (level - h) * 0.4f); }
	}
	c.low = h;
	c.low_biome = uint8_t(g.bands + b);
}

// How far inside a main island a place is, and in which.
inline float sky_inside(const Generator &g, const SkyNear &m, double fx, double fz, const SkyIsle *&isle) {
	float best = NO_LAND, second = NO_LAND, warp = 0;
	bool warped = false;
	isle = nullptr;
	for (const SkyIsle &s : m.mains) {
		if (!s.on) continue;
		const float dx = float(fx - s.x), dz = float(fz - s.z), d2 = dx * dx + dz * dz, far_ = s.R * 1.62f;
		if (d2 > far_ * far_) continue;
		if (!warped) { warped = true; warp = g.n2(fx, fz, 128, 1301) * 0.42f + g.n2(fx, fz, 64, 1302) * 0.16f + g.n2(fx, fz, 16, 1303) * 0.05f + g.n2(fx, fz, 8, 1304) * 0.02f; }
		const float t = 1.0f - std::sqrt(d2) / s.R - warp;
		if (t > best) { second = best; best = t; isle = &s; }
		else if (t > second) second = t;
	}
	// where two meet, a deep gap stays between them
	return second > -0.06f ? std::min(best, best - second - 0.06f) : best;
}
// How far from the water of an island, in blocks. Below 0: in it.
inline float sky_stream(const Generator &g, const SkyIsle &s, double fx, double fz) {
	if (!s.streams) return 999;
	const float dx = float(fx - s.x), dz = float(fz - s.z);
	float d = std::sqrt(dx * dx + dz * dz) - s.pond + g.n2(fx, fz, 16, 1311) * 4.0f;
	const float bend = g.n2(fx, fz, 64, 1312) * 13.0f;
	for (int i = 0; i < s.streams; i++) {
		const float u = dx * s.ux[i] + dz * s.uz[i];
		if (u < 0) continue;
		const float ease = clampf(u * 0.03f, 0.0f, 1.0f);
		d = std::min(d, std::fabs(dx * s.uz[i] - dz * s.ux[i] + bend * ease) - s.wide[i]);
	}
	return d;
}

inline SkyCol sky_at(const Generator &g, int x, int z, bool ground = true) {
	SkyCol c;
	const double fx = x + 0.5, fz = z + 0.5;
	const SkyNear &m = sky_near(g, int(std::floor(fx / SKY_CELL)), int(std::floor(fz / SKY_CELL)));
	if (ground) sky_low(g, x, z, c);
	const SkyIsle *s = nullptr;
	c.t = sky_inside(g, m, fx, fz, s);
	if (s && c.t > 0) {
		const float t = c.t, *L = g.biomes[s->biome].land;
		const float n256 = g.n2(fx, fz, 256, 1321), n64 = g.n2(fx, fz, 64, 1322), n32 = g.n2(fx, fz, 32, 1323), n8 = g.n2(fx, fz, 8, 1324);
		c.biome = s->biome;
		// the land on top
		const float in = smooth(0.0f, 0.32f, t), deep = smooth(0.12f, 0.5f, t);
		float up = std::max(0.0f, 2.5f + n64 * 3.0f + L[L_ROUGH] * (7.0f + n256 * 16.0f + n64 * 11.0f + n32 * 3.5f)) * in;
		if (L[L_ALP] > 0.01f) {
			const float n128 = g.n2(fx, fz, 128, 1325), a = clampf(1.0f - std::fabs(n128 + n32 * 0.12f) * 2.5f, 0, 1), b = clampf(1.0f - std::fabs(n64 + n32 * 0.3f) * 2.3f, 0, 1);
			up += L[L_ALP] * deep * (a * a * 40.0f + a * b * 17.0f);
		}
		if (L[L_KARST] > 0.01f) up += L[L_KARST] * deep * g.pillars(fx, fz, 64, 1326, 0.5f, 7, 16, 12, 38, false);
		if (L[L_SPIRE] > 0.01f) up += L[L_SPIRE] * deep * g.pillars(fx, fz, 32, 1327, 0.4f, 4, 9, 8, 34, true);
		if (L[L_STEP] > 0.01f) { const float q = up / 5.0f, f = std::floor(q); up = lerpf(up, (f + smooth(0.62f, 1.0f, q - f)) * 5.0f, L[L_STEP]); }
		up -= (1.0f - smooth(0.0f, 0.05f, t)) * 1.4f;
		float h = s->base + up;
		const float w = sky_stream(g, *s, fx, fz);
		if (w < 26.0f) {
			const float lev = s->level(), k = smooth(0.5f, 24.0f, w);
			h = lerpf(lev + 0.5f, std::max(h, lev + 0.5f), k);
			if (w < 0) { h = lev - 1.0f - std::min(3.0f, -w * 0.8f); c.wet = int16_t(lev - 0.5f); }
			c.clear = w < 3.0f;
		}
		c.top = int16_t(clampf(h, 100.0f, 222.0f));
		// the underside: a short cliff, then steps going down to a point, with teeth of rock
		const float u = std::min(1.0f, t * 1.12f);
		float dep = 4.0f + s->H * (0.24f * smooth(0.0f, 0.10f, t) + 0.76f * u * (0.62f + 0.38f * u));
		dep += std::max(0.0f, n32 + 0.04f) * s->H * 0.42f * std::min(1.0f, t * 3.0f);
		const float q = dep / 9.0f, f = std::floor(q);
		dep = (f + smooth(0.45f, 0.9f, q - f)) * 9.0f;
		dep += std::max(0.0f, g.n2(fx, fz, 16, 1331) - 0.06f) * 30.0f * std::min(1.0f, t * 5.0f) + std::max(0.0f, n8) * 5.0f;
		c.bot = int16_t(clampf(std::min(s->base - dep, float(c.top - 4)), CLOUD_LO - 12.0f, 230.0f));
	}
	for (const SkyIsle &i : m.minis) {
		const float dx = float(fx - i.x), dz = float(fz - i.z), d2 = dx * dx + dz * dz;
		if (d2 > i.R * i.R * 1.9f) continue;
		const float t = 1.0f - std::sqrt(d2) / i.R - g.n2(fx, fz, 32, 1341) * 0.36f - g.n2(fx, fz, 8, 1342) * 0.10f;
		if (t <= 0) continue;
		const float up = g.n2(fx, fz, 32, 1343) * 3.0f + smooth(0.0f, 0.5f, t) * (3.0f + i.R * 0.08f);
		float dep = 2.0f + t * i.H * (0.95f + 0.4f * g.n2(fx, fz, 16, 1344)) + std::max(0.0f, g.n2(fx, fz, 8, 1345)) * 12.0f * t;
		const float q = dep / 5.0f, f = std::floor(q);
		dep = (f + smooth(0.4f, 0.9f, q - f)) * 5.0f;
		int top = int(i.base + up), bot = std::min(top - 1, int(i.base - dep));
		if (c.isle() && top > c.bot - 3 && bot < c.top + 9) continue;
		c.add(bot, top, i.biome, SK_MINI);
	}
	for (const SkyRoot &r : m.roots) {
		const float dx = float(fx - r.x), dz = float(fz - r.z), u = dx * r.ux + dz * r.uz;
		if (u < 0 || u > r.len) continue;
		float w = dx * r.uz - dz * r.ux;
		if (std::fabs(w) > r.r + 20.0f) continue;
		const float k = u / r.len, mid = 4.0f * k * (1.0f - k);
		w += g.n2(fx, fz, 64, 1351) * 13.0f * std::min(1.0f, mid * 2.0f);
		const float y = lerpf(r.ya, r.yb, k) - r.sag * mid;
		const float r1 = lerpf(r.r * 1.25f, r.r * 0.72f, mid);
		int b1 = 999, t1 = -1;
		if (std::fabs(w) < r1) { const float e = std::sqrt(r1 * r1 - w * w); t1 = int(y + e * 0.55f); b1 = int(y - e); }
		// a second strand winds around the first
		const float w2 = w - g.n2(double(u), double(r.q & 1023) + 0.5, 32, 1352) * 13.0f, r2 = r1 * 0.55f;
		if (std::fabs(w2) < r2) {
			const float e = std::sqrt(r2 * r2 - w2 * w2), y2 = y + g.n2(double(u), double(r.q >> 10 & 1023) + 0.5, 32, 1353) * 9.0f;
			const int t2 = int(y2 + e), b2 = int(y2 - e);
			if (t1 < 0) { t1 = t2; b1 = b2; }
			else if (t2 >= b1 - 1 && b2 <= t1 + 1) { t1 = std::max(t1, t2); b1 = std::min(b1, b2); }
			else if (!c.isle()) c.add(b2, t2, r.biome, SK_ROOT);
		}
		if (t1 < 0) continue;
		if (c.isle()) { if (b1 >= c.bot && t1 <= c.top) continue; if (t1 > c.top) t1 = c.top; if (b1 > c.bot) continue; t1 = c.bot - 1; if (b1 > t1) continue; }
		c.add(b1, t1, r.biome, SK_ROOT);
	}
	if (ground)
		for (const SkyIsle &i : m.mains) {
			if (!i.on || !i.stem) continue;
			const float dx = float(fx - i.sx), dz = float(fz - i.sz), d2 = dx * dx + dz * dz;
			if (d2 > 19.0f * 19.0f || !c.isle() || s != &i || c.t < 0.12f) continue;
			const float d = std::sqrt(d2) + g.n2(fx, fz, 8, 1361) * 1.6f, core = 5.2f;
			const int low = int(c.low);
			if (std::fabs(dz) < 2.0f && dx > 0 && std::sqrt(d2) >= core - 0.6f && std::sqrt(d2) < core + 2.6f) { c.shaft = std::sqrt(d2) < core + 0.5f ? 2 : 1; c.clear = true; continue; }
			if (d < core) { c.add(low - 3, c.bot - 1, i.biome, SK_STEM); c.clear = true; continue; }
			// it spreads into feet below and into branches above
			const float ridge = 0.55f + 0.45f * g.n2(fx, fz, 8, 1362), out = clampf(1.0f - (d - core) / 12.0f, 0.0f, 1.0f);
			const int foot = int(out * out * 26.0f * ridge), arm = int(out * out * 20.0f * ridge);
			if (foot > 0) c.add(low - 2, low + foot, i.biome, SK_STEM);
			if (arm > 0 && c.bot - arm > low + foot + 4) c.add(c.bot - arm, c.bot - 1, i.biome, SK_STEM);
			if (d < 13.0f) c.clear = true;
		}
	return c;
}

// What the rest of the game asks for: the highest ground here.
inline Surface sky_shape(const Generator &g, int x, int z) {
	Surface s;
	SkyCol c = sky_at(g, x, z);
	uint8_t what;
	s.h = float(c.height(&what));
	s.wet = c.isle() ? c.wet : (what == 255 ? c.low_wet : 0);
	s.clear = c.clear || what == SK_ROOT || what == SK_STEM;
	s.biome = c.isle() ? c.biome : (c.n && what != 255 ? c.more[0].biome : c.low_biome);
	if (what == SK_ROOT || what == SK_STEM) s.paint = g.sky_root;
	s.solid = true;
	if (c.isle() && !g.pads.empty()) g.level_pads(x, z, s.h, s);
	return s;
}
// The landscape a place belongs to, also between the islands. low: under the clouds.
inline int sky_biome(const Generator &g, int x, int z, bool low) {
	SkyCol c;
	if (low) { sky_low(g, x, z, c); return c.low_biome; }
	const double fx = x + 0.5, fz = z + 0.5;
	const SkyIsle *s = nullptr;
	const float t = sky_inside(g, sky_near(g, int(std::floor(fx / SKY_CELL)), int(std::floor(fz / SKY_CELL))), fx, fz, s);
	if (s && t > -0.2f) return s->biome;
	double wx, wz;
	g.warp(fx, fz, wx, wz);
	return int(g.drift(wx, wz) * g.bands);
}
// All floating pieces over a place, for the distant view.
inline int sky_slabs(const Generator &g, int x, int z, SkySlab out[7], bool small) {
	SkyCol c = sky_at(g, x, z, false);
	int n = 0;
	if (c.isle()) out[n++] = { c.bot, std::max(c.top, c.wet), c.biome, SK_MAIN };
	if (small) for (int i = 0; i < c.n; i++) out[n++] = c.more[i];
	return n;
}

// ---------------------------------------------------------------- giant trees: far too wide for Generator::tree
struct SkyBlob { float x, y, z, r, up, down; };
struct SkyGiant { bool on = false; int x = 0, y = 0, z = 0, h = 0, wide = 2, n = 0; uint16_t log = 0, leaves = 0; float reach = 0; SkyBlob b[9]; int key[2] = { 1 << 30, 0 }; const Generator *g = nullptr; uint32_t seed = 0; };
inline const SkyGiant &sky_giant(const Generator &g, int cx, int cz) { // cell of SKY_GIANT blocks, not wrapped
	thread_local SkyGiant memo[256];
	SkyGiant &t = memo[(uint32_t(cx) * 7u + uint32_t(cz) * 131u) & 255];
	if (t.g == &g && t.seed == g.seed && t.key[0] == cx && t.key[1] == cz) return t;
	t = SkyGiant();
	t.g = &g; t.seed = g.seed; t.key[0] = cx; t.key[1] = cz;
	Rng r{ hash2(imod(cx, g.W / SKY_GIANT), cz, g.seed ^ 13003) };
	const int x = cx * SKY_GIANT + 8 + r.range(SKY_GIANT - 16), z = cz * SKY_GIANT + 8 + r.range(SKY_GIANT - 16);
	const float roll = r.f();
	if (roll > g.sky_giants) return t;
	SkyCol c = sky_at(g, x, z, false);
	if (!c.isle() || c.t < 0.07f || c.clear) return t;
	const BiomeDef &b = g.biomes[c.biome];
	if (!b.giant_log || roll > b.giant) return t;
	for (int k = 0; k < 4; k++) { SkyCol e = sky_at(g, x + (k & 1 ? 4 : -4), z + (k & 2 ? 4 : -4), false); if (std::abs(e.top - c.top) > 3) return t; }
	t.on = true;
	t.x = x; t.y = c.top + 1; t.z = z; t.log = b.giant_log; t.leaves = b.giant_leaves;
	const float size = 0.75f + 0.5f * r.f();
	t.h = int(13 + 9 * size + r.range(4));
	t.wide = size > 1.05f ? 3 : 2;
	auto blob = [&](float bx, float by, float bz, float rad) {
		if (t.n >= 9) return;
		t.b[t.n++] = { bx, by, bz, rad, rad * 0.62f, rad * 0.30f };
		const float ax = bx - x, az = bz - z;
		t.reach = std::max(t.reach, std::sqrt(ax * ax + az * az) + rad + 2);
	};
	blob(x + 0.5f, t.y + t.h + 0.5f, z + 0.5f, 7.0f * size);
	static const float DIR[8][2] = { { 1, 0 }, { .7071f, .7071f }, { 0, 1 }, { -.7071f, .7071f }, { -1, 0 }, { -.7071f, -.7071f }, { 0, -1 }, { .7071f, -.7071f } };
	const int arms = 5 + r.range(3), d0 = r.range(8);
	for (int k = 0; k < arms; k++) {
		const int d = (d0 + k * 8 / arms) & 7;
		const float out = (7.0f + 5.0f * r.f()) * size;
		blob(x + 0.5f + DIR[d][0] * out, t.y + t.h * (0.62f + 0.32f * r.f()), z + 0.5f + DIR[d][1] * out, (4.2f + 2.6f * r.f()) * size);
	}
	return t;
}
inline float sky_blob(const SkyBlob &b, float dx, float dy, float dz) { const float e = dy > 0 ? dy / b.up : dy / b.down; return (dx * dx + dz * dz) / (b.r * b.r) + e * e; }
inline void sky_plant_giant(const SkyGiant &t, const Generator::Brush &w, int bx, int bz) {
	// limbs from the trunk to every crown, thinner towards the end
	auto beam = [&](float x0, float y0, float z0, float x1, float y1, float z1, float r0, float r1) {
		const float dx = x1 - x0, dy = y1 - y0, dz = z1 - z0;
		const int n = int(std::sqrt(dx * dx + dy * dy + dz * dz) * 1.4f) + 1;
		for (int i = 0; i <= n; i++) {
			const float k = float(i) / n, r = lerpf(r0, r1, k), px = x0 + dx * k, pz = z0 + dz * k, py = y0 + dy * k - 1.2f * 4 * k * (1 - k);
			for (int y = int(std::floor(py - r)); y <= int(std::floor(py + r)); y++)
				for (int z = int(std::floor(pz - r)); z <= int(std::floor(pz + r)); z++)
					for (int x = int(std::floor(px - r)); x <= int(std::floor(px + r)); x++) {
						const float ax = x + 0.5f - px, ay = y + 0.5f - py, az = z + 0.5f - pz;
						if (ax * ax + ay * ay + az * az <= r * r + 0.3f) w.put(x - bx, y, z - bz, t.log, true);
					}
		}
	};
	const float cx = t.x + 0.5f, cz = t.z + 0.5f, thick = t.wide * 0.8f;
	const float lean = h01(hash2(t.x, t.z, 77)) * 3 - 1.5f;
	beam(cx, t.y - 3.0f, cz, cx + lean, t.y + t.h * 0.55f, cz, thick + 0.8f, thick);
	beam(cx + lean, t.y + t.h * 0.55f, cz, t.b[0].x, t.b[0].y, t.b[0].z, thick, thick * 0.5f);
	for (int k = 0; k < 5; k++) { // roots that hold on to the ground
		static const float DIR[5][2] = { { 1, .2f }, { .1f, 1 }, { -1, .4f }, { -.5f, -1 }, { .7f, -.8f } };
		beam(cx, t.y + 1.5f, cz, cx + DIR[k][0] * (thick + 3.2f), t.y - 1.0f, cz + DIR[k][1] * (thick + 3.2f), thick * 0.55f, 0.5f);
	}
	for (int i = 1; i < t.n; i++) beam(cx + lean * 0.8f, t.y + t.h * (0.40f + 0.04f * (i & 3)), cz, t.b[i].x, t.b[i].y, t.b[i].z, thick * 0.55f, 0.55f);
	for (int i = 0; i < t.n; i++) {
		const SkyBlob &b = t.b[i];
		for (int z = std::max(bz, int(std::floor(b.z - b.r))); z <= std::min(bz + CS - 1, int(std::floor(b.z + b.r))); z++)
			for (int x = std::max(bx, int(std::floor(b.x - b.r))); x <= std::min(bx + CS - 1, int(std::floor(b.x + b.r))); x++)
				for (int y = int(std::floor(b.y - b.down)); y <= int(std::floor(b.y + b.up)); y++) {
					const float e = sky_blob(b, x + 0.5f - b.x, y + 0.5f - b.y, z + 0.5f - b.z);
					if (e > 1.0f || (e > 0.86f && (hash3(x >> 1, y >> 1, z >> 1, 9) & 3) == 0)) continue;
					w.put(x - bx, y, z - bz, t.leaves, false);
				}
	}
}
// The crown over one place, for the distant view.
inline bool sky_crown(const Generator &g, int x, int z, int &bot, int &top, uint16_t &leaves) {
	const int cx = int(std::floor(x / double(SKY_GIANT))), cz = int(std::floor(z / double(SKY_GIANT)));
	bot = 999; top = -1;
	for (int k = 0; k < 9; k++) {
		const SkyGiant &t = sky_giant(g, cx + k % 3 - 1, cz + k / 3 - 1);
		if (!t.on) continue;
		const float ax = float(x - t.x), az = float(z - t.z);
		if (ax * ax + az * az > t.reach * t.reach) continue;
		for (int i = 0; i < t.n; i++) {
			const SkyBlob &b = t.b[i];
			const float dx = x + 0.5f - b.x, dz = z + 0.5f - b.z, e = 1.0f - (dx * dx + dz * dz) / (b.r * b.r);
			if (e <= 0) continue;
			const float s = std::sqrt(e);
			top = std::max(top, int(b.y + b.up * s)); bot = std::min(bot, int(b.y - b.down * s));
			leaves = t.leaves;
		}
	}
	return top >= bot;
}

// ---------------------------------------------------------------- wind and waterfalls
struct SkyVent { double x, z; float low, high; }; // the ground it stands on, and how far up its wind carries
struct SkyFall { double x, z; float ux, uz, wide, top; }; // where water leaves an island, and which way
// Walks from the middle of an island outwards. Returns how far its rim is, or -1.
inline float sky_rim(const Generator &g, const SkyIsle &s, float ux, float uz, bool water, double &x, double &z) {
	for (float u = s.R * 0.45f; u < s.R * 1.7f; u += 1.0f) {
		float side = 0;
		x = s.x + ux * u; z = s.z + uz * u;
		if (water) // the stream bends: find its middle
			for (int k = 0; k < 4; k++) { side = -g.n2(x, z, 64, 1312) * 13.0f * clampf(u * 0.03f, 0.0f, 1.0f); x = s.x + ux * u + uz * side; z = s.z + uz * u - ux * side; }
		const SkyIsle *in = nullptr;
		const float t = sky_inside(g, sky_near(g, int(std::floor(x / SKY_CELL)), int(std::floor(z / SKY_CELL))), x, z, in);
		if (t <= 0) return u;
		if (in && (in->x != s.x || in->z != s.z)) return -1;
	}
	return -1;
}
inline void sky_vents(const Generator &g, double x, double z, float r, std::vector<SkyVent> &out) {
	thread_local struct { const Generator *g = nullptr; uint32_t seed = 0; int cx = 0, cz = 0; bool on = false; SkyVent v; } memo[64];
	const int x0 = int(std::floor((x - r - 330) / SKY_CELL)), x1 = int(std::floor((x + r + 330) / SKY_CELL)), z0 = int(std::floor((z - r - 330) / SKY_CELL)), z1 = int(std::floor((z + r + 330) / SKY_CELL));
	for (int cz = z0; cz <= z1; cz++)
		for (int cx = x0; cx <= x1; cx++) {
			auto &m = memo[(uint32_t(cx) * 5u + uint32_t(cz) * 23u) & 63];
			if (m.g != &g || m.seed != g.seed || m.cx != cx || m.cz != cz) {
				m.g = &g; m.seed = g.seed; m.cx = cx; m.cz = cz; m.on = false;
				const SkyIsle s = sky_make_main(g, cx, cz);
				static const float DIR[8][2] = { { 1, 0 }, { .7071f, .7071f }, { 0, 1 }, { -.7071f, .7071f }, { -1, 0 }, { -.7071f, -.7071f }, { 0, -1 }, { .7071f, -.7071f } };
				for (int k = 0; s.on && k < 8 && !m.on; k++) {
					const float *d = DIR[(mix32(s.q + 50) + k * 3) & 7];
					double px, pz;
					if (sky_rim(g, s, d[0], d[1], false, px, pz) < 0) continue;
					const int vx = int(std::floor(px + d[0] * 7)), vz = int(std::floor(pz + d[1] * 7));
					bool free = true;
					for (int i = 0; i < 9 && free; i++) { const SkyCol c = sky_at(g, vx + (i % 3 - 1) * 4, vz + (i / 3 - 1) * 4, false); free = !c.isle() && c.n == 0; }
					SkyCol c;
					sky_low(g, vx, vz, c);
					if (!free || c.low > CLOUD_LO - 14 || c.low_wet) continue;
					m.on = true;
					m.v = { double(vx), double(vz), std::floor(c.low), s.base + 9.0f };
				}
			}
			if (m.on && std::fabs(m.v.x - x) <= r && std::fabs(m.v.z - z) <= r) out.push_back(m.v);
		}
}
inline void sky_falls(const Generator &g, double x, double z, float r, std::vector<SkyFall> &out) {
	const int x0 = int(std::floor((x - r - 330) / SKY_CELL)), x1 = int(std::floor((x + r + 330) / SKY_CELL)), z0 = int(std::floor((z - r - 330) / SKY_CELL)), z1 = int(std::floor((z + r + 330) / SKY_CELL));
	for (int cz = z0; cz <= z1; cz++)
		for (int cx = x0; cx <= x1; cx++) {
			const SkyIsle s = sky_make_main(g, cx, cz);
			if (!s.on) continue;
			for (int i = 0; i < s.streams; i++) {
				double px, pz;
				if (sky_rim(g, s, s.ux[i], s.uz[i], true, px, pz) < 0) continue;
				if ((px - x) * (px - x) + (pz - z) * (pz - z) < r * r) out.push_back({ px, pz, s.ux[i], s.uz[i], s.wide[i], s.level() });
			}
		}
}

// ---------------------------------------------------------------- one column of 32x32 blocks
inline void sky_land(const Generator &g, std::vector<uint16_t> &b, const int bx, const int bz) {
	constexpr int M = CS + 2;
	static thread_local std::vector<SkyCol> cols(M * M);
	int lo = 999, hi = 0;
	for (int z = 0; z < M; z++)
		for (int x = 0; x < M; x++) {
			SkyCol &c = cols[x + z * M];
			c = sky_at(g, bx + x - 1, std::min(g.D - 1, std::max(0, bz + z - 1)));
			if (c.isle() && c.top - c.bot > 16) { lo = std::min(lo, int(c.bot)); hi = std::max(hi, int(c.top)); }
		}
	auto C = [&](int x, int z) -> SkyCol & { return cols[x + 1 + (z + 1) * M]; };
	if (!g.pads.empty())
		for (int z = -1; z <= CS; z++)
			for (int x = -1; x <= CS; x++) {
				SkyCol &c = C(x, z);
				if (!c.isle()) continue;
				Surface s;
				s.wet = c.wet;
				float h = c.top + 0.5f;
				g.level_pads(imod(bx + x, g.W), std::min(g.D - 1, std::max(0, bz + z)), h, s);
				c.top = int16_t(std::max(h, c.bot + 3.0f)); c.wet = s.wet; c.clear = c.clear || s.clear; c.plants = s.plants;
			}
	// Caves in the large islands: tunnels where two sheets of noise are both near zero, worked out on a coarse grid.
	constexpr int G = 9;
	const int y0 = lo >> 2, gh = hi > lo ? (hi >> 2) - y0 + 2 : 0;
	static thread_local std::vector<float> c1, c2;
	c1.resize(size_t(G) * G * gh); c2.resize(c1.size());
	for (int y = 0; y < gh; y++)
		for (int z = 0; z < G; z++)
			for (int x = 0; x < G; x++) {
				const double wx = bx + x * 4, wy = (y + y0) * 4.0, wz = bz + z * 4;
				const size_t i = size_t(y) * G * G + z * G + x;
				const float fine = g.n3(wx, wy, wz, 8, 1402);
				c1[i] = g.n3(wx, wy * 1.5, wz, 32, 1401) + 0.32f * fine;
				c2[i] = g.n3(wx, wy * 1.5, wz, 32, 1403) - 0.28f * fine;
			}
	const CaveDef *hang = nullptr;
	for (const CaveDef &c : g.caves) if (!c.hangs.empty()) { hang = &c; break; }
	auto fill = [&](int x, int z, int bot, int top, uint8_t biome, int slope, bool wet, uint16_t bed) {
		const BiomeDef &bd = g.biomes[biome];
		const int wx = bx + x, wz = bz + z, soil = 3 + int(hash2(wx, wz, g.seed ^ 31) % 2);
		Surface s;
		s.biome = biome;
		uint16_t t, u;
		g.top_blocks(s, imod(wx, g.W), wz, top, slope, t, u);
		if (wet) t = u = bed;
		const int wob = bd.strata.empty() ? 0 : int((g.n2(wx, wz, 256, 41) + 1.0f) * 7.0f);
		uint16_t *p = &b[sidx(x, 0, z)];
		for (int y = bot; y <= top; y++) {
			uint16_t id = bd.strata.empty() ? bd.rock : bd.strata[size_t(y + wob) / 3 % bd.strata.size()];
			if (y == top) id = t;
			else if (y > top - soil && y > bot + 1) id = u;
			p[size_t(y) * CS * CS] = id;
		}
	};
	auto slope_of = [&](int x, int z, bool low) {
		const SkyCol &c = C(x, z);
		int s = 0;
		for (const SkyCol *n : { &C(x - 1, z), &C(x + 1, z), &C(x, z - 1), &C(x, z + 1) })
			if (low) s = std::max(s, std::abs(int(n->low) - int(c.low)));
			else if (n->isle()) s = std::max(s, std::abs(n->top - c.top));
		return s;
	};
	for (int z = 0; z < CS; z++)
		for (int x = 0; x < CS; x++) {
			const SkyCol &c = C(x, z);
			const int wx = imod(bx + x, g.W), wz = bz + z, low = int(c.low);
			uint16_t *p = &b[sidx(x, 0, z)];
			fill(x, z, 0, low, c.low_biome, slope_of(x, z, true), false, 0);
			for (int y = 0; y < 4; y++) if (y < 2 || (hash3(wx, y, wz, g.seed) & 1)) p[size_t(y) * CS * CS] = g.bedrock;
			if (g.deep) for (int y = 4; y < low - 6; y++) p[size_t(y) * CS * CS] = g.deep;
			for (int y = low + 1; y <= c.low_wet; y++) p[size_t(y) * CS * CS] = g.sky_pool ? g.sky_pool : g.water;
			if (c.isle()) {
				fill(x, z, c.bot, c.top, c.biome, slope_of(x, z, false), c.wet > c.top, g.gravel);
				for (int y = c.top + 1; y <= c.wet; y++) p[size_t(y) * CS * CS] = g.water;
				if (c.top - c.bot > 16 && c.wet == 0 && !c.clear) {
					const float tx = (x & 3) * 0.25f, tz = (z & 3) * 0.25f;
					const bool open = g.n2(bx + x + 0.5, wz + 0.5, 64, 1411) > 0.22f; // here a tunnel may reach daylight
					auto at = [&](const std::vector<float> &v, int y) {
						const float ty = (y & 3) * 0.25f, *q = &v[size_t((y >> 2) - y0) * G * G + (z >> 2) * G + (x >> 2)];
						auto sheet = [&](const float *w) { return lerpf(lerpf(w[0], w[1], tx), lerpf(w[G], w[G + 1], tx), tz); };
						return lerpf(sheet(q), sheet(q + G * G), ty);
					};
					for (int y = c.bot + (open ? 0 : 5); y <= c.top - (open ? 0 : 6); y++)
						if (std::fabs(at(c1, y)) < 0.105f && std::fabs(at(c2, y)) < 0.105f) p[size_t(y) * CS * CS] = 0;
				}
			}
			for (int i = 0; i < c.n; i++) {
				const SkySlab &s = c.more[i];
				if (s.what == SK_MINI) fill(x, z, s.bot, s.top, s.biome, 0, false, 0);
				else {
					for (int y = s.bot; y <= s.top; y++) p[size_t(y) * CS * CS] = g.sky_root;
					if (g.sky_moss && s.what == SK_ROOT && g.n2(bx + x + 0.5, wz + 0.5, 16, 1412) > 0.02f) p[size_t(s.top) * CS * CS] = g.sky_moss;
				}
			}
		}
	// ores
	for (int gz = -1; gz <= 2; gz++)
		for (int gx = -1; gx <= 2; gx++) {
			const int wx = imod(bx + gx * 16, g.W), wz = bz + gz * 16;
			const int up = sky_biome(g, wx + 8, wz + 8, false), low = sky_biome(g, wx + 8, wz + 8, true);
			for (size_t o = 0; o < g.ores.size(); o++) {
				const OreDef &od = g.ores[o];
				if (!(od.biomes >> (od.max_y < CLOUD_LO ? low : up) & 1)) continue;
				Rng r{ hash3(wx, int(o), wz, g.seed ^ 900) };
				const int cnt = int(od.per_chunk) + (r.f() < od.per_chunk - std::floor(od.per_chunk) ? 1 : 0);
				for (int k = 0; k < cnt; k++) {
					const int ox = gx * 16 + r.range(16), oz = gz * 16 + r.range(16), oy = od.min_y + r.range(od.max_y - od.min_y + 1);
					g.lode(b, ox, oy, oz, od, od.vein, Rng{ r.next() }, nullptr);
				}
			}
		}
	const Generator::Brush brush{ b, false };
	// giant trees first, so that smaller things keep out of them
	const int g0x = int(std::floor((bx - 26) / double(SKY_GIANT))), g1x = int(std::floor((bx + CS + 26) / double(SKY_GIANT))), g0z = int(std::floor((bz - 26) / double(SKY_GIANT))), g1z = int(std::floor((bz + CS + 26) / double(SKY_GIANT)));
	for (int cz = g0z; cz <= g1z; cz++)
		for (int cx = g0x; cx <= g1x; cx++) {
			const SkyGiant &t = sky_giant(g, cx, cz);
			if (t.on && t.x + t.reach >= bx && t.x - t.reach < bx + CS && t.z + t.reach >= bz && t.z - t.reach < bz + CS) sky_plant_giant(t, brush, bx, bz);
		}
	auto pick = [&](const BiomeDef &bd, float roll, int lx, int y, int lz, Rng r) {
		for (const TreeDef &t : bd.trees) {
			if (roll >= t.density) { roll -= t.density; continue; }
			g.tree(brush, lx, y, lz, t, r);
			return;
		}
	};
	for (int gz = -2; gz < CS / 4 + 2; gz++)
		for (int gx = -2; gx < CS / 4 + 2; gx++) {
			const int cx4 = imod(bx + gx * 4, g.W), cz4 = bz + gz * 4;
			Rng r{ hash2(cx4, cz4, g.seed ^ 1234) };
			const int lx = gx * 4 + r.range(4), lz = gz * 4 + r.range(4), wz = bz + lz;
			if (wz < 0 || wz >= g.D) continue;
			const float roll = r.f(), roll2 = h01(mix32(r.s ^ 77u)), roll3 = h01(mix32(r.s ^ 99u));
			if (roll >= g.sky_trees && roll2 >= g.sky_trees && roll3 >= g.sky_trees) continue; // nothing grows that densely
			const bool inside = lx >= 0 && lz >= 0 && lx < CS && lz < CS;
			SkyCol far_;
			if (!inside) far_ = sky_at(g, bx + lx, wz);
			const SkyCol &c = inside ? C(lx, lz) : far_;
			if (c.isle() && !c.clear && c.wet == 0 && c.t > 0.03f && c.plants && roll < g.biomes[c.biome].tree_total) pick(g.biomes[c.biome], roll, lx, c.top + 1, lz, r);
			for (int i = 0; i < c.n; i++) if (c.more[i].what == SK_MINI && c.more[i].top - c.more[i].bot > 5 && roll2 < g.biomes[c.more[i].biome].tree_total) pick(g.biomes[c.more[i].biome], roll2, lx, c.more[i].top + 1, lz, r);
			if (!c.shaft && c.low_wet <= int(c.low) && c.low < CLOUD_LO - 18 && roll3 < g.biomes[c.low_biome].tree_total) {
				bool stem = false;
				for (int i = 0; i < c.n; i++) stem = stem || c.more[i].what == SK_STEM;
				if (!stem) pick(g.biomes[c.low_biome], roll3, lx, int(c.low) + 1, lz, r);
			}
		}
	// plants on every piece of ground, and what hangs under the islands
	for (int z = 0; z < CS; z++)
		for (int x = 0; x < CS; x++) {
			const SkyCol &c = C(x, z);
			const int wx = imod(bx + x, g.W), wz = bz + z;
			auto sprout = [&](int h, uint8_t biome, uint32_t salt) {
				if (h >= WH - 6 || b[sidx(x, h + 1, z)]) return;
				const BiomeDef &bd = g.biomes[biome];
				const uint16_t ground = b[sidx(x, h, z)];
				if (ground != bd.top && ground != bd.under) return;
				int room = 1;
				while (room < 6 && !b[sidx(x, h + 1 + room, z)]) room++;
				g.grow(b, bd.plants, x, h + 1, z, wx, wz, room, 1, Rng{ hash2(wx, wz, g.seed ^ salt) }, false);
			};
			auto drape = [&](int bot, uint32_t salt) {
				if (!hang || bot < CLOUD_HI + 6 || !b[sidx(x, bot, z)] || b[sidx(x, bot - 1, z)]) return;
				g.grow(b, hang->hangs, x, bot - 1, z, wx, wz, 12, -1, Rng{ hash2(wx, wz, g.seed ^ salt) }, false);
			};
			if (!c.shaft) sprout(int(c.low), c.low_biome, 4321);
			if (c.low_wet > int(c.low) && !b[sidx(x, c.low_wet + 1, z)]) g.grow(b, g.biomes[c.low_biome].plants, x, c.low_wet + 1, z, wx, wz, 1, 1, Rng{ hash2(wx, wz, g.seed ^ 4323) }, true);
			if (c.isle()) {
				if (c.wet > c.top) { if (!b[sidx(x, c.wet + 1, z)]) g.grow(b, g.biomes[c.biome].plants, x, c.wet + 1, z, wx, wz, 1, 1, Rng{ hash2(wx, wz, g.seed ^ 4324) }, true); }
				else if (c.plants) sprout(c.top, c.biome, 4322);
				drape(c.bot, 4400);
			}
			for (int i = 0; i < c.n; i++) {
				if (c.more[i].what == SK_MINI) sprout(c.more[i].top, c.more[i].biome, 4325);
				if (c.more[i].what != SK_STEM) drape(c.more[i].bot, 4401);
			}
			if (c.shaft && c.isle())
				for (int y = int(c.low) + 1; y <= c.top + 3; y++) b[sidx(x, y, z)] = c.shaft == 2 && y <= c.top + 1 ? g.sky_vine : 0;
		}
	// the great vents, whose wind carries people from the ground back up to an island
	std::vector<SkyVent> vents;
	sky_vents(g, bx + CS / 2, bz + CS / 2, CS, vents);
	for (const SkyVent &v : vents)
		for (int z = -4; z <= 4; z++)
			for (int x = -4; x <= 4; x++) {
				const int lx = int(v.x) + x - bx, lz = int(v.z) + z - bz, d = x * x + z * z;
				if (lx < 0 || lz < 0 || lx >= CS || lz >= CS || d > 18) continue;
				const int h = int(v.low), rim = d > 9 ? 1 + int(hash2(int(v.x) + x, int(v.z) + z, 5) & 1) : 0;
				for (int y = 4; y <= h + rim; y++) b[sidx(lx, y, lz)] = d > 9 ? g.sky_ring : (y == h ? g.sky_vent : g.sky_ring);
				for (int y = h + rim + 1; y < CLOUD_LO + 30 && b[sidx(lx, y, lz)]; y++) b[sidx(lx, y, lz)] = 0;
			}
	for (const auto &p : g.builders) p->build(g, b, bx, bz);
}

} // namespace globe
