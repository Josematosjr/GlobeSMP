// Core voxel data: block registry, sections, columns, deterministic world generation.
// Nothing in this file touches Godot, so all of it is safe on worker threads.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>

namespace globe {

constexpr int CS = 32; // column width
constexpr int SECS = 8; // sections per column
constexpr int WH = CS * SECS; // world height, 256
constexpr int SEA = 96;

enum Shape : uint8_t { SHAPE_AIR, SHAPE_CUBE, SHAPE_CROSS, SHAPE_LIQUID };

struct BlockDef {
	uint8_t shape = SHAPE_AIR;
	bool solid = false;
	bool opaque = false; // hides neighbour faces and stops light
	bool sky_block = false; // casts sky shadow (opaque blocks and leaves)
	bool falls = false;
	bool wet = false; // plants that stand in water: the water goes on around them
	uint8_t light = 0;
	uint8_t level = 0; // liquids: 0 source, 1..7 flowing
	uint16_t top = 0, side = 0, bottom = 0; // texture layers
	uint8_t r = 255, g = 0, b = 255; // average colour seen from above
};

struct Registry {
	std::vector<BlockDef> d;
	uint16_t water[8] = { 0 };
	std::vector<uint16_t> to_save, from_save;
	const BlockDef &operator[](uint16_t i) const { return d[i < d.size() ? i : 0]; }
};
extern Registry REG;
inline bool watery(const BlockDef &b) { return b.shape == SHAPE_LIQUID || b.wet; }

// ---------------------------------------------------------------- storage
// Immutable once published. Edits clone, so worker threads can read without locks.
struct Section {
	uint16_t uniform = 0;
	std::vector<uint16_t> pal;
	std::vector<uint8_t> idx; // empty when uniform or wide
	std::vector<uint16_t> wide;
	bool is_uniform() const { return idx.empty() && wide.empty(); }
	uint16_t get(int i) const {
		if (!idx.empty()) return pal[idx[i]];
		if (!wide.empty()) return wide[i];
		return uniform;
	}
	static std::shared_ptr<const Section> pack(const uint16_t *src) {
		auto s = std::make_shared<Section>();
		constexpr int N = CS * CS * CS;
		s->pal.push_back(src[0]);
		std::vector<uint8_t> ix(N);
		uint16_t last = src[0];
		int last_i = 0;
		for (int i = 0; i < N; i++) {
			if (src[i] != last) {
				last = src[i];
				last_i = -1;
				for (size_t k = 0; k < s->pal.size(); k++)
					if (s->pal[k] == last) { last_i = int(k); break; }
				if (last_i < 0) {
					if (s->pal.size() == 256) {
						s->pal.clear();
						s->wide.assign(src, src + N);
						return s;
					}
					last_i = int(s->pal.size());
					s->pal.push_back(last);
				}
			}
			ix[i] = uint8_t(last_i);
		}
		if (s->pal.size() == 1) {
			s->uniform = src[0];
			s->pal.clear();
		} else
			s->idx = std::move(ix);
		return s;
	}
	void unpack(uint16_t *dst) const {
		constexpr int N = CS * CS * CS;
		if (!idx.empty())
			for (int i = 0; i < N; i++) dst[i] = pal[idx[i]];
		else if (!wide.empty())
			memcpy(dst, wide.data(), N * 2);
		else
			std::fill(dst, dst + N, uniform);
	}
};
using SecPtr = std::shared_ptr<const Section>;

inline int sidx(int x, int y, int z) { return x + z * CS + y * CS * CS; }

struct Column {
	SecPtr sec[SECS];
	uint8_t sky_top[CS * CS]; // highest block that shades the sky, 0 if none
	uint8_t liq_top[CS * CS]; // highest liquid, 0 if none
	uint16_t get(int x, int y, int z) const {
		if (y < 0 || y >= WH) return 0;
		return sec[y >> 5]->get(sidx(x, y & 31, z));
	}
	void rescan(int x, int z) {
		int s = 0, l = 0;
		for (int y = WH - 1; y > 0 && !s; y--) {
			const BlockDef &b = REG[get(x, y, z)];
			if (watery(b) && !l) l = y;
			if (b.sky_block) s = y;
		}
		sky_top[x + z * CS] = uint8_t(s);
		liq_top[x + z * CS] = uint8_t(l);
	}
};
using ColPtr = std::shared_ptr<const Column>;

// ---------------------------------------------------------------- noise
inline uint32_t mix32(uint32_t h) {
	h ^= h >> 16; h *= 0x7feb352dU; h ^= h >> 15; h *= 0x846ca68bU; h ^= h >> 16;
	return h;
}
inline uint32_t hash2(int x, int z, uint32_t s) {
	return mix32(uint32_t(x) * 0x9E3779B1U ^ mix32(uint32_t(z) * 0x85EBCA77U ^ s));
}
inline uint32_t hash3(int x, int y, int z, uint32_t s) { return hash2(x, z, mix32(uint32_t(y) * 0xC2B2AE3DU ^ s)); }
inline float h01(uint32_t h) { return float(h >> 8) * (1.0f / 16777216.0f); }
inline int imod(int a, int m) { int r = a % m; return r < 0 ? r + m : r; }
inline float fade(float t) { return t * t * t * (t * (t * 6.0f - 15.0f) + 10.0f); }
inline float lerpf(float a, float b, float t) { return a + (b - a) * t; }
inline float clampf(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }
inline float smooth(float a, float b, float v) {
	float t = clampf((v - a) / (b - a), 0.0f, 1.0f);
	return t * t * (3.0f - 2.0f * t);
}

struct Rng {
	uint32_t s;
	uint32_t next() { s += 0x6D2B79F5U; return mix32(s); }
	int range(int n) { return n <= 0 ? 0 : int((uint64_t(next()) * uint32_t(n)) >> 32); }
	float f() { return h01(next()); }
};

// ---------------------------------------------------------------- world generation
struct TreeDef { uint8_t kind = 0; uint16_t log = 0, leaves = 0; float density = 0; };
struct PlantDef { uint16_t block = 0; float density = 0; };
struct PatchDef { int biome = 0, cell = 256; float cut = 1; };
struct BiomeDef {
	uint16_t top = 0, under = 0, rock = 0;
	float roughness = 0.3f;
	std::vector<TreeDef> trees;
	std::vector<PlantDef> plants;
	float tree_total = 0;
	std::vector<PatchDef> patches;
	uint16_t heads = 0; // rounded clumps on the sea floor, for reefs
	uint16_t dome = 0;
	int dome_min = 25, dome_max = 70;
};
struct OreDef { uint16_t block = 0; int min_y = 0, max_y = 64, vein = 6; float per_chunk = 4; uint64_t biomes = ~0ULL; };
enum Kind { PLANET, MOON, STATION };
enum TreeKind { T_OAK, T_BIRCH, T_SPRUCE, T_PALM, T_ACACIA, T_CACTUS, T_MUSHROOM, T_CRYSTAL, T_SPIRE, T_DEAD };

struct Surface { float h; int biome; };

struct Generator;
// Ground kept level for something built. See design/places/README.md.
enum { PAD_KEEP_PLANTS = 1, PAD_SOFT = 2, PAD_SEABED = 4 };
struct Pad { int x = 0, z = 0; float radius = 20, edge = 10; int y = 0, flags = 0; };
// Adds built things to the land. Worker threads call build and far, so those only read.
struct Builder {
	virtual ~Builder() {}
	virtual void init(Generator &g) {}
	virtual void build(const Generator &g, std::vector<uint16_t> &b, int bx, int bz) const {}
	virtual bool far(const Generator &g, int x, int z, int step, float &h, uint8_t *rgb, uint8_t *side) const { return false; }
	virtual void mesh_far(const Generator &g, int x0, int z0, int size, int step, struct Geo &out, float &ymax) const {}
};
inline uint16_t station_block(const Generator &g, int x, int y, int z); // station.h
struct Generator {
	int W = 4096, D = 2048;
	bool wrap = true;
	Kind kind = PLANET;
	uint32_t seed = 1;
	int mw = 0, mh = 0;
	std::vector<uint8_t> hmap, bmap; // height in blocks, biome index
	std::vector<float> brough; // roughness by biome
	std::vector<BiomeDef> biomes;
	std::vector<OreDef> ores;
	std::vector<std::pair<int, int>> sites;
	uint16_t bedrock = 0, stone = 0, water = 0, sand = 0, ice = 0;
	uint16_t st_floor = 0, st_wall = 0, st_glass = 0, st_lamp = 0, st_accent = 0, st_terminal = 0;
	bool has_liquid = true;
	uint16_t s_iron = 0, s_copper = 0, s_coal = 0, s_log = 0, s_leaves = 0, s_food = 0; // starter ring
	std::vector<Pad> pads;
	std::vector<std::vector<int>> pad_cells; // pads by 512 block cell
	std::vector<std::shared_ptr<Builder>> builders;

	void add_pad(Pad p) {
		p.x = imod(p.x, W);
		if (!p.y) {
			float h = height_f(p.x, p.z);
			p.y = int((p.flags & PAD_SEABED) || !has_liquid ? h : std::max(h, float(SEA) + 1));
		}
		if (pad_cells.empty()) pad_cells.resize(size_t(W / 512) * (D / 512 + 1));
		int r = int(p.radius + p.edge) + 1;
		for (int cz = std::max(0, p.z - r) / 512; cz <= std::min(D - 1, p.z + r) / 512; cz++)
			for (int cx = int(std::floor((p.x - r) / 512.0)); cx <= int(std::floor((p.x + r) / 512.0)); cx++) pad_cells[size_t(cz) * (W / 512) + imod(cx, W / 512)].push_back(int(pads.size()));
		pads.push_back(p);
	}
	const std::vector<int> *pads_near(int x, int z) const {
		if (pad_cells.empty() || z < 0 || z >= D) return nullptr;
		return &pad_cells[size_t(z / 512) * (W / 512) + imod(x, W) / 512];
	}
	// 1 inside a pad, easing to 0 over its edge.
	float pad_weight(const Pad &p, int x, int z) const {
		int dx = std::abs(imod(x, W) - p.x), dz = z - p.z;
		dx = std::min(dx, W - dx);
		float d2 = float(dx) * dx + float(dz) * dz, r = p.radius + p.edge;
		return d2 >= r * r ? 0.0f : 1.0f - smooth(p.radius, r, std::sqrt(d2));
	}
	bool on_pad(int x, int z, int &flags) const {
		if (auto *l = pads_near(x, z)) for (int i : *l) if (pad_weight(pads[i], x, z) > 0.55f) { flags = pads[i].flags; return true; }
		return false;
	}

	// Lattice noise that repeats every W blocks, so the east and west edges meet.
	// Doubles, because planets are 315,000 blocks around and floats would lose the fraction.
	float n2(double x, double z, int cell, uint32_t s) const {
		double fx = x / cell, fz = z / cell;
		int ix = int(std::floor(fx)), iz = int(std::floor(fz));
		float tx = float(fx - ix), tz = float(fz - iz);
		int per = std::max(1, W / cell);
		auto g = [&](int gx, int gz, float dx, float dz) {
			uint32_t h = hash2(imod(gx, per), gz, s ^ seed);
			static const float G[8][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { .7071f, .7071f }, { -.7071f, .7071f }, { .7071f, -.7071f }, { -.7071f, -.7071f } };
			return G[h & 7][0] * dx + G[h & 7][1] * dz;
		};
		float u = fade(tx), v = fade(tz);
		return 1.5f * lerpf(lerpf(g(ix, iz, tx, tz), g(ix + 1, iz, tx - 1, tz), u), lerpf(g(ix, iz + 1, tx, tz - 1), g(ix + 1, iz + 1, tx - 1, tz - 1), u), v);
	}
	float n3(double x, double y, double z, int cell, uint32_t s) const {
		double fx = x / cell, fy = y / cell, fz = z / cell;
		int ix = int(std::floor(fx)), iy = int(std::floor(fy)), iz = int(std::floor(fz));
		float u = fade(float(fx - ix)), v = fade(float(fy - iy)), w = fade(float(fz - iz));
		int per = std::max(1, W / cell);
		auto g = [&](int a, int b, int c) { return h01(hash3(imod(ix + a, per), iy + b, iz + c, s ^ seed)) * 2.0f - 1.0f; };
		float a = lerpf(lerpf(g(0, 0, 0), g(1, 0, 0), u), lerpf(g(0, 1, 0), g(1, 1, 0), u), v);
		float b = lerpf(lerpf(g(0, 0, 1), g(1, 0, 1), u), lerpf(g(0, 1, 1), g(1, 1, 1), u), v);
		return lerpf(a, b, w);
	}
	static float bspline(float t, int i) {
		float it = 1 - t;
		switch (i) {
			case 0: return it * it * it / 6.0f;
			case 1: return (3 * t * t * t - 6 * t * t + 4) / 6.0f;
			case 2: return (3 * it * it * it - 6 * it * it + 4) / 6.0f;
			default: return t * t * t / 6.0f;
		}
	}
	// Smooth height and roughness from the maps (about 77 blocks per pixel on Earth).
	void sample(double x, double z, float &h, float &r) const {
		double fx = x / W * mw - 0.5, fz = z / D * mh - 0.5;
		int ix = int(std::floor(fx)), iz = int(std::floor(fz));
		float tx = float(fx - ix), tz = float(fz - iz);
		float bx[4], bz[4];
		for (int i = 0; i < 4; i++) { bx[i] = bspline(tx, i); bz[i] = bspline(tz, i); }
		h = r = 0;
		for (int j = 0; j < 4; j++) {
			size_t row = size_t(std::min(mh - 1, std::max(0, iz + j - 1))) * mw;
			for (int i = 0; i < 4; i++) {
				size_t k = row + imod(ix + i - 1, mw);
				float w = bx[i] * bz[j];
				h += w * hmap[k];
				r += w * brough[bmap[k]];
			}
		}
	}
	bool any_dome = false;
	// Highest dome point above ground at x,z. inner = height of the hollow.
	float dome(int x, int z, uint16_t &block, float &inner) const {
		constexpr int C = 512;
		int cx = int(std::floor(x / double(C))), cz = int(std::floor(z / double(C)));
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++) {
				uint32_t q = hash2(imod(cx + dx, W / C), cz + dz, seed ^ 7070);
				int ox = (cx + dx) * C + 100 + int(q % 312), oz = (cz + dz) * C + 100 + int(mix32(q) % 312);
				int ddx = x - ox, ddz = z - oz;
				if (ddx * ddx + ddz * ddz > 75 * 75) continue;
				const BiomeDef &b = biomes[biome_at(imod(ox, W), oz)];
				if (!b.dome) continue;
				float rad = b.dome_min + h01(mix32(q + 9)) * (b.dome_max - b.dome_min);
				float d2 = float(ddx * ddx + ddz * ddz);
				if (d2 >= rad * rad) continue;
				float base = height_f(imod(ox, W), oz);
				block = b.dome;
				float in = (rad - 3) * (rad - 3) - d2;
				inner = in > 0 ? base + std::sqrt(in) * 0.85f : 0;
				return std::min(244.0f, base + std::sqrt(rad * rad - d2) * 0.85f);
			}
		return 0;
	}
	int biome_at(int x, int z) const {
		if (biomes.empty()) return 0;
		double fx = x + 0.5, fz = z + 0.5;
		double wx = fx + n2(fx, fz, 16, 77) * 7.0 + n2(fx, fz, 128, 78) * 45.0 + n2(fx, fz, 512, 76) * 90.0;
		double wz = fz + n2(fx, fz, 16, 79) * 7.0 + n2(fx, fz, 128, 80) * 45.0 + n2(fx, fz, 512, 75) * 90.0;
		int b;
		if (mw) {
			int px = imod(int(std::floor(wx / W * mw)), mw);
			int pz = std::min(mh - 1, std::max(0, int(std::floor(wz / D * mh))));
			b = bmap[size_t(pz) * mw + px];
			if (b >= int(biomes.size())) b = 0;
		} else {
			float n = clampf(n2(wx, wz, 1024, 90) * 0.75f + n2(wx, wz, 256, 91) * 0.35f + 0.5f, 0.0f, 0.999f);
			b = int(n * biomes.size());
		}
		const auto &ps = biomes[b].patches;
		for (size_t i = 0; i < ps.size(); i++)
			if (n2(fx + n2(fx, fz, 32, 74) * 12.0, fz, ps[i].cell, uint32_t(300 + b * 8 + i)) > ps[i].cut) return ps[i].biome;
		return b;
	}
	float height_f(int x, int z) const {
		float h = wild_height(x, z);
		if (auto *l = pads_near(x, z))
			for (int i : *l) {
				float w = pad_weight(pads[i], x, z);
				if (w > 0) h = lerpf(h, pads[i].y + 0.5f, pads[i].flags & PAD_SOFT ? w * 0.6f : w);
			}
		return h;
	}
	float wild_height(int x, int z) const {
		double fx = x + 0.5, fz = z + 0.5;
		if (kind == STATION) return 0;
		float d8 = n2(fx, fz, 8, 3), d32 = n2(fx, fz, 32, 2), d64 = n2(fx, fz, 64, 1), d256 = n2(fx, fz, 256, 7);
		float detail = d256 * 0.5f + d64 * 0.32f + d32 * 0.14f + d8 * 0.04f;
		if (mw) {
			// The warp gives coasts bays and headlands that the map is too coarse to hold.
			double wx = fx + d256 * 95.0 + n2(fx, fz, 64, 5) * 30.0 + d8 * 2.0;
			double wz = fz + n2(fx, fz, 256, 9) * 95.0 + n2(fx, fz, 64, 6) * 30.0;
			wz = wz < 0 ? 0 : (wz > D - 1 ? D - 1 : wz);
			float base, r;
			sample(wx, wz, base, r);
			float land = base - float(SEA);
			float open = land > 0 ? smooth(0.0f, 9.0f, land) : smooth(0.0f, 14.0f, -land) * 0.6f;
			float ridge = 1.0f - std::fabs(n2(fx, fz, 512, 4) * 0.7f + n2(fx, fz, 128, 11) * 0.4f) * 2.0f;
			float h = base + detail * (2.0f + r * 46.0f * open) + r * r * open * 58.0f * (ridge - 0.5f);
			if (land > 1.5f) h = std::max(h, float(SEA) - 2.0f + std::min(4.0f, land));
			return clampf(h, 20.0f, 236.0f);
		}
		float h = float(SEA) + 14.0f + n2(fx, fz, 1024, 8) * 26.0f + detail * 20.0f;
		for (int layer = 0; layer < 3; layer++) {
			int cell = layer == 0 ? 1024 : (layer == 1 ? 256 : 64);
			int cx = int(std::floor(fx / cell)), cz = int(std::floor(fz / cell));
			for (int dz = -1; dz <= 1; dz++)
				for (int dx = -1; dx <= 1; dx++) {
					uint32_t q = hash2(imod(cx + dx, W / cell), cz + dz, seed ^ (500u + layer));
					if ((q & 3) == 0) continue;
					double ox = (cx + dx + 0.2 + 0.6 * h01(mix32(q + 1))) * cell, oz = (cz + dz + 0.2 + 0.6 * h01(mix32(q + 2))) * cell;
					float rad = cell * (0.16f + 0.26f * h01(mix32(q + 3)));
					float ddx = float(fx - ox), ddz = float(fz - oz);
					float d = std::sqrt(ddx * ddx + ddz * ddz) / rad;
					if (d > 1.5f) continue;
					float depth = std::min(rad * 0.32f, 34.0f);
					if (d < 1.0f) h += depth * (d * d * 1.25f - 1.0f);
					else h += depth * 0.25f * (1.0f - smooth(1.0f, 1.5f, d));
				}
		}
		return clampf(h, 24.0f, 220.0f);
	}
	Surface surface(int x, int z) const { return { height_f(x, z), biome_at(x, z) }; }
	int edge_dist(int x, int z) const { return std::min(z, D - 1 - z); (void)x; }
	bool near_site(int x, int z, int rad) const {
		for (auto &s : sites) {
			int dx = std::abs(s.first - x);
			if (wrap) dx = std::min(dx, W - dx);
			int dz = std::abs(s.second - z);
			if (dx * dx + dz * dz <= rad * rad) return true;
		}
		return false;
	}
	// How much cave is allowed: none under a crash site, where nobody can dig their way out, all of it further away.
	float cave_share(int x, int z) const {
		float best = 1e9f;
		for (auto &s : sites) {
			int dx = std::abs(s.first - x);
			if (wrap) dx = std::min(dx, W - dx);
			int dz = std::abs(s.second - z);
			if (dx < 80 && dz < 80) best = std::min(best, std::sqrt(float(dx * dx + dz * dz)));
		}
		return smooth(36.0f, 56.0f, best);
	}
	void top_blocks(const Surface &s, int h, uint16_t &top, uint16_t &under) const {
		const BiomeDef &b = biomes[s.biome];
		top = b.top;
		under = b.under;
		if (has_liquid && h >= SEA && h <= SEA + 1 && sand && b.rock == stone && b.under != sand) top = under = sand;
		if (has_liquid && h < SEA) {
			if (h >= SEA - 6 || top == 0) { top = sand ? sand : under; under = top; }
			else top = under;
		}
	}
	static uint16_t *cell(std::vector<uint16_t> &b, int x, int y, int z) {
		if (x < 0 || z < 0 || x >= CS || z >= CS || y < 1 || y >= WH) return nullptr;
		return &b[size_t(sidx(x, y, z))];
	}
	void put(std::vector<uint16_t> &b, int x, int y, int z, uint16_t id, bool force) const {
		uint16_t *c = cell(b, x, y, z);
		if (c && id && (force ? !REG[*c].opaque : *c == 0)) *c = id;
	}
	void tree(std::vector<uint16_t> &b, int x, int y, int z, const TreeDef &t, Rng r) const {
		auto blob = [&](int cy, int rad, int hgt) {
			for (int dy = -hgt; dy <= hgt; dy++)
				for (int dz = -rad; dz <= rad; dz++)
					for (int dx = -rad; dx <= rad; dx++) {
						float q = float(dx * dx + dz * dz) / float(rad * rad + 0.6f) + float(dy * dy) / float(hgt * hgt + 0.6f);
						if (q <= 1.0f) put(b, x + dx, cy + dy, z + dz, t.leaves, false);
					}
		};
		int h;
		switch (t.kind) {
			case T_SPRUCE:
				h = 7 + r.range(5);
				for (int i = 2; i <= h; i++) {
					int rad = i == h ? 0 : ((h - i) % 3 == 0 ? 1 : 1 + std::min(2, (h - i) / 3));
					for (int dz = -rad; dz <= rad; dz++)
						for (int dx = -rad; dx <= rad; dx++)
							if (std::abs(dx) + std::abs(dz) <= rad + (rad > 1 ? 1 : 0)) put(b, x + dx, y + i, z + dz, t.leaves, false);
				}
				put(b, x, y + h + 1, z, t.leaves, false);
				for (int i = 0; i < h; i++) put(b, x, y + i, z, t.log, true);
				break;
			case T_PALM: {
				h = 6 + r.range(4);
				for (int i = 0; i < h; i++) put(b, x, y + i, z, t.log, true);
				static const int D8[8][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } };
				for (auto &d : D8)
					for (int i = 1; i <= 3; i++) put(b, x + d[0] * i, y + h - (i == 3), z + d[1] * i, t.leaves, false);
				put(b, x, y + h, z, t.leaves, false);
			} break;
			case T_ACACIA: {
				h = 5 + r.range(3);
				for (int i = 0; i < h; i++) put(b, x, y + i, z, t.log, true);
				blob(y + h, 4, 1);
			} break;
			case T_CACTUS:
				h = 2 + r.range(3);
				for (int i = 0; i < h; i++) put(b, x, y + i, z, t.log, true);
				break;
			case T_MUSHROOM: {
				h = 5 + r.range(6);
				for (int i = 0; i < h; i++) put(b, x, y + i, z, t.log, true);
				int rad = 3 + r.range(2);
				for (int dz = -rad; dz <= rad; dz++)
					for (int dx = -rad; dx <= rad; dx++) {
						int q = dx * dx + dz * dz;
						if (q > rad * rad + 1) continue;
						put(b, x + dx, y + h - (q > (rad - 1) * (rad - 1) + 1 ? 1 : 0), z + dz, t.leaves, false);
					}
			} break;
			case T_CRYSTAL: {
				h = 3 + r.range(7);
				for (int i = 0; i < h; i++) {
					put(b, x, y + i, z, t.leaves ? t.leaves : t.log, true);
					if (i < h / 2) {
						put(b, x + 1, y + i, z, t.log, true);
						put(b, x, y + i, z + 1, t.log, true);
					}
					if (i < h / 3) put(b, x - 1, y + i, z, t.log, true);
				}
			} break;
			case T_SPIRE: {
				h = 10 + r.range(16);
				for (int i = -2; i < h; i++) {
					int rad = i < h / 3 ? 2 : (i < h * 2 / 3 ? 1 : 0);
					for (int dz = -rad; dz <= rad; dz++)
						for (int dx = -rad; dx <= rad; dx++)
							if (std::abs(dx) + std::abs(dz) <= rad + 1) put(b, x + dx, y + i, z + dz, (i == h - 1 && t.leaves) ? t.leaves : t.log, true);
				}
			} break;
			case T_DEAD:
				h = 3 + r.range(3);
				for (int i = 0; i < h; i++) put(b, x, y + i, z, t.log, true);
				put(b, x + 1, y + h - 2, z, t.log, true);
				put(b, x, y + h - 1, z - 1, t.log, true);
				break;
			default:
				h = (t.kind == T_BIRCH ? 5 : 4) + r.range(3);
				blob(y + h - 1, 2, 2);
				put(b, x, y + h + 1, z, t.leaves, false);
				for (int i = 0; i < h; i++) put(b, x, y + i, z, t.log, true);
		}
	}
	// Trees, open ore and food 24 to 60 blocks from every crash site, so nobody starts stuck.
	void starter_ring(std::vector<uint16_t> &b, int sx, int sz, int lx, int lz) const {
		Rng r{ hash2(sx, sz, seed ^ 2222) };
		for (int k = 0; k < 24; k++) {
			int ox = 0, oz = 0, h = 0;
			bool ok = false;
			for (int t = 0; t < 40 && !ok; t++) {
				ox = r.range(121) - 60;
				oz = r.range(121) - 60;
				int d2 = ox * ox + oz * oz;
				if (d2 < 26 * 26 || d2 > 60 * 60) continue;
				h = int(height_f(imod(sx + ox, W), sz + oz));
				ok = h > SEA || !has_liquid;
			}
			if (!ok) continue;
			int x = lx + ox, z = lz + oz;
			if (x < -6 || z < -6 || x > CS + 6 || z > CS + 6) { r.next(); continue; }
			Rng rr{ r.next() };
			const BiomeDef &bd = biomes[biome_at(imod(sx + ox, W), sz + oz)];
			if (k < 10) {
				uint16_t ore = k < 3 ? s_iron : (k < 5 ? s_copper : (k < 7 ? s_coal : (bd.rock ? bd.rock : stone)));
				uint16_t rock = bd.rock ? bd.rock : stone;
				for (int dy = -2; dy <= 0; dy++)
					for (int dz = -1; dz <= 1; dz++)
						for (int dx = -1; dx <= 1; dx++)
							if (uint16_t *c = cell(b, x + dx, h + dy, z + dz)) *c = rock;
				static const int P[6][3] = { { 0, 1, 0 }, { 1, 1, 0 }, { 0, 1, 1 }, { 0, 2, 0 }, { -1, 1, 0 }, { 0, 1, -1 } };
				for (int i = 0; i < 6; i++)
					if (uint16_t *c = cell(b, x + P[i][0], h + P[i][1], z + P[i][2])) *c = i < 4 ? ore : rock;
			} else if (k < 17) {
				TreeDef t;
				t.kind = T_OAK; t.log = s_log; t.leaves = s_leaves;
				if (uint16_t *c = cell(b, x, h, z)) if (!*c) *c = bd.under;
				tree(b, x, h + 1, z, t, rr);
			} else {
				if (uint16_t *c = cell(b, x, h, z)) if (!*c) *c = bd.under;
				put(b, x, h + 1, z, s_food, false);
			}
		}
	}
	ColPtr finish(std::vector<uint16_t> &b) const {
		auto c = std::make_shared<Column>();
		for (int s = 0; s < SECS; s++) c->sec[s] = Section::pack(&b[size_t(s) * CS * CS * CS]);
		for (int z = 0; z < CS; z++)
			for (int x = 0; x < CS; x++) c->rescan(x, z);
		return c;
	}
	ColPtr generate(int cx, int cz, const std::unordered_map<uint32_t, uint16_t> *edits) const {
		std::vector<uint16_t> b(size_t(CS) * CS * WH, 0);
		const int bx = cx * CS, bz = cz * CS;
		if (kind == STATION) {
			for (int y = 80; y < 160; y++)
				for (int z = 0; z < CS; z++)
					for (int x = 0; x < CS; x++) b[sidx(x, y, z)] = globe::station_block(*this, bx + x, y, bz + z);
		} else {
			Surface surf[CS * CS];
			int maxh = 0;
			for (int z = 0; z < CS; z++)
				for (int x = 0; x < CS; x++) {
					surf[x + z * CS] = surface(bx + x, bz + z);
					maxh = std::max(maxh, int(surf[x + z * CS].h));
				}
			// Caves: two noise sheets on a coarse grid; tunnels run where both are near zero.
			constexpr int G = 9;
			const int gh = maxh / 4 + 2;
			std::vector<float> c1(size_t(G) * G * gh), c2(size_t(G) * G * gh);
			for (int y = 0; y < gh; y++)
				for (int z = 0; z < G; z++)
					for (int x = 0; x < G; x++) {
						double wx = bx + x * 4, wy = y * 4.0, wz = bz + z * 4;
						size_t i = size_t(y) * G * G + z * G + x;
						c1[i] = n3(wx, wy * 1.6, wz, 32, 201) + 0.35f * n3(wx, wy, wz, 8, 202);
						c2[i] = n3(wx, wy * 1.6, wz, 32, 203) + 0.35f * n3(wx, wy, wz, 8, 204);
					}
			auto tri = [&](const std::vector<float> &c, int x, int y, int z) {
				int gx = x >> 2, gy = y >> 2, gz = z >> 2;
				float tx = (x & 3) * 0.25f, ty = (y & 3) * 0.25f, tz = (z & 3) * 0.25f;
				const float *p = &c[size_t(gy) * G * G + gz * G + gx];
				const float *q = p + G * G;
				return lerpf(lerpf(lerpf(p[0], p[1], tx), lerpf(p[G], p[G + 1], tx), tz), lerpf(lerpf(q[0], q[1], tx), lerpf(q[G], q[G + 1], tx), tz), ty);
			};
			bool site_near = near_site(bx + 16, bz + 16, 80);
			for (int z = 0; z < CS; z++)
				for (int x = 0; x < CS; x++) {
					const Surface &s = surf[x + z * CS];
					int h = int(s.h);
					const float share = site_near ? cave_share(bx + x, bz + z) : 1.0f;
					uint16_t top, under, rock = biomes[s.biome].rock ? biomes[s.biome].rock : stone;
					top_blocks(s, h, top, under);
					bool wet = has_liquid && h < SEA + 2;
					int pf = 0;
					bool pad = on_pad(bx + x, bz + z, pf);
					int soil = 3 + int(hash2(bx + x, bz + z, seed ^ 31) % 2);
					for (int y = 0; y <= h; y++) {
						uint16_t id = y == h ? top : (y > h - soil ? under : rock);
						if (y < 2 || (y < 4 && (hash3(bx + x, y, bz + z, seed) & 1))) id = bedrock;
						else if (y > h - 40 && pad) {}
						else if (y < h - (wet ? 8 : 0)) {
							float lim = (0.085f + (y < 50 ? 0.03f : 0.0f)) * share;
							if (std::fabs(tri(c1, x, y, z)) < lim && std::fabs(tri(c2, x, y, z)) < lim) id = 0;
						} else if (y == h && !wet && share >= 1.0f) {
							// let some tunnels break the surface
							if (std::fabs(tri(c1, x, y, z)) < 0.05f && std::fabs(tri(c2, x, y, z)) < 0.05f) id = 0;
						}
						b[sidx(x, y, z)] = id;
					}
					if (has_liquid)
						for (int y = h + 1; y <= SEA; y++) b[sidx(x, y, z)] = water;
					// frozen sea near the poles
					if (has_liquid && h < SEA && ice && edge_dist(bx + x, bz + z) < D / 26) b[sidx(x, SEA, z)] = ice;
				}
			if (any_dome)
				for (int z = 0; z < CS; z++)
					for (int x = 0; x < CS; x++) {
						uint16_t blk = 0;
						float inner = 0;
						int t = int(dome(bx + x, bz + z, blk, inner));
						int h = int(surf[x + z * CS].h);
						for (int y = std::max(h, int(inner)); y <= t; y++) b[sidx(x, y, z)] = blk;
					}
			for (int gz = -1; gz <= 2; gz++)
				for (int gx = -1; gx <= 2; gx++) {
					int wx = imod(bx + gx * 16, W), wz = bz + gz * 16;
					int bi = biome_at(wx + 8, wz + 8);
					for (size_t o = 0; o < ores.size(); o++) {
						const OreDef &od = ores[o];
						if (!(od.biomes >> bi & 1)) continue;
						Rng r{ hash3(wx, int(o), wz, seed ^ 900) };
						int cnt = int(od.per_chunk) + (r.f() < od.per_chunk - std::floor(od.per_chunk) ? 1 : 0);
						for (int k = 0; k < cnt; k++) {
							int ox = gx * 16 + r.range(16), oz = gz * 16 + r.range(16), oy = od.min_y + r.range(od.max_y - od.min_y + 1);
							for (int v = 0; v < od.vein; v++) {
								uint16_t *c = cell(b, ox, oy, oz);
								if (c && *c == (biomes[surf[ox + oz * CS].biome].rock ? biomes[surf[ox + oz * CS].biome].rock : stone)) *c = od.block;
								int a = r.range(6);
								ox += a == 0 ? 1 : (a == 1 ? -1 : 0);
								oz += a == 2 ? 1 : (a == 3 ? -1 : 0);
								oy += a == 4 ? 1 : (a == 5 ? -1 : 0);
							}
						}
					}
				}
			// Plants and trees. Trees are worked out for neighbours too, so crowns cross column borders.
			for (int gz = -2; gz < CS / 4 + 2; gz++)
				for (int gx = -2; gx < CS / 4 + 2; gx++) {
					int cx4 = imod(bx + gx * 4, W), cz4 = bz + gz * 4;
					Rng r{ hash2(cx4, cz4, seed ^ 1234) };
					int lx = gx * 4 + r.range(4), lz = gz * 4 + r.range(4);
					int wx = imod(bx + lx, W), wz = bz + lz;
					if (wz < 0 || wz >= D) continue;
					float roll = r.f();
					Surface s;
					bool inside = lx >= 0 && lz >= 0 && lx < CS && lz < CS;
					if (inside) s = surf[lx + lz * CS];
					else s = { 0, biome_at(wx, wz) };
					const BiomeDef &bd = biomes[s.biome];
					if (roll >= bd.tree_total) continue;
					if (!inside) s.h = height_f(wx, wz);
					int h = int(s.h);
					if (has_liquid && h <= SEA) continue;
					int pf = 0;
					if (near_site(wx, wz, 9) || on_pad(wx, wz, pf)) continue;
					for (const TreeDef &t : bd.trees) {
						if (roll < t.density) { tree(b, lx, h + 1, lz, t, r); break; }
						roll -= t.density;
					}
				}
			for (int z = 0; z < CS; z++)
				for (int x = 0; x < CS; x++) {
					const Surface &s = surf[x + z * CS];
					int h = int(s.h);
					const BiomeDef &bd = biomes[s.biome];
					int pf = 0;
					if (h >= WH - 2 || !b[sidx(x, h, z)] || (on_pad(bx + x, bz + z, pf) && !(pf & PAD_KEEP_PLANTS))) continue;
					uint16_t *c = &b[sidx(x, h + 1, z)];
					if (bd.heads && has_liquid && h < SEA - 4) {
						// one clump per 6x6 cell, from its own dice, so neighbouring columns agree
						int wx = imod(bx + x, W), wz = bz + z, up = 0;
						for (int k = 0; k < 9; k++) {
							int gx = wx / 6 + k % 3 - 1, gz = wz / 6 + k / 3 - 1;
							uint32_t q = hash2(imod(gx, W / 6), gz, seed ^ 7717);
							if (h01(q) > 0.62f) continue;
							float cx = gx * 6 + 1 + 4 * h01(mix32(q)), cz = gz * 6 + 1 + 4 * h01(mix32(q ^ 91)), rr = 0.9f + 2.0f * h01(mix32(q ^ 17));
							float dx = wx + 0.5f - cx, dz = wz + 0.5f - cz, t = rr * rr - dx * dx - dz * dz;
							if (t > 0) up = std::max(up, 1 + int(std::sqrt(t) * (0.8f + h01(mix32(q ^ 5)))));
						}
						up = std::min(up, int(SEA) - 2 - h);
						if (up > 0) {
							for (int k = 1; k <= up; k++) b[sidx(x, h + k, z)] = bd.heads;
							continue;
						}
					}
					Rng r{ hash2(imod(bx + x, W), bz + z, seed ^ 4321) };
					float roll = r.f();
					bool under = REG[*c].shape == SHAPE_LIQUID;
					if (*c && !under) continue;
					if (under && h > SEA - 3) continue;
					if (!under && has_liquid && h < SEA) continue;
					for (const PlantDef &p : bd.plants) {
						if (roll < p.density) { *c = p.block; break; }
						roll -= p.density;
					}
				}
		}
		if (s_iron)
			for (auto &st : sites) {
				int dx = st.first - (bx + 16), dz = st.second - (bz + 16);
				if (dx > W / 2) dx -= W;
				if (dx < -W / 2) dx += W;
				if (std::abs(dx) < 90 && std::abs(dz) < 90) starter_ring(b, st.first, st.second, dx + 16, dz + 16);
			}
		for (auto &q : builders) q->build(*this, b, bx, bz);
		if (edits)
			for (auto &e : *edits)
				if (e.first < b.size()) b[e.first] = e.second;
		return finish(b);
	}
	// Colour of the ground seen from far away. Used by distant terrain, globes and the map.
	void far_sample(int x, int z, int step, float &h, uint8_t *rgb) const {
		x = imod(x, W);
		z = std::min(D - 1, std::max(0, z));
		Surface s = surface(x, z);
		h = std::floor(s.h);
		uint16_t top, under;
		if (biomes.empty()) { rgb[0] = rgb[1] = rgb[2] = 128; return; }
		if (step) for (auto &q : builders) if (q->far(*this, x, z, step, h, rgb, nullptr)) return;
		top_blocks(s, int(h), top, under);
		const BiomeDef &bd = biomes[s.biome];
		const BlockDef *c = &REG[top];
		if (any_dome) {
			uint16_t blk = 0;
			float inner = 0, t = dome(x, z, blk, inner);
			if (t > h) { h = std::floor(t); c = &REG[blk]; }
		}
		uint32_t q = hash2(x, z, 99);
		float shade = 0.94f + 0.12f * h01(q);
		if (has_liquid && h < SEA) {
			if (ice && edge_dist(x, z) < D / 26) c = &REG[ice];
			else {
				const BlockDef &wd = REG[water];
				float k = clampf((SEA - h) / 34.0f, 0.0f, 1.0f);
				rgb[0] = uint8_t(lerpf(wd.r * 0.95f, wd.r * 0.40f, k));
				rgb[1] = uint8_t(lerpf(std::min(255.0f, wd.g * 1.12f), wd.g * 0.55f, k));
				rgb[2] = uint8_t(lerpf(wd.b, wd.b * 0.68f, k));
				h = SEA;
				return;
			}
			h = SEA;
		} else if (int pf = 0; step && bd.tree_total > 0.02f && !on_pad(x, z, pf)) {
			const TreeDef &t = bd.trees[0];
			float cover = std::min(0.9f, bd.tree_total * 1.7f);
			if (h01(mix32(q + 5)) < cover) {
				c = &REG[t.leaves ? t.leaves : t.log];
				if (step <= 16) h += t.kind == T_SPIRE ? 12 : 5;
				shade *= 0.92f;
			}
		}
		if (h > SEA) shade *= 0.9f + 0.2f * smooth(float(SEA), 190.0f, h);
		rgb[0] = uint8_t(clampf(c->r * shade, 0, 255));
		rgb[1] = uint8_t(clampf(c->g * shade, 0, 255));
		rgb[2] = uint8_t(clampf(c->b * shade, 0, 255));
	}
};

} // namespace globe
