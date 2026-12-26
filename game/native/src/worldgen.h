// Turns the design data into land: a pure function of position, the same on every computer.
// Only + - * / sqrt and floor are used on floats, because other maths functions differ between compilers.
#pragma once
#include <atomic>
#include <functional>
#include "voxel.h"

namespace globe {

// How strongly each landform shapes a biome, 0 to 1. Blended between neighbours, so borders have no steps.
enum LandK { L_ROUGH, L_RIVER, L_MESA, L_CANYON, L_DUNE, L_ALP, L_KARST, L_SPIRE, L_HEX, L_CRACK, L_STEP, L_VOLCANO, L_N };

struct TreeDef { uint8_t kind = 0; uint16_t log = 0, leaves = 0; float density = 0; };
struct PlantDef {
	uint16_t block = 0, tip = 0; // tip: a different block on top of tall ones
	float density = 0;
	uint8_t tall = 1; // up to this many blocks high
	bool clump = false; // grows in drifts instead of evenly
	bool floats = false; // lies on the water
};
struct PatchDef { int biome = 0, cell = 256; float cut = 1; };
struct MixDef { uint16_t top = 0, under = 0; int cell = 32; float cut = 1; bool rock = false; }; // another ground (or cliff) in patches
struct BiomeDef {
	uint16_t top = 0, under = 0, rock = 0;
	uint16_t quarry = 0; // the rock at crash sites, one that tools and furnaces can be made of
	float land[L_N] = { 0.3f };
	std::vector<TreeDef> trees;
	std::vector<PlantDef> plants;
	float tree_total = 0, canopy = 0;
	std::vector<PatchDef> patches;
	std::vector<uint16_t> heads; // rounded clumps on the sea floor, for reefs
	std::vector<uint16_t> strata; // coloured rock layers, two blocks each
	std::vector<MixDef> mix;
	uint16_t dome = 0;
	int dome_min = 25, dome_max = 70;
	float isles = 0, arches = 0; // chance per 256 block cell
	int rock_y = 999, snow_y = 999; // bare rock and snow above these heights
	uint16_t snow = 0, crack_fill = 0, lava = 0;
	bool sea = false, floes = false;
	uint16_t giant_log = 0, giant_leaves = 0; float giant = 0; // sky.h: trees far taller and wider than the others, chance per 64 block cell
};
struct OreDef {
	uint16_t block = 0; int min_y = 0, max_y = 64, vein = 6; float per_chunk = 4; uint64_t biomes = ~0ULL;
	float wall = 0; // how often it shows in cave walls, next to the other ores
	std::vector<std::pair<uint16_t, uint16_t>> hosts; // rock -> how the ore looks in it
	uint16_t in(uint16_t rock) const {
		for (const auto &h : hosts) if (h.first == rock) return h.second;
		return block;
	}
};
struct CaveDef {
	uint16_t wall = 0; // the rock all around, so that a cave is one calm place. 0: the rock that is there
	uint16_t floor = 0, ceil = 0;
	uint16_t floor2 = 0, ceil2 = 0; // the accent: a few connected patches
	std::vector<PlantDef> grows, hangs;
	float share = 0;
	int lo = 0, hi = 255;
};
// A hollow stone ball under the ground, lined with crystal.
struct GeodeDef { uint16_t shell = 0, lining = 0; int min_y = 10, max_y = 80; float chance = 0; };
enum Kind { PLANET, MOON, STATION, SKY };
enum TreeKind { T_OAK, T_BIRCH, T_SPRUCE, T_PALM, T_ACACIA, T_CACTUS, T_MUSHROOM, T_CRYSTAL, T_SPIRE, T_DEAD,
	T_JUNGLE, T_REDWOOD, T_CHERRY, T_MAPLE, T_BAMBOO, T_MANGROVE, T_CYPRESS, T_BUSH, T_LOG, T_PUFF, T_FLAT,
	T_BOULDER, T_HOODOO, T_CORAL, T_TUBES, T_VENT, T_BERG, T_ICESPIKE, T_SHARDS, T_FANPILE, T_LAST };
// Leafy kinds colour the distant land, the rest are props.
inline bool leafy(int k) { return k <= T_ACACIA || k == T_MUSHROOM || (k >= T_JUNGLE && k <= T_CYPRESS) || k == T_PUFF || k == T_FLAT; }

struct Surface {
	float h = 0; int biome = 0; float land = 99, bank = 1, crack = 0; uint8_t volcano = 0;
	int16_t wet = 0; // level of a spring, a lake above the sea or a waterfall here
	uint16_t fluid = 0; // what fills it, if not water
	uint16_t paint = 0; // ground block chosen by a natural wonder
	bool solid = false, clear = false; // no caves below; no trees and rocks on top
	bool plants = true;
};
// Land above the ground: domes, floating islands and rock arches.
enum OverKind { O_DOME, O_ISLE, O_ARCH };
struct Over { int kind, x, z, biome; float rad, base, H, thick, ux, uz; uint32_t q; };

// ---- natural wonders, listed in planets.json or scattered by chance
enum FeatKind { F_REGION, F_PEAK, F_VOLCANO, F_CRATER, F_TABLE, F_FALLS, F_SPRINGS, F_ARCH, F_LAKE, F_RIFT, F_SPIRES, F_CAVERN, F_LAST };
struct Feat {
	int kind = F_REGION, x = 0, z = 0, biome = -1;
	float r = 100, H = 0, len = 0, ux = 1, uz = 0; // radius, height or depth, half length and direction of a rift
	float base = 0; // natural height at the centre
	int y = 0; // middle of a cavern, water level of a lake. 0: from the land
	uint16_t a = 0, b = 0, c = 0; // blocks, see each kind
	bool sharp = false;
};
struct ScatterDef { Feat f; uint64_t biomes = ~0ULL; float chance = 0, r2 = 0, H2 = 0; int y2 = 0; };
// ---- level ground for built places
enum { PAD_KEEP_PLANTS = 1, PAD_SOFT = 2, PAD_SEABED = 4 };
struct Pad { int x = 0, z = 0; float r = 16, edge = 12; int y = 0, flags = 0; };
// Which circles touch a 512 block cell.
struct CellIndex {
	int gw = 1, gd = 1;
	std::vector<uint32_t> start;
	std::vector<uint16_t> ids;
	struct Range { const uint16_t *b, *e; const uint16_t *begin() const { return b; } const uint16_t *end() const { return e; } };
	Range at(int x, int z) const { // x already wrapped
		if (ids.empty()) return { nullptr, nullptr };
		size_t i = size_t(std::min(std::max(z, 0) >> 9, gd - 1)) * gw + (x >> 9);
		return { ids.data() + start[i], ids.data() + start[i + 1] };
	}
	template <class F> void build(int W, int D, size_t n, F circle) { // circle(i, x, z, reach)
		gw = std::max(1, W >> 9); gd = (D >> 9) + 1;
		start.assign(size_t(gw) * gd + 1, 0);
		std::vector<uint32_t> fill;
		for (int pass = 0; pass < 2; pass++) {
			for (size_t i = 0; i < n; i++) {
				int x, z; float r;
				circle(i, x, z, r);
				int z0 = std::max(0, int(z - r) >> 9), z1 = std::min(gd - 1, int(z + r) >> 9), x0 = int(std::floor((x - r) / 512)), x1 = std::min(x0 + gw - 1, int(std::floor((x + r) / 512)));
				for (int cz = z0; cz <= z1; cz++)
					for (int cx = x0; cx <= x1; cx++) {
						size_t k = size_t(cz) * gw + ((cx % gw) + gw) % gw;
						if (pass == 0) start[k + 1]++;
						else ids[fill[k]++] = uint16_t(i);
					}
			}
			if (pass == 0) {
				for (size_t k = 1; k < start.size(); k++) start[k] += start[k - 1];
				fill.assign(start.begin(), start.end());
				ids.resize(start.back());
			}
		}
	}
};

struct Generator;
// Built places. One subclass per file, see places.h.
inline std::atomic<int> far_cells{ 4 }, far_least{ 2 }; // cells of a distant building per step of the land around it, fewer on Low and Medium; the smallest cell, in blocks
struct Builder {
	virtual ~Builder() {}
	virtual void init(Generator &) {} // choose places, call add_pad
	virtual void ready(const Generator &) {} // every pad lies in place now, so heights are final
	virtual void build(const Generator &, std::vector<uint16_t> &, int, int) const {} // write into one column of blocks, runs on worker threads
	virtual int far(const Generator &, int, int, int, float &, uint8_t *, uint8_t *) const { return 0; } // the distant view: 0 nothing here, 1 ground, 2 water
	virtual void lights(const Generator &, const std::function<void(int, int, int)> &) const {} // calls f(x, z, light) for every lit block
	virtual void mesh_far(const Generator &, int, int, int, int, struct Geo &, float &) const {} // shapes above the distant ground
};
inline void station_column(const Generator &g, int cx, int cz, uint16_t *out); // station.h
inline void sky_land(const Generator &g, std::vector<uint16_t> &b, const int bx, const int bz); // sky.h, for worlds of floating islands
inline Surface sky_shape(const Generator &g, int x, int z);
inline int sky_biome(const Generator &g, int x, int z, bool low);
inline int sky_far(const Generator &g, int x, int z, float &h, uint8_t *rgb, uint8_t *side);
struct StarterPlans;
inline void starter_ring(const Generator &g, std::vector<uint16_t> &b, int sx, int sz, int lx, int lz); // starter.h
struct Generator {
	int W = 4096, D = 2048;
	bool wrap = true;
	Kind kind = PLANET;
	uint32_t seed = 1;
	int mw = 0, mh = 0;
	int bands = 1; // moons: the first so many biomes share the ground, the rest only come with named regions
	std::vector<uint8_t> hmap, bmap; // height in blocks, biome index
	std::vector<BiomeDef> biomes;
	std::vector<OreDef> ores;
	std::vector<GeodeDef> geodes;
	std::vector<uint16_t> beds, deep_beds; // other kinds of rock lying in the common one; 0 = the common one
	std::vector<CaveDef> caves;
	std::vector<std::pair<int, int>> sites;
	std::vector<int16_t> site_grid; // nearest crash site by 512 block cell, -1 if none is close
	std::vector<uint8_t> is_rock; // by block number
	uint16_t bedrock = 0, stone = 0, water = 0, sand = 0, ice = 0, deep = 0, gravel = 0, clay = 0;
	uint16_t cave_pool = 0; // fills the lowest caves
	int pool_y = 14;
	std::vector<uint8_t> layout; // the station's blocks, see station.h
	std::vector<uint16_t> layout_ids; // block for each number in the layout
	bool has_liquid = true, any_over = false;
	float sea_rgb[3] = { 43, 98, 174 }; // the sea from afar
	uint16_t s_iron = 0, s_copper = 0, s_coal = 0, s_log = 0, s_leaves = 0, s_food = 0; // what grows and lies around crash sites
	std::shared_ptr<StarterPlans> starters;
	uint16_t sky_root = 0, sky_moss = 0, sky_vine = 0, sky_pool = 0, sky_vent = 0, sky_ring = 0; // sky.h: root bridges, what grows on them, the climb beside a root, glowing pools, the great vents
	float sky_giants = 0, sky_trees = 0; // the densest of all landscapes

	std::vector<Feat> feats;
	std::vector<ScatterDef> scatter;
	std::vector<Pad> pads;
	std::vector<Over> arches; // the big fixed ones
	std::vector<std::shared_ptr<Builder>> builders;
	CellIndex feat_at, pad_at;

	int gap_x(int a, int b) const { int d = imod(a - b, W); return d > W / 2 ? d - W : d; } // shortest way from b to a
	static float reach(const Feat &f) { return f.kind == F_RIFT ? f.len + f.r * 6 : (f.kind == F_CAVERN ? f.r + 420.0f : f.r * 1.7f); }
	void add_pad(const Pad &p) { if (pads.size() < 65000) pads.push_back(p); }
	float ground(int x, int z) const { return shape(imod(x, W), z).h; }
	// Is something already here? Regions do not count, they are only names and nature.
	bool taken(int x, int z, float r) const {
		if (!sites.empty() && site_dist(x, z) < r + 160) return true;
		for (const Feat &f : feats) {
			if (f.kind == F_REGION) continue;
			float dx = float(gap_x(x, f.x)), dz = float(z - f.z), q = r + (f.kind == F_RIFT ? f.len : f.r);
			if (dx * dx + dz * dz < q * q) return true;
		}
		for (const Pad &p : pads) {
			float dx = float(gap_x(x, p.x)), dz = float(z - p.z), q = r + p.r + p.edge;
			if (dx * dx + dz * dz < q * q) return true;
		}
		return false;
	}
	void index_feats() { feat_at.build(W, D, feats.size(), [&](size_t i, int &x, int &z, float &r) { x = feats[i].x; z = feats[i].z; r = reach(feats[i]); }); }
	void place_wonders() {
		std::vector<Feat> named;
		named.swap(feats);
		for (Feat &f : named) f.base = shape(f.x, f.z).h;
		feats = named;
		// regions first, so the scattered ones follow the biomes they bring
		index_feats();
		constexpr int C = 1024;
		if (!scatter.empty()) {
			std::vector<Feat> more;
			std::vector<uint8_t> busy(size_t(W / C) * (D / C), 0);
			auto cell = [&](int x, int z) -> uint8_t & { return busy[size_t(std::min(std::max(z, 0), D - 1) / C) * (W / C) + imod(x, W) / C]; };
			for (const Feat &f : feats)
				if (f.kind != F_REGION) for (float a = -reach(f); a <= reach(f); a += C / 2) for (float b = -reach(f); b <= reach(f); b += C / 2) cell(f.x + int(a), f.z + int(b)) = 1;
			for (auto &s : sites) for (int a = -400; a <= 400; a += 400) for (int b = -400; b <= 400; b += 400) cell(s.first + a, s.second + b) = 1;
			for (int cz = 1; cz < D / C - 1; cz++)
				for (int cx = 0; cx < W / C; cx++) {
					uint32_t q = hash2(cx, cz, seed ^ 9191);
					if (busy[size_t(cz) * (W / C) + cx]) continue;
					int x = cx * C + 340 + int(q % 344), z = cz * C + 340 + int(mix32(q) % 344), b = biome_at(x, z);
					float roll = h01(mix32(q + 1));
					for (const ScatterDef &d : scatter) {
						if (!(d.biomes >> b & 1)) continue;
						if (roll >= d.chance) { roll -= d.chance; continue; }
						Feat f = d.f;
						f.x = x; f.z = z;
						float k = h01(mix32(q + 2));
						f.r = lerpf(d.f.r, d.r2, k); f.H = lerpf(d.f.H, d.H2, h01(mix32(q + 3)));
						if (d.y2) f.y = d.f.y + int((d.y2 - d.f.y) * h01(mix32(q + 4)));
						f.base = shape(x, z).h;
						if (f.base < SEA + 3 && has_liquid && f.kind != F_CAVERN) break;
						more.push_back(f);
						break;
					}
				}
			for (const Feat &f : more) if (feats.size() < 65000) feats.push_back(f);
		}
		for (size_t i = 0; i < feats.size(); i++) {
			Feat &f = feats[i];
			static const float DIR[8][2] = { { 1, 0 }, { 0, 1 }, { 0.7071f, 0.7071f }, { 0.7071f, -0.7071f }, { -1, 0 }, { 0, -1 }, { -0.7071f, 0.7071f }, { -0.7071f, -0.7071f } };
			if (f.ux == 0 && f.uz == 0) { uint32_t q = hash2(f.x, f.z, seed ^ 77) & 7; f.ux = DIR[q][0]; f.uz = DIR[q][1]; }
			if (f.kind == F_ARCH) {
				Over o;
				o.kind = O_ARCH; o.x = f.x; o.z = f.z; o.rad = f.r; o.base = std::max(f.base, has_liquid ? SEA - 6.0f : 0.0f); o.H = f.H; o.thick = f.r * 0.24f; o.ux = f.ux; o.uz = f.uz; o.q = (hash2(f.x, f.z, seed ^ 5150) & ~7u) | uint32_t(f.y); o.biome = biome_at(f.x, f.z);
				arches.push_back(o);
				any_over = true;
			}
		}
		index_feats();
	}
	void index_pads() {
		pad_at.build(W, D, pads.size(), [&](size_t i, int &x, int &z, float &r) { x = pads[i].x; z = pads[i].z; r = pads[i].r + pads[i].edge; });
	}
	void place_pads() {
		for (auto &b : builders) b->init(*this);
		for (Pad &p : pads) {
			p.x = imod(p.x, W);
			if (p.y == 0) { p.y = int(shape(p.x, p.z).h); if (has_liquid && !(p.flags & PAD_SEABED)) p.y = std::max(p.y, SEA + 2); }
		}
		index_pads();
		for (auto &b : builders) b->ready(*this);
	}

	// Call once after the fields are filled.
	void prepare() {
		is_rock.assign(REG.d.size() + 1, 0);
		auto rock = [&](uint16_t b) { if (b && b < is_rock.size()) is_rock[b] = 1; };
		rock(stone); rock(deep);
		for (uint16_t q : beds) rock(q);
		for (uint16_t q : deep_beds) rock(q);
		for (const CaveDef &c : caves) rock(c.wall);
		for (const OreDef &o : ores) if (o.wall <= 0) rock(o.block); // lumps of other rock, not ores
		for (auto &b : biomes) {
			rock(b.rock);
			for (uint16_t s : b.strata) rock(s);
			any_over = any_over || b.dome || b.isles > 0 || b.arches > 0;
			b.tree_total = b.canopy = 0;
			for (auto &t : b.trees) { b.tree_total += t.density; if (leafy(t.kind)) b.canopy += t.density; }
			sky_trees = std::max(sky_trees, b.tree_total);
			sky_giants = std::max(sky_giants, b.giant);
		}
		if (kind == STATION) return;
		int gw = W / 512, gd = D / 512 + 1;
		site_grid.assign(size_t(gw) * gd, -1);
		for (size_t i = 0; i < sites.size(); i++)
			for (int z = (sites[i].second - 200) / 512; z <= (sites[i].second + 200) / 512; z++)
				for (int x = int(std::floor((sites[i].first - 200) / 512.0)); x <= (sites[i].first + 200) / 512; x++)
					if (z >= 0 && z < gd) site_grid[size_t(z) * gw + imod(x, gw)] = int16_t(i);
		place_wonders();
		place_pads();
	}

	// Lattice noise that repeats every W blocks, so the east and west edges meet.
	// Doubles, because planets are 315,000 blocks around and floats would lose the fraction.
	// Neighbouring points mostly share their four corners, so the corners of each kind of noise are remembered.
	struct Corner { uint32_t key = 0; int size = 0, ix = 0, iz = 0; uint8_t g[4] = {}; };
	float n2(double x, double z, int cell, uint32_t s) const {
		static thread_local Corner memo[256];
		static const float G[8][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { .7071f, .7071f }, { -.7071f, .7071f }, { .7071f, -.7071f }, { -.7071f, -.7071f } };
		double fx = x / cell, fz = z / cell;
		int ix = int(std::floor(fx)), iz = int(std::floor(fz));
		float tx = float(fx - ix), tz = float(fz - iz);
		const uint32_t key = s ^ seed;
		Corner &c = memo[(key ^ (key >> 8) ^ uint32_t(cell) * 7u) & 255];
		const int size = cell | W << 12; // worlds of another width wrap elsewhere
		if (c.key != key || c.size != size || c.ix != ix || c.iz != iz) {
			int per = std::max(1, W / cell), x0 = imod(ix, per), x1 = imod(ix + 1, per);
			c.key = key; c.size = size; c.ix = ix; c.iz = iz;
			c.g[0] = hash2(x0, iz, key) & 7; c.g[1] = hash2(x1, iz, key) & 7; c.g[2] = hash2(x0, iz + 1, key) & 7; c.g[3] = hash2(x1, iz + 1, key) & 7;
		}
		auto g = [&](int k, float dx, float dz) { return G[c.g[k]][0] * dx + G[c.g[k]][1] * dz; };
		float u = fade(tx), v = fade(tz);
		return 1.5f * lerpf(lerpf(g(0, tx, tz), g(1, tx - 1, tz), u), lerpf(g(2, tx, tz - 1), g(3, tx - 1, tz - 1), u), v);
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
	float site_dist(int x, int z) const {
		if (sites.empty()) return 999;
		int i = site_grid[size_t(std::min(std::max(z, 0), D - 1) / 512) * (W / 512) + imod(x, W) / 512];
		if (i < 0) return 999;
		int dx = std::abs(sites[i].first - imod(x, W)), dz = sites[i].second - z;
		dx = std::min(dx, W - dx);
		if (dx > 200 || std::abs(dz) > 200) return 999;
		return std::sqrt(float(dx * dx + dz * dz));
	}

	// ---- biomes
	float patch_noise(int b, size_t i, double fx, double fz) const {
		return n2(fx + n2(fx, fz, 32, 74) * 12.0, fz, biomes[b].patches[i].cell, uint32_t(300 + b * 8 + i));
	}
	// 0 to 1 along the listed order, for worlds without a map.
	float drift(double wx, double wz) const { return clampf(n2(wx, wz, 2048, 90) * 0.75f + n2(wx, wz, 512, 91) * 0.35f + 0.5f, 0.0f, 0.999f); }
	void warp(double fx, double fz, double &wx, double &wz) const {
		wx = fx + n2(fx, fz, 16, 77) * 7.0 + n2(fx, fz, 128, 78) * 45.0 + n2(fx, fz, 512, 76) * 90.0;
		wz = fz + n2(fx, fz, 16, 79) * 7.0 + n2(fx, fz, 128, 80) * 45.0 + n2(fx, fz, 512, 75) * 90.0;
	}
	// Distance from the middle of a region, 1 at its ragged edge.
	float region_d(const Feat &f, double fx, double fz) const {
		float dx = float(gap_x(int(std::floor(fx)), f.x)), dz = float(fz - f.z), r = f.kind == F_RIFT ? f.len : f.r * (f.kind == F_REGION ? 1.0f : 1.25f);
		float d = std::sqrt(dx * dx + dz * dz) / r;
		if (d > 1.6f || d < 0.2f) return d;
		if (f.kind == F_REGION && r > 700.0f) { // wide regions have bays and tongues, so nobody sees a circle from above
			d += n2(fx, fz, r > 3000.0f ? 4096 : r > 1500.0f ? 2048 : 1024, 98) * 0.62f;
			if (r > 3000.0f) d += n2(fx, fz, 2048, 94) * 0.3f;
		}
		return d + n2(fx, fz, 1024, 95) * std::min(0.35f, 260.0f / r) + n2(fx, fz, 256, 96) * std::min(0.3f, 90.0f / r) + n2(fx, fz, 32, 97) * std::min(0.2f, 12.0f / r);
	}
	int biome_at(int x, int z) const {
		if (biomes.empty()) return 0;
		if (kind == SKY) return sky_biome(*this, x, z, false);
		double fx = x + 0.5, fz = z + 0.5, wx, wz;
		warp(fx, fz, wx, wz);
		int b;
		if (mw) {
			int px = imod(int(std::floor(wx / W * mw)), mw);
			int pz = std::min(mh - 1, std::max(0, int(std::floor(wz / D * mh))));
			b = bmap[size_t(pz) * mw + px];
			if (b >= int(biomes.size())) b = 0;
		} else
			b = int(drift(wx, wz) * bands);
		for (uint16_t i : feat_at.at(imod(x, W), z)) {
			const Feat &f = feats[i];
			if (f.biome >= 0 && f.biome != b && biomes[f.biome].sea == biomes[b].sea && region_d(f, fx, fz) < 0.97f) b = f.biome;
		}
		const auto &ps = biomes[b].patches;
		for (size_t i = 0; i < ps.size(); i++)
			if (patch_noise(b, i, fx, fz) > ps[i].cut) return ps[i].biome;
		return b;
	}
	// Adds one biome's landforms, eased towards the pockets of other biomes inside it.
	void add_land(int b, double fx, double fz, float share, float *v) const {
		const BiomeDef &d = biomes[b];
		float left = share;
		for (size_t i = 0; i < d.patches.size() && left > 0.001f; i++) {
			float cut = d.patches[i].cut, w = left * smooth(cut - 0.05f, cut + 0.09f, patch_noise(b, i, fx, fz));
			if (w <= 0) continue;
			const float *p = biomes[d.patches[i].biome].land;
			for (int k = 0; k < L_N; k++) v[k] += w * p[k];
			left -= w;
		}
		for (int k = 0; k < L_N; k++) v[k] += left * d.land[k];
	}
	// Smooth height and landforms from the maps (about 77 blocks per pixel on Earth).
	void sample(double x, double z, double px, double pz, float &h, float *v) const {
		double fx = x / W * mw - 0.5, fz = z / D * mh - 0.5;
		int ix = int(std::floor(fx)), iz = int(std::floor(fz));
		float tx = float(fx - ix), tz = float(fz - iz);
		float bx[4], bz[4];
		for (int i = 0; i < 4; i++) { bx[i] = bspline(tx, i); bz[i] = bspline(tz, i); }
		h = 0;
		int ids[16], n = 0;
		float ws[16];
		for (int j = 0; j < 4; j++) {
			size_t row = size_t(std::min(mh - 1, std::max(0, iz + j - 1))) * mw;
			for (int i = 0; i < 4; i++) {
				size_t k = row + imod(ix + i - 1, mw);
				float w = bx[i] * bz[j];
				h += w * hmap[k];
				int b = bmap[k], q = 0;
				while (q < n && ids[q] != b) q++;
				if (q == n) { ids[n] = b; ws[n++] = 0; }
				ws[q] += w;
			}
		}
		for (int k = 0; k < L_N; k++) v[k] = 0;
		for (int q = 0; q < n; q++) add_land(ids[q], px, pz, ws[q], v);
	}

	// ---- landforms
	// Tallest pillar over a point. Each cell holds at most one. sharp: needles instead of flat topped columns.
	float pillars(double fx, double fz, int cell, uint32_t s, float chance, float rmin, float rmax, float hmin, float hmax, bool sharp) const {
		int cx = int(std::floor(fx / cell)), cz = int(std::floor(fz / cell));
		float best = 0, ragged = 1.0f + n2(fx, fz, 8, s + 5) * 0.22f + n2(fx, fz, 16, s + 6) * 0.2f;
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++) {
				uint32_t q = hash2(imod(cx + dx, W / cell), cz + dz, seed ^ s);
				if (h01(q) > chance) continue;
				float r = rmin + (rmax - rmin) * h01(mix32(q + 1));
				double ox = (cx + dx + 0.25 + 0.5 * h01(mix32(q + 2))) * cell, oz = (cz + dz + 0.25 + 0.5 * h01(mix32(q + 3))) * cell;
				float ax = float(fx - ox), az = float(fz - oz), d = std::sqrt(ax * ax + az * az) / r * ragged;
				if (d >= 1) continue;
				float H = hmin + (hmax - hmin) * h01(mix32(q + 4));
				float p = sharp ? (1 - d) * std::sqrt(1 - d) : (1.0f - smooth(0.66f, 1.0f, d)) * (1.0f - d * d * 0.14f);
				best = std::max(best, H * p);
			}
		return best;
	}
	// One number per six-sided column of rock.
	float hexes(double fx, double fz, uint32_t s) const {
		constexpr int C = 8;
		int cx = int(std::floor(fx / C)), cz = int(std::floor(fz / C));
		float best = 1e9f;
		uint32_t id = 0;
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++) {
				uint32_t q = hash2(imod(cx + dx, W / C), cz + dz, seed ^ s);
				float ax = float(fx - (cx + dx + 0.5 + (((cz + dz) & 1) ? 0.45 : 0.0) + 0.2 * h01(q)) * C), az = float(fz - (cz + dz + 0.4 + 0.2 * h01(mix32(q))) * C);
				float d = ax * ax + az * az;
				if (d < best) { best = d; id = q; }
			}
		return h01(mix32(id + 7));
	}
	float volcano(double fx, double fz, float &h, uint8_t &mark) const {
		constexpr int C = 2048;
		int cx = int(std::floor(fx / C)), cz = int(std::floor(fz / C));
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++) {
				uint32_t q = hash2(imod(cx + dx, W / C), cz + dz, seed ^ 8181u);
				double ox = (cx + dx + 0.25 + 0.5 * h01(mix32(q + 1))) * C, oz = (cz + dz + 0.25 + 0.5 * h01(mix32(q + 2))) * C;
				float rad = 180.0f + 170.0f * h01(mix32(q + 3)), ax = float(fx - ox), az = float(fz - oz);
				float d = std::sqrt(ax * ax + az * az) / rad;
				if (d >= 1) continue;
				d += n2(fx, fz, 64, 31) * 0.10f * d + n2(fx, fz, 16, 32) * 0.02f;
				float top = 60.0f + 45.0f * h01(mix32(q + 4)), up = 1.0f - clampf(d, 0, 1);
				float cone = top * up * (0.45f + 0.55f * up), lip = 0.16f;
				if (d < lip) {
					float rim = top * (1 - lip) * (0.45f + 0.55f * (1 - lip));
					cone = rim - 16.0f * smooth(lip, lip * 0.55f, d);
					mark = d < lip * 0.62f ? 2 : 1;
				} else mark = 1;
				h += cone;
				return cone;
			}
		return 0;
	}
	float craters(double fx, double fz) const {
		static const int CELL[4] = { 2048, 512, 128, 32 };
		struct Hole { double x, z; float rad; };
		struct Near { const Generator *g = nullptr; uint32_t seed = 0; int cx = 0, cz = 0, n = 0; Hole h[9]; }; // the craters around the last cell asked for
		static thread_local Near near_by[4];
		float h = 0;
		for (int layer = 0; layer < 4; layer++) {
			int cell = CELL[layer];
			int cx = int(std::floor(fx / cell)), cz = int(std::floor(fz / cell));
			Near &m = near_by[layer];
			if (m.g != this || m.seed != seed || m.cx != cx || m.cz != cz) {
				m.g = this; m.seed = seed; m.cx = cx; m.cz = cz; m.n = 0;
				for (int dz = -1; dz <= 1; dz++)
					for (int dx = -1; dx <= 1; dx++) {
						uint32_t q = hash2(imod(cx + dx, W / cell), cz + dz, seed ^ (500u + layer));
						if ((q & 3) == 0) continue;
						m.h[m.n++] = { (cx + dx + 0.2 + 0.6 * h01(mix32(q + 1))) * cell, (cz + dz + 0.2 + 0.6 * h01(mix32(q + 2))) * cell, cell * (0.10f + 0.24f * h01(mix32(q + 3))) };
					}
			}
			for (int i = 0; i < m.n; i++) {
				const float rad = m.h[i].rad, ax = float(fx - m.h[i].x), az = float(fz - m.h[i].z), d2 = ax * ax + az * az;
				if (d2 > rad * rad * 2.6f) continue;
				float d = std::sqrt(d2) / rad;
				if (d > 1.6f) continue;
				if (layer < 2) d += n2(fx, fz, 64, 33) * 0.06f;
				float depth = std::min(rad * 0.30f, 38.0f), rim = depth * 0.34f;
				if (d < 1.0f) {
					// flat floor, terraced wall, and a peak in the middle of the big ones
					float wall = smooth(0.62f, 1.0f, d);
					h += lerpf(-depth, rim, wall);
					if (layer == 0) h += depth * 0.75f * (1.0f - smooth(0.0f, 0.2f, d));
				} else h += rim * (1.0f - smooth(1.0f, 1.6f, d));
			}
		}
		return h;
	}
	// A cone with an open top. d: 0 in the middle, 1 at the foot.
	static float cone_of(float d, float top, uint8_t &mark) {
		float up = 1.0f - clampf(d, 0, 1), lip = 0.16f;
		mark = 1;
		if (d >= lip) return top * up * (0.45f + 0.55f * up);
		if (d < lip * 0.62f) mark = 2;
		return top * (1 - lip) * (0.45f + 0.55f * (1 - lip)) - 16.0f * smooth(lip, lip * 0.55f, d);
	}
	// Shapes the land around one natural wonder.
	void sculpt(const Feat &f, int x, int z, float &h, Surface &s) const {
		double fx = x + 0.5, fz = z + 0.5;
		float dx = float(gap_x(x, f.x)), dz = float(z - f.z), d = std::sqrt(dx * dx + dz * dz) / f.r;
		float u = dx * f.ux + dz * f.uz, w = dx * f.uz - dz * f.ux;
		const float n16 = n2(fx, fz, 16, 111), n64 = n2(fx, fz, 64, 112);
		switch (f.kind) {
			case F_PEAK: {
				if (d >= 1.05f) return;
				d += (n64 * 0.10f + n2(fx, fz, 256, 113) * 0.16f) * d;
				float k = clampf(1 - d, 0, 1), a = 1.0f - std::fabs(n2(fx, fz, 128, 114) + n64 * 0.25f) * 2.0f, b = 1.0f - std::fabs(n64 + n16 * 0.3f) * 2.0f;
				float cone = f.H * (k * k * 0.7f + k * 0.3f) * (0.74f + 0.20f * a + 0.08f * b);
				h = std::max(h, lerpf(h, std::max(f.base, has_liquid ? float(SEA) + 2 : 0.0f), smooth(0, 0.6f, k)) + cone);
			} break;
			case F_VOLCANO: {
				if (d >= 1) return;
				d += n64 * 0.10f * d + n16 * 0.02f;
				uint8_t m = 0;
				float cone = cone_of(d, f.H, m);
				if (f.sharp) { // slopes that get steeper towards a flat top, seen from far away
					const float up = 1 - clampf(d, 0, 1);
					cone = f.H * std::min(0.96f, 0.22f * up + 0.98f * up * up) - (d < 0.07f ? 6.0f : 0.0f);
				}
				h = lerpf(h, std::max(f.base, has_liquid ? float(SEA) : 0.0f), 1 - smooth(0.5f, 1.0f, d)) + cone;
				if (f.sharp) { // asleep: forest at the foot, bare rock, then snow
					float t = cone / f.H + n64 * 0.05f + n16 * 0.03f;
					uint16_t snow = f.biome >= 0 ? biomes[f.biome].snow : 0;
					if (t > 0.42f && snow) s.paint = snow;
					else if (t > 0.2f) s.paint = f.a;
					s.solid = true;
					s.clear = t > 0.2f;
					return;
				}
				// streams of lava down the sides
				if (cone > 2) { s.volcano = m; if (m == 1 && std::fabs(n2(fx, fz, 128, 115) + n16 * 0.1f) < 0.018f * (1.2f - d)) { s.volcano = 2; h -= 1; } }
				s.clear = s.solid = true;
			} break;
			case F_CRATER: {
				if (d > 1.6f) return;
				d += n64 * std::min(0.08f, 12.0f / f.r);
				float rim = f.H * 0.3f, flat = lerpf(h, f.base, 1 - smooth(0.9f, 1.6f, d));
				if (d < 1) {
					float t = smooth(0.62f, 1.0f, d) * 3, st = std::floor(t); // terraced wall
					h = flat + lerpf(-f.H, rim, clampf((st + smooth(0.45f, 1.0f, t - st)) / 3, 0, 1)) + n16 * 2;
					if (f.sharp) h += f.H * 0.8f * (1 - smooth(0.0f, 0.18f, d)); // a peak in the middle
					if (f.a && d < 0.6f) s.paint = n64 + n16 * 0.5f > 0.05f ? f.a : 0;
				} else h = flat + rim * (1 - smooth(1.0f, 1.6f, d));
				if (has_liquid) h = std::max(h, SEA + 1.0f);
			} break;
			case F_TABLE: {
				if (d > 1.25f) return;
				d += n64 * 0.14f + n16 * 0.04f;
				float t = 1 - smooth(0.86f, 0.97f, d), t2 = 1 - smooth(0.9f, 1.25f, d);
				h = std::max(h, lerpf(h, f.base, t2) + f.H * (t * 0.86f + t2 * 0.14f) * (f.sharp ? std::sqrt(clampf(1 - d * d * 0.7f, 0, 1)) : 1.0f) + n64 * 2 * t);
			} break;
			case F_FALLS: {
				if (d > 1.2f) return;
				float un = u / f.r, wn = w / f.r, base = std::max(f.base, has_liquid ? SEA + 2.0f : 0.0f), top = std::floor(base + f.H), sw = clampf(f.r * 0.075f, 3.0f, 16.0f) + n2(u, 0.5, 32, 116) * 2;
				if (f.sharp) sw = f.r * 0.34f; // the wide ones: Niagara, Victoria
				float bow = 1 - wn * wn / 0.2f, e = (bow > 0 ? -0.2f * bow : 0.0f) + n16 * 0.012f + n2(w, 0.5, 32, 118) * smooth(sw, sw + 14, std::fabs(w)) * 9 / f.r; // the cliff bends back in the middle, with ribs in its face
				float side = 1 - smooth(0.55f, 1.05f, std::fabs(wn) + n64 * 0.12f), back = smooth(-1.1f, -0.55f, un + n64 * 0.1f);
				float w2 = w + n2(fx, fz, 64, 117) * 7 * smooth(e * f.r - 4, e * f.r - 40, u);
				float pool = std::sqrt((un - e - 0.16f) * (un - e - 0.16f) + wn * wn * (f.sharp ? 0.35f : 1.0f)) / 0.2f + n16 * 0.1f;
				float eb = e * f.r;
				h = lerpf(h, base, side * back * (1 - smooth(0.4f, 1.1f, un)));
				if (u < eb) {
					h += f.H * side * back * (0.94f + 0.06f * smooth(eb, eb - 12, u)) + (n64 * 3 + n16) * side * (std::fabs(w2) > sw + 3 ? 1 : 0);
					float up = smooth(-0.62f, -0.5f, un); // the stream starts in a spring up there
					if (std::fabs(w2) < sw * up + 3 && side * back > 0.85f) {
						h = std::fabs(w2) < sw * up ? top - 4 : std::max(h, top + (u < eb - 3 ? 1.0f : 0.0f));
						if (std::fabs(w2) < sw * up) { s.wet = int16_t(top - 1); s.paint = gravel; }
					}
				} else if (u < eb + 2.5f && std::fabs(w) < sw - 0.5f) { h = base - 5; s.wet = int16_t(top - 1); s.paint = gravel; }
				else if (pool < 1) { h = std::min(h, base - 1 - 5 * (1 - pool * pool)); s.wet = int16_t(base - 1); s.paint = gravel; }
				else if (pool < 1.5f) { h = std::max(h, base); if (n16 > 0.12f) h += 2; }
				if (d < 1.0f) s.solid = true;
				if (s.wet && f.b) s.fluid = f.b;
				if (std::fabs(w2) < sw + 4 || pool < 1.6f || std::fabs(u - eb) < 5) s.clear = true;
			} break;
			case F_SPRINGS: {
				if (d > 1.1f) return;
				float k = 1 - smooth(0.7f, 1.1f, d + n64 * 0.15f), base = std::max(f.base, has_liquid ? SEA + 2.0f : 0.0f);
				h = lerpf(h, base + std::floor(n64 * 5 + 2) * 1.0f, k);
				if (k < 0.8f) return;
				constexpr int C = 32;
				int cx = int(std::floor(fx / C)), cz = int(std::floor(fz / C));
				float best = 9; uint32_t id = 0;
				for (int a = -1; a <= 1; a++)
					for (int b = -1; b <= 1; b++) {
						uint32_t q = hash2(imod(cx + b, W / C), cz + a, seed ^ 6400);
						if ((q & 3) == 0) continue;
						float ax = float(fx - (cx + b + 0.25 + 0.5 * h01(mix32(q + 1))) * C), az = float(fz - (cz + a + 0.25 + 0.5 * h01(mix32(q + 2))) * C);
						float e = std::sqrt(ax * ax + az * az) / (4.0f + 9.0f * h01(mix32(q + 3))) + n16 * 0.12f;
						if (e < best) { best = e; id = q; }
					}
				float lev = std::floor(base + 1);
				s.clear = s.solid = true;
				if (best < 1.9f) h = lerpf(lev, h, smooth(1.35f, 1.9f, best));
				if (best < 0.75f) { h = lev - 2 - 4 * (1 - best); s.wet = int16_t(lev); s.paint = best < 0.3f && (id & 64) ? f.c : f.a; }
				else if (best < 1.35f) s.paint = best < 1.0f ? f.a : (best < 1.2f ? f.b : 0);
			} break;
			case F_LAKE: {
				if (d > 1.4f) return;
				d += n64 * 0.22f + n16 * 0.05f;
				float lev = float(f.y ? f.y : int(std::max(f.base, has_liquid ? SEA + 0.0f : 0.0f)));
				h = lerpf(std::max(h, lev + 1), h, smooth(1.05f, 1.4f, d));
				h = lerpf(lev + 1, h, smooth(0.95f, 1.35f, d));
				if (d < 1) {
					s.solid = true;
					if (f.c) { h = lev; s.paint = f.c; s.clear = true; } // a lake of solid stuff: lava, ice, glass
					else { h = lev + 0.5f - std::max(f.H, 4.0f) * smooth(1.0f, 0.5f, d) - 1; s.wet = int16_t(lev); s.paint = f.a; }
				} else if (d < 1.12f && f.b) { s.paint = f.b; s.clear = true; }
			} break;
			case F_RIFT: {
				if (std::fabs(u) > f.len || std::fabs(w) > f.r * 6) return;
				if (f.y) h = lerpf(h, std::max(h, f.y + n64 * 5 + n2(fx, fz, 256, 126) * 14), (1 - smooth(2.0f, 6.0f, std::fabs(w) / f.r)) * (1 - smooth(0.8f, 1.0f, std::fabs(u) / f.len))); // the high plain it cuts through
				if (std::fabs(w) > f.r * 1.9f) return;
				float bend = (n2(f.x + u, f.z + 0.5, 1024, 118) * 0.9f + n2(f.x + u, f.z + 0.5, 256, 119) * 0.35f) * f.r;
				float q = std::fabs(w - bend) / f.r + n64 * 0.16f + n16 * 0.05f, end = 1 - smooth(0.82f, 1.0f, std::fabs(u) / f.len);
				if (q > 1.05f) return;
				float t = smooth(0.10f, 1.0f, q) * 5, st = std::floor(t), low = std::max((f.y ? f.y : f.base) - f.H, has_liquid && !f.sharp ? SEA - 4.0f : 22.0f); // sharp: a trench under the sea
				float floor_ = lerpf(low, h, clampf((st + smooth(0.55f, 0.95f, t - st)) / 5, 0, 1));
				h = lerpf(h, std::min(h, floor_), end);
				if (q < 0.10f && f.a && end > 0.9f) { s.paint = f.a; h = low; s.clear = true; }
			} break;
			case F_SPIRES: {
				if (d > 1) return;
				float k = 1 - smooth(0.7f, 1.0f, d + n64 * 0.1f), p = pillars(fx, fz, f.sharp ? 32 : 64, 6600, 0.55f, f.sharp ? 4.0f : 8.0f, f.sharp ? 13.0f : 20.0f, f.H * 0.25f, f.H, f.sharp);
				h += p * k;
				if (f.a && p * k > 3) s.paint = f.a;
			} break;
			case F_CAVERN: if (d < 1.1f) s.land = std::max(s.land, 5.0f); break;
			default: break;
		}
	}
	void level_pads(int x, int z, float &h, Surface &s) const {
		for (uint16_t i : pad_at.at(x, z)) {
			const Pad &p = pads[i];
			float dx = float(gap_x(x, p.x)), dz = float(z - p.z), d = std::sqrt(dx * dx + dz * dz) - p.r;
			if (d >= p.edge) continue;
			float k = d <= 0 ? 1.0f : 1 - smooth(0, 1, d / p.edge);
			if (p.flags & PAD_SOFT) k *= 0.75f;
			h = lerpf(h, p.y + 0.5f, k);
			if (d < 4) { s.solid = s.clear = true; s.wet = 0; s.volcano = 0; s.crack = 0; s.paint = 0; s.plants = (p.flags & PAD_KEEP_PLANTS) != 0; if (!(p.flags & PAD_SEABED)) { s.bank = 1; s.land = std::max(s.land, 6.0f); } }
		}
	}
	// Regions with their own biome bring its landforms with them.
	void lean(int x, int z, double fx, double fz, float *L, float *base = nullptr, float *sunk = nullptr) const {
		for (uint16_t i : feat_at.at(x, z)) {
			const Feat &f = feats[i];
			if (f.biome < 0) continue;
			float w = 1 - smooth(0.8f, 1.12f, region_d(f, fx, fz));
			if (w <= 0) continue;
			for (int k = 0; k < L_N; k++) L[k] *= 1 - w;
			add_land(f.biome, fx, fz, w, L);
			if (base && f.kind == F_REGION && f.H != 0) { *base = lerpf(*base, SEA + f.H + n2(fx, fz, 128, 119) * 5.0f, w); *sunk = w; } // a bay, or land raised to one height
		}
	}
	Surface shape(int x, int z) const {
		Surface s;
		double fx = x + 0.5, fz = z + 0.5;
		if (kind == STATION) return s;
		if (kind == SKY) return sky_shape(*this, x, z);
		float d8 = n2(fx, fz, 8, 3), d32 = n2(fx, fz, 32, 2), d64 = n2(fx, fz, 64, 1), d256 = n2(fx, fz, 256, 7);
		float detail = d256 * 0.5f + d64 * 0.32f + d32 * 0.14f + d8 * 0.04f;
		float L[L_N], h, open = 1;
		float calm = smooth(38.0f, 150.0f, site_dist(x, z)); // crash sites get gentle ground
		if (mw) {
			// The warp gives coasts bays and headlands that the map is too coarse to hold.
			double wx = fx + d256 * 95.0 + n2(fx, fz, 64, 5) * 30.0 + d8 * 2.0;
			double wz = fz + n2(fx, fz, 256, 9) * 95.0 + n2(fx, fz, 64, 6) * 30.0;
			wz = wz < 0 ? 0 : (wz > D - 1 ? D - 1 : wz);
			float base, sunk = 0;
			sample(wx, wz, fx, fz, base, L);
			lean(x, z, fx, fz, L, &base, &sunk);
			s.land = base - float(SEA);
			open = s.land > 0 ? smooth(0.0f, 9.0f, s.land) : smooth(0.0f, 14.0f, -s.land) * 0.6f;
			open = std::max(open, sunk);
			for (int k = 0; k < L_N; k++) L[k] *= k == L_ROUGH ? 0.3f + 0.7f * calm : calm;
			h = base + detail * (2.0f + L[L_ROUGH] * 46.0f * open);
		} else {
			double wx, wz;
			warp(fx, fz, wx, wz);
			for (int k = 0; k < L_N; k++) L[k] = 0;
			int n = bands;
			float t = drift(wx, wz) * n;
			int b = int(t);
			float f = t - b, to = 0;
			int o = b;
			if (f < 0.15f && b > 0) { o = b - 1; to = 0.5f - f / 0.3f; }
			else if (f > 0.85f && b < n - 1) { o = b + 1; to = 0.5f - (1 - f) / 0.3f; }
			add_land(b, fx, fz, 1 - to, L);
			if (to > 0) add_land(o, fx, fz, to, L);
			lean(x, z, fx, fz, L);
			h = float(SEA) + 14.0f + n2(fx, fz, 1024, 8) * 26.0f + detail * (4.0f + 34.0f * L[L_ROUGH]);
		}
		if (L[L_ALP] > 0.01f) {
			// ridges on ridges: sharp crests, deep valleys between them
			float a = 1.0f - std::fabs(n2(fx, fz, 1024, 4) * 0.62f + n2(fx, fz, 512, 11) * 0.5f) * 2.3f;
			float b = 1.0f - std::fabs(n2(fx, fz, 256, 12) + d64 * 0.12f) * 2.4f, c = 1.0f - std::fabs(d64 + d32 * 0.3f) * 2.2f;
			a = clampf(a, 0, 1); b = clampf(b, 0, 1); c = clampf(c, 0, 1);
			h += L[L_ALP] * open * (a * a * (0.6f + 0.4f * b) * 88.0f + a * b * c * 26.0f - 6.0f);
		}
		if (L[L_MESA] > 0.01f) {
			float m = n2(fx, fz, 512, 13) * 0.62f + n2(fx, fz, 128, 14) * 0.5f + d32 * 0.09f + d8 * 0.035f;
			h += L[L_MESA] * open * (smooth(-0.08f, 0.10f, m) * 7.0f + smooth(0.10f, 0.14f, m) * 27.0f + smooth(0.24f, 0.27f, m) * 24.0f + smooth(0.36f, 0.38f, m) * 10.0f);
		}
		if (L[L_CANYON] > 0.01f) {
			float c = std::fabs(n2(fx, fz, 512, 15) * 0.8f + n2(fx, fz, 128, 16) * 0.28f + d32 * 0.05f);
			float p = smooth(0.02f, 0.24f, c) * 4.0f, st = std::floor(p);
			h += L[L_CANYON] * open * ((st + smooth(0.6f, 0.95f, p - st)) * 11.5f - 5.0f);
			if (has_liquid && s.land > 0) {
				float k = L[L_CANYON] * (1.0f - smooth(0.014f, 0.034f, c));
				h = lerpf(h, float(SEA) - 3.0f, k);
				s.bank = std::min(s.bank, 1 - k);
			}
		}
		if (L[L_DUNE] > 0.01f) {
			float d = clampf(1.0f - std::fabs(n2(fx + d64 * 9.0, fz * 0.42, 64, 17)) * 2.3f, 0, 1), e = clampf(1.0f - std::fabs(n2(fx, fz * 0.6, 256, 18)) * 2.0f, 0, 1);
			h += L[L_DUNE] * open * (d * d * 9.0f + e * e * 13.0f);
		}
		if (L[L_KARST] > 0.01f) h += L[L_KARST] * open * pillars(fx, fz, 64, 6100, 0.62f, 9, 21, 26, 78, false);
		if (L[L_SPIRE] > 0.01f) h += L[L_SPIRE] * open * pillars(fx, fz, 32, 6200, 0.6f, 5, 12, 14, 64, true);
		if (L[L_HEX] > 0.01f) {
			float g = smooth(-0.15f, 0.3f, n2(fx, fz, 128, 19));
			h += L[L_HEX] * open * (std::floor(hexes(fx, fz, 6300) * 6.0f) * 2.2f * (0.35f + g) + g * 13.0f);
		}
		if (L[L_STEP] > 0.01f) {
			float t = h / 6.0f, f = std::floor(t);
			h = lerpf(h, (f + smooth(0.68f, 1.0f, t - f)) * 6.0f, L[L_STEP] * (s.land > 2 ? 1.0f : 0.0f));
		}
		if (L[L_VOLCANO] > 0.2f) {
			float cone = 0;
			uint8_t mark = 0;
			volcano(fx, fz, cone, mark);
			h += cone * L[L_VOLCANO] * open;
			if (cone > 2 && L[L_VOLCANO] > 0.6f) s.volcano = mark;
		}
		if (!mw) h += craters(fx, fz) * (1.0f - 0.65f * std::max(L[L_CRACK], L[L_HEX]));
		if (L[L_CRACK] > 0.01f) {
			float k = std::fabs(n2(fx, fz, 256, 20) * 0.8f + d64 * 0.26f + d8 * 0.02f), c = 1.0f - smooth(0.012f, 0.05f, k);
			s.crack = c * L[L_CRACK];
			h -= s.crack * 26.0f;
		}
		if (mw) {
			if (s.land > 1.5f) h = std::max(h, float(SEA) - 2.0f + std::min(4.0f, s.land));
			// Rivers and lakes sit at sea level, so their valleys deepen as the land rises.
			if (L[L_RIVER] > 0.02f && s.land > 0.5f) {
				float r = std::fabs(n2(fx, fz, 1024, 24) * 0.72f + n2(fx, fz, 256, 25) * 0.26f + d64 * 0.05f);
				float lake = n2(fx, fz, 512, 26) + d64 * 0.1f;
				float k = L[L_RIVER] * (1.0f - smooth(24.0f, 46.0f, s.land));
				float v = std::min(smooth(0.010f, 0.022f + 0.05f * k, r), 1.0f - smooth(0.37f, 0.44f, lake));
				v = lerpf(1.0f, v, smooth(0.0f, 0.35f, k));
				h = lerpf(std::min(h, float(SEA) - 4.0f + d32), h, v);
				s.bank = std::min(s.bank, v);
			}
			if (calm < 1) h = std::max(h, lerpf(std::min(float(SEA) + 2.0f, h + 40.0f), h, smooth(0.0f, 0.4f, calm)));
		}
		for (uint16_t i : feat_at.at(x, z)) if (feats[i].kind != F_REGION && calm > 0.99f) sculpt(feats[i], x, z, h, s);
		if (!pads.empty()) level_pads(x, z, h, s);
		h = clampf(h, 20.0f, 238.0f);
		s.h = h;
		return s;
	}
	float height_f(int x, int z) const { return shape(x, z).h; }
	Surface surface(int x, int z) const {
		Surface s = shape(x, z);
		if (kind != SKY) s.biome = biome_at(x, z);
		return s;
	}
	int edge_dist(int x, int z) const { return std::min(z, D - 1 - z); (void)x; }
	bool near_site(int x, int z, int rad) const { return site_dist(x, z) <= rad; }

	uint16_t rock_of(const BiomeDef &b, int x, int z, int y) const {
		if (!b.strata.empty() && y > SEA - 30) return b.strata[size_t(y + int((n2(x, z, 256, 41) + 1.0f) * 7.0f)) / 2 % b.strata.size()];
		return b.rock ? b.rock : stone;
	}
	// slope: the largest step to a neighbouring column.
	void top_blocks(const Surface &s, int x, int z, int h, int slope, uint16_t &top, uint16_t &under) const {
		const BiomeDef &b = biomes[s.biome];
		top = b.top;
		under = b.under;
		if (s.paint) { top = under = s.paint; return; }
		if (s.crack > 0.62f && b.crack_fill) { top = under = b.crack_fill; return; }
		if (s.volcano) {
			if (s.volcano == 2) { top = under = b.lava ? b.lava : rock_of(b, x, z, h); return; }
			if (slope >= 2 || hash2(x, z, seed ^ 61) % 5 < 3) top = under = rock_of(b, x, z, h);
			return;
		}
		if (has_liquid && h < SEA + 2 && !b.sea) {
			float n = n2(x + 0.5, z + 0.5, 16, 42);
			bool coast = s.land < 3.2f;
			if (h < SEA) {
				uint16_t bed = n > 0.16f && gravel ? gravel : (n < -0.2f && clay ? clay : (sand ? sand : b.under));
				top = under = bed;
			} else if (sand && (coast || n > 0.2f) && b.top != sand && !b.floes && s.bank < 0.9f + coast) top = under = sand;
			return;
		}
		if (h < SEA && has_liquid) { mixed(b, x, z, false, top, under); return; }
		int ry = b.rock_y == 999 ? 999 : b.rock_y + int(n2(x + 0.5, z + 0.5, 32, 43) * 16.0f), sy = b.snow_y == 999 ? 999 : b.snow_y + int(n2(x + 0.5, z + 0.5, 32, 44) * 12.0f);
		if (h >= sy && slope < 5 && b.snow) { top = b.snow; under = slope < 3 ? b.snow : rock_of(b, x, z, h); return; }
		const bool bare = slope >= 3 || h >= ry;
		if (bare) top = under = rock_of(b, x, z, h);
		mixed(b, x, z, bare, top, under);
	}
	// Ground is never one block from end to end: other kinds lie in it in large patches with round borders.
	void mixed(const BiomeDef &b, int x, int z, bool bare, uint16_t &top, uint16_t &under) const {
		for (size_t i = 0; i < b.mix.size(); i++) {
			const MixDef &m = b.mix[i];
			if (m.rock != bare) continue;
			float n = n2(x + 0.5, z + 0.5, m.cell, 460u + uint32_t(i));
			if (n + 0.2f < m.cut) continue; // the finer noise cannot lift it any more
			if (n + 0.2f * n2(x + 0.5, z + 0.5, 8, 480u + uint32_t(i)) < m.cut) continue;
			top = m.top;
			if (m.under) under = m.under;
			return;
		}
	}
	// The kind of rock at a height: beds of about 14 blocks that rise and fall, broken by faults.
	uint16_t bed(const std::vector<uint16_t> &list, int y, int rise, int fault, uint16_t common) const {
		if (list.empty()) return common;
		return ((y + rise) / 14) % 4 == 1 ? list[size_t(imod(fault, int(list.size())))] : common; // one other rock per region, every fourth layer
	}

	// ---- domes, floating islands, arches
	void gather(int x0, int z0, int x1, int z1, std::vector<Over> &out) const {
		if (!any_over) return;
		for (Over o : arches) {
			o.x = x0 + gap_x(o.x, x0);
			if (o.x + o.rad * 1.3f < x0 || o.x - o.rad * 1.3f > x1 || o.z + o.rad * 1.3f < z0 || o.z - o.rad * 1.3f > z1) continue;
			out.push_back(o);
		}
		constexpr int C = 256, R = 80;
		for (int cz = int(std::floor((z0 - R) / double(C))); cz <= int(std::floor((z1 + R) / double(C))); cz++)
			for (int cx = int(std::floor((x0 - R) / double(C))); cx <= int(std::floor((x1 + R) / double(C))); cx++) {
				uint32_t q = hash2(imod(cx, W / C), cz, seed ^ 7070);
				Over o;
				o.x = cx * C + 70 + int(q % 116); o.z = cz * C + 70 + int(mix32(q) % 116);
				if (o.z < 100 || o.z > D - 100) continue;
				int wx = imod(o.x, W);
				o.biome = biome_at(wx, o.z);
				const BiomeDef &b = biomes[o.biome];
				float roll = h01(mix32(q + 3)), size = h01(mix32(q + 9));
				if (b.dome && roll < 0.3f) { o.kind = O_DOME; o.rad = b.dome_min + size * (b.dome_max - b.dome_min); }
				else if (roll < b.isles) { o.kind = O_ISLE; o.rad = 18 + size * size * 44; }
				else if (roll < b.isles + b.arches) { o.kind = O_ARCH; o.rad = 16 + size * 20; o.q = (q & ~7u) | uint32_t(mix32(q + 21) % 5); }
				else continue;
				if (o.x + o.rad * 1.3f < x0 || o.x - o.rad * 1.3f > x1 || o.z + o.rad * 1.3f < z0 || o.z - o.rad * 1.3f > z1) continue;
				if (site_dist(o.x, o.z) < o.rad + 90) continue;
				Surface s = shape(wx, o.z);
				if (has_liquid && s.h < SEA + 1 && o.kind != O_ISLE) continue;
				o.base = s.h;
				o.q = q;
				if (o.kind == O_ISLE) {
					o.H = o.rad * (0.55f + 0.4f * h01(mix32(q + 12)));
					o.base = clampf(std::max(s.h + 26.0f + o.H, 150.0f) + 36.0f * h01(mix32(q + 11)), 0, 226);
				} else {
					static const float DIR[4][2] = { { 1, 0 }, { 0, 1 }, { 0.7071f, 0.7071f }, { 0.7071f, -0.7071f } };
					o.ux = DIR[mix32(q + 5) & 3][0]; o.uz = DIR[mix32(q + 5) & 3][1];
					o.H = o.rad * (0.95f + 0.5f * h01(mix32(q + 6)));
					o.thick = 5.0f + 5.0f * h01(mix32(q + 7));
				}
				out.push_back(o);
			}
	}
	// The blocks bot..top that an overhang fills in this column. ground: height of the land below.
	bool over_at(const Over &o, int x, int z, int ground, int &bot, int &top) const {
		float dx = float(x - o.x), dz = float(z - o.z), d2 = dx * dx + dz * dz;
		if (o.kind == O_DOME) {
			if (d2 >= o.rad * o.rad) return false;
			float in = (o.rad - 3) * (o.rad - 3) - d2;
			top = int(std::min(244.0f, o.base + std::sqrt(o.rad * o.rad - d2) * 0.85f));
			bot = std::max(ground, in > 0 ? int(o.base + std::sqrt(in) * 0.85f) : 0);
			return top >= bot;
		}
		if (o.kind == O_ISLE) {
			if (d2 >= o.rad * o.rad * 1.7f) return false;
			double fx = x + 0.5, fz = z + 0.5;
			float d = std::sqrt(d2) / o.rad + n2(fx, fz, 32, 51) * 0.34f + n2(fx, fz, 8, 52) * 0.08f, t = 1.0f - d;
			if (t <= 0) return false;
			float up = n2(fx, fz, 32, 53) * 4.0f + smooth(0.0f, 0.5f, t) * 5.0f;
			float down = t * o.H * (0.75f + 0.35f * n2(fx, fz, 16, 54)) + std::max(0.0f, n2(fx, fz, 8, 55)) * 14.0f * t + 1.5f;
			top = int(o.base + up); bot = int(o.base - down);
			return bot > ground + 6;
		}
		// Arches. No two alike: each leans, bends and swells its own way.
		// style 0: one bow, 1: a level bridge, 2: two bows on a middle pillar, 3: a row of bows like a cathedral, 4: broken in the middle
		const int style = o.q & 7;
		auto way = [&](int k) { return h01(mix32((o.q >> 3) + k)) * 2.0f - 1.0f; };
		float r = o.rad, us = dx * o.ux + dz * o.uz, w = dx * o.uz - dz * o.ux;
		us += way(1) * r * 0.22f * (1 - us * us / (r * r));
		float u = std::fabs(us);
		if (u >= r) return false;
		w += way(2) * r * 0.30f * (1 - us * us / (r * r)) + n2(x + 0.5, z + 0.5, 32, 57) * o.thick * 0.35f;
		float H = o.H, thick = o.thick * (1.0f + 0.35f * way(3) * us / r + 0.4f * n2(us + o.x, 0.5, 32, 58));
		if (style == 3) { float s3 = r * 0.72f, k = std::floor(w / s3 + 0.5f); if (std::fabs(k) > 1) return false; w -= k * s3; thick *= 0.8f; H *= 1 - 0.14f * std::fabs(k); }
		w = std::fabs(w) + n2(x + 0.5, z + 0.5, 8, 56) * 1.2f;
		float hw = thick * (0.42f + 0.30f * u / r);
		if (w >= hw) return false;
		if (style == 4) { float cut = r * (0.16f + 0.08f * way(4)); if (std::fabs(us - way(5) * r * 0.3f) < cut + n2(x + 0.5, z + 0.5, 8, 59) * 3) return false; }
		float side = std::sqrt(1.0f - w * w / (hw * hw)) * 1.5f - 1.5f, bow = std::sqrt(1.0f - u * u / (r * r));
		float over = o.base + H * bow, in = r - thick, hole = u < in ? (H - thick * 0.8f) * std::sqrt(1.0f - u * u / (in * in)) : -1.0f;
		if (style == 1) over = o.base + H * (0.86f + 0.10f * bow) * std::min(1.0f, (1 - u / r) * 7.0f);
		if (style == 2) {
			float m = std::fabs(u - r * 0.46f), half = r * 0.40f;
			hole = m < half - thick * 0.3f ? (H * 0.8f - thick * 0.6f) * std::sqrt(1.0f - m * m / (half * half)) : -1.0f;
		}
		top = int(over + side + n2(x + 0.5, z + 0.5, 16, 60) * 2.0f);
		bot = hole > 0 ? std::max(int(o.base - 1 + hole - side), ground + 1) : ground + 1;
		top = std::min(top, 244);
		return top >= bot;
	}

	// ---- trees, rocks, corals
	struct Brush {
		std::vector<uint16_t> &b;
		bool wet = false; // may replace water
		uint16_t *cell(int x, int y, int z) const {
			if (x < 0 || z < 0 || x >= CS || z >= CS || y < 1 || y >= WH) return nullptr;
			return &b[size_t(sidx(x, y, z))];
		}
		void put(int x, int y, int z, uint16_t id, bool force) const {
			uint16_t *c = cell(x, y, z);
			if (c && id && (force ? !REG[*c].opaque : (*c == 0 || (wet && REG[*c].shape != SHAPE_CUBE)))) *c = id;
		}
	};
	// x, y, z: the block above the ground. No part may reach further than 8 blocks sideways.
	void tree(const Brush &w, int x, int y, int z, const TreeDef &t, Rng r) const {
		const uint16_t lg = t.log, lf = t.leaves;
		auto trunk = [&](int h, int wide = 1) {
			for (int i = -1; i < h; i++)
				for (int a = 0; a < wide; a++)
					for (int c = 0; c < wide; c++) w.put(x + a, y + i, z + c, lg, true);
		};
		// A chunky crown: a rounded box with a few corners missing, so no two look alike.
		auto crown = [&](int cx, int cy, int cz, int rad, int up, int down) {
			for (int dy = -down; dy <= up; dy++) {
				float k = dy > 0 ? float(dy) / (up + 0.7f) : float(-dy) / (down + 0.9f);
				int q = rad - (k > 0.55f) - (k > 0.85f);
				for (int dz = -q; dz <= q; dz++)
					for (int dx = -q; dx <= q; dx++) {
						int ax = std::abs(dx), az = std::abs(dz);
						if (ax == q && az == q && q > 0) continue;
						if (ax + az >= q * 2 - 1 && q > 1 && (r.next() & 3) == 0) continue;
						if ((ax == q || az == q) && (hash3(cx + dx, cy + dy, cz + dz, 9) & 7) == 0) continue;
						w.put(cx + dx, cy + dy, cz + dz, lf, false);
					}
			}
		};
		static const int D8[8][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } };
		auto limb = [&](int from, int dir, int len, int rise, int &ex, int &ey, int &ez) {
			ex = x; ey = y + from; ez = z;
			for (int i = 0; i < len; i++) {
				ex += D8[dir][0]; ez += D8[dir][1];
				if (i < rise) ey++;
				w.put(ex, ey, ez, lg, true);
			}
		};
		int h, ex, ey, ez;
		switch (t.kind) {
			case T_BIRCH:
				h = 7 + r.range(5);
				crown(x, y + h - 2, z, 2, 3, 2);
				trunk(h);
				break;
			case T_SPRUCE: {
				h = 9 + r.range(9);
				int bare = 1 + r.range(3);
				for (int i = bare; i <= h; i++) {
					int left = h - i, rad = std::min(4, (left + 2) / 3);
					rad -= (left % 3 == 1) + (left % 3 == 2 && rad > 2);
					if (left < 2) rad = left; // the tip
					for (int dz = -rad; dz <= rad; dz++)
						for (int dx = -rad; dx <= rad; dx++)
							if (std::abs(dx) + std::abs(dz) <= rad + rad / 2) w.put(x + dx, y + i, z + dz, lf, false);
				}
				w.put(x, y + h + 1, z, lf, false);
				trunk(h);
			} break;
			case T_PALM: {
				h = 7 + r.range(6);
				int dir = r.range(4), bend = 1 + r.range(3), cx = x, cz = z;
				for (int i = -1; i < h; i++) {
					if (i > h / 2 && bend && (i & 1)) { cx += D8[dir][0]; cz += D8[dir][1]; bend--; w.put(cx, y + i - 1, cz, lg, true); }
					w.put(cx, y + i, cz, lg, true);
				}
				for (auto &d : D8) {
					int len = d[0] && d[1] ? 3 : 4;
					for (int i = 1; i <= len; i++) w.put(cx + d[0] * i, y + h - (i > 2) - (i > 3), cz + d[1] * i, lf, false);
				}
				w.put(cx, y + h, cz, lf, false); w.put(cx, y + h + 1, cz, lf, false);
			} break;
			case T_ACACIA: {
				h = 5 + r.range(3);
				trunk(h - 1);
				int n = 2 + r.range(2), d0 = r.range(4);
				for (int k = 0; k < n; k++) {
					limb(h - 3 + k, (d0 + k * 2 + (k == 2)) % 8, 2 + r.range(2), 3, ex, ey, ez);
					int rad = 3 + (k == 0);
					for (int dz = -rad; dz <= rad; dz++)
						for (int dx = -rad; dx <= rad; dx++) {
							if (std::abs(dx) + std::abs(dz) > rad + rad / 2) continue;
							w.put(ex + dx, ey + 1, ez + dz, lf, false);
							if (std::abs(dx) < rad - 1 && std::abs(dz) < rad - 1) w.put(ex + dx, ey + 2, ez + dz, lf, false);
						}
				}
			} break;
			case T_CACTUS:
				h = 3 + r.range(4);
				for (int i = 0; i < h; i++) w.put(x, y + i, z, lg, true);
				for (int k = 0; k < 2; k++)
					if (h > 3 && r.range(3)) {
						int d = k * 2 + r.range(2), at = 1 + r.range(h - 3);
						w.put(x + D8[d][0], y + at, z + D8[d][1], lg, true);
						for (int i = 0; i < 2; i++) w.put(x + D8[d][0] * 2, y + at + i, z + D8[d][1] * 2, lg, true);
					}
				if (lf && r.range(2)) w.put(x, y + h, z, lf, false);
				break;
			case T_MUSHROOM: {
				h = 6 + r.range(10);
				int rad = 3 + r.range(3);
				trunk(h);
				if (h > 11) for (auto &d : D8) if (!(d[0] && d[1])) for (int i = -1; i < 2; i++) w.put(x + d[0], y + i, z + d[1], lg, true);
				for (int dy = 0; dy < 4; dy++) {
					int q = dy == 0 || dy == 1 ? rad : (dy == 2 ? rad - 1 : rad - 3);
					for (int dz = -q; dz <= q; dz++)
						for (int dx = -q; dx <= q; dx++) {
							int d = dx * dx + dz * dz;
							if (d > q * q + 1 || (dy == 0 && d < (q - 1) * (q - 1))) continue;
							w.put(x + dx, y + h - 1 + dy, z + dz, lf, false);
						}
				}
			} break;
			case T_CRYSTAL: case T_SHARDS: {
				// leaning prisms from one root
				int n = t.kind == T_CRYSTAL ? 3 + r.range(4) : 2 + r.range(2);
				for (int k = 0; k < n; k++) {
					int len = t.kind == T_CRYSTAL ? (k ? 4 + r.range(6) : 8 + r.range(9)) : 2 + r.range(3);
					float lx = k ? (r.f() - 0.5f) * 1.1f : 0.1f, lz = k ? (r.f() - 0.5f) * 1.1f : 0.1f;
					bool fat = k == 0 && len > 8;
					for (int i = -1; i < len; i++) {
						int px = x + int(std::floor(lx * i + 0.5f)), pz = z + int(std::floor(lz * i + 0.5f));
						uint16_t m = (k & 1) && lf ? lf : lg;
						w.put(px, y + i, pz, m, true);
						if (fat && i < len - 3) { w.put(px + 1, y + i, pz, m, true); w.put(px, y + i, pz + 1, m, true); }
						if (fat && i < len / 2) w.put(px + 1, y + i, pz + 1, m, true);
					}
				}
			} break;
			case T_SPIRE: case T_HOODOO: case T_ICESPIKE: {
				h = t.kind == T_HOODOO ? 6 + r.range(9) : 9 + r.range(17);
				for (int i = -3; i < h; i++) {
					int rad = t.kind == T_HOODOO ? (i > h - 4 && i < h - 1 ? 2 : (i < 1 ? 2 : 1)) : (i < h / 4 ? 2 : (i < h * 2 / 3 ? 1 : 0));
					for (int dz = -rad; dz <= rad; dz++)
						for (int dx = -rad; dx <= rad; dx++)
							if (std::abs(dx) + std::abs(dz) <= rad + 1) w.put(x + dx, y + i, z + dz, (lf && (t.kind == T_HOODOO ? (i / 2) % 2 == 0 : i >= h - 2)) ? lf : lg, true);
				}
			} break;
			case T_DEAD:
				h = 4 + r.range(4);
				trunk(h);
				for (int k = 0; k < 3; k++) limb(h - 1 - k, r.range(8), 1 + r.range(3), 2, ex, ey, ez);
				break;
			case T_JUNGLE: {
				h = 13 + r.range(10);
				int d = r.range(4);
				limb(h - 6, d, 4, 2, ex, ey, ez);
				crown(ex, ey + 1, ez, 3, 1, 1);
				limb(h - 9, d ^ 1, 3, 2, ex, ey, ez);
				crown(ex, ey + 1, ez, 2, 1, 1);
				crown(x, y + h, z, 5, 2, 1);
				crown(x, y + h + 2, z, 3, 1, 0);
				trunk(h, 2);
				for (int k = 0; k < 4; k++) for (int i = -1; i < 2 - (k & 1); i++) w.put(x + (k < 2 ? -1 : 2) * (k & 1 ? 1 : 0) + (k & 1 ? 0 : k / 2), y + i, z + (k & 1 ? k / 2 : (k ? 2 : -1)), lg, true);
			} break;
			case T_REDWOOD: {
				h = 24 + r.range(16);
				for (int i = h / 3; i <= h + 1; i++) {
					int left = h + 1 - i, rad = std::min(5, 1 + left / 4);
					rad -= left % 3;
					if (rad < 1) rad = left ? 1 : 0;
					for (int dz = -rad; dz <= rad + 1; dz++)
						for (int dx = -rad; dx <= rad + 1; dx++) {
							int ax = dx > 0 ? dx - 1 : -dx, az = dz > 0 ? dz - 1 : -dz;
							if (ax + az <= rad + rad / 2) w.put(x + dx, y + i, z + dz, lf, false);
						}
				}
				trunk(h, 2);
				for (int i = -1; i < 3; i++) { w.put(x - 1, y + i, z, lg, true); w.put(x + 2, y + i, z + 1, lg, true); w.put(x + 1, y + i, z - 1, lg, true); w.put(x, y + i, z + 2, lg, true); }
			} break;
			case T_CHERRY: {
				h = 5 + r.range(3);
				trunk(h);
				int d = r.range(4);
				for (int k = 0; k < 3; k++) {
					limb(h - 2 + (k == 2), k == 2 ? 4 + r.range(4) : d ^ k, 2 + r.range(2), 2, ex, ey, ez);
					crown(ex, ey + 1, ez, 3, 1, 1);
					for (int j = 0; j < 5; j++) { // hanging sprays
						int px = ex + r.range(7) - 3, pz = ez + r.range(7) - 3, n = 1 + r.range(3);
						for (int i = 0; i < n; i++) w.put(px, ey - 1 - i, pz, lf, false);
					}
				}
				crown(x, y + h + 1, z, 3, 2, 1);
			} break;
			case T_MAPLE:
				h = 5 + r.range(4);
				crown(x, y + h, z, 3, 3, 2);
				limb(h - 3, r.range(4), 3, 2, ex, ey, ez);
				crown(ex, ey + 1, ez, 2, 1, 1);
				trunk(h + 1);
				break;
			case T_BAMBOO:
				h = 9 + r.range(9);
				for (int i = -1; i < h; i++) w.put(x, y + i, z, lg, true);
				for (int i = h / 2; i <= h; i += 2) { int d = r.range(4); w.put(x + D8[d][0], y + i, z + D8[d][1], lf, false); if (i > h - 4) w.put(x + D8[d ^ 1][0], y + i, z + D8[d ^ 1][1], lf, false); }
				w.put(x, y + h, z, lf, false);
				break;
			case T_MANGROVE: {
				h = 7 + r.range(4);
				for (int i = 3; i < h; i++) w.put(x, y + i, z, lg, true);
				for (int k = 0; k < 4; k++) {
					int px = x, pz = z;
					for (int i = 3; i >= -4; i--) { if (i == 2 || i == 0) { px += D8[k][0]; pz += D8[k][1]; } w.put(px, y + i, pz, lg, true); }
				}
				crown(x, y + h, z, 4, 2, 1);
			} break;
			case T_CYPRESS:
				h = 8 + r.range(6);
				for (int i = 1; i <= h; i++) {
					int rad = i > h - 3 ? 0 : 1;
					for (int dz = -rad; dz <= rad; dz++) for (int dx = -rad; dx <= rad; dx++) if (std::abs(dx) + std::abs(dz) < 2 || (i > 2 && i < h - 5)) w.put(x + dx, y + i, z + dz, lf, false);
				}
				trunk(h - 2);
				break;
			case T_BUSH:
				w.put(x, y, z, lg, true);
				crown(x, y + r.range(2), z, 1 + r.range(2), 1, 0);
				break;
			case T_LOG: {
				int d = r.range(2) * 2, len = 4 + r.range(4);
				for (int i = 0; i < len; i++) {
					w.put(x + D8[d][0] * i, y, z + D8[d][1] * i, lg, false);
					if (lf && r.range(3) == 0) w.put(x + D8[d][0] * i, y + 1, z + D8[d][1] * i, lf, false);
				}
			} break;
			case T_PUFF: {
				// flat slabs of blossom on thick limbs, the shape of the second planet
				h = 3 + r.range(4);
				trunk(h + 1);
				int n = 2 + r.range(3), d0 = r.range(4);
				for (int k = 0; k < n; k++) {
					int wx = 2 + r.range(3), wz = 2 + r.range(3), tall = 1 + r.range(2);
					if (k == 0) { ex = x; ey = y + h; ez = z; } else limb(h - 2 + r.range(2), (d0 + k) % 4, 3 + r.range(2), 1 + r.range(3), ex, ey, ez);
					for (int dy = 0; dy <= tall; dy++)
						for (int dz = -wz; dz <= wz; dz++)
							for (int dx = -wx; dx <= wx; dx++) {
								if ((std::abs(dx) == wx && std::abs(dz) == wz) || (dy == tall && (std::abs(dx) == wx || std::abs(dz) == wz))) continue;
								w.put(ex + dx, ey + 1 + dy, ez + dz, lf, false);
							}
				}
			} break;
			case T_FLAT: {
				h = 7 + r.range(6);
				int d = r.range(4), cx = x, cz = z;
				for (int i = -1; i < h; i++) {
					if (i == h / 3 || i == h * 2 / 3) { cx += D8[d][0]; cz += D8[d][1]; w.put(cx, y + i - 1, cz, lg, true); }
					w.put(cx, y + i, cz, lg, true);
					if (i < h / 2) { w.put(cx + 1, y + i, cz, lg, true); w.put(cx, y + i, cz + 1, lg, true); }
				}
				for (int k = 0; k < 3; k++) {
					int rad = k == 0 ? 5 : (k == 1 ? 4 : 2);
					for (int dz = -rad; dz <= rad; dz++)
						for (int dx = -rad; dx <= rad; dx++)
							if (dx * dx + dz * dz <= rad * rad + 1 && !(k == 0 && dx * dx + dz * dz < 4) && (hash3(cx + dx, k, cz + dz, 3) & 7)) w.put(cx + dx, y + h - 1 + k, cz + dz, lf, false);
				}
				for (int k = 0; k < 7; k++) { int px = cx + r.range(9) - 4, pz = cz + r.range(9) - 4; for (int i = 0, n = 1 + r.range(3); i < n; i++) w.put(px, y + h - 2 - i, pz, lf, false); }
			} break;
			case T_BOULDER: {
				int a = 1 + r.range(3), c = 1 + r.range(3), e = 1 + r.range(3);
				for (int dy = -1; dy <= e; dy++)
					for (int dz = -c; dz <= c; dz++)
						for (int dx = -a; dx <= a; dx++) {
							float q = float(dx * dx) / (a * a + 0.5f) + float(dz * dz) / (c * c + 0.5f) + float(dy * dy) / (e * e + 0.5f);
							if (q < 1.15f) w.put(x + dx, y + dy, z + dz, lf && (hash3(x + dx, y + dy, z + dz, 4) & 3) == 0 ? lf : lg, dy < 0);
						}
			} break;
			case T_CORAL: // branching
				for (int k = 0; k < 4; k++) {
					int px = x, pz = z, py = y, len = 3 + r.range(5);
					for (int i = 0; i < len; i++) {
						w.put(px, py, pz, (k & 1) && lf ? lf : lg, false);
						if (i & 1 || r.range(3) == 0) { px += D8[k][0]; pz += D8[k][1]; w.put(px, py, pz, (k & 1) && lf ? lf : lg, false); }
						py++;
					}
				}
				break;
			case T_TUBES:
				for (int k = 0; k < 5; k++) { int px = x + r.range(4), pz = z + r.range(4); for (int i = 0, n = 2 + r.range(5); i < n; i++) w.put(px, y + i, pz, (k & 1) && lf ? lf : lg, false); }
				break;
			case T_FANPILE: {
				int d = r.range(2), wide = 2 + r.range(2);
				for (int dy = 0; dy <= wide + 1; dy++)
					for (int i = -wide; i <= wide; i++)
						if (i * i + (dy - 1) * (dy - 1) <= wide * wide + 1 && (dy > 1 || std::abs(i) < 2)) w.put(x + (d ? i : 0), y + dy, z + (d ? 0 : i), lg, false);
			} break;
			case T_VENT:
				h = 3 + r.range(5);
				for (int i = -1; i < h; i++)
					for (auto &d : D8) if (!(d[0] && d[1]) || i < h / 2) w.put(x + d[0], y + i, z + d[1], lg, true);
				for (int i = -1; i < h - 1; i++) w.put(x, y + i, z, lf ? lf : lg, true);
				break;
			case T_BERG: {
				int rad = 4 + r.range(4), up = 3 + r.range(9);
				for (int dy = -rad; dy <= up; dy++) {
					float q = dy >= 0 ? rad * (1.0f - float(dy) / (up + 1)) : rad * (1.0f - float(dy * dy) / float((rad + 1) * (rad + 1)));
					for (int dz = -rad; dz <= rad; dz++)
						for (int dx = -rad; dx <= rad; dx++)
							if (std::abs(dx) + std::abs(dz) * 1.2f <= q * 1.25f) w.put(x + dx, SEA + 1 + dy, z + dz, dy == up || (dy > 0 && std::abs(dx) + std::abs(dz) * 1.2f > q * 0.9f) ? (lf ? lf : lg) : lg, false);
				}
			} break;
			default: {
				bool big = r.range(5) == 0;
				h = big ? 8 + r.range(4) : 5 + r.range(3);
				crown(x, y + h, z, big ? 4 : 3, 2, 2);
				if (big) for (int k = 0; k < 3; k++) { limb(h - 4 + k, r.range(8), 3, 2, ex, ey, ez); crown(ex, ey, ez, 2 + (k & 1), 1, 1); }
				else if (r.range(2)) crown(x + r.range(3) - 1, y + h + 2, z + r.range(3) - 1, 2, 1, 0);
				trunk(h + 1);
			}
		}
	}
	ColPtr finish(std::vector<uint16_t> &b) const {
		auto c = std::make_shared<Column>();
		if (kind == SKY) c->glow.resize(CS * CS * 2);
		for (int s = 0; s < SECS; s++) c->sec[s] = Section::pack(&b[size_t(s) * CS * CS * CS]);
		for (int z = 0; z < CS; z++)
			for (int x = 0; x < CS; x++) c->rescan(x, z);
		return c;
	}
	// Picks a plant for one spot and grows it upwards (dir 1) or down from a ceiling (dir -1).
	void grow(std::vector<uint16_t> &b, const std::vector<PlantDef> &list, int x, int y, int z, int wx, int wz, int limit, int dir, Rng r, bool on_water) const {
		float roll = r.f();
		for (const PlantDef &p : list) {
			if (p.floats != on_water) continue;
			float d = p.density;
			if (p.clump) d *= n2(wx + 0.5, wz + 0.5, 32, 600u + p.block) > 0.13f ? 3.2f : 0.05f;
			if (roll >= d) { roll -= d; continue; }
			int n = p.tall > 1 ? 1 + r.range(p.tall) : 1;
			n = std::min(n, limit);
			for (int i = 0; i < n; i++) b[sidx(x, y + dir * i, z)] = i == n - 1 && p.tip ? p.tip : p.block;
			return;
		}
	}
	// One vein: a lump of ore around its middle, never further out than LODE blocks.
	static constexpr int LODE = 5;
	void lode(std::vector<uint16_t> &b, int ox, int oy, int oz, const OreDef &od, int vein, Rng r, const CaveDef *cave) const {
		if (ox < -LODE || oz < -LODE || ox >= CS + LODE || oz >= CS + LODE) return;
		int x = ox, y = oy, z = oz;
		for (int v = vein + vein / 2; v > 0; v--) { // some steps meet ore that is there already
			if (x >= 0 && z >= 0 && x < CS && z < CS && y > 0 && y < WH) {
				uint16_t &c = b[sidx(x, y, z)];
				if (c && ((c < is_rock.size() && is_rock[c]) || (cave && (c == cave->floor || c == cave->ceil || c == cave->floor2 || c == cave->ceil2)))) c = od.in(c);
			}
			switch (r.range(7)) {
				case 0: x++; break;
				case 1: x--; break;
				case 2: z++; break;
				case 3: z--; break;
				case 4: y++; break;
				case 5: y--; break;
				default: x = ox; y = oy; z = oz;
			}
			if (std::abs(x - ox) > LODE || std::abs(z - oz) > LODE) { x = ox; y = oy; z = oz; }
		}
	}
	// A vein in the wall of a cave: any ore that belongs at this height, the common ones more often.
	void wall_lode(std::vector<uint16_t> &b, int x, int y, int z, int biome, Rng r, const CaveDef *cave) const {
		auto fits = [&](const OreDef &o) { return o.wall > 0 && y >= o.min_y && y <= o.max_y && (o.biomes >> biome & 1); };
		float all = 0;
		for (const OreDef &o : ores) if (fits(o)) all += o.wall;
		float pick = r.f() * all;
		for (const OreDef &o : ores)
			if (fits(o) && (pick -= o.wall) < 0) { lode(b, x, y, z, o, std::min(o.vein, 8), Rng{ r.next() }, cave); return; }
	}
	bool other(int x, int y, int z) const { return n2(x + 0.5, z + 0.5, 16, 470u + uint32_t(y >> 4)) > 0.38f; }
	void geode(std::vector<uint16_t> &b, int ox, int oy, int oz, const GeodeDef &g, int bx, int bz, Rng r) const {
		const float rad = 4.0f + 2.6f * r.f(), sx = 0.85f + 0.3f * r.f(), sy = 0.85f + 0.3f * r.f();
		for (int y = std::max(3, oy - 8); y <= oy + 8; y++)
			for (int z = std::max(0, oz - 8); z <= std::min(CS - 1, oz + 8); z++)
				for (int x = std::max(0, ox - 8); x <= std::min(CS - 1, ox + 8); x++) {
					float dx = (x - ox) * sx, dy = (y - oy) * sy, dz = float(z - oz), d = std::sqrt(dx * dx + dy * dy + dz * dz) + h01(hash3(bx + x, y, bz + z, seed ^ 4407)) * 0.7f;
					if (d > rad + 1.0f) continue;
					uint16_t &c = b[sidx(x, y, z)];
					if (d > rad) { if (c && c != water) c = g.shell; }
					else if (d > rad - 1.1f) c = other(bx + x, y, bz + z) ? g.shell : g.lining;
					else c = 0;
				}
	}
	const CaveDef *cave_style(int x, int z) const {
		if (caves.empty()) return nullptr;
		float n = clampf((n2(x + 0.5, z + 0.5, 256, 61) * 0.8f + n2(x + 0.5, z + 0.5, 1024, 62) * 0.5f) * 1.1f + 0.5f, 0.0f, 0.999f);
		for (const CaveDef &c : caves) { if (n < c.share) return &c; n -= c.share; }
		return nullptr;
	}

	// A hall deep below: a = what grows on its walls, b = the lake on its floor, c = the lights in its roof. A ramp leads up to daylight.
	template <class F> void cavern(std::vector<uint16_t> &b, const Feat &f, int bx, int bz, F surf) const {
		const float cy = float(f.y), low = cy - f.H * 0.55f; // the floor is flat
		const int lake = f.sharp ? int(cy + f.H * 0.5f) : int(low + f.H * 0.12f); // sharp: drowned
		for (int z = 0; z < CS; z++)
			for (int x = 0; x < CS; x++) {
				int wx = imod(bx + x, W), wz = bz + z;
				float dx = float(gap_x(wx, f.x)), dz = float(wz - f.z), d = std::sqrt(dx * dx + dz * dz) / f.r;
				double fx = wx + 0.5, fz = wz + 0.5;
				const int h = int(surf(x, z).h);
				if (d < 1.3f && h > SEA - 40) {
					d += n2(fx, fz, 32, 120) * 0.22f + n2(fx, fz, 8, 121) * 0.05f;
					// the whole hall is cut into one rock: a, unless a shines
					if (f.a && !REG[f.a].light && d < 1.12f)
						for (int y = std::max(4, int(low) - 4); y <= std::min(int(cy + f.H * 1.25f) + 3, h - 6); y++) b[sidx(x, y, z)] = f.a;
					if (d < 1) {
						float up = std::sqrt(1 - d * d) * f.H;
						int y1 = std::min(int(cy + up * (0.8f + n2(fx, fz, 16, 122) * 0.35f)), h - 6), y0 = std::max(5, int(low + (d > 0.62f ? (d - 0.62f) * f.H * 1.3f : 0.0f) + n2(fx, fz, 16, 123) * 3));
						// a few columns still hold the roof
						bool column = d < 0.85f && pillars(fx, fz, 64, 6700, 0.35f, 3, 7, 1, 1, false) > 0.2f;
						if (!column)
							for (int y = y0; y <= y1; y++) b[sidx(x, y, z)] = f.b && y <= lake ? f.b : 0;
						if (f.a && REG[f.a].light && y0 > 6 && n2(fx, fz, 16, 124) > 0.42f) { // what shines lies in a few patches
							for (int y = y0 - 2; y < y0; y++) b[sidx(x, y, z)] = f.a;
							if (y1 < h - 7 && y1 > y0) for (int y = y1 + 1; y < y1 + 3; y++) b[sidx(x, y, z)] = f.a;
						}
						if (f.c && y1 > y0 + 6 && !column) {
							float p = pillars(fx, fz, 32, 6900, 0.4f, 2, 5, f.H * 0.2f, f.H * 0.7f, true);
							for (int k = 0; k < int(p) && y0 + k < y1; k++) b[sidx(x, y0 + k, z)] = f.c;
							p = pillars(fx, fz, 32, 6901, 0.4f, 2, 5, f.H * 0.15f, f.H * 0.6f, true);
							for (int k = 0; k < int(p) && y1 - k > y0; k++) b[sidx(x, y1 - k, z)] = f.c;
						}
					}
				}
				// the way out
				float u = dx * f.ux + dz * f.uz - f.r * 0.7f, w = std::fabs(dx * f.uz - dz * f.ux + n2(fx, fz, 64, 125) * 12 * smooth(0, 30, u));
				if (u > 0 && w < 4.5f && surf(x, z).wet == 0) {
					float y = low + f.H * 0.15f + 1 + u * 0.55f;
					if (y > h + 2 || (has_liquid && h < SEA + 2)) continue;
					float r2 = 1 - w * w / 20.0f;
					for (int k = std::max(5, int(y)); k <= int(y + 2.5f + 3.5f * r2) && k <= h; k++) b[sidx(x, k, z)] = 0;
				}
			}
	}

	ColPtr generate(int cx, int cz, const std::unordered_map<uint32_t, uint16_t> *edits) const {
		std::vector<uint16_t> b(size_t(CS) * CS * WH, 0);
		if (kind == STATION) {
			station_column(*this, cx, cz, b.data());
		} else if (kind == SKY)
			sky_land(*this, b, cx * CS, cz * CS);
		else
			land(b, cx * CS, cz * CS);
		if (edits)
			for (auto &e : *edits)
				if (e.first < b.size()) b[e.first] = e.second;
		return finish(b);
	}
	void land(std::vector<uint16_t> &b, const int bx, const int bz) const {
		// one extra column on every side, to know how steep the edges are
		constexpr int M = CS + 2;
		Surface surf[M * M];
		int maxh = 0;
		bool sites_near = false;
		for (int z = 0; z < M; z++)
			for (int x = 0; x < M; x++) {
				bool in = x > 0 && z > 0 && x <= CS && z <= CS;
				Surface &s = surf[x + z * M];
				int wx = imod(bx + x - 1, W), wz = std::min(D - 1, std::max(0, bz + z - 1));
				s = in ? surface(wx, wz) : shape(wx, wz);
				if (in) maxh = std::max(maxh, int(s.h));
			}
		for (int k = 0; k < 9; k++) sites_near = sites_near || site_dist(bx + (k % 3) * 16, bz + (k / 3) * 16) < 150;
		auto S = [&](int x, int z) -> const Surface & { return surf[x + 1 + (z + 1) * M]; };
		// Caves: noise on a coarse grid. Tunnels run where two sheets are both near zero, halls where a third is high.
		constexpr int G = 9;
		const int gh = maxh / 4 + 2;
		thread_local std::vector<float> c1, c2, c3;
		c1.resize(size_t(G) * G * gh); c2.resize(c1.size()); c3.resize(c1.size());
		for (int y = 0; y < gh; y++)
			for (int z = 0; z < G; z++)
				for (int x = 0; x < G; x++) {
					double wx = bx + x * 4, wy = y * 4.0, wz = bz + z * 4;
					size_t i = size_t(y) * G * G + z * G + x;
					float fine = n3(wx, wy, wz, 8, 202);
					c1[i] = n3(wx, wy * 1.6, wz, 32, 201) + 0.35f * fine;
					c2[i] = n3(wx, wy * 1.6, wz, 32, 203) - 0.30f * fine;
					c3[i] = y * 4 < 92 ? n3(wx, wy * 2.0, wz, 64, 205) + 0.22f * c1[i] : -1.0f;
				}
		// The three fields in one block column, still coarse in height.
		float v1[70], v2[70], v3[70];
		auto pillar = [&](const std::vector<float> &c, int x, int z, float *out) {
			float tx = (x & 3) * 0.25f, tz = (z & 3) * 0.25f;
			const float *p = &c[size_t(z >> 2) * G + (x >> 2)];
			for (int y = 0; y < gh; y++, p += G * G) out[y] = lerpf(lerpf(p[0], p[1], tx), lerpf(p[G], p[G + 1], tx), tz);
		};
		auto at = [](const float *v, int y) { return v[y >> 2] + (v[(y >> 2) + 1] - v[y >> 2]) * ((y & 3) * 0.25f); };
		const int polar = D / 26;
		for (int z = 0; z < CS; z++)
			for (int x = 0; x < CS; x++) {
				const Surface &s = S(x, z);
				const int h = int(s.h), wx = bx + x, wz = bz + z;
				const BiomeDef &bd = biomes[s.biome];
				int slope = 0;
				for (const Surface *n : { &S(x - 1, z), &S(x + 1, z), &S(x, z - 1), &S(x, z + 1) }) slope = std::max(slope, std::abs(int(n->h) - h));
				uint16_t top, under;
				top_blocks(s, wx, wz, h, slope, top, under);
				// Under the sea caves are flooded, under the shore there are none, so no wall of water stands in a tunnel.
				bool drowned = has_liquid && h < SEA - 6, shore = has_liquid && !drowned && h < SEA + 4;
				const float home = sites_near ? site_dist(wx, wz) : 999.0f;
				bool solid = s.solid || home < 42; // nobody falls into a cave where they cannot dig
				const bool whole = home < 130; // and no hole opens where they take their first steps
				int soil = 3 + int(hash2(wx, wz, seed ^ 31) % 2);
				int deep_y = 34 + int(n2(wx + 0.5, wz + 0.5, 64, 45) * 14.0f);
				const bool layered = !bd.strata.empty();
				const uint16_t rock0 = bd.rock ? bd.rock : stone;
				int wob = layered ? int((n2(wx, wz, 256, 41) + 1.0f) * 7.0f) : 0;
				size_t band = layered ? size_t(wob) / 2 % bd.strata.size() : 0; // goes up by one every second block
				const int rise = beds.empty() ? 0 : 64 + int(n2(wx + 0.5, wz + 0.5, 128, 52) * 26.0f), fault = beds.empty() ? 0 : int((n2(wx + 0.5, wz + 0.5, 512, 53) + 1.0f) * 11.0f);
				uint16_t mid = rock0, low = deep;
				const CaveDef *cave = solid || h < 30 ? nullptr : cave_style(wx, wz);
				const bool one_rock = cave && (cave->wall || cave->floor || cave->floor2 || cave->ceil2); // no layers of other rock in a cave that has a look of its own
				const int wall_lo = cave && cave->wall ? std::max(4, cave->lo) : 999, wall_hi = cave && cave->wall ? std::min({ cave->hi, h - 12, SEA + 10 }) : 0;
				if (!solid) { pillar(c1, x, z, v1); pillar(c2, x, z, v2); pillar(c3, x, z, v3); }
				for (int y = 0; y <= h; y++) {
					if (layered && y > 0 && ((y + wob) & 1) == 0 && ++band == bd.strata.size()) band = 0;
					if (!one_rock && (y == 0 || (y + rise) % 14 == 0)) { mid = bed(beds, y, rise, fault, rock0); low = bed(deep_beds, y, rise, fault, deep); }
					uint16_t id = y == h ? top : (y > h - soil ? under : (deep && y < deep_y ? low : (layered && y > SEA - 30 ? bd.strata[band] : mid)));
					if (y >= wall_lo && y <= wall_hi) id = cave->wall;
					if (y < 2 || (y < 4 && (hash3(wx, y, wz, seed) & 1))) id = bedrock;
					else if (solid || (shore && y > 34)) {}
					else if (y < h - (drowned ? 5 : 0)) {
						if (drowned && y >= 36 && y < 40) {}
						else {
							float lim = 0.085f + (y < 50 ? 0.03f : 0.0f);
							float a = at(v1, y);
							bool air = std::fabs(a) < lim && std::fabs(at(v2, y)) < lim;
							if (!air && y > 5 && y < 88) air = at(v3, y) > 0.40f + (y > 60 ? (y - 60) * 0.012f : 0.0f);
							if (air) id = drowned && y >= 40 ? water : (y <= pool_y ? cave_pool : 0);
						}
					} else if (y == h && !drowned && !shore && !whole) {
						// let some tunnels break the surface
						if (std::fabs(at(v1, y)) < 0.055f && std::fabs(at(v2, y)) < 0.055f) id = 0;
					}
					b[sidx(x, y, z)] = id;
				}
				// ravines
				if (!solid && !whole && h > (has_liquid ? SEA + 8 : 60) && s.land > 6 && s.bank > 0.97f) {
					double fx = wx + 0.5, fz = wz + 0.5;
					float gate = smooth(0.10f, 0.24f, n2(fx, fz, 1024, 23));
					if (gate > 0) {
						float k = std::fabs(n2(fx, fz, 512, 21) + n2(fx, fz, 64, 22) * 0.07f + n2(fx, fz, 8, 28) * 0.004f) / (0.013f * gate);
						if (k < 1)
							for (int y = std::max(24, h - 44 + int(k * k * 34.0f)); y <= h; y++) b[sidx(x, y, z)] = 0;
					}
				}
				if (s.wet > h) if (uint16_t w = s.fluid ? s.fluid : water) for (int y = h + 1; y <= s.wet; y++) b[sidx(x, y, z)] = w;
				if (has_liquid && h < SEA) {
					for (int y = h + 1; y <= SEA; y++) b[sidx(x, y, z)] = water;
					// frozen sea near the poles, drifting floes a little further out
					if (ice && (edge_dist(wx, wz) < polar || (bd.floes && n2(wx + 0.5, wz + 0.5, 32, 46) + n2(wx + 0.5, wz + 0.5, 8, 47) * 0.3f > 0.02f))) b[sidx(x, SEA, z)] = ice;
				}
			}
		for (uint16_t i : feat_at.at(imod(bx, W), bz)) if (feats[i].kind == F_CAVERN) cavern(b, feats[i], bx, bz, [&](int x, int z) -> const Surface & { return S(x, z); });
		// overhangs
		std::vector<Over> overs;
		gather(bx, bz, bx + CS - 1, bz + CS - 1, overs);
		int roof[CS * CS];
		int16_t roof_biome[CS * CS];
		std::fill(roof, roof + CS * CS, 0);
		for (const Over &o : overs) {
			const BiomeDef &bd = biomes[o.biome];
			for (int z = 0; z < CS; z++)
				for (int x = 0; x < CS; x++) {
					int bot, top, h = int(S(x, z).h);
					if (!over_at(o, bx + x, bz + z, h, bot, top)) continue;
					for (int y = std::max(1, bot); y <= top; y++) {
						uint16_t id = o.kind == O_DOME ? bd.dome : rock_of(bd, bx + x, bz + z, y);
						if (o.kind == O_ISLE && y > top - 3) id = y == top ? bd.top : bd.under;
						b[sidx(x, y, z)] = id;
					}
					if (o.kind == O_ISLE) {
						roof[x + z * CS] = top;
						roof_biome[x + z * CS] = int16_t(o.biome);
						if (top - bot > 3)
							for (const CaveDef &c : caves)
								if (c.hangs.size()) { grow(b, c.hangs, x, bot - 1, z, bx + x, bz + z, 8, -1, Rng{ hash2(bx + x, bz + z, seed ^ 4400) }, false); break; }
					}
				}
		}
		for (int gz = -1; gz <= 2; gz++)
			for (int gx = -1; gx <= 2; gx++) {
				int wx = imod(bx + gx * 16, W), wz = bz + gz * 16;
				int bi = biome_at(wx + 8, wz + 8);
				for (size_t o = 0; o < geodes.size(); o++) {
					Rng r{ hash3(wx, int(o), wz, seed ^ 901) };
					if (r.f() >= geodes[o].chance) continue;
					int ox = gx * 16 + r.range(16), oz = gz * 16 + r.range(16), oy = geodes[o].min_y + r.range(geodes[o].max_y - geodes[o].min_y + 1);
					if (wz + 8 < 0 || wz + 8 >= D || site_dist(imod(bx + ox, W), bz + oz) < 60 || height_f(imod(bx + ox, W), bz + oz) < oy + 14) continue;
					geode(b, ox, oy, oz, geodes[o], bx, bz, r);
				}
				for (size_t o = 0; o < ores.size(); o++) {
					const OreDef &od = ores[o];
					if (!(od.biomes >> bi & 1)) continue;
					Rng r{ hash3(wx, int(o), wz, seed ^ 900) };
					int cnt = int(od.per_chunk) + (r.f() < od.per_chunk - std::floor(od.per_chunk) ? 1 : 0);
					for (int k = 0; k < cnt; k++) {
						int ox = gx * 16 + r.range(16), oz = gz * 16 + r.range(16), oy = od.min_y + r.range(od.max_y - od.min_y + 1);
						lode(b, ox, oy, oz, od, od.vein, Rng{ r.next() }, nullptr);
					}
				}
			}
		// what lives in the caves
		if (!caves.empty()) {
			const CaveDef *st[CS * CS];
			for (int z = 0; z < CS; z++) for (int x = 0; x < CS; x++) st[x + z * CS] = cave_style(bx + x, bz + z);
			for (int z = 0; z < CS; z++)
				for (int x = 0; x < CS; x++) {
					const CaveDef *c = st[x + z * CS];
					int h = int(S(x, z).h) - 3, i0 = sidx(x, 0, z);
					uint16_t below = b[i0 + 3 * CS * CS];
					// Ore shows in the walls, so a walk through a cave always pays.
					for (int y = 4; y < h; y++) {
						uint16_t me = b[i0 + y * CS * CS];
						const bool open = me == 0 || (me == water && water), was = below == 0 || (below == water && water);
						if (open != was) {
							uint32_t q = hash3(bx + x, y, bz + z, seed ^ 4405);
							if (q % 170 == 0) wall_lode(b, x, open ? y - 1 : y, z, S(x, z).biome, Rng{ q }, c);
						}
						below = me;
					}
					if (!c) continue;
					h = std::min(h, c->hi);
					below = b[i0 + 3 * CS * CS];
					for (int y = 4; y < h; y++) {
						uint16_t me = b[i0 + y * CS * CS];
						if (y >= c->lo && me == 0 && below && below < is_rock.size() && is_rock[below]) {
							if (uint16_t f = other(bx + x, y, bz + z) && c->floor2 ? c->floor2 : c->floor) // three deep, so that high steps show it too
								for (int k = 1; k <= 3 && y - k > 3; k++) { uint16_t &u = b[i0 + (y - k) * CS * CS]; if (u && u < is_rock.size() && is_rock[u]) u = f; else break; }
							int room = 1;
							while (room < 6 && b[i0 + (y + room) * CS * CS] == 0) room++;
							grow(b, c->grows, x, y, z, bx + x, bz + z, room - 1, 1, Rng{ hash3(bx + x, y, bz + z, seed ^ 4401) }, false);
						} else if (y >= c->lo && me && me < is_rock.size() && is_rock[me] && below == 0) {
							if (uint16_t f = other(bx + x, y, bz + z) && c->ceil2 ? c->ceil2 : c->ceil) b[i0 + y * CS * CS] = f;
							int room = 1;
							while (room < 8 && y - 1 - room > 0 && b[i0 + (y - 1 - room) * CS * CS] == 0) room++;
							grow(b, c->hangs, x, y - 1, z, bx + x, bz + z, room - 1, -1, Rng{ hash3(bx + x, y, bz + z, seed ^ 4402) }, false);
						}
						below = b[i0 + y * CS * CS];
					}
				}
		}
		// Trees and rocks. Worked out for neighbours too, so crowns cross column borders.
		auto pick = [&](const BiomeDef &bd, float roll, int lx, int y, int lz, Rng r, bool wet) {
			for (const TreeDef &t : bd.trees) {
				if (roll >= t.density) { roll -= t.density; continue; }
				tree(Brush{ b, wet }, lx, y, lz, t, r);
				return;
			}
		};
		for (int gz = -2; gz < CS / 4 + 2; gz++)
			for (int gx = -2; gx < CS / 4 + 2; gx++) {
				int cx4 = imod(bx + gx * 4, W), cz4 = bz + gz * 4;
				Rng r{ hash2(cx4, cz4, seed ^ 1234) };
				int lx = gx * 4 + r.range(4), lz = gz * 4 + r.range(4);
				int wx = imod(bx + lx, W), wz = bz + lz;
				if (wz < 0 || wz >= D) continue;
				float roll = r.f();
				bool inside = lx >= 0 && lz >= 0 && lx < CS && lz < CS;
				Surface s;
				if (inside) s = S(lx, lz);
				else s.biome = biome_at(wx, wz);
				const BiomeDef &bd = biomes[s.biome];
				if (roll < bd.tree_total && !near_site(wx, wz, 11)) {
					if (!inside) { int bi = s.biome; s = shape(wx, wz); s.biome = bi; }
					int h = int(s.h);
					bool wet = has_liquid && h < SEA;
					if (!s.clear && s.wet <= h && bd.sea == wet && (!wet || h < SEA - 7) && h < bd.rock_y + 6 && s.crack < 0.2f && s.volcano == 0) pick(bd, roll, lx, h + 1, lz, r, wet);
				}
				for (const Over &o : overs) {
					if (o.kind != O_ISLE) continue;
					int bot, top;
					const BiomeDef &ob = biomes[o.biome];
					float r2 = h01(mix32(r.s ^ 77u));
					if (!s.clear && r2 < ob.tree_total && over_at(o, bx + lx, bz + lz, 0, bot, top) && top - bot > 5) pick(ob, r2, lx, top + 1, lz, r, false);
				}
			}
		// small plants
		for (int z = 0; z < CS; z++)
			for (int x = 0; x < CS; x++) {
				const Surface &s = S(x, z);
				int h = int(s.h), wx = imod(bx + x, W), wz = bz + z;
				const BiomeDef &bd = biomes[s.biome];
				if (roof[x + z * CS]) {
					int t = roof[x + z * CS];
					if (t < WH - 4 && !b[sidx(x, t + 1, z)]) grow(b, biomes[roof_biome[x + z * CS]].plants, x, t + 1, z, wx, wz, 3, 1, Rng{ hash2(wx, wz, seed ^ 4322) }, false);
				}
				if (h >= WH - 4 || !b[sidx(x, h, z)]) continue;
				if (!bd.heads.empty() && has_liquid && h < SEA - 4) {
					// one clump per 6x6 cell, from its own dice, so neighbouring columns agree
					int up = 0;
					uint16_t kind_ = 0;
					for (int k = 0; k < 9; k++) {
						int gx = wx / 6 + k % 3 - 1, gz = wz / 6 + k / 3 - 1;
						uint32_t q = hash2(imod(gx, W / 6), gz, seed ^ 7717);
						if (h01(q) > 0.5f) continue;
						float cx = gx * 6 + 1 + 4 * h01(mix32(q)), cz = gz * 6 + 1 + 4 * h01(mix32(q ^ 91)), rr = 0.9f + 2.0f * h01(mix32(q ^ 17));
						float dx = wx + 0.5f - cx, dz = wz + 0.5f - cz, t = rr * rr - dx * dx - dz * dz;
						int u = t > 0 ? 1 + int(std::sqrt(t) * (0.8f + h01(mix32(q ^ 5)))) : 0;
						if (u > up) { up = u; kind_ = bd.heads[mix32(q ^ 23) % bd.heads.size()]; }
					}
					up = std::min(up, int(SEA) - 2 - h);
					if (up > 0) {
						for (int k = 1; k <= up; k++) { uint16_t &c = b[sidx(x, h + k, z)]; if (REG[c].shape == SHAPE_LIQUID) c = kind_; }
						continue;
					}
				}
				Rng r{ hash2(wx, wz, seed ^ 4321) };
				uint16_t c = b[sidx(x, h + 1, z)];
				bool under = REG[c].shape == SHAPE_LIQUID;
				if (c && !under) {
					continue;
				}
				if (under) {
					if (!bd.sea) {
						// lakes and rivers: pads float on shallow water, reeds stand at the edge
						if (h > SEA - 5 && !b[sidx(x, SEA + 1, z)] && REG[b[sidx(x, SEA, z)]].shape == SHAPE_LIQUID) grow(b, bd.plants, x, SEA + 1, z, wx, wz, 1, 1, r, true);
						continue;
					}
					if (h < SEA - 2) grow(b, bd.plants, x, h + 1, z, wx, wz, SEA - 2 - h, 1, r, false);
					continue;
				}
				if (has_liquid && (h < SEA || bd.sea)) continue;
				if (s.crack > 0.3f || s.volcano || !s.plants) continue;
				uint16_t ground = b[sidx(x, h, z)];
				if (ground != bd.top && ground != bd.under) continue;
				int room = 1;
				while (room < 6 && !b[sidx(x, h + 1 + room, z)]) room++;
				grow(b, bd.plants, x, h + 1, z, wx, wz, room, 1, r, false);
			}
		if (s_iron)
			for (auto &st : sites) {
				int dx = st.first - (bx + 16), dz = st.second - (bz + 16);
				if (dx > W / 2) dx -= W;
				if (dx < -W / 2) dx += W;
				if (std::abs(dx) < 90 && std::abs(dz) < 90) starter_ring(*this, b, st.first, st.second, dx + 16, dz + 16);
			}
		for (const auto &p : builders) p->build(*this, b, bx, bz);
	}

	// ---- the view from far away
	static void tint(uint8_t *rgb, const BlockDef &c, float k) {
		rgb[0] = uint8_t(clampf(c.r * k, 0, 255));
		rgb[1] = uint8_t(clampf(c.g * k, 0, 255));
		rgb[2] = uint8_t(clampf(c.b * k, 0, 255));
	}
	// Layered rock from afar: thin layers melt into their average, and broad bands still show.
	void far_layers(const BiomeDef &bd, int y, uint8_t *rgb) const {
		float a[3] = { 0, 0, 0 };
		for (uint16_t id : bd.strata) { a[0] += REG[id].r; a[1] += REG[id].g; a[2] += REG[id].b; }
		const BlockDef &b = REG[bd.strata[size_t(y / 14) % bd.strata.size()]];
		const float n = float(bd.strata.size()), q[3] = { float(b.r), float(b.g), float(b.b) };
		for (int k = 0; k < 3; k++) rgb[k] = uint8_t(lerpf(a[k] / n, q[k], 0.35f));
	}

	// Colour of the ground seen from far away. Used by distant terrain, globes and the map.
	// side: colour of a cliff face below this point. Returns the block light shining from the ground, 0 to 15,
	// or for distant terrain (step above 0) 16 where it is open water, 18 where small water melts into its banks.
	int far_sample(int x, int z, int step, float &h, uint8_t *rgb, uint8_t *side = nullptr) const {
		x = imod(x, W);
		z = std::min(D - 1, std::max(0, z));
		if (kind == SKY) return sky_far(*this, x, z, h, rgb, side);
		Surface s = surface(x, z);
		h = std::floor(s.h);
		uint16_t top, under;
		if (biomes.empty()) { rgb[0] = rgb[1] = rgb[2] = 128; return 0; }
		top_blocks(s, x, z, int(h), 0, top, under);
		const BiomeDef &bd = biomes[s.biome];
		const BlockDef *c = &REG[top];
		for (const auto &p : builders) if (const int f = p->far(*this, x, z, step, h, rgb, side)) return f == 2 && step ? 16 : 0;
		uint32_t q = hash2(x, z, 99);
		float shade = 0.95f + 0.10f * h01(q);
		uint8_t band[3];
		const bool layered = !bd.strata.empty() && h > SEA && !s.wet;
		if (layered) far_layers(bd, int(h), band);
		if (side) { if (layered) std::memcpy(side, band, 3); else tint(side, REG[s.paint ? s.paint : rock_of(bd, x, z, int(h) - 2)], 0.95f); }
		if (s.wet > h) { h = s.wet; tint(rgb, REG[s.fluid ? s.fluid : water], shade); return s.fluid ? REG[s.fluid].light : (step ? 16 : 0); }
		if (has_liquid && h < SEA) {
			if (ice && (edge_dist(x, z) < D / 26 || (bd.floes && n2(x + 0.5, z + 0.5, 32, 46) > 0.02f))) c = &REG[ice];
			else {
				const struct { float r, g, b; } wd = { sea_rgb[0], sea_rgb[1], sea_rgb[2] };
				float k = clampf((SEA - h) / 34.0f, 0.0f, 1.0f);
				bool open = step > 0;
				float r = lerpf(wd.r * 0.95f, wd.r * 0.40f, k), g = lerpf(std::min(255.0f, wd.g * 1.12f), wd.g * 0.55f, k), bl = lerpf(wd.b, wd.b * 0.68f, k);
				if (bd.sea && k < 0.8f && !bd.heads.empty()) { // reefs shine through
					const BlockDef &cd = REG[bd.heads[q % bd.heads.size()]];
					float a = 0.16f * (1.0f - k);
					r = lerpf(r, cd.r, a); g = lerpf(g, cd.g, a); bl = lerpf(bl, cd.b, a);
				}
				if (!bd.sea && (!step || step >= 32)) { // from far away small rivers and ponds melt into their banks
					const BlockDef &land = REG[bd.top];
					float a = 0.75f * (1.0f - smooth(5.0f, 16.0f, SEA - h));
					r = lerpf(r, land.r, a); g = lerpf(g, land.g, a); bl = lerpf(bl, land.b, a);
					open = open && a < 0.3f;
				}
				rgb[0] = uint8_t(r); rgb[1] = uint8_t(g); rgb[2] = uint8_t(bl);
				h = SEA;
				return open ? 16 : (step ? 18 : 0); // 18: water that melts into its banks
			}
			h = SEA;
		} else if (step && bd.canopy > 0.01f && h < bd.rock_y && !s.clear) {
			float cover = std::min(0.92f, bd.canopy * 2.6f), roll = h01(mix32((step == 4 ? hash2(x >> 3, z >> 3, 99) : q) + 5)); // close by, a crown is two cells wide
			if (roll < cover) {
				float w = roll / cover * bd.canopy;
				const TreeDef *t = nullptr;
				for (const TreeDef &k : bd.trees) { if (!leafy(k.kind)) continue; t = &k; if (w < k.density) break; w -= k.density; }
				c = &REG[t->leaves ? t->leaves : t->log];
				if (side) tint(side, *c, 0.8f);
				if (step <= 16) h += t->kind == T_JUNGLE ? 15 : (t->kind == T_REDWOOD ? 26 : (t->kind == T_SPRUCE ? 10 : 6));
				shade *= 0.9f;
			}
		} else if (!step && bd.canopy > 0.01f && h < bd.rock_y) {
			// seen as a globe: ground and crowns mix into one colour
			const TreeDef *t = nullptr;
			for (const TreeDef &k : bd.trees) if (leafy(k.kind) && (!t || k.density > t->density)) t = &k;
			const BlockDef &l = REG[t->leaves ? t->leaves : t->log];
			float a = std::min(0.8f, bd.canopy * 2.2f), k = shade * 0.94f;
			rgb[0] = uint8_t(clampf(lerpf(c->r, l.r, a) * k, 0, 255)); rgb[1] = uint8_t(clampf(lerpf(c->g, l.g, a) * k, 0, 255)); rgb[2] = uint8_t(clampf(lerpf(c->b, l.b, a) * k, 0, 255));
			return std::max(int(c->light * (1 - a)), int(l.light * a));
		}
		if (h > SEA) shade *= 0.9f + 0.2f * smooth(float(SEA), 190.0f, h);
		if (layered && std::find(bd.strata.begin(), bd.strata.end(), top) != bd.strata.end()) { std::memcpy(rgb, band, 3); return 0; }
		tint(rgb, *c, shade);
		return c->light;
	}
};

} // namespace globe
