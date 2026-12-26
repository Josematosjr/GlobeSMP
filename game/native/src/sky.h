// Worlds over a sea of clouds (Kind SKY). Above it lies a land as large as continents, with coasts that drop into the clouds.
// Under it lies another land, dark and closed in, with black seas, burning mountains and the rock of the upper land as its roof.
// The same rules as in worldgen.h: a pure function of position, and only + - * / sqrt and floor on floats.
//
// From top to bottom: the upper land (y 108 to 236), the cloud sea (CLOUD_LO to CLOUD_HI), the land below (y 6 to 90).
// Nobody sees through the clouds, so the game draws only the half the player is in (sky_mask). The rock of the upper land ends inside
// the clouds, so its underside is never drawn from above. Floating islands exist, but only off some coasts.
//
// Everything starts from one number, `raw`: how far inland a place is. 0 is the coast, 0.1 is about 100 blocks from it.
#pragma once
#include "worldgen.h"

namespace globe {

constexpr int CLOUD_LO = GLOW_AT, CLOUD_HI = GLOW_AT + 14;
constexpr int SKY_CELL = 512, SKY_MINI = 256, SKY_GIANT = 64, SKY_WELL = 1024;
constexpr int SKY_SEA = 24; // the black sea below
constexpr float SKY_STEP = 9.0f; // rivers fall this far where the land rises by a step
constexpr float NO_LAND = -9.0f;

enum SkyWhat : uint8_t { SK_MAIN, SK_MINI, SK_ROOT, SK_STEM, SK_ROCK, SK_BRIDGE };
enum SkyZone { SZ_LOWLAND, SZ_HIGHLAND, SZ_BELOW, SZ_BELOW_RANGE, SZ_BELOW_SHORE, SZ_N }; // where a landscape may lie, "zone" in the data
struct SkySlab { int16_t bot = 0, top = -1; uint8_t biome = 0, what = SK_MAIN; };

// One block column of such a world.
struct SkyCol {
	float low = 20, t = NO_LAND; // the land below; how far inside the upper land: 0 at its rim, 1 from about 150 blocks on
	int16_t top = 0, bot = 0, wet = 0, low_wet = 0; // the upper land and the water on it, 0: none
	int16_t tower = 999; // from this height on it is made of the landscape's crystal
	uint16_t paint = 0, low_paint = 0; // other ground: an old road, lava
	uint8_t biome = 0, low_biome = 0, n = 0;
	uint8_t shaft = 0; // 1: the way up along a root stem, 2: with climbing vines
	bool clear = false, plants = true, low_clear = false; // clear: nothing large grows here
	SkySlab more[8]; // small islands, root bridges, stems, arches
	bool isle() const { return top > 0; }
	void add(int bot_, int top_, uint8_t b, uint8_t what) {
		if (top_ < bot_ || n >= 8) return;
		more[n++] = { int16_t(std::max(1, bot_)), int16_t(std::min(top_, WH - 12)), b, what };
	}
	// the highest ground a player can stand on under open sky, and what it is made of
	int height(uint8_t *what = nullptr) const {
		int h = int(low);
		uint8_t w = 255;
		if (isle()) { h = top; w = SK_MAIN; }
		else for (int i = 0; i < n; i++) if (more[i].top > std::max(h, CLOUD_LO)) { h = more[i].top; w = more[i].what; }
		if (what) *what = w;
		return h;
	}
};

// ---------------------------------------------------------------- the upper land
inline float sky_raw(const Generator &g, double x, double z) {
	const float pole = 1.0f - smooth(300.0f, 1500.0f, float(std::min(z, g.D - z))); // open clouds at both ends of the world
	return g.n2(x, z, 32768, 2230) * 0.75f + g.n2(x, z, 8192, 1601) * 0.85f + g.n2(x, z, 2048, 1602) * 0.40f + g.n2(x, z, 512, 1603) * 0.13f + g.n2(x, z, 128, 1604) * 0.040f + g.n2(x, z, 32, 1605) * 0.010f + 0.17f - pole * 1.5f;
}
// Here and there a wide shaft goes right through the land, down to the clouds. At most one per cell of SKY_WELL blocks, well inside it.
struct SkyWell { bool on = false; double x = 0, z = 0; float R = 0; };
inline const SkyWell &sky_well(const Generator &g, double x, double z) {
	thread_local struct { const Generator *g = nullptr; uint32_t seed = 0; int cx = 0, cz = 0; SkyWell w; } memo[16];
	const int cx = int(std::floor(x / SKY_WELL)), cz = int(std::floor(z / SKY_WELL));
	auto &m = memo[(uint32_t(cx) * 3u + uint32_t(cz) * 5u) & 15];
	if (m.g == &g && m.seed == g.key() && m.cx == cx && m.cz == cz) return m.w;
	m.g = &g; m.seed = g.key(); m.cx = cx; m.cz = cz;
	const uint32_t q = hash2(imod(cx, g.W / SKY_WELL), cz, g.seed ^ 14004);
	SkyWell w;
	w.x = (cx + 0.32 + 0.36 * h01(mix32(q + 1))) * SKY_WELL; w.z = (cz + 0.32 + 0.36 * h01(mix32(q + 2))) * SKY_WELL;
	w.R = 22.0f + 24.0f * h01(mix32(q + 3)) * h01(mix32(q + 4));
	w.on = h01(q) < 0.6f && sky_raw(g, w.x, w.z) > 0.14f;
	m.w = w;
	return m.w;
}
inline float sky_edge(const Generator &g, double x, double z, float raw) { // raw, with the shafts cut out
	if (raw < 0) return raw;
	const SkyWell &w = sky_well(g, x, z);
	if (!w.on) return raw;
	const float dx = float(x - w.x), dz = float(z - w.z), d2 = dx * dx + dz * dz;
	if (d2 > (w.R + 150) * (w.R + 150)) return raw;
	return std::min(raw, (std::sqrt(d2) - w.R + g.n2(x, z, 32, 1606) * 9.0f + g.n2(x, z, 8, 1607) * 1.5f) * 0.003f);
}
inline float sky_base(const Generator &g, double x, double z, float raw) { // the height of its plains
	return std::max(113.0f, 121.0f + g.n2(x, z, 2048, 1611) * 9.0f + g.n2(x, z, 512, 1612) * 5.0f + g.n2(x, z, 64, 1613) * 0.8f + 20.0f * smooth(0.04f, 0.6f, raw));
}
inline float sky_river(const Generator &g, double x, double z) { return g.n2(x, z, 1024, 1621) * 0.72f + g.n2(x, z, 256, 1622) * 0.26f + g.n2(x, z, 64, 1623) * 0.05f; } // 0 in the middle of one
constexpr float SKY_RIVER = 0.0115f; // half its width, in the same measure
inline float sky_range(const Generator &g, double x, double z, float raw) { // 1 in the heart of a mountain range
	const float a = 1.0f - std::fabs(g.n2(x, z, 4096, 1631) * 0.72f + g.n2(x, z, 1024, 1632) * 0.42f) * 3.7f;
	return a <= 0.2f ? 0.0f : smooth(0.2f, 0.85f, a) * smooth(0.08f, 0.3f, raw);
}
// Two neighbours out of a list of landscapes, and how much of the second.
struct SkyMix { int a = 0, b = 0; float to = 0; };
inline SkyMix sky_pick(const std::vector<uint8_t> &list, float at) {
	SkyMix m;
	const int n = int(list.size());
	if (!n) return m;
	at = clampf(at, 0.0f, 0.999f) * n;
	const int i = int(at);
	const float f = at - i;
	m.a = m.b = list[i];
	if (f < 0.15f && i > 0) { m.b = list[i - 1]; m.to = 0.5f - f / 0.3f; }
	else if (f > 0.85f && i < n - 1) { m.b = list[i + 1]; m.to = 0.5f - (1 - f) / 0.3f; }
	return m;
}
// Whole regions of the world lean to one kind of landscape. What runs over the end of the list comes back in, so no kind gets more than its share.
// These numbers and the one of the coast are chosen so that the land around the ruins (41000 to 43000, 40800 to 44700) stays as it was drawn.
inline float sky_region(const Generator &g, double x, double z, uint32_t salt, float at) {
	at = clampf(at, 0.0f, 0.999f) + g.n2(x, z, 32768, salt) * 1.1f;
	at = std::fabs(at);
	return at > 0.999f ? std::max(0.0f, 1.998f - at) : at;
}
inline SkyMix sky_lowland(const Generator &g, double x, double z) {
	const double wx = x + g.n2(x, z, 128, 1645) * 50.0, wz = z + g.n2(x, z, 128, 1646) * 50.0;
	return sky_pick(g.sky_zone[SZ_LOWLAND], sky_region(g, wx, wz, 2554, g.n2(wx, wz, 4096, 1641) * 0.95f + g.n2(wx, wz, 1024, 1642) * 0.35f + 0.5f));
}
inline SkyMix sky_highland(const Generator &g, double x, double z) { return sky_pick(g.sky_zone[SZ_HIGHLAND], sky_region(g, x, z, 1944, g.n2(x, z, 4096, 1643) * 1.3f + g.n2(x, z, 512, 1644) * 0.15f + 0.5f)); }
inline void sky_blend(const Generator &g, const SkyMix &m, float w, float *L) {
	if (w <= 0) return;
	for (int k = 0; k < L_N; k++) L[k] += w * lerpf(g.biomes[m.a].land[k], g.biomes[m.b].land[k], m.to);
}
inline int sky_up_biome(const Generator &g, double x, double z, float raw, float range) { return range > 0.42f + g.n2(x, z, 64, 1647) * 0.12f && !g.sky_zone[SZ_HIGHLAND].empty() ? sky_highland(g, x, z).a : sky_lowland(g, x, z).a; }

// Fills in the upper land at a place that has some.
inline void sky_top(const Generator &g, double fx, double fz, float raw, float e, SkyCol &c) {
	const float n256 = g.n2(fx, fz, 256, 1321), n64 = g.n2(fx, fz, 64, 1322), n32 = g.n2(fx, fz, 32, 1323), n8 = g.n2(fx, fz, 8, 1324);
	const float in = smooth(0.0f, 0.045f, e), deep = smooth(0.03f, 0.16f, e), whole_range = sky_range(g, fx, fz, raw), range = whole_range * deep;
	float L[L_N] = {};
	c.t = std::min(1.0f, e * 6.0f);
	c.biome = uint8_t(sky_up_biome(g, fx, fz, raw, whole_range));
	sky_blend(g, sky_lowland(g, fx, fz), 1 - range, L);
	if (range > 0) sky_blend(g, sky_highland(g, fx, fz), range, L);
	const float b = sky_base(g, fx, fz, raw), river = std::fabs(sky_river(g, fx, fz)), step = b / SKY_STEP, lev = std::floor(step) * SKY_STEP;
	float h = b + 1.5f + (n64 * 2.0f + n8 * 0.7f + L[L_ROUGH] * (6.0f + n256 * 18.0f + n64 * 9.0f + n32 * 3.5f)) * in;
	if (range > 0) { // ranges: a broad rise, long crests on it, and spurs between the valleys
		const float a = clampf(1.0f - std::fabs(g.n2(fx, fz, 512, 1633) + n64 * 0.05f) * 2.3f, 0, 1), s = clampf(1.0f - std::fabs(g.n2(fx, fz, 128, 1634) + n32 * 0.12f) * 2.3f, 0, 1), f = clampf(1.0f - std::fabs(n64 + n32 * 0.3f) * 2.2f, 0, 1);
		h += range * (14.0f + 10.0f * n256 + (0.35f + 0.65f * L[L_ALP]) * (a * a * (0.5f + 0.5f * s) * 62.0f + a * s * (0.4f + 0.6f * f) * 26.0f));
	}
	float tower = 0;
	if (L[L_KARST] > 0.01f) h += L[L_KARST] * deep * g.pillars(fx, fz, 64, 1326, 0.4f, 7, 16, 12, 42, false);
	if (L[L_SPIRE] > 0.01f) tower = L[L_SPIRE] * deep * std::max(g.pillars(fx, fz, 64, 1327, 0.45f, 5, 13, 18, 58, true), g.pillars(fx, fz, 32, 1328, 0.3f, 3, 6, 6, 22, true));
	if (L[L_STEP] > 0.01f) { const float q = h / 6.0f, f = std::floor(q); h = lerpf(h, (f + smooth(0.62f, 1.0f, q - f)) * 6.0f, L[L_STEP]); }
	// the coast: high cliffs, or land that slides gently under the clouds
	if (e < 0.13f) {
		float beach = e < raw - 0.001f ? 0.0f : smooth(0.10f, 0.26f, g.n2(fx, fz, 1024, 1651) + g.n2(fx, fz, 256, 1652) * 0.35f) * smooth(0.02f, 0.08f, river);
		h += (1 - beach) * smooth(0.0f, 0.008f, e) * (1 - smooth(0.02f, 0.12f, e)) * std::max(0.0f, n256 + 0.15f) * 26.0f * smooth(0.03f, 0.10f, river);
		h -= (1.0f - smooth(0.0f, 0.006f, e)) * 1.6f;
		if (beach > 0) h = lerpf(h, lerpf(float(CLOUD_HI) - 6.0f, h, smooth(0.0f, 0.085f, e)), beach);
	}
	// rivers and lakes. Their level is that of the plains, in steps: at every step the water falls
	const float f = step - std::floor(step), calm = smooth(0.0f, 0.2f, f) * (1 - smooth(0.8f, 1.0f, f)) * smooth(0.06f, 0.12f, e) * (1 - smooth(0.1f, 0.3f, range));
	const float lake = calm > 0 ? g.n2(fx, fz, 512, 1624) + n64 * 0.10f - (1 - calm) * 0.4f : -1.0f;
	const float dry = std::min(smooth(SKY_RIVER, SKY_RIVER + 0.05f + 0.05f * range, river), 1 - smooth(0.30f, 0.40f, lake));
	if (dry < 1) {
		tower *= dry;
		h = lerpf(lev + 0.5f, std::max(h, lev + 0.5f), dry);
		if (dry <= 0) { h = lev - 1.0f - std::min(4.0f, std::max((1 - river / SKY_RIVER) * 3.0f, (lake - 0.40f) * 40.0f)); c.wet = int16_t(lev - 0.5f); }
		c.clear = dry < 0.03f;
	}
	if (tower > 3.0f) { c.tower = int16_t(h + 2); c.clear = true; }
	h += tower;
	if (h > 196.0f) h = 196.0f + (h - 196.0f) * 0.62f;
	// old roads, lost in places
	if (g.sky_road && range < 0.6f && e > 0.012f) {
		const float road = std::fabs(g.n2(fx, fz, 2048, 1671) * 0.8f + g.n2(fx, fz, 512, 1672) * 0.3f + g.n2(fx, fz, 128, 1673) * 0.05f);
		if (road < 0.0032f && g.n2(fx, fz, 1024, 1674) > -0.25f) {
			const bool there = hash2(int(std::floor(fx)), int(std::floor(fz)), 71) % 10 < 7 && g.n2(fx, fz, 32, 1675) > -0.3f;
			if (c.wet) c.add(int(lev) + 1, int(lev) + 1, c.biome, SK_BRIDGE);
			else if (there && tower <= 3.0f) c.paint = g.sky_road;
			c.clear = true;
		}
	}
	c.top = int16_t(clampf(h, 96.0f, 236.0f));
	c.bot = int16_t(CLOUD_LO + 3 + int((n32 + 1.0f) * 2.0f));
	if (c.top < c.bot + 2) { c.top = c.bot = 0; c.t = NO_LAND; c.wet = 0; c.n = 0; }
}

// ---------------------------------------------------------------- islands
inline void sky_low(const Generator &g, int x, int z, SkyCol &c);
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
	const float raw = sky_raw(g, s.x, s.z);
	if (raw > -0.06f || raw < -0.32f || h01(mix32(q + 3)) > 0.10f + smooth(0.0f, 0.3f, g.n2(s.x, s.z, 4096, 1101)) * 0.6f) return s; // a few off every coast, and whole swarms off some
	s.biome = uint8_t(sky_lowland(g, s.x, s.z).a);
	const float size = h01(mix32(q + 4)), *L = g.biomes[s.biome].land;
	s.R = 44.0f + 92.0f * size * size;
	for (int k = 0; k < 8; k++) if (sky_raw(g, s.x + ((k & 1) ? 1 : -1) * (k < 4 ? 1.15 : (k < 6 ? 1.6 : 0)) * s.R, s.z + ((k & 2) ? 1 : -1) * (k < 4 ? 1.15 : (k < 6 ? 0 : 1.6)) * s.R) > -0.012f) return s; // free all around
	s.base = 136.0f + 30.0f * h01(mix32(q + 5));
	s.H = std::min(s.base - CLOUD_LO + 6.0f, 26.0f + s.R * 0.52f);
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
	if (h01(mix32(q + 9)) < 0.3f + L[L_CANYON]) { // here: how rooted the land is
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
	const float raw = sky_raw(g, s.x, s.z);
	s.biome = uint8_t(sky_up_biome(g, s.x, s.z, raw, sky_range(g, s.x, s.z, raw)));
	if (h01(mix32(q + 3)) > (raw < 0 ? (raw > -0.32f ? 0.07f + smooth(0.0f, 0.3f, g.n2(s.x, s.z, 4096, 1101)) * 0.35f : 0.0f) : g.biomes[s.biome].isles)) return s;
	const float size = h01(mix32(q + 4));
	s.R = 11.0f + 28.0f * size * size;
	s.H = s.R * (0.85f + 0.5f * h01(mix32(q + 6)));
	s.base = 128.0f + 60.0f * h01(mix32(q + 5));
	float over = 0;
	for (int k = 0; k < 5; k++) { // above the land it hangs over
		const double x = s.x + (k == 1 ? s.R : (k == 2 ? -s.R : 0)), z = s.z + (k == 3 ? s.R : (k == 4 ? -s.R : 0));
		const float r = sky_raw(g, x, z), e = sky_edge(g, x, z, r);
		if (e <= 0) continue;
		SkyCol c;
		sky_top(g, x, z, r, e, c);
		over = std::max(over, float(std::max(c.top, c.wet)));
	}
	if (over > 0) s.base = over + 18.0f + s.H + 22.0f * h01(mix32(q + 5));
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
	std::vector<Over> overs; // arches and rings of rock
};
inline const SkyNear &sky_near(const Generator &g, int cx, int cz) {
	thread_local SkyNear memo[64];
	SkyNear &m = memo[(uint32_t(cx) * 5u + uint32_t(cz) * 23u) & 63];
	if (m.g == &g && m.seed == g.key() && m.cx == cx && m.cz == cz) return m;
	m.g = &g; m.seed = g.key(); m.cx = cx; m.cz = cz;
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
	m.overs.clear();
	for (int z = -1; z <= 2; z++)
		for (int x = -1; x <= 2; x++)
			for (int below = 0; below < 2; below++) {
				const int ax = cx * 2 + x, az = cz * 2 + z;
				const uint32_t q = hash2(imod(ax, g.W / 256), az, g.seed ^ (below ? 7171u : 7070u));
				const float roll = h01(mix32(q + 3)), size = h01(mix32(q + 9));
				if (roll >= g.sky_arches) continue;
				Over o;
				o.x = ax * 256 + 70 + int(q % 116); o.z = az * 256 + 70 + int(mix32(q) % 116);
				SkyCol c;
				if (below) { sky_low(g, o.x, o.z, c); o.biome = c.low_biome; o.base = c.low; }
				else {
					const float raw = sky_raw(g, o.x, o.z), e = sky_edge(g, o.x, o.z, raw);
					if (e < 0.05f) continue;
					sky_top(g, o.x, o.z, raw, e, c);
					if (!c.isle()) continue;
					o.biome = c.biome; o.base = c.top;
				}
				if (roll >= g.biomes[o.biome].arches) continue;
				bool built = false; // where a place stands, no arch does
				for (const Pad &p : g.pads) { if (bool(p.flags & PAD_BELOW) != bool(below)) continue; const float dx = float(g.gap_x(o.x, p.x)), dz = float(o.z - p.z), r = p.r + p.edge + 50; built = built || dx * dx + dz * dz < r * r; }
				if (built) continue;
				static const float DIR[4][2] = { { 1, 0 }, { 0, 1 }, { 0.7071f, 0.7071f }, { 0.7071f, -0.7071f } };
				o.ux = DIR[mix32(q + 5) & 3][0]; o.uz = DIR[mix32(q + 5) & 3][1];
				o.q = (q & ~7u) | uint32_t(mix32(q + 21) % 5);
				o.kind = below && (q >> 9) % 5 < 3 ? O_DOME : O_ARCH; // here a ring, not a dome
				o.rad = o.kind == O_DOME ? 18 + size * 20 : 18 + size * 24;
				o.H = below ? std::min(o.rad * 1.1f, CLOUD_LO - 6 - o.base) : o.rad * (0.95f + 0.5f * h01(mix32(q + 6)));
				o.thick = o.kind == O_DOME ? 3.0f + 1.6f * h01(mix32(q + 7)) : 5.0f + 5.0f * h01(mix32(q + 7));
				if (o.H > 12) m.overs.push_back(o);
			}
	return m;
}

// ---------------------------------------------------------------- the land below
inline float sky_deep(const Generator &g, double x, double z) { return 37.0f + g.n2(x, z, 4096, 1701) * 24.0f + g.n2(x, z, 1024, 1702) * 17.0f + g.n2(x, z, 256, 1206) * 6.0f; } // its valleys and basins
inline void sky_low(const Generator &g, int x, int z, SkyCol &c) {
	const double fx = x + 0.5, fz = z + 0.5;
	c.low = 26; c.low_biome = uint8_t(g.bands);
	if (g.sky_zone[SZ_BELOW].empty()) return;
	const float base = sky_deep(g, fx, fz), n64 = g.n2(fx, fz, 64, 1207), n32 = g.n2(fx, fz, 32, 1208);
	const double wx = fx + g.n2(fx, fz, 128, 1203) * 50.0, wz = fz + g.n2(fx, fz, 128, 1204) * 50.0;
	const float rise = 1.0f - std::fabs(g.n2(wx, wz, 4096, 1703) * 0.78f + g.n2(wx, wz, 1024, 1704) * 0.36f) * 4.7f;
	const float range = g.sky_zone[SZ_BELOW_RANGE].empty() ? 0 : smooth(0.2f, 0.85f, rise), shore = g.sky_zone[SZ_BELOW_SHORE].empty() ? 0 : (1 - smooth(27.0f, 32.0f, base + n64 * 2)) * (1 - range);
	const SkyMix m = sky_pick(g.sky_zone[SZ_BELOW], sky_region(g, wx, wz, 2447, g.n2(wx, wz, 4096, 1201) * 0.95f + g.n2(wx, wz, 1024, 1202) * 0.35f + 0.5f));
	c.low_biome = uint8_t(range > 0.4f ? g.sky_zone[SZ_BELOW_RANGE][0] : (shore > 0.5f ? g.sky_zone[SZ_BELOW_SHORE][0] : m.a));
	float L[L_N] = {};
	sky_blend(g, m, std::max(0.0f, 1 - range - shore), L);
	if (range > 0) sky_blend(g, { g.sky_zone[SZ_BELOW_RANGE][0], g.sky_zone[SZ_BELOW_RANGE][0], 0 }, range, L);
	if (shore > 0) sky_blend(g, { g.sky_zone[SZ_BELOW_SHORE][0], g.sky_zone[SZ_BELOW_SHORE][0], 0 }, shore, L);
	float h = base + n64 * (1.5f + 10.0f * L[L_ROUGH]) + n32 * (0.7f + 4.0f * L[L_ROUGH]);
	if (range > 0) {
		const float a = clampf(1.0f - std::fabs(g.n2(fx, fz, 256, 1705) + n64 * 0.1f) * 2.3f, 0, 1), s = clampf(1.0f - std::fabs(n64 + n32 * 0.3f) * 2.2f, 0, 1);
		h += range * (8.0f + a * a * (0.55f + 0.45f * s) * 38.0f);
	}
	if (L[L_VOLCANO] > 0.2f) {
		float cone = 0;
		uint8_t mark = 0;
		g.volcano(fx, fz, cone, mark);
		h += cone * 0.62f * L[L_VOLCANO];
		if (mark == 2 && L[L_VOLCANO] > 0.6f) c.low_paint = g.biomes[c.low_biome].lava;
	}
	if (L[L_STEP] > 0.01f) { const float t = h / 6.0f, s = std::floor(t); h = lerpf(h, (s + smooth(0.6f, 1.0f, t - s)) * 6.0f, L[L_STEP]); }
	if (L[L_SPIRE] > 0.01f) h += L[L_SPIRE] * std::max(g.pillars(fx, fz, 64, 1210, 0.55f, 7, 16, 20, 60, true), g.pillars(fx, fz, 32, 1211, 0.35f, 3, 7, 6, 24, true));
	if (L[L_KARST] > 0.01f) h += L[L_KARST] * g.pillars(fx, fz, 64, 1215, 0.4f, 8, 18, 14, 44, false);
	if (L[L_HEX] > 0.01f) h += L[L_HEX] * std::floor(g.hexes(fx, fz, 1212) * 5.0f) * 2.0f;
	if (L[L_CRACK] > 0.01f) { // gorges, with fire at the bottom where the land burns
		const float k = std::fabs(g.n2(fx, fz, 256, 1213) * 0.8f + n64 * 0.24f), d = L[L_CRACK] * (1.0f - smooth(0.014f, 0.055f, k));
		h -= d * 15.0f;
		if (d > 0.93f && g.biomes[c.low_biome].lava) { c.low_paint = g.biomes[c.low_biome].lava; }
	}
	if (h < SKY_SEA + 1.0f) { c.low_wet = SKY_SEA; h = SKY_SEA - 1.0f - (SKY_SEA + 1.0f - h) * 0.8f; c.low_paint = 0; }
	c.low = clampf(h, 7.0f, 90.0f);
	if (g.pads.empty()) return;
	Surface s;
	s.wet = c.low_wet; s.paint = c.low_paint;
	h = c.low;
	if (g.level_pads(imod(x, g.W), z, h, s, true)) c.low_clear = true;
	c.low = h; c.low_wet = h > SKY_SEA + 0.5f ? 0 : s.wet; c.low_paint = s.paint;
}
inline float sky_ground(const Generator &g, int x, int z) { SkyCol c; sky_low(g, x, z, c); return c.low; }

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
	const float raw = sky_raw(g, fx, fz), e = sky_edge(g, fx, fz, raw);
	if (e > 0) {
		sky_top(g, fx, fz, raw, e, c);
		if (ground && e > 0.05f && c.isle()) { // the roof of the land below: rock that hangs out of the clouds, and pillars that carry it
			const float hang = g.n2(fx, fz, 512, 1661) + g.n2(fx, fz, 128, 1662) * 0.3f, k = smooth(0.08f, 0.45f, hang) * smooth(0.05f, 0.12f, e);
			if (k > 0) {
				const float bot = c.bot - k * (15.0f + g.n2(fx, fz, 32, 1663) * 8.0f + g.pillars(fx, fz, 64, 1664, 0.7f, 8, 17, 10, 36, true) + g.pillars(fx, fz, 32, 1665, 0.5f, 3, 7, 5, 20, true));
				const float hold = k > 0.3f && !c.low_clear ? g.pillars(fx, fz, 256, 1666, 0.6f, 24, 46, 1, 1, true) : 0.0f; // 0 to 1 towards the middle of a pillar
				const float gap = std::max(12.0f, bot - c.low) * (1 - smooth(0.0f, 0.55f, hold * 2.0f));
				c.bot = int16_t(std::min(float(c.bot), c.low + std::max(1.0f, gap)));
			}
		}
	} else c.t = sky_inside(g, m, fx, fz, s);
	if (s && c.t > 0) {
		const float t = c.t, *L = g.biomes[s->biome].land;
		const float n256 = g.n2(fx, fz, 256, 1321), n64 = g.n2(fx, fz, 64, 1322), n32 = g.n2(fx, fz, 32, 1323), n8 = g.n2(fx, fz, 8, 1324);
		c.biome = s->biome;
		// the land on top
		const float in = smooth(0.0f, 0.32f, t);
		float h = s->base + std::max(0.0f, 2.5f + n64 * 3.0f + L[L_ROUGH] * (7.0f + n256 * 14.0f + n64 * 11.0f + n32 * 3.5f)) * in - (1.0f - smooth(0.0f, 0.05f, t)) * 1.4f;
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
	if (c.isle() && !g.pads.empty()) { // level ground for what is built here
		Surface t;
		t.wet = c.wet; t.paint = c.paint;
		float h = c.top + 0.5f;
		if (g.level_pads(imod(x, g.W), z, h, t)) { c.clear = true; c.plants = t.plants; c.tower = 999; }
		c.top = int16_t(std::max(h, c.bot + 3.0f)); c.wet = t.wet > c.top ? t.wet : 0; c.paint = t.paint;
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
	for (const Over &o : m.overs) {
		const bool below = o.base < CLOUD_LO;
		if (below && !ground) continue;
		if (o.kind == O_ARCH) {
			const float ax = float(x - o.x), az = float(z - o.z), far = o.rad * 1.8f;
			if (ax * ax + az * az > far * far) continue; // its bends would come back around out there
			int b1, t1;
			const int floor = below ? int(c.low) : (c.isle() ? c.top : CLOUD_LO);
			if (!g.over_at(o, x, z, floor, b1, t1)) continue;
			if (below) t1 = std::min(t1, CLOUD_LO - 3);
			c.add(b1, t1, uint8_t(o.biome), SK_ROCK);
			if (b1 <= floor + 1) c.clear = true;
			continue;
		}
		// a ring of stone that stands on its edge, with pieces missing
		const float dx = float(x - o.x), dz = float(z - o.z), u = dx * o.ux + dz * o.uz, w = std::fabs(dx * o.uz - dz * o.ux) + g.n2(fx, fz, 8, 1682);
		if (w >= o.thick || std::fabs(u) >= o.rad) continue;
		const float in = o.rad - o.thick * 1.3f, out = std::sqrt(o.rad * o.rad - u * u), hole = std::fabs(u) < in ? std::sqrt(in * in - u * u) : 0.0f, mid = o.base + o.rad * 0.55f;
		auto lost = [&](float v) { return h01(mix32(o.q + uint32_t(int((u / o.rad + 1) * 3.99f) * 2 + (v > 0)))) < 0.22f; };
		if (!lost(1)) c.add(std::max(int(c.low) + 1, int(mid + hole)), std::min(int(mid + out), CLOUD_LO - 3), uint8_t(o.biome), SK_ROCK);
		if (hole > 0 && !lost(-1)) c.add(std::max(int(c.low) + 1, int(mid - out)), int(mid - hole), uint8_t(o.biome), SK_ROCK);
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
	else if (c.isle()) s.paint = c.paint;
	s.solid = true;
	return s;
}
// The landscape a place belongs to, also between the islands. low: under the clouds.
inline int sky_biome(const Generator &g, int x, int z, bool low) {
	SkyCol c;
	if (low) { sky_low(g, x, z, c); return c.low_biome; }
	const double fx = x + 0.5, fz = z + 0.5;
	const float raw = sky_raw(g, fx, fz);
	if (raw < 0) {
		const SkyIsle *s = nullptr;
		const float t = sky_inside(g, sky_near(g, int(std::floor(fx / SKY_CELL)), int(std::floor(fz / SKY_CELL))), fx, fz, s);
		if (s && t > -0.2f) return s->biome;
	}
	return sky_up_biome(g, fx, fz, raw, sky_range(g, fx, fz, raw));
}
// All floating pieces over a place, for the distant view.
inline int sky_slabs(const Generator &g, int x, int z, SkySlab out[9], bool small) {
	SkyCol c = sky_at(g, x, z, false);
	int n = 0;
	if (c.isle()) out[n++] = { c.bot, std::max(c.top, c.wet), c.biome, SK_MAIN };
	if (small) for (int i = 0; i < c.n; i++) out[n++] = c.more[i];
	return n;
}

// ---------------------------------------------------------------- giant trees: far too wide for Generator::tree
struct SkyBlob { float x, y, z, r, up, down; };
struct SkyGiant { bool on = false, cap = false; int x = 0, y = 0, z = 0, h = 0, n = 0; float wide = 2; uint16_t log = 0, leaves = 0; float reach = 0; SkyBlob b[12]; int key[2] = { 1 << 30, 0 }; bool low = false; const Generator *g = nullptr; uint32_t seed = 0; };
// low: giant mushrooms on the land below
inline const SkyGiant &sky_giant(const Generator &g, int cx, int cz, bool low = false) { // cell of SKY_GIANT blocks, not wrapped
	thread_local SkyGiant memos[2][256];
	SkyGiant *memo = memos[low];
	SkyGiant &t = memo[(uint32_t(cx) * 7u + uint32_t(cz) * 131u) & 255];
	if (t.g == &g && t.seed == g.key() && t.key[0] == cx && t.key[1] == cz) return t;
	t = SkyGiant();
	t.g = &g; t.seed = g.key(); t.key[0] = cx; t.key[1] = cz;
	Rng r{ hash2(imod(cx, g.W / SKY_GIANT), cz, g.seed ^ (low ? 13103u : 13003u)) };
	const int x = cx * SKY_GIANT + 8 + r.range(SKY_GIANT - 16), z = cz * SKY_GIANT + 8 + r.range(SKY_GIANT - 16);
	const float roll = r.f();
	if (roll > g.sky_giants) return t;
	SkyCol c;
	if (low) sky_low(g, x, z, c); else c = sky_at(g, x, z, false);
	const int foot = low ? int(c.low) : c.top;
	if (low ? c.low_wet || c.low_paint || c.low_clear || c.low > 62 : !c.isle() || c.t < 0.07f || c.clear) return t;
	const BiomeDef &b = g.biomes[low ? c.low_biome : c.biome];
	if (!b.giant_log || roll > b.giant) return t;
	for (int k = 0; k < 4; k++) {
		const int ex = x + (k & 1 ? 4 : -4), ez = z + (k & 2 ? 4 : -4);
		SkyCol e;
		if (low) sky_low(g, ex, ez, e); else e = sky_at(g, ex, ez, false);
		if (std::abs((low ? int(e.low) : e.top) - foot) > 3) return t;
	}
	t.on = true;
	t.cap = low;
	t.x = x; t.y = foot + 1; t.z = z; t.log = b.giant_log; t.leaves = b.giant_leaves;
	if (b.giant_other && r.range(3) == 0) t.leaves = b.giant_other;
	const float size = (0.75f + 0.5f * r.f()) * b.giant_size;
	t.h = low ? std::min(int(20 * size + r.range(8)), CLOUD_LO - 10 - foot) : int(13 * std::max(1.0f, b.giant_size * 0.9f) + 9 * size + r.range(4));
	t.wide = std::min(5.0f, 2.3f * size);
	if (low) { // one wide cap, and smaller ones on its stem
		if (t.h < 9) { t.on = false; return t; }
		const float R = (8.0f + 5.0f * r.f()) * std::min(1.5f, size);
		t.wide = 1.0f + size * 0.7f;
		const float lx = (r.f() - 0.5f) * 7, lz = (r.f() - 0.5f) * 7;
		t.b[t.n++] = { x + 0.5f + lx, float(t.y + t.h), z + 0.5f + lz, R, R * 0.42f, R * 0.10f + 1.0f };
		t.reach = R + 8;
		for (int k = r.range(3); k > 0 && t.h > 16; k--) {
			const float a = (r.f() - 0.5f) * 14, c2 = (r.f() - 0.5f) * 14, R2 = 3.5f + 2.5f * r.f();
			t.b[t.n++] = { x + 0.5f + a, t.y + t.h * (0.35f + 0.3f * r.f()), z + 0.5f + c2, R2, R2 * 0.45f, 1.2f };
			t.reach = std::max(t.reach, 10 + R2 + 2);
		}
		return t;
	}
	auto blob = [&](float bx, float by, float bz, float rad) {
		if (t.n >= 12) return;
		t.b[t.n++] = { bx, by, bz, rad, rad * 0.62f, rad * 0.30f };
		const float ax = bx - x, az = bz - z;
		t.reach = std::max(t.reach, std::sqrt(ax * ax + az * az) + rad + 2);
	};
	blob(x + 0.5f, t.y + t.h + 0.5f, z + 0.5f, 7.0f * size);
	static const float DIR[8][2] = { { 1, 0 }, { .7071f, .7071f }, { 0, 1 }, { -.7071f, .7071f }, { -1, 0 }, { -.7071f, -.7071f }, { 0, -1 }, { .7071f, -.7071f } };
	const int arms = 5 + r.range(3) + (b.giant_size > 1.3f ? 3 : 0), d0 = r.range(8);
	for (int k = 0; k < arms; k++) {
		const int d = (d0 + (arms > 8 ? k * 3 : k * 8 / arms)) & 7;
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
	auto crowns = [&] {
		for (int i = 0; i < t.n; i++) {
			const SkyBlob &b = t.b[i];
			for (int z = std::max(bz, int(std::floor(b.z - b.r))); z <= std::min(bz + CS - 1, int(std::floor(b.z + b.r))); z++)
				for (int x = std::max(bx, int(std::floor(b.x - b.r))); x <= std::min(bx + CS - 1, int(std::floor(b.x + b.r))); x++)
					for (int y = int(std::floor(b.y - b.down)); y <= int(std::floor(b.y + b.up)); y++) {
						const float dx = x + 0.5f - b.x, dy = y + 0.5f - b.y, dz = z + 0.5f - b.z, e = sky_blob(b, dx, dy, dz);
						if (e > 1.0f || (!t.cap && e > 0.86f && (hash3(x >> 1, y >> 1, z >> 1, 9) & 3) == 0)) continue;
						if (t.cap && dy < 0 && dx * dx + dz * dz < b.r * b.r * 0.55f) continue; // hollow from below
						w.put(x - bx, y, z - bz, t.leaves, false);
					}
		}
	};
	if (t.cap) {
		beam(cx, t.y - 2.0f, cz, lerpf(cx, t.b[0].x, 0.35f), t.y + t.h * 0.5f, lerpf(cz, t.b[0].z, 0.35f), thick + 0.9f, thick);
		beam(lerpf(cx, t.b[0].x, 0.35f), t.y + t.h * 0.5f, lerpf(cz, t.b[0].z, 0.35f), t.b[0].x, t.b[0].y + 1, t.b[0].z, thick, thick * 0.8f);
		for (int i = 1; i < t.n; i++) beam(cx, t.b[i].y - 3.0f, cz, t.b[i].x, t.b[i].y, t.b[i].z, 0.9f, 0.6f);
		crowns();
		return;
	}
	const float lean = h01(hash2(t.x, t.z, 77)) * 3 - 1.5f;
	beam(cx, t.y - 3.0f, cz, cx + lean, t.y + t.h * 0.55f, cz, thick + 0.8f, thick);
	beam(cx + lean, t.y + t.h * 0.55f, cz, t.b[0].x, t.b[0].y, t.b[0].z, thick, thick * 0.5f);
	for (int k = 0; k < 5; k++) { // roots that hold on to the ground
		static const float DIR[5][2] = { { 1, .2f }, { .1f, 1 }, { -1, .4f }, { -.5f, -1 }, { .7f, -.8f } };
		beam(cx, t.y + 1.5f, cz, cx + DIR[k][0] * thick * 2.8f, t.y - 1.0f, cz + DIR[k][1] * thick * 2.8f, thick * 0.55f, 0.5f);
	}
	for (int i = 1; i < t.n; i++) beam(cx + lean * 0.8f, t.y + t.h * (0.40f + 0.04f * (i & 3)), cz, t.b[i].x, t.b[i].y, t.b[i].z, thick * 0.55f, 0.55f);
	crowns();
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
struct SkyFall { double x, z; float ux, uz, wide, top, bottom; }; // where water leaves the land or a step of it, and which way
// Finds the place near x, z where f is 0 and, if there is a second function, that one too. False: there is none close by.
template <class F> bool sky_seek(double &x, double &z, float &gx, float &gz, float most, F f) {
	const double x0 = x, z0 = z;
	for (int k = 0; k < 7; k++) {
		const float v = f(x, z);
		gx = (f(x + 2, z) - f(x - 2, z)) * 0.25f; gz = (f(x, z + 2) - f(x, z - 2)) * 0.25f;
		const float g2 = gx * gx + gz * gz;
		if (g2 < 1e-10f) return false;
		if (std::fabs(v) < 0.0006f) return true;
		const float s = v / g2, len = std::fabs(s) * std::sqrt(g2), k2 = len > 40 ? 40 / len : 1;
		x -= gx * s * k2; z -= gz * s * k2;
		if (std::fabs(x - x0) > most || std::fabs(z - z0) > most) return false;
	}
	return false;
}
// Where a river crosses a line on which `edge` is 0: the rim of the land, or a step in it.
template <class F> bool sky_cross(const Generator &g, double &x, double &z, float &gx, float &gz, float &wide, float most, F edge) {
	const double x0 = x, z0 = z;
	for (int k = 0; k < 8; k++) {
		const float a = sky_river(g, x, z), b = edge(x, z);
		const float ax = (sky_river(g, x + 2, z) - sky_river(g, x - 2, z)) * 0.25f, az = (sky_river(g, x, z + 2) - sky_river(g, x, z - 2)) * 0.25f;
		gx = (edge(x + 2, z) - edge(x - 2, z)) * 0.25f; gz = (edge(x, z + 2) - edge(x, z - 2)) * 0.25f;
		const float ra = std::sqrt(ax * ax + az * az), rb = std::sqrt(gx * gx + gz * gz), det = ax * gz - az * gx;
		if (ra < 1e-5f || rb < 1e-6f || std::fabs(det) < ra * rb * 0.25f) return false; // they run side by side
		wide = SKY_RIVER / ra;
		if (std::fabs(a) < ra && std::fabs(b) < rb) return true;
		double dx = (a * gz - b * az) / det, dz = (ax * b - gx * a) / det;
		const double len = std::sqrt(dx * dx + dz * dz), cut = len > 30 ? 30 / len : 1;
		x -= dx * cut; z -= dz * cut;
		if (std::fabs(x - x0) > most || std::fabs(z - z0) > most) return false;
	}
	return false;
}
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
			if (m.g != &g || m.seed != g.key() || m.cx != cx || m.cz != cz) {
				m.g = &g; m.seed = g.key(); m.cx = cx; m.cz = cz; m.on = false;
				auto put = [&](double px, double pz, float high) {
					const int vx = int(std::floor(px)), vz = int(std::floor(pz));
					for (int i = 0; i < 9; i++) { const SkyCol c = sky_at(g, vx + (i % 3 - 1) * 4, vz + (i / 3 - 1) * 4, false); if (c.isle() || c.n) return false; }
					SkyCol c;
					sky_low(g, vx, vz, c);
					if (c.low > CLOUD_LO - 14 || c.low_wet || c.low_paint) return false;
					m.on = true;
					m.v = { double(vx), double(vz), std::floor(c.low), high };
					return true;
				};
				auto rim = [&](double px, double pz) { // how high the land stands around here
					float h = 0;
					for (int i = 0; i < 8; i++) {
						const double qx = px + (i % 3 - 1) * 22.0, qz = pz + (i / 3 - 1) * 22.0;
						const float raw = sky_raw(g, qx, qz), e = sky_edge(g, qx, qz, raw);
						if (e <= 0) continue;
						SkyCol c;
						sky_top(g, qx, qz, raw, e, c);
						h = std::max(h, float(c.top));
					}
					return h;
				};
				const double mx = (cx + 0.5) * SKY_CELL, mz = (cz + 0.5) * SKY_CELL;
				const SkyWell &w = sky_well(g, mx, mz);
				if (w.on && int(std::floor(w.x / SKY_CELL)) == cx && int(std::floor(w.z / SKY_CELL)) == cz) {
					const float h = std::max(rim(w.x + w.R, w.z), rim(w.x - w.R, w.z));
					for (int k = 0; k < 5 && h > 0 && !m.on; k++) put(w.x + (k == 1 ? 9 : (k == 2 ? -9 : 0)), w.z + (k == 3 ? 9 : (k == 4 ? -9 : 0)), h + 8.0f);
				}
				if (!m.on && std::fabs(sky_raw(g, mx, mz)) < 0.30f) { // or beside a cliff of the coast
					double px = mx, pz = mz;
					float gx, gz;
					if (sky_seek(px, pz, gx, gz, SKY_CELL * 0.5f, [&](double x, double z) { return sky_raw(g, x, z) + 0.010f; })) {
						const float h = rim(px, pz);
						if (h > CLOUD_HI + 6) put(px, pz, h + 8.0f);
					}
				}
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
				if ((px - x) * (px - x) + (pz - z) * (pz - z) < r * r) out.push_back({ px, pz, s.ux[i], s.uz[i], s.wide[i], s.level(), float(CLOUD_HI) });
			}
		}
	// rivers: over the rim of the land, and down its steps
	thread_local struct Cell { const Generator *g = nullptr; uint32_t seed = 0; int cx = 0, cz = 0, n = 0; SkyFall f[3]; } memo[2048];
	constexpr int C = 96;
	const int ax = int(std::floor((x - r) / C)), bx = int(std::floor((x + r) / C)), az = int(std::floor((z - r) / C)), bz = int(std::floor((z + r) / C));
	for (int cz = az; cz <= bz; cz++)
		for (int cx = ax; cx <= bx; cx++) {
			Cell &m = memo[(uint32_t(cx) * 53u + uint32_t(cz) * 131u) & 2047];
			if (m.g != &g || m.seed != g.key() || m.cx != cx || m.cz != cz) {
				m.g = &g; m.seed = g.key(); m.cx = cx; m.cz = cz; m.n = 0;
				float v[5];
				bool p = false, q = false;
				for (int i = 0; i < 5; i++) { v[i] = sky_river(g, (cx + (i == 4 ? 0.5 : i & 1)) * C, (cz + (i == 4 ? 0.5 : i >> 1 & 1)) * C); (v[i] > 0 ? p : q) = true; }
				if (p && q) {
					auto edge = [&](double a, double b) { return sky_edge(g, a, b, sky_raw(g, a, b)); };
					auto home = [&](double a, double b) { return int(std::floor(a / C)) == cx && int(std::floor(b / C)) == cz; };
					float raw[4], lo = 9, hi = -9, sl = 999, sh = 0;
					for (int i = 0; i < 4; i++) { const double a = (cx + (i & 1)) * C, b = (cz + (i >> 1)) * C; raw[i] = edge(a, b); lo = std::min(lo, raw[i]); hi = std::max(hi, raw[i]); const float st = sky_base(g, a, b, sky_raw(g, a, b)) / SKY_STEP; sl = std::min(sl, st); sh = std::max(sh, st); }
					double px = (cx + 0.5) * C, pz = (cz + 0.5) * C;
					float gx, gz, wide;
					if (lo < 0.03f && hi > -0.01f && sky_cross(g, px, pz, gx, gz, wide, C, edge) && home(px, pz)) {
						const float len = std::sqrt(gx * gx + gz * gz), ux = -gx / len, uz = -gz / len, top = std::floor(sky_base(g, px - ux * 4, pz - uz * 4, sky_raw(g, px - ux * 4, pz - uz * 4)) / SKY_STEP) * SKY_STEP;
						m.f[m.n++] = { px, pz, ux, uz, std::min(wide, 16.0f), top, float(CLOUD_HI) };
					}
					const float at = std::floor(sh);
					px = (cx + 0.5) * C; pz = (cz + 0.5) * C;
					if (lo > 0.0f && at > sl && sky_cross(g, px, pz, gx, gz, wide, C, [&](double a, double b) { return sky_base(g, a, b, sky_raw(g, a, b)) - at * SKY_STEP; }) && home(px, pz) && edge(px, pz) > 0.012f) {
						const float len = std::sqrt(gx * gx + gz * gz);
						m.f[m.n++] = { px, pz, -gx / len, -gz / len, std::min(wide, 16.0f), at * SKY_STEP, (at - 1) * SKY_STEP };
					}
				}
			}
			for (int i = 0; i < m.n; i++) if ((m.f[i].x - x) * (m.f[i].x - x) + (m.f[i].z - z) * (m.f[i].z - z) < r * r) out.push_back(m.f[i]);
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
	const CaveDef *hang = nullptr, *hang_low = nullptr; // what hangs from islands, and from the roof of the land below
	for (const CaveDef &c : g.caves) if (!c.hangs.empty()) { if (!hang) hang = &c; hang_low = &c; }
	auto fill = [&](int x, int z, int bot, int top, uint8_t biome, int slope, bool wet, uint16_t bed, uint16_t paint = 0, int tower = 999) {
		const BiomeDef &bd = g.biomes[biome];
		const int wx = bx + x, wz = bz + z, soil = 3 + int(hash2(wx, wz, g.seed ^ 31) % 2);
		Surface s;
		s.biome = biome;
		s.paint = paint;
		uint16_t t, u;
		g.top_blocks(s, imod(wx, g.W), wz, top, slope, t, u);
		if (wet) t = u = bed;
		const int wob = bd.strata.empty() ? 0 : int((g.n2(wx, wz, 256, 41) + 1.0f) * 7.0f);
		uint16_t *p = &b[sidx(x, 0, z)];
		for (int y = bot; y <= top; y++) {
			uint16_t id = bd.strata.empty() ? bd.rock : bd.strata[size_t(y + wob) / 3 % bd.strata.size()];
			if (y >= tower && bd.tower) id = bd.tower;
			else if (y == top) id = t;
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
			fill(x, z, 0, low, c.low_biome, slope_of(x, z, true), c.low_wet > low, g.gravel, c.low_paint);
			for (int y = 0; y < 4; y++) if (y < 2 || (hash3(wx, y, wz, g.seed) & 1)) p[size_t(y) * CS * CS] = g.bedrock;
			if (g.deep) for (int y = 4; y < low - 6; y++) p[size_t(y) * CS * CS] = g.deep;
			for (int y = low + 1; y <= c.low_wet; y++) p[size_t(y) * CS * CS] = g.sky_pool ? g.sky_pool : g.water;
			if (c.isle()) {
				fill(x, z, c.bot, c.top, c.biome, slope_of(x, z, false), c.wet > c.top, g.gravel, c.paint, c.tower);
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
				else if (s.what == SK_ROCK || s.what == SK_BRIDGE) for (int y = s.bot; y <= s.top; y++) p[size_t(y) * CS * CS] = s.what == SK_BRIDGE ? g.sky_road : g.biomes[s.biome].rock;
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
	const int g0x = int(std::floor((bx - 44) / double(SKY_GIANT))), g1x = int(std::floor((bx + CS + 44) / double(SKY_GIANT))), g0z = int(std::floor((bz - 44) / double(SKY_GIANT))), g1z = int(std::floor((bz + CS + 44) / double(SKY_GIANT)));
	for (int cz = g0z; cz <= g1z; cz++)
		for (int cx = g0x; cx <= g1x; cx++)
			for (int low = 0; low < 2; low++) {
				const SkyGiant &t = sky_giant(g, cx, cz, low);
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
			if (c.isle() && !c.clear && c.wet == 0 && c.t > 0.03f && c.plants && !c.paint && roll < g.biomes[c.biome].tree_total) pick(g.biomes[c.biome], roll, lx, c.top + 1, lz, r);
			for (int i = 0; i < c.n; i++) if (c.more[i].what == SK_MINI && c.more[i].top - c.more[i].bot > 5 && roll2 < g.biomes[c.more[i].biome].tree_total) pick(g.biomes[c.more[i].biome], roll2, lx, c.more[i].top + 1, lz, r);
			if (!c.shaft && c.low_wet <= int(c.low) && !c.low_paint && !c.low_clear && c.low < CLOUD_LO - 18 && roll3 < g.biomes[c.low_biome].tree_total) {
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
				const CaveDef *what = bot < CLOUD_LO - 3 ? hang_low : (bot < CLOUD_HI + 6 ? nullptr : hang);
				if (what == hang_low && what && c.low_clear) return;
				if (!what || !b[sidx(x, bot, z)] || b[sidx(x, bot - 1, z)]) return;
				g.grow(b, what->hangs, x, bot - 1, z, wx, wz, 12, -1, Rng{ hash2(wx, wz, g.seed ^ salt) }, false);
			};
			if (!c.shaft && !c.low_clear) sprout(int(c.low), c.low_biome, 4321);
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
